import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../widgets/app_illustration.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/shimmer_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../services/biometric_auth_service.dart';

class TrustedDevicesScreen extends StatefulWidget {
  const TrustedDevicesScreen({super.key});

  @override
  State<TrustedDevicesScreen> createState() => _TrustedDevicesScreenState();
}

class _TrustedDevicesScreenState extends State<TrustedDevicesScreen> {
  bool _isLoading = true;
  String? _currentDeviceId;
  List<Map<String, dynamic>> _devices = [];

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  Future<void> _loadDevices() async {
    setState(() => _isLoading = true);
    try {
      final currentId = await biometricAuthService.getOrCreateDeviceId();
      final list = await authService.getTrustedDevices();
      if (mounted) {
        setState(() {
          _currentDeviceId = currentId;
          _devices = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar dispositivos: $e')),
        );
      }
    }
  }

  Future<void> _revokeDevice(Map<String, dynamic> device) async {
    final name = device['deviceName'] ?? 'Dispositivo';
    final deviceId = device['deviceId']?.toString();
    if (deviceId == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar dispositivo de confianza?'),
        content: Text(
          'Si eliminas "$name", para volver a acceder desde él se requerirá una confirmación de seguridad.\n\n¿Deseas continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    HapticFeedback.mediumImpact();
    try {
      await authService.revokeDevice(deviceId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dispositivo eliminado de la lista de confianza')),
        );
        _loadDevices();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al eliminar: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dispositivos de Confianza'),
      ),
      body: _isLoading
          ? const ShimmerList()
          : RefreshIndicator(
              onRefresh: _loadDevices,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  16 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.surfaceDark : AppTheme.primaryLight.withValues(alpha: 0.12),
                      borderRadius: AppRadius.br16,
                      border: Border.all(
                        color: isDark ? AppTheme.outlineDark : AppTheme.primaryLight.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          PhosphorIconsRegular.shield,
                          color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Estos son los dispositivos autorizados para acceder a tu cuenta sin requerir confirmación externa.',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.primaryLight,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_devices.isEmpty)
                    EmptyStateCard(
                      icon: PhosphorIconsRegular.shield,
                      illustration: AppIllustrations.devices,
                      title: 'Sin dispositivos registrados',
                      description:
                          'Cuando inicies sesión desde un nuevo teléfono o computadora, aparecerá aquí para que lo autorices.',
                    )
                  else
                    ..._devices.map((d) {
                      final deviceId = d['deviceId']?.toString();
                      final isCurrent = deviceId != null && deviceId == _currentDeviceId;
                      final name = d['deviceName'] ?? 'Dispositivo desconocido';
                      final platform = d['platform'] ?? 'Móvil';
                      final lastUsed = d['lastUsedAt']?.toString() ?? d['createdAt']?.toString();

                      String formattedDate = '';
                      if (lastUsed != null) {
                        try {
                          final parsed = DateTime.parse(lastUsed).toLocal();
                          formattedDate = 'Último acceso: ${parsed.day}/${parsed.month}/${parsed.year}';
                        } catch (_) {
                          formattedDate = 'Último acceso reciente';
                        }
                      }

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.br16,
                          side: BorderSide(
                            color: isCurrent
                                ? AppTheme.primaryLight.withValues(alpha: 0.4)
                                : (isDark ? AppTheme.surfaceDark : AppTheme.outlineLight),
                            width: isCurrent ? 1.5 : 1,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: isCurrent
                                      ? AppTheme.primaryLight.withValues(alpha: 0.12)
                                      : (isDark ? AppTheme.backgroundDark : AppTheme.backgroundLight),
                                  borderRadius: AppRadius.br12,
                                ),
                                child: Icon(
                                  platform.toString().toLowerCase().contains('ios') ||
                                          platform.toString().toLowerCase().contains('android')
                                      ? PhosphorIconsRegular.deviceMobile
                                      : PhosphorIconsRegular.laptop,
                                  color: isCurrent
                                      ? AppTheme.primaryLight
                                      : (isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight),
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            name,
                                            style: GoogleFonts.inter(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (isCurrent) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppTheme.secondaryLight.withValues(alpha: 0.15),
                                              borderRadius: AppRadius.br12,
                                            ),
                                            child: Text(
                                              'Este equipo',
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: AppTheme.secondaryLight,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      formattedDate.isNotEmpty ? formattedDate : platform,
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!isCurrent)
                                IconButton(
                                  icon: const Icon(PhosphorIconsRegular.trash, color: AppTheme.errorColor),
                                  tooltip: 'Eliminar dispositivo',
                                  onPressed: () => _revokeDevice(d),
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}

