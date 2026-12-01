import 'package:flutter/material.dart';

import 'auth_ui.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loading) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthException {
      if (!mounted) return;

      setState(() {
        _error =
            'No se pudo iniciar sesión. Revisa tu correo y contraseña. '
            'Si tu cuenta requiere confirmar el correo, '
            'verifica tu dirección primero.';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error =
            'No se pudo conectar. '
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
      title: 'Iniciar sesión',
      heading: 'Te extrañé',
      description: 'Continúa tu práctica y revisa tus resultados.',
      icon: Icons.monitor_heart_outlined,
      accent: AuthPalette.lavender,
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
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) {
                if (!_loading) _login();
              },
              decoration: InputDecoration(
                hintText: 'Introduce tu contraseña',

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
                if (value == null || value.isEmpty)
                  return 'Introduce tu contraseña.';
                return null;
              },
            ),

            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _loading
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ForgotPasswordScreen(
                            initialEmail: _emailController.text.trim(),
                          ),
                        ),
                      ),
                child: const Text('Olvidé mi contraseña'),
              ),
            ),
            const SizedBox(height: 24),
            if (_error != null) ...[
              AuthErrorMessage(message: _error!),
              const SizedBox(height: 18),
            ],
            AuthSubmitButton(
              label: 'Iniciar sesión',
              loading: _loading,
              onPressed: _loading ? null : _login,
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  '¿No tienes cuenta?',
                  style: TextStyle(color: AuthPalette.muted),
                ),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => Navigator.of(context).pushReplacement(
                          MaterialPageRoute<void>(
                            builder: (_) => const RegisterScreen(),
                          ),
                        ),
                  child: const Text(
                    'Regístrate',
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
