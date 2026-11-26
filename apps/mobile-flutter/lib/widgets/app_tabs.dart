import 'package:flutter/material.dart';
import 'app_motion.dart';

/// Controlador de pestañas superiores; con "reducir movimiento" el indicador
/// salta sin deslizarse.
class AppTabs extends StatelessWidget {
  final int length;
  final Widget child;

  const AppTabs({super.key, required this.length, required this.child});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: length,
    animationDuration: AppMotion.reduced(context) ? Duration.zero : null,
    child: child,
  );
}

/// Contenido de las pestañas. Con "reducir movimiento" no hay deslizamiento,
/// solo un fundido de 100 ms.
class AppTabView extends StatelessWidget {
  final List<Widget> children;

  const AppTabView({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    if (!AppMotion.reduced(context)) return TabBarView(children: children);
    final controller = DefaultTabController.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (_, _) => AnimatedSwitcher(
        duration: AppMotion.reducedFade,
        child: SizedBox.expand(
          key: ValueKey<int>(controller.index),
          child: children[controller.index],
        ),
      ),
    );
  }
}
