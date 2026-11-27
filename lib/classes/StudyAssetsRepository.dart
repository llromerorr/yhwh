import 'dart:convert';
import 'dart:io';

import 'package:diacritic/diacritic.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Fuente individual dentro de la Introducción al Libro ("Capítulo 0").
class BookIntroSource {
  final String id;
  final String shortLabel;
  final String fullName;
  final String richText;

  const BookIntroSource({
    required this.id,
    required this.shortLabel,
    required this.fullName,
    required this.richText,
  });
}

/// Bloque de comentario bíblico para un versículo o rango dentro de un capítulo.
class VerseCommentaryEntry {
  final String sourceId;
  final String shortLabel;
  final String fullName;
  final int verseFrom;
  final int verseTo;
  final String richText;
  final bool isChapterOverview;

  const VerseCommentaryEntry({
    required this.sourceId,
    required this.shortLabel,
    required this.fullName,
    required this.verseFrom,
    required this.verseTo,
    required this.richText,
    this.isChapterOverview = false,
  });
}

class _RawCommentaryBlock {
  final int v1;
  final int v2;
  final String t;

  const _RawCommentaryBlock({
    required this.v1,
    required this.v2,
    required this.t,
  });
}

/// Comentarios completos de un libro bíblico (cargado bajo demanda desde assets/study/comm/bXX.json.gz).
class BookCommentaryBundle {
  final int book;
  // chapter -> sourceId -> lista de bloques
  final Map<int, Map<String, List<_RawCommentaryBlock>>> _chapters;

  const BookCommentaryBundle({
    required this.book,
    required Map<int, Map<String, List<_RawCommentaryBlock>>> chapters,
  }) : _chapters = chapters;

  static const List<String> sourceOrder = ['ma', 'mh', 'dv', 'pl', 'ry', 'wi'];

  static String shortLabelForSource(String id) {
    switch (id) {
      case 'mh':
        return 'Matthew H.';
      case 'ma':
        return 'MacArthur';
      case 'dv':
        return 'Diario Vivir';
      case 'pl':
        return 'Plenitud';
      case 'ry':
        return 'Ryrie';
      case 'wi':
        return 'Wiersbe';
      default:
        return id;
    }
  }

  static String fullNameForSource(String id) {
    switch (id) {
      case 'mh':
        return 'Comentario de Matthew Henry';
      case 'ma':
        return 'Biblia de Estudio MacArthur';
      case 'dv':
        return 'Biblia del Diario Vivir';
      case 'pl':
        return 'Biblia de Estudio Plenitud';
      case 'ry':
        return 'Biblia de Estudio Ryrie';
      case 'wi':
        return 'Bosquejos de Warren Wiersbe';
      default:
        return id;
    }
  }

  /// Devuelve `true` si el versículo debe mostrar el indicador de librito:
  /// - Tiene comentario específico (`v1 > 0` cubriendo `verse`) en alguna fuente, o
  /// - Es el versículo 1 y alguna fuente aporta resumen/bosquejo del capítulo (`v1 == 0`).
  bool hasVerseCommentary(int chapter, int verse) {
    final chMap = _chapters[chapter];
    if (chMap == null || chMap.isEmpty) return false;
    for (final sid in sourceOrder) {
      final list = chMap[sid];
      if (list == null || list.isEmpty) continue;
      for (final block in list) {
        if (block.v1 > 0 && verse >= block.v1 && verse <= block.v2) {
          return true;
        }
        if (verse == 1 && block.v1 == 0 && block.t.isNotEmpty) {
          return true;
        }
      }
    }
    return false;
  }

  /// Retorna la lista ordenada de comentarios disponibles para `(chapter, verse)` sin duplicar ni truncar.
  List<VerseCommentaryEntry> getVerseCommentaries(int chapter, int verse) {
    final chMap = _chapters[chapter];
    if (chMap == null || chMap.isEmpty) return const [];

    final List<VerseCommentaryEntry> result = [];
    for (final sid in sourceOrder) {
      final list = chMap[sid];
      if (list == null || list.isEmpty) continue;

      final List<_RawCommentaryBlock> specificHits = [];
      final List<_RawCommentaryBlock> overviewHits = [];
      bool sourceHasSpecificInChapter = false;

      for (final block in list) {
        if (block.v1 > 0) {
          sourceHasSpecificInChapter = true;
          if (verse >= block.v1 && verse <= block.v2) {
            specificHits.add(block);
          }
        } else if (block.t.isNotEmpty) {
          overviewHits.add(block);
        }
      }

      if (specificHits.isNotEmpty) {
        final String merged = specificHits.map((e) => e.t).join('\n\n');
        int minV = specificHits.first.v1;
        int maxV = specificHits.first.v2;
        for (final hit in specificHits) {
          if (hit.v1 < minV) minV = hit.v1;
          if (hit.v2 > maxV) maxV = hit.v2;
        }
        result.add(
          VerseCommentaryEntry(
            sourceId: sid,
            shortLabel: shortLabelForSource(sid),
            fullName: fullNameForSource(sid),
            verseFrom: minV,
            verseTo: maxV,
            richText: merged,
            isChapterOverview: false,
          ),
        );
      } else if (overviewHits.isNotEmpty &&
          (!sourceHasSpecificInChapter || verse == 1)) {
        final String merged = overviewHits.map((e) => e.t).join('\n\n');
        result.add(
          VerseCommentaryEntry(
            sourceId: sid,
            shortLabel: shortLabelForSource(sid),
            fullName: fullNameForSource(sid),
            verseFrom: 0,
            verseTo: 0,
            richText: merged,
            isChapterOverview: true,
          ),
        );
      }
    }
    return result;
  }
}

/// Punto de estudio temático con sus citas bíblicas completas `[book, chapter, vFrom, vTo]`.
class StudyTopicPoint {
  final String pointTitle;
  final List<List<int>> refs;

  const StudyTopicPoint({
    required this.pointTitle,
    required this.refs,
  });
}

/// Sección completa dentro de un Estudio por Temas.
class StudyTopicSection {
  final String heading;
  final List<StudyTopicPoint> items;

  const StudyTopicSection({
    required this.heading,
    required this.items,
  });
}

/// Estudio Temático completo (LBLA 2000 + CFME) sin recortes.
class StudyTopicEntry {
  final String key;
  final String title;
  final List<String> aliases;
  final String sourceLabel;
  final String definition;
  final List<StudyTopicSection> sections;
  final List<String> relatedTopics;

  const StudyTopicEntry({
    required this.key,
    required this.title,
    required this.aliases,
    required this.sourceLabel,
    required this.definition,
    required this.sections,
    required this.relatedTopics,
  });

  int get totalPassagesCount {
    int count = 0;
    for (final sec in sections) {
      for (final item in sec.items) {
        count += item.refs.length;
      }
    }
    return count;
  }
}

/// Bloque por fuente dentro de una entrada del Diccionario Bíblico.
class DictionarySourceText {
  final String id; // 'ndbi', 'vat', 'vnt'
  final String name;
  final String richText;

  const DictionarySourceText({
    required this.id,
    required this.name,
    required this.richText,
  });
}

/// Artículo completo de Diccionario Bíblico (Vila-Escuain NDBI + Vine AT/NT).
class DictionaryArticle {
  final String key;
  final String title;
  final String letter;
  final List<DictionarySourceText> sources;

  const DictionaryArticle({
    required this.key,
    required this.title,
    required this.letter,
    required this.sources,
  });
}

Map<String, dynamic> _decodeGzipJsonMap(Uint8List gzBytes) {
  final decompressed = gzip.decode(gzBytes);
  final jsonStr = utf8.decode(decompressed);
  return jsonDecode(jsonStr) as Map<String, dynamic>;
}

/// Repositorio central bajo demanda de los 10 módulos completos en `assets/study/`.
class StudyAssetsRepository {
  StudyAssetsRepository._();
  static final StudyAssetsRepository instance = StudyAssetsRepository._();

  final Map<int, BookCommentaryBundle> _bookCommCache = {};
  final Map<int, Future<BookCommentaryBundle>> _bookCommInFlight = {};

  Map<int, List<BookIntroSource>>? _bookIntrosCache;
  Future<Map<int, List<BookIntroSource>>>? _bookIntrosInFlight;

  List<StudyTopicEntry>? _topicsCache;
  Map<String, StudyTopicEntry>? _topicsByKey;
  Future<List<StudyTopicEntry>>? _topicsInFlight;

  List<DictionaryArticle>? _dictCache;
  Map<String, DictionaryArticle>? _dictByKey;
  Future<List<DictionaryArticle>>? _dictInFlight;

  static String normalizeQuery(String raw) {
    final noAccents = removeDiacritics(raw.toLowerCase());
    return noAccents
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<Map<String, dynamic>> _loadGzipAsset(String assetPath) async {
    final byteData = await rootBundle.load(assetPath);
    final bytes = byteData.buffer.asUint8List(
      byteData.offsetInBytes,
      byteData.lengthInBytes,
    );
    return compute(_decodeGzipJsonMap, bytes);
  }

  BookCommentaryBundle? getCachedBookCommentaries(int book) =>
      _bookCommCache[book];

  /// Carga los comentarios completos del libro `1..66` desde `assets/study/comm/bXX.json.gz`.
  Future<BookCommentaryBundle> loadBookCommentaries(int book) {
    final cached = _bookCommCache[book];
    if (cached != null) return Future.value(cached);
    final pending = _bookCommInFlight[book];
    if (pending != null) return pending;

    final String bookStr = book.toString().padLeft(2, '0');
    final future = _loadGzipAsset('assets/study/comm/b$bookStr.json.gz').then(
      (raw) {
        final Map<int, Map<String, List<_RawCommentaryBlock>>> chapters = {};
        final chRaw = raw['ch'] as Map<String, dynamic>? ?? const {};
        chRaw.forEach((chKey, srcVal) {
          final int? chapNum = int.tryParse(chKey);
          if (chapNum == null || srcVal is! Map<String, dynamic>) return;
          final Map<String, List<_RawCommentaryBlock>> srcMap = {};
          srcVal.forEach((sid, listVal) {
            if (listVal is! List) return;
            final blocks = <_RawCommentaryBlock>[];
            for (final item in listVal) {
              if (item is Map<String, dynamic>) {
                blocks.add(
                  _RawCommentaryBlock(
                    v1: (item['v1'] as num?)?.toInt() ?? 0,
                    v2: (item['v2'] as num?)?.toInt() ?? 0,
                    t: item['t']?.toString() ?? '',
                  ),
                );
              }
            }
            if (blocks.isNotEmpty) {
              srcMap[sid] = blocks;
            }
          });
          if (srcMap.isNotEmpty) {
            chapters[chapNum] = srcMap;
          }
        });
        final bundle = BookCommentaryBundle(book: book, chapters: chapters);
        _bookCommCache[book] = bundle;
        _bookCommInFlight.remove(book);
        return bundle;
      },
      onError: (Object err, StackTrace st) {
        _bookCommInFlight.remove(book);
        return Future<BookCommentaryBundle>.error(err, st);
      },
    );
    _bookCommInFlight[book] = future;
    return future;
  }

  /// Carga la introducción completa del libro ("Capítulo 0") desde `assets/study/book_intros.json.gz`.
  Future<List<BookIntroSource>> loadBookIntros(int book) async {
    if (_bookIntrosCache == null) {
      _bookIntrosInFlight ??=
          _loadGzipAsset('assets/study/book_intros.json.gz').then((raw) {
        final Map<int, List<BookIntroSource>> parsed = {};
        raw.forEach((bookKey, val) {
          final int? bNum = int.tryParse(bookKey);
          if (bNum == null || val is! List) return;
          final list = <BookIntroSource>[];
          for (final item in val) {
            if (item is Map<String, dynamic>) {
              final String id = item['id']?.toString() ?? '';
              list.add(
                BookIntroSource(
                  id: id,
                  shortLabel: BookCommentaryBundle.shortLabelForSource(id),
                  fullName: BookCommentaryBundle.fullNameForSource(id),
                  richText: item['t']?.toString() ?? '',
                ),
              );
            }
          }
          list.sort((a, b) {
            final int ia = BookCommentaryBundle.sourceOrder.indexOf(a.id);
            final int ib = BookCommentaryBundle.sourceOrder.indexOf(b.id);
            return (ia < 0 ? 99 : ia).compareTo(ib < 0 ? 99 : ib);
          });
          parsed[bNum] = list;
        });
        _bookIntrosCache = parsed;
        _bookIntrosInFlight = null;
        return parsed;
      });
      await _bookIntrosInFlight;
    }
    return _bookIntrosCache?[book] ?? const [];
  }

  /// Carga todos los Estudios por Temas completos desde `assets/study/topics_full.json.gz`.
  Future<List<StudyTopicEntry>> loadAllTopics() async {
    if (_topicsCache != null) return _topicsCache!;
    if (_topicsInFlight != null) return _topicsInFlight!;

    _topicsInFlight = _loadGzipAsset('assets/study/topics_full.json.gz').then(
      (raw) {
        final rawList = raw['topics'] as List<dynamic>? ?? const [];
        final List<StudyTopicEntry> topics = [];
        final Map<String, StudyTopicEntry> byKey = {};

        for (final item in rawList) {
          if (item is! Map<String, dynamic>) continue;
          final rawSections = item['s'] as List<dynamic>? ?? const [];
          final List<StudyTopicSection> sections = [];
          for (final secObj in rawSections) {
            if (secObj is! Map<String, dynamic>) continue;
            final rawItems = secObj['i'] as List<dynamic>? ?? const [];
            final List<StudyTopicPoint> points = [];
            for (final ptObj in rawItems) {
              if (ptObj is! Map<String, dynamic>) continue;
              final rawRefs = ptObj['r'] as List<dynamic>? ?? const [];
              final List<List<int>> refs = [];
              for (final rItem in rawRefs) {
                if (rItem is List && rItem.length >= 3) {
                  final b = (rItem[0] as num).toInt();
                  final c = (rItem[1] as num).toInt();
                  final v1 = (rItem[2] as num).toInt();
                  final v2 = rItem.length >= 4 ? (rItem[3] as num).toInt() : v1;
                  refs.add([b, c, v1, v2]);
                }
              }
              if (refs.isNotEmpty) {
                points.add(
                  StudyTopicPoint(
                    pointTitle: ptObj['p']?.toString() ?? '',
                    refs: refs,
                  ),
                );
              }
            }
            if (points.isNotEmpty) {
              sections.add(
                StudyTopicSection(
                  heading: secObj['h']?.toString() ?? '',
                  items: points,
                ),
              );
            }
          }
          if (sections.isEmpty) continue;

          final entry = StudyTopicEntry(
            key: item['k']?.toString() ?? '',
            title: item['t']?.toString() ?? '',
            aliases: (item['a'] as List<dynamic>? ?? const [])
                .map((e) => e.toString())
                .toList(),
            sourceLabel: item['src']?.toString() ?? '',
            definition: item['d']?.toString() ?? '',
            sections: sections,
            relatedTopics: (item['rel'] as List<dynamic>? ?? const [])
                .map((e) => e.toString())
                .toList(),
          );
          topics.add(entry);
          if (entry.key.isNotEmpty) {
            byKey[entry.key] = entry;
          }
        }
        _topicsCache = topics;
        _topicsByKey = byKey;
        _topicsInFlight = null;
        return topics;
      },
    );
    return _topicsInFlight!;
  }

  Future<StudyTopicEntry?> getTopicByKeyOrTitle(String query) async {
    final all = await loadAllTopics();
    final norm = normalizeQuery(query);
    if (norm.isEmpty) return null;
    final exact = _topicsByKey?[norm];
    if (exact != null) return exact;
    for (final entry in all) {
      if (entry.aliases.contains(norm)) return entry;
    }
    return null;
  }

  Future<List<StudyTopicEntry>> searchTopics(
    String rawQuery, {
    int limit = 30,
  }) async {
    final all = await loadAllTopics();
    final norm = normalizeQuery(rawQuery);
    if (norm.isEmpty) return const [];
    final tokens = norm.split(' ').where((t) => t.length >= 2).toList();
    final List<({StudyTopicEntry entry, int score})> scored = [];

    for (final entry in all) {
      int score = 0;
      if (entry.key == norm) {
        score = 1000;
      } else if (entry.aliases.contains(norm)) {
        score = 900;
      } else if (entry.key.startsWith(norm)) {
        score = 720 - (entry.key.length - norm.length).clamp(0, 120);
      } else if (entry.aliases.any((a) => a.startsWith(norm))) {
        score = 620;
      } else if (entry.key.contains(norm)) {
        score = 480;
      } else if (tokens.length >= 2 &&
          tokens.every((tok) =>
              entry.key.contains(tok) ||
              entry.aliases.any((a) => a.contains(tok)))) {
        score = 380;
      }
      if (score > 0) {
        scored.add((entry: entry, score: score));
      }
    }
    scored.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      if (cmp != 0) return cmp;
      return a.entry.title.compareTo(b.entry.title);
    });
    return scored.take(limit).map((e) => e.entry).toList();
  }

  /// Carga todo el Diccionario Bíblico completo (Vila-Escuain + Vine AT/NT) desde `assets/study/dict_full.json.gz`.
  Future<List<DictionaryArticle>> loadAllDictionaryEntries() async {
    if (_dictCache != null) return _dictCache!;
    if (_dictInFlight != null) return _dictInFlight!;

    _dictInFlight = _loadGzipAsset('assets/study/dict_full.json.gz').then(
      (raw) {
        final rawList = raw['entries'] as List<dynamic>? ?? const [];
        final List<DictionaryArticle> articles = [];
        final Map<String, DictionaryArticle> byKey = {};

        for (final item in rawList) {
          if (item is! Map<String, dynamic>) continue;
          final rawSrcs = item['srcs'] as List<dynamic>? ?? const [];
          final List<DictionarySourceText> srcs = [];
          for (final sObj in rawSrcs) {
            if (sObj is! Map<String, dynamic>) continue;
            final body = sObj['b']?.toString() ?? '';
            if (body.isEmpty) continue;
            srcs.add(
              DictionarySourceText(
                id: sObj['id']?.toString() ?? '',
                name: sObj['name']?.toString() ?? '',
                richText: body,
              ),
            );
          }
          if (srcs.isEmpty) continue;

          final entry = DictionaryArticle(
            key: item['k']?.toString() ?? '',
            title: item['t']?.toString() ?? '',
            letter: item['l']?.toString() ?? '#',
            sources: srcs,
          );
          articles.add(entry);
          if (entry.key.isNotEmpty) {
            byKey[entry.key] = entry;
          }
        }
        _dictCache = articles;
        _dictByKey = byKey;
        _dictInFlight = null;
        return articles;
      },
    );
    return _dictInFlight!;
  }

  Future<DictionaryArticle?> getDictionaryByKeyOrTitle(String query) async {
    await loadAllDictionaryEntries();
    final norm = normalizeQuery(query);
    if (norm.isEmpty) return null;
    return _dictByKey?[norm];
  }

  Future<List<DictionaryArticle>> searchDictionary(
    String rawQuery, {
    int limit = 40,
  }) async {
    final all = await loadAllDictionaryEntries();
    final norm = normalizeQuery(rawQuery);
    if (norm.isEmpty) return const [];
    final tokens = norm.split(' ').where((t) => t.length >= 2).toList();
    final List<({DictionaryArticle entry, int score})> scored = [];

    for (final entry in all) {
      int score = 0;
      if (entry.key == norm) {
        score = 1000;
      } else if (entry.key.startsWith(norm)) {
        score = 760 - (entry.key.length - norm.length).clamp(0, 140);
      } else if (entry.key.contains(' $norm') || entry.key.contains(norm)) {
        score = 520;
      } else if (tokens.length >= 2 &&
          tokens.every((tok) => entry.key.contains(tok))) {
        score = 380;
      }
      if (score > 0) {
        scored.add((entry: entry, score: score));
      }
    }
    scored.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      if (cmp != 0) return cmp;
      return a.entry.title.compareTo(b.entry.title);
    });
    return scored.take(limit).map((e) => e.entry).toList();
  }
}
