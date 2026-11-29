import 'package:playus_shared/playus_shared.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Una conexión WebSocket abierta (la TV o un teléfono).
class Conexion {
  final WebSocketChannel canal;
  Sala? sala;
  String? jugadorId; // null = es la TV

  Conexion(this.canal);

  void enviar(Mensaje m) {
    try {
      canal.sink.add(m.codificar());
    } catch (_) {
      // la conexión ya se cerró; _alCerrar se encarga
    }
  }
}

class Sala {
  final String codigo;
  Conexion? tv;
  final Map<String, Jugador> jugadores = {}; // conserva el orden de llegada
  final Map<String, Conexion> conexiones = {};
  final credenciales = <String, String>{};
  String? anfitrionId;
  String? juegoId;
  JuegoBase? juego;

  static const permitirAnfitrionSolo = bool.fromEnvironment(
    'PLAYUS_ANFITRION_SOLO',
    defaultValue: true,
  );
  Jugador? rival;
  Sala(this.codigo);

  bool get enPartida => juego != null;

  Map<String, dynamic> lobbyJson() => {
    'codigo': codigo,
    'permitirAnfitrionSolo': permitirAnfitrionSolo,
    'jugadores': jugadores.values.map((j) => j.toJson()).toList(),
    'anfitrionId': anfitrionId,
    'juegoId': juegoId,
    'enPartida': enPartida,
    'juegos': [for (final fabrica in catalogoJuegos.values) _meta(fabrica())],
  };

  Map<String, dynamic> _meta(JuegoBase g) => {
    'id': g.id,
    'nombre': g.nombre,
    'min': g.minJugadores,
    'max': g.maxJugadores,
  };

  void difundirLobby() {
    final m = Mensaje(Tipos.lobby, lobbyJson());
    tv?.enviar(m);
    for (final c in conexiones.values) {
      c.enviar(m);
    }
  }

  void difundirEstado() {
    final g = juego;
    if (g == null) return;
    tv?.enviar(
      Mensaje(Tipos.estadoPublico, {
        'juego': g.id,
        'estado': g.estadoPublico(),
      }),
    );
    for (final id in conexiones.keys) {
      enviarEstadoA(id);
    }
  }

  void enviarEstadoA(String jugadorId) {
    final g = juego;
    if (g == null) return;
    conexiones[jugadorId]?.enviar(
      Mensaje(Tipos.estadoPrivado, {
        'juego': g.id,
        'estado': g.estadoPrivado(jugadorId),
      }),
    );
  }

  void quitarJugador(String id) {
    credenciales.remove(id);
    jugadores.remove(id);
    conexiones.remove(id);
    if (anfitrionId == id) {
      anfitrionId = jugadores.isEmpty ? null : jugadores.keys.first;
    }
  }
}
