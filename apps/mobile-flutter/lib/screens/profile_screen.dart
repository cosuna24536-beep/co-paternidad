import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/biometric_auth_service.dart';
import '../services/family_service.dart';
import '../services/notification_service.dart';
import '../services/theme_service.dart';
import '../theme/app_palettes.dart';
import '../theme/app_theme.dart';
import '../widgets/change_password_dialog.dart';
import '../widgets/logout_confirmation_dialog.dart';
import '../widgets/pin_auth_dialog.dart';
import 'login_screen.dart';
import 'trusted_devices_screen.dart';
import '../widgets/app_motion.dart';

/// Ajustes estrictamente personales: foto, tema, seguridad de acceso y
/// cuenta. Los ajustes de familia (invitación, hijos, 50/50, reportes)
/// viven en [SettingsScreen], accesible desde el menú de 3 puntos.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _canBiometrics = false;
  bool _biometricEnabled = false;
  bool _hasPin = false;
  bool _custodyReminderEnabled = true;

  static final _privacyPolicyUri = Uri.parse(
    'https://coparentingmx-legal.web.app/legal/privacy.html',
  );
  static final _termsUri = Uri.parse(
    'https://coparentingmx-legal.web.app/legal/terms.html',
  );
  static final _supportUri = Uri.parse(
    'https://coparentingmx-legal.web.app/legal/support.html',
  );

  @override
  void initState() {
    super.initState();
    _loadSecurityState();
  }

  Future<void> _loadSecurityState() async {
    try {
      final canBio = await biometricAuthService.canCheckBiometrics();
      final bioOn = await biometricAuthService.isBiometricEnabled();
      final pinOn = await biometricAuthService.hasConfiguredPin();
      final custodyRemOn = await notificationService.isCustodyReminderEnabled();
      if (mounted) {
        setState(() {
          _canBiometrics = canBio;
          _biometricEnabled = bioOn;
          _hasPin = pinOn;
          _custodyReminderEnabled = custodyRemOn;
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleBiometrics(bool value) async {
    if (value) {
      final authenticated = await biometricAuthService.authenticateBiometric();
      if (!authenticated) {
        if (mounted) setState(() => _biometricEnabled = false);
        return;
      }
    }
    await biometricAuthService.setBiometricEnabled(value);
    if (mounted) {
      setState(() => _biometricEnabled = value);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value
                ? 'Acceso biométrico habilitado'
                : 'Acceso biométrico deshabilitado',
          ),
        ),
      );
    }
  }

  Future<void> _toggleCustodyReminder(bool value) async {
    await notificationService.setCustodyReminderEnabled(value);
    if (mounted) {
      setState(() => _custodyReminderEnabled = value);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value
                ? 'Recordatorio de custodia activo (Domingos 6:00 PM)'
                : 'Recordatorio de custodia desactivado',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _setupOrChangePin() async {
    final messenger = ScaffoldMessenger.of(context);
    final success = await showDialog<bool>(
      context: context,
      builder: (_) => const PinAuthDialog(isCreatingNewPin: true),
    );
    if (success == true && mounted) {
      final hasPinNow = await biometricAuthService.hasConfiguredPin();
      setState(() => _hasPin = hasPinNow);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('PIN de 4 dígitos guardado correctamente'),
        ),
      );
    }
  }

  Future<void> _removePin() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar PIN de seguridad?'),
        content: const Text(
          'Al eliminar el PIN, deberás ingresar siempre con tu contraseña o huella.',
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
            child: const Text('Eliminar PIN'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    HapticFeedback.mediumImpact();
    await biometricAuthService.clearPin();
    setState(() => _hasPin = false);
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('PIN eliminado')));
    }
  }

  Future<void> _openPrivacyPolicy() async {
    try {
      await launchUrl(_privacyPolicyUri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _openExternalPage(Uri uri) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _deleteAccount() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Eliminar cuenta'),
        content: const Text(
          'Esta acción inicia una solicitud de eliminación permanente. El equipo revisará los datos familiares compartidos y te contactará para completar el proceso. Esto no cancela tu suscripción de Google Play.\n\n¿Deseas enviar la solicitud?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Eliminar cuenta'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    HapticFeedback.mediumImpact();
    try {
      await ApiClient.request(
        '/privacy/account-deletion',
        method: 'POST',
        body: {'activeFamilyId': familyService.familyId},
      );
      await authService.signOut();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Solicitud recibida. La eliminación requiere revisión y no cancela tu suscripción. Para seguimiento, contacta a contacto@caalisolutions.com.',
            ),
          ),
        );
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al enviar solicitud. Intenta de nuevo.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final user = authService.currentUser;
    final initial = user?.displayName.isNotEmpty == true
        ? user!.displayName[0].toUpperCase()
        : 'U';
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Perfil'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          bottomInset > 0 ? bottomInset + 48 : 48,
        ),
        children: staggerAll([
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
              borderRadius: AppRadius.br24,
              border: Border.all(
                color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.primaryLight,
                  ),
                  child: ClipOval(
                    child: (user?.photoUrl != null && user!.photoUrl!.isNotEmpty)
                        ? Image.network(
                            user.photoUrl!,
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Center(
                              child: Text(
                                initial,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                ),
                              ),
                            ),
                          )
                        : Center(
                            child: Text(
                              initial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.displayName ?? 'Usuario',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppTheme.onSurfaceVariantDark
                              : AppTheme.onSurfaceVariantLight,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Seguridad y Acceso',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.br16,
            ),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight.withValues(alpha: 0.12),
                      borderRadius: AppRadius.br12,
                    ),
                    child: Icon(
                      Icons.fingerprint_rounded,
                      color: AppTheme.primaryLight,
                    ),
                  ),
                  title: const Text(
                    'Acceso biométrico',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _canBiometrics
                        ? 'Iniciar sesión rápido con huella o reconocimiento facial'
                        : 'No disponible en el hardware de este equipo',
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: _canBiometrics && _biometricEnabled,
                  onChanged: _canBiometrics
                      ? (val) => _toggleBiometrics(val)
                      : null,
                ),
                const Divider(height: 1, indent: 64),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0D9488).withValues(alpha: 0.12),
                      borderRadius: AppRadius.br12,
                    ),
                    child: const Icon(
                      Icons.pin_outlined,
                      color: Color(0xFF0D9488),
                    ),
                  ),
                  title: const Text(
                    'PIN de 4 dígitos',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _hasPin
                        ? 'PIN configurado y activo como acceso rápido'
                        : 'Configura un PIN alternativo si no usas biometría',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: _setupOrChangePin,
                        child: Text(_hasPin ? 'Cambiar' : 'Configurar'),
                      ),
                      if (_hasPin)
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppTheme.errorColor,
                            size: 20,
                          ),
                          tooltip: 'Eliminar PIN',
                          onPressed: _removePin,
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1, indent: 64),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight.withValues(alpha: 0.12),
                      borderRadius: AppRadius.br12,
                    ),
                    child: Icon(
                      Icons.password_rounded,
                      color: AppTheme.primaryLight,
                    ),
                  ),
                  title: const Text(
                    'Cambiar contraseña',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Actualiza tu clave de acceso en este dispositivo',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final updated = await ChangePasswordDialog.show(context);
                    if (updated == true && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Contraseña actualizada correctamente'),
                          backgroundColor: AppTheme.secondaryLight,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                ),
                const Divider(height: 1, indent: 64),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8B5CF6).withValues(alpha: 0.12),
                      borderRadius: AppRadius.br12,
                    ),
                    child: const Icon(
                      Icons.devices_rounded,
                      color: Color(0xFF8B5CF6),
                    ),
                  ),
                  title: const Text(
                    'Dispositivos de confianza',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Administra qué teléfonos o equipos pueden entrar a tu cuenta',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const TrustedDevicesScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1, indent: 64),
                SwitchListTile(
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEA580C).withValues(alpha: 0.12),
                      borderRadius: AppRadius.br12,
                    ),
                    child: const Icon(
                      Icons.calendar_today_rounded,
                      color: Color(0xFFEA580C),
                    ),
                  ),
                  title: const Text(
                    'Recordatorio de cambio de custodia',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Aviso semanal (domingos 6:00 PM) para coordinar el turno de la semana',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: _custodyReminderEnabled,
                  onChanged: (val) => _toggleCustodyReminder(val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Apariencia',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        themeService.isDarkMode
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        color: themeService.isDarkMode
                            ? Colors.amber
                            : AppTheme.primaryLight,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Tema de la aplicación',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.wb_sunny_outlined, size: 16),
                          label: Text('Claro', style: TextStyle(fontSize: 12)),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.nightlight_round, size: 16),
                          label: Text('Oscuro', style: TextStyle(fontSize: 12)),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto, size: 16),
                          label: Text('Sistema', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                      selected: {themeService.themeMode},
                      onSelectionChanged: (newSelection) {
                        HapticFeedback.lightImpact();
                        themeService.setThemeMode(newSelection.first);
                        setState(() {});
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Paleta de colores',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  for (final p in AppPalettes.all)
                    _PaletteTile(
                      palette: p,
                      selected: themeService.palette.id == p.id,
                      dark: themeService.isDark(context),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        themeService.setPalette(p);
                        setState(() {});
                      },
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Cuenta',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Aviso de privacidad'),
              subtitle: const Text(
                'Datos, proveedores, IA, conservación y derechos',
              ),
              trailing: const Icon(Icons.open_in_new),
              onTap: _openPrivacyPolicy,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('Términos de uso'),
              trailing: const Icon(Icons.open_in_new),
              onTap: () => _openExternalPage(_termsUri),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.support_agent_outlined),
              title: const Text('Soporte'),
              subtitle: const Text('Ayuda con la cuenta y las suscripciones'),
              trailing: const Icon(Icons.open_in_new),
              onTap: () => _openExternalPage(_supportUri),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(Icons.logout, color: AppTheme.primaryLight),
              title: const Text('Cerrar sesión'),
              subtitle: const Text('Salir de tu cuenta en este dispositivo'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showLogoutConfirmationDialog(context),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.delete_forever, color: AppTheme.errorColor),
              title: const Text(
                'Eliminar cuenta',
                style: TextStyle(color: AppTheme.errorColor),
              ),
              subtitle: const Text(
                'Solicita la eliminación de tu cuenta y de tus datos',
              ),
              trailing: const Icon(Icons.chevron_right, color: AppTheme.errorColor),
              onTap: _deleteAccount,
            ),
          ),
        ]),
      ),
    );
  }
}


class _PaletteTile extends StatelessWidget {
  final AppPalette palette;
  final bool selected;
  final bool dark;
  final VoidCallback onTap;

  const _PaletteTile({
    required this.palette,
    required this.selected,
    required this.dark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = palette.of(dark ? Brightness.dark : Brightness.light);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Tema ${palette.name}',
      child: InkWell(
        key: Key('palette_${palette.id}'),
        borderRadius: AppRadius.br16,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: AppRadius.br16,
            border: Border.all(
              color: selected ? scheme.primary : scheme.outline,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              _Swatch(c.background, c.outline),
              _Swatch(c.accent, c.outline),
              _Swatch(c.secondary, c.outline),
              _Swatch(c.tertiary, c.outline),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      palette.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    Text(
                      palette.description,
                      style: TextStyle(
                          fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (selected) Icon(Icons.check_circle, color: scheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  final Color color;
  final Color border;
  const _Swatch(this.color, this.border);

  @override
  Widget build(BuildContext context) => Container(
        width: 20,
        height: 20,
        margin: const EdgeInsets.only(right: 4),
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: border),
        ),
      );
}
