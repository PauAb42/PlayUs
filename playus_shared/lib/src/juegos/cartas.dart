import 'mesa.dart';
class Blackjack extends Mesa {
  @override
  String get id => 'blackjack';
  @override
  String get nombre => '21 Blackjack';
  @override
  int get minJugadores => 1;
  @override
  int get maxJugadores => 6;
  @override
  String get reglas =>
      'Suma 21 o acércate más que el crupier sin pasarte. Coloca tu apuesta, pide cartas, plántate, dobla o divide pares. El Blackjack natural paga 3 a 2 y la banca pide hasta 17.';

  late final mazo = baraja();
  final banca = <int>[];
  late final manos = [for (final _ in gente) <List<int>>[]];
  late final apuestas = [for (final _ in gente) <int>[]];
  late final resultadosMano = [for (final _ in gente) <String>[]];
  late final seguro = List.filled(gente.length, false);

  bool apostando = true;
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
    puntos.fillRange(0, puntos.length, 50);
    apostando = true;
    seguros = false;
    turno = 0;
  }

  void _repartirInicial() {
    apostando = false;
    banca
      ..clear()
      ..addAll([mazo.removeLast(), mazo.removeLast()]);
    for (int p = 0; p < gente.length; p++) {
      manos[p] = [
        [mazo.removeLast(), mazo.removeLast()],
      ];
      resultadosMano[p] = [''];
    }
    turno = 0;
    sub = 0;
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
    final algunVivo = manos.any((ms) => ms.any((h) => total(h) <= 21));
    while (!bn && algunVivo && total(banca) < 17) {
      banca.add(mazo.removeLast());
    }
    final b = total(banca);
    for (int p = 0; p < gente.length; p++) {
      if (seguro[p] && bn) puntos[p] += 3;
      resultadosMano[p] = [];
      for (final (i, h) in manos[p].indexed) {
        final t = total(h),
            a = apuestas[p][i],
            n = manos[p].length == 1 && natural(h);
        if (t > 21) {
          resultadosMano[p].add('Se pasó');
          continue;
        }
        if (bn) {
          if (n) {
            puntos[p] += a;
            resultadosMano[p].add('Empate');
          } else {
            resultadosMano[p].add('Pierde');
          }
        } else if (n) {
          puntos[p] += a * 5 ~/ 2;
          resultadosMano[p].add('Blackjack');
        } else if (b > 21 || t > b) {
          puntos[p] += a * 2;
          resultadosMano[p].add('Gana');
        } else if (t == b) {
          puntos[p] += a;
          resultadosMano[p].add('Empate');
        } else {
          resultadosMano[p].add('Pierde');
        }
      }
    }
    resultado = b > 21
        ? 'La banca se pasó ($b) · Ronda liquidada'
        : 'Banca: $b · Ronda liquidada';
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
  Map<String, dynamic> estadoPublico() => {
    ...super.estadoPublico(),
    'fase': terminado
        ? 'fin'
        : apostando
        ? 'apuestas'
        : seguros
        ? 'seguros'
        : 'jugando',
    'banca': [
      for (final (i, c) in banca.indexed)
        i == 1 && !terminado ? 'Oculta' : carta(c),
    ],
    'totalBanca': banca.isEmpty
        ? 0
        : terminado
        ? total(banca)
        : total([banca.first]),
    'subActiva': sub,
    'jugadores': [
      for (int p = 0; p < gente.length; p++)
        {
          'manos': [
            for (int i = 0; i < manos[p].length; i++)
              {
                'cartas': manos[p][i].map(carta).toList(),
                'total': total(manos[p][i]),
                'apuesta': i < apuestas[p].length ? apuestas[p][i] : 0,
                'resultado': i < resultadosMano[p].length
                    ? resultadosMano[p][i]
                    : '',
              },
          ],
        },
    ],
  };

  @override
  List<Movimiento> opciones(int p) {
    if (apostando) {
      return [
        for (final monto in [2, 5, 10, 20])
          if (puntos[p] >= monto)
            mover('Apostar $monto', () {
              puntos[p] -= monto;
              apuestas[p] = [monto];
              if (++turno == gente.length) {
                _repartirInicial();
              }
            }),
      ];
    }

    if (seguros) {
      void decidir(bool tomar) {
        seguro[p] = tomar;
        if (tomar && puntos[p] >= 1) puntos[p]--;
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
        if (puntos[p] >= 1) mover('Asegurar · 1 ficha', () => decidir(true)),
      ];
    }

    final h = manos[p][sub];
    final apuestaActual = apuestas[p][sub];
    return [
      mover('Pedir carta', () {
        h.add(mazo.removeLast());
        buscar();
      }),
      mover('Plantarse', () {
        pasar();
        buscar();
      }),
      if (h.length == 2 && puntos[p] >= apuestaActual)
        mover('Doblar', () {
          puntos[p] -= apuestaActual;
          apuestas[p][sub] *= 2;
          h.add(mazo.removeLast());
          pasar();
          buscar();
        }),
      if (h.length == 2 &&
          manos[p].length == 1 &&
          valor(h[0]) == valor(h[1]) &&
          puntos[p] >= apuestaActual)
        mover('Separar el par', () {
          final as = valor(h.first) == 1;
          final nueva = [h.removeLast(), mazo.removeLast()];
          h.add(mazo.removeLast());
          manos[p].add(nueva);
          apuestas[p].add(apuestaActual);
          resultadosMano[p].add('');
          puntos[p] -= apuestaActual;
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
  int get minJugadores => 2;
  @override
  int get maxJugadores => 10;
  @override
  String get reglas =>
      'Iguala color, número o acción. Se juega una carta por turno; si no tienes, roba del mazo hasta poder tirar. Solo Salto o Reversa (con 2 jugadores) repiten turno. Grita UNO antes de quedarte con una carta.';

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
  late final dijoUno = List.filled(gente.length, false);
  final podio = <int>[];

  int color = 0, sentido = 1;
  bool eligeColor = false;
  int? vulnerableUno;
  int _seqCastigo = 0;
  Map<String, dynamic>? ultimoCastigo;

  String cara(int c) => c >= 52
      ? (c == 52 ? 'Comodín' : '+4')
      : '${colores[c ~/ 13]} · ${tipos[c % 13]}';

  @override
  void preparar() {
    repartir();
  }

  void repartir() {
    sentido = 1;
    eligeColor = false;
    vulnerableUno = null;
    ultimoCastigo = null;
    turno = 0;
    mazo.clear();
    pila.clear();
    podio.clear();
    dijoUno.fillRange(0, dijoUno.length, false);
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
      if (mazo.isNotEmpty) {
        manos[p].add(mazo.removeLast());
        dijoUno[p] = false;
      }
    }
  }

  @override
  List<String> get mesa => [
    cara(pila.last),
    colores[color],
    for (final (i, h) in manos.indexed)
      '${gente[i].nombre} · ${h.length} cartas',
  ];

  @override
  List<String> mano(int p) => manos[p].map(cara).toList();

  @override
  Map<String, dynamic> estadoPublico() => {
    ...super.estadoPublico(),
    'cartaCima': pila.isEmpty ? '' : cara(pila.last),
    'colorActivo': colores[color],
    'sentido': sentido,
    'mazoRestante': mazo.length,
    'eligeColor': eligeColor,
    'cantidades': [for (final h in manos) h.length],
    'podio': [for (final idx in podio) gente[idx].nombre],
    'castigo': ultimoCastigo,
  };

  @override
  List<Movimiento> opciones(int p) {
    if (eligeColor) {
      return [
        for (int k = 0; k < 4; k++)
          mover('Elegir ${colores[k]}', () {
            color = k;
            eligeColor = false;
          }),
      ];
    }

    final r = <Movimiento>[];

    if (vulnerableUno != null && vulnerableUno != p) {
      final v = vulnerableUno!;
      r.add(
        mover('Atrapar UNO (+2)', () {
          robar(v, 2);
          _seqCastigo++;
          ultimoCastigo = {
            'jugador': gente[v].nombre,
            'cantidad': 2,
            'seq': _seqCastigo,
          };
          mensaje = '¡${gente[v].nombre} olvidó decir UNO! Roba 2 cartas';
          vulnerableUno = null;
        }),
      );
    }

    if (manos[p].length == 2 && !dijoUno[p]) {
      r.add(
        mover('Gritar UNO', () {
          dijoUno[p] = true;
          mensaje = '¡$actual gritó UNO!';
        }),
      );
    }

    for (final c in manos[p].toSet()) {
      final esComodinColor = c == 52;
      final esMasCuatro = c == 53;

      if (!esComodinColor &&
          !esMasCuatro &&
          c ~/ 13 != color &&
          (pila.last >= 52 || c % 13 != pila.last % 13)) {
        continue;
      }

      final destinosColor = esComodinColor
          ? [0, 1, 2, 3]
          : esMasCuatro
          ? [color]
          : [c ~/ 13];

      for (final k in destinosColor) {
        final textoMov = esComodinColor
            ? '${cara(c)} → ${colores[k]}'
            : cara(c);
        r.add(
          mover(textoMov, () {
            vulnerableUno = null;
            manos[p].remove(c);
            pila.add(c);
            color = k;

            if (manos[p].length == 1 && !dijoUno[p]) {
              vulnerableUno = p;
            } else if (manos[p].length > 1) {
              dijoUno[p] = false;
            }

            if (manos[p].isEmpty) {
              if (esMasCuatro || (c < 52 && c % 13 == 12)) {
                final sig = (p + sentido) % gente.length;
                final cant = esMasCuatro ? 4 : 2;
                robar(sig, cant);
                _seqCastigo++;
                ultimoCastigo = {
                  'jugador': gente[sig].nombre,
                  'cantidad': cant,
                  'seq': _seqCastigo,
                };
              }
              final orden = List.generate(gente.length, (i) => i)
                ..sort((a, b) => manos[a].length.compareTo(manos[b].length));
              podio
                ..clear()
                ..addAll(orden);
              puntos[p] = 1;
              resultado = '¡${gente[p].nombre} ganó la partida!';
              return;
            }

            if (c < 52 && c % 13 == 11) {
              sentido = -sentido;
            }
            avanzar(sentido);

            if (esMasCuatro) {
              robar(turno, 4);
              _seqCastigo++;
              ultimoCastigo = {
                'jugador': gente[turno].nombre,
                'cantidad': 4,
                'seq': _seqCastigo,
              };
              mensaje = '${gente[turno].nombre} toma 4 cartas';
            } else if (c < 52 && c % 13 == 12) {
              robar(turno, 2);
              _seqCastigo++;
              ultimoCastigo = {
                'jugador': gente[turno].nombre,
                'cantidad': 2,
                'seq': _seqCastigo,
              };
              mensaje = '${gente[turno].nombre} toma 2 cartas';
            } else if (c < 52 &&
                (c % 13 == 10 || (c % 13 == 11 && gente.length == 2))) {
              avanzar(sentido);
            }
          }),
        );
      }
    }

    if (mazo.isNotEmpty || pila.length > 1) {
      r.add(
        mover('Robar una carta', () {
          robar(p, 1);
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
  int get minJugadores => 2;
  @override
  int get maxJugadores => 6;
  @override
  String get reglas =>
      'Pide a otro jugador un valor que tengas en tu mano. Si te lo entrega o lo pescas del lago, repites turno. Cada cuarteto (4 iguales) vale un punto.';

  late final mazo = baraja(),
      manos = [
        for (final _ in gente)
          [
            for (int i = 0; i < (gente.length <= 3 ? 7 : 5); i++)
              mazo.removeLast(),
          ],
      ];
  late final librosHechos = [for (final _ in gente) <String>[]];
  int _seqEvento = 0;
  Map<String, dynamic>? ultimoEvento;

  String _etiquetaValor(int v) => carta(v - 1).replaceAll('♣', '');

  @override
  void preparar() {
    for (int i = 0; i < gente.length; i++) {
      libros(i);
    }
    normalizar();
  }

  bool libros(int p) {
    final h = manos[p];
    bool completo = false;
    for (int v = 1; v <= 13; v++) {
      if (h.where((c) => valor(c) == v).length == 4) {
        h.removeWhere((c) => valor(c) == v);
        puntos[p]++;
        librosHechos[p].add(_etiquetaValor(v));
        completo = true;
      }
    }
    return completo;
  }

  void normalizar() {
    if (manos.every((h) => h.isEmpty) && mazo.isEmpty) {
      premiar('cuartetos');
      return;
    }
    for (int i = 0; i < gente.length; i++) {
      if (manos[turno].isEmpty && mazo.isNotEmpty) {
        manos[turno].add(mazo.removeLast());
        libros(turno);
      }
      if (manos[turno].isNotEmpty) break;
      avanzar();
    }
  }

  @override
  List<String> get mesa => ['${mazo.length} cartas en el lago'];

  @override
  List<String> mano(int p) {
    final ordenada = [...manos[p]]..sort((a, b) => valor(a).compareTo(valor(b)));
    return ordenada.map(carta).toList();
  }

  @override
  Map<String, dynamic> estadoPublico() => {
    ...super.estadoPublico(),
    'lago': mazo.length,
    'cantidades': [for (final h in manos) h.length],
    'libros': [
      for (final l in librosHechos) [...l],
    ],
    'evento': ultimoEvento,
  };

  @override
  List<Movimiento> opciones(int p) {
    final r = <Movimiento>[];
    final valores = manos[p].map(valor).toSet().toList()..sort();
    for (final v in valores) {
      final etiqueta = _etiquetaValor(v);
      for (final (i, h) in manos.indexed) {
        if (i == p || h.isEmpty) continue;
        r.add(
          mover('Pedir $etiqueta a ${gente[i].nombre}', () {
            final recibidas = h.where((c) => valor(c) == v).toList();
            h.removeWhere((c) => valor(c) == v);

            String tipo;
            String texto;

            if (recibidas.isNotEmpty) {
              manos[p].addAll(recibidas);
              tipo = 'acierto';
              texto =
                  '${gente[i].nombre} entregó ${recibidas.length} ($etiqueta) a ${gente[p].nombre}';
            } else {
              tipo = 'pesca';
              if (mazo.isNotEmpty) {
                final pescada = mazo.removeLast();
                manos[p].add(pescada);
                if (valor(pescada) == v) {
                  tipo = 'acierto';
                  texto =
                      '¡${gente[p].nombre} pescó un $etiqueta y repite turno!';
                } else {
                  texto = '¡A pescar! ${gente[i].nombre} no tenía $etiqueta';
                }
              } else {
                texto = '${gente[i].nombre} no tenía $etiqueta';
              }
            }

            final hizoLibro = libros(p);
            if (hizoLibro) {
              tipo = 'libro';
              texto = '¡${gente[p].nombre} completó un cuarteto!';
            }

            _seqEvento++;
            ultimoEvento = {'tipo': tipo, 'texto': texto, 'seq': _seqEvento};
            mensaje = texto;

            if (tipo == 'pesca') avanzar();
            normalizar();
          }),
        );
      }
    }
    if (r.isEmpty && mazo.isNotEmpty) {
      r.add(
        mover('Pescar', () {
          manos[p].add(mazo.removeLast());
          final hizoLibro = libros(p);
          _seqEvento++;
          ultimoEvento = {
            'tipo': hizoLibro ? 'libro' : 'pesca',
            'texto': hizoLibro
                ? '¡${gente[p].nombre} completó un cuarteto!'
                : '${gente[p].nombre} pescó una carta del lago',
            'seq': _seqEvento,
          };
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
    'descarte': descarte.isEmpty ? [] : [carta(descarte.last)],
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
        mover('Voltear una carta', () {
          descarte.add(mazo.removeLast());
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
