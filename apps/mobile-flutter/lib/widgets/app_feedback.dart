import 'package:flutter/material.dart';

import '../screens/activity_center_screen.dart';
import 'app_notice.dart';

void showFeatureSnackBar(
  BuildContext context, {
  String message = 'Funcion disponible proximamente.',
}) {
  showAppToast(context, message);
}

void openActivityCenter(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const ActivityCenterScreen()));
}
