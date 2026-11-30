import 'dart:async';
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
    Color(0xff1d8cf8), // 0: Azul
    Color(0xffe53935), // 1: Rojo
    Color(0xff2ead4b), // 2: Verde
    Color(0xffe5a800), // 3: Amarillo (dorado para buen contraste con blanco)
  ];

  static final List<(int, int)> recorrido = _construirRecorrido();

  List<List<int>> _fichasVisuales = [];
  Timer? _timerPasos;
  Timer? _timerSinMov;
  int _revSinMov = -1;
  bool _mostrarTriste = false;

  int _dadoElegido = 0;
  final List<({double x, double y, int id})> _capturas = [];
  int _seqCaptura = 0;

  @override
  void initState() {
    super.initState();
    _fichasVisuales = _leerFichas(widget.estado);
    _revisarSinMovimiento();
  }

  @override
  void didUpdateWidget(Circuito old) {
    super.didUpdateWidget(old);
    _revisarSinMovimiento();

    final nuevas = _leerFichas(widget.estado);
    if (_fichasVisuales.length != nuevas.length) {
      _fichasVisuales = nuevas;
      return;
    }

    final sectores = _leerSectores(widget.estado, nuevas.length);
    bool hayPasos = false;

    for (int p = 0; p < nuevas.length; p++) {
      for (int i = 0; i < nuevas[p].length; i++) {
        final viejo = _fichasVisuales[p][i];
        final nuevo = nuevas[p][i];
        if (viejo == nuevo) continue;

        if (nuevo == -1 && viejo >= 0) {
          final (gx, gy) = _posFicha(sectores[p], viejo, i);
          final capId = _seqCaptura++;
          setState(() => _capturas.add((x: gx, y: gy, id: capId)));
          Future.delayed(const Duration(milliseconds: 750), () {
            if (!mounted) return;
            setState(() => _capturas.removeWhere((c) => c.id == capId));
          });
          _fichasVisuales[p][i] = -1;
        } else if (viejo < 0 && nuevo >= 0) {
          _fichasVisuales[p][i] = nuevo;
        } else if (nuevo > viejo) {
          hayPasos = true;
        } else {
          _fichasVisuales[p][i] = nuevo;
        }
      }
    }

    if (hayPasos) {
      _iniciarCaminata(nuevas);
    }
  }

  void _revisarSinMovimiento() {
    final idxSinMov = widget.opciones.indexOf('Sin movimiento · continuar');
    final rev = widget.estado['revision'] as int;
    if (!widget.esTv && idxSinMov >= 0 && _revSinMov != rev) {
      _revSinMov = rev;
      _timerSinMov?.cancel();
      setState(() => _mostrarTriste = true);
      _timerSinMov = Timer(const Duration(milliseconds: 1600), () {
        if (!mounted) return;
        setState(() => _mostrarTriste = false);
        widget.enviar(idxSinMov);
      });
    } else if (idxSinMov < 0 && _mostrarTriste) {
      _timerSinMov?.cancel();
      setState(() => _mostrarTriste = false);
    }
  }

  void _iniciarCaminata(List<List<int>> destino) {
    _timerPasos?.cancel();
    _timerPasos = Timer.periodic(const Duration(milliseconds: 130), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      bool falta = false;
      setState(() {
        for (int p = 0; p < destino.length; p++) {
          for (int i = 0; i < destino[p].length; i++) {
            final cur = _fichasVisuales[p][i];
            final target = destino[p][i];
            if (cur >= 0 && target > cur) {
              _fichasVisuales[p][i] = cur + 1;
              if (cur + 1 < target) falta = true;
            }
          }
        }
      });
      if (!falta) t.cancel();
    });
  }

  @override
  void dispose() {
    _timerPasos?.cancel();
    _timerSinMov?.cancel();
    super.dispose();
  }

  static List<List<int>> _leerFichas(Map<String, dynamic> e) {
    final raw = e['fichas'] as List;
    return [for (final h in raw) List<int>.from(h as List)];
  }

  static List<int> _leerSectores(Map<String, dynamic> e, int n) {
    final raw = e['sectores'] as List?;
    return raw != null
        ? List<int>.from(raw)
        : [for (int p = 0; p < n; p++) n == 2 ? p * 2 : p];
  }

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
    final (cx, cy) = switch (sector) {
      0 => (11.0, 11.0),
      1 => (11.0, 0.0),
      2 => (0.0, 0.0),
      _ => (0.0, 11.0),
    };
    final dx = fichaIdx % 2 == 0 ? 2.5 : 5.5;
    final dy = fichaIdx < 2 ? 2.5 : 5.5;
    return (cx + dx, cy + dy);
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
      final paso = avance - 64;
      final (rx, ry) = _rotar(9, 17 - paso, sector);
      return (rx + 0.5, ry + 0.5);
    }
    final c = (sector * 17 + avance) % 68;
    final (rx, ry) = recorrido[c];
    return (rx + 0.5, ry + 0.5);
  }

  int _indiceJugadorEnTurno() {
    final turno = widget.estado['turno'] as String?;
    final marcador = widget.estado['marcador'] as List;
    final idx = marcador.indexWhere((m) => m['nombre'] == turno);
    return idx < 0 ? 0 : idx;
  }

  @override
  Widget build(BuildContext context) {
    final fichas = _fichasVisuales;
    final sectores = _leerSectores(widget.estado, fichas.length);

    final dadosRaw = widget.estado['dados'] as List?;
    final d1 = (dadosRaw != null && dadosRaw.isNotEmpty) ? dadosRaw[0] as int : 1;
    final d2 = (dadosRaw != null && dadosRaw.length > 1) ? dadosRaw[1] as int : 1;
    final restantes = List<int>.from(widget.estado['dadosRestantes'] ?? []);
    final premio = (widget.estado['premio'] as int?) ?? 0;

    final idxTurno = _indiceJugadorEnTurno();
    final colorTurno = coloresSector[sectores[idxTurno]];
    final idxTirar = widget.opciones.indexOf('Tirar el dado');
    final rev = widget.estado['revision'] as int;

    final puedeTirar = !widget.esTv && idxTirar >= 0;

    bool disp1 = false;
    bool disp2 = false;
    if (restantes.length == 2) {
      disp1 = true;
      disp2 = true;
    } else if (restantes.length == 1) {
      if (restantes.first == d1) {
        disp1 = true;
      } else {
        disp2 = true;
      }
    }

    int elegido = _dadoElegido;
    if (elegido == 0 && !disp1 && disp2) elegido = 1;
    if (elegido == 1 && !disp2 && disp1) elegido = 0;
    final valorElegido = elegido == 0 ? d1 : d2;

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
        // 2 Dados del color del jugador en turno con puntos blancos
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DadoAnimado(
              valor: d1,
              revision: rev,
              colorFondo: colorTurno,
              activo: puedeTirar,
              seleccionado:
                  !widget.esTv && !puedeTirar && premio == 0 && disp1 && elegido == 0,
              atenuado: !puedeTirar && restantes.isNotEmpty && !disp1,
              onTap: puedeTirar
                  ? () => widget.enviar(idxTirar)
                  : (!widget.esTv && disp1
                        ? () => setState(() => _dadoElegido = 0)
                        : null),
            ),
            const SizedBox(width: 14),
            DadoAnimado(
              valor: d2,
              revision: rev,
              colorFondo: colorTurno,
              activo: puedeTirar,
              seleccionado:
                  !widget.esTv && !puedeTirar && premio == 0 && disp2 && elegido == 1,
              atenuado: !puedeTirar && restantes.isNotEmpty && !disp2,
              onTap: puedeTirar
                  ? () => widget.enviar(idxTirar)
                  : (!widget.esTv && disp2
                        ? () => setState(() => _dadoElegido = 1)
                        : null),
            ),
            if (premio > 0) ...[
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xfffbbf24),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '+$premio',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    color: tinta,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),

        // Tablero clásico con peones, captura y aviso animado "Sin movimientos"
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
                      final tamPeon = celda * 1.45;

                      return Stack(
                        clipBehavior: Clip.none,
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
                                  final avance = fichas[p][i];
                                  final (gx, gy) = _posFicha(
                                    sectores[p],
                                    avance,
                                    i,
                                  );
                                  final clave =
                                      '${gx.toStringAsFixed(1)},${gy.toStringAsFixed(1)}';
                                  final grupo = ocupacion[clave]!;
                                  final orden = grupo.indexOf((p, i));
                                  final dx = grupo.length > 1
                                      ? (orden.isEven ? -0.26 : 0.26) * celda
                                      : 0.0;
                                  final dy = grupo.length > 2
                                      ? (orden < 2 ? -0.26 : 0.26) * celda
                                      : 0.0;

                                  int movIdx = -1;
                                  if (!widget.esTv && p == idxTurno) {
                                    if (premio > 0) {
                                      movIdx = widget.opciones.indexWhere(
                                        (s) => s.startsWith(
                                          'Ficha ${i + 1} (+$premio) →',
                                        ),
                                      );
                                    } else {
                                      movIdx = widget.opciones.indexWhere(
                                        (s) => s.startsWith(
                                          'Ficha ${i + 1} ($valorElegido) →',
                                        ),
                                      );
                                      if (movIdx < 0 && avance < 0) {
                                        movIdx = widget.opciones.indexWhere(
                                          (s) => s.startsWith(
                                            'Ficha ${i + 1} (5) →',
                                          ),
                                        );
                                      }
                                    }
                                  }
                                  final movible = movIdx >= 0;

                                  return AnimatedPositioned(
                                    key: ValueKey('peon_${p}_$i'),
                                    duration: const Duration(milliseconds: 120),
                                    curve: Curves.easeOut,
                                    left: gx * celda - tamPeon / 2 + dx,
                                    top: gy * celda - tamPeon * 0.70 + dy,
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: movible
                                          ? () => widget.enviar(movIdx)
                                          : null,
                                      child: _PeonAnimado(
                                        tamano: tamPeon,
                                        color: coloresSector[sectores[p]],
                                        movible: movible,
                                      ),
                                    ),
                                  );
                                },
                              ),

                          for (final cap in _capturas)
                            Positioned(
                              key: ValueKey('cap_${cap.id}'),
                              left: cap.x * celda - celda * 1.2,
                              top: cap.y * celda - celda * 1.2,
                              child: _EfectoCaptura(tamano: celda * 2.4),
                            ),

                          // Animación triste automática cuando no hay movimientos
                          if (_mostrarTriste)
                            Positioned.fill(
                              child: Container(
                                color: Colors.black.withValues(alpha: 0.35),
                                alignment: Alignment.center,
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0.6, end: 1.0),
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.elasticOut,
                                  builder: (_, s, child) =>
                                      Transform.scale(scale: s, child: child),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.2,
                                          ),
                                          blurRadius: 16,
                                        ),
                                      ],
                                    ),
                                    child: const Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text('😔', style: TextStyle(fontSize: 40)),
                                        SizedBox(height: 4),
                                        Text(
                                          'Sin movimientos',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 16,
                                            color: tinta,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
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
      ],
    );
  }
}

class _EfectoCaptura extends StatelessWidget {
  final double tamano;
  const _EfectoCaptura({required this.tamano});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.2, end: 1.0),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Opacity(
        opacity: (1.0 - v).clamp(0.0, 1.0),
        child: Transform.scale(
          scale: 0.6 + v * 1.1,
          child: Container(
            width: tamano,
            height: tamano,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xfffbbf24), width: 3),
              color: Colors.redAccent.withValues(alpha: 0.25),
            ),
            child: Text('💥', style: TextStyle(fontSize: tamano * 0.48)),
          ),
        ),
      ),
    );
  }
}

class _PeonAnimado extends StatefulWidget {
  final double tamano;
  final Color color;
  final bool movible;
  const _PeonAnimado({
    required this.tamano,
    required this.color,
    required this.movible,
  });

  @override
  State<_PeonAnimado> createState() => _PeonAnimadoState();
}

class _PeonAnimadoState extends State<_PeonAnimado>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulso;

  @override
  void initState() {
    super.initState();
    _pulso = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    );
    if (widget.movible) _pulso.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_PeonAnimado old) {
    super.didUpdateWidget(old);
    if (widget.movible && !_pulso.isAnimating) {
      _pulso.repeat(reverse: true);
    } else if (!widget.movible && _pulso.isAnimating) {
      _pulso.stop();
      _pulso.value = 0;
    }
  }

  @override
  void dispose() {
    _pulso.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulso,
      builder: (_, __) {
        final salto = widget.movible ? -_pulso.value * 4.5 : 0.0;
        final escala = widget.movible ? 1.08 + _pulso.value * 0.12 : 1.0;
        return Transform.translate(
          offset: Offset(0, salto),
          child: Transform.scale(
            scale: escala,
            child: SizedBox(
              width: widget.tamano,
              height: widget.tamano,
              child: CustomPaint(
                painter: _PeonPainter(
                  color: widget.color,
                  resaltado: widget.movible,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PeonPainter extends CustomPainter {
  final Color color;
  final bool resaltado;
  _PeonPainter({required this.color, required this.resaltado});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.88),
        width: w * 0.68,
        height: h * 0.22,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.30),
    );

    if (resaltado) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.86),
          width: w * 0.82,
          height: h * 0.30,
        ),
        Paint()
          ..color = const Color(0xfffbbf24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
    }

    final cuerpo = Path()
      ..moveTo(w * 0.22, h * 0.86)
      ..quadraticBezierTo(w * 0.5, h * 0.94, w * 0.78, h * 0.86)
      ..lineTo(w * 0.62, h * 0.44)
      ..lineTo(w * 0.38, h * 0.44)
      ..close();

    final relleno = Paint()..color = color;
    final borde = Paint()
      ..color = resaltado ? const Color(0xfffbbf24) : Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = resaltado ? 2.0 : 1.5;

    canvas.drawPath(cuerpo, relleno);
    canvas.drawPath(cuerpo, borde);

    final centroCabeza = Offset(w * 0.5, h * 0.30);
    final radioCabeza = w * 0.22;
    canvas.drawCircle(centroCabeza, radioCabeza, relleno);
    canvas.drawCircle(centroCabeza, radioCabeza, borde);

    canvas.drawCircle(
      Offset(w * 0.43, h * 0.24),
      radioCabeza * 0.28,
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(_PeonPainter old) =>
      old.color != color || old.resaltado != resaltado;
}

class _TableroParchisPainter extends CustomPainter {
  final List<(int, int)> recorrido;
  final List<Color> colores;

  _TableroParchisPainter({required this.recorrido, required this.colores});

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 19;
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);

    final bordeCelda = Paint()
      ..color = const Color(0xffcbd5e1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    final casas = [
      (11.0, 11.0, colores[0]),
      (11.0, 0.0, colores[1]),
      (0.0, 0.0, colores[2]),
      (0.0, 11.0, colores[3]),
    ];
    for (final (cx, cy, color) in casas) {
      final rect = Rect.fromLTWH(cx * u, cy * u, 8 * u, 8 * u);
      canvas.drawRect(rect, Paint()..color = color);
      final circulo = Paint()..color = Colors.black.withValues(alpha: 0.18);
      for (final dx in [2.5, 5.5]) {
        for (final dy in [2.5, 5.5]) {
          canvas.drawCircle(
            Offset((cx + dx) * u, (cy + dy) * u),
            u * 0.9,
            circulo,
          );
        }
      }
    }

    for (int s = 0; s < 4; s++) {
      final fill = Paint()..color = colores[s].withValues(alpha: 0.85);
      for (int paso = 0; paso < 7; paso++) {
        final (rx, ry) = _CircuitoState._rotar(9, 17 - paso, s);
        final r = Rect.fromLTWH(rx * u, ry * u, u, u);
        canvas.drawRect(r, fill);
        canvas.drawRect(r, bordeCelda);
      }
    }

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

    triangulo(bl, br, colores[0]);
    triangulo(br, tr, colores[1]);
    triangulo(tr, tl, colores[2]);
    triangulo(tl, bl, colores[3]);
  }

  @override
  bool shouldRepaint(covariant _TableroParchisPainter old) => false;
}

class DadoAnimado extends StatefulWidget {
  final int valor;
  final int revision;
  final Color colorFondo;
  final bool activo;
  final bool seleccionado;
  final bool atenuado;
  final VoidCallback? onTap;

  const DadoAnimado({
    super.key,
    required this.valor,
    required this.revision,
    required this.colorFondo,
    required this.activo,
    this.seleccionado = false,
    this.atenuado = false,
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
    final colorBorde = widget.seleccionado
        ? const Color(0xfffbbf24)
        : Colors.white;

    return GestureDetector(
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.activo) _girar();
              widget.onTap!();
            },
      child: Opacity(
        opacity: widget.atenuado ? 0.35 : 1.0,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, child) {
            final angulo = _ctrl.value * math.pi * 2;
            final escala = 1.0 + math.sin(_ctrl.value * math.pi) * 0.22;
            return Transform.scale(
              scale: widget.seleccionado ? escala * 1.08 : escala,
              child: Transform.rotate(angle: angulo, child: child),
            );
          },
          child: Container(
            width: 58,
            height: 58,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: widget.colorFondo,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: colorBorde,
                width: widget.seleccionado || widget.activo ? 2.8 : 1.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: widget.colorFondo.withValues(alpha: 0.42),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: CustomPaint(painter: _PuntosDadoPainter(_caraVisible)),
          ),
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
    final p = Paint()..color = Colors.white;
    final r = size.width * 0.115;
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