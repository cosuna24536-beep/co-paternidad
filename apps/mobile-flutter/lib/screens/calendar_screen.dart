import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/family_service.dart';
import '../services/haptic_feedback_service.dart';
import '../widgets/app_input_dialog.dart';
import '../widgets/shimmer_loader.dart';
import '../widgets/empty_state_card.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  bool _isLoading = true;
  List<dynamic> _events = [];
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
    // Auto-refresh en segundo plano cada 10 segundos
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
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
      final events = await familyService.fetchEvents();
      if (!mounted) return;
      setState(() => _events = events);
    } catch (_) {}
  }

  Future<void> _loadEvents() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      familyService.fetchEvents(),
      familyService.fetchCustody(),
    ]);
    if (!mounted) return;
    setState(() {
      _events = results[0] as List<dynamic>? ?? [];
      _custody = results[1] as Map<String, dynamic>?;
      _isLoading = false;
    });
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
                    onPressed: () => setDialogState(() => tempYear--),
                  ),
                  Text(
                    '$tempYear',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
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
                      width: 60,
                      height: 38,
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
    final type = arr['arrangementType'] as String? ?? '';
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
          ? const Color(0xFF7C3AED).withValues(alpha: 0.18)
          : const Color(0xFFEDE9FE);
    }
  }

  String _getCustodyTurnForDay(DateTime day) {
    final isMe = _isParentADay(day);
    if (isMe == null) return 'acuerdo libre';
    return isMe ? 'ti' : 'tu co-padre/madre';
  }

  Future<void> _showCustodyChangeDialog() async {
    DateTime changeDate = _selectedDay ?? DateTime.now();
    DateTime? proposedAlternativeDate;
    final reasonCtrl = TextEditingController(text: 'Compromiso laboral imprevisto');
    final children = await familyService.fetchChildren();
    final childId = children.isNotEmpty ? children.first['id'] as String? : null;

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final dateStr =
              '${changeDate.day.toString().padLeft(2, '0')}/${changeDate.month.toString().padLeft(2, '0')}/${changeDate.year}';
          final altDateStr = proposedAlternativeDate != null
              ? '${proposedAlternativeDate!.day.toString().padLeft(2, '0')}/${proposedAlternativeDate!.month.toString().padLeft(2, '0')}/${proposedAlternativeDate!.year}'
              : 'Por acordar';

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: const [
                Icon(Icons.auto_awesome, color: Color(0xFF7C3AED)),
                SizedBox(width: 8),
                Text('Solicitud de Turno con IA', style: TextStyle(fontSize: 16)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Mediación BIFF: Redacción constructiva y neutral para proponer intercambio de días de custodia.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event, color: Color(0xFF0058BE)),
                    title: const Text('Día a intercambiar', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    subtitle: Text(dateStr, style: const TextStyle(fontWeight: FontWeight.bold)),
                    trailing: TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: changeDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setDialogState(() => changeDate = picked);
                        }
                      },
                      child: const Text('Cambiar'),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.swap_horiz, color: Colors.green),
                    title: const Text('Fecha alterna sugerida (opcional)', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    subtitle: Text(altDateStr, style: const TextStyle(fontWeight: FontWeight.bold)),
                    trailing: TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: changeDate.add(const Duration(days: 7)),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setDialogState(() => proposedAlternativeDate = picked);
                        }
                      },
                      child: const Text('Elegir'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: reasonCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Motivo del cambio',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF5FF),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE9D5FF)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.psychology, size: 14, color: Color(0xFF7C3AED)),
                            SizedBox(width: 4),
                            Text(
                              'Propuesta mediada con tono BIFF:',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF6B21A8)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '“Hola, por motivos de ${reasonCtrl.text.trim()}, solicito amablemente intercambiar el turno del $dateStr ofreciendo a cambio el $altDateStr. Quedo atento(a) a tu confirmación para coordinar los traslados de Mateo.”',
                          style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C3AED),
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  if (childId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Registra al menos un hijo/a primero.')),
                    );
                    return;
                  }
                  final formattedEventDate =
                      '${changeDate.year}-${changeDate.month.toString().padLeft(2, '0')}-${changeDate.day.toString().padLeft(2, '0')}';
                  await familyService.createEvent(
                    title: '🔄 Solicitud Custodia: ${reasonCtrl.text.trim()}',
                    date: formattedEventDate,
                    childId: childId,
                    location: 'Alternativa propuesta: $altDateStr',
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  await _loadEvents();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: Color(0xFF7C3AED),
                        content: Text('✓ Solicitud de cambio de turno con IA BIFF registrada en el calendario.'),
                        duration: Duration(seconds: 3),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.send, size: 16),
                label: const Text('Enviar Solicitud BIFF'),
              ),
            ],
          );
        },
      ),
    );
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
            icon: Icon(Icons.today, color: theme.colorScheme.onSurface),
            tooltip: 'Hoy',
            onPressed: _goToToday,
          ),
          IconButton(
            icon: Icon(Icons.refresh, color: theme.colorScheme.onSurface),
            tooltip: 'Actualizar',
            onPressed: _loadEvents,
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
                // ── Banner Régimen de Custodia Acordado ──
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFEFF6FF),
                    border: Border(
                      bottom: BorderSide(
                        color: isDark ? const Color(0xFF334155) : Colors.blue.shade100,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.swap_horiz,
                        size: 18,
                        color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF0058BE),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _custody != null && _custody!['status'] == 'active'
                                  ? _custodyArrangementLabel(_custody!['arrangementType'] as String? ?? '')
                                  : 'Sin régimen activo',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: isDark ? theme.colorScheme.onSurface : const Color(0xFF0B1C30),
                              ),
                            ),
                            Text(
                              'Turno actual: con ${_getCustodyTurnForDay(today)}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isDark ? FontWeight.w500 : FontWeight.normal,
                                color: isDark
                                    ? const Color(0xFF93C5FD)
                                    : Colors.blue.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          backgroundColor: isDark ? const Color(0xFF7C3AED).withValues(alpha: 0.25) : null,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: _showCustodyChangeDialog,
                        icon: Icon(
                          Icons.auto_awesome,
                          size: 14,
                          color: isDark ? const Color(0xFFDDD6FE) : const Color(0xFF7C3AED),
                        ),
                        label: Text(
                          'Solicitar cambio',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isDark ? const Color(0xFFDDD6FE) : const Color(0xFF7C3AED),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Cabecera mes/año con flechas ──
                Container(
                  color: theme.colorScheme.surface,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.chevron_left, color: theme.colorScheme.onSurface),
                        onPressed: _prevMonth,
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: _showMonthYearPicker,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                                style: TextStyle(
                                  fontSize: 18,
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
                      IconButton(
                        icon: Icon(Icons.chevron_right, color: theme.colorScheme.onSurface),
                        onPressed: _nextMonth,
                      ),
                    ],
                  ),
                ),

                // ── Nombres de días ──
                Container(
                  color: theme.colorScheme.surface,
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
                            fontWeight: FontWeight.w600,
                            color: isSun
                                ? (isDark ? const Color(0xFFF87171) : Colors.red.shade400)
                                : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                // ── Grid del mes ──
                Container(
                  color: theme.colorScheme.surface,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: cells.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      childAspectRatio: 1.0,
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

                      return GestureDetector(
                        onTap: () {
                          AppHaptics.selection();
                          setState(() => _selectedDay = day);
                        },
                        child: Container(
                          margin: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? theme.colorScheme.primary
                                : isToday
                                    ? theme.colorScheme.primary.withValues(alpha: 0.12)
                                    : _custodyColorForDay(day, isDark),
                            shape: BoxShape.circle,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '${day.day}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: isToday || isSelected ? FontWeight.bold : FontWeight.normal,
                                  color: isSelected
                                      ? Colors.white
                                      : isSunday
                                          ? (isDark ? const Color(0xFFF87171) : const Color(0xFFB42318))
                                          : isPast
                                              ? (isDark ? const Color(0xFF94A3B8) : const Color(0xFF667085))
                                              : theme.colorScheme.onSurface,
                                ),
                              ),
                              if (hasEvents)
                                Container(
                                  width: 5,
                                  height: 5,
                                  margin: const EdgeInsets.only(top: 2),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.white
                                        : theme.colorScheme.secondary,
                                    shape: BoxShape.circle,
                                  ),
                                )
                              else
                                const SizedBox(height: 7),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                Divider(height: 1, color: isDark ? const Color(0xFF1F2937) : Colors.grey.shade200),

                // ── Eventos del día seleccionado ──
                Expanded(
                  child: _selectedDay == null
                      ? const SizedBox.shrink()
                      : selectedEvents.isEmpty
                          ? SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              child: EmptyStateCard(
                                isCompact: true,
                                icon: Icons.event_available_outlined,
                                title: 'Día libre de actividades',
                                description: 'Sin eventos el ${_selectedDay!.day} de ${_monthNames[_selectedDay!.month - 1]}. Puedes programar una visita, cita médica o evento escolar.',
                                actionLabel: 'Programar Evento',
                                onActionPressed: _showAddEventDialog,
                              ),
                            )
                          : ListView.builder(
                              padding: EdgeInsets.fromLTRB(
                                16,
                                16,
                                16,
                                bottomInset > 0 ? bottomInset + 80 : 80,
                              ),
                              itemCount: selectedEvents.length,
                              itemBuilder: (context, index) {
                                return _buildEventCard(selectedEvents[index], theme);
                              },
                            ),
                ),
              ],
            ),
      floatingActionButton: selectedEvents.isEmpty
          ? null
          : Padding(
              padding: EdgeInsets.only(bottom: bottomInset > 0 ? bottomInset + 4 : 4),
              child: FloatingActionButton.extended(
                heroTag: null,
                icon: const Icon(Icons.add),
                label: const Text('Nuevo Evento'),
                onPressed: _showAddEventDialog,
              ),
            ),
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
