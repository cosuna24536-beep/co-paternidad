import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';

class DeviceApprovalDialog extends StatefulWidget {
  final String challengeId;
  final String challengeCode;
  final String deviceName;
  final String? platform;

  const DeviceApprovalDialog({
    super.key,
    required this.challengeId,
    required this.challengeCode,
    required this.deviceName,
    this.platform,
  });

  static Future<void> show(
    BuildContext context, {
    required String challengeId,
    required String challengeCode,
    required String deviceName,
    String? platform,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => DeviceApprovalDialog(
        challengeId: challengeId,
        challengeCode: challengeCode,
        deviceName: deviceName,
        platform: platform,
      ),
    );
  }

  @override
  State<DeviceApprovalDialog> createState() => _DeviceApprovalDialogState();
}

class _DeviceApprovalDialogState extends State<DeviceApprovalDialog> {
  bool _isSubmitting = false;

  Future<void> _respond(bool approve) async {
    setState(() => _isSubmitting = true);
    HapticFeedback.mediumImpact();

    try {
      await authService.respondToDeviceChallenge(
        widget.challengeId,
        approve,
      );

      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? 'Dispositivo autorizado con éxito'
                : 'Acceso rechazado y bloqueado',
          ),
          backgroundColor: approve ? AppTheme.secondaryLight : const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al procesar solicitud: $e'),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return PopScope(
      canPop: !_isSubmitting,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: isDark ? AppTheme.surfaceDark : Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  PhosphorIconsRegular.shield,
                  size: 32,
                  color: AppTheme.primaryLight,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '¿Eres tú iniciando sesión?',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : AppTheme.onSurfaceLight,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Se detectó un acceso desde:\n"${widget.deviceName}"${widget.platform != null ? ' (${widget.platform})' : ''}.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  height: 1.4,
                  color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.backgroundDark : AppTheme.backgroundLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.primaryLight.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      'Comprueba que el número coincida:',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.challengeCode,
                      style: GoogleFonts.inter(
                        fontSize: 44,
                        letterSpacing: 4,
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (_isSubmitting)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: CircularProgressIndicator(),
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: () => _respond(true),
                        icon: const Icon(PhosphorIconsRegular.checkCircle, size: 20),
                        label: Text(
                          'Sí, autorizar acceso',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.secondaryLight,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 46,
                      child: OutlinedButton.icon(
                        onPressed: () => _respond(false),
                        icon: const Icon(PhosphorIconsRegular.x, size: 20),
                        label: Text(
                          'No soy yo, bloquear',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFDC2626),
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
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
