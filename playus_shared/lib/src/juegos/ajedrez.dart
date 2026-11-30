import 'mesa.dart';

class Ajedrez extends Mesa {
  @override
  String get id => 'ajedrez';
  @override
  String get nombre => 'Ajedrez';
  @override
  int get minJugadores => 2;
  @override
  int get maxJugadores => 2;
  @override
  int get columnas => 8;
  @override
  String get reglas =>
      'Blancas mueven primero. Da jaque mate al rey rival. Puedes enrocar, capturar al paso y elegir pieza al coronar.';
  final piezas = <int, ({int p, String tipo})>{};
  final movidas = <int>{};
  final dobles = <int, int>{};
  final repeticiones = <String, int>{};
  int sinCaptura = 0;
  int? ultimoOrigen, ultimoDestino;
  final simbolos = {'T': '♜', 'C': '♞', 'A': '♝', 'D': '♛', 'R': '♚', 'P': '♟'};
  final colores = ['Blancas', 'Negras'];
  bool dentro(int x, int y) => x >= 0 && x < 8 && y >= 0 && y < 8;
  int filaInicial(int p) => p == 0 ? 7 : 0;
  @override
  void preparar() {
    for (int p = 0; p < 2; p++) {
      for (int x = 0; x < 8; x++) {
        piezas[filaInicial(p) * 8 + x] = (p: p, tipo: 'TCADRACT'[x]);
        piezas[(p == 0 ? 6 : 1) * 8 + x] = (p: p, tipo: 'P');
      }
    }
    registrar();
  }

  String coord(int c) => '${String.fromCharCode(65 + c % 8)}${8 - c ~/ 8}';
  @override
  List<String> get mesa => [
    for (int i = 0; i < 64; i++)
      piezas[i] == null
          ? '·'
          : '${simbolos[piezas[i]!.tipo]}${piezas[i]!.p + 1}',
  ];
  @override
  List<String> mano(int p) => ['Bando ${p + 1} · ${colores[p]}'];
  @override
  Map<String, dynamic> estadoPublico() => {
    ...super.estadoPublico(),
    'enJaque': !terminado && enJaque(turno),
    'ultimaJugada': ultimoOrigen == null ? [] : [ultimoOrigen, ultimoDestino],
  };
  Iterable<int> destinos(int c, int p, String tipo) sync* {
    final x = c % 8, y = c ~/ 8;
    if (tipo == 'P') {
      final (dx, dy) = (0, p == 0 ? -1 : 1);
      final a = x + dx, b = y + dy;
      if (dentro(a, b) && !piezas.containsKey(b * 8 + a)) {
        yield b * 8 + a;
        final inicial = y == (p == 0 ? 6 : 1);
        if (inicial && !piezas.containsKey((b + dy) * 8 + a + dx)) {
          yield (b + dy) * 8 + a + dx;
        }
      }
      for (final s in [-1, 1]) {
        final tx = a + dy * s, ty = b + dx * s;
        if (dentro(tx, ty) &&
            piezas[ty * 8 + tx] != null &&
            piezas[ty * 8 + tx]!.p != p) {
          yield ty * 8 + tx;
        }
      }
      return;
    }
    final direcciones = tipo == 'C'
        ? [
            (1, 2),
            (2, 1),
            (-1, 2),
            (-2, 1),
            (1, -2),
            (2, -1),
            (-1, -2),
            (-2, -1),
          ]
        : [
            if (tipo != 'A') ...([(1, 0), (-1, 0), (0, 1), (0, -1)]),
            if (tipo != 'T') ...([(1, 1), (-1, 1), (1, -1), (-1, -1)]),
          ];
    for (final (dx, dy) in direcciones) {
      int a = x + dx, b = y + dy;
      while (dentro(a, b)) {
        final n = b * 8 + a, ocupante = piezas[n];
        if (ocupante != null && ocupante.p == p) break;
        yield n;
        if (ocupante != null || tipo == 'C' || tipo == 'R') break;
        a += dx;
        b += dy;
      }
    }
  }

  bool atacada(int n, int p) {
    for (final e in piezas.entries) {
      if (e.value.p == p) continue;
      if (e.value.tipo == 'P') {
        final (dx, dy) = (0, e.value.p == 0 ? -1 : 1);
        for (final k in [-1, 1]) {
          if (n % 8 == e.key % 8 + dx + dy * k &&
              n ~/ 8 == e.key ~/ 8 + dy + dx * k)
            return true;
        }
      } else if (destinos(e.key, e.value.p, e.value.tipo).contains(n))
        return true;
    }
    return false;
  }

  bool enJaque(int p) => atacada(
    piezas.entries.firstWhere((e) => e.value == (p: p, tipo: 'R')).key,
    p,
  );
  void registrar() {
    final material = piezas.entries.where((e) => e.value.tipo != 'R').toList();
    if (material.isEmpty ||
        (material.length == 1 && material.single.value.tipo == 'C') ||
        (material.every((e) => e.value.tipo == 'A') &&
            material.map((e) => (e.key % 8 + e.key ~/ 8) % 2).toSet().length ==
                1)) {
      resultado = 'Tablas por material insuficiente';
      return;
    }
    final ks = piezas.keys.toList()..sort();
    final castillos = [
      for (int p = 0; p < 2; p++)
        for (final x in [0, 7])
          !movidas.contains(filaInicial(p) * 8 + 4) &&
              !movidas.contains(filaInicial(p) * 8 + x),
    ];
    final clave =
        '$turno/$castillos/$dobles/${ks.map((k) => "$k:${piezas[k]}").join(",")}';
    repeticiones[clave] = (repeticiones[clave] ?? 0) + 1;
    if (repeticiones[clave]! >= 3 || sinCaptura >= 100)
      resultado = 'Tablas por repetición o falta de progreso';
  }

  List<Movimiento> legales(int p) {
    final r = <Movimiento>[];
    final origenes = piezas.keys.toList()..sort();
    for (final c in origenes) {
      final f = piezas[c]!;
      if (f.p != p) continue;
      void candidato(
        int n, {
        int? paso,
        int? torre,
        int? nuevoT,
        String? corona,
      }) {
        final capt = piezas[paso ?? n];
        if (capt?.tipo == 'R') return;
        final t = torre == null ? null : piezas[torre];
        void aplicar() {
          piezas.remove(c);
          if (paso != null) piezas.remove(paso);
          piezas[n] = (p: p, tipo: corona ?? f.tipo);
          if (torre != null) {
            piezas.remove(torre);
            piezas[nuevoT!] = t!;
          }
        }

        aplicar();
        final jaque = enJaque(p);
        piezas.remove(n);
        piezas[c] = f;
        if (capt != null) piezas[paso ?? n] = capt;
        if (torre != null) {
          piezas.remove(nuevoT);
          piezas[torre] = t!;
        }
        if (jaque) return;
        r.add(
          mover(
            '${simbolos[f.tipo]} ${coord(c)} → ${coord(n)}${corona == null ? '' : ' = $corona'}',
            () {
              aplicar();
              ultimoOrigen = c;
              ultimoDestino = n;
              movidas.addAll([c, n, ?torre]);
              if (capt != null) puntos[p]++;
              sinCaptura = f.tipo == 'P' || capt != null ? 0 : sinCaptura + 1;
              dobles.removeWhere((_, v) => v == n || v == paso);
              if (f.tipo == 'P' && (c - n).abs() == 16) dobles[p] = n;
              avanzar();
              dobles.remove(turno);
              registrar();
              if (!terminado && legales(turno).isEmpty)
                resultado = enJaque(turno)
                    ? 'Jaque mate · Ganan ${colores[p].toLowerCase()}'
                    : 'Tablas por ahogado';
            },
          ),
        );
      }

      for (final n in destinos(c, p, f.tipo).toList()) {
        if (f.tipo == 'P' && n ~/ 8 == (p == 0 ? 0 : 7)) {
          for (final tipo in ['D', 'T', 'A', 'C']) {
            candidato(n, corona: tipo);
          }
        } else {
          candidato(n);
        }
      }
      if (f.tipo == 'P') {
        final (dx, dy) = (0, p == 0 ? -1 : 1);
        for (final e in dobles.entries) {
          if (e.key == p) continue;
          final paso = e.value, delta = e.key == 0 ? -8 : 8, n = paso - delta;
          if (piezas.containsKey(n)) continue;
          for (final k in [-1, 1]) {
            if (n % 8 == c % 8 + dx + k * dy && n ~/ 8 == c ~/ 8 + dy + k * dx)
              candidato(n, paso: paso);
          }
        }
      }
      if (f.tipo == 'R' && !movidas.contains(c) && !enJaque(p)) {
        for (final x in [0, 7]) {
          final torre = filaInicial(p) * 8 + x;
          if (movidas.contains(torre) || piezas[torre] != (p: p, tipo: 'T'))
            continue;
          final d = (torre - c).sign;
          var bloqueado = false;
          for (int k = c + d; k != torre; k += d) {
            if (piezas.containsKey(k)) bloqueado = true;
          }
          if (bloqueado) continue;
          piezas.remove(c);
          piezas[c + d] = f;
          final inseguro = enJaque(p);
          piezas.remove(c + d);
          piezas[c] = f;
          if (!inseguro) candidato(c + 2 * d, torre: torre, nuevoT: c + d);
        }
      }
    }
    return r;
  }

  @override
  List<Movimiento> opciones(int p) => legales(p);
}
