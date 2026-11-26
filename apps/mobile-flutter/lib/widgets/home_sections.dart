import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';

class HomeSection {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const HomeSection({
    required this.icon,
    required this.label,
    required this.onTap,
  });
}

/// Atajos de Inicio a cada sección, en filas de cuatro.
class HomeSectionsGrid extends StatelessWidget {
  final List<HomeSection> sections;

  const HomeSectionsGrid({super.key, required this.sections});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.s8;
        // 0.5 de holgura para que el redondeo no baje el cuarto atajo de fila.
        final width = (constraints.maxWidth - 3 * gap - 0.5) / 4;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final s in sections)
              SizedBox(
                width: width,
                child: Semantics(
                  button: true,
                  label: s.label,
                  excludeSemantics: true,
                  onTap: s.onTap,
                  child: PressFeedback(
                    child: Material(
                      color: isDark
                          ? AppTheme.surfaceDark
                          : AppTheme.surfaceLight,
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.br16,
                        side: BorderSide(
                          color: isDark
                              ? AppTheme.outlineDark
                              : AppTheme.outlineLight,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: AppRadius.br16,
                        onTap: s.onTap,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s4,
                            vertical: AppSpacing.s12,
                          ),
                          child: Column(
                            children: [
                              Icon(
                                s.icon,
                                size: 24,
                                color: theme.colorScheme.primary,
                              ),
                              AppSpacing.v8,
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  s.label,
                                  maxLines: 1,
                                  style: AppTypography.sans(
                                    fontSize: AppTypography.caption12,
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
