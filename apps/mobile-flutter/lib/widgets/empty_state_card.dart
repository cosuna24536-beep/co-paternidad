import 'package:flutter/material.dart';
import 'app_state_panel.dart';
import 'state_view.dart' show AppStateKind;

/// Tarjeta de estado vacio. Delegada al sistema unico [AppStatePanel]: mismo
/// icono lineal, tamano y posicion en toda la app. [illustration],
/// [accentColor] e [isCompact] se conservan por compatibilidad de firma.
class EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String? illustration;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onActionPressed;
  final Color? accentColor;
  final bool isCompact;

  const EmptyStateCard({
    super.key,
    required this.icon,
    this.illustration,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onActionPressed,
    this.accentColor,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 4 : 16,
        vertical: isCompact ? 4 : 12,
      ),
      child: AppStatePanel(
        kind: AppStateKind.firstUse,
        icon: icon,
        title: title,
        message: description,
        actionLabel: actionLabel,
        onAction: onActionPressed,
      ),
    );
  }
}
