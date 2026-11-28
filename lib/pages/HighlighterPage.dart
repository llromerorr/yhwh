import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lazy_load_scrollview/lazy_load_scrollview.dart';
import 'package:yhwh/classes/ColorPalette.dart';
import 'package:yhwh/controllers/HighlighterPageController.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/models/highlighterItem.dart';
import 'package:yhwh/pages/MainPage.dart';
import 'package:yhwh/pages/ReadPreferences.dart';
import 'package:yhwh/widgets/CardVerseHightlight.dart';
import 'package:yhwh/widgets/GlassContainer.dart';
import 'package:yhwh/widgets/HighlighterBottomSheet.dart';

class HighlighterPage extends StatefulWidget {
  final bool isTab;

  const HighlighterPage({Key? key, this.isTab = false}) : super(key: key);

  @override
  State<HighlighterPage> createState() => _HighlighterPageState();
}

class _HighlighterPageState extends State<HighlighterPage> {
  final ScrollController _scrollController = ScrollController();
  final ScrollController _filterScrollController = ScrollController();
  final ValueNotifier<({double left, double right})> _filterFadeNotifier =
      ValueNotifier((left: 0.0, right: 0.0));
  int? _selectedColorIndex;
  bool _showScrollToTop = false;
  String? _toastMessage;
  IconData? _toastIcon;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _filterScrollController.addListener(_onFilterScroll);
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _filterScrollController.removeListener(_onFilterScroll);
    _filterScrollController.dispose();
    _filterFadeNotifier.dispose();
    super.dispose();
  }

  void _updateFilterFades(ScrollMetrics metrics) {
    final double left = ((metrics.pixels - 4.0) / 14.0).clamp(0.0, 1.0);
    final double right =
        ((metrics.maxScrollExtent - metrics.pixels - 4.0) / 14.0)
            .clamp(0.0, 1.0);
    final current = _filterFadeNotifier.value;
    if ((left - current.left).abs() > 0.01 ||
        (right - current.right).abs() > 0.01) {
      _filterFadeNotifier.value = (left: left, right: right);
    }
  }

  void _onFilterScroll() {
    if (!_filterScrollController.hasClients) return;
    _updateFilterFades(_filterScrollController.position);
  }

  void _showPinToast(String message, IconData icon) {
    _toastTimer?.cancel();
    setState(() {
      _toastMessage = message;
      _toastIcon = icon;
    });
    _toastTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) {
        setState(() => _toastMessage = null);
      }
    });
  }

  void _dismissPinToast() {
    _toastTimer?.cancel();
    if (_toastMessage != null && mounted) {
      setState(() => _toastMessage = null);
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final bool shouldShow = _scrollController.offset > 140.0;
    if (shouldShow != _showScrollToTop && mounted) {
      setState(() => _showScrollToTop = shouldShow);
    }
  }

  Widget _buildAcrylicToastCard({
    required BuildContext context,
    required ReadPreferencesController readPrefs,
    required Color indicatorColor,
    required Color canvasColor,
    required bool isDark,
    required double blur,
    required Gradient? acrylicGradient,
    required List<BoxShadow> buttonShadows,
  }) {
    final Color borderColor = indicatorColor.withValues(
      alpha: isDark ? 0.18 : 0.14,
    );
    return GlassContainer(
      enableAcrylic: readPrefs.enableAcrylicEffect,
      enableShadows: readPrefs.enableShadows,
      blur: blur,
      borderRadius: BorderRadius.circular(30.0),
      border: Border.all(
        color: readPrefs.enableAcrylicEffect
            ? borderColor
            : indicatorColor.withValues(alpha: isDark ? 0.35 : 0.20),
        width: 1.2,
      ),
      gradient: acrylicGradient,
      color: readPrefs.enableAcrylicEffect ? null : canvasColor,
      boxShadow: buttonShadows,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.noScaling,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_toastIcon != null) ...[
                Icon(
                  _toastIcon,
                  size: 16,
                  color: indicatorColor,
                ),
                const SizedBox(width: 8),
              ],
              Text(
                _toastMessage ?? '',
                maxLines: 1,
                style: TextStyle(
                  color: indicatorColor,
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color indicatorColor = Theme.of(context).indicatorColor;
    final Color canvasColor = Theme.of(context).canvasColor;
    final double statusBarHeight = MediaQuery.of(context).padding.top;
    final palette = Theme.of(context).extension<ColorPalette>();

    return Scaffold(
      backgroundColor: canvasColor,
      body: GetBuilder<ReadPreferencesController>(
        init: ReadPreferencesController(),
        builder: (readPrefs) => GetBuilder<HighlighterPageController>(
          init: HighlighterPageController(),
          builder: (controller) {
            final allItems = controller.data;
            final Map<int, int> colorCounts = {};
            for (final item in allItems) {
              final idx = ColorPalette.getHighlightIndex(item.color);
              if (idx >= 0) {
                colorCounts[idx] = (colorCounts[idx] ?? 0) + 1;
              }
            }
            // controller.data viene ordenado del más reciente al más antiguo;
            // los colores fijados van primero y luego los demás por recencia.
            final List<int> recentColorIndices = colorCounts.keys.toList();
            final List<int> pinnedPresent = controller.pinnedColorIndices
                .where((idx) => colorCounts.containsKey(idx))
                .toList();
            final List<int> unpinnedRecent = recentColorIndices
                .where((idx) => !controller.pinnedColorIndices.contains(idx))
                .toList();
            final List<int> orderedColorIndices = [
              ...pinnedPresent,
              ...unpinnedRecent,
            ];

            if (_selectedColorIndex != null &&
                !colorCounts.containsKey(_selectedColorIndex)) {
              _selectedColorIndex = null;
            }

            final List<HighlighterItem> filteredItems = _selectedColorIndex == null
                ? allItems
                : allItems
                    .where(
                      (item) =>
                          ColorPalette.getHighlightIndex(item.color) ==
                          _selectedColorIndex,
                    )
                    .toList();

            final bool hasFilters = orderedColorIndices.length > 1;
            final double headerHeight = statusBarHeight + 56.0;
            final double scale = readPrefs.fontScaleFactor;
            final double counterFontSize = (12.5 * scale).clamp(12.0, 17.0);
            final double titleFontSize = (22.0 * scale).clamp(20.0, 28.0);
            final double navBarBottom = MediaQuery.of(context).padding.bottom;
            final double bottomFilterOffset =
                navBarBottom + CompactCenterFloatFabLocation.kCapsuleBottomMargin;
            final double scrollTopBottomOffset = hasFilters
                ? bottomFilterOffset + 48.0 + 10.0
                : bottomFilterOffset;
            final double blur = isDark
                ? ControlCenterVisualConfig.darkBlurSigma
                : ControlCenterVisualConfig.lightBlurSigma;
            final Gradient? acrylicGradient = readPrefs.enableAcrylicEffect
                ? (isDark
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          indicatorColor.withValues(
                            alpha: ControlCenterVisualConfig.darkButtonTopAlpha,
                          ),
                          indicatorColor.withValues(
                            alpha:
                                ControlCenterVisualConfig.darkButtonBottomAlpha,
                          ),
                        ],
                      )
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(
                            alpha:
                                ControlCenterVisualConfig.lightButtonTopAlpha,
                          ),
                          Colors.white.withValues(
                            alpha: ControlCenterVisualConfig
                                .lightButtonBottomAlpha,
                          ),
                        ],
                      ))
                : null;
            final List<BoxShadow> buttonShadows = [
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

            return Stack(
              children: [
                if (allItems.isEmpty)
                  _EmptyHighlightsState(
                    indicatorColor: indicatorColor,
                    isDark: isDark,
                    topOffset: headerHeight,
                    fontFamily: readPrefs.currentFontFamily,
                  )
                else
                  LazyLoadScrollView(
                    onEndOfPage: controller.lazyAddMoreData,
                    child: RawScrollbar(
                      interactive: true,
                      controller: _scrollController,
                      radius: const Radius.circular(30),
                      thumbColor: indicatorColor.withValues(alpha: 0.4),
                      child: ListView.separated(
                        controller: _scrollController,
                        itemCount: filteredItems.length,
                        padding: EdgeInsets.fromLTRB(
                          20,
                          headerHeight + 12,
                          20,
                          navBarBottom + (hasFilters ? 76 : 24),
                        ),
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = filteredItems[index];
                          return CardVerseHightlight(
                            key: ValueKey(item.id),
                            highlighterItem: item,
                            onTap: () {
                              HighlighterBottomSheet.show(
                                context: context,
                                highlighterItem: item,
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),

                // Encabezado acrílico continuo
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: GlassContainer(
                    enableAcrylic: readPrefs.enableAcrylicEffect,
                    enableShadows: readPrefs.enableShadows,
                    blur: isDark
                        ? ControlCenterVisualConfig.darkBlurSigma
                        : ControlCenterVisualConfig.lightBlurSigma,
                    border: Border(
                      bottom: BorderSide(
                        color: indicatorColor.withValues(
                          alpha: isDark ? 0.14 : 0.09,
                        ),
                        width: 1.0,
                      ),
                    ),
                    gradient: readPrefs.enableAcrylicEffect
                        ? (isDark
                            ? LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  canvasColor.withValues(
                                    alpha: ControlCenterVisualConfig
                                        .darkPanelTopAlpha,
                                  ),
                                  canvasColor.withValues(
                                    alpha: ControlCenterVisualConfig
                                        .darkPanelBottomAlpha,
                                  ),
                                ],
                              )
                            : LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  Colors.white.withValues(
                                    alpha: ControlCenterVisualConfig
                                        .lightPanelBottomAlpha,
                                  ),
                                  Colors.white.withValues(
                                    alpha: ControlCenterVisualConfig
                                        .lightPanelTopAlpha,
                                  ),
                                ],
                              ))
                        : null,
                    color: readPrefs.enableAcrylicEffect ? null : canvasColor,
                    child: Padding(
                      padding: EdgeInsets.only(top: statusBarHeight),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: 56.0,
                            child: Padding(
                              padding: EdgeInsets.only(
                                left: widget.isTab ? 20.0 : 8.0,
                                right: 20.0,
                              ),
                              child: Row(
                                children: [
                                  if (!widget.isTab) ...[
                                    IconButton(
                                      tooltip: 'Volver',
                                      icon: Icon(
                                        Icons.arrow_back_rounded,
                                        color: indicatorColor,
                                      ),
                                      onPressed: Get.back,
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Expanded(
                                    child: Text(
                                      'Resaltados',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textScaler: TextScaler.noScaling,
                                      style: TextStyle(
                                        fontSize: titleFontSize,
                                        fontFamily: readPrefs.currentFontFamily,
                                        fontWeight: FontWeight.bold,
                                        color: indicatorColor,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      color: indicatorColor.withValues(
                                        alpha: isDark ? 0.12 : 0.07,
                                      ),
                                    ),
                                    child: Text(
                                      '${filteredItems.length} ${filteredItems.length == 1 ? 'pasaje' : 'pasajes'}',
                                      textScaler: TextScaler.noScaling,
                                      style: TextStyle(
                                        fontSize: counterFontSize,
                                        fontFamily: readPrefs.currentFontFamily,
                                        fontWeight: FontWeight.bold,
                                        color: indicatorColor.withValues(
                                          alpha: 0.78,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Separador del color del lienzo entre la cápsula inferior y la barra de navegación
                if (hasFilters)
                  Positioned(
                    bottom: (navBarBottom - 1.5).clamp(0.0, double.infinity),
                    left: 20,
                    right: 20,
                    height:
                        CompactCenterFloatFabLocation.kCapsuleBottomMargin + 9.0,
                    child: IgnorePointer(
                      child: ColoredBox(color: canvasColor),
                    ),
                  ),

                // Cápsula flotante acrílica inferior para filtros de color (alcance con una mano)
                if (hasFilters)
                  Positioned(
                    bottom: bottomFilterOffset,
                    left: 12,
                    right: 12,
                    child: GlassContainer(
                      width: double.infinity,
                      height: 48.0,
                      enableAcrylic: readPrefs.enableAcrylicEffect,
                      enableShadows: readPrefs.enableShadows,
                      blur: blur,
                      borderRadius: BorderRadius.circular(30.0),
                      border: Border.all(
                        color: indicatorColor.withValues(
                          alpha: readPrefs.enableAcrylicEffect
                              ? (isDark ? 0.18 : 0.14)
                              : (isDark ? 0.35 : 0.20),
                        ),
                        width: 1.2,
                      ),
                      gradient: acrylicGradient,
                      color:
                          readPrefs.enableAcrylicEffect ? null : canvasColor,
                      boxShadow: buttonShadows,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(29.0),
                        child: NotificationListener<ScrollMetricsNotification>(
                          onNotification: (notification) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) {
                                _updateFilterFades(notification.metrics);
                              }
                            });
                            return false;
                          },
                          child: ValueListenableBuilder<
                              ({double left, double right})>(
                            valueListenable: _filterFadeNotifier,
                            builder: (context, fades, child) {
                              return ShaderMask(
                                blendMode: BlendMode.dstIn,
                                shaderCallback: (Rect bounds) {
                                  return LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      Color.lerp(Colors.white,
                                          Colors.transparent, fades.left)!,
                                      Colors.white,
                                      Colors.white,
                                      Color.lerp(Colors.white,
                                          Colors.transparent, fades.right)!,
                                    ],
                                    stops: const [0.0, 0.055, 0.945, 1.0],
                                  ).createShader(bounds);
                                },
                                child: child,
                              );
                            },
                            child: ListView(
                              controller: _filterScrollController,
                              scrollDirection: Axis.horizontal,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                            children: [
                              Center(
                                child: _FilterAllPill(
                                  isSelected: _selectedColorIndex == null,
                                  indicatorColor: indicatorColor,
                                  canvasColor: canvasColor,
                                  isDark: isDark,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(
                                        () => _selectedColorIndex = null);
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              for (final colorIdx in orderedColorIndices) ...[
                                Center(
                                  child: _FilterColorChip(
                                    color: (palette != null &&
                                            colorIdx <
                                                palette.highlights.length)
                                        ? palette.highlights[colorIdx]
                                        : indicatorColor,
                                    count: colorCounts[colorIdx] ?? 0,
                                    isSelected:
                                        _selectedColorIndex == colorIdx,
                                    isPinned:
                                        controller.isColorPinned(colorIdx),
                                    indicatorColor: indicatorColor,
                                    canvasColor: canvasColor,
                                    isDark: isDark,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() {
                                        _selectedColorIndex =
                                            _selectedColorIndex == colorIdx
                                                ? null
                                                : colorIdx;
                                      });
                                    },
                                    onLongPress: () {
                                      HapticFeedback.mediumImpact();
                                      final bool nowPinned = controller
                                          .togglePinnedColor(colorIdx);
                                      _showPinToast(
                                        nowPinned
                                            ? 'Color fijado al inicio'
                                            : 'Color desfijado',
                                        nowPinned
                                            ? Icons.push_pin_rounded
                                            : Icons.push_pin_outlined,
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Notificación flotante acrílica (estilo Centro de Control) encima de la barra
                Positioned(
                  bottom: scrollTopBottomOffset + 4.0,
                  left: 24,
                  right: 24,
                  child: IgnorePointer(
                    ignoring: _toastMessage == null,
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, animation) {
                          return SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0.0, 0.25),
                              end: Offset.zero,
                            ).animate(animation),
                            child: ScaleTransition(
                              scale: Tween<double>(begin: 0.85, end: 1.0)
                                  .animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: _toastMessage != null
                            ? GestureDetector(
                                key: ValueKey(_toastMessage),
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  _dismissPinToast();
                                },
                                onVerticalDragEnd: (_) {
                                  HapticFeedback.selectionClick();
                                  _dismissPinToast();
                                },
                                child: _buildAcrylicToastCard(
                                  context: context,
                                  readPrefs: readPrefs,
                                  indicatorColor: indicatorColor,
                                  canvasColor: canvasColor,
                                  isDark: isDark,
                                  blur: blur,
                                  acrylicGradient: acrylicGradient,
                                  buttonShadows: buttonShadows,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),

                // Botón circular acrílico Subir igual al de las Intros
                if (allItems.isNotEmpty)
                  Positioned(
                    bottom: scrollTopBottomOffset - 10.0,
                    right: 2,
                    child: ClipRect(
                      child: Padding(
                        padding: const EdgeInsets.all(10.0),
                        child: IgnorePointer(
                          ignoring: !_showScrollToTop,
                          child: AnimatedSlide(
                            duration: const Duration(milliseconds: 220),
                            curve: _showScrollToTop
                                ? Curves.easeOutCubic
                                : Curves.easeInCubic,
                            offset: _showScrollToTop
                                ? Offset.zero
                                : const Offset(0.0, 1.5),
                            child: AnimatedScale(
                              duration: const Duration(milliseconds: 220),
                              curve: _showScrollToTop
                                  ? Curves.easeOutBack
                                  : Curves.easeInCubic,
                              scale: _showScrollToTop ? 1.0 : 0.75,
                              child: _HighlightsScrollTopButton(
                                size: 44.0,
                                enableAcrylic: readPrefs.enableAcrylicEffect,
                                enableShadows: readPrefs.enableShadows,
                                blur: blur,
                                border: Border.all(
                                  color: indicatorColor.withValues(
                                    alpha: readPrefs.enableAcrylicEffect
                                        ? (isDark ? 0.18 : 0.14)
                                        : (isDark ? 0.35 : 0.20),
                                  ),
                                  width: 1.2,
                                ),
                                gradient: acrylicGradient,
                                fallbackColor: canvasColor,
                                shadows: buttonShadows,
                                iconColor: indicatorColor,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  if (_scrollController.hasClients) {
                                    _scrollController.animateTo(
                                      0.0,
                                      duration:
                                          const Duration(milliseconds: 340),
                                      curve: Curves.easeOutCubic,
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FilterAllPill extends StatelessWidget {
  final bool isSelected;
  final Color indicatorColor;
  final Color canvasColor;
  final bool isDark;
  final VoidCallback onTap;

  const _FilterAllPill({
    required this.isSelected,
    required this.indicatorColor,
    required this.canvasColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Todos',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isSelected
                ? indicatorColor
                : indicatorColor.withValues(alpha: isDark ? 0.12 : 0.08),
            border: Border.all(
              color: isSelected
                  ? indicatorColor
                  : indicatorColor.withValues(alpha: isDark ? 0.22 : 0.14),
              width: 1.4,
            ),
          ),
          child: Icon(
            Icons.apps_rounded,
            size: 19,
            color: isSelected
                ? canvasColor
                : indicatorColor.withValues(alpha: 0.85),
          ),
        ),
      ),
    );
  }
}

class _FilterColorChip extends StatefulWidget {
  final Color color;
  final int count;
  final bool isSelected;
  final bool isPinned;
  final Color indicatorColor;
  final Color canvasColor;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _FilterColorChip({
    required this.color,
    required this.count,
    required this.isSelected,
    required this.isPinned,
    required this.indicatorColor,
    required this.canvasColor,
    required this.isDark,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  State<_FilterColorChip> createState() => _FilterColorChipState();
}

class _FilterColorChipState extends State<_FilterColorChip> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final Color fillColor = widget.color.withValues(
      alpha: widget.isDark
          ? (widget.isSelected ? 0.28 : 0.16)
          : (widget.isSelected ? 0.24 : 0.14),
    );
    final Color borderColor = widget.isSelected
        ? widget.indicatorColor
        : widget.color.withValues(
            alpha: widget.isDark ? 0.48 : 0.40,
          );
    final Color countColor = widget.indicatorColor.withValues(alpha: 0.92);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      onLongPress: () {
        setState(() => _isPressed = false);
        widget.onLongPress();
      },
      child: AnimatedScale(
        scale: _isPressed ? 0.86 : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutBack,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              width: 36.0,
              height: 36.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fillColor,
                border: Border.all(
                  color: borderColor,
                  width: widget.isSelected ? 2.2 : 1.3,
                ),
              ),
              child: Text(
                '${widget.count}',
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: widget.count >= 100 ? 10.5 : 12.5,
                  fontWeight: FontWeight.bold,
                  color: countColor,
                  height: 1.0,
                ),
              ),
            ),
            if (widget.isPinned)
              Positioned(
                top: -2.0,
                right: -2.0,
                child: Container(
                  width: 14.0,
                  height: 14.0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.indicatorColor,
                    border: Border.all(
                      color: widget.canvasColor,
                      width: 1.4,
                    ),
                  ),
                  child: Icon(
                    Icons.push_pin_rounded,
                    size: 8.5,
                    color: widget.canvasColor,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HighlightsScrollTopButton extends StatefulWidget {
  final double size;
  final bool enableAcrylic;
  final bool enableShadows;
  final double blur;
  final Border border;
  final Gradient? gradient;
  final Color fallbackColor;
  final List<BoxShadow> shadows;
  final Color iconColor;
  final VoidCallback onTap;

  const _HighlightsScrollTopButton({
    required this.size,
    required this.enableAcrylic,
    required this.enableShadows,
    required this.blur,
    required this.border,
    required this.gradient,
    required this.fallbackColor,
    required this.shadows,
    required this.iconColor,
    required this.onTap,
  });

  @override
  State<_HighlightsScrollTopButton> createState() =>
      _HighlightsScrollTopButtonState();
}

class _HighlightsScrollTopButtonState extends State<_HighlightsScrollTopButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutBack,
        child: Tooltip(
          message: 'Volver arriba',
          child: GlassContainer(
            width: widget.size,
            height: widget.size,
            enableAcrylic: widget.enableAcrylic,
            enableShadows: widget.enableShadows,
            blur: widget.blur,
            borderRadius: BorderRadius.circular(widget.size / 2),
            border: widget.border,
            gradient: widget.gradient,
            color: widget.enableAcrylic ? null : widget.fallbackColor,
            boxShadow: widget.shadows,
            child: Center(
              child: Icon(
                Icons.keyboard_arrow_up_rounded,
                size: 24,
                color: widget.iconColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyHighlightsState extends StatelessWidget {
  final Color indicatorColor;
  final bool isDark;
  final double topOffset;
  final String fontFamily;

  const _EmptyHighlightsState({
    required this.indicatorColor,
    required this.isDark,
    required this.topOffset,
    required this.fontFamily,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(32, topOffset + 24, 32, 110),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: indicatorColor.withValues(alpha: isDark ? 0.10 : 0.06),
              ),
              child: Icon(
                Icons.bookmark_outline_rounded,
                size: 30,
                color: indicatorColor.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Aún no tienes versículos resaltados',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontFamily: fontFamily,
                fontWeight: FontWeight.bold,
                color: indicatorColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Mantén presionado cualquier versículo mientras lees para destacarlo con tu color favorito.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                fontFamily: fontFamily,
                height: 1.4,
                color: indicatorColor.withValues(alpha: 0.62),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
