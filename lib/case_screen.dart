import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _violet = Color(0xFF7040CC);
const _ink = Color(0xFF242530);
const _muted = Color(0xFF626471);
const _border = Color(0xFFE2DBEF);
const _mint = Color(0xFFE2F3EB);
const _peach = Color(0xFFFFEBDD);
const _canvas = Color(0xFFFFFEFC);

class CaseScreen extends StatefulWidget {
  final String caseId;

  const CaseScreen({super.key, required this.caseId});

  @override
  State<CaseScreen> createState() => _CaseScreenState();
}

class _CaseScreenState extends State<CaseScreen> {
  late Future<Map<String, dynamic>> _caseFuture;

  final _scrollController = ScrollController();
  final _feedbackKey = GlobalKey();
  final Map<String, String> _selected = {};
  final Map<String, Map<String, dynamic>> _feedback = {};

  static const _questionTypes = ['problem', 'action', 'quality'];

  static const _questionFields = [
    'problem_question',
    'action_question',
    'quality_question',
  ];

  int _step = 0;
  bool _busy = false;
  String? _error;
  Map<String, dynamic>? _result;

  String get _currentType => _questionTypes[_step];

  bool get _currentAnswered => _feedback.containsKey(_currentType);

  @override
  void initState() {
    super.initState();
    _caseFuture = _loadCase();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _loadCase() async {
    final client = Supabase.instance.client;

    final caseRow = await client
        .from('ecg_cases')
        .select(
      'id, title, description, image_path, '
          'problem_question, action_question, quality_question',
    )
        .eq('id', widget.caseId)
        .single();

    final options = await client
        .from('case_options')
        .select('id, question_type, label, display_order')
        .eq('case_id', widget.caseId)
        .order('display_order', ascending: true);

    for (final type in _questionTypes) {
      final count = options
          .where((option) => option['question_type'] == type)
          .length;

      if (count != 3) {
        throw StateError('Las opciones del caso están incompletas.');
      }
    }

    final imagePath = caseRow['image_path'] as String?;

    if (imagePath == null || imagePath.isEmpty) {
      throw StateError('Falta la imagen del caso.');
    }

    final imageUrl = await client.storage
        .from('ecg-images')
        .createSignedUrl(imagePath, 900);

    return {...caseRow, 'options': options, 'image_url': imageUrl};
  }

  void _reloadCase() {
    setState(() {
      _caseFuture = _loadCase();
    });
  }

  void _scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;

      _scrollController.jumpTo(0);
    });
  }

  void _scrollToFeedback() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;

      final reduceMotion = MediaQuery.of(context).disableAnimations;
      final feedbackContext = _feedbackKey.currentContext;
      if (_error == null && feedbackContext != null) {
        Scrollable.ensureVisible(
          feedbackContext,
          alignment: 0.08,
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
        return;
      }
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _checkAnswer() async {
    if (_busy || _currentAnswered) return;

    final type = _currentType;
    final optionId = _selected[type];

    if (optionId == null) {
      setState(() {
        _error = 'Selecciona una respuesta antes de continuar.';
      });
      _scrollToFeedback();
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final response = await Supabase.instance.client.rpc(
        'check_ecg_answer',
        params: {
          'p_case_id': widget.caseId,
          'p_question_type': type,
          'p_option_id': optionId,
        },
      );

      if (!mounted) return;

      setState(() {
        _feedback[type] = Map<String, dynamic>.from(response as Map);
      });

      _scrollToFeedback();
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error =
        'No se pudo comprobar tu respuesta. '
            'Revisa tu conexión e inténtalo de nuevo.';
      });

      _scrollToFeedback();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _nextQuestion() {
    if (_busy || !_currentAnswered || _step >= 2) return;

    setState(() {
      _step++;
      _error = null;
    });

    _scrollToTop();
  }

  Future<void> _finishExercise() async {
    if (_busy || _result != null) return;

    final complete = _questionTypes.every(
          (type) => _selected.containsKey(type) && _feedback.containsKey(type),
    );

    if (!complete) {
      setState(() {
        _error = 'Completa las tres preguntas.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final response = await Supabase.instance.client.rpc(
        'submit_ecg_attempt',
        params: {
          'p_case_id': widget.caseId,
          'p_problem_option_id': _selected['problem'],
          'p_action_option_id': _selected['action'],
          'p_quality_option_id': _selected['quality'],
        },
      );

      if (!mounted) return;

      setState(() {
        _result = Map<String, dynamic>.from(response as Map);
      });

      _scrollToTop();
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error =
        'No se pudo confirmar el guardado de tu resultado. '
            'Si se interrumpió la conexión, el intento '
            'puede haberse guardado. Reintentarlo puede crear '
            'otro intento.';
      });

      _scrollToFeedback();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _gradientButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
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
        child: _busy
            ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2,
          ),
        )
            : Text(label, textAlign: TextAlign.center),
      ),
    );
  }

  Widget _panel({required Widget child, Color color = Colors.white}) {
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

  void _showEcg(String title, String imageUrl) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog.fullscreen(
        child: Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            foregroundColor: _ink,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            title: Text(title),
            actions: [
              IconButton(
                tooltip: 'Cerrar imagen',
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Separa dos dedos para ampliar y arrastra para explorar.',
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 6,
                    child: Center(
                      child: Image.network(
                        imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, error, stackTrace) => const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'No se pudo cargar la imagen. Ciérrala y vuelve a cargar el caso.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedback(Map<String, dynamic> feedback) {
    final correct = feedback['is_correct'] == true;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Semantics(
        liveRegion: true,
        child: _panel(
          color: correct ? _mint : _peach,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    correct ? Icons.check_circle_outline : Icons.info_outline,
                    color: correct
                        ? const Color(0xFF265C44)
                        : const Color(0xFF8A421B),
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      correct ? '¡Correcto!' : 'Revisemos esta respuesta',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Respuesta correcta',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _muted,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                feedback['correct_answer'] as String,
                style: const TextStyle(
                  fontSize: 17,
                  height: 1.5,
                  fontWeight: FontWeight.w600,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                feedback['feedback'] as String,
                style: const TextStyle(fontSize: 16, height: 1.6, color: _ink),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _option(Map<String, dynamic> option, int index, bool answered) {
    final selected = _selected[_currentType] == option['id'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        selected: selected,
        child: OutlinedButton(
          onPressed: _busy || answered
              ? null
              : () {
            setState(() {
              _selected[_currentType] = option['id'] as String;
              _error = null;
            });
          },
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            minimumSize: const Size(double.infinity, 64),
            padding: const EdgeInsets.all(16),
            backgroundColor: selected ? const Color(0xFFF0E9FF) : Colors.white,
            foregroundColor: _ink,
            disabledForegroundColor: _ink,
            side: BorderSide(
              color: selected ? _violet : _border,
              width: selected ? 1.6 : 1,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? _violet : const Color(0xFFF5F3F8),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  String.fromCharCode(65 + index),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : _muted,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  option['label'] as String,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: _ink,
                  ),
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 8),
                const Icon(Icons.check_circle, color: _violet, size: 21),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestion(Map<String, dynamic> data) {
    final answered = _currentAnswered;
    final options = (data['options'] as List)
        .map((option) => Map<String, dynamic>.from(option as Map))
        .where((option) => option['question_type'] == _currentType)
        .toList();
    final feedback = _feedback[_currentType];
    final imageUrl = data['image_url'] as String;
    final title = data['title'] as String;
    const stages = [
      'Identifica el problema',
      'Elige una acción',
      'Comprueba la calidad',
    ];

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 29,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFEDE5FF),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(
                'Pregunta ${_step + 1} de 3',
                style: const TextStyle(
                  fontSize: 14,
                  color: _violet,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            for (int i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: i < _step || (i == _step && answered)
                        ? _violet
                        : i == _step
                        ? const Color(0xFFC9B3EE)
                        : const Color(0xFFEDEAF2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Text(
          stages[_step],
          style: const TextStyle(fontSize: 16, color: _muted),
        ),
        const SizedBox(height: 24),
        _panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.notes_rounded, color: _violet, size: 21),
                  SizedBox(width: 10),
                  Text(
                    'Contexto del caso',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: _ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                data['description'] as String,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.6,
                  color: _muted,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFF0ECF6)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AspectRatio(
                  aspectRatio: 2.5,
                  child: InteractiveViewer(
                    key: ValueKey('ecg-$_step'),
                    minScale: 1,
                    maxScale: 6,
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      semanticLabel: 'Registro de ECG sintético de $title',
                      errorBuilder: (_, error, stackTrace) => Center(
                        child: TextButton(
                          onPressed: _busy ? null : _reloadCase,
                          child: const Text('Volver a cargar imagen'),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => _showEcg(title, imageUrl),
                icon: const Icon(Icons.zoom_in, size: 20),
                label: const Text('Ampliar ECG'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                data[_questionFields[_step]] as String,
                style: const TextStyle(
                  fontSize: 21,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                answered
                    ? 'Respuesta comprobada. Continúa cuando termines de leer.'
                    : 'Selecciona una opción.',
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: _muted,
                ),
              ),
              const SizedBox(height: 20),
              for (int i = 0; i < options.length; i++)
                _option(options[i], i, answered),
            ],
          ),
        ),
        if (feedback != null)
          _SoftEntrance(key: _feedbackKey, child: _buildFeedback(feedback)),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              style: const TextStyle(color: Color(0xFFA3332A), height: 1.5),
            ),
          ),
        ],
        const SizedBox(height: 24),
        if (!answered)
          _gradientButton(
            label: 'Comprobar respuesta',
            onPressed: _busy ? null : _checkAnswer,
          )
        else if (_step < 2)
          _gradientButton(
            label: 'Siguiente pregunta',
            onPressed: _busy ? null : _nextQuestion,
          )
        else
          _gradientButton(
            label: 'Ver resultado',
            onPressed: _busy ? null : _finishExercise,
          ),
        const SizedBox(height: 18),
        const Text(
          'Completa las tres preguntas y pulsa Ver resultado para guardar tu intento.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, height: 1.5, color: _muted),
        ),
      ],
    );
  }

  Widget _resultRow(String label, bool correct) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: correct ? _mint : _peach,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              correct ? Icons.check_rounded : Icons.close_rounded,
              size: 22,
              color: correct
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
                  correct ? 'Correcto' : 'Incorrecto',
                  style: const TextStyle(fontSize: 14, color: _muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResult() {
    final result = _result!;
    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
      children: [
        const Text(
          'Ejercicio completado',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: _ink,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Cada respuesta es una oportunidad para aprender.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, height: 1.5, color: _muted),
        ),
        const SizedBox(height: 24),
        _panel(
          color: const Color(0xFFF2ECFC),
          child: Column(
            children: [
              const Text(
                'Tu puntaje',
                style: TextStyle(fontSize: 16, color: _muted),
              ),
              const SizedBox(height: 10),
              Text(
                '${result['score']} / ${result['max_score']}',
                style: const TextStyle(
                  fontSize: 54,
                  fontWeight: FontWeight.w700,
                  color: _violet,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Resultado de este intento',
                style: TextStyle(fontSize: 14, color: _muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Resumen de respuestas',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 8),
              _resultRow(
                'Identificación del problema',
                result['problem_correct'] == true,
              ),
              const Divider(color: _border),
              _resultRow('Acción correctiva', result['action_correct'] == true),
              const Divider(color: _border),
              _resultRow(
                'Comprobación de calidad',
                result['quality_correct'] == true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (result['feedback'] is String)
          _panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Para repasar',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  result['feedback'] as String,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.6,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 20),
        const Row(
          children: [
            Icon(Icons.cloud_done_outlined, color: Color(0xFF265C44), size: 21),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Tu intento se guardó en tu cuenta.',
                style: TextStyle(fontSize: 15, color: _muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _gradientButton(
          label: 'Volver a los casos',
          onPressed: () => Navigator.of(context).pop(),
        ),
        const SizedBox(height: 20),
        const Text(
          'Uso educativo. Este puntaje no certifica un registro para uso clínico.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, height: 1.5, color: _muted),
        ),
      ],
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
      ),
      child: Scaffold(
        backgroundColor: _canvas,
        appBar: AppBar(
          backgroundColor: _canvas,
          foregroundColor: _ink,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            _result != null ? 'Resultado' : 'Pregunta ${_step + 1} de 3',
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: _result != null
                  ? _SoftEntrance(
                key: const ValueKey('exercise-result'),
                child: _buildResult(),
              )
                  : FutureBuilder<Map<String, dynamic>>(
                future: _caseFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }
                  if (snapshot.hasError || snapshot.data == null) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.wifi_off_outlined,
                              size: 38,
                              color: _muted,
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'No se pudo cargar este ejercicio.',
                            ),
                            const SizedBox(height: 16),
                            TextButton(
                              onPressed: _reloadCase,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return _SoftEntrance(
                    key: ValueKey('question-$_step'),
                    child: _buildQuestion(snapshot.data!),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Animate each new section once, without keeping an outgoing question active.
class _SoftEntrance extends StatelessWidget {
  final Widget child;
  const _SoftEntrance({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}
