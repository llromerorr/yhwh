import 'package:flutter/material.dart';
import 'package:yhwh/classes/ColorPalette.dart';
import 'package:yhwh/classes/StudyAssetsRepository.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/data/Define.dart';
import 'package:yhwh/widgets/StudyRichText.dart';

/// Vista editorial limpia para la Introducción del Libro ("Capítulo 0") dentro de BiblePage.
/// Inicia directamente con el contenido y respeta 1:1 márgenes, tipografía y alineación de capítulos.
class BookIntroView extends StatelessWidget {
  final int bookNumber;
  final List<BookIntroSource> sources;
  final int selectedIndex;
  final int slideDirection;
  final ReadPreferencesController readPrefs;
  final double horizontalPadding;
  final void Function(int book, int chapter, int verseFrom, int verseTo) onReferenceTap;

  const BookIntroView({
    Key? key,
    required this.bookNumber,
    required this.sources,
    required this.selectedIndex,
    this.slideDirection = 1,
    required this.readPrefs,
    required this.horizontalPadding,
    required this.onReferenceTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color indicatorColor = Theme.of(context).indicatorColor;
    final ColorPalette? palette = Theme.of(context).extension<ColorPalette>();
    final Color verseTextColor = palette?.verseText ?? indicatorColor;
    final Color accentColor = palette?.referenceText ??
        (isDark ? const Color(0xFFE5C064) : const Color(0xFFE36414));

    final String bookName = intToBook[bookNumber] ?? 'Libro';
    final double baseSize = readPrefs.currentFontSize;
    final double lineHeight = readPrefs.fontHeight;
    final double letterSpacing = readPrefs.fontLetterSeparation;
    final String fontFamily = readPrefs.currentFontFamily;
    final bool isJustified = readPrefs.isJustified;
    final double horizontalEdge = horizontalPadding + 12.0;

    if (sources.isEmpty) {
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

    final int safeIndex = selectedIndex.clamp(0, sources.length - 1);
    final BookIntroSource activeSource = sources[safeIndex];

    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalEdge, 10.0, horizontalEdge, 0.7),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) {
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
                if (currentChild != null) currentChild,
              ],
            ),
          );
        },
        transitionBuilder: (Widget child, Animation<double> animation) {
          final bool isIncoming =
              child.key == ValueKey('intro_${bookNumber}_${activeSource.id}');
          final double offsetSign = isIncoming
              ? slideDirection.toDouble()
              : -slideDirection.toDouble();
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: Offset(offsetSign * 0.06, 0.0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child: StudyRichText(
          key: ValueKey('intro_${bookNumber}_${activeSource.id}'),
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
            onReferenceTap(b, c, v1, v2);
          },
        ),
      ),
    );
  }
}
