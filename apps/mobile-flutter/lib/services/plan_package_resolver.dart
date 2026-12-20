/// Resolución pura de un `planKey` interno al paquete real de RevenueCat.
///
/// Mapeo explícito verificado del offering:
/// - `essential` -> `$rc_monthly` (Esencial mensual)
/// - `essential_yearly` -> `essential_annual` (Esencial anual)
/// - `plus_monthly` -> `plus_monthly` (Plus IA mensual)
/// - `plus_yearly` -> `$rc_annual` (Plus IA anual)
///
/// La resolución explícita por `package.identifier` exacto tiene prioridad.
/// La heurística por subcadenas queda solo como respaldo cuando el ID explícito
/// no está presente en el offering.
library;

/// Identificadores exactos de paquete RevenueCat para cada plan interno.
const Map<String, String> explicitPlanPackageIds = <String, String>{
  'essential': r'$rc_monthly',
  'essential_yearly': 'essential_annual',
  'plus_monthly': 'plus_monthly',
  'plus_yearly': r'$rc_annual',
};

/// ID de paquete explícito del plan, o `null` si el plan no tiene mapeo.
String? explicitPackageIdForPlan(String planKey) =>
    explicitPlanPackageIds[planKey];

/// Indica si [packageIdentifier] coincide exactamente con el ID explícito.
bool isExplicitPackageForPlan(String planKey, String packageIdentifier) {
  final expected = explicitPlanPackageIds[planKey];
  return expected != null && packageIdentifier == expected;
}

/// Heurística de respaldo por subcadenas de `package.identifier` y
/// `storeProduct.identifier`. No debe usarse si el paquete explícito existe.
bool matchesPlanHeuristic({
  required String planKey,
  required String packageIdentifier,
  required String productIdentifier,
}) {
  final id = '$packageIdentifier $productIdentifier'.toLowerCase();

  bool isPlus() => id.contains('plus');
  bool isEssential() => id.contains('essential');
  bool isYearly() =>
      id.contains('year') || id.contains('annual') || id.contains('p1y');
  bool isMonthly() =>
      id.contains('month') || id.contains('monthly') || id.contains('p1m');

  switch (planKey) {
    case 'essential_yearly':
      return isEssential() && isYearly();
    case 'plus_yearly':
      return isPlus() && isYearly();
    case 'plus_monthly':
      return isPlus() && isMonthly();
    case 'essential':
    default:
      return isEssential() && isMonthly();
  }
}

/// Resuelve el índice del paquete que corresponde a [planKey].
///
/// Primero busca coincidencia explícita por `packageIdentifier` exacto; solo
/// si ningún paquete del offering tiene ese ID aplica la heurística de
/// subcadenas. Devuelve `null` si ningún paquete corresponde al plan.
int? resolvePlanPackageIndex({
  required String planKey,
  required List<({String packageIdentifier, String productIdentifier})>
      packages,
}) {
  final explicitId = explicitPackageIdForPlan(planKey);
  if (explicitId != null) {
    for (var i = 0; i < packages.length; i++) {
      if (packages[i].packageIdentifier == explicitId) {
        return i;
      }
    }
  }

  for (var i = 0; i < packages.length; i++) {
    final package = packages[i];
    if (matchesPlanHeuristic(
      planKey: planKey,
      packageIdentifier: package.packageIdentifier,
      productIdentifier: package.productIdentifier,
    )) {
      return i;
    }
  }
  return null;
}
