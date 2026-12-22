import 'package:flutter/material.dart';
import 'app_state_panel.dart';
import 'state_view.dart' show AppStateKind;

/// Estado de error con botón Reintentar. No borra lo que el usuario ya tenía.
class ErrorRetryCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorRetryCard({
    super.key,
    required this.onRetry,
    this.message = 'No pudimos cargar la información. Revisa tu conexión e inténtalo de nuevo.',
  });

  @override
  Widget build(BuildContext context) => AppStatePanel(
    kind: AppStateKind.error,
    title: 'No pudimos cargar',
    message: message,
    actionLabel: 'Reintentar',
    onAction: onRetry,
    framed: false,
    ctaStyle: StateCtaStyle.filled,
  );
}
