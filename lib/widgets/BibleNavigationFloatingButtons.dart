import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:yhwh/classes/ColorPalette.dart';
import 'package:yhwh/controllers/BiblePageController.dart';
import 'package:yhwh/controllers/MainPageController.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/data/Define.dart';
import 'package:yhwh/pages/ReadPreferences.dart';
import 'package:yhwh/widgets/GlassContainer.dart';

/// Barra flotante multifunción unificada: Navegación de capítulos y acciones de versículo con morphing nativo
class BibleNavigationFloatingButtons extends StatelessWidget {
  const BibleNavigationFloatingButtons({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MainPageController>(
      init: MainPageController(),
      builder: (mainController) => GetBuilder<BiblePageController>(
        init: BiblePageController(),
        builder: (biblePageController) => GetBuilder<ReadPreferencesController>(
          init: ReadPreferencesController(),
          builder: (readPrefs) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final indicatorColor = Theme.of(context).indicatorColor;
            final canvasColor = Theme.of(context).canvasColor;
            final borderColor = indicatorColor.withValues(
              alpha: isDark ? 0.18 : 0.14,
            );
            final blur = isDark
                ? ControlCenterVisualConfig.darkBlurSigma
                : ControlCenterVisualConfig.lightBlurSigma;

            final neutralGradient = readPrefs.enableAcrylicEffect
                ? (isDark
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          indicatorColor.withValues(
                            alpha: ControlCenterVisualConfig.darkButtonTopAlpha,
                          ),
                          indicatorColor.withValues(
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

            final isVisible = mainController.mainPagetabIndex == 0;
            final capsuleBorder = Border.all(
              color: readPrefs.enableAcrylicEffect
                  ? borderColor
                  : indicatorColor.withValues(
                      alpha: isDark ? 0.35 : 0.20,
                    ),
              width: 1.2,
            );
            final capsuleShadows = [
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

            return IgnorePointer(
              ignoring: !isVisible,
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
                child: isVisible
                    ? Padding(
                        key: const ValueKey('nav_capsule_visible'),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Cápsula superior dedicada a los 12 colores en modo selección
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              reverseDuration:
                                  const Duration(milliseconds: 140),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder: (child, animation) {
                                return SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(0.0, 0.06),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: ScaleTransition(
                                    scale: Tween<double>(begin: 0.98, end: 1.0)
                                        .animate(animation),
                                    child: child,
                                  ),
                                );
                              },
                              child: biblePageController.selectionMode
                                  ? Padding(
                                      key: const ValueKey(
                                          'highlight_colors_dock'),
                                      padding:
                                          const EdgeInsets.only(bottom: 10.0),
                                      child: _HighlightColorsDock(
                                        biblePageController:
                                            biblePageController,
                                        readPrefs: readPrefs,
                                        blur: blur,
                                        border: capsuleBorder,
                                        borderColor: borderColor,
                                        gradient: neutralGradient,
                                        canvasColor: canvasColor,
                                        shadows: capsuleShadows,
                                      ),
                                    )
                                  : const SizedBox.shrink(
                                      key: ValueKey('highlight_colors_empty'),
                                    ),
                            ),

                            // Cápsula inferior principal (Acciones de versículo o Navegación)
                            GlassContainer(
                              width: double.infinity,
                              height: 52.0,
                              enableAcrylic: readPrefs.enableAcrylicEffect,
                              enableShadows: readPrefs.enableShadows,
                              blur: blur,
                              borderRadius: BorderRadius.circular(30.0),
                              border: capsuleBorder,
                              gradient: neutralGradient,
                              color: readPrefs.enableAcrylicEffect
                                  ? null
                                  : canvasColor,
                              boxShadow: capsuleShadows,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0, 0.12),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                                child: biblePageController.selectionMode
                                    ? _VerseActionContent(
                                        key: const ValueKey(
                                            'selection_content'),
                                        biblePageController:
                                            biblePageController,
                                        borderColor: borderColor,
                                        indicatorColor: indicatorColor,
                                        isDark: isDark,
                                      )
                                    : _NavigationContent(
                                        key: const ValueKey(
                                            'navigation_content'),
                                        biblePageController:
                                            biblePageController,
                                        indicatorColor: indicatorColor,
                                        fontFamily: readPrefs.currentFontFamily,
                                        fontSize: (readPrefs.currentFontSize *
                                                0.85)
                                            .clamp(16.0, 22.0),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(
                        key: ValueKey('nav_capsule_hidden'),
                      ),
              ),
            );
        },
      ),
    ),
  );
  }
}

/// Contenido de navegación de capítulos dentro de la cápsula unificada
class _NavigationContent extends StatelessWidget {
  final BiblePageController biblePageController;
  final Color indicatorColor;
  final String fontFamily;
  final double fontSize;

  const _NavigationContent({
    Key? key,
    required this.biblePageController,
    required this.indicatorColor,
    required this.fontFamily,
    required this.fontSize,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isIntro = biblePageController.chapterNumber == 0;
    final isFirstChapter = biblePageController.bookNumber == 1 && isIntro;
    final isLastChapter = biblePageController.bookNumber == 66 &&
        biblePageController.chapterNumber == 22;

    final String bookName = intToBook[biblePageController.bookNumber] ?? '';
    final String bookShort = intToAbreviatura[biblePageController.bookNumber] ?? bookName;
    final String fullTitle = isIntro
        ? '$bookName · Intro'
        : '$bookName ${biblePageController.chapterNumber}';
    final String shortTitle = isIntro
        ? '$bookShort · Intro'
        : '$bookShort ${biblePageController.chapterNumber}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5.0),
      child: Row(
        children: [
          // Botón Anterior
          _CapsuleNavButton(
            icon: Icons.keyboard_arrow_left_rounded,
            tooltip: 'Capítulo anterior',
            isVisible: !isFirstChapter,
            onTap: biblePageController.previusChapter,
            indicatorColor: indicatorColor,
          ),

          // Píldora de Referencia central
          Expanded(
            child: _CapsuleReferenceTitle(
              fullText: fullTitle,
              shortText: shortTitle,
              slideDirection: biblePageController.chapterTransitionDirection,
              onTap: biblePageController.referenceButtonOnTap,
              onLongPress: biblePageController.onReferenceButtonLongPress,
              indicatorColor: indicatorColor,
              fontFamily: fontFamily,
              fontSize: fontSize,
            ),
          ),

          // Botón Siguiente
          _CapsuleNavButton(
            icon: Icons.keyboard_arrow_right_rounded,
            tooltip: 'Capítulo siguiente',
            isVisible: !isLastChapter,
            onTap: biblePageController.nextChapter,
            indicatorColor: indicatorColor,
          ),
        ],
      ),
    );
  }
}

/// Botón interactivo de flecha dentro de la cápsula
class _CapsuleNavButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final bool isVisible;
  final VoidCallback onTap;
  final Color indicatorColor;

  const _CapsuleNavButton({
    Key? key,
    required this.icon,
    required this.tooltip,
    required this.isVisible,
    required this.onTap,
    required this.indicatorColor,
  }) : super(key: key);

  @override
  State<_CapsuleNavButton> createState() => _CapsuleNavButtonState();
}

class _CapsuleNavButtonState extends State<_CapsuleNavButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44.0,
      height: 44.0,
      child: IgnorePointer(
        ignoring: !widget.isVisible,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          opacity: widget.isVisible ? 1.0 : 0.0,
          child: AnimatedScale(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            scale: widget.isVisible ? 1.0 : 0.72,
            child: Tooltip(
              message: widget.tooltip,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) => setState(() => _isPressed = true),
                onTapUp: (_) {
                  setState(() => _isPressed = false);
                  HapticFeedback.lightImpact();
                  widget.onTap();
                },
                onTapCancel: () => setState(() => _isPressed = false),
                child: AnimatedScale(
                  scale: _isPressed ? 0.85 : 1.0,
                  duration: const Duration(milliseconds: 120),
                  curve: Curves.easeOutBack,
                  child: Container(
                    width: 44.0,
                    height: 44.0,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isPressed
                          ? widget.indicatorColor.withValues(alpha: 0.12)
                          : Colors.transparent,
                    ),
                    child: Icon(
                      widget.icon,
                      size: 28.0,
                      color: widget.indicatorColor,
                    ),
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

/// Título y botón central de referencia bíblica dentro de la cápsula
class _CapsuleReferenceTitle extends StatefulWidget {
  final String fullText;
  final String shortText;
  final int slideDirection;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final Color indicatorColor;
  final String fontFamily;
  final double fontSize;

  const _CapsuleReferenceTitle({
    Key? key,
    required this.fullText,
    required this.shortText,
    this.slideDirection = 1,
    required this.onTap,
    required this.onLongPress,
    required this.indicatorColor,
    required this.fontFamily,
    required this.fontSize,
  }) : super(key: key);

  @override
  State<_CapsuleReferenceTitle> createState() => _CapsuleReferenceTitleState();
}

class _CapsuleReferenceTitleState extends State<_CapsuleReferenceTitle> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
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
        child: AnimatedScale(
          scale: _isPressed ? 0.94 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutBack,
          child: Container(
            height: 44.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22.0),
              color: _isPressed
                  ? widget.indicatorColor.withValues(alpha: 0.08)
                  : Colors.transparent,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final textStyle = TextStyle(
                  fontFamily: widget.fontFamily,
                  fontSize: widget.fontSize,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.3,
                  color: widget.indicatorColor,
                );

                final painter = TextPainter(
                  text: TextSpan(text: widget.fullText, style: textStyle),
                  maxLines: 1,
                  textDirection: TextDirection.ltr,
                  textScaler: MediaQuery.textScalerOf(context),
                )..layout();

                final bool fits = constraints.maxWidth.isFinite
                    ? painter.width <= (constraints.maxWidth - 4)
                    : true;
                final String displayText =
                    fits ? widget.fullText : widget.shortText;

                return ClipRect(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder:
                        (Widget? currentChild, List<Widget> previousChildren) {
                      return Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          ...previousChildren,
                          if (currentChild != null) currentChild,
                        ],
                      );
                    },
                    transitionBuilder: (child, animation) {
                      final bool isIncoming =
                          child.key == ValueKey(displayText);
                      final double sign = isIncoming
                          ? widget.slideDirection.toDouble()
                          : -widget.slideDirection.toDouble();
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: Offset(sign * 0.14, 0.0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: Text(
                      displayText,
                      key: ValueKey(displayText),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.clip,
                      style: textStyle,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Cápsula acrílica superior dedicada a la paleta de colores de resaltado
class _HighlightColorsDock extends StatelessWidget {
  final BiblePageController biblePageController;
  final ReadPreferencesController readPrefs;
  final double blur;
  final Border border;
  final Color borderColor;
  final Gradient? gradient;
  final Color canvasColor;
  final List<BoxShadow> shadows;

  const _HighlightColorsDock({
    required this.biblePageController,
    required this.readPrefs,
    required this.blur,
    required this.border,
    required this.borderColor,
    required this.gradient,
    required this.canvasColor,
    required this.shadows,
  });

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<ColorPalette>();
    final List<Color> highlightColors = palette?.highlights ??
        const [
          Color(0x2EE0533C),
          Color(0x30F29938),
          Color(0x2E1EC4DF),
          Color(0x2B3B82F6),
          Color(0x2CE24C94),
        ];

    return GlassContainer(
      width: double.infinity,
      height: 44.0,
      enableAcrylic: readPrefs.enableAcrylicEffect,
      enableShadows: readPrefs.enableShadows,
      blur: blur,
      borderRadius: BorderRadius.circular(30.0),
      border: border,
      gradient: gradient,
      color: readPrefs.enableAcrylicEffect ? null : canvasColor,
      boxShadow: shadows,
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
          child: ListView.builder(
            key: const PageStorageKey('highlight_colors_scroll'),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: highlightColors.length,
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            itemBuilder: (context, index) {
              return _DockColorCircle(
                color: highlightColors[index],
                onTap: () => biblePageController.addToHighlighter(index),
                borderColor: borderColor,
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Contenido de acciones de versículo dentro de la cápsula inferior
class _VerseActionContent extends StatelessWidget {
  final BiblePageController biblePageController;
  final Color borderColor;
  final Color indicatorColor;
  final bool isDark;

  const _VerseActionContent({
    Key? key,
    required this.biblePageController,
    required this.borderColor,
    required this.indicatorColor,
    required this.isDark,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Row(
        children: [
          Expanded(
            child: _DockActionButton(
              icon: Icons.close_rounded,
              label: 'Cancelar',
              tooltip: 'Cancelar',
              onTap: biblePageController.cancelSelectionModeOnTap,
              indicatorColor: indicatorColor,
            ),
          ),
          Expanded(
            child: _DockActionButton(
              icon: Icons.copy_rounded,
              label: 'Copiar',
              tooltip: 'Copiar versículos',
              onTap: biblePageController.copyVersesToClipboard,
              indicatorColor: indicatorColor,
            ),
          ),
          Expanded(
            child: _DockActionButton(
              icon: Icons.format_color_reset_rounded,
              label: 'Quitar',
              tooltip: 'Quitar resaltado',
              onTap: biblePageController.removeFromHighlighter,
              indicatorColor: indicatorColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Botón elástico para acciones de versículo dentro del dock
class _DockActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;
  final Color indicatorColor;

  const _DockActionButton({
    Key? key,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
    required this.indicatorColor,
  }) : super(key: key);

  @override
  State<_DockActionButton> createState() => _DockActionButtonState();
}

class _DockActionButtonState extends State<_DockActionButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) {
          setState(() => _isPressed = false);
          HapticFeedback.lightImpact();
          widget.onTap();
        },
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedScale(
          scale: _isPressed ? 0.90 : 1.0,
          duration: const Duration(milliseconds: 130),
          curve: Curves.easeOutBack,
          child: Container(
            height: 38.0,
            padding: const EdgeInsets.symmetric(horizontal: 6.0),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19.0),
              color: _isPressed
                  ? widget.indicatorColor.withValues(alpha: 0.12)
                  : Colors.transparent,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    widget.icon,
                    size: 18.0,
                    color: widget.indicatorColor,
                  ),
                  const SizedBox(width: 5.0),
                  Text(
                    widget.label,
                    maxLines: 1,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: 13.0,
                      fontWeight: FontWeight.w600,
                      color: widget.indicatorColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Círculo táctil interactivo para seleccionar color de resaltado
class _DockColorCircle extends StatefulWidget {
  final Color color;
  final VoidCallback onTap;
  final Color borderColor;

  const _DockColorCircle({
    Key? key,
    required this.color,
    required this.onTap,
    required this.borderColor,
  }) : super(key: key);

  @override
  State<_DockColorCircle> createState() => _DockColorCircleState();
}

class _DockColorCircleState extends State<_DockColorCircle> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6.5),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) {
            setState(() => _isPressed = false);
            HapticFeedback.lightImpact();
            widget.onTap();
          },
          onTapCancel: () => setState(() => _isPressed = false),
          child: AnimatedScale(
            scale: _isPressed ? 0.85 : 1.0,
            duration: const Duration(milliseconds: 130),
            curve: Curves.easeOutBack,
            child: Container(
              width: 32.0,
              height: 32.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: 0.92),
                border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white.withValues(alpha: 0.42)
                      : Colors.black.withValues(alpha: 0.14),
                  width: 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.34),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
