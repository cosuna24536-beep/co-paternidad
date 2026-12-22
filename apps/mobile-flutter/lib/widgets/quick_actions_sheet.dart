import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';

enum MainQuickAction { expense, event, message }

/// Duracion total de la entrada: la hoja nace con escala/resorte desde el boton
/// central y las opciones entran escalonadas [quickSheetStagger] cada una.
const Duration kQuickSheetDuration = Duration(milliseconds: 420);
const Duration kQuickSheetStagger = AppMotion.entryStep; // 60 ms
const Duration _kOptionsDelay = Duration(milliseconds: 80);

/// Hoja de acciones rapidas del boton central (+). Nace desde el boton con
/// escala y resorte, las opciones entran escalonadas y se cierra arrastrando
/// hacia abajo con la misma fisica (sigue el dedo y vuelve con resorte si no
/// se suelta lo bastante lejos). Con "reducir movimiento" entra y sale solo con
/// un fundido de 100 ms, sin escala ni escalonado.
Future<MainQuickAction?> showQuickActionsSheet(BuildContext context) {
  final reduced = AppMotion.reduced(context);
  return showGeneralDialog<MainQuickAction>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black54,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    transitionDuration: reduced ? AppMotion.reducedFade : kQuickSheetDuration,
    transitionBuilder: (_, animation, _, child) {
      if (reduced) {
        return FadeTransition(opacity: animation, child: child);
      }
      final scale = CurvedAnimation(
        parent: animation,
        curve: AppMotion.spring,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: const Interval(0, 0.5, curve: Curves.easeOut),
        ),
        child: ScaleTransition(
          // Nace desde abajo al centro, donde esta el boton +.
          alignment: Alignment.bottomCenter,
          scale: Tween<double>(begin: 0.82, end: 1).animate(scale),
          child: child,
        ),
      );
    },
    pageBuilder: (ctx, animation, _) => Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        type: MaterialType.transparency,
        child: QuickActionsSheet(
          animation: animation,
          onClose: () => Navigator.of(ctx).pop(),
        ),
      ),
    ),
  );
}

class QuickActionsSheet extends StatefulWidget {
  /// Animacion de la ruta (para el escalonado). Null = sin escalonado.
  final Animation<double>? animation;

  /// Cierre por arrastre. Null = el arrastre no cierra.
  final VoidCallback? onClose;

  const QuickActionsSheet({super.key, this.animation, this.onClose});

  @override
  State<QuickActionsSheet> createState() => _QuickActionsSheetState();
}

class _QuickActionsSheetState extends State<QuickActionsSheet>
    with SingleTickerProviderStateMixin {
  static const double _closeDistance = 90;
  static const double _closeVelocity = 700;

  double _dy = 0;
  late final AnimationController _back = AnimationController(
    vsync: this,
    duration: AppMotion.release,
  );

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  void _onDragStart(DragStartDetails _) => _back.stop();

  void _onDragUpdate(DragUpdateDetails d) {
    if (AppMotion.reduced(context)) return;
    setState(() => _dy = (_dy + d.delta.dy).clamp(0.0, 600.0));
  }

  void _onDragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    final far = _dy > _closeDistance || v > _closeVelocity;
    if (far && widget.onClose != null) {
      widget.onClose!();
      return;
    }
    if (_dy == 0) return;
    // Vuelve a su sitio con la misma curva de resorte de la entrada.
    final from = _dy;
    final curve = CurvedAnimation(parent: _back, curve: AppMotion.spring);
    void tick() => setState(() => _dy = from * (1 - curve.value));
    _back
      ..addListener(tick)
      ..forward(from: 0).whenComplete(() {
        _back.removeListener(tick);
        if (mounted) setState(() => _dy = 0);
      });
  }

  Widget _stagger(int index, Widget child) {
    final anim = widget.animation;
    if (anim == null || AppMotion.reduced(context)) return child;
    final total = kQuickSheetDuration.inMilliseconds;
    final start =
        (_kOptionsDelay.inMilliseconds +
            kQuickSheetStagger.inMilliseconds * index) /
        total;
    final end = (start + 0.45).clamp(0.0, 1.0);
    final curved = CurvedAnimation(
      parent: anim,
      curve: Interval(start.clamp(0.0, 1.0), end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.35),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = AppTheme.of(context).accent;
    final outline = isDark ? AppTheme.outlineDark : AppTheme.outlineLight;

    final softPrimary = isDark
        ? AppTheme.primarySoftDark
        : AppTheme.primarySoftLight;

    Widget option(
      int index,
      MainQuickAction action,
      IconData icon,
      String label, {
      bool featured = false,
    }) => _stagger(
      index,
      ListTile(
        minTileHeight: 64,
        tileColor: featured ? softPrimary : null,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.br24),
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: accent,
          child: Icon(icon, color: AppTheme.onColor(accent)),
        ),
        title: Text(
          label,
          style: AppTypography.sans(
            fontSize: AppTypography.body16,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        trailing: const Icon(PhosphorIconsRegular.caretRight),
        onTap: () => Navigator.of(context).pop(action),
      ),
    );

    // Sin scroll propio: la hoja es modal, asi el arrastre vertical solo
    // pertenece a ella y nunca compite con el scroll de las pantallas.
    return SafeArea(
      child: Transform.translate(
        offset: Offset(0, _dy),
        child: GestureDetector(
          key: const ValueKey('quick_sheet_drag'),
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: _onDragStart,
          onVerticalDragUpdate: _onDragUpdate,
          onVerticalDragEnd: _onDragEnd,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s16,
              0,
              AppSpacing.s16,
              AppSpacing.s16,
            ),
            child: Material(
              color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.br32,
                side: BorderSide(color: outline),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: outline,
                        borderRadius: AppRadius.br12,
                      ),
                    ),
                    AppSpacing.v12,
                    option(
                      0,
                      MainQuickAction.expense,
                      PhosphorIconsRegular.receipt,
                      'Registrar gasto',
                      featured: true,
                    ),
                    option(
                      1,
                      MainQuickAction.event,
                      PhosphorIconsRegular.calendar,
                      'Nuevo evento',
                    ),
                    option(
                      2,
                      MainQuickAction.message,
                      PhosphorIconsRegular.chatCircle,
                      'Nuevo mensaje',
                    ),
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
