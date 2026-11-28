import 'package:animate_do/animate_do.dart' as animateDo;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:yhwh/classes/BackupManager.dart';
import 'package:yhwh/controllers/MainPageController.dart';
import 'package:yhwh/controllers/ReadPreferencesController.dart';
import 'package:yhwh/pages/ReadPreferences.dart';
import 'package:yhwh/widgets/GlassContainer.dart';

class ContactPage extends StatelessWidget {
  const ContactPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color indicatorColor = Theme.of(context).indicatorColor;
    final double statusBarHeight = MediaQuery.of(context).padding.top;

    return animateDo.FadeIn(
      duration: const Duration(milliseconds: 150),
      child: Scaffold(
        backgroundColor: Theme.of(context).canvasColor,
        body: Stack(
          children: [
            SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20, statusBarHeight + 24, 20, 110),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Logo de la iglesia + crédito limpio
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: isDark ? 0.35 : 0.10,
                              ),
                              blurRadius: 20,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const CircleAvatar(
                          backgroundColor: Colors.white,
                          radius: 70,
                          child: Image(
                            isAntiAlias: true,
                            image: AssetImage('assets/portrait_logo.png'),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Iglesia YHWH',
                        style: TextStyle(
                          fontSize: 20,
                          fontFamily: 'Baloo',
                          fontWeight: FontWeight.bold,
                          color: indicatorColor,
                          letterSpacing: 0.2,
                        ),
                      ),
                      Text(
                        'Desarrollado por Luis Romero',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontFamily: 'Baloo',
                          color: indicatorColor.withValues(alpha: 0.62),
                        ),
                      ),

                      const SizedBox(height: 22),

                      // Sección 1: Comunidad y Contacto
                      _ContactLinksCard(
                        indicatorColor: indicatorColor,
                        isDark: isDark,
                      ),

                      const SizedBox(height: 14),

                      // Sección 2: Versión y Actualizaciones
                      _UpdatesSectionCard(
                        indicatorColor: indicatorColor,
                        isDark: isDark,
                      ),

                      const SizedBox(height: 14),

                      // Sección 3: Respaldo de datos
                      const _BackupSectionCard(),
                    ],
                  ),
                ),
              ),
            ),

            // Área segura superior con el mismo efecto acrílico continuo que BiblePage
            if (statusBarHeight > 0)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: GetBuilder<ReadPreferencesController>(
                  init: ReadPreferencesController(),
                  builder: (readPrefs) => SizedBox(
                    height: statusBarHeight,
                    child: GlassContainer(
                      enableAcrylic: readPrefs.enableAcrylicEffect,
                      enableShadows: readPrefs.enableShadows,
                      blur: isDark
                          ? ControlCenterVisualConfig.darkBlurSigma
                          : ControlCenterVisualConfig.lightBlurSigma,
                      gradient: readPrefs.enableAcrylicEffect
                          ? (isDark
                              ? LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Theme.of(context).canvasColor.withValues(
                                          alpha: ControlCenterVisualConfig
                                              .darkPanelTopAlpha,
                                        ),
                                    Theme.of(context).canvasColor.withValues(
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
                      color: readPrefs.enableAcrylicEffect
                          ? null
                          : Theme.of(context).canvasColor,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

BoxDecoration _sectionCardDecoration({
  required Color indicatorColor,
  required bool isDark,
}) {
  return BoxDecoration(
    borderRadius: BorderRadius.circular(22),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        indicatorColor.withValues(alpha: isDark ? 0.07 : 0.045),
        indicatorColor.withValues(alpha: isDark ? 0.03 : 0.02),
      ],
    ),
    border: Border.all(
      color: indicatorColor.withValues(alpha: isDark ? 0.14 : 0.10),
      width: 1.0,
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color indicatorColor;
  final bool isDark;
  final Widget? trailing;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.indicatorColor,
    required this.isDark,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: indicatorColor.withValues(alpha: isDark ? 0.12 : 0.08),
          ),
          child: Icon(icon, size: 18, color: indicatorColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontFamily: 'Baloo',
                  fontWeight: FontWeight.bold,
                  color: indicatorColor,
                  height: 1.15,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: indicatorColor.withValues(alpha: 0.62),
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _ContactLinksCard extends StatelessWidget {
  final Color indicatorColor;
  final bool isDark;

  const _ContactLinksCard({
    required this.indicatorColor,
    required this.isDark,
  });

  static const _links = [
    (FontAwesomeIcons.instagram, 'Instagram', 'https://instagram.com/iglesiayhwh'),
    (FontAwesomeIcons.youtube, 'YouTube', 'https://www.youtube.com/@iglesiayhwh'),
    (FontAwesomeIcons.tiktok, 'TikTok', 'https://www.tiktok.com/@iglesia.yhwh'),
    (FontAwesomeIcons.github, 'GitHub', 'https://github.com/llromerorr/yhwh/releases'),
    (FontAwesomeIcons.solidEnvelope, 'Email', 'mailto:yhwh.principal@gmail.com'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: _sectionCardDecoration(
        indicatorColor: indicatorColor,
        isDark: isDark,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            icon: Icons.public_rounded,
            title: 'Comunidad y contacto',
            subtitle: 'Redes oficiales y soporte',
            indicatorColor: indicatorColor,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _links.map((item) {
              return InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  launchUrl(Uri.parse(item.$3), mode: LaunchMode.externalApplication);
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: indicatorColor.withValues(alpha: isDark ? 0.09 : 0.055),
                    border: Border.all(
                      color: indicatorColor.withValues(alpha: isDark ? 0.14 : 0.09),
                      width: 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(item.$1, size: 15, color: indicatorColor),
                      const SizedBox(width: 7),
                      Text(
                        item.$2,
                        style: TextStyle(
                          fontSize: 13,
                          fontFamily: 'Baloo',
                          fontWeight: FontWeight.bold,
                          color: indicatorColor,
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
    );
  }
}

class _UpdatesSectionCard extends StatelessWidget {
  final Color indicatorColor;
  final bool isDark;

  const _UpdatesSectionCard({
    required this.indicatorColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MainPageController>(
      id: 'update_ui',
      builder: (_) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: _sectionCardDecoration(
            indicatorColor: indicatorColor,
            isDark: isDark,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SectionHeader(
                icon: Icons.system_update_rounded,
                title: 'Actualizaciones',
                subtitle: _.isUpdateAvailable
                    ? 'Nueva versión v${_.latestVersion} disponible'
                    : 'Versión instalada y estado',
                indicatorColor: indicatorColor,
                isDark: isDark,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: indicatorColor.withValues(alpha: isDark ? 0.14 : 0.08),
                  ),
                  child: Text(
                    'v${_.currentVersion}',
                    style: TextStyle(
                      fontSize: 12,
                      fontFamily: 'Baloo',
                      fontWeight: FontWeight.bold,
                      color: indicatorColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              AnimatedSize(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                child: _.isDownloadCompleted
                    ? _PillActionButton(
                        icon: Icons.download_done_rounded,
                        label: '¡Instalar v${_.latestVersion} ahora!',
                        filled: true,
                        solidHighlight: true,
                        indicatorColor: indicatorColor,
                        canvasColor: Theme.of(context).canvasColor,
                        isDark: isDark,
                        onTap: _.installUpdate,
                      )
                    : _.isDownloading
                        ? Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Descargando actualización...',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontFamily: 'Baloo',
                                      fontWeight: FontWeight.bold,
                                      color: indicatorColor,
                                    ),
                                  ),
                                  Text(
                                    '${(_.downloadProgress * 100).toInt()}%',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontFamily: 'Baloo',
                                      fontWeight: FontWeight.bold,
                                      color: indicatorColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: _.downloadProgress,
                                minHeight: 6,
                                backgroundColor:
                                    indicatorColor.withValues(alpha: 0.16),
                                color: indicatorColor,
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ],
                          )
                        : _.isUpdateAvailable
                            ? _PillActionButton(
                                icon: Icons.system_update_rounded,
                                label: 'Descargar actualización v${_.latestVersion}',
                                filled: true,
                                indicatorColor: indicatorColor,
                                canvasColor: Theme.of(context).canvasColor,
                                isDark: isDark,
                                onTap: _.downloadUpdate,
                              )
                            : _PillActionButton(
                                icon: _.isCheckingUpdate
                                    ? Icons.sync_rounded
                                    : Icons.refresh_rounded,
                                label: _.isCheckingUpdate
                                    ? 'Buscando...'
                                    : 'Buscar actualizaciones',
                                filled: false,
                                indicatorColor: indicatorColor,
                                canvasColor: Theme.of(context).canvasColor,
                                isDark: isDark,
                                onTap: _.isCheckingUpdate
                                    ? null
                                    : _.checkForUpdatesManually,
                              ),
              ),
              if (_.updateStatusNote != null && !_.isUpdateAvailable) ...[
                const SizedBox(height: 8),
                Text(
                  _.updateStatusNote!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: indicatorColor.withValues(alpha: 0.70),
                  ),
                ),
              ],
              if (_.updateError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _.updateError!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: indicatorColor.withValues(alpha: 0.76),
                  ),
                ),
                const SizedBox(height: 6),
                _PillActionButton(
                  icon: Icons.open_in_browser_rounded,
                  label: 'Abrir descarga en el navegador',
                  filled: false,
                  indicatorColor: indicatorColor,
                  canvasColor: Theme.of(context).canvasColor,
                  isDark: isDark,
                  onTap: _.openReleaseInBrowser,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _BackupSectionCard extends StatefulWidget {
  const _BackupSectionCard();

  @override
  State<_BackupSectionCard> createState() => _BackupSectionCardState();
}

class _BackupSectionCardState extends State<_BackupSectionCard> {
  bool _isBusy = false;
  BackupResult? _lastResult;

  Future<void> _handleExport() async {
    if (_isBusy) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isBusy = true;
      _lastResult = null;
    });
    final res = await BackupManager.exportBackup();
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _lastResult = res.cancelled ? null : res;
    });
  }

  Future<void> _handleImport() async {
    if (_isBusy) return;
    HapticFeedback.selectionClick();
    final indicatorColor = Theme.of(context).indicatorColor;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor:
            isDark ? const Color(0xFF141416) : Theme.of(ctx).canvasColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: indicatorColor.withValues(alpha: isDark ? 0.20 : 0.10),
            width: 1.0,
          ),
        ),
        title: Text(
          'Restaurar respaldo',
          style: TextStyle(
            fontFamily: 'Baloo',
            fontWeight: FontWeight.bold,
            color: indicatorColor,
          ),
        ),
        content: Text(
          'Se reemplazarán tus resaltados y ajustes actuales por los del archivo que selecciones.',
          style: TextStyle(
            fontSize: 14,
            height: 1.4,
            color: indicatorColor.withValues(alpha: 0.78),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancelar',
              style: TextStyle(
                fontFamily: 'Baloo',
                color: indicatorColor.withValues(alpha: 0.65),
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: indicatorColor,
              foregroundColor: Theme.of(ctx).canvasColor,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Elegir archivo',
              style: TextStyle(fontFamily: 'Baloo', fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isBusy = true;
      _lastResult = null;
    });
    final res = await BackupManager.importBackup();
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _lastResult = res.cancelled ? null : res;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color indicatorColor = Theme.of(context).indicatorColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: _sectionCardDecoration(
        indicatorColor: indicatorColor,
        isDark: isDark,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SectionHeader(
            icon: Icons.shield_outlined,
            title: 'Respaldo de datos',
            subtitle: 'Resaltados y preferencias (.json)',
            indicatorColor: indicatorColor,
            isDark: isDark,
            trailing: _isBusy
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: indicatorColor,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _PillActionButton(
                  icon: Icons.upload_file_rounded,
                  label: 'Guardar',
                  filled: true,
                  indicatorColor: indicatorColor,
                  canvasColor: Theme.of(context).canvasColor,
                  isDark: isDark,
                  onTap: _isBusy ? null : _handleExport,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PillActionButton(
                  icon: Icons.download_for_offline_outlined,
                  label: 'Restaurar',
                  filled: false,
                  indicatorColor: indicatorColor,
                  canvasColor: Theme.of(context).canvasColor,
                  isDark: isDark,
                  onTap: _isBusy ? null : _handleImport,
                ),
              ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: _lastResult != null
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _lastResult!.success
                              ? Icons.check_circle_outline_rounded
                              : Icons.info_outline_rounded,
                          size: 15,
                          color: _lastResult!.success
                              ? (isDark
                                  ? const Color(0xFF81C995)
                                  : const Color(0xFF1E7E34))
                              : indicatorColor.withValues(alpha: 0.75),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _lastResult!.message,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: indicatorColor.withValues(alpha: 0.80),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _PillActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final bool solidHighlight;
  final Color indicatorColor;
  final Color canvasColor;
  final bool isDark;
  final VoidCallback? onTap;

  const _PillActionButton({
    required this.icon,
    required this.label,
    required this.filled,
    this.solidHighlight = false,
    required this.indicatorColor,
    required this.canvasColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_PillActionButton> createState() => _PillActionButtonState();
}

class _PillActionButtonState extends State<_PillActionButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final Color fgColor = widget.solidHighlight
        ? widget.canvasColor
        : widget.indicatorColor;
    final Color bgColor = widget.solidHighlight
        ? widget.indicatorColor
        : (widget.filled
            ? widget.indicatorColor.withValues(alpha: widget.isDark ? 0.14 : 0.09)
            : Colors.transparent);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown:
          widget.onTap == null ? null : (_) => setState(() => _isPressed = true),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _isPressed = false);
              widget.onTap!();
            },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutBack,
        child: Container(
          height: 40,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: bgColor,
            border: widget.solidHighlight
                ? null
                : Border.all(
                    color: widget.indicatorColor.withValues(
                      alpha: widget.filled
                          ? (widget.isDark ? 0.22 : 0.16)
                          : (widget.isDark ? 0.16 : 0.12),
                    ),
                    width: 1.0,
                  ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, size: 17, color: fgColor),
              const SizedBox(width: 6),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontFamily: 'Baloo',
                  fontWeight: FontWeight.bold,
                  color: fgColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
