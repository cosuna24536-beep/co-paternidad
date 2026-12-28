import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../widgets/app_illustration.dart';
import '../theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/family_service.dart';
import '../services/haptic_feedback_service.dart';
import '../services/pdf_report_service.dart';
import '../services/analytics_service.dart';
import '../services/play_services.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/shimmer_loader.dart';
import '../widgets/app_notice.dart';

class CustodyHistoryScreen extends StatefulWidget {
  const CustodyHistoryScreen({super.key});

  @override
  State<CustodyHistoryScreen> createState() => _CustodyHistoryScreenState();
}

class _CustodyHistoryScreenState extends State<CustodyHistoryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  bool _isExporting = false;

  List<dynamic> _swaps = [];
  List<dynamic> _checkins = [];
  Map<String, dynamic>? _custody;
  List<Map<String, dynamic>> _children = [];

  String _swapFilter = 'all'; // 'all', 'accepted', 'pending', 'rejected'
  String _checkinFilter = 'all'; // 'all', 'confirmed', 'pending'

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadHistory();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        familyService.fetchCustodySwaps(),
        familyService.fetchCheckins(),
        familyService.fetchCustody(),
        familyService.fetchChildren(),
      ]);

      if (!mounted) return;
      final rawCustody = results[2] as Map<String, dynamic>?;
      setState(() {
        _swaps = results[0] as List<dynamic>? ?? [];
        _checkins = results[1] as List<dynamic>? ?? [];
        _custody = (rawCustody?['arrangement'] as Map<String, dynamic>?) ?? rawCustody;
        _children = results[3] as List<Map<String, dynamic>>? ?? [];
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _exportPdfReport() async {
    AppHaptics.selection();
    setState(() => _isExporting = true);

    try {
      final familyName = await familyService.fetchFamilyName() ?? 'Familia';
      final childNames = _children.isNotEmpty
          ? _children.map((c) => c['displayName'] ?? 'Hijo').join(', ')
          : 'Hijos';

      await pdfReportService.previewCustodyReport(
        familyName: familyName,
        custody: _custody,
        swaps: _swaps,
        checkins: _checkins,
        childName: childNames,
      );
      AppHaptics.success();
      analyticsService.logPdfExported(reportType: 'custody_dossier_sha256');
      playServices.recordMilestoneAndRequestReview('pdf_dossier_export');
    } catch (e) {
      AppHaptics.warning();
      if (!mounted) return;
      showAppToast(context, 'No pudimos exportar el reporte. Revisa tu conexión e inténtalo de nuevo.');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  List<dynamic> get _filteredSwaps {
    if (_swapFilter == 'all') return _swaps;
    if (_swapFilter == 'accepted') return _swaps.where((s) => s['status'] == 'accepted').toList();
    if (_swapFilter == 'pending') return _swaps.where((s) => s['status'] == 'pending' || s['status'] == 'counter_proposed').toList();
    if (_swapFilter == 'rejected') return _swaps.where((s) => s['status'] == 'rejected' || s['status'] == 'expired' || s['status'] == 'cancelled').toList();
    return _swaps;
  }

  List<dynamic> get _filteredCheckins {
    if (_checkinFilter == 'all') return _checkins;
    if (_checkinFilter == 'confirmed') return _checkins.where((c) => c['confirmed_at'] != null).toList();
    if (_checkinFilter == 'pending') return _checkins.where((c) => c['confirmed_at'] == null).toList();
    return _checkins;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Bitácora y Reportes',
          style: AppTypography.sans(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(PhosphorIconsRegular.arrowsClockwise),
            onPressed: _loadHistory,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelStyle: AppTypography.sans(fontWeight: FontWeight.bold, fontSize: 14),
          indicatorColor: theme.colorScheme.primary,
          tabs: const [
            Tab(icon: Icon(PhosphorIconsRegular.arrowsLeftRight, size: 20), text: 'Intercambios'),
            Tab(icon: Icon(PhosphorIconsRegular.mapPin, size: 20), text: 'Entregas'),
          ],
        ),
      ),
      body: _isLoading
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  ShimmerListCard(),
                  SizedBox(height: 12),
                  ShimmerListCard(),
                  SizedBox(height: 12),
                  ShimmerListCard(),
                ],
              ),
            )
          : Column(
              children: [
                _buildMetricsBanner(isDark),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildSwapsTab(isDark),
                      _buildCheckinsTab(isDark),
                    ],
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isExporting ? null : _exportPdfReport,
        backgroundColor: AppTheme.primaryLight,
        foregroundColor: Colors.white,
        icon: const Icon(PhosphorIconsRegular.fileText, size: 20),
        label: Text(
          _isExporting ? 'Generando...' : 'Exportar Expediente PDF',
          style: AppTypography.sans(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildMetricsBanner(bool isDark) {
    final acceptedCount = _swaps.where((s) => s['status'] == 'accepted').length;
    final confirmedCheckins = _checkins.where((c) => c['confirmed_at'] != null).length;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildMetricStat('Acuerdos', '$acceptedCount', AppTheme.secondaryDark, isDark),
          Container(width: 1, height: 32, color: (isDark ? AppTheme.outlineDark : AppTheme.outlineLight)),
          _buildMetricStat('Solicitudes', '${_swaps.length}', AppTheme.primaryDark, isDark),
          Container(width: 1, height: 32, color: (isDark ? AppTheme.outlineDark : AppTheme.outlineLight)),
          _buildMetricStat('Entregas', '$confirmedCheckins', AppTheme.tertiaryDark, isDark),
        ],
      ),
    );
  }

  Widget _buildMetricStat(String label, String value, Color color, bool isDark) {
    return Column(
      children: [
        Text(
          value,
          style: AppTypography.sans(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: AppTypography.sans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: (isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight),
          ),
        ),
      ],
    );
  }

  Widget _buildSwapsTab(bool isDark) {
    final list = _filteredSwaps;

    return Column(
      children: [
        // Filtros de chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              _buildFilterChip('Todos (${_swaps.length})', 'all', _swapFilter, (v) => setState(() => _swapFilter = v)),
              const SizedBox(width: 8),
              _buildFilterChip('Aceptados', 'accepted', _swapFilter, (v) => setState(() => _swapFilter = v)),
              const SizedBox(width: 8),
              _buildFilterChip('Pendientes', 'pending', _swapFilter, (v) => setState(() => _swapFilter = v)),
              const SizedBox(width: 8),
              _buildFilterChip('Rechazados/Expirados', 'rejected', _swapFilter, (v) => setState(() => _swapFilter = v)),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, 96),
                    child: EmptyStateCard(
                      icon: PhosphorIconsRegular.arrowsLeftRight,
                      illustration: AppIllustrations.swaps,
                      title: 'Sin intercambios registrados',
                      description: 'No hay solicitudes de intercambio que coincidan con el filtro seleccionado.',
                    ),
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    80 + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: list.length,
                  itemBuilder: (ctx, i) => _buildSwapHistoryItem(list[i] as Map<String, dynamic>, isDark),
                ),
        ),
      ],
    );
  }

  Widget _buildCheckinsTab(bool isDark) {
    final list = _filteredCheckins;

    return Column(
      children: [
        // Filtros de chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              _buildFilterChip('Todos (${_checkins.length})', 'all', _checkinFilter, (v) => setState(() => _checkinFilter = v)),
              const SizedBox(width: 8),
              _buildFilterChip('Confirmados', 'confirmed', _checkinFilter, (v) => setState(() => _checkinFilter = v)),
              const SizedBox(width: 8),
              _buildFilterChip('Pendientes', 'pending', _checkinFilter, (v) => setState(() => _checkinFilter = v)),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, 96),
                    child: EmptyStateCard(
                      icon: PhosphorIconsRegular.mapPin,
                      illustration: AppIllustrations.checkins,
                      title: 'Sin registros de entrega',
                      description: 'No hay marcas de llegada o recepción registradas con el filtro actual.',
                    ),
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    80 + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: list.length,
                  itemBuilder: (ctx, i) => _buildCheckinHistoryItem(list[i] as Map<String, dynamic>, isDark),
                ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, String value, String current, ValueChanged<String> onSelected) {
    final isSelected = current == value;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      selected: isSelected,
      onSelected: (_) {
        AppHaptics.selection();
        onSelected(value);
      },
    );
  }

  Widget _buildSwapHistoryItem(Map<String, dynamic> item, bool isDark) {
    final status = item['status'] as String? ?? 'pending';
    final original = item['original_date'] ?? '—';
    final proposed = item['proposed_date'] ?? 'Día libre';
    final requester = item['requester_name'] ?? 'Otro progenitor';
    final reason = item['reason'] as String?;
    final hash = item['hash'] as String?;

    Color badgeColor;
    String badgeText;
    switch (status) {
      case 'accepted':
        badgeColor = AppTheme.secondaryDark;
        badgeText = 'Aceptado';
        break;
      case 'rejected':
        badgeColor = AppTheme.errorColor;
        badgeText = 'Rechazado';
        break;
      case 'counter_proposed':
        badgeColor = AppTheme.tertiaryDark;
        badgeText = 'Contrapropuesta';
        break;
      case 'expired':
        badgeColor = AppTheme.onSurfaceVariantLight;
        badgeText = 'Expirado';
        break;
      case 'cancelled':
        badgeColor = AppTheme.onSurfaceVariantLight;
        badgeText = 'Cancelado';
        break;
      default:
        badgeColor = AppTheme.primaryDark;
        badgeText = 'Pendiente';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: (isDark ? AppTheme.outlineDark : AppTheme.outlineLight)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(color: badgeColor, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                'Solicitó: $requester',
                style: TextStyle(fontSize: 12, color: (isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '$original  ➔  $proposed',
                style: AppTypography.sans(fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          if (reason != null && reason.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Motivo: "$reason"',
              style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: (isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight)),
            ),
          ],
          if (hash != null && hash.isNotEmpty) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: hash));
                AppHaptics.selection();
                showAppToast(context, 'Hash SHA-256 copiado al portapapeles');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.backgroundDark : AppTheme.backgroundLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(PhosphorIconsRegular.sealCheck, size: 12, color: AppTheme.secondaryDark),
                    const SizedBox(width: 4),
                    Text(
                      'Firma SHA-256: ${hash.substring(0, 14)}...',
                      style: GoogleFonts.jetBrainsMono(fontSize: 12, color: (isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight)),
                    ),
                    const SizedBox(width: 4),
                    Icon(PhosphorIconsRegular.copy, size: 11, color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCheckinHistoryItem(Map<String, dynamic> item, bool isDark) {
    final checkinTime = item['checkin_time'] as String?;
    final confirmedAt = item['confirmed_at'] as String?;
    final userName = item['user_name'] ?? 'Otro progenitor';
    final isConfirmed = confirmedAt != null;

    String formatDt(String? raw) {
      if (raw == null) return '—';
      try {
        final dt = DateTime.parse(raw).toLocal();
        return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} hrs';
      } catch (_) {
        return raw;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: (isDark ? AppTheme.outlineDark : AppTheme.outlineLight)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isConfirmed
                      ? AppTheme.secondaryDark.withValues(alpha: 0.12)
                      : AppTheme.primaryDark.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isConfirmed ? 'Entrega Confirmada' : 'En espera de recepción',
                  style: TextStyle(
                    color: isConfirmed ? AppTheme.secondaryDark : AppTheme.primaryDark,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                'Por: $userName',
                style: TextStyle(fontSize: 12, color: (isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(PhosphorIconsRegular.mapPin, size: 16, color: AppTheme.primaryLight),
              const SizedBox(width: 8),
              Text('Llegada: ${formatDt(checkinTime)}', style: AppTypography.sans(fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                isConfirmed ? PhosphorIconsFill.checkCircle : PhosphorIconsRegular.clock,
                size: 16,
                color: isConfirmed
                    ? AppTheme.secondaryDark
                    : (isDark
                        ? AppTheme.onSurfaceVariantDark
                        : AppTheme.onSurfaceVariantLight),
              ),
              const SizedBox(width: 8),
              Text(
                'Recepción: ${formatDt(confirmedAt)}',
                style: AppTypography.sans(
                  fontSize: 12,
                  color: isDark
                      ? AppTheme.onSurfaceVariantDark
                      : AppTheme.onSurfaceVariantLight,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

