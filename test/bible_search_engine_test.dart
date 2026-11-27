import 'package:flutter_test/flutter_test.dart';
import 'package:yhwh/classes/BibleSearchEngine.dart';

void main() {
  group('BibleSearchEngine Study Guides & Search', () {
    test('packStudyRef y unpackEndVerse preservan rangos de versículos', () {
      final int single = BibleSearchEngine.packStudyRef(43, 3, 16);
      expect(BibleSearchEngine.unpackBook(single), 43);
      expect(BibleSearchEngine.unpackChapter(single), 3);
      expect(BibleSearchEngine.unpackVerse(single), 16);
      expect(BibleSearchEngine.unpackEndVerse(single), 16);

      final int range = BibleSearchEngine.packStudyRef(50, 4, 6, 7);
      expect(BibleSearchEngine.unpackBook(range), 50);
      expect(BibleSearchEngine.unpackChapter(range), 4);
      expect(BibleSearchEngine.unpackVerse(range), 6);
      expect(BibleSearchEngine.unpackEndVerse(range), 7);
    });

    test('Inicializa enciclopedia de estudios completa, sin recortes y con rangos', () async {
      final engine = BibleSearchEngine.instance;
      await engine.ensureInitialized();
      expect(engine.isReady, isTrue);

      final allGuides = engine.getAllStudyGuides();
      expect(allGuides.length, 3066);

      final ansiedad = engine.getStudyGuideByTitleOrKey('ansiedad');
      expect(ansiedad, isNotNull);
      expect(ansiedad!.title, 'Ansiedad');
      expect(ansiedad.definition.isNotEmpty, isTrue);
      expect(ansiedad.definition.endsWith('...'), isFalse);
      expect(
        ansiedad.sections.map((s) => s.heading),
        containsAll(['Naturaleza de la ansiedad', 'Remedio para la ansiedad']),
      );

      final remedio = ansiedad.sections
          .firstWhere((s) => s.heading == 'Remedio para la ansiedad');
      final hasFlpRange = remedio.items.any((it) => it.verses.any(
            (v) => v[0] == 50 && v[1] == 4 && v[2] == 6 && v[3] == 7,
          ));
      expect(hasFlpRange, isTrue);

      final noteFlp = engine.getVerseStudyNoteRange(50, 4, 6, 7);
      expect(noteFlp, isNotNull);
      expect(noteFlp!.contains('Diario Vivir') || noteFlp.contains('MacArthur'), isTrue);

      final byExactPreocupacion = engine.searchStudyGuides('preocupacion', limit: 1);
      expect(byExactPreocupacion.isNotEmpty, isTrue);
      expect(byExactPreocupacion.first.title, 'Preocupación');

      final byAliasNervios = engine.searchStudyGuides('nervios', limit: 1);
      expect(byAliasNervios.isNotEmpty, isTrue);
      expect(byAliasNervios.first.title, 'Ansiedad');

      for (final topic in ['perdon', 'fe', 'matrimonio', 'oracion']) {
        final g = engine.getStudyGuideByTitleOrKey(topic);
        expect(g, isNotNull, reason: 'Missing study guide: $topic');
        expect(g!.definition.isNotEmpty, isTrue);
        expect(g.definition.endsWith('...'), isFalse,
            reason: 'Definition ends with ellipsis for $topic');
      }

      final refSearch = engine.search('juan 3:16', limit: 5);
      expect(refSearch.isNotEmpty, isTrue);
      expect(refSearch.first.book, 43);
      expect(refSearch.first.chapter, 3);
      expect(refSearch.first.verse, 16);
    });
  });
}
