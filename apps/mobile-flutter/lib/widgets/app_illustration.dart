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

  // Escenas a medida de Fase 2
  static const customHandover = 'custom/entrega_ninos';
  static const customTwoHomes = 'custom/dos_casas_calendario';
  static const customSplitExpenses = 'custom/gastos_50_50';
  static const customSettlement = 'custom/liquidacion';
  static const customCalmChat = 'custom/chat_sin_conflicto';
  static const customMedicalRecord = 'custom/expediente_medico';
  static const customGrowthLog = 'custom/bitacora_crecimiento';
  static const customPaywall = 'custom/paywall_planes';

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

  static const custom = [
    customHandover,
    customTwoHomes,
    customSplitExpenses,
    customSettlement,
    customCalmChat,
    customMedicalRecord,
    customGrowthLog,
    customPaywall,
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
  final double? width;

  const AppIllustration(
    this.name, {
    super.key,
    this.height = 128,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: SvgPicture(
        SvgAssetLoader(
          AppIllustrations.path(name),
          colorMapper: isDark ? const DarkIllustrationMapper() : null,
        ),
        height: height,
        width: width ?? double.infinity,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
    );
  }
}
