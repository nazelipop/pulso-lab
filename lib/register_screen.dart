import 'package:flutter/material.dart';

import 'auth_ui.dart';
import 'login_screen.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();

  bool _loading = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_loading) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await Supabase.instance.client.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      if (response.session != null) {
        // La pantalla principal se muestra al detectar la sesión.
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else if (response.user != null) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('Revisa tu correo'),
              content: const Text(
                'Si esta dirección puede registrarse, '
                'recibirás un correo de confirmación. '
                'Sigue sus instrucciones antes de iniciar sesión.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Aceptar'),
                ),
              ],
            );
          },
        );
      } else {
        setState(() {
          _error =
              'No se pudo completar tu registro. '
              'Inténtalo de nuevo.';
        });
      }
    } on AuthException {
      if (!mounted) return;

      setState(() {
        _error =
            'No se pudo crear tu cuenta. '
            'Revisa tus datos. Si ya tienes una cuenta, '
            'vuelve a la bienvenida e inicia sesión.';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error =
            'No se pudo completar el registro. '
            'Revisa tu conexión e inténtalo de nuevo.';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthPageFrame(
      title: 'Crear cuenta',
      heading: 'Tu práctica empieza aquí',
      description: 'Crea tu cuenta y aprende paso a paso.',
      icon: Icons.person_add_alt_1_outlined,
      accent: AuthPalette.mint,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthFieldLabel('Correo electrónico'),
            TextFormField(
              controller: _emailController,
              enabled: !_loading,
              keyboardType: TextInputType.emailAddress,
              textCapitalization: TextCapitalization.none,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'tucorreo@ejemplo.com',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (value) {
                if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                    .hasMatch((value ?? '').trim())) {
                  return 'Introduce un correo electrónico válido.';
                }
                return null;
              },
            ),

            const SizedBox(height: 18),

            const AuthFieldLabel('Contraseña'),
            TextFormField(
              controller: _passwordController,
              enabled: !_loading,
              obscureText: _hidePassword,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                hintText: 'Introduce tu contraseña',
                helperText: 'Utiliza al menos 8 caracteres.',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _hidePassword
                      ? 'Mostrar contraseña'
                      : 'Ocultar contraseña',
                  onPressed: _loading
                      ? null
                      : () {
                          setState(() => _hidePassword = !_hidePassword);
                        },
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) {
                if ((value ?? '').length < 8)
                  return 'Utiliza al menos 8 caracteres.';
                return null;
              },
            ),

            const SizedBox(height: 18),

            const AuthFieldLabel('Confirmar contraseña'),
            TextFormField(
              controller: _confirmationController,
              enabled: !_loading,
              obscureText: _hidePassword,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) {
                if (!_loading) _register();
              },
              decoration: const InputDecoration(
                hintText: 'Repite tu contraseña',
                prefixIcon: Icon(Icons.lock_outline),
              ),
              validator: (value) {
                if (value != _passwordController.text)
                  return 'Las contraseñas no coinciden.';
                return null;
              },
            ),

            const SizedBox(height: 24),
            if (_error != null) ...[
              AuthErrorMessage(message: _error!),
              const SizedBox(height: 18),
            ],
            AuthSubmitButton(
              label: 'Crear cuenta',
              loading: _loading,
              onPressed: _loading ? null : _register,
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  '¿Ya tienes cuenta?',
                  style: TextStyle(color: AuthPalette.muted),
                ),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => Navigator.of(context).pushReplacement(
                          MaterialPageRoute<void>(
                            builder: (_) => const LoginScreen(),
                          ),
                        ),
                  child: const Text(
                    'Inicia sesión',
                    style: TextStyle(fontWeight: FontWeight.w700),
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
