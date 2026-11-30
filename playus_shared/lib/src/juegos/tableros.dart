import '../juego_base.dart';
import 'mesa.dart';

class Minas extends Mesa {
  @override
  String get id => 'minas';
  @override
  String get nombre => 'Buscaminas';
  @override
  int get minJugadores => 1;
  @override
  int get maxJugadores => 6;
  @override
  String get reglas =>
      'Despeja todas las casillas seguras sin pisar ninguna mina. Usa banderas para marcar donde creas que hay peligro. Si cavas una mina, explota y pierdes la partida.';

  final minas = <int>{}, vistas = <int>{};
  int _seqExplosion = 0;
  Map<String, dynamic>? ultimaExplosion;

  int get lado => gente.length <= 2
      ? 10
      : gente.length <= 4
      ? 12
      : 16;

  int get totalCasillas => lado * lado;
  int get totalMinas => gente.length <= 2
      ? 16
      : gente.length <= 4
      ? 28
      : 51;

  Iterable<int> vecinos(int c) sync* {
    for (int dy = -1; dy <= 1; dy++) {
      for (int dx = -1; dx <= 1; dx++) {
        final x = c % lado + dx, y = c ~/ lado + dy;
        if ((dx != 0 || dy != 0) && x >= 0 && x < lado && y >= 0 && y < lado) {
          yield y * lado + x;
        }
      }
    }
  }

  @override
  void preparar() {
    minas.addAll(
      (List.generate(totalCasillas, (i) => i)..shuffle(azar)).take(totalMinas),
    );
  }

  @override
  int get columnas => lado;

  @override
  List<String> get mesa => [
    for (int i = 0; i < totalCasillas; i++)
      !vistas.contains(i)
          ? '·'
          : minas.contains(i)
          ? '⚑'
          : '${vecinos(i).where(minas.contains).length}',
  ];

  @override
  Map<String, dynamic> estadoPublico() => {
    ...super.estadoPublico(),
    'lado': lado,
    'minasRestantes': minas.length,
    'bombardear': false,
    'explosion': ultimaExplosion,
  };

  @override
  List<Movimiento> opciones(int p) {
    final r = <Movimiento>[];
    for (int i = 0; i < totalCasillas; i++) {
      if (vistas.contains(i)) continue;
      r.add(
        mover(
          'Revelar ${String.fromCharCode(65 + i % lado)}${1 + i ~/ lado}',
          () {
            // Si pisa una mina: explota, se revelan todas y se pierde el juego
            if (minas.contains(i)) {
              vistas.addAll(minas);
              _seqExplosion++;
              ultimaExplosion = {'celda': i, 'seq': _seqExplosion};
              resultado = gente.length == 1
                  ? '¡Boom! Pisaste una mina · Perdiste'
                  : '¡Boom! ${gente[p].nombre} pisó una mina y perdió';
              return;
            }

            // Casilla segura: revela en cascada si tiene 0 minas alrededor
            final pendientes = [i];
            int reveladas = 0;
            while (pendientes.isNotEmpty) {
              final c = pendientes.removeLast();
              if (!vistas.add(c)) continue;
              reveladas++;
              if (!vecinos(c).any(minas.contains)) {
                pendientes.addAll(vecinos(c));
              }
            }
            puntos[p] += reveladas;

            // Victoria si ya se despejaron todas las casillas seguras
            if (vistas.length >= totalCasillas - minas.length) {
              vistas.addAll(minas);
              resultado = gente.length == 1
                  ? '¡Victoria! Despejaste todo el campo'
                  : '¡Campo despejado! Ganó ${gente[p].nombre}';
            } else {
              avanzar();
            }
          },
        ),
      );
    }
    return r;
  }
}

enum ModoLoteria { tablaLlena, linea, cuatroEsquinas, centro }

class Loteria extends Mesa {
  @override
  String get id => 'loteria';
  @override
  String get nombre => 'Lotería';
  @override
  String get reglas =>
      'Las cartas salen automáticamente cada 10 segundos. Pon un frijol en tu tabla de 4 × 4 cuando reconozcas la carta. Gana quien llene las 16 casillas (Tabla Llena) y grite ¡Lotería!';

  final ModoLoteria modo = ModoLoteria.tablaLlena;

  final figuras =
      'Gallo|Diablito|Dama|Catrín|Paraguas|Sirena|Escalera|Botella|Barril|Árbol|Melón|Valiente|Gorrito|Muerte|Pera|Bandera|Bandolón|Violoncello|Garza|Pájaro|Mano|Bota|Luna|Cotorro|Borracho|Negrito|Corazón|Sandía|Tambor|Camarón|Jaras|Músico|Araña|Soldado|Estrella|Cazo|Mundo|Apache|Nopal|Alacrán|Rosa|Calavera|Campana|Cantarito|Venado|Sol|Corona|Chalupa|Pino|Pescado|Palma|Maceta|Arpa|Rana'
          .split('|');

  late final mazo = List.generate(figuras.length, (i) => i)..shuffle(azar),
      tablas = [
        for (final _ in gente)
          (List.generate(
            figuras.length,
            (i) => i,
          )..shuffle(azar)).take(16).toList(),
      ],
      marcas = [for (final _ in gente) <int>{}];

  int canto = 0;
  DateTime _ultimoCanto = DateTime.now();

  @override
  void preparar() {
    tablas.length;
    _ultimoCanto = DateTime.now();
  }

  @override
  List<String> get mesa => ['Carta ${canto + 1}', figuras[mazo[canto]]];

  @override
  List<String> mano(int p) => [
    for (final n in tablas[p])
      '${marcas[p].contains(n) ? '✓ ' : ''}${figuras[n]}',
  ];

  @override
  Map<String, dynamic> estadoPublico() => {
    ...super.estadoPublico(),
    'canto': canto + 1,
    'totalCartas': figuras.length,
    'cartaActual': figuras[mazo[canto]],
    'numeroActual': mazo[canto] + 1,
  };

  bool _cumplePatron(int p) {
    final h = tablas[p];
    final salidas = mazo.take(canto + 1).toSet();
    final validas = marcas[p].intersection(salidas);

    return switch (modo) {
      ModoLoteria.tablaLlena => validas.containsAll(h),
      ModoLoteria.cuatroEsquinas => validas.containsAll([
        h[0],
        h[3],
        h[12],
        h[15],
      ]),
      ModoLoteria.centro => validas.containsAll([h[5], h[6], h[9], h[10]]),
      ModoLoteria.linea => [
        for (int i = 0; i < 4; i++) [for (int k = 0; k < 4; k++) h[i * 4 + k]],
        for (int i = 0; i < 4; i++) [for (int k = 0; k < 4; k++) h[i + k * 4]],
        [h[0], h[5], h[10], h[15]],
        [h[3], h[6], h[9], h[12]],
      ].any(validas.containsAll),
    };
  }

  @override
  Map<String, dynamic> estadoPrivado(String jugadorId) {
    final p = gente.indexWhere((j) => j.id == jugadorId);
    return {
      ...estadoPublico(),
      'mano': mano(p),
      'opciones': terminado ? <String>[] : const ['Jugar'],
    };
  }

  @override
  ResultadoAccion manejarAccion(String jugadorId, Map<String, dynamic> datos) {
    final p = gente.indexWhere((j) => j.id == jugadorId);
    if (p < 0 || terminado) {
      return const ResultadoAccion.error('La partida ya terminó.');
    }
    final op = datos['opcion'];
    if (op is! int) {
      return const ResultadoAccion.error('Acción no válida.');
    }

    // 0..15: Poner o quitar frijol manualmente en la casilla
    if (op >= 0 && op < 16) {
      final cartaId = tablas[p][op];
      if (!marcas[p].remove(cartaId)) {
        marcas[p].add(cartaId);
      }
      puntos[p] = marcas[p].length;
      revision++;
      return const ResultadoAccion.ok();
    }

    // 16: Reclamar ¡Lotería! (validación contra cartas que ya salieron)
    if (op == 16) {
      if (_cumplePatron(p)) {
        puntos[p] = 16;
        resultado = '¡Lotería! Ganó ${gente[p].nombre}';
      } else {
        mensaje = 'Falsa Lotería de ${gente[p].nombre} · El juego continúa';
      }
      revision++;
      return const ResultadoAccion.ok();
    }

    // 17: Avance automático de carta cada 10 segundos
    if (op == 17) {
      if (DateTime.now().difference(_ultimoCanto).inSeconds < 9) {
        return const ResultadoAccion.ok();
      }
      if (canto + 1 < mazo.length) {
        canto++;
        _ultimoCanto = DateTime.now();
        mensaje = '';
      } else {
        resultado = 'Se agotaron las 54 cartas · Empate';
      }
      revision++;
      return const ResultadoAccion.ok();
    }

    return const ResultadoAccion.error('Acción desconocida.');
  }

  @override
  List<Movimiento> opciones(int p) => const [];
}

class Parchis extends Mesa {
  @override
  String get id => 'parchis';
  @override
  String get nombre => 'Parchís';
  @override
  int get maxJugadores => 4;
  @override
  String get reglas =>
      'Lleva cuatro fichas a meta con tirada exacta. Tiras dos dados y eliges cuál mover primero. Sales de casa con un 5 (o sumando 5). Dobles repiten turno. Captura: +20. Meta: +10.';

  late final fichas = [for (final _ in gente) List.filled(4, -1)];
  final podio = <int>[];
  int dado1 = 0, dado2 = 0;
  int ultimoDado1 = 1, ultimoDado2 = 1;
  final dadosRestantes = <int>[];
  int premio = 0, dobles = 0;
  int? ultima;

  @override
  void preparar() {
    fichas.length;
  }

  int sector(int p) => gente.length == 2 ? p * 2 : p;
  int casilla(int p, int n) => (sector(p) * 17 + n) % 68;
  String lugar(int p, int n) => n < 0
      ? 'Casa'
      : n == 71
      ? 'Meta'
      : n >= 64
      ? 'Pasillo ${n - 63}'
      : 'Casilla ${(casilla(p, n) + 4) % 68 + 1}';

  List<(int, int)> ocupantes(int c) => [
    for (final (q, h) in fichas.indexed)
      for (final (k, n) in h.indexed)
        if (n >= 0 && n < 64 && casilla(q, n) == c) (q, k),
  ];

  @override
  List<String> get mesa => [
    for (final (p, h) in fichas.indexed)
      '${gente[p].nombre} · ${h.map((v) => lugar(p, v)).join(' / ')}',
    'Dado · $ultimoDado1+$ultimoDado2',
  ];

  @override
  List<String> mano(int p) => [
    for (final (i, v) in fichas[p].indexed) 'Ficha ${i + 1} · ${lugar(p, v)}',
  ];

  @override
  Map<String, dynamic> estadoPublico() => {
    ...super.estadoPublico(),
    'dados': [ultimoDado1, ultimoDado2],
    'dadosRestantes': [...dadosRestantes],
    'premio': premio,
    'podio': [for (final idx in podio) gente[idx].nombre],
    'sectores': [for (int p = 0; p < gente.length; p++) sector(p)],
    'fichas': [
      for (final h in fichas) [...h],
    ],
  };

  void _avanzarActivo() {
    for (int i = 0; i < gente.length; i++) {
      avanzar();
      if (!podio.contains(turno)) break;
    }
  }

  void cerrar() {
    premio = 0;
    dadosRestantes.clear();
    final esDoble = dado1 != 0 && dado1 == dado2;
    if (!esDoble || podio.contains(turno)) {
      _avanzarActivo();
      dobles = 0;
      ultima = null;
    }
    dado1 = 0;
    dado2 = 0;
  }

  void _aplicarMovimiento(int p, int i, int v, int d) {
    final h = fichas[p];
    final alli = d < 64 ? ocupantes(casilla(p, d)) : <(int, int)>[];
    final segura = [0, 7, 12].contains(casilla(p, d) % 17);
    final rival = alli.where((c) => c.$1 != p).lastOrNull;
    premio = 0;
    if (rival != null && (!segura || (v < 0 && alli.length == 2))) {
      fichas[rival.$1][rival.$2] = -1;
      premio = 20;
      mensaje = '$actual comió una ficha de ${gente[rival.$1].nombre} (+20)';
    }
    h[i] = d;
    ultima = i;
    if (d == 71) {
      premio = 10;
      puntos[p]++;
    }
    if (puntos[p] == 4) {
      if (!podio.contains(p)) podio.add(p);
      final metaGanadores = gente.length > 1 ? gente.length - 1 : 1;
      if (podio.length >= metaGanadores) {
        for (int q = 0; q < gente.length; q++) {
          if (!podio.contains(q)) podio.add(q);
        }
        resultado = '¡${gente[podio.first].nombre} ganó la partida!';
      } else {
        mensaje = '¡${gente[p].nombre} aseguró el ${podio.length}.º lugar!';
        cerrar();
      }
    } else if (premio == 0 && dadosRestantes.isEmpty) {
      cerrar();
    }
  }

  bool _bloqueado(int p, int v, int d) {
    final h = fichas[p];
    for (int k = v + 1; k <= d; k++) {
      final ocup = k < 64
          ? ocupantes(casilla(p, k)).length
          : h.where((n) => n == k).length;
      if (k != 71 && ocup >= 2 && !(v < 0 && k == 0)) return true;
    }
    return false;
  }

  @override
  List<Movimiento> opciones(int p) {
    if (dadosRestantes.isEmpty && premio == 0) {
      return [
        mover('Tirar el dado', () {
          dado1 = azar.nextInt(6) + 1;
          dado2 = azar.nextInt(6) + 1;
          ultimoDado1 = dado1;
          ultimoDado2 = dado2;
          if (dado1 == dado2) dobles++;
          mensaje = '$actual sacó $dado1 y $dado2';
          if (dobles == 3) {
            if (ultima != null &&
                fichas[p][ultima!] >= 0 &&
                fichas[p][ultima!] < 64) {
              fichas[p][ultima!] = -1;
            }
            dado1 = 1;
            dado2 = 2;
            cerrar();
            return;
          }
          dadosRestantes
            ..clear()
            ..addAll([dado1, dado2]);
        }),
      ];
    }

    final h = fichas[p];
    final movs = <Movimiento>[];

    if (premio > 0) {
      final pasos = premio;
      for (final (i, v) in h.indexed) {
        if (v < 0 || v == 71) continue;
        final d = v + pasos;
        if (d > 71 || _bloqueado(p, v, d)) continue;
        movs.add(
          mover('Ficha ${i + 1} (+$pasos) → ${lugar(p, d)}', () {
            _aplicarMovimiento(p, i, v, d);
          }),
        );
      }
      return movs.isEmpty
          ? [
              mover('Sin movimiento · continuar', () {
                premio = 0;
                if (dadosRestantes.isEmpty) cerrar();
              }),
            ]
          : movs;
    }

    final salida = ocupantes(casilla(p, 0));
    final hayEspacioSalida = salida.length < 2 || salida.any((v) => v.$1 != p);

    if (dadosRestantes.contains(5) && h.contains(-1) && hayEspacioSalida) {
      for (final (i, v) in h.indexed) {
        if (v >= 0) continue;
        movs.add(
          mover('Ficha ${i + 1} (5) → ${lugar(p, 0)}', () {
            dadosRestantes.remove(5);
            _aplicarMovimiento(p, i, -1, 0);
          }),
        );
      }
    } else if (dadosRestantes.length == 2 &&
        dadosRestantes[0] + dadosRestantes[1] == 5 &&
        h.contains(-1) &&
        hayEspacioSalida) {
      for (final (i, v) in h.indexed) {
        if (v >= 0) continue;
        movs.add(
          mover('Ficha ${i + 1} (5) → ${lugar(p, 0)}', () {
            dadosRestantes.clear();
            _aplicarMovimiento(p, i, -1, 0);
          }),
        );
      }
    }

    for (final val in dadosRestantes.toSet()) {
      for (final (i, v) in h.indexed) {
        if (v < 0 || v == 71) continue;
        final d = v + val;
        if (d > 71 || _bloqueado(p, v, d)) continue;
        movs.add(
          mover('Ficha ${i + 1} ($val) → ${lugar(p, d)}', () {
            dadosRestantes.remove(val);
            _aplicarMovimiento(p, i, v, d);
          }),
        );
      }
    }

    return movs.isEmpty
        ? [
            mover('Sin movimiento · continuar', () {
              dadosRestantes.clear();
              cerrar();
            }),
          ]
        : movs;
  }
}