import '../jugador.dart';
import '../juego_base.dart';

/// Juego mínimo para probar que TODA la tubería funciona en tiempo real:
/// gana el primero que llegue a [meta] toques. Bórralo cuando ya tengas juegos reales.
class JuegoPrueba extends JuegoBase {
  static const meta = 20;

  final Map<String, int> _toques = {};
  final Map<String, String> _nombres = {};
  String? _ganador;

  @override
  String get id => 'prueba';
  @override
  String get nombre => 'Carrera de toques (prueba)';
  @override
  int get minJugadores => 1;
  @override
  int get maxJugadores => 6;
  @override
  bool get terminado => _ganador != null;

  @override
  void iniciar(List<Jugador> jugadores) {
    _toques.clear();
    _nombres.clear();
    _ganador = null;
    for (final j in jugadores) {
      _toques[j.id] = 0;
      _nombres[j.id] = j.nombre;
    }
  }

  @override
  ResultadoAccion manejarAccion(String jugadorId, Map<String, dynamic> datos) {
    if (terminado) return const ResultadoAccion.error('La partida ya terminó');
    if (!_toques.containsKey(jugadorId)) {
      return const ResultadoAccion.error('No estás en esta partida');
    }
    if (datos['jugada'] != 'tap') {
      return const ResultadoAccion.error('Jugada desconocida');
    }
    final n = _toques[jugadorId]! + 1;
    _toques[jugadorId] = n;
    if (n >= meta) _ganador = jugadorId;
    return const ResultadoAccion.ok();
  }

  @override
  Map<String, dynamic> estadoPublico() => {
    'meta': meta,
    'marcador': [
      for (final e in _toques.entries)
        {'id': e.key, 'nombre': _nombres[e.key], 'toques': e.value},
    ],
    'terminado': terminado,
    'ganador': _ganador == null ? null : _nombres[_ganador],
  };

  @override
  Map<String, dynamic> estadoPrivado(String jugadorId) => {
    'toques': _toques[jugadorId] ?? 0,
    'meta': meta,
    'terminado': terminado,
    'gane': _ganador == jugadorId,
  };
}
