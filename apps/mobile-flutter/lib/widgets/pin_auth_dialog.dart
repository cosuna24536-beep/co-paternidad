import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/biometric_auth_service.dart';

class PinAuthDialog extends StatefulWidget {
  final bool isCreatingNewPin;
  final VoidCallback? onSuccess;

  const PinAuthDialog({
    super.key,
    this.isCreatingNewPin = false,
    this.onSuccess,
  });

  @override
  State<PinAuthDialog> createState() => _PinAuthDialogState();
}

class _PinAuthDialogState extends State<PinAuthDialog> {
  String _currentPin = '';
  String? _firstEnteredPin;
  String? _errorMessage;

  void _onNumberTap(int number) {
    if (_currentPin.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      _currentPin += number.toString();
      _errorMessage = null;
    });

    if (_currentPin.length == 4) {
      _processPin();
    }
  }

  void _onBackspace() {
    if (_currentPin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _currentPin = _currentPin.substring(0, _currentPin.length - 1);
      _errorMessage = null;
    });
  }

  Future<void> _processPin() async {
    if (widget.isCreatingNewPin) {
      if (_firstEnteredPin == null) {
        // Primer paso: pedir confirmar
        setState(() {
          _firstEnteredPin = _currentPin;
          _currentPin = '';
        });
      } else {
        // Segundo paso: validar coincidencia
        if (_firstEnteredPin == _currentPin) {
          await biometricAuthService.setPin(_currentPin);
          HapticFeedback.mediumImpact();
          if (mounted) {
            Navigator.of(context).pop(true);
            widget.onSuccess?.call();
          }
        } else {
          HapticFeedback.heavyImpact();
          setState(() {
            _errorMessage = 'Los PIN no coinciden. Intenta de nuevo.';
            _firstEnteredPin = null;
            _currentPin = '';
          });
        }
      }
    } else {
      // Verificación de PIN existente
      final isValid = await biometricAuthService.verifyPin(_currentPin);
      if (isValid) {
        HapticFeedback.mediumImpact();
        if (mounted) {
          Navigator.of(context).pop(true);
          widget.onSuccess?.call();
        }
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _errorMessage = 'PIN incorrecto. Intenta de nuevo.';
          _currentPin = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    String title;
    if (widget.isCreatingNewPin) {
      title = _firstEnteredPin == null ? 'Crea tu PIN de 4 números' : 'Confirma tu nuevo PIN';
    } else {
      title = 'Ingresa tu PIN de 4 números';
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: theme.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(PhosphorIconsRegular.pushPin, color: theme.colorScheme.primary, size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              widget.isCreatingNewPin
                  ? 'Accede rápidamente sin depender de contraseñas largas.'
                  : 'Protección privada para tu cuenta familiar.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            // Indicador de 4 dígitos (círculos)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                final isFilled = index < _currentPin.length;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isFilled ? theme.colorScheme.primary : Colors.transparent,
                    border: Border.all(
                      color: isFilled ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
                      width: 2,
                    ),
                  ),
                );
              }),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.colorScheme.error, fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ],
            const SizedBox(height: 24),
            // Teclado numérico ergonómico
            _buildKeypad(theme),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypad(ThemeData theme) {
    return Column(
      children: [
        _buildKeypadRow([1, 2, 3], theme),
        const SizedBox(height: 8),
        _buildKeypadRow([4, 5, 6], theme),
        const SizedBox(height: 8),
        _buildKeypadRow([7, 8, 9], theme),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const SizedBox(width: 64, height: 56),
            _buildKeypadButton(0, theme),
            SizedBox(
              width: 64,
              height: 56,
              child: IconButton(
                tooltip: 'Borrar dígito',
                onPressed: _onBackspace,
                icon: const Icon(PhosphorIconsRegular.backspace),
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKeypadRow(List<int> numbers, ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: numbers.map((n) => _buildKeypadButton(n, theme)).toList(),
    );
  }

  Widget _buildKeypadButton(int number, ThemeData theme) {
    return SizedBox(
      width: 64,
      height: 56,
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _onNumberTap(number),
          child: Center(
            child: Text(
              number.toString(),
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }
}

