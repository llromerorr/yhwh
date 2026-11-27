import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:yhwh/controllers/BiblePageController.dart';
import 'package:yhwh/controllers/MainPageController.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/pages/BiblePage.dart';
import 'package:yhwh/pages/ContactPage.dart'; // Import original recuperado
import 'package:yhwh/pages/HighlighterPage.dart';
import 'package:yhwh/pages/ReadPreferences.dart';
import 'package:yhwh/pages/StudiesPage.dart';
import 'package:yhwh/widgets/BibleNavigationFloatingButtons.dart';
import 'package:yhwh/widgets/GlassContainer.dart';

class MainPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    Get.lazyPut(() => BiblePageController());

    return GetBuilder<MainPageController>(
      init: MainPageController(),
      builder: (controller) {
          return Scaffold(
            extendBody: true,
            extendBodyBehindAppBar: true,
            backgroundColor: Theme.of(context).canvasColor,

            body: IndexedStack(
              index: controller.mainPagetabIndex,
              children: [
                BiblePage(),
                const StudiesPage(),
                const HighlighterPage(isTab: true),
                const ContactPage(),
              ],
            ),

            floatingActionButtonLocation: const CompactCenterFloatFabLocation(),
            floatingActionButton: const BibleNavigationFloatingButtons(),

            bottomNavigationBar: GetBuilder<ReadPreferencesController>(
              init: ReadPreferencesController(),
              builder: (readPrefs) {
                final isDark = Theme.of(context).brightness == Brightness.dark;
                final activeColor = Theme.of(context).indicatorColor;
                final inactiveColor = Theme.of(context).indicatorColor.withValues(
                      alpha: isDark ? 0.55 : 0.45,
                    );
                final canvasColor = Theme.of(context).canvasColor;

                int navBarIndex = 0;
                if (controller.mainPagetabIndex == 0) {
                  navBarIndex = 0;
                } else if (controller.mainPagetabIndex == 1) {
                  navBarIndex = 1;
                } else if (controller.mainPagetabIndex == 2) {
                  navBarIndex = 2;
                } else if (controller.mainPagetabIndex == 3) {
                  navBarIndex = 4;
                }

                final items = [
                  const _NavBarItemData(
                    icon: Icons.book_outlined,
                    activeIcon: Icons.book,
                    tooltip: 'Biblia',
                  ),
                  const _NavBarItemData(
                    icon: Icons.school_outlined,
                    activeIcon: Icons.school_rounded,
                    tooltip: 'Estudios',
                  ),
                  const _NavBarItemData(
                    icon: Icons.bookmark_outline_rounded,
                    activeIcon: Icons.bookmark_rounded,
                    tooltip: 'Resaltados',
                  ),
                  const _NavBarItemData(
                    icon: Icons.text_fields_rounded,
                    activeIcon: Icons.text_fields_rounded,
                    tooltip: 'Ajustes',
                  ),
                  _NavBarItemData(
                    icon: Icons.alternate_email_rounded,
                    activeIcon: Icons.alternate_email_rounded,
                    tooltip: 'Contacto',
                    badge: controller.isDownloadCompleted,
                  ),
                ];

                return GlassContainer(
                  enableAcrylic: readPrefs.enableAcrylicEffect,
                  enableShadows: readPrefs.enableShadows,
                  blur: isDark ? ControlCenterVisualConfig.darkBlurSigma : ControlCenterVisualConfig.lightBlurSigma,
                  border: Border(
                    top: BorderSide(
                      color: activeColor.withValues(
                        alpha: isDark ? 0.12 : 0.08,
                      ),
                      width: 0.7,
                    ),
                  ),
                  boxShadow: [
                    if (readPrefs.enableShadows) ...[
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.35 : 0.08,
                        ),
                        blurRadius: 24,
                        offset: const Offset(0, -4),
                      ),
                    ],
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
                  child: SafeArea(
                    top: false,
                    child: SizedBox(
                      height: 48.0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: List.generate(items.length, (index) {
                          final item = items[index];
                          final isSelected = (index == navBarIndex);

                          return _InstagramNavBarItem(
                            icon: item.icon,
                            activeIcon: item.activeIcon,
                            isSelected: isSelected,
                            hasBadge: item.badge,
                            tooltip: item.tooltip,
                            activeColor: activeColor,
                            inactiveColor: inactiveColor,
                            badgeBorderColor: canvasColor,
                            onTap: () {
                              if (Get.isRegistered<BiblePageController>()) {
                                Get.find<BiblePageController>().cancelSelectionModeOnTap();
                              }
                              if (index == 0) {
                                controller.bottomNavigationBarOnTap(0);
                              } else if (index == 1) {
                                controller.bottomNavigationBarOnTap(1);
                              } else if (index == 2) {
                                controller.bottomNavigationBarOnTap(2);
                              } else if (index == 3) {
                                ReadPreferencesControlCenter.show(context);
                              } else if (index == 4) {
                                controller.bottomNavigationBarOnTap(3);
                              }
                            },
                          );
                        }),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
      },
    );
  }
}

class _InstagramNavBarItem extends StatefulWidget {
  final IconData icon;
  final IconData activeIcon;
  final bool isSelected;
  final bool hasBadge;
  final String tooltip;
  final VoidCallback onTap;
  final Color activeColor;
  final Color inactiveColor;
  final Color badgeBorderColor;

  const _InstagramNavBarItem({
    Key? key,
    required this.icon,
    required this.activeIcon,
    required this.isSelected,
    this.hasBadge = false,
    required this.tooltip,
    required this.onTap,
    required this.activeColor,
    required this.inactiveColor,
    required this.badgeBorderColor,
  }) : super(key: key);

  @override
  State<_InstagramNavBarItem> createState() => _InstagramNavBarItemState();
}

class _InstagramNavBarItemState extends State<_InstagramNavBarItem> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Expanded(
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
          child: SizedBox(
            height: 48.0,
            child: Center(
              child: AnimatedScale(
                scale: _isPressed ? 0.84 : 1.0,
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOutBack,
                child: SizedBox(
                  width: 32.0,
                  height: 32.0,
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      Icon(
                        widget.isSelected ? widget.activeIcon : widget.icon,
                        size: 26.0,
                        color: widget.isSelected
                            ? widget.activeColor
                            : widget.inactiveColor,
                      ),
                      if (widget.hasBadge)
                        Positioned(
                          top: 1.0,
                          right: 1.0,
                          child: Container(
                            width: 8.5,
                            height: 8.5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFFF3040), // Instagram red dot
                              border: Border.all(
                                color: widget.badgeBorderColor,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                    ],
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

class _NavBarItemData {
  final IconData icon;
  final IconData activeIcon;
  final String tooltip;
  final bool badge;

  const _NavBarItemData({
    required this.icon,
    required this.activeIcon,
    required this.tooltip,
    this.badge = false,
  });
}

class CompactCenterFloatFabLocation extends FloatingActionButtonLocation {
  static const double kCapsuleBottomMargin = 12.0;

  const CompactCenterFloatFabLocation();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final double fabX = (scaffoldGeometry.scaffoldSize.width -
            scaffoldGeometry.floatingActionButtonSize.width) /
        2.0;
    final double fabY = scaffoldGeometry.contentBottom -
        scaffoldGeometry.floatingActionButtonSize.height -
        kCapsuleBottomMargin;
    return Offset(fabX, fabY);
  }
}
