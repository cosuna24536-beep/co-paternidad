import '../demo/demo_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import '../services/onboarding_service.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';

/// Coach marks de primera visita (Onboarding Fase B).
/// Implementacion propia y ligera: scrim con foco sobre la accion principal,
/// una frase, «Entendido» y «Saltar». Se muestra una sola vez por seccion.
class CoachMarks {
  CoachMarks._();

  static const String calendar = 'calendar';
  static const String expenses = 'expenses';
  static const String messages = 'messages';
  static const String ai = 'ai';

  static final Set<String> _emptySections = <String>{};

  /// Las secciones con empty state propio (que ya ensena la misma accion)
  /// reportan aqui si lo estan mostrando. Devuelve [empty] para usarlo
  /// directamente como condicion en el build.
  static bool reportEmpty(String section, bool empty) {
    if (empty) {
      _emptySections.add(section);
    } else {
      _emptySections.remove(section);
    }
    return empty;
  }

  static bool isShowingEmptyState(String section) =>
      _emptySections.contains(section);

  @visibleForTesting
  static void resetForTest() => _emptySections.clear();

  static bool _visible = false;

  /// Muestra el coach mark de [section] si nunca se vio y la seccion no esta
  /// en empty state. Marca «visto» al mostrarse (saltar tambien cuenta).
  /// [targetKey] apunta al widget a enfocar; sin el, la tarjeta va centrada.
  static Future<bool> maybeShow(
    BuildContext context, {
    required String section,
    required String message,
    GlobalKey? targetKey,
    OnboardingService? service,
  }) async {
    // Demo: los coach marks de Fase B no se disparan ni marcan banderas reales.
    if (DemoMode.instance.active) return false;
    final svc = service ?? onboardingService;
    if (_visible || isShowingEmptyState(section)) return false;
    if (await svc.hasSeenCoach(section)) return false;
    if (!context.mounted || _visible || isShowingEmptyState(section)) {
      return false;
    }
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return false;

    await svc.markCoachSeen(section);
    if (!context.mounted) return false;

    late final OverlayEntry entry;
    void close() {
      if (!_visible) return;
      _visible = false;
      entry.remove();
    }

    entry = OverlayEntry(
      builder: (_) => _CoachOverlay(
        message: message,
        targetKey: targetKey,
        onClose: close,
      ),
    );
    _visible = true;
    overlay.insert(entry);
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    );
    return true;
  }
}

class _CoachOverlay extends StatefulWidget {
  final String message;
  final GlobalKey? targetKey;
  final VoidCallback onClose;

  const _CoachOverlay({
    required this.message,
    required this.targetKey,
    required this.onClose,
  });

  @override
  State<_CoachOverlay> createState() => _CoachOverlayState();
}

class _CoachOverlayState extends State<_CoachOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fade;

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(vsync: this, duration: AppMotion.shared);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respeta «reducir movimiento»: aparece sin animacion.
    if (AppMotion.reduced(context)) {
      _fade.value = 1;
    } else if (!_fade.isCompleted && !_fade.isAnimating) {
      _fade.forward();
    }
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  Rect? _targetRect() {
    final ctx = widget.targetKey?.currentContext;
    final box = ctx?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  void _dismiss() {
    HapticFeedback.lightImpact();
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppTheme.of(context);
    final size = MediaQuery.sizeOf(context);
    final target = _targetRect()?.inflate(AppSpacing.s8);
    final scrim = theme.colorScheme.scrim.withValues(alpha: 0.62);

    final cardBelow = target != null && target.center.dy < size.height / 2;
    final card = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Semantics(
        container: true,
        liveRegion: true,
        label: widget.message,
        child: Material(
          color: theme.cardTheme.color ?? theme.colorScheme.surface,
          borderRadius: AppRadius.br24,
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExcludeSemantics(
                  child: Text(
                    widget.message,
                    style: AppTypography.sans(
                      fontSize: AppTypography.body16,
                      fontWeight: FontWeight.w600,
                      color: palette.onSurface,
                      height: 1.35,
                    ),
                  ),
                ),
                AppSpacing.v12,
                Row(
                  children: [
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: _dismiss,
                      child: Text(
                        'Saltar',
                        style: AppTypography.sans(
                          fontSize: AppTypography.label14,
                          fontWeight: FontWeight.w600,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(44, 48),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.br16,
                        ),
                      ),
                      onPressed: _dismiss,
                      child: const Text('Entendido'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return FadeTransition(
      opacity: _fade,
      child: Stack(
        children: [
          // Bloquea toques al contenido; solo los botones cierran.
          Positioned.fill(
            child: ExcludeSemantics(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {},
                child: CustomPaint(
                  painter: _SpotlightPainter(
                    scrim: scrim,
                    hole: target,
                    ring: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.s16,
            right: AppSpacing.s16,
            top: target == null
                ? null
                : (cardBelow ? target.bottom + AppSpacing.s16 : null),
            bottom: target == null
                ? null
                : (cardBelow ? null : size.height - target.top + AppSpacing.s16),
            child: target == null
                ? SizedBox(
                    height: size.height,
                    child: Center(child: card),
                  )
                : Center(child: card),
          ),
        ],
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  final Color scrim;
  final Rect? hole;
  final Color ring;

  _SpotlightPainter({required this.scrim, required this.hole, required this.ring});

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Offset.zero & size);
    if (hole == null) {
      canvas.drawPath(full, Paint()..color = scrim);
      return;
    }
    final r = RRect.fromRectAndRadius(hole!, Radius.circular(hole!.shortestSide / 2));
    final cut = Path.combine(PathOperation.difference, full, Path()..addRRect(r));
    canvas.drawPath(cut, Paint()..color = scrim);
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = ring,
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) =>
      old.scrim != scrim || old.hole != hole || old.ring != ring;
}
