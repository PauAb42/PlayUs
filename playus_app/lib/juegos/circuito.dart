import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../pantallas/estilo.dart';

/// El circuito público sitúa cada ficha con su avance enviado por el servidor.
class Circuito extends StatelessWidget {
  final List<List<int>> fichas;
  const Circuito(this.fichas, {super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: AspectRatio(
        aspectRatio: 1,
        child: CustomPaint(painter: _Pista(fichas)),
      ),
    ),
  );
}

class _Pista extends CustomPainter {
  final List<List<int>> fichas;
  _Pista(this.fichas);
  @override
  void paint(Canvas canvas, Size size) {
    final unidad = size.width / 24, centro = size.center(Offset.zero);
    final colores = [
      const Color(0xffb54244),
      const Color(0xff2766a1),
      const Color(0xff996805),
      const Color(0xff387d51),
    ];
    Offset polar(int casilla, double radio) {
      final a = 2 * math.pi * casilla / 68 - math.pi / 2;
      return centro + Offset(math.cos(a), math.sin(a)) * radio * unidad;
    }

    final pincel = Paint();
    void disco(Offset o, double r, Color c) {
      pincel.color = c;
      canvas.drawCircle(o, r * unidad, pincel);
    }

    for (int n = 0; n < 68; n++) {
      disco(polar(n, 10.5), .44, n % 17 == 0 ? colores[n ~/ 17] : Colors.white);
    }
    for (int p = 0; p < fichas.length; p++) {
      final salida = (fichas.length == 2 ? p * 2 : p) * 17;
      final entrada = (salida + 63) % 68;
      for (int n = 0; n < 7; n++) {
        disco(polar(entrada, 8.9 - n), .39, colores[p].withValues(alpha: .25));
      }
      for (final (i, n) in fichas[p].indexed) {
        final centroFicha = n < 0
            ? polar((fichas.length == 2 ? p * 2 : p) * 17 + 6 + i * 2, 6.8)
            : n < 64
            ? polar(((fichas.length == 2 ? p * 2 : p) * 17 + n) % 68, 10.5)
            : polar(entrada, 8.9 - (n - 64));
        final lugar =
            centroFicha +
            Offset(
              ((i % 2) * .55 - .275) * unidad,
              ((i ~/ 2) * .55 - .275) * unidad,
            );
        disco(lugar, .76, Colors.white);
        disco(lugar, .61, colores[p]);
        final t = TextPainter(
          text: TextSpan(
            text: '${i + 1}',
            style: TextStyle(
              color: Colors.white,
              fontSize: unidad * .81,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        t.paint(canvas, lugar - Offset(t.width / 2, t.height / 2));
      }
    }
    disco(centro, 1.25, lima);
  }

  @override
  bool shouldRepaint(_Pista old) => old.fichas != fichas;
}
