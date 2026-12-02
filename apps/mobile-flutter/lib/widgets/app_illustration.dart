import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/illustration_colors.dart';

/// Nombres de las escenas en `assets/illustrations/`.
abstract final class AppIllustrations {
  static const expenses = 'expenses';
  static const search = 'search';
  static const settlements = 'settlements';
  static const messages = 'messages';
  static const firstMessage = 'first_message';
  static const family = 'family';
  static const children = 'children';
  static const calendar = 'calendar';
  static const swaps = 'swaps';
  static const checkins = 'checkins';
  static const holidays = 'holidays';
  static const diary = 'diary';
  static const documents = 'documents';
  static const medical = 'medical';
  static const school = 'school';
  static const tasks = 'tasks';
  static const devices = 'devices';
  static const notifications = 'notifications';

  static const all = [
    expenses,
    search,
    settlements,
    messages,
    firstMessage,
    family,
    children,
    calendar,
    swaps,
    checkins,
    holidays,
    diary,
    documents,
    medical,
    school,
    tasks,
    devices,
    notifications,
  ];

  static const onboarding = [
    'onboarding/bienvenida',
    'onboarding/calendario_compartido',
    'onboarding/gastos_50_50',
    'onboarding/chat_sin_conflicto',
  ];

  static String path(String name) => 'assets/illustrations/$name.svg';
}

/// Ilustracion decorativa (sin semantica: la frase de al lado ya la explica).
class AppIllustration extends StatelessWidget {
  final String name;
  final double height;

  const AppIllustration(this.name, {super.key, this.height = 128});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SvgPicture(
      SvgAssetLoader(
        AppIllustrations.path(name),
        colorMapper: isDark ? const DarkIllustrationMapper() : null,
      ),
      height: height,
      width: double.infinity,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
  }
}
