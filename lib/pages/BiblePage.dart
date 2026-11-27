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

              return NotificationListener<ScrollNotification>(
            onNotification: biblePageController.scrollNotification,
            child: Stack(
              children: [
                RawScrollbar(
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

                // Contenedor del color del fondo entre la píldora flotante y la barra inferior.
                // Se solapa 1.5 dp bajo el borde superior de la barra inferior y 1.0 dp tras el
                // borde inferior de la píldora para eliminar fugas subpíxel en el borde.
                Positioned(
                  bottom: (MediaQuery.of(context).padding.bottom - 1.5).clamp(0.0, double.infinity),
                  left: 0,
                  right: 0,
                  height: CompactCenterFloatFabLocation.kCapsuleBottomMargin + 2.5,
                  child: IgnorePointer(
                    child: ColoredBox(
                      color: Theme.of(context).canvasColor,
                    ),
                  ),
                ),

                // Controles flotantes acrílicos para Intro: píldoras sueltas + botón volver arriba animado
                if (biblePageController.isBookIntro &&
                    biblePageController.bookIntros.isNotEmpty)
                  _IntroFloatingControls(
                    sources: biblePageController.bookIntros,
                    selectedIndex: biblePageController.selectedBookIntroSourceIndex,
                    onSelectSource: biblePageController.selectBookIntroSource,
                    scrollController: biblePageController.autoScrollController,
                    bottomOffset: MediaQuery.of(context).padding.bottom +
                        CompactCenterFloatFabLocation.kCapsuleBottomMargin +
                        52.0 +
                        10.0,
                    indicatorColor: Theme.of(context).indicatorColor,
                    canvasColor: Theme.of(context).canvasColor,
                    isDark: isDark,
                    readPrefs: readPrefs,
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
  final double bottomOffset;
  final Color indicatorColor;
  final Color canvasColor;
  final bool isDark;
  final ReadPreferencesController readPrefs;

  const _IntroFloatingControls({
    required this.sources,
    required this.selectedIndex,
    required this.onSelectSource,
    required this.scrollController,
    required this.bottomOffset,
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

  @override
  void initState() {
    super.initState();
    _pillKeys = List.generate(widget.sources.length, (_) => GlobalKey());
    widget.scrollController?.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateVisibility();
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
      if (oldWidget.selectedIndex != widget.selectedIndex) {
        _scrollToSelected(widget.selectedIndex);
      }
    });
  }

  @override
  void dispose() {
    widget.scrollController?.removeListener(_onScroll);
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

  void _scrollToSelected(int index) {
    if (index < 0 || index >= _pillKeys.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final keyContext = _pillKeys[index].currentContext;
      if (keyContext == null) return;
      if (!_pillsScrollController.hasClients) return;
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
    final Border neutralBorder = Border.all(
      color: useAcrylic
          ? borderColor
          : widget.indicatorColor.withValues(alpha: widget.isDark ? 0.35 : 0.20),
      width: 1.2,
    );

    final Gradient? neutralGradient = useAcrylic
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

    final Gradient activeGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: widget.isDark
          ? [
              widget.indicatorColor.withValues(alpha: 0.95),
              widget.indicatorColor.withValues(alpha: 0.80),
            ]
          : [
              widget.indicatorColor,
              widget.indicatorColor.withValues(alpha: 0.85),
            ],
    );

    final List<BoxShadow> shadows = [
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
            offset: const Offset(0, 0),
          ),
        ],
      ],
    ];

    return Positioned(
      bottom: widget.bottomOffset,
      left: 12,
      right: 12,
      child: SizedBox(
        height: 60.0,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Píldoras acrílicas sueltas directamente (mismo grosor 52.0 y efecto que BibleNavigationFloatingButtons)
            Expanded(
              child: ClipRect(
                clipBehavior: Clip.none,
                child: SingleChildScrollView(
                  controller: _pillsScrollController,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  clipBehavior: Clip.none,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: widget.sources.asMap().entries.map((entry) {
                      final int idx = entry.key;
                      final BookIntroSource src = entry.value;
                      final bool isSelected = idx == widget.selectedIndex;
                      return Padding(
                        key: _pillKeys[idx],
                        padding: EdgeInsets.only(
                          right: idx < widget.sources.length - 1 ? 8.0 : 0.0,
                        ),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            widget.onSelectSource(idx);
                            _scrollToSelected(idx);
                          },
                          child: GlassContainer(
                            height: 52.0,
                            enableAcrylic: useAcrylic && !isSelected,
                            enableShadows: useShadows,
                            blur: blur,
                            borderRadius: BorderRadius.circular(30.0),
                            border: isSelected
                                ? Border.all(
                                    color: widget.isDark
                                        ? widget.indicatorColor.withValues(alpha: 0.6)
                                        : Colors.transparent,
                                    width: 1.2,
                                  )
                                : neutralBorder,
                            gradient: isSelected ? activeGradient : neutralGradient,
                            color: isSelected
                                ? null
                                : (useAcrylic ? null : widget.canvasColor),
                            boxShadow: shadows,
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            child: Center(
                              child: Text(
                                src.shortLabel,
                                textScaler: TextScaler.noScaling,
                                style: TextStyle(
                                  fontFamily: widget.readPrefs.currentFontFamily,
                                  fontSize: 15.0,
                                  fontWeight:
                                      isSelected ? FontWeight.bold : FontWeight.w600,
                                  color: isSelected
                                      ? (widget.isDark ? widget.canvasColor : Colors.white)
                                      : widget.indicatorColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),

            // Botón circular acrílico 52x52 animado horizontalmente sin recortes arriba/abajo
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              width: _showScrollToTop ? 60.0 : 0.0,
              height: 60.0,
              clipBehavior: Clip.none,
              child: Align(
                alignment: Alignment.centerRight,
                child: IgnorePointer(
                  ignoring: !_showScrollToTop,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _showScrollToTop ? 1.0 : 0.0,
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutBack,
                      scale: _showScrollToTop ? 1.0 : 0.65,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          widget.scrollController?.animateTo(
                            0.0,
                            duration: const Duration(milliseconds: 340),
                            curve: Curves.easeOutCubic,
                          );
                        },
                        child: GlassContainer(
                          width: 52.0,
                          height: 52.0,
                          enableAcrylic: useAcrylic,
                          enableShadows: useShadows,
                          blur: blur,
                          borderRadius: BorderRadius.circular(30.0),
                          border: neutralBorder,
                          gradient: neutralGradient,
                          color: useAcrylic ? null : widget.canvasColor,
                          boxShadow: shadows,
                          child: Center(
                            child: Icon(
                              Icons.keyboard_arrow_up_rounded,
                              size: 26,
                              color: widget.indicatorColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}