import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../theme/app_theme.dart';
import 'app_state_panel.dart';

/// Variante de un estado sin contenido.
enum AppStateKind {
  /// Primer uso: todavia no hay nada.
  firstUse,

  /// Busqueda o filtro sin coincidencias (el contenido existe).
  noResults,

  /// Error recuperable (se puede reintentar).
  error,
}

/// Estado vacio/sin resultados/error reutilizable. Sin ilustracion festiva:
/// icono decorativo (fuera de semantics), titulo factual, una frase y UN CTA.
class AppStateView extends StatelessWidget {
  final AppStateKind kind;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? icon;

  const AppStateView({
    super.key,
    required this.kind,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.icon,
  });

  /// Busqueda/filtro sin resultados con CTA para quitar el filtro.
  const AppStateView.noResults({
    super.key,
    this.title = 'Sin resultados',
    required this.message,
    this.actionLabel = 'Quitar filtros',
    this.onAction,
  }) : kind = AppStateKind.noResults,
       icon = null;

  /// Error recuperable con CTA Reintentar.
  const AppStateView.error({
    super.key,
    this.title = 'No pudimos cargar',
    this.message =
        'Revisa tu conexión. Lo que ya tenías sigue guardado; puedes reintentar.',
    this.actionLabel = 'Reintentar',
    this.onAction,
  }) : kind = AppStateKind.error,
       icon = null;

  static IconData defaultIcon(AppStateKind k) =>
      AppStatePanel.defaultIcon(k);

  @override
  Widget build(BuildContext context) => AppStatePanel(
    kind: kind,
    title: title,
    message: message,
    actionLabel: actionLabel,
    onAction: onAction,
    icon: icon,
    framed: false,
    ctaStyle: StateCtaStyle.outlined,
  );
}

/// Estados transversales con color + icono + texto (nunca solo color).
enum StateTone { pending, overdue, error, disabled }

String stateToneLabel(StateTone t) => switch (t) {
  StateTone.pending => 'Pendiente',
  StateTone.overdue => 'Vencido',
  StateTone.error => 'Error',
  StateTone.disabled => 'No disponible',
};

IconData stateToneIcon(StateTone t) => switch (t) {
  StateTone.pending => PhosphorIconsRegular.clock,
  StateTone.overdue => PhosphorIconsRegular.warningCircle,
  StateTone.error => PhosphorIconsRegular.xCircle,
  StateTone.disabled => PhosphorIconsRegular.prohibit,
};

/// Color del token dentro de la paleta oceano ya existente.
Color stateToneColor(StateTone t, bool isDark) => switch (t) {
  StateTone.pending => isDark ? AppTheme.tertiaryDark : AppTheme.tertiaryLight,
  StateTone.overdue => AppTheme.errorColor,
  StateTone.error => AppTheme.errorColor,
  StateTone.disabled =>
    isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
};

/// Color de texto/icono del chip. En claro, "pendiente" usa el ambar oscuro
/// existente (warningTextLight) para cumplir AA 4.5:1; fondo y borde siguen
/// con [stateToneColor]. Oscuro sin cambios.
Color stateToneTextColor(StateTone t, bool isDark) =>
    (t == StateTone.pending && !isDark)
    ? AppTheme.warningTextLight
    : stateToneColor(t, isDark);

/// Chip de estado: icono + texto (+ detalle opcional) + color de apoyo.
class StateTokenChip extends StatelessWidget {
  final StateTone tone;

  /// Texto; si es null se usa la etiqueta estandar del tono.
  final String? label;

  const StateTokenChip({super.key, required this.tone, this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = stateToneColor(tone, isDark);
    final textColor = stateToneTextColor(tone, isDark);
    final text = label ?? stateToneLabel(tone);
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s8,
          vertical: AppSpacing.s4,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: AppRadius.br12,
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(stateToneIcon(tone), size: 14, color: textColor),
            AppSpacing.h4,
            Flexible(
              child: Text(
                text,
                style: AppTypography.sans(
                  fontSize: AppTypography.caption12,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
