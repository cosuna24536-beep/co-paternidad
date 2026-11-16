import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/family_service.dart';
import '../services/haptic_feedback_service.dart';
import '../services/calendar_export_service.dart';
import '../widgets/app_input_dialog.dart';
import '../widgets/shimmer_loader.dart';
import '../widgets/error_retry_card.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/request_swap_dialog.dart';
import '../widgets/custody_swap_card.dart';
import '../widgets/calendar_export_bottom_sheet.dart';
import 'custody_history_screen.dart';
import 'custody_holidays_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/week_strip.dart';
import 'custody_setup_screen.dart';
import '../widgets/app_motion.dart';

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
  CalendarExportStatus _exportStatus = const CalendarExportStatus(state: CalendarSyncState.neverExported);
  bool _showHandoverProtocol = false;
  final Map<String, bool> _handoverItems = {
    'Medicamentos y dosis': true,
    'Uniformes y ropa de recambio': false,
    'Dispositivos y cargadores': false,
    'Credenciales o llaves': true,
  };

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

  Future<void> _checkExportStatus() async {
    try {
      final status = await CalendarExportService.checkStatus(
        events: _events,
        swaps: _custodySwaps,
      );
      if (mounted) setState(() => _exportStatus = status);
    } catch (_) {}
  }

  void _openCalendarExportSheet() {
    CalendarExportBottomSheet.show(
      context,
      events: _events,
      custody: _custody,
      holidays: _holidays,
      swaps: _custodySwaps,
      status: _exportStatus,
      onExportCompleted: () {
        _checkExportStatus();
      },
    );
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
      _checkExportStatus();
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
      _checkExportStatus();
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
                    style: AppTypography.mono(
                      fontSize: AppTypography.title22,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(ctx).colorScheme.onSurface,
                    ),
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
                        borderRadius: AppRadius.br12,
                        border: isCurrentMonth && !isSelected
                            ? Border.all(color: Theme.of(context).colorScheme.primary, width: 1)
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _monthNames[i].substring(0, 3),
                        style: TextStyle(
                          fontSize: 14,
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
              shape: RoundedRectangleBorder(borderRadius: AppRadius.br24),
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

  /// Returns a subtle background tint for custody turn display, or null.
  Color? _custodyColorForDay(DateTime day, bool isDark) {
    final isMe = _isParentADay(day);
    if (isMe == null) return null;
    if (isMe) {
      return isDark
          ? const Color(0xFF1D4ED8).withValues(alpha: 0.22)
          : const Color(0xFFDBEAFE);
    } else {
      return isDark
          ? AppTheme.secondaryDark.withValues(alpha: 0.18)
          : AppTheme.secondaryLight.withValues(alpha: 0.14);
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
          'Calendario',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        actions: [
          IconButton(
            icon: Badge(
              isLabelVisible: _exportStatus.state == CalendarSyncState.hasPendingUpdates,
              backgroundColor: const Color(0xFFF59E0B),
              smallSize: 8,
              child: Icon(
                _exportStatus.state == CalendarSyncState.hasPendingUpdates
                    ? Icons.sync_rounded
                    : Icons.phone_android_rounded,
                color: _exportStatus.state == CalendarSyncState.hasPendingUpdates
                    ? const Color(0xFFF59E0B)
                    : theme.colorScheme.primary,
              ),
            ),
            tooltip: _exportStatus.state == CalendarSyncState.hasPendingUpdates
                ? 'Actualizar agenda en el móvil'
                : 'Pasar al calendario del móvil',
            onPressed: () {
              AppHaptics.selection();
              _openCalendarExportSheet();
            },
          ),
          IconButton(
            icon: Icon(Icons.today, color: theme.colorScheme.onSurface),
            tooltip: 'Hoy',
            onPressed: _goToToday,
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: theme.colorScheme.onSurface),
            tooltip: 'Más opciones',
            onSelected: (val) {
              AppHaptics.selection();
              switch (val) {
                case 'holidays':
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CustodyHolidaysScreen()),
                  );
                  break;
                case 'history':
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CustodyHistoryScreen()),
                  );
                  break;
                case 'swap':
                  _openRequestSwapDialog();
                  break;
                case 'refresh':
                  _loadEvents();
                  break;
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: 'holidays',
                child: Row(
                  children: [
                    Icon(Icons.beach_access_rounded, color: Color(0xFFF59E0B), size: 20),
                    SizedBox(width: 12),
                    Text('Vacaciones y Festivos'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'history',
                child: Row(
                  children: [
                    Icon(Icons.history_edu_rounded, color: Color(0xFF10B981), size: 20),
                    SizedBox(width: 12),
                    Text('Bitácora y Reporte Legal'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'swap',
                child: Row(
                  children: [
                    Icon(Icons.swap_horiz_rounded, color: Color(0xFF3B82F6), size: 20),
                    SizedBox(width: 12),
                    Text('Solicitar cambio de día'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'refresh',
                child: Row(
                  children: [
                    Icon(Icons.refresh_rounded, size: 20),
                    SizedBox(width: 12),
                    Text('Recargar agenda'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: ListView(
                physics: const NeverScrollableScrollPhysics(),
                children: const [
                  ShimmerListCard(),
                  ShimmerListCard(),
                  ShimmerListCard(),
                ],
              ),
            )
          : (familyService.failedFetches.contains('events') && _events.isEmpty)
          ? ErrorRetryCard(onRetry: _loadEvents)
          : RefreshIndicator(
              onRefresh: _loadEvents,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(
                  bottom: bottomInset > 0 ? bottomInset + 132 : 132,
                ),
                child: Column(
                  children: staggerAll([
                // ── Solicitudes de intercambio de custodia pendientes ──
                if (_custodySwaps.any((s) => s['status'] == 'pending')) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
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

                // ── Banner interactivo de actualización de calendario en Android ──
                if (_exportStatus.state == CalendarSyncState.hasPendingUpdates)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      AppHaptics.selection();
                      _openCalendarExportSheet();
                    },
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF451A03).withValues(alpha: 0.6)
                            : const Color(0xFFFEF3C7),
                        borderRadius: AppRadius.br16,
                        border: Border.all(
                          color: const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.4 : 0.8),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.sync_rounded, size: 16, color: Color(0xFFD97706)),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cambios recientes en tu agenda',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Toca aquí para actualizar los turnos en tu teléfono',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFFB45309),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD97706),
                              borderRadius: AppRadius.br12,
                            ),
                            child: const Text(
                              'Actualizar',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // ── Tarjeta unificada de Calendario (Mockup preview_mejoras_frontend.html) ──
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1C1E22) : Colors.white,
                    borderRadius: AppRadius.br24,
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF2B303A)
                          : const Color(0xFFE5E7EB),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Fila Régimen + Cambiar
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF242830)
                                      : const Color(0xFFF1F5F9),
                                  borderRadius: AppRadius.br12,
                                  border: Border.all(
                                    color: isDark ? const Color(0xFF2B303A) : const Color(0xFFE5E7EB),
                                  ),
                                ),
                                child: Text(
                                  '🔄 ${_custody != null && _custody!['status'] == 'active' ? _custodyArrangementLabel((_custody!['arrangementType'] ?? _custody!['arrangement_type']) as String? ?? '') : 'Régimen 50/50'} · Turno actual: ${_getCustodyTurnForDay(today) == 'ti' ? 'Contigo' : _getCustodyTurnForDay(today)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? const Color(0xFFF1F5F9)
                                        : const Color(0xFF1D4ED8),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                HapticFeedback.lightImpact();
                                _openRequestSwapDialog();
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                child: Text(
                                  'Cambiar',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? const Color(0xFF60A5FA)
                                        : const Color(0xFF2563EB),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Cabecera mes/año con flechas
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            IconButton(
                              icon: Icon(Icons.chevron_left, color: theme.colorScheme.onSurface),
                              tooltip: 'Mes anterior',
                              onPressed: _prevMonth,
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
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(
                                          Icons.arrow_drop_down,
                                          color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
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
                            ),
                          ],
                        ),
                      ),

                      // Nombres de días
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: _weekDayNames.map((name) {
                            final isSun = name == 'Dom';
                            return Expanded(
                              child: Text(
                                name,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isSun
                                      ? (isDark ? const Color(0xFFF87171) : const Color(0xFFB42318))
                                      : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF5A6678)),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),

                      // Grid del mes
                      GridView.builder(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: cells.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          childAspectRatio: 1.36,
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
                          final isMyTurn = _isParentADay(day);
                          final turnLabel = _getCustodyTurnForDay(day);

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
                                margin: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? theme.colorScheme.primary
                                      : isToday
                                          ? theme.colorScheme.primary.withValues(alpha: 0.14)
                                          : isHoliday
                                              ? const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.3 : 0.2)
                                              : _custodyColorForDay(day, isDark),
                                  shape: BoxShape.circle,
                                  border: isHoliday && !isSelected
                                      ? Border.all(color: const Color(0xFFF59E0B), width: 1.4)
                                      : (!isSelected && isMyTurn == false
                                          ? Border.all(
                                              color: isDark
                                                  ? AppTheme.secondaryDark.withValues(alpha: 0.35)
                                                  : AppTheme.secondaryLight.withValues(alpha: 0.28),
                                              width: 1,
                                            )
                                          : null),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                      Text(
                                        '${day.day}',
                                        style: AppTypography.mono(
                                          fontSize: AppTypography.label14,
                                          fontWeight: isToday || isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w400,
                                          color: isSelected
                                              ? theme.colorScheme.onPrimary
                                              : isSunday
                                                  ? (isDark
                                                      ? const Color(0xFFF87171)
                                                      : const Color(0xFFB42318))
                                                  : isPast
                                                      ? (isDark
                                                          ? AppTheme.onSurfaceVariantDark
                                                          : AppTheme.onSurfaceVariantLight)
                                                      : theme.colorScheme.onSurface,
                                        ),
                                      ),
                                    if (hasEvents)
                                      Container(
                                        width: 4,
                                        height: 4,
                                        margin: const EdgeInsets.only(top: 4),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? theme.colorScheme.onPrimary
                                              : theme.colorScheme.secondary,
                                          shape: BoxShape.circle,
                                        ),
                                      )
                                    else
                                      const SizedBox(height: 8),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.only(top: 8),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: isDark ? const Color(0xFF1F2937) : const Color(0xFFE2E8F0),
                            ),
                          ),
                        ),
                        child: Wrap(
                          spacing: 14,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          children: [
                            _buildLegendItem(
                              color: isDark
                                  ? const Color(0xFF1D4ED8).withValues(alpha: 0.45)
                                  : const Color(0xFFDBEAFE),
                              borderColor: const Color(0xFF3B82F6),
                              label: 'Tu turno',
                              isDark: isDark,
                            ),
                            _buildLegendItem(
                              color: isDark
                                  ? AppTheme.secondaryDark.withValues(alpha: 0.38)
                                  : AppTheme.secondaryLight.withValues(alpha: 0.14),
                              borderColor: AppTheme.secondaryLight,
                              label: 'Co-padre/madre',
                              isDark: isDark,
                            ),
                            _buildLegendItem(
                              color: const Color(0xFFF59E0B).withValues(alpha: 0.25),
                              borderColor: const Color(0xFFF59E0B),
                              label: 'Festivo',
                              isDark: isDark,
                            ),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                AppHaptics.selection();
                                _openCalendarExportSheet();
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _exportStatus.state == CalendarSyncState.hasPendingUpdates
                                        ? Icons.sync_rounded
                                        : Icons.phone_android_rounded,
                                    size: 13,
                                    color: _exportStatus.state == CalendarSyncState.hasPendingUpdates
                                        ? const Color(0xFFF59E0B)
                                        : theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _exportStatus.state == CalendarSyncState.hasPendingUpdates
                                        ? 'Actualizar en móvil'
                                        : 'Pasar a mi móvil',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _exportStatus.state == CalendarSyncState.hasPendingUpdates
                                          ? const Color(0xFFD97706)
                                          : theme.colorScheme.primary,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                AppHaptics.selection();
                                setState(() => _showHandoverProtocol = !_showHandoverProtocol);
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.backpack_outlined,
                                    size: 13,
                                    color: _showHandoverProtocol
                                        ? const Color(0xFF10B981)
                                        : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569)),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Mochila e intercambio',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _showHandoverProtocol
                                          ? const Color(0xFF10B981)
                                          : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Protocolo de Mochila e Intercambio ──
                if (_showHandoverProtocol)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.s16,
                      AppSpacing.s8,
                      AppSpacing.s16,
                      0,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.s16),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
                        borderRadius: AppRadius.br24,
                        border: Border.all(
                          color: isDark
                              ? AppTheme.outlineDark
                              : AppTheme.outlineLight,
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.backpack_outlined, color: Color(0xFF10B981), size: 20),
                              AppSpacing.h8,
                              Expanded(
                                child: Text(
                                  'Protocolo de Pertenencias e Intercambio',
                                  style: AppTypography.sans(
                                    fontWeight: FontWeight.w700,
                                    fontSize: AppTypography.label14,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              IconButton(
                                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                                padding: EdgeInsets.zero,
                                tooltip: 'Cerrar protocolo',
                                onPressed: () => setState(() => _showHandoverProtocol = false),
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 20,
                                  color: isDark
                                      ? AppTheme.onSurfaceVariantDark
                                      : AppTheme.onSurfaceVariantLight,
                                ),
                              ),
                            ],
                          ),
                          AppSpacing.v4,
                          ..._handoverItems.entries.map((entry) {
                            return InkWell(
                              borderRadius: AppRadius.br12,
                              onTap: () {
                                AppHaptics.selection();
                                setState(() {
                                  _handoverItems[entry.key] = !entry.value;
                                });
                              },
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(minHeight: 44),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.s4,
                                    vertical: AppSpacing.s4,
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: Checkbox(
                                          value: entry.value,
                                          activeColor: const Color(0xFF10B981),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: AppRadius.br12,
                                          ),
                                          onChanged: (val) {
                                            AppHaptics.selection();
                                            setState(() {
                                              _handoverItems[entry.key] = val ?? false;
                                            });
                                          },
                                        ),
                                      ),
                                      AppSpacing.h12,
                                      Expanded(
                                        child: Text(
                                          entry.key,
                                          style: AppTypography.sans(
                                            fontSize: AppTypography.label14,
                                            color: entry.value
                                                ? theme.colorScheme.onSurface
                                                : (isDark
                                                    ? AppTheme.onSurfaceVariantDark
                                                    : AppTheme.onSurfaceVariantLight),
                                          ).copyWith(
                                            decoration: entry.value
                                                ? TextDecoration.lineThrough
                                                : null,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),

                // ── Tira semanal por padre ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s16,
                    AppSpacing.s12,
                    AppSpacing.s16,
                    0,
                  ),
                  child: WeekStrip(
                    weekStart: startOfWeek(_selectedDay ?? today),
                    today: today,
                    selected: _selectedDay,
                    ownerOf: _isParentADay,
                    hasEvents: (d) => _eventsForDay(d).isNotEmpty,
                    onSelect: (d) {
                      AppHaptics.selection();
                      setState(() => _selectedDay = d);
                    },
                    mineColor: theme.colorScheme.primary,
                    otherColor: AppTheme.secondaryLight,
                  ),
                ),

                // ── Eventos del día seleccionado ──
                if (_selectedDay != null && _events.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: AppEmptyState(
                      icon: Icons.event_outlined,
                      title: 'Aún no hay eventos',
                      message: 'Configura el horario de custodia y verán los turnos de su hijo/a en un solo lugar.',
                      actionLabel: 'Configura tu horario de custodia',
                      onAction: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const CustodySetupScreen()))
                          .then((_) => _loadEvents()),
                    ),
                  )
                else if (_selectedDay != null)
                  selectedEvents.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                          child: EmptyStateCard(
                            isCompact: true,
                            icon: Icons.event_available_outlined,
                            title: 'Día libre de actividades',
                            description: 'Sin eventos el ${_selectedDay!.day} de ${_monthNames[_selectedDay!.month - 1]}. Puedes programar una visita, cita médica o evento escolar.',
                            actionLabel: 'Programar Evento',
                            onActionPressed: _showAddEventDialog,
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                          child: Column(
                            children: selectedEvents
                                .map((e) => _buildEventCard(e as Map<String, dynamic>, theme))
                                .toList(),
                          ),
                        ),
                if (_events.isNotEmpty) _buildAgenda(theme, today),
                  ]),
                ),
              ),
            ),
      floatingActionButton: selectedEvents.isEmpty
          ? null
          : Padding(
              padding: EdgeInsets.only(
                bottom: bottomInset > 80
                    ? bottomInset - 20
                    : (bottomInset > 0 ? bottomInset + 72 : 80),
              ),
              child: FloatingActionButton.extended(
                heroTag: null,
                icon: const Icon(Icons.add),
                label: const Text('Nuevo Evento'),
                onPressed: _showAddEventDialog,
              ),
            ),
    );
  }

  /// Agenda de los próximos 14 días agrupada por día (Hoy / Mañana / fecha).
  Widget _buildAgenda(ThemeData theme, DateTime today) {
    final groups = groupByDay<dynamic>(
      _events,
      (e) => DateTime.tryParse(
        (e['eventDate'] as String? ?? e['date'] as String? ?? ''),
      ),
      today,
      14,
    );
    if (groups.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final g in groups) ...[
            AgendaDayHeader(label: agendaDayLabel(g.key, today)),
            for (final e in g.value)
              _buildEventCard(e as Map<String, dynamic>, theme),
          ],
        ],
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
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: borderColor, width: 1.2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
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
      margin: const EdgeInsets.only(bottom: AppSpacing.s16),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.br24,
        side: BorderSide(
          color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
          width: 1,
        ),
      ),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: theme.colorScheme.primary, width: 4),
          ),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s8,
          ),
          leading: CircleAvatar(
            backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
            child: Icon(Icons.event_outlined, color: theme.colorScheme.primary, size: 20),
          ),
          title: Text(
            title,
            style: AppTypography.sans(
              fontSize: AppTypography.body16,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (time.isNotEmpty) ...[
                AppSpacing.v4,
                Row(children: [
                  Icon(
                    Icons.access_time_outlined,
                    size: 16,
                    color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                  ),
                  AppSpacing.h4,
                  Text(
                    time,
                    style: AppTypography.mono(
                      fontSize: AppTypography.label14,
                      color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                    ),
                  ),
                ]),
              ],
              if (location != null && location.isNotEmpty) ...[
                AppSpacing.v4,
                Row(children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                  ),
                  AppSpacing.h4,
                  Expanded(
                    child: Text(
                      location,
                      style: AppTypography.sans(
                        fontSize: AppTypography.label14,
                        color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                      ),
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
