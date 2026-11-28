import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:yhwh/bibles/RVR60/rvr60_titles.dart';
import 'package:yhwh/bibles/RVR60/rvr60_verses.dart';
import 'package:yhwh/classes/ColorPalette.dart';
import 'package:yhwh/controllers/BiblePageController.dart';
import 'package:yhwh/controllers/MainPageController.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/data/Define.dart';
import 'package:yhwh/models/highlighterItem.dart';
import 'package:yhwh/pages/ReadPreferences.dart';
import 'package:yhwh/widgets/GlassContainer.dart';
import 'package:yhwh/widgets/Verse.dart';

/// Panel inferior acrílico para leer un pasaje resaltado (gemelo visual de `ReferenceBottomSheet` y `CommentaryBottomSheet`).
class HighlighterBottomSheet extends StatefulWidget {
  final HighlighterItem highlighterItem;
  final void Function(int book, int chapter, int verse) onOpenInBible;

  const HighlighterBottomSheet({
    Key? key,
    required this.highlighterItem,
    required this.onOpenInBible,
  }) : super(key: key);

  static Future<void> show({
    required BuildContext context,
    required HighlighterItem highlighterItem,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isDismissible: true,
      enableDrag: false,
      isScrollControlled: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.transparent,
      builder: (ctx) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (ModalRoute.of(ctx)?.isCurrent == true) {
                  Navigator.of(ctx).maybePop();
                }
              },
              child: const SizedBox.expand(),
            ),
          ),
          HighlighterBottomSheet(
            highlighterItem: highlighterItem,
            onOpenInBible: (book, chapter, verse) {
              final bibleCtrl = Get.find<BiblePageController>();
              bibleCtrl.cancelSelectionModeOnTap();
              if (Get.isRegistered<MainPageController>()) {
                Get.find<MainPageController>().bottomNavigationBarOnTap(0);
              }
              bibleCtrl.setReferenceSafeScroll(book, chapter, verse);
            },
          ),
        ],
      ),
    );
  }

  @override
  State<HighlighterBottomSheet> createState() => _HighlighterBottomSheetState();
}

class _HighlighterBottomSheetState extends State<HighlighterBottomSheet> {
  late final DraggableScrollableController _sheetController;
  final List<_LoadedVerseEntry> _verses = [];
  bool _isDismissing = false;
  bool _copied = false;
  double? _dragStartSheetSize;

  @override
  void initState() {
    super.initState();
    _sheetController = DraggableScrollableController();
    _loadVersesSync();
  }

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  void _loadVersesSync() {
    _verses.clear();
    for (final int v in widget.highlighterItem.verses) {
      final raw = rvr60_verses[
              '${widget.highlighterItem.book}:${widget.highlighterItem.chapter}:$v'] ??
          '';
      _verses.add(_LoadedVerseEntry(verseNumber: v, rawText: raw));
    }
  }

  void _safeCloseSheet() {
    if (_isDismissing) return;
    _isDismissing = true;
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).maybePop();
    }
  }

  void _handleFlingOrSnap({
    required double velocity,
    required double currentSize,
    required double compactSize,
    required double minSize,
    required double expandedSize,
  }) {
    if (_isDismissing || !_sheetController.isAttached) return;

    if (velocity > 350) {
      _sheetController.animateTo(
        expandedSize,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    } else if (velocity < -350) {
      if (currentSize > compactSize + 0.08) {
        _sheetController.animateTo(
          compactSize,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        );
      } else {
        _safeCloseSheet();
      }
    } else {
      final double midPoint = (compactSize + expandedSize) / 2;
      if (currentSize > midPoint) {
        _sheetController.animateTo(
          expandedSize,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      } else if (currentSize < (compactSize + minSize) / 2) {
        _safeCloseSheet();
      } else {
        _sheetController.animateTo(
          compactSize,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  String _formatVersesRange(List<int> verses) {
    if (verses.isEmpty) return '';
    final List<List<int>> groups = [];
    for (final v in verses) {
      if (groups.isEmpty || v != groups.last.last + 1) {
        groups.add([v]);
      } else {
        groups.last.add(v);
      }
    }
    return groups
        .map((g) => g.length > 1 ? '${g.first}-${g.last}' : '${g.first}')
        .join(', ');
  }

  String _stripMarkup(String raw) {
    return raw
        .replaceAll(RegExp(r'<f>.*?</f>'), '')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('*', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<void> _copyVerses(String referenceTitle) async {
    if (_verses.isEmpty) return;
    HapticFeedback.selectionClick();
    final buffer = StringBuffer('$referenceTitle\n\n');
    for (final entry in _verses) {
      buffer.writeln('${entry.verseNumber} ${_stripMarkup(entry.rawText)}');
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString().trim()));
    if (!mounted) return;
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color indicatorColor = Theme.of(context).indicatorColor;
    final Color canvasColor = Theme.of(context).canvasColor;
    final ColorPalette? palette = Theme.of(context).extension<ColorPalette>();
    final Color accentColor = palette?.referenceText ??
        (isDark ? const Color(0xFFE5C064) : const Color(0xFFE36414));
    final Color highlightColor = ColorPalette.getDynamicHighlightColor(
      context,
      widget.highlighterItem.color,
    );

    return GetBuilder<ReadPreferencesController>(
      init: ReadPreferencesController(),
      builder: (readPrefs) {
        final double baseFontSize = readPrefs.currentFontSize;
        final double headerFontSize =
            (baseFontSize * 0.92).clamp(17.0, 26.0);
        final double blur = isDark
            ? ControlCenterVisualConfig.darkBlurSigma
            : ControlCenterVisualConfig.lightBlurSigma;

        final Color borderColor = indicatorColor.withValues(
          alpha: isDark ? 0.14 : 0.10,
        );
        final Color topBorderColor = indicatorColor.withValues(
          alpha: isDark
              ? ControlCenterVisualConfig.darkSheetTopBorderAlpha
              : ControlCenterVisualConfig.lightSheetTopBorderAlpha,
        );

        final Gradient? panelGradient = readPrefs.enableAcrylicEffect
            ? (isDark
                ? LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      canvasColor.withValues(
                        alpha: ControlCenterVisualConfig.darkPanelBottomAlpha,
                      ),
                      canvasColor.withValues(
                        alpha: ControlCenterVisualConfig.darkPanelTopAlpha,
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
            : null;

        final Gradient neutralGradient = isDark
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
              );

        final Gradient activeGradient = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accentColor.withValues(alpha: isDark ? 0.90 : 0.95),
            accentColor.withValues(alpha: isDark ? 0.72 : 0.80),
          ],
        );

        final String bookName = readPrefs.isVisualImpaired
            ? (intToAbreviatura[widget.highlighterItem.book] ??
                intToBook[widget.highlighterItem.book] ??
                '')
            : (intToBook[widget.highlighterItem.book] ?? '');
        final String rangeStr =
            _formatVersesRange(widget.highlighterItem.verses);
        final String referenceTitle =
            '$bookName ${widget.highlighterItem.chapter}:$rangeStr';

        final double compactSize = _verses.length > 2 ? 0.62 : 0.48;
        const double minSize = 0.25;
        const double expandedSize = 0.88;

        return NotificationListener<DraggableScrollableNotification>(
          onNotification: (notification) {
            if (notification.extent <= minSize + 0.01 && !_isDismissing) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _safeCloseSheet();
              });
            }
            return false;
          },
          child: DraggableScrollableSheet(
            controller: _sheetController,
            initialChildSize: compactSize,
            minChildSize: minSize,
            maxChildSize: expandedSize,
            snap: true,
            snapSizes: [compactSize, expandedSize],
            builder: (context, scrollController) {
              return GlassContainer(
                enableAcrylic: readPrefs.enableAcrylicEffect,
                enableShadows: readPrefs.enableShadows,
                blur: blur,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28.0),
                ),
                border: Border(
                  top: BorderSide(
                    color: topBorderColor,
                    width: ControlCenterVisualConfig.sheetTopBorderWidth,
                  ),
                ),
                gradient: panelGradient,
                color: readPrefs.enableAcrylicEffect ? null : canvasColor,
                boxShadow: [
                  if (readPrefs.enableShadows)
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
                      blurRadius: 24,
                      offset: const Offset(0, -6),
                    ),
                ],
                child: Column(
                  children: [
                    // Encabezado arrastrable para cerrar o expandir
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragStart: (_) {
                        if (_sheetController.isAttached) {
                          _dragStartSheetSize = _sheetController.size;
                        }
                      },
                      onVerticalDragUpdate: (details) {
                        if (!_sheetController.isAttached || _isDismissing) return;
                        final screenHeight = MediaQuery.of(context).size.height;
                        if (screenHeight <= 0) return;
                        final deltaFraction = details.delta.dy / screenHeight;
                        final newSize = (_sheetController.size - deltaFraction)
                            .clamp(minSize, expandedSize);
                        _sheetController.jumpTo(newSize);
                      },
                      onVerticalDragEnd: (details) {
                        final double velocity =
                            -(details.primaryVelocity ?? 0.0);
                        final double currentSize = _sheetController.isAttached
                            ? _sheetController.size
                            : compactSize;
                        final double sizeForDecision = (velocity.abs() > 350)
                            ? (_dragStartSheetSize ?? currentSize)
                            : currentSize;
                        _dragStartSheetSize = null;
                        _handleFlingOrSnap(
                          velocity: velocity,
                          currentSize: sizeForDecision,
                          compactSize: compactSize,
                          minSize: minSize,
                          expandedSize: expandedSize,
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(36, 8, 36, 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Handle superior
                            Container(
                              width: 36,
                              height: 4,
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: indicatorColor.withValues(
                                  alpha: isDark ? 0.25 : 0.18,
                                ),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Ícono circular de resaltado con el color del resaltado (igual que los otros paneles)
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: highlightColor
                                        .withValues(alpha: isDark ? 0.18 : 0.14),
                                    border: Border.all(
                                      color: highlightColor
                                          .withValues(alpha: isDark ? 0.40 : 0.30),
                                      width: 1.0,
                                    ),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      Icons.bookmark_rounded,
                                      size: 18,
                                      color: highlightColor.withValues(alpha: 1.0),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    referenceTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textScaler: TextScaler.noScaling,
                                    style: TextStyle(
                                      fontFamily: readPrefs.currentFontFamily,
                                      fontWeight: FontWeight.bold,
                                      fontSize: headerFontSize,
                                      color: indicatorColor,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _SheetActionCircle(
                                  tooltip: _copied ? 'Copiado' : 'Copiar',
                                  icon: _copied
                                      ? Icons.check_rounded
                                      : Icons.copy_rounded,
                                  iconColor: indicatorColor,
                                  gradient: neutralGradient,
                                  borderColor: borderColor,
                                  onTap: () => _copyVerses(referenceTitle),
                                ),
                                const SizedBox(width: 6),
                                _SheetActionCircle(
                                  tooltip: 'Abrir en la Biblia',
                                  icon: Icons.open_in_new_rounded,
                                  iconColor:
                                      isDark ? canvasColor : Colors.white,
                                  gradient: activeGradient,
                                  borderColor: borderColor,
                                  onTap: () {
                                    HapticFeedback.mediumImpact();
                                    _safeCloseSheet();
                                    widget.onOpenInBible(
                                      widget.highlighterItem.book,
                                      widget.highlighterItem.chapter,
                                      widget.highlighterItem.verses.first,
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Cuerpo de versículos resaltados
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, bodyConstraints) {
                          return NotificationListener<ScrollNotification>(
                            onNotification: (notification) {
                              if (_isDismissing) return false;
                              if (notification.metrics.axis == Axis.vertical &&
                                  _sheetController.isAttached) {
                                if (notification is ScrollStartNotification &&
                                    notification.dragDetails != null) {
                                  _dragStartSheetSize = _sheetController.size;
                                } else if (notification
                                    is ScrollEndNotification) {
                                  if (notification.metrics.pixels <= 0.0 &&
                                      notification.dragDetails != null) {
                                    final double velocity = -(notification
                                            .dragDetails?.primaryVelocity ??
                                        0.0);
                                    final double currentSize =
                                        _sheetController.size;
                                    final double sizeForDecision =
                                        (velocity.abs() > 350)
                                            ? (_dragStartSheetSize ??
                                                currentSize)
                                            : currentSize;
                                    if (velocity < -350 ||
                                        sizeForDecision <
                                            (compactSize + minSize) / 2) {
                                      WidgetsBinding.instance
                                          .addPostFrameCallback((_) {
                                        _handleFlingOrSnap(
                                          velocity: velocity,
                                          currentSize: sizeForDecision,
                                          compactSize: compactSize,
                                          minSize: minSize,
                                          expandedSize: expandedSize,
                                        );
                                      });
                                    }
                                  }
                                  _dragStartSheetSize = null;
                                }
                              }
                              return false;
                            },
                            child: RepaintBoundary(
                              child: ListView.builder(
                                controller: scrollController,
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  4,
                                  24,
                                  24,
                                ),
                                itemCount: _verses.length,
                                itemBuilder: (context, idx) {
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      top: (idx > 0 &&
                                              _verses[idx].verseNumber !=
                                                  _verses[idx - 1].verseNumber +
                                                      1)
                                          ? 12.0
                                          : 0.0,
                                    ),
                                    child: Verse(
                                      verseNumber: _verses[idx].verseNumber,
                                      text: _verses[idx].rawText,
                                      title: rvr60_titles[
                                                  '${widget.highlighterItem.book}:${widget.highlighterItem.chapter}:${_verses[idx].verseNumber}']
                                              ?.toString() ??
                                          '',
                                      highlight: false,
                                      selected: false,
                                      colorHighlight: Colors.transparent,
                                      colorNumber:
                                          indicatorColor.withAlpha(145),
                                      colorText: indicatorColor,
                                      fontSize: baseFontSize,
                                      fontHeight: readPrefs.fontHeight,
                                      fontLetterSeparation:
                                          readPrefs.fontLetterSeparation,
                                      fontFamily: readPrefs.currentFontFamily,
                                      isFirstVerseShowed: idx == 0,
                                      isJustified: readPrefs.isJustified,
                                      onFootnoteTap: (_) {},
                                      onReferenceTap: (_, __, ___, ____) {},
                                    ),
                                  );
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _LoadedVerseEntry {
  final int verseNumber;
  final String rawText;

  const _LoadedVerseEntry({
    required this.verseNumber,
    required this.rawText,
  });
}

class _SheetActionCircle extends StatefulWidget {
  final String tooltip;
  final IconData icon;
  final Color iconColor;
  final Gradient gradient;
  final Color borderColor;
  final VoidCallback onTap;

  const _SheetActionCircle({
    required this.tooltip,
    required this.icon,
    required this.iconColor,
    required this.gradient,
    required this.borderColor,
    required this.onTap,
  });

  @override
  State<_SheetActionCircle> createState() => _SheetActionCircleState();
}

class _SheetActionCircleState extends State<_SheetActionCircle> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) {
          setState(() => _isPressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedScale(
          scale: _isPressed ? 0.88 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutBack,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: widget.gradient,
              border: Border.all(color: widget.borderColor, width: 1.0),
            ),
            child: Icon(widget.icon, size: 17, color: widget.iconColor),
          ),
        ),
      ),
    );
  }
}
