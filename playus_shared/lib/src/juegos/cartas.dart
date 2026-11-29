import 'mesa.dart';

class Blackjack extends Mesa {
  @override
  String get id => 'blackjack';
  @override
  String get nombre => '21 Blackjack';
  @override
  String get reglas =>
      'Cada asiento apuesta 2 fichas contra la banca. Blackjack paga 3:2; empate devuelve la apuesta. Puedes doblar con dos cartas, separar un par una vez y asegurar contra un as. La banca se planta en 17 suave.';
  late final mazo = baraja(), banca = [mazo.removeLast(), mazo.removeLast()];
  late final manos = [
    for (final _ in gente)
      [
        [mazo.removeLast(), mazo.removeLast()],
      ],
  ];
  late final apuestas = [
        for (final _ in gente) [2],
      ],
      seguro = List.filled(gente.length, false);
  bool seguros = false;
  int sub = 0;
  int total(List<int> h) {
    int n = 0;
    bool as = false;
    for (final c in h) {
      final v = valor(c);
      n += v > 10 ? 10 : v;
      as |= v == 1;
    }
    return n + (as && n <= 11 ? 10 : 0);
  }

  bool natural(List<int> h) => h.length == 2 && total(h) == 21;
  @override
  void preparar() {
    banca.length;
    manos.length;
    puntos.fillRange(0, puntos.length, 18);
    seguros = valor(banca.first) == 1;
    if (!seguros) {
      if (natural(banca)) {
        liquidar();
      } else {
        buscar();
      }
    }
  }

  void pasar() {
    sub++;
    if (sub >= manos[turno].length) {
      sub = 0;
      turno++;
    }
  }

  void buscar() {
    while (turno < gente.length && total(manos[turno][sub]) >= 21) {
      pasar();
    }
    if (turno == gente.length) liquidar();
  }

  void liquidar() {
    turno = 0;
    final bn = natural(banca);
    while (!bn && total(banca) < 17) {
      banca.add(mazo.removeLast());
    }
    final b = total(banca);
    for (int p = 0; p < gente.length; p++) {
      if (seguro[p] && bn) puntos[p] += 3;
      for (final (i, h) in manos[p].indexed) {
        final t = total(h),
            a = apuestas[p][i],
            n = manos[p].length == 1 && natural(h);
        if (t > 21) continue;
        puntos[p] += bn
            ? (n ? a : 0)
            : n
            ? a * 5 ~/ 2
            : (b > 21 || t > b)
            ? a * 2
            : t == b
            ? a
            : 0;
      }
    }
    resultado = 'Banca: $b · Ronda liquidada';
  }

  @override
  List<String> get mesa => [
    for (final (i, c) in banca.indexed)
      i == 1 && !terminado ? 'Oculta' : carta(c),
  ];
  @override
  List<String> mano(int p) => [
    for (final (i, h) in manos[p].indexed) ...[
      if (manos[p].length > 1) 'Mano ${i + 1}',
      ...h.map(carta),
      'Total ${total(h)}',
    ],
  ];
  @override
  List<Movimiento> opciones(int p) {
    if (seguros) {
      void decidir(bool tomar) {
        seguro[p] = tomar;
        if (tomar) puntos[p]--;
        if (++turno == gente.length) {
          turno = 0;
          seguros = false;
          if (natural(banca)) {
            liquidar();
          } else {
            buscar();
          }
        }
      }

      return [
        mover('Sin seguro', () => decidir(false)),
        mover('Asegurar · 1 ficha', () => decidir(true)),
      ];
    }
    final h = manos[p][sub];
    return [
      mover('Pedir carta', () {
        h.add(mazo.removeLast());
        buscar();
      }),
      mover('Plantarse', () {
        pasar();
        buscar();
      }),
      if (h.length == 2)
        mover('Doblar', () {
          puntos[p] -= apuestas[p][sub];
          apuestas[p][sub] *= 2;
          h.add(mazo.removeLast());
          pasar();
          buscar();
        }),
      if (h.length == 2 && manos[p].length == 1 && valor(h[0]) == valor(h[1]))
        mover('Separar el par', () {
          final as = valor(h.first) == 1;
          final nueva = [h.removeLast(), mazo.removeLast()];
          h.add(mazo.removeLast());
          manos[p].add(nueva);
          apuestas[p].add(2);
          puntos[p] -= 2;
          if (as) {
            turno++;
            sub = 0;
          }
          buscar();
        }),
    ];
  }
}

class Uno extends Mesa {
  @override
  String get id => 'uno';
  @override
  String get nombre => 'Uno';
  @override
  String get reglas =>
      'Iguala color o símbolo. Los comodines eligen color, +2 y +4 hacen robar y saltar. Tras robar, puedes jugar únicamente la carta robada. PlayUs anuncia UNO al quedar una carta. Quien vacía su mano suma las cartas rivales: números a su valor, acciones 20 y comodines 50. Gana al llegar a 500.';
  final colores = ['Rojo', 'Azul', 'Verde', 'Amarillo'],
      tipos = [
        '0',
        '1',
        '2',
        '3',
        '4',
        '5',
        '6',
        '7',
        '8',
        '9',
        'Salto',
        'Reversa',
        '+2',
      ];
  final mazo = <int>[], pila = <int>[];
  late final manos = [for (final _ in gente) <int>[]];
  int color = 0, sentido = 1;
  int? robada;
  int ronda = 0;
  bool eligeColor = false;
  String cara(int c) => c >= 52
      ? (c == 52 ? 'Comodín' : '+4')
      : '${colores[c ~/ 13]} · ${tipos[c % 13]}';
  @override
  void preparar() {
    repartir();
  }

  void repartir() {
    ronda++;
    sentido = 1;
    robada = null;
    eligeColor = false;
    turno = (ronda - 1) % gente.length;
    mazo.clear();
    pila.clear();
    for (final h in manos) {
      h.clear();
    }
    for (int c = 0; c < 52; c++) {
      mazo.add(c);
      if (c % 13 != 0) mazo.add(c);
    }
    for (int i = 0; i < 4; i++) {
      mazo.addAll([52, 53]);
    }
    mazo.shuffle(azar);
    for (final h in manos) {
      for (int i = 0; i < 7; i++) {
        h.add(mazo.removeLast());
      }
    }
    final i = mazo.lastIndexWhere((c) => c != 53);
    pila.add(mazo.removeAt(i));
    final c = pila.last;
    color = c == 52 ? 0 : c ~/ 13;
    if (c == 52) {
      eligeColor = true;
    } else if (c % 13 == 10) {
      avanzar();
    } else if (c % 13 == 11) {
      sentido = -1;
      avanzar(-1);
    } else if (c % 13 == 12) {
      robar(turno, 2);
      avanzar();
    }
  }

  void robar(int p, int n) {
    for (int i = 0; i < n; i++) {
      if (mazo.isEmpty && pila.length > 1) {
        final cima = pila.removeLast();
        mazo.addAll(pila);
        mazo.shuffle(azar);
        pila
          ..clear()
          ..add(cima);
      }
      if (mazo.isNotEmpty) manos[p].add(mazo.removeLast());
    }
  }

  @override
  List<String> get mesa => [
    'Ronda $ronda',
    cara(pila.last),
    colores[color],
    for (final (i, h) in manos.indexed)
      '${gente[i].nombre} · ${h.length} cartas',
  ];
  @override
  List<String> mano(int p) => manos[p].map(cara).toList();
  @override
  List<Movimiento> opciones(int p) {
    if (eligeColor)
      return [
        for (int k = 0; k < 4; k++)
          mover('Elegir ${colores[k]}', () {
            color = k;
            eligeColor = false;
          }),
      ];
    final r = <Movimiento>[];
    for (final c in manos[p].toSet()) {
      if (robada != null && robada != c) continue;
      if (c == 53 && manos[p].any((v) => v < 52 && v ~/ 13 == color)) continue;
      if (c < 52 &&
          c ~/ 13 != color &&
          (pila.last >= 52 || c % 13 != pila.last % 13)) {
        continue;
      }
      for (final k in c >= 52 ? [0, 1, 2, 3] : [c ~/ 13]) {
        r.add(
          mover(c >= 52 ? '${cara(c)} → ${colores[k]}' : cara(c), () {
            robada = null;
            manos[p].remove(c);
            if (manos[p].length == 1) mensaje = '$actual · ¡UNO!';
            pila.add(c);
            color = k;

            if (manos[p].isEmpty) {
              if (c == 53 || c < 52 && c % 13 == 12)
                robar((p + sentido) % gente.length, c == 53 ? 4 : 2);
              final ganados = manos
                  .expand((h) => h)
                  .fold<int>(
                    0,
                    (n, v) =>
                        n +
                        (v >= 52
                            ? 50
                            : v % 13 >= 10
                            ? 20
                            : v % 13),
                  );
              puntos[p] += ganados;
              mensaje = '${gente[p].nombre} ganó la ronda $ronda (+$ganados)';
              if (puntos[p] >= 500) {
                premiar('puntos');
              } else {
                repartir();
              }
              return;
            }
            if (c < 52 && c % 13 == 11) sentido = -sentido;
            avanzar(sentido);
            if (c == 53 || (c < 52 && c % 13 == 12)) {
              robar(turno, c == 53 ? 4 : 2);
              avanzar(sentido);
            } else if (c < 52 &&
                (c % 13 == 10 || (c % 13 == 11 && gente.length == 2))) {
              avanzar(sentido);
            }
          }),
        );
      }
    }
    if (robada != null) {
      r.add(
        mover('Pasar', () {
          robada = null;
          avanzar(sentido);
        }),
      );
    } else {
      r.add(
        mover('Robar una carta', () {
          final antes = manos[p].length;
          robar(p, 1);
          if (manos[p].length == antes) {
            avanzar(sentido);
            return;
          }
          robada = manos[p].last;
          if (opciones(p).length == 1) {
            robada = null;
            avanzar(sentido);
          }
        }),
      );
    }
    return r;
  }
}

class Pesca extends Mesa {
  @override
  String get id => 'pesca';
  @override
  String get nombre => 'Go Fish';
  @override
  String get reglas =>
      'Pide a otro jugador un valor que tengas. Si te lo entrega o lo pescas, repites. Cada grupo de cuatro vale un punto.';
  late final mazo = baraja(),
      manos = [
        for (final _ in gente)
          [
            for (int i = 0; i < (gente.length <= 3 ? 7 : 5); i++)
              mazo.removeLast(),
          ],
      ];
  @override
  void preparar() {
    for (int i = 0; i < gente.length; i++) {
      libros(i);
    }
    normalizar();
  }

  void libros(int p) {
    final h = manos[p];
    for (int v = 1; v <= 13; v++) {
      if (h.where((c) => valor(c) == v).length == 4) {
        h.removeWhere((c) => valor(c) == v);
        puntos[p]++;
      }
    }
  }

  void normalizar() {
    if (manos.every((h) => h.isEmpty) && mazo.isEmpty) {
      premiar('libros');
      return;
    }
    for (int i = 0; i < gente.length; i++) {
      if (manos[turno].isEmpty && mazo.isNotEmpty) {
        manos[turno].add(mazo.removeLast());
      }
      if (manos[turno].isNotEmpty) break;
      avanzar();
    }
  }

  @override
  List<String> get mesa => ['${mazo.length} cartas en el lago'];
  @override
  List<String> mano(int p) => manos[p].map(carta).toList();
  @override
  List<Movimiento> opciones(int p) {
    final r = <Movimiento>[];
    for (final v in manos[p].map(valor).toSet()) {
      for (final (i, h) in manos.indexed) {
        if (i == p || h.isEmpty) continue;
        r.add(
          mover(
            'Pedir ${carta(v - 1).replaceAll('♣', '')} a ${gente[i].nombre}',
            () {
              final recibidas = h.where((c) => valor(c) == v).toList();
              h.removeWhere((c) => valor(c) == v);
              if (recibidas.isEmpty && mazo.isNotEmpty) {
                recibidas.add(mazo.removeLast());
              }
              manos[p].addAll(recibidas);
              libros(p);
              if (!recibidas.any((c) => valor(c) == v)) avanzar();
              normalizar();
            },
          ),
        );
      }
    }
    if (r.isEmpty) {
      r.add(
        mover('Pescar', () {
          manos[p].add(mazo.removeLast());
          libros(p);
          avanzar();
          normalizar();
        }),
      );
    }
    return r;
  }
}

class Solitario extends Mesa {
  @override
  String get id => 'solitario';
  @override
  String get nombre => 'Solitario';
  @override
  int get minJugadores => 1;
  @override
  String get reglas =>
      'Klondike de tres cartas. Alternen colores en las columnas y suban cada palo del as al rey. Solo un rey abre columna.';
  late final mazo = baraja(),
      columnasCartas = [
        for (int i = 0; i < 7; i++)
          [for (int k = 0; k <= i; k++) mazo.removeLast()],
      ];
  final ocultas = List.generate(7, (i) => i),
      base = List.filled(4, 0),
      descarte = <int>[];
  final historial = <void Function()>[];

  void Function() guardarMesa() {
    final pares = <(List<int>, List<int>)>[
      for (final pila in [mazo, descarte, ...columnasCartas])
        (pila, List.of(pila)),
    ];
    final tapadas = List.of(ocultas),
        bases = List.of(base),
        marcador = List.of(puntos);
    final turnoAnterior = turno;
    return () {
      for (final (pila, cartas) in pares) {
        pila
          ..clear()
          ..addAll(cartas);
      }
      ocultas.setAll(0, tapadas);
      base.setAll(0, bases);
      puntos.setAll(0, marcador);
      turno = turnoAnterior;
    };
  }

  @override
  void preparar() {
    columnasCartas.length;
  }

  @override
  List<String> get mesa => [
    'Reserva · ${mazo.length}',
    'Descarte · ${descarte.isEmpty ? '—' : carta(descarte.last)}',
    'Bases · ${base.join(' / ')}',
    for (final (i, h) in columnasCartas.indexed)
      '${i + 1} · ${'▪ ' * ocultas[i]}${h.skip(ocultas[i]).map(carta).join(' ')}',
  ];
  @override
  Map<String, dynamic> estadoPublico() => {
    ...super.estadoPublico(),
    'reserva': mazo.length,
    'descarte': descarte
        .skip(descarte.length > 3 ? descarte.length - 3 : 0)
        .map(carta)
        .toList(),
    'bases': [
      for (int i = 0; i < 4; i++)
        base[i] == 0 ? '' : carta(13 * i + base[i] - 1),
    ],
    'pilas': [
      for (final (i, h) in columnasCartas.indexed)
        {
          'ocultas': ocultas[i],
          'visibles': h.skip(ocultas[i]).map(carta).toList(),
        },
    ],
  };
  bool rojo(int c) => c ~/ 13 == 1 || c ~/ 13 == 2;
  @override
  List<Movimiento> opciones(int p) {
    final r = <Movimiento>[];
    if (mazo.isNotEmpty) {
      r.add(
        mover('Voltear hasta tres cartas', () {
          for (int i = 0; i < 3 && mazo.isNotEmpty; i++) {
            descarte.add(mazo.removeLast());
          }
          avanzar();
        }),
      );
    } else if (descarte.isNotEmpty) {
      r.add(
        mover('Reciclar descarte', () {
          mazo.addAll(descarte.reversed);
          descarte.clear();
          avanzar();
        }),
      );
    }
    for (int i = -1; i < 7; i++) {
      final origen = i < 0 ? descarte : columnasCartas[i];
      if (origen.isEmpty) continue;
      for (
        int n = i < 0 ? origen.length - 1 : ocultas[i];
        n < origen.length;
        n++
      ) {
        final c = origen[n];
        void terminar() {
          if (i >= 0 && origen.isNotEmpty && ocultas[i] == origen.length) {
            ocultas[i]--;
          }
          avanzar();
          if (base.every((v) => v == 13)) {
            resultado = '¡Completaron las cuatro bases!';
          }
        }

        if (n == origen.length - 1 && valor(c) == base[c ~/ 13] + 1) {
          r.add(
            mover('${carta(c)} → base', () {
              origen.removeLast();
              base[c ~/ 13]++;
              puntos[p]++;
              terminar();
            }),
          );
        }
        for (int j = 0; j < 7; j++) {
          if (i == j) continue;
          final dest = columnasCartas[j];
          if (dest.isEmpty
              ? valor(c) != 13
              : rojo(c) == rojo(dest.last) ||
                    valor(c) + 1 != valor(dest.last)) {
            continue;
          }
          r.add(
            mover('${carta(c)} → columna ${j + 1}', () {
              dest.addAll(origen.sublist(n));
              origen.removeRange(n, origen.length);
              terminar();
            }),
          );
        }
      }
    }
    final acciones = [
      for (final mov in r)
        mover(mov.texto, () {
          historial.add(guardarMesa());
          if (historial.length > 100) historial.removeAt(0);
          mov.aplicar();
        }),
      if (historial.isNotEmpty)
        mover('Deshacer', () => historial.removeLast()()),
      mover('Nueva partida', () {
        final nueva = baraja();
        for (final (i, pila) in columnasCartas.indexed) {
          pila
            ..clear()
            ..addAll([for (int k = 0; k <= i; k++) nueva.removeLast()]);
          ocultas[i] = i;
        }
        mazo
          ..clear()
          ..addAll(nueva);
        descarte.clear();
        base.fillRange(0, 4, 0);
        puntos.fillRange(0, puntos.length, 0);
        historial.clear();
        turno = 0;
      }),
    ];
    acciones.add(
      mover('Cerrar intento', () {
        resultado =
            'Intento cerrado · ${base.fold(0, (a, b) => a + b)} de 52 cartas';
      }),
    );
    return acciones;
  }
}
