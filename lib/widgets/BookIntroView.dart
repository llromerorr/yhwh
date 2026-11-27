import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_storage/get_storage.dart';
import 'package:yhwh/classes/ColorPalette.dart';
import 'package:yhwh/classes/StudyAssetsRepository.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/data/Define.dart';
import 'package:yhwh/widgets/StudyRichText.dart';

/// Vista editorial limpia para la Introducción del Libro ("Capítulo 0") dentro de BiblePage.
class BookIntroView extends StatefulWidget {
  final int bookNumber;
  final List<BookIntroSource> sources;
  final ReadPreferencesController readPrefs;
  final double horizontalPadding;
  final void Function(int book, int chapter, int verseFrom, int verseTo) onReferenceTap;

  const BookIntroView({
    Key? key,
    required this.bookNumber,
    required this.sources,
    required this.readPrefs,
    required this.horizontalPadding,
    required this.onReferenceTap,
  }) : super(key: key);

  @override
  State<BookIntroView> createState() => _BookIntroViewState();
}

class _BookIntroViewState extends State<BookIntroView> {
  static const String _preferredSourceStorageKey = 'preferredCommentarySourceId';
  final GetStorage _storage = GetStorage();
  int _selectedIndex = 0;
  late List<GlobalKey> _pillKeys;

  @override
  void initState() {
    super.initState();
    _initSelectionAndKeys();
  }

  @override
  void didUpdateWidget(covariant BookIntroView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bookNumber != widget.bookNumber ||
        oldWidget.sources.length != widget.sources.length) {
      _initSelectionAndKeys();
    }
  }

  void _initSelectionAndKeys() {
    _pillKeys = List.generate(widget.sources.length, (_) => GlobalKey());
    _selectedIndex = 0;
    final String? preferredId = _storage.read<String>(_preferredSourceStorageKey);
    if (preferredId != null && widget.sources.isNotEmpty) {
      final int matchedIdx =
          widget.sources.indexWhere((s) => s.id == preferredId);
      if (matchedIdx >= 0) {
        _selectedIndex = matchedIdx;
      }
    }
    if (widget.sources.length > 1 && _selectedIndex > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToPill(_selectedIndex));
    }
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

  void _selectSource(int index) {
    if (index < 0 || index >= widget.sources.length) return;
    HapticFeedback.selectionClick();
    _storage.write(_preferredSourceStorageKey, widget.sources[index].id);
    setState(() => _selectedIndex = index);
    _scrollToPill(index);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color indicatorColor = Theme.of(context).indicatorColor;
    final Color canvasColor = Theme.of(context).canvasColor;
    final ColorPalette? palette = Theme.of(context).extension<ColorPalette>();
    final Color verseTextColor = palette?.verseText ?? indicatorColor;
    final Color accentColor = palette?.referenceText ??
        (isDark ? const Color(0xFFE5C064) : const Color(0xFFE36414));

    final String bookName = intToBook[widget.bookNumber] ?? 'Libro';
    final double baseSize = widget.readPrefs.currentFontSize;
    final double lineHeight = widget.readPrefs.fontHeight;
    final double letterSpacing = widget.readPrefs.fontLetterSeparation;
    final String fontFamily = widget.readPrefs.currentFontFamily;
    final bool isJustified = widget.readPrefs.isJustified;
    final double titleSize = (baseSize * 1.24).clamp(24.0, 36.0);
    final double pillSize = (baseSize * 0.74).clamp(13.0, 19.5);
    final double horizontalEdge = widget.horizontalPadding + 12.0;

    if (widget.sources.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalEdge,
          vertical: 48,
        ),
        child: Center(
          child: Text(
            'Cargando introducción de $bookName...',
            style: TextStyle(
              fontFamily: fontFamily,
              fontSize: baseSize,
              height: lineHeight,
              letterSpacing: letterSpacing,
              color: verseTextColor.withValues(alpha: 0.65),
            ),
          ),
        ),
      );
    }

    final int safeIndex = _selectedIndex.clamp(0, widget.sources.length - 1);
    final BookIntroSource activeSource = widget.sources[safeIndex];

    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalEdge, 0, horizontalEdge, 0.7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                bookName,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: titleSize,
                  fontWeight: FontWeight.bold,
                  color: indicatorColor,
                  height: 1.12,
                ),
              ),
            ),
          ),
          if (widget.sources.length > 1) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: widget.sources.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final src = entry.value;
                  final bool isSelected = idx == safeIndex;
                  return Padding(
                    key: _pillKeys[idx],
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _selectSource(idx),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? indicatorColor
                              : indicatorColor.withValues(alpha: isDark ? 0.09 : 0.06),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          src.shortLabel,
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            fontFamily: fontFamily,
                            fontSize: pillSize,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                            color: isSelected
                                ? canvasColor
                                : indicatorColor.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Divider(
            height: 1,
            color: indicatorColor.withValues(alpha: 0.12),
          ),
          const SizedBox(height: 14),
          StudyRichText(
            text: activeSource.richText,
            baseStyle: TextStyle(
              fontFamily: fontFamily,
              fontSize: baseSize,
              height: lineHeight,
              letterSpacing: letterSpacing,
              color: verseTextColor,
            ),
            linkColor: accentColor,
            paragraphSpacing: 14,
            textAlign: isJustified ? TextAlign.justify : TextAlign.start,
            onBibleRefTap: (b, c, v1, v2, _) {
              widget.onReferenceTap(b, c, v1, v2);
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
