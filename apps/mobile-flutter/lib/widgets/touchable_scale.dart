import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_motion.dart';

/// Widget de micro-interacción que aplica una suave respuesta elástica (scale 0.97)
/// y retroalimentación háptica sutil para enriquecer la experiencia táctil.
class TouchableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scaleDown;
  final Duration duration;
  final bool enableHaptic;
  final HitTestBehavior behavior;
  final String? semanticLabel;
  final bool? semanticSelected;

  const TouchableScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scaleDown = 0.965,
    this.duration = const Duration(milliseconds: 110),
    this.enableHaptic = true,
    this.behavior = HitTestBehavior.opaque,
    this.semanticLabel,
    this.semanticSelected,
  });

  @override
  State<TouchableScale> createState() => _TouchableScaleState();
}

class _TouchableScaleState extends State<TouchableScale> {
  bool _isPressed = false;

  void _handleTapDown(TapDownDetails details) {
    if (widget.onTap == null && widget.onLongPress == null) return;
    setState(() => _isPressed = true);
    if (widget.enableHaptic) {
      HapticFeedback.selectionClick();
    }
  }

  void _handleTapUp(TapUpDetails details) {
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
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    Widget interactive = MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: widget.behavior,
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress != null
            ? () {
                if (widget.enableHaptic) {
                  HapticFeedback.mediumImpact();
                }
                widget.onLongPress!();
              }
            : null,
        child: AnimatedScale(
          scale: (_isPressed && !disableAnimations) ? widget.scaleDown : 1.0,
          duration: disableAnimations
              ? Duration.zero
              : (_isPressed ? AppMotion.press : AppMotion.release),
          curve: _isPressed ? Curves.easeOutCubic : AppMotion.spring,
          child: AnimatedOpacity(
            opacity: (_isPressed && !disableAnimations) ? 0.88 : 1.0,
            duration: disableAnimations ? Duration.zero : AppMotion.press,
            child: widget.child,
          ),
        ),
      ),
    );

    if (widget.semanticLabel != null || widget.semanticSelected != null) {
      interactive = Semantics(
        button: widget.onTap != null || widget.onLongPress != null,
        selected: widget.semanticSelected,
        label: widget.semanticLabel,
        excludeSemantics: widget.semanticLabel != null,
        child: interactive,
      );
    }

    return interactive;
  }
}
