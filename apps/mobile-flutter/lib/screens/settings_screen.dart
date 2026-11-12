import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/family_service.dart';
import '../services/theme_service.dart';
import '../widgets/app_feedback.dart';
import '../widgets/app_input_dialog.dart';
import '../widgets/logout_confirmation_dialog.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'login_screen.dart';
import 'paywall_screen.dart';
import '../models/subscription.dart';
import '../services/pdf_report_service.dart';
import '../services/notification_service.dart';
import 'package:open_filex/open_filex.dart';
import 'family_setup_screen.dart';
import 'trusted_devices_screen.dart';
import 'custody_history_screen.dart';
import 'custody_holidays_screen.dart';
import '../services/biometric_auth_service.dart';
import '../widgets/pin_auth_dialog.dart';
import '../widgets/change_password_dialog.dart';
import '../services/deep_link_service.dart';
import '../services/analytics_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _codeController = TextEditingController();
  Subscription? _subscription;
  bool _isLoadingSub = true;
  bool _canBiometrics = false;
  bool _biometricEnabled = false;
  bool _hasPin = false;
  bool _custodyReminderEnabled = true;
  bool _checkinEnabled = false;

  List<Map<String, dynamic>> _children = [];
  List<Map<String, dynamic>> _members = [];
  bool _isLoadingFamilyData = false;
  bool _showSwitchFamilyInput = false;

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
    _loadSubscription();
    _loadSecurityState();
    _loadFamilyData();
  }

  Future<void> _loadFamilyData() async {
    if (familyService.familyId == null) return;
    setState(() => _isLoadingFamilyData = true);
    try {
      final results = await Future.wait([
        familyService.fetchChildren(),
        familyService.fetchMembers(),
      ]);
      if (mounted) {
        setState(() {
          _children = results[0];
          _members = results[1];
          _isLoadingFamilyData = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingFamilyData = false);
    }
  }

  Future<void> _showAddChildDialog() async {
    final name = await showTextInputDialog(
      context: context,
      title: 'Registrar Hijo/a',
      labelText: 'Nombre completo o de pila',
      textCapitalization: TextCapitalization.words,
      confirmLabel: 'Registrar',
    );
    if (name != null && name.trim().isNotEmpty && mounted) {
      final childId = await familyService.createChild(name.trim());
      if (childId != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hijo/a "$name" registrado exitosamente.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        _loadFamilyData();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No fue posible registrar al hijo/a. Revisa tu conexión.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _loadSecurityState() async {
    try {
      final canBio = await biometricAuthService.canCheckBiometrics();
      final bioOn = await biometricAuthService.isBiometricEnabled();
      final pinOn = await biometricAuthService.hasConfiguredPin();
      final custodyRemOn = await notificationService.isCustodyReminderEnabled();
      final checkinOn = await FamilyService().fetchCheckinSettings();
      if (mounted) {
        setState(() {
          _canBiometrics = canBio;
          _biometricEnabled = bioOn;
          _hasPin = pinOn;
          _custodyReminderEnabled = custodyRemOn;
          _checkinEnabled = checkinOn;
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleCheckin(bool value) async {
    try {
      await FamilyService().updateCheckinSettings(value);
      if (mounted) {
        setState(() => _checkinEnabled = value);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              value
                  ? 'Registro de entrega y recepción activado'
                  : 'Registro de entrega y recepción desactivado',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error actualizando ajuste: $e')),
        );
      }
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
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar PIN'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    await biometricAuthService.clearPin();
    setState(() => _hasPin = false);
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('PIN eliminado')));
    }
  }

  Future<void> _loadSubscription() async {
    try {
      final sub = await familyService.fetchSubscription();
      if (mounted) {
        setState(() {
          _subscription = sub;
          _isLoadingSub = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingSub = false);
      }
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

  /// Precio de lista (MXN) del plan activo; null si no se puede determinar.
  double? _currentPlanPrice() {
    final id = (_subscription?.planId ?? '').toLowerCase();
    final yearly = id.contains('year') || id.contains('annual');
    if (id.contains('plus')) return yearly ? 899 : 119;
    if (id.contains('essential') || id.contains('esencial')) {
      return yearly ? 599 : 69;
    }
    return null;
  }

  /// Registra el costo de la suscripción como gasto compartido para que el
  /// balance 50/50 existente haga el resto. No procesa pagos.
  Future<void> _splitSubscriptionCost() async {
    final price = _currentPlanPrice();
    final messenger = ScaffoldMessenger.of(context);
    if (price == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No se pudo determinar el precio del plan.'),
        ),
      );
      return;
    }
    final planName = _subscription?.planDisplayName ?? 'CoParenting MX';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Dividir el costo 50/50'),
        content: Text(
          'Se registrará un gasto de \$${price.toStringAsFixed(0)} MXN ($planName) en tus Gastos. '
          'El balance mostrará que el otro adulto te debe la mitad: '
          '\$${(price / 2).toStringAsFixed(0)} MXN. La app no cobra ni mueve dinero.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Registrar gasto'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final children = await familyService.fetchChildren();
    if (children.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Registra primero un hijo en la familia para crear el gasto.',
          ),
        ),
      );
      return;
    }
    final ok = await familyService.createExpense(
      childId: children.first['id'].toString(),
      description: 'Suscripción CoParenting MX ($planName)',
      amountMXN: price,
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Gasto registrado. Revísalo en Gastos.'
              : 'No se pudo registrar el gasto.',
        ),
      ),
    );
  }

  Future<void> _openPlans() async {
    final subscription = await familyService.fetchSubscription();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaywallScreen(subscription: subscription),
      ),
    );
    if (mounted) {
      _loadSubscription();
    }
  }

  void _generateInvite() async {
    if (familyService.familyId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Primero crea una familia antes de invitar a alguien.'),
        ),
      );
      return;
    }

    final code = await familyService.generateInviteCode();
    if (mounted) {
      if (code != null) {
        showDialog(
          context: context,
          builder: (c) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: const [
                Icon(Icons.mark_email_read_outlined, color: Color(0xFF0058BE)),
                SizedBox(width: 10),
                Text('Código de Invitación'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Comparte este código con tu co-padre o tutor para unirse a tu espacio familiar:',
                  style: TextStyle(fontSize: 14, color: Color(0xFF424754)),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Center(
                    child: SelectableText(
                      code,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 4,
                        color: Color(0xFF0B1C30),
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'El código es válido por 48 horas.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Cerrar'),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  analyticsService.logInviteShared(method: 'whatsapp');
                  final message = DeepLinkService.buildInviteMessage(code);
                  final whatsappUrl = Uri.parse(
                    'whatsapp://send?text=${Uri.encodeComponent(message)}',
                  );
                  try {
                    if (await canLaunchUrl(whatsappUrl)) {
                      await launchUrl(whatsappUrl);
                    } else {
                      await SharePlus.instance.share(
                        ShareParams(
                          text: message,
                          subject: 'Invitación a CoParenting MX',
                        ),
                      );
                    }
                  } catch (_) {
                    await SharePlus.instance.share(
                      ShareParams(
                        text: message,
                        subject: 'Invitación a CoParenting MX',
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.share, size: 18),
                label: const Text('WhatsApp'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  analyticsService.logInviteShared(method: 'direct_link');
                  final messenger = ScaffoldMessenger.of(context);
                  final directUrl = DeepLinkService.getDirectJoinUrl(code);
                  await Clipboard.setData(ClipboardData(text: directUrl));
                  HapticFeedback.lightImpact();
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Row(
                        children: [
                          Icon(
                            Icons.link_rounded,
                            color: Colors.greenAccent,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text('¡Enlace directo copiado al portapapeles!'),
                        ],
                      ),
                      behavior: SnackBarBehavior.floating,
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                icon: const Icon(Icons.link_rounded, size: 18),
                label: const Text('Enlace'),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  analyticsService.logInviteShared(method: 'manual_code');
                  final messenger = ScaffoldMessenger.of(context);
                  await Clipboard.setData(ClipboardData(text: code));
                  HapticFeedback.lightImpact();
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.white,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text('¡Código copiado al portapapeles!'),
                        ],
                      ),
                      behavior: SnackBarBehavior.floating,
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copiar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0058BE),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al generar código de invitación.'),
          ),
        );
      }
    }
  }

  void _joinFamily() async {
    final code = _codeController.text.trim();
    if (code.length != 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El código debe ser de 8 caracteres.')),
      );
      return;
    }

    final success = await familyService.joinFamily(code);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? '¡Te has unido a la familia!'
                : 'Error al unirse. Verifica el código.',
          ),
        ),
      );
      if (success) {
        _codeController.clear();
      }
    }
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
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Eliminar cuenta'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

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

  Future<void> _createFamily() async {
    final name = await showTextInputDialog(
      context: context,
      title: 'Crear Nueva Familia',
      labelText: 'Nombre de la familia (ej. Los López)',
      textCapitalization: TextCapitalization.words,
      confirmLabel: 'Crear',
    );

    if (name == null || name.isEmpty || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final success = await familyService.createFamily(name);
    if (!mounted) return;

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Familia creada exitosamente' : 'Error al crear la familia',
        ),
      ),
    );

    if (success) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/images/logo.png',
              width: 26,
              height: 26,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Ajustes de Familia',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.notifications_outlined,
              color: theme.colorScheme.onSurface,
            ),
            tooltip: 'Centro de actividad',
            onPressed: () => openActivityCenter(context),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16.0,
          16.0,
          16.0,
          bottomInset > 0 ? bottomInset + 48 : 48,
        ),
        children: [
          // Perfil de Usuario con Foto
          _buildUserProfileCard(theme, isDark),
          // Tarjeta de Plan y Suscripción Inteligente
          _buildSubscriptionCard(theme, isDark),
          if (_subscription?.status == 'active') ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _splitSubscriptionCost,
                icon: const Icon(Icons.call_split_rounded, size: 18),
                label: const Text('Dividir el costo 50/50 con el otro adulto'),
              ),
            ),
          ],
          const SizedBox(height: 20),
          const Text(
            'Administración de Familia',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          if (familyService.familyId == null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF2D2310)
                    : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFFB45309)
                      : const Color(0xFFFDE68A),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: isDark
                        ? const Color(0xFFFBBF24)
                        : const Color(0xFFD97706),
                    size: 26,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Aún no tienes una familia configurada',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF92400E),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Utiliza el asistente para crear tu espacio o unirte con el código de tu co-padre.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? const Color(0xFFD1D5DB)
                                : const Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: theme.colorScheme.primary.withValues(alpha: 0.25),
                ),
              ),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.family_restroom_rounded,
                    color: theme.colorScheme.primary,
                  ),
                ),
                title: const Text(
                  'Configura tu Familia',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'Asistente paso a paso para crear espacio, registrar hijos o unirte',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          const FamilySetupScreen(isDismissible: true),
                    ),
                  );
                  if (mounted) {
                    setState(() {});
                    _loadFamilyData();
                  }
                },
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const Icon(Icons.add_home, color: Colors.green),
                title: const Text('Crear una Familia'),
                subtitle: const Text(
                  'Comienza un nuevo espacio familiar compartido',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await _createFamily();
                  _loadFamilyData();
                },
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Unirse a una Familia',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Si tienes un código de invitación, ingrésalo aquí:',
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _codeController,
                      decoration: const InputDecoration(
                        labelText: 'Código de 8 caracteres',
                        border: OutlineInputBorder(),
                      ),
                      maxLength: 8,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () async {
                        _joinFamily();
                        _loadFamilyData();
                      },
                      child: const Text('Unirse'),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            _buildActiveFamilyManagementCard(theme, isDark),
          ],
          const SizedBox(height: 28),
          const Text(
            'Apariencia y Visualización',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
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
                            : const Color(0xFF0058BE),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tema de la aplicación',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              'Elige entre modo claro, oscuro o automático según el sistema',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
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
                          label: Text(
                            'Sistema',
                            style: TextStyle(fontSize: 12),
                          ),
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
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),
          const Divider(),
          const SizedBox(height: 8),
          const Text(
            'Reportes y Documentación de Apoyo',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.description_outlined,
                color: Color(0xFF0058BE),
              ),
              title: const Text('Exportar Reporte de Gastos (PDF)'),
              subtitle: const Text(
                'Genera un documento claro y ordenado para apoyo y transparencia entre progenitores',
              ),
              trailing: const Icon(Icons.download_rounded),
              onTap: _exportCertifiedReport,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.history_edu_rounded,
                color: Color(0xFF10B981),
              ),
              title: const Text('Expediente de Custodia y Turnos (PDF)'),
              subtitle: const Text(
                'Bitácora oficial de puntualidad, entregas y acuerdos mutuos con sellos de tiempo y hashes SHA-256',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const CustodyHistoryScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.beach_access_rounded,
                color: Color(0xFFF59E0B),
              ),
              title: const Text('Vacaciones y Días Festivos'),
              subtitle: const Text(
                'Define turnos especiales para Navidad, Año Nuevo, Semana Santa o vacaciones escolares',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const CustodyHolidaysScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 28),
          const Divider(),
          const SizedBox(height: 8),
          const Text(
            'Seguridad y Acceso',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0058BE).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.fingerprint_rounded,
                      color: Color(0xFF0058BE),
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
                    style: const TextStyle(fontSize: 12.5),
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
                      borderRadius: BorderRadius.circular(12),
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
                    style: const TextStyle(fontSize: 12.5),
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
                            color: Color(0xFFDC2626),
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
                      color: const Color(0xFF0058BE).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.password_rounded,
                      color: Color(0xFF0058BE),
                    ),
                  ),
                  title: const Text(
                    'Cambiar contraseña',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Actualiza tu clave de acceso en este dispositivo',
                    style: TextStyle(fontSize: 12.5),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final updated = await ChangePasswordDialog.show(context);
                    if (updated == true && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Contraseña actualizada correctamente'),
                          backgroundColor: Color(0xFF16A34A),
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
                      borderRadius: BorderRadius.circular(12),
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
                    style: TextStyle(fontSize: 12.5),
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
                      borderRadius: BorderRadius.circular(12),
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
                    style: TextStyle(fontSize: 12.5),
                  ),
                  value: _custodyReminderEnabled,
                  onChanged: (val) => _toggleCustodyReminder(val),
                ),
                const Divider(height: 1),
                SwitchListTile.adaptive(
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.pin_drop_rounded,
                      color: Color(0xFF10B981),
                    ),
                  ),
                  title: const Text(
                    'Registro de entrega y recepción',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Función opcional: registra la hora de llegada al punto de encuentro y confirmación mutua',
                    style: TextStyle(fontSize: 12.5),
                  ),
                  value: _checkinEnabled,
                  onChanged: (val) => _toggleCheckin(val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Divider(),
          const SizedBox(height: 8),
          const Text(
            'Cuenta',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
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
              leading: const Icon(Icons.logout, color: Color(0xFF0E5CC9)),
              title: const Text('Cerrar sesión'),
              subtitle: const Text('Salir de tu cuenta en este dispositivo'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showLogoutConfirmationDialog(context),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.red),
              title: const Text(
                'Eliminar cuenta',
                style: TextStyle(color: Colors.red),
              ),
              subtitle: const Text(
                'Solicita la eliminación de tu cuenta y de tus datos',
              ),
              trailing: const Icon(Icons.chevron_right, color: Colors.red),
              onTap: _deleteAccount,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserProfileCard(ThemeData theme, bool isDark) {
    final user = authService.currentUser;
    final borderCol =
        isDark ? const Color(0xFF2B303A) : const Color(0xFFE5E7EB);
    final cardBg = isDark ? const Color(0xFF1C1E22) : Colors.white;
    final initial = user?.displayName.isNotEmpty == true
        ? user!.displayName[0].toUpperCase()
        : 'U';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderCol),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF2563EB),
              border: Border.all(color: borderCol),
            ),
            child: ClipOval(
              child: (user?.photoUrl != null && user!.photoUrl!.isNotEmpty)
                  ? Image.network(
                      user.photoUrl!,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Center(
                        child: Text(
                          initial,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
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
                          fontSize: 18,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.displayName ?? 'Usuario',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user?.email ?? '',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionCard(ThemeData theme, bool isDark) {
    if (_isLoadingSub) {
      return Container(
        height: 100,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final sub = _subscription;
    final planName = sub?.planDisplayName ?? 'Plan Gratuito';
    final statusBadge = sub?.statusBadgeLabel ?? 'Sin suscripción activa';
    final isPlus = sub?.hasAiAccess ?? false;
    final isTrial = sub?.isTrialing ?? false;

    final badgeColor = isTrial
        ? const Color(0xFF7C3AED)
        : (sub?.hasAccess ?? false)
        ? const Color(0xFF027A48)
        : const Color(0xFF64748B);

    final badgeBg = isTrial
        ? const Color(0xFFF3E8FF)
        : (sub?.hasAccess ?? false)
        ? const Color(0xFFECFDF3)
        : (isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9));

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isPlus || isTrial)
              ? const Color(0xFF7C3AED).withValues(alpha: 0.35)
              : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
          width: (isPlus || isTrial) ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _openPlans,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (isPlus || isTrial)
                            ? const Color(0xFF7C3AED).withValues(alpha: 0.12)
                            : const Color(0xFF0058BE).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        (isPlus || isTrial)
                            ? Icons.auto_awesome
                            : Icons.workspace_premium,
                        color: (isPlus || isTrial)
                            ? const Color(0xFF7C3AED)
                            : const Color(0xFF0058BE),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                planName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              statusBadge,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: badgeColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  sub?.planBenefitsSummary ??
                      'Esencial desde \$69 MXN/mes · Asistente IA y finanzas familiares 50/50',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
                if (isTrial && sub != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (sub.trialDaysLeft / 10.0).clamp(0.0, 1.0),
                      backgroundColor: isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFEDE9FE),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF7C3AED),
                      ),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${sub.trialDaysLeft} de 10 días de prueba restantes',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? const Color(0xFFA78BFA)
                          : const Color(0xFF6D28D9),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _exportCertifiedReport() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final sheetTheme = Theme.of(ctx);
        final isSheetDark = sheetTheme.brightness == Brightness.dark;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isSheetDark ? const Color(0xFF475569) : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(
                      Icons.assessment_outlined,
                      color: isSheetDark ? const Color(0xFF60A5FA) : const Color(0xFF1E3A8A),
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Reporte Informativo de Gastos',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: sheetTheme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Documentación informativa de apoyo familiar y transparencia de cuentas. No tiene validez oficial por ley ni sustituye resoluciones judiciales.',
                  style: TextStyle(
                    fontSize: 12,
                    color: isSheetDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isSheetDark
                          ? const Color(0xFF1E3A8A).withValues(alpha: 0.4)
                          : Colors.indigo.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.download_rounded,
                      color: isSheetDark ? const Color(0xFF60A5FA) : const Color(0xFF1E3A8A),
                    ),
                  ),
                  title: Text(
                    'Descargar en el dispositivo',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: sheetTheme.colorScheme.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    'Guarda el PDF directamente en tu carpeta de Descargas',
                    style: TextStyle(
                      fontSize: 12,
                      color: isSheetDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                    ),
                  ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final messenger = ScaffoldMessenger.of(context);
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Generando y descargando PDF...'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                  try {
                    final expenses = await familyService.fetchExpenses();
                    final balance = await familyService.fetchExpensesBalance();
                    final children = await familyService.fetchChildren();
                    final childName = children.isNotEmpty
                        ? (children.first['displayName'] as String? ?? 'Hijo/a')
                        : 'Familia';

                    final castedExpenses = expenses
                        .whereType<Map<String, dynamic>>()
                        .toList();

                    final path = await PdfReportService()
                        .downloadExpensesReportToDevice(
                          familyName: 'Familia CoParenting MX',
                          expenses: castedExpenses,
                          balance: balance,
                          childName: childName,
                        );

                    if (mounted && path != null) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            'Reporte guardado en Descargas:\n$path',
                          ),
                          backgroundColor: const Color(0xFF1B5E20),
                          duration: const Duration(seconds: 6),
                          action: SnackBarAction(
                            label: 'ABRIR',
                            textColor: Colors.amberAccent,
                            onPressed: () {
                              OpenFilex.open(path);
                            },
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('Error al descargar reporte: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
              ),
                const Divider(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isSheetDark
                          ? const Color(0xFF1E3A8A).withValues(alpha: 0.4)
                          : Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.share_rounded,
                      color: isSheetDark ? const Color(0xFF60A5FA) : Colors.blue,
                    ),
                  ),
                  title: Text(
                    'Compartir PDF / Imprimir',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: sheetTheme.colorScheme.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    'Enviar a través de correo, Drive u otra aplicación',
                    style: TextStyle(
                      fontSize: 12,
                      color: isSheetDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                    ),
                  ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final messenger = ScaffoldMessenger.of(context);
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Generando reporte informativo...'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                  try {
                    final expenses = await familyService.fetchExpenses();
                    final balance = await familyService.fetchExpensesBalance();
                    final children = await familyService.fetchChildren();
                    final childName = children.isNotEmpty
                        ? (children.first['displayName'] as String? ?? 'Hijo/a')
                        : 'Familia';

                    final castedExpenses = expenses
                        .whereType<Map<String, dynamic>>()
                        .toList();

                    await PdfReportService().generateAndShareExpensesReport(
                      familyName: 'Familia CoParenting MX',
                      expenses: castedExpenses,
                      balance: balance,
                      childName: childName,
                    );
                  } catch (e) {
                    if (mounted) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('Error al generar reporte: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
              ),
              const Divider(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isSheetDark
                        ? const Color(0xFF312E81).withValues(alpha: 0.45)
                        : Colors.indigo.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.gavel_rounded,
                    color: isSheetDark ? const Color(0xFFA5B4FC) : Colors.indigo,
                  ),
                ),
                title: Text(
                  'Expediente para abogado o mediador',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: sheetTheme.colorScheme.onSurface,
                  ),
                ),
                subtitle: Text(
                  'Plus · Gastos, acuerdos, eventos y chat con huella de integridad',
                  style: TextStyle(
                    fontSize: 12,
                    color: isSheetDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                  ),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final messenger = ScaffoldMessenger.of(context);
                  final navigator = Navigator.of(context);
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Generando expediente...'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                  try {
                    final data = await familyService.fetchDossier();
                    await PdfReportService().generateAndShareDossier(data);
                  } catch (e) {
                    if (!mounted) return;
                    final needsPlus = e.toString().contains(
                      'plus_access_required',
                    );
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          needsPlus
                              ? 'El expediente es parte del plan Plus.'
                              : 'Error al generar expediente: $e',
                        ),
                        backgroundColor: needsPlus ? null : Colors.red,
                        action: needsPlus
                            ? SnackBarAction(
                                label: 'Ver planes',
                                onPressed: () => navigator.push(
                                  MaterialPageRoute(
                                    builder: (_) => const PaywallScreen(),
                                  ),
                                ),
                              )
                            : null,
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
      },
    );
  }

  Widget _buildActiveFamilyManagementCard(ThemeData theme, bool isDark) {
    final borderCol =
        isDark ? const Color(0xFF2B303A) : const Color(0xFFE5E7EB);
    final cardBg = isDark ? const Color(0xFF1C1E22) : Colors.white;
    final surfaceElevated =
        isDark ? const Color(0xFF242830) : const Color(0xFFF8FAFC);
    final coParentMember = _members.firstWhere(
      (m) =>
          (m['user_id'] ?? m['userId'] ?? '').toString() !=
          (familyService.currentUserId ?? ''),
      orElse: () => {},
    );
    final hasCoParent = coParentMember.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderCol),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabecera: Estatus sincronizado
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderCol),
                ),
                child: const Icon(
                  Icons.family_restroom_rounded,
                  color: Color(0xFF3B82F6),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Espacio Familiar Activo',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF059669),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          hasCoParent
                              ? 'Co-padres vinculados (2 de 2)'
                              : 'Esperando vinculación del co-padre',
                          style: TextStyle(
                            fontSize: 12,
                            color: hasCoParent
                                ? (isDark
                                    ? const Color(0xFF34D399)
                                    : const Color(0xFF059669))
                                : (isDark
                                    ? const Color(0xFFFBBF24)
                                    : const Color(0xFFD97706)),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          Divider(color: borderCol, height: 1),
          const SizedBox(height: 14),

          // Sección de Hijos
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Hijos registrados (${_children.length})',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
              ),
              TextButton.icon(
                onPressed: _showAddChildDialog,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Agregar hijo', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (_isLoadingFamilyData)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else if (_children.isEmpty)
            Container(
              padding:
                  const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              decoration: BoxDecoration(
                color: surfaceElevated,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'No hay hijos registrados aún.',
                    style: TextStyle(fontSize: 12),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _showAddChildDialog,
                    child: const Text(
                      'Registrar ahora',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF3B82F6),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _children.map((child) {
                final name =
                    (child['displayName'] ?? child['name'] ?? 'Hijo').toString();
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: borderCol),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.child_care_rounded,
                        size: 16,
                        color: Color(0xFF3B82F6),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),

          const SizedBox(height: 16),
          Divider(color: borderCol, height: 1),
          const SizedBox(height: 14),

          // Co-padres / Miembros
          Text(
            'Miembros en este espacio',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? const Color(0xFF94A3B8)
                  : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 10),

          // Estado del co-padre si falta
          if (!hasCoParent)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF242830)
                    : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFFB45309).withValues(alpha: 0.5)
                      : const Color(0xFFFDE68A),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.person_add_alt_1_rounded,
                    color: isDark
                        ? const Color(0xFFFBBF24)
                        : const Color(0xFFD97706),
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Invita a tu co-padre',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF92400E),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Comparte tu código o enlace directo para coordinar sin intermediarios.',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? const Color(0xFFD1D5DB)
                                : const Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Botón destacado: Invitar al co-padre / Generar código
          Material(
            color: surfaceElevated,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _generateInvite,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color:
                            const Color(0xFF3B82F6).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.share_rounded,
                        color: Color(0xFF3B82F6),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Invitar a la familia / Co-padre',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Generar código o enlace de WhatsApp',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Botón secundario: Ajustar régimen de custodia
          Material(
            color: surfaceElevated,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const CustodyHolidaysScreen(),
                  ),
                );
                if (mounted) _loadFamilyData();
              },
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color:
                            const Color(0xFF059669).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.calendar_month_rounded,
                        color: Color(0xFF059669),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Régimen y Días Festivos',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Configurar alternancia de festivos y turnos',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Zona discreta para cambiar de familia
          if (!_showSwitchFamilyInput)
            Center(
              child: TextButton(
                onPressed: () {
                  setState(() => _showSwitchFamilyInput = true);
                },
                child: Text(
                  '¿Deseas cambiar o unirte a otro espacio familiar?',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? const Color(0xFF64748B)
                        : const Color(0xFF94A3B8),
                  ),
                ),
              ),
            )
          else ...[
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderCol),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Unirse a otra familia con código:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () =>
                            setState(() => _showSwitchFamilyInput = false),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _codeController,
                    decoration: const InputDecoration(
                      labelText: 'Código de 8 caracteres',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    maxLength: 8,
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () async {
                      _joinFamily();
                      _loadFamilyData();
                    },
                    child: const Text('Cambiar y Unirse'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
