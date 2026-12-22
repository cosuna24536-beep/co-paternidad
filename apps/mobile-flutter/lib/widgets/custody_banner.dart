import '../demo/demo_mode.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../services/haptic_feedback_service.dart';
import '../models/custody_calendar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../screens/custody_setup_screen.dart';
import '../services/family_service.dart';
import 'app_custom_icon.dart';
import 'tactile_3d_button.dart';
import '../theme/app_theme.dart';
import 'app_notice.dart';

class CustodyBanner extends StatelessWidget {
  final Map<String, dynamic>? arrangement;
  final VoidCallback? onRefresh;

  const CustodyBanner({super.key, this.arrangement, this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return AnimatedSwitcher(
      duration: disableAnimations ? Duration.zero : const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeOutCubic,
      child: _buildBannerContent(theme, context),
    );
  }

  Widget _buildBannerContent(ThemeData theme, BuildContext context) {
    if (arrangement == null) {
      return _buildSetupPrompt(theme, context, key: const ValueKey('custody_setup'));
    }

    final status = arrangement!['status'] as String? ?? '';
    if (status == 'active') {
      return _buildActiveBanner(theme, context, key: const ValueKey('custody_active'));
    }
    if (status == 'pending') {
      return _buildPendingBanner(theme, context, key: const ValueKey('custody_pending'));
    }
    return const SizedBox.shrink(key: ValueKey('custody_empty'));
  }

  Widget _buildSetupPrompt(ThemeData theme, BuildContext context, {Key? key}) {
    final isDark = theme.brightness == Brightness.dark;
    return Card(
      key: key,
      margin: const EdgeInsets.only(top: 12),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.br24,
        side: BorderSide(
          color: isDark
              ? AppTheme.surfaceElevatedDark.withValues(alpha: 0.6)
              : AppTheme.outlineLight,
        ),
      ),
      color: isDark ? AppTheme.surfaceDark : Colors.white,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                borderRadius: AppRadius.br12,
              ),
              alignment: Alignment.center,
              child: AppCustomIcon(
                AppCustomIconId.custodia,
                color: theme.colorScheme.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Configura tu custodia',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Define el régimen para dar certeza y tranquilidad a tus hijos.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: () async {
                HapticFeedback.lightImpact();
                if (DemoMode.instance.gate('custody-setup')) return;
                final result = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const CustodySetupScreen()),
                );
                if (result == true) onRefresh?.call();
              },
              style: FilledButton.styleFrom(
                minimumSize: const Size(90, 44),
                shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              child: const Text('Configurar', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveBanner(ThemeData theme, BuildContext context, {Key? key}) {
    final isDark = theme.brightness == Brightness.dark;
    final typeLabel = arrangementLabel(arrangement);
    final todayTurno = arrangement!['today_turno'] as Map<String, dynamic>?;
    final turnoName = todayTurno?['display_name'] as String?;
    final cfg = arrangement!['config'];
    final hasCycle = cfg is Map && cfg['cycle'] is List;
    final isFlexible = arrangement!['arrangement_type'] == 'flexible' || (arrangement!['arrangement_type'] == 'custom' && !hasCycle);

    return Card(
      key: key,
      margin: const EdgeInsets.only(top: 12),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.br24,
        side: BorderSide(
          color: isDark
              ? AppTheme.outlineDark
              : AppTheme.outlineLight,
        ),
      ),
      color: isDark ? AppTheme.surfaceElevatedDark : Colors.white,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.backgroundLight,
                borderRadius: AppRadius.br12,
                border: Border.all(
                  color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.outlineLight,
                ),
              ),
              alignment: Alignment.center,
              child: AppCustomIcon(
                AppCustomIconId.custodia,
                color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.surfaceElevatedDark
                          : AppTheme.tertiaryLight.withValues(alpha: 0.14),
                      borderRadius: AppRadius.br12,
                      border: Border.all(
                        color: isDark
                            ? AppTheme.outlineDark
                            : AppTheme.tertiaryLight.withValues(alpha: 0.14),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      '⇄ ${typeLabel.toUpperCase()}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isDark ? AppTheme.tertiaryDark : AppTheme.warningTextLight,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.4,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isFlexible || turnoName == null ? 'Sin turno fijo programado hoy' : 'Turno de $turnoName',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Tactile3DButton(
              onTap: () async {
                final result = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const CustodySetupScreen(isChangeRequest: true)),
                );
                if (result == true) onRefresh?.call();
              },
              borderRadius: AppRadius.r16,
              depth: 2.2,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              constraints: const BoxConstraints(minHeight: 46),
              backgroundColor: isDark ? AppTheme.surfaceElevatedDark : Colors.white,
              borderColor: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
              highlightColor: isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : Colors.white.withValues(alpha: 0.90),
              shadowColor: isDark ? AppTheme.backgroundDark : AppTheme.outlineLight,
              semanticLabel: 'Cambiar régimen de custodia',
              child: Center(
                child: Text(
                  'Cambiar',
                  style: AppTypography.sans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingBanner(ThemeData theme, BuildContext context, {Key? key}) {
    final isDark = theme.brightness == Brightness.dark;
    final proposedByMe = arrangement!['proposed_by_user_id'] == familyService.currentUserId;
    final pendingCR = arrangement!['pending_change_request'] as Map<String, dynamic>?;

    return Card(
      key: key,
      margin: const EdgeInsets.only(top: 12),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.br24,
        side: BorderSide(
          color: isDark
              ? AppTheme.surfaceElevatedDark.withValues(alpha: 0.6)
              : AppTheme.outlineLight,
        ),
      ),
      color: isDark ? AppTheme.surfaceDark : Colors.white,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondary.withValues(alpha: 0.15),
                    borderRadius: AppRadius.br12,
                  ),
                  child: Icon(PhosphorIconsRegular.hourglassHigh, color: theme.colorScheme.secondary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        proposedByMe ? 'Esperando confirmación' : 'Propuesta de custodia recibida',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        proposedByMe
                            ? 'Tu co-progenitor/a puede revisar y aceptar la propuesta.'
                            : 'Revisa y confirma el régimen acordado para tu familia.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (!proposedByMe) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => _confirmCancelDialog(context),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(90, 44),
                      shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                    ),
                    child: const Text('Rechazar'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      _confirmArrangement(context);
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(100, 44),
                      shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                    ),
                    child: const Text('Confirmar'),
                  ),
                ],
              ),
            ],
            if (pendingCR != null) ...[
              const Divider(height: 20),
              _buildChangeRequestRow(theme, context, pendingCR),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirmCancelDialog(BuildContext context) async {
    HapticFeedback.lightImpact();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Rechazar propuesta?'),
        content: const Text(
          'Recomendamos dialogar con tu co-progenitor/a para encontrar un régimen que brinde estabilidad y paz a sus hijos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Regresar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Rechazar'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _cancelArrangement(context);
    }
  }

  Widget _buildChangeRequestRow(ThemeData theme, BuildContext context, Map<String, dynamic> cr) {
    final requestedByMe = cr['requested_by_user_id'] == familyService.currentUserId;
    final newType = _typeLabel(cr['new_arrangement_type'] as String? ?? '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Solicitud de cambio: $newType',
          style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        if (!requestedByMe) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  _respondToChangeRequest(context, cr['id'] as String, 'reject');
                },
                style: OutlinedButton.styleFrom(minimumSize: const Size(80, 42)),
                child: const Text('Rechazar'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  _respondToChangeRequest(context, cr['id'] as String, 'approve');
                },
                style: FilledButton.styleFrom(minimumSize: const Size(90, 42)),
                child: const Text('Aprobar'),
              ),
            ],
          ),
        ] else
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Esperando respuesta...',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }

  // Anti doble toque: la confirmacion legal se envia una sola vez a la vez.
  static bool _confirmInFlight = false;

  Future<void> _confirmArrangement(BuildContext context) async {
    if (_confirmInFlight) return;
    _confirmInFlight = true;
    try {
      await familyService.confirmCustody();
      AppHaptics.success();
      onRefresh?.call();
    } catch (e) {
      AppHaptics.warning();
      if (context.mounted) {
        showAppToast(context, 'Error al confirmar. Intenta de nuevo.', duration: const Duration(seconds: 5));
      }
    } finally {
      _confirmInFlight = false;
    }
  }

  Future<void> _cancelArrangement(BuildContext context) async {
    try {
      await familyService.cancelCustody();
      onRefresh?.call();
    } catch (e) {
      if (context.mounted) {
        showAppToast(context, 'Error al rechazar. Intenta de nuevo.', duration: const Duration(seconds: 5));
      }
    }
  }

  Future<void> _respondToChangeRequest(BuildContext context, String requestId, String action) async {
    try {
      await familyService.respondToChangeRequest(requestId, action);
      onRefresh?.call();
    } catch (e) {
      if (context.mounted) {
        showAppToast(context, 'Error al responder. Intenta de nuevo.', duration: const Duration(seconds: 5));
      }
    }
  }

  String _typeLabel(String type) {
    switch (type) {
      case 'alternating_weeks': return 'Semanas Alternas';
      case 'fixed_days': return 'Días Fijos';
      case '5_2_2_5': return 'Régimen 5-2-2-5';
      case 'custom': return 'Personalizado';
      case 'flexible': return 'Sin Régimen Fijo';
      default: return type;
    }
  }
}
