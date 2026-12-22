import 'package:purchases_flutter/purchases_flutter.dart';

/// Precio resuelto de un plan de suscripción (tienda RevenueCat o fallback local).
class ResolvedPlanPrice {
  final String planKey;
  final String displayPrice;
  final double numericPrice;
  final String currencyCode;
  final bool isFromStore;
  final Package? package;

  const ResolvedPlanPrice({
    required this.planKey,
    required this.displayPrice,
    required this.numericPrice,
    required this.currencyCode,
    required this.isFromStore,
    this.package,
  });

  static const Map<String, ({double numeric, String display, String currency})>
  _fallbackPrices = {
    'essential': (numeric: 69.0, display: '\$69 MXN', currency: 'MXN'),
    'essential_yearly': (numeric: 599.0, display: '\$599 MXN', currency: 'MXN'),
    'plus_monthly': (numeric: 119.0, display: '\$119 MXN', currency: 'MXN'),
    'plus_yearly': (numeric: 899.0, display: '\$899 MXN', currency: 'MXN'),
  };

  /// Construye un precio usando `storeProduct.priceString` si la tienda
  /// respondió; de lo contrario recurre al valor fallback de lista.
  factory ResolvedPlanPrice.fromPackageOrFallback(
    String planKey,
    Package? package,
  ) {
    final storePriceString = package?.storeProduct.priceString.trim() ?? '';
    if (package != null && storePriceString.isNotEmpty) {
      final rawCurrency = package.storeProduct.currencyCode.trim();
      final currency = rawCurrency.isNotEmpty ? rawCurrency : 'MXN';
      return ResolvedPlanPrice(
        planKey: planKey,
        displayPrice: storePriceString,
        numericPrice: package.storeProduct.price,
        currencyCode: currency,
        isFromStore: true,
        package: package,
      );
    }

    final fallback =
        _fallbackPrices[planKey] ?? _fallbackPrices['plus_yearly']!;
    return ResolvedPlanPrice(
      planKey: planKey,
      displayPrice: fallback.display,
      numericPrice: fallback.numeric,
      currencyCode: fallback.currency,
      isFromStore: false,
      package: package,
    );
  }

  /// Importe con moneda evitando duplicar el código de divisa (ej. `899 MXN`
  /// o `$899.00 MXN`).
  String get storeAmountWithCurrency {
    final upper = displayPrice.toUpperCase();
    final upperCode = currencyCode.toUpperCase();
    if (upper.contains(upperCode)) {
      return displayPrice;
    }
    return '$displayPrice $currencyCode';
  }

  /// Importe con moneda uniforme (`899 MXN` en fallback o el de tienda).
  String get amountWithCurrency {
    if (isFromStore) {
      return storeAmountWithCurrency;
    }
    return '${formatEsAmount(numericPrice)} $currencyCode';
  }

  /// Importe limpio para insertar en la plantilla
  /// `"El importe es $amountText $currencyCode por $periodLabel."`
  /// sin duplicar la moneda cuando `displayPrice` ya la incluye.
  String get amountForConfirmation {
    final trimmed = displayPrice.trim();
    final suffix = ' ${currencyCode.toUpperCase()}';
    if (trimmed.toUpperCase().endsWith(suffix)) {
      return trimmed.substring(0, trimmed.length - suffix.length).trim();
    }
    return trimmed;
  }
}

/// Formatea un número con 2 decimales y coma decimal (ej. `74,92`).
String formatEsDecimal(double value) {
  return value.toStringAsFixed(2).replaceAll('.', ',');
}

/// Formatea un monto entero sin decimales o con coma decimal si aplica.
String formatEsAmount(double value) {
  if ((value - value.roundToDouble()).abs() < 0.005) {
    return value.round().toString();
  }
  return formatEsDecimal(value);
}

/// Genera la explicación del equivalente mensual y el ahorro anual frente a
/// doce pagos mensuales usando precios reales o fallback.
String buildAnnualExplanation({
  required ResolvedPlanPrice yearly,
  required ResolvedPlanPrice monthly,
}) {
  final monthlyEquiv = yearly.numericPrice / 12.0;
  final twelveMonthly = monthly.numericPrice * 12.0;
  final savings = twelveMonthly - yearly.numericPrice;

  if (savings > 0) {
    return 'Equivale a ${formatEsDecimal(monthlyEquiv)} ${yearly.currencyCode} al mes · '
        'ahorro de ${formatEsAmount(savings)} ${yearly.currencyCode} frente a doce pagos mensuales';
  }
  return 'Equivale a ${formatEsDecimal(monthlyEquiv)} ${yearly.currencyCode} al mes';
}

/// Genera el texto informativo del cobro anual completo adaptando el importe
/// al de la tienda cuando está disponible.
String buildAnnualHelpText(ResolvedPlanPrice yearly) {
  final amountLabel = yearly.isFromStore
      ? yearly.storeAmountWithCurrency
      : '${formatEsAmount(yearly.numericPrice)} ${yearly.currencyCode}';
  return 'El importe de $amountLabel corresponde al año completo. '
      'El equivalente mensual es informativo; no es un cobro mensual.';
}

/// Calcula el porcentaje entero de ahorro del plan anual frente a 12 meses.
int computeSavingsPercent({
  required ResolvedPlanPrice yearly,
  required ResolvedPlanPrice monthly,
}) {
  if (monthly.numericPrice <= 0) return 0;
  return ((1 - yearly.numericPrice / (monthly.numericPrice * 12)) * 100)
      .round()
      .clamp(0, 99);
}

/// Texto de total para el boton del paywall: importe de tienda + periodo.
/// Devuelve null si el precio no viene de la tienda (carga o error): el boton
/// no muestra importe para no inventar un precio.
String? paywallCtaPriceLine(ResolvedPlanPrice price, {required bool yearly}) {
  if (!price.isFromStore) return null;
  final period = yearly ? 'año' : 'mes';
  return '7 días gratis, luego ${price.storeAmountWithCurrency} / $period';
}
