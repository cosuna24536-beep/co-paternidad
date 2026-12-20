import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';

const String kExpenseSuccessAnimation = 'assets/animations/exito_gasto.json';
const String kSettleSuccessAnimation =
    'assets/animations/exito_liquidacion.json';

/// Check animado discreto sobre la pantalla; no bloquea toques y se retira
/// solo. Con reducir movimiento se muestra el cuadro final, sin animar.
/// Cuando [badge] o [subtitle] están presentes, muestra la variante especial
/// de primera victoria.
void showSuccessCheck(
  BuildContext context, {
  required String asset,
  required String label,
  String? badge,
  String? subtitle,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => SuccessCheck(
      asset: asset,
      label: label,
      badge: badge,
      subtitle: subtitle,
      onDone: () {
        entry.remove();
        entry.dispose();
      },
    ),
  );
  overlay.insert(entry);
}

class SuccessCheck extends StatefulWidget {
  final String asset;
  final String label;
  final String? badge;
  final String? subtitle;
  final VoidCallback onDone;

  const SuccessCheck({
    super.key,
    required this.asset,
    required this.label,
    required this.onDone,
    this.badge,
    this.subtitle,
  });

  @override
  State<SuccessCheck> createState() => _SuccessCheckState();
}

class _SuccessCheckState extends State<SuccessCheck>
    with SingleTickerProviderStateMixin {
  static const _play = Duration(milliseconds: 1100);
  static const _defaultHold = Duration(milliseconds: 600);
  static const _milestoneHold = Duration(milliseconds: 1100);

  Duration get _hold => (widget.badge != null || widget.subtitle != null)
      ? _milestoneHold
      : _defaultHold;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _play + _hold,
  );

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final palette = AppTheme.of(context);
    final isMilestone = widget.badge != null || widget.subtitle != null;
    final playShare = _play.inMilliseconds / (_play + _hold).inMilliseconds;
    final progress = AppMotion.reduced(context)
        ? const AlwaysStoppedAnimation<double>(1)
        : CurvedAnimation(parent: _controller, curve: Interval(0, playShare));

    return IgnorePointer(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s32),
          child: Material(
            color: cs.surface,
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.br24,
              side: isMilestone
                  ? BorderSide(color: cs.primary.withValues(alpha: 0.35))
                  : BorderSide.none,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: Semantics(
                liveRegion: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.badge != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s12,
                          vertical: AppSpacing.s4,
                        ),
                        decoration: BoxDecoration(
                          color: palette.primarySoft,
                          borderRadius: AppRadius.br12,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              PhosphorIconsFill.sparkle,
                              size: 14,
                              color: palette.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              widget.badge!,
                              style: AppTypography.sans(
                                fontSize: AppTypography.caption12,
                                fontWeight: FontWeight.w700,
                                color: palette.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppSpacing.v8,
                    ],
                    Lottie.asset(
                      widget.asset,
                      controller: progress,
                      width: 120,
                      height: 120,
                    ),
                    AppSpacing.v8,
                    Text(
                      widget.label,
                      textAlign: TextAlign.center,
                      style: AppTypography.sans(
                        fontSize: AppTypography.body16,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                    if (widget.subtitle != null) ...[
                      AppSpacing.v4,
                      Text(
                        widget.subtitle!,
                        textAlign: TextAlign.center,
                        style: AppTypography.sans(
                          fontSize: AppTypography.label14,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
