import 'package:flutter_test/flutter_test.dart';
import 'package:yhwh/classes/StudyAssetsRepository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StudyAssetsRepository Paso 1 (10 módulos completos en assets/study/)', () {
    test('Introducciones de los 66 libros ("Capítulo 0") completas y sin HTML crudo', () async {
      final repo = StudyAssetsRepository.instance;
      for (int b = 1; b <= 66; b++) {
        final intros = await repo.loadBookIntros(b);
        expect(intros.isNotEmpty, isTrue, reason: 'Libro $b sin introducción');
        for (final src in intros) {
          expect(src.richText.contains('<p>'), isFalse);
          expect(src.richText.contains('\\par'), isFalse);
        }
      }

      final romIntros = await repo.loadBookIntros(45);
      expect(
        romIntros.map((s) => s.shortLabel),
        containsAll(['Diario Vivir', 'MacArthur', 'Plenitud', 'Matthew H.', 'Wiersbe']),
      );
    });

    test('Comentarios por libro completos: Génesis 1:1, Romanos 1:1, Salmo 23:1, Filipenses 4:6', () async {
      final repo = StudyAssetsRepository.instance;

      final gn = await repo.loadBookCommentaries(1);
      expect(gn.hasVerseCommentary(1, 1), isTrue);
      final gn11 = gn.getVerseCommentaries(1, 1);
      expect(
        gn11.map((c) => c.shortLabel),
        ['Matthew H.', 'MacArthur', 'Diario Vivir', 'Plenitud', 'Ryrie', 'Wiersbe'],
      );

      final rom = await repo.loadBookCommentaries(45);
      final rom11 = rom.getVerseCommentaries(1, 1);
      final macRom11 = rom11.firstWhere((c) => c.sourceId == 'ma');
      expect(macRom11.richText.contains('Doulos') || macRom11.richText.contains('siervo'), isTrue);
      expect(rom11.map((c) => c.shortLabel), containsAll(['Matthew H.', 'MacArthur', 'Diario Vivir', 'Plenitud', 'Ryrie']));

      final sal = await repo.loadBookCommentaries(19);
      expect(sal.hasVerseCommentary(23, 1), isTrue);
      final sal231 = sal.getVerseCommentaries(23, 1);
      expect(sal231.any((c) => c.sourceId == 'mh'), isTrue);

      final flp = await repo.loadBookCommentaries(50);
      final flp46 = flp.getVerseCommentaries(4, 6);
      expect(flp46.any((c) => c.sourceId == 'ma' && c.richText.contains('afanosos')), isTrue);
      expect(flp46.any((c) => c.sourceId == 'dv'), isTrue);
      expect(flp46.any((c) => c.sourceId == 'pl'), isTrue);
    });

    test('Estudios por Temas completos sin recortes (LBLA 2000 + CFME)', () async {
      final repo = StudyAssetsRepository.instance;
      final topics = await repo.loadAllTopics();
      expect(topics.length, greaterThan(3000));

      final oracion = await repo.getTopicByKeyOrTitle('oración');
      expect(oracion, isNotNull);
      expect(oracion!.sections.length, greaterThan(20));
      expect(oracion.totalPassagesCount, greaterThan(500));

      final ansiedad = await repo.getTopicByKeyOrTitle('nervios');
      expect(ansiedad, isNotNull);
      expect(ansiedad!.title, 'Ansiedad');
      expect(ansiedad.totalPassagesCount, greaterThan(60));
    });

    test('Diccionario Bíblico completo (NDBI Vila-Escuain + Vine AT/NT limpio)', () async {
      final repo = StudyAssetsRepository.instance;
      final dict = await repo.loadAllDictionaryEntries();
      expect(dict.length, greaterThan(5500));

      final fe = await repo.getDictionaryByKeyOrTitle('Fe');
      expect(fe, isNotNull);
      expect(fe!.sources.any((s) => s.id == 'ndbi' && s.richText.length > 4000), isTrue);
      expect(fe.sources.any((s) => s.id == 'vnt' && s.richText.contains('πίστις')), isTrue);

      final abominacion = await repo.getDictionaryByKeyOrTitle('Abominación');
      expect(abominacion, isNotNull);
      expect(abominacion!.sources.any((s) => s.id == 'vat' && s.richText.contains('H8441')), isTrue);
      expect(abominacion.sources.any((s) => s.richText.contains('hb;[e')), isFalse);
    });
  });
}
