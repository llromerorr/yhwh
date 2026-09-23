
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:yhwh/controllers/BiblePageController.dart';
import 'package:scroll_to_index/scroll_to_index.dart';
import 'package:yhwh/controllers/MainPageController.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/data/Define.dart';
import 'package:yhwh/pages/HighlighterCreate.dart';
import 'package:yhwh/pages/HighlighterPage.dart';
import 'package:yhwh/pages/ReadPreferences.dart';
import 'package:yhwh/widgets/ChapterFooter.dart';
import 'package:yhwh/widgets/GlassContainer.dart';
import 'package:yhwh/widgets/SurfaceIconButton.dart';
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
                final isDark = Theme.of(context).brightness == Brightness.dark;
                final indicatorColor = Theme.of(context).indicatorColor;
                final canvasColor = Theme.of(context).canvasColor;
                final borderColor = indicatorColor.withValues(
                  alpha: isDark ? 0.18 : 0.14,
                );
                final bottomBorderColor = indicatorColor.withValues(
                  alpha: isDark ? 0.28 : 0.16,
                );
                final neutralGradient = isDark
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          indicatorColor.withValues(
                            alpha: readPrefs.enableAcrylicEffect
                                ? ControlCenterVisualConfig.darkButtonTopAlpha
                                : 0.15,
                          ),
                          indicatorColor.withValues(
                            alpha: readPrefs.enableAcrylicEffect
                                ? ControlCenterVisualConfig.darkButtonBottomAlpha
                                : 0.05,
                          ),
                        ],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          readPrefs.enableAcrylicEffect
                              ? Colors.white.withValues(
                                  alpha: ControlCenterVisualConfig.lightButtonTopAlpha,
                                )
                              : const Color(0xFFFFFFFF),
                          readPrefs.enableAcrylicEffect
                              ? Colors.white.withValues(
                                  alpha: ControlCenterVisualConfig.lightButtonBottomAlpha,
                                )
                              : const Color(0xFFE2E4EA),
                        ],
                      );

                return NotificationListener<ScrollNotification>(
                  onNotification: biblePageController.scrollNotification,
                  child: RawScrollbar(
                    interactive: true,
                    radius: const Radius.circular(30),
                    thumbColor: Theme.of(context).indicatorColor.withValues(alpha: 0.4),
                    controller: biblePageController.autoScrollController,
                    child: CustomScrollView(
                      controller: biblePageController.autoScrollController,
                      slivers: [
                        // AppBar
                        SliverAppBar(
                          backgroundColor: Colors.transparent,
                          primary: true,
                          floating: false,
                          pinned: true,
                          scrolledUnderElevation: 0,
                          elevation: 0,
                          titleSpacing: 0,
                          toolbarHeight: 65.0,

                          flexibleSpace: GlassContainer(
                            enableAcrylic: readPrefs.enableAcrylicEffect,
                            enableShadows: readPrefs.enableShadows,
                            blur: isDark
                                ? ControlCenterVisualConfig.darkBlurSigma
                                : ControlCenterVisualConfig.lightBlurSigma,
                            border: Border(
                              bottom: BorderSide(
                                color: bottomBorderColor,
                                width: 1.2,
                              ),
                            ),
                            boxShadow: [
                              if (readPrefs.enableShadows) ...[
                                if (!isDark) ...[
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    blurRadius: 20,
                                    offset: const Offset(0, 4),
                                  ),
                                  BoxShadow(
                                    color: Colors.white.withValues(
                                      alpha: readPrefs.enableAcrylicEffect ? 0.35 : 0.95,
                                    ),
                                    blurRadius: 2,
                                    offset: const Offset(0, 1),
                                  ),
                                ] else ...[
                                  // Bisel de cristal inferior + sombra de oclusión
                                  BoxShadow(
                                    color: Colors.white.withValues(alpha: 0.06),
                                    blurRadius: 1,
                                    offset: const Offset(0, 1),
                                  ),
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.40),
                                    blurRadius: 20,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ],
                            ],
                            gradient: readPrefs.enableAcrylicEffect
                                ? (isDark
                                    ? LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          canvasColor.withValues(
                                                alpha: ControlCenterVisualConfig.darkPanelTopAlpha,
                                              ),
                                          canvasColor.withValues(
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
                            color: readPrefs.enableAcrylicEffect ? null : canvasColor,
                            child: const SizedBox.expand(),
                          ),
                          
                          title: AnimatedCrossFade(
                            sizeCurve: Curves.easeInOut,
                            duration: const Duration(milliseconds: 300),
                            crossFadeState: biblePageController.selectionMode == false ? CrossFadeState.showFirst : CrossFadeState.showSecond,
                            firstChild: Container(
                              height: 65.0,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [      
                                  SurfaceIconButton(
                                    tooltip: 'Resaltados',
                                    icon: Icons.bookmark_outline_rounded,
                                    iconColor: indicatorColor,
                                    gradient: neutralGradient,
                                    borderColor: borderColor,
                                    enableShadows: readPrefs.enableShadows,
                                    enableAcrylic: readPrefs.enableAcrylicEffect,
                                    onTap: () {
                                      biblePageController.cancelSelectionModeOnTap();
                                      Get.to(() => HighlighterPage());
                                    },
                                  ),

                                  const SizedBox(width: 8),

                                  Expanded(
                                    child: Center(
                                      child: _PassagePillButton(
                                        fullText: '${intToBook[biblePageController.bookNumber]} ${biblePageController.chapterNumber}',
                                        shortText: '${intToAbreviatura[biblePageController.bookNumber] ?? intToBook[biblePageController.bookNumber]} ${biblePageController.chapterNumber}',
                                        textStyle: Theme.of(context).textTheme.bodyLarge!.copyWith(
                                          fontFamily: readPrefs.currentFontFamily,
                                          letterSpacing: readPrefs.fontLetterSeparation,
                                          fontWeight: FontWeight.bold,
                                          height: 1.1,
                                          fontSize: readPrefs.currentFontSize.clamp(16.0, 25.0),
                                          color: indicatorColor,
                                        ),
                                        gradient: neutralGradient,
                                        borderColor: borderColor,
                                        indicatorColor: indicatorColor,
                                        canvasColor: canvasColor,
                                        enableAcrylic: readPrefs.enableAcrylicEffect,
                                        enableShadows: readPrefs.enableShadows,
                                        onTap: biblePageController.referenceButtonOnTap,
                                        onLongPress: biblePageController.onReferenceButtonLongPress,
                                      ),
                                    ),
                                  ),

                                  const SizedBox(width: 8),

                                  SurfaceIconButton(
                                    tooltip: 'Ajustes visuales',
                                    icon: Icons.text_fields_rounded,
                                    iconColor: indicatorColor,
                                    gradient: neutralGradient,
                                    borderColor: borderColor,
                                    enableShadows: readPrefs.enableShadows,
                                    enableAcrylic: readPrefs.enableAcrylicEffect,
                                    onTap: () {
                                      biblePageController.cancelSelectionModeOnTap();
                                      ReadPreferencesControlCenter.show(context);
                                    },
                                  ),
                                ],
                              ),
                            ),
                    
                            secondChild: Container(
                              height: 90,
                              child: Row(
                                children: [
                                  IconButton(
                                    tooltip: 'Cancelar',
                                    icon: Icon(Icons.arrow_back, color: Theme.of(context).indicatorColor),
                                    iconSize: 30,
                                    onPressed: biblePageController.cancelSelectionModeOnTap,
                                  ),
                            
                                  Expanded(
                                    child: HihglighterCreate()
                                  ),
                            
                                  // Container(width: 12,)
                                ],
                              )
                            ),
                          )
                        ),
                    
                        // Versículos o Skeleton durante la carga asíncrona
                        if (!biblePageController.isScreenReady || biblePageController.versesRawList.isEmpty)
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
                );
              },
            ),
          ),
        ),
      );
  }
}

/// Píldora interactiva de selección de pasaje con micro-rebote y chevron indicador.
class _PassagePillButton extends StatefulWidget {
  final String fullText;
  final String shortText;
  final TextStyle textStyle;
  final Gradient? gradient;
  final Color borderColor;
  final Color indicatorColor;
  final Color canvasColor;
  final bool enableAcrylic;
  final bool enableShadows;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _PassagePillButton({
    Key? key,
    required this.fullText,
    required this.shortText,
    required this.textStyle,
    required this.gradient,
    required this.borderColor,
    required this.indicatorColor,
    required this.canvasColor,
    required this.enableAcrylic,
    this.enableShadows = true,
    required this.onTap,
    required this.onLongPress,
  }) : super(key: key);

  @override
  State<_PassagePillButton> createState() => _PassagePillButtonState();
}

class _PassagePillButtonState extends State<_PassagePillButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Tooltip(
      message: 'Referencias',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) {
          setState(() => _isPressed = false);
          HapticFeedback.lightImpact();
          widget.onTap();
        },
        onTapCancel: () => setState(() => _isPressed = false),
        onLongPress: () {
          setState(() => _isPressed = false);
          HapticFeedback.lightImpact();
          widget.onLongPress();
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Ancho máximo disponible para el texto dentro de la píldora
            // Padding izquierdo 14 + derecho 10 = 24; chevron 18 + gap 4 = 22. Total = 46.0 px
            final double maxTextWidth = constraints.maxWidth.isFinite
                ? (constraints.maxWidth - 46.0).clamp(0.0, double.infinity)
                : double.infinity;

            // Medimos con precisión el ancho del texto completo a la escala tipográfica actual
            final TextPainter fullPainter = TextPainter(
              text: TextSpan(text: widget.fullText, style: widget.textStyle),
              maxLines: 1,
              textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
              textScaler: MediaQuery.textScalerOf(context),
            )..layout();

            final String displayText = (fullPainter.width <= maxTextWidth)
                ? widget.fullText
                : widget.shortText;

            return AnimatedScale(
              scale: _isPressed ? 0.94 : 1.0,
              duration: const Duration(milliseconds: 130),
              curve: Curves.easeOutBack,
              child: Container(
                height: 40.0,
                padding: const EdgeInsets.only(left: 14, right: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: widget.gradient,
                  color: widget.enableAcrylic
                      ? null
                      : (widget.gradient == null
                          ? widget.indicatorColor.withValues(alpha: 0.08)
                          : null),
                  border: Border.all(
                    color: widget.borderColor,
                    width: 1.2,
                  ),
                  boxShadow: [
                    if (widget.enableShadows) ...[
                      if (!isDark) ...[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                        BoxShadow(
                          color: Colors.white.withValues(
                            alpha: widget.enableAcrylic ? 0.35 : 0.95,
                          ),
                          blurRadius: 2,
                          offset: const Offset(0, -1),
                        ),
                      ] else ...[
                        // Modo Oscuro / OLED: Bisel de cristal superior + sombra de oclusión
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
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: RichText(
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        text: TextSpan(
                          text: displayText,
                          style: widget.textStyle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: widget.indicatorColor.withValues(alpha: 0.70),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}