import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../models/message_topics.dart';
import '../theme/app_theme.dart';

/// Buscador + filtros por tema del chat. Reversible: "Todos" o tocar de nuevo
/// el tema activo vuelve a mostrar todo. No archiva ni borra nada.
class MessageFilterBar extends StatelessWidget {
  final MessageTopic? topic;
  final ValueChanged<MessageTopic?> onTopic;
  final TextEditingController searchController;
  final ValueChanged<String> onQuery;

  const MessageFilterBar({
    super.key,
    required this.topic,
    required this.onTopic,
    required this.searchController,
    required this.onQuery,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.of(context);
    return Column(
      key: const Key('message-filter-bar'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            AppSpacing.s8,
            AppSpacing.s16,
            AppSpacing.s8,
          ),
          child: TextField(
            key: const Key('message-search'),
            controller: searchController,
            onChanged: onQuery,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Buscar en los mensajes',
              prefixIcon: const Icon(PhosphorIconsRegular.magnifyingGlass),
              suffixIcon: searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Borrar búsqueda',
                      icon: const Icon(PhosphorIconsRegular.x),
                      onPressed: () {
                        searchController.clear();
                        onQuery('');
                      },
                    ),
              border: OutlineInputBorder(borderRadius: AppRadius.br12),
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
            children: [
              _chip(
                context,
                'Todos',
                topic == null,
                () => onTopic(null),
                palette,
              ),
              for (final t in MessageTopic.values)
                _chip(
                  context,
                  messageTopicLabel(t),
                  topic == t,
                  () => onTopic(topic == t ? null : t),
                  palette,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _chip(
    BuildContext context,
    String label,
    bool selected,
    VoidCallback onTap,
    dynamic palette,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.s8),
      child: Semantics(
        button: true,
        selected: selected,
        label: selected ? 'Tema $label, activo' : 'Tema $label',
        excludeSemantics: true,
        onTap: onTap,
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          showCheckmark: true,
          materialTapTargetSize: MaterialTapTargetSize.padded,
          onSelected: (_) {
            HapticFeedback.selectionClick();
            onTap();
          },
        ),
      ),
    );
  }
}
