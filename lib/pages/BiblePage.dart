import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:yhwh/classes/StudyAssetsRepository.dart';
import 'package:yhwh/controllers/BiblePageController.dart';
import 'package:scroll_to_index/scroll_to_index.dart';
import 'package:yhwh/controllers/MainPageController.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/pages/MainPage.dart';
import 'package:yhwh/pages/ReadPreferences.dart';
import 'package:yhwh/widgets/BookIntroView.dart';
import 'package:yhwh/widgets/ChapterFooter.dart';
import 'package:yhwh/widgets/GlassContainer.dart';
import 'package:yhwh/widgets/Verse.dart';
import 'package:yhwh/widgets/VerseSkeleton.dart';

class BiblePage extends StatelessWidget {

  @override
  Widget build(BuildContext context) {
    // 1. Obtenemos el ancho total de la pantalla
    double screenWidth = MediaQuery.of(context).size.width;
    
    // 2. Definimos el ancho máximo ideal para una lectura cómoda
    // Un valor entre 650.0 y 750.0 es perfecto para textos largos.
    double maxReadingWidth = 700.0;
    
    // 3. Calculamos el padding dinámico
    // Si la pantalla es más ancha que nuestro límite, centramos el texto
    // añadiendo padding sobrante a los lados. Si es móvil, usamos 24.0.
    double dynamicPadding = screenWidth > maxReadingWidth 
        ? (screenWidth - maxReadingWidth) / 2 
        : 24.0;

    return GetBuilder<BiblePageController>(
      init: BiblePageController(),
      builder: (mainController) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;

          if (Get.isRegistered<BiblePageController>()) {
            final bibleCtrl = Get.find<BiblePageController>();
            if (bibleCtrl.selectionMode) {
              bibleCtrl.cancelSelectionModeOnTap();
              return;
            }
          }

          if (Get.isRegistered<MainPageController>()) {
            final mainCtrl = Get.find<MainPageController>();
            if (mainCtrl.mainPagetabIndex != 0) {
              mainCtrl.bottomNavigationBarOnTap(0);
              return;
            }
          }

          // Estamos en la raíz principal de la app.
          // En lugar de hacer pop() de la ruta raíz (que vacía la pila y deja la pantalla en negro),
          // invocamos SystemNavigator.pop() para enviar la app limpiamente a segundo plano en Android.
          await SystemNavigator.pop();
        },

        child: GetBuilder<ReadPreferencesController>(
          init: ReadPreferencesController(),
          builder: (readPrefs) => GetBuilder<BiblePageController>(
            init: BiblePageController(),
            builder: (biblePageController) {
              final statusBarHeight = MediaQuery.of(context).padding.top;
              biblePageController.statusBarHeight = statusBarHeight;
              final isDark = Theme.of(context).brightness == Brightness.dark;
              final bool isBibleTabActive =
                  !Get.isRegistered<MainPageController>() ||
                      Get.find<MainPageController>().mainPagetabIndex == 0;
              final bool showIntroDock = isBibleTabActive &&
                  biblePageController.isBookIntro &&
                  biblePageController.bookIntros.isNotEmpty;
              final double introBottomOffset =
                  MediaQuery.of(context).padding.bottom +
                      CompactCenterFloatFabLocation.kCapsuleBottomMargin +
                      52.0 +
                      10.0;

              return NotificationListener<ScrollNotification>(
            onNotification: biblePageController.scrollNotification,
            child: Stack(
              children: [
                _ChapterTransitionViewport(
                  bookNumber: biblePageController.bookNumber,
                  chapterNumber: biblePageController.chapterNumber,
                  direction: biblePageController.chapterTransitionDirection,
                  child: _IntroSwipeWrapper(
                    hasMultiple: biblePageController.isBookIntro &&
                        biblePageController.bookIntros.length > 1,
                    onSwipePrevious: () {
                      final prev =
                          biblePageController.selectedBookIntroSourceIndex - 1;
                      if (prev >= 0) {
                        HapticFeedback.selectionClick();
                        biblePageController.selectBookIntroSource(prev);
                      }
                    },
                    onSwipeNext: () {
                      final next =
                          biblePageController.selectedBookIntroSourceIndex + 1;
                      if (next < biblePageController.bookIntros.length) {
                        HapticFeedback.selectionClick();
                        biblePageController.selectBookIntroSource(next);
                      }
                    },
                    child: RawScrollbar(
                  interactive: true,
                  radius: const Radius.circular(30),
                  thumbColor: Theme.of(context).indicatorColor.withValues(alpha: 0.4),
                  controller: biblePageController.autoScrollController,
                  child: CustomScrollView(
                    controller: biblePageController.autoScrollController,
                    cacheExtent: biblePageController.activeCacheExtent,
                    slivers: [
                      // Espaciador para que el texto comience debajo del área segura acrílica
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: statusBarHeight + 12.0,
                        ),
                      ),
                    
                        // Introducción al libro ("Capítulo 0"), Versículos o Skeleton durante carga asíncrona
                        if (biblePageController.isBookIntro) ...[
                          SliverToBoxAdapter(
                            child: BookIntroView(
                              bookNumber: biblePageController.bookNumber,
                              sources: biblePageController.bookIntros,
                              selectedIndex: biblePageController.selectedBookIntroSourceIndex,
                              slideDirection: biblePageController.introSlideDirection,
                              readPrefs: readPrefs,
                              horizontalPadding: dynamicPadding,
                              onReferenceTap: (b, c, v1, v2) {
                                biblePageController.onReferenceTap(
                                  book: b,
                                  chapter: c,
                                  verse_from: v1,
                                  verse_to: v2,
                                  context: context,
                                );
                              },
                            ),
                          ),
                          ChapterFooter(
                            bibleVersion: biblePageController.bibleVersion,
                          ),
                          const SliverToBoxAdapter(
                            child: SizedBox(height: 64.0),
                          ),
                        ] else if (!biblePageController.isScreenReady || biblePageController.versesRawList.isEmpty)
                          SliverToBoxAdapter(
                            child: VerseSkeletonList(
                              horizontalPadding: dynamicPadding,
                            ),
                          )
                        else ...[
                          SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (BuildContext buildContext, int index){
                                return AutoScrollTag(
                                  key: ValueKey(index),
                                  controller: biblePageController.autoScrollController!,
                                  index: index,
                      
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(horizontal: dynamicPadding),
                                    child: Verse(
                                      highlight: biblePageController.versesRawList[index].highlight!,
                                      selected: biblePageController.versesSelected.contains(index + 1),
                                      verseNumber: index + 1,
                                      title: biblePageController.versesRawList[index].title!,
                                      text: biblePageController.versesRawList[index].text!,
                                      colorHighlight: biblePageController.versesRawList[index].colorHighlight!,
                                      colorNumber: Theme.of(context).indicatorColor.withAlpha(180),
                                      colorText: Theme.of(context).indicatorColor,
                                      fontSize: biblePageController.fontSize,
                                      fontHeight: biblePageController.fontHeight,
                                      fontLetterSeparation: biblePageController.fontLetterSeparation,
                                      fontFamily: biblePageController.fontFamily,
                                      isJustified: biblePageController.isJustified,
                                      isFirstVerseShowed: (index == 0) ? true : false,
                                      isSearchFocusActive: biblePageController.searchedVerseNumber != null,
                                      isSearchTarget: biblePageController.searchedVerseNumber == (index + 1),
                                      searchHighlightToken: biblePageController.searchHighlightToken,
                                      onSearchHighlightComplete: () {
                                        biblePageController.clearSearchHighlight(
                                          biblePageController.searchHighlightToken,
                                        );
                                      },
                                      onTap: ( ) {
                                        biblePageController.onVerseTap(index + 1);
                                      },
                      
                                      onLongPress: (){
                                        biblePageController.onVerseLongPress(index + 1);
                                      },
  
                                      onFootnoteTap: (String footnote) {
                                        biblePageController.onFootnoteTap(book: biblePageController.bookNumber, chapter: biblePageController.chapterNumber, verse: index + 1, footnote: footnote, context: context);
                                      },
                      
                                      onReferenceTap: (int book, int chapter, int verse_from, int verse_to){
                                        biblePageController.onReferenceTap(
                                          book: book, 
                                          chapter: chapter, 
                                          verse_from: verse_from, 
                                          verse_to: verse_to, 
                                          context: context
                                        );
                                      },
                                      hasCommentary: biblePageController.hasVerseCommentary(index + 1),
                                      onCommentaryTap: () {
                                        biblePageController.onCommentaryTap(
                                          verse: index + 1,
                                          context: context,
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                      
                              childCount: biblePageController.versesRawList.length,
                            ),
                          ),
                      
                          // Chapter footer
                          ChapterFooter(
                            bibleVersion: biblePageController.bibleVersion,
                          ),
                        ],
                    
                      ],
                  ),
                ),
                ),
                ),

                // Contenedor del color del fondo entre la píldora flotante y la barra inferior.
                // Se solapa 1.5 dp bajo el borde superior de la barra inferior y 1.0 dp tras el
                // borde inferior de la píldora para eliminar fugas subpíxel en el borde.
                Positioned(
                  bottom: (MediaQuery.of(context).padding.bottom - 1.5).clamp(0.0, double.infinity),
                  left: dynamicPadding,
                  right: dynamicPadding,
                  height: CompactCenterFloatFabLocation.kCapsuleBottomMargin + 7.5,
                  child: IgnorePointer(
                    child: ColoredBox(
                      color: Theme.of(context).canvasColor,
                    ),
                  ),
                ),

                // Contenedor del color del fondo entre la cápsula inferior y la superior (Intro o colores de resaltado)
                // para evitar que el texto en scroll cruce por el hueco visual entre ambas barras.
                Positioned(
                  bottom: MediaQuery.of(context).padding.bottom +
                      CompactCenterFloatFabLocation.kCapsuleBottomMargin +
                      52.0 -
                      6.0,
                  left: dynamicPadding,
                  right: dynamicPadding,
                  height: 10.0 + 12.0,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      opacity: (showIntroDock ||
                              (isBibleTabActive &&
                                  biblePageController.selectionMode))
                          ? 1.0
                          : 0.0,
                      child: ColoredBox(
                        color: Theme.of(context).canvasColor,
                      ),
                    ),
                  ),
                ),

                // Controles flotantes acrílicos para Intro: cápsula acrílica + botón subir acoplado
                // Sin FadeTransition/Opacity sobre BackdropFilter para evitar parpadeo del acrílico en Android
                Positioned(
                  bottom: introBottomOffset - 16.0,
                  left: 12,
                  right: 12,
                  child: ClipRect(
                    child: IgnorePointer(
                      ignoring: !showIntroDock,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        reverseDuration: const Duration(milliseconds: 120),
                        switchInCurve: Curves.easeOut,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, animation) {
                          return SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0.0, 0.04),
                              end: Offset.zero,
                            ).animate(animation),
                            child: ScaleTransition(
                              scale: Tween<double>(begin: 0.985, end: 1.0)
                                  .animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: showIntroDock
                            ? _IntroFloatingControls(
                                key: const ValueKey('intro_floating_controls'),
                                sources: biblePageController.bookIntros,
                                selectedIndex: biblePageController
                                    .selectedBookIntroSourceIndex,
                                onSelectSource:
                                    biblePageController.selectBookIntroSource,
                                scrollController:
                                    biblePageController.autoScrollController,
                                indicatorColor: Theme.of(context).indicatorColor,
                                canvasColor: Theme.of(context).canvasColor,
                                isDark: isDark,
                                readPrefs: readPrefs,
                              )
                            : const SizedBox.shrink(
                                key: ValueKey('intro_floating_controls_empty'),
                              ),
                      ),
                    ),
                  ),
                ),

                // Área segura superior con efecto acrílico continuo (Status Bar)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SizedBox(
                    height: statusBarHeight,
                    child: GlassContainer(
                      enableAcrylic: readPrefs.enableAcrylicEffect,
                      enableShadows: readPrefs.enableShadows,
                      blur: isDark
                          ? ControlCenterVisualConfig.darkBlurSigma
                          : ControlCenterVisualConfig.lightBlurSigma,
                      // boxShadow: [
                      //   if (readPrefs.enableShadows) ...[
                      //     BoxShadow(
                      //       color: Colors.black.withValues(
                      //         alpha: isDark ? 0.35 : 0.08,
                      //       ),
                      //       blurRadius: 20,
                      //       offset: const Offset(0, 4),
                      //     ),
                      //   ],
                      // ],
                      gradient: readPrefs.enableAcrylicEffect
                          ? (isDark
                              ? LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Theme.of(context).canvasColor.withValues(
                                          alpha: ControlCenterVisualConfig.darkPanelTopAlpha,
                                        ),
                                    Theme.of(context).canvasColor.withValues(
                                          alpha: ControlCenterVisualConfig.darkPanelBottomAlpha,
                                        ),
                                  ],
                                )
                              : LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Colors.white.withValues(
                                          alpha: ControlCenterVisualConfig.lightPanelBottomAlpha,
                                        ),
                                    Colors.white.withValues(
                                          alpha: ControlCenterVisualConfig.lightPanelTopAlpha,
                                        ),
                                  ],
                                ))
                          : null,
                      color: readPrefs.enableAcrylicEffect ? null : Theme.of(context).canvasColor,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  ),
);
  }
}

class _IntroFloatingControls extends StatefulWidget {
  final List<BookIntroSource> sources;
  final int selectedIndex;
  final ValueChanged<int> onSelectSource;
  final ScrollController? scrollController;
  final Color indicatorColor;
  final Color canvasColor;
  final bool isDark;
  final ReadPreferencesController readPrefs;

  const _IntroFloatingControls({
    super.key,
    required this.sources,
    required this.selectedIndex,
    required this.onSelectSource,
    required this.scrollController,
    required this.indicatorColor,
    required this.canvasColor,
    required this.isDark,
    required this.readPrefs,
  });

  @override
  State<_IntroFloatingControls> createState() => _IntroFloatingControlsState();
}

class _IntroFloatingControlsState extends State<_IntroFloatingControls> {
  final ScrollController _pillsScrollController = ScrollController();
  late List<GlobalKey> _pillKeys;
  bool _showScrollToTop = false;
  bool _canScrollLeft = false;
  bool _canScrollRight = false;

  @override
  void initState() {
    super.initState();
    _pillKeys = List.generate(widget.sources.length, (_) => GlobalKey());
    widget.scrollController?.addListener(_onScroll);
    _pillsScrollController.addListener(_updatePillFades);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateVisibility();
      _updatePillFades();
      if (widget.selectedIndex > 0) {
        _scrollToSelected(widget.selectedIndex);
      }
    });
  }

  @override
  void didUpdateWidget(covariant _IntroFloatingControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sources.length != widget.sources.length) {
      _pillKeys = List.generate(widget.sources.length, (_) => GlobalKey());
    }
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController?.removeListener(_onScroll);
      widget.scrollController?.addListener(_onScroll);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateVisibility();
      _updatePillFades();
      if (oldWidget.selectedIndex != widget.selectedIndex) {
        _scrollToSelected(widget.selectedIndex);
      }
    });
  }

  @override
  void dispose() {
    widget.scrollController?.removeListener(_onScroll);
    _pillsScrollController.removeListener(_updatePillFades);
    _pillsScrollController.dispose();
    super.dispose();
  }

  void _onScroll() => _updateVisibility();

  void _updateVisibility() {
    final c = widget.scrollController;
    final bool shouldShow = c != null && c.hasClients && c.offset > 140.0;
    if (shouldShow != _showScrollToTop && mounted) {
      setState(() => _showScrollToTop = shouldShow);
    }
  }

  void _updatePillFades() {
    if (!mounted || !_pillsScrollController.hasClients) return;
    final pos = _pillsScrollController.position;
    final bool left = pos.pixels > 4.0;
    final bool right = pos.pixels < (pos.maxScrollExtent - 4.0);
    if (left != _canScrollLeft || right != _canScrollRight) {
      setState(() {
        _canScrollLeft = left;
        _canScrollRight = right;
      });
    }
  }

  void _scrollToSelected(int index) {
    if (index < 0 || index >= _pillKeys.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final keyContext = _pillKeys[index].currentContext;
      if (keyContext == null || !_pillsScrollController.hasClients) return;
      if (_pillsScrollController.position.maxScrollExtent <= 0) return;
      Scrollable.ensureVisible(
        keyContext,
        alignment: 0.5,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool useAcrylic = widget.readPrefs.enableAcrylicEffect;
    final bool useShadows = widget.readPrefs.enableShadows;
    final double blur = widget.isDark
        ? ControlCenterVisualConfig.darkBlurSigma
        : ControlCenterVisualConfig.lightBlurSigma;

    final Color borderColor = widget.indicatorColor.withValues(
      alpha: widget.isDark ? 0.18 : 0.14,
    );
    final Border dockBorder = Border.all(
      color: useAcrylic
          ? borderColor
          : widget.indicatorColor.withValues(alpha: widget.isDark ? 0.35 : 0.20),
      width: 1.2,
    );

    final Gradient? dockGradient = useAcrylic
        ? (widget.isDark
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  widget.indicatorColor.withValues(
                    alpha: ControlCenterVisualConfig.darkButtonTopAlpha,
                  ),
                  widget.indicatorColor.withValues(
                    alpha: ControlCenterVisualConfig.darkButtonBottomAlpha,
                  ),
                ],
              )
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(
                    alpha: ControlCenterVisualConfig.lightButtonTopAlpha,
                  ),
                  Colors.white.withValues(
                    alpha: ControlCenterVisualConfig.lightButtonBottomAlpha,
                  ),
                ],
              ))
        : null;

    final List<BoxShadow> dockShadows = [
      if (useShadows) ...[
        if (!widget.isDark) ...[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.white.withValues(
              alpha: useAcrylic ? 0.35 : 0.95,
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

    const double dockHeight = 44.0;
    const double shadowPad = 16.0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: shadowPad),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Botón circular acrílico Subir flotando limpio encima a la derecha
          // Sin Opacity ni scale=0.0 ni AnimatedSwitcher para evitar parpadeo en BackdropFilter.grouped
          ClipRect(
            child: Padding(
              padding: const EdgeInsets.only(top: 10.0, left: 10.0, right: 2.0, bottom: 10.0),
              child: IgnorePointer(
                ignoring: !_showScrollToTop,
                child: AnimatedSlide(
                  duration: const Duration(milliseconds: 220),
                  curve: _showScrollToTop
                      ? Curves.easeOutCubic
                      : Curves.easeInCubic,
                  offset: _showScrollToTop
                      ? Offset.zero
                      : const Offset(0.0, 1.5),
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 220),
                    curve: _showScrollToTop
                        ? Curves.easeOutBack
                        : Curves.easeInCubic,
                    scale: _showScrollToTop ? 1.0 : 0.75,
                    child: _IntroScrollTopButton(
                      size: dockHeight,
                      enableAcrylic: useAcrylic,
                      enableShadows: useShadows,
                      blur: blur,
                      border: dockBorder,
                      gradient: dockGradient,
                      fallbackColor: widget.canvasColor,
                      shadows: dockShadows,
                      iconColor: widget.indicatorColor,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.scrollController?.animateTo(
                          0.0,
                          duration: const Duration(milliseconds: 340),
                          curve: Curves.easeOutCubic,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Cápsula acrílica única con ancho fijo alineada 1:1 con BibleNavigationFloatingButtons
          GlassContainer(
            width: double.infinity,
            height: dockHeight,
            enableAcrylic: useAcrylic,
            enableShadows: useShadows,
            blur: blur,
            borderRadius: BorderRadius.circular(30.0),
            border: dockBorder,
            gradient: dockGradient,
            color: useAcrylic ? null : widget.canvasColor,
            boxShadow: dockShadows,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(29.0),
              child: NotificationListener<ScrollMetricsNotification>(
                onNotification: (_) {
                  WidgetsBinding.instance
                      .addPostFrameCallback((_) => _updatePillFades());
                  return false;
                },
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (Rect bounds) {
                    if (!_canScrollLeft && !_canScrollRight) {
                      return const LinearGradient(
                        colors: [Colors.white, Colors.white],
                      ).createShader(bounds);
                    }
                    return LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        _canScrollLeft
                            ? Colors.transparent
                            : Colors.white,
                        Colors.white,
                        Colors.white,
                        _canScrollRight
                            ? Colors.transparent
                            : Colors.white,
                      ],
                      stops: const [0.0, 0.055, 0.945, 1.0],
                    ).createShader(bounds);
                  },
                  child: SingleChildScrollView(
                    controller: _pillsScrollController,
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 5.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: widget.sources.asMap().entries.map((entry) {
                        final int idx = entry.key;
                        final BookIntroSource src = entry.value;
                        final bool isSelected = idx == widget.selectedIndex;
                        return Padding(
                          key: _pillKeys[idx],
                          padding: EdgeInsets.only(
                            right: idx < widget.sources.length - 1
                                ? 4.0
                                : 0.0,
                          ),
                          child: _DockSourcePill(
                            label: src.shortLabel,
                            isSelected: isSelected,
                            isDark: widget.isDark,
                            useAcrylic: useAcrylic,
                            useShadows: useShadows,
                            indicatorColor: widget.indicatorColor,
                            canvasColor: widget.canvasColor,
                            fontFamily: widget.readPrefs.currentFontFamily,
                            onTap: () {
                              widget.onSelectSource(idx);
                              _scrollToSelected(idx);
                            },
                          ),
                        );
                      }).toList(),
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
}

class _IntroSwipeWrapper extends StatefulWidget {
  final bool hasMultiple;
  final VoidCallback onSwipePrevious;
  final VoidCallback onSwipeNext;
  final Widget child;

  const _IntroSwipeWrapper({
    required this.hasMultiple,
    required this.onSwipePrevious,
    required this.onSwipeNext,
    required this.child,
  });

  @override
  State<_IntroSwipeWrapper> createState() => _IntroSwipeWrapperState();
}

class _IntroSwipeWrapperState extends State<_IntroSwipeWrapper> {
  double _dragDelta = 0.0;

  @override
  Widget build(BuildContext context) {
    if (!widget.hasMultiple) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => _dragDelta = 0.0,
      onHorizontalDragUpdate: (details) => _dragDelta += details.delta.dx,
      onHorizontalDragEnd: (details) {
        final double vx = details.primaryVelocity ?? 0.0;
        if (vx < -220 || _dragDelta < -50) {
          widget.onSwipeNext();
        } else if (vx > 220 || _dragDelta > 50) {
          widget.onSwipePrevious();
        }
        _dragDelta = 0.0;
      },
      child: widget.child,
    );
  }
}

class _ChapterTransitionViewport extends StatefulWidget {
  final int bookNumber;
  final int chapterNumber;
  final int direction;
  final Widget child;

  const _ChapterTransitionViewport({
    required this.bookNumber,
    required this.chapterNumber,
    required this.direction,
    required this.child,
  });

  @override
  State<_ChapterTransitionViewport> createState() =>
      _ChapterTransitionViewportState();
}

class _ChapterTransitionViewportState extends State<_ChapterTransitionViewport>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late Animation<Offset> _offset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1.0,
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = Tween<double>(begin: 0.25, end: 1.0).animate(curved);
    _offset = Tween<Offset>(
      begin: Offset.zero,
      end: Offset.zero,
    ).animate(curved);
  }

  @override
  void didUpdateWidget(covariant _ChapterTransitionViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bookNumber != widget.bookNumber ||
        oldWidget.chapterNumber != widget.chapterNumber) {
      final double dx = (widget.direction >= 0 ? 1.0 : -1.0) * 0.04;
      _offset = Tween<Offset>(
        begin: Offset(dx, 0.0),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
      );
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _offset,
        child: widget.child,
      ),
    );
  }
}

class _DockSourcePill extends StatefulWidget {
  final String label;
  final bool isSelected;
  final bool isDark;
  final bool useAcrylic;
  final bool useShadows;
  final Color indicatorColor;
  final Color canvasColor;
  final String fontFamily;
  final VoidCallback onTap;

  const _DockSourcePill({
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.useAcrylic,
    required this.useShadows,
    required this.indicatorColor,
    required this.canvasColor,
    required this.fontFamily,
    required this.onTap,
  });

  @override
  State<_DockSourcePill> createState() => _DockSourcePillState();
}

class _DockSourcePillState extends State<_DockSourcePill> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bool selected = widget.isSelected;
    final Gradient pillGradient = widget.useAcrylic
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: widget.isDark
                ? [
                    widget.indicatorColor.withValues(alpha: selected ? 0.22 : 0.0),
                    widget.indicatorColor.withValues(alpha: selected ? 0.13 : 0.0),
                  ]
                : [
                    Colors.white.withValues(alpha: selected ? 0.80 : 0.0),
                    Colors.white.withValues(alpha: selected ? 0.62 : 0.0),
                  ],
          )
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: widget.isDark
                ? [
                    widget.indicatorColor.withValues(alpha: selected ? 1.0 : 0.0),
                    widget.indicatorColor.withValues(alpha: selected ? 0.85 : 0.0),
                  ]
                : [
                    const Color(0xFFFFFFFF).withValues(alpha: selected ? 1.0 : 0.0),
                    const Color(0xFFEAECEF).withValues(alpha: selected ? 1.0 : 0.0),
                  ],
          );

    final Color activeBorderColor = widget.isDark
        ? widget.indicatorColor.withValues(
            alpha: widget.useAcrylic ? (selected ? 0.36 : 0.0) : 0.0,
          )
        : widget.indicatorColor.withValues(alpha: selected ? 0.18 : 0.0);

    final Color textColor = selected
        ? (widget.isDark && !widget.useAcrylic
            ? widget.canvasColor
            : widget.indicatorColor)
        : widget.indicatorColor.withValues(alpha: widget.isDark ? 0.62 : 0.56);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: 34.0,
          padding: const EdgeInsets.symmetric(horizontal: 14.0),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24.0),
            gradient: pillGradient,
            border: Border.all(
              color: activeBorderColor,
              width: 1.0,
            ),
            boxShadow: widget.useShadows
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: selected ? (widget.isDark ? 0.28 : 0.09) : 0.0,
                      ),
                      blurRadius: selected ? 6.0 : 0.0,
                      offset: selected ? const Offset(0, 2) : Offset.zero,
                    ),
                    if (!widget.isDark)
                      BoxShadow(
                        color: Colors.white.withValues(
                          alpha: selected ? 0.80 : 0.0,
                        ),
                        blurRadius: selected ? 1.0 : 0.0,
                        offset:
                            selected ? const Offset(0, -0.5) : Offset.zero,
                      ),
                  ]
                : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Reserva ancho fijo de negrita para evitar saltos laterales al cambiar de píldora
              ExcludeSemantics(
                child: Opacity(
                  opacity: 0.0,
                  child: Text(
                    widget.label,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                style: TextStyle(
                  fontFamily: widget.fontFamily,
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                  letterSpacing: -0.2,
                  color: textColor,
                ),
                child: Text(
                  widget.label,
                  textScaler: TextScaler.noScaling,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroScrollTopButton extends StatefulWidget {
  final double size;
  final bool enableAcrylic;
  final bool enableShadows;
  final double blur;
  final Border border;
  final Gradient? gradient;
  final Color fallbackColor;
  final List<BoxShadow> shadows;
  final Color iconColor;
  final VoidCallback onTap;

  const _IntroScrollTopButton({
    required this.size,
    required this.enableAcrylic,
    required this.enableShadows,
    required this.blur,
    required this.border,
    required this.gradient,
    required this.fallbackColor,
    required this.shadows,
    required this.iconColor,
    required this.onTap,
  });

  @override
  State<_IntroScrollTopButton> createState() => _IntroScrollTopButtonState();
}

class _IntroScrollTopButtonState extends State<_IntroScrollTopButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutBack,
        child: GlassContainer(
          width: widget.size,
          height: widget.size,
          enableAcrylic: widget.enableAcrylic,
          enableShadows: widget.enableShadows,
          blur: widget.blur,
          borderRadius: BorderRadius.circular(30.0),
          border: widget.border,
          gradient: widget.gradient,
          color: widget.enableAcrylic ? null : widget.fallbackColor,
          boxShadow: widget.shadows,
          child: Center(
            child: Icon(
              Icons.keyboard_arrow_up_rounded,
              size: 24,
              color: widget.iconColor,
            ),
          ),
        ),
      ),
    );
  }
}