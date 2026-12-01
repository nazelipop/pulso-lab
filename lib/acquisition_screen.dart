import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _violet = Color(0xFF7040CC);
const _ink = Color(0xFF242530);
const _muted = Color(0xFF626471);
const _border = Color(0xFFE2DBEF);
const _mint = Color(0xFFE2F3EB);
const _peach = Color(0xFFFFEBDD);
const _canvas = Color(0xFFFFFEFC);

class AcquisitionScreen extends StatefulWidget {
  const AcquisitionScreen({super.key});

  @override
  State<AcquisitionScreen> createState() => _AcquisitionScreenState();
}

class _AcquisitionScreenState extends State<AcquisitionScreen> {
  Map<String, dynamic>? _simulation;
  bool _busy = false;
  String? _error;

  Future<void> _runAction(String action) async {
    if (_busy) return;
    if (action != 'start' && _simulation == null) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final response = await Supabase.instance.client.rpc(
        'run_acquisition_action',
        params: {
          'p_action': action,
          'p_session_id': action == 'start' ? null : _simulation!['session_id'],
        },
      );

      if (!mounted) return;
      setState(() {
        _simulation = Map<String, dynamic>.from(response as Map);
      });
    } on PostgrestException catch (error) {
      debugPrint('ACQUISITION_ERROR_CODE: ${error.code}');
      debugPrint('ACQUISITION_ERROR_MESSAGE: ${error.message}');
      _showRequestError();
    } catch (_) {
      _showRequestError();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showRequestError() {
    if (!mounted) return;
    setState(() {
      _error = _simulation == null
          ? 'No se pudo confirmar el inicio de la simulación. '
          'Revisa tu conexión e inténtalo de nuevo.'
          : 'No se pudo confirmar la última acción. '
          'Pulsa Actualizar estado antes de intentarlo de nuevo.';
    });
  }

  String _scenarioDescription(String scenario) {
    switch (scenario) {
      case 'disconnected_electrode':
        return 'Caso clínico ficticio: una persona de 45 años acude a un '
            'ECG programado. Durante la adquisición, un canal queda plano '
            'y el equipo muestra una alerta de electrodo desconectado. '
            'La persona está cómoda y conversa con normalidad. Revisa '
            'las condiciones de adquisición antes de aceptar el registro. '
            'Una línea plana por sí sola no identifica la causa.';
      case 'movement':
        return 'Caso clínico ficticio: una persona de 32 años se realiza '
            'un ECG de rutina. Al cambiar de posición, tira de un cable '
            'y aparecen desplazamientos bruscos de la línea de base. '
            'Los electrodos permanecen conectados. Revisa las condiciones '
            'de adquisición y obtén un nuevo registro antes de aceptarlo.';
      case 'muscle_tension':
        return 'Caso clínico ficticio: una persona de 67 años siente frío '
            'durante un ECG programado y mantiene los brazos tensos. '
            'Un ruido irregular oculta partes del trazado, aunque los '
            'electrodos siguen conectados. Revisa las condiciones de '
            'adquisición antes de aceptar el registro.';
      default:
        return 'Revisa las condiciones de adquisición simuladas '
            'antes de solicitar la aceptación del registro.';
    }
  }

  Widget _panel(Widget child, {Color color = Colors.white}) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(22),
      ),
      child: child,
    );
  }

  Widget _primaryButton(String label, VoidCallback? onPressed) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF8052DA), _violet],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white,
          shadowColor: Colors.transparent,
          minimumSize: const Size(double.infinity, 54),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        onPressed: onPressed,
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }

  Widget _statusRow(String label, String value, bool complete) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: complete ? _mint : _peach,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              complete ? Icons.check_rounded : Icons.priority_high_rounded,
              size: 21,
              color: complete
                  ? const Color(0xFF265C44)
                  : const Color(0xFF8A421B),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _steps(bool corrected, bool repeated, bool accepted) {
    final completed = [corrected, repeated, accepted];
    const labels = ['Corregir', 'Repetir adquisición', 'Validar'];
    final count = completed.where((value) => value).length;
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$count de 3 pasos completados',
            style: const TextStyle(
              fontSize: 15,
              color: _muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final single =
                  constraints.maxWidth < 520 ||
                      MediaQuery.textScalerOf(context).scale(1) > 1.3;
              final width = single
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 24) / 3;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (int i = 0; i < 3; i++)
                    SizedBox(
                      width: width,
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: completed[i]
                                  ? _violet
                                  : const Color(0xFFF0E9FF),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: completed[i]
                                ? const Icon(
                              Icons.check,
                              size: 18,
                              color: Colors.white,
                            )
                                : Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: _violet,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              labels[i],
                              style: const TextStyle(fontSize: 14, color: _ink),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSimulation() {
    final simulation = _simulation!;
    final scenario = simulation['scenario'] as String;
    final corrected = simulation['setup_corrected'] == true;
    final connected = simulation['electrode_connected'] == true;
    final repeated = simulation['recorded_after_correction'] == true;
    final qualityOk = simulation['quality_ok'] == true;
    final accepted = simulation['accepted'] == true;
    final blocked = simulation['validation_status'] == 'blocked';
    final correctionLabel = simulation['correction_label'] as String;
    final action = simulation['corrective_action'] as String;

    return [
      _panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _peach,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.description_outlined,
                    size: 23,
                    color: _violet,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Caso clínico ficticio',
                    style: TextStyle(
                      fontSize: 15,
                      color: _muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              simulation['scenario_title'] as String,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                height: 1.3,
                color: _ink,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _scenarioDescription(scenario)
                  .replaceFirst('Caso clínico ficticio: ', ''),
              style: const TextStyle(fontSize: 17, height: 1.6, color: _muted),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      _steps(corrected, repeated, accepted),
      const SizedBox(height: 20),
      _panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Estado del registro simulado',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: _ink,
              ),
            ),
            const SizedBox(height: 8),
            _statusRow(
              'Conexión de electrodos',
              connected ? 'Conectados' : 'Desconectados',
              connected,
            ),
            const Divider(color: _border, height: 1),
            _statusRow(
              'Corrección del problema',
              corrected ? 'Completada' : 'Pendiente',
              corrected,
            ),
            const Divider(color: _border, height: 1),
            _statusRow(
              'Adquisición después de corregir',
              repeated ? 'Repetida' : 'Sin repetir',
              repeated,
            ),
            const Divider(color: _border, height: 1),
            _statusRow(
              'Calidad de la señal simulada',
              qualityOk ? 'Adecuada' : 'Insuficiente',
              qualityOk,
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      Semantics(
        liveRegion: true,
        child: _panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    accepted
                        ? Icons.check_circle_outline
                        : blocked
                        ? Icons.info_outline
                        : Icons.pending_outlined,
                    color: accepted
                        ? const Color(0xFF265C44)
                        : blocked
                        ? const Color(0xFF8A421B)
                        : _violet,
                    size: 25,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      accepted
                          ? 'Aceptado para esta simulación'
                          : blocked
                          ? 'Aceptación bloqueada'
                          : 'Validación pendiente',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                simulation['message'] as String,
                style: const TextStyle(fontSize: 16, height: 1.6, color: _ink),
              ),
              const SizedBox(height: 16),
              Text(
                'Intentos de aceptación bloqueados: ${simulation['blocked_attempts']}',
                style: const TextStyle(fontSize: 14, color: _muted),
              ),
            ],
          ),
          color: accepted
              ? _mint
              : blocked
              ? _peach
              : const Color(0xFFF2ECFC),
        ),
      ),
      const SizedBox(height: 24),
      if (!accepted)
        _panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Acciones de adquisición',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Corrige el problema y obtén un nuevo registro. '
                    'Si intentas validarlo antes, la aceptación se bloqueará.',
                style: TextStyle(fontSize: 15, height: 1.5, color: _muted),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _busy || corrected ? null : () => _runAction(action),
                icon: Icon(
                  corrected ? Icons.check_rounded : Icons.build_outlined,
                ),
                label: Text(correctionLabel, textAlign: TextAlign.center),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _busy || repeated
                    ? null
                    : () => _runAction('repeat'),
                icon: Icon(
                  repeated ? Icons.check_rounded : Icons.replay_rounded,
                ),
                label: const Text(
                  'Repetir adquisición simulada',
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 12),
              _primaryButton(
                'Validar registro',
                _busy ? null : () => _runAction('accept'),
              ),
            ],
          ),
        )
      else
        _primaryButton(
          'Iniciar otro escenario',
          _busy ? null : () => _runAction('start'),
        ),
      const SizedBox(height: 12),
      TextButton.icon(
        onPressed: _busy ? null : () => _runAction('status'),
        icon: const Icon(Icons.refresh),
        label: const Text('Actualizar estado'),
      ),
    ];
  }

  Widget _intro() {
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Tres escenarios para practicar',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w600,
              color: _ink,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '• Electrodo desconectado\n• Movimiento durante la adquisición\n• Tensión muscular',
            style: TextStyle(fontSize: 16, height: 1.8, color: _muted),
          ),
          const SizedBox(height: 18),
          const Text(
            'Cada simulación presenta un caso clínico ficticio. '
                'El escenario cambia para evitar repetir el último iniciado en tu cuenta.',
            style: TextStyle(fontSize: 16, height: 1.6, color: _muted),
          ),
          const SizedBox(height: 24),
          _primaryButton(
            'Iniciar simulación',
            _busy ? null : () => _runAction('start'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    return Theme(
      data: base.copyWith(
        colorScheme: base.colorScheme.copyWith(
          primary: _violet,
          onPrimary: Colors.white,
          surface: Colors.white,
          onSurface: _ink,
        ),
        textTheme: base.textTheme.apply(bodyColor: _ink, displayColor: _ink),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: _violet),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: _violet,
            side: const BorderSide(color: _border),
            minimumSize: const Size(double.infinity, 54),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      child: Scaffold(
        backgroundColor: _canvas,
        appBar: AppBar(
          backgroundColor: _canvas,
          foregroundColor: _ink,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: const Text(
            'Calidad de adquisición',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 28),
                children: [
                  const Text(
                    'Verifica antes de aceptar',
                    style: TextStyle(
                      fontSize: 29,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Un buen registro empieza con una buena adquisición.',
                    style: TextStyle(fontSize: 17, height: 1.5, color: _muted),
                  ),
                  const SizedBox(height: 26),
                  if (_simulation == null) _intro() else ..._buildSimulation(),
                  if (_busy) ...[
                    const SizedBox(height: 18),
                    const Center(child: CircularProgressIndicator()),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 18),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: Color(0xFFA3332A),
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  const Text(
                    'Simulación educativa con estados de adquisición predefinidos. '
                        'No analiza imágenes de ECG ni certifica registros para uso clínico.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, height: 1.5, color: _muted),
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
