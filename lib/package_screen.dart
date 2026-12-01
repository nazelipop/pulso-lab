import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'case_screen.dart';

const _violet = Color(0xFF7040CC);
const _ink = Color(0xFF242530);
const _muted = Color(0xFF626471);
const _border = Color(0xFFE2DBEF);
const _mint = Color(0xFFE2F3EB);
const _peach = Color(0xFFFFEBDD);
const _canvas = Color(0xFFFFFEFC);

class PackageScreen extends StatefulWidget {
  const PackageScreen({super.key});

  @override
  State<PackageScreen> createState() => _PackageScreenState();
}

class _PackageScreenState extends State<PackageScreen> {
  late Future<Map<String, dynamic>> _packageFuture;

  // Editorial previews only: no ECG images, questions, or answer keys.
  static const _previews = <Map<String, String>>[
    {
      'case': 'Caso 04',
      'title': 'Movimiento del cable',
      'summary': 'Explora cómo el movimiento durante la adquisición puede alterar un registro.',
    },
    {
      'case': 'Caso 05',
      'title': 'Adquisición interrumpida',
      'summary': 'Revisa una interrupción simulada del registro y una alerta del equipo.',
    },
    {
      'case': 'Caso 06',
      'title': 'Picos aplanados',
      'summary': 'Examina una señal con picos alterados y revisa las condiciones de adquisición.',
    },
    {
      'case': 'Caso 07',
      'title': 'Desplazamiento lento',
      'summary':
      'Practica con un registro cuya línea de base cambia lentamente.',
    },
    {
      'case': 'Caso 08',
      'title': 'Ruido intermitente',
      'summary': 'Explora una alteración que aparece solo durante una parte del registro.',
    },
    {
      'case': 'Caso 09',
      'title': 'Ruido sostenido',
      'summary': 'Practica la revisión de un intervalo prolongado con ruido irregular.',
    },
    {
      'case': 'Caso 10',
      'title': 'Alteraciones combinadas',
      'summary': 'Revisa un registro con varias alteraciones de adquisición combinadas.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _packageFuture = _loadPackage();
  }

  Future<Map<String, dynamic>> _loadPackage() async {
    try {
      final client = Supabase.instance.client;
      final response = await client.rpc(
        'get_package_status',
        params: {'p_package_id': 'ecg-extra-7'},
      );
      final data = Map<String, dynamic>.from(response as Map);
      final status = data['access_status'];
      final hasAccess = status == 'demo' || status == 'verified_purchase';

      final cases = <Map<String, dynamic>>[];
      if (hasAccess) {
        // The database independently enforces access through RLS.
        final rows = await client
            .from('ecg_cases')
            .select('id, title, description')
            .eq('package_id', 'ecg-extra-7')
            .eq('is_published', true)
            .order('display_order', ascending: true);
        cases.addAll(rows.map((row) => Map<String, dynamic>.from(row)));
      }

      data['cases'] = cases;
      return data;
    } on PostgrestException catch (error) {
      debugPrint('PACKAGE_ERROR_CODE: ${error.code}');
      debugPrint('PACKAGE_ERROR_MESSAGE: ${error.message}');
      debugPrint('PACKAGE_ERROR_DETAILS: ${error.details}');
      debugPrint('PACKAGE_ERROR_HINT: ${error.hint}');
      rethrow;
    } catch (error) {
      debugPrint('PACKAGE_ERROR: $error');
      rethrow;
    }
  }

  void _refresh() {
    setState(() => _packageFuture = _loadPackage());
  }

  Future<void> _openCase(String caseId) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => CaseScreen(caseId: caseId)));
    if (mounted) _refresh();
  }

  String _accessTitle(String status) {
    switch (status) {
      case 'demo':
        return 'Acceso temporal de prueba';
      case 'verified_purchase':
        return 'Compra verificada';
      case 'expired':
        return 'Acceso de prueba vencido';
      case 'revoked':
        return 'Acceso revocado';
      default:
        return 'Paquete bloqueado';
    }
  }

  String _accessDescription(String status) {
    switch (status) {
      case 'demo':
        return 'Esta cuenta tiene acceso temporal para pruebas. '
            'No es una compra ni representa ingresos reales.';
      case 'verified_purchase':
        return 'El servidor informa de una compra verificada asociada '
            'a esta cuenta.';
      case 'expired':
        return 'Tu acceso temporal de prueba ha vencido. '
            'No se realizó ninguna compra.';
      case 'revoked':
        return 'El servidor informa de que se revocó el acceso.';
      default:
        return 'Esta cuenta no tiene acceso a los casos adicionales.';
    }
  }

  String _formatExpiry(String value) {
    final date = DateTime.parse(value).toLocal();
    String two(int number) => number.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)} '
        '${two(date.hour)}:${two(date.minute)}';
  }

  Future<void> _refreshPackage() async {
    final request = _loadPackage();
    setState(() => _packageFuture = request);
    try {
      await request;
    } catch (_) {
      // FutureBuilder displays the error and retry action.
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

  Widget _pill(String text, Color background, {Color foreground = _violet}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }

  Widget _buildPreviewCard(Map<String, String> preview) {
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                preview['case']!,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _muted,
                ),
              ),
              _pill('Bloqueado', const Color(0xFFF1EFF5), foreground: _muted),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  preview['title']!,
                  style: const TextStyle(
                    fontSize: 21,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: _ink,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.lock_outline_rounded, color: _violet, size: 23),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            preview['summary']!,
            style: const TextStyle(fontSize: 16, height: 1.6, color: _muted),
          ),
          const SizedBox(height: 18),
          const Text(
            '3 preguntas · Explicación paso a paso',
            style: TextStyle(fontSize: 13, height: 1.5, color: _muted),
          ),
          const SizedBox(height: 6),
          const Text(
            'El ejercicio completo requiere acceso al paquete.',
            style: TextStyle(fontSize: 13, height: 1.5, color: _muted),
          ),
        ],
      ),
    );
  }

  Widget _buildCaseCard(Map<String, dynamic> item) {
    final matching = _previews.where(
          (preview) => preview['case'] == item['title'],
    );
    final topic = matching.isEmpty ? null : matching.first['title'];
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                item['title'] as String,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              _pill('Disponible', _mint, foreground: const Color(0xFF265C44)),
            ],
          ),
          if (topic != null) ...[
            const SizedBox(height: 14),
            Text(
              topic,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w600,
                color: _ink,
                height: 1.3,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            item['description'] as String,
            style: const TextStyle(fontSize: 16, height: 1.6, color: _muted),
          ),
          const SizedBox(height: 18),
          const Text(
            '3 preguntas · Explicación paso a paso',
            style: TextStyle(fontSize: 13, color: _muted),
          ),
          const SizedBox(height: 18),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF8052DA), _violet],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: FilledButton.icon(
              onPressed: () => _openCase(item['id'] as String),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
              ),
              icon: const Icon(Icons.quiz_outlined, size: 20),
              label: const Text('Iniciar ejercicio'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cards(List<Widget> cards) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns =
            constraints.maxWidth >= 720 &&
                MediaQuery.textScalerOf(context).scale(1) <= 1.3;
        final width = twoColumns
            ? (constraints.maxWidth - 18) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: 18,
          runSpacing: 18,
          children: [
            for (final card in cards) SizedBox(width: width, child: card),
          ],
        );
      },
    );
  }

  Widget _buildPackage(Map<String, dynamic> data) {
    final status = data['access_status'] as String;
    final hasAccess = status == 'demo' || status == 'verified_purchase';
    final cases = (data['cases'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    final expiry = data['expires_at'] as String?;
    final expiredOrRevoked = status == 'expired' || status == 'revoked';
    final accessColor = status == 'verified_purchase'
        ? _mint
        : expiredOrRevoked
        ? _peach
        : const Color(0xFFF2ECFC);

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
                  Text(
                    data['title'] as String,
                    style: const TextStyle(
                      fontSize: 29,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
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
                ],
              ),
            ),
            const SizedBox(width: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _mint,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.layers_outlined,
                color: _violet,
                size: 28,
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _pill(
              '${data['case_count']} casos adicionales',
              const Color(0xFFEDE5FF),
            ),
            _pill(
              '3 preguntas por caso',
              const Color(0xFFFFF1E7),
              foreground: const Color(0xFF80502C),
            ),
            _pill(
              'Explicación guiada',
              _mint,
              foreground: const Color(0xFF265C44),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tu acceso',
                style: TextStyle(fontSize: 14, color: _muted),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    hasAccess ? Icons.lock_open_outlined : Icons.lock_outline,
                    size: 25,
                    color: _violet,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _accessTitle(status),
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                _accessDescription(status),
                style: const TextStyle(fontSize: 16, height: 1.6, color: _ink),
              ),
              if (status == 'demo' && expiry != null) ...[
                const SizedBox(height: 14),
                Text(
                  'Vence: ${_formatExpiry(expiry)} (hora local del dispositivo).',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: _muted,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh, size: 20),
                  label: const Text('Actualizar estado de acceso'),
                ),
              ),
            ],
          ),
          color: accessColor,
        ),
        const SizedBox(height: 20),
        _panel(
          const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 22,
                    color: Color(0xFF80502C),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Las compras aún no están disponibles',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Text(
                'La oferta prevista es una compra única, sin suscripción. '
                    'El precio, la tienda y el método de pago todavía no se han elegido. '
                    'Esta versión no realiza cobros.',
                style: TextStyle(fontSize: 15, height: 1.6, color: _muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),
        Text(
          hasAccess ? 'Casos del paquete' : 'Contenido del paquete',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: _ink,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          hasAccess ? 'Elige un caso para comenzar tu práctica.' : 'Explora los temas. Las imágenes, preguntas y explicaciones completas requieren acceso al paquete.',
          style: const TextStyle(fontSize: 16, height: 1.6, color: _muted),
        ),
        const SizedBox(height: 20),
        if (hasAccess) ...[
          if (cases.isEmpty)
            _panel(
              const Text(
                'No se encontraron casos accesibles. '
                    'Actualiza tu estado de acceso; puede haber cambiado.',
                style: TextStyle(fontSize: 16, height: 1.5, color: _muted),
              ),
            )
          else
            _cards(cases.map(_buildCaseCard).toList()),
        ] else ...[
          _cards(_previews.map(_buildPreviewCard).toList()),
          const SizedBox(height: 22),
          const Text(
            'Tus tres casos gratuitos siguen disponibles en la pantalla principal.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, height: 1.5, color: _muted),
          ),
        ],
        const SizedBox(height: 28),
        const Text(
          'Uso educativo con casos sintéticos.\n'
              'No utilizar para diagnóstico ni decisiones clínicas.',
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
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: _violet,
            minimumSize: const Size(double.infinity, 52),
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
            'Paquete de práctica',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1064),
              child: RefreshIndicator(
                onRefresh: _refreshPackage,
                child: FutureBuilder<Map<String, dynamic>>(
                  future: _packageFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError || snapshot.data == null) {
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
                            'No se pudo cargar el paquete. '
                                'Revisa tu conexión e inténtalo de nuevo.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          TextButton(
                            onPressed: _refresh,
                            child: const Text('Reintentar'),
                          ),
                        ],
                      );
                    }
                    return _buildPackage(snapshot.data!);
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
