import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../widgets/app_illustration.dart';
import '../widgets/empty_state_card.dart';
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
          icon: PhosphorIconsRegular.receipt,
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
          icon: PhosphorIconsFill.sealCheck,
          color: AppTheme.secondaryLight,
          title: 'Gastos liquidados',
          body: '$actor registró la liquidación de cuentas compartidas.',
          category: 'Finanzas',
        );
      case 'event.created':
        return (
          icon: PhosphorIconsRegular.calendarCheck,
          color: AppTheme.activityAmber,
          title: 'Evento en agenda',
          body: '$actor agendó una actividad en el calendario familiar.',
          category: 'Agenda',
        );
      case 'diary.post.created':
      case 'diary.created':
        return (
          icon: PhosphorIconsRegular.bookOpen,
          color: AppTheme.activityPink,
          title: 'Nuevo recuerdo en el diario',
          body: '$actor compartió un recuerdo especial.',
          category: 'Diario',
        );
      case 'chat.message.created':
      case 'message.created':
        return (
          icon: PhosphorIconsRegular.chatCircle,
          color: AppTheme.primaryLight,
          title: 'Mensaje familiar',
          body: '$actor envió un nuevo mensaje en el chat.',
          category: 'Todos',
        );
      case 'invite.created':
        return (
          icon: PhosphorIconsRegular.userPlus,
          color: AppTheme.activityGreen,
          title: 'Invitación creada',
          body: '$actor generó un código para vincular a otro adulto.',
          category: 'Todos',
        );
      case 'invite.accepted':
        return (
          icon: PhosphorIconsRegular.handshake,
          color: AppTheme.activityGreen,
          title: 'Invitación aceptada',
          body: '$actor se unió al equipo familiar.',
          category: 'Todos',
        );
      case 'child.created':
        return (
          icon: PhosphorIconsRegular.baby,
          color: AppTheme.aiAccent,
          title: 'Perfil infantil registrado',
          body: '$actor vinculó el perfil del hijo/a.',
          category: 'Todos',
        );
      case 'medical.record.created':
        return (
          icon: PhosphorIconsRegular.firstAidKit,
          color: AppTheme.activityRed,
          title: 'Expediente médico',
          body: '${metadata['title'] ?? 'Registro de salud'} guardado por $actor.',
          category: 'Salud',
        );
      case 'medical.vaccine.created':
        return (
          icon: PhosphorIconsRegular.syringe,
          color: AppTheme.activityRed,
          title: 'Vacuna aplicada',
          body: '${metadata['vaccineName'] ?? 'Vacuna'} registrada por $actor.',
          category: 'Salud',
        );
      case 'medical.allergy.created':
        return (
          icon: PhosphorIconsRegular.warning,
          color: AppTheme.activityRed,
          title: 'Alergia registrada',
          body: '${metadata['name'] ?? 'Alergia'} registrada por $actor.',
          category: 'Salud',
        );
      case 'school.item.created':
        return (
          icon: PhosphorIconsRegular.graduationCap,
          color: AppTheme.primaryLight,
          title: 'Aviso escolar',
          body: '${metadata['title'] ?? 'Aviso escolar'} registrado por $actor.',
          category: 'Escolar',
        );
      case 'school.item.status_updated':
        return (
          icon: PhosphorIconsRegular.checkCircle,
          color: AppTheme.primaryLight,
          title: 'Estado escolar',
          body: '$actor actualizó la tarea escolar a ${metadata['status'] ?? 'al día'}.',
          category: 'Escolar',
        );
      case 'legal.document.created':
        return (
          icon: PhosphorIconsRegular.scales,
          color: AppTheme.aiAccent,
          title: 'Convenio o documento legal',
          body: '${metadata['title'] ?? 'Documento'} registrado por $actor.',
          category: 'Todos',
        );
      case 'file.uploaded':
        return (
          icon: PhosphorIconsRegular.paperclip,
          color: AppTheme.primaryLight,
          title: 'Archivo adjunto',
          body: '$actor subió un archivo al expediente familiar.',
          category: 'Todos',
        );
      case 'family.created':
        return (
          icon: PhosphorIconsRegular.houseLine,
          color: AppTheme.primaryLight,
          title: 'Familia creada',
          body: '$actor creó el espacio familiar.',
          category: 'Todos',
        );
      case 'child.updated':
        return (
          icon: PhosphorIconsRegular.baby,
          color: AppTheme.aiAccent,
          title: 'Perfil infantil actualizado',
          body: '$actor actualizó los datos del perfil del hijo/a.',
          category: 'Todos',
        );
      case 'child.deactivated':
        return (
          icon: PhosphorIconsRegular.baby,
          color: AppTheme.onSurfaceVariantLight,
          title: 'Perfil infantil archivado',
          body: '$actor archivó el perfil del hijo/a.',
          category: 'Todos',
        );
      case 'member.role_updated':
        return (
          icon: PhosphorIconsRegular.userGear,
          color: AppTheme.primaryLight,
          title: 'Rol actualizado',
          body: '$actor actualizó el rol de un miembro del equipo.',
          category: 'Todos',
        );
      case 'member.deactivated':
        return (
          icon: PhosphorIconsRegular.userMinus,
          color: AppTheme.onSurfaceVariantLight,
          title: 'Miembro removido',
          body: '$actor removió a un miembro del equipo familiar.',
          category: 'Todos',
        );
      case 'event.occurrence_cancelled':
        return (
          icon: PhosphorIconsRegular.calendarX,
          color: AppTheme.activityAmber,
          title: 'Ocurrencia de evento cancelada',
          body: '$actor cancelo una fecha del evento en el calendario.',
          category: 'Agenda',
        );
      case 'event.cancelled':
        return (
          icon: PhosphorIconsRegular.calendarX,
          color: AppTheme.activityAmber,
          title: 'Evento cancelado',
          body: '$actor cancelo un evento del calendario familiar.',
          category: 'Agenda',
        );
      case 'expense.evidence_attached':
        return (
          icon: PhosphorIconsRegular.receipt,
          color: AppTheme.primaryLight,
          title: 'Comprobante adjuntado',
          body: '$actor adjunto un comprobante a un gasto.',
          category: 'Finanzas',
        );
      case 'expense.deleted':
        return (
          icon: PhosphorIconsRegular.receipt,
          color: AppTheme.onSurfaceVariantLight,
          title: 'Gasto eliminado',
          body: '$actor elimino un gasto registrado.',
          category: 'Finanzas',
        );
      case 'expense.receipt_requested':
        return (
          icon: PhosphorIconsRegular.receipt,
          color: AppTheme.primaryLight,
          title: 'Comprobante solicitado',
          body: '$actor solicito el comprobante de un gasto.',
          category: 'Finanzas',
        );
      case 'medical.growth.created':
        return (
          icon: PhosphorIconsRegular.ruler,
          color: AppTheme.activityRed,
          title: 'Medicion registrada',
          body: '${metadata['label'] ?? 'Medicion de crecimiento'} registrada por $actor.',
          category: 'Salud',
        );
      case 'medical.vaccine.deleted':
      case 'medical.allergy.deleted':
      case 'medical.record.deleted':
      case 'medical.growth.deleted':
        return (
          icon: PhosphorIconsRegular.firstAidKit,
          color: AppTheme.onSurfaceVariantLight,
          title: 'Registro de salud eliminado',
          body: '$actor elimino un registro del expediente medico.',
          category: 'Salud',
        );
      case 'school.item.deleted':
        return (
          icon: PhosphorIconsRegular.graduationCap,
          color: AppTheme.onSurfaceVariantLight,
          title: 'Aviso escolar eliminado',
          body: '$actor elimino un aviso escolar.',
          category: 'Escolar',
        );
      case 'legal.document.deleted':
        return (
          icon: PhosphorIconsRegular.scales,
          color: AppTheme.onSurfaceVariantLight,
          title: 'Documento legal eliminado',
          body: '$actor elimino un convenio o documento legal.',
          category: 'Todos',
        );
      case 'dossier.generated':
        return (
          icon: PhosphorIconsRegular.fileText,
          color: AppTheme.primaryLight,
          title: 'Expediente generado',
          body: '$actor genero un expediente para descarga.',
          category: 'Todos',
        );
      case 'chat.pinned':
        return (
          icon: PhosphorIconsRegular.pushPin,
          color: AppTheme.primaryLight,
          title: 'Mensaje fijado en el chat',
          body: '$actor fijo un mensaje en el chat familiar.',
          category: 'Todos',
        );
      case 'chat.unpinned':
        return (
          icon: PhosphorIconsRegular.pushPin,
          color: AppTheme.onSurfaceVariantLight,
          title: 'Mensaje desfijado del chat',
          body: '$actor quito el mensaje fijado del chat.',
          category: 'Todos',
        );
      case 'agreement.created':
        return (
          icon: PhosphorIconsRegular.handshake,
          color: AppTheme.activityGreen,
          title: 'Propuesta de acuerdo enviada',
          body: '$actor envio una propuesta de acuerdo.',
          category: 'Todos',
        );
      case 'agreement.accepted':
        return (
          icon: PhosphorIconsRegular.handshake,
          color: AppTheme.activityGreen,
          title: 'Acuerdo aceptado',
          body: '$actor acepto la propuesta de acuerdo.',
          category: 'Todos',
        );
      case 'agreement.rejected':
        return (
          icon: PhosphorIconsRegular.handshake,
          color: AppTheme.onSurfaceVariantLight,
          title: 'Acuerdo no aceptado',
          body: '$actor no acepto la propuesta de acuerdo.',
          category: 'Todos',
        );
      case 'custody_proposed':
        return (
          icon: PhosphorIconsRegular.calendarCheck,
          color: AppTheme.activityAmber,
          title: 'Propuesta de custodia enviada',
          body: '$actor propuso un regimen de custodia.',
          category: 'Agenda',
        );
      case 'custody_confirmed':
        return (
          icon: PhosphorIconsRegular.calendarCheck,
          color: AppTheme.activityGreen,
          title: 'Custodia confirmada',
          body: '$actor confirmo el regimen de custodia.',
          category: 'Agenda',
        );
      case 'custody_cancelled':
        return (
          icon: PhosphorIconsRegular.calendarX,
          color: AppTheme.onSurfaceVariantLight,
          title: 'Propuesta de custodia cancelada',
          body: '$actor cancelo la propuesta de regimen de custodia.',
          category: 'Agenda',
        );
      case 'custody_change_requested':
        return (
          icon: PhosphorIconsRegular.arrowsClockwise,
          color: AppTheme.activityAmber,
          title: 'Cambio de custodia solicitado',
          body: '$actor solicito un cambio en el regimen de custodia.',
          category: 'Agenda',
        );
      case 'custody_change_rejected':
        return (
          icon: PhosphorIconsRegular.arrowsClockwise,
          color: AppTheme.onSurfaceVariantLight,
          title: 'Cambio de custodia no aceptado',
          body: '$actor no acepto el cambio de custodia solicitado.',
          category: 'Agenda',
        );
      case 'custody_change_approved':
        return (
          icon: PhosphorIconsRegular.arrowsClockwise,
          color: AppTheme.activityGreen,
          title: 'Cambio de custodia aprobado',
          body: '$actor aprobo el cambio de custodia solicitado.',
          category: 'Agenda',
        );
      case 'custody_swap_requested':
        return (
          icon: PhosphorIconsRegular.arrowsLeftRight,
          color: AppTheme.activityAmber,
          title: 'Intercambio de dias solicitado',
          body: '$actor solicito un intercambio de dias de custodia.',
          category: 'Agenda',
        );
      case 'custody_swap_accepted':
        return (
          icon: PhosphorIconsRegular.arrowsLeftRight,
          color: AppTheme.activityGreen,
          title: 'Intercambio de dias aceptado',
          body: '$actor acepto el intercambio de dias de custodia.',
          category: 'Agenda',
        );
      case 'custody_swap_rejected':
        return (
          icon: PhosphorIconsRegular.arrowsLeftRight,
          color: AppTheme.onSurfaceVariantLight,
          title: 'Intercambio de dias no aceptado',
          body: '$actor no acepto el intercambio de dias de custodia.',
          category: 'Agenda',
        );
      case 'custody_swap_counter_proposed':
        return (
          icon: PhosphorIconsRegular.arrowsLeftRight,
          color: AppTheme.activityAmber,
          title: 'Contrapropuesta de intercambio',
          body: '$actor envio una contrapropuesta de intercambio de dias.',
          category: 'Agenda',
        );
      case 'custody_swap_cancelled':
        return (
          icon: PhosphorIconsRegular.arrowsLeftRight,
          color: AppTheme.onSurfaceVariantLight,
          title: 'Intercambio de dias cancelado',
          body: '$actor cancelo la solicitud de intercambio de dias.',
          category: 'Agenda',
        );
      case 'custody_checkin_settings_updated':
        return (
          icon: PhosphorIconsRegular.gear,
          color: AppTheme.primaryLight,
          title: 'Ajustes de cambio de custodia',
          body: '$actor actualizo los ajustes de confirmacion de cambio.',
          category: 'Agenda',
        );
      case 'custody_checkin_registered':
        return (
          icon: PhosphorIconsRegular.mapPin,
          color: AppTheme.activityAmber,
          title: 'Cambio de custodia registrado',
          body: '$actor registro el cambio de custodia.',
          category: 'Agenda',
        );
      case 'custody_checkin_confirmed':
        return (
          icon: PhosphorIconsRegular.mapPin,
          color: AppTheme.activityGreen,
          title: 'Cambio de custodia confirmado',
          body: '$actor confirmo el cambio de custodia.',
          category: 'Agenda',
        );
      case 'custody_holiday_created':
        return (
          icon: PhosphorIconsRegular.calendarPlus,
          color: AppTheme.activityAmber,
          title: 'Periodo vacacional agregado',
          body: '$actor agrego un periodo vacacional al calendario.',
          category: 'Agenda',
        );
      case 'custody_holiday_deleted':
        return (
          icon: PhosphorIconsRegular.calendarX,
          color: AppTheme.onSurfaceVariantLight,
          title: 'Periodo vacacional eliminado',
          body: '$actor elimino un periodo vacacional del calendario.',
          category: 'Agenda',
        );
      case 'task.created':
        return (
          icon: PhosphorIconsRegular.checkSquare,
          color: AppTheme.primaryLight,
          title: 'Tarea creada',
          body: '${metadata['title'] ?? 'Una tarea'} creada por $actor.',
          category: 'Todos',
        );
      case 'task.updated':
        return (
          icon: PhosphorIconsRegular.checkSquare,
          color: AppTheme.primaryLight,
          title: 'Tarea actualizada',
          body: '$actor actualizo una tarea familiar.',
          category: 'Todos',
        );
      case 'task.deleted':
        return (
          icon: PhosphorIconsRegular.checkSquare,
          color: AppTheme.onSurfaceVariantLight,
          title: 'Tarea eliminada',
          body: '$actor elimino una tarea familiar.',
          category: 'Todos',
        );
      default:
        return (
          icon: PhosphorIconsRegular.bell,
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
            icon: const Icon(PhosphorIconsRegular.arrowsClockwise),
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
                        child: SingleChildScrollView(
                          child: EmptyStateCard(
                            icon: PhosphorIconsRegular.bell,
                            illustration: AppIllustrations.notifications,
                            title: _selectedCategory == 'Todos'
                                ? 'Sin actividad todavía'
                                : 'Sin actividad en $_selectedCategory',
                            description:
                                'Cuando alguien registre eventos, gastos o recuerdos en la familia, aparecerán aquí.',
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
