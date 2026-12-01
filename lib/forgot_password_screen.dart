import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_ui.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email;
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _sent = false;
  bool _busy = false;
  bool _hidden = true;
  bool _verified = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final auth = Supabase.instance.client.auth;
      if (!_sent) {
        await auth.resetPasswordForEmail(_email.text.trim());
        if (!mounted) return;
        setState(() => _sent = true);
      } else {
        if (!_verified) {
          final response = await auth.verifyOTP(
            email: _email.text.trim(),
            token: _code.text.trim(),
            type: OtpType.recovery,
          );
          if (response.session == null) {
            throw const AuthException('Recovery session missing');
          }
          _verified = true;
        }
        await auth.updateUser(UserAttributes(password: _password.text));
        if (!mounted) return;
        _password.clear();
        _confirmation.clear();
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Contraseña actualizada'),
            content: const Text(
              'Tu nueva contraseña ya está guardada. Puedes continuar tu práctica.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Continuar'),
              ),
            ],
          ),
        );
        if (!mounted) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        if (error.statusCode == '429' ||
            error.code == 'over_email_send_rate_limit') {
          _error = 'Se han solicitado demasiados correos. Espera unos minutos antes de intentarlo otra vez.';
        } else if (!_sent) {
          _error = 'No se pudo enviar el correo. Inténtalo más tarde. Si persiste, revisa la configuración de envío de PulsoLab.';
        } else if (!_verified) {
          _error = 'No se pudo verificar el código. Comprueba el código más reciente o solicita uno nuevo si ha vencido.';
        } else {
          _error = 'No se pudo cambiar la contraseña. Utiliza una diferente de la anterior, con al menos 8 caracteres, e inténtalo de nuevo.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error = 'No se pudo completar la solicitud. Revisa tu conexión e inténtalo de nuevo.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _passwordField({required bool confirmation}) {
    return TextFormField(
      controller: confirmation ? _confirmation : _password,
      enabled: !_busy,
      obscureText: _hidden,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: const [AutofillHints.newPassword],
      textInputAction: confirmation
          ? TextInputAction.done
          : TextInputAction.next,
      onFieldSubmitted: confirmation ? (_) => _submit() : null,
      decoration: InputDecoration(
        hintText: confirmation
            ? 'Repite tu nueva contraseña'
            : 'Al menos 8 caracteres',
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: _hidden ? 'Mostrar contraseña' : 'Ocultar contraseña',
          onPressed: _busy ? null : () => setState(() => _hidden = !_hidden),
          icon: Icon(
            _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
        ),
      ),
      validator: (value) {
        if ((value ?? '').length < 8) return 'Utiliza al menos 8 caracteres.';
        if (confirmation && value != _password.text)
          return 'Las contraseñas no coinciden.';
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: AuthPageFrame(
        title: 'Recuperar contraseña',
        heading: _sent ? 'Revisa tu correo' : 'Recupera tu acceso',
        description: _sent
            ? 'Si existe una cuenta con ese correo, recibirás un código. Revisa también el correo no deseado.'
            : 'Escribe el correo de tu cuenta y te enviaremos un código para elegir una nueva contraseña.',
        icon: Icons.key_outlined,
        accent: AuthPalette.peach,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AuthFieldLabel('Correo electrónico'),
              TextFormField(
                controller: _email,
                enabled: !_busy && !_sent,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                textCapitalization: TextCapitalization.none,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: _sent ? null : (_) => _submit(),
                decoration: const InputDecoration(
                  hintText: 'tucorreo@ejemplo.com',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: (value) =>
                    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                        .hasMatch((value ?? '').trim())
                    ? null
                    : 'Introduce un correo electrónico válido.',
              ),
              if (_sent) ...[
                const SizedBox(height: 20),
                if (!_verified) ...[
                  const AuthFieldLabel('Código del correo'),
                  TextFormField(
                    controller: _code,
                    enabled: !_busy,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    autofillHints: const [AutofillHints.oneTimeCode],
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      hintText: 'Copia el código recibido',
                      prefixIcon: Icon(Icons.password_outlined),
                    ),
                    validator: (value) =>
                        RegExp(r'^\d{6,10}$').hasMatch((value ?? '').trim())
                        ? null
                        : 'Introduce el código completo del correo.',
                  ),
                  const SizedBox(height: 20),
                ],
                const AuthFieldLabel('Nueva contraseña'),
                _passwordField(confirmation: false),
                const SizedBox(height: 20),
                const AuthFieldLabel('Confirmar nueva contraseña'),
                _passwordField(confirmation: true),
              ],
              const SizedBox(height: 24),
              if (_error != null) ...[
                AuthErrorMessage(message: _error!),
                const SizedBox(height: 16),
              ],
              AuthSubmitButton(
                label: _sent ? 'Guardar nueva contraseña' : 'Enviar código',
                loading: _busy,
                onPressed: _submit,
              ),
              if (_sent && !_verified)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _sent = false;
                          _error = null;
                          _code.clear();
                          _password.clear();
                          _confirmation.clear();
                          _formKey.currentState?.reset();
                        }),
                  child: const Text('Cambiar correo o solicitar otro código'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
