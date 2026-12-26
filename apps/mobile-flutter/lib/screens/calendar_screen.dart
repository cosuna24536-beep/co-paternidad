import '../demo/demo_mode.dart';
import '../widgets/hero_transitions.dart';
import '../widgets/app_notice.dart';
import '../widgets/app_custom_icon.dart';
import '../widgets/app_illustration.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/family_service.dart';
import '../services/notification_priming.dart';
import '../services/haptic_feedback_service.dart';
import '../services/onboarding_service.dart';
import '../services/calendar_export_service.dart';
import '../widgets/app_input_dialog.dart';
import '../widgets/child_form_sheet.dart';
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
import '../widgets/custody_month_grid.dart';
import '../widgets/segmented_tabs.dart';
import '../models/custody_calendar.dart';
import '../models/home_week_strip.dart' show handoffTimeOn;
import 'custody_setup_screen.dart';
import '../widgets/app_motion.dart';
import '../widgets/micro_motion.dart';
import '../widgets/floating_dock.dart';
import '../widgets/activity_pill.dart';
import '../widgets/app_tabs.dart';
import '../widgets/success_check.dart';
import '../widgets/option_choice.dart';
import '../widgets/disabled_reason.dart';
import '../models/form_hints.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  /// Lo registra la pestana Calendario mientras esta montada; la hoja de
  /// acciones rapidas lo usa para abrir el formulario de evento.
  static VoidCallback? openAddEvent;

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
  final GlobalKey _selectedDayKey = GlobalKey();
  List<Map<String, dynamic>> _children = [];
  String? _childId;
  bool _onlyMine = false;
  String _listView = 'Visitas';
  String _otherName = '';
  Timer? _autoRefreshTimer;
  CalendarExportStatus _exportStatus = const CalendarExportStatus(
    state: CalendarSyncState.neverExported,
  );
  bool _showHandoverProtocol = false;
  final Map<String, bool> _handoverItems = {
    'Medicamentos y dosis': true,
    'Uniformes y ropa de recambio': false,
    'Dispositivos y cargadores': false,
    'Credenciales o llaves': true,
  };

  static const _monthNames = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();
    CalendarScreen.openAddEvent = _showAddEventDialog;
    _loadEvents();
    // Auto-refresh pasivo en segundo plano optimizado para batería (60 segundos)
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (mounted) _silentReloadEvents();
    });
  }

  @override
  void dispose() {
    if (CalendarScreen.openAddEvent == _showAddEventDialog) {
      CalendarScreen.openAddEvent = null;
    }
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
    // Demo: pasar al calendario del móvil es accion real; pide crear cuenta.
    if (DemoMode.instance.gate('export-calendar')) return;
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
        familyService.fetchChildren(),
        familyService.fetchMembers(),
      ]);
      if (!mounted) return;
      final rawCustody = results[1] as Map<String, dynamic>?;
      setState(() {
        _events = results[0] as List<dynamic>? ?? [];
        _custody =
            (rawCustody?['arrangement'] as Map<String, dynamic>?) ?? rawCustody;
        _custodySwaps = results[2] as List<dynamic>? ?? [];
        _holidays = results[3] as List<Map<String, dynamic>>? ?? [];
        _children = results[4] as List<Map<String, dynamic>>? ?? [];
        final me = familyService.currentUserId;
        final others = (results[5] as List<Map<String, dynamic>>? ?? []).where(
          (m) =>
              (m['userId'] ?? m['id'])?.toString() != me &&
              m['isActive'] != false,
        );
        _otherName = others.isEmpty
            ? ''
            : (others.first['displayName']?.toString() ?? '');
        _isLoading = false;
      });
      _checkExportStatus();
    } catch (e) {
      debugPrint('Error cargando calendario: $e');
      if (mounted) setState(() => _isLoading = false);
    }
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
          title: const Text(
            'Ir a mes/año',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Selector de año ──
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(PhosphorIconsRegular.caretLeft),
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
                    icon: const Icon(PhosphorIconsRegular.caretRight),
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
                  final isCurrentMonth =
                      month == DateTime.now().month &&
                      tempYear == DateTime.now().year;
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
                            ? Theme.of(
                                context,
                              ).colorScheme.primary.withValues(alpha: 0.12)
                            : (Theme.of(context).brightness == Brightness.dark
                                  ? AppTheme.surfaceDark
                                  : Colors.grey.shade100),
                        borderRadius: AppRadius.br12,
                        border: isCurrentMonth && !isSelected
                            ? Border.all(
                                color: Theme.of(context).colorScheme.primary,
                                width: 1,
                              )
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _monthNames[i].substring(0, 3),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isSelected
                              ? (Theme.of(context).brightness == Brightness.dark
                                    ? AppTheme.backgroundDark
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
                      (_selectedDay!.year != tempYear ||
                          _selectedDay!.month != tempMonth)) {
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
    final notesController = TextEditingController();
    String? recurrence;
    DateTime eventDate = _selectedDay ?? DateTime.now();
    TimeOfDay? eventTime;
    List<Map<String, dynamic>> children = await familyService.fetchChildren();
    String? selectedChildId = children.isNotEmpty
        ? children.first['id'] as String?
        : null;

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
                children: staggerAll([
                  TextField(
                    controller: titleController,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Título del evento',
                      hintText: 'Ej. Consulta con el pediatra',
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (children.isEmpty)
                    OutlinedButton.icon(
                      icon: const Icon(PhosphorIconsRegular.userPlus),
                      label: const Text('Agregar hijo/a para asociar'),
                      onPressed: () async {
                        final result = await showChildFormSheet(dialogCtx);
                        if (result != null) {
                          final id = await familyService.createChild(
                            result.displayName,
                            birthDate: result.birthDate,
                          );
                          if (id != null) {
                            final refreshed = await familyService
                                .fetchChildren();
                            setDialogState(() {
                              children = refreshed;
                              selectedChildId = id;
                            });
                          }
                        }
                      },
                    )
                  else
                    children.length < 5
                        ? OptionChoice<String>(
                            label: 'Asociado a',
                            value: selectedChildId,
                            options: [
                              for (final c in children)
                                OptionChoiceItem<String>(
                                  c['id'] as String,
                                  c['displayName'] as String? ?? 'Hijo/a',
                                ),
                            ],
                            onChanged: (val) =>
                                setDialogState(() => selectedChildId = val),
                          )
                        : DropdownButtonFormField<String>(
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
                      onChanged: (val) =>
                          setDialogState(() => selectedChildId = val),
                    ),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      PhosphorIconsRegular.calendarBlank,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: Text(
                      'Fecha',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    subtitle: Text(
                      dateDisplayStr,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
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
                    leading: Icon(
                      PhosphorIconsRegular.clock,
                      color: Theme.of(context).colorScheme.tertiary,
                    ),
                    title: Text(
                      'Hora (opcional)',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    subtitle: Text(
                      timeStr,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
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
                  const SizedBox(height: 16),
                  TextField(
                    controller: notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Notas (opcional)',
                      hintText: 'Ej. Llevar cartilla de vacunación',
                    ),
                  ),
                  const SizedBox(height: 16),
                  OptionChoice<String?>(
                    label: 'Repetir',
                    value: recurrence,
                    options: [
                      for (final r in const [
                        null,
                        'weekly',
                        'biweekly',
                        'monthly',
                      ])
                        OptionChoiceItem<String?>(r, recurrenceLabel(r)),
                    ],
                    onChanged: (val) => setDialogState(() => recurrence = val),
                  ),
                  DisabledReason(
                    reason:
                        eventSaveHint(title: titleController.text) ??
                        (selectedChildId == null
                            ? 'Elige un hijo/a para continuar'
                            : null),
                  ),
                ]),
              ),
              actions: staggerAll([
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () => Navigator.pop(dialogCtx),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed:
                      (isSubmitting ||
                          eventSaveHint(title: titleController.text) != null ||
                          selectedChildId == null)
                      ? null
                      : () async {
                          final title = titleController.text.trim();
                          if (title.isEmpty) {
                            showAppToast(
                              context,
                              'Falta el título. Escribe cómo reconocer el evento.',
                              duration: const Duration(seconds: 4),
                            );
                            return;
                          }
                          if (selectedChildId == null) {
                            showAppToast(
                              context,
                              'Falta elegir a quién corresponde. Asocia el evento a un hijo/a.',
                              duration: const Duration(seconds: 4),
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
                            notes: notesController.text.trim().isNotEmpty
                                ? notesController.text.trim()
                                : null,
                            recurrence: recurrence,
                          );

                          setDialogState(() => isSubmitting = false);

                          if (success) {
                            HapticFeedback.mediumImpact();
                            if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                            final isFirstEvent = await onboardingService
                                .consumeFirstEventCelebration(
                                  familyId: familyService.familyId,
                                );
                            _loadEvents();
                            if (mounted) {
                              if (isFirstEvent) {
                                showSuccessCheck(
                                  context,
                                  asset: kExpenseSuccessAnimation,
                                  label: '¡Primer evento creado!',
                                  badge: 'Primera victoria',
                                  subtitle:
                                      'Tu agenda compartida ya está en marcha.',
                                );
                                Future<void>.delayed(
                                  const Duration(milliseconds: 2800),
                                  () {
                                    if (mounted) {
                                      NotificationPriming.maybeShow(context);
                                    }
                                  },
                                );
                              }
                              showAppToast(
                                context,
                                DemoMode.instance.active
                                    ? 'Evento guardado en el demo.'
                                    : 'Evento agregado al calendario.',
                              );
                            }
                          } else {
                            if (mounted) {
                              showAppToast(
                                context,
                                'No se pudo guardar el evento. Revisa tu conexión e inténtalo de nuevo.',
                                duration: const Duration(seconds: 5),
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
              ], start: 8),
            );
          },
        );
      },
    );
  }

  // ── Fase 2: calendario de custodia completo ─────────────────────────────

  CustodyResolver get _resolver => CustodyResolver(
    arrangement: _custody,
    myUserId: familyService.currentUserId,
    holidays: _holidays,
    swaps: _custodySwaps,
    childId: _childId,
    childIds: [for (final c in _children) c['id'].toString()],
  );

  String get _otherShort {
    final n = _otherName.trim();
    return n.isEmpty ? 'Co' : n.split(' ').first;
  }

  List<dynamic> get _scopedEvents => eventsForChild(_events, _childId);

  List<Map<String, dynamic>> _dayEvents(DateTime day) {
    if (_onlyMine && _resolver.ownerOn(day) == DayOwner.other) return const [];
    return eventsOnDay(_scopedEvents, day);
  }

  bool _isHandoverDay(CustodyResolver r, DateTime day) {
    final owner = r.ownerOn(day);
    if (owner == DayOwner.none) return false;
    final prev = r.ownerOn(day.subtract(const Duration(days: 1)));
    return prev != DayOwner.none && prev != owner;
  }

  String? _dayOverlapNotice(List<Map<String, dynamic>> events, bool handover) {
    if (events.length < 2) return null;
    final times = <String>[];
    for (final e in events) {
      final t = (e['eventTime'] ?? e['time'] ?? '').toString().trim();
      if (t.isNotEmpty) times.add(t);
    }
    final uniqueTimes = times.toSet();
    if (times.length > uniqueTimes.length) {
      return 'Posible empalme de horario entre actividades del mismo día.';
    }
    if (handover) {
      return 'Día de entrega con ${events.length} actividades programadas.';
    }
    return null;
  }

  String _pendingLabel() {
    final n = _custodySwaps
        .where(
          (s) => s['status'] == 'pending' || s['status'] == 'counter_proposed',
        )
        .length;
    return n == 0 ? 'Cambios' : 'Cambios ($n)';
  }

  Widget _tabScroll(String key, List<Widget> children) {
    return RefreshIndicator(
      onRefresh: _loadEvents,
      child: SingleChildScrollView(
        key: PageStorageKey<String>(key),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          bottom: FloatingDock.clearance(context) + AppSpacing.s32,
        ),
        child: Column(children: staggerAll(children)),
      ),
    );
  }

  List<Widget> _buildListTab(ThemeData theme, bool isDark, DateTime today) {
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16,
          AppSpacing.s8,
          AppSpacing.s16,
          0,
        ),
        child: AppSegmentedTabs<String>(
          values: const ['Visitas', 'Cambios'],
          value: _listView,
          labelOf: (v) => v == 'Cambios' ? _pendingLabel() : v,
          onChanged: (v) {
            AppHaptics.selection();
            setState(() => _listView = v);
          },
        ),
      ),
      if (_listView == 'Visitas') ...[
        _buildScopeBar(theme),
        ..._buildVisitsTab(theme, isDark, today),
      ] else
        ..._buildChangesTab(theme, isDark),
    ];
  }

  void _selectDay(DateTime d) {
    AppHaptics.selection();
    setState(() {
      _selectedDay = d;
      _focusedMonth = DateTime(d.year, d.month);
    });
  }

  List<Widget> _buildWeekTab(ThemeData theme, bool isDark, DateTime today) {
    final r = _resolver;
    final sel = _selectedDay ?? today;
    final start = startOfWeek(sel);
    final end = DateTime(start.year, start.month, start.day + 6);
    DateTime shift(int days) => DateTime(sel.year, sel.month, sel.day + days);
    String label(DateTime d) =>
        '${d.day} ${_monthNames[d.month - 1].substring(0, 3)}';

    return [
      _buildScopeBar(theme),
      _card(
        theme,
        isDark,
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  icon: const Icon(PhosphorIconsRegular.caretLeft),
                  tooltip: 'Semana anterior',
                  onPressed: () => _selectDay(shift(-7)),
                ),
                Expanded(
                  child: Text(
                    '${label(start)} - ${label(end)} ${end.year}',
                    textAlign: TextAlign.center,
                    style: AppTypography.display(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  icon: const Icon(PhosphorIconsRegular.caretRight),
                  tooltip: 'Semana siguiente',
                  onPressed: () => _selectDay(shift(7)),
                ),
              ],
            ),
            WeekStrip(
              weekStart: start,
              today: today,
              selected: sel,
              ownerOf: (d) => switch (r.ownerOn(d)) {
                DayOwner.me => true,
                DayOwner.other => false,
                _ => null,
              },
              hasEvents: (d) => _dayEvents(d).isNotEmpty,
              isHandover: (d) => _isHandoverDay(r, d),
              handoverTime: (d) => handoffTimeOn(
                _scopedEvents,
                d,
                configTime: handoverTimeOf(_custody),
              ),
              otherLabel: _otherShort,
              onSelect: _selectDay,
              mineColor: theme.colorScheme.primary,
              otherColor: theme.colorScheme.secondary,
            ),
            AppSpacing.v8,
          ],
        ),
      ),
      _buildSelectedDay(theme, isDark, today, sel),
    ];
  }

  /// Selector de calendario por hijo + vista Conmigo.
  Widget _buildScopeBar(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s12,
        AppSpacing.s16,
        0,
      ),
      child: Wrap(
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s4,
        children: [
          if (_children.length > 1)
            FilterChip(
              label: const Text('Todos'),
              selected: _childId == null,
              onSelected: (_) {
                AppHaptics.selection();
                setState(() => _childId = null);
              },
            ),
          if (_children.length > 1)
            for (final c in _children)
              FilterChip(
                label: Text(c['displayName']?.toString() ?? 'Hijo/a'),
                selected: _childId == c['id']?.toString(),
                onSelected: (_) {
                  AppHaptics.selection();
                  setState(() => _childId = c['id']?.toString());
                },
              ),
          FilterChip(
            avatar: const Icon(PhosphorIconsRegular.mapPinArea, size: 18),
            label: const Text('Conmigo'),
            selected: _onlyMine,
            onSelected: (v) {
              AppHaptics.selection();
              setState(() => _onlyMine = v);
            },
          ),
        ],
      ),
    );
  }

  Widget _card(ThemeData theme, bool isDark, {required Widget child}) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s12,
        AppSpacing.s16,
        0,
      ),
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        borderRadius: AppRadius.br24,
        border: Border.all(
          color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
        ),
      ),
      child: child,
    );
  }

  Widget _utilityPill(
    BuildContext context, {
    required Widget icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final palette = AppTheme.of(context);
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        backgroundColor: palette.surfaceMuted,
        foregroundColor: palette.onSurface,
        side: BorderSide(color: palette.outline),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.br12),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s12,
          vertical: AppSpacing.s8,
        ),
        textStyle: AppTypography.sans(
          fontSize: AppTypography.caption12,
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: onTap,
      icon: icon,
      label: Text(label),
    );
  }

  List<Widget> _buildScheduleTab(ThemeData theme, bool isDark, DateTime today) {
    final r = _resolver;
    final summary = monthOvernights(r, _focusedMonth);
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    final hasArrangement = _custody != null && _custody!['status'] == 'active';
    final sel = _selectedDay;
    final cancelledDays = <String>{
      for (final e in cancelledEvents(_scopedEvents))
        if (eventDate(e) != null) ymd(eventDate(e)!),
    };

    return [
      _card(
        theme,
        isDark,
        child: Column(
          children: [
            Builder(
              builder: (ctx) {
                final bigText = MediaQuery.textScalerOf(ctx).scale(1.0) > 1.15;
                final headerCopy = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppCustomIcon(
                          AppCustomIconId.custodia,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Dos hogares, un calendario',
                            style: AppTypography.display(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasArrangement
                          ? 'Régimen: ${arrangementLabel(_custody)}'
                          : 'Sin régimen configurado',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: muted,
                      ),
                    ),
                  ],
                );
                const art = AppIllustration(
                  AppIllustrations.customTwoHomes,
                  height: 76,
                  width: 128,
                );
                return Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s8,
                    AppSpacing.s8,
                    AppSpacing.s8,
                    AppSpacing.s4,
                  ),
                  child: bigText
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Center(child: art),
                            AppSpacing.v8,
                            headerCopy,
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(child: headerCopy),
                            AppSpacing.h8,
                            art,
                          ],
                        ),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () {
                      AppHaptics.selection();
                      Navigator.of(context)
                          .push(
                            MaterialPageRoute(
                              builder: (_) => CustodySetupScreen(
                                isChangeRequest: hasArrangement,
                              ),
                            ),
                          )
                          .then((_) => _loadEvents());
                    },
                    child: Text(
                      hasArrangement ? 'Cambiar régimen' : 'Configurar',
                    ),
                  ),
                  if (hasArrangement &&
                      _childId != null &&
                      _children.length >= 2)
                    TextButton(
                      key: const Key('child-regime-button'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: () {
                        AppHaptics.selection();
                        final c = _children.firstWhere(
                          (c) => c['id']?.toString() == _childId,
                        );
                        Navigator.of(context)
                            .push(
                              MaterialPageRoute(
                                builder: (_) => CustodySetupScreen(
                                  isChangeRequest: true,
                                  childId: _childId,
                                  childName:
                                      (c['displayName'] ??
                                              c['display_name'] ??
                                              '')
                                          .toString(),
                                ),
                              ),
                            )
                            .then((_) => _loadEvents());
                      },
                      child: const Text('Solo este hijo'),
                    ),
                ],
              ),
            ),
            Row(
              children: [
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  icon: const Icon(PhosphorIconsRegular.caretLeft),
                  tooltip: 'Mes anterior',
                  onPressed: _prevMonth,
                ),
                Expanded(
                  child: Semantics(
                    button: true,
                    label:
                        'Seleccionar mes y año. Actual: ${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                    excludeSemantics: true,
                    child: InkWell(
                      borderRadius: AppRadius.br12,
                      onTap: _showMonthYearPicker,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                              style: AppTypography.display(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            Icon(PhosphorIconsRegular.caretDown, color: muted),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  icon: const Icon(PhosphorIconsRegular.caretRight),
                  tooltip: 'Mes siguiente',
                  onPressed: _nextMonth,
                ),
              ],
            ),
            MonthSlideSwitcher(
              month: _focusedMonth,
              child: CustodyMonthGrid(
                month: _focusedMonth,
                today: today,
                selected: _selectedDay,
                onlyMine: _onlyMine,
                otherLabel: _otherShort,
                ownerOf: r.ownerOn,
                isHoliday: (d) => r.holidayOn(d) != null,
                eventCount: (d) => _dayEvents(d).length,
                hasCancelled: (d) => cancelledDays.contains(ymd(d)),
                isHandover: (d) => _isHandoverDay(r, d),
                onSelect: (d) {
                  AppHaptics.selection();
                  setState(() => _selectedDay = d);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    final ctx = _selectedDayKey.currentContext;
                    if (ctx == null || !ctx.mounted) return;
                    // Sube el día elegido para que no quede bajo la barra inferior.
                    Scrollable.ensureVisible(
                      ctx,
                      alignment: 0.3,
                      duration: AppMotion.reduced(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                    );
                  });
                },
              ),
            ),
            const SizedBox(height: AppSpacing.s8),
            CollapsibleCustodyLegend(otherLabel: _otherShort),
            const SizedBox(height: AppSpacing.s8),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s8,
                0,
                AppSpacing.s8,
                AppSpacing.s8,
              ),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  _utilityPill(
                    context,
                    icon: AppCustomIcon(
                      AppCustomIconId.intercambio,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    label: 'Mochila e intercambio',
                    onTap: () {
                      AppHaptics.selection();
                      setState(
                        () => _showHandoverProtocol = !_showHandoverProtocol,
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),

      // Agenda del dia seleccionado
      if (sel != null)
        _buildSelectedDay(theme, isDark, today, sel)
      else
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            AppSpacing.s16,
            AppSpacing.s16,
            0,
          ),
          child: _addEventCta(),
        ),

      // Resumen de pernoctas
      _card(
        theme,
        isDark,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Noches de ${_monthNames[_focusedMonth.month - 1].toLowerCase()}',
                style: AppTypography.display(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              OvernightSummaryCard(summary: summary, otherLabel: _otherShort),
            ],
          ),
        ),
      ),

      if (_showHandoverProtocol) _buildHandover(theme, isDark),
    ];
  }

  /// Único CTA sólido de evento: siempre visible en Mes y Semana, con o sin eventos.
  Widget _addEventCta() => SizedBox(
    width: double.infinity,
    height: 48,
    child: FilledButton.icon(
      key: const Key('calendar-add-event-cta'),
      onPressed: _showAddEventDialog,
      icon: const Icon(PhosphorIconsBold.plus),
      label: const Text('Programar evento'),
    ),
  );

  Widget _buildSelectedDay(
    ThemeData theme,
    bool isDark,
    DateTime today,
    DateTime sel,
  ) {
    final r = _resolver;
    final owner = r.ownerOn(sel);
    final holiday = r.holidayOn(sel);
    final swap = r.swapOn(sel);
    final events = _dayEvents(sel);
    final prev = r.ownerOn(sel.subtract(const Duration(days: 1)));
    final handover =
        owner != DayOwner.none && prev != DayOwner.none && prev != owner;
    final isToday = dateOnly(sel) == dateOnly(today);
    final isPast = dateOnly(sel).isBefore(dateOnly(today));
    final overlapNotice = _dayOverlapNotice(events, handover);
    final palette = AppTheme.of(context);
    return Padding(
      key: _selectedDayKey,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        AppSpacing.s24,
        AppSpacing.s16,
        0,
      ),
      // La llave por dia vuelve a montar la agenda y repite la entrada
      // escalonada de sus tarjetas al cambiar de dia.
      child: Column(
        key: ValueKey('day_agenda_${sel.year}_${sel.month}_${sel.day}'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: staggerAll([
          AgendaDateHeader(
            day: sel,
            isToday: isToday,
            trailing: isToday
                ? null
                : TextButton.icon(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: _goToToday,
                    icon: const Icon(
                      PhosphorIconsRegular.calendarStar,
                      size: 18,
                    ),
                    label: const Text('Ir a hoy'),
                  ),
          ),
          AppSpacing.v12,
          _addEventCta(),
          AppSpacing.v16,
          if (holiday != null)
            ActivityCard(
              kind: ActivityKind.custodia,
              title: 'Festivo: ${holiday['name'] ?? 'Período especial'}',
              subtitle: 'Este período reemplaza el horario normal.',
            ),
          ActivityCard(
            kind: ActivityKind.custodia,
            title: owner == DayOwner.none
                ? 'Este día no tiene turno fijo'
                : '${isToday ? 'Hoy están' : (isPast ? 'Estuvieron' : 'Estarán')} '
                      '${owner == DayOwner.me ? 'contigo' : 'con $_otherShort'}',
            subtitle: swap != null
                ? 'Día cambiado por un intercambio que ya aceptaron.'
                : null,
          ),
          if (handover)
            ActivityCard(
              kind: ActivityKind.entrega,
              title: owner == DayOwner.me
                  ? 'Recibes de $_otherShort'
                  : 'Entregas a $_otherShort',
              subtitle: [
                if (handoffTimeOn(
                      _scopedEvents,
                      sel,
                      configTime: handoverTimeOf(_custody),
                    ) !=
                    null)
                  'A las ${handoffTimeOn(_scopedEvents, sel, configTime: handoverTimeOf(_custody))}',
                if (handoverPlaceOf(_custody) != null)
                  'en ${handoverPlaceOf(_custody)}',
                'Buen momento para revisar la mochila, medicinas y pendientes.',
              ].join(' · '),
            ),
          if (overlapNotice != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: AppSpacing.s12),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s12,
                vertical: AppSpacing.s12,
              ),
              decoration: BoxDecoration(
                color: palette.amberSoft,
                borderRadius: AppRadius.br16,
                border: Border.all(
                  color: palette.amber.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.warningCircle,
                    size: 18,
                    color: palette.amber,
                  ),
                  AppSpacing.h8,
                  Expanded(
                    child: Text(
                      overlapNotice,
                      style: AppTypography.sans(
                        fontSize: AppTypography.caption12,
                        fontWeight: FontWeight.w600,
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (events.isEmpty)
            EmptyStateCard(
              isCompact: true,
              icon: PhosphorIconsRegular.calendarCheck,
              illustration: AppIllustrations.calendar,
              title: 'Día libre de actividades',
              description:
                  'Sin eventos el ${sel.day} de ${_monthNames[sel.month - 1]}. Puedes programar una visita, cita médica o evento escolar.',
            )
          else
            for (final e in events) _buildEventCard(e, theme, occurrence: sel),
        ]),
      ),
    );
  }

  List<Widget> _buildVisitsTab(ThemeData theme, bool isDark, DateTime today) {
    final deleted = cancelledEvents(_scopedEvents);
    final upcoming = _upcomingGroups(today);
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16,
          AppSpacing.s8,
          AppSpacing.s16,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (upcoming.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s12),
                child: AppEmptyState(
                  icon: PhosphorIconsRegular.calendar,
                  illustration: AppIllustrations.calendar,
                  title: 'Sin visitas ni eventos en 14 días',
                  message:
                      'Programa una visita, cita médica o evento escolar y aparecerá aquí.',
                  actionLabel: 'Programar evento',
                  onAction: _showAddEventDialog,
                ),
              )
            else
              for (final g in upcoming) ...[
                AgendaDayHeader(label: agendaDayLabel(g.key, today)),
                for (final e in g.value)
                  _buildEventCard(e, theme, occurrence: g.key),
              ],
            if (deleted.isNotEmpty) ...[
              const AgendaDayHeader(label: 'ELIMINADOS'),
              for (final e in deleted) _buildEventCard(e, theme),
            ] else
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s16),
                child: Text(
                  'No hay eventos eliminados.',
                  style: TextStyle(fontSize: 14, color: muted),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  List<MapEntry<DateTime, List<Map<String, dynamic>>>> _upcomingGroups(
    DateTime today,
  ) {
    final out = <MapEntry<DateTime, List<Map<String, dynamic>>>>[];
    for (var i = 0; i < 14; i++) {
      final d = DateTime(today.year, today.month, today.day + i);
      final ev = _dayEvents(d);
      if (ev.isNotEmpty) out.add(MapEntry(d, ev));
    }
    return out;
  }

  List<Widget> _buildChangesTab(ThemeData theme, bool isDark) {
    final pending = _custodySwaps
        .where(
          (s) => s['status'] == 'pending' || s['status'] == 'counter_proposed',
        )
        .toList();
    final history = _custodySwaps
        .where(
          (s) => s['status'] != 'pending' && s['status'] != 'counter_proposed',
        )
        .toList();
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16,
          AppSpacing.s12,
          AppSpacing.s16,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: AppSpacing.s12),
              padding: const EdgeInsets.all(AppSpacing.s12),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
                borderRadius: AppRadius.br24,
                border: Border.all(
                  color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                ),
              ),
              child: const AppIllustration(
                AppIllustrations.customHandover,
                height: 108,
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(44, 48)),
                onPressed: _openRequestSwapDialog,
                icon: AppCustomIcon(
                  AppCustomIconId.intercambio,
                  size: 18,
                  color: theme.colorScheme.onPrimary,
                ),
                label: const Text('Solicitar cambio de día'),
              ),
            ),
            if (pending.isEmpty && history.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s16),
                child: Text(
                  'No hay solicitudes de cambio. Cuando pidas o recibas una, podrás aprobarla, rechazarla o proponer otra fecha.',
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark
                        ? AppTheme.onSurfaceVariantDark
                        : AppTheme.onSurfaceVariantLight,
                  ),
                ),
              ),
            if (pending.isNotEmpty) ...[
              const AgendaDayHeader(label: 'POR RESPONDER'),
              for (final s in pending)
                CustodySwapCard(
                  swap: Map<String, dynamic>.from(s as Map),
                  currentUserId: familyService.currentUserId,
                  onActionCompleted: _loadEvents,
                ),
            ],
            if (history.isNotEmpty) ...[
              const AgendaDayHeader(label: 'HISTORIAL'),
              for (final s in history)
                CustodySwapCard(
                  swap: Map<String, dynamic>.from(s as Map),
                  currentUserId: familyService.currentUserId,
                  onActionCompleted: _loadEvents,
                ),
            ],
          ],
        ),
      ),
    ];
  }

  /// Pregunta 'solo este dia' o 'toda la serie' en eventos repetidos. null = cancelado el dialogo.
  Future<bool?> _askOnlyThisDay(DateTime day) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Cancelar evento repetido'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Solo este día (${day.day} de ${_monthNames[day.month - 1]})',
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Toda la serie'),
          ),
        ],
      ),
    );
  }

  Future<void> _cancelEvent(
    Map<String, dynamic> event, {
    DateTime? occurrence,
  }) async {
    final day = occurrence ?? eventDate(event);
    String? onlyDate;
    if (eventRecurrence(event) != null && day != null) {
      final only = await _askOnlyThisDay(day);
      if (only == null) return;
      if (only) onlyDate = ymd(day);
    }
    if (!mounted) return;
    final reason = await showTextInputDialog(
      context: context,
      title: onlyDate != null ? 'Cancelar solo este día' : 'Cancelar evento',
      confirmLabel: 'Cancelar evento',
      labelText: 'Motivo de la cancelación',
      textCapitalization: TextCapitalization.sentences,
    );
    if (reason == null) return;
    final ok = await familyService.cancelEvent(
      event['id'].toString(),
      reason: reason,
      occurrenceDate: onlyDate,
    );
    if (!mounted) return;
    AppHaptics.selection();
    showAppToast(
      context,
      !ok
          ? 'No se pudo cancelar el evento. Inténtalo de nuevo.'
          : onlyDate != null
          ? 'Se canceló solo ese día. El resto de la serie sigue igual.'
          : DemoMode.instance.active
          ? 'Evento cancelado en el demo.'
          : 'Evento cancelado. Queda en Eliminados.',
      duration: Duration(seconds: ok ? 3 : 5),
    );
    if (ok) _loadEvents();
  }

  Widget _buildHandover(ThemeData theme, bool isDark) {
    return Padding(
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
            color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppCustomIcon(
                  AppCustomIconId.intercambio,
                  size: 20,
                  color: AppTheme.secondaryDark,
                ),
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
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  padding: EdgeInsets.zero,
                  tooltip: 'Cerrar protocolo',
                  onPressed: () =>
                      setState(() => _showHandoverProtocol = false),
                  icon: Icon(
                    PhosphorIconsRegular.x,
                    size: 20,
                    color: isDark
                        ? AppTheme.onSurfaceVariantDark
                        : AppTheme.onSurfaceVariantLight,
                  ),
                ),
              ],
            ),
            AppSpacing.v8,
            const AppIllustration(AppIllustrations.customHandover, height: 104),
            AppSpacing.v8,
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
                            activeColor: AppTheme.secondaryDark,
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
                            style:
                                AppTypography.sans(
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
    );
  }

  Future<void> _openRequestSwapDialog() async {
    // Demo: solicitar un cambio de custodia es escritura; pide crear cuenta.
    if (DemoMode.instance.gate('request-swap')) return;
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
    final pendingChanges = _custodySwaps
        .where(
          (s) => s['status'] == 'pending' || s['status'] == 'counter_proposed',
        )
        .length;

    return AppTabs(
      length: 3,
      child: Scaffold(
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
                isLabelVisible:
                    _exportStatus.state == CalendarSyncState.hasPendingUpdates,
                backgroundColor: AppTheme.tertiaryDark,
                smallSize: 8,
                child: Icon(
                  _exportStatus.state == CalendarSyncState.hasPendingUpdates
                      ? PhosphorIconsRegular.arrowsClockwise
                      : PhosphorIconsRegular.deviceMobile,
                  color:
                      _exportStatus.state == CalendarSyncState.hasPendingUpdates
                      ? AppTheme.tertiaryDark
                      : theme.colorScheme.primary,
                ),
              ),
              tooltip:
                  _exportStatus.state == CalendarSyncState.hasPendingUpdates
                  ? 'Actualizar agenda en el móvil'
                  : 'Pasar al calendario del móvil',
              onPressed: () {
                AppHaptics.selection();
                _openCalendarExportSheet();
              },
            ),
            IconButton(
              icon: Icon(
                PhosphorIconsRegular.calendarStar,
                color: theme.colorScheme.onSurface,
              ),
              tooltip: 'Hoy',
              onPressed: _goToToday,
            ),
            PopupMenuButton<String>(
              icon: Icon(
                PhosphorIconsRegular.dotsThreeVertical,
                color: theme.colorScheme.onSurface,
              ),
              tooltip: 'Más opciones',
              onSelected: (val) {
                AppHaptics.selection();
                switch (val) {
                  case 'holidays':
                    if (DemoMode.instance.gate('holidays')) break;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CustodyHolidaysScreen(),
                      ),
                    );
                    break;
                  case 'history':
                    if (DemoMode.instance.gate('custody-history')) break;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CustodyHistoryScreen(),
                      ),
                    );
                    break;
                  case 'swap':
                    _openRequestSwapDialog();
                    break;
                }
              },
              itemBuilder: (ctx) => [
                PopupMenuItem(
                  value: 'holidays',
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIconsRegular.umbrella,
                        color: AppTheme.tertiaryDark,
                        size: 20,
                      ),
                      SizedBox(width: 12),
                      Text('Vacaciones y Festivos'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'history',
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIconsRegular.scroll,
                        color: AppTheme.secondaryDark,
                        size: 20,
                      ),
                      SizedBox(width: 12),
                      Text('Bitácora y Reporte Legal'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'swap',
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIconsRegular.arrowsLeftRight,
                        color: AppTheme.primaryDark,
                        size: 20,
                      ),
                      SizedBox(width: 12),
                      Text('Solicitar cambio de día'),
                    ],
                  ),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            tabs: [
              const Tab(text: 'Mes'),
              const Tab(text: 'Semana'),
              Tab(
                child: Badge(
                  isLabelVisible: pendingChanges > 0,
                  label: Text('$pendingChanges'),
                  offset: const Offset(14, -6),
                  child: const Text('Lista'),
                ),
              ),
            ],
          ),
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
            : (familyService.failedFetches.contains('events') &&
                  _events.isEmpty)
            ? ErrorRetryCard(onRetry: _loadEvents)
            : AppTabView(
                children: [
                  _tabScroll('cal-mes', [
                    _buildScopeBar(theme),
                    ..._buildScheduleTab(theme, isDark, today),
                  ]),
                  _tabScroll('cal-semana', _buildWeekTab(theme, isDark, today)),
                  _tabScroll('cal-lista', _buildListTab(theme, isDark, today)),
                ],
              ),
      ),
    );
  }

  Widget _buildEventCard(
    Map<String, dynamic> event,
    ThemeData theme, {
    DateTime? occurrence,
  }) => HeroDetailCard(
    detailTitle: 'Detalle del evento',
    detail: _eventCardBody(event, theme, occurrence: occurrence, detail: true),
    child: _eventCardBody(event, theme, occurrence: occurrence),
  );

  Widget _eventCardBody(
    Map<String, dynamic> event,
    ThemeData theme, {
    DateTime? occurrence,
    bool detail = false,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    final cancelled = isEventCancelled(event);
    final title = event['title'] as String? ?? 'Evento';
    final time = (event['eventTime'] ?? event['time'] ?? '').toString();
    final location = event['location'] as String?;
    final notes = event['notes'] as String?;
    final cancelReason = event['cancelReason'] as String?;
    final rec = eventRecurrence(event);
    final muted = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    final accent = cancelled ? AppTheme.errorColor : theme.colorScheme.primary;
    final d = detail ? (occurrence ?? eventDate(event)) : eventDate(event);

    Widget line(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: muted),
          AppSpacing.h4,
          Expanded(
            child: Text(
              text,
              style: AppTypography.sans(
                fontSize: AppTypography.label14,
                color: muted,
              ),
            ),
          ),
        ],
      ),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.br24,
        side: BorderSide(
          color: cancelled
              ? AppTheme.errorColor.withValues(alpha: 0.5)
              : (isDark ? AppTheme.outlineDark : AppTheme.outlineLight),
          width: 1,
        ),
      ),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: accent, width: 4)),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16,
          AppSpacing.s12,
          AppSpacing.s4,
          AppSpacing.s12,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: HeroDetailTarget(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ActivityPill(kind: eventKind(event)),
                      ),
                    ),
                    if (cancelled)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              PhosphorIconsRegular.xCircle,
                              size: 16,
                              color: AppTheme.errorColor,
                            ),
                            AppSpacing.h4,
                            Text(
                              'CANCELADO',
                              style: AppTypography.sans(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.errorColor,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Text(
                      title,
                      style:
                          AppTypography.sans(
                            fontSize: AppTypography.body16,
                            fontWeight: FontWeight.w700,
                            color: cancelled
                                ? AppTheme.errorColor
                                : theme.colorScheme.onSurface,
                          ).copyWith(
                            decoration: cancelled
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                    ),
                    if ((cancelled || detail) && d != null)
                      line(
                        PhosphorIconsRegular.calendar,
                        '${d.day} de ${_monthNames[d.month - 1]} ${d.year}',
                      ),
                    if (time.isNotEmpty) line(PhosphorIconsRegular.clock, time),
                    if (location != null && location.isNotEmpty)
                      line(PhosphorIconsRegular.mapPin, location),
                    if (rec != null)
                      line(PhosphorIconsRegular.repeat, recurrenceLabel(rec)),
                    if (notes != null && notes.isNotEmpty)
                      line(PhosphorIconsRegular.note, notes),
                    if (cancelled &&
                        cancelReason != null &&
                        cancelReason.isNotEmpty)
                      line(PhosphorIconsRegular.info, 'Motivo: $cancelReason'),
                  ],
                ),
              ),
            ),
            if (!cancelled && !detail)
              PopupMenuButton<String>(
                tooltip: 'Opciones del evento',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                icon: Icon(
                  PhosphorIconsRegular.dotsThreeVertical,
                  color: muted,
                ),
                onSelected: (v) {
                  if (v == 'cancel') _cancelEvent(event, occurrence: occurrence);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'cancel',
                    child: Row(
                      children: [
                        Icon(
                          PhosphorIconsRegular.xCircle,
                          size: 20,
                          color: AppTheme.errorColor,
                        ),
                        SizedBox(width: 12),
                        Text('Cancelar evento'),
                      ],
                    ),
                  ),
                ],
              )
            else
              const SizedBox(width: AppSpacing.s12),
          ],
        ),
      ),
    );
  }
}
