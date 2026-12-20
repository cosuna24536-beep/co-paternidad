import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/purchases_service.dart';
import '../theme/app_theme.dart';
import 'main_screen.dart';

/// Estados posibles de la pantalla real de confirmación de suscripción.
enum SubscriptionConfirmationPhase {
  verifying,
  active,
  cancelledConfirmed,
  unchanged,
  unverified,
}

/// Pantalla mostrada únicamente cuando RevenueCat confirmó un entitlement activo.
class SubscriptionConfirmationScreen extends StatefulWidget {
  final String planName;
  final String amountText;
  final String currencyCode;
  final String periodLabel;
  final String? managementUrl;
  final String? productId;
  final SubscriptionConfirmationPhase initialPhase;
  final DateTime? initialAccessEndsAt;
  final Future<bool> Function(Uri uri)? onOpenGooglePlay;
  final Future<SubscriptionVerificationResult> Function()? onVerifyStatus;
  final VoidCallback? onContinue;

  const SubscriptionConfirmationScreen({
    super.key,
    required this.planName,
    required this.amountText,
    required this.currencyCode,
    required this.periodLabel,
    this.managementUrl,
    this.productId,
    this.initialPhase = SubscriptionConfirmationPhase.active,
    this.initialAccessEndsAt,
    this.onOpenGooglePlay,
    this.onVerifyStatus,
    this.onContinue,
  });

  @override
  State<SubscriptionConfirmationScreen> createState() =>
      _SubscriptionConfirmationScreenState();
}

class _SubscriptionConfirmationScreenState
    extends State<SubscriptionConfirmationScreen> with WidgetsBindingObserver {
  late SubscriptionConfirmationPhase _phase;
  DateTime? _accessEndsAt;
  String? _managementUrl;
  bool _awaitingManagementReturn = false;

  static const List<String> _spanishMonths = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  @override
  void initState() {
    super.initState();
    _phase = widget.initialPhase;
    _accessEndsAt = widget.initialAccessEndsAt;
    _managementUrl = widget.managementUrl;
    if (_phase == SubscriptionConfirmationPhase.cancelledConfirmed &&
        _accessEndsAt == null) {
      _phase = SubscriptionConfirmationPhase.unverified;
    }
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _awaitingManagementReturn) {
      _awaitingManagementReturn = false;
      _verifyAfterManagement();
    }
  }

  Future<bool> _defaultOpenExternal(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  Future<void> _openGooglePlayManagement() async {
    HapticFeedback.lightImpact();
    final uri = purchasesService.buildGooglePlayManagementUri(
      managementUrl: _managementUrl,
      productId: widget.productId,
    );
    final opened = await (widget.onOpenGooglePlay != null
        ? widget.onOpenGooglePlay!(uri)
        : _defaultOpenExternal(uri));
    if (!mounted) return;
    if (opened) {
      _awaitingManagementReturn = true;
      setState(() => _phase = SubscriptionConfirmationPhase.verifying);
    } else {
      _awaitingManagementReturn = false;
      setState(() => _phase = SubscriptionConfirmationPhase.unverified);
    }
  }

  Future<void> _verifyAfterManagement() async {
    if (!mounted) return;
    setState(() => _phase = SubscriptionConfirmationPhase.verifying);
    final result = await (widget.onVerifyStatus != null
        ? widget.onVerifyStatus!()
        : purchasesService.verifySubscriptionAfterManagement());
    if (!mounted) return;

    _managementUrl = result.managementUrl ?? _managementUrl;
    switch (result.outcome) {
      case ManageReturnOutcome.cancelledConfirmed:
        if (result.accessEndsAt != null) {
          setState(() {
            _accessEndsAt = result.accessEndsAt;
            _phase = SubscriptionConfirmationPhase.cancelledConfirmed;
          });
        } else {
          setState(() => _phase = SubscriptionConfirmationPhase.unverified);
        }
      case ManageReturnOutcome.unchanged:
        setState(() => _phase = SubscriptionConfirmationPhase.unchanged);
      case ManageReturnOutcome.unverified:
        setState(() => _phase = SubscriptionConfirmationPhase.unverified);
    }
  }

  void _finishToApp() {
    if (widget.onContinue != null) {
      widget.onContinue!();
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainScreen()),
      (route) => false,
    );
  }

  String _formatSpanishDate(DateTime date) {
    final local = date.toLocal();
    final month = _spanishMonths[local.month - 1];
    return '${local.day} de $month de ${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemOverlayStyle(isDark),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _phase != SubscriptionConfirmationPhase.verifying) {
            _finishToApp();
          }
        },
        child: Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.s24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - (AppSpacing.s24 * 2),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.s24),
                          decoration: BoxDecoration(
                            color: cs.surface,
                            borderRadius: AppRadius.br24,
                            border: Border.all(color: cs.outline),
                          ),
                          child: _buildPhaseContent(context, cs),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhaseContent(BuildContext context, ColorScheme cs) {
    final palette = AppTheme.of(context);

    switch (_phase) {
      case SubscriptionConfirmationPhase.verifying:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: palette.primarySoft,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: cs.primary,
                  ),
                ),
              ),
            ),
            AppSpacing.v24,
            Text(
              'Estamos verificando tu suscripción con Google Play. '
              'Esto puede tardar unos momentos. No vuelvas a comprar…',
              textAlign: TextAlign.center,
              style: AppTypography.sans(
                fontSize: AppTypography.body16,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
                height: 1.45,
              ),
            ),
            AppSpacing.v24,
            TextButton(
              onPressed: _verifyAfterManagement,
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(
                'Verificar estado ahora',
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  fontWeight: FontWeight.w600,
                  color: cs.primary,
                ),
              ),
            ),
          ],
        );

      case SubscriptionConfirmationPhase.active:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _iconBadge(
              bgColor: palette.primarySoft,
              icon: PhosphorIconsFill.checkCircle,
              iconColor: cs.primary,
            ),
            AppSpacing.v24,
            Text(
              'Tu suscripción está activa',
              textAlign: TextAlign.center,
              style: AppTypography.display(
                fontSize: AppTypography.title22,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
            AppSpacing.v12,
            Text(
              'Google Play confirmó tu suscripción a ${widget.planName}. '
              'El importe es ${widget.amountText} ${widget.currencyCode} por ${widget.periodLabel}.',
              textAlign: TextAlign.center,
              style: AppTypography.sans(
                fontSize: AppTypography.body16,
                color: cs.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            AppSpacing.v24,
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _finishToApp,
                child: Text(
                  'Continuar',
                  style: AppTypography.sans(
                    fontSize: AppTypography.body16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            AppSpacing.v12,
            SizedBox(
              height: 52,
              child: TextButton(
                onPressed: _openGooglePlayManagement,
                child: Text(
                  'Administrar suscripción',
                  style: AppTypography.sans(
                    fontSize: AppTypography.body16,
                    fontWeight: FontWeight.w600,
                    color: cs.primary,
                  ),
                ),
              ),
            ),
            AppSpacing.v12,
            Text(
              'Puedes consultar la renovación, actualizar el método de pago o cancelar desde Google Play',
              textAlign: TextAlign.center,
              style: AppTypography.sans(
                fontSize: AppTypography.caption12,
                color: cs.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
        );

      case SubscriptionConfirmationPhase.cancelledConfirmed:
        final endDateText = _accessEndsAt != null
            ? _formatSpanishDate(_accessEndsAt!)
            : '';
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _iconBadge(
              bgColor: palette.primarySoft,
              icon: PhosphorIconsRegular.calendarCheck,
              iconColor: cs.primary,
            ),
            AppSpacing.v24,
            Text(
              'Cancelación confirmada',
              textAlign: TextAlign.center,
              style: AppTypography.display(
                fontSize: AppTypography.title22,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
            AppSpacing.v12,
            Text(
              'Tu suscripción no se renovará. El acceso a ${widget.planName} termina el $endDateText',
              textAlign: TextAlign.center,
              style: AppTypography.sans(
                fontSize: AppTypography.body16,
                color: cs.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            AppSpacing.v24,
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _finishToApp,
                child: Text(
                  'Cerrar',
                  style: AppTypography.sans(
                    fontSize: AppTypography.body16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        );

      case SubscriptionConfirmationPhase.unchanged:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _iconBadge(
              bgColor: palette.primarySoft,
              icon: PhosphorIconsRegular.info,
              iconColor: cs.primary,
            ),
            AppSpacing.v24,
            Text(
              'Sin cambios confirmados',
              textAlign: TextAlign.center,
              style: AppTypography.display(
                fontSize: AppTypography.title22,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
            AppSpacing.v12,
            Text(
              'No se confirmó ningún cambio en tu suscripción. Puedes volver a Google Play para revisarla.',
              textAlign: TextAlign.center,
              style: AppTypography.sans(
                fontSize: AppTypography.body16,
                color: cs.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            AppSpacing.v24,
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _openGooglePlayManagement,
                child: Text(
                  'Volver a Google Play',
                  style: AppTypography.sans(
                    fontSize: AppTypography.body16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            AppSpacing.v12,
            SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: _finishToApp,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: cs.outline),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                ),
                child: Text(
                  'Cerrar',
                  style: AppTypography.sans(
                    fontSize: AppTypography.body16,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
              ),
            ),
          ],
        );

      case SubscriptionConfirmationPhase.unverified:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _iconBadge(
              bgColor: palette.amberSoft,
              icon: PhosphorIconsRegular.warningCircle,
              iconColor: palette.amber,
            ),
            AppSpacing.v24,
            Text(
              'No pudimos confirmar el cambio',
              textAlign: TextAlign.center,
              style: AppTypography.display(
                fontSize: AppTypography.title22,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
            AppSpacing.v12,
            Text(
              'Revisa el estado de tu suscripción en Google Play. No podemos confirmar si se canceló todavía',
              textAlign: TextAlign.center,
              style: AppTypography.sans(
                fontSize: AppTypography.body16,
                color: cs.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            AppSpacing.v24,
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _openGooglePlayManagement,
                child: Text(
                  'Volver a Google Play',
                  style: AppTypography.sans(
                    fontSize: AppTypography.body16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            AppSpacing.v12,
            SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: _finishToApp,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: cs.outline),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                ),
                child: Text(
                  'Cerrar',
                  style: AppTypography.sans(
                    fontSize: AppTypography.body16,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
              ),
            ),
          ],
        );
    }
  }

  Widget _iconBadge({
    required Color bgColor,
    required IconData icon,
    required Color iconColor,
  }) {
    return Center(
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: bgColor,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 34, color: iconColor),
      ),
    );
  }
}
