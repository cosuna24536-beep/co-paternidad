import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';

enum MainQuickAction { expense, event, message }

/// Hoja de acciones rápidas del botón central. Se cierra deslizando hacia abajo;
/// con "reducir movimiento" entra y sale solo con un fundido de 100 ms.
Future<MainQuickAction?> showQuickActionsSheet(BuildContext context) {
  if (!AppMotion.reduced(context)) {
    return showModalBottomSheet<MainQuickAction>(
      context: context,
      backgroundColor: Colors.transparent,
      elevation: 0,
      isScrollControlled: true,
      builder: (_) => const QuickActionsSheet(),
    );
  }
  return showGeneralDialog<MainQuickAction>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    transitionDuration: AppMotion.reducedFade,
    transitionBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (ctx, _, _) => Align(
      alignment: Alignment.bottomCenter,
      child: GestureDetector(
        onVerticalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) > 100) Navigator.of(ctx).pop();
        },
        child: const Material(
          type: MaterialType.transparency,
          child: QuickActionsSheet(),
        ),
      ),
    ),
  );
}

class QuickActionsSheet extends StatelessWidget {
  const QuickActionsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = AppTheme.of(context).accent;
    final outline = isDark ? AppTheme.outlineDark : AppTheme.outlineLight;

    final softPrimary =
        isDark ? AppTheme.primarySoftDark : AppTheme.primarySoftLight;

    Widget option(
      MainQuickAction action,
      IconData icon,
      String label, {
      bool featured = false,
    }) =>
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
        );

    return SafeArea(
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
          // El scroll global (siempre desplazable) se quedaria con el arrastre
          // e impediria cerrar la hoja deslizando.
          child: ScrollConfiguration(
            behavior: const MaterialScrollBehavior(),
            child: SingleChildScrollView(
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
                      MainQuickAction.expense,
                      PhosphorIconsRegular.receipt,
                      'Registrar gasto',
                      featured: true,
                    ),
                    option(
                      MainQuickAction.event,
                      PhosphorIconsRegular.calendar,
                      'Nuevo evento',
                    ),
                    option(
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
