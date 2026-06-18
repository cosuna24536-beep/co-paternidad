import 'package:flutter/material.dart';

import '../models/subscription.dart';
import '../services/auth_service.dart';
import '../services/family_service.dart';
import '../services/purchases_service.dart';
import 'main_screen.dart';
import 'onboarding_screen.dart';

class PaywallScreen extends StatefulWidget {
  final Subscription? subscription;
  const PaywallScreen({super.key, this.subscription});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  bool _checking = false;
  bool _purchasing = false;
  bool _restoring = false;

  Future<bool> _recheck({
    bool showFailure = true,
    bool allowSyncWindow = false,
  }) async {
    setState(() => _checking = true);
    Subscription? sub = await familyService.fetchSubscription();

    if ((sub == null || !sub.hasAccess) && allowSyncWindow) {
      for (var i = 0; i < 5; i++) {
        await Future.delayed(const Duration(seconds: 3));
        sub = await familyService.fetchSubscription();
        if (sub != null && sub.hasAccess) {
          break;
        }
      }
    }

    if (!mounted) return false;
    setState(() => _checking = false);

    if (sub != null && sub.hasAccess) {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const MainScreen()));
      return true;
    }

    if (showFailure) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            allowSyncWindow
                ? 'La compra se registró, pero el backend aún está sincronizando el acceso. Intenta actualizar estado en unos segundos.'
                : 'Aún no se detecta una suscripción activa.',
          ),
        ),
      );
    }
    return false;
  }

  Future<void> _subscribe() async {
    if (!purchasesService.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Compras no configuradas en esta build. Instala una versión con RevenueCat activo.',
          ),
        ),
      );
      return;
    }

    setState(() => _purchasing = true);
    try {
      final package = await purchasesService.getEssentialPackage();
      if (!mounted) return;

      if (package == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No se encontró la oferta. Intenta de nuevo más tarde.',
            ),
          ),
        );
        setState(() => _purchasing = false);
        return;
      }

      final success = await purchasesService.purchasePackage(package);
      if (!mounted) return;
      setState(() => _purchasing = false);

      if (success) {
        await _recheck(allowSyncWindow: true);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al procesar el pago: $e')));
      setState(() => _purchasing = false);
    }
  }

  Future<void> _restore() async {
    if (!purchasesService.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Restauración no disponible en esta build. Falta configuración de RevenueCat.',
          ),
        ),
      );
      return;
    }

    setState(() => _restoring = true);
    final success = await purchasesService.restorePurchases();
    if (!mounted) return;
    setState(() => _restoring = false);

    if (success) {
      await _recheck(allowSyncWindow: true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se encontraron compras anteriores.')),
      );
    }
  }

  Future<void> _logout() async {
    await authService.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expired = widget.subscription?.status == 'trialing';

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                Icon(
                  Icons.workspace_premium,
                  size: 72,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 24),
                Text(
                  expired ? 'Tu prueba terminó' : 'Activa tu suscripción',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Continúa usando todas las funciones de CoParenting MX '
                  'con el plan Familiar Esencial.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: Colors.grey[700]),
                ),
                const SizedBox(height: 32),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: theme.colorScheme.primary,
                      width: 2,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Text(
                          'Familiar Esencial',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        RichText(
                          text: TextSpan(
                            style: DefaultTextStyle.of(context).style,
                            children: [
                              TextSpan(
                                text: '\$99 MXN',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const TextSpan(
                                text: ' / mes',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Incluye todas las funciones',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                if (!purchasesService.isConfigured) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: const Text(
                      'Esta build no incluye la llave de RevenueCat. Puedes revisar tu estado, pero suscribirte o restaurar compras requiere una compilación configurada para pagos.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                FilledButton(
                  onPressed: (_purchasing || _restoring) ? null : _subscribe,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _purchasing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Suscribirme'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: (_checking || _purchasing || _restoring)
                      ? null
                      : () => _recheck(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _checking
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Ya pagué / Actualizar estado'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: (_purchasing || _restoring) ? null : _restore,
                  child: _restoring
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'Restaurar compras',
                          style: TextStyle(color: Colors.grey),
                        ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _logout,
                  child: const Text('Cerrar sesión'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
