import 'package:flutter/material.dart';

void showFeatureSnackBar(
  BuildContext context, {
  String message = 'Notificaciones próximamente.',
}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
