/// Estado de suscripción de la familia.
/// La verdad está en el servidor (`GET /families/:id` -> `subscription`).
class Subscription {
  final String status; // trialing | active | past_due | canceled | expired | none
  final DateTime? currentPeriodEndsAt;
  final List<String> entitlements;
  final String? store; // prototype | google_play | app_store | ...
  final String? planId;

  Subscription({
    required this.status,
    required this.currentPeriodEndsAt,
    required this.entitlements,
    required this.store,
    required this.planId,
  });

  factory Subscription.fromJson(Map<String, dynamic> json) {
    DateTime? ends;
    final raw = json['currentPeriodEndsAt'];
    if (raw is String && raw.isNotEmpty) {
      ends = DateTime.tryParse(raw);
    }
    return Subscription(
      status: (json['status'] ?? 'none').toString(),
      currentPeriodEndsAt: ends,
      entitlements: (json['entitlements'] is List)
          ? List<String>.from((json['entitlements'] as List).map((e) => e.toString()))
          : <String>[],
      store: json['store']?.toString(),
      planId: json['planId']?.toString(),
    );
  }

  bool get _periodValid =>
      currentPeriodEndsAt != null && currentPeriodEndsAt!.isAfter(DateTime.now());

  /// Acceso utilizable hoy. Coincide con la lógica del backend:
  /// trialing solo cuenta si el periodo no venció.
  bool get hasAccess {
    switch (status) {
      case 'active':
        return true;
      case 'trialing':
        return _periodValid;
      default:
        return false;
    }
  }

  bool get isTrialing => status == 'trialing';

  /// Debe pagar para continuar (prueba vencida o suscripción inactiva).
  bool get needsPayment => !hasAccess;

  /// Días restantes de prueba (0 si venció o no aplica).
  int get trialDaysLeft {
    if (!isTrialing || currentPeriodEndsAt == null) return 0;
    final diff = currentPeriodEndsAt!.difference(DateTime.now()).inHours / 24.0;
    return diff <= 0 ? 0 : diff.ceil();
  }
}
