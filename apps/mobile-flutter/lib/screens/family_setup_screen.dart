import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/auth_service.dart';
import '../services/family_service.dart';
import '../services/play_services.dart';
import 'main_screen.dart';

class FamilySetupScreen extends StatefulWidget {
  final bool isDismissible;

  const FamilySetupScreen({super.key, this.isDismissible = false});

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

      if (childName.isNotEmpty) {
        final birthDateStr = _selectedBirthDate != null
            ? '${_selectedBirthDate!.year}-${_selectedBirthDate!.month.toString().padLeft(2, '0')}-${_selectedBirthDate!.day.toString().padLeft(2, '0')}'
            : null;
        await familyService.createChild(childName, birthDate: birthDateStr);
      }

      final code = await familyService.generateInviteCode();
      if (!mounted) return;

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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text('¡Te has vinculado exitosamente a tu familia!'),
            ],
          ),
          backgroundColor: Color(0xFF059669),
          behavior: SnackBarBehavior.floating,
        ),
      );

      playServices.requestReviewIfAppropriate();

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
    final message =
        'Hola, te invito a unirte a nuestro espacio familiar en CoParenting MX para organizar los gastos, calendario y escuela de nuestro(s) hijo(s) con total transparencia.\n\n'
        'Tu código de acceso es: $code\n(Válido por 48 horas).\n\n'
        'Descarga la app e ingresa este código al registrarte.';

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
      MaterialPageRoute(builder: (_) => const MainScreen()),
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
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 18),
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
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF0058BE),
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
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFEBF3FF),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.family_restroom_rounded,
              size: 48,
              color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF0058BE),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Comencemos tu espacio',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Puedes crear un nuevo espacio para coordinar a tus hijos o unirte con el código que te compartió tu co-padre.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 14,
            height: 1.4,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 24),

        // Selector de pestañas
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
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
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _selectedTab == 0
                          ? (isDark ? const Color(0xFF0058BE) : Colors.white)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: _selectedTab == 0
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.06),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              )
                            ]
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        'Crear Familia',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: _selectedTab == 0
                              ? (_selectedTab == 0 && isDark
                                  ? Colors.white
                                  : const Color(0xFF0058BE))
                              : (isDark ? Colors.grey : const Color(0xFF64748B)),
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
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _selectedTab == 1
                          ? (isDark ? const Color(0xFF0058BE) : Colors.white)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: _selectedTab == 1
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.06),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              )
                            ]
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        'Tengo un Código',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: _selectedTab == 1
                              ? (_selectedTab == 1 && isDark
                                  ? Colors.white
                                  : const Color(0xFF0058BE))
                              : (isDark ? Colors.grey : const Color(0xFF64748B)),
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
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red, fontSize: 13),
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

        const SizedBox(height: 24),
        Center(
          child: TextButton.icon(
            onPressed: _skipAndGoToApp,
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: const Text('Omitir por ahora y explorar la app'),
            style: TextButton.styleFrom(
              foregroundColor: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCreateFamilyForm(ThemeData theme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Nombre del espacio familiar',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _familyNameController,
          decoration: InputDecoration(
            hintText: 'Ej. Familia Pérez González',
            prefixIcon: const Icon(Icons.home_outlined),
            filled: true,
            fillColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        Text(
          'Nombre de tu primer hijo/a',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _childNameController,
          decoration: InputDecoration(
            hintText: 'Ej. Mateo',
            prefixIcon: const Icon(Icons.child_care_rounded),
            filled: true,
            fillColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        Text(
          'Fecha de nacimiento (opcional)',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          borderRadius: BorderRadius.circular(14),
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.cake_outlined, color: Colors.grey),
                const SizedBox(width: 12),
                Text(
                  _selectedBirthDate != null
                      ? '${_selectedBirthDate!.day}/${_selectedBirthDate!.month}/${_selectedBirthDate!.year}'
                      : 'Seleccionar fecha',
                  style: TextStyle(
                    color: _selectedBirthDate != null
                        ? theme.colorScheme.onSurface
                        : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),

        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0058BE),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                  style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16),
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
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _inviteCodeController,
          textCapitalization: TextCapitalization.characters,
          style: GoogleFonts.spaceMono(
            fontSize: 22,
            letterSpacing: 6,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
          decoration: InputDecoration(
            hintText: 'XXXXXXXX',
            filled: true,
            fillColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Pídele a tu co-padre o tutor que te comparta su código de invitación desde la app.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 32),

        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0058BE),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                  style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16),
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
        const SizedBox(height: 20),
        Center(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFFD1FAE5),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              size: 56,
              color: Color(0xFF059669),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          '¡Familia Creada Exitosamente!',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Ahora puedes invitar al otro padre o tutor para comenzar a coordinar juntos.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 14,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 28),

        // Tarjeta con el código de invitación
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
            ),
          ),
          child: Column(
            children: [
              const Text(
                'CÓDIGO DE INVITACIÓN',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                  color: Color(0xFF0058BE),
                ),
              ),
              const SizedBox(height: 10),
              SelectableText(
                code,
                style: GoogleFonts.spaceMono(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 6,
                  color: isDark ? Colors.white : const Color(0xFF0B1C30),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Válido por 48 horas',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Botón WhatsApp destacado
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF25D366),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
          ),
          icon: const Icon(Icons.share, size: 20),
          label: Text(
            'Invitar por WhatsApp',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          onPressed: () => _shareViaWhatsApp(code),
        ),
        const SizedBox(height: 12),

        // Botón Copiar
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          icon: const Icon(Icons.copy, size: 18),
          label: const Text('Copiar Código al Portapapeles'),
          onPressed: () async {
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
        const SizedBox(height: 28),

        // Entrar a la app
        TextButton(
          onPressed: _finishAndGoToApp,
          child: Text(
            'Continuar al Inicio',
            style: GoogleFonts.inter(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: const Color(0xFF0058BE),
            ),
          ),
        ),
      ],
    );
  }
}
