import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../demo/demo_store.dart';
import '../theme/app_theme.dart';

/// Ultima lamina del onboarding: dos caminos claros. La tarjeta principal crea
/// la familia; la secundaria abre el demo local con una miniatura real de lo
/// que se vera (nombres de [DemoStore], editables en el demo).
class OnboardingPathCards extends StatelessWidget {
  final VoidCallback onCreateFamily;
  final VoidCallback onTryDemo;
  const OnboardingPathCards({
    super.key,
    required this.onCreateFamily,
    required this.onTryDemo,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          container: true,
          label: 'Comienza gratis. Crea el espacio de tu familia.',
          excludeSemantics: true,
          child: Material(
            color: palette.primary,
            borderRadius: AppRadius.br24,
            child: InkWell(
              key: const Key('onboarding-create-family'),
              borderRadius: AppRadius.br24,
              onTap: onCreateFamily,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Comienza gratis',
                            style: AppTypography.sans(
                              fontSize: AppTypography.body16,
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context).colorScheme.onPrimary,
                            ),
                          ),
                          AppSpacing.v4,
                          Text(
                            'Crea el espacio de tu familia e invita al otro progenitor.',
                            style: AppTypography.sans(
                              fontSize: AppTypography.label14,
                              height: 1.35,
                              color: Theme.of(context).colorScheme.onPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppSpacing.h12,
                    Icon(
                      PhosphorIconsRegular.arrowRight,
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AppSpacing.v12,
        Semantics(
          button: true,
          container: true,
          label:
              'Probar con mis nombres. Demo sin cuenta; tus datos no salen del teléfono.',
          excludeSemantics: true,
          child: Material(
            color: palette.surface,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.br24,
              side: BorderSide(color: palette.outline),
            ),
            child: InkWell(
              key: const Key('onboarding-demo-entry'),
              borderRadius: AppRadius.br24,
              onTap: onTryDemo,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Probar con mis nombres',
                      style: AppTypography.sans(
                        fontSize: AppTypography.body16,
                        fontWeight: FontWeight.w700,
                        color: palette.onSurface,
                      ),
                    ),
                    AppSpacing.v4,
                    Text(
                      'Sin cuenta. Tus datos no salen del teléfono.',
                      style: AppTypography.sans(
                        fontSize: AppTypography.label14,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                    AppSpacing.v12,
                    const DemoMiniPreview(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Miniatura del Inicio del demo con los nombres reales del [DemoStore]
/// (por defecto los de ejemplo; si el usuario ya los cambio, esos).
class DemoMiniPreview extends StatelessWidget {
  const DemoMiniPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    final store = DemoStore.instance;
    final first = store.meName.split(' ').first;
    final kids = store.children.take(3).join(' y ');
    return Container(
      key: const Key('demo-mini-preview'),
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: AppRadius.br12,
        border: Border.all(color: palette.outline),
      ),
      child: ExcludeSemantics(
        child: Row(
          children: [
            Icon(PhosphorIconsRegular.house, size: 20, color: palette.primary),
            AppSpacing.h8,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hola, $first',
                    key: const Key('demo-mini-greeting'),
                    style: AppTypography.sans(
                      fontSize: AppTypography.label14,
                      fontWeight: FontWeight.w700,
                      color: palette.onSurface,
                    ),
                  ),
                  Text(
                    kids.isEmpty
                        ? 'Custodia con ${store.otherName.split(' ').first}'
                        : '$kids · custodia con ${store.otherName.split(' ').first}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sans(
                      fontSize: AppTypography.caption12,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
