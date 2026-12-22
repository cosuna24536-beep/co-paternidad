import 'package:flutter/material.dart';
import 'app_state_panel.dart';
import 'state_view.dart' show AppStateKind;

/// Estado vacio de primer uso. Delegado al sistema unico [AppStatePanel]
/// (icono lineal oceano, sin ilustraciones); [illustration] se conserva solo
/// por compatibilidad de firma y ya no se dibuja.
class AppEmptyState extends StatelessWidget {
  final IconData icon;
  final String? illustration;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback? onAction;

  /// true: la accion se muestra como TextButton (no compite con el CTA de la pantalla).
  final bool secondaryAction;

  const AppEmptyState({
    super.key,
    required this.icon,
    this.illustration,
    required this.title,
    required this.message,
    required this.actionLabel,
    this.onAction,
    this.secondaryAction = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppStatePanel(
      kind: AppStateKind.firstUse,
      icon: icon,
      title: title,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      ctaStyle: secondaryAction ? StateCtaStyle.text : StateCtaStyle.elevated,
    );
  }
}
