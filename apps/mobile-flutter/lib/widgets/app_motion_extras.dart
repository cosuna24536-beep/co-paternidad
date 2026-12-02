import '../theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'app_motion.dart';

/// Boton que cambia de forma al actuar: pasa de ancho completo a un circulo con
/// palomita. [onPressed] devuelve false si no pudo actuar (p. ej. formulario
/// invalido) y entonces no cambia; si devuelve true, hace el morph y llama
/// [onCompleted]. Usa el color primario del tema.
class MorphingButton extends StatefulWidget {
  final String label;
  final bool Function() onPressed;
  final VoidCallback onCompleted;
  final double height;

  const MorphingButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.onCompleted,
    this.height = 52,
  });

  @override
  State<MorphingButton> createState() => _MorphingButtonState();
}

class _MorphingButtonState extends State<MorphingButton> {
  bool _done = false;

  Future<void> _tap() async {
    if (_done) return;
    if (!widget.onPressed()) return;
    final off = AppMotion.reduced(context);
    setState(() => _done = true);
    await Future<void>.delayed(
      off ? Duration.zero : const Duration(milliseconds: 520),
    );
    if (mounted) widget.onCompleted();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final off = AppMotion.reduced(context);
    final d = off ? Duration.zero : const Duration(milliseconds: 320);
    return LayoutBuilder(
      builder: (context, box) {
        return Align(
          alignment: Alignment.center,
          child: Semantics(
            button: true,
            label: _done ? 'Listo' : widget.label,
            child: GestureDetector(
              onTap: _tap,
              child: AnimatedContainer(
                duration: d,
                curve: Curves.easeInOutCubic,
                width: _done ? widget.height : box.maxWidth,
                height: widget.height,
                decoration: BoxDecoration(
                  color: cs.primary,
                  borderRadius: BorderRadius.circular(
                    _done ? widget.height / 2 : 16,
                  ),
                ),
                alignment: Alignment.center,
                child: AnimatedSwitcher(
                  duration: d,
                  child: _done
                      ? Icon(
                          PhosphorIconsBold.check,
                          key: const ValueKey('ok'),
                          color: cs.onPrimary,
                        )
                      : Text(
                          widget.label,
                          key: const ValueKey('label'),
                          maxLines: 1,
                          style: TextStyle(
                            color: cs.onPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Toast superior con barra de progreso que se vacia en [duration]. Opcional:
/// accion (p. ej. Deshacer). Se descarta solo. Devuelve una funcion para cerrarlo.
VoidCallback showProgressToast(
  BuildContext context, {
  required String message,
  Duration duration = const Duration(seconds: 5),
  String? actionLabel,
  VoidCallback? onAction,
  IconData icon = PhosphorIconsFill.checkCircle,
  double? staticProgress,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late OverlayEntry entry;
  var closed = false;
  void close() {
    if (closed) return;
    closed = true;
    entry.remove();
  }

  entry = OverlayEntry(
    builder: (_) => _ProgressToast(
      message: message,
      duration: duration,
      actionLabel: actionLabel,
      staticProgress: staticProgress,
      icon: icon,
      onAction: () {
        close();
        onAction?.call();
      },
      onDone: close,
    ),
  );
  overlay.insert(entry);
  return close;
}

class _ProgressToast extends StatefulWidget {
  final String message;
  final Duration duration;
  final String? actionLabel;
  final VoidCallback onAction;
  final VoidCallback onDone;
  final IconData icon;
  final double? staticProgress;

  const _ProgressToast({
    required this.message,
    required this.duration,
    required this.actionLabel,
    required this.onAction,
    required this.onDone,
    required this.icon,
    required this.staticProgress,
  });

  @override
  State<_ProgressToast> createState() => _ProgressToastState();
}

class _ProgressToastState extends State<_ProgressToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _c.forward().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final off = AppMotion.reduced(context);
    final top = MediaQuery.paddingOf(context).top + 8;
    return Positioned(
      top: top,
      left: 16,
      right: 16,
      child: Material(
        color: Colors.transparent,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: off ? 1 : 0, end: 1),
          duration: off ? Duration.zero : const Duration(milliseconds: 320),
          curve: AppMotion.spring,
          builder: (context, t, child) => Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, (1 - t) * -24),
              child: child,
            ),
          ),
          child: Semantics(
            liveRegion: true,
            child: Container(
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cs.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                    child: Row(
                      children: [
                        Icon(widget.icon, color: cs.primary, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Text(
                              widget.message,
                              style: TextStyle(
                                color: cs.onSurface,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        if (widget.actionLabel != null)
                          TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 44),
                            ),
                            onPressed: widget.onAction,
                            child: Text(widget.actionLabel!),
                          ),
                      ],
                    ),
                  ),
                  AnimatedBuilder(
                    animation: _c,
                    builder: (_, _) => LinearProgressIndicator(
                      value: widget.staticProgress ?? (1 - _c.value),
                      minHeight: 4,
                      color: cs.primary,
                      backgroundColor: cs.primary.withValues(alpha: 0.12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dialogo que crece desde el centro de la tarjeta tocada ([origin]) en vez de
/// aparecer desde el centro de la pantalla. 320 ms; sin animacion si se reduce
/// movimiento.
Future<T?> showGrowDialog<T>({
  required BuildContext context,
  required BuildContext origin,
  required WidgetBuilder builder,
}) {
  final box = origin.findRenderObject() as RenderBox?;
  final screen = MediaQuery.sizeOf(context);
  var align = Alignment.center;
  if (box != null && box.hasSize) {
    final c = box.localToGlobal(box.size.center(Offset.zero));
    align = Alignment(
      (c.dx / screen.width) * 2 - 1,
      (c.dy / screen.height) * 2 - 1,
    );
  }
  final off = AppMotion.reduced(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cerrar',
    barrierColor: Colors.black54,
    transitionDuration: off ? Duration.zero : const Duration(milliseconds: 320),
    pageBuilder: (ctx, _, _) => builder(ctx),
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          alignment: align,
          scale: Tween<double>(begin: 0.6, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Parallax horizontal: desplaza el contenido interno unos px segun la
/// posicion del item en el scroll horizontal que lo contiene. Sin scroll
/// ancestro o con reducir movimiento, no hace nada.
class ParallaxShift extends StatelessWidget {
  final Widget child;
  final double extent;

  const ParallaxShift({super.key, required this.child, this.extent = 10});

  @override
  Widget build(BuildContext context) {
    final scrollable = Scrollable.maybeOf(context);
    if (scrollable == null || AppMotion.reduced(context)) return child;
    return AnimatedBuilder(
      animation: scrollable.position,
      child: child,
      builder: (context, child) {
        final box = context.findRenderObject() as RenderBox?;
        final viewBox = scrollable.context.findRenderObject() as RenderBox?;
        if (box == null ||
            viewBox == null ||
            !box.hasSize ||
            !viewBox.hasSize ||
            !box.attached) {
          return child!;
        }
        final dx = box
            .localToGlobal(box.size.center(Offset.zero), ancestor: viewBox)
            .dx;
        final t = ((dx / viewBox.size.width) * 2 - 1).clamp(-1.0, 1.0);
        return Transform.translate(offset: Offset(-t * extent, 0), child: child);
      },
    );
  }
}

/// Insignia de conteo que aparece con rebote. Oculta con 0.
class CountBadge extends StatelessWidget {
  final int count;
  final Color color;
  final Color textColor;

  const CountBadge({
    super.key,
    required this.count,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final off = AppMotion.reduced(context);
    return AnimatedScale(
      scale: count > 0 ? 1 : 0,
      duration: off ? Duration.zero : AppMotion.release,
      curve: AppMotion.spring,
      child: Container(
        constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
        padding: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(9),
        ),
        alignment: Alignment.center,
        child: Text(
          count > 9 ? '9+' : '$count',
          style: TextStyle(
            color: textColor,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}

/// Icono de modulo con [Hero]: la ficha viaja desde la tarjeta de Inicio hasta
/// el encabezado de la pantalla destino. Mismo tag en ambos extremos.
class ModuleHeroIcon extends StatelessWidget {
  final String tag;
  final IconData icon;
  final double size;
  final double iconSize;

  const ModuleHeroIcon({
    super.key,
    required this.tag,
    required this.icon,
    this.size = 34,
    this.iconSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Hero(
      tag: tag,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.backgroundLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
          ),
        ),
        child: Icon(
          icon,
          color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
          size: iconSize,
        ),
      ),
    );
  }
}
