import 'package:image_picker/image_picker.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/biometric_auth_service.dart';
import '../services/family_service.dart';
import '../services/notification_service.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../widgets/change_password_dialog.dart';
import '../widgets/family_avatar.dart';
import '../widgets/logout_confirmation_dialog.dart';
import '../widgets/pin_auth_dialog.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';
import 'trusted_devices_screen.dart';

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
      final results = await Future.wait([
        biometricAuthService.canCheckBiometrics().catchError((_) => false),
        biometricAuthService.isBiometricEnabled().catchError((_) => false),
        biometricAuthService.hasConfiguredPin().catchError((_) => false),
        notificationService.isCustodyReminderEnabled().catchError((_) => true),
      ]);
      if (mounted) {
        setState(() {
          _canBiometrics = results[0];
          _biometricEnabled = results[1];
          _hasPin = results[2];
          _custodyReminderEnabled = results[3];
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

  Future<void> _openEditProfileSheet() async {
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _EditProfileSheet(),
    );
    if (updated == true && mounted) {
      setState(() {});
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Perfil actualizado')));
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
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(title: const Text('Mi Perfil')),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          bottomInset > 0 ? bottomInset + 48 : 48,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
                borderRadius: AppRadius.br24,
                border: Border.all(
                  color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      FamilyAvatar(
                        variant: FamilyAvatarVariant.resolveAdult(
                          avatarId: user?.avatarId,
                          seed: user?.id ?? user?.email ?? initial,
                        ),
                        radius: 28,
                        photoUrl: user?.photoUrl,
                        avatarId: user?.avatarId,
                        displayName: user?.displayName,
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
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.br16,
                      ),
                    ),
                    onPressed: _openEditProfileSheet,
                    icon: const Icon(
                      PhosphorIconsRegular.pencilSimple,
                      size: 18,
                    ),
                    label: const Text('Editar perfil'),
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
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.of(context).primarySoft,
                        borderRadius: AppRadius.br12,
                      ),
                      child: Icon(
                        PhosphorIconsRegular.fingerprint,
                        color: AppTheme.of(context).primary,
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
                        color: AppTheme.of(context).primarySoft,
                        borderRadius: AppRadius.br12,
                      ),
                      child: Icon(
                        PhosphorIconsRegular.key,
                        color: AppTheme.of(context).primary,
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
                              PhosphorIconsRegular.trash,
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
                        color: AppTheme.of(context).primarySoft,
                        borderRadius: AppRadius.br12,
                      ),
                      child: Icon(
                        PhosphorIconsRegular.key,
                        color: AppTheme.of(context).primary,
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
                    trailing: const Icon(PhosphorIconsRegular.caretRight),
                    onTap: () async {
                      final updated = await ChangePasswordDialog.show(context);
                      if (updated == true && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Contraseña actualizada correctamente',
                            ),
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
                        color: AppTheme.of(context).coralSoft,
                        borderRadius: AppRadius.br12,
                      ),
                      child: Icon(
                        PhosphorIconsRegular.devices,
                        color: AppTheme.of(context).coral,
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
                    trailing: const Icon(PhosphorIconsRegular.caretRight),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const TrustedDevicesScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Notificaciones',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.of(context).amberSoft,
                        borderRadius: AppRadius.br12,
                      ),
                      child: Icon(
                        PhosphorIconsRegular.calendar,
                        color: AppTheme.of(context).amber,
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
            ListenableBuilder(
              listenable: themeService,
              builder: (context, _) {
                final darkSelected = themeService.isDarkMode;
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              darkSelected
                                  ? PhosphorIconsRegular.moon
                                  : PhosphorIconsRegular.sun,
                              color: darkSelected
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
                                icon: Icon(PhosphorIconsRegular.sun, size: 16),
                                label: Text(
                                  'Claro',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                icon: Icon(PhosphorIconsRegular.moon, size: 16),
                                label: Text(
                                  'Oscuro',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                            selected: {
                              darkSelected ? ThemeMode.dark : ThemeMode.light,
                            },
                            onSelectionChanged: (newSelection) {
                              HapticFeedback.lightImpact();
                              themeService.setThemeMode(newSelection.first);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            const Text(
              'Cuenta',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.shieldCheck),
                    title: const Text('Aviso de privacidad'),
                    subtitle: const Text(
                      'Datos, proveedores, IA, conservación y derechos',
                    ),
                    trailing: const Icon(PhosphorIconsRegular.arrowSquareOut),
                    onTap: _openPrivacyPolicy,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.fileText),
                    title: const Text('Términos de uso'),
                    trailing: const Icon(PhosphorIconsRegular.arrowSquareOut),
                    onTap: () => _openExternalPage(_termsUri),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(PhosphorIconsRegular.headset),
                    title: const Text('Soporte'),
                    subtitle: const Text(
                      'Ayuda con la cuenta y las suscripciones',
                    ),
                    trailing: const Icon(PhosphorIconsRegular.arrowSquareOut),
                    onTap: () => _openExternalPage(_supportUri),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      PhosphorIconsRegular.compass,
                      color: isDark
                          ? AppTheme.primaryDark
                          : AppTheme.primaryLight,
                    ),
                    title: const Text('Guía de bienvenida'),
                    subtitle: const Text(
                      'Volver a ver el recorrido inicial de la app',
                    ),
                    trailing: const Icon(PhosphorIconsRegular.caretRight),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              const OnboardingScreen(returnOnFinish: true),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      PhosphorIconsRegular.signOut,
                      color: AppTheme.primaryLight,
                    ),
                    title: const Text('Cerrar sesión'),
                    subtitle: const Text(
                      'Salir de tu cuenta en este dispositivo',
                    ),
                    trailing: const Icon(PhosphorIconsRegular.caretRight),
                    onTap: () => showLogoutConfirmationDialog(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(
                      PhosphorIconsRegular.trash,
                      color: AppTheme.errorColor,
                    ),
                    title: const Text(
                      'Eliminar cuenta',
                      style: TextStyle(color: AppTheme.errorColor),
                    ),
                    subtitle: const Text(
                      'Solicita la eliminación de tu cuenta y de tus datos',
                    ),
                    trailing: const Icon(
                      PhosphorIconsRegular.caretRight,
                      color: AppTheme.errorColor,
                    ),
                    onTap: _deleteAccount,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet();

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  static const List<({String id, String label, FamilyAvatarVariant variant})>
  _avatarOptions = [
    (id: 'adult_a', label: 'Hombre', variant: FamilyAvatarVariant.adultA),
    (id: 'adult_b', label: 'Mujer', variant: FamilyAvatarVariant.adultB),
    (
      id: 'adult_neutral',
      label: 'Neutro',
      variant: FamilyAvatarVariant.adultNeutral,
    ),
    (
      id: 'initials',
      label: 'Iniciales',
      variant: FamilyAvatarVariant.adultNeutral,
    ),
  ];

  late final TextEditingController _nameController;
  String? _selectedAvatarId;
  Uint8List? _pickedBytes;
  String? _pickedFilename;
  bool _removePhoto = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = authService.currentUser;
    _nameController = TextEditingController(text: user?.displayName ?? '');
    _selectedAvatarId = user?.avatarId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              minTileHeight: 56,
              leading: const Icon(PhosphorIconsRegular.image),
              title: const Text('Elegir de galería'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(PhosphorIconsRegular.camera),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedBytes = bytes;
        _pickedFilename = picked.name;
        _removePhoto = false;
        _error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo cargar la imagen seleccionada.');
      }
    }
  }

  Future<void> _save() async {
    final user = authService.currentUser;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Escribe tu nombre visible');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      if (_pickedBytes != null) {
        await authService.uploadProfilePhoto(
          bytes: _pickedBytes!,
          filename: _pickedFilename ?? 'avatar.jpg',
        );
      } else if (_removePhoto && (user?.photoUrl?.trim().isNotEmpty == true)) {
        await authService.deleteProfilePhoto();
      }

      final nameChanged = name != (user?.displayName ?? '');
      final avatarChanged = _selectedAvatarId != user?.avatarId;
      if (nameChanged || avatarChanged) {
        await authService.updateProfile(
          displayName: nameChanged ? name : null,
          avatarId: avatarChanged ? _selectedAvatarId : null,
        );
      }

      if (!mounted) return;
      HapticFeedback.lightImpact();
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppTheme.of(context);
    final user = authService.currentUser;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final previewName = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : (user?.displayName ?? 'Usuario');
    final hasExistingPhoto = user?.photoUrl?.trim().isNotEmpty == true;
    final hasVisiblePhoto =
        _pickedBytes != null || (!_removePhoto && hasExistingPhoto);

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.r32),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.s24,
        AppSpacing.s12,
        AppSpacing.s24,
        AppSpacing.s24 + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.outline,
                  borderRadius: AppRadius.br12,
                ),
              ),
            ),
            AppSpacing.v16,
            Text(
              'Editar perfil',
              style: AppTypography.display(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
            AppSpacing.v16,
            Center(
              child: _pickedBytes != null
                  ? ClipOval(
                      child: Image.memory(
                        _pickedBytes!,
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                      ),
                    )
                  : FamilyAvatar(
                      variant: FamilyAvatarVariant.resolveAdult(
                        avatarId: _selectedAvatarId,
                        seed: user?.id ?? user?.email ?? previewName,
                      ),
                      radius: 36,
                      photoUrl: _removePhoto ? null : user?.photoUrl,
                      avatarId: _selectedAvatarId,
                      displayName: previewName,
                    ),
            ),
            AppSpacing.v12,
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                  ),
                  onPressed: _saving ? null : _pickPhoto,
                  icon: const Icon(PhosphorIconsRegular.camera, size: 18),
                  label: const Text('Subir foto'),
                ),
                if (hasVisiblePhoto)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      foregroundColor: AppTheme.errorColor,
                    ),
                    onPressed: _saving
                        ? null
                        : () => setState(() {
                            _pickedBytes = null;
                            _pickedFilename = null;
                            _removePhoto = true;
                          }),
                    icon: const Icon(PhosphorIconsRegular.trash, size: 18),
                    label: const Text('Quitar foto'),
                  ),
              ],
            ),
            if (hasVisiblePhoto) ...[
              AppSpacing.v8,
              Text(
                'Tu foto tiene prioridad sobre el avatar; puedes quitarla si prefieres usar un avatar.',
                textAlign: TextAlign.center,
                style: AppTypography.sans(
                  fontSize: AppTypography.caption12,
                  color: palette.onSurfaceVariant,
                ),
              ),
            ],
            AppSpacing.v16,
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              maxLength: 120,
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                labelText: 'Nombre visible',
                counterText: '',
                errorText: _error,
              ),
            ),
            AppSpacing.v16,
            Text(
              'Elige un avatar',
              style: AppTypography.sans(
                fontSize: AppTypography.label14,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
            AppSpacing.v8,
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: _avatarOptions.map((opt) {
                final selected = _selectedAvatarId == opt.id;
                return InkWell(
                  borderRadius: AppRadius.br16,
                  onTap: _saving
                      ? null
                      : () => setState(() => _selectedAvatarId = opt.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s12,
                      vertical: AppSpacing.s8,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? palette.primarySoft
                          : palette.surfaceMuted,
                      borderRadius: AppRadius.br16,
                      border: Border.all(
                        color: selected ? palette.primary : palette.outline,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FamilyAvatar(
                          variant: opt.variant,
                          radius: 14,
                          avatarId: opt.id,
                          displayName: previewName,
                        ),
                        AppSpacing.h8,
                        Text(
                          opt.label,
                          style: AppTypography.sans(
                            fontSize: AppTypography.label14,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: selected
                                ? palette.primary
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            AppSpacing.v24,
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.br16,
                      ),
                    ),
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: const Text('Cancelar'),
                  ),
                ),
                AppSpacing.h12,
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.br16,
                      ),
                    ),
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Guardar cambios'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
