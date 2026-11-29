import 'dart:math';

import '../juego_base.dart';
import '../jugador.dart';

typedef Movimiento = ({String texto, void Function() aplicar});
Movimiento mover(String texto, void Function() aplicar) =>
    (texto: texto, aplicar: aplicar);

abstract class Mesa extends JuegoBase {
  final azar = Random.secure();
  late List<Jugador> gente;
  late List<int> puntos;
  int turno = 0, revision = 0;
  String mensaje = '', resultado = '';
  @override
  bool get terminado => resultado.isNotEmpty;
  @override
  int get minJugadores => 2;
  @override
  int get maxJugadores => 6;
  String get reglas;
  String get actual => gente[turno].nombre;
  void preparar();
  List<Movimiento> opciones(int p);
  List<String> get mesa;
  int get columnas => 0;
  List<String> mano(int p) => [];
  void avanzar([int pasos = 1]) => turno = (turno + pasos) % gente.length;
  List<int> baraja() => List.generate(52, (i) => i)..shuffle(azar);
  int valor(int c) => c % 13 + 1;
  String carta(int c) =>
      '${['A', '2', '3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K'][c % 13]}${['♣', '♦', '♥', '♠'][c ~/ 13]}';
  void premiar(String unidad) {
    final mayor = puntos.reduce(max);
    resultado =
        '${[for (final (i, j) in gente.indexed)
          if (puntos[i] == mayor) j.nombre].join(' y ')} · $mayor $unidad';
  }

  @override
  void iniciar(List<Jugador> jugadores) {
    gente = List.unmodifiable(jugadores);
    puntos = List.filled(gente.length, 0);
    preparar();
  }

  @override
  ResultadoAccion manejarAccion(String jugadorId, Map<String, dynamic> datos) {
    if (terminado ||
        gente[turno].id != jugadorId ||
        datos['revision'] != revision) {
      return const ResultadoAccion.error('La mesa cambió. Revisa el turno.');
    }
    final moves = opciones(turno), i = datos['opcion'];
    if (i is! int || i < 0 || i >= moves.length) {
      return const ResultadoAccion.error('Jugada no disponible.');
    }
    final mov = moves[i];
    mensaje = '$actual · ${mov.texto}';
    mov.aplicar();
    revision++;
    return const ResultadoAccion.ok();
  }

  @override
  Map<String, dynamic> estadoPublico() => {
    'nombre': nombre,
    'reglas': reglas,
    'turno': actual,
    'revision': revision,
    'mesa': mesa,
    'columnas': columnas,
    'mensaje': mensaje,
    'resultado': resultado,
    'marcador': [
      for (final (i, j) in gente.indexed)
        {'nombre': j.nombre, 'avatar': j.avatar, 'puntos': puntos[i]},
    ],
  };
  @override
  Map<String, dynamic> estadoPrivado(String jugadorId) {
    final p = gente.indexWhere((j) => j.id == jugadorId);
    return {
      ...estadoPublico(),
      'mano': mano(p),
      'opciones': p == turno && !terminado
          ? [for (final m in opciones(p)) m.texto]
          : <String>[],
    };
  }
}
