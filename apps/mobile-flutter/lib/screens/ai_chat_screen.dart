import 'package:flutter/material.dart';
import '../widgets/typing_indicator.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/family_service.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';
import '../widgets/expediente_widgets.dart';
import '../widgets/touchable_scale.dart';
import '../widgets/app_motion.dart';
import '../widgets/shimmer_loader.dart';
import 'paywall_screen.dart';

class AiChatScreen extends StatefulWidget {
  final String? initialDraft;
  const AiChatScreen({super.key, this.initialDraft});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;
  int? _remainingTrialCalls;
  int _maxAiCalls = 0;
  String _aiPlan = 'free';
  bool _hasAiAccess = false;
  bool _isUnlimited = false;
  static const _aiDisclosureKey = 'ai_external_processing_disclosure_v1';

  static const _quickSuggestions = [
    (
      'Proponer cambio de horario',
      '¿Podrías ayudarme a redactar un mensaje neutral para proponer un cambio de horario de visita?',
    ),
    (
      'Pedir intercambio de día',
      '¿Podrías ayudarme a redactar un mensaje respetuoso para pedir intercambiar un día de custodia?',
    ),
    (
      'Comunicar gasto importante',
      '¿Podrías ayudarme a redactar un mensaje para comunicar un gasto importante relacionado con nuestro hijo/hija?',
    ),
    (
      'Responder con calma',
      '¿Podrías ayudarme a reformular un mensaje de forma calmada y constructiva?',
    ),
    (
      'Proponer actividad escolar',
      '¿Podrías ayudarme a redactar un mensaje para coordinar una actividad escolar importante?',
    ),
  ];
  static const _healthShortcuts = [
    ('Registrar síntoma', 'symptom', Icons.thermostat_outlined),
    ('Registrar cita', 'appointment', Icons.event_available_outlined),
    ('Registrar medicamento', 'medication', Icons.medication_outlined),
  ];

  Future<void> _registerHealth(String kind) async {
    final children = await familyService.fetchChildren();
    if (!mounted) return;
    if (children.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Agrega a tu hijo/a en Ajustes de Familia para registrar su salud.',
          ),
        ),
      );
      return;
    }
    final bool ok;
    if (kind == 'symptom') {
      ok = await showSymptomSheet(context, children: children);
    } else if (kind == 'appointment') {
      ok = await showAppointmentSheet(context, children: children);
    } else {
      ok = await showMedicationSheet(context, children: children);
    }
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Guardado en el expediente de salud.')),
      );
    }
  }

  static const _privacyPolicyUrl =
      'https://coparentingmx-legal.web.app/legal/privacy.html';

  @override
  void initState() {
    super.initState();
    if (widget.initialDraft != null && widget.initialDraft!.isNotEmpty) {
      _messageController.text = widget.initialDraft!;
    }
    _loadAiStatus();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadAiStatus() async {
    final status = await familyService.getAiStatus();
    if (!mounted) return;
    setState(() {
      _isUnlimited = status['isUnlimited'] == true;
      _remainingTrialCalls = status['remaining'] as int?;
      _aiPlan = status['plan'] as String? ?? 'free';
      final rawMax = status['maxCalls'] as int? ?? 0;
      _maxAiCalls = rawMax > 0 ? rawMax : (_aiPlan == 'plus' ? 40 : 10);
      _hasAiAccess =
          status['hasAccess'] == true || (_remainingTrialCalls ?? 0) > 0;
    });
  }

  Future<bool> _confirmAiDataProcessing() async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(_aiDisclosureKey) == true) return true;
    if (!mounted) return false;

    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Antes de usar el asistente de IA'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Si continúas, el texto que envíes y el contexto de esta conversación se procesarán mediante Groq Cloud AI para generar respuestas rápidas y neutrales de mediación. El proveedor procesa las consultas conforme a su política estándar de seguridad.',
              ),
              const SizedBox(height: 12),
              const Text(
                'No escribas nombres completos, datos de contacto ni información médica identificable. El asistente es opcional y no sustituye asesoría profesional.',
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () async {
                  try {
                    await launchUrl(
                      Uri.parse(_privacyPolicyUrl),
                      mode: LaunchMode.externalApplication,
                    );
                  } catch (_) {}
                },
                icon: const Icon(Icons.privacy_tip_outlined),
                label: const Text('Leer aviso de privacidad'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Ahora no'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Entiendo y continuar'),
          ),
        ],
      ),
    );
    if (accepted != true) return false;
    await preferences.setBool(_aiDisclosureKey, true);
    return true;
  }

  // Cada mensaje: { role, content, time, eventProposal? }
  final List<Map<String, dynamic>> _messages = [
    {
      'role': 'assistant',
      'content':
          'Soy una herramienta de IA para ayudar a redactar mensajes neutrales y proponer actividades. No soy mediador ni profesional legal, médico o terapéutico. No se crearán eventos sin que confirmes la propuesta.',
      'time': _nowString(),
      'eventProposal': null,
    },
  ];

  static String _nowString() {
    final now = DateTime.now();
    final h = now.hour.toString().padLeft(2, '0');
    final m = now.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    if (!_hasAiAccess) {
      _showLimitReachedDialog();
      return;
    }
    if (familyService.familyId == null) {
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content':
              'Primero crea o únete a una familia para usar el asistente.',
          'time': _nowString(),
          'eventProposal': null,
        });
      });
      return;
    }
    if (!await _confirmAiDataProcessing() || !mounted) return;

    setState(() {
      _messages.add({
        'role': 'user',
        'content': text,
        'time': _nowString(),
        'eventProposal': null,
      });
      _isTyping = true;
    });
    _messageController.clear();
    _scrollToBottom();

    // sendAiChatMessage ahora devuelve Map con message y eventProposal
    final messagesForApi = _messages
        .where((m) => m['role'] == 'user' || m['role'] == 'assistant')
        .map(
          (m) => {
            'role': m['role'] as String,
            'content': m['content'] as String,
          },
        )
        .toList();

    final result = await familyService.sendAiChatMessage(messagesForApi);

    if (result['trialLimitReached'] == true ||
        result['monthlyLimitReached'] == true ||
        result['subscriptionRequired'] == true) {
      setState(() {
        _isTyping = false;
        _remainingTrialCalls = 0;
        _hasAiAccess = false;
      });
      _showLimitReachedDialog();
      return;
    }

    setState(() {
      _isTyping = false;
      final message = result['message'] as String?;
      final eventProposal = result['eventProposal'];

      if (result['aiUsage'] != null) {
        final aiUsage = result['aiUsage'] as Map<String, dynamic>;
        _isUnlimited = aiUsage['isUnlimited'] == true;
        _remainingTrialCalls = aiUsage['remaining'] as int?;
        _maxAiCalls = aiUsage['maxCalls'] as int? ?? _maxAiCalls;
        _aiPlan = aiUsage['plan'] as String? ?? _aiPlan;
        _hasAiAccess = (_remainingTrialCalls ?? 0) > 0 || _isUnlimited;
      }

      if (message != null && message.isNotEmpty) {
        _messages.add({
          'role': 'assistant',
          'content': message,
          'time': _nowString(),
          'eventProposal': eventProposal,
        });
      } else {
        // Motor de Mediación Asertiva Local (Método BIFF para Copaternidad)
        _messages.add({
          'role': 'assistant',
          'content':
              'No pudimos completar la consulta. Intenta de nuevo en unos momentos.',
          'time': _nowString(),
          'eventProposal': null,
        });
      }
    });
    _scrollToBottom();
  }

  void _showLimitReachedDialog() {
    final title = _aiPlan == 'free'
        ? 'IA disponible en planes de pago'
        : 'Límite de IA alcanzado';
    final message = _aiPlan == 'free'
        ? 'El plan Gratis no incluye IA. Esencial incluye 10 consultas al mes y Plus incluye 40 por familia.'
        : _aiPlan == 'plus' && _maxAiCalls == 10
        ? 'Durante la prueba de Plus puedes usar hasta 10 consultas de IA.'
        : 'Usaste las $_maxAiCalls consultas de IA disponibles en tu plan este mes. El cupo se renueva al comenzar el siguiente mes.';
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryLight.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.auto_awesome,
                color: AppTheme.primaryLight,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.onSurfaceLight,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.backgroundLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.outlineLight),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.workspace_premium,
                    color: AppTheme.primaryLight,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Esencial incluye 10 consultas IA al mes; Plus incluye 40 por familia al mes.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.onSurfaceLight,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Más tarde',
              style: TextStyle(color: AppTheme.onSurfaceVariantLight),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final sub = await familyService.fetchSubscription();
              if (!mounted) return;
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PaywallScreen(subscription: sub),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryLight,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Ver planes'),
          ),
        ],
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 80), () {
        if (!mounted || !_scrollController.hasClients) return;
        final target = _scrollController.position.maxScrollExtent;
        if (MediaQuery.disableAnimationsOf(context)) {
          _scrollController.jumpTo(target);
        } else {
          _scrollController.animateTo(
            target,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
          );
        }
      });
    });
  }

  String _cleanMarkdownText(String input) {
    return input
        .replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => m.group(1)!)
        .replaceAllMapped(RegExp(r'__(.+?)__'), (m) => m.group(1)!)
        .replaceAllMapped(
          RegExp(r'(?<!\*)\*(?!\*)(.+?)(?<!\*)\*(?!\*)'),
          (m) => m.group(1)!,
        )
        .replaceAll(RegExp(r'^#{1,6}\s+', multiLine: true), '')
        .trim();
  }

  void _confirmEvent(Map<String, dynamic> proposal) async {
    // Obtener los hijos de la familia para seleccionar
    final children = await familyService.fetchChildren();

    if (!mounted) return;

    if (children.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Primero debes añadir a un hijo en la familia para agendar eventos.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Si hay un hijo, se usa directamente. Si hay varios, se muestra selector.
    String? selectedChildId;
    if (children.length == 1) {
      selectedChildId = children[0]['id'] as String?;
    } else {
      selectedChildId = await showDialog<String>(
        context: context,
        builder: (c) => SimpleDialog(
          title: const Text('¿Para qué hijo/a es este evento?'),
          children: children.map((child) {
            return SimpleDialogOption(
              onPressed: () => Navigator.pop(c, child['id'] as String),
              child: Text(child['displayName'] as String? ?? 'Hijo/a'),
            );
          }).toList(),
        ),
      );
    }

    if (selectedChildId == null) return;

    final success = await familyService.createEvent(
      childId: selectedChildId,
      title: proposal['title'] as String,
      date: proposal['date'] as String,
      time: proposal['time'] as String?,
      location: proposal['location'] as String?,
    );

    if (!mounted) return;

    if (success) {
      // Marcar la propuesta como usada para que no se pueda agendar dos veces
      setState(() {
        for (final msg in _messages) {
          if (msg['eventProposal'] == proposal) {
            msg['eventProposal'] = null;
          }
        }
        _messages.add({
          'role': 'assistant',
          'content':
              '✅ ¡Listo! El evento **${proposal['title']}** ha sido agendado en el calendario familiar para el ${_formatDate(proposal['date'] as String)} a las ${proposal['time'] ?? ''}. Ambas partes podrán verlo en la sección de Calendario.',
          'time': _nowString(),
          'eventProposal': null,
        });
      });
      _scrollToBottom();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error al crear el evento. Intenta de nuevo.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatDate(String date) {
    try {
      final parts = date.split('-');
      if (parts.length == 3) {
        return '${parts[2]}/${parts[1]}/${parts[0]}';
      }
    } catch (_) {}
    return date;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final isDark = theme.brightness == Brightness.dark;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final isEmbeddedInTabs = !Navigator.of(context).canPop();
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  width: 24,
                  height: 24,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: 8),
                Text(
                  'CoParenting',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            Text(
              'Asistente de redacción',
              style: TextStyle(
                fontSize: 12,
                color: isDark
                    ? AppTheme.secondaryDark
                    : AppTheme.secondaryLight,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_outlined,
              color: isDark ? Colors.amber : AppTheme.onSurfaceVariantLight,
            ),
            tooltip: 'Cambiar tema claro/oscuro',
            onPressed: () {
              HapticFeedback.lightImpact();
              themeService.toggleTheme();
            },
          ),
          if (_messages.length > 1)
            IconButton(
              icon: Icon(
                Icons.restart_alt_rounded,
                color: isDark
                    ? AppTheme.onSurfaceVariantDark
                    : AppTheme.onSurfaceVariantLight,
              ),
              tooltip: 'Nueva conversación',
              onPressed: () {
                HapticFeedback.lightImpact();
                setState(() {
                  _messages.removeRange(1, _messages.length);
                });
              },
            ),
          IconButton(
            icon: Icon(
              Icons.notifications_outlined,
              color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
            ),
            tooltip: 'Centro de actividad',
            onPressed: () => openActivityCenter(context),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!_isUnlimited)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: (_remainingTrialCalls ?? 0) > 2
                    ? (isDark
                          ? AppTheme.primaryLight.withValues(alpha: 0.35)
                          : AppTheme.primaryLight.withValues(alpha: 0.12))
                    : (isDark
                          ? const Color(0xFF78350F).withValues(alpha: 0.35)
                          : AppTheme.tertiaryLight.withValues(alpha: 0.14)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 15,
                    color: (_remainingTrialCalls ?? 0) > 2
                        ? (isDark
                              ? AppTheme.primaryDark
                              : AppTheme.primaryLight)
                        : (isDark
                              ? AppTheme.tertiaryDark
                              : AppTheme.tertiaryLight),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _hasAiAccess
                          ? '${_aiPlan == 'plus' && _maxAiCalls == 10
                                ? 'Prueba Plus'
                                : _aiPlan == 'plus'
                                ? 'Plus'
                                : 'Esencial'}: ${_remainingTrialCalls ?? 0} de ${_maxAiCalls > 0 ? _maxAiCalls : (_aiPlan == 'plus' ? 40 : 10)} consultas disponibles'
                          : _aiPlan == 'free'
                          ? 'La IA está incluida en Esencial y Plus'
                          : 'Alcanzaste el límite de IA de tu plan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: (_remainingTrialCalls ?? 0) > 2
                            ? (isDark
                                  ? AppTheme.primaryLight.withValues(alpha: 0.12)
                                  : AppTheme.primaryLight)
                            : (isDark
                                  ? AppTheme.tertiaryLight.withValues(alpha: 0.14)
                                  : const Color(0xFF92400E)),
                      ),
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () async {
                      final sub = await familyService.fetchSubscription();
                      if (!context.mounted) return;
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PaywallScreen(subscription: sub),
                        ),
                      );
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          child: Text(
                            'Ver planes',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppTheme.primaryDark
                                  : AppTheme.primaryLight,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg['role'] == 'user';
                final eventProposal =
                    msg['eventProposal'] as Map<String, dynamic>?;
                return Column(
                  crossAxisAlignment: isUser
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    _buildChatBubble(
                      msg['content'] as String,
                      msg['time'] as String,
                      isUser,
                    ),
                    if (eventProposal != null)
                      _buildEventProposalCard(eventProposal),
                  ],
                );
              },
            ),
          ),
          if (_isTyping)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  TypingIndicator(color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  ShimmerEffect(
                    child: const Text(
                      'Pensando...',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          Container(
            padding: EdgeInsets.fromLTRB(
              12,
              8,
              12,
              isEmbeddedInTabs
                  ? (bottomInset > 80
                        ? bottomInset + AppSpacing.s8
                        : bottomInset + 80)
                  : AppSpacing.s8,
            ),
            decoration: BoxDecoration(
              color: theme.cardTheme.color ?? theme.colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                  width: 1,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              bottom: !isEmbeddedInTabs,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_messages.length <= 1) ...[
                    SizedBox(
                      height: (48 * textScale).clamp(48.0, 60.0),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemCount:
                            _quickSuggestions.length + _healthShortcuts.length,
                        separatorBuilder: (ctx, idx) =>
                            const SizedBox(width: 8),
                        itemBuilder: (_, i) => StaggeredEntry(
                          index: i,
                          child: Builder(
                            builder: (_) {
                              if (i < _healthShortcuts.length) {
                                final (label, kind, icon) = _healthShortcuts[i];
                                return ActionChip(
                                  avatar: Icon(icon, size: 18),
                                  label: Text(
                                    label,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.padded,
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    _registerHealth(kind);
                                  },
                                );
                              }
                              final (label, prompt) =
                                  _quickSuggestions[i -
                                      _healthShortcuts.length];
                              return ActionChip(
                                label: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? AppTheme.primaryLight.withValues(alpha: 0.12)
                                        : AppTheme.primaryLight,
                                  ),
                                ),
                                backgroundColor: isDark
                                    ? const Color(0xFF1E3A5F)
                                    : AppTheme.primaryLight.withValues(alpha: 0.12),
                                side: BorderSide(
                                  color: isDark
                                      ? const Color(
                                          0xFF3B82F6,
                                        ).withValues(alpha: 0.4)
                                      : AppTheme.primaryLight.withValues(alpha: 0.12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  _messageController.text = prompt;
                                  _messageController.selection =
                                      TextSelection.fromPosition(
                                        TextPosition(offset: prompt.length),
                                      );
                                },
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          style: TextStyle(color: theme.colorScheme.onSurface),
                          decoration: InputDecoration(
                            hintText: 'Escribe un mensaje para neutralizar...',
                            hintStyle: TextStyle(
                              color: isDark
                                  ? AppTheme.onSurfaceVariantDark
                                  : AppTheme.onSurfaceVariantLight,
                              fontSize: 14,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: isDark
                                ? AppTheme.surfaceDark
                                : Colors.grey.shade100,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                          ),
                          textCapitalization: TextCapitalization.sentences,
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TouchableScale(
                        onTap: _sendMessage,
                        scaleDown: 0.88,
                        semanticLabel: 'Enviar mensaje al asistente',
                        child: CircleAvatar(
                          backgroundColor: theme.colorScheme.primary,
                          radius: 22,
                          child: Icon(
                            Icons.send_rounded,
                            color: theme.colorScheme.onPrimary,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventProposalCard(Map<String, dynamic> proposal) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 12, top: 4, right: 8, left: 8),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF064E3B).withValues(alpha: 0.35)
            : Colors.green.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppTheme.secondaryDark : Colors.green.shade300,
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.event_available,
                color: isDark ? AppTheme.secondaryDark : Colors.green.shade700,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Propuesta de Evento',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? const Color(0xFF6EE7B7)
                      : Colors.green.shade800,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _proposalRow(Icons.title, proposal['title'] as String? ?? '', isDark),
          _proposalRow(
            Icons.calendar_today,
            _formatDate(proposal['date'] as String? ?? ''),
            isDark,
          ),
          if (proposal['time'] != null)
            _proposalRow(Icons.access_time, proposal['time'] as String, isDark),
          if (proposal['location'] != null)
            _proposalRow(
              Icons.location_on,
              proposal['location'] as String,
              isDark,
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.check_circle, size: 18),
              label: const Text('Confirmar y Agendar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.secondaryLight,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _confirmEvent(proposal),
            ),
          ),
        ],
      ),
    );
  }

  Widget _proposalRow(IconData icon, String text, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(
            icon,
            size: 14,
            color: isDark ? AppTheme.secondaryDark : Colors.green.shade700,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                color: isDark
                    ? const Color(0xFFECFDF5)
                    : const Color(0xFF064E3B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(String text, String time, bool isUser) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.84,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isUser
              ? (isDark ? AppTheme.primaryLight : AppTheme.primaryLight)
              : (theme.cardTheme.color ?? theme.colorScheme.surface),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 18 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 18),
          ),
          border: isUser
              ? null
              : Border.all(
                  color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                  width: 1.0,
                ),
        ),
        child: Column(
          crossAxisAlignment: isUser
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isUser)
              Text(
                text,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.4,
                ),
              )
            else
              MarkdownBody(
                data: text,
                selectable: true,
                styleSheet: MarkdownStyleSheet(
                  p: AppTypography.sans(
                    color: theme.colorScheme.onSurface,
                    fontSize: AppTypography.label14,
                    height: 1.45,
                  ),
                  strong: AppTypography.sans(
                    color: theme.colorScheme.onSurface,
                    fontSize: AppTypography.label14,
                    fontWeight: FontWeight.w700,
                    height: 1.45,
                  ),
                  em: AppTypography.sans(
                    color: theme.colorScheme.onSurface,
                    fontSize: AppTypography.label14,
                    height: 1.45,
                  ).copyWith(fontStyle: FontStyle.italic),
                  listBullet: AppTypography.sans(
                    color: theme.colorScheme.primary,
                    fontSize: AppTypography.label14,
                    fontWeight: FontWeight.w700,
                  ),
                  h1: AppTypography.sans(
                    color: theme.colorScheme.onSurface,
                    fontSize: AppTypography.body16,
                    fontWeight: FontWeight.w700,
                  ),
                  h2: AppTypography.sans(
                    color: theme.colorScheme.onSurface,
                    fontSize: AppTypography.body16,
                    fontWeight: FontWeight.w700,
                  ),
                  h3: AppTypography.sans(
                    color: theme.colorScheme.onSurface,
                    fontSize: AppTypography.label14,
                    fontWeight: FontWeight.w700,
                  ),
                  blockSpacing: AppSpacing.s8,
                  listIndent: 16.0,
                ),
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: isUser
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.start,
              children: [
                if (!isUser) ...[
                  TouchableScale(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      final cleanText = _cleanMarkdownText(text);
                      Clipboard.setData(ClipboardData(text: cleanText));
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop(cleanText);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Mensaje copiado al portapapeles. Listo para pegar en el chat.',
                            ),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    scaleDown: 0.9,
                    semanticLabel: 'Insertar mensaje en el chat',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF3B0764)
                            : const Color(0xFFF3E8FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.send_rounded,
                            size: 13,
                            color: isDark
                                ? const Color(0xFFD8B4FE)
                                : const Color(0xFF7E22CE),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Insertar en chat',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? const Color(0xFFD8B4FE)
                                  : const Color(0xFF7E22CE),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  TouchableScale(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      Clipboard.setData(
                        ClipboardData(text: _cleanMarkdownText(text)),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Propuesta copiada al portapapeles'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    scaleDown: 0.9,
                    semanticLabel: 'Copiar propuesta al portapapeles',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.copy_rounded,
                            size: 13,
                            color: isDark
                                ? AppTheme.onSurfaceVariantDark
                                : AppTheme.onSurfaceVariantLight,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Copiar',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppTheme.onSurfaceVariantDark
                                  : AppTheme.onSurfaceVariantLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Text(
                  time,
                  style: TextStyle(
                    color: isUser
                        ? Colors.white70
                        : (isDark
                              ? AppTheme.onSurfaceVariantDark
                              : AppTheme.onSurfaceVariantLight),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
