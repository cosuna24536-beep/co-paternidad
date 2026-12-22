import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Control de opciones visibles para listas CORTAS (menos de 5): chips en
/// lugar de un desplegable. Regla de control por cantidad de opciones:
/// - 2 a 4 opciones: [OptionChoice] (chips visibles, un toque).
/// - 5 a 7 opciones: chips con [Wrap] (ver categorias de gasto).
/// - 8 o mas, o lista larga: buscador + lista.
/// Toque minimo 44 px, anuncia seleccion a lectores de pantalla.
class OptionChoice<T> extends StatelessWidget {
  final String label;
  final List<OptionChoiceItem<T>> options;
  final T? value;
  final ValueChanged<T> onChanged;

  const OptionChoice({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s8),
            child: Text(
              label,
              style: AppTypography.sans(
                fontSize: AppTypography.label14,
                fontWeight: FontWeight.w600,
                color: cs.onSurfaceVariant,
              ),
            ),
          ),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final o in options)
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: ChoiceChip(
                    key: ValueKey('option-${o.value}'),
                    label: Text(
                      o.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    selected: o.value == value,
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    tooltip: o.label,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      onChanged(o.value);
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class OptionChoiceItem<T> {
  final T value;
  final String label;
  const OptionChoiceItem(this.value, this.label);
}
