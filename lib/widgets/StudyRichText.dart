import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

typedef StudyBibleRefTap = void Function(
  int book,
  int chapter,
  int verseFrom,
  int verseTo,
  String label,
);

typedef StudyTopicRefTap = void Function(String topic, String label);

/// Renderizador editorial rápido para el markup normalizado de `assets/study/`:
/// soporta `<b>`, `<i>`, saltos de párrafo `\n\n` y enlaces `[[B:b:c:v1:v2|Texto]]` / `[[S:Tema|Texto]]`.
class StudyRichText extends StatefulWidget {
  final String text;
  final TextStyle baseStyle;
  final Color linkColor;
  final StudyBibleRefTap? onBibleRefTap;
  final StudyTopicRefTap? onTopicTap;
  final double paragraphSpacing;
  final TextAlign textAlign;

  const StudyRichText({
    Key? key,
    required this.text,
    required this.baseStyle,
    required this.linkColor,
    this.onBibleRefTap,
    this.onTopicTap,
    this.paragraphSpacing = 12.0,
    this.textAlign = TextAlign.start,
  }) : super(key: key);

  @override
  State<StudyRichText> createState() => _StudyRichTextState();
}

class _StudyRichTextState extends State<StudyRichText> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  static final RegExp _tokenRe = RegExp(
    r'<b>|</b>|<i>|</i>|\[\[(B:\d+:\d+:\d+:\d+\|[^\]]+|S:[^|\]]+\|[^\]]+)\]\]',
  );

  List<InlineSpan> _parseParagraph(String paragraph) {
    final List<InlineSpan> spans = [];
    int boldDepth = 0;
    int italicDepth = 0;
    int cursor = 0;

    TextStyle currentStyle() {
      return widget.baseStyle.copyWith(
        fontWeight: boldDepth > 0
            ? FontWeight.bold
            : (widget.baseStyle.fontWeight ?? FontWeight.normal),
        fontStyle: italicDepth > 0
            ? FontStyle.italic
            : (widget.baseStyle.fontStyle ?? FontStyle.normal),
      );
    }

    void appendPlain(String segment) {
      if (segment.isEmpty) return;
      spans.add(TextSpan(text: segment, style: currentStyle()));
    }

    for (final match in _tokenRe.allMatches(paragraph)) {
      if (match.start > cursor) {
        appendPlain(paragraph.substring(cursor, match.start));
      }
      final String token = match.group(0)!;
      if (token == '<b>') {
        boldDepth++;
      } else if (token == '</b>') {
        if (boldDepth > 0) boldDepth--;
      } else if (token == '<i>') {
        italicDepth++;
      } else if (token == '</i>') {
        if (italicDepth > 0) italicDepth--;
      } else {
        final String inner = match.group(1) ?? '';
        final int sepIdx = inner.indexOf('|');
        if (sepIdx > 0) {
          final String target = inner.substring(0, sepIdx);
          final String label = inner.substring(sepIdx + 1);
          TapGestureRecognizer? rec;

          if (target.startsWith('B:')) {
            final parts = target.substring(2).split(':');
            if (parts.length >= 4 && widget.onBibleRefTap != null) {
              final int? b = int.tryParse(parts[0]);
              final int? c = int.tryParse(parts[1]);
              final int? v1 = int.tryParse(parts[2]);
              final int? v2 = int.tryParse(parts[3]);
              if (b != null && c != null && v1 != null && v2 != null) {
                rec = TapGestureRecognizer()
                  ..onTap = () => widget.onBibleRefTap!(b, c, v1, v2, label);
                _recognizers.add(rec);
              }
            }
          } else if (target.startsWith('S:')) {
            final String topic = target.substring(2).trim();
            if (topic.isNotEmpty && widget.onTopicTap != null) {
              rec = TapGestureRecognizer()
                ..onTap = () => widget.onTopicTap!(topic, label);
              _recognizers.add(rec);
            }
          }

          spans.add(
            TextSpan(
              text: label,
              recognizer: rec,
              style: currentStyle().copyWith(
                color: rec != null ? widget.linkColor : null,
                fontWeight: rec != null ? FontWeight.w600 : null,
              ),
            ),
          );
        }
      }
      cursor = match.end;
    }

    if (cursor < paragraph.length) {
      appendPlain(paragraph.substring(cursor));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final List<String> paragraphs = widget.text
        .split('\n\n')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();

    if (paragraphs.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < paragraphs.length; i++) ...[
          RichText(
            softWrap: true,
            textAlign: widget.textAlign,
            textScaler: TextScaler.noScaling,
            text: TextSpan(
              style: widget.baseStyle,
              children: _parseParagraph(paragraphs[i]),
            ),
          ),
          if (i < paragraphs.length - 1) SizedBox(height: widget.paragraphSpacing),
        ],
      ],
    );
  }
}
