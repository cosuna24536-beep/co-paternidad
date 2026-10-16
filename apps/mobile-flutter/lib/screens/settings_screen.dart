import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/family_service.dart';
import '../services/theme_service.dart';
import '../widgets/app_feedback.dart';
import '../widgets/app_input_dialog.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'login_screen.dart';
import 'paywall_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _codeController = TextEditingController();
  static final _privacyPolicyUri = Uri.parse(
    'https://coparentingmx-legal.web.app/legal/privacy.html',
  );
  static final _termsUri = Uri.parse(
    'https://coparentingmx-legal.web.app/legal/terms.html',
  );
  static final _supportUri = Uri.parse(
    'https://coparentingmx-legal.web.app/legal/support.html',
  );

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

  Future<void> _openPlans() async {
    final subscription = await familyService.fetchSubscription();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaywallScreen(subscription: subscription),
      ),
    );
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
                  final message =
                      'Hola, te invito a unirte a nuestro espacio familiar en CoParenting MX para organizar los gastos, calendario y escuela de nuestro(s) hijo(s) con total transparencia.\n\n'
                      'Tu código de acceso es: $code\n(Válido por 48 horas).\n\n'
                      'Descarga la app e ingresa este código al registrarte.';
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
              ElevatedButton.icon(
                onPressed: () async {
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
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', width: 26, height: 26),
            const SizedBox(width: 8),
            const Text(
              'CoParenting',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF0B1C30),
                fontSize: 17,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.notifications_outlined,
              color: Color(0xFF424754),
            ),
            onPressed: () => openActivityCenter(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.workspace_premium,
                color: Color(0xFF0058BE),
              ),
              title: const Text('Planes y suscripción'),
              subtitle: const Text(
                'Esencial desde \$69 MXN al mes · IA incluida',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: _openPlans,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Administración de Familia',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.add_home, color: Colors.green),
              title: const Text('Crear una Familia'),
              subtitle: const Text(
                'Comienza un nuevo espacio familiar compartido',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: _createFamily,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_add, color: Colors.blue),
              title: const Text('Invitar a la familia'),
              subtitle: const Text(
                'Generar un código para un co-padre o tutor',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: _generateInvite,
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
                    onPressed: _joinFamily,
                    child: const Text('Unirse'),
                  ),
                ],
              ),
            ),
          ),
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
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Cerrar sesión'),
                    content: const Text('¿Estás seguro de que deseas salir?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(c, false),
                        child: const Text('Cancelar'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(c, true),
                        child: const Text('Cerrar sesión'),
                      ),
                    ],
                  ),
                );
                if (confirm == true && context.mounted) {
                  await authService.signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (_) => false,
                    );
                  }
                }
              },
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
}
