import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';

/// Botón con efecto táctil de relieve 3D futurista y minimalista.
/// Simula una tecla física de alta precisión con bisel superior de luz,
/// borde de profundidad inferior y animación de hundimiento mecánico al presionar.
class Tactile3DButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? highlightColor;
  final Color? shadowColor;
  final double borderRadius;
  final double depth;
  final EdgeInsetsGeometry padding;
  final BoxConstraints? constraints;
  final String? semanticLabel;

  const Tactile3DButton({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.backgroundColor,
    this.borderColor,
    this.highlightColor,
    this.shadowColor,
    this.borderRadius = AppRadius.r16,
    this.depth = 2.5,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    this.constraints,
    this.semanticLabel,
  });

  @override
  State<Tactile3DButton> createState() => _Tactile3DButtonState();
}

class _Tactile3DButtonState extends State<Tactile3DButton> {
  bool _isPressed = false;

  void _handleTapDown(TapDownDetails _) {
    if (widget.onTap == null && widget.onLongPress == null) return;
    setState(() => _isPressed = true);
    HapticFeedback.selectionClick();
  }

  void _handleTapUp(TapUpDetails _) {
    if (_isPressed) {
      setState(() => _isPressed = false);
    }
  }

  void _handleTapCancel() {
    if (_isPressed) {
      setState(() => _isPressed = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Paleta de relieve 3D moderna y futurista
    final bg = widget.backgroundColor ??
        (isDark ? AppTheme.surfaceElevatedDark : AppTheme.surfaceElevatedLight);

    final border = widget.borderColor ??
        (isDark ? AppTheme.outlineDark : AppTheme.outlineLight);

    // Luz cenital superior (bisel brillante)
    final highlight = widget.highlightColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.10)
            : Colors.white.withValues(alpha: 0.85));

    // Sombra de espesor de tecla 3D inferior
    final lipShadow = widget.shadowColor ??
        (isDark
            ? AppTheme.backgroundDark
            : AppTheme.outlineLight);

    // Sombra ambiental difusa
    final ambientShadow = isDark
        ? Colors.black.withValues(alpha: 0.40)
        : AppTheme.onSurfaceLight.withValues(alpha: 0.08);

    final currentDepth = _isPressed ? 0.6 : widget.depth;
    final translateY = _isPressed ? (widget.depth - 0.6) : 0.0;

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: MouseRegion(
        cursor: widget.onTap != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: GestureDetector(
          onTapDown: _handleTapDown,
          onTapUp: _handleTapUp,
          onTapCancel: _handleTapCancel,
          onTap: () {
            if (widget.onTap != null) {
              HapticFeedback.lightImpact();
              widget.onTap!();
            }
          },
          onLongPress: widget.onLongPress != null
              ? () {
                  HapticFeedback.mediumImpact();
                  widget.onLongPress!();
                }
              : null,
          child: AnimatedContainer(
            duration: AppMotion.reduced(context)
                ? Duration.zero
                : (_isPressed ? AppMotion.press : AppMotion.release),
            curve: _isPressed ? Curves.easeOutCubic : AppMotion.spring,
            transformAlignment: Alignment.center,
            transform: Matrix4.translationValues(0, translateY, 0)
              ..scaleByDouble(
                  _isPressed && !AppMotion.reduced(context) ? 0.97 : 1.0,
                  _isPressed && !AppMotion.reduced(context) ? 0.97 : 1.0,
                  1.0,
                  1.0),
            constraints: widget.constraints,
            padding: widget.padding,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(
                color: border,
                width: 1.0,
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.alphaBlend(highlight, bg),
                  bg,
                ],
                stops: const [0.0, 0.45],
              ),
              boxShadow: [
                // 1. Sombra de borde 3D (labio físico inferior de la tecla)
                BoxShadow(
                  color: lipShadow,
                  offset: Offset(0, currentDepth),
                  blurRadius: 0,
                  spreadRadius: 0,
                ),
                // 2. Sombra ambiental difusa proyectada
                BoxShadow(
                  color: ambientShadow,
                  offset: Offset(0, currentDepth + 2.0),
                  blurRadius: _isPressed ? 2.5 : 5.0,
                  spreadRadius: -0.5,
                ),
              ],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
