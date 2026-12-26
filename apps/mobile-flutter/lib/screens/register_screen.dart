import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../theme/app_theme.dart';
import 'package:flutter/material.dart';
import '../models/form_hints.dart';
import '../widgets/disabled_reason.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/auth_service.dart';
import '../services/analytics_service.dart';
import '../widgets/coparenting_logo.dart';
import 'family_setup_screen.dart';
import 'main_screen.dart';
import '../widgets/blur_touch.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;
  // Registro progresivo: paso 0 = solo correo, paso 1 = nombre + contraseña.
  int _step = 0;
  static const int _totalSteps = 2;
  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  // Validar al salir del campo: solo tras haberlo visitado y dejado.
  late final BlurTouch _emailTouch = BlurTouch(_refresh);
  late final BlurTouch _nameTouch = BlurTouch(_refresh);
  late final BlurTouch _passwordTouch = BlurTouch(_refresh);

  void _refresh() {
    if (mounted) setState(() {});
  }

  String? get _ctaHint => registerStepHint(
    step: _step,
    email: _emailController.text,
    name: _nameController.text,
    password: _passwordController.text,
  );

  String? get _emailFieldError {
    final email = _emailController.text.trim();
    if (email.isEmpty) return 'Falta el correo. Escríbelo para continuar.';
    if (!_emailPattern.hasMatch(email)) {
      return 'Revisa tu correo: parece incompleto. Ejemplo: nombre@correo.com';
    }
    return null;
  }

  String? get _nameFieldError => _nameController.text.trim().isEmpty
      ? 'Falta tu nombre. Escríbelo para continuar.'
      : null;

  String? get _passwordFieldError => _passwordController.text.isEmpty
      ? 'Falta la contraseña. Crea una para continuar.'
      : null;

  bool get _showGoogleButton => authService.isGoogleSignInSupported;

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await authService.signInWithGoogle();
      analyticsService.logSignUp(method: 'google');
      if (mounted) {
        await _navigateAfterRegister();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception: ', '').trim();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _navigateAfterRegister() async {
    final familyId = authService.activeFamilyId;
    if (!mounted) return;

    if (familyId == null) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => const FamilySetupScreen(isDismissible: false),
        ),
        (route) => false,
      );
      return;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const MainScreen()),
      (route) => false,
    );
  }

  void _goToStep(int step) {
    setState(() {
      _step = step;
      _errorMessage = null;
    });
  }

  void _handleContinue() {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _errorMessage = 'Escribe tu correo electrónico.');
      return;
    }
    if (!_emailPattern.hasMatch(email)) {
      setState(() => _errorMessage = 'Revisa tu correo: parece incompleto.');
      return;
    }
    _goToStep(1);
  }

  Future<void> _handleRegister() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    if (email.isEmpty) {
      _goToStep(0);
      setState(() => _errorMessage = 'Escribe tu correo electrónico.');
      return;
    }
    if (name.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = name.isEmpty && password.isEmpty
            ? 'Escribe tu nombre y crea una contraseña.'
            : name.isEmpty
            ? 'Escribe tu nombre.'
            : 'Crea una contraseña.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await authService.registerWithEmail(name, email, password);
      analyticsService.logSignUp(method: 'email');
      HapticFeedback.mediumImpact();
      if (mounted) {
        await _navigateAfterRegister();
      }
    } catch (e) {
      HapticFeedback.selectionClick();
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_refresh);
    _emailController.addListener(_refresh);
    _passwordController.addListener(_refresh);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _emailTouch.dispose();
    _nameTouch.dispose();
    _passwordTouch.dispose();
    super.dispose();
  }

  InputDecoration _decoration(
    BuildContext context, {
    required String label,
    required String hint,
    required IconData icon,
    Widget? suffix,
    String? errorText,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final variant = isDark
        ? AppTheme.onSurfaceVariantDark
        : AppTheme.onSurfaceVariantLight;
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: AppRadius.br16,
      borderSide: BorderSide(color: c, width: w),
    );
    final outline = isDark ? AppTheme.outlineDark : AppTheme.outlineLight;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: errorText,
      errorMaxLines: 3,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      labelStyle: TextStyle(color: variant, fontSize: 14),
      prefixIcon: Icon(icon, color: variant),
      suffixIcon: suffix,
      filled: true,
      fillColor: isDark ? AppTheme.surfaceDark : Colors.white,
      enabledBorder: border(outline),
      focusedBorder: border(
        isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
        1.6,
      ),
      border: border(outline),
    );
  }

  TextStyle _fieldStyle(bool isDark) => TextStyle(
    fontSize: 16,
    color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
    fontWeight: FontWeight.w500,
  );

  Widget _buildStepFields(BuildContext context, bool isDark) {
    final cursor = isDark ? AppTheme.primaryDark : AppTheme.primaryLight;
    if (_step == 0) {
      return Column(
        key: const ValueKey('register-step-0'),
        children: [
          TextField(
            controller: _emailController,
            focusNode: _emailTouch.focus,
            onChanged: (_) {
              if (_emailTouch.touched) setState(() {});
            },
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.none,
            autofillHints: const [AutofillHints.email],
            onSubmitted: (_) => _handleContinue(),
            cursorColor: cursor,
            style: _fieldStyle(isDark),
            decoration: _decoration(
              context,
              label: 'Correo electrónico',
              hint: 'nombre@correo.com',
              icon: PhosphorIconsRegular.envelope,
              errorText: _emailTouch.errorFor(_emailFieldError),
            ),
          ),
        ],
      );
    }
    return Column(
      key: const ValueKey('register-step-1'),
      children: [
        TextField(
          controller: _nameController,
          focusNode: _nameTouch.focus,
          onChanged: (_) {
            if (_nameTouch.touched) setState(() {});
          },
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          cursorColor: cursor,
          style: _fieldStyle(isDark),
          decoration: _decoration(
            context,
            label: 'Nombre completo',
            hint: 'Nombre y apellido',
            icon: PhosphorIconsRegular.user,
            errorText: _nameTouch.errorFor(_nameFieldError),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _passwordController,
          focusNode: _passwordTouch.focus,
          onChanged: (_) {
            if (_passwordTouch.touched) setState(() {});
          },
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
          onSubmitted: (_) {
            if (!_isLoading) _handleRegister();
          },
          cursorColor: cursor,
          style: _fieldStyle(isDark),
          decoration: _decoration(
            context,
            label: 'Contraseña',
            hint: 'Crea una contraseña',
            icon: PhosphorIconsRegular.lock,
            errorText: _passwordTouch.errorFor(_passwordFieldError),
            suffix: IconButton(
              tooltip: _obscurePassword
                  ? 'Mostrar contraseña'
                  : 'Ocultar contraseña',
              icon: Icon(
                _obscurePassword
                    ? PhosphorIconsRegular.eye
                    : PhosphorIconsRegular.eyeSlash,
                color: isDark
                    ? AppTheme.onSurfaceVariantDark
                    : AppTheme.onSurfaceVariantLight,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goToStep(0);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.systemOverlayStyle(isDark),
        child: Scaffold(
          backgroundColor: isDark
              ? theme.scaffoldBackgroundColor
              : AppTheme.backgroundLight,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            systemOverlayStyle: AppTheme.systemOverlayStyle(isDark),
            iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
          ),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.surfaceDark : Colors.white,
                        borderRadius: AppRadius.br24,
                        border: Border.all(
                          color: isDark
                              ? AppTheme.outlineDark
                              : AppTheme.outlineLight,
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.35 : 0.08,
                            ),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const CoParentingLogo(size: 52),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Crear Cuenta',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Únete a CoParenting MX',
                      style: TextStyle(
                        fontSize: 16,
                        color: isDark
                            ? AppTheme.onSurfaceVariantDark
                            : AppTheme.onSurfaceVariantLight,
                      ),
                    ),
                    const SizedBox(height: 32),
                    if (_errorMessage != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppTheme.errorColor.withValues(
                            alpha: isDark ? 0.18 : 0.08,
                          ),
                          borderRadius: AppRadius.br12,
                          border: Border.all(
                            color: AppTheme.errorColor.withValues(
                              alpha: isDark ? 0.45 : 0.3,
                            ),
                          ),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(color: AppTheme.errorColor),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    Semantics(
                      container: true,
                      liveRegion: true,
                      label: 'Paso ${_step + 1} de $_totalSteps',
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          'Paso ${_step + 1} de $_totalSteps',
                          key: const Key('register-step-indicator'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppTheme.onSurfaceVariantDark
                                : AppTheme.onSurfaceVariantLight,
                          ),
                        ),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      child: _buildStepFields(context, isDark),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: (_isLoading || _ctaHint != null)
                            ? null
                            : (_step == 0 ? _handleContinue : _handleRegister),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: isDark
                              ? AppTheme.accentDark
                              : AppTheme.accentLight,
                          foregroundColor: AppTheme.onColor(
                            isDark ? AppTheme.accentDark : AppTheme.accentLight,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadius.br16,
                          ),
                        ),
                        child: _isLoading
                            ? SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.onColor(
                                    isDark
                                        ? AppTheme.accentDark
                                        : AppTheme.accentLight,
                                  ),
                                ),
                              )
                            : Text(
                                _step == 0 ? 'Continuar' : 'Registrarse',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                    DisabledReason(reason: _isLoading ? null : _ctaHint),
                    if (_step == 1)
                      TextButton.icon(
                        key: const Key('register-back'),
                        onPressed: _isLoading ? null : () => _goToStep(0),
                        icon: const Icon(
                          PhosphorIconsRegular.arrowLeft,
                          size: 18,
                        ),
                        label: const Text('Atrás'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                      ),
                    if (_showGoogleButton) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Divider(
                              color: isDark
                                  ? AppTheme.surfaceElevatedDark
                                  : AppTheme.outlineLight,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'o continúa con',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppTheme.onSurfaceVariantDark
                                    : AppTheme.onSurfaceVariantLight,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Divider(
                              color: isDark
                                  ? AppTheme.surfaceElevatedDark
                                  : AppTheme.outlineLight,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 54,
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: _isLoading ? null : _handleGoogleSignIn,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: isDark
                                ? AppTheme.surfaceDark
                                : AppTheme.backgroundLight,
                            side: BorderSide(
                              color: isDark
                                  ? AppTheme.outlineDark
                                  : AppTheme.outlineLight,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.br16,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: AppRadius.br16,
                                  border: Border.all(
                                    color: isDark
                                        ? AppTheme.outlineDark
                                        : AppTheme.outlineLight,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'G',
                                  style: GoogleFonts.inter(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primaryLight,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Continuar con Google',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Colors.white
                                      : AppTheme.onSurfaceLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '¿Ya tienes cuenta?',
                          style: TextStyle(
                            color: isDark
                                ? AppTheme.onSurfaceVariantDark
                                : AppTheme.onSurfaceVariantLight,
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(
                            'Inicia Sesión',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
