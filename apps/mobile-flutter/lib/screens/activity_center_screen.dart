import '../theme/app_theme.dart';
import '../widgets/shimmer_loader.dart';
import 'dart:async';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/family_service.dart';

class ActivityCenterScreen extends StatefulWidget {
  const ActivityCenterScreen({super.key});

  @override
  State<ActivityCenterScreen> createState() => _ActivityCenterScreenState();
}

class _ActivityCenterScreenState extends State<ActivityCenterScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _items = [];
  String _selectedCategory = 'Todos';
  String? _childName;
  Timer? _autoRefreshTimer;

  static const List<String> _categories = [
    'Todos',
    'Finanzas',
    'Agenda',
    'Diario',
    'Salud',
    'Escolar',
  ];

  @override
  void initState() {
    super.initState();
    _load();
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (mounted) _silentLoad();
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _silentLoad() async {
    try {
      final items = await familyService.fetchActivity();
      if (!mounted) return;
      setState(() => _items = items);
    } catch (_) {}
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      familyService.fetchActivity(),
      familyService.fetchChildren(),
    ]);
    if (!mounted) return;
    final children = results[1];
    setState(() {
      _items = results[0];
      _childName = children.isNotEmpty
          ? children.first['displayName'] as String?
          : null;
      _isLoading = false;
    });
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return 'Reciente';
    try {
      final d = DateTime.parse(raw).toLocal();
      final hh = d.hour.toString().padLeft(2, '0');
      final mm = d.minute.toString().padLeft(2, '0');
      return '${d.day}/${d.month}/${d.year} $hh:$mm';
    } catch (_) {
      return raw;
    }
  }

  ({IconData icon, Color color, String title, String body, String category}) _describe(
    Map<String, dynamic> item,
  ) {
    final action = item['action'] as String? ?? '';
    final actor = item['actorName'] as String? ?? 'Miembro';
    final metadata = item['metadata'] as Map<String, dynamic>? ?? {};

    switch (action) {
      case 'expense.created':
        return (
          icon: Icons.receipt_long,
          color: AppTheme.primaryLight,
          title: 'Nuevo gasto registrado',
          body: _childName == null
              ? '$actor registró un gasto.'
              : '$actor registró un gasto para $_childName.',
          category: 'Finanzas',
        );
      case 'expense.settled':
      case 'expenses.settled_all':
        return (
          icon: Icons.verified,
          color: AppTheme.secondaryLight,
          title: 'Gastos liquidados',
          body: '$actor registró la liquidación de cuentas compartidas.',
          category: 'Finanzas',
        );
      case 'event.created':
        return (
          icon: Icons.event_available,
          color: const Color(0xFF825100),
          title: 'Evento en agenda',
          body: '$actor agendó una actividad en el calendario familiar.',
          category: 'Agenda',
        );
      case 'diary.post.created':
      case 'diary.created':
        return (
          icon: Icons.auto_stories,
          color: const Color(0xFFC2185B),
          title: 'Nuevo recuerdo en el diario',
          body: '$actor compartió un recuerdo especial.',
          category: 'Diario',
        );
      case 'chat.message.created':
      case 'message.created':
        return (
          icon: Icons.chat_bubble_outline,
          color: AppTheme.primaryLight,
          title: 'Mensaje familiar',
          body: '$actor envió un nuevo mensaje en el chat.',
          category: 'Todos',
        );
      case 'invite.created':
        return (
          icon: Icons.person_add_alt_1,
          color: const Color(0xFF006C49),
          title: 'Invitación creada',
          body: '$actor generó un código para vincular a otro adulto.',
          category: 'Todos',
        );
      case 'invite.accepted':
        return (
          icon: Icons.handshake,
          color: const Color(0xFF006C49),
          title: 'Invitación aceptada',
          body: '$actor se unió al equipo familiar.',
          category: 'Todos',
        );
      case 'child.created':
        return (
          icon: Icons.child_care,
          color: const Color(0xFF7C3AED),
          title: 'Perfil infantil registrado',
          body: '$actor vinculó el perfil del hijo/a.',
          category: 'Todos',
        );
      case 'medical.record.created':
        return (
          icon: Icons.medical_information,
          color: const Color(0xFFB3261E),
          title: 'Expediente médico',
          body: '${metadata['title'] ?? 'Registro de salud'} guardado por $actor.',
          category: 'Salud',
        );
      case 'medical.vaccine.created':
        return (
          icon: Icons.vaccines,
          color: const Color(0xFFB3261E),
          title: 'Vacuna aplicada',
          body: '${metadata['vaccineName'] ?? 'Vacuna'} registrada por $actor.',
          category: 'Salud',
        );
      case 'medical.allergy.created':
        return (
          icon: Icons.warning_amber_rounded,
          color: const Color(0xFFB3261E),
          title: 'Alergia registrada',
          body: '${metadata['name'] ?? 'Alergia'} registrada por $actor.',
          category: 'Salud',
        );
      case 'school.item.created':
        return (
          icon: Icons.school,
          color: AppTheme.primaryLight,
          title: 'Aviso escolar',
          body: '${metadata['title'] ?? 'Aviso escolar'} registrado por $actor.',
          category: 'Escolar',
        );
      case 'school.item.status_updated':
        return (
          icon: Icons.task_alt,
          color: AppTheme.primaryLight,
          title: 'Estado escolar',
          body: '$actor actualizó la tarea escolar a ${metadata['status'] ?? 'al día'}.',
          category: 'Escolar',
        );
      case 'legal.document.created':
        return (
          icon: Icons.gavel,
          color: const Color(0xFF7C3AED),
          title: 'Convenio o documento legal',
          body: '${metadata['title'] ?? 'Documento'} registrado por $actor.',
          category: 'Todos',
        );
      case 'file.uploaded':
        return (
          icon: Icons.attach_file,
          color: AppTheme.primaryLight,
          title: 'Archivo adjunto',
          body: '$actor subió un archivo al expediente familiar.',
          category: 'Todos',
        );
      default:
        return (
          icon: Icons.notifications,
          color: AppTheme.onSurfaceVariantLight,
          title: 'Novedad familiar',
          body: '$actor realizó una actualización familiar.',
          category: 'Todos',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = _selectedCategory == 'Todos'
        ? _items
        : _items.where((it) {
            final desc = _describe(it);
            return desc.category == _selectedCategory;
          }).toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight;
    final background = isDark ? AppTheme.backgroundDark : AppTheme.backgroundLight;
    final outline = isDark ? AppTheme.outlineDark : AppTheme.outlineLight;
    final onSurface = isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight;
    final onSurfaceVariant =
        isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight;
    final primary = isDark ? AppTheme.primaryDark : AppTheme.primaryLight;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Actividad Familiar',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
            onPressed: _load,
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Selector Horizontal de Categorías ──
          Container(
            height: 48,
            margin: const EdgeInsets.only(top: 8, bottom: 4),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final cat = _categories[idx];
                final isSelected = cat == _selectedCategory;
                return ChoiceChip(
                  label: Text(
                    cat,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? AppTheme.onColor(primary) : onSurfaceVariant,
                      fontSize: 14,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: primary,
                  backgroundColor: background,
                  showCheckmark: false,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.br24,
                    side: BorderSide(
                      color: isSelected ? primary : outline,
                    ),
                  ),
                  onSelected: (val) {
                    if (val) setState(() => _selectedCategory = cat);
                  },
                );
              },
            ),
          ),
          Divider(height: 1, color: outline),

          // ── Lista de Actividades ──
          Expanded(
            child: _isLoading
                ? const ShimmerList()
                : filteredItems.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.notifications_none,
                                size: 60,
                                color: outline,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _selectedCategory == 'Todos'
                                    ? 'Sin actividad todavía'
                                    : 'Sin actividad en $_selectedCategory',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Cuando alguien registre eventos, gastos o recuerdos en la familia, aparecerán aquí.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            16,
                            16,
                            MediaQuery.of(context).padding.bottom > 0
                                ? MediaQuery.of(context).padding.bottom + 24
                                : 24,
                          ),
                          itemCount: filteredItems.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final item = filteredItems[index];
                            final desc = _describe(item);
                            final actor = item['actorName'] as String? ?? 'Miembro';
                            final isSelf = authService.currentUser?.displayName != null &&
                                actor == authService.currentUser!.displayName;
                            final roleBadge = isSelf ? 'Tú' : null;

                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: surface,
                                borderRadius: AppRadius.br16,
                                border: Border.all(color: outline),
                                boxShadow: isDark
                                    ? null
                                    : const [
                                        BoxShadow(
                                          color: Colors.black12,
                                          blurRadius: 2,
                                          offset: Offset(0, 1),
                                        ),
                                      ],
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: desc.color.withAlpha(28),
                                      borderRadius: AppRadius.br12,
                                    ),
                                    child: Icon(desc.icon, color: desc.color, size: 22),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                desc.title,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 14,
                                                  color: onSurface,
                                                ),
                                              ),
                                            ),
                                            if (roleBadge != null)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: primary.withValues(alpha: 0.15),
                                                  borderRadius: AppRadius.br12,
                                                ),
                                                child: Text(
                                                  roleBadge,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: primary,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          desc.body,
                                          style: TextStyle(
                                            color: onSurfaceVariant,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              _formatDate(
                                                item['createdAt'] as String?,
                                              ),
                                              style: TextStyle(
                                                color: onSurfaceVariant,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            Text(
                                              actor,
                                              style: TextStyle(
                                                color: onSurfaceVariant,
                                                fontSize: 12,
                                                fontStyle: FontStyle.italic,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
