import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

typedef _Arrastre = ({String carta, int revision});

class Tapete extends StatefulWidget {
  final Map<String, dynamic> estado;
  final List<String> opciones;
  final ValueChanged<int> enviar;
  final bool esTv;

  const Tapete({
    super.key,
    required this.estado,
    required this.opciones,
    required this.enviar,
    this.esTv = false,
  });

  @override
  State<Tapete> createState() => _TapeteState();
}

class _TapeteState extends State<Tapete> {
  String? elegida;
  static const palos = ['♣', '♦', '♥', '♠'];

  @override
  void didUpdateWidget(Tapete old) {
    super.didUpdateWidget(old);
    if (old.estado['revision'] != widget.estado['revision']) {
      elegida = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.estado;
    final opts = widget.opciones;
    final rev = e['revision'] as int;
    final reserva = e['reserva'] as int;
    final waste = List<String>.from(e['descarte'] as List);
    final bases = List<String>.from(e['bases'] as List);
    final pilas = e['pilas'] as List;

    final robo = opts.indexWhere(
      (v) =>
          v == 'Voltear una carta' ||
          v == 'Robar carta' ||
          v == 'Voltear hasta tres cartas' ||
          v == 'Reciclar descarte',
    );

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.esTv ? 740 : 560),
        child: Container(
          decoration: BoxDecoration(
            gradient: const RadialGradient(
              center: Alignment(0, -0.2),
              radius: 1.1,
              colors: [Color(0xff1e7a56), Color(0xff13543b)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: EdgeInsets.symmetric(
            horizontal: widget.esTv ? 18 : 8,
            vertical: widget.esTv ? 18 : 14,
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              final gap = widget.esTv ? 10.0 : 5.0;
              final wCalculado = (box.maxWidth - gap * 6) / 7;
              final w = math.min(wCalculado, widget.esTv ? 86.0 : 68.0);
              final h = w * 1.40;
              final paso = w * (widget.esTv ? 0.34 : 0.44);
              final dorso = w * (widget.esTv ? 0.14 : 0.18);

              Widget naipe(
                String valor, {
                bool reverso = false,
                bool hueco = false,
                bool resaltada = false,
              }) {
                final palo = valor.isEmpty
                    ? ''
                    : valor.substring(valor.length - 1);
                final numero = valor.length > 1
                    ? valor.substring(0, valor.length - 1)
                    : valor;
                final esRoja = palo == '♦' || palo == '♥';
                final colorTexto = esRoja
                    ? const Color(0xffc92a2a)
                    : const Color(0xff0f172a);
                final seleccionada = valor.isNotEmpty && valor == elegida;

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: w,
                  height: h,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: reverso
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xff2b5876), Color(0xff1b365d)],
                          )
                        : null,
                    color: reverso
                        ? null
                        : hueco
                        ? Colors.black.withValues(alpha: 0.16)
                        : Colors.white,
                    border: Border.all(
                      color: seleccionada || resaltada
                          ? const Color(0xfffbbf24)
                          : hueco
                          ? Colors.white.withValues(alpha: 0.24)
                          : reverso
                          ? Colors.white.withValues(alpha: 0.35)
                          : const Color(0xffcbd5e1),
                      width: seleccionada || resaltada ? 2.6 : 1.1,
                    ),
                    boxShadow: hueco
                        ? null
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: seleccionada ? 0.28 : 0.16,
                              ),
                              blurRadius: seleccionada ? 8 : 4,
                              offset: Offset(0, seleccionada ? 4 : 2),
                            ),
                          ],
                  ),
                  child: reverso
                      ? Center(
                          child: Container(
                            width: w * 0.72,
                            height: h * 0.78,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                              ),
                            ),
                            child: Icon(
                              Icons.style_rounded,
                              color: Colors.white.withValues(alpha: 0.55),
                              size: w * 0.42,
                            ),
                          ),
                        )
                      : hueco
                      ? Center(
                          child: Text(
                            valor,
                            style: TextStyle(
                              fontSize: w * 0.48,
                              color: Colors.white.withValues(alpha: 0.32),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.all(3),
                          child: Stack(
                            children: [
                              Align(
                                alignment: Alignment.topLeft,
                                child: Text(
                                  '$numero$palo',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: colorTexto,
                                    fontSize: w * 0.28,
                                    height: 1.0,
                                  ),
                                ),
                              ),
                              Align(
                                alignment: const Alignment(0, 0.32),
                                child: Text(
                                  palo,
                                  style: TextStyle(
                                    color: colorTexto,
                                    fontSize: w * 0.58,
                                    height: 1.0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                );
              }

              Widget pilaArrastre(List<String> cartas) {
                return SizedBox(
                  width: w,
                  height: h + paso * (cartas.length - 1),
                  child: Stack(
                    children: [
                      for (final (i, v) in cartas.indexed)
                        Positioned(top: i * paso, child: naipe(v)),
                    ],
                  ),
                );
              }

              Widget movil(List<String> cartas) {
                final v = cartas.first;
                final puedeMover = opts.any((s) => s.startsWith('$v →'));
                final aBase = opts.indexOf('$v → base');
                final carta = naipe(v);

                if (widget.esTv || !puedeMover) return carta;

                return Draggable<_Arrastre>(
                  key: ValueKey(v),
                  data: (carta: v, revision: rev),
                  feedback: Material(
                    type: MaterialType.transparency,
                    child: Transform.scale(
                      scale: 1.05,
                      child: pilaArrastre(cartas),
                    ),
                  ),
                  childWhenDragging: Opacity(opacity: 0.25, child: carta),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      // Si ya estaba seleccionada y puede subir a la base, la sube al toque
                      if (elegida == v && aBase >= 0) {
                        widget.enviar(aBase);
                      } else {
                        setState(() => elegida = elegida == v ? null : v);
                      }
                    },
                    child: carta,
                  ),
                );
              }

              Widget destino(String nombre, Widget child, {String? palo}) {
                int index(String? v) =>
                    v == null || (palo != null && !v.endsWith(palo))
                    ? -1
                    : opts.indexOf('$v → $nombre');

                void soltar(String? v) {
                  final i = index(v);
                  if (i >= 0) widget.enviar(i);
                }

                return DragTarget<_Arrastre>(
                  key: ValueKey(palo ?? nombre),
                  onWillAcceptWithDetails: (d) =>
                      d.data.revision == rev && index(d.data.carta) >= 0,
                  onAcceptWithDetails: (d) {
                    if (d.data.revision == rev) soltar(d.data.carta);
                  },
                  builder: (context, candidatos, _) {
                    final disponible =
                        candidatos.isNotEmpty || index(elegida) >= 0;
                    return Stack(
                      children: [
                        child,
                        if (disponible)
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => soltar(elegida),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xfffbbf24,
                                  ).withValues(alpha: 0.24),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xfffbbf24),
                                    width: 2.4,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                );
              }

              final ultimaDescarte = waste.isNotEmpty ? waste.last : null;

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: widget.esTv || robo < 0
                            ? null
                            : () => widget.enviar(robo),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            naipe(
                              reserva == 0 ? '↻' : '',
                              hueco: reserva == 0,
                              reverso: reserva > 0,
                              resaltada:
                                  !widget.esTv && robo >= 0 && reserva == 0,
                            ),
                            if (reserva > 0)
                              Positioned(
                                right: -4,
                                bottom: -4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xff0f172a),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Text(
                                    '$reserva',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(width: gap),

                      if (ultimaDescarte != null)
                        movil([ultimaDescarte])
                      else
                        naipe('', hueco: true),

                      SizedBox(width: w + gap * 2),

                      for (int i = 0; i < 4; i++) ...[
                        if (i > 0) SizedBox(width: gap),
                        destino(
                          'base',
                          bases[i].isEmpty
                              ? naipe(palos[i], hueco: true)
                              : naipe(bases[i]),
                          palo: palos[i],
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: widget.esTv ? 16 : 12),
                  Divider(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                  SizedBox(height: widget.esTv ? 16 : 12),

                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: h * (widget.esTv ? 2.1 : 2.5),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (i, p) in pilas.indexed)
                          Builder(
                            builder: (_) {
                              final n = p['ocultas'] as int;
                              final abiertas = List<String>.from(
                                p['visibles'] as List,
                              );
                              final altoColumna =
                                  h +
                                  n * dorso +
                                  math.max(0, abiertas.length - 1) * paso;

                              return destino(
                                'columna ${i + 1}',
                                SizedBox(
                                  width: w,
                                  height: altoColumna,
                                  child: Stack(
                                    children: [
                                      naipe('', hueco: true),
                                      for (int k = 0; k < n; k++)
                                        Positioned(
                                          top: k * dorso,
                                          child: naipe('', reverso: true),
                                        ),
                                      for (int k = 0; k < abiertas.length; k++)
                                        Positioned(
                                          top: n * dorso + k * paso,
                                          child: movil(abiertas.sublist(k)),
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
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}