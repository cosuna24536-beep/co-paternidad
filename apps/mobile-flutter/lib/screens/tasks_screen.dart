import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../widgets/app_illustration.dart';
import '../widgets/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/family_service.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/shimmer_loader.dart';
import '../theme/app_theme.dart';
import '../widgets/app_notice.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _tasks = [];
  List<Map<String, dynamic>> _children = [];
  List<Map<String, dynamic>> _members = [];
  String _selectedFilter = 'all'; // 'all', 'pending', 'completed'

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final results = await Future.wait<dynamic>([
      familyService.fetchTasks(),
      familyService.fetchChildren(),
      familyService.fetchMembers(),
    ]);

    if (!mounted) return;
    setState(() {
      _tasks = results[0] as List<Map<String, dynamic>>;
      _children = results[1] as List<Map<String, dynamic>>;
      _members = results[2] as List<Map<String, dynamic>>;
      _isLoading = false;
    });
  }

  List<Map<String, dynamic>> get _filteredTasks {
    if (_selectedFilter == 'pending') {
      return _tasks.where((t) => t['status'] != 'completed').toList();
    }
    if (_selectedFilter == 'completed') {
      return _tasks.where((t) => t['status'] == 'completed').toList();
    }
    return _tasks;
  }

  Color _priorityColor(String? priority, bool isDark) {
    switch (priority) {
      case 'high':
        return AppTheme.errorColor;
      case 'low':
        return isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight;
      default:
        return isDark ? AppTheme.tertiaryDark : AppTheme.tertiaryLight;
    }
  }

  String _priorityLabel(String? priority) {
    switch (priority) {
      case 'high':
        return 'Alta';
      case 'low':
        return 'Baja';
      default:
        return 'Media';
    }
  }

  IconData _categoryIcon(String? category) {
    switch (category) {
      case 'tramites':
        return PhosphorIconsRegular.identificationCard;
      case 'escuela':
        return PhosphorIconsRegular.graduationCap;
      case 'salud':
        return PhosphorIconsRegular.firstAidKit;
      case 'compras':
        return PhosphorIconsRegular.bag;
      default:
        return PhosphorIconsRegular.checkCircle;
    }
  }

  String _categoryLabel(String? category) {
    switch (category) {
      case 'tramites':
        return 'Trámites';
      case 'escuela':
        return 'Escuela';
      case 'salud':
        return 'Salud';
      case 'compras':
        return 'Compras';
      default:
        return 'General';
    }
  }

  Future<void> _toggleTaskStatus(Map<String, dynamic> task) async {
    final isDone = task['status'] == 'completed';
    final newStatus = isDone ? 'pending' : 'completed';

    HapticFeedback.lightImpact();
    setState(() {
      task['status'] = newStatus;
    });

    final success = await familyService.updateTask(
      task['id'] as String,
      status: newStatus,
    );

    if (!success && mounted) {
      setState(() {
        task['status'] = isDone ? 'completed' : 'pending';
      });
      showAppToast(context, 'Error al actualizar la tarea', duration: const Duration(seconds: 5));
    }
  }

  Future<void> _showAddTaskDialog([Map<String, dynamic>? editingTask]) async {
    final titleController = TextEditingController(text: editingTask?['title'] as String? ?? '');
    final descController = TextEditingController(text: editingTask?['description'] as String? ?? '');
    String category = editingTask?['category'] as String? ?? 'general';
    String priority = editingTask?['priority'] as String? ?? 'medium';
    String? selectedChildId = editingTask?['child_id'] as String?;
    String? selectedUserId = editingTask?['assigned_to_user_id'] as String?;
    String? dueDate = editingTask?['due_date'] as String?;

    final checklist = <Map<String, dynamic>>[];
    if (editingTask?['checklist'] is List) {
      for (final item in editingTask!['checklist'] as List) {
        if (item is Map) {
          checklist.add(Map<String, dynamic>.from(item));
        }
      }
    }
    final checkItemController = TextEditingController();

    await showModalBottomSheet<void>(sheetAnimationStyle: AppMotion.sheetStyle(context), 
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          final theme = Theme.of(modalCtx);
          final isDark = theme.brightness == Brightness.dark;

          return Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(modalCtx).viewInsets.bottom +
                  MediaQuery.paddingOf(modalCtx).bottom +
                  AppSpacing.s24,
              top: AppSpacing.s24,
              left: AppSpacing.s24,
              right: AppSpacing.s24,
            ),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.r32)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        editingTask == null ? 'Nueva Tarea Compartida' : 'Editar Tarea',
                        style: AppTypography.sans(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      IconButton(tooltip: 'Cerrar', 
                        icon: const Icon(PhosphorIconsRegular.x),
                        onPressed: () => Navigator.pop(modalCtx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: 'Título de la tarea *',
                      hintText: 'Ej. Renovar pasaporte de Sofía',
                      border: OutlineInputBorder(borderRadius: AppRadius.br16),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Descripción o notas (opcional)',
                      border: OutlineInputBorder(borderRadius: AppRadius.br16),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: category,
                          decoration: InputDecoration(
                            labelText: 'Categoría',
                            border: OutlineInputBorder(borderRadius: AppRadius.br16),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'general', child: Text('General')),
                            DropdownMenuItem(value: 'tramites', child: Text('Trámites')),
                            DropdownMenuItem(value: 'escuela', child: Text('Escuela')),
                            DropdownMenuItem(value: 'salud', child: Text('Salud')),
                            DropdownMenuItem(value: 'compras', child: Text('Compras')),
                          ],
                          onChanged: (v) => setModalState(() => category = v ?? 'general'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: priority,
                          decoration: InputDecoration(
                            labelText: 'Prioridad',
                            border: OutlineInputBorder(borderRadius: AppRadius.br16),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'low', child: Text('Baja')),
                            DropdownMenuItem(value: 'medium', child: Text('Media')),
                            DropdownMenuItem(value: 'high', child: Text('Alta')),
                          ],
                          onChanged: (v) => setModalState(() => priority = v ?? 'medium'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: selectedChildId,
                          decoration: InputDecoration(
                            labelText: 'Hijo/a',
                            border: OutlineInputBorder(borderRadius: AppRadius.br16),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          items: [
                            const DropdownMenuItem(value: null, child: Text('Toda la familia')),
                            ..._children.map((c) => DropdownMenuItem(
                                  value: c['id'] as String,
                                  child: Text(c['displayName'] ?? c['name'] ?? 'Hijo'),
                                )),
                          ],
                          onChanged: (v) => setModalState(() => selectedChildId = v),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: selectedUserId,
                          decoration: InputDecoration(
                            labelText: 'Asignar a',
                            border: OutlineInputBorder(borderRadius: AppRadius.br16),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          items: [
                            const DropdownMenuItem(value: null, child: Text('Cualquiera')),
                            ..._members.map((m) => DropdownMenuItem(
                                  value: m['id'] as String,
                                  child: Text(m['displayName'] ?? m['email'] ?? 'Padre/Madre'),
                                )),
                          ],
                          onChanged: (v) => setModalState(() => selectedUserId = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: modalCtx,
                        initialDate: dueDate != null ? DateTime.tryParse(dueDate!) ?? now : now,
                        firstDate: now.subtract(const Duration(days: 30)),
                        lastDate: now.add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        setModalState(() {
                          dueDate =
                              '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: theme.colorScheme.outlineVariant),
                        borderRadius: AppRadius.br16,
                      ),
                      child: Row(
                        children: [
                          Icon(PhosphorIconsRegular.calendar, size: 18, color: theme.colorScheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            dueDate != null ? 'Fecha límite: $dueDate' : 'Sin fecha límite (Toca para fijar)',
                            style: AppTypography.sans(fontSize: 14),
                          ),
                          if (dueDate != null) ...[
                            const Spacer(),
                            IconButton(tooltip: 'Quitar fecha límite', 
                              icon: const Icon(PhosphorIconsRegular.x, size: 16),
                              onPressed: () => setModalState(() => dueDate = null),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Pasos / Checklist:', style: AppTypography.sans(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  ...checklist.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final item = entry.value;
                    return Row(
                      children: [
                        Checkbox(
                          value: item['completed'] == true,
                          onChanged: (val) {
                            setModalState(() => item['completed'] = val);
                          },
                        ),
                        Expanded(child: Text(item['item'] as String? ?? '')),
                        IconButton(tooltip: 'Quitar paso', 
                          icon: const Icon(PhosphorIconsRegular.minusCircle, size: 18, color: AppTheme.errorColor),
                          onPressed: () {
                            setModalState(() => checklist.removeAt(idx));
                          },
                        ),
                      ],
                    );
                  }),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: checkItemController,
                          decoration: const InputDecoration(
                            hintText: 'Añadir paso al checklist...',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                          ),
                        ),
                      ),
                      IconButton(tooltip: 'Añadir paso', 
                        icon: Icon(PhosphorIconsFill.plusCircle, color: AppTheme.primaryLight),
                        onPressed: () {
                          final text = checkItemController.text.trim();
                          if (text.isNotEmpty) {
                            setModalState(() {
                              checklist.add({'item': text, 'completed': false});
                              checkItemController.clear();
                            });
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryLight,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
                      ),
                      onPressed: () async {
                        final title = titleController.text.trim();
                        if (title.isEmpty) {
                          showAppToast(modalCtx, 'Ingresa un título para la tarea');
                          return;
                        }

                        Navigator.pop(modalCtx);
                        HapticFeedback.lightImpact();

                        if (editingTask == null) {
                          await familyService.createTask(
                            title: title,
                            description: descController.text.trim(),
                            childId: selectedChildId,
                            category: category,
                            priority: priority,
                            dueDate: dueDate,
                            assignedToUserId: selectedUserId,
                            checklist: checklist,
                          );
                        } else {
                          await familyService.updateTask(
                            editingTask['id'] as String,
                            title: title,
                            description: descController.text.trim(),
                            childId: selectedChildId,
                            category: category,
                            priority: priority,
                            dueDate: dueDate,
                            assignedToUserId: selectedUserId,
                            checklist: checklist,
                          );
                        }
                        _loadData();
                      },
                      child: Text(
                        editingTask == null ? 'Crear Tarea' : 'Guardar Cambios',
                        style: AppTypography.sans(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', width: 26, height: 26, excludeFromSemantics: true),
            const SizedBox(width: 8),
            Text(
              'Tareas Compartidas',
              style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface, fontSize: 16),
            ),
          ],
        ),
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(PhosphorIconsRegular.arrowsClockwise),
            onPressed: _loadData,
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: _isLoading
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: const [ShimmerListCard(), ShimmerListCard(), ShimmerListCard()],
            )
          : Column(
              children: [
                // Filtros de estado
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  width: double.infinity,
                  child: Wrap(
                    spacing: AppSpacing.s8,
                    runSpacing: AppSpacing.s8,
                    children: [
                      _buildFilterChip('all', 'Todas (${_tasks.length})', isDark),
                      _buildFilterChip(
                        'pending',
                        'Pendientes (${_tasks.where((t) => t['status'] != 'completed').length})',
                        isDark,
                      ),
                      _buildFilterChip(
                        'completed',
                        'Completadas (${_tasks.where((t) => t['status'] == 'completed').length})',
                        isDark,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _filteredTasks.isEmpty
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 104),
                          child: EmptyStateCard(
                            icon: PhosphorIconsRegular.checkCircle,
                            illustration: AppIllustrations.tasks,
                            title: 'Sin tareas en esta vista',
                            description: 'Organiza compras de útiles, trámites de pasaporte, uniformes o revisiones médicas sin confusiones.',
                            actionLabel: 'Crear Primera Tarea',
                            onActionPressed: () => _showAddTaskDialog(),
                          ),
                        )
                      : ListView.separated(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            8,
                            16,
                            104 + MediaQuery.paddingOf(context).bottom,
                          ),
                          itemCount: _filteredTasks.length,
                          separatorBuilder: (_, _) => AppSpacing.v12,
                          itemBuilder: (ctx, idx) => _buildTaskCard(_filteredTasks[idx], isDark),
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryLight,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
        icon: const Icon(PhosphorIconsRegular.listChecks),
        label: const Text('Nueva Tarea', style: TextStyle(fontWeight: FontWeight.bold)),
        onPressed: () => _showAddTaskDialog(),
      ),
    );
  }

  Widget _buildFilterChip(String value, String label, bool isDark) {
    final isSelected = _selectedFilter == value;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedFilter = value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s12,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryLight
              : (isDark ? AppTheme.surfaceElevatedDark : AppTheme.backgroundLight),
          borderRadius: AppRadius.br32,
          border: Border.all(
            color: isSelected
                ? AppTheme.primaryLight
                : (isDark ? AppTheme.outlineDark : AppTheme.outlineLight),
          ),
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            label,
            style: AppTypography.sans(
              fontSize: AppTypography.caption12,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              color: isSelected
                  ? Colors.white
                  : (isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTaskCard(Map<String, dynamic> task, bool isDark) {
    final isCompleted = task['status'] == 'completed';
    final title = task['title'] as String? ?? 'Tarea';
    final desc = task['description'] as String?;
    final priority = task['priority'] as String?;
    final category = task['category'] as String?;
    final childName = task['child_name'] as String?;
    final assignedTo = task['assigned_to_name'] as String?;
    final dueDate = task['due_date'] as String?;
    final checklist = (task['checklist'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final completedItems = checklist.where((i) => i['completed'] == true).length;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        borderRadius: AppRadius.br24,
        border: Border.all(
          color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  borderRadius: AppRadius.br16,
                  onTap: () => _toggleTaskStatus(task),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? AppTheme.secondaryDark
                              : Colors.transparent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isCompleted
                                ? AppTheme.secondaryDark
                                : (isDark
                                    ? AppTheme.onSurfaceVariantDark
                                    : AppTheme.onSurfaceVariantLight),
                            width: 2,
                          ),
                        ),
                        child: isCompleted
                            ? const Icon(PhosphorIconsRegular.check, size: 16, color: Colors.white)
                            : null,
                      ),
                    ),
                  ),
                ),
                AppSpacing.h8,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.sans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          decoration: isCompleted ? TextDecoration.lineThrough : null,
                          color: isCompleted
                              ? (isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight)
                              : (isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight),
                        ),
                      ),
                      if (desc != null && desc.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          desc,
                          style: AppTypography.sans(
                            fontSize: 12,
                            color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(PhosphorIconsRegular.dotsThreeVertical, size: 18, color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight),
                  onSelected: (action) async {
                    if (action == 'edit') {
                      _showAddTaskDialog(task);
                    } else if (action == 'delete') {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: const Text('¿Eliminar tarea?'),
                          content: const Text('Esta acción quitará la tarea para ambos padres.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
                            TextButton(
                              onPressed: () => Navigator.pop(c, true),
                              style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
                              child: const Text('Eliminar'),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await familyService.deleteTask(task['id'] as String);
                        _loadData();
                      }
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Editar')),
                    const PopupMenuItem(value: 'delete', child: Text('Eliminar', style: TextStyle(color: AppTheme.errorColor))),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                // Categoría
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.surfaceDark : AppTheme.backgroundLight,
                    borderRadius: AppRadius.br12,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_categoryIcon(category), size: 12, color: AppTheme.primaryLight),
                      const SizedBox(width: 4),
                      Text(
                        _categoryLabel(category),
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? AppTheme.primaryLight.withValues(alpha: 0.12) : AppTheme.primaryLight),
                      ),
                    ],
                  ),
                ),
                // Prioridad
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _priorityColor(priority, isDark).withValues(alpha: 0.15),
                    borderRadius: AppRadius.br12,
                  ),
                  child: Text(
                    'Prioridad ${_priorityLabel(priority)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _priorityColor(priority, isDark),
                    ),
                  ),
                ),
                // Hijo
                if (childName != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.primaryDark.withValues(alpha: 0.2)
                          : AppTheme.primaryLight.withValues(alpha: 0.12),
                      borderRadius: AppRadius.br12,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          PhosphorIconsRegular.baby,
                          size: 14,
                          color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          childName,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight),
                        ),
                      ],
                    ),
                  ),
                // Asignado
                if (assignedTo != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.secondaryDark.withValues(alpha: 0.2)
                          : AppTheme.secondaryLight.withValues(alpha: 0.14),
                      borderRadius: AppRadius.br12,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          PhosphorIconsRegular.user,
                          size: 14,
                          color: isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          assignedTo,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? AppTheme.secondaryDark : AppTheme.alertCoralTextLight),
                        ),
                      ],
                    ),
                  ),
                // Fecha
                if (dueDate != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.backgroundLight,
                      borderRadius: AppRadius.br12,
                      border: Border.all(color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(PhosphorIconsRegular.clock, size: 11, color: AppTheme.onSurfaceVariantLight),
                        const SizedBox(width: 4),
                        Text(
                          dueDate,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.onSurfaceVariantLight),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (checklist.isNotEmpty) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: checklist.isEmpty ? 0 : completedItems / checklist.length,
                backgroundColor: isDark ? AppTheme.surfaceElevatedDark : AppTheme.outlineLight,
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.secondaryDark),
                minHeight: 4,
                borderRadius: BorderRadius.circular(12),
              ),
              const SizedBox(height: 4),
              Text(
                '$completedItems de ${checklist.length} pasos completados',
                style: AppTypography.sans(fontSize: 12, color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
