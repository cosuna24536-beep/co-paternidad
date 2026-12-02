import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/auth_service.dart';
import '../services/family_service.dart';
import '../services/play_services.dart';
import '../services/analytics_service.dart';
import '../services/deep_link_service.dart';
import '../theme/app_theme.dart';
import 'main_screen.dart';
import 'setup_assistant_screen.dart';

class FamilySetupScreen extends StatefulWidget {
  final bool isDismissible;
  final String? initialCode;

  const FamilySetupScreen({
    super.key,
    this.isDismissible = false,
    this.initialCode,
  });

  @override
  State<FamilySetupScreen> createState() => _FamilySetupScreenState();
}

class _FamilySetupScreenState extends State<FamilySetupScreen> {
  int _selectedTab = 0; // 0: Crear familia, 1: Unirme con código
  bool _isLoading = false;
  String? _errorMessage;

  // Controladores para crear familia
  final _familyNameController = TextEditingController();
  final _childNameController = TextEditingController();
  DateTime? _selectedBirthDate;

  // Controlador para unirse con código
  final _inviteCodeController = TextEditingController();

  // Estado posterior a la creación
  String? _createdFamilyCode;

  @override
  void initState() {
    super.initState();
    // 1. Si se pasó código inicial explícito
    if (widget.initialCode != null && widget.initialCode!.trim().isNotEmpty) {
      _selectedTab = 1;
      _inviteCodeController.text = widget.initialCode!.trim().toUpperCase();
    } else {
      // 2. Si hay un código pendiente capturado por DeepLinkService
      final pending = deepLinkService.pendingInviteCode.value;
      if (pending != null && pending.trim().isNotEmpty) {
        _selectedTab = 1;
        _inviteCodeController.text = pending.trim().toUpperCase();
        deepLinkService.consumePendingCode();
      }
    }
  }

  Future<void> _pasteFromClipboard() async {
    HapticFeedback.lightImpact();
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.trim().isNotEmpty) {
      final extracted = DeepLinkService.extractInviteCode(data.text!);
      if (extracted != null) {
        setState(() {
          _inviteCodeController.text = extracted;
          _errorMessage = null;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(PhosphorIconsFill.checkCircle, color: Colors.greenAccent),
                  const SizedBox(width: 8),
                  Text('Código $extracted detectado y pegado'),
                ],
              ),
              backgroundColor: AppTheme.onSurfaceLight,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } else {
        setState(() {
          _inviteCodeController.text = data.text!.trim().toUpperCase();
        });
      }
    }
  }

  @override
  void dispose() {
    _familyNameController.dispose();
    _childNameController.dispose();
    _inviteCodeController.dispose();
    super.dispose();
  }

  Future<void> _handleCreateFamily() async {
    final familyName = _familyNameController.text.trim();
    final childName = _childNameController.text.trim();

    if (familyName.isEmpty) {
      setState(() => _errorMessage = 'Por favor escribe el nombre de tu familia.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final success = await familyService.createFamily(familyName);
      if (!success) {
        throw Exception('No se pudo crear el espacio familiar. Intenta de nuevo.');
      }
      analyticsService.logFamilyCreated();

      if (childName.isNotEmpty) {
        final birthDateStr = _selectedBirthDate != null
            ? '${_selectedBirthDate!.year}-${_selectedBirthDate!.month.toString().padLeft(2, '0')}-${_selectedBirthDate!.day.toString().padLeft(2, '0')}'
            : null;
        await familyService.createChild(childName, birthDate: birthDateStr);
        analyticsService.logChildAdded();
      }

      final code = await familyService.generateInviteCode();
      if (!mounted) return;

      HapticFeedback.lightImpact();
      setState(() {
        _createdFamilyCode = code;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _handleJoinFamily() async {
    final code = _inviteCodeController.text.trim().toUpperCase();
    if (code.length < 6) {
      setState(() => _errorMessage = 'El código de invitación debe contener al menos 6 caracteres.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final success = await familyService.joinFamily(code);
      if (!success) {
        throw Exception('Código de invitación no válido o expirado.');
      }

      await authService.refreshActiveFamilyId();

      if (!mounted) return;
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(PhosphorIconsFill.checkCircle, color: Colors.white),
              SizedBox(width: 8),
              Text('¡Te has vinculado exitosamente a tu familia!'),
            ],
          ),
          backgroundColor: AppTheme.secondaryLight,
          behavior: SnackBarBehavior.floating,
        ),
      );

      playServices.recordMilestoneAndRequestReview('family_joined');
      analyticsService.logFamilyJoined(
        method: widget.initialCode != null ? 'deep_link' : 'manual_code',
      );

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _shareViaWhatsApp(String code) async {
    HapticFeedback.lightImpact();
    analyticsService.logInviteShared(method: 'whatsapp');
    final message = DeepLinkService.buildInviteMessage(code);

    final whatsappUrl = Uri.parse('whatsapp://send?text=${Uri.encodeComponent(message)}');
    try {
      if (await canLaunchUrl(whatsappUrl)) {
        await launchUrl(whatsappUrl);
      } else {
        await SharePlus.instance.share(
          ShareParams(text: message, subject: 'Invitación a CoParenting MX'),
        );
      }
    } catch (_) {
      await SharePlus.instance.share(
        ShareParams(text: message, subject: 'Invitación a CoParenting MX'),
      );
    }
  }

  void _finishAndGoToApp() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SetupAssistantScreen()),
      (route) => false,
    );
  }

  void _skipAndGoToApp() {
    HapticFeedback.lightImpact();
    if (widget.isDismissible && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Configura tu Familia',
          style: AppTypography.sans(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: widget.isDismissible,
        actions: [
          TextButton(
            onPressed: _skipAndGoToApp,
            child: Text(
              widget.isDismissible ? 'Cerrar' : 'Saltar',
              style: AppTypography.sans(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            12,
            24,
            MediaQuery.of(context).padding.bottom > 0
                ? MediaQuery.of(context).padding.bottom + 24
                : 24,
          ),
          child: _createdFamilyCode != null
              ? _buildSuccessView(isDark)
              : _buildSetupForms(theme, isDark),
        ),
      ),
    );
  }

  Widget _buildSetupForms(ThemeData theme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Encabezado amigable
        Center(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.surfaceDark : AppTheme.primaryLight.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              PhosphorIconsRegular.usersThree,
              size: 48,
              color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Comencemos tu espacio',
          textAlign: TextAlign.center,
          style: AppTypography.sans(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Puedes crear un nuevo espacio para coordinar a tus hijos o unirte con el código que te compartió tu co-padre.',
          textAlign: TextAlign.center,
          style: AppTypography.sans(
            fontSize: 14,
            height: 1.4,
            color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
          ),
        ),
        const SizedBox(height: 24),

        // Selector de pestañas
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.surfaceDark : AppTheme.backgroundLight,
            borderRadius: AppRadius.br16,
            border: Border.all(
              color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedTab = 0;
                      _errorMessage = null;
                    });
                  },
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
                    decoration: BoxDecoration(
                      color: _selectedTab == 0
                          ? (isDark ? theme.colorScheme.primary : AppTheme.surfaceLight)
                          : Colors.transparent,
                      borderRadius: AppRadius.br12,
                      border: _selectedTab == 0
                          ? Border.all(
                              color: isDark ? Colors.transparent : AppTheme.outlineLight,
                            )
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        'Crear Familia',
                        style: AppTypography.sans(
                          fontWeight: FontWeight.w700,
                          fontSize: AppTypography.label14,
                          color: _selectedTab == 0
                              ? (isDark ? Colors.white : theme.colorScheme.primary)
                              : (isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedTab = 1;
                      _errorMessage = null;
                    });
                  },
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
                    decoration: BoxDecoration(
                      color: _selectedTab == 1
                          ? (isDark ? theme.colorScheme.primary : AppTheme.surfaceLight)
                          : Colors.transparent,
                      borderRadius: AppRadius.br12,
                      border: _selectedTab == 1
                          ? Border.all(
                              color: isDark ? Colors.transparent : AppTheme.outlineLight,
                            )
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        'Tengo un Código',
                        style: AppTypography.sans(
                          fontWeight: FontWeight.w700,
                          fontSize: AppTypography.label14,
                          color: _selectedTab == 1
                              ? (isDark ? Colors.white : theme.colorScheme.primary)
                              : (isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Mensaje de error
        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.errorColor.withValues(alpha: isDark ? 0.18 : 0.08),
              borderRadius: AppRadius.br12,
              border: Border.all(
                color: AppTheme.errorColor.withValues(alpha: isDark ? 0.4 : 0.3),
              ),
            ),
            child: Row(
              children: [
                const Icon(PhosphorIconsRegular.warningCircle, color: AppTheme.errorColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: AppTheme.errorColor, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Formulario según pestaña
        if (_selectedTab == 0) _buildCreateFamilyForm(theme, isDark),
        if (_selectedTab == 1) _buildJoinFamilyForm(theme, isDark),
      ],
    );
  }

  Widget _buildCreateFamilyForm(ThemeData theme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Nombre del espacio familiar',
          style: AppTypography.sans(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _familyNameController,
          decoration: InputDecoration(
            hintText: 'Ej. Familia Pérez González',
            prefixIcon: const Icon(PhosphorIconsRegular.house),
            filled: true,
            fillColor: isDark ? AppTheme.surfaceDark : AppTheme.backgroundLight,
            border: OutlineInputBorder(
              borderRadius: AppRadius.br16,
              borderSide: BorderSide(
                color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        Text(
          'Nombre de tu primer hijo/a',
          style: AppTypography.sans(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _childNameController,
          decoration: InputDecoration(
            hintText: 'Ej. Mateo',
            prefixIcon: const Icon(PhosphorIconsRegular.baby),
            filled: true,
            fillColor: isDark ? AppTheme.surfaceDark : AppTheme.backgroundLight,
            border: OutlineInputBorder(
              borderRadius: AppRadius.br16,
              borderSide: BorderSide(
                color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        Text(
          'Fecha de nacimiento (opcional)',
          style: AppTypography.sans(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          borderRadius: AppRadius.br16,
          onTap: () async {
            final now = DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: DateTime(now.year - 6),
              firstDate: DateTime(now.year - 20),
              lastDate: now,
            );
            if (picked != null) {
              setState(() => _selectedBirthDate = picked);
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.surfaceDark : AppTheme.backgroundLight,
              borderRadius: AppRadius.br16,
              border: Border.all(
                color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  PhosphorIconsRegular.cake,
                  color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                ),
                const SizedBox(width: 12),
                Text(
                  _selectedBirthDate != null
                      ? '${_selectedBirthDate!.day}/${_selectedBirthDate!.month}/${_selectedBirthDate!.year}'
                      : 'Seleccionar fecha',
                  style: TextStyle(
                    color: _selectedBirthDate != null
                        ? theme.colorScheme.onSurface
                        : (isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),

        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryLight,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
            elevation: 0,
          ),
          onPressed: _isLoading ? null : _handleCreateFamily,
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : Text(
                  'Crear Espacio Familiar',
                  style: AppTypography.sans(fontWeight: FontWeight.w700, fontSize: 16),
                ),
        ),
      ],
    );
  }

  Widget _buildJoinFamilyForm(ThemeData theme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Código de Invitación (8 caracteres)',
          style: AppTypography.sans(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _inviteCodeController,
          textCapitalization: TextCapitalization.characters,
          style: AppTypography.mono(
            fontSize: AppTypography.title22,
            letterSpacing: 6,
            fontWeight: FontWeight.w700,
          ),
          textAlign: TextAlign.center,
          decoration: InputDecoration(
            hintText: 'XXXXXXXX',
            filled: true,
            fillColor: isDark ? AppTheme.surfaceDark : AppTheme.backgroundLight,
            suffixIcon: IconButton(
              icon: const Icon(PhosphorIconsRegular.clipboardText),
              tooltip: 'Pegar código o enlace',
              onPressed: _pasteFromClipboard,
            ),
            border: OutlineInputBorder(
              borderRadius: AppRadius.br16,
              borderSide: BorderSide(
                color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton.icon(
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 48),
            ),
            icon: const Icon(PhosphorIconsRegular.clipboardText, size: 18),
            label: const Text('Pegar código o enlace del portapapeles'),
            onPressed: _pasteFromClipboard,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Pídele a tu co-padre o tutor que te comparta su enlace directo o código de invitación desde la app.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
          ),
        ),
        const SizedBox(height: 32),

        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryLight,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
            elevation: 0,
          ),
          onPressed: _isLoading ? null : _handleJoinFamily,
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : Text(
                  'Vincularme a la Familia',
                  style: AppTypography.sans(fontWeight: FontWeight.w700, fontSize: 16),
                ),
        ),
      ],
    );
  }

  Widget _buildSuccessView(bool isDark) {
    final code = _createdFamilyCode!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Center(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: (isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight)
                  .withValues(alpha: isDark ? 0.22 : 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              PhosphorIconsFill.checkCircle,
              size: 56,
              color: isDark ? AppTheme.secondaryDark : AppTheme.secondaryLight,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '¡Familia Creada Exitosamente!',
          textAlign: TextAlign.center,
          style: AppTypography.sans(
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Ahora puedes invitar al otro padre o tutor para comenzar a coordinar juntos.',
          textAlign: TextAlign.center,
          style: AppTypography.sans(
            fontSize: 14,
            color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
          ),
        ),
        const SizedBox(height: 24),

        // Tarjeta con el código de invitación
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.surfaceDark : AppTheme.backgroundLight,
            borderRadius: AppRadius.br24,
            border: Border.all(
              color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
            ),
          ),
          child: Column(
            children: [
              Text(
                'CÓDIGO DE INVITACIÓN',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                  color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
                ),
              ),
              const SizedBox(height: 8),
              SelectableText(
                code,
                style: AppTypography.mono(
                  fontSize: AppTypography.headline28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 6,
                  color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Válido por 48 horas',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Botón WhatsApp destacado (único botón primario)
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF25D366),
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 48),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s16),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
            elevation: 0,
          ),
          icon: const Icon(PhosphorIconsRegular.shareNetwork, size: 20),
          label: Text(
            'Invitar por WhatsApp (Enlace + Código)',
            style: AppTypography.sans(
              fontWeight: FontWeight.w700,
              fontSize: AppTypography.body16,
              color: Colors.white,
            ),
          ),
          onPressed: () => _shareViaWhatsApp(code),
        ),
        const SizedBox(height: 12),

        // Botón Copiar Enlace Directo (matiz suave secundario)
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
            foregroundColor: Theme.of(context).colorScheme.primary,
            side: BorderSide(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.25),
            ),
            minimumSize: const Size(double.infinity, 48),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
          ),
          icon: const Icon(PhosphorIconsRegular.link, size: 20),
          label: const Text('Copiar Enlace Directo (Un Toque)'),
          onPressed: () async {
            analyticsService.logInviteShared(method: 'direct_link');
            final directUrl = DeepLinkService.getDirectJoinUrl(code);
            await Clipboard.setData(ClipboardData(text: directUrl));
            HapticFeedback.lightImpact();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Row(
                    children: [
                      Icon(PhosphorIconsRegular.link, color: Colors.greenAccent),
                      SizedBox(width: 8),
                      Text('¡Enlace directo copiado! Tu co-padre entrará en 1 toque.'),
                    ],
                  ),
                  behavior: SnackBarBehavior.floating,
                  duration: Duration(seconds: 3),
                ),
              );
            }
          },
        ),
        const SizedBox(height: 12),

        // Botón Copiar Código
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
          ),
          icon: const Icon(PhosphorIconsRegular.copy, size: 18),
          label: const Text('Copiar Solo Código'),
          onPressed: () async {
            analyticsService.logInviteShared(method: 'manual_code');
            await Clipboard.setData(ClipboardData(text: code));
            HapticFeedback.lightImpact();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('¡Código copiado al portapapeles!'),
                  behavior: SnackBarBehavior.floating,
                  duration: Duration(seconds: 2),
                ),
              );
            }
          },
        ),
        const SizedBox(height: 24),

        // Entrar a la app
        TextButton(
          onPressed: _finishAndGoToApp,
          child: Text(
            'Continuar al Inicio',
            style: AppTypography.sans(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppTheme.primaryLight,
            ),
          ),
        ),
      ],
    );
  }
}
