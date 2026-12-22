import 'dart:async';

import '../widgets/app_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../demo/demo_mode.dart';
import '../models/plan_pricing.dart';
import '../models/subscription.dart';
import '../services/auth_service.dart';
import '../services/family_service.dart';
import '../services/purchases_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_motion.dart';
import '../widgets/micro_motion.dart';
import '../widgets/plan_comparison_table.dart';
import 'main_screen.dart';
import 'onboarding_screen.dart';
import 'subscription_confirmation_screen.dart';

enum PlanType { essential, plus }

enum BillingPeriod { monthly, yearly }

/// Fundido corto cuando cambia [swapKey] (plan/precio). Solo opacidad: con
/// reducir movimiento usa la duracion minima.
class _FadeSwap extends StatelessWidget {
  final String swapKey;
  final Widget child;
  const _FadeSwap({required this.swapKey, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppMotion.reduced(context)
          ? AppMotion.reducedFade
          : const Duration(milliseconds: 200),
      child: KeyedSubtree(key: ValueKey<String>(swapKey), child: child),
    );
  }
}

class PaywallScreen extends StatefulWidget {
  final Subscription? subscription;
  final Future<StorePackagesResult> Function()? loadStorePackages;
  final Future<PurchaseOutcome> Function(
    Package package, {
    required String familyId,
    required String purchaserUserId,
  })?
  purchasePackage;
  final bool autoLoadStorePrices;

  const PaywallScreen({
    super.key,
    this.subscription,
    this.loadStorePackages,
    this.purchasePackage,
    this.autoLoadStorePrices = true,
  });

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  bool _checking = false;
  bool _purchasing = false;
  bool _restoring = false;
  // Preseleccion etica: el plan menor (Esencial). La persona elige Plus IA por
  // decision propia; ver collab/STATE.md (decision paywall 2026-12-21).
  PlanType _planType = PlanType.essential;
  BillingPeriod _billingPeriod = BillingPeriod.monthly;
  Map<String, Package> _storePackages = const {};
  String? _storePriceError;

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

  ResolvedPlanPrice _resolvedPrice(String planKey) =>
      ResolvedPlanPrice.fromPackageOrFallback(planKey, _storePackages[planKey]);

  @override
  void initState() {
    super.initState();
    // Demo: nunca se consultan precios ni se registran eventos de tienda.
    if (DemoMode.instance.active) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      purchasesService.logPaywallEvent('shown', plan: _selectedPlanKey);
    });
    if (widget.autoLoadStorePrices) {
      _loadStorePrices();
    }
  }

  Future<void> _loadStorePrices() async {
    try {
      final result = widget.loadStorePackages != null
          ? await widget.loadStorePackages!()
          : await purchasesService.loadPlanPackages();
      if (!mounted) return;
      setState(() {
        _storePackages = result.packages;
        _storePriceError = result.errorMessage;
      });
    } catch (e) {
      debugPrint('[Paywall] Fallback de precios por error de tienda: $e');
      if (!mounted) return;
      setState(() {
        _storePackages = const {};
        _storePriceError = e.toString();
      });
    }
  }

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
    // Demo: ninguna compra real ni simulada; pide crear cuenta.
    if (DemoMode.instance.gate('purchase')) return;
    HapticFeedback.lightImpact();
    if (widget.purchasePackage == null && !purchasesService.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Compras no configuradas en esta compilación de prueba. Configura tu suscripción en Google Play o consulta soporte.')),
      );
      return;
    }

    setState(() => _purchasing = true);
    try {
      final planKey = _selectedPlanKey;

      await purchasesService.logPaywallEvent('purchase_attempt', plan: planKey);
      final package =
          _storePackages[planKey] ??
          await purchasesService.getPackageForPlan(planKey: planKey);
      if (!mounted) return;

      if (package == null) {
        final detail = _storePriceError != null ? ' ($_storePriceError)' : '';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No se encontró la oferta en Google Play$detail. Intenta de nuevo más tarde.',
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

      final outcome = widget.purchasePackage != null
          ? await widget.purchasePackage!(
              package,
              familyId: familyId,
              purchaserUserId: purchaserUserId,
            )
          : await purchasesService.purchasePackageWithResult(
              package,
              familyId: familyId,
              purchaserUserId: purchaserUserId,
            );
      if (!mounted) return;
      setState(() => _purchasing = false);

      if (outcome.confirmed) {
        unawaited(familyService.fetchSubscription().catchError((_) => null));
        final resolved = ResolvedPlanPrice.fromPackageOrFallback(
          planKey,
          package,
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => SubscriptionConfirmationScreen(
              planName: _planDisplayName,
              amountText: resolved.amountForConfirmation,
              currencyCode: resolved.currencyCode,
              periodLabel: _billingPeriod == BillingPeriod.yearly
                  ? 'año'
                  : 'mes',
              managementUrl: outcome.managementUrl,
              productId: package.storeProduct.identifier,
              initialPhase: SubscriptionConfirmationPhase.active,
            ),
          ),
        );
      } else if (!outcome.cancelled) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              outcome.errorMessage ??
                  'No se pudo confirmar la suscripción con Google Play.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      showAppToast(context, 'No pudimos completar el pago. No se hizo ningún cargo; inténtalo de nuevo.');
      setState(() => _purchasing = false);
    }
  }

  Future<void> _restore() async {
    if (DemoMode.instance.gate('restore-purchases')) return;
    if (!purchasesService.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Restauración no disponible en esta versión sin clave de tienda.')),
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

  String get _chargeLabel {
    final selected = _resolvedPrice(_selectedPlanKey);
    return _billingPeriod == BillingPeriod.monthly
        ? selected.displayPrice
        : '${selected.displayPrice} al año';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isTrialExpired = widget.subscription?.status == 'trialing';
    final canGoBack = Navigator.of(context).canPop();
    final busy = _purchasing || _restoring;
    final plusMonthly = _resolvedPrice('plus_monthly');
    final plusYearly = _resolvedPrice('plus_yearly');
    final essentialMonthly = _resolvedPrice('essential');
    final essentialYearly = _resolvedPrice('essential_yearly');
    final maxSavingsPct = [
      computeSavingsPercent(yearly: plusYearly, monthly: plusMonthly),
      computeSavingsPercent(yearly: essentialYearly, monthly: essentialMonthly),
    ].reduce((a, b) => a > b ? a : b);
    final selectedPrice = _billingPeriod == BillingPeriod.yearly
        ? (_planType == PlanType.plus ? plusYearly : essentialYearly)
        : (_planType == PlanType.plus ? plusMonthly : essentialMonthly);
    final ctaPriceLine = paywallCtaPriceLine(
      selectedPrice,
      yearly: _billingPeriod == BillingPeriod.yearly,
    );

    return PopScope(
      canPop: canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !canGoBack) _logout();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('paywall-close'),
            icon: const Icon(PhosphorIconsRegular.x),
            onPressed: _handleBack,
            tooltip: 'Cerrar',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : _restore,
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(
                'Restaurar',
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  fontWeight: FontWeight.w600,
                  color: cs.primary,
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s16,
              AppSpacing.s8,
              AppSpacing.s16,
              AppSpacing.s8,
            ),
            decoration: BoxDecoration(
              color: cs.surface,
              border: Border(top: BorderSide(color: cs.outline)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _FadeSwap(
                  swapKey:
                      '$_planDisplayName|${selectedPrice.displayPrice}|'
                      '${_billingPeriod.name}',
                  child: Text(
                    '$_planDisplayName · ${selectedPrice.displayPrice}'
                    '${_billingPeriod == BillingPeriod.yearly ? ' / año' : ' / mes'}',
                    key: const Key('paywall-selected-plan'),
                    textAlign: TextAlign.center,
                    style: AppTypography.amount(
                      fontSize: AppTypography.caption12,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
                AppSpacing.v4,
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: ElevatedButton(
                    key: const Key('paywall-fixed-cta'),
                    onPressed: busy ? null : _subscribe,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s16,
                        vertical: AppSpacing.s8,
                      ),
                    ),
                    child: _purchasing
                        ? SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: cs.onPrimary,
                            ),
                          )
                        : _FadeSwap(
                            swapKey: '$_planDisplayName|$ctaPriceLine',
                            child: Semantics(
                              container: true,
                              label: ctaPriceLine == null
                                  ? 'Comienza gratis, $_planDisplayName'
                                  : 'Comienza gratis, $_planDisplayName, '
                                        '$ctaPriceLine',
                              excludeSemantics: true,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Comienza gratis · $_planDisplayName',
                                    textAlign: TextAlign.center,
                                    style: AppTypography.sans(
                                      fontSize: AppTypography.body16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (ctaPriceLine != null)
                                    Text(
                                      ctaPriceLine,
                                      key: const Key('paywall-cta-price'),
                                      textAlign: TextAlign.center,
                                      style: AppTypography.amount(
                                        fontSize: AppTypography.caption12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                  ),
                ),
                TextButton(
                  onPressed: busy ? null : _handleBack,
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  child: Text(
                    'Quizá después',
                    style: AppTypography.sans(
                      fontSize: AppTypography.label14,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHero(cs),
                AppSpacing.v24,
                Text(
                  isTrialExpired
                      ? 'Renueva tu suscripción familiar'
                      : 'Elige el plan para tu familia',
                  textAlign: TextAlign.center,
                  style: AppTypography.sans(
                    fontSize: AppTypography.title22,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                    height: 1.2,
                  ),
                ),
                AppSpacing.v8,
                _buildFreeValueNote(cs),
                AppSpacing.v12,
                _buildBenefits(cs),
                AppSpacing.v12,
                Text(
                  'La suscripción es por familia. El otro progenitor se une sin comprar una segunda suscripción.',
                  textAlign: TextAlign.center,
                  style: AppTypography.sans(
                    fontSize: AppTypography.label14,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                AppSpacing.v16,
                _buildPeriodToggle(cs, maxSavingsPct: maxSavingsPct),
                AppSpacing.v16,
                PlanComparisonTable(
                  essentialPrice: _billingPeriod == BillingPeriod.yearly
                      ? essentialYearly.displayPrice
                      : essentialMonthly.displayPrice,
                  plusPrice: _billingPeriod == BillingPeriod.yearly
                      ? plusYearly.displayPrice
                      : plusMonthly.displayPrice,
                  periodSuffix: _billingPeriod == BillingPeriod.yearly
                      ? '/ año'
                      : '/ mes',
                ),
                AppSpacing.v16,
                _buildPlanCard(
                  cs: cs,
                  planType: PlanType.plus,
                  title: 'Plus IA',
                  badgeText: 'MÁS COMPLETO',
                  monthlyPrice: plusMonthly,
                  yearlyPrice: plusYearly,
                  aiQuota: 40,
                  aiQuotaLabel: '40 consultas IA al mes · 4× Esencial',
                  aiQuotaDescription:
                      'Las 40 consultas mensuales se comparten entre ambos hogares. Si se agotan, las demás funciones del plan siguen disponibles y el límite se renueva el siguiente mes.',
                  features: const [
                    'Todo lo de Esencial',
                    'Expediente PDF para abogado o mediador',
                    'Redacción de mensajes en tono neutral',
                  ],
                ),
                AppSpacing.v12,
                _buildPlanCard(
                  cs: cs,
                  planType: PlanType.essential,
                  title: 'Esencial',
                  badgeText: null,
                  monthlyPrice: essentialMonthly,
                  yearlyPrice: essentialYearly,
                  aiQuota: 10,
                  aiQuotaLabel: '10 consultas IA por familia al mes',
                  aiQuotaDescription: null,
                  features: const [
                    'Calendario compartido de custodia',
                    'Gastos con liquidación 50/50 o proporcional',
                    'Reportes PDF y bitácora médica',
                    'Sin anuncios',
                  ],
                ),
                if (_billingPeriod == BillingPeriod.yearly) ...[
                  AppSpacing.v12,
                  _buildAnnualHelpBanner(
                    cs,
                    _planType == PlanType.plus ? plusYearly : essentialYearly,
                  ),
                ],
                AppSpacing.v12,
                Text(
                  'Gratis: \$0 MXN · incluye 5 gastos para probar la app',
                  textAlign: TextAlign.center,
                  style: AppTypography.sans(
                    fontSize: AppTypography.caption12,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                AppSpacing.v24,
                _buildTimeline(cs),
                AppSpacing.v16,
                _buildNote(
                  cs,
                  PhosphorIconsRegular.shield,
                  'Google Play mostrará tu método de pago y la fecha del primer cobro si la oferta está disponible para tu cuenta. Se renueva al precio y periodo del plan elegido, salvo que canceles antes desde Google Play.',
                ),
                AppSpacing.v16,
                if (_purchasing) ...[
                  AppSpacing.v12,
                  _buildNote(
                    cs,
                    PhosphorIconsRegular.hourglassMedium,
                    'Estamos verificando tu suscripción con Google Play. Esto puede tardar unos momentos. No vuelvas a comprar…',
                  ),
                ],
                TextButton(
                  onPressed: (_checking || busy) ? null : () => _recheck(),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  child: _checking
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          'Ya me suscribí / Actualizar estado',
                          style: AppTypography.sans(
                            fontSize: AppTypography.caption12,
                            fontWeight: FontWeight.w500,
                            color: cs.onSurfaceVariant,
                          ).copyWith(decoration: TextDecoration.underline),
                        ),
                ),
                AppSpacing.v24,
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Valor antes del pago: que ya probo o puede usar sin pagar.
  Widget _buildFreeValueNote(ColorScheme cs) {
    final demo = DemoMode.instance.active;
    final text = demo
        ? 'Estás en el demo: lo que probaste no se cobra ni se guarda. '
              'Crea tu cuenta para conservar tus datos; el plan es opcional.'
        : 'Puedes seguir sin pagar: el plan gratis incluye 5 gastos para '
              'probar la app. Pagar solo desbloquea el resto.';
    return Semantics(
      container: true,
      child: Text(
        text,
        key: const Key('paywall-free-value'),
        textAlign: TextAlign.center,
        style: AppTypography.sans(
          fontSize: AppTypography.label14,
          fontWeight: FontWeight.w600,
          color: cs.onSurface,
          height: 1.35,
        ),
      ),
    );
  }

  /// Beneficios concretos (sin promesas genericas).
  Widget _buildBenefits(ColorScheme cs) {
    const items = <(IconData, String)>[
      (
        PhosphorIconsRegular.receipt,
        'Gastos 50/50 con comprobante: cada gasto queda con monto, fecha y reparto.',
      ),
      (
        PhosphorIconsRegular.fileText,
        'Expediente en PDF con gastos y acuerdos para tu mediador o abogado (Plus IA).',
      ),
      (
        PhosphorIconsRegular.clockCounterClockwise,
        'Historial con fecha de gastos, acuerdos y mensajes, en un solo lugar.',
      ),
    ];
    return Column(
      key: const Key('paywall-benefits'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (icon, text) in items)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(icon, size: 18, color: cs.primary),
                ),
                AppSpacing.h8,
                Expanded(
                  child: Text(
                    text,
                    style: AppTypography.sans(
                      fontSize: AppTypography.label14,
                      color: cs.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildHero(ColorScheme cs) {
    final palette = AppTheme.of(context);
    Widget trustChip(IconData icon, String label) => Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: AppRadius.br12,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: cs.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTypography.sans(
              fontSize: AppTypography.caption12,
              fontWeight: FontWeight.w600,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: AppRadius.br24,
        border: Border.all(color: cs.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: palette.primarySoft,
                    borderRadius: AppRadius.br12,
                  ),
                  child: Text(
                    'COMIENZA GRATIS',
                    style: AppTypography.sans(
                      fontSize: AppTypography.caption12,
                      fontWeight: FontWeight.w700,
                      color: palette.primary,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                AppSpacing.v8,
                Text(
                  'Escribe sin pelear',
                  style: AppTypography.display(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                AppSpacing.v4,
                Text(
                  'Revisa el tono de cada mensaje antes de enviarlo y guarda un registro claro de lo que acuerdan.',
                  style: AppTypography.sans(
                    fontSize: AppTypography.label14,
                    color: cs.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                AppSpacing.v12,
                Wrap(
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s8,
                  children: [
                    trustChip(
                      PhosphorIconsRegular.calendarCheck,
                      'Cancela en Google Play',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodToggle(ColorScheme cs, {required int maxSavingsPct}) {
    Widget btn(String label, BillingPeriod period) {
      final active = _billingPeriod == period;
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          child: InkWell(
            borderRadius: AppRadius.br12,
            onTap: () {
              HapticFeedback.lightImpact();
              setState(() => _billingPeriod = period);
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s8,
                vertical: AppSpacing.s8,
              ),
              decoration: BoxDecoration(
                color: active ? cs.primary : Colors.transparent,
                borderRadius: AppRadius.br12,
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  fontWeight: FontWeight.w700,
                  color: active ? cs.onPrimary : cs.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final yearlyLabel = maxSavingsPct > 0
        ? 'Anual · ahorra hasta $maxSavingsPct%'
        : 'Anual';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: cs.outline.withValues(alpha: 0.5),
        borderRadius: AppRadius.br16,
      ),
      child: Row(
        children: [
          btn('Mensual', BillingPeriod.monthly),
          btn(yearlyLabel, BillingPeriod.yearly),
        ],
      ),
    );
  }

  Widget _buildPlanCard({
    required ColorScheme cs,
    required PlanType planType,
    required String title,
    required String? badgeText,
    required ResolvedPlanPrice monthlyPrice,
    required ResolvedPlanPrice yearlyPrice,
    required int aiQuota,
    required String aiQuotaLabel,
    required String? aiQuotaDescription,
    required List<String> features,
  }) {
    final isSelected = _planType == planType;
    final isYearly = _billingPeriod == BillingPeriod.yearly;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = AppTheme.of(context);
    final activePrice = isYearly ? yearlyPrice : monthlyPrice;
    final weekly = (activePrice.numericPrice * (isYearly ? 1 : 12) / 52)
        .round();
    final detail = isYearly ? '/ año' : '/ mes';
    final secondaryLine = isYearly
        ? buildAnnualExplanation(yearly: yearlyPrice, monthly: monthlyPrice)
        : 'Equivale a ≈ \$$weekly ${activePrice.currencyCode} por semana';
    final planIcon = planType == PlanType.plus
        ? PhosphorIconsRegular.sparkle
        : PhosphorIconsRegular.shieldCheck;

    return SelectionPop(
      selected: isSelected,
      child: Semantics(
        button: true,
        selected: isSelected,
        child: InkWell(
          borderRadius: AppRadius.br24,
          onTap: () {
            HapticFeedback.lightImpact();
            setState(() => _planType = planType);
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.all(AppSpacing.s16),
            decoration: BoxDecoration(
              color: isSelected
                  ? cs.primary.withValues(alpha: isDark ? 0.14 : 0.05)
                  : cs.surface,
              borderRadius: AppRadius.br24,
              border: Border.all(
                color: isSelected ? cs.primary : cs.outline,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? palette.primarySoft
                            : palette.surfaceMuted,
                        borderRadius: AppRadius.br12,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        planIcon,
                        size: 18,
                        color: isSelected
                            ? palette.primary
                            : cs.onSurfaceVariant,
                      ),
                    ),
                    AppSpacing.h12,
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.s8,
                        runSpacing: AppSpacing.s4,
                        children: [
                          Text(
                            title,
                            style: AppTypography.sans(
                              fontSize: AppTypography.body16,
                              fontWeight: FontWeight.w800,
                              color: cs.onSurface,
                            ),
                          ),
                          if (badgeText != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.s8,
                                vertical: AppSpacing.s4,
                              ),
                              decoration: BoxDecoration(
                                color: cs.primary,
                                borderRadius: AppRadius.br12,
                              ),
                              child: Text(
                                badgeText,
                                style: AppTypography.sans(
                                  fontSize: AppTypography.caption12,
                                  fontWeight: FontWeight.w800,
                                  color: cs.onPrimary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    AppSpacing.h8,
                    Icon(
                      isSelected
                          ? PhosphorIconsFill.radioButton
                          : PhosphorIconsRegular.circle,
                      color: isSelected ? cs.primary : cs.onSurfaceVariant,
                    ),
                  ],
                ),
                AppSpacing.v8,
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: AppSpacing.s8,
                  children: [
                    VerticalTickerText(
                      activePrice.displayPrice,
                      direction: isYearly ? 1 : -1,
                      style: AppTypography.mono(
                        fontSize: AppTypography.headline28,
                        fontWeight: FontWeight.w700,
                        color: cs.primary,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                      child: Text(
                        detail,
                        style: AppTypography.sans(
                          fontSize: AppTypography.label14,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  secondaryLine,
                  style: AppTypography.amount(
                    fontSize: AppTypography.caption12,
                    fontWeight: FontWeight.w600,
                    color: isYearly ? cs.primary : cs.secondary,
                    height: 1.35,
                  ),
                ),
                AppSpacing.v12,
                _buildAiQuotaMeter(
                  cs: cs,
                  quota: aiQuota,
                  label: aiQuotaLabel,
                  description: isSelected ? aiQuotaDescription : null,
                ),
                AppSpacing.v12,
                Divider(color: cs.outline, height: 1),
                AppSpacing.v12,
                ...features.map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          PhosphorIconsRegular.checkCircle,
                          size: 16,
                          color: cs.secondary,
                        ),
                        AppSpacing.h8,
                        Expanded(
                          child: Text(
                            f,
                            style: AppTypography.sans(
                              fontSize: AppTypography.caption12,
                              fontWeight: FontWeight.w500,
                              color: cs.onSurface,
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
        ),
      ),
    );
  }

  Widget _buildAiQuotaMeter({
    required ColorScheme cs,
    required int quota,
    required String label,
    required String? description,
  }) {
    final palette = AppTheme.of(context);
    final progress = (quota / 40.0).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: AppRadius.br16,
        border: Border.all(color: cs.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(PhosphorIconsRegular.sparkle, size: 16, color: cs.primary),
              AppSpacing.h8,
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.sans(
                    fontSize: AppTypography.caption12,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.v8,
          Semantics(
            label: 'Cupo de $quota consultas IA por familia al mes',
            child: ClipRRect(
              borderRadius: AppRadius.br12,
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: palette.primarySoft,
                valueColor: AlwaysStoppedAnimation<Color>(cs.primary),
              ),
            ),
          ),
          if (description != null) ...[
            AppSpacing.v8,
            Text(
              description,
              style: AppTypography.sans(
                fontSize: AppTypography.caption12,
                color: cs.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnnualHelpBanner(
    ColorScheme cs,
    ResolvedPlanPrice selectedYearly,
  ) {
    final palette = AppTheme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: palette.primarySoft,
        borderRadius: AppRadius.br16,
        border: Border.all(color: cs.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(PhosphorIconsRegular.info, size: 18, color: palette.primary),
          AppSpacing.h8,
          Expanded(
            child: Text(
              buildAnnualHelpText(selectedYearly),
              style: AppTypography.sans(
                fontSize: AppTypography.caption12,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeline(ColorScheme cs) {
    final palette = AppTheme.of(context);
    final steps = <(String, String, IconData)>[
      (
        'Hoy',
        'Empiezas gratis. No pagas nada ahora.',
        PhosphorIconsRegular.gift,
      ),
      (
        'Día 5',
        'Recordatorio antes de que termine tu prueba.',
        PhosphorIconsRegular.bell,
      ),
      (
        'Día 7',
        'Primer cobro: $_chargeLabel. Cancela antes desde Google Play.',
        PhosphorIconsRegular.calendarCheck,
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: AppRadius.br24,
        border: Border.all(color: cs.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Así funciona tu prueba',
            style: AppTypography.sans(
              fontSize: AppTypography.body16,
              fontWeight: FontWeight.w800,
              color: cs.onSurface,
            ),
          ),
          AppSpacing.v12,
          for (var i = 0; i < steps.length; i++)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 28,
                    child: Column(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: i == steps.length - 1
                                ? cs.primary
                                : palette.primarySoft,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            steps[i].$3,
                            size: 14,
                            color: i == steps.length - 1
                                ? cs.onPrimary
                                : palette.primary,
                          ),
                        ),
                        if (i < steps.length - 1)
                          Expanded(
                            child: Container(width: 2, color: cs.outline),
                          ),
                      ],
                    ),
                  ),
                  AppSpacing.h12,
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            steps[i].$1,
                            style: AppTypography.sans(
                              fontSize: AppTypography.label14,
                              fontWeight: FontWeight.w700,
                              color: cs.onSurface,
                            ),
                          ),
                          Text(
                            steps[i].$2,
                            style: AppTypography.sans(
                              fontSize: AppTypography.caption12,
                              color: cs.onSurfaceVariant,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNote(ColorScheme cs, IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: cs.onSurfaceVariant),
        AppSpacing.h8,
        Expanded(
          child: Text(
            text,
            style: AppTypography.sans(
              fontSize: AppTypography.caption12,
              color: cs.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
