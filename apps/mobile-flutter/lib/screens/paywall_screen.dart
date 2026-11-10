import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/subscription.dart';
import '../services/auth_service.dart';
import '../services/family_service.dart';
import '../services/purchases_service.dart';
import 'main_screen.dart';
import 'onboarding_screen.dart';

enum PlanType { essential, plus }
enum BillingPeriod { monthly, yearly }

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
  PlanType _planType = PlanType.plus;
  BillingPeriod _billingPeriod = BillingPeriod.monthly;

  String get _selectedPlanKey => switch ((_planType, _billingPeriod)) {
        (PlanType.essential, BillingPeriod.monthly) => 'essential',
        (PlanType.essential, BillingPeriod.yearly) => 'essential_yearly',
        (PlanType.plus, BillingPeriod.monthly) => 'plus_monthly',
        (PlanType.plus, BillingPeriod.yearly) => 'plus_yearly',
      };

  String get _planDisplayName => switch (_planType) {
        PlanType.essential => 'Esencial',
        PlanType.plus => 'Plus IA',
      };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      purchasesService.logPaywallEvent('shown', plan: _selectedPlanKey);
    });
  }

  int get _selectedTrialDays => 7;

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
            'Compras no configuradas en esta compilación de prueba. Configura tu suscripción en Google Play o consulta soporte.',
          ),
        ),
      );
      return;
    }

    setState(() => _purchasing = true);
    try {
      final planKey = _selectedPlanKey;

      await purchasesService.logPaywallEvent('purchase_attempt', plan: planKey);
      final package = await purchasesService.getPackageForPlan(
        planKey: planKey,
      );
      if (!mounted) return;

      if (package == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No se encontró la oferta en Google Play. Intenta de nuevo más tarde.',
            ),
          ),
        );
        setState(() => _purchasing = false);
        return;
      }

      final familyId = familyService.familyId;
      final purchaserUserId = authService.currentUser?.id;
      if (familyId == null || purchaserUserId == null) {
        throw Exception('No se pudo identificar a la familia para la compra.');
      }
      final success = await purchasesService.purchasePackage(
        package,
        familyId: familyId,
        purchaserUserId: purchaserUserId,
      );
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
            'Restauración no disponible en esta versión sin clave de tienda.',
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

  void _handleBack() {
    purchasesService.logPaywallEvent('dismissed', plan: _selectedPlanKey);
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      _logout();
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
    final isDark = theme.brightness == Brightness.dark;
    final isTrialExpired = widget.subscription?.status == 'trialing';
    final canGoBack = Navigator.of(context).canPop();

    return PopScope(
      canPop: canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !canGoBack) {
          _logout();
        }
      },
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF090D16) : const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back,
              color: isDark ? Colors.white : const Color(0xFF1E293B),
            ),
            onPressed: _handleBack,
            tooltip: 'Volver',
          ),
          actions: [
            TextButton(
              onPressed: (_purchasing || _restoring) ? null : _restore,
              child: Text(
                'Restaurar',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF0058BE),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header badge
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE6F0FA),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified,
                          size: 16,
                          color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF0058BE),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$_selectedTrialDays DÍAS DE PRUEBA GRATIS',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF0058BE),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  isTrialExpired
                      ? 'Renueva tu suscripción familiar'
                      : 'Elige el plan ideal para tu familia',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Una suscripción cubre a toda la familia. Consulta en Google Play la elegibilidad de la prueba y el primer cobro.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 24),

                // Billing period toggle
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      _buildPeriodToggleBtn(
                        label: 'Mensual',
                        period: BillingPeriod.monthly,
                        isDark: isDark,
                      ),
                      _buildPeriodToggleBtn(
                        label: 'Anual  ·  Ahorra hasta 37%',
                        period: BillingPeriod.yearly,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Plan Plus IA
                _buildPlanCard(
                  planType: PlanType.plus,
                  title: 'Familiar Plus IA',
                  badgeText: 'MÁS POPULAR',
                  price: _billingPeriod == BillingPeriod.monthly ? '\$119 MXN' : '\$899 MXN',
                  period: _billingPeriod == BillingPeriod.monthly ? '/ mes' : '/ año (\$75/mes)',
                  trialInfo: '7 días gratis · 40 consultas de IA al mes',
                  features: const [
                    'Todo lo del Plan Esencial incluido',
                    'Expediente para abogado o mediador (PDF con huella de integridad)',
                    'Asistente de IA: hasta 40 consultas por familia al mes',
                    'Redacción de mensajes en tono neutral',
                    'Toda la familia usa el mismo plan',
                  ],
                  isRecommended: true,
                ),
                const SizedBox(height: 12),

                // Plan Esencial
                _buildPlanCard(
                  planType: PlanType.essential,
                  title: 'Familiar Esencial',
                  badgeText: null,
                  price: _billingPeriod == BillingPeriod.monthly ? '\$69 MXN' : '\$599 MXN',
                  period: _billingPeriod == BillingPeriod.monthly ? '/ mes' : '/ año (\$50/mes)',
                  trialInfo: '7 días gratis · 10 consultas de IA al mes',
                  features: const [
                    'Calendario compartido de custodia y visitas',
                    'Finanzas y liquidación 50/50 o proporcional',
                    'Reportes PDF descargables',
                    'Bitácora médica, alergias y vacunas del menor',
                    '10 consultas de IA por familia al mes',
                    'Sin anuncios',
                    'Acceso para ambos progenitores',
                  ],
                  isRecommended: false,
                ),

                const SizedBox(height: 20),

                // Condiciones Google Play
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        size: 20,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Tu prueba dura $_selectedTrialDays días. Si la oferta está disponible para tu cuenta, Google Play mostrará el método de pago y la fecha del primer cobro. Al terminar la prueba, se renovará al precio y periodicidad del plan seleccionado, salvo que canceles antes desde Google Play. La tienda puede mostrar una retención temporal de verificación.',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Botón principal
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: (_purchasing || _restoring) ? null : _subscribe,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? const Color(0xFF4D8EFF) : const Color(0xFF0058BE),
                      foregroundColor: isDark ? const Color(0xFF090D16) : Colors.white,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _purchasing
                        ? SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: isDark ? const Color(0xFF090D16) : Colors.white,
                            ),
                          )
                        : Text(
                            'Comenzar $_selectedTrialDays días gratis · $_planDisplayName',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 12),

                // Botón ya pagué
                TextButton(
                  onPressed: (_checking || _purchasing || _restoring)
                      ? null
                      : () => _recheck(),
                  child: _checking
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          'Ya me suscribí / Actualizar estado',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                          ),
                        ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodToggleBtn({
    required String label,
    required BillingPeriod period,
    required bool isDark,
  }) {
    final isActive = _billingPeriod == period;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _billingPeriod = period),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive
                ? (isDark ? const Color(0xFF4D8EFF) : const Color(0xFF0058BE))
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isActive
                  ? (isDark ? const Color(0xFF090D16) : Colors.white)
                  : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlanCard({
    required PlanType planType,
    required String title,
    required String? badgeText,
    required String price,
    required String period,
    required String trialInfo,
    required List<String> features,
    required bool isRecommended,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = _planType == planType;

    return GestureDetector(
      onTap: () {
        setState(() {
          _planType = planType;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF1E293B) : const Color(0xFFF0F7FF))
              : (isDark ? const Color(0xFF111827) : Colors.white),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected
                ? (isDark ? const Color(0xFF4D8EFF) : const Color(0xFF0058BE))
                : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? (isDark ? const Color(0xFF4D8EFF) : const Color(0xFF0058BE))
                      .withValues(alpha: isDark ? 0.2 : 0.08)
                  : Colors.transparent,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.inter(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                      if (badgeText != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isRecommended
                                ? (isDark ? const Color(0xFF4D8EFF) : const Color(0xFF0058BE))
                                : const Color(0xFF10B981),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            badgeText,
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: isRecommended && isDark ? const Color(0xFF090D16) : Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  isSelected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: isSelected
                      ? (isDark ? const Color(0xFF4D8EFF) : const Color(0xFF0058BE))
                      : (isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8)),
                  size: 22,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  price,
                  style: GoogleFonts.inter(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF0058BE),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  period,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              trialInfo,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
              ),
            ),
            const SizedBox(height: 12),
            Divider(
              color: isDark ? const Color(0xFF1F2937) : const Color(0xFFE2E8F0),
              height: 1,
            ),
            const SizedBox(height: 10),
            ...features.map(
              (f) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 16,
                      color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF0058BE),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        f,
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
