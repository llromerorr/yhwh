import 'dart:ui';

import 'package:diacritic/diacritic.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:yhwh/classes/BibleSearchEngine.dart';
import 'package:yhwh/classes/ColorPalette.dart';
import 'package:yhwh/controllers/BiblePageController.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/controllers/ReferencesPageController.dart';
import 'package:yhwh/data/Define.dart';
import 'package:yhwh/data/valuesOfBooks.dart';
import 'package:yhwh/pages/MainPage.dart';
import 'package:yhwh/pages/ReadPreferences.dart';
import 'package:yhwh/widgets/GlassContainer.dart';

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
                final double recentFontSize =
                    (baseFontSize * 0.74).clamp(13.5, 18.0);
                final double blur = isDark
                    ? ControlCenterVisualConfig.darkBlurSigma
                    : ControlCenterVisualConfig.lightBlurSigma;
                final Gradient? acrylicGradient = readPrefs.enableAcrylicEffect
                    ? (isDark
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              indicatorColor.withValues(
                                alpha:
                                    ControlCenterVisualConfig.darkButtonTopAlpha,
                              ),
                              indicatorColor.withValues(
                                alpha: ControlCenterVisualConfig
                                    .darkButtonBottomAlpha,
                              ),
                            ],
                          )
                        : LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(
                                alpha: ControlCenterVisualConfig
                                    .lightButtonTopAlpha,
                              ),
                              Colors.white.withValues(
                                alpha: ControlCenterVisualConfig
                                    .lightButtonBottomAlpha,
                              ),
                            ],
                          ))
                    : null;
                final List<BoxShadow> capsuleShadows = [
                  if (readPrefs.enableShadows) ...[
                    if (!isDark) ...[
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                      BoxShadow(
                        color: Colors.white.withValues(
                          alpha: readPrefs.enableAcrylicEffect ? 0.35 : 0.95,
                        ),
                        blurRadius: 2,
                        offset: const Offset(0, -1),
                      ),
                    ] else ...[
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.06),
                        blurRadius: 1,
                        offset: const Offset(0, -1),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.40),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ],
                ];
                final BibleBookCategoryInfo activeCategory =
                    BibleBookCategories.forBook(biblePageController.bookNumber);
                final Color activeCatColor = activeCategory.colorFor(isDark);
                final double bottomOffset =
                    CompactCenterFloatFabLocation.kCapsuleBottomMargin;
                final bool isSearchExpanded =
                    referencesPageController.isSearchOpen ||
                        referencesPageController.isSearching;
                final bool showUpperScope = isSearchExpanded;
                final bool showUpperHistoryRow = !isSearchExpanded;
                final bool hasUpperBar = showUpperScope || showUpperHistoryRow;

                return MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.noScaling,
                  ),
                  child: PopScope(
                    canPop: !referencesPageController.isSearchOpen &&
                        !referencesPageController.isSearching,
                    onPopInvokedWithResult: (didPop, _) {
                      if (!didPop &&
                          (referencesPageController.isSearchOpen ||
                              referencesPageController.isSearching)) {
                        referencesPageController.closeSearch();
                      }
                    },
                    child: Container(
                      color: canvasColor,
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: MediaQuery.of(context).viewPadding.bottom,
                        ),
                        child: Scaffold(
                          backgroundColor: canvasColor,
                          body: Builder(
                            builder: (context) {
                              final double topPadding =
                                  MediaQuery.of(context).padding.top;
                              return Stack(
                              children: [
                                // Contenido principal (Búsqueda completa o 3 Columnas limpias de arriba a abajo)
                                Positioned.fill(
                                  child: isSearchExpanded
                                      ? _buildSearchResultsBody(
                                          context: context,
                                          ctrl: referencesPageController,
                                          indicatorColor: indicatorColor,
                                          canvasColor: canvasColor,
                                          accentColor: accentColor,
                                          isDark: isDark,
                                          baseFontSize: baseFontSize,
                                          fontFamily: fontFamily,
                                          topPadding: topPadding,
                                        )
                                      : _buildSelectorColumnsBody(
                                          context: context,
                                          referencesPageController:
                                              referencesPageController,
                                          biblePageController:
                                              biblePageController,
                                          indicatorColor: indicatorColor,
                                          accentColor: accentColor,
                                          isDark: isDark,
                                          baseFontSize: baseFontSize,
                                          fontFamily: fontFamily,
                                          topPadding: topPadding,
                                        ),
                                ),

                                // Barra de estado superior acrílica (detrás de hora y notificaciones)
                                if (topPadding > 0)
                                  Positioned(
                                    top: 0,
                                    left: 0,
                                    right: 0,
                                    height: topPadding,
                                    child: IgnorePointer(
                                      child: ClipRect(
                                        child: readPrefs.enableAcrylicEffect
                                            ? BackdropFilter(
                                                filter: ImageFilter.blur(
                                                  sigmaX: blur,
                                                  sigmaY: blur,
                                                ),
                                                child: Container(
                                                  color: canvasColor.withValues(
                                                    alpha: isDark ? 0.65 : 0.72,
                                                  ),
                                                ),
                                              )
                                            : ColoredBox(color: canvasColor),
                                      ),
                                    ),
                                  ),

                                // Máscara inversa del color del lienzo: tapa todo alrededor, abajo y entre cápsulas,
                                // dejando agujeros exactos donde están los botones para conservar el efecto acrílico.
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  height: bottomOffset +
                                      52.0 +
                                      ((hasUpperBar &&
                                              (showUpperScope ||
                                                  referencesPageController
                                                      .recentSearches
                                                      .isNotEmpty))
                                          ? 56.0
                                          : 0.0),
                                  child: IgnorePointer(
                                    child: ClipPath(
                                      clipper: _DockMaskClipper(
                                        bottomOffset: bottomOffset,
                                        hasUpperBar: hasUpperBar &&
                                            (showUpperScope ||
                                                referencesPageController
                                                    .recentSearches.isNotEmpty),
                                        isSearchExpanded: isSearchExpanded,
                                      ),
                                      child: ColoredBox(color: canvasColor),
                                    ),
                                  ),
                                ),

                                // Dock acrílico flotante inferior (copia exacta del diseño de Intros en BiblePage)
                                Positioned(
                                  bottom: bottomOffset,
                                  left: 12,
                                  right: 12,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      // Botón circular acrílico de buscar flotando encima a la derecha (como volver arriba en Intros)
                                      if (!isSearchExpanded) ...[
                                        GlassContainer(
                                          width: 52.0,
                                          height: 52.0,
                                          enableAcrylic:
                                              readPrefs.enableAcrylicEffect,
                                          enableShadows:
                                              readPrefs.enableShadows,
                                          blur: blur,
                                          borderRadius:
                                              BorderRadius.circular(30.0),
                                          border: Border.all(
                                            color: indicatorColor.withValues(
                                              alpha:
                                                  readPrefs.enableAcrylicEffect
                                                      ? (isDark ? 0.18 : 0.14)
                                                      : (isDark ? 0.35 : 0.20),
                                            ),
                                            width: 1.2,
                                          ),
                                          gradient: acrylicGradient,
                                          color: readPrefs.enableAcrylicEffect
                                              ? null
                                              : canvasColor,
                                          boxShadow: capsuleShadows,
                                          child: Material(
                                            color: Colors.transparent,
                                            child: InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(30.0),
                                              onTap: referencesPageController
                                                  .openSearch,
                                              child: Tooltip(
                                                message: 'Buscar',
                                                child: Center(
                                                  child: Icon(
                                                    Icons.search_rounded,
                                                    size: 24,
                                                    color: indicatorColor,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                      ],

                                      // Cápsula superior (Historial con colores de categoría, o Filtros al buscar)
                                      if (showUpperScope) ...[
                                        _buildSearchScopeBar(
                                          context: context,
                                          ctrl: referencesPageController,
                                          bibleCtrl: biblePageController,
                                          readPrefs: readPrefs,
                                          indicatorColor: indicatorColor,
                                          canvasColor: canvasColor,
                                          isDark: isDark,
                                          fontFamily: fontFamily,
                                          chipFontSize: chipFontSize,
                                          blur: blur,
                                          acrylicGradient: acrylicGradient,
                                          capsuleShadows: capsuleShadows,
                                        ),
                                        const SizedBox(height: 10),
                                      ] else if (!isSearchExpanded &&
                                          referencesPageController
                                              .recentSearches.isNotEmpty) ...[
                                        _buildHistoryBar(
                                          ctrl: referencesPageController,
                                          readPrefs: readPrefs,
                                          indicatorColor: indicatorColor,
                                          canvasColor: canvasColor,
                                          isDark: isDark,
                                          fontFamily: fontFamily,
                                          recentFontSize: recentFontSize,
                                          blur: blur,
                                          acrylicGradient: acrylicGradient,
                                          capsuleShadows: capsuleShadows,
                                        ),
                                        const SizedBox(height: 10),
                                      ],

                                      // Cápsula inferior principal: [Volver] + ([Buscador] O [Referencia])
                                      if (isSearchExpanded)
                                        Row(
                                          children: [
                                            GlassContainer(
                                              width: 52.0,
                                              height: 52.0,
                                              enableAcrylic: readPrefs
                                                  .enableAcrylicEffect,
                                              enableShadows:
                                                  readPrefs.enableShadows,
                                              blur: blur,
                                              borderRadius:
                                                  BorderRadius.circular(30.0),
                                              border: Border.all(
                                                color: indicatorColor.withValues(
                                                  alpha: readPrefs
                                                          .enableAcrylicEffect
                                                      ? (isDark ? 0.18 : 0.14)
                                                      : (isDark ? 0.35 : 0.20),
                                                ),
                                                width: 1.2,
                                              ),
                                              gradient: acrylicGradient,
                                              color:
                                                  readPrefs.enableAcrylicEffect
                                                      ? null
                                                      : canvasColor,
                                              boxShadow: capsuleShadows,
                                              child: Material(
                                                color: Colors.transparent,
                                                child: InkWell(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          30.0),
                                                  onTap:
                                                      referencesPageController
                                                          .closeSearch,
                                                  child: Tooltip(
                                                    message: 'Cerrar buscador',
                                                    child: Center(
                                                      child: Icon(
                                                        Icons
                                                            .chevron_left_rounded,
                                                        size: 28,
                                                        color: indicatorColor,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: GlassContainer(
                                                key: const ValueKey(
                                                    'refs_bottom_search_capsule'),
                                                width: double.infinity,
                                                height: 52.0,
                                                enableAcrylic: readPrefs
                                                    .enableAcrylicEffect,
                                                enableShadows:
                                                    readPrefs.enableShadows,
                                                blur: blur,
                                                borderRadius:
                                                    BorderRadius.circular(30.0),
                                                border: Border.all(
                                                  color: indicatorColor
                                                      .withValues(
                                                    alpha: readPrefs
                                                            .enableAcrylicEffect
                                                        ? (isDark ? 0.18 : 0.14)
                                                        : (isDark
                                                            ? 0.35
                                                            : 0.20),
                                                  ),
                                                  width: 1.2,
                                                ),
                                                gradient: acrylicGradient,
                                                color: readPrefs
                                                        .enableAcrylicEffect
                                                    ? null
                                                    : canvasColor,
                                                boxShadow: capsuleShadows,
                                                child: Row(
                                                  children: [
                                                    const SizedBox(width: 16),
                                                    Icon(
                                                      Icons.search_rounded,
                                                      size:
                                                          (searchInputFontSize *
                                                                  1.1)
                                                              .clamp(
                                                                  18.0, 22.0),
                                                      color: indicatorColor
                                                          .withValues(
                                                              alpha: 0.60),
                                                    ),
                                                    const SizedBox(width: 10),
                                                    Expanded(
                                                      child: TextField(
                                                        controller:
                                                            referencesPageController
                                                                .textEditingController,
                                                        focusNode:
                                                            referencesPageController
                                                                .searchFocusNode,
                                                        onChanged:
                                                            referencesPageController
                                                                .searchTextFieldOnChange,
                                                        onSubmitted:
                                                            referencesPageController
                                                                .searchTextFieldOnSubmitted,
                                                        textInputAction:
                                                            TextInputAction
                                                                .search,
                                                        autocorrect: false,
                                                        cursorColor:
                                                            indicatorColor,
                                                        cursorRadius:
                                                            const Radius
                                                                .circular(8),
                                                        style: TextStyle(
                                                          fontFamily:
                                                              fontFamily,
                                                          fontSize:
                                                              searchInputFontSize,
                                                          color: indicatorColor,
                                                        ),
                                                        decoration:
                                                            InputDecoration(
                                                          isDense: true,
                                                          border:
                                                              InputBorder.none,
                                                          hintText:
                                                              'Cita o palabra clave...',
                                                          hintStyle: TextStyle(
                                                            fontFamily:
                                                                fontFamily,
                                                            fontSize:
                                                                (searchInputFontSize *
                                                                        0.94)
                                                                    .clamp(14.5,
                                                                        20.0),
                                                            color: indicatorColor
                                                                .withValues(
                                                                    alpha:
                                                                        0.45),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    if (referencesPageController
                                                        .isSearching) ...[
                                                      IconButton(
                                                        tooltip: 'Limpiar',
                                                        visualDensity:
                                                            VisualDensity
                                                                .compact,
                                                        icon: Icon(
                                                          Icons.close_rounded,
                                                          size:
                                                              (searchInputFontSize *
                                                                      1.15)
                                                                  .clamp(19.0,
                                                                      24.0),
                                                          color: indicatorColor
                                                              .withValues(
                                                                  alpha: 0.75),
                                                        ),
                                                        onPressed:
                                                            referencesPageController
                                                                .clearSearchTextField,
                                                      ),
                                                      const SizedBox(width: 6),
                                                    ] else
                                                      const SizedBox(width: 16),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        )
                                      else
                                        Row(
                                          children: [
                                            GlassContainer(
                                              width: 52.0,
                                              height: 52.0,
                                              enableAcrylic: readPrefs
                                                  .enableAcrylicEffect,
                                              enableShadows:
                                                  readPrefs.enableShadows,
                                              blur: blur,
                                              borderRadius:
                                                  BorderRadius.circular(30.0),
                                              border: Border.all(
                                                color: indicatorColor.withValues(
                                                  alpha: readPrefs
                                                          .enableAcrylicEffect
                                                      ? (isDark ? 0.18 : 0.14)
                                                      : (isDark ? 0.35 : 0.20),
                                                ),
                                                width: 1.2,
                                              ),
                                              gradient: acrylicGradient,
                                              color:
                                                  readPrefs.enableAcrylicEffect
                                                      ? null
                                                      : canvasColor,
                                              boxShadow: capsuleShadows,
                                              child: Material(
                                                color: Colors.transparent,
                                                child: InkWell(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          30.0),
                                                  onTap: Get.back,
                                                  child: Tooltip(
                                                    message:
                                                        'Volver a la Biblia',
                                                    child: Center(
                                                      child: Icon(
                                                        Icons
                                                            .chevron_left_rounded,
                                                        size: 28,
                                                        color: indicatorColor,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: GlassContainer(
                                                width: double.infinity,
                                                height: 52.0,
                                                enableAcrylic: readPrefs
                                                    .enableAcrylicEffect,
                                                enableShadows:
                                                    readPrefs.enableShadows,
                                                blur: blur,
                                                borderRadius:
                                                    BorderRadius.circular(30.0),
                                                border: Border.all(
                                                  color:
                                                      activeCatColor.withValues(
                                                    alpha: isDark ? 0.36 : 0.28,
                                                  ),
                                                  width: 1.2,
                                                ),
                                                gradient: LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: [
                                                    activeCatColor.withValues(
                                                        alpha: isDark
                                                            ? 0.16
                                                            : 0.12),
                                                    activeCatColor.withValues(
                                                        alpha: isDark
                                                            ? 0.08
                                                            : 0.06),
                                                  ],
                                                ),
                                                color: readPrefs
                                                        .enableAcrylicEffect
                                                    ? null
                                                    : Color.alphaBlend(
                                                        activeCatColor
                                                            .withValues(
                                                                alpha: isDark
                                                                    ? 0.16
                                                                    : 0.12),
                                                        canvasColor,
                                                      ),
                                                boxShadow: capsuleShadows,
                                                child: GestureDetector(
                                                  behavior:
                                                      HitTestBehavior.opaque,
                                                  onTap: () {
                                                    referencesPageController
                                                        .saveNavigationHistory(
                                                      book: biblePageController
                                                          .bookNumber,
                                                      chapter:
                                                          biblePageController
                                                              .chapterNumber,
                                                      verse: biblePageController
                                                          .verseNumber,
                                                    );
                                                    if (biblePageController
                                                            .chapterNumber <=
                                                        0) {
                                                      biblePageController
                                                          .openBookIntroduction(
                                                        biblePageController
                                                            .bookNumber,
                                                      );
                                                    } else {
                                                      biblePageController
                                                          .setReferenceSafeScroll(
                                                        biblePageController
                                                            .bookNumber,
                                                        biblePageController
                                                            .chapterNumber,
                                                        biblePageController
                                                            .verseNumber,
                                                      );
                                                    }
                                                    Get.back();
                                                  },
                                                  child: Center(
                                                    child: Padding(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 16),
                                                      child: FittedBox(
                                                        fit: BoxFit.scaleDown,
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Icon(
                                                              Icons
                                                                  .menu_book_rounded,
                                                              size: (baseFontSize *
                                                                      0.85)
                                                                  .clamp(16.0,
                                                                      20.0),
                                                              color:
                                                                  indicatorColor
                                                                      .withValues(
                                                                          alpha:
                                                                              0.88),
                                                            ),
                                                            const SizedBox(
                                                                width: 8),
                                                            Text(
                                                              biblePageController
                                                                          .chapterNumber <=
                                                                      0
                                                                  ? '${intToBook[biblePageController.bookNumber] ?? ''} Intro'
                                                                  : '${intToBook[biblePageController.bookNumber] ?? ''} ${biblePageController.chapterNumber}:${biblePageController.verseNumber}',
                                                              maxLines: 1,
                                                              style: TextStyle(
                                                                fontFamily:
                                                                    fontFamily,
                                                                fontSize:
                                                                    (baseFontSize *
                                                                            0.90)
                                                                        .clamp(
                                                                            16.0,
                                                                            22.0),
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                color:
                                                                    indicatorColor,
                                                                letterSpacing:
                                                                    -0.2,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                            },
                          ),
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

  Widget _buildSearchScopeBar({
    required BuildContext context,
    required ReferencesPageController ctrl,
    required BiblePageController bibleCtrl,
    required ReadPreferencesController readPrefs,
    required Color indicatorColor,
    required Color canvasColor,
    required bool isDark,
    required String fontFamily,
    required double chipFontSize,
    required double blur,
    required Gradient? acrylicGradient,
    required List<BoxShadow> capsuleShadows,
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

    return GlassContainer(
      width: double.infinity,
      height: 46.0,
      enableAcrylic: readPrefs.enableAcrylicEffect,
      enableShadows: readPrefs.enableShadows,
      blur: blur,
      borderRadius: BorderRadius.circular(30.0),
      border: Border.all(
        color: indicatorColor.withValues(
          alpha: readPrefs.enableAcrylicEffect
              ? (isDark ? 0.18 : 0.14)
              : (isDark ? 0.35 : 0.20),
        ),
        width: 1.2,
      ),
      gradient: acrylicGradient,
      color: readPrefs.enableAcrylicEffect ? null : canvasColor,
      boxShadow: capsuleShadows,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(29.0),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (Rect bounds) {
            return const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Colors.transparent,
                Colors.white,
                Colors.white,
                Colors.transparent,
              ],
              stops: [0.0, 0.055, 0.945, 1.0],
            ).createShader(bounds);
          },
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
        ),
      ),
    );
  }

  Color? _categoryColorForHistoryLabel(String label, bool isDark) {
    final String lower = label.trim().toLowerCase();
    for (final entry in intToBook.entries) {
      final String bookLower = entry.value.toLowerCase();
      if (lower == '$bookLower intro' || lower.startsWith('$bookLower ')) {
        return BibleBookCategories.forBook(entry.key).colorFor(isDark);
      }
    }
    return null;
  }

  Widget _buildHistoryBar({
    required ReferencesPageController ctrl,
    required ReadPreferencesController readPrefs,
    required Color indicatorColor,
    required Color canvasColor,
    required bool isDark,
    required String fontFamily,
    required double recentFontSize,
    required double blur,
    required Gradient? acrylicGradient,
    required List<BoxShadow> capsuleShadows,
  }) {
    return GlassContainer(
      width: double.infinity,
      height: 46.0,
      enableAcrylic: readPrefs.enableAcrylicEffect,
      enableShadows: readPrefs.enableShadows,
      blur: blur,
      borderRadius: BorderRadius.circular(30.0),
      border: Border.all(
        color: indicatorColor.withValues(
          alpha: readPrefs.enableAcrylicEffect
              ? (isDark ? 0.18 : 0.14)
              : (isDark ? 0.35 : 0.20),
        ),
        width: 1.2,
      ),
      gradient: acrylicGradient,
      color: readPrefs.enableAcrylicEffect ? null : canvasColor,
      boxShadow: capsuleShadows,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(29.0),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (Rect bounds) {
            return const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Colors.transparent,
                Colors.white,
                Colors.white,
                Colors.transparent,
              ],
              stops: [0.0, 0.055, 0.945, 1.0],
            ).createShader(bounds);
          },
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          itemCount: ctrl.recentSearches.length,
          separatorBuilder: (_, __) => const SizedBox(width: 7),
          itemBuilder: (context, i) {
            final String item = ctrl.recentSearches[i];
            final Color? itemCatColor =
                _categoryColorForHistoryLabel(item, isDark);
            return InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => ctrl.openRecentItem(item),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: itemCatColor != null
                      ? itemCatColor.withValues(
                          alpha: isDark ? 0.18 : 0.13,
                        )
                      : indicatorColor.withValues(
                          alpha: isDark ? 0.09 : 0.06,
                        ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: itemCatColor != null
                        ? itemCatColor.withValues(
                            alpha: isDark ? 0.42 : 0.32,
                          )
                        : indicatorColor.withValues(
                            alpha: isDark ? 0.16 : 0.11,
                          ),
                    width: 0.9,
                  ),
                ),
                child: Text(
                  item,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: fontFamily,
                    fontSize: recentFontSize,
                    fontWeight: FontWeight.w500,
                    color: indicatorColor.withValues(alpha: 0.92),
                  ),
                ),
              ),
            );
          },
          ),
        ),
      ),
    );
  }

  Widget _buildSelectorColumnsBody({
    required BuildContext context,
    required ReferencesPageController referencesPageController,
    required BiblePageController biblePageController,
    required Color indicatorColor,
    required Color accentColor,
    required bool isDark,
    required double baseFontSize,
    required String fontFamily,
    required double topPadding,
  }) {
    final double columnItemFontSize = (baseFontSize * 0.88).clamp(17.0, 26.0);
    final BibleBookCategoryInfo activeCategory =
        BibleBookCategories.forBook(biblePageController.bookNumber);
    final Color activeCatColor = activeCategory.colorFor(isDark);

    return Row(
      children: [
                  Expanded(
                    flex: 200,
                    child: RawScrollbar(
                      controller: referencesPageController.bookScrollController,
                      thumbColor: indicatorColor.withValues(alpha: 0.4),
                      radius: const Radius.circular(30),
                      child: ListView.builder(
                        itemExtent: 56,
                        controller:
                            referencesPageController.bookScrollController,
                          padding: EdgeInsets.fromLTRB(14, topPadding + 8, 4, 196),
                          itemCount: 66,
                          itemBuilder: (context, index) {
                            final int bookNum = index + 1;
                            final bool isSelected =
                                index == biblePageController.bookNumber - 1;
                            final Color bookCatColor =
                                BibleBookCategories.forBook(bookNum)
                                    .colorFor(isDark);
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  biblePageController.setReference(
                                      bookNum, 1, 1);
                                  referencesPageController
                                      .bookListOnSelect(index);
                                  referencesPageController
                                      .chapterListOnSelect(1);
                                  referencesPageController
                                      .verseListOnSelect(0);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? bookCatColor.withValues(
                                            alpha: isDark ? 0.22 : 0.15,
                                          )
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(16),
                                    border: isSelected
                                        ? Border.all(
                                            color: bookCatColor.withValues(
                                              alpha: isDark ? 0.55 : 0.45,
                                            ),
                                            width: 1.1,
                                          )
                                        : null,
                                  ),
                                  alignment: Alignment.centerLeft,
                                  height: 52,
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 4,
                                        height: isSelected ? 22 : 16,
                                        decoration: BoxDecoration(
                                          color: bookCatColor.withValues(
                                            alpha: isSelected ? 1.0 : 0.72,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                      ),
                                      const SizedBox(width: 9),
                                      Expanded(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            '${intToBook[bookNum]}',
                                            maxLines: 1,
                                            style: TextStyle(
                                              fontFamily: fontFamily,
                                              color: indicatorColor,
                                              fontWeight: isSelected
                                                  ? FontWeight.bold
                                                  : FontWeight.normal,
                                              fontSize: columnItemFontSize,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  Expanded(
                    flex: 100,
                    child: RawScrollbar(
                      controller:
                          referencesPageController.chapterScrollController,
                      thumbColor: indicatorColor.withValues(alpha: 0.4),
                      radius: const Radius.circular(30),
                      child: ListView.builder(
                        itemExtent: 56,
                        controller:
                            referencesPageController.chapterScrollController,
                          padding: EdgeInsets.fromLTRB(0, topPadding + 8, 0, 196),
                          itemCount: 1 +
                              (valuesOfBooks[biblePageController.bookNumber - 1]
                                  .length as int),
                          itemBuilder: (context, index) {
                            final bool isIntroSlot = index == 0;
                            final bool isSelected =
                                index == biblePageController.chapterNumber;
                            return InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () {
                                if (isIntroSlot) {
                                  biblePageController.chapterNumber = 0;
                                  biblePageController.verseNumber = 1;
                                  biblePageController.update();
                                  referencesPageController
                                      .chapterListOnSelect(0);
                                  return;
                                }
                                biblePageController.setReference(
                                  biblePageController.bookNumber,
                                  index,
                                  1,
                                );
                                referencesPageController
                                    .chapterListOnSelect(index);
                                referencesPageController.verseListOnSelect(0);
                              },
                              child: Container(
                                margin: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? activeCatColor.withValues(
                                          alpha: isDark ? 0.24 : 0.16,
                                        )
                                      : Colors.transparent,
                                  shape: BoxShape.circle,
                                  border: isSelected
                                      ? Border.all(
                                          color: activeCatColor.withValues(
                                            alpha: isDark ? 0.65 : 0.55,
                                          ),
                                          width: 1.3,
                                        )
                                      : null,
                                ),
                                alignment: Alignment.center,
                                height: 48,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                child: isIntroSlot
                                    ? Tooltip(
                                        message: 'Introducción al libro',
                                        child: Icon(
                                          Icons.menu_book_rounded,
                                          size: (columnItemFontSize * 0.96)
                                              .clamp(20.0, 28.0),
                                          color: isSelected
                                              ? activeCatColor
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
                                            color: indicatorColor,
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                            fontSize: columnItemFontSize,
                                          ),
                                        ),
                                      ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  Expanded(
                    flex: 100,
                    child: biblePageController.chapterNumber <= 0
                        ? Center(
                            child: Icon(
                              Icons.auto_stories_rounded,
                              size:
                                  (columnItemFontSize * 1.1).clamp(22.0, 32.0),
                              color: indicatorColor.withValues(alpha: 0.25),
                            ),
                          )
                        : RawScrollbar(
                            controller:
                                referencesPageController.verseScrollController,
                            thumbColor: indicatorColor.withValues(alpha: 0.4),
                            radius: const Radius.circular(30),
                            child: ListView.builder(
                              itemExtent: 56,
                              controller: referencesPageController
                                  .verseScrollController,
                                padding: EdgeInsets.fromLTRB(0, topPadding + 8, 14, 196),
                                itemCount: valuesOfBooks[
                                        biblePageController.bookNumber - 1]
                                    [biblePageController.chapterNumber - 1],
                                itemBuilder: (context, index) {
                                  final bool isSelected = index ==
                                      biblePageController.verseNumber - 1;
                                  return InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: () {
                                      biblePageController.verseNumber =
                                          index + 1;
                                      biblePageController.update();
                                      referencesPageController
                                          .verseListOnSelect(index);
                                    },
                                    child: Container(
                                      margin: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? activeCatColor.withValues(
                                                alpha: isDark ? 0.24 : 0.16,
                                              )
                                            : Colors.transparent,
                                        shape: BoxShape.circle,
                                        border: isSelected
                                            ? Border.all(
                                                color: activeCatColor.withValues(
                                                  alpha: isDark ? 0.65 : 0.55,
                                                ),
                                                width: 1.3,
                                              )
                                            : null,
                                      ),
                                      alignment: Alignment.center,
                                      height: 48,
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
                                            color: indicatorColor,
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                            fontSize: columnItemFontSize,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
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
    required double topPadding,
  }) {
    final results = ctrl.searchResults;

    // Escalas tipográficas elásticas de las tarjetas (adaptadas desde 16 pt hasta 36 pt)
    final double refTitleFontSize = (baseFontSize * 0.94).clamp(17.0, 27.0);
    final double sectionTitleFontSize = (baseFontSize * 0.80).clamp(14.0, 23.0);
    final double versePreviewFontSize = (baseFontSize * 0.86).clamp(15.0, 26.0);
    final double badgeFontSize = (baseFontSize * 0.62).clamp(11.0, 17.5);
    final double iconSize = (refTitleFontSize * 0.96).clamp(17.0, 25.0);

    if (!ctrl.isSearching) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 120),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.search_rounded,
                size: 46,
                color: indicatorColor.withValues(alpha: 0.25),
              ),
              const SizedBox(height: 12),
              Text(
                'Busca por cita o palabra clave',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: refTitleFontSize,
                  fontWeight: FontWeight.w600,
                  color: indicatorColor.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Ej: Juan 3:16, Salmos 23, fe',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: sectionTitleFontSize,
                  color: indicatorColor.withValues(alpha: 0.45),
                ),
              ),
            ],
          ),
        ),
      );
    }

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
        padding: EdgeInsets.fromLTRB(20, topPadding + 14, 20, 130),
        itemCount: results.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final BibleSearchResult item = results[index];
          final bool isTopHit = index == 0;
          final bool hasSectionTitle =
              item.sectionTitle != null && item.sectionTitle!.isNotEmpty;
          final Color bookCatColor =
              BibleBookCategories.forBook(item.book).colorFor(isDark);
          final Color cardTopTint = Color.alphaBlend(
            (isTopHit ? bookCatColor : indicatorColor).withValues(
              alpha: isTopHit ? (isDark ? 0.22 : 0.18) : (isDark ? 0.07 : 0.04),
            ),
            isDark ? canvasColor : Colors.white,
          );
          final Color cardBottomTint = Color.alphaBlend(
            (isTopHit ? bookCatColor : indicatorColor).withValues(
              alpha: isTopHit ? (isDark ? 0.10 : 0.08) : (isDark ? 0.03 : 0.02),
            ),
            isDark ? canvasColor : Colors.white,
          );

          return InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => ctrl.searchResultOnTap(item),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [cardTopTint, cardBottomTint],
                ),
                border: Border.all(
                  color: isTopHit
                      ? bookCatColor.withValues(alpha: isDark ? 0.38 : 0.30)
                      : indicatorColor.withValues(alpha: isDark ? 0.11 : 0.08),
                  width: isTopHit ? 1.2 : 0.9,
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

class _DockMaskClipper extends CustomClipper<Path> {
  final double bottomOffset;
  final bool hasUpperBar;
  final bool isSearchExpanded;

  const _DockMaskClipper({
    required this.bottomOffset,
    required this.hasUpperBar,
    required this.isSearchExpanded,
  });

  @override
  Path getClip(Size size) {
    final Path path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));

    final double lowerTop = size.height - bottomOffset - 52.0;
    path.addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(13.0, lowerTop + 1.0, 50.0, 50.0),
        const Radius.circular(29.0),
      ),
    );
    path.addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(75.0, lowerTop + 1.0, size.width - 74.0 - 13.0, 50.0),
        const Radius.circular(29.0),
      ),
    );

    if (hasUpperBar) {
      final double upperTop = lowerTop - 10.0 - 46.0;
      path.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(13.0, upperTop + 1.0, size.width - 26.0, 44.0),
          const Radius.circular(29.0),
        ),
      );
    }

    return path;
  }

  @override
  bool shouldReclip(covariant _DockMaskClipper oldClipper) {
    return oldClipper.bottomOffset != bottomOffset ||
        oldClipper.hasUpperBar != hasUpperBar ||
        oldClipper.isSearchExpanded != isSearchExpanded;
  }
}
