import 'mesa.dart';

class Poker extends Mesa {
  @override
  String get id => 'poker';
  @override
  String get nombre => 'Poker Texas Hold’em';
  @override
  String get reglas =>
      'Hold’em con límite fijo. Ciegas 1/2 y 100 fichas por persona. Apuestas de 2 antes y después del flop, de 4 en turn y river. Hasta cuatro apuestas por calle.';
  late final mazo = baraja(),
      manos = [
        for (final _ in gente) [mazo.removeLast(), mazo.removeLast()],
      ];
  final comunidad = <int>[], retirados = <int>{}, listos = <int>{};
  late final puestos = List.filled(gente.length, 0);
  int apuesta = 2, bote = 3;
  late int boton;
  int get unidad => comunidad.length < 4 ? 2 : 4;
  @override
  void preparar() {
    manos.length;
    puntos.fillRange(0, puntos.length, 100);
    boton = azar.nextInt(gente.length);
    final chica = (boton + (gente.length == 2 ? 0 : 1)) % gente.length,
        grande = (chica + 1) % gente.length;
    puestos[chica] = 1;
    puestos[grande] = 2;
    puntos[chica]--;
    puntos[grande] -= 2;
    turno = (grande + 1) % gente.length;
  }

  @override
  List<String> get mesa => [
    'Bote · $bote',
    ...comunidad.map(carta),
    if (terminado)
      for (final (i, h) in manos.indexed)
        if (!retirados.contains(i))
          '${gente[i].nombre} · ${h.map(carta).join(' ')}',
  ];
  @override
  List<String> mano(int p) => manos[p].map(carta).toList();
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
      } else if (valores.first == 14 && valores[1] == 5)
        escalera = 5;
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

  void siguiente() {
    final vivos = [
      for (int i = 0; i < gente.length; i++)
        if (!retirados.contains(i)) i,
    ];
    if (vivos.length == 1 ||
        (listos.containsAll(vivos) && comunidad.length == 5)) {
      final mejores = vivos.length == 1
          ? vivos
          : (vivos..sort((a, b) => mejor(b).compareTo(mejor(a))))
                .where((i) => mejor(i) == mejor(vivos.first))
                .toList();
      for (final (k, i) in mejores.indexed) {
        puntos[i] +=
            bote ~/ mejores.length + (k < bote % mejores.length ? 1 : 0);
      }
      resultado =
          'Bote de $bote para ${mejores.map((i) => gente[i].nombre).join(' y ')}';
      return;
    }
    if (listos.containsAll(vivos)) {
      mazo.removeLast(); // Carta quemada antes de cada calle.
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
      } while (retirados.contains(turno));
      return;
    }
    do {
      avanzar();
    } while (retirados.contains(turno) || listos.contains(turno));
  }

  @override
  List<Movimiento> opciones(int p) {
    void pagar(int n) {
      puntos[p] -= n;
      bote += n;
      puestos[p] += n;
      listos.add(p);
      siguiente();
    }

    return [
      mover(
        apuesta == puestos[p] ? 'Pasar' : 'Igualar · ${apuesta - puestos[p]}',
        () => pagar(apuesta - puestos[p]),
      ),
      if (apuesta < 4 * unidad)
        mover(
          apuesta == 0 ? 'Apostar · $unidad' : 'Subir a ${apuesta + unidad}',
          () {
            apuesta += unidad;
            listos.clear();
            pagar(apuesta - puestos[p]);
          },
        ),
      mover('Retirarme', () {
        retirados.add(p);
        siguiente();
      }),
    ];
  }
}
