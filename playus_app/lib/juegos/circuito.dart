import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../pantallas/estilo.dart';

class Circuito extends StatefulWidget {
  final Map<String, dynamic> estado;
  final List<String> opciones;
  final ValueChanged<int> enviar;
  final bool esTv;

  const Circuito({
    super.key,
    required this.estado,
    required this.opciones,
    required this.enviar,
    this.esTv = false,
  });

  @override
  State<Circuito> createState() => _CircuitoState();
}

class _CircuitoState extends State<Circuito> {
  static const coloresSector = [
    Color(0xff1d8cf8), // 0: Azul (abajo-derecha)
    Color(0xffe53935), // 1: Rojo (arriba-derecha)
    Color(0xff2ead4b), // 2: Verde (arriba-izquierda)
    Color(0xfffbc02d), // 3: Amarillo (abajo-izquierda)
  ];

  /// 68 casillas del recorrido perimetral en una cuadrícula de 19×19.
  static final List<(int, int)> recorrido = _construirRecorrido();

  static List<(int, int)> _construirRecorrido() {
    const base = [
      (10, 14), (10, 13), (10, 12), (10, 11),
      (11, 10), (12, 10), (13, 10), (14, 10),
      (15, 10), (16, 10), (17, 10), (18, 10),
      (18, 9),
      (18, 8), (17, 8), (16, 8), (15, 8),
    ];
    final lista = <(int, int)>[];
    for (int s = 0; s < 4; s++) {
      for (final (x, y) in base) {
        lista.add(_rotar(x, y, s));
      }
    }
    return lista;
  }

  static (int, int) _rotar(int x, int y, int sector) => switch (sector) {
    0 => (x, y),
    1 => (y, 18 - x),
    2 => (18 - x, 18 - y),
    _ => (18 - y, x),
  };

  static (double, double) _posCasa(int sector, int fichaIdx) {
    final dx = fichaIdx % 2 == 0 ? 13.5 : 16.5;
    final dy = fichaIdx < 2 ? 13.5 : 16.5;
    return switch (sector) {
      0 => (dx, dy),
      1 => (dy, 18 - dx),
      2 => (18 - dx, 18 - dy),
      _ => (18 - dy, dx),
    };
  }

  static (double, double) _posMeta(int sector) => switch (sector) {
    0 => (9.5, 10.2),
    1 => (10.2, 9.5),
    2 => (9.5, 8.8),
    _ => (8.8, 9.5),
  };

  static (double, double) _posFicha(int sector, int avance, int fichaIdx) {
    if (avance < 0) return _posCasa(sector, fichaIdx);
    if (avance == 71) return _posMeta(sector);
    if (avance >= 64) {
      final paso = avance - 64; // 0..6
      final (rx, ry) = _rotar(9, 17 - paso, sector);
      return (rx + 0.5, ry + 0.5);
    }
    final c = (sector * 17 + avance) % 68;
    final (rx, ry) = recorrido[c];
    return (rx + 0.5, ry + 0.5);
  }

  int _extraerDado() {
    final mesa = List<String>.from(widget.estado['mesa'] as List);
    for (final s in mesa) {
      if (s.startsWith('Dado · ')) {
        return int.tryParse(s.replaceFirst('Dado · ', '')) ?? 0;
      }
    }
    return 0;
  }

  int _indiceJugadorEnTurno() {
    final turno = widget.estado['turno'] as String?;
    final marcador = widget.estado['marcador'] as List;
    final idx = marcador.indexWhere((m) => m['nombre'] == turno);
    return idx < 0 ? 0 : idx;
  }

  @override
  Widget build(BuildContext context) {
    final fichasRaw = widget.estado['fichas'] as List;
    final fichas = [for (final h in fichasRaw) List<int>.from(h as List)];
    final sectoresRaw = widget.estado['sectores'] as List?;
    final sectores = sectoresRaw != null
        ? List<int>.from(sectoresRaw)
        : [for (int p = 0; p < fichas.length; p++) fichas.length == 2 ? p * 2 : p];

    final dado = _extraerDado();
    final idxTurno = _indiceJugadorEnTurno();
    final idxTirar = widget.opciones.indexOf('Tirar el dado');
    final rev = widget.estado['revision'] as int;

    // Agrupa fichas que comparten posición para separarlas visualmente (barreras)
    final ocupacion = <String, List<(int, int)>>{};
    for (int p = 0; p < fichas.length; p++) {
      for (int i = 0; i < fichas[p].length; i++) {
        final (gx, gy) = _posFicha(sectores[p], fichas[p][i], i);
        final clave = '${gx.toStringAsFixed(1)},${gy.toStringAsFixed(1)}';
        ocupacion.putIfAbsent(clave, () => []).add((p, i));
      }
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Barra superior: Dado animado + botón rápido de tirar
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DadoAnimado(
              valor: dado == 0 ? 1 : dado,
              revision: rev,
              activo: !widget.esTv && idxTirar >= 0,
              onTap: !widget.esTv && idxTirar >= 0
                  ? () => widget.enviar(idxTirar)
                  : null,
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dado == 0 ? 'Listo para tirar' : 'Dado: $dado',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: tinta,
                  ),
                ),
                if (!widget.esTv && idxTirar >= 0)
                  const Text(
                    'Toca el dado para lanzar',
                    style: TextStyle(
                      fontSize: 13,
                      color: primario,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else if (!widget.esTv && widget.opciones.isNotEmpty)
                  const Text(
                    'Toca una ficha resaltada para mover',
                    style: TextStyle(
                      fontSize: 13,
                      color: tintaSuave,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Tablero clásico con marco de madera y fichas animadas
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: widget.esTv ? 540 : 460),
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xff7b5442), Color(0xff4f3326)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final lado = box.maxWidth;
                      final celda = lado / 19;
                      final tamFicha = celda * 1.18;

                      return Stack(
                        children: [
                          CustomPaint(
                            size: Size(lado, lado),
                            painter: _TableroParchisPainter(
                              recorrido: recorrido,
                              colores: coloresSector,
                            ),
                          ),
                          for (int p = 0; p < fichas.length; p++)
                            for (int i = 0; i < fichas[p].length; i++)
                              Builder(
                                builder: (_) {
                                  final (gx, gy) = _posFicha(
                                    sectores[p],
                                    fichas[p][i],
                                    i,
                                  );
                                  final clave =
                                      '${gx.toStringAsFixed(1)},${gy.toStringAsFixed(1)}';
                                  final grupo = ocupacion[clave]!;
                                  final orden = grupo.indexOf((p, i));
                                  final dx = grupo.length > 1
                                      ? (orden.isEven ? -0.24 : 0.24) * celda
                                      : 0.0;
                                  final dy = grupo.length > 2
                                      ? (orden < 2 ? -0.24 : 0.24) * celda
                                      : 0.0;

                                  final movIdx = !widget.esTv && p == idxTurno
                                      ? widget.opciones.indexWhere(
                                          (s) => s.startsWith('Ficha ${i + 1} →'),
                                        )
                                      : -1;
                                  final movible = movIdx >= 0;

                                  return AnimatedPositioned(
                                    key: ValueKey('ficha_${p}_$i'),
                                    duration: const Duration(milliseconds: 360),
                                    curve: Curves.easeOutCubic,
                                    left: gx * celda - tamFicha / 2 + dx,
                                    top: gy * celda - tamFicha / 2 + dy,
                                    child: GestureDetector(
                                      onTap: movible
                                          ? () => widget.enviar(movIdx)
                                          : null,
                                      child: AnimatedScale(
                                        duration: const Duration(
                                          milliseconds: 220,
                                        ),
                                        scale: movible ? 1.15 : 1.0,
                                        child: Container(
                                          width: tamFicha,
                                          height: tamFicha,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: coloresSector[sectores[p]],
                                            border: Border.all(
                                              color: movible
                                                  ? const Color(0xfffbbf24)
                                                  : Colors.white,
                                              width: movible ? 2.8 : 2.0,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: movible
                                                    ? const Color(
                                                        0xfffbbf24,
                                                      ).withValues(alpha: 0.65)
                                                    : Colors.black.withValues(
                                                        alpha: 0.35,
                                                      ),
                                                blurRadius: movible ? 8 : 4,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Center(
                                            child: Text(
                                              '${i + 1}',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: tamFicha * 0.48,
                                                fontWeight: FontWeight.w900,
                                                height: 1,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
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
      ],
    );
  }
}

class _TableroParchisPainter extends CustomPainter {
  final List<(int, int)> recorrido;
  final List<Color> colores;

  _TableroParchisPainter({required this.recorrido, required this.colores});

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 19;
    final fondo = Paint()..color = Colors.white;
    canvas.drawRect(Offset.zero & size, fondo);

    final bordeCelda = Paint()
      ..color = const Color(0xffcbd5e1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    // 1. Casas de las 4 esquinas (8×8 cada una)
    final casas = [
      (11.0, 11.0, colores[0]), // Azul
      (11.0, 0.0, colores[1]),  // Rojo
      (0.0, 0.0, colores[2]),   // Verde
      (0.0, 11.0, colores[3]),  // Amarillo
    ];
    for (final (cx, cy, color) in casas) {
      final rect = Rect.fromLTWH(cx * u, cy * u, 8 * u, 8 * u);
      canvas.drawRect(rect, Paint()..color = color);
      // 4 círculos interiores para las fichas
      final circulo = Paint()..color = Colors.black.withValues(alpha: 0.18);
      for (final dx in [2.5, 5.5]) {
        for (final dy in [2.5, 5.5]) {
          canvas.drawCircle(Offset((cx + dx) * u, (cy + dy) * u), u * 0.9, circulo);
        }
      }
    }

    // 2. Pasillos de llegada (7 casillas por color)
    for (int s = 0; s < 4; s++) {
      final fill = Paint()..color = colores[s].withValues(alpha: 0.85);
      for (int paso = 0; paso < 7; paso++) {
        final (rx, ry) = _CircuitoState._rotar(9, 17 - paso, s);
        final r = Rect.fromLTWH(rx * u, ry * u, u, u);
        canvas.drawRect(r, fill);
        canvas.drawRect(r, bordeCelda);
      }
    }

    // 3. Recorrido perimetral (68 casillas)
    for (int c = 0; c < 68; c++) {
      final (rx, ry) = recorrido[c];
      final r = Rect.fromLTWH(rx * u, ry * u, u, u);
      final mod = c % 17;
      final sector = c ~/ 17;

      Color fill = Colors.white;
      if (mod == 0) {
        fill = colores[sector].withValues(alpha: 0.85);
      } else if (mod == 7 || mod == 12) {
        fill = const Color(0xffe2e8f0);
      }
      canvas.drawRect(r, Paint()..color = fill);
      canvas.drawRect(r, bordeCelda);

      if (mod == 7 || mod == 12) {
        final tp = TextPainter(
          text: TextSpan(
            text: '★',
            style: TextStyle(
              color: const Color(0xff64748b),
              fontSize: u * 0.65,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, r.center - Offset(tp.width / 2, tp.height / 2));
      }
    }

    // 4. Meta central (4 triángulos)
    final c = Offset(9.5 * u, 9.5 * u);
    final tl = Offset(8 * u, 8 * u);
    final tr = Offset(11 * u, 8 * u);
    final br = Offset(11 * u, 11 * u);
    final bl = Offset(8 * u, 11 * u);

    void triangulo(Offset a, Offset b, Color color) {
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(path, bordeCelda);
    }

    triangulo(bl, br, colores[0]); // Abajo (Azul)
    triangulo(br, tr, colores[1]); // Derecha (Rojo)
    triangulo(tr, tl, colores[2]); // Arriba (Verde)
    triangulo(tl, bl, colores[3]); // Izquierda (Amarillo)
  }

  @override
  bool shouldRepaint(covariant _TableroParchisPainter old) => false;
}

class DadoAnimado extends StatefulWidget {
  final int valor;
  final int revision;
  final bool activo;
  final VoidCallback? onTap;

  const DadoAnimado({
    super.key,
    required this.valor,
    required this.revision,
    required this.activo,
    this.onTap,
  });

  @override
  State<DadoAnimado> createState() => _DadoAnimadoState();
}

class _DadoAnimadoState extends State<DadoAnimado>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  int _caraVisible = 1;

  @override
  void initState() {
    super.initState();
    _caraVisible = widget.valor;
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..addListener(() {
        if (_ctrl.isAnimating) {
          setState(() => _caraVisible = ((_ctrl.value * 18).floor() % 6) + 1);
        }
      });
  }

  @override
  void didUpdateWidget(DadoAnimado old) {
    super.didUpdateWidget(old);
    if (old.revision != widget.revision && widget.valor != old.valor) {
      _girar();
    } else if (!_ctrl.isAnimating) {
      _caraVisible = widget.valor;
    }
  }

  void _girar() {
    _ctrl.forward(from: 0).then((_) {
      if (mounted) setState(() => _caraVisible = widget.valor);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap == null
          ? null
          : () {
              _girar();
              widget.onTap!();
            },
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, child) {
          final angulo = _ctrl.value * math.pi * 2;
          final escala = 1.0 + math.sin(_ctrl.value * math.pi) * 0.22;
          return Transform.scale(
            scale: escala,
            child: Transform.rotate(angle: angulo, child: child),
          );
        },
        child: Container(
          width: 58,
          height: 58,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, Color(0xffe2e8f0)],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: widget.activo ? primario : const Color(0xff94a3b8),
              width: widget.activo ? 2.5 : 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: (widget.activo ? primario : Colors.black).withValues(
                  alpha: widget.activo ? 0.25 : 0.14,
                ),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: CustomPaint(painter: _PuntosDadoPainter(_caraVisible)),
        ),
      ),
    );
  }
}

class _PuntosDadoPainter extends CustomPainter {
  final int cara;
  _PuntosDadoPainter(this.cara);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = tinta;
    final r = size.width * 0.11;
    const pos = {
      1: [(0.5, 0.5)],
      2: [(0.22, 0.22), (0.78, 0.78)],
      3: [(0.22, 0.22), (0.5, 0.5), (0.78, 0.78)],
      4: [(0.22, 0.22), (0.78, 0.22), (0.22, 0.78), (0.78, 0.78)],
      5: [(0.22, 0.22), (0.78, 0.22), (0.5, 0.5), (0.22, 0.78), (0.78, 0.78)],
      6: [
        (0.22, 0.18), (0.78, 0.18),
        (0.22, 0.5), (0.78, 0.5),
        (0.22, 0.82), (0.78, 0.82),
      ],
    };
    for (final (x, y) in pos[cara] ?? pos[1]!) {
      canvas.drawCircle(Offset(size.width * x, size.height * y), r, p);
    }
  }

  @override
  bool shouldRepaint(_PuntosDadoPainter old) => old.cara != cara;
}