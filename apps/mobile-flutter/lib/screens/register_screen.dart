import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/auth_service.dart';
import '../services/analytics_service.dart';
import '../widgets/coparenting_logo.dart';
import 'family_setup_screen.dart';
import 'main_screen.dart';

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
      MaterialPageRoute(
        builder: (context) => const MainScreen(),
      ),
      (route) => false,
    );
  }

  Future<void> _handleRegister() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Por favor, completa todos los campos.';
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
      if (mounted) {
        await _navigateAfterRegister();
      }
    } catch (e) {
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
  void dispose() {
    _nameController.dispose();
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
      child: Scaffold(
        backgroundColor: isDark ? theme.scaffoldBackgroundColor : AppTheme.backgroundLight,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          systemOverlayStyle: AppTheme.systemOverlayStyle(isDark),
          iconTheme: IconThemeData(
            color: theme.colorScheme.onSurface,
          ),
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
                      color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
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
                  child: const CoParentingLogo(
                    size: 52,
                  ),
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
                    color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                  ),
                ),
                const SizedBox(height: 32),
                if (_errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppTheme.errorColor.withValues(alpha: isDark ? 0.18 : 0.08),
                      borderRadius: AppRadius.br12,
                      border: Border.all(
                        color: AppTheme.errorColor.withValues(alpha: isDark ? 0.45 : 0.3),
                      ),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        color: AppTheme.errorColor,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  cursorColor: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
                  style: TextStyle(
                    fontSize: 16,
                    color: isDark ? Colors.white : AppTheme.onSurfaceLight,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Nombre completo',
                    hintText: 'Nombre y apellido',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    labelStyle: TextStyle(
                      color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                      fontSize: 14,
                    ),
                    prefixIcon: Icon(
                      PhosphorIconsRegular.user,
                      color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                    ),
                    filled: true,
                    fillColor: isDark ? AppTheme.surfaceDark : Colors.white,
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
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textCapitalization: TextCapitalization.none,
                  cursorColor: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
                  style: TextStyle(
                    fontSize: 16,
                    color: isDark ? Colors.white : AppTheme.onSurfaceLight,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Correo electrónico',
                    hintText: 'nombre@correo.com',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    labelStyle: TextStyle(
                      color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                      fontSize: 14,
                    ),
                    prefixIcon: Icon(
                      PhosphorIconsRegular.envelope,
                      color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                    ),
                    filled: true,
                    fillColor: isDark ? AppTheme.surfaceDark : Colors.white,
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
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  cursorColor: isDark ? AppTheme.primaryDark : AppTheme.primaryLight,
                  style: TextStyle(
                    fontSize: 16,
                    color: isDark ? Colors.white : AppTheme.onSurfaceLight,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    hintText: 'Crea una contraseña',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    labelStyle: TextStyle(
                      color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                      fontSize: 14,
                    ),
                    prefixIcon: Icon(
                      PhosphorIconsRegular.lock,
                      color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                    ),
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
                    filled: true,
                    fillColor: isDark ? AppTheme.surfaceDark : Colors.white,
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
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleRegister,
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: isDark ? AppTheme.accentDark : AppTheme.accentLight,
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
                                isDark ? AppTheme.accentDark : AppTheme.accentLight,
                              ),
                            ),
                          )
                        : const Text(
                            'Registrarse',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                        ),
                        child: Text(
                          'o continúa con',
                          style: GoogleFonts.inter(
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
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 54,
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _isLoading
                          ? null
                          : _handleGoogleSignIn,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: isDark ? AppTheme.surfaceDark : AppTheme.backgroundLight,
                        side: BorderSide(
                          color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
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
                                color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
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
                              color: isDark ? Colors.white : AppTheme.onSurfaceLight,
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
    );
  }
}
