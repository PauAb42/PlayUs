import 'dart:convert';

/// Todo mensaje (en ambos sentidos) tiene este formato:
/// { "tipo": "...", "datos": { ... } }
class Mensaje {
  final String tipo;
  final Map<String, dynamic> datos;

  const Mensaje(this.tipo, [this.datos = const {}]);

  String codificar() => jsonEncode({'tipo': tipo, 'datos': datos});

  static Mensaje decodificar(String raw) {
    final m = jsonDecode(raw) as Map<String, dynamic>;
    final datos = (m['datos'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    return Mensaje(m['tipo'] as String, datos);
  }
}

class Tipos {
  // Cliente -> servidor
  static const crearSala = 'crear_sala'; // la TV
  static const unirse = 'unirse'; // un teléfono
  static const elegirJuego = 'elegir_juego'; // anfitrión
  static const iniciar = 'iniciar'; // anfitrión
  static const accion = 'accion'; // cualquier jugada
  static const volverLobby = 'volver_lobby'; // anfitrión
  static const ping = 'ping';

  // Servidor -> cliente
  static const salaCreada = 'sala_creada';
  static const unido = 'unido';
  static const lobby = 'lobby';
  static const estadoPublico = 'estado_publico'; // para la TV
  static const estadoPrivado = 'estado_privado'; // para cada teléfono
  static const error = 'error';
  static const pong = 'pong';
}
