import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'acquisition_screen.dart';
import 'case_screen.dart';
import 'history_screen.dart';

const _violet = Color(0xFF7040CC);
const _ink = Color(0xFF242530);
const _muted = Color(0xFF626471);
const _border = Color(0xFFE2DBEF);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Map<String, dynamic>>> _casesFuture;
  bool _closingSession = false;

  @override
  void initState() {
    super.initState();
    _casesFuture = _loadCases();
  }

  Future<List<Map<String, dynamic>>> _loadCases() async {
    final client = Supabase.instance.client;
    final rows = await client
        .from('ecg_cases')
        .select('id, title, description, image_path')
        .eq('is_published', true)
        .order('display_order', ascending: true);
    final cases = <Map<String, dynamic>>[];
    for (final row in rows) {
      final item = Map<String, dynamic>.from(row);
      final path = item['image_path'] as String?;
      if (path == null || path.isEmpty) {
        throw StateError('Falta la imagen del caso.');
      }
      item['image_url'] = await client.storage
          .from('ecg-images')
          .createSignedUrl(path, 900);
      cases.add(item);
    }
    return cases;
  }

  void _reloadCases() => setState(() => _casesFuture = _loadCases());

  Future<void> _refreshCases() async {
    final request = _loadCases();
    setState(() => _casesFuture = request);
    try {
      await request;
    } catch (_) {
      // FutureBuilder displays the error and a retry action.
    }
  }

  Future<void> _signOut() async {
    if (_closingSession) return;
    setState(() => _closingSession = true);
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo cerrar sesión. Inténtalo de nuevo.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _closingSession = false);
    }
  }

  void _open(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  void _openImage(String title, String imageUrl) {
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
                            'No se pudo cargar la imagen. Ciérrala y actualiza los casos.',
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

  Future<void> _handleMenu(String value) async {
    switch (value) {
      case 'history':
        _open(const HistoryScreen());
        break;
      case 'quality':
        _open(const AcquisitionScreen());
        break;
      case 'refresh':
        _reloadCases();
        break;
      case 'sign_out':
        await _signOut();
        break;
    }
  }

  Widget _navigationTile(
    String label,
    IconData icon,
    Color accent,
    Widget screen,
    double width,
    bool stacked,
  ) {
    final symbol = Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: accent,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Icon(icon, color: _violet, size: 27),
    );
    final text = Text(
      label,
      textAlign: stacked ? TextAlign.center : TextAlign.start,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: _ink,
      ),
    );
    return SizedBox(
      width: width,
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: _border),
          borderRadius: BorderRadius.circular(20),
        ),
        child: InkWell(
          onTap: () => _open(screen),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: stacked
                ? Column(children: [symbol, const SizedBox(height: 12), text])
                : Row(
                    children: [
                      symbol,
                      const SizedBox(width: 12),
                      Expanded(child: text),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _navigation(double width) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final single = width < 480 || largeText;
    final tileWidth = single ? width : (width - 12) / 2;
    final stacked = !single && tileWidth < 235;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _navigationTile(
          'Historial',
          Icons.history_rounded,
          const Color(0xFFFFEBDD),
          const HistoryScreen(),
          tileWidth,
          stacked,
        ),
        _navigationTile(
          'Calidad de adquisición',
          Icons.monitor_heart_outlined,
          const Color(0xFFEDE5FF),
          const AcquisitionScreen(),
          tileWidth,
          stacked,
        ),
      ],
    );
  }

  Widget _caseCard(Map<String, dynamic> item, {bool featured = false}) {
    final title = item['title'] as String;
    final imageUrl = item['image_url'] as String;
    void start() => _open(CaseScreen(caseId: item['id'] as String));
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: _border),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: EdgeInsets.all(featured ? 22 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: featured ? 25 : 22,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),

              ],
            ),
            const SizedBox(height: 16),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFF0ECF6)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: AspectRatio(
                aspectRatio: 2.5,
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  semanticLabel: '$title: registro de ECG sintético',
                  loadingBuilder: (_, child, progress) => progress == null
                      ? child
                      : const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                  errorBuilder: (_, error, stackTrace) => Center(
                    child: TextButton.icon(
                      onPressed: _reloadCases,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Recargar imagen'),
                    ),
                  ),
                ),
              ),
            ),
            if (featured) ...[
              const SizedBox(height: 12),
              const Text(
                'Registro sintético para practicar',
                style: TextStyle(fontSize: 15, color: _muted),
              ),
            ],
            const SizedBox(height: 16),
            if (featured)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8052DA), _violet],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: FilledButton(
                  onPressed: start,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                  ),
                  child: const Text('Iniciar ejercicio'),
                ),
              )
            else
              OutlinedButton(
                onPressed: start,
                child: const Text('Iniciar ejercicio'),
              ),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: () => _openImage(title, imageUrl),
              icon: const Icon(Icons.zoom_in, size: 19),
              label: const Text('Ampliar ECG'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _caseList(double width) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _casesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Column(
            children: [
              const Text(
                'No se pudieron cargar los casos. '
                'Revisa tu conexión e inténtalo de nuevo.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _reloadCases,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          );
        }
        final cases = snapshot.data ?? [];
        final twoColumns =
            width >= 600 && MediaQuery.textScalerOf(context).scale(1) <= 1.3;
        final cardWidth = twoColumns ? (width - 18) / 2 : width;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Casos de práctica',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE5FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${cases.length} ${cases.length == 1 ? "caso" : "casos"}',
                    style: const TextStyle(
                      color: _violet,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (cases.isEmpty)
              const Text('Todavía no hay casos disponibles.')
            else ...[
              _caseCard(cases.first, featured: true),
              if (cases.length > 1) ...[
                const SizedBox(height: 18),
                Wrap(
                  spacing: 18,
                  runSpacing: 18,
                  children: [
                    for (final item in cases.skip(1))
                      SizedBox(width: cardWidth, child: _caseCard(item)),
                  ],
                ),
              ],
            ],
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final localTheme = base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: _violet,
        onPrimary: Colors.white,
        surface: Colors.white,
        onSurface: _ink,
      ),
      textTheme: base.textTheme.apply(bodyColor: _ink, displayColor: _ink),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: _violet,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _violet,
          side: const BorderSide(color: _violet),
          minimumSize: const Size(double.infinity, 50),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: _violet),
      ),
    );
    return Theme(
      data: localTheme,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFFEFC),
        appBar: AppBar(
          backgroundColor: const Color(0xFFFFFEFC),
          foregroundColor: _ink,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.monitor_heart_outlined, color: _violet, size: 30),
              SizedBox(width: 10),
              Text(
                'PulsoLab',
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Abrir menú',
              enabled: !_closingSession,
              color: Colors.white,
              surfaceTintColor: Colors.transparent,
              position: PopupMenuPosition.under,
              onSelected: _handleMenu,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'history', child: Text('Historial')),
                PopupMenuItem(
                  value: 'quality',
                  child: Text('Calidad de adquisición'),
                ),
                PopupMenuItem(
                  value: 'refresh',
                  child: Text('Actualizar casos'),
                ),
                PopupMenuDivider(),
                PopupMenuItem(value: 'sign_out', child: Text('Cerrar sesión')),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_closingSession)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      const Icon(Icons.menu_rounded),
                    const SizedBox(width: 8),
                    const Text(
                      'Menú',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: _refreshCases,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1064),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final showPulse =
                            width >= 760 &&
                            MediaQuery.textScalerOf(context).scale(1) <= 1.3;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Tu práctica de ECG',
                                        style: TextStyle(
                                          fontSize: width < 480 ? 29 : 36,
                                          height: 1.2,
                                          fontWeight: FontWeight.w700,
                                          color: _ink,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      const Text(
                                        'Observa, identifica y aprende.',
                                        style: TextStyle(
                                          fontSize: 18,
                                          height: 1.5,
                                          color: _muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (showPulse) ...[
                                  const SizedBox(width: 24),
                                  const ExcludeSemantics(
                                    child: SizedBox(
                                      width: 190,
                                      height: 76,
                                      child: CustomPaint(
                                        painter: _PulsePainter(),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 30),
                            _navigation(width),
                            const SizedBox(height: 36),
                            _caseList(width),
                            const SizedBox(height: 28),
                            const Text(
                              'Uso educativo con casos sintéticos.\n'
                              'No utilizar para diagnóstico ni decisiones clínicas.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.5,
                                color: _muted,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Decorative identity mark; never a clinical signal or an exercise image.
class _PulsePainter extends CustomPainter {
  const _PulsePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _violet
      ..strokeWidth = 2.7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const points = [
      Offset(0, .55),
      Offset(.17, .55),
      Offset(.22, .45),
      Offset(.27, .55),
      Offset(.34, .55),
      Offset(.39, .13),
      Offset(.44, .85),
      Offset(.49, .55),
      Offset(.59, .55),
      Offset(.64, .38),
      Offset(.70, .55),
      Offset(1, .55),
    ];
    final path = Path()..moveTo(0, size.height * points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx * size.width, point.dy * size.height);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PulsePainter oldDelegate) => false;
}
