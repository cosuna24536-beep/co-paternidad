import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'app_notice.dart';
import '../theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/family_service.dart';
import '../services/haptic_feedback_service.dart';
import '../services/analytics_service.dart';

class RequestSwapDialog extends StatefulWidget {
  final DateTime? initialDate;

  const RequestSwapDialog({super.key, this.initialDate});

  @override
  State<RequestSwapDialog> createState() => _RequestSwapDialogState();
}

class _RequestSwapDialogState extends State<RequestSwapDialog> {
  late DateTime _originalDate;
  DateTime? _proposedDate;
  final _reasonController = TextEditingController();
  bool _isLoading = false;
  bool _isAiPolishing = false;
  List<String> _aiTips = [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    // Por defecto mañana o la fecha inicial provista
    _originalDate = widget.initialDate ?? now.add(const Duration(days: 1));
    if (_originalDate.isBefore(now)) {
      _originalDate = now.add(const Duration(days: 1));
    }
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) {
    const months = [
      'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
      'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'
    ];
    const days = ['dom', 'lun', 'mar', 'mié', 'jue', 'vie', 'sáb'];
    return '${days[d.weekday % 7]}, ${d.day} de ${months[d.month - 1]} ${d.year}';
  }

  String _formatDateApi(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Future<void> _pickDate({required bool isOriginal}) async {
    final now = DateTime.now();
    final initial = isOriginal ? _originalDate : (_proposedDate ?? _originalDate.add(const Duration(days: 7)));

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      helpText: isOriginal ? 'Selecciona el día que necesitas cambiar' : 'Selecciona el día que propones a cambio',
      confirmText: 'Seleccionar',
      cancelText: 'Cancelar',
    );

    if (picked != null) {
      AppHaptics.selection();
      setState(() {
        if (isOriginal) {
          _originalDate = picked;
        } else {
          _proposedDate = picked;
        }
      });
    }
  }

  Future<void> _polishWithBiff() async {
    final currentText = _reasonController.text.trim();
    final draft = currentText.isNotEmpty ? currentText : 'Compromiso laboral imprevisto';

    AppHaptics.selection();
    setState(() => _isAiPolishing = true);

    try {
      final res = await familyService.refineSwapWithBiff(
        message: draft,
        originalDate: _formatDateApi(_originalDate),
        proposedDate: _proposedDate != null ? _formatDateApi(_proposedDate!) : null,
      );

      if (!mounted) return;
      if (res['refined_message'] != null) {
        AppHaptics.success();
        analyticsService.logBiffAiPolished();
        setState(() {
          _reasonController.text = res['refined_message'] as String;
          _aiTips = List<String>.from(res['tips'] ?? []);
        });
      }
    } catch (_) {
      AppHaptics.warning();
    } finally {
      if (mounted) setState(() => _isAiPolishing = false);
    }
  }

  Future<void> _submit() async {
    AppHaptics.light();
    setState(() => _isLoading = true);

    try {
      await familyService.requestCustodySwap(
        originalDate: _formatDateApi(_originalDate),
        proposedDate: _proposedDate != null ? _formatDateApi(_proposedDate!) : null,
        reason: _reasonController.text.trim(),
      );

      if (!mounted) return;
      AppHaptics.success();
      analyticsService.logCustodySwapRequested();
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Solicitud de cambio enviada al otro progenitor'),
          backgroundColor: AppTheme.primaryLight,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      AppHaptics.warning();
      showAppToast(context, 'No pudimos enviar la solicitud. Inténtalo de nuevo.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppTheme.surfaceDark : Colors.grey.shade50;
    final borderColor = isDark ? AppTheme.outlineDark : Colors.grey.shade200;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: isDark ? AppTheme.backgroundDark : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(PhosphorIconsRegular.arrowsLeftRight, color: AppTheme.primaryDark, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cambio de Custodia',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
                          ),
                        ),
                        Text(
                          'Solicitud formal de intercambio de turno',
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
              const SizedBox(height: 16),

              // 1. Fecha original
              Text(
                'DÍA QUE NECESITAS CAMBIAR',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () => _pickDate(isOriginal: true),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Icon(PhosphorIconsRegular.calendar, size: 18, color: AppTheme.primaryDark),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _formatDate(_originalDate),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ),
                      const Icon(PhosphorIconsRegular.caretRight, size: 20, color: Colors.grey),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 2. Fecha propuesta (opcional o requerida)
              Text(
                'DÍA QUE PROPONES A CAMBIO (OPCIONAL)',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () => _pickDate(isOriginal: false),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Icon(PhosphorIconsRegular.arrowsLeftRight, size: 18, color: AppTheme.secondaryDark),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _proposedDate != null ? _formatDate(_proposedDate!) : 'Sin fecha específica (día libre)',
                          style: TextStyle(
                            fontWeight: _proposedDate != null ? FontWeight.bold : FontWeight.normal,
                            fontSize: 14,
                            color: _proposedDate != null ? null : Colors.grey.shade500,
                          ),
                        ),
                      ),
                      if (_proposedDate != null)
                        IconButton(
                          icon: const Icon(PhosphorIconsRegular.x, size: 16, color: Colors.grey),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => setState(() => _proposedDate = null),
                        )
                      else
                        const Icon(PhosphorIconsRegular.caretRight, size: 20, color: Colors.grey),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 3. Motivo o mensaje
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'MOTIVO O MENSAJE',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: _isAiPolishing ? null : _polishWithBiff,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _isAiPolishing
                              ? const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(strokeWidth: 1.5, color: AppTheme.aiAccent),
                                )
                              : const Icon(PhosphorIconsRegular.sparkle, size: 13, color: AppTheme.aiAccent),
                          const SizedBox(width: 4),
                          Text(
                            _isAiPolishing ? 'Mejorando...' : 'Pulir con IA',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.aiAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _reasonController,
                maxLines: 2,
                maxLength: 250,
                decoration: InputDecoration(
                  hintText: 'Ej. Tengo viaje de trabajo, ¿podemos cambiarlo por el siguiente fin de semana?',
                  hintStyle: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                  filled: true,
                  fillColor: cardBg,
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                ),
                style: const TextStyle(fontSize: 14),
              ),
              if (_aiTips.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.aiAccentSoftBgLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.aiAccentSoftBorderLight),
                  ),
                  child: Row(
                    children: [
                      const Icon(PhosphorIconsRegular.checkCircle, size: 14, color: AppTheme.aiAccent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tono BIFF: ${_aiTips.join(" · ")}',
                          style: const TextStyle(fontSize: 12, color: AppTheme.aiAccentTextLight, fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),

              // Expiración informativa
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(
                      PhosphorIconsRegular.info,
                      size: 16,
                      color: isDark ? Colors.amber : AppTheme.warningTextLight,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'La solicitud expira 24 horas antes del día solicitado si no hay respuesta.',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? Colors.amber
                              : AppTheme.warningTextLight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Botones de acción
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Cancelar', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryLight,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _isLoading
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Enviar Solicitud', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
