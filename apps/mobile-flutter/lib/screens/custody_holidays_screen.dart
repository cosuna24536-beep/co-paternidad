import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../widgets/app_illustration.dart';
import '../theme/app_theme.dart';
import 'package:flutter/material.dart';
import '../services/family_service.dart';
import '../services/haptic_feedback_service.dart';
import '../models/custody_calendar.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/shimmer_loader.dart';

class CustodyHolidaysScreen extends StatefulWidget {
  const CustodyHolidaysScreen({super.key});

  @override
  State<CustodyHolidaysScreen> createState() => _CustodyHolidaysScreenState();
}

class _CustodyHolidaysScreenState extends State<CustodyHolidaysScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _holidays = [];
  Map<String, dynamic>? _arrangement;
  String _myName = 'Yo';
  String _otherName = 'Co-padre';
  String? _otherId;

  @override
  void initState() {
    super.initState();
    _loadHolidays();
  }

  Future<void> _loadHolidays() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        familyService.fetchCustodyHolidays(),
        familyService.fetchCustody(),
        familyService.fetchMembers(),
      ]);
      final list = results[0] as List<Map<String, dynamic>>;
      final raw = results[1] as Map<String, dynamic>?;
      final members = (results[2] as List<Map<String, dynamic>>)
          .where((m) => m['isActive'] != false)
          .toList();
      if (!mounted) return;
      final me = familyService.currentUserId;
      String idOf(Map m) => (m['userId'] ?? m['id'] ?? '').toString();
      final mine = members.where((m) => idOf(m) == me);
      final others = members.where((m) => idOf(m) != me);
      setState(() {
        _arrangement = (raw?['arrangement'] as Map<String, dynamic>?) ?? raw;
        if (mine.isNotEmpty) _myName = (mine.first['displayName'] ?? 'Yo').toString();
        if (others.isNotEmpty) {
          _otherName = (others.first['displayName'] ?? 'Co-padre').toString();
          _otherId = idOf(others.first);
        }
        _holidays = list;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showAddHolidayDialog() async {
    AppHaptics.selection();
    final nameCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    DateTime startDate = DateTime.now().add(const Duration(days: 7));
    DateTime endDate = startDate.add(const Duration(days: 5));
    String assignedTo = 'user:${familyService.currentUserId}';
    final a = (_arrangement?['config'] as Map?)?['parent_a_user_id']?.toString();
    final aName = (a == null || a == familyService.currentUserId) ? _myName : _otherName;
    final bName = aName == _myName ? _otherName : _myName;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final startStr = '${startDate.day}/${startDate.month}/${startDate.year}';
          final endStr = '${endDate.day}/${endDate.month}/${endDate.year}';

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.tertiaryDark.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(PhosphorIconsRegular.umbrella, color: AppTheme.tertiaryDark, size: 20),
                ),
                const SizedBox(width: 8),
                Text(
                  'Período Especial',
                  style: AppTypography.sans(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Registra temporadas vacacionales o días festivos que tienen prioridad sobre el régimen ordinario.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del período',
                      hintText: 'Ej. Vacaciones de Verano, Navidad',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: startDate,
                              firstDate: DateTime.now().subtract(const Duration(days: 30)),
                              lastDate: DateTime.now().add(const Duration(days: 730)),
                            );
                            if (picked != null) {
                              setDialogState(() {
                                startDate = picked;
                                if (endDate.isBefore(startDate)) endDate = startDate;
                              });
                            }
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(labelText: 'Inicio', border: OutlineInputBorder()),
                            child: Text(startStr, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: endDate,
                              firstDate: startDate,
                              lastDate: DateTime.now().add(const Duration(days: 730)),
                            );
                            if (picked != null) {
                              setDialogState(() => endDate = picked);
                            }
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(labelText: 'Fin', border: OutlineInputBorder()),
                            child: Text(endStr, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: assignedTo,
                    decoration: const InputDecoration(labelText: 'Asignación de turno', border: OutlineInputBorder()),
                    isExpanded: true,
                    items: [
                      DropdownMenuItem(value: 'user:${familyService.currentUserId}', child: Text('Con $_myName')),
                      if (_otherId != null)
                        DropdownMenuItem(value: 'user:$_otherId', child: Text('Con $_otherName')),
                      DropdownMenuItem(
                        value: 'even_a_odd_b',
                        child: Text('Años pares: $aName / impares: $bName', overflow: TextOverflow.ellipsis),
                      ),
                      DropdownMenuItem(
                        value: 'even_b_odd_a',
                        child: Text('Años pares: $bName / impares: $aName', overflow: TextOverflow.ellipsis),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) setDialogState(() => assignedTo = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Notas o acuerdos (opcional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (nameCtrl.text.trim().isEmpty) return;
                  Navigator.of(ctx).pop(true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryLight,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      ),
    );

    if (result == true) {
      AppHaptics.light();
      final startApi = '${startDate.year}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}';
      final endApi = '${endDate.year}-${endDate.month.toString().padLeft(2, '0')}-${endDate.day.toString().padLeft(2, '0')}';

      try {
        await familyService.createCustodyHoliday(
          name: nameCtrl.text.trim(),
          startDate: startApi,
          endDate: endApi,
          assignedTo: assignedTo,
          notes: notesCtrl.text.trim().isNotEmpty ? notesCtrl.text.trim() : null,
        );
        AppHaptics.success();
        await _loadHolidays();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Período vacacional registrado con éxito'),
            backgroundColor: AppTheme.secondaryDark,
          ),
        );
      } catch (e) {
        AppHaptics.warning();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteHoliday(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar período'),
        content: const Text('¿Deseas eliminar este período especial de convivencia?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      AppHaptics.selection();
      try {
        await familyService.deleteCustodyHoliday(id);
        AppHaptics.success();
        await _loadHolidays();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Período eliminado')),
        );
      } catch (e) {
        AppHaptics.warning();
      }
    }
  }

  String _formatDateShort(String? str) {
    if (str == null) return '';
    try {
      final p = str.split('-');
      if (p.length == 3) {
        const m = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
        return '${int.parse(p[2])} ${m[int.parse(p[1]) - 1]} ${p[0]}';
      }
    } catch (_) {}
    return str;
  }

  String _assignmentLabel(Map<String, dynamic> h) => holidayAssignmentLabel(
        h,
        arrangement: _arrangement,
        myUserId: familyService.currentUserId,
        myName: _myName,
        otherName: _otherName,
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Vacaciones y Festivos',
          style: AppTypography.sans(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(PhosphorIconsRegular.arrowsClockwise),
            onPressed: _loadHolidays,
          ),
        ],
      ),
      body: _isLoading
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  ShimmerListCard(),
                  SizedBox(height: 12),
                  ShimmerListCard(),
                ],
              ),
            )
          : _holidays.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
                    child: EmptyStateCard(
                      icon: PhosphorIconsRegular.umbrella,
                      illustration: AppIllustrations.holidays,
                      title: 'Sin períodos vacacionales',
                      description: 'Agrega temporadas de vacaciones, Semana Santa o Navidad para definir turnos prioritarios de convivencia.',
                      actionLabel: 'Agregar Período Especial',
                      onActionPressed: _showAddHolidayDialog,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    16,
                    16,
                    80 + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: _holidays.length,
                  itemBuilder: (ctx, i) {
                    final item = _holidays[i];
                    final name = item['name'] as String? ?? 'Período';
                    final start = _formatDateShort(item['start_date'] as String?);
                    final end = _formatDateShort(item['end_date'] as String?);
                    final notes = item['notes'] as String?;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.surfaceDark : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.tertiaryDark.withValues(alpha: 0.3)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppTheme.tertiaryDark.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(PhosphorIconsRegular.umbrella, size: 18, color: AppTheme.tertiaryDark),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: AppTypography.sans(fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                    Text(
                                      '$start  al  $end',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(PhosphorIconsRegular.trash, size: 20, color: Colors.grey),
                                onPressed: () => _deleteHoliday(item['id']),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                            decoration: BoxDecoration(
                              color: isDark ? AppTheme.backgroundDark : AppTheme.tertiaryLight.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(PhosphorIconsRegular.userCircle, size: 15, color: AppTheme.tertiaryLight),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Asignación: ${_assignmentLabel(item)}',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.tertiaryLight),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (notes != null && notes.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Nota: "$notes"',
                              style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: isDark ? Colors.grey.shade300 : Colors.grey.shade700),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddHolidayDialog,
        backgroundColor: AppTheme.primaryLight,
        foregroundColor: Colors.white,
        icon: const Icon(PhosphorIconsRegular.plus),
        label: Text(
          'Nuevo Período',
          style: AppTypography.sans(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

