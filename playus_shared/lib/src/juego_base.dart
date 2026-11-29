import 'jugador.dart';

class ResultadoAccion {
  final bool ok;
  final String? error;

  const ResultadoAccion.ok()
      : ok = true,
        error = null;

  const ResultadoAccion.error(this.error) : ok = false;
}

/// Contrato que cumple CADA juego (Poker, Uno, Parchís, etc.).
/// Es lógica pura de Dart: no sabe nada de WebSockets ni de Flutter,
/// así que se puede probar con `dart test`.
abstract class JuegoBase {
  String get id;
  String get nombre;
  int get minJugadores;
  int get maxJugadores;
  bool get terminado;

  /// Prepara una partida nueva con estos jugadores.
  void iniciar(List<Jugador> jugadores);

  /// Valida y aplica una jugada. El servidor es la autoridad.
  ResultadoAccion manejarAccion(String jugadorId, Map<String, dynamic> datos);

  /// Lo que ve la TV (mesa, turnos, marcadores). Nunca cartas ocultas.
  Map<String, dynamic> estadoPublico();

  /// Lo que ve UN teléfono (su mano, si es su turno, etc.).
  Map<String, dynamic> estadoPrivado(String jugadorId);
}
