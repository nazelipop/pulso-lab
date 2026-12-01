import 'package:flutter/material.dart';

import 'auth_ui.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  Widget _feature(
    IconData icon,
    Color accent,
    String title,
    String description,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 24, color: AuthPalette.violet),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AuthPalette.ink,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: AuthPalette.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AuthPalette.theme(context),
      child: Scaffold(
        backgroundColor: AuthPalette.canvas,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 36),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.monitor_heart_outlined,
                          color: AuthPalette.violet,
                          size: 38,
                        ),
                        SizedBox(width: 12),
                        Text(
                          'PulsoLab',
                          style: TextStyle(
                            fontSize: 31,
                            fontWeight: FontWeight.w700,
                            color: AuthPalette.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 38),
                    const Text(
                      'Observa, identifica\ny aprende.',
                      style: TextStyle(
                        fontSize: 37,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: AuthPalette.ink,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Practica cómo reconocer artefactos y errores de adquisición '
                      'en señales de ECG, paso a paso.',
                      style: TextStyle(
                        fontSize: 18,
                        height: 1.6,
                        color: AuthPalette.muted,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: AuthPalette.border),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        children: [
                          _feature(
                            Icons.monitor_heart_outlined,
                            AuthPalette.lavender,
                            'Explora los casos',
                            'Practica con casos de ECG sintético, paso a paso.',
                          ),
                          const Divider(color: AuthPalette.border),
                          _feature(
                            Icons.lightbulb_outline,
                            AuthPalette.peach,
                            'Aprende con cada respuesta',
                            'Recibe una explicación después de cada pregunta.',
                          ),
                          const Divider(color: AuthPalette.border),
                          _feature(
                            Icons.history_rounded,
                            AuthPalette.mint,
                            'Consulta tu historial',
                            'Guarda tus intentos y repasa tus resultados.',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    AuthSubmitButton(
                      label: 'Iniciar sesión',
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const RegisterScreen(),
                          ),
                        );
                      },
                      child: const Text('Crear cuenta'),
                    ),
                    const SizedBox(height: 26),
                    const Text(
                      'Uso educativo con casos sintéticos.\n'
                      'No utilizar para diagnóstico ni decisiones clínicas.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: AuthPalette.muted,
                      ),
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
