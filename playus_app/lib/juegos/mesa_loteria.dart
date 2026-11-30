import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../pantallas/estilo.dart';

class MesaLoteria extends StatefulWidget {
  final Map<String, dynamic> estado;
  final List<String> opciones;
  final List<String> mano;
  final ValueChanged<int> enviar;
  final bool esTv;

  const MesaLoteria({
    super.key,
    required this.estado,
    required this.opciones,
    required this.mano,
    required this.enviar,
    this.esTv = false,
  });

  static String emojiFigura(String nombre) => switch (nombre) {
    'Gallo' => '🐓',
    'Diablito' => '😈',
    'Dama' => '💃',
    'Catrín' => '🎩',
    'Paraguas' => '☂️',
    'Sirena' => '🧜‍♀️',
    'Escalera' => '🪜',
    'Botella' => '🍾',
    'Barril' => '🛢️',
    'Árbol' => '🌳',
    'Melón' => '🍈',
    'Valiente' => '⚔️',
    'Gorrito' => '🧢',
    'Muerte' => '💀',
    'Pera' => '🍐',
    'Bandera' => '🇲🇽',
    'Bandolón' => '🎸',
    'Violoncello' => '🎻',
    'Garza' => '🦩',
    'Pájaro' => '🐦',
    'Mano' => '✋',
    'Bota' => '🥾',
    'Luna' => '🌙',
    'Cotorro' => '🦜',
    'Borracho' => '🍺',
    'Negrito' => '🕺',
    'Corazón' => '❤️',
    'Sandía' => '🍉',
    'Tambor' => '🥁',
    'Camarón' => '🦐',
    'Jaras' => '🏹',
    'Músico' => '🎺',
    'Araña' => '🕷️',
    'Soldado' => '💂',
    'Estrella' => '⭐',
    'Cazo' => '🍲',
    'Mundo' => '🌎',
    'Apache' => '🪶',
    'Nopal' => '🌵',
    'Alacrán' => '🦂',
    'Rosa' => '🌹',
    'Calavera' => '☠️',
    'Campana' => '🔔',
    'Cantarito' => '🏺',
    'Venado' => '🦌',
    'Sol' => '☀️',
    'Corona' => '👑',
    'Chalupa' => '🛶',
    'Pino' => '🌲',
    'Pescado' => '🐟',
    'Palma' => '🌴',
    'Maceta' => '🪴',
    'Arpa' => '🎵',
    'Rana' => '🐸',
    _ => '🎴',
  };

  static Color colorCarta(String nombre) {
    const paleta = [
      Color(0xffe11d48),
      Color(0xff0d9488),
      Color(0xffd97706),
      Color(0xff2563eb),
      Color(0xff16a34a),
      Color(0xff9333ea),
    ];
    return paleta[nombre.hashCode.abs() % paleta.length];
  }

  @override
  State<MesaLoteria> createState() => _MesaLoteriaState();
}

class _MesaLoteriaState extends State<MesaLoteria>
    with SingleTickerProviderStateMixin {
  static const _duracionCarta = Duration(seconds: 10);
  late final AnimationController _barraTiempo;
  Timer? _timerAvance;

  @override
  void initState() {
    super.initState();
    _barraTiempo = AnimationController(vsync: this, duration: _duracionCarta);
    _reiniciarCiclo();
  }

  @override
  void didUpdateWidget(MesaLoteria old) {
    super.didUpdateWidget(old);
    final fin = (widget.estado['resultado'] as String? ?? '').isNotEmpty;
    if (fin) {
      _timerAvance?.cancel();
      _barraTiempo.stop();
      return;
    }
    if (old.estado['canto'] != widget.estado['canto']) {
      _reiniciarCiclo();
    }
  }

  void _reiniciarCiclo() {
    _timerAvance?.cancel();
    final fin = (widget.estado['resultado'] as String? ?? '').isNotEmpty;
    if (fin) return;

    _barraTiempo.forward(from: 0);
    // Los teléfonos disparan el avance automático al cumplir los 10 segundos
    if (!widget.esTv) {
      _timerAvance = Timer(_duracionCarta, () {
        if (!mounted) return;
        final terminado =
            (widget.estado['resultado'] as String? ?? '').isNotEmpty;
        if (!terminado) widget.enviar(17);
      });
    }
  }

  @override
  void dispose() {
    _timerAvance?.cancel();
    _barraTiempo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canto = (widget.estado['canto'] as int?) ?? 1;
    final total = (widget.estado['totalCartas'] as int?) ?? 54;
    final cartaActual = (widget.estado['cartaActual'] as String?) ?? '';
    final numeroActual = (widget.estado['numeroActual'] as int?) ?? canto;
    final terminado = (widget.estado['resultado'] as String? ?? '').isNotEmpty;

    // VISTA TV: Solo muestra la carta actual que va saliendo + barra de 10s
    if (widget.esTv) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xfffff8eb), Color(0xffffedd5)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xfff59e0b), width: 2.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _PapelPicado(),
            const SizedBox(height: 12),
            Text(
              'CARTA $canto DE $total',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 14,
                color: Color(0xff9a3412),
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 420),
              transitionBuilder: (child, anim) => ScaleTransition(
                scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: _TarjetaLoteria(
                key: ValueKey('tv_${canto}_$cartaActual'),
                numero: numeroActual,
                nombre: cartaActual,
                ancho: 220,
              ),
            ),
            const SizedBox(height: 20),
            if (!terminado)
              SizedBox(
                width: 240,
                child: AnimatedBuilder(
                  animation: _barraTiempo,
                  builder: (_, __) => ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: 1.0 - _barraTiempo.value,
                      minHeight: 8,
                      backgroundColor: const Color(0xfffde68a),
                      color: const Color(0xffd97706),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    // VISTA CELULAR: Tabla 4×4 limpia (sin pistas ni resaltados) + frijoles
    final marcadas = widget.mano.where((s) => s.startsWith('✓ ')).length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Barra superior discreta con progreso del mazo (sin revelar la carta)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Carta $canto de $total',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: tintaSuave,
              ),
            ),
            Text(
              '$marcadas / 16 frijoles',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: Color(0xff9a3412),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (!terminado)
          AnimatedBuilder(
            animation: _barraTiempo,
            builder: (_, __) => ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: 1.0 - _barraTiempo.value,
                minHeight: 5,
                backgroundColor: const Color(0xfffde68a),
                color: const Color(0xffd97706),
              ),
            ),
          ),
        const SizedBox(height: 12),

        // Tabla tradicional de 4×4 (toca cualquier casilla para poner/quitar frijol)
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xfffff3db),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xffd97706), width: 2.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: GridView.builder(
            shrinkWrap: true,
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 0.78,
            ),
            itemCount: widget.mano.length,
            itemBuilder: (_, i) {
              final raw = widget.mano[i];
              final marcada = raw.startsWith('✓ ');
              final nombre = raw.replaceFirst('✓ ', '');
              final acento = MesaLoteria.colorCarta(nombre);

              return GestureDetector(
                onTap: terminado ? null : () => widget.enviar(i),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: acento.withValues(alpha: 0.45),
                      width: 1.2,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              MesaLoteria.emojiFigura(nombre),
                              style: const TextStyle(fontSize: 26),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              nombre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: tinta,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (marcada)
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 1.6, end: 1.0),
                          duration: const Duration(milliseconds: 320),
                          curve: Curves.bounceOut,
                          builder: (_, s, child) =>
                              Transform.scale(scale: s, child: child),
                          child: const _Frijol(tamano: 36),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),

        // Botón para reclamar ¡Lotería! (Tabla Llena)
        if (!terminado)
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: marcadas == 16
                    ? const Color(0xffe11d48)
                    : tinta,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () => widget.enviar(16),
              icon: const Icon(Icons.campaign_rounded),
              label: const Text(
                '¡GRITAR LOTERÍA!',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _TarjetaLoteria extends StatelessWidget {
  final int numero;
  final String nombre;
  final double ancho;

  const _TarjetaLoteria({
    super.key,
    required this.numero,
    required this.nombre,
    required this.ancho,
  });

  @override
  Widget build(BuildContext context) {
    final alto = ancho * 1.44;
    final color = MesaLoteria.colorCarta(nombre);

    return Container(
      width: ancho,
      height: alto,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color, width: 3),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(
          children: [
            Positioned(
              top: 8,
              left: 10,
              child: Text(
                '$numero',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: color,
                ),
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Text(
                  MesaLoteria.emojiFigura(nombre),
                  style: const TextStyle(fontSize: 82),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(10),
                  ),
                ),
                child: Text(
                  nombre.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Frijol extends StatelessWidget {
  final double tamano;
  const _Frijol({required this.tamano});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.35,
      child: SizedBox(
        width: tamano,
        height: tamano * 0.72,
        child: CustomPaint(painter: _FrijolPainter()),
      ),
    );
  }
}

class _FrijolPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;

    canvas.drawOval(
      Rect.fromLTWH(2, 3, w - 2, h - 2),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );

    final path = Path()
      ..moveTo(w * 0.18, h * 0.25)
      ..cubicTo(w * 0.40, -h * 0.08, w * 0.92, h * 0.05, w * 0.94, h * 0.48)
      ..cubicTo(w * 0.96, h * 0.92, w * 0.42, h * 1.04, w * 0.14, h * 0.78)
      ..cubicTo(-w * 0.04, h * 0.62, w * 0.02, h * 0.36, w * 0.18, h * 0.25)
      ..close();

    final grad = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xff8d5524), Color(0xff4a2511)],
    ).createShader(Offset.zero & size);

    canvas.drawPath(path, Paint()..shader = grad);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xff2d160a)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );

    canvas.drawOval(
      Rect.fromLTWH(w * 0.28, h * 0.18, w * 0.34, h * 0.18),
      Paint()..color = Colors.white.withValues(alpha: 0.32),
    );
    canvas.drawOval(
      Rect.fromLTWH(w * 0.42, h * 0.52, w * 0.16, h * 0.10),
      Paint()..color = const Color(0xfffde68a).withValues(alpha: 0.75),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PapelPicado extends StatelessWidget {
  const _PapelPicado();

  @override
  Widget build(BuildContext context) {
    const colores = [
      Color(0xffe11d48),
      Color(0xfff59e0b),
      Color(0xff0d9488),
      Color(0xff2563eb),
      Color(0xff16a34a),
      Color(0xff9333ea),
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (int i = 0; i < 12; i++)
          Transform.rotate(
            angle: (i.isEven ? 1 : -1) * 0.04,
            child: ClipPath(
              clipper: _BanderinClipper(),
              child: Container(
                width: 24,
                height: 20,
                color: colores[i % colores.length],
              ),
            ),
          ),
      ],
    );
  }
}

class _BanderinClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..lineTo(size.width, 0)
    ..lineTo(size.width * 0.5, size.height)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
