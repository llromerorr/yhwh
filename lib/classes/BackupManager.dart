import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:yhwh/classes/AppTheme.dart';
import 'package:yhwh/classes/hiveManagers/HighlighterManager.dart';
import 'package:yhwh/controllers/BiblePageController.dart';
import 'package:yhwh/controllers/HighlighterPageController.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/models/highlighterItem.dart';
import 'package:yhwh/models/highlighterOrderItem.dart';

class BackupResult {
  final bool success;
  final bool cancelled;
  final String message;
  final int highlightsCount;

  const BackupResult({
    required this.success,
    this.cancelled = false,
    required this.message,
    this.highlightsCount = 0,
  });
}

class BackupManager {
  static const int _schemaVersion = 1;
  static const Set<String> _transientStorageKeys = {
    'lastUpdateCheckMs',
    'cachedLatestVersion',
    'cachedApkDownloadUrl',
    'cachedApkSize',
    'cachedReleaseHtmlUrl',
  };

  /// Construye el mapa JSON serializable con preferencias, resaltados y orden.
  static Future<Map<String, dynamic>> buildBackupPayload() async {
    await HighlighterManager.checkBoxesState();
    final storage = GetStorage();

    final Map<String, dynamic> prefs = {};
    final Iterable<dynamic> rawKeys = storage.getKeys();
    for (final k in rawKeys) {
      final keyStr = k.toString();
      if (_transientStorageKeys.contains(keyStr)) continue;
      final val = storage.read(keyStr);
      if (val != null) {
        prefs[keyStr] = val;
      }
    }

    final Map<String, List<Map<String, dynamic>>> highlights = {};
    for (final key in HighlighterManager.highlighterBox!.keys) {
      final rawMap = await HighlighterManager.highlighterBox!.get(key);
      if (rawMap is Map) {
        final List<Map<String, dynamic>> items = [];
        rawMap.forEach((_, item) {
          if (item is HighlighterItem) {
            items.add({
              'id': item.id,
              'color': item.color,
              'book': item.book,
              'chapter': item.chapter,
              'verses': List<int>.from(item.verses),
              'dateTime': item.dateTime.toIso8601String(),
            });
          }
        });
        if (items.isNotEmpty) {
          highlights[key.toString()] = items;
        }
      }
    }

    final List<Map<String, dynamic>> order = [];
    for (final key in HighlighterManager.highlighterOrderBox!.keys) {
      final item = await HighlighterManager.highlighterOrderBox!.get(key);
      if (item is HighlighterOrderItem) {
        order.add({
          'id': item.id,
          'book': item.book,
          'chapter': item.chapter,
        });
      }
    }

    return {
      'schemaVersion': _schemaVersion,
      'app': 'yhwh',
      'exportedAt': DateTime.now().toIso8601String(),
      'preferences': prefs,
      'highlights': highlights,
      'highlightOrder': order,
    };
  }

  /// Exporta el respaldo a un archivo `.json` elegido por el usuario mediante SAF.
  static Future<BackupResult> exportBackup() async {
    try {
      final payload = await buildBackupPayload();
      final String jsonStr = const JsonEncoder.withIndent('  ').convert(payload);
      final Uint8List bytes = Uint8List.fromList(utf8.encode(jsonStr));

      final now = DateTime.now();
      final dateStamp =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';

      final String? outputPath = await FilePicker.saveFile(
        dialogTitle: 'Guardar respaldo de Biblia',
        fileName: 'yhwh_respaldo_$dateStamp.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: bytes,
      );

      if (outputPath == null) {
        return const BackupResult(
          success: false,
          cancelled: true,
          message: 'Exportación cancelada.',
        );
      }

      // En escritorio, saveFile solo devuelve la ruta y no escribe los bytes automáticamente.
      if (!Platform.isAndroid && !Platform.isIOS) {
        await File(outputPath).writeAsBytes(bytes, flush: true);
      }

      final highlightsMap = payload['highlights'] as Map;
      int totalItems = 0;
      for (final list in highlightsMap.values) {
        if (list is List) totalItems += list.length;
      }

      return BackupResult(
        success: true,
        highlightsCount: totalItems,
        message: 'Respaldo guardado ($totalItems resaltados y tus ajustes).',
      );
    } catch (e) {
      debugPrint('Error exportando respaldo: $e');
      return const BackupResult(
        success: false,
        message: 'No se pudo guardar el respaldo.',
      );
    }
  }

  /// Abre el selector para elegir un `.json` y restaura preferencias y resaltados.
  static Future<BackupResult> importBackup() async {
    try {
      final result = await FilePicker.pickFiles(
        dialogTitle: 'Seleccionar respaldo de Biblia',
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        return const BackupResult(
          success: false,
          cancelled: true,
          message: 'Restauración cancelada.',
        );
      }

      final picked = result.files.first;
      String rawJson;
      if (picked.bytes != null) {
        rawJson = utf8.decode(picked.bytes!);
      } else if (picked.path != null) {
        rawJson = await File(picked.path!).readAsString();
      } else {
        return const BackupResult(
          success: false,
          message: 'No se pudo leer el archivo seleccionado.',
        );
      }

      final dynamic decoded = json.decode(rawJson);
      if (decoded is! Map<String, dynamic> || decoded['app'] != 'yhwh') {
        return const BackupResult(
          success: false,
          message: 'El archivo no es un respaldo válido de Biblia.',
        );
      }

      return await restorePayload(decoded);
    } catch (e) {
      debugPrint('Error importando respaldo: $e');
      return const BackupResult(
        success: false,
        message: 'Archivo inválido o dañado.',
      );
    }
  }

  /// Aplica un mapa de respaldo ya validado a GetStorage, Hive y controladores activos.
  static Future<BackupResult> restorePayload(Map<String, dynamic> data) async {
    await HighlighterManager.checkBoxesState();
    final storage = GetStorage();

    final prefs = data['preferences'];
    if (prefs is Map) {
      for (final entry in prefs.entries) {
        final key = entry.key.toString();
        if (_transientStorageKeys.contains(key)) continue;
        await storage.write(key, entry.value);
      }
    }

    await HighlighterManager.highlighterBox!.clear();
    await HighlighterManager.highlighterOrderBox!.clear();

    int restoredCount = 0;
    final highlights = data['highlights'];
    if (highlights is Map) {
      for (final entry in highlights.entries) {
        final chapterKey = entry.key.toString();
        final list = entry.value;
        if (list is List) {
          final Map<String, HighlighterItem> chapterMap = {};
          for (final rawItem in list) {
            if (rawItem is Map) {
              final id = rawItem['id']?.toString() ?? '';
              final book = (rawItem['book'] as num?)?.toInt() ?? 1;
              final chapter = (rawItem['chapter'] as num?)?.toInt() ?? 1;
              final color = (rawItem['color'] as num?)?.toInt() ?? 0xff8ab4f8;
              final versesRaw = rawItem['verses'];
              final verses = versesRaw is List
                  ? versesRaw.map((e) => (e as num).toInt()).toList()
                  : <int>[];
              final dt = DateTime.tryParse(rawItem['dateTime']?.toString() ?? '') ??
                  DateTime.now();

              if (id.isNotEmpty && verses.isNotEmpty) {
                chapterMap[id] = HighlighterItem(
                  id: id,
                  book: book,
                  chapter: chapter,
                  verses: verses,
                  color: color,
                  dateTime: dt,
                );
                restoredCount++;
              }
            }
          }
          if (chapterMap.isNotEmpty) {
            await HighlighterManager.highlighterBox!.put(chapterKey, chapterMap);
          }
        }
      }
    }

    final order = data['highlightOrder'];
    if (order is List) {
      for (final rawOrder in order) {
        if (rawOrder is Map) {
          final id = rawOrder['id']?.toString() ?? '';
          final book = (rawOrder['book'] as num?)?.toInt() ?? 1;
          final chapter = (rawOrder['chapter'] as num?)?.toInt() ?? 1;
          if (id.isNotEmpty) {
            await HighlighterManager.highlighterOrderBox!.add(
              HighlighterOrderItem(id: id, book: book, chapter: chapter),
            );
          }
        }
      }
    }

    // Refrescar tema, preferencias, resaltados y capítulo actual
    final savedTheme = storage.read<String>('currentTheme') ?? 'light';
    Get.changeTheme(AppTheme.getTheme(savedTheme));

    if (Get.isRegistered<ReadPreferencesController>()) {
      final readPrefs = Get.find<ReadPreferencesController>();
      readPrefs.onInit();
      readPrefs.update();
    }
    if (Get.isRegistered<HighlighterPageController>()) {
      await Get.find<HighlighterPageController>().refreshData();
    }
    if (Get.isRegistered<BiblePageController>()) {
      final bibleCtrl = Get.find<BiblePageController>();
      bibleCtrl.fontSize = storage.read('fontSize') ?? bibleCtrl.fontSize;
      bibleCtrl.fontHeight = storage.read('fontHeight') ?? bibleCtrl.fontHeight;
      bibleCtrl.fontLetterSeparation =
          storage.read('fontLetterSeparation') ?? bibleCtrl.fontLetterSeparation;
      bibleCtrl.fontFamily = storage.read('fontFamily') ?? bibleCtrl.fontFamily;
      bibleCtrl.isJustified = storage.read('isJustified') ?? bibleCtrl.isJustified;
      await bibleCtrl.updateVerseList();
      bibleCtrl.update();
    }

    return BackupResult(
      success: true,
      highlightsCount: restoredCount,
      message: 'Restauración completada ($restoredCount resaltados y tus ajustes).',
    );
  }
}
