import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:yhwh/classes/BibleSearchEngine.dart';
import 'package:yhwh/classes/ColorPalette.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/controllers/StudiesController.dart';
import 'package:yhwh/data/Define.dart';

/// Lector a pantalla completa de un Estudio Bíblico Ordenado.
/// Reemplaza el antiguo BottomSheet apretado para ofrecer espacio tranquilo,
/// definiciones completas sin "...", bosquejo navegable y pasajes bíblicos completos.
class StudyDetailPage extends StatefulWidget {
  final BibleStudyGuide guide;

  const StudyDetailPage({
    Key? key,
    required this.guide,
  }) : super(key: key);

  @override
  State<StudyDetailPage> createState() => _StudyDetailPageState();
}

class _StudyDetailPageState extends State<StudyDetailPage> {
  final ScrollController _scrollController = ScrollController();
  late final List<GlobalKey> _sectionKeys;
  final Set<int> _expandedSections = {};
  final Set<String> _expandedNotes = {};

  @override
  void initState() {
    super.initState();
    _sectionKeys = List.generate(
      widget.guide.sections.length,
      (_) => GlobalKey(),
    );
    // Desplegamos las primeras 2 secciones por defecto para evitar sobrecarga visual en estudios largos
    for (int i = 0; i < widget.guide.sections.length && i < 2; i++) {
      _expandedSections.add(i);
    }
    _autoExpandFirstNote();
  }

  void _autoExpandFirstNote() {
    for (final sec in widget.guide.sections) {
      for (final item in sec.items) {
        for (final v in item.verses) {
          if (v.length >= 3) {
            final int vTo = v.length >= 4 ? v[3] : v[2];
            final note = BibleSearchEngine.instance
                .getVerseStudyNoteRange(v[0], v[1], v[2], vTo);
            if (note != null && note.isNotEmpty) {
              _expandedNotes.add('${v[0]}:${v[1]}:${v[2]}');
              return;
            }
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSection(int index) {
    HapticFeedback.selectionClick();
    if (!_expandedSections.contains(index)) {
      setState(() {
        _expandedSections.add(index);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (index >= 0 && index < _sectionKeys.length) {
        final ctx = _sectionKeys[index].currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 340),
            curve: Curves.easeOutCubic,
            alignment: 0.05,
          );
        }
      }
    });
  }

  void _toggleSection(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_expandedSections.contains(index)) {
        _expandedSections.remove(index);
      } else {
        _expandedSections.add(index);
      }
    });
  }

  void _openRelatedTopic(String topic) {
    HapticFeedback.lightImpact();
    final ctrl = Get.isRegistered<StudiesController>()
        ? Get.find<StudiesController>()
        : Get.put(StudiesController());
    ctrl.openTopicByTitle(topic);
  }

  Future<void> _navigateToVerse(int book, int chapter, int verse) async {
    final ctrl = Get.isRegistered<StudiesController>()
        ? Get.find<StudiesController>()
        : Get.put(StudiesController());
    await ctrl.navigateToBibleVerse(
      book,
      chapter,
      verse,
      studyTitle: widget.guide.title,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color indicatorColor = Theme.of(context).indicatorColor;
    final Color canvasColor = Theme.of(context).canvasColor;
    final ColorPalette? palette = Theme.of(context).extension<ColorPalette>();
    final Color accentColor = isDark
        ? (palette?.referenceText ?? const Color(0xFFE5C064))
        : (palette?.referenceText ?? const Color(0xFFD97706));

    return GetBuilder<ReadPreferencesController>(
      init: ReadPreferencesController(),
      builder: (ReadPreferencesController readPrefs) {
        final double baseFontSize = readPrefs.currentFontSize;
        final String fontFamily = readPrefs.currentFontFamily;

        final double titleFontSize = (baseFontSize * 1.06).clamp(20.0, 30.0);
        final double subtitleFontSize = (baseFontSize * 0.72).clamp(13.0, 19.0);
        final double sectionHeaderSize = (baseFontSize * 0.92).clamp(17.0, 25.5);
        final double aspectSize = (baseFontSize * 0.85).clamp(15.5, 24.0);
        final double bodySize = (baseFontSize * 0.88).clamp(16.0, 25.5);
        final double chipSize = (baseFontSize * 0.74).clamp(13.0, 19.5);

        final guide = widget.guide;
        int totalSubtopics = 0;
        for (final sec in guide.sections) {
          totalSubtopics += sec.items.length;
        }

        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.noScaling,
          ),
          child: Scaffold(
            backgroundColor: canvasColor,
            appBar: AppBar(
              backgroundColor: canvasColor,
              scrolledUnderElevation: 0,
              elevation: 0,
              leading: IconButton(
                tooltip: 'Volver',
                icon: Icon(Icons.arrow_back_rounded, color: indicatorColor),
                onPressed: () => Navigator.of(context).pop(),
              ),
              titleSpacing: 0,
              title: Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      guide.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: fontFamily,
                        fontSize: (titleFontSize * 0.90).clamp(18.0, 25.0),
                        fontWeight: FontWeight.bold,
                        color: indicatorColor,
                      ),
                    ),
                    Text(
                      '${guide.sections.length} ${guide.sections.length == 1 ? 'apartado' : 'apartados'} · $totalSubtopics puntos · ${guide.totalVersesCount} pasajes',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: fontFamily,
                        fontSize: (subtitleFontSize * 0.90).clamp(11.5, 16.5),
                        fontWeight: FontWeight.w600,
                        color: accentColor,
                      ),
                    ),
                  ],
                ),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Divider(
                  height: 1,
                  color: indicatorColor.withValues(alpha: 0.12),
                ),
              ),
            ),
            body: RawScrollbar(
              controller: _scrollController,
              thumbColor: indicatorColor.withValues(alpha: 0.35),
              radius: const Radius.circular(30),
              child: ListView(
                controller: _scrollController,
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  MediaQuery.of(context).padding.bottom + 36,
                ),
                children: [
                  // 1. Panorama y Definición Completa (cero recortes con "...")
                  if (guide.definition.isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: ShapeDecoration(
                        color: accentColor.withValues(
                          alpha: isDark ? 0.11 : 0.075,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: accentColor.withValues(
                              alpha: isDark ? 0.28 : 0.20,
                            ),
                            width: 0.9,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.auto_stories_rounded,
                                size: (aspectSize * 1.05).clamp(17.0, 22.0),
                                color: accentColor,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Panorama y Definición Bíblica',
                                  softWrap: true,
                                  style: TextStyle(
                                    fontFamily: fontFamily,
                                    fontSize: aspectSize,
                                    fontWeight: FontWeight.bold,
                                    color: accentColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            guide.definition,
                            softWrap: true,
                            style: TextStyle(
                              fontFamily: fontFamily,
                              fontSize: bodySize,
                              height: 1.46,
                              color: indicatorColor.withValues(alpha: 0.92),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // 2. Índice vertical completo del bosquejo (nunca se corta ni con letras grandes)
                  if (guide.sections.length > 1) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(15),
                      decoration: ShapeDecoration(
                        color: indicatorColor.withValues(
                          alpha: isDark ? 0.055 : 0.035,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                          side: BorderSide(
                            color: indicatorColor.withValues(
                              alpha: isDark ? 0.12 : 0.08,
                            ),
                            width: 0.8,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.format_list_numbered_rounded,
                                size: (aspectSize * 1.05).clamp(17.0, 22.0),
                                color: accentColor,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Índice del estudio',
                                  style: TextStyle(
                                    fontFamily: fontFamily,
                                    fontSize: aspectSize,
                                    fontWeight: FontWeight.bold,
                                    color: indicatorColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          for (int i = 0; i < guide.sections.length; i++) ...[
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _scrollToSection(i),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                  horizontal: 4,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: accentColor.withValues(
                                          alpha: isDark ? 0.22 : 0.14,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '${i + 1}',
                                        style: TextStyle(
                                          fontFamily: fontFamily,
                                          fontSize: chipSize,
                                          fontWeight: FontWeight.bold,
                                          color: accentColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        guide.sections[i].heading,
                                        softWrap: true,
                                        style: TextStyle(
                                          fontFamily: fontFamily,
                                          fontSize: (bodySize * 0.94)
                                              .clamp(14.5, 22.0),
                                          fontWeight: FontWeight.w600,
                                          height: 1.28,
                                          color: indicatorColor.withValues(
                                            alpha: 0.92,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.south_rounded,
                                      size: (chipSize * 1.05).clamp(14.0, 18.0),
                                      color: indicatorColor.withValues(
                                        alpha: 0.40,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (i < guide.sections.length - 1)
                              Divider(
                                height: 1,
                                color: indicatorColor.withValues(alpha: 0.08),
                              ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],

                  // 3. Secciones ordenadas del estudio (acordeón limpio para evitar muros abrumadores)
                  for (int sIdx = 0; sIdx < guide.sections.length; sIdx++) ...[
                    _buildSectionBlock(
                      sectionIndex: sIdx,
                      section: guide.sections[sIdx],
                      indicatorColor: indicatorColor,
                      accentColor: accentColor,
                      isDark: isDark,
                      sectionHeaderSize: sectionHeaderSize,
                      aspectSize: aspectSize,
                      bodySize: bodySize,
                      chipSize: chipSize,
                      fontFamily: fontFamily,
                    ),
                    const SizedBox(height: 20),
                  ],

                  // 4. Temas relacionados al pie para profundizar
                  if (guide.relatedTopics.isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(15),
                      decoration: ShapeDecoration(
                        color: indicatorColor.withValues(
                          alpha: isDark ? 0.055 : 0.035,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: indicatorColor.withValues(
                              alpha: isDark ? 0.12 : 0.08,
                            ),
                            width: 0.8,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.explore_rounded,
                                size: (aspectSize * 1.05).clamp(16.0, 22.0),
                                color: accentColor,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Temas relacionados para seguir investigando',
                                  softWrap: true,
                                  style: TextStyle(
                                    fontFamily: fontFamily,
                                    fontSize: aspectSize,
                                    fontWeight: FontWeight.bold,
                                    color: indicatorColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: guide.relatedTopics.map((topic) {
                              return InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () => _openRelatedTopic(topic),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: ShapeDecoration(
                                    color: accentColor.withValues(
                                      alpha: isDark ? 0.14 : 0.09,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                      side: BorderSide(
                                        color: accentColor.withValues(
                                          alpha: isDark ? 0.28 : 0.20,
                                        ),
                                        width: 0.8,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.menu_book_rounded,
                                        size: (chipSize * 1.02)
                                            .clamp(13.0, 18.0),
                                        color: accentColor,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          topic,
                                          softWrap: true,
                                          style: TextStyle(
                                            fontFamily: fontFamily,
                                            fontSize: chipSize,
                                            fontWeight: FontWeight.w600,
                                            color: indicatorColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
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

  Widget _buildSectionBlock({
    required int sectionIndex,
    required BibleStudySection section,
    required Color indicatorColor,
    required Color accentColor,
    required bool isDark,
    required double sectionHeaderSize,
    required double aspectSize,
    required double bodySize,
    required double chipSize,
    required String fontFamily,
  }) {
    final bool isExpanded = _expandedSections.contains(sectionIndex);
    int totalSectionRefs = 0;
    for (final it in section.items) {
      totalSectionRefs += it.verses.length;
    }

    return Column(
      key: _sectionKeys[sectionIndex],
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Encabezado de sección tocable para expandir/contraer
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _toggleSection(sectionIndex),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    '${sectionIndex + 1}',
                    style: TextStyle(
                      fontFamily: fontFamily,
                      fontSize: (sectionHeaderSize * 0.82).clamp(13.5, 20.0),
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.black : Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.heading,
                        softWrap: true,
                        style: TextStyle(
                          fontFamily: fontFamily,
                          fontSize: sectionHeaderSize,
                          fontWeight: FontWeight.bold,
                          height: 1.22,
                          color: indicatorColor,
                        ),
                      ),
                      if (!isExpanded)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            '${section.items.length} ${section.items.length == 1 ? 'punto' : 'puntos'} · $totalSectionRefs pasajes · Toca para abrir',
                            style: TextStyle(
                              fontFamily: fontFamily,
                              fontSize: (chipSize * 0.92).clamp(12.0, 17.0),
                              color: accentColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  isExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: (sectionHeaderSize * 1.25).clamp(22.0, 30.0),
                  color: indicatorColor.withValues(alpha: 0.65),
                ),
              ],
            ),
          ),
        ),

        if (isExpanded) ...[
          const SizedBox(height: 12),
          for (int iIdx = 0; iIdx < section.items.length; iIdx++) ...[
            _buildStudyItemSection(
              item: section.items[iIdx],
              sectionHeading: section.heading,
              indicatorColor: indicatorColor,
              accentColor: accentColor,
              isDark: isDark,
              aspectSize: aspectSize,
              bodySize: bodySize,
              chipSize: chipSize,
              fontFamily: fontFamily,
            ),
            if (iIdx < section.items.length - 1) const SizedBox(height: 16),
          ],
        ] else ...[
          const SizedBox(height: 4),
          Divider(
            height: 1,
            color: indicatorColor.withValues(alpha: 0.10),
          ),
        ],
      ],
    );
  }

  Widget _buildStudyItemSection({
    required BibleStudyItem item,
    required String sectionHeading,
    required Color indicatorColor,
    required Color accentColor,
    required bool isDark,
    required double aspectSize,
    required double bodySize,
    required double chipSize,
    required String fontFamily,
  }) {
    final bool showAspectHeader = item.aspect.trim().isNotEmpty &&
        item.aspect.trim().toLowerCase() != sectionHeading.trim().toLowerCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showAspectHeader)
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 3.0),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: (aspectSize * 0.92).clamp(15.0, 21.0),
                    color: accentColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.aspect,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: fontFamily,
                      fontSize: aspectSize,
                      fontWeight: FontWeight.bold,
                      height: 1.26,
                      color: indicatorColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        for (int vIdx = 0; vIdx < item.verses.length; vIdx++) ...[
          if (item.verses[vIdx].length >= 3)
            _buildPassageCard(
              book: item.verses[vIdx][0],
              chapter: item.verses[vIdx][1],
              verseFrom: item.verses[vIdx][2],
              verseTo: item.verses[vIdx].length >= 4
                  ? item.verses[vIdx][3]
                  : item.verses[vIdx][2],
              indicatorColor: indicatorColor,
              accentColor: accentColor,
              isDark: isDark,
              aspectSize: aspectSize,
              bodySize: bodySize,
              chipSize: chipSize,
              fontFamily: fontFamily,
            ),
          if (vIdx < item.verses.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildPassageCard({
    required int book,
    required int chapter,
    required int verseFrom,
    required int verseTo,
    required Color indicatorColor,
    required Color accentColor,
    required bool isDark,
    required double aspectSize,
    required double bodySize,
    required double chipSize,
    required String fontFamily,
  }) {
    final String bookName = intToBook[book] ?? 'Libro $book';
    final String refLabel = verseTo > verseFrom
        ? '$bookName $chapter:$verseFrom-$verseTo'
        : '$bookName $chapter:$verseFrom';

    // Mostramos hasta 4 versículos completos inline para rangos como Flp 4:6-7 o 1Pe 5:6-7
    final int inlineEnd = verseTo > verseFrom
        ? (verseTo - verseFrom > 3 ? verseFrom + 3 : verseTo)
        : verseFrom;
    final bool hasMoreInRange = verseTo > inlineEnd;

    final List<TextSpan> verseSpans = [];
    for (int v = verseFrom; v <= inlineEnd; v++) {
      final String vText =
          BibleSearchEngine.instance.getCleanVerseText(book, chapter, v);
      if (vText.isEmpty) continue;
      if (verseFrom != inlineEnd) {
        if (verseSpans.isNotEmpty) {
          verseSpans.add(const TextSpan(text: '  '));
        }
        verseSpans.add(
          TextSpan(
            text: '$v ',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: (bodySize * 0.82).clamp(13.0, 21.0),
              color: accentColor,
            ),
          ),
        );
      }
      verseSpans.add(TextSpan(text: vText));
    }

    final String? studyNote = BibleSearchEngine.instance
        .getVerseStudyNoteRange(book, chapter, verseFrom, verseTo);
    final String verseKey = '$book:$chapter:$verseFrom';
    final bool isNoteExpanded = _expandedNotes.contains(verseKey);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: ShapeDecoration(
        color: indicatorColor.withValues(alpha: isDark ? 0.06 : 0.038),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(
            color: indicatorColor.withValues(alpha: isDark ? 0.13 : 0.09),
            width: 0.85,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.bookmark_rounded,
                size: (aspectSize * 0.92).clamp(14.0, 20.0),
                color: accentColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      refLabel,
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: fontFamily,
                        fontSize: aspectSize,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _navigateToVerse(book, chapter, verseFrom),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: indicatorColor.withValues(alpha: isDark ? 0.12 : 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Leer cap.',
                        style: TextStyle(
                          fontFamily: fontFamily,
                          fontSize: (chipSize * 0.90).clamp(11.5, 17.5),
                          fontWeight: FontWeight.w600,
                          color: indicatorColor.withValues(alpha: 0.88),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.open_in_new_rounded,
                        size: (chipSize * 0.95).clamp(12.0, 17.0),
                        color: indicatorColor.withValues(alpha: 0.80),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (verseSpans.isNotEmpty) ...[
            const SizedBox(height: 8),
            RichText(
              text: TextSpan(
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: bodySize,
                  height: 1.44,
                  color: indicatorColor.withValues(alpha: 0.92),
                ),
                children: verseSpans,
              ),
            ),
          ],
          if (hasMoreInRange) ...[
            const SizedBox(height: 6),
            InkWell(
              onTap: () => _navigateToVerse(book, chapter, verseFrom),
              child: Text(
                'El pasaje continúa hasta el verso $verseTo · Toca «Leer cap.» para leerlo completo en la Biblia.',
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: (chipSize * 0.90).clamp(12.0, 17.0),
                  fontStyle: FontStyle.italic,
                  color: accentColor,
                ),
              ),
            ),
          ],
          if (studyNote != null && studyNote.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(
              height: 1,
              color: indicatorColor.withValues(alpha: isDark ? 0.12 : 0.09),
            ),
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  if (isNoteExpanded) {
                    _expandedNotes.remove(verseKey);
                  } else {
                    _expandedNotes.add(verseKey);
                  }
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline_rounded,
                          size: (chipSize * 1.05).clamp(14.0, 19.0),
                          color: accentColor,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            isNoteExpanded
                                ? 'Comentario de Estudio (MacArthur / Diario Vivir)'
                                : 'Ver comentario de estudio (MacArthur / Diario Vivir)',
                            softWrap: true,
                            style: TextStyle(
                              fontFamily: fontFamily,
                              fontSize: (chipSize * 0.96).clamp(12.0, 18.0),
                              fontWeight: FontWeight.bold,
                              color: accentColor,
                            ),
                          ),
                        ),
                        Icon(
                          isNoteExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: (chipSize * 1.35).clamp(17.0, 23.0),
                          color: accentColor,
                        ),
                      ],
                    ),
                    if (isNoteExpanded) ...[
                      const SizedBox(height: 10),
                      ..._parseStudySources(studyNote).map(
                        (src) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.only(left: 10),
                          decoration: BoxDecoration(
                            border: Border(
                              left: BorderSide(
                                color: accentColor.withValues(alpha: 0.72),
                                width: 2.5,
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                src.sourceName,
                                style: TextStyle(
                                  fontFamily: fontFamily,
                                  fontSize: (chipSize * 0.90).clamp(11.5, 17.0),
                                  fontWeight: FontWeight.bold,
                                  color: accentColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                src.content,
                                softWrap: true,
                                style: TextStyle(
                                  fontFamily: fontFamily,
                                  fontSize: (bodySize * 0.95).clamp(14.5, 23.5),
                                  height: 1.42,
                                  color: indicatorColor.withValues(alpha: 0.90),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<_StudyNoteSource> _parseStudySources(String rawNote) {
    final List<_StudyNoteSource> sources = [];
    for (final part in rawNote.split(' | ')) {
      final clean = part.trim();
      if (clean.startsWith('Diario Vivir:')) {
        sources.add(
          _StudyNoteSource(
            sourceName: 'Biblia del Diario Vivir',
            content: clean.substring('Diario Vivir:'.length).trim(),
          ),
        );
      } else if (clean.startsWith('MacArthur:')) {
        sources.add(
          _StudyNoteSource(
            sourceName: 'Biblia de Estudio MacArthur',
            content: clean.substring('MacArthur:'.length).trim(),
          ),
        );
      } else if (clean.isNotEmpty) {
        sources.add(
          _StudyNoteSource(
            sourceName: 'Nota de Estudio',
            content: clean,
          ),
        );
      }
    }
    return sources;
  }
}

class _StudyNoteSource {
  final String sourceName;
  final String content;

  const _StudyNoteSource({
    required this.sourceName,
    required this.content,
  });
}
