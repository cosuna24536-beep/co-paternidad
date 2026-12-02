import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import '../services/family_service.dart';
import '../services/haptic_feedback_service.dart';
import '../services/analytics_service.dart';
import '../services/play_services.dart';
import '../theme/app_theme.dart';
import '../models/custody_calendar.dart';
import 'app_custom_icon.dart';

class CustodySwapCard extends StatefulWidget {
  final Map<String, dynamic> swap;
  final String? currentUserId;
  final VoidCallback onActionCompleted;

  const CustodySwapCard({
    super.key,
    required this.swap,
    this.currentUserId,
    required this.onActionCompleted,
  });

  @override
  State<CustodySwapCard> createState() => _CustodySwapCardState();
}

class _CustodySwapCardState extends State<CustodySwapCard> {
  bool _isLoading = false;

  bool get _isRequester => widget.swap['requester_id'] == widget.currentUserId;
  String get _status => widget.swap['status'] ?? 'pending';

  String _deadlineLabel(DateTime d) {
    const months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    final txt = 'Responder antes del ${d.day} ${months[d.month - 1]}, $hh:$mm';
    return d.isBefore(DateTime.now()) ? 'Venció el ${d.day} ${months[d.month - 1]}' : txt;
  }

  String _formatDateShort(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '—';
    try {
      final parts = dateStr.split('-');
      if (parts.length == 3) {
        const months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
        final day = int.parse(parts[2]);
        final month = int.parse(parts[1]);
        return '$day ${months[month - 1]}';
      }
    } catch (_) {}
    return dateStr;
  }

  Future<void> _respond(String action, {String? counterDate, String? counterReason}) async {
    AppHaptics.light();
    setState(() => _isLoading = true);

    try {
      await familyService.respondToCustodySwap(
        swapId: widget.swap['id'],
        action: action,
        counterDate: counterDate,
        counterReason: counterReason,
      );

      if (!mounted) return;
      AppHaptics.success();
      if (action == 'accept') {
        analyticsService.logCustodySwapAccepted();
        playServices.recordMilestoneAndRequestReview('custody_swap_accepted');
      }
      widget.onActionCompleted();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            action == 'accept'
                ? '¡Intercambio aceptado! El calendario ha sido actualizado.'
                : action == 'reject'
                    ? 'Solicitud de intercambio rechazada.'
                    : 'Contrapropuesta enviada.',
          ),
          backgroundColor: action == 'accept' ? AppTheme.secondaryDark : AppTheme.primaryLight,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      AppHaptics.warning();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString().replaceAll("Exception: ", "")}'),
          backgroundColor: Colors.red.shade800,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showCounterProposeDialog() async {
    final now = DateTime.now();
    DateTime pickedDate = now.add(const Duration(days: 7));
    final noteController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: AppRadius.br24),
          title: Text('Proponer otra fecha', style: AppTypography.sans(fontWeight: FontWeight.bold, fontSize: 16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Elige la fecha que mejor te acomode:', style: TextStyle(fontSize: 14)),
              const SizedBox(height: 8),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: pickedDate,
                    firstDate: now,
                    lastDate: now.add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    setDialogState(() => pickedDate = picked);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: AppRadius.br12,
                  ),
                  child: Row(
                    children: [
                      Icon(PhosphorIconsRegular.calendarBlank, size: 16, color: AppTheme.primaryDark),
                      const SizedBox(width: 8),
                      Text(
                        '${pickedDate.day}/${pickedDate.month}/${pickedDate.year}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Nota o motivo (opcional)',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.all(8),
                ),
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryLight,
                foregroundColor: Colors.white,
              ),
              child: const Text('Enviar propuesta'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      final dateApi = '${pickedDate.year.toString().padLeft(4, '0')}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}';
      await _respond('counter_propose', counterDate: dateApi, counterReason: noteController.text.trim());
    }
  }

  Future<void> _cancelSwap() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar solicitud'),
        content: const Text('¿Estás seguro de que deseas cancelar esta solicitud de intercambio?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('No')),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      try {
        await familyService.cancelCustodySwap(widget.swap['id']);
        if (!mounted) return;
        widget.onActionCompleted();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Solicitud cancelada')));
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final originalDate = widget.swap['original_date'] as String?;
    final proposedDate = widget.swap['proposed_date'] as String?;
    final reason = widget.swap['reason'] as String?;
    final counterDate = widget.swap['counter_date'] as String?;
    final counterReason = widget.swap['counter_reason'] as String?;
    final requesterName = widget.swap['requester_name'] ?? 'Co-padre';

    Color statusColor;
    String statusLabel;

    switch (_status) {
      case 'accepted':
        statusColor = AppTheme.secondaryDark;
        statusLabel = 'Aceptada';
        break;
      case 'rejected':
        statusColor = const Color(0xFFEF4444);
        statusLabel = 'Rechazada';
        break;
      case 'counter_proposed':
        statusColor = isDark ? AppTheme.tertiaryDark : AppTheme.tertiaryLight;
        statusLabel = 'Contrapropuesta';
        break;
      case 'expired':
        statusColor = Colors.grey;
        statusLabel = 'Expirada';
        break;
      case 'cancelled':
        statusColor = Colors.grey;
        statusLabel = 'Cancelada';
        break;
      default:
        statusColor = AppTheme.primaryDark;
        statusLabel = 'Pendiente';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : Colors.white,
        borderRadius: AppRadius.br16,
        border: Border.all(
          color: _status == 'pending'
              ? AppTheme.primaryDark.withValues(alpha: 0.4)
              : (isDark ? AppTheme.outlineDark : Colors.grey.shade200),
          width: _status == 'pending' ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Encabezado
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: AppRadius.br12,
                ),
                child: Row(
                  children: [
                    AppCustomIcon(AppCustomIconId.intercambio, size: 14, color: statusColor),
                    const SizedBox(width: 4),
                    Text(
                      statusLabel,
                      style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                _isRequester ? 'Tú solicitaste' : '$requesterName solicitó',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Bloque visual de fechas de intercambio
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.backgroundDark : AppTheme.backgroundLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('DÍA ORIGINAL', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blue)),
                      const SizedBox(height: 4),
                      Text(
                        _formatDateShort(originalDate),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(PhosphorIconsRegular.arrowRight, color: Colors.grey, size: 18),
              ),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.backgroundDark : AppTheme.backgroundLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.secondaryDark.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CAMBIO PROPUESTO', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.secondaryDark)),
                      const SizedBox(height: 4),
                      Text(
                        proposedDate != null ? _formatDateShort(proposedDate) : 'Día libre',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          if (reason != null && reason.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Nota: "$reason"',
              style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
              ),
            ),
          ],

          if (counterDate != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: isDark ? 0.16 : 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.repeat,
                    size: 16,
                    color: isDark ? AppTheme.tertiaryDark : AppTheme.tertiaryLight,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Contrapropuesta: ${_formatDateShort(counterDate)} ${counterReason != null ? "($counterReason)" : ""}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppTheme.tertiaryDark : const Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Acciones si está pendiente
          if (_status == 'pending' || _status == 'counter_proposed') ...[
            const SizedBox(height: 12),
            if (swapDeadline(widget.swap) != null)
              Row(
                children: [
                  Icon(PhosphorIconsRegular.clock, size: 16, color: isDark ? AppTheme.tertiaryDark : AppTheme.tertiaryLight),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _deadlineLabel(swapDeadline(widget.swap)!),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppTheme.tertiaryDark : AppTheme.tertiaryLight,
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 8),
            if (!_isRequester)
              _isLoading
                  ? const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(strokeWidth: 2)))
                  : Column(children: [Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _respond('reject'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
                              side: BorderSide(color: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626)),
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                            ),
                            child: const Text('Rechazar', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _respond('accept'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.secondaryLight,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                            ),
                            child: const Text('Aprobar', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _showCounterProposeDialog,
                        icon: const Icon(PhosphorIconsRegular.calendarPlus, size: 18),
                        label: const Text('Proponer un cambio', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
                          side: BorderSide(color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight),
                          minimumSize: const Size(0, 44),
                          shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                        ),
                      ),
                    ),
                  ])
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Esperando respuesta de tu co-padre',
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                    ),
                  ),
                  TextButton(
                    onPressed: _isLoading ? null : _cancelSwap,
                    style: TextButton.styleFrom(
                      foregroundColor: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                      minimumSize: const Size(48, 44),
                    ),
                    child: const Text('Cancelar', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}
