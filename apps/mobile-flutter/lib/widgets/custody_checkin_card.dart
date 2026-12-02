import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../theme/app_theme.dart';
import 'package:flutter/material.dart';
import '../services/family_service.dart';
import '../services/haptic_feedback_service.dart';
import '../services/analytics_service.dart';
import '../services/play_services.dart';

class CustodyCheckinCard extends StatefulWidget {
  final String? currentUserId;
  final VoidCallback? onCheckinUpdated;

  const CustodyCheckinCard({
    super.key,
    this.currentUserId,
    this.onCheckinUpdated,
  });

  @override
  State<CustodyCheckinCard> createState() => _CustodyCheckinCardState();
}

class _CustodyCheckinCardState extends State<CustodyCheckinCard> {
  bool _isLoading = true;
  bool _isActionLoading = false;
  Map<String, dynamic>? _latestCheckin;

  @override
  void initState() {
    super.initState();
    _loadCheckin();
  }

  Future<void> _loadCheckin() async {
    try {
      final list = await familyService.fetchCheckins();
      if (!mounted) return;
      if (list.isNotEmpty) {
        final first = list.first;
        // Solo considerar si el checkin fue en las ultimas 24 horas
        final checkinTimeStr = first['checkin_time'] as String?;
        if (checkinTimeStr != null) {
          final dt = DateTime.tryParse(checkinTimeStr);
          if (dt != null && DateTime.now().difference(dt).inHours < 24) {
            setState(() {
              _latestCheckin = first;
              _isLoading = false;
            });
            return;
          }
        }
      }
      setState(() {
        _latestCheckin = null;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatTime(String? timeStr) {
    if (timeStr == null) return '';
    try {
      final dt = DateTime.parse(timeStr).toLocal();
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return '$h:$m';
    } catch (_) {
      return timeStr;
    }
  }

  Future<void> _registerArrival() async {
    AppHaptics.light();
    setState(() => _isActionLoading = true);

    try {
      await familyService.registerCheckin(checkinType: 'arrival');
      AppHaptics.success();
      await _loadCheckin();
      widget.onCheckinUpdated?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('¡Llegada registrada! Notificación enviada a tu co-padre.'),
          backgroundColor: AppTheme.primaryLight,
        ),
      );
    } catch (e) {
      AppHaptics.warning();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error registrando llegada: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  Future<void> _confirmReception(String checkinId) async {
    AppHaptics.light();
    setState(() => _isActionLoading = true);

    try {
      await familyService.confirmCheckin(checkinId);
      AppHaptics.success();
      analyticsService.logCustodyCheckin(onTime: true);
      playServices.recordMilestoneAndRequestReview('custody_checkin_confirmed');
      await _loadCheckin();
      widget.onCheckinUpdated?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('¡Recepción confirmada con éxito!'),
          backgroundColor: AppTheme.secondaryDark,
        ),
      );
    } catch (e) {
      AppHaptics.warning();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error confirmando recepción: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final checkin = _latestCheckin;

    // Caso 1: Hay un check-in de hoy ya confirmado
    if (checkin != null && checkin['confirmed_at'] != null) {
      final arrivalTime = _formatTime(checkin['checkin_time']);
      final confirmTime = _formatTime(checkin['confirmed_at']);
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF064E3B).withValues(alpha: 0.3) : const Color(0xFFECFDF5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.secondaryDark.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: AppTheme.secondaryDark, shape: BoxShape.circle),
              child: const Icon(PhosphorIconsRegular.check, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Entrega completada y confirmada',
                    style: AppTypography.sans(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF065F46),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Llegada: $arrivalTime hrs · Recepción: $confirmTime hrs',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? const Color(0xFFA7F3D0) : const Color(0xFF047857),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Caso 2: El otro co-padre ya llegó y está esperando mi confirmación
    if (checkin != null && checkin['user_id'] != widget.currentUserId) {
      final otherName = checkin['user_name'] ?? 'Tu co-padre';
      final arrivalTime = _formatTime(checkin['checkin_time']);

      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.secondaryDark, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: AppTheme.secondaryDark.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(PhosphorIconsRegular.mapPin, color: AppTheme.secondaryDark, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$otherName llegó al punto de entrega ($arrivalTime hrs)',
                    style: AppTypography.sans(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isActionLoading ? null : () => _confirmReception(checkin['id']),
                icon: const Icon(PhosphorIconsRegular.checkCircle, size: 18),
                label: _isActionLoading
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Confirmar Recepción de los Niños', style: TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.secondaryDark,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Caso 3: Yo ya marqué llegada y estoy esperando confirmación del otro
    if (checkin != null && checkin['user_id'] == widget.currentUserId) {
      final arrivalTime = _formatTime(checkin['checkin_time']);
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceDark : AppTheme.backgroundLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryDark.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(PhosphorIconsRegular.timer, color: AppTheme.primaryDark, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Marcaste llegada a las $arrivalTime hrs',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Esperando que tu co-padre confirme la recepción',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Caso 4: No hay check-in hoy -> Botón para marcar llegada
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppTheme.outlineDark : Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.primaryDark.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(PhosphorIconsRegular.mapPin, color: AppTheme.primaryDark, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Entrega y Recepción',
                  style: AppTypography.sans(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Registra la hora oficial de llegada al punto de entrega',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: _isActionLoading ? null : _registerArrival,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryLight,
              foregroundColor: Colors.white,
              minimumSize: const Size(76, 44),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _isActionLoading
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text('Llegué', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
