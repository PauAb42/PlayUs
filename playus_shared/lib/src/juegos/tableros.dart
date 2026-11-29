import '../juego_base.dart';
import 'mesa.dart';

class Minas extends Mesa {
  @override
  String get id => 'minas';
  @override
  String get nombre => 'Buscaminas competitivo';
  @override
  String get reglas =>
      'Banderas: encuentra minas en un campo de 16 × 16. Capturar una mina suma un punto y conserva el turno. Gana quien asegura la mayoría; con más de dos, vence la puntuación mayor.';
  final minas = <int>{}, vistas = <int>{};
  late final bomba = List.filled(gente.length, true);
  static const lado = 16;
  Iterable<int> vecinos(int c) sync* {
    for (int dy = -1; dy <= 1; dy++) {
      for (int dx = -1; dx <= 1; dx++) {
        final x = c % lado + dx, y = c ~/ lado + dy;
        if ((dx != 0 || dy != 0) && x >= 0 && x < lado && y >= 0 && y < lado)
          yield y * lado + x;
      }
    }
  }

  @override
  void preparar() {
    minas.addAll((List.generate(256, (i) => i)..shuffle(azar)).take(51));
  }

  @override
  int get columnas => lado;
  @override
  List<String> get mesa => [
    for (int i = 0; i < 256; i++)
      !vistas.contains(i)
          ? '·'
          : minas.contains(i)
          ? '⚑'
          : '${vecinos(i).where(minas.contains).length}',
  ];
  bool bombardear = false;
  @override
  List<Movimiento> opciones(int p) {
    final r = <Movimiento>[];
    for (int i = 0; i < 256; i++) {
      if (vistas.contains(i) && !bombardear) continue;
      r.add(
        mover(
          'Revelar ${String.fromCharCode(65 + i % lado)}${1 + i ~/ lado}',
          () {
            final pendientes = [i];
            if (bombardear) {
              bomba[p] = false;
              for (int y = 0; y < 16; y++) {
                for (int x = 0; x < 16; x++) {
                  if ((x - i % 16).abs() <= 2 && (y - i ~/ 16).abs() <= 2)
                    pendientes.add(y * 16 + x);
                }
              }
            }
            bombardear = false;
            int capturas = 0;
            while (pendientes.isNotEmpty) {
              final c = pendientes.removeLast();
              if (!vistas.add(c)) continue;
              if (minas.contains(c)) {
                capturas++;
              } else if (!vecinos(c).any(minas.contains)) {
                pendientes.addAll(vecinos(c));
              }
            }
            puntos[p] += capturas;
            if (puntos[p] >= 26 || minas.every(vistas.contains)) {
              premiar('banderas');
            } else if (capturas == 0) {
              avanzar();
            }
          },
        ),
      );
    }
    if (bomba[p] && puntos.any((v) => v > puntos[p]))
      r.add(
        mover(bombardear ? 'Cancelar bomba' : 'Usar bomba 5 × 5', () {
          bombardear = !bombardear;
        }),
      );
    return r;
  }
}

class Loteria extends Mesa {
  @override
  String get id => 'loteria';
  @override
  String get nombre => 'Lotería';
  @override
  String get reglas =>
      'Revisa tu tabla de 4 × 4 en cada canto. Marca la figura si la tienes. La primera fila, columna o diagonal completa gana.';
  final figuras = 'Gallo|Diablito|Dama|Catrín|Paraguas|Sirena|Escalera|Botella|Barril|Árbol|Melón|Valiente|Gorrito|Muerte|Pera|Bandera|Bandolón|Violoncello|Garza|Pájaro|Mano|Bota|Luna|Cotorro|Borracho|Negrito|Corazón|Sandía|Tambor|Camarón|Jaras|Músico|Araña|Soldado|Estrella|Cazo|Mundo|Apache|Nopal|Alacrán|Rosa|Calavera|Campana|Cantarito|Venado|Sol|Corona|Chalupa|Pino|Pescado|Palma|Maceta|Arpa|Rana'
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
  @override
  void preparar() {
    tablas.length;
  }

  @override
  List<String> get mesa => ['Carta ${canto + 1}', figuras[mazo[canto]]];
  @override
  List<String> mano(int p) => [
    for (final n in tablas[p])
      '${marcas[p].contains(n) ? '✓ ' : ''}${figuras[n]}',
  ];
  bool lineaCon(int p, int n) {
    final nueva = marcas[p].add(n);
    final gana = linea(p);
    if (nueva) marcas[p].remove(n);
    return gana;
  }

  bool linea(int p) {
    final h = tablas[p], m = marcas[p];
    return [
      for (int i = 0; i < 4; i++) [for (int k = 0; k < 4; k++) h[i * 4 + k]],
      for (int i = 0; i < 4; i++) [for (int k = 0; k < 4; k++) h[i + k * 4]],
      [h[0], h[5], h[10], h[15]],
      [h[3], h[6], h[9], h[12]],
    ].any(m.containsAll);
  }

  // Cada teléfono responde una vez al mismo canto. El número de canto
  // identifica la acción incluso si otro jugador marcó mientras tanto.
  final revisaron = <int>{};
  @override
  Map<String, dynamic> estadoPrivado(String jugadorId) {
    final p = gente.indexWhere((j) => j.id == jugadorId);
    return {
      ...estadoPublico(),
      'revision': canto,
      'mano': mano(p),
      'opciones': terminado || revisaron.contains(p)
          ? <String>[]
          : opciones(p).map((m) => m.texto).toList(),
    };
  }

  @override
  ResultadoAccion manejarAccion(String jugadorId, Map<String, dynamic> datos) {
    final p = gente.indexWhere((j) => j.id == jugadorId);
    if (p < 0 ||
        terminado ||
        revisaron.contains(p) ||
        datos['revision'] != canto ||
        datos['opcion'] != 0) {
      return const ResultadoAccion.error('Ese canto ya fue atendido.');
    }
    opciones(p).single.aplicar();
    revision++;
    return const ResultadoAccion.ok();
  }

  @override
  List<Movimiento> opciones(int p) {
    final n = mazo[canto], tiene = tablas[p].contains(n);
    return [
      mover(
        tiene
            ? (lineaCon(p, n) ? 'Cantar ¡Lotería!' : 'Marcar ${figuras[n]}')
            : 'Ya revisé mi tabla',
        () {
          revisaron.add(p);
          if (tiene) {
            marcas[p].add(n);
            puntos[p]++;
            if (linea(p)) {
              resultado = '¡Lotería! ${gente[p].nombre}';
              return;
            }
          }
          if (revisaron.length == gente.length) {
            revisaron.clear();
            canto++;
          }
          turno = List.generate(
            gente.length,
            (i) => i,
          ).firstWhere((i) => !revisaron.contains(i));
        },
      ),
    ];
  }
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
      'Lleva cuatro fichas a meta con tirada exacta. Salir con cinco es obligatorio si hay sitio. Seis repite (siete pasos si todas salieron); tres seises mandan la última ficha a casa salvo en el pasillo. Captura: avanza 20. Meta: avanza 10. Dos fichas forman barrera.';
  late final fichas = [for (final _ in gente) List.filled(4, -1)];
  int dado = 0, premio = 0, seises = 0;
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
    if (dado != 0) 'Dado · $dado',
  ];
  @override
  List<String> mano(int p) => [
    for (final (i, v) in fichas[p].indexed) 'Ficha ${i + 1} · ${lugar(p, v)}',
  ];
  @override
  Map<String, dynamic> estadoPublico() => {
    ...super.estadoPublico(),
    'sectores': [for (int p = 0; p < gente.length; p++) sector(p)],
    'fichas': [
      for (final h in fichas) [...h],
    ],
  };
  void cerrar() {
    premio = 0;
    if (dado != 6) {
      avanzar();
      seises = 0;
      ultima = null;
    }
    dado = 0;
  }

  @override
  List<Movimiento> opciones(int p) {
    if (dado == 0)
      return [
        mover('Tirar el dado', () {
          dado = azar.nextInt(6) + 1;
          if (dado == 6) seises++;
          mensaje = '$actual sacó $dado';
          if (seises == 3) {
            if (ultima != null &&
                fichas[p][ultima!] >= 0 &&
                fichas[p][ultima!] < 64)
              fichas[p][ultima!] = -1;
            dado = 1;
            cerrar();
          }
        }),
      ];
    final h = fichas[p],
        pasos = premio != 0
            ? premio
            : dado == 6 && !h.contains(-1)
            ? 7
            : dado;
    final salida = ocupantes(casilla(p, 0));
    final debeSalir =
        premio == 0 &&
        dado == 5 &&
        h.contains(-1) &&
        (salida.length < 2 || salida.any((v) => v.$1 != p));
    final normales = <Movimiento>[], abrir = <Movimiento>[];
    for (final (i, v) in h.indexed) {
      if (v == 71 || debeSalir != (v < 0)) continue;
      final d = v < 0 ? 0 : v + pasos;
      if (d > 71) continue;
      bool bloqueado = false;
      for (int k = v + 1; k <= d; k++) {
        final ocup = k < 64
            ? ocupantes(casilla(p, k)).length
            : h.where((n) => n == k).length;
        if (k != 71 && ocup >= 2 && !(v < 0 && k == 0)) bloqueado = true;
      }
      if (bloqueado) continue;
      final mov = mover('Ficha ${i + 1} → ${lugar(p, d)}', () {
        final alli = d < 64 ? ocupantes(casilla(p, d)) : <(int, int)>[];
        final segura = [0, 7, 12].contains(casilla(p, d) % 17);
        final rival = alli.where((c) => c.$1 != p).lastOrNull;
        premio = 0;
        if (rival != null && (!segura || v < 0 && alli.length == 2)) {
          fichas[rival.$1][rival.$2] = -1;
          premio = 20;
        }
        h[i] = d;
        ultima = i;
        if (d == 71) {
          premio = 10;
          puntos[p]++;
        }
        if (puntos[p] == 4) {
          resultado = '¡$actual llevó las cuatro fichas a meta!';
        } else if (premio == 0) {
          cerrar();
        }
      });
      normales.add(mov);
      if (v >= 0 && v < 71 && h.where((n) => n == v).length >= 2)
        abrir.add(mov);
    }
    if (premio == 0 && dado == 6 && abrir.isNotEmpty) return abrir;
    return normales.isEmpty
        ? [mover('Sin movimiento · continuar', cerrar)]
        : normales;
  }
}
