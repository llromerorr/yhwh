import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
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

                // Botón flotante discreto para volver al inicio en la Introducción (estilo WhatsApp/Telegram)
                if (biblePageController.isBookIntro)
                  _IntroScrollToTopButton(
                    scrollController: biblePageController.autoScrollController,
                    bottomOffset: MediaQuery.of(context).padding.bottom +
                        CompactCenterFloatFabLocation.kCapsuleBottomMargin +
                        52.0 +
                        14.0,
                    indicatorColor: Theme.of(context).indicatorColor,
                    canvasColor: Theme.of(context).canvasColor,
                    isDark: isDark,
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

class _IntroScrollToTopButton extends StatefulWidget {
  final ScrollController? scrollController;
  final double bottomOffset;
  final Color indicatorColor;
  final Color canvasColor;
  final bool isDark;

  const _IntroScrollToTopButton({
    required this.scrollController,
    required this.bottomOffset,
    required this.indicatorColor,
    required this.canvasColor,
    required this.isDark,
  });

  @override
  State<_IntroScrollToTopButton> createState() => _IntroScrollToTopButtonState();
}

class _IntroScrollToTopButtonState extends State<_IntroScrollToTopButton> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    widget.scrollController?.addListener(_onScroll);
    _updateVisibility();
  }

  @override
  void didUpdateWidget(covariant _IntroScrollToTopButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController?.removeListener(_onScroll);
      widget.scrollController?.addListener(_onScroll);
      _updateVisibility();
    }
  }

  @override
  void dispose() {
    widget.scrollController?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() => _updateVisibility();

  void _updateVisibility() {
    final c = widget.scrollController;
    final bool shouldShow = c != null && c.hasClients && c.offset > 240.0;
    if (shouldShow != _visible && mounted) {
      setState(() => _visible = shouldShow);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: 16,
      bottom: widget.bottomOffset,
      child: IgnorePointer(
        ignoring: !_visible,
        child: AnimatedScale(
          scale: _visible ? 1.0 : 0.75,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: _visible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 180),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.scrollController?.animateTo(
                    0.0,
                    duration: const Duration(milliseconds: 340),
                    curve: Curves.easeOutCubic,
                  );
                },
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.isDark
                        ? widget.indicatorColor.withValues(alpha: 0.16)
                        : widget.canvasColor,
                    border: Border.all(
                      color: widget.indicatorColor.withValues(
                        alpha: widget.isDark ? 0.28 : 0.18,
                      ),
                      width: 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: widget.isDark ? 0.40 : 0.12,
                        ),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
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
    );
  }
}