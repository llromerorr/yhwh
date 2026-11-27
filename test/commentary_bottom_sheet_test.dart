import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:yhwh/classes/StudyAssetsRepository.dart';
import 'package:yhwh/controllers/BiblePageController.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/widgets/CommentaryBottomSheet.dart';

class _TestBibleController extends BiblePageController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _TestReadPrefs extends ReadPreferencesController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late final Directory tempStorageDir;

  setUpAll(() async {
    tempStorageDir = Directory.systemTemp.createTempSync('yhwh_test_storage_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async => tempStorageDir.path,
    );
    await GetStorage.init();
  });

  tearDownAll(() {
    try {
      if (tempStorageDir.existsSync()) {
        tempStorageDir.deleteSync(recursive: true);
      }
    } catch (_) {}
  });

  setUp(() {
    Get.reset();
    Get.put<BiblePageController>(_TestBibleController());
    Get.put<ReadPreferencesController>(_TestReadPrefs());
  });

  tearDown(() {
    Get.reset();
  });

  List<VerseCommentaryEntry> sampleEntries() => const [
        VerseCommentaryEntry(
          sourceId: 'ma',
          shortLabel: 'MacArthur',
          fullName: 'Biblia de Estudio MacArthur',
          verseFrom: 1,
          verseTo: 1,
          richText: '[[B:52:5:16:16|1 Ts 5:16]] Véase este versículo breve.',
          isChapterOverview: false,
        ),
        VerseCommentaryEntry(
          sourceId: 'mh',
          shortLabel: 'Matthew H.',
          fullName: 'Comentario Matthew Henry',
          verseFrom: 1,
          verseTo: 1,
          richText: 'Otro comentario.',
          isChapterOverview: false,
        ),
      ];

  Future<void> openSheetAndTapInlineVerse(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                CommentaryBottomSheet.show(
                  context: context,
                  verseReferenceTitle: 'Génesis 1:1',
                  commentaries: sampleEntries(),
                  onNavigate: (_, __, ___) {},
                  onDismissed: () {},
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // Tap inline Bible reference inside MacArthur commentary
    final richFinder = find.descendant(
      of: find.byType(CommentaryBottomSheet),
      matching: find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().contains('1 Ts 5:16'),
      ),
    );
    final box = tester.getRect(richFinder.first);
    await tester.tapAt(Offset(box.left + 20, box.top + 8));
    await tester.pumpAndSettle();
  }

  testWidgets('tap outside closes sheet when inline verse is open',
      (tester) async {
    await openSheetAndTapInlineVerse(tester);
    expect(find.byTooltip('Volver al comentario'), findsOneWidget);

    // Tapping empty space inside the sheet keeps it open
    await tester.tapAt(const Offset(200, 770));
    await tester.pumpAndSettle();
    expect(find.byType(CommentaryBottomSheet), findsOneWidget);

    // Tap well above the sheet closes the entire panel
    await tester.tapAt(const Offset(200, 60));
    await tester.pumpAndSettle();

    expect(find.byType(CommentaryBottomSheet), findsNothing);
  });

  testWidgets('drag empty space below short verse closes sheet', (tester) async {
    await openSheetAndTapInlineVerse(tester);
    expect(find.byTooltip('Volver al comentario'), findsOneWidget);

    // Slow drag downward starting in empty area well below the 1-line verse
    await tester.dragFrom(const Offset(200, 760), const Offset(0, 180));
    await tester.pumpAndSettle();

    expect(find.byType(CommentaryBottomSheet), findsNothing);
  });

  testWidgets('drag top handle downward closes sheet when inline verse is open',
      (tester) async {
    await openSheetAndTapInlineVerse(tester);
    expect(find.byTooltip('Volver al comentario'), findsOneWidget);

    final sheetTop = tester.getTopLeft(find.byType(CommentaryBottomSheet)).dy;
    await tester.flingFrom(
      Offset(200, sheetTop + 12),
      const Offset(0, 220),
      1200,
    );
    await tester.pumpAndSettle();

    expect(find.byType(CommentaryBottomSheet), findsNothing);
  });

  testWidgets('top-left back button returns to commentary without closing sheet',
      (tester) async {
    await openSheetAndTapInlineVerse(tester);
    expect(find.byTooltip('Volver al comentario'), findsOneWidget);

    await tester.tap(find.byTooltip('Volver al comentario'));
    await tester.pumpAndSettle();

    expect(find.byType(CommentaryBottomSheet), findsOneWidget);
    expect(find.byTooltip('Cerrar'), findsOneWidget);
  });
}
