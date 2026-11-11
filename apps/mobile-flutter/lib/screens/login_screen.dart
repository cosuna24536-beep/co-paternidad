import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/auth_service.dart';
import '../services/biometric_auth_service.dart';
import '../services/analytics_service.dart';
import '../widgets/coparenting_logo.dart';
import '../widgets/pin_auth_dialog.dart';
import 'family_setup_screen.dart';
import 'main_screen.dart';
import 'register_screen.dart';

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

      await _navigateAfterAuth(context);
    } catch (e) {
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Te enviamos instrucciones de recuperación.'),
          ),
        );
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
    required IconData icon,
    required bool isDark,
  }) {
    return InputDecoration(
      labelText: hintText,
      hintText: hintText,
      floatingLabelBehavior: FloatingLabelBehavior.auto,
      labelStyle: TextStyle(
        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF5A6678),
        fontSize: 14,
      ),
      hintStyle: TextStyle(
        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF5A6678),
        fontSize: 14,
      ),
      prefixIcon: Icon(
        icon,
        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF546274),
        size: 20,
      ),
      filled: true,
      fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE3E9F3),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF4D8EFF) : const Color(0xFF0058BE),
          width: 1.6,
        ),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE3E9F3),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? theme.scaffoldBackgroundColor : const Color(0xFFF4F7FB),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [const Color(0xFF090D16), const Color(0xFF111827)]
                : [const Color(0xFFF8FBFF), const Color(0xFFF2F5FB)],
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
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: isDark ? const Color(0xFF334155) : const Color(0xFFE4EAF3),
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
                      style: GoogleFonts.inter(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF0D1B2A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Coordinación familiar clara, privada y sin fricción.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF667085),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF111827)
                            : Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: isDark ? const Color(0xFF1F2937) : const Color(0xFFE4EAF3),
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
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '¿No tienes cuenta?',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF7A8798),
                          ),
                        ),
                        TextButton(
                          onPressed: _navigateToRegister,
                          child: Text(
                            'Crear cuenta',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.primary,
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

  Widget _buildLoginForm(bool isDark, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Iniciar sesión',
          style: GoogleFonts.inter(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : const Color(0xFF0D1B2A),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Accede a eventos, acuerdos, gastos y seguimiento familiar.',
          style: GoogleFonts.inter(
            fontSize: 13,
            height: 1.4,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF667085),
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF3B1818) : const Color(0xFFFFF4F4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFFD5D5),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.error_outline,
                  color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFFC43D3D),
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      height: 1.4,
                      color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF8F2F2F),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          textCapitalization: TextCapitalization.none,
          cursorColor: isDark ? const Color(0xFF4D8EFF) : const Color(0xFF0058BE),
          style: GoogleFonts.inter(
            fontSize: 15,
            color: isDark ? Colors.white : const Color(0xFF0D1B2A),
            fontWeight: FontWeight.w500,
          ),
          decoration: _inputDecoration(
            hintText: 'Correo electrónico',
            icon: Icons.alternate_email_rounded,
            isDark: isDark,
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _handleLogin(),
          cursorColor: isDark ? const Color(0xFF4D8EFF) : const Color(0xFF0058BE),
          style: GoogleFonts.inter(
            fontSize: 15,
            color: isDark ? Colors.white : const Color(0xFF0D1B2A),
            fontWeight: FontWeight.w500,
          ),
          decoration: _inputDecoration(
            hintText: 'Contraseña',
            icon: Icons.lock_outline_rounded,
            isDark: isDark,
          ).copyWith(
            suffixIcon: IconButton(
              tooltip: _obscurePassword ? 'Mostrar contraseña' : 'Ocultar contraseña',
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF546274),
              ),
              onPressed: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(8),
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
                            borderRadius: BorderRadius.circular(5),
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
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF546274),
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
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                minimumSize: const Size(48, 48),
              ),
              child: Text(
                '¿Olvidaste tu contraseña?',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _handleLogin,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: isDark ? const Color(0xFF0058BE) : const Color(0xFF0E5CC9),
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
                    style: GoogleFonts.inter(
                      fontSize: 15,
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
                  color: isDark ? const Color(0xFF1F2937) : const Color(0xFFE1E7F0),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'o acceso rápido',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF5A6678),
                  ),
                ),
              ),
              Expanded(
                child: Divider(
                  color: isDark ? const Color(0xFF1F2937) : const Color(0xFFE1E7F0),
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
                    icon: const Icon(Icons.fingerprint_rounded, size: 20),
                    label: Text(
                      'Huella / Rostro',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      side: BorderSide(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              if (_canUseBiometrics && _hasPin) const SizedBox(width: 10),
              if (_hasPin)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isLoading ? null : _handlePinAuth,
                    icon: const Icon(Icons.pin_outlined, size: 19),
                    label: Text(
                      'PIN (4 dígitos)',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      side: BorderSide(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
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
                  color: isDark ? const Color(0xFF1F2937) : const Color(0xFFE1E7F0),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'o continúa con',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF667085),
                  ),
                ),
              ),
              Expanded(
                child: Divider(
                  color: isDark ? const Color(0xFF1F2937) : const Color(0xFFE1E7F0),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 50,
            child: OutlinedButton(
              onPressed: _isLoading ? null : _handleGoogleSignIn,
              style: OutlinedButton.styleFrom(
                backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFD),
                side: BorderSide(
                  color: isDark ? const Color(0xFF334155) : const Color(0xFFE1E7F0),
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
                      color: isDark ? const Color(0xFF0F172A) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE1E7F0),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'G',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: isDark ? const Color(0xFF4D8EFF) : const Color(0xFF0E5CC9),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Continuar con Google',
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : const Color(0xFF0D1B2A),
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
            Icons.phonelink_lock_rounded,
            size: 34,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Autoriza este dispositivo',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : const Color(0xFF0D1B2A),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Por seguridad, enviamos una notificación de autorización a $targetDevice.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 13.5,
            height: 1.4,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Text(
                'Comprueba que coincida este número:',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                code,
                style: GoogleFonts.inter(
                  fontSize: 44,
                  letterSpacing: 6,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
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
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton(
            onPressed: _cancelChallenge,
            style: OutlinedButton.styleFrom(
              side: BorderSide(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              'Cancelar intento',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : const Color(0xFF334155),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
