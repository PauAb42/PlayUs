import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'catalogo.dart';
import 'estilo.dart';

const _violeta = Color(0xff4b279c);
String rangoJuego(Map juego) => juego['min'] == juego['max']
    ? '${juego['min']} jugadores'
    : '${juego['min']}–${juego['max']} jugadores';

class SalaEspera extends StatelessWidget {
  final Map<String, dynamic> lobby;
  const SalaEspera({super.key, required this.lobby});
  @override
  Widget build(BuildContext context) {
    final codigo = lobby['codigo'] as String;
    final url = kIsWeb
        ? Uri.base
              .replace(queryParameters: {'sala': codigo}, fragment: '')
              .toString()
        : codigo;
    final jugadores = lobby['jugadores'] as List;
    final juegos = (lobby['juegos'] as List)
        .where((g) => g['id'] != 'prueba')
        .cast<Map>()
        .toList();
    final elegido = juegos
        .where((g) => g['id'] == lobby['juegoId'])
        .firstOrNull;
    final n = jugadores.where((j) => j['conectado'] != false).length;
    final espera = n == 0
        ? 'El primer jugador que entre será el anfitrión.'
        : elegido == null
        ? 'El anfitrión elige el juego desde su teléfono.'
        : n == 1 && lobby['permitirAnfitrionSolo'] == true && elegido['min'] > 1
        ? 'Listo para jugar con un rival automático.'
        : n < elegido['min']
        ? 'Falta${elegido['min'] - n == 1 ? '' : 'n'} ${elegido['min'] - n} para jugar ${elegido['nombre']}.'
        : n > elegido['max']
        ? 'Elijan un juego que admita $n jugadores.'
        : 'Todo listo para jugar ${elegido['nombre']}.';
    return Stack(
      children: [
        const Positioned.fill(child: _FondoMesa()),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final ancho = box.maxWidth,
                  grande = ancho >= 840,
                  margen = ancho < 600 ? 18.0 : 34.0;
              final acceso = Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: _violeta,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.phone_android,
                          color: Colors.white,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Únete a la mesa',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: QrImageView(
                        data: url,
                        size: grande ? 180 : 148,
                        backgroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Código de sala',
                      style: TextStyle(color: Colors.white, fontSize: 15),
                    ),
                    FittedBox(
                      child: Text(
                        codigo,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 46,
                          letterSpacing: 6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Escanea el QR o escribe el código en tu teléfono.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 15),
                    ),
                  ],
                ),
              );
              final ficha = elegido == null
                  ? null
                  : Juego.values
                        .where((j) => j.name == elegido['id'])
                        .firstOrNull;
              final grupo = Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: borde),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jugadores · $n / 6',
                      style: const TextStyle(
                        color: tinta,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (n == 0)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: Text(
                          'Aquí aparecerán quienes se unan a la mesa.',
                          style: TextStyle(color: tintaSuave, fontSize: 17),
                        ),
                      ),
                    LayoutBuilder(
                      builder: (context, medidas) {
                        final anchoJugador = grande && jugadores.length > 2
                            ? (medidas.maxWidth - 12) / 2
                            : medidas.maxWidth;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            for (final (i, jugador) in jugadores.indexed)
                              SizedBox(
                                width: anchoJugador,
                                child: Row(
                                  children: [
                                    AvatarJugador(
                                      indice: jugador['avatar'] as int? ?? i,
                                      tamano: grande ? 54 : 46,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            jugador['nombre'] as String,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 21,
                                              fontWeight: FontWeight.w700,
                                              color: tinta,
                                            ),
                                          ),
                                          if (jugador['id'] ==
                                              lobby['anfitrionId'])
                                            const Text(
                                              'Anfitrión',
                                              style: TextStyle(
                                                color: primario,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const Divider(height: 32),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: ficha?.color ?? lila,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            ficha?.icono ?? Icons.grid_view_rounded,
                            color: tinta,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Flexible(
                          child: Text(
                            'Juego de la mesa',
                            style: TextStyle(color: tintaSuave, fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      elegido?['nombre'] ?? 'Juego por elegir',
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: primario,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        espera,
                        style: const TextStyle(color: tintaSuave, fontSize: 16),
                      ),
                    ),
                  ],
                ),
              );
              final contenido = Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: margen,
                  vertical: grande ? 12 : 18,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        Marca(colorTexto: _violeta),
                        Text(
                          'Sala de espera',
                          style: TextStyle(
                            color: tinta,
                            fontWeight: FontWeight.w700,
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (grande)
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 980),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: (ancho * .23).clamp(235, 318).toDouble(),
                                child: acceso,
                              ),
                              const SizedBox(width: 20),
                              Expanded(child: grupo),
                            ],
                          ),
                        ),
                      )
                    else ...[
                      acceso,
                      const SizedBox(height: 22),
                      grupo,
                    ],
                    const SizedBox(height: 18),
                    Card(
                      elevation: 0,
                      color: Colors.white,
                      child: ExpansionTile(
                        title: Text('Juegos disponibles (${juegos.length})'),
                        leading: const Icon(
                          Icons.grid_view_rounded,
                          color: primario,
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          18,
                          12,
                          18,
                          22,
                        ),
                        children: [
                          LayoutBuilder(
                            builder: (context, box) {
                              final cols = box.maxWidth >= 1120
                                  ? 5
                                  : box.maxWidth >= 690
                                  ? 4
                                  : box.maxWidth >= 620
                                  ? 3
                                  : box.maxWidth >= 530
                                  ? 2
                                  : 1;
                              return Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                children: [
                                  for (final g in juegos)
                                    SizedBox(
                                      width:
                                          (box.maxWidth - (cols - 1) * 10) /
                                          cols,
                                      child: _JuegoSala(
                                        g: g,
                                        seleccionado: elegido == g,
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
              if (!grande) return SingleChildScrollView(child: contenido);
              return Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: math.min(ancho, 1470.0),
                    child: contenido,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _JuegoSala extends StatelessWidget {
  final Map g;
  final bool seleccionado;
  const _JuegoSala({required this.g, required this.seleccionado});
  @override
  Widget build(BuildContext context) {
    final juego = Juego.values.where((j) => j.name == g['id']).firstOrNull;
    final acento = juego?.color ?? lila;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: seleccionado ? const Color(0xffede6ff) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: seleccionado ? _violeta : const Color(0xffdcd8e4),
          width: seleccionado ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 46,
            decoration: BoxDecoration(
              color: acento,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              juego?.icono ?? Icons.casino_outlined,
              color: tinta,
              size: 23,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  g['nombre'],
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: tinta,
                    fontSize: 15,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  rangoJuego(g),
                  style: const TextStyle(color: tintaSuave, fontSize: 13),
                ),
              ],
            ),
          ),
          if (seleccionado)
            const Icon(Icons.check_circle, color: _violeta, size: 18),
        ],
      ),
    );
  }
}

class _FondoMesa extends StatefulWidget {
  const _FondoMesa();
  @override
  State<_FondoMesa> createState() => _FondoMesaState();
}

class _FondoMesaState extends State<_FondoMesa>
    with SingleTickerProviderStateMixin {
  late final pulso = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      pulso.stop();
    } else if (!pulso.isAnimating) {
      pulso.repeat();
    }
  }

  @override
  void dispose() {
    pulso.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(child: CustomPaint(painter: _Trama(pulso)));
}

class _Trama extends CustomPainter {
  final Animation<double> fase;
  _Trama(this.fase) : super(repaint: fase);
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint(), t = fase.value * 2 * math.pi;
    canvas.drawColor(const Color(0xfffaf8f4), BlendMode.src);
    void arcos(Offset centro, double radio, Color color) {
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..color = color;
      for (int i = 0; i < 4; i++) {
        canvas.drawCircle(centro, radio + i * 21, p);
      }
    }

    arcos(
      Offset(s.width + 18, s.height * .17 + math.sin(t) * 9),
      s.shortestSide * .17,
      const Color(0xffdecef6),
    );
    arcos(
      Offset(-20, s.height * .92 + math.cos(t) * 12),
      s.shortestSide * .18,
      const Color(0xfff7bf9e),
    );
    p
      ..style = PaintingStyle.fill
      ..color = const Color(0xffb7dbcf);
    for (int x = 0; x < 13; x++) {
      for (int y = 0; y < 6; y++) {
        canvas.drawCircle(
          Offset(
            s.width * .63 + x * 12 + math.sin(t) * 5,
            s.height - 64 + y * 12,
          ),
          2.5,
          p,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Trama old) => old.fase != fase;
}
