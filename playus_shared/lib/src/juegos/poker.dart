import 'dart:math' as math;

import 'mesa.dart';

class Poker extends Mesa {
  @override
  String get id => 'poker';
  @override
  String get nombre => 'Poker Texas Hold’em';
  @override
  int get minJugadores => 2;
  @override
  int get maxJugadores => 6;
  @override
  String get reglas =>
      'Texas Hold’em con ciegas 1/2 y 100 fichas. Recibes 2 cartas privadas y se revelan 5 comunitarias (Flop, Turn y River). Gana la mejor mano de 5 cartas o quien quede solo en el bote.';

  late final mazo = baraja(),
      manos = [
        for (final _ in gente) [mazo.removeLast(), mazo.removeLast()],
      ];
  final comunidad = <int>[], retirados = <int>{}, listos = <int>{};
  late final puestos = List.filled(gente.length, 0);
  int apuesta = 2, bote = 3;
  late int boton, ciegaChica, ciegaGrande;

  int get unidad => comunidad.length < 4 ? 2 : 4;

  String get fase => terminado
      ? 'SHOWDOWN'
      : comunidad.isEmpty
      ? 'PRE-FLOP'
      : comunidad.length == 3
      ? 'FLOP'
      : comunidad.length == 4
      ? 'TURN'
      : 'RIVER';

  @override
  void preparar() {
    manos.length;
    puntos.fillRange(0, puntos.length, 100);
    boton = azar.nextInt(gente.length);
    ciegaChica = (boton + (gente.length == 2 ? 0 : 1)) % gente.length;
    ciegaGrande = (ciegaChica + 1) % gente.length;
    puestos[ciegaChica] = 1;
    puestos[ciegaGrande] = 2;
    puntos[ciegaChica]--;
    puntos[ciegaGrande] -= 2;
    turno = (ciegaGrande + 1) % gente.length;
  }

  @override
  List<String> get mesa => [
    'Bote · $bote',
    ...comunidad.map(carta),
    if (terminado)
      for (final (i, h) in manos.indexed)
        if (!retirados.contains(i))
          '${gente[i].nombre} ·${h.map(carta).join(' ')}',
  ];

  @override
  List<String> mano(int p) => manos[p].map(carta).toList();

  @override
  Map<String, dynamic> estadoPublico() => {
    ...super.estadoPublico(),
    'bote': bote,
    'apuesta': apuesta,
    'fase': fase,
    'boton': boton,
    'comunidad': comunidad.map(carta).toList(),
    'puestos': [...puestos],
    'retirados': retirados.toList(),
    'reveladas': terminado
        ? {
            for (final (i, h) in manos.indexed)
              if (!retirados.contains(i)) '$i': h.map(carta).toList(),
          }
        : <String, List<String>>{},
  };

  static const _nombresMano = [
    'Carta alta',
    'Par',
    'Doble par',
    'Trío',
    'Escalera',
    'Color',
    'Full House',
    'Póker',
    'Escalera de color',
  ];

  int fuerza(List<int> cinco) {
    final frecuencias = <int, int>{};
    for (final c in cinco) {
      final n = valor(c) == 1 ? 14 : valor(c);
      frecuencias[n] = (frecuencias[n] ?? 0) + 1;
    }
    final valores = frecuencias.keys.toList()..sort((a, b) => b.compareTo(a));
    final color = cinco.every((c) => c ~/ 13 == cinco.first ~/ 13);
    int escalera = 0;
    if (valores.length == 5) {
      if (valores.first - valores.last == 4) {
        escalera = valores.first;
      } else if (valores.first == 14 && valores[1] == 5) {
        escalera = 5;
      }
    }
    valores.sort((a, b) {
      final d = frecuencias[b]! - frecuencias[a]!;
      return d == 0 ? b - a : d;
    });
    final grupo = frecuencias[valores.first], segundo = frecuencias[valores[1]];
    final categoria = color && escalera > 0
        ? 8
        : grupo == 4
        ? 7
        : grupo == 3 && segundo == 2
        ? 6
        : color
        ? 5
        : escalera > 0
        ? 4
        : grupo == 3
        ? 3
        : grupo == 2 && segundo == 2
        ? 2
        : grupo == 2
        ? 1
        : 0;
    final orden = categoria == 8 || categoria == 4 ? [escalera] : valores;
    int f = categoria;
    for (int i = 0; i < 5; i++) {
      f = f * 15 + (i < orden.length ? orden[i] : 0);
    }
    return f;
  }

  int mejor(int i) {
    final siete = [...manos[i], ...comunidad];
    int maximo = 0;
    for (int a = 0; a < 7; a++) {
      for (int b = a + 1; b < 7; b++) {
        final f = fuerza([
          for (int k = 0; k < 7; k++)
            if (k != a && k != b) siete[k],
        ]);
        if (f > maximo) maximo = f;
      }
    }
    return maximo;
  }

  String _nombreJugada(int puntaje) {
    final cat = puntaje ~/ (15 * 15 * 15 * 15 * 15);
    return _nombresMano[cat.clamp(0, _nombresMano.length - 1)];
  }

  void siguiente() {
    final vivos = [
      for (int i = 0; i < gente.length; i++)
        if (!retirados.contains(i)) i,
    ];
    final activosConFichas = [
      for (final i in vivos)
        if (puntos[i] > 0) i,
    ];

    final rondaLista = activosConFichas.every(listos.contains);

    // Si solo queda 1 jugador o todos están all-in / terminó el river
    if (vivos.length == 1 ||
        (rondaLista && (comunidad.length == 5 || activosConFichas.length <= 1))) {
      // Si faltan cartas comunitarias por all-in, se revelan todas
      while (vivos.length > 1 && comunidad.length < 5) {
        mazo.removeLast();
        comunidad.add(mazo.removeLast());
      }
      final mejores = vivos.length == 1
          ? vivos
          : (vivos..sort((a, b) => mejor(b).compareTo(mejor(a))))
                .where((i) => mejor(i) == mejor(vivos.first))
                .toList();
      for (final (k, i) in mejores.indexed) {
        puntos[i] +=
            bote ~/ mejores.length + (k < bote % mejores.length ? 1 : 0);
      }
      final jugada = vivos.length == 1
          ? 'por retiro'
          : 'con ${_nombreJugada(mejor(mejores.first))}';
      resultado =
          'Bote de $bote para ${mejores.map((i) => gente[i].nombre).join(' y ')} ($jugada)';
      return;
    }

    if (rondaLista) {
      mazo.removeLast(); // Carta quemada
      final n = comunidad.isEmpty ? 3 : 1;
      for (int k = 0; k < n; k++) {
        comunidad.add(mazo.removeLast());
      }
      apuesta = 0;
      puestos.fillRange(0, puestos.length, 0);
      listos.clear();
      turno = boton;
      do {
        avanzar();
      } while (retirados.contains(turno) || puntos[turno] == 0);
      return;
    }

    do {
      avanzar();
    } while (retirados.contains(turno) ||
        listos.contains(turno) ||
        puntos[turno] == 0);
  }

  @override
  List<Movimiento> opciones(int p) {
    void pagar(int n) {
      final real = math.min(n, puntos[p]);
      puntos[p] -= real;
      bote += real;
      puestos[p] += real;
      if (puestos[p] > apuesta) apuesta = puestos[p];
      listos.add(p);
      siguiente();
    }

    final falta = apuesta - puestos[p];
    final puedeSubir = apuesta < 4 * unidad && puntos[p] > falta + unidad;

    return [
      mover(
        falta <= 0
            ? 'Pasar'
            : falta >= puntos[p]
            ? 'All-in · ${puntos[p]}'
            : 'Igualar · $falta',
        () => pagar(falta),
      ),
      if (puedeSubir)
        mover(
          apuesta == 0 ? 'Apostar · $unidad' : 'Subir a${apuesta + unidad}',
          () {
            apuesta += unidad;
            listos.clear();
            pagar(apuesta - puestos[p]);
          },
        ),
      if (puntos[p] > 0 && falta < puntos[p])
        mover('All-in · ${puntos[p]}', () {
          final nuevoTotal = puestos[p] + puntos[p];
          if (nuevoTotal > apuesta) {
            apuesta = nuevoTotal;
            listos.clear();
          }
          pagar(puntos[p]);
        }),
      mover('Retirarme', () {
        retirados.add(p);
        siguiente();
      }),
    ];
  }
}