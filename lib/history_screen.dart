import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _violet = Color(0xFF7040CC);
const _ink = Color(0xFF242530);
const _muted = Color(0xFF626471);
const _border = Color(0xFFE2DBEF);
const _canvas = Color(0xFFFFFEFC);

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<Map<String, dynamic>>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _historyFuture = _loadHistory();
  }

  Future<List<Map<String, dynamic>>> _loadHistory() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;

    if (user == null) {
      throw StateError('Debes iniciar sesión.');
    }

    final rows = await client
        .from('attempts')
        .select(
      'id, score, max_score, feedback, created_at, '
          'ecg_cases(title)',
    )
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(50);

    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  void _reloadHistory() {
    setState(() {
      _historyFuture = _loadHistory();
    });
  }

  String _formatDate(String value) {
    final date = DateTime.parse(value).toLocal();

    const months = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '${date.day} ${months[date.month - 1]} '
        '${date.year} • $hour:$minute';
  }

  Future<void> _refreshHistory() async {
    final request = _loadHistory();
    setState(() => _historyFuture = request);
    try {
      await request;
    } catch (_) {
      // FutureBuilder provides the error message and retry action.
    }
  }

  Widget _buildAttemptCard(Map<String, dynamic> attempt) {
    final relatedCase = attempt['ecg_cases'];
    final title = relatedCase is Map
        ? relatedCase['title'] as String? ?? 'Caso de ECG'
        : 'Caso de ECG';
    final score = attempt['score'] as int;
    final maxScore = attempt['max_score'] as int;
    final completeScore = score == maxScore;
    final feedback = (attempt['feedback'] as String)
        .replaceAll(' Acción correctiva:', '\n\nAcción correctiva:')
        .replaceAll(
      ' Comprobación de calidad:',
      '\n\nComprobación de calidad:',
    );

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: PageStorageKey(attempt['id']),
        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        childrenPadding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: _violet,
        collapsedIconColor: _violet,
        title: Wrap(
          spacing: 14,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            Semantics(
              label: 'Puntaje: $score de $maxScore',
              child: ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: completeScore
                        ? const Color(0xFFE2F3EB)
                        : const Color(0xFFF0E9FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$score / $maxScore',
                    style: TextStyle(
                      color: completeScore ? const Color(0xFF265C44) : _violet,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.schedule_rounded, size: 17, color: _muted),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  _formatDate(attempt['created_at'] as String),
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: _muted,
                  ),
                ),
              ),
            ],
          ),
        ),
        children: [
          const Divider(color: _border, height: 1),
          const SizedBox(height: 20),
          const Row(
            children: [
              Icon(Icons.notes_rounded, color: _violet, size: 21),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Para repasar',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: _ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              feedback,
              style: const TextStyle(fontSize: 16, height: 1.6, color: _muted),
            ),
          ),
          const SizedBox(height: 18),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.cloud_done_outlined,
                color: Color(0xFF265C44),
                size: 19,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Resultado guardado en tu cuenta.',
                  style: TextStyle(fontSize: 13, color: _muted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyHistory() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEBDD),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.history_rounded, size: 32, color: _violet),
          ),
          const SizedBox(height: 18),
          const Text(
            'Tu aprendizaje empieza aquí',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w600,
              color: _ink,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Todavía no tienes intentos completados. '
                'Resuelve un ejercicio y guarda el resultado para verlo aquí.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, height: 1.5, color: _muted),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Volver a los casos'),
          ),
        ],
      ),
    );
  }

  Widget _buildHistory(List<Map<String, dynamic>> attempts) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 28),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tu historial de aprendizaje',
                    style: TextStyle(
                      fontSize: 29,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Cada intento cuenta. Toca un resultado para repasar su explicación.',
                    style: TextStyle(fontSize: 16, height: 1.5, color: _muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBDD),
                borderRadius: BorderRadius.circular(17),
              ),
              child: const Icon(
                Icons.history_rounded,
                color: _violet,
                size: 27,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEDE5FF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${attempts.length} ${attempts.length == 1 ? "intento mostrado" : "intentos mostrados"}',
                style: const TextStyle(
                  color: _violet,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            const Text(
              'Hasta 50, del más reciente al más antiguo.',
              style: TextStyle(fontSize: 13, color: _muted),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Fechas y horas en la zona horaria de tu dispositivo.',
          style: TextStyle(fontSize: 13, height: 1.5, color: _muted),
        ),
        const SizedBox(height: 24),
        if (attempts.isEmpty)
          _emptyHistory()
        else
          ...attempts.map(_buildAttemptCard),
        const SizedBox(height: 16),
        const Text(
          'Los puntajes son educativos y no certifican competencia clínica.',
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
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: _violet,
            side: const BorderSide(color: _violet),
            minimumSize: const Size(0, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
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
            'Historial',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
          ),
          actions: [
            IconButton(
              tooltip: 'Actualizar historial',
              onPressed: _reloadHistory,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: RefreshIndicator(
                onRefresh: _refreshHistory,
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _historyFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(28),
                        children: [
                          const SizedBox(height: 60),
                          const Icon(
                            Icons.wifi_off_outlined,
                            size: 40,
                            color: _muted,
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'No se pudo cargar tu historial. '
                                'Revisa tu conexión e inténtalo de nuevo.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          TextButton.icon(
                            onPressed: _reloadHistory,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Reintentar'),
                          ),
                        ],
                      );
                    }
                    return _buildHistory(snapshot.data ?? []);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
