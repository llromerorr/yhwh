import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:yhwh/bibles/RVR60/rvr60_titles.dart';
import 'package:yhwh/classes/BibleManager.dart';
import 'package:yhwh/classes/ColorPalette.dart';
import 'package:yhwh/classes/StudyAssetsRepository.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/data/Define.dart';
import 'package:yhwh/data/valuesOfBooks.dart';
import 'package:yhwh/pages/ReadPreferences.dart';
import 'package:yhwh/widgets/GlassContainer.dart';
import 'package:yhwh/widgets/StudyRichText.dart';
import 'package:yhwh/widgets/Verse.dart';

class _InlineBiblePreview {
  final int book;
  final int chapter;
  final int verseFrom;
  final int verseTo;
  final String title;
  final List<String> rawVerses;

  const _InlineBiblePreview({
    required this.book,
    required this.chapter,
    required this.verseFrom,
    required this.verseTo,
    required this.title,
    required this.rawVerses,
  });
}

/// Panel inferior minimalista de Comentarios Bíblicos (gemelo visual de `ReferenceBottomSheet`).
/// - Fila superior con etiquetas limpias (`Matthew H.`, `MacArthur`, `Diario Vivir`, `Plenitud`, `Ryrie`, `Wiersbe`)
/// - Deslizamiento horizontal entre comentarios
/// - Tipografía 100% adaptable a `ReadPreferencesController` (`16–36 pt`)
/// - Vista previa de citas internas tocables **sin cerrar** el panel ni perder el ritmo de lectura
class CommentaryBottomSheet extends StatefulWidget {
  final String verseReferenceTitle;
  final List<VerseCommentaryEntry> commentaries;
  final void Function(int book, int chapter, int verse) onNavigate;

  const CommentaryBottomSheet({
    Key? key,
    required this.verseReferenceTitle,
    required this.commentaries,
    required this.onNavigate,
  }) : super(key: key);

  static Future<void> show({
    required BuildContext context,
    required String verseReferenceTitle,
    required List<VerseCommentaryEntry> commentaries,
    required void Function(int book, int chapter, int verse) onNavigate,
    required VoidCallback onDismissed,
  }) {
    return showModalBottomSheet(
      context: context,
      isDismissible: true,
      enableDrag: false,
      isScrollControlled: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.transparent,
      builder: (ctx) => SizedBox.expand(
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(ctx).pop(),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: CommentaryBottomSheet(
                verseReferenceTitle: verseReferenceTitle,
                commentaries: commentaries,
                onNavigate: onNavigate,
              ),
            ),
          ],
        ),
      ),
    ).then((_) => onDismissed());
  }

  @override
  State<CommentaryBottomSheet> createState() => _CommentaryBottomSheetState();
}

class _CommentaryBottomSheetState extends State<CommentaryBottomSheet> {
  static const String _preferredSourceStorageKey = 'preferredCommentarySourceId';
  final GetStorage _storage = GetStorage();

  int _activeIndex = 0;
  late final DraggableScrollableController _sheetController;
  final ScrollController _pillScrollController = ScrollController();
  late final List<GlobalKey> _pillKeys;
  double _slideDirection = 1.0;
  double _horizontalDragDelta = 0.0;
  ScrollController? _activeScrollController;
  double _savedCommentaryScrollOffset = 0.0;
  bool _isDismissing = false;
  double? _dragStartSheetSize;

  _InlineBiblePreview? _inlinePreview;
  bool _isLoadingPreview = false;

  @override
  void initState() {
    super.initState();
    _sheetController = DraggableScrollableController();
    _pillKeys = List.generate(widget.commentaries.length, (_) => GlobalKey());
    final String preferredId =
        _storage.read<String>(_preferredSourceStorageKey) ?? 'ma';
    final int matchedIdx =
        widget.commentaries.indexWhere((c) => c.sourceId == preferredId);
    if (matchedIdx > 0) {
      _activeIndex = matchedIdx;
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToPill(matchedIdx));
    }
  }

  @override
  void dispose() {
    _pillScrollController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  void _exitInlinePreview() {
    if (_inlinePreview == null) return;
    HapticFeedback.selectionClick();
    final double targetOffset = _savedCommentaryScrollOffset;
    setState(() => _inlinePreview = null);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_activeScrollController != null && _activeScrollController!.hasClients) {
        final maxExt = _activeScrollController!.position.maxScrollExtent;
        _activeScrollController!.jumpTo(targetOffset.clamp(0.0, maxExt));
      }
    });
  }

  void _safeCloseSheet() {
    if (_isDismissing) return;
    _isDismissing = true;
    if (mounted) {
      Navigator.of(context).pop();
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
      // Fling hacia arriba -> expandir al máximo
      _sheetController.animateTo(
        expandedSize,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    } else if (velocity < -350) {
      // Fling hacia abajo: primero contrae a la mitad, luego cierra en segundo paso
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
      // Arrastre suave: snap por umbral de posición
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

  void _switchToCommentary(int index, {double direction = 1.0}) {
    if (_activeIndex == index) return;
    HapticFeedback.selectionClick();
    _storage.write(_preferredSourceStorageKey, widget.commentaries[index].sourceId);
    setState(() {
      _slideDirection = direction;
      _activeIndex = index;
    });
    if (_activeScrollController != null &&
        _activeScrollController!.hasClients &&
        _activeScrollController!.offset > 0) {
      _activeScrollController!.jumpTo(0.0);
    }
    _scrollToPill(index);
  }

  void _scrollToPill(int index) {
    if (index < 0 || index >= _pillKeys.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final keyContext = _pillKeys[index].currentContext;
      if (keyContext == null) return;
      final scrollable = Scrollable.maybeOf(keyContext);
      if (scrollable == null || scrollable.position.maxScrollExtent <= 0) return;
      Scrollable.ensureVisible(
        keyContext,
        alignment: 0.5,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _openInlineBibleRef(
    int book,
    int chapter,
    int verseFrom,
    int verseTo,
    bool isVisualImpaired,
  ) async {
    HapticFeedback.selectionClick();
    if (_inlinePreview == null &&
        _activeScrollController != null &&
        _activeScrollController!.hasClients) {
      _savedCommentaryScrollOffset = _activeScrollController!.offset;
    }
    setState(() => _isLoadingPreview = true);
    final chapterVerses = await BibleManager().getChapter(book: book, chapter: chapter);
    if (!mounted) return;

    final int maxV = (book >= 1 &&
            book <= valuesOfBooks.length &&
            chapter >= 1 &&
            chapter <= (valuesOfBooks[book - 1] as List).length)
        ? (valuesOfBooks[book - 1][chapter - 1] as int)
        : chapterVerses.length;
    final int safeStart = verseFrom.clamp(1, maxV > 0 ? maxV : 1);
    final int safeEnd = (verseTo >= maxV || verseTo == 176)
        ? (maxV > 0 ? maxV : safeStart)
        : verseTo.clamp(safeStart, maxV > 0 ? maxV : safeStart);
    final List<String> selectedRaw = [];
    for (int v = safeStart; v <= safeEnd; v++) {
      if (v - 1 >= 0 && v - 1 < chapterVerses.length) {
        selectedRaw.add(chapterVerses[v - 1]);
      }
    }

    final bookName = isVisualImpaired
        ? (intToAbreviatura[book] ?? intToBook[book] ?? '')
        : (intToBook[book] ?? '');
    final bool isWholeChapter = safeStart == 1 && safeEnd == maxV;
    final title = isWholeChapter
        ? '$bookName $chapter'
        : (safeEnd > safeStart
            ? '$bookName $chapter:$safeStart-$safeEnd'
            : '$bookName $chapter:$safeStart');

    setState(() {
      _isLoadingPreview = false;
      _inlinePreview = _InlineBiblePreview(
        book: book,
        chapter: chapter,
        verseFrom: safeStart,
        verseTo: safeEnd,
        title: title,
        rawVerses: selectedRaw,
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_activeScrollController != null && _activeScrollController!.hasClients) {
        _activeScrollController!.jumpTo(0.0);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ReadPreferencesController>(
      builder: (readPrefs) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final indicatorColor = Theme.of(context).indicatorColor;
        final canvasColor = Theme.of(context).canvasColor;
        final palette = Theme.of(context).extension<ColorPalette>();
        final accentColor = isDark
            ? (palette?.referenceText ?? const Color(0xFFE5C064))
            : (palette?.referenceText ?? const Color(0xFFE36414));

        final screenHeight = MediaQuery.of(context).size.height;
        final screenWidth = MediaQuery.of(context).size.width;

        final baseFontSize = readPrefs.currentFontSize;
        final headerFontSize = (baseFontSize * 0.90).clamp(16.0, 26.0);
        final contentFontSize = (baseFontSize - 2).clamp(13.0, 32.0);
        final metaFontSize = (baseFontSize * 0.72).clamp(12.5, 19.0);
        final pillFontSize = (baseFontSize * 0.80).clamp(13.0, 30.0);
        final pillHorizontalPadding = (pillFontSize * 0.85).clamp(12.0, 26.0);
        final pillVerticalPadding = (pillFontSize * 0.24).clamp(3.5, 5.5);

        final topBorderColor = indicatorColor.withValues(alpha: isDark ? 0.45 : 0.22);
        final borderColor = indicatorColor.withValues(alpha: isDark ? 0.18 : 0.14);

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

        final activeGradient = isDark
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  indicatorColor,
                  indicatorColor.withValues(alpha: 0.85),
                ],
              )
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF2E2E34),
                  Color(0xFF111114),
                ],
              );

        final bool hasMultiple = widget.commentaries.length > 1;
        final VerseCommentaryEntry activeEntry = widget.commentaries[_activeIndex];
        final bool inInlinePreview = _inlinePreview != null;

        final double minRequiredHeight = (hasMultiple && !inInlinePreview)
            ? (160.0 + pillFontSize * 1.6).clamp(175.0, 250.0)
            : 125.0;
        final double minSize = (minRequiredHeight / screenHeight).clamp(0.20, 0.35);
        final double compactSize = 0.44.clamp(minSize + 0.05, 0.60);
        const double expandedSize = 0.85;

        return PopScope(
          canPop: !inInlinePreview,
          onPopInvokedWithResult: (bool didPop, dynamic _) {
            if (!didPop && inInlinePreview) {
              _exitInlinePreview();
            }
          },
          child: DraggableScrollableSheet(
          controller: _sheetController,
          initialChildSize: compactSize,
          minChildSize: minSize,
          maxChildSize: expandedSize,
          expand: false,
          snap: true,
          snapSizes: [compactSize],
          shouldCloseOnMinExtent: false,
          builder: (BuildContext sheetContext, ScrollController scrollController) {
            _activeScrollController = scrollController;

            final Widget sheetBody = MediaQuery(
              data: MediaQuery.of(sheetContext).copyWith(
                textScaler: TextScaler.noScaling,
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    screenWidth < 360 ? 14 : 18,
                    8,
                    screenWidth < 360 ? 14 : 18,
                    18,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Tirador + Encabezado
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onVerticalDragStart: (_) {
                          if (_sheetController.isAttached) {
                            _dragStartSheetSize = _sheetController.size;
                          }
                        },
                        onVerticalDragUpdate: (details) {
                          if (_sheetController.isAttached) {
                            final double delta = -details.delta.dy;
                            final double deltaSize = _sheetController.pixelsToSize(delta);
                            final double targetSize = (_sheetController.size + deltaSize)
                                .clamp(minSize, expandedSize);
                            _sheetController.jumpTo(targetSize);
                          }
                        },
                        onVerticalDragEnd: (details) {
                          if (_sheetController.isAttached) {
                            final double velocity = -(details.primaryVelocity ?? 0.0);
                            final double currentSize = _sheetController.size;
                            final double sizeForDecision = (velocity.abs() > 350)
                                ? (_dragStartSheetSize ?? currentSize)
                                : currentSize;
                            _handleFlingOrSnap(
                              velocity: velocity,
                              currentSize: sizeForDecision,
                              compactSize: compactSize,
                              minSize: minSize,
                              expandedSize: expandedSize,
                            );
                            _dragStartSheetSize = null;
                          }
                        },
                        onVerticalDragCancel: () => _dragStartSheetSize = null,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 48,
                                  vertical: 8,
                                ),
                                child: Container(
                                  width: 38,
                                  height: 4.5,
                                  decoration: BoxDecoration(
                                    color: indicatorColor.withValues(
                                      alpha: isDark ? 0.40 : 0.28,
                                    ),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                            ),

                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              layoutBuilder: (Widget? currentChild,
                                  List<Widget> previousChildren) {
                                return Stack(
                                  alignment: Alignment.centerLeft,
                                  children: <Widget>[
                                    ...previousChildren,
                                    if (currentChild != null) currentChild,
                                  ],
                                );
                              },
                              transitionBuilder: (child, animation) =>
                                  FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                              child: inInlinePreview
                                  ? Row(
                                      key: ValueKey(
                                          'inline_hdr_${_inlinePreview!.title}'),
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        _SheetActionCircle(
                                          tooltip: 'Volver al comentario',
                                          icon: Icons.arrow_back_rounded,
                                          iconColor: indicatorColor,
                                          gradient: neutralGradient,
                                          borderColor: borderColor,
                                          onTap: () {
                                            HapticFeedback.lightImpact();
                                            _exitInlinePreview();
                                          },
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            _inlinePreview!.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily:
                                                  readPrefs.currentFontFamily,
                                              fontWeight: FontWeight.bold,
                                              fontSize: headerFontSize,
                                              color: indicatorColor,
                                              letterSpacing: -0.3,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        _SheetActionCircle(
                                          tooltip: 'Ir al versículo',
                                          icon: Icons.open_in_new_rounded,
                                          iconColor: isDark
                                              ? canvasColor
                                              : Colors.white,
                                          gradient: activeGradient,
                                          borderColor: borderColor,
                                          onTap: () {
                                            HapticFeedback.mediumImpact();
                                            final p = _inlinePreview!;
                                            _safeCloseSheet();
                                            widget.onNavigate(
                                                p.book, p.chapter, p.verseFrom);
                                          },
                                        ),
                                      ],
                                    )
                                  : Row(
                                      key: const ValueKey('commentary_hdr_main'),
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: accentColor.withValues(
                                              alpha: isDark ? 0.15 : 0.12,
                                            ),
                                            border: Border.all(
                                              color: accentColor.withValues(
                                                alpha: isDark ? 0.35 : 0.25,
                                              ),
                                              width: 1.0,
                                            ),
                                          ),
                                          child: Center(
                                            child: Icon(
                                              Icons.menu_book_rounded,
                                              size: 18,
                                              color: accentColor,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            widget.verseReferenceTitle,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily:
                                                  readPrefs.currentFontFamily,
                                              fontWeight: FontWeight.bold,
                                              fontSize: headerFontSize,
                                              color: indicatorColor,
                                              letterSpacing: -0.3,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        _SheetActionCircle(
                                          tooltip: 'Cerrar',
                                          icon: Icons.close_rounded,
                                          iconColor: indicatorColor,
                                          gradient: neutralGradient,
                                          borderColor: borderColor,
                                          onTap: () {
                                            HapticFeedback.lightImpact();
                                            _safeCloseSheet();
                                          },
                                        ),
                                      ],
                                    ),
                            ),
                            if (hasMultiple)
                              ClipRect(
                                child: AnimatedAlign(
                                  duration: const Duration(milliseconds: 240),
                                  curve: Curves.easeOutCubic,
                                  alignment: Alignment.topCenter,
                                  heightFactor: inInlinePreview ? 0.0 : 1.0,
                                  child: IgnorePointer(
                                    ignoring: inInlinePreview,
                                    child: AnimatedOpacity(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      curve: Curves.easeOutCubic,
                                      opacity: inInlinePreview ? 0.0 : 1.0,
                                      child: Padding(
                                        padding:
                                            const EdgeInsets.only(top: 10),
                                        child: SingleChildScrollView(
                                          key: const PageStorageKey(
                                              'commentary_author_pills'),
                                    controller: _pillScrollController,
                                    scrollDirection: Axis.horizontal,
                                    physics: const BouncingScrollPhysics(),
                                    clipBehavior: Clip.antiAlias,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 4,
                                    ),
                                    child: Row(
                                      children: widget.commentaries
                                          .asMap()
                                          .entries
                                          .map((entry) {
                                        final idx = entry.key;
                                        final item = entry.value;
                                        final isSelected = _activeIndex == idx;
                                        final textColor = isSelected
                                            ? (isDark
                                                ? canvasColor
                                                : Colors.white)
                                            : indicatorColor.withValues(
                                                alpha: 0.85);
                                        return Padding(
                                          key: _pillKeys[idx],
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                          ),
                                          child: GestureDetector(
                                            onTap: () {
                                              final dir = idx > _activeIndex
                                                  ? 1.0
                                                  : -1.0;
                                              _switchToCommentary(idx,
                                                  direction: dir);
                                            },
                                            child: AnimatedScale(
                                              scale: isSelected ? 1.02 : 0.98,
                                              duration: const Duration(
                                                  milliseconds: 160),
                                              curve: Curves.easeOutCubic,
                                              child: Container(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal:
                                                      pillHorizontalPadding,
                                                  vertical: pillVerticalPadding,
                                                ),
                                                decoration: ShapeDecoration(
                                                  gradient: isSelected
                                                      ? activeGradient
                                                      : neutralGradient,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            100),
                                                    side: BorderSide(
                                                      color: isSelected
                                                          ? (isDark
                                                              ? indicatorColor
                                                                  .withValues(
                                                                      alpha:
                                                                          0.6)
                                                              : Colors
                                                                  .transparent)
                                                          : borderColor,
                                                      width: 1.0,
                                                    ),
                                                  ),
                                                  shadows: isSelected
                                                      ? [
                                                          BoxShadow(
                                                            color: Colors.black
                                                                .withValues(
                                                              alpha: isDark
                                                                  ? 0.30
                                                                  : 0.12,
                                                            ),
                                                            blurRadius: 6,
                                                            offset:
                                                                const Offset(
                                                                    0, 2),
                                                          ),
                                                        ]
                                                      : null,
                                                ),
                                                child: Text(
                                                  item.shortLabel,
                                                  textScaler:
                                                      TextScaler.noScaling,
                                                  style: TextStyle(
                                                    fontFamily: readPrefs
                                                        .currentFontFamily,
                                                    fontSize: pillFontSize,
                                                    fontWeight: isSelected
                                                        ? FontWeight.bold
                                                        : FontWeight.w600,
                                                    color: textColor,
                                                    letterSpacing: -0.2,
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
                                ),
                                ),
                              ),
                            const SizedBox(height: 10),
                          ],
                        ),
                      ),

                      // Cuerpo principal animado (mantiene scroll nativo de sheet + posición y píldoras intactas)
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, bodyConstraints) {
                            return Stack(
                              alignment: Alignment.topLeft,
                              children: [
                                NotificationListener<ScrollNotification>(
                              onNotification: (notification) {
                                if (_isDismissing) return false;
                                if (notification.metrics.axis == Axis.vertical &&
                                    _sheetController.isAttached) {
                                  if (notification is ScrollStartNotification &&
                                      notification.dragDetails != null) {
                                    _dragStartSheetSize = _sheetController.size;
                                  } else if (notification is ScrollEndNotification) {
                                    if (notification.metrics.pixels <= 0.0 &&
                                        notification.dragDetails != null) {
                                      final double velocity =
                                          -(notification.dragDetails?.primaryVelocity ?? 0.0);
                                      final double currentSize = _sheetController.size;
                                      final double sizeForDecision = (velocity.abs() > 350)
                                          ? (_dragStartSheetSize ?? currentSize)
                                          : currentSize;
                                      if (velocity < -350 ||
                                          sizeForDecision < (compactSize + minSize) / 2) {
                                        WidgetsBinding.instance.addPostFrameCallback((_) {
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
                              child: SingleChildScrollView(
                                controller: scrollController,
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeInCubic,
                                  layoutBuilder: (Widget? currentChild,
                                      List<Widget> previousChildren) {
                                    return ClipRect(
                                      child: Stack(
                                        alignment: Alignment.topLeft,
                                        children: <Widget>[
                                          for (final prev in previousChildren)
                                            Positioned(
                                              top: 0,
                                              left: 0,
                                              right: 0,
                                              child: prev,
                                            ),
                                          if (currentChild != null)
                                            currentChild,
                                        ],
                                      ),
                                    );
                                  },
                                  transitionBuilder: (child, animation) =>
                                      FadeTransition(
                                    opacity: animation,
                                    child: ScaleTransition(
                                      scale: Tween<double>(
                                        begin: 0.975,
                                        end: 1.0,
                                      ).animate(animation),
                                      alignment: Alignment.topCenter,
                                      child: child,
                                    ),
                                  ),
                                  child: inInlinePreview
                                      ? Listener(
                                          key: ValueKey(
                                              'inline_verse_${_inlinePreview?.title}'),
                                          behavior: HitTestBehavior.opaque,
                                          child: ConstrainedBox(
                                            constraints: BoxConstraints(
                                              minHeight:
                                                  bodyConstraints.maxHeight,
                                            ),
                                            child: SizedBox(
                                              width: double.infinity,
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  for (int idx = 0;
                                                      idx <
                                                          _inlinePreview!
                                                              .rawVerses.length;
                                                      idx++)
                                                    Verse(
                                                      verseNumber:
                                                          _inlinePreview!
                                                                  .verseFrom +
                                                              idx,
                                                      text: _inlinePreview!
                                                          .rawVerses[idx],
                                                      title: rvr60_titles[
                                                                  '${_inlinePreview!.book}:${_inlinePreview!.chapter}:${_inlinePreview!.verseFrom + idx}']
                                                              ?.toString() ??
                                                          '',
                                                      highlight: false,
                                                      selected: false,
                                                      colorHighlight:
                                                          Colors.transparent,
                                                      colorNumber:
                                                          indicatorColor
                                                              .withAlpha(145),
                                                      colorText: indicatorColor,
                                                      fontSize:
                                                          (baseFontSize - 2)
                                                              .clamp(13.0, 32.0),
                                                      fontHeight:
                                                          readPrefs.fontHeight,
                                                      fontLetterSeparation:
                                                          readPrefs
                                                              .fontLetterSeparation,
                                                      fontFamily: readPrefs
                                                          .currentFontFamily,
                                                      isFirstVerseShowed:
                                                          idx == 0,
                                                      isJustified:
                                                          readPrefs.isJustified,
                                                      onFootnoteTap: (_) {},
                                                      onReferenceTap: (_, __,
                                                          ___, ____) {},
                                                    ),
                                                  const SizedBox(height: 16),
                                                ],
                                              ),
                                            ),
                                          ),
                                        )
                                      : KeyedSubtree(
                                          key: const ValueKey(
                                              'commentary_body_container'),
                                          child: ConstrainedBox(
                                            constraints: BoxConstraints(
                                              minHeight:
                                                  bodyConstraints.maxHeight,
                                            ),
                                            child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onHorizontalDragStart: hasMultiple
                                            ? (_) => _horizontalDragDelta = 0.0
                                            : null,
                                        onHorizontalDragUpdate: hasMultiple
                                            ? (d) =>
                                                _horizontalDragDelta +=
                                                    d.delta.dx
                                            : null,
                                        onHorizontalDragEnd: hasMultiple
                                            ? (details) {
                                                final double vx =
                                                    details.primaryVelocity ??
                                                        0.0;
                                                if (vx < -220 ||
                                                    _horizontalDragDelta <
                                                        -50) {
                                                  if (_activeIndex <
                                                      widget.commentaries
                                                              .length -
                                                          1) {
                                                    _switchToCommentary(
                                                      _activeIndex + 1,
                                                      direction: 1.0,
                                                    );
                                                  }
                                                } else if (vx > 220 ||
                                                    _horizontalDragDelta > 50) {
                                                  if (_activeIndex > 0) {
                                                    _switchToCommentary(
                                                      _activeIndex - 1,
                                                      direction: -1.0,
                                                    );
                                                  }
                                                }
                                                _horizontalDragDelta = 0.0;
                                              }
                                            : null,
                                        child: AnimatedSwitcher(
                                          duration:
                                              const Duration(milliseconds: 200),
                                          switchInCurve: Curves.easeOutCubic,
                                          switchOutCurve: Curves.easeInCubic,
                                          layoutBuilder: (Widget? currentChild,
                                              List<Widget> previousChildren) {
                                            return Stack(
                                              alignment: Alignment.topLeft,
                                              children: <Widget>[
                                                ...previousChildren,
                                                if (currentChild != null)
                                                  currentChild,
                                              ],
                                            );
                                          },
                                          transitionBuilder:
                                              (child, animation) =>
                                                  FadeTransition(
                                            opacity: animation,
                                            child: SlideTransition(
                                              position: Tween<Offset>(
                                                begin: Offset(
                                                  _slideDirection * 0.12,
                                                  0.0,
                                                ),
                                                end: Offset.zero,
                                              ).animate(animation),
                                              child: child,
                                            ),
                                          ),
                                          child: KeyedSubtree(
                                            key: ValueKey('comm_$_activeIndex'),
                                            child: SizedBox(
                                              width: double.infinity,
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.fromLTRB(
                                                        12, 0, 12, 0),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    if (activeEntry
                                                        .isChapterOverview) ...[
                                                      Text(
                                                        'Panorama del capítulo',
                                                        style: TextStyle(
                                                          fontFamily: readPrefs
                                                              .currentFontFamily,
                                                          fontSize:
                                                              metaFontSize,
                                                          fontStyle:
                                                              FontStyle.italic,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: accentColor,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 8),
                                                    ],
                                                    StudyRichText(
                                                      text:
                                                          activeEntry.richText,
                                                      textAlign:
                                                          readPrefs.isJustified
                                                              ? TextAlign
                                                                  .justify
                                                              : TextAlign.start,
                                                      baseStyle: TextStyle(
                                                        fontFamily: readPrefs
                                                            .currentFontFamily,
                                                        fontSize:
                                                            contentFontSize,
                                                        height: readPrefs
                                                            .fontHeight,
                                                        letterSpacing: readPrefs
                                                            .fontLetterSeparation,
                                                        color: indicatorColor,
                                                      ),
                                                      linkColor: accentColor,
                                                      onBibleRefTap:
                                                          (b, c, v1, v2, _) {
                                                        _openInlineBibleRef(
                                                          b,
                                                          c,
                                                          v1,
                                                          v2,
                                                          readPrefs
                                                              .isVisualImpaired,
                                                        );
                                                      },
                                                    ),
                                                    const SizedBox(height: 16),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                            ),
                          ),
                        ),
                            if (_isLoadingPreview)
                              Positioned(
                                top: 0,
                                left: 0,
                                right: 0,
                                child: LinearProgressIndicator(
                                  minHeight: 2,
                                  backgroundColor: Colors.transparent,
                                  color: accentColor,
                                ),
                              ),
                          ],
                        );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );

            return Listener(
              behavior: HitTestBehavior.opaque,
              child: GlassContainer(
                enableAcrylic: readPrefs.enableAcrylicEffect,
                enableShadows: readPrefs.enableShadows,
                blur: isDark
                    ? ControlCenterVisualConfig.darkBlurSigma
                    : ControlCenterVisualConfig.lightBlurSigma,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                border: Border(top: BorderSide(color: topBorderColor, width: 1.5)),
                boxShadow: [
                  if (readPrefs.enableShadows)
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                      blurRadius: 28,
                      offset: const Offset(0, -6),
                    ),
                ],
                gradient: readPrefs.enableAcrylicEffect
                    ? (isDark
                        ? LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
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
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withValues(
                                alpha: ControlCenterVisualConfig.lightPanelTopAlpha,
                              ),
                              Colors.white.withValues(
                                alpha: ControlCenterVisualConfig.lightPanelBottomAlpha,
                              ),
                            ],
                          ))
                    : null,
                color: readPrefs.enableAcrylicEffect ? null : canvasColor,
                child: sheetBody,
              ),
            );
          },
        ),
        );
      },
    );
  }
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
          duration: const Duration(milliseconds: 130),
          curve: Curves.easeOutBack,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: widget.gradient,
              border: Border.all(color: widget.borderColor, width: 1.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: Icon(widget.icon, size: 19, color: widget.iconColor),
            ),
          ),
        ),
      ),
    );
  }
}
