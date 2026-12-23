import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../widgets/app_motion.dart';

import '../theme/app_theme.dart';
import 'demo_store.dart';

/// Resultado de la hoja «Usa tus nombres».
sealed class DemoNamesResult {
  const DemoNamesResult();
}

class DemoNamesApply extends DemoNamesResult {
  const DemoNamesApply({
    required this.me,
    required this.other,
    required this.kids,
  });
  final String me;
  final String other;
  final List<String> kids;
}

class DemoNamesReset extends DemoNamesResult {
  const DemoNamesReset();
}

/// Texto de privacidad y de no migración (visible en la hoja).
const String kDemoPrivacyNote =
    'Los nombres y lo que captures en el demo se guardan solo en este '
    'teléfono; nada se envía ni se sincroniza. Al crear tu cuenta estos datos '
    'no se migran automáticamente.';

Future<DemoNamesResult?> showDemoNamesSheet(BuildContext context) {
  return showModalBottomSheet<DemoNamesResult>(sheetAnimationStyle: AppMotion.sheetStyle(context), 
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.r32)),
    ),
    builder: (_) => const DemoNamesSheet(),
  );
}

class DemoNamesSheet extends StatefulWidget {
  const DemoNamesSheet({super.key});

  @override
  State<DemoNamesSheet> createState() => _DemoNamesSheetState();
}

class _DemoNamesSheetState extends State<DemoNamesSheet> {
  late final TextEditingController _me;
  late final TextEditingController _other;
  late final List<TextEditingController> _kids;

  @override
  void initState() {
    super.initState();
    final s = DemoStore.instance;
    _me = TextEditingController(text: s.meName);
    _other = TextEditingController(text: s.otherName);
    _kids = [for (final k in s.children) TextEditingController(text: k)];
  }

  @override
  void dispose() {
    _me.dispose();
    _other.dispose();
    for (final c in _kids) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(
    TextEditingController c,
    String label, {
    Widget? trailing,
    Key? key,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: TextField(
        key: key,
        controller: c,
        maxLength: DemoLimits.maxNameLength,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          suffixIcon: trailing,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final store = DemoStore.instance;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.s24,
          AppSpacing.s8,
          AppSpacing.s24,
          AppSpacing.s24 + bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Usa tus nombres',
              textAlign: TextAlign.center,
              style: AppTypography.display(
                fontSize: AppTypography.title22,
                color: scheme.onSurface,
              ),
            ),
            AppSpacing.v8,
            Text(
              'Personaliza el demo con tu familia para familiarizarte con la '
              'app. Si prefieres, sigue con los nombres de ejemplo.',
              textAlign: TextAlign.center,
              style: AppTypography.sans(
                fontSize: AppTypography.body16,
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            AppSpacing.v16,
            _field(_me, 'Tu nombre', key: const Key('demo_name_me')),
            _field(
              _other,
              'Nombre del otro progenitor',
              key: const Key('demo_name_other'),
            ),
            for (var i = 0; i < _kids.length; i++)
              _field(
                _kids[i],
                _kids.length == 1 ? 'Nombre de tu hijo/a' : 'Hijo/a ${i + 1}',
                key: Key('demo_name_kid_$i'),
                trailing: _kids.length > 1
                    ? IconButton(
                        tooltip: 'Quitar hijo/a ${i + 1}',
                        icon: Icon(PhosphorIconsRegular.minusCircle),
                        onPressed: () => setState(() {
                          _kids.removeAt(i).dispose();
                        }),
                      )
                    : null,
              ),
            if (_kids.length < DemoLimits.maxChildren)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const Key('demo_add_kid'),
                  onPressed: () =>
                      setState(() => _kids.add(TextEditingController())),
                  icon: Icon(PhosphorIconsRegular.plus, size: 18),
                  label: const Text('Agregar hijo/a'),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                ),
              ),
            AppSpacing.v8,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  PhosphorIconsRegular.lockSimple,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                AppSpacing.h8,
                Expanded(
                  child: Text(
                    kDemoPrivacyNote,
                    key: const Key('demo_privacy_note'),
                    style: AppTypography.sans(
                      fontSize: AppTypography.label14,
                      color: scheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
            AppSpacing.v16,
            SizedBox(
              height: 56,
              child: ElevatedButton(
                key: const Key('demo_names_apply'),
                onPressed: () => Navigator.of(context).pop(
                  DemoNamesApply(
                    me: _me.text,
                    other: _other.text,
                    kids: [for (final c in _kids) c.text],
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                ),
                child: Text(
                  'Usar mis nombres',
                  style: AppTypography.sans(
                    fontWeight: FontWeight.w700,
                    color: scheme.onPrimary,
                  ),
                ),
              ),
            ),
            AppSpacing.v8,
            TextButton(
              key: const Key('demo_names_keep'),
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(
                store.isCustomized
                    ? 'Cerrar'
                    : 'Seguir con los nombres de ejemplo',
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            if (store.isCustomized || store.hasUserData)
              TextButton(
                key: const Key('demo_names_reset'),
                onPressed: () =>
                    Navigator.of(context).pop(const DemoNamesReset()),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                child: Text(
                  'Restablecer demo',
                  style: AppTypography.sans(
                    fontSize: AppTypography.label14,
                    fontWeight: FontWeight.w600,
                    color: scheme.error,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
