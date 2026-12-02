import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';

const String kExpenseSuccessAnimation = 'assets/animations/exito_gasto.json';
const String kSettleSuccessAnimation =
    'assets/animations/exito_liquidacion.json';

/// Check animado discreto sobre la pantalla; no bloquea toques y se retira
/// solo. Con reducir movimiento se muestra el cuadro final, sin animar.
void showSuccessCheck(
  BuildContext context, {
  required String asset,
  required String label,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => SuccessCheck(
      asset: asset,
      label: label,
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
  final VoidCallback onDone;

  const SuccessCheck({
    super.key,
    required this.asset,
    required this.label,
    required this.onDone,
  });

  @override
  State<SuccessCheck> createState() => _SuccessCheckState();
}

class _SuccessCheckState extends State<SuccessCheck>
    with SingleTickerProviderStateMixin {
  static const _play = Duration(milliseconds: 1100);
  static const _hold = Duration(milliseconds: 600);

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
    final playShare = _play.inMilliseconds / (_play + _hold).inMilliseconds;
    final progress = AppMotion.reduced(context)
        ? const AlwaysStoppedAnimation<double>(1)
        : CurvedAnimation(parent: _controller, curve: Interval(0, playShare));
    return IgnorePointer(
      child: Center(
        child: Material(
          color: cs.surface,
          elevation: 6,
          borderRadius: AppRadius.br24,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Semantics(
              liveRegion: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Lottie.asset(
                    widget.asset,
                    controller: progress,
                    width: 120,
                    height: 120,
                  ),
                  AppSpacing.v8,
                  Text(
                    widget.label,
                    style: AppTypography.sans(
                      fontSize: AppTypography.body16,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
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
