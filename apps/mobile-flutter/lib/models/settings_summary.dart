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

  /// Valores opcionales: solo se muestran los que la app conoce de verdad.
  final String? splitLabel;
  final String? themeLabel;
  final String? remindersLabel;

  const SettingsSummary({
    required this.familyName,
    required this.planLabel,
    required this.childNames,
    required this.memberCount,
    required this.invitePending,
    this.splitLabel,
    this.themeLabel,
    this.remindersLabel,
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
  int? splitPctA,
  bool? darkTheme,
  bool? custodyReminder,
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
    splitLabel: splitPctA == null ? null : splitPctLabel(splitPctA),
    themeLabel: darkTheme == null ? null : (darkTheme ? 'Oscuro' : 'Claro'),
    remindersLabel: custodyReminder == null
        ? null
        : (custodyReminder ? 'Activados' : 'Desactivados'),
  );
}

/// Reparto de gastos como "50/50" (99 se muestra como 100/0, igual que el
/// formulario de gasto).
String splitPctLabel(int pctA) =>
    pctA >= 99 ? '100/0' : '$pctA/${100 - pctA}';
