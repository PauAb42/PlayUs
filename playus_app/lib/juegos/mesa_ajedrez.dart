import 'package:material_ui/material_ui.dart';

import '../pantallas/estilo.dart';

class MesaAjedrez extends StatefulWidget {
  final Map<String, dynamic> estado;
  final List<String> opciones;
  final List<String> mano;
  final ValueChanged<int> enviar;
  final bool esTv;

  const MesaAjedrez({
    super.key,
    required this.estado,
    required this.opciones,
    required this.mano,
    required this.enviar,
    this.esTv = false,
  });

  @override
  State<MesaAjedrez> createState() => _MesaAjedrezState();
}

class _MesaAjedrezState extends State<MesaAjedrez> {
  String? _origen;

  @override
  void didUpdateWidget(MesaAjedrez old) {
    super.didUpdateWidget(old);
    if (old.estado['revision'] != widget.estado['revision']) {
      _origen = null;
    }
  }

  String _coord(int index) {
    final x = index % 8;
    final y = index ~/ 8;
    return '${String.fromCharCode(65 + x)}${8 - y}';
  }

  Future<void> _tocarCasilla(int index) async {
    if (widget.esTv || widget.opciones.isEmpty) return;
    final c = _coord(index);

    // 1. Si ya había un origen seleccionado, verificar si esta casilla es destino válido
    if (_origen != null) {
      final destinos = <int>[];
      for (int k = 0; k < widget.opciones.length; k++) {
        final s = widget.opciones[k];
        if (s.contains(' $_origen → $c') &&
            s.split(' = ').first.endsWith('→ $c')) {
          destinos.add(k);
        }
      }

      if (destinos.length == 1) {
        setState(() => _origen = null);
        widget.enviar(destinos.first);
        return;
      } else if (destinos.length > 1) {
        final elegido = await _dialogoCoronar(destinos);
        if (mounted && elegido != null) {
          setState(() => _origen = null);
          widget.enviar(elegido);
        }
        return;
      }
    }

    // 2. Si tocó una pieza propia que puede moverse, seleccionarla
    final puedeMover = widget.opciones.any((s) => s.contains(' $c →'));
    setState(() {
      _origen = (_origen == c || !puedeMover) ? null : c;
    });
  }

  Future<int?> _dialogoCoronar(List<int> destinos) {
    const nombres = {
      'D': ('♛', 'Dama'),
      'T': ('♜', 'Torre'),
      'A': ('♝', 'Alfil'),
      'C': ('♞', 'Caballo'),
    };
    return showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Coronar peón',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w900, color: tinta),
        ),
        content: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final k in destinos)
              Builder(
                builder: (_) {
                  final codigo = widget.opciones[k].split(' = ').last;
                  final info = nombres[codigo] ?? ('♛', codigo);
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.pop(d, k),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: panel,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borde),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(info.$1, style: const TextStyle(fontSize: 34)),
                          const SizedBox(height: 4),
                          Text(
                            info.$2,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: tinta,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.estado;
    final mesa = List<String>.from(e['mesa'] as List);
    final marcador = List.from(e['marcador'] as List);
    final turno = e['turno'] as String?;
    final enJaque = e['enJaque'] == true;
    final ultima = List<int>.from(e['ultimaJugada'] ?? []);

    // En celular, si juegas con Negras, gira el tablero para tener tus piezas abajo
    final soyNegras =
        !widget.esTv && widget.mano.any((s) => s.contains('Negras'));

    // Índice del jugador en turno (0 = Blancas, 1 = Negras)
    final turnoIdx = marcador.indexWhere((m) => m['nombre'] == turno);
    final arribaIdx = soyNegras ? 0 : 1;
    final abajoIdx = soyNegras ? 1 : 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Barra del jugador de arriba + aviso de Jaque
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (arribaIdx < marcador.length)
              _BannerJugadorAjedrez(
                nombre: marcador[arribaIdx]['nombre'] as String,
                avatar: marcador[arribaIdx]['avatar'] as int? ?? arribaIdx,
                capturas: marcador[arribaIdx]['puntos'] as int? ?? 0,
                esBlancas: arribaIdx == 0,
                enTurno: turnoIdx == arribaIdx,
              ),
            if (enJaque)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffdc2626),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  '¡JAQUE!',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    letterSpacing: 1,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),

        // Tablero 8×8 con marco de madera
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: widget.esTv ? 540 : 460),
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xff5c4033), Color(0xff3b271e)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: GridView.builder(
                    primary: false,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 8,
                        ),
                    itemCount: 64,
                    itemBuilder: (_, visualIdx) {
                      final idx = soyNegras ? 63 - visualIdx : visualIdx;
                      final x = idx % 8;
                      final y = idx ~/ 8;
                      final vx = visualIdx % 8;
                      final vy = visualIdx ~/ 8;

                      final v = mesa[idx];
                      final vacia = v == '·' || v.isEmpty;
                      final coord = _coord(idx);

                      final esBlanca = !vacia && v.endsWith('1');
                      final esReyEnJaque =
                          enJaque &&
                          !vacia &&
                          v[0] == '♚' &&
                          ((turnoIdx == 0 && esBlanca) ||
                              (turnoIdx == 1 && !esBlanca));

                      final esOrigen = _origen == coord;
                      final esDestino =
                          _origen != null &&
                          widget.opciones.any(
                            (s) =>
                                s.contains(' $_origen → $coord') &&
                                s.split(' = ').first.endsWith('→ $coord'),
                          );
                      final esUltima = ultima.contains(idx);

                      final clara = (x + y).isEven;
                      Color fondo = clara
                          ? const Color(0xfff0d9b5)
                          : const Color(0xff769656);
                      if (esOrigen) {
                        fondo = const Color(0xfff6f669);
                      } else if (esUltima) {
                        fondo = clara
                            ? const Color(0xfff5f682)
                            : const Color(0xffbaca44);
                      }

                      final colorCoord = clara
                          ? const Color(0xff769656)
                          : const Color(0xfff0d9b5);

                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _tocarCasilla(idx),
                        child: Container(
                          decoration: BoxDecoration(
                            color: fondo,
                            gradient: esReyEnJaque
                                ? const RadialGradient(
                                    colors: [
                                      Color(0xffef4444),
                                      Color(0x00ef4444),
                                    ],
                                  )
                                : null,
                          ),
                          child: Stack(
                            children: [
                              // Número de fila en el borde izquierdo
                              if (vx == 0)
                                Positioned(
                                  top: 2,
                                  left: 3,
                                  child: Text(
                                    '${8 - y}',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: colorCoord,
                                    ),
                                  ),
                                ),
                              // Letra de columna en el borde inferior
                              if (vy == 7)
                                Positioned(
                                  bottom: 1,
                                  right: 3,
                                  child: Text(
                                    String.fromCharCode(97 + x),
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: colorCoord,
                                    ),
                                  ),
                                ),

                              // Indicador de movimiento válido (punto o aro de captura)
                              if (esDestino && vacia)
                                Center(
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.24,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              if (esDestino && !vacia)
                                Positioned.fill(
                                  child: Container(
                                    margin: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.black.withValues(
                                          alpha: 0.30,
                                        ),
                                        width: 4,
                                      ),
                                    ),
                                  ),
                                ),

                              // Pieza de ajedrez con alto contraste
                              if (!vacia)
                                Center(
                                  child: FittedBox(
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: _PiezaAjedrez(
                                        simbolo: v[0],
                                        esBlanca: esBlanca,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Barra del jugador de abajo
        if (abajoIdx < marcador.length)
          Align(
            alignment: Alignment.centerLeft,
            child: _BannerJugadorAjedrez(
              nombre: marcador[abajoIdx]['nombre'] as String,
              avatar: marcador[abajoIdx]['avatar'] as int? ?? abajoIdx,
              capturas: marcador[abajoIdx]['puntos'] as int? ?? 0,
              esBlancas: abajoIdx == 0,
              enTurno: turnoIdx == abajoIdx,
            ),
          ),
      ],
    );
  }
}

class _PiezaAjedrez extends StatelessWidget {
  final String simbolo;
  final bool esBlanca;
  const _PiezaAjedrez({required this.simbolo, required this.esBlanca});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Contorno para que las piezas blancas y negras destaquen en cualquier casilla
        Text(
          simbolo,
          style: TextStyle(
            fontSize: 38,
            height: 1,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = esBlanca ? 2.6 : 1.4
              ..color = esBlanca ? const Color(0xff1e293b) : Colors.white70,
          ),
        ),
        Text(
          simbolo,
          style: TextStyle(
            fontSize: 38,
            height: 1,
            color: esBlanca ? Colors.white : const Color(0xff111827),
            shadows: const [
              Shadow(
                color: Colors.black26,
                offset: Offset(0, 2),
                blurRadius: 3,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BannerJugadorAjedrez extends StatelessWidget {
  final String nombre;
  final int avatar;
  final int capturas;
  final bool esBlancas;
  final bool enTurno;

  const _BannerJugadorAjedrez({
    required this.nombre,
    required this.avatar,
    required this.capturas,
    required this.esBlancas,
    required this.enTurno,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: enTurno ? panel : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: enTurno ? primario : borde,
          width: enTurno ? 2 : 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AvatarJugador(indice: avatar, tamano: 30),
          const SizedBox(width: 8),
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: esBlancas ? Colors.white : tinta,
              shape: BoxShape.circle,
              border: Border.all(color: tinta, width: 1.5),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            nombre,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: tinta,
              fontSize: 14.5,
            ),
          ),
          if (capturas > 0) ...[
            const SizedBox(width: 8),
            Text(
              '×$capturas',
              style: const TextStyle(
                color: tintaSuave,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }
}