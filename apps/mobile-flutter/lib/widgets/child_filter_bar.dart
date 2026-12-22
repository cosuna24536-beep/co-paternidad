import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import 'app_motion.dart';

/// Barra de filtro por hijo con datos reales de la familia.
/// Muestra "Todos" + cada hijo/a registrado con indicador animado (320 ms).
class ChildFilterBar extends StatelessWidget {
  final List<Map<String, dynamic>> children;
  final String? selectedChildId;
  final ValueChanged<String?> onSelected;
  final bool showAllOption;

  const ChildFilterBar({
    super.key,
    required this.children,
    required this.selectedChildId,
    required this.onSelected,
    this.showAllOption = true,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final palette = AppTheme.of(context);
    final reduced = AppMotion.reduced(context);

    final options = <({String? id, String label})>[
      if (showAllOption) (id: null, label: 'Todos'),
      for (final c in children)
        (
          id: c['id']?.toString(),
          label: (c['displayName'] ?? c['display_name'] ?? 'Hijo/a').toString(),
        ),
    ];

    final activeBg = isDark ? palette.accent : palette.primary;
    final activeFg = AppTheme.onColor(activeBg);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: AppRadius.br16,
        border: Border.all(color: palette.outline.withValues(alpha: 0.8)),
      ),
      child: ShaderMask(
        // Ley de Cierre: el borde derecho se desvanece e invita a deslizar.
        shaderCallback: (rect) => LinearGradient(
          colors: [
            Colors.white,
            Colors.white,
            Colors.white.withValues(alpha: options.length > 3 ? 0.15 : 1),
          ],
          stops: const [0, 0.88, 1],
        ).createShader(rect),
        blendMode: BlendMode.dstIn,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < options.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                _ChildFilterChip(
                  label: options[i].label,
                  isAll: options[i].id == null,
                  selected: selectedChildId == options[i].id,
                  activeBg: activeBg,
                  activeFg: activeFg,
                  inactiveFg: palette.onSurfaceVariant,
                  coralAccent: palette.coral,
                  duration: reduced ? AppMotion.reducedFade : AppMotion.screen,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onSelected(options[i].id);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ChildFilterChip extends StatelessWidget {
  final String label;
  final bool isAll;
  final bool selected;
  final Color activeBg;
  final Color activeFg;
  final Color inactiveFg;
  final Color coralAccent;
  final Duration duration;
  final VoidCallback onTap;

  const _ChildFilterChip({
    required this.label,
    required this.isAll,
    required this.selected,
    required this.activeBg,
    required this.activeFg,
    required this.inactiveFg,
    required this.coralAccent,
    required this.duration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final initial = label.trim().isNotEmpty
        ? label.trim()[0].toUpperCase()
        : 'H';
    return Semantics(
      button: true,
      selected: selected,
      label: isAll ? 'Filtrar: todos los hijos' : 'Filtrar por $label',
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.br12,
        child: AnimatedContainer(
          duration: duration,
          curve: AppMotion.easeEmphatic,
          constraints: const BoxConstraints(minHeight: 44, minWidth: 64),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? activeBg : Colors.transparent,
            borderRadius: AppRadius.br12,
          ),
          // La etiqueta del Semantics ya dice todo: inicial y nombre no se
          // anuncian de nuevo.
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isAll) ...[
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? activeFg.withValues(alpha: 0.2)
                          : coralAccent.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      initial,
                      style: AppTypography.display(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected ? activeFg : coralAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.sans(
                    fontSize: AppTypography.label14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? activeFg : inactiveFg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
