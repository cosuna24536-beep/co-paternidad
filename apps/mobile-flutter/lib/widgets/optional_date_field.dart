import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'child_form_sheet.dart';

/// Campo de fecha opcional con selector nativo (sin escribir AAAA-MM-DD).
/// El valor se guarda como `DateTime`; use `formatYmd` para enviarlo.
class OptionalDateField extends StatelessWidget {
  const OptionalDateField({
    super.key,
    required this.label,
    required this.value,
    required this.firstDate,
    required this.lastDate,
    required this.onChanged,
  });

  final String label;
  final DateTime? value;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final now = DateTime.now();
        final d = await showDatePicker(
          context: context,
          initialDate: value ?? (now.isAfter(lastDate) ? lastDate : now),
          firstDate: firstDate,
          lastDate: lastDate,
        );
        if (d != null) onChanged(d);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: value == null
              ? const Icon(PhosphorIconsRegular.calendar, size: 18)
              : IconButton(
                  tooltip: 'Quitar fecha',
                  icon: const Icon(PhosphorIconsRegular.x, size: 18),
                  onPressed: () => onChanged(null),
                ),
        ),
        child: Text(value == null ? 'Elegir fecha' : formatDmy(value!)),
      ),
    );
  }
}
