import 'package:flutter/material.dart';

import '../screens/activity_center_screen.dart';

void showFeatureSnackBar(
  BuildContext context, {
  String message = 'Funcion disponible proximamente.',
}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

void openActivityCenter(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const ActivityCenterScreen()));
}
