import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:yhwh/controllers/BiblePageController.dart';
import 'package:yhwh/models/highlighterItem.dart';
import 'package:yhwh/models/highlighterOrderItem.dart';

class HighlighterPageController extends GetxController {
  LazyBox? highlighterBox;
  LazyBox? highlighterOrderBox;
  final int lazyListAddMoreItemCount = 20;
  List<HighlighterItem> data = [];

  Future<void> _ensureBoxesOpen() async {
    highlighterBox ??= Hive.isBoxOpen('highlighterBox')
        ? Hive.lazyBox('highlighterBox')
        : await Hive.openLazyBox('highlighterBox');
    highlighterOrderBox ??= Hive.isBoxOpen('highlighterOrderBox')
        ? Hive.lazyBox('highlighterOrderBox')
        : await Hive.openLazyBox('highlighterOrderBox');
  }

  @override
  void onInit() async {
    await _ensureBoxesOpen();
    super.onInit();
  }

  @override
  void onReady() async {
    await _ensureBoxesOpen();
    await lazyAddMoreData();
    super.onReady();
  }

  Future<void> refreshData() async {
    await _ensureBoxesOpen();
    final int targetCount = data.length > lazyListAddMoreItemCount
        ? data.length
        : lazyListAddMoreItemCount;
    final int totalCount = highlighterOrderBox!.length;
    final int loadCount = limitNumber(targetCount, totalCount);

    final List<HighlighterItem> refreshed = [];
    for (int i = 0; i < loadCount; i++) {
      final HighlighterOrderItem? highlighterOrderItem =
          await highlighterOrderBox!.getAt(totalCount - 1 - i);
      if (highlighterOrderItem == null) continue;

      final Map? contentChapterList = await highlighterBox!
          .get('${highlighterOrderItem.book}:${highlighterOrderItem.chapter}');
      if (contentChapterList != null &&
          contentChapterList[highlighterOrderItem.id] != null) {
        refreshed.add(contentChapterList[highlighterOrderItem.id]);
      }
    }

    data = refreshed;
    update();
  }

  Future<void> lazyAddMoreData() async {
    await _ensureBoxesOpen();
    if (data.length < highlighterOrderBox!.length) {
      int initialLength = data.length;
      final int totalCount = highlighterOrderBox!.length;

      for (int i = initialLength;
          i < limitNumber(initialLength + lazyListAddMoreItemCount, totalCount);
          i++) {
        HighlighterOrderItem? highlighterOrderItem =
            await highlighterOrderBox!.getAt(totalCount - 1 - i);
        if (highlighterOrderItem == null) continue;

        Map? contentChapterList = await highlighterBox!.get(
            '${highlighterOrderItem.book}:${highlighterOrderItem.chapter}');
        if (contentChapterList != null &&
            contentChapterList[highlighterOrderItem.id] != null) {
          data.add(contentChapterList[highlighterOrderItem.id]);
        }
      }

      update();
    }
  }

  void removeToList() {
    update();
  }

  void clearList() async {
    await _ensureBoxesOpen();
    data.clear();
    await highlighterBox!.clear();
    await highlighterOrderBox!.clear();

    BiblePageController biblePageController = Get.find();
    await biblePageController.updateVerseList();
    biblePageController.update();

    update();
  }

  int limitNumber(int number, int limit) => number <= limit ? number : limit;
}