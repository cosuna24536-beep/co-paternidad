import 'package:flutter/material.dart';
import '../screens/custody_setup_screen.dart';
import '../services/family_service.dart';

class CustodyBanner extends StatelessWidget {
  final Map<String, dynamic>? arrangement;
  final VoidCallback? onRefresh;

  const CustodyBanner({super.key, this.arrangement, this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (arrangement == null) {
      return _buildSetupPrompt(theme, context);
    }

    final status = arrangement!['status'] as String? ?? '';
    if (status == 'active') {
      return _buildActiveBanner(theme, context);
    }
    if (status == 'pending') {
      return _buildPendingBanner(theme, context);
    }
    return const SizedBox.shrink();
  }

  Widget _buildSetupPrompt(ThemeData theme, BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.balance, color: theme.colorScheme.primary, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Configura tu custodia',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Define el régimen de custodia con tu co-progenitor/a.',
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: () async {
                final result = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const CustodySetupScreen()),
                );
                if (result == true) onRefresh?.call();
              },
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
              child: const Text('Configurar', style: TextStyle(fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveBanner(ThemeData theme, BuildContext context) {
    final typeLabel = _typeLabel(arrangement!['arrangement_type'] as String? ?? '');
    final todayTurno = arrangement!['today_turno'] as Map<String, dynamic>?;
    final turnoName = todayTurno?['display_name'] as String?;
    final isFlexible = arrangement!['arrangement_type'] == 'flexible' || arrangement!['arrangement_type'] == 'custom';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(Icons.supervisor_account, color: theme.colorScheme.onPrimaryContainer, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    typeLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer.withValues(alpha: 0.7),
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    isFlexible || turnoName == null ? 'Sin turno fijo hoy' : 'Turno de $turnoName',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () async {
                final result = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const CustodySetupScreen(isChangeRequest: true)),
                );
                if (result == true) onRefresh?.call();
              },
              style: TextButton.styleFrom(foregroundColor: theme.colorScheme.onPrimaryContainer),
              child: const Text('Cambiar', style: TextStyle(fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingBanner(ThemeData theme, BuildContext context) {
    final proposedByMe = arrangement!['proposed_by_user_id'] == familyService.currentUserId;
    final pendingCR = arrangement!['pending_change_request'] as Map<String, dynamic>?;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.hourglass_top, color: theme.colorScheme.onSecondaryContainer, size: 20),
                const SizedBox(width: 8),
                Text(
                  proposedByMe ? 'Esperando confirmación' : 'Acuerdo pendiente de confirmar',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              ],
            ),
            if (!proposedByMe) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => _cancelArrangement(context),
                    child: const Text('Rechazar'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => _confirmArrangement(context),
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
                onPressed: () => _respondToChangeRequest(context, cr['id'] as String, 'reject'),
                child: const Text('Rechazar'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () => _respondToChangeRequest(context, cr['id'] as String, 'approve'),
                child: const Text('Aprobar'),
              ),
            ],
          ),
        ] else
          Text('Esperando respuesta...', style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          )),
      ],
    );
  }

  Future<void> _confirmArrangement(BuildContext context) async {
    try {
      await familyService.confirmCustody();
      onRefresh?.call();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al confirmar. Intenta de nuevo.')),
        );
      }
    }
  }

  Future<void> _cancelArrangement(BuildContext context) async {
    try {
      await familyService.cancelCustody();
      onRefresh?.call();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al rechazar. Intenta de nuevo.')),
        );
      }
    }
  }

  Future<void> _respondToChangeRequest(BuildContext context, String requestId, String action) async {
    try {
      await familyService.respondToChangeRequest(requestId, action);
      onRefresh?.call();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al responder. Intenta de nuevo.')),
        );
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
