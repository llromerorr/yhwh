import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Botón Circular de Superficie Táctil con Micro-Rebote y Respuesta Háptica.
/// Diseñado para interactuar sobre fondos GlassContainer sin anidar BackdropFilters.
class SurfaceIconButton extends StatefulWidget {
  final IconData icon;
  final Color iconColor;
  final double iconSize;
  final Gradient? gradient;
  final Color borderColor;
  final double borderWidth;
  final double size;
  final String tooltip;
  final VoidCallback onTap;
  final bool enableShadows;
  final bool enableAcrylic;

  const SurfaceIconButton({
    Key? key,
    required this.icon,
    required this.iconColor,
    this.iconSize = 20.0,
    this.gradient,
    required this.borderColor,
    this.borderWidth = 1.2,
    this.size = 40.0,
    required this.tooltip,
    required this.onTap,
    this.enableShadows = true,
    this.enableAcrylic = true,
  }) : super(key: key);

  @override
  State<SurfaceIconButton> createState() => _SurfaceIconButtonState();
}

class _SurfaceIconButtonState extends State<SurfaceIconButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Tooltip(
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
        child: AnimatedScale(
          scale: _isPressed ? 0.88 : 1.0,
          duration: const Duration(milliseconds: 130),
          curve: Curves.easeOutBack,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: widget.gradient,
              border: Border.all(
                color: widget.borderColor,
                width: widget.borderWidth,
              ),
              boxShadow: [
                if (widget.enableShadows) ...[
                  if (!isDark) ...[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                    BoxShadow(
                      color: Colors.white.withValues(
                        alpha: widget.enableAcrylic ? 0.35 : 0.95,
                      ),
                      blurRadius: 2,
                      offset: const Offset(0, -1),
                    ),
                  ] else ...[
                    // Modo Oscuro / OLED: Bisel de cristal superior + sombra de oclusión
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
              ],
            ),
            child: Center(
              child: Icon(
                widget.icon,
                size: widget.iconSize,
                color: widget.iconColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
