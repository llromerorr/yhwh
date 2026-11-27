import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:yhwh/classes/BibleSearchEngine.dart';
import 'package:yhwh/classes/ColorPalette.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/controllers/StudiesController.dart';

class StudiesPage extends StatelessWidget {
  const StudiesPage({Key? key}) : super(key: key);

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
        return GetBuilder<StudiesController>(
          init: StudiesController(),
          builder: (StudiesController ctrl) {
            final double baseFontSize = readPrefs.currentFontSize;
            final String fontFamily = readPrefs.currentFontFamily;

            final double headerTitleSize = (baseFontSize * 1.02).clamp(20.0, 28.0);
            final double headerSubSize = (baseFontSize * 0.70).clamp(13.0, 18.5);
            final double searchFontSize = (baseFontSize * 0.80).clamp(15.5, 21.5);
            final double cardTitleSize = (baseFontSize * 0.94).clamp(17.5, 26.0);
            final double cardSubSize = (baseFontSize * 0.76).clamp(13.5, 20.5);
            final double chipFontSize = (baseFontSize * 0.72).clamp(13.0, 18.5);
            final double categoryBarHeight = (chipFontSize * 2.75).clamp(46.0, 58.0);

            final List<Map<String, dynamic>> categoryFilters = [
              {'id': 'all', 'label': 'Esenciales', 'icon': Icons.star_outline_rounded},
              {'id': 'vida', 'label': 'Emociones', 'icon': Icons.favorite_outline_rounded},
              {'id': 'fe', 'label': 'Vida y Fe', 'icon': Icons.auto_awesome_outlined},
              {'id': 'doctrina', 'label': 'Doctrina', 'icon': Icons.menu_book_rounded},
              {'id': 'familia', 'label': 'Familia', 'icon': Icons.people_outline_rounded},
              {'id': 'personajes', 'label': 'Personajes', 'icon': Icons.person_outline_rounded},
              {'id': 'az', 'label': 'Índice A–Z', 'icon': Icons.sort_by_alpha_rounded},
            ];

            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.noScaling,
              ),
              child: Scaffold(
                backgroundColor: canvasColor,
                body: SafeArea(
                  bottom: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Encabezado limpio y exclusivo de la pestaña Estudios
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(
                                  alpha: isDark ? 0.16 : 0.11,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.school_rounded,
                                size: (headerTitleSize * 0.95).clamp(20.0, 26.0),
                                color: accentColor,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Estudios Bíblicos',
                                    style: TextStyle(
                                      fontFamily: fontFamily,
                                      fontSize: headerTitleSize,
                                      fontWeight: FontWeight.bold,
                                      color: indicatorColor,
                                      height: 1.15,
                                    ),
                                  ),
                                  Text(
                                    ctrl.isIndexReady
                                        ? '${ctrl.totalGuidesCount} guías temáticas ordenadas'
                                        : 'Preparando biblioteca de estudios...',
                                    style: TextStyle(
                                      fontFamily: fontFamily,
                                      fontSize: headerSubSize,
                                      color: indicatorColor.withValues(alpha: 0.65),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Barra de búsqueda dedicada exclusivamente a temas de estudio
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Container(
                          constraints: BoxConstraints(
                            minHeight: (searchFontSize * 2.35).clamp(44.0, 56.0),
                          ),
                          alignment: Alignment.center,
                          decoration: ShapeDecoration(
                            color: indicatorColor.withValues(
                              alpha: isDark ? 0.085 : 0.055,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26),
                              side: BorderSide(
                                color: indicatorColor.withValues(
                                  alpha: isDark ? 0.16 : 0.12,
                                ),
                                width: 1.0,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 14),
                              Icon(
                                Icons.search_rounded,
                                size: (searchFontSize * 1.15).clamp(19.0, 24.0),
                                color: indicatorColor.withValues(alpha: 0.60),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: ctrl.searchTextController,
                                  focusNode: ctrl.searchFocusNode,
                                  onChanged: ctrl.onSearchChanged,
                                  textInputAction: TextInputAction.search,
                                  autocorrect: false,
                                  cursorColor: indicatorColor,
                                  cursorRadius: const Radius.circular(8),
                                  style: TextStyle(
                                    fontFamily: fontFamily,
                                    fontSize: searchFontSize,
                                    color: indicatorColor,
                                  ),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    border: InputBorder.none,
                                    hintText: 'Buscar tema de estudio...',
                                    hintStyle: TextStyle(
                                      fontFamily: fontFamily,
                                      fontSize: (searchFontSize * 0.94)
                                          .clamp(14.0, 20.0),
                                      color: indicatorColor.withValues(alpha: 0.45),
                                    ),
                                  ),
                                ),
                              ),
                              if (ctrl.isSearching)
                                IconButton(
                                  tooltip: 'Limpiar',
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: (searchFontSize * 1.15).clamp(19.0, 24.0),
                                    color: indicatorColor.withValues(alpha: 0.72),
                                  ),
                                  onPressed: ctrl.clearSearch,
                                )
                              else
                                const SizedBox(width: 8),
                            ],
                          ),
                        ),
                      ),

                      // Barra compacta de categorías en una sola fila (deja toda la lista de estudios a la vista)
                      if (ctrl.isIndexReady && !ctrl.isSearching)
                        SizedBox(
                          height: categoryBarHeight,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 5,
                            ),
                            itemCount: categoryFilters.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 8),
                            itemBuilder: (context, idx) {
                              final cat = categoryFilters[idx];
                              final String id = cat['id'] as String;
                              final String label = cat['label'] as String;
                              final IconData icon = cat['icon'] as IconData;
                              final bool selected = ctrl.selectedCategoryId == id;

                              return InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () => ctrl.selectCategory(id),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  alignment: Alignment.center,
                                  decoration: ShapeDecoration(
                                    color: selected
                                        ? accentColor
                                        : indicatorColor.withValues(
                                            alpha: isDark ? 0.08 : 0.055,
                                          ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      side: BorderSide(
                                        color: selected
                                            ? accentColor
                                            : indicatorColor.withValues(alpha: 0.14),
                                        width: 0.9,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        icon,
                                        size: (chipFontSize * 1.08).clamp(14.5, 19.0),
                                        color: selected
                                            ? (isDark ? Colors.black : Colors.white)
                                            : accentColor,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        label,
                                        maxLines: 1,
                                        style: TextStyle(
                                          fontFamily: fontFamily,
                                          fontSize: chipFontSize,
                                          fontWeight: selected
                                              ? FontWeight.bold
                                              : FontWeight.w600,
                                          color: selected
                                              ? (isDark ? Colors.black : Colors.white)
                                              : indicatorColor.withValues(alpha: 0.88),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),

                      Divider(
                        height: 1,
                        color: indicatorColor.withValues(alpha: 0.12),
                      ),

                      Expanded(
                        child: !ctrl.isIndexReady
                            ? _buildLoadingBody(
                                indicatorColor: indicatorColor,
                                accentColor: accentColor,
                                fontFamily: fontFamily,
                                cardTitleSize: cardTitleSize,
                              )
                            : (ctrl.isSearching
                                ? _buildSearchResultsBody(
                                    context: context,
                                    ctrl: ctrl,
                                    indicatorColor: indicatorColor,
                                    canvasColor: canvasColor,
                                    accentColor: accentColor,
                                    isDark: isDark,
                                    fontFamily: fontFamily,
                                    cardTitleSize: cardTitleSize,
                                    cardSubSize: cardSubSize,
                                    chipFontSize: chipFontSize,
                                  )
                                : _buildCatalogBody(
                                    context: context,
                                    ctrl: ctrl,
                                    indicatorColor: indicatorColor,
                                    canvasColor: canvasColor,
                                    accentColor: accentColor,
                                    isDark: isDark,
                                    fontFamily: fontFamily,
                                    cardTitleSize: cardTitleSize,
                                    cardSubSize: cardSubSize,
                                    chipFontSize: chipFontSize,
                                  )),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildLoadingBody({
    required Color indicatorColor,
    required Color accentColor,
    required String fontFamily,
    required double cardTitleSize,
  }) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Cargando estudios bíblicos...',
            style: TextStyle(
              fontFamily: fontFamily,
              fontSize: cardTitleSize,
              color: indicatorColor.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCatalogBody({
    required BuildContext context,
    required StudiesController ctrl,
    required Color indicatorColor,
    required Color canvasColor,
    required Color accentColor,
    required bool isDark,
    required String fontFamily,
    required double cardTitleSize,
    required double cardSubSize,
    required double chipFontSize,
  }) {
    final double bottomClearance =
        MediaQuery.of(context).padding.bottom + 84.0;

    final List<StudyCategoryDefinition> visibleCategories =
        ctrl.selectedCategoryId == 'all'
            ? StudiesController.categories
            : StudiesController.categories
                .where((c) => c.id == ctrl.selectedCategoryId)
                .toList();

    return RawScrollbar(
      controller: ctrl.catalogScrollController,
      thumbColor: indicatorColor.withValues(alpha: 0.35),
      radius: const Radius.circular(30),
      child: ListView(
        controller: ctrl.catalogScrollController,
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottomClearance),
        children: [
          // Estudios consultados recientemente
          if (ctrl.recentStudyTopics.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Leídos recientemente',
              style: TextStyle(
                fontFamily: fontFamily,
                fontSize: cardSubSize,
                fontWeight: FontWeight.bold,
                color: indicatorColor.withValues(alpha: 0.70),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ctrl.recentStudyTopics.map((topic) {
                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => ctrl.openTopicByTitle(topic),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: ShapeDecoration(
                      color: indicatorColor.withValues(
                        alpha: isDark ? 0.08 : 0.05,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: indicatorColor.withValues(alpha: 0.12),
                          width: 0.8,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: (chipFontSize * 1.05).clamp(14.0, 19.0),
                          color: indicatorColor.withValues(alpha: 0.58),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            topic,
                            softWrap: true,
                            style: TextStyle(
                              fontFamily: fontFamily,
                              fontSize: chipFontSize,
                              fontWeight: FontWeight.w500,
                              color: indicatorColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => ctrl.removeRecentTopic(topic),
                          child: Icon(
                            Icons.close_rounded,
                            size: (chipFontSize * 1.0).clamp(14.0, 18.0),
                            color: indicatorColor.withValues(alpha: 0.45),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],

          const SizedBox(height: 20),

          // Vista Índice alfabético A–Z o Categorías temáticas
          if (ctrl.selectedCategoryId == 'az') ...[
            Text(
              'Explorar toda la biblioteca (${ctrl.totalGuidesCount} estudios)',
              style: TextStyle(
                fontFamily: fontFamily,
                fontSize: cardSubSize,
                fontWeight: FontWeight.bold,
                color: indicatorColor.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: StudiesController.azLetters.map((letter) {
                final bool selected = ctrl.selectedAzLetter == letter;
                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => ctrl.selectAzLetter(letter),
                  child: Container(
                    width: (chipFontSize * 2.25).clamp(34.0, 46.0),
                    height: (chipFontSize * 2.25).clamp(34.0, 46.0),
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: selected
                          ? accentColor
                          : indicatorColor.withValues(
                              alpha: isDark ? 0.08 : 0.055,
                            ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: selected
                              ? accentColor
                              : indicatorColor.withValues(alpha: 0.14),
                          width: 0.8,
                        ),
                      ),
                    ),
                    child: Text(
                      letter,
                      style: TextStyle(
                        fontFamily: fontFamily,
                        fontSize: chipFontSize,
                        fontWeight: FontWeight.bold,
                        color: selected
                            ? (isDark ? Colors.black : Colors.white)
                            : indicatorColor,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            ...() {
              final azGuides = ctrl.getGuidesForAzLetter(ctrl.selectedAzLetter);
              return [
                for (int i = 0; i < azGuides.length; i++) ...[
                  _buildStudyCatalogCard(
                    guide: azGuides[i],
                    ctrl: ctrl,
                    indicatorColor: indicatorColor,
                    accentColor: accentColor,
                    isDark: isDark,
                    fontFamily: fontFamily,
                    cardTitleSize: cardTitleSize,
                    cardSubSize: cardSubSize,
                  ),
                  if (i < azGuides.length - 1) const SizedBox(height: 10),
                ],
              ];
            }(),
          ] else ...[
            for (int cIdx = 0; cIdx < visibleCategories.length; cIdx++) ...[
              _buildCategorySection(
                category: visibleCategories[cIdx],
                ctrl: ctrl,
                indicatorColor: indicatorColor,
                accentColor: accentColor,
                isDark: isDark,
                fontFamily: fontFamily,
                cardTitleSize: cardTitleSize,
                cardSubSize: cardSubSize,
              ),
              if (cIdx < visibleCategories.length - 1)
                const SizedBox(height: 22),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildCategorySection({
    required StudyCategoryDefinition category,
    required StudiesController ctrl,
    required Color indicatorColor,
    required Color accentColor,
    required bool isDark,
    required String fontFamily,
    required double cardTitleSize,
    required double cardSubSize,
  }) {
    final guides = ctrl.resolveCategoryGuides(category);
    if (guides.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              category.icon,
              size: (cardTitleSize * 0.96).clamp(18.0, 24.0),
              color: accentColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                category.label,
                softWrap: true,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: cardTitleSize,
                  fontWeight: FontWeight.bold,
                  color: indicatorColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (int i = 0; i < guides.length; i++) ...[
          _buildStudyCatalogCard(
            guide: guides[i],
            ctrl: ctrl,
            indicatorColor: indicatorColor,
            accentColor: accentColor,
            isDark: isDark,
            fontFamily: fontFamily,
            cardTitleSize: cardTitleSize,
            cardSubSize: cardSubSize,
          ),
          if (i < guides.length - 1) const SizedBox(height: 9),
        ],
      ],
    );
  }

  Widget _buildSearchResultsBody({
    required BuildContext context,
    required StudiesController ctrl,
    required Color indicatorColor,
    required Color canvasColor,
    required Color accentColor,
    required bool isDark,
    required String fontFamily,
    required double cardTitleSize,
    required double cardSubSize,
    required double chipFontSize,
  }) {
    final results = ctrl.searchResults;
    final double bottomClearance =
        MediaQuery.of(context).padding.bottom + 84.0;

    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.school_outlined,
                size: 44,
                color: indicatorColor.withValues(alpha: 0.30),
              ),
              const SizedBox(height: 12),
              Text(
                'No hay un estudio llamado "${ctrl.currentQuery}"',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: cardTitleSize,
                  fontWeight: FontWeight.w600,
                  color: indicatorColor.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Prueba con otro tema (ej. Ansiedad, Perdón, Fe, Matrimonio) o busca la frase directamente en Referencias.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: fontFamily,
                  fontSize: cardSubSize,
                  color: indicatorColor.withValues(alpha: 0.58),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RawScrollbar(
      controller: ctrl.catalogScrollController,
      thumbColor: indicatorColor.withValues(alpha: 0.35),
      radius: const Radius.circular(30),
      child: ListView.separated(
        controller: ctrl.catalogScrollController,
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottomClearance),
        itemCount: results.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, idx) => _buildStudyCatalogCard(
          guide: results[idx],
          ctrl: ctrl,
          indicatorColor: indicatorColor,
          accentColor: accentColor,
          isDark: isDark,
          fontFamily: fontFamily,
          cardTitleSize: cardTitleSize,
          cardSubSize: cardSubSize,
          highlightAsTop: idx == 0,
        ),
      ),
    );
  }

  /// Tarjeta limpia de un solo nivel: muestra solo Título + Mapa breve de apartados (CERO párrafos cortados con "...")
  Widget _buildStudyCatalogCard({
    required BibleStudyGuide guide,
    required StudiesController ctrl,
    required Color indicatorColor,
    required Color accentColor,
    required bool isDark,
    required String fontFamily,
    required double cardTitleSize,
    required double cardSubSize,
    bool highlightAsTop = false,
  }) {
    final List<String> sectionNames = guide.sections
        .map((s) => s.heading)
        .where((h) => h.isNotEmpty)
        .take(3)
        .toList();
    final String outlineSummary = sectionNames.join(' · ');

    return InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: () => ctrl.openStudyGuide(guide),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: ShapeDecoration(
          color: highlightAsTop
              ? accentColor.withValues(alpha: isDark ? 0.13 : 0.085)
              : indicatorColor.withValues(alpha: isDark ? 0.055 : 0.035),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
            side: BorderSide(
              color: highlightAsTop
                  ? accentColor.withValues(alpha: isDark ? 0.34 : 0.25)
                  : indicatorColor.withValues(alpha: isDark ? 0.11 : 0.08),
              width: highlightAsTop ? 1.1 : 0.8,
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    guide.title,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: fontFamily,
                      fontSize: cardTitleSize,
                      fontWeight: FontWeight.bold,
                      color: indicatorColor,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${guide.sections.length} ${guide.sections.length == 1 ? 'apartado' : 'apartados'} · ${guide.totalVersesCount} pasajes',
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: fontFamily,
                      fontSize: (cardSubSize * 0.92).clamp(12.5, 18.0),
                      fontWeight: FontWeight.w600,
                      color: accentColor,
                    ),
                  ),
                  if (outlineSummary.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      outlineSummary,
                      softWrap: true,
                      style: TextStyle(
                        fontFamily: fontFamily,
                        fontSize: (cardSubSize * 0.92).clamp(12.5, 18.5),
                        height: 1.32,
                        color: indicatorColor.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              size: (cardTitleSize * 1.15).clamp(20.0, 28.0),
              color: highlightAsTop
                  ? accentColor
                  : indicatorColor.withValues(alpha: 0.45),
            ),
          ],
        ),
      ),
    );
  }
}
