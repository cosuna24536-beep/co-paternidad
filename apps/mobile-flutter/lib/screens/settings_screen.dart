import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/family_service.dart';
import '../widgets/app_feedback.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _codeController = TextEditingController();

  void _generateInvite() async {
    final code = await familyService.generateInviteCode();
    if (mounted) {
      if (code != null) {
        showDialog(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Código de Invitación'),
            content: Text(
              'Comparte este código con tu co-padre/madre para unirse a la familia:\n\n$code',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Cerrar'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al generar código (¿Ya tienes una familia?)'),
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
          'Esta acción es permanente. Se eliminarán tu perfil y todos tus datos personales.\n\n¿Confirmas que deseas eliminar tu cuenta?',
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
              'Solicitud recibida. Tu cuenta será eliminada en 24–48 horas.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al enviar solicitud. Intenta de nuevo.')),
        );
      }
    }
  }

  void _createFamily() async {
    final nameCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Crear Nueva Familia'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(
            labelText: 'Nombre de la familia (ej. Los López)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty) return;
              final messenger = ScaffoldMessenger.of(context);
              final success = await familyService.createFamily(
                nameCtrl.text.trim(),
              );
              if (c.mounted) {
                Navigator.pop(c);
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Familia creada exitosamente'
                          : 'Error al crear la familia',
                    ),
                  ),
                );
              }
            },
            child: const Text('Crear'),
          ),
        ],
      ),
    );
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
          const SizedBox(height: 32),
          const Divider(),
          const SizedBox(height: 8),
          const Text(
            'Cuenta',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.red),
              title: const Text(
                'Eliminar cuenta',
                style: TextStyle(color: Colors.red),
              ),
              subtitle: const Text(
                'Elimina permanentemente tu cuenta y todos tus datos',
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
