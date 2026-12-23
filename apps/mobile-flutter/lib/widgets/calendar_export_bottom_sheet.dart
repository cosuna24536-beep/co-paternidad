import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';
import 'package:flutter/material.dart';
import '../services/analytics_service.dart';
import '../services/calendar_export_service.dart';
import '../services/haptic_feedback_service.dart';

class CalendarExportBottomSheet extends StatefulWidget {
  final List<dynamic> events;
  final Map<String, dynamic>? custody;
  final List<Map<String, dynamic>> holidays;
  final List<dynamic> swaps;
  final CalendarExportStatus initialStatus;
  final VoidCallback onExportCompleted;

  const CalendarExportBottomSheet({
    super.key,
    required this.events,
    this.custody,
    this.holidays = const [],
    this.swaps = const [],
    required this.initialStatus,
    required this.onExportCompleted,
  });

  static Future<void> show(
    BuildContext context, {
    required List<dynamic> events,
    Map<String, dynamic>? custody,
    List<Map<String, dynamic>> holidays = const [],
    List<dynamic> swaps = const [],
    required CalendarExportStatus status,
    required VoidCallback onExportCompleted,
  }) {
    AppHaptics.selection();
    return showModalBottomSheet(sheetAnimationStyle: AppMotion.sheetStyle(context), 
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CalendarExportBottomSheet(
        events: events,
        custody: custody,
        holidays: holidays,
        swaps: swaps,
        initialStatus: status,
        onExportCompleted: onExportCompleted,
      ),
    );
  }

  @override
  State<CalendarExportBottomSheet> createState() => _CalendarExportBottomSheetState();
}

class _CalendarExportBottomSheetState extends State<CalendarExportBottomSheet> {
  int _selectedMonths = 3;
  bool _isExporting = false;
  late CalendarExportStatus _status;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) {
      return 'hace ${diff.inMinutes <= 1 ? "un momento" : "${diff.inMinutes} minutos"}';
    } else if (diff.inHours < 24) {
      return 'hace ${diff.inHours} horas';
    } else if (diff.inDays == 1) {
      return 'ayer a las ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } else {
      return '${dt.day}/${dt.month}/${dt.year}';
    }
  }

  Future<void> _handleExport() async {
    final isUpdate = _status.state == CalendarSyncState.hasPendingUpdates;
    setState(() => _isExporting = true);
    final success = await CalendarExportService.exportToAndroidDevice(
      context,
      events: widget.events,
      custody: widget.custody,
      holidays: widget.holidays,
      monthsAhead: _selectedMonths,
    );

    if (mounted) {
      setState(() => _isExporting = false);
      if (success) {
        if (isUpdate) {
          analyticsService.logCalendarUpdated(eventCount: widget.events.length);
        } else {
          analyticsService.logCalendarExported(
            monthsAhead: _selectedMonths,
            eventCount: widget.events.length,
          );
        }
        widget.onExportCompleted();
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isUpdate = _status.state == CalendarSyncState.hasPendingUpdates;
    final isFirstTime = _status.state == CalendarSyncState.neverExported;

    final primaryColor = isUpdate ? AppTheme.tertiaryDark : AppTheme.primaryDark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.backgroundDark : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        12,
        24,
        MediaQuery.of(context).padding.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Barra de arrastre superior
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),

          // Encabezado
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  isUpdate ? PhosphorIconsRegular.arrowsClockwise : PhosphorIconsRegular.deviceMobile,
                  color: primaryColor,
                  size: 26,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isUpdate
                          ? 'Actualizar en tu teléfono'
                          : isFirstTime
                              ? 'Pasar al calendario del móvil'
                              : 'Agenda en tu teléfono',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Google Calendar / Calendario de Android',
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Tarjeta de estado
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isUpdate
                  ? AppTheme.tertiaryDark.withValues(alpha: 0.1)
                  : isDark
                      ? AppTheme.surfaceDark
                      : AppTheme.backgroundLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isUpdate
                    ? AppTheme.tertiaryDark.withValues(alpha: 0.3)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isUpdate
                      ? PhosphorIconsRegular.bellRinging
                      : isFirstTime
                          ? PhosphorIconsRegular.info
                          : PhosphorIconsFill.checkCircle,
                  size: 20,
                  color: isUpdate
                      ? AppTheme.tertiaryLight
                      : isFirstTime
                          ? theme.colorScheme.primary
                          : AppTheme.secondaryDark,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isUpdate
                        ? 'Se registraron cambios en la custodia o nuevos eventos desde la última extracción. Actualiza para verlos en tu móvil.'
                        : isFirstTime
                            ? 'Extrae tus turnos de custodia, días festivos y citas médicas para verlos directamente en tu calendario diario sin sincronizaciones complejas.'
                            : 'Tu calendario fue transferido ${_formatDate(_status.lastExportDate!)}. Puedes volver a extraerlo cuando desees.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceLight,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Selector de rango (3 meses / 6 meses)
          Row(
            children: [
              Text(
                'Período a transferir:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                ),
              ),
              const Spacer(),
              ChoiceChip(
                label: const Text('3 Meses'),
                selected: _selectedMonths == 3,
                onSelected: (val) {
                  if (val) {
                    AppHaptics.selection();
                    setState(() => _selectedMonths = 3);
                  }
                },
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('6 Meses'),
                selected: _selectedMonths == 6,
                onSelected: (val) {
                  if (val) {
                    AppHaptics.selection();
                    setState(() => _selectedMonths = 6);
                  }
                },
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Botón de acción principal
          FilledButton.icon(
            onPressed: _isExporting ? null : _handleExport,
            icon: _isExporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : Icon(isUpdate ? PhosphorIconsRegular.arrowsClockwise : PhosphorIconsRegular.downloadSimple),
            label: Text(
              _isExporting
                  ? 'Preparando agenda...'
                  : isUpdate
                      ? 'Actualizar eventos en mi teléfono'
                      : 'Transferir a mi calendario',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Nota al pie amigable para Android
          Center(
            child: Text(
              'Se abrirá tu app de calendario para guardar los eventos en 1 toque.',
              style: TextStyle(
                fontSize: 12,
                color: theme.textTheme.bodySmall?.color,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

