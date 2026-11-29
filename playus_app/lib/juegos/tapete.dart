import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

typedef _Arrastre = ({String carta, int revision});

class Tapete extends StatefulWidget {
  final Map<String, dynamic> estado;
  final List<String> opciones;
  final ValueChanged<int> enviar;
  const Tapete({
    super.key,
    required this.estado,
    required this.opciones,
    required this.enviar,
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
    if (old.estado['revision'] != widget.estado['revision']) elegida = null;
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.estado, opts = widget.opciones, rev = e['revision'] as int;
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xff196749),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = (box.maxWidth - 24) / 7,
              h = w * 1.42,
              paso = w * .49,
              dorso = w * .19;
          Widget naipe(
            String valor, {
            bool reverso = false,
            bool hueco = false,
            double? ancho,
          }) {
            final size = ancho ?? w,
                palo = valor.isEmpty ? '' : valor.substring(valor.length - 1);
            final color = ['♦', '♥'].contains(palo)
                ? const Color(0xffb7333b)
                : const Color(0xff14263b);
            return Container(
              width: size,
              height: size * 1.42,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                gradient: reverso
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xff509ac9), Color(0xff224879)],
                      )
                    : null,
                color: reverso
                    ? null
                    : hueco
                    ? const Color(0xff10553c)
                    : Colors.white,
                border: Border.all(
                  color: valor.isNotEmpty && valor == elegida
                      ? Colors.amber
                      : hueco
                      ? Colors.white30
                      : const Color(0xffd9e1de),
                  width: valor.isNotEmpty && valor == elegida ? 2 : 1,
                ),
              ),
              child: reverso
                  ? Center(
                      child: Icon(
                        Icons.diamond_outlined,
                        color: Colors.white70,
                        size: size * .55,
                      ),
                    )
                  : hueco
                  ? Center(
                      child: Text(
                        valor,
                        style: TextStyle(
                          fontSize: size * .58,
                          color: Colors.white38,
                        ),
                      ),
                    )
                  : Stack(
                      children: [
                        Positioned(
                          top: 1,
                          left: 3,
                          child: Text(
                            valor,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: color,
                              fontSize: size * .32,
                              height: 1,
                            ),
                          ),
                        ),
                        Align(
                          alignment: const Alignment(0, .45),
                          child: Text(
                            palo,
                            style: TextStyle(
                              color: color,
                              fontSize: size * .7,
                              height: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
            );
          }

          Widget pila(List<String> cartas) {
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
            final carta = naipe(v);
            if (!opts.any((s) => s.startsWith('$v →'))) return carta;
            return Draggable<_Arrastre>(
              key: ValueKey(v),
              data: (carta: v, revision: rev),
              feedback: Material(
                type: MaterialType.transparency,
                child: pila(cartas),
              ),
              childWhenDragging: Opacity(opacity: .3, child: carta),
              child: GestureDetector(
                onTap: () => setState(() => elegida = elegida == v ? null : v),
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
              builder: (context, candidatos, _) => Stack(
                children: [
                  child,
                  if (candidatos.isNotEmpty || index(elegida) >= 0)
                    Positioned.fill(
                      child: GestureDetector(
                        onTap: () => soltar(elegida),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: .18),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: Colors.amber, width: 2),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          }

          final waste = List<String>.from(e['descarte']);
          final robo = opts.indexWhere(
            (v) => v == 'Voltear hasta tres cartas' || v == 'Reciclar descarte',
          );
          return Column(
            children: [
              SizedBox(
                height: h,
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      child: Semantics(
                        button: true,
                        label: 'Robar o reciclar cartas',
                        child: GestureDetector(
                          onTap: robo < 0 ? null : () => widget.enviar(robo),
                          child: naipe(
                            e['reserva'] == 0 ? '↻' : '',
                            hueco: e['reserva'] == 0,
                            reverso: e['reserva'] > 0,
                          ),
                        ),
                      ),
                    ),
                    for (final (i, v) in waste.indexed)
                      Positioned(
                        left: w + 4 + i * w * .35,
                        child: i == waste.length - 1 ? movil([v]) : naipe(v),
                      ),
                    for (int i = 0; i < 4; i++)
                      Positioned(
                        left: (3 + i) * (w + 4),
                        child: destino(
                          'base',
                          e['bases'][i] == ''
                              ? naipe(palos[i], hueco: true)
                              : naipe(e['bases'][i]),
                          palo: palos[i],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: Colors.white24),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: h * 2.8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (i, p) in (e['pilas'] as List).indexed) ...[
                      if (i > 0) const SizedBox(width: 4),
                      Builder(
                        builder: (_) {
                          final n = p['ocultas'] as int,
                              abiertas = List<String>.from(p['visibles']);
                          return destino(
                            'columna ${i + 1}',
                            SizedBox(
                              width: w,
                              height:
                                  h +
                                  n * dorso +
                                  math.max(0, abiertas.length - 1) * paso,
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
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
