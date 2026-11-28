import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:yhwh/classes/AppTheme.dart';
import 'package:yhwh/controllers/HighlighterPageController.dart';
import 'package:http/http.dart' as http;
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class MainPageController extends GetxController {
  
  int mainPagetabIndex = 0;
  GetStorage getStorage = GetStorage();

  // --- VARIABLES PARA LA ACTUALIZACIÓN ---
  static const String _githubLatestReleaseUrl =
      'https://api.github.com/repos/llromerorr/yhwh/releases/latest';
  static const Duration _checkCacheDuration = Duration(hours: 6);

  String currentVersion = 'Cargando...';
  String? latestVersion;
  String? apkDownloadUrl;
  String? releaseHtmlUrl;
  int? expectedApkSize;
  String? localApkPath;
  String? updateError;

  bool isUpdateAvailable = false;
  bool isCheckingUpdate = false;
  bool isDownloading = false;
  bool isDownloadCompleted = false;
  double downloadProgress = 0.0;
  String? updateStatusNote;
  bool isBottomNavVisible = true;

  void setBottomNavVisibility(bool visible) {
    if (isBottomNavVisible != visible) {
      isBottomNavVisible = visible;
      update();
    }
  }

  @override
  void onInit() {
    mainPagetabIndex = getStorage.read("mainPagetabIndex") ?? 0;
    // Sección de Estudios oculta temporalmente hasta completar pulido
    if (mainPagetabIndex > 3 || mainPagetabIndex < 0 || mainPagetabIndex == 1) {
      mainPagetabIndex = 0;
    }
    super.onInit();
  }

  @override
  void onReady() async {
    Get.changeTheme(AppTheme.getTheme(getStorage.read("currentTheme") ?? 'light'));
    await initVersionInfo(); 
    super.onReady();
  }

  void bottomNavigationBarOnTap(int index) async {
    this.mainPagetabIndex = index;
    getStorage.write("mainPagetabIndex", mainPagetabIndex);
    isBottomNavVisible = true;
    update();
    if (index == 2 && Get.isRegistered<HighlighterPageController>()) {
      await Get.find<HighlighterPageController>().refreshData();
    }
  }

  // --- LÓGICA DE ACTUALIZACIONES ---
  Future<void> initVersionInfo() async {
    try {
      PackageInfo packageInfo = await PackageInfo.fromPlatform();
      currentVersion = packageInfo.version;
      update(['update_ui']);
      await _checkForUpdates();
    } catch (e) {
      debugPrint('Error al leer versión local: $e');
    }
  }

  Future<void> checkForUpdatesManually() async {
    if (isCheckingUpdate || isDownloading) return;
    isCheckingUpdate = true;
    updateError = null;
    updateStatusNote = null;
    update(['update_ui']);
    await _checkForUpdates(force: true);
    isCheckingUpdate = false;
    if (!isUpdateAvailable && updateError == null) {
      updateStatusNote = 'Ya tienes la última versión.';
    }
    update(['update_ui']);
  }

  Future<void> _checkForUpdates({bool force = false}) async {
    try {
      final int nowMs = DateTime.now().millisecondsSinceEpoch;
      final int lastCheckMs = getStorage.read<int>('lastUpdateCheckMs') ?? 0;

      if (!force &&
          (nowMs - lastCheckMs) < _checkCacheDuration.inMilliseconds) {
        final cachedTag = getStorage.read<String>('cachedLatestVersion');
        final cachedUrl = getStorage.read<String>('cachedApkDownloadUrl');
        final cachedSize = getStorage.read<int>('cachedApkSize');
        final cachedHtml = getStorage.read<String>('cachedReleaseHtmlUrl');
        if (cachedTag != null && cachedUrl != null) {
          await _applyReleaseMetadata(
            tag: cachedTag,
            apkUrl: cachedUrl,
            apkSize: cachedSize,
            htmlUrl: cachedHtml,
          );
          return;
        }
      }

      final response = await http
          .get(
            Uri.parse(_githubLatestReleaseUrl),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'yhwh-android-app',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final String tag = _extractSemVer(data['tag_name']?.toString() ?? '');
        if (tag.isEmpty) return;

        String? url;
        int? size;
        final assets = data['assets'];
        if (assets is List) {
          for (final asset in assets) {
            final name = asset['name']?.toString() ?? '';
            if (name.toLowerCase().endsWith('.apk')) {
              url = asset['browser_download_url']?.toString();
              final rawSize = asset['size'];
              if (rawSize is int) size = rawSize;
              break;
            }
          }
        }

        final String? htmlUrl = data['html_url']?.toString();

        if (url != null) {
          getStorage.write('lastUpdateCheckMs', nowMs);
          getStorage.write('cachedLatestVersion', tag);
          getStorage.write('cachedApkDownloadUrl', url);
          if (size != null) getStorage.write('cachedApkSize', size);
          if (htmlUrl != null) getStorage.write('cachedReleaseHtmlUrl', htmlUrl);

          await _applyReleaseMetadata(
            tag: tag,
            apkUrl: url,
            apkSize: size,
            htmlUrl: htmlUrl,
          );
        }
      }
    } catch (e) {
      debugPrint('Error al verificar actualizaciones en GitHub: $e');
    }
  }

  Future<void> _applyReleaseMetadata({
    required String tag,
    required String apkUrl,
    int? apkSize,
    String? htmlUrl,
  }) async {
    final Directory supportDir = await getApplicationSupportDirectory();
    await _cleanupOldApks(supportDir, keepVersion: tag);

    if (!_isOutdated(currentVersion, tag)) {
      isUpdateAvailable = false;
      isDownloadCompleted = false;
      update(['update_ui']);
      return;
    }

    latestVersion = tag;
    apkDownloadUrl = apkUrl;
    expectedApkSize = apkSize;
    releaseHtmlUrl = htmlUrl;
    isUpdateAvailable = true;

    final String targetPath = '${supportDir.path}/yhwh_update_$tag.apk';
    final File targetFile = File(targetPath);
    if (targetFile.existsSync() &&
        (apkSize == null || apkSize <= 0 || targetFile.lengthSync() == apkSize)) {
      localApkPath = targetPath;
      isDownloadCompleted = true;
      update();
    }

    update(['update_ui']);
  }

  Future<void> _cleanupOldApks(Directory dir, {required String keepVersion}) async {
    try {
      final keepName = 'yhwh_update_$keepVersion.apk';
      for (final entity in dir.listSync()) {
        if (entity is File) {
          final name = entity.uri.pathSegments.last;
          if (name.startsWith('yhwh_update_') &&
              (name.endsWith('.apk') || name.endsWith('.apk.part')) &&
              name != keepName) {
            entity.deleteSync();
          }
        }
      }
    } catch (_) {}
  }

  String _extractSemVer(String raw) {
    final match = RegExp(r'(\d+)\.(\d+)\.(\d+)').firstMatch(raw);
    if (match != null) {
      return '${match.group(1)}.${match.group(2)}.${match.group(3)}';
    }
    return raw.replaceAll(RegExp(r'[^0-9.]'), '');
  }

  bool _isOutdated(String current, String latest) {
    final cClean = _extractSemVer(current);
    final lClean = _extractSemVer(latest);
    List<int> cParts = cClean.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    List<int> lParts = lClean.split('.').map((e) => int.tryParse(e) ?? 0).toList();

    for (int i = 0; i < 3; i++) {
      int c = i < cParts.length ? cParts[i] : 0;
      int l = i < lParts.length ? lParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }

  Future<void> downloadUpdate() async {
    if (apkDownloadUrl == null || isDownloading) return;

    isDownloading = true;
    downloadProgress = 0.0;
    updateError = null;
    update(['update_ui']);

    try {
      final Directory supportDir = await getApplicationSupportDirectory();
      final String finalPath = '${supportDir.path}/yhwh_update_$latestVersion.apk';
      final String partPath = '$finalPath.part';
      final File partFile = File(partPath);
      if (partFile.existsSync()) {
        partFile.deleteSync();
      }

      int lastPercentage = -1;
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(minutes: 3),
          followRedirects: true,
        ),
      );

      await dio.download(
        apkDownloadUrl!,
        partPath,
        deleteOnError: true,
        onReceiveProgress: (received, total) {
          final int effectiveTotal =
              (total > 0) ? total : (expectedApkSize ?? -1);
          if (effectiveTotal > 0) {
            final int currentPercentage =
                ((received / effectiveTotal) * 100).clamp(0, 100).toInt();
            if (currentPercentage > lastPercentage) {
              lastPercentage = currentPercentage;
              downloadProgress = (received / effectiveTotal).clamp(0.0, 1.0);
              update(['update_ui']);
            }
          }
        },
      );

      if (!partFile.existsSync() ||
          (expectedApkSize != null &&
              expectedApkSize! > 0 &&
              partFile.lengthSync() != expectedApkSize)) {
        if (partFile.existsSync()) partFile.deleteSync();
        throw Exception('Archivo descargado incompleto');
      }

      final File finalFile = File(finalPath);
      if (finalFile.existsSync()) {
        finalFile.deleteSync();
      }
      partFile.renameSync(finalPath);

      localApkPath = finalPath;
      isDownloading = false;
      isDownloadCompleted = true;
      updateError = null;
      update(['update_ui']);
      update();
    } catch (e) {
      isDownloading = false;
      isDownloadCompleted = false;
      updateError = 'No se pudo descargar. Revisa tu conexión o usa el navegador.';
      update(['update_ui']);
      debugPrint('Error en la descarga: $e');
    }
  }

  Future<void> installUpdate() async {
    updateError = null;
    if (localApkPath == null || !File(localApkPath!).existsSync()) {
      isDownloadCompleted = false;
      updateError = 'Archivo no encontrado. Toca para descargar de nuevo.';
      update(['update_ui']);
      return;
    }

    if (expectedApkSize != null &&
        expectedApkSize! > 0 &&
        File(localApkPath!).lengthSync() != expectedApkSize) {
      File(localApkPath!).deleteSync();
      isDownloadCompleted = false;
      updateError = 'El archivo estaba dañado. Descárgalo de nuevo.';
      update(['update_ui']);
      return;
    }

    final OpenResult result = await OpenFilex.open(
      localApkPath!,
      type: 'application/vnd.android.package-archive',
    );
    if (result.type != ResultType.done) {
      updateError =
          'Permite "Instalar apps desconocidas" para Biblia o abre la descarga en tu navegador.';
      update(['update_ui']);
    }
  }

  Future<void> openReleaseInBrowser() async {
    final target = apkDownloadUrl ??
        releaseHtmlUrl ??
        'https://github.com/llromerorr/yhwh/releases/latest';
    final uri = Uri.parse(target);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}