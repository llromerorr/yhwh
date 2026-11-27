import 'package:diacritic/diacritic.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:scroll_to_index/scroll_to_index.dart';
import 'package:yhwh/classes/BibleSearchEngine.dart';
import 'package:yhwh/classes/ColorPalette.dart';
import 'package:yhwh/controllers/BiblePageController.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/controllers/ReferencesPageController.dart';
import 'package:yhwh/data/Define.dart';
import 'package:yhwh/data/valuesOfBooks.dart';

class ReferencesPage extends StatelessWidget {
  const ReferencesPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color indicatorColor = Theme.of(context).indicatorColor;
    final Color canvasColor = Theme.of(context).canvasColor;
    final ColorPalette? palette = Theme.of(context).extension<ColorPalette>();
    final Color accentColor = isDark
        ? (palette?.referenceText ?? const Color(0xFFE5C064))
        : (palette?.referenceText ?? const Color(0xFFE36414));

    return GetBuilder<ReadPreferencesController>(
      init: ReadPreferencesController(),
      builder: (ReadPreferencesController readPrefs) {
        return GetBuilder<ReferencesPageController>(
          init: ReferencesPageController(),
          builder: (ReferencesPageController referencesPageController) {
            return GetBuilder<BiblePageController>(
              init: BiblePageController(),
              builder: (BiblePageController biblePageController) {
                // Escalabilidad tipográfica armónica (16 pt a 36 pt) para accesibilidad visual,
                // siguiendo el mismo sistema elástico de ReferenceBottomSheet.
                final double baseFontSize = readPrefs.currentFontSize;
                final String fontFamily = readPrefs.currentFontFamily;

                final double searchInputFontSize =
                    (baseFontSize * 0.82).clamp(15.5, 22.0);
                final double chipFontSize =
                    (baseFontSize * 0.72).clamp(13.0, 20.0);
                final double scopeBarHeight =
                    (chipFontSize * 2.75).clamp(48.0, 62.0);
                final double appBarToolbarHeight =
                    (searchInputFontSize * 2.85).clamp(56.0, 68.0);

                return MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.noScaling,
                  ),
                  child: Container(
                    color: canvasColor,
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).viewPadding.bottom,
                      ),
                      child: Scaffold(
                        backgroundColor: canvasColor,
                        appBar: AppBar(
                          toolbarHeight: appBarToolbarHeight,
                          backgroundColor: canvasColor,
                          scrolledUnderElevation: 0,
                          elevation: 0,
                          titleSpacing: 0,
                          leading: IconButton(
                            tooltip: 'Volver',
                            icon: Icon(Icons.arrow_back, color: indicatorColor),
                            onPressed: Get.back,
                          ),
                          title: Padding(
                            padding: const EdgeInsets.only(right: 14.0),
                            child: Container(
                              constraints: BoxConstraints(
                                minHeight: (searchInputFontSize * 2.35)
                                    .clamp(44.0, 56.0),
                              ),
                              alignment: Alignment.center,
                              decoration: ShapeDecoration(
                                color: indicatorColor.withValues(
                                  alpha: isDark ? 0.09 : 0.06,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(26),
                                  side: BorderSide(
                                    color: indicatorColor.withValues(
                                      alpha: isDark ? 0.16 : 0.12,
                                    ),
                                    width: 1.0,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const SizedBox(width: 14),
                                  Icon(
                                    Icons.search_rounded,
                                    size: (searchInputFontSize * 1.15)
                                        .clamp(19.0, 24.0),
                                    color:
                                        indicatorColor.withValues(alpha: 0.65),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: referencesPageController
                                          .textEditingController,
                                      focusNode: referencesPageController
                                          .searchFocusNode,
                                      onChanged: referencesPageController
                                          .searchTextFieldOnChange,
                                      onSubmitted: referencesPageController
                                          .searchTextFieldOnSubmitted,
                                      textInputAction: TextInputAction.search,
                                      autocorrect: false,
                                      cursorColor: indicatorColor,
                                      cursorRadius: const Radius.circular(8),
                                      style: TextStyle(
                                        fontFamily: fontFamily,
                                        fontSize: searchInputFontSize,
                                        color: indicatorColor,
                                      ),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        border: InputBorder.none,
                                        hintText: 'Cita o palabra clave...',
                                        hintStyle: TextStyle(
                                          fontFamily: fontFamily,
                                          fontSize:
                                              (searchInputFontSize * 0.94)
                                                  .clamp(14.5, 20.0),
                                          color: indicatorColor.withValues(
                                            alpha: 0.45,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (referencesPageController.isSearching)
                                    IconButton(
                                      tooltip: 'Limpiar',
                                      visualDensity: VisualDensity.compact,
                                      icon: Icon(
                                        Icons.close_rounded,
                                        size: (searchInputFontSize * 1.15)
                                            .clamp(19.0, 24.0),
                                        color: indicatorColor.withValues(
                                          alpha: 0.75,
                                        ),
                                      ),
                                      onPressed: referencesPageController
                                          .clearSearchTextField,
                                    )
                                  else
                                    const SizedBox(width: 8),
                                ],
                              ),
                            ),
                          ),
                          bottom: PreferredSize(
                            preferredSize: Size.fromHeight(scopeBarHeight),
                            child: referencesPageController.isSearching
                                ? _buildSearchScopeBar(
                                    context: context,
                                    ctrl: referencesPageController,
                                    bibleCtrl: biblePageController,
                                    indicatorColor: indicatorColor,
                                    canvasColor: canvasColor,
                                    isDark: isDark,
                                    fontFamily: fontFamily,
                                    chipFontSize: chipFontSize,
                                    barHeight: scopeBarHeight,
                                  )
                                : _buildColumnsHeader(
                                    context: context,
                                    indicatorColor: indicatorColor,
                                    canvasColor: canvasColor,
                                    fontFamily: fontFamily,
                                    baseFontSize: baseFontSize,
                                    barHeight: scopeBarHeight,
                                  ),
                          ),
                        ),
                        body: referencesPageController.isSearching
                            ? _buildSearchResultsBody(
                                context: context,
                                ctrl: referencesPageController,
                                indicatorColor: indicatorColor,
                                canvasColor: canvasColor,
                                accentColor: accentColor,
                                isDark: isDark,
                                baseFontSize: baseFontSize,
                                fontFamily: fontFamily,
                              )
                            : _buildSelectorColumnsBody(
                                context: context,
                                referencesPageController:
                                    referencesPageController,
                                biblePageController: biblePageController,
                                indicatorColor: indicatorColor,
                                canvasColor: canvasColor,
                                accentColor: accentColor,
                                isDark: isDark,
                                baseFontSize: baseFontSize,
                                fontFamily: fontFamily,
                              ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildColumnsHeader({
    required BuildContext context,
    required Color indicatorColor,
    required Color canvasColor,
    required String fontFamily,
    required double baseFontSize,
    required double barHeight,
  }) {
    final double headerFontSize = (baseFontSize * 0.85).clamp(16.0, 23.0);

    return Container(
      height: barHeight,
      decoration: BoxDecoration(
        color: canvasColor,
        border: Border(
          bottom: BorderSide(
            width: 1.2,
            color: indicatorColor.withValues(alpha: 0.25),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Libro',
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: fontFamily,
                      fontSize: headerFontSize,
                      fontWeight: FontWeight.bold,
                      color: indicatorColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Capítulo',
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: fontFamily,
                      fontSize: headerFontSize,
                      fontWeight: FontWeight.bold,
                      color: indicatorColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Verso',
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: fontFamily,
                      fontSize: headerFontSize,
                      fontWeight: FontWeight.bold,
                      color: indicatorColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchScopeBar({
    required BuildContext context,
    required ReferencesPageController ctrl,
    required BiblePageController bibleCtrl,
    required Color indicatorColor,
    required Color canvasColor,
    required bool isDark,
    required String fontFamily,
    required double chipFontSize,
    required double barHeight,
  }) {
    final String currentBookName =
        intToBook[bibleCtrl.bookNumber] ?? 'Libro actual';

    final List<MapEntry<SearchScopeFilter, String>> chips = [
      const MapEntry(SearchScopeFilter.all, 'Todo'),
      const MapEntry(SearchScopeFilter.newTestament, 'Nuevo T.'),
      const MapEntry(SearchScopeFilter.oldTestament, 'Antiguo T.'),
      MapEntry(SearchScopeFilter.currentBook, currentBookName),
    ];

    final double horizontalPad = (chipFontSize * 0.85).clamp(12.0, 20.0);

    return Container(
      height: barHeight,
      decoration: BoxDecoration(
        color: canvasColor,
        border: Border(
          bottom: BorderSide(
            width: 1.0,
            color: indicatorColor.withValues(alpha: 0.14),
          ),
        ),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final entry = chips[index];
          final bool selected = ctrl.scopeFilter == entry.key;

          return InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => ctrl.setScopeFilter(entry.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: EdgeInsets.symmetric(horizontal: horizontalPad),
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: selected
                    ? indicatorColor
                    : indicatorColor.withValues(alpha: isDark ? 0.08 : 0.06),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: BorderSide(
                    color: selected
                        ? indicatorColor
                        : indicatorColor.withValues(alpha: 0.15),
                    width: 0.9,
                  ),
                ),
              ),
              child: Text(
                entry.value,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: chipFontSize,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  color: selected
                      ? canvasColor
                      : indicatorColor.withValues(alpha: 0.85),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSelectorColumnsBody({
    required BuildContext context,
    required ReferencesPageController referencesPageController,
    required BiblePageController biblePageController,
    required Color indicatorColor,
    required Color canvasColor,
    required Color accentColor,
    required bool isDark,
    required double baseFontSize,
    required String fontFamily,
  }) {
    final double recentFontSize = (baseFontSize * 0.70).clamp(13.0, 19.0);
    final double recentBarHeight = (recentFontSize * 2.8).clamp(44.0, 56.0);
    final double columnItemFontSize = (baseFontSize * 0.88).clamp(17.0, 26.0);

    return Column(
      children: [
        if (referencesPageController.recentSearches.isNotEmpty)
          Container(
            height: recentBarHeight,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: indicatorColor.withValues(alpha: 0.10),
                  width: 0.8,
                ),
              ),
            ),
            child: Row(
              children: [
                const SizedBox(width: 12),
                Icon(
                  Icons.history_rounded,
                  size: (recentFontSize * 1.15).clamp(16.0, 22.0),
                  color: indicatorColor.withValues(alpha: 0.55),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    itemCount: referencesPageController.recentSearches.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (context, i) {
                      final String item =
                          referencesPageController.recentSearches[i];
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => referencesPageController
                            .applySuggestedOrRecentQuery(item),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: indicatorColor.withValues(
                              alpha: isDark ? 0.09 : 0.06,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                item,
                                maxLines: 1,
                                style: TextStyle(
                                  fontFamily: fontFamily,
                                  fontSize: recentFontSize,
                                  color: indicatorColor.withValues(
                                    alpha: 0.88,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: () => referencesPageController
                                    .removeRecentSearch(item),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: (recentFontSize * 1.05)
                                      .clamp(14.0, 19.0),
                                  color: indicatorColor.withValues(alpha: 0.45),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: Row(
            children: [
              Expanded(
                flex: 200,
                child: RawScrollbar(
                  controller:
                      referencesPageController.bookAutoScrollController,
                  thumbColor: indicatorColor.withValues(alpha: 0.4),
                  radius: const Radius.circular(30),
                  child: ListView.builder(
                    itemExtent: 60,
                    controller:
                        referencesPageController.bookAutoScrollController,
                    padding: const EdgeInsets.fromLTRB(6, 8, 0, 80),
                    itemBuilder: (context, index) {
                      final bool isSelected =
                          index == biblePageController.bookNumber - 1;
                      return AutoScrollTag(
                        key: ValueKey(index),
                        controller: referencesPageController
                            .bookAutoScrollController!,
                        index: index,
                        child: InkWell(
                          borderRadius: const BorderRadius.only(
                            topRight: Radius.circular(30),
                            bottomRight: Radius.circular(30),
                            bottomLeft: Radius.circular(6),
                            topLeft: Radius.circular(6),
                          ),
                          onTap: () {
                            biblePageController.setReference(index + 1, 1, 1);
                            referencesPageController.bookListOnSelect(index);
                            referencesPageController.chapterListOnSelect(1);
                            referencesPageController.verseListOnSelect(0);
                          },
                          child: Container(
                            padding: const EdgeInsets.only(left: 10, right: 10),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? indicatorColor
                                  : Colors.transparent,
                              borderRadius: const BorderRadius.only(
                                topRight: Radius.circular(30),
                                bottomRight: Radius.circular(30),
                                bottomLeft: Radius.circular(6),
                                topLeft: Radius.circular(6),
                              ),
                            ),
                            alignment: Alignment.centerLeft,
                            height: 60,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${intToBook[index + 1]}',
                                maxLines: 1,
                                style: TextStyle(
                                  fontFamily: fontFamily,
                                  color: isSelected
                                      ? canvasColor
                                      : indicatorColor,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: columnItemFontSize,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                    itemCount: 66,
                  ),
                ),
              ),
              Expanded(
                flex: 100,
                child: RawScrollbar(
                  controller:
                      referencesPageController.chapterAutoScrollController,
                  thumbColor: indicatorColor.withValues(alpha: 0.4),
                  radius: const Radius.circular(30),
                  child: ListView.builder(
                    itemExtent: 60,
                    controller:
                        referencesPageController.chapterAutoScrollController,
                    padding: const EdgeInsets.fromLTRB(0, 8, 0, 80),
                    itemBuilder: (context, index) {
                      final bool isIntroSlot = index == 0;
                      final bool isSelected =
                          index == biblePageController.chapterNumber;
                      return AutoScrollTag(
                        key: ValueKey(index),
                        controller: referencesPageController
                            .chapterAutoScrollController!,
                        index: index,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            if (isIntroSlot) {
                              biblePageController.openBookIntroduction(
                                biblePageController.bookNumber,
                              );
                              referencesPageController.chapterListOnSelect(0);
                              Get.back();
                              return;
                            }
                            biblePageController.setReference(
                              biblePageController.bookNumber,
                              index,
                              1,
                            );
                            referencesPageController.chapterListOnSelect(index);
                            referencesPageController.verseListOnSelect(0);
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? indicatorColor
                                  : Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            height: 60,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: isIntroSlot
                                ? Tooltip(
                                    message: 'Introducción al libro',
                                    child: Icon(
                                      Icons.menu_book_rounded,
                                      size: (columnItemFontSize * 0.96)
                                          .clamp(20.0, 28.0),
                                      color: isSelected
                                          ? canvasColor
                                          : accentColor,
                                    ),
                                  )
                                : FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '$index',
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontFamily: fontFamily,
                                        color: isSelected
                                            ? canvasColor
                                            : indicatorColor,
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        fontSize: columnItemFontSize,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      );
                    },
                    itemCount: 1 +
                        (valuesOfBooks[biblePageController.bookNumber - 1]
                                .length as int),
                  ),
                ),
              ),
              Expanded(
                flex: 100,
                child: biblePageController.chapterNumber <= 0
                    ? Center(
                        child: Icon(
                          Icons.auto_stories_rounded,
                          size: (columnItemFontSize * 1.1).clamp(22.0, 32.0),
                          color: indicatorColor.withValues(alpha: 0.25),
                        ),
                      )
                    : RawScrollbar(
                        controller:
                            referencesPageController.verseAutoScrollController,
                        thumbColor: indicatorColor.withValues(alpha: 0.4),
                        radius: const Radius.circular(30),
                        child: ListView.builder(
                          itemExtent: 60,
                          controller: referencesPageController
                              .verseAutoScrollController,
                          padding: const EdgeInsets.fromLTRB(0, 8, 0, 80),
                          itemBuilder: (context, index) {
                            final bool isSelected =
                                index == biblePageController.verseNumber - 1;
                            return AutoScrollTag(
                              key: ValueKey(index),
                              controller: referencesPageController
                                  .verseAutoScrollController!,
                              index: index,
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () {
                                  biblePageController.setReferenceSafeScroll(
                                    biblePageController.bookNumber,
                                    biblePageController.chapterNumber,
                                    index + 1,
                                  );
                                  referencesPageController
                                      .verseListOnSelect(index);
                                  Get.back();
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? indicatorColor
                                        : Colors.transparent,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  height: 60,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '${index + 1}',
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontFamily: fontFamily,
                                        color: isSelected
                                            ? canvasColor
                                            : indicatorColor,
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        fontSize: columnItemFontSize,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                          itemCount:
                              valuesOfBooks[biblePageController.bookNumber - 1]
                                  [biblePageController.chapterNumber - 1],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResultsBody({
    required BuildContext context,
    required ReferencesPageController ctrl,
    required Color indicatorColor,
    required Color canvasColor,
    required Color accentColor,
    required bool isDark,
    required double baseFontSize,
    required String fontFamily,
  }) {
    final results = ctrl.searchResults;

    // Escalas tipográficas elásticas de las tarjetas (adaptadas desde 16 pt hasta 36 pt)
    final double refTitleFontSize = (baseFontSize * 0.94).clamp(17.0, 27.0);
    final double sectionTitleFontSize = (baseFontSize * 0.80).clamp(14.0, 23.0);
    final double versePreviewFontSize = (baseFontSize * 0.86).clamp(15.0, 26.0);
    final double badgeFontSize = (baseFontSize * 0.62).clamp(11.0, 17.5);
    final double iconSize = (refTitleFontSize * 0.96).clamp(17.0, 25.0);

    if (!ctrl.isIndexReady && results.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: indicatorColor,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Preparando índice inteligente...',
              style: TextStyle(
                fontFamily: fontFamily,
                fontSize: versePreviewFontSize,
                color: indicatorColor.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      );
    }

    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.menu_book_rounded,
                size: 44,
                color: indicatorColor.withValues(alpha: 0.30),
              ),
              const SizedBox(height: 12),
              Text(
                'Sin coincidencias para "${ctrl.currentQuery}"',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: refTitleFontSize,
                  fontWeight: FontWeight.w600,
                  color: indicatorColor.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Prueba con una cita (ej. Juan 3:16, Sal 23) o palabras de un pasaje (ej. Jesús lloró).',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: (versePreviewFontSize * 0.92).clamp(14.0, 22.0),
                  color: indicatorColor.withValues(alpha: 0.58),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RawScrollbar(
      controller: ctrl.searchListScrollController,
      thumbColor: indicatorColor.withValues(alpha: 0.4),
      radius: const Radius.circular(30),
      child: ListView.separated(
        controller: ctrl.searchListScrollController,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 40),
        itemCount: results.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final BibleSearchResult item = results[index];
          final bool isTopHit = index == 0;
          final bool hasSectionTitle =
              item.sectionTitle != null && item.sectionTitle!.isNotEmpty;

          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => ctrl.searchResultOnTap(item),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 13,
              ),
              decoration: ShapeDecoration(
                color: isTopHit
                    ? indicatorColor.withValues(alpha: isDark ? 0.11 : 0.065)
                    : indicatorColor.withValues(alpha: isDark ? 0.05 : 0.03),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: isTopHit
                        ? indicatorColor.withValues(alpha: isDark ? 0.28 : 0.19)
                        : indicatorColor.withValues(alpha: isDark ? 0.10 : 0.07),
                    width: isTopHit ? 1.2 : 0.8,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // FILA 1: [Icono] + [Referencia garantizada en 1 sola línea] + [Insignia AT/NT]
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        item.type == SearchResultType.reference
                            ? Icons.bookmark_rounded
                            : (item.type == SearchResultType.passageTitle
                                ? Icons.auto_stories_rounded
                                : Icons.search_rounded),
                        size: iconSize,
                        color: isTopHit
                            ? accentColor
                            : indicatorColor.withValues(alpha: 0.65),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              item.referenceLabel,
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: fontFamily,
                                fontSize: refTitleFontSize,
                                fontWeight: FontWeight.bold,
                                color: indicatorColor,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: (badgeFontSize * 0.65).clamp(7.0, 12.0),
                          vertical: (badgeFontSize * 0.20).clamp(2.5, 4.5),
                        ),
                        decoration: BoxDecoration(
                          color: indicatorColor.withValues(
                            alpha: isDark ? 0.14 : 0.09,
                          ),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          item.isNewTestament ? 'NT' : 'AT',
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: fontFamily,
                            fontSize: badgeFontSize,
                            fontWeight: FontWeight.bold,
                            color: indicatorColor.withValues(alpha: 0.78),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // FILA 2 (Opcional): Título de sección del pasaje bíblico
                  if (hasSectionTitle) ...[
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(
                          alpha: isDark ? 0.14 : 0.09,
                        ),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2.0),
                            child: Icon(
                              Icons.label_important_outline_rounded,
                              size: (sectionTitleFontSize * 1.05)
                                  .clamp(15.0, 22.0),
                              color: accentColor,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              item.sectionTitle!,
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: fontFamily,
                                fontSize: sectionTitleFontSize,
                                fontWeight: FontWeight.w600,
                                height: 1.25,
                                color: accentColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // FILA 3: Vista previa del texto bíblico escalable con resaltado de términos
                  if (item.verseText.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _buildHighlightedVersePreview(
                      context: context,
                      text: item.verseText,
                      matchedTerms: item.matchedTerms,
                      indicatorColor: indicatorColor,
                      accentColor: accentColor,
                      fontFamily: fontFamily,
                      fontSize: versePreviewFontSize,
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHighlightedVersePreview({
    required BuildContext context,
    required String text,
    required List<String> matchedTerms,
    required Color indicatorColor,
    required Color accentColor,
    required String fontFamily,
    required double fontSize,
  }) {
    final TextStyle baseStyle = TextStyle(
      fontFamily: fontFamily,
      fontSize: fontSize,
      height: 1.40,
      color: indicatorColor.withValues(alpha: 0.84),
    );

    if (matchedTerms.isEmpty) {
      return Text(
        text,
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        style: baseStyle,
      );
    }

    final TextStyle highlightStyle = baseStyle.copyWith(
      fontWeight: FontWeight.bold,
      color: accentColor,
    );

    final List<TextSpan> spans = [];
    final RegExp wordRegex = RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ]+');
    int lastEnd = 0;

    for (final match in wordRegex.allMatches(text)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, match.start)));
      }

      final String originalWord = match.group(0)!;
      final String normWord = removeDiacritics(originalWord.toLowerCase());

      final bool isMatch = normWord.length >= 2 &&
          matchedTerms.any((term) =>
              normWord == term ||
              (term.length >= 4 &&
                  normWord.startsWith(term) &&
                  (normWord.length - term.length) <= 3));

      spans.add(
        TextSpan(
          text: originalWord,
          style: isMatch ? highlightStyle : null,
        ),
      );
      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd)));
    }

    return RichText(
      maxLines: 4,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: baseStyle,
        children: spans,
      ),
    );
  }
}
