import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../demo/demo_entry.dart';
import '../services/auth_service.dart';
import '../services/biometric_auth_service.dart';
import '../services/analytics_service.dart';
import '../widgets/coparenting_logo.dart';
import '../widgets/pin_auth_dialog.dart';
import 'family_setup_screen.dart';
import 'main_screen.dart';
import 'onboarding_screen.dart';
import 'register_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_notice.dart';
import '../widgets/blur_touch.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  bool _rememberEmail = false;
  bool _obscurePassword = true;
  bool _canUseBiometrics = false;
  bool _hasPin = false;
  bool _isWaitingDeviceApproval = false;
  String? _challengeCode;
  String? _challengeDeviceName;
  Timer? _challengePollTimer;

  bool get _showGoogleButton => authService.isGoogleSignInSupported;

  // Validar al salir del campo: solo tras haberlo visitado y dejado.
  late final BlurTouch _emailTouch = BlurTouch(_refresh);
  late final BlurTouch _passwordTouch = BlurTouch(_refresh);

  void _refresh() {
    if (mounted) setState(() {});
  }

  String? get _emailFieldError => _emailController.text.trim().isEmpty
      ? 'Falta el correo. Escríbelo para entrar.'
      : null;

  String? get _passwordFieldError => _passwordController.text.isEmpty
      ? 'Falta la contraseña. Escríbela para entrar.'
      : null;

  @override
  void initState() {
    super.initState();
    _checkSecurityOptions();
  }

  Future<void> _checkSecurityOptions() async {
    try {
      final remembered = await biometricAuthService.getRememberedEmail();
      if (remembered != null && remembered.isNotEmpty) {
        _emailController.text = remembered;
        _rememberEmail = true;
      }
      final canBio = await biometricAuthService.canCheckBiometrics();
      final bioOn = await biometricAuthService.isBiometricEnabled();
      final pinOn = await biometricAuthService.hasConfiguredPin();

      if (mounted) {
        setState(() {
          _canUseBiometrics = canBio && bioOn;
          _hasPin = pinOn;
        });
      }
    } catch (_) {}
  }

  String _humanizeError(Object error) {
    return error.toString().replaceAll('Exception: ', '').trim();
  }

  Future<void> _navigateAfterAuth(BuildContext context) async {
    final familyId = authService.activeFamilyId;
    if (!context.mounted) return;

    if (familyId == null) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => const FamilySetupScreen(isDismissible: false),
        ),
        (route) => false,
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => const MainScreen(),
      ),
    );
  }

  void _navigateToRegister() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => const RegisterScreen()));
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Por favor, ingresa tu correo y contraseña.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (_rememberEmail) {
        await biometricAuthService.saveRememberedEmail(email);
      } else {
        await biometricAuthService.saveRememberedEmail(null);
      }

      final result = await authService.signInWithEmail(email, password);
      analyticsService.logLogin(method: 'email');

      if (!mounted) return;

      if (result.requiresDeviceApproval && result.challengeId != null) {
        setState(() {
          _isWaitingDeviceApproval = true;
          _challengeCode = result.challengeCode;
          _challengeDeviceName = result.deviceName;
        });
        _startChallengePolling(result.challengeId!);
        return;
      }

      HapticFeedback.lightImpact();
      await _navigateAfterAuth(context);
    } catch (e) {
      HapticFeedback.selectionClick();
      if (mounted) {
        setState(() {
          _errorMessage = _humanizeError(e);
        });
      }
    } finally {
      if (mounted && !_isWaitingDeviceApproval) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _startChallengePolling(String challengeId) {
    _challengePollTimer?.cancel();
    _challengePollTimer = Timer.periodic(const Duration(milliseconds: 2500), (timer) async {
      try {
        final approved = await authService.checkDeviceChallenge(challengeId);
        if (approved && mounted) {
          timer.cancel();
          setState(() {
            _isWaitingDeviceApproval = false;
          });
          await _navigateAfterAuth(context);
        }
      } catch (_) {}
    });
  }

  void _cancelChallenge() {
    _challengePollTimer?.cancel();
    setState(() {
      _isWaitingDeviceApproval = false;
      _isLoading = false;
      _challengeCode = null;
    });
  }

  Future<void> _handleBiometricAuth() async {
    HapticFeedback.lightImpact();
    final success = await biometricAuthService.authenticateBiometric();
    if (!success || !mounted) return;

    setState(() => _isLoading = true);
    final user = await authService.hydrateCurrentUser();
    if (user != null && mounted) {
      await _navigateAfterAuth(context);
    } else if (mounted) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Sesión no encontrada. Ingresa tu correo y contraseña una vez para vincular tu huella.';
      });
    }
  }

  Future<void> _handlePinAuth() async {
    HapticFeedback.lightImpact();
    final success = await showDialog<bool>(
      context: context,
      builder: (_) => const PinAuthDialog(),
    );

    if (success == true && mounted) {
      setState(() => _isLoading = true);
      final user = await authService.hydrateCurrentUser();
      if (user != null && mounted) {
        await _navigateAfterAuth(context);
      } else if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Sesión no encontrada. Ingresa tu correo y contraseña.';
        });
      }
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await authService.signInWithGoogle();
      analyticsService.logLogin(method: 'google');
      if (mounted) {
        await _navigateAfterAuth(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = _humanizeError(e);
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

  Future<void> _handlePasswordReset() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() {
        _errorMessage = 'Ingresa tu correo para recuperar tu contraseña.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await authService.sendPasswordReset(email);
      if (mounted) {
        showAppToast(context, 'Te enviamos instrucciones de recuperación.');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = _humanizeError(e);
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

  InputDecoration _inputDecoration({
    required String hintText,
    required String placeholder,
    required IconData icon,
    required bool isDark,
  }) {
    return InputDecoration(
      labelText: hintText,
      hintText: placeholder,
      // Etiqueta fija: visible en reposo, no solo al enfocar o llenar.
      floatingLabelBehavior: FloatingLabelBehavior.always,
      labelStyle: TextStyle(
        color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
        fontSize: 14,
      ),
      hintStyle: TextStyle(
        color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
        fontSize: 14,
      ),
      prefixIcon: Icon(
        icon,
        color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
        size: 20,
      ),
      filled: true,
      fillColor: isDark ? AppTheme.surfaceDark : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.br16,
        borderSide: BorderSide(
          color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.br16,
        borderSide: BorderSide(
          color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
          width: 1.6,
        ),
      ),
      border: OutlineInputBorder(
        borderRadius: AppRadius.br16,
        borderSide: BorderSide(
          color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailTouch.dispose();
    _passwordTouch.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemOverlayStyle(isDark),
      child: PopScope(
        canPop: !_isWaitingDeviceApproval,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _isWaitingDeviceApproval) _cancelChallenge();
        },
        child: Scaffold(
      backgroundColor: isDark ? theme.scaffoldBackgroundColor : AppTheme.backgroundLight,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [AppTheme.onSurfaceLight, AppTheme.onSurfaceLight]
                : [AppTheme.backgroundLight, AppTheme.backgroundLight],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.surfaceDark : Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: isDark ? 0.35 : 0.08,
                              ),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const CoParentingLogo(
                          size: 52,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'CoParenting MX',
                      textAlign: TextAlign.center,
                      style: AppTypography.sans(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppTheme.surfaceDark
                            : Colors.white.withValues(alpha: 0.94),
                        borderRadius: AppRadius.br24,
                        border: Border.all(
                          color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.outlineLight,
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.4 : 0.08,
                            ),
                            blurRadius: 28,
                            offset: const Offset(0, 18),
                          ),
                        ],
                      ),
                      child: _isWaitingDeviceApproval
                          ? _buildDeviceChallengeView(isDark, theme)
                          : _buildLoginForm(isDark, theme),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '¿No tienes cuenta?',
                          style: AppTypography.sans(
                            fontSize: 14,
                            color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                          ),
                        ),
                        TextButton(
                          onPressed: _navigateToRegister,
                          child: Text(
                            'Crear cuenta',
                            style: AppTypography.sans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Center(
                      child: TextButton(
                        key: const Key('login-demo-entry'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: _isLoading ? null : () => startDemo(context),
                        child: Text(
                          'Probar sin cuenta',
                          style: AppTypography.sans(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppTheme.onSurfaceVariantDark
                                : AppTheme.onSurfaceVariantLight,
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const OnboardingScreen(returnOnFinish: true),
                            ),
                          );
                        },
                        icon: const SizedBox.shrink(),
                        label: Text(
                          'Ver guía de bienvenida',
                          style: AppTypography.sans(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? AppTheme.onSurfaceVariantDark
                                : AppTheme.onSurfaceVariantLight,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
        ),
      ),
    );
  }

  Widget _buildLoginForm(bool isDark, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Iniciar sesión',
          style: AppTypography.sans(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Accede a eventos, acuerdos, gastos y seguimiento familiar.',
          style: AppTypography.sans(
            fontSize: 14,
            height: 1.4,
            color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.errorColor.withValues(alpha: isDark ? 0.18 : 0.08),
              borderRadius: AppRadius.br16,
              border: Border.all(
                color: AppTheme.errorColor.withValues(alpha: isDark ? 0.4 : 0.3),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  PhosphorIconsRegular.warningCircle,
                  color: AppTheme.errorColor,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: AppTypography.sans(
                      fontSize: 14,
                      height: 1.4,
                      color: AppTheme.errorColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        TextField(
          controller: _emailController,
          focusNode: _emailTouch.focus,
          onChanged: (_) {
            if (_emailTouch.touched) setState(() {});
          },
          keyboardType: TextInputType.emailAddress,
          textCapitalization: TextCapitalization.none,
          cursorColor: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
          style: AppTypography.sans(
            fontSize: 16,
            color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
            fontWeight: FontWeight.w500,
          ),
          decoration: _inputDecoration(
            hintText: 'Correo electrónico',
            placeholder: 'nombre@correo.com',
            icon: PhosphorIconsRegular.at,
            isDark: isDark,
          ).copyWith(
            errorText: _emailTouch.errorFor(_emailFieldError),
            errorMaxLines: 3,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _passwordController,
          focusNode: _passwordTouch.focus,
          onChanged: (_) {
            if (_passwordTouch.touched) setState(() {});
          },
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _handleLogin(),
          cursorColor: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
          style: AppTypography.sans(
            fontSize: 16,
            color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
            fontWeight: FontWeight.w500,
          ),
          decoration: _inputDecoration(
            hintText: 'Contraseña',
            placeholder: 'Tu contraseña',
            icon: PhosphorIconsRegular.lock,
            isDark: isDark,
          ).copyWith(
            errorText: _passwordTouch.errorFor(_passwordFieldError),
            errorMaxLines: 3,
            suffixIcon: IconButton(
              tooltip: _obscurePassword ? 'Mostrar contraseña' : 'Ocultar contraseña',
              icon: Icon(
                _obscurePassword
                    ? PhosphorIconsRegular.eye
                    : PhosphorIconsRegular.eyeSlash,
                color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
              ),
              onPressed: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                setState(() {
                  _rememberEmail = !_rememberEmail;
                });
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 20,
                        width: 20,
                        child: Checkbox(
                          value: _rememberEmail,
                          activeColor: theme.colorScheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          onChanged: (val) {
                            setState(() {
                              _rememberEmail = val ?? false;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Recordar correo',
                        style: AppTypography.sans(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: _isLoading ? null : _handlePasswordReset,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                minimumSize: const Size(48, 48),
              ),
              child: Text(
                '¿Olvidaste tu contraseña?',
                style: AppTypography.sans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _handleLogin,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: isDark ? AppTheme.primaryLight : AppTheme.primaryLight,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    'Entrar',
                    style: AppTypography.sans(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
        if (_canUseBiometrics || _hasPin) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Divider(
                  color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.outlineLight,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'o acceso rápido',
                  style: AppTypography.sans(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                  ),
                ),
              ),
              Expanded(
                child: Divider(
                  color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.outlineLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (_canUseBiometrics)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isLoading ? null : _handleBiometricAuth,
                    icon: const Icon(PhosphorIconsRegular.fingerprint, size: 20),
                    label: Text(
                      'Huella / Rostro',
                      style: AppTypography.sans(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(
                        color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.br16,
                      ),
                    ),
                  ),
                ),
              if (_canUseBiometrics && _hasPin) const SizedBox(width: 8),
              if (_hasPin)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isLoading ? null : _handlePinAuth,
                    icon: const Icon(PhosphorIconsRegular.key, size: 19),
                    label: Text(
                      'PIN (4 dígitos)',
                      style: AppTypography.sans(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(
                        color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.br16,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (_showGoogleButton) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Divider(
                  color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.outlineLight,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'o continúa con',
                  style: AppTypography.sans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                  ),
                ),
              ),
              Expanded(
                child: Divider(
                  color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.outlineLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: OutlinedButton(
              onPressed: _isLoading ? null : _handleGoogleSignIn,
              style: OutlinedButton.styleFrom(
                backgroundColor: isDark ? AppTheme.surfaceDark : AppTheme.backgroundLight,
                side: BorderSide(
                  color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.backgroundDark : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'G',
                      style: AppTypography.sans(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Continuar con Google',
                    style: AppTypography.sans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDeviceChallengeView(bool isDark, ThemeData theme) {
    final code = _challengeCode ?? '--';
    final targetDevice = _challengeDeviceName ?? 'tu teléfono principal';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            PhosphorIconsRegular.lockKey,
            size: 34,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Autoriza este dispositivo',
          textAlign: TextAlign.center,
          style: AppTypography.sans(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Por seguridad, enviamos una notificación de autorización a $targetDevice.',
          textAlign: TextAlign.center,
          style: AppTypography.sans(
            fontSize: 14,
            height: 1.4,
            color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.surfaceDark : AppTheme.backgroundLight,
            borderRadius: AppRadius.br24,
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Text(
                'Comprueba que coincida este número:',
                style: AppTypography.sans(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                code,
                style: AppTypography.mono(
                  fontSize: AppTypography.display44,
                  letterSpacing: 6,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Esperando confirmación en tu teléfono...',
              style: AppTypography.sans(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton(
            onPressed: _cancelChallenge,
            style: OutlinedButton.styleFrom(
              side: BorderSide(
                color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.br16,
              ),
            ),
            child: Text(
              'Cancelar intento',
              style: AppTypography.sans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? AppTheme.onSurfaceDark : AppTheme.onSurfaceLight,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
