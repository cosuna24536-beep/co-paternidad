import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/family_service.dart';
import '../services/haptic_feedback_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_input_dialog.dart';
import '../widgets/shimmer_loader.dart';
import '../widgets/request_swap_dialog.dart';
import '../widgets/custody_swap_card.dart';
import 'custody_history_screen.dart';
import 'custody_holidays_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  bool _isLoading = true;
  List<dynamic> _events = [];
  List<dynamic> _custodySwaps = [];
  List<Map<String, dynamic>> _holidays = [];
  Map<String, dynamic>? _custody;
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDay;
  Timer? _autoRefreshTimer;

  static const _weekDayNames = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  static const _monthNames = [
    'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
    'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
  ];

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();
    _loadEvents();
    // Auto-refresh pasivo en segundo plano optimizado para batería (60 segundos)
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (mounted) _silentReloadEvents();
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _silentReloadEvents() async {
    try {
      final results = await Future.wait([
        familyService.fetchEvents(),
        familyService.fetchCustodySwaps(),
        familyService.fetchCustodyHolidays(),
      ]);
      if (!mounted) return;
      setState(() {
        _events = results[0] as List<dynamic>? ?? [];
        _custodySwaps = results[1] as List<dynamic>? ?? [];
        _holidays = results[2] as List<Map<String, dynamic>>? ?? [];
      });
    } catch (_) {}
  }

  Future<void> _loadEvents() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        familyService.fetchEvents(),
        familyService.fetchCustody(),
        familyService.fetchCustodySwaps(),
        familyService.fetchCustodyHolidays(),
      ]);
      if (!mounted) return;
      final rawCustody = results[1] as Map<String, dynamic>?;
      setState(() {
        _events = results[0] as List<dynamic>? ?? [];
        _custody = (rawCustody?['arrangement'] as Map<String, dynamic>?) ?? rawCustody;
        _custodySwaps = results[2] as List<dynamic>? ?? [];
        _holidays = results[3] as List<Map<String, dynamic>>? ?? [];
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error cargando calendario: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<dynamic> _eventsForDay(DateTime day) {
    return _events.where((e) {
      try {
        final dateStr = e['eventDate'] as String? ?? e['date'] as String? ?? '';
        final d = DateTime.parse(dateStr);
        return d.year == day.year && d.month == day.month && d.day == day.day;
      } catch (_) {
        return false;
      }
    }).toList();
  }

  List<DateTime?> _buildMonthDays(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);
    // Monday = 1, so offset = weekday - 1 (Mon = 0 offset, Sun = 6 offset)
    final startOffset = (firstDay.weekday - 1) % 7;
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);

    final cells = <DateTime?>[];
    // Leading nulls
    for (int i = 0; i < startOffset; i++) {
      cells.add(null);
    }
    // Actual days
    for (int d = 1; d <= daysInMonth; d++) {
      cells.add(DateTime(month.year, month.month, d));
    }
    // Trailing nulls to complete the last week
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return cells;
  }

  void _prevMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1);
    });
  }

  void _goToToday() {
    setState(() {
      _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
      _selectedDay = DateTime.now();
    });
  }

  Future<void> _showMonthYearPicker() async {
    int tempYear = _focusedMonth.year;
    int tempMonth = _focusedMonth.month;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Ir a mes/año', style: TextStyle(fontWeight: FontWeight.bold)),
          contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Selector de año ──
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    tooltip: 'Año anterior',
                    onPressed: () => setDialogState(() => tempYear--),
                  ),
                  Text(
                    '$tempYear',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    tooltip: 'Año siguiente',
                    onPressed: () => setDialogState(() => tempYear++),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // ── Grid de 12 meses ──
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(12, (i) {
                  final month = i + 1;
                  final isSelected = month == tempMonth;
                  final isCurrentMonth = month == DateTime.now().month && tempYear == DateTime.now().year;
                  return GestureDetector(
                    onTap: () => setDialogState(() => tempMonth = month),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 64,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : isCurrentMonth
                                ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.12)
                                : (Theme.of(context).brightness == Brightness.dark
                                    ? const Color(0xFF1E293B)
                                    : Colors.grey.shade100),
                        borderRadius: BorderRadius.circular(8),
                        border: isCurrentMonth && !isSelected
                            ? Border.all(color: Theme.of(context).colorScheme.primary, width: 1)
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _monthNames[i].substring(0, 3),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected
                              ? (Theme.of(context).brightness == Brightness.dark
                                  ? const Color(0xFF090D16)
                                  : Colors.white)
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _focusedMonth = DateTime(tempYear, tempMonth);
                  // Si el mes/año coincide con el día seleccionado, mantenerlo; si no, deseleccionar
                  if (_selectedDay != null &&
                      (_selectedDay!.year != tempYear || _selectedDay!.month != tempMonth)) {
                    _selectedDay = null;
                  }
                });
                Navigator.pop(ctx);
              },
              child: const Text('Ir'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddEventDialog() async {
    final titleController = TextEditingController();
    final locationController = TextEditingController();
    DateTime eventDate = _selectedDay ?? DateTime.now();
    TimeOfDay? eventTime;
    List<Map<String, dynamic>> children = await familyService.fetchChildren();
    String? selectedChildId = children.isNotEmpty ? children.first['id'] as String? : null;

    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        bool isSubmitting = false;
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            final dateApiStr =
                '${eventDate.year}-${eventDate.month.toString().padLeft(2, '0')}-${eventDate.day.toString().padLeft(2, '0')}';
            final dateDisplayStr =
                '${eventDate.day.toString().padLeft(2, '0')}/${eventDate.month.toString().padLeft(2, '0')}/${eventDate.year}';
            final timeStr = eventTime != null
                ? '${eventTime!.hour.toString().padLeft(2, '0')}:${eventTime!.minute.toString().padLeft(2, '0')}'
                : 'Sin hora fija';

            return AlertDialog(
              scrollable: true,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('Nuevo Evento Familiar'),
              content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Título del evento',
                        hintText: 'Ej. Consulta con el pediatra',
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (children.isEmpty)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.person_add_outlined),
                        label: const Text('Agregar hijo/a para asociar'),
                        onPressed: () async {
                          final name = await showTextInputDialog(
                            context: dialogCtx,
                            title: 'Agregar hijo/a',
                            labelText: 'Nombre del hijo/a',
                            textCapitalization: TextCapitalization.words,
                          );
                          if (name != null && name.isNotEmpty) {
                            final id = await familyService.createChild(name);
                            if (id != null) {
                              final refreshed = await familyService.fetchChildren();
                              setDialogState(() {
                                children = refreshed;
                                selectedChildId = id;
                              });
                            }
                          }
                        },
                      )
                    else
                      DropdownButtonFormField<String>(
                        initialValue: selectedChildId,
                        decoration: const InputDecoration(
                          labelText: 'Asociado a',
                          border: OutlineInputBorder(),
                        ),
                        items: children.map((c) {
                          return DropdownMenuItem<String>(
                            value: c['id'] as String,
                            child: Text(c['displayName'] as String? ?? 'Hijo/a'),
                          );
                        }).toList(),
                        onChanged: (val) => setDialogState(() => selectedChildId = val),
                      ),
                    const SizedBox(height: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_today, color: Colors.blueAccent),
                      title: const Text('Fecha', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      subtitle: Text(dateDisplayStr, style: const TextStyle(fontWeight: FontWeight.bold)),
                      trailing: TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: dialogCtx,
                            initialDate: eventDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setDialogState(() => eventDate = picked);
                          }
                        },
                        child: const Text('Cambiar'),
                      ),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.access_time, color: Colors.orangeAccent),
                      title: const Text('Hora (opcional)', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      subtitle: Text(timeStr, style: const TextStyle(fontWeight: FontWeight.bold)),
                      trailing: TextButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: dialogCtx,
                            initialTime: eventTime ?? TimeOfDay.now(),
                          );
                          if (picked != null) {
                            setDialogState(() => eventTime = picked);
                          }
                        },
                        child: const Text('Elegir'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: locationController,
                      decoration: const InputDecoration(
                        labelText: 'Ubicación (opcional)',
                        hintText: 'Ej. Hospital Ángeles',
                      ),
                    ),
                  ],
                ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.pop(dialogCtx),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final title = titleController.text.trim();
                          if (title.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Ingresa un título para el evento.')),
                            );
                            return;
                          }
                          if (selectedChildId == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Asocia el evento a un hijo/a.')),
                            );
                            return;
                          }

                          setDialogState(() => isSubmitting = true);
                          final timeFormatted = eventTime != null
                              ? '${eventTime!.hour.toString().padLeft(2, '0')}:${eventTime!.minute.toString().padLeft(2, '0')}'
                              : null;

                          final success = await familyService.createEvent(
                            childId: selectedChildId!,
                            title: title,
                            date: dateApiStr,
                            time: timeFormatted,
                            location: locationController.text.trim().isNotEmpty
                                ? locationController.text.trim()
                                : null,
                          );

                          setDialogState(() => isSubmitting = false);

                          if (success) {
                            HapticFeedback.mediumImpact();
                            if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                            _loadEvents();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Evento agregado al calendario.')),
                              );
                            }
                          } else {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Error al crear el evento.')),
                              );
                            }
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _custodyArrangementLabel(String type) {
    switch (type) {
      case 'alternating_weeks': return 'Régimen: Semanas Alternas';
      case 'fixed_days': return 'Régimen: Días Fijos';
      case '5_2_2_5': return 'Régimen: 5-2-2-5';
      case 'custom': return 'Régimen: Personalizado';
      case 'flexible': return 'Régimen: Flexible';
      default: return 'Régimen Acordado';
    }
  }

  /// Returns true if `day` belongs to the proposer (parent A) based on the
  /// custody arrangement, null when the arrangement is non-deterministic.
  bool? _isParentADay(DateTime day) {
    final arr = _custody;
    if (arr == null || arr['status'] != 'active') return null;
    final type = (arr['arrangementType'] ?? arr['arrangement_type']) as String? ?? '';
    final config = arr['config'] as Map<String, dynamic>? ?? {};
    final myUserId = familyService.currentUserId;
    final parentAUserId = config['parent_a_user_id'] as String?;

    switch (type) {
      case 'alternating_weeks':
        final refStr = config['reference_date'] as String?;
        if (refStr == null) return null;
        try {
          final ref = DateTime.parse(refStr);
          final dayMidnight = DateTime(day.year, day.month, day.day);
          final refMidnight = DateTime(ref.year, ref.month, ref.day);
          final weeksSinceRef = dayMidnight.difference(refMidnight).inDays ~/ 7;
          final parentAHasThisWeek = weeksSinceRef % 2 == 0;
          if (parentAUserId == null) return parentAHasThisWeek;
          return parentAUserId == myUserId ? parentAHasThisWeek : !parentAHasThisWeek;
        } catch (_) {
          return null;
        }

      case '5_2_2_5':
        final refStr = config['reference_date'] as String?;
        if (refStr == null) return null;
        try {
          final ref = DateTime.parse(refStr);
          final dayMidnight = DateTime(day.year, day.month, day.day);
          final refMidnight = DateTime(ref.year, ref.month, ref.day);
          // Normalize negative differences
          final diff = ((dayMidnight.difference(refMidnight).inDays) % 14 + 14) % 14;
          // 5-2-2-5: 0-4=parentA, 5-6=parentB, 7-8=parentA, 9-13=parentB
          final isParentA = diff < 5 || (diff >= 7 && diff < 9);
          if (parentAUserId == null) return isParentA;
          return parentAUserId == myUserId ? isParentA : !isParentA;
        } catch (_) {
          return null;
        }

      case 'fixed_days':
        final parentADays = (config['parent_a_days'] as List<dynamic>?)
            ?.map((e) => e as int)
            .toList() ?? [];
        final weekday = day.weekday; // 1=Mon, 7=Sun
        final isParentA = parentADays.contains(weekday);
        if (parentAUserId == null) return isParentA;
        return parentAUserId == myUserId ? isParentA : !isParentA;

      default:
        return null;
    }
  }

  /// Returns a subtle editorial background tint for custody turn display, or null.
  Color? _custodyColorForDay(DateTime day, bool isDark) {
    final isMe = _isParentADay(day);
    if (isMe == null) return null;
    if (isMe) {
      return isDark
          ? const Color(0xFF2DD4BF).withValues(alpha: 0.11)
          : const Color(0xFF0F766E).withValues(alpha: 0.08);
    } else {
      return isDark
          ? const Color(0xFFF59E0B).withValues(alpha: 0.10)
          : const Color(0xFFB45309).withValues(alpha: 0.07);
    }
  }

  /// Returns the continuous custody ribbon accent color for the day.
  Color? _custodyRibbonColorForDay(DateTime day, bool isDark) {
    final isMe = _isParentADay(day);
    if (isMe == null) return null;
    if (isMe) {
      return isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E);
    } else {
      return isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309);
    }
  }

  Map<String, dynamic>? _getHolidayForDay(DateTime day) {
    final dayStr =
        '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    for (final h in _holidays) {
      final start = h['start_date'] as String?;
      final end = h['end_date'] as String?;
      if (start != null && end != null) {
        if (dayStr.compareTo(start) >= 0 && dayStr.compareTo(end) <= 0) {
          return h;
        }
      }
    }
    return null;
  }

  String _getCustodyTurnForDay(DateTime day) {
    final holiday = _getHolidayForDay(day);
    if (holiday != null) {
      final name = holiday['name'] ?? 'Período Especial';
      final assignedTo = holiday['assigned_to'] as String? ?? 'parentA';
      final who = (assignedTo == 'parentA') ? 'ti' : 'tu co-padre/madre';
      return '$who (Prioridad Festivo: $name)';
    }

    final isMe = _isParentADay(day);
    if (isMe == null) return 'acuerdo libre';
    return isMe ? 'ti' : 'tu co-padre/madre';
  }

  Future<void> _openRequestSwapDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => RequestSwapDialog(initialDate: _selectedDay),
    );
    if (result == true) {
      _loadEvents();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final today = DateTime.now();
    final cells = _buildMonthDays(_focusedMonth);
    final selectedEvents = _selectedDay != null ? _eventsForDay(_selectedDay!) : [];
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Agenda de Custodia',
          style: AppTheme.displaySerif(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _goToToday,
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.primary,
                backgroundColor: theme.colorScheme.primaryContainer.withValues(alpha: isDark ? 0.45 : 0.75),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: const Size(0, 34),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              icon: const Icon(Icons.today_outlined, size: 15),
              label: const Text(
                'Hoy',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Padding(
              padding: const EdgeInsets.all(16.0),
              child: ListView(
                physics: const NeverScrollableScrollPhysics(),
                children: const [
                  ShimmerListCard(),
                  ShimmerListCard(),
                  ShimmerListCard(),
                ],
              ),
            )
          : Column(
              children: [
                // ── Ficha Editorial de Régimen y Herramientas Legales ──
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark ? const Color(0xFF1F2A3D) : const Color(0xFFE4E0D8),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _custody != null && _custody!['status'] == 'active'
                                      ? _custodyArrangementLabel((_custody!['arrangementType'] ?? _custody!['arrangement_type']) as String? ?? '')
                                      : 'Sin régimen activo',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  'Hoy corresponde a ${_getCustodyTurnForDay(today) == 'ti' ? 'tu turno' : _getCustodyTurnForDay(today)}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF5A6577),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                              minimumSize: const Size(0, 34),
                              side: BorderSide(
                                color: isDark ? const Color(0xFF2B3B54) : const Color(0xFFD5CFC4),
                              ),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              _openRequestSwapDialog();
                            },
                            icon: Icon(Icons.swap_horiz_rounded, size: 14, color: theme.colorScheme.primary),
                            label: Text(
                              'Intercambio',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Divider(
                        height: 1,
                        color: isDark ? const Color(0xFF1F2A3D) : const Color(0xFFECE8E0),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () {
                                AppHaptics.selection();
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const CustodyHolidaysScreen()),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.wb_sunny_outlined,
                                      size: 14,
                                      color: isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Vacaciones y Festivos',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 16,
                            color: isDark ? const Color(0xFF1F2A3D) : const Color(0xFFE4E0D8),
                          ),
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () {
                                AppHaptics.selection();
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const CustodyHistoryScreen()),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.verified_user_outlined,
                                      size: 14,
                                      color: isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Bitácora Pericial',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ── Solicitudes de intercambio de custodia pendientes ──
                if (_custodySwaps.any((s) => s['status'] == 'pending')) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: _custodySwaps
                          .where((s) => s['status'] == 'pending')
                          .map((swap) => CustodySwapCard(
                                swap: swap as Map<String, dynamic>,
                                currentUserId: familyService.currentUserId,
                                onActionCompleted: _loadEvents,
                              ))
                          .toList(),
                    ),
                  ),
                ],

                // ── Contenedor del Calendario Mensual ──
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? const Color(0xFF1F2A3D) : const Color(0xFFE4E0D8),
                    ),
                  ),
                  child: Column(
                    children: [
                      // ── Cabecera mes/año con flechas ──
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: Row(
                          children: [
                            IconButton(
                              icon: Icon(Icons.chevron_left, color: theme.colorScheme.onSurface),
                              tooltip: 'Mes anterior',
                              onPressed: _prevMonth,
                              visualDensity: VisualDensity.compact,
                            ),
                            Expanded(
                              child: Semantics(
                                button: true,
                                label: 'Seleccionar mes y año. Actual: ${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                                excludeSemantics: true,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: _showMonthYearPicker,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 6),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                                          style: AppTheme.displaySerif(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          size: 18,
                                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF5A6577),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.chevron_right, color: theme.colorScheme.onSurface),
                              tooltip: 'Mes siguiente',
                              onPressed: _nextMonth,
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ),

                      // ── Nombres de días ──
                      Padding(
                        padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                        child: Row(
                          children: _weekDayNames.map((name) {
                            final isSun = name == 'Dom';
                            return Expanded(
                              child: Text(
                                name.toUpperCase(),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  letterSpacing: 0.6,
                                  fontWeight: FontWeight.w700,
                                  color: isSun
                                      ? (isDark ? const Color(0xFFF87171) : const Color(0xFFB42318))
                                      : (isDark ? const Color(0xFF64748B) : const Color(0xFF687385)),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),

                      // ── Grid del mes con Cintas de Custodia Continua ──
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: GridView.builder(
                          padding: EdgeInsets.zero,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: cells.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            childAspectRatio: 1.42,
                          ),
                          itemBuilder: (context, index) {
                            final day = cells[index];
                            if (day == null) return const SizedBox.shrink();

                            final isToday = day.year == today.year && day.month == today.month && day.day == today.day;
                            final isSelected = _selectedDay != null &&
                                day.year == _selectedDay!.year &&
                                day.month == _selectedDay!.month &&
                                day.day == _selectedDay!.day;
                            final dayEvents = _eventsForDay(day);
                            final hasEvents = dayEvents.isNotEmpty;
                            final isSunday = day.weekday == DateTime.sunday;
                            final isPast = day.isBefore(DateTime(today.year, today.month, today.day));
                            final holiday = _getHolidayForDay(day);
                            final isHoliday = holiday != null;
                            final turnLabel = _getCustodyTurnForDay(day);
                            final ribbonColor = isHoliday
                                ? const Color(0xFFF59E0B)
                                : _custodyRibbonColorForDay(day, isDark);

                            return Semantics(
                              button: true,
                              selected: isSelected,
                              label: '${day.day} de ${_monthNames[_focusedMonth.month - 1]}, '
                                  '${isToday ? "Hoy, " : ""}'
                                  'turno con $turnLabel'
                                  '${isHoliday ? ", período festivo" : ""}'
                                  '${hasEvents ? ", ${dayEvents.length} eventos" : ""}',
                              excludeSemantics: true,
                              child: GestureDetector(
                                onTap: () {
                                  AppHaptics.selection();
                                  setState(() => _selectedDay = day);
                                },
                                child: Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? theme.colorScheme.primary
                                        : isToday
                                            ? theme.colorScheme.primary.withValues(alpha: 0.14)
                                            : _custodyColorForDay(day, isDark),
                                    borderRadius: BorderRadius.circular(8),
                                    border: isToday && !isSelected
                                        ? Border.all(color: theme.colorScheme.primary, width: 1.4)
                                        : null,
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(7),
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              '${day.day}',
                                              style: AppTheme.monoFigures(
                                                fontSize: 13,
                                                fontWeight: isToday || isSelected ? FontWeight.w700 : FontWeight.w600,
                                                color: isSelected
                                                    ? theme.colorScheme.onPrimary
                                                    : isSunday
                                                        ? (isDark ? const Color(0xFFF87171) : const Color(0xFFB42318))
                                                        : isPast
                                                            ? (isDark ? const Color(0xFF94A3B8) : const Color(0xFF5A6577))
                                                            : theme.colorScheme.onSurface,
                                              ),
                                            ),
                                            if (hasEvents)
                                              Container(
                                                width: 4.5,
                                                height: 4.5,
                                                margin: const EdgeInsets.only(top: 2),
                                                decoration: BoxDecoration(
                                                  color: isSelected
                                                      ? theme.colorScheme.onPrimary
                                                      : theme.colorScheme.primary,
                                                  shape: BoxShape.circle,
                                                ),
                                              )
                                            else
                                              const SizedBox(height: 6.5),
                                          ],
                                        ),
                                        if (ribbonColor != null && !isSelected)
                                          Positioned(
                                            left: 0,
                                            right: 0,
                                            bottom: 0,
                                            child: Container(
                                              height: 3.5,
                                              color: ribbonColor,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      // ── Leyenda editorial de turnos ──
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                        child: Wrap(
                          spacing: 16,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          children: [
                            _buildLegendItem(
                              color: isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E),
                              borderColor: isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E),
                              label: 'Tu turno',
                              isDark: isDark,
                            ),
                            _buildLegendItem(
                              color: isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309),
                              borderColor: isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309),
                              label: 'Co-padre/madre',
                              isDark: isDark,
                            ),
                            _buildLegendItem(
                              color: theme.colorScheme.primary,
                              borderColor: theme.colorScheme.primary,
                              label: 'Con actividad',
                              isDark: isDark,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 6),

                // ── Inspector Interactivo del Día Seleccionado ──
                Expanded(
                  child: _selectedDay == null
                      ? const SizedBox.shrink()
                      : AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOutCubic,
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.06),
                                end: Offset.zero,
                              ).animate(anim),
                              child: child,
                            ),
                          ),
                          child: selectedEvents.isEmpty
                              ? SingleChildScrollView(
                                  key: ValueKey<String>(
                                    'empty_${_selectedDay!.year}_${_selectedDay!.month}_${_selectedDay!.day}',
                                  ),
                                  padding: EdgeInsets.fromLTRB(
                                    16,
                                    2,
                                    16,
                                    bottomInset > 0 ? bottomInset + 96 : 96,
                                  ),
                                  child: _buildInteractiveDayInspector(context, _selectedDay!, isDark),
                                )
                              : ListView.builder(
                                  key: ValueKey<String>(
                                    'list_${_selectedDay!.year}_${_selectedDay!.month}_${_selectedDay!.day}',
                                  ),
                                  padding: EdgeInsets.fromLTRB(
                                    16,
                                    8,
                                    16,
                                    bottomInset > 0 ? bottomInset + 115 : 115,
                                  ),
                                  itemCount: selectedEvents.length,
                                  itemBuilder: (context, index) {
                                    return _buildEventCard(selectedEvents[index], theme);
                                  },
                                ),
                        ),
                ),
              ],
            ),
      floatingActionButton: selectedEvents.isEmpty
          ? null
          : Padding(
              padding: EdgeInsets.only(bottom: bottomInset > 0 ? bottomInset + 72 : 76),
              child: FloatingActionButton.extended(
                heroTag: null,
                icon: const Icon(Icons.add),
                label: const Text('Nuevo Evento'),
                onPressed: _showAddEventDialog,
              ),
            ),
    );
  }

  Widget _buildInteractiveDayInspector(
    BuildContext context,
    DateTime day,
    bool isDark,
  ) {
    final theme = Theme.of(context);
    final isMyTurn = _isParentADay(day) ?? true;
    final turnColor = isMyTurn
        ? (isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E))
        : (isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309));
    final turnBg = isMyTurn
        ? (isDark ? const Color(0xFF0F2926) : const Color(0xFFCCFBF1))
        : (isDark ? const Color(0xFF2D1E12) : const Color(0xFFFEF3C7));
    const fullWeekDays = [
      'Lunes',
      'Martes',
      'Miércoles',
      'Jueves',
      'Viernes',
      'Sábado',
      'Domingo',
    ];
    final weekDayName = fullWeekDays[day.weekday - 1];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF1F2A3D) : const Color(0xFFE4E0D8),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: turnColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${day.day}',
                  style: AppTheme.monoFigures(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: turnColor,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$weekDayName ${day.day} de ${_monthNames[day.month - 1]}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Agenda despejada · Toca una plantilla o programa',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF5A6577),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: turnBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isMyTurn ? 'Tu turno' : 'Co-padre',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: turnColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Plantillas rápidas de 1 toque para ese día
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildQuickEventChip(
                  context,
                  icon: Icons.medical_services_outlined,
                  label: 'Cita médica',
                  onTap: _showAddEventDialog,
                ),
                const SizedBox(width: 8),
                _buildQuickEventChip(
                  context,
                  icon: Icons.school_outlined,
                  label: 'Acto escolar',
                  onTap: _showAddEventDialog,
                ),
                const SizedBox(width: 8),
                _buildQuickEventChip(
                  context,
                  icon: Icons.directions_car_outlined,
                  label: 'Entrega / Relevo',
                  onTap: _showAddEventDialog,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: FilledButton.icon(
                  onPressed: () {
                    AppHaptics.light();
                    _showAddEventDialog();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text(
                    'Programar Evento',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  onPressed: () {
                    AppHaptics.selection();
                    _openRequestSwapDialog();
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    side: BorderSide(
                      color: isDark ? const Color(0xFF2B3B54) : const Color(0xFFD5CFC4),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: Icon(Icons.swap_horiz_rounded, size: 15, color: turnColor),
                  label: Text(
                    'Cambiar día',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickEventChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF172030) : const Color(0xFFF3F1EB),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? const Color(0xFF25334A) : const Color(0xFFE2DDD3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: theme.colorScheme.primary),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required Color borderColor,
    required String label,
    required bool isDark,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 4,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF5A6577),
          ),
        ),
      ],
    );
  }

  Widget _buildEventCard(Map<String, dynamic> event, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    final title = event['title'] as String? ?? 'Evento';
    final time = event['eventTime'] ?? event['time'] ?? '';
    final location = event['location'] as String?;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border(left: BorderSide(color: theme.colorScheme.primary, width: 4)),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: CircleAvatar(
            backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
            child: Icon(Icons.event, color: theme.colorScheme.primary, size: 20),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (time.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(children: [
                  Icon(
                    Icons.access_time,
                    size: 13,
                    color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    time,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                    ),
                  ),
                ]),
              ],
              if (location != null && location.isNotEmpty) ...[
                const SizedBox(height: 2),
                Row(children: [
                  Icon(
                    Icons.location_on,
                    size: 13,
                    color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    location,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                    ),
                  ),
                ]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
