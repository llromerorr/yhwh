import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:simple_html_css/simple_html_css.dart';
import 'package:yhwh/bibles/RVR60/rvr60_verses.dart';
import 'package:yhwh/classes/ColorPalette.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/data/Define.dart';
import 'package:yhwh/models/highlighterItem.dart';

class CardVerseHightlight extends StatefulWidget {
  const CardVerseHightlight({
    Key? key,
    required this.highlighterItem,
    required this.onTap,
  }) : super(key: key);

  final HighlighterItem highlighterItem;
  final VoidCallback onTap;

  @override
  State<CardVerseHightlight> createState() => _CardVerseHightlightState();
}

class _CardVerseHightlightState extends State<CardVerseHightlight> {
  bool _isPressed = false;

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final itemDay = DateTime(dt.year, dt.month, dt.day);
    final diffDays = today.difference(itemDay).inDays;

    if (diffDays == 0) return 'Hoy';
    if (diffDays == 1) return 'Ayer';

    final monthName = monthDayToString[dt.month] ?? '';
    final shortMonth =
        monthName.length >= 3 ? monthName.substring(0, 3).toLowerCase() : monthName;
    if (dt.year == now.year) {
      return '${dt.day} $shortMonth';
    }
    return '${dt.day} $shortMonth ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color indicatorColor = Theme.of(context).indicatorColor;
    final palette = Theme.of(context).extension<ColorPalette>();
    final Color highlightColor = ColorPalette.getDynamicHighlightColor(
      context,
      widget.highlighterItem.color,
    );
    final Color canvasColor = Theme.of(context).canvasColor;
    final Color cardTopTint = Color.alphaBlend(
      highlightColor.withValues(alpha: isDark ? 0.22 : 0.18),
      isDark ? canvasColor : Colors.white,
    );
    final Color cardBottomTint = Color.alphaBlend(
      highlightColor.withValues(alpha: isDark ? 0.10 : 0.08),
      isDark ? canvasColor : Colors.white,
    );

    final String bookName = intToBook[widget.highlighterItem.book] ?? '';
    final String referenceTitle = widget.highlighterItem.verses.length == 1
        ? '$bookName ${widget.highlighterItem.chapter}:${widget.highlighterItem.verses.first}'
        : '$bookName ${widget.highlighterItem.chapter}:${versesToFormatedString(widget.highlighterItem.verses)}';

    return GetBuilder<ReadPreferencesController>(
      init: ReadPreferencesController(),
      builder: (readPrefs) {
        final double scale = readPrefs.fontScaleFactor;
        final double minConfiguredFontSize =
            ReadPreferencesController.fontLevels.first;
        final double verseFontSize = (readPrefs.currentFontSize * 0.88)
            .clamp(minConfiguredFontSize, 28.0);
        final double titleFontSize =
            (verseFontSize + 1.0).clamp(minConfiguredFontSize + 1.0, 29.0);
        final double dateFontSize =
            (minConfiguredFontSize * scale).clamp(minConfiguredFontSize, 20.0);

        return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) {
          setState(() => _isPressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedScale(
          scale: _isPressed ? 0.985 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  cardTopTint,
                  cardBottomTint,
                ],
              ),
              border: Border.all(
                color: highlightColor.withValues(alpha: isDark ? 0.36 : 0.28),
                width: 1.1,
              ),
              boxShadow: [
                if (readPrefs.enableShadows)
                  BoxShadow(
                    color: highlightColor.withValues(
                      alpha: isDark ? 0.14 : 0.10,
                    ),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: highlightColor.withValues(alpha: 0.95),
                        boxShadow: [
                          BoxShadow(
                            color: highlightColor.withValues(alpha: 0.45),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        referenceTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontFamily: readPrefs.currentFontFamily,
                          fontSize: titleFontSize,
                          fontWeight: FontWeight.bold,
                          color: indicatorColor,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: highlightColor.withValues(
                          alpha: isDark ? 0.18 : 0.14,
                        ),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        _formatDate(widget.highlighterItem.dateTime),
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontFamily: readPrefs.currentFontFamily,
                          fontSize: dateFontSize,
                          fontWeight: FontWeight.w600,
                          color: indicatorColor.withValues(alpha: 0.78),
                          height: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Builder(
                  builder: (context) {
                    final String rawVerse = rvr60_verses[
                            '${widget.highlighterItem.book}:${widget.highlighterItem.chapter}:${widget.highlighterItem.verses.first}'] ??
                        '';
                    final cleanHtml = rawVerse
                        .replaceAll('<p style="text-align:center;">', '')
                        .replaceAll('</p>', '')
                        .replaceAll('<p style="text-align:right;">', '')
                        .replaceAll('<br />', '')
                        .replaceAll('<pb/>', '')
                        .replaceAll('<t>', '')
                        .replaceAll('</t>', '')
                        .replaceAll('*', '');

                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            width: 2.5,
                            margin: const EdgeInsets.symmetric(vertical: 2),
                            decoration: BoxDecoration(
                              color: highlightColor.withValues(
                                alpha: isDark ? 0.75 : 0.65,
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: RichText(
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              textAlign: readPrefs.isJustified
                                  ? TextAlign.justify
                                  : TextAlign.start,
                              textScaler: TextScaler.noScaling,
                              text: HTML.toTextSpan(
                                context,
                                cleanHtml,
                                defaultTextStyle: TextStyle(
                                  fontFamily: readPrefs.currentFontFamily,
                                  fontSize: verseFontSize,
                                  height: readPrefs.fontHeight,
                                  letterSpacing: readPrefs.fontLetterSeparation,
                                  color: indicatorColor.withValues(alpha: 0.90),
                                ),
                                overrideStyle: {
                                  'red': TextStyle(
                                    color: palette?.wordsOfJesus ??
                                        const Color(0xffe75649),
                                  ),
                                  'i': TextStyle(
                                    fontWeight: FontWeight.normal,
                                    fontStyle: FontStyle.italic,
                                    color:
                                        indicatorColor.withValues(alpha: 0.82),
                                  ),
                                  'f': TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: (verseFontSize * 0.68)
                                        .clamp(10.0, 18.0),
                                    color: palette?.referenceText ??
                                        const Color(0xffae7123),
                                  ),
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                if (widget.highlighterItem.verses.length > 1) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${widget.highlighterItem.verses.length} versículos guardados',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontFamily: readPrefs.currentFontFamily,
                          fontSize: (dateFontSize * 0.86).clamp(13.0, 16.0),
                          fontWeight: FontWeight.w500,
                          color: indicatorColor.withValues(alpha: 0.55),
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 12,
                        color: indicatorColor.withValues(alpha: 0.40),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      );
      },
    );
  }

  String versesToFormatedString(List<int> verses) {
    final List<List<int>> groups = [];
    String formatedOutput = '';

    for (final int i in verses) {
      if (groups.isEmpty) {
        groups.add([i]);
        continue;
      }
      if (i == groups.last.last + 1) {
        groups.last.add(i);
      } else {
        groups.add([i]);
      }
    }

    for (final List<int> list in groups) {
      if (formatedOutput.isNotEmpty) {
        formatedOutput += ', ';
      }
      if (list.length > 1) {
        formatedOutput += '${list.first}-${list.last}';
      } else {
        formatedOutput += '${list.first}';
      }
    }

    return formatedOutput;
  }
}
