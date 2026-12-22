import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../theme/app_theme.dart';
import 'state_view.dart' show AppStateKind;

/// Tipo de boton del CTA (compatibilidad con los componentes que lo envuelven).
enum StateCtaStyle { elevated, outlined, filled, text }

/// Sistema unico de estados (primer uso / sin resultados / error): icono
/// lineal oceano en circulo de 64 px, titulo, frase y un solo CTA. Mismo
/// tamano, espaciado y posicion en todas las pantallas; sin ilustraciones,
/// sin sombras y sin color nuevo (solo roles de la paleta oceano).
class AppStatePanel extends StatelessWidget {
  static const double iconFrame = 64;
  static const double iconSize = 28;

  final AppStateKind kind;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? icon;

  /// true: tarjeta con borde; false: contenido centrado sin marco.
  final bool framed;
  final StateCtaStyle ctaStyle;

  const AppStatePanel({
    super.key,
    required this.kind,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.icon,
    this.framed = true,
    this.ctaStyle = StateCtaStyle.elevated,
  });

  static IconData defaultIcon(AppStateKind k) => switch (k) {
    AppStateKind.firstUse => PhosphorIconsRegular.tray,
    AppStateKind.noResults => PhosphorIconsRegular.magnifyingGlass,
    AppStateKind.error => PhosphorIconsRegular.cloudSlash,
  };

  Widget _cta() {
    void tap() {
      HapticFeedback.selectionClick();
      onAction!();
    }

    final label = Text(actionLabel!);
    const size = Size(160, 48);
    return switch (ctaStyle) {
      StateCtaStyle.elevated => ElevatedButton(
        style: ElevatedButton.styleFrom(minimumSize: size),
        onPressed: tap,
        child: label,
      ),
      StateCtaStyle.outlined => OutlinedButton(
        style: OutlinedButton.styleFrom(minimumSize: size),
        onPressed: tap,
        child: label,
      ),
      StateCtaStyle.filled => FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: size),
        onPressed: tap,
        icon: const Icon(PhosphorIconsRegular.arrowClockwise),
        label: label,
      ),
      StateCtaStyle.text => TextButton(
        style: TextButton.styleFrom(minimumSize: size),
        onPressed: tap,
        child: label,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final isError = kind == AppStateKind.error;
    final iconColor = isError ? AppTheme.errorColor : palette.primary;
    final content = Padding(
      padding: const EdgeInsets.all(AppSpacing.s24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Container(
              key: const Key('state-icon-frame'),
              width: iconFrame,
              height: iconFrame,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.surfaceMuted,
                border: Border.all(color: palette.outline),
              ),
              child: Icon(
                icon ?? defaultIcon(kind),
                size: iconSize,
                color: iconColor,
              ),
            ),
          ),
          AppSpacing.v16,
          Semantics(
            header: true,
            liveRegion: kind != AppStateKind.firstUse,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.sans(
                fontSize: AppTypography.body16,
                fontWeight: FontWeight.w700,
                color: palette.onSurface,
              ),
            ),
          ),
          AppSpacing.v8,
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.sans(
              fontSize: AppTypography.label14,
              height: 1.4,
              color: palette.onSurfaceVariant,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            AppSpacing.v16,
            _cta(),
          ],
        ],
      ),
    );
    if (!framed) return Center(child: content);
    return Container(
      key: const Key('state-panel'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadius.br24,
        border: Border.all(color: palette.outline),
      ),
      child: content,
    );
  }
}
