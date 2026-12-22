import 'subscription.dart';

/// Resumen de una mirada de Ajustes: familia, plan, hijos e invitacion.
class SettingsSummary {
  final String familyName;
  final String planLabel;
  final List<String> childNames;
  final int memberCount;

  /// Falta que se una el otro progenitor. Se deriva de los miembros reales:
  /// la API no lista invitaciones enviadas, asi que no se afirma que haya un
  /// codigo emitido, solo que el espacio aun tiene un progenitor.
  final bool invitePending;

  const SettingsSummary({
    required this.familyName,
    required this.planLabel,
    required this.childNames,
    required this.memberCount,
    required this.invitePending,
  });

  String get childrenLabel => switch (childNames.length) {
    0 => 'Sin hijos registrados',
    1 => childNames.first,
    _ => '${childNames.length} hijos: ${childNames.join(', ')}',
  };
}

SettingsSummary buildSettingsSummary({
  required String? familyName,
  required Subscription? subscription,
  required List<Map<String, dynamic>> children,
  required List<Map<String, dynamic>> members,
}) {
  final names = [
    for (final c in children)
      (c['displayName'] ?? c['name'] ?? 'Hijo/a').toString(),
  ];
  return SettingsSummary(
    familyName: (familyName == null || familyName.trim().isEmpty)
        ? 'Tu espacio familiar'
        : familyName.trim(),
    planLabel: subscription == null || !subscription.hasAccess
        ? 'Plan gratuito'
        : subscription.planDisplayName,
    childNames: names,
    memberCount: members.length,
    invitePending: members.length < 2,
  );
}
