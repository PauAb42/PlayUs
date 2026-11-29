import 'dart:io';
import 'dart:math';

import 'package:playus_shared/playus_shared.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'sala.dart';

class Servidor {
  static const maxJugadoresSala = 6;

  final Duration pausaRival;
  Servidor({this.pausaRival = const Duration(milliseconds: 450)});
  final Map<String, Sala> _salas = {};
  final Random _rng = Random.secure();

  Future<HttpServer> iniciar({int puerto = 8080}) async {
    final handler = webSocketHandler((WebSocketChannel canal, String? _) {
      final c = Conexion(canal);
      canal.stream.listen(
        (raw) => _alRecibir(c, raw as String),
        onDone: () => _alCerrar(c),
        onError: (_) => _alCerrar(c),
      );
    }, pingInterval: const Duration(seconds: 15));

    final listener = await io.serve(handler, InternetAddress.anyIPv4, puerto);
    print('PlayUs server escuchando en el puerto ${listener.port}');
    for (final ni in await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    )) {
      for (final a in ni.addresses) {
        print('  ws://${a.address}:${listener.port}');
      }
    }
    return listener;
  }

  // ---------------------------------------------------------------- mensajes

  void _alRecibir(Conexion c, String raw) {
    final Mensaje m;
    try {
      m = Mensaje.decodificar(raw);
    } catch (_) {
      _error(c, 'Mensaje inválido');
      return;
    }
    try {
      _despachar(c, m);
    } catch (e) {
      _error(c, 'Error del servidor: $e');
    }
  }

  void _despachar(Conexion c, Mensaje m) {
    switch (m.tipo) {
      case Tipos.crearSala:
        if (c.sala != null) return _error(c, 'Ya estás en una sala');
        _crearSala(c);
        return;
      case Tipos.unirse:
        if (c.sala != null) return _error(c, 'Ya estás en una sala');
        _unirse(c, m);
        return;
      case Tipos.ping:
        c.enviar(const Mensaje(Tipos.pong));
        return;
    }

    final sala = c.sala;
    if (sala == null) {
      _error(c, 'No estás en una sala');
      return;
    }
    final esAnfitrion = c.jugadorId != null && c.jugadorId == sala.anfitrionId;

    switch (m.tipo) {
      case Tipos.elegirJuego:
        if (!esAnfitrion && !(sala.tv == c && sala.jugadores.isEmpty)) {
          return _error(c, 'El anfitrión elige el juego');
        }
        if (sala.enPartida) return _error(c, 'Ya hay una partida en curso');
        final id = m.datos['juego'] as String?;
        if (id == null || !catalogoJuegos.containsKey(id)) {
          return _error(c, 'Ese juego no existe');
        }
        sala.juegoId = id;
        sala.difundirLobby();

      case Tipos.iniciar:
        if (!esAnfitrion) return _error(c, 'Solo el anfitrión puede iniciar');
        if (sala.enPartida) return _error(c, 'Ya hay una partida en curso');
        final id = sala.juegoId;
        if (id == null) return _error(c, 'Primero elige un juego');
        final juego = catalogoJuegos[id]!();
        final lista = sala.jugadores.values.where((j) => j.conectado).toList();
        sala.rival = null;
        if (Sala.permitirAnfitrionSolo &&
            lista.length == 1 &&
            juego.minJugadores == 2) {
          final rival = Jugador(
            id: 'auto',
            nombre: lista.first.nombre == 'Rival automático'
                ? 'Rival de mesa'
                : 'Rival automático',
            avatar: (lista.first.avatar + 1) % 6,
          );
          sala.rival = rival;
          lista.add(rival);
        }
        if (lista.length < juego.minJugadores) {
          return _error(
            c,
            '${juego.nombre} necesita al menos ${juego.minJugadores} jugador(es)',
          );
        }
        if (lista.length > juego.maxJugadores) {
          return _error(
            c,
            '${juego.nombre} admite máximo ${juego.maxJugadores} jugadores',
          );
        }
        juego.iniciar(lista);
        sala.juego = juego;
        sala.difundirLobby();
        _publicar(sala, juego);

      case Tipos.accion:
        final juego = sala.juego;
        final id = c.jugadorId;
        if (juego == null || id == null) {
          return _error(c, 'No hay partida en curso');
        }
        final r = juego.manejarAccion(id, m.datos);
        if (!r.ok) return _error(c, r.error ?? 'Jugada inválida');
        _publicar(sala, juego);

      case Tipos.volverLobby:
        if (!esAnfitrion) {
          return _error(c, 'Solo el anfitrión puede volver al lobby');
        }
        sala.juego = null;
        sala.difundirLobby();

      default:
        _error(c, 'Tipo de mensaje desconocido: ${m.tipo}');
    }
  }

  void _publicar(Sala sala, JuegoBase juego) {
    sala.difundirEstado();
    final rival = sala.rival;
    if (!juego.terminado && rival != null) {
      final privado = juego.estadoPrivado(rival.id);
      final opciones = List<String>.from(privado['opciones']);
      final esperaCanto =
          juego.id == 'loteria' &&
          (juego.estadoPrivado(sala.anfitrionId!)['opciones'] as List)
              .isNotEmpty;
      if (opciones.isNotEmpty && !esperaCanto) {
        Future<void>.delayed(pausaRival, () {
          if (!identical(sala.juego, juego) || juego.terminado) return;
          // La revisión del motor descarta acciones caducadas si la mesa avanzó.
          final opcion = switch (juego.id) {
            'poker' => 0,
            'uno' =>
              opciones.length > 1 &&
                      ['Robar una carta', 'Pasar'].contains(opciones.last)
                  ? _rng.nextInt(opciones.length - 1)
                  : _rng.nextInt(opciones.length),
            _ => _rng.nextInt(opciones.length),
          };
          final r = juego.manejarAccion(rival.id, {
            'opcion': opcion,
            'revision': privado['revision'],
          });
          if (r.ok) _publicar(sala, juego);
        });
      }
    }
    if (juego.terminado) {
      Future<void>.delayed(const Duration(seconds: 15), () {
        if (identical(sala.juego, juego)) {
          sala.juego = null;
          sala.difundirLobby();
        }
      });
    }
  }

  void _crearSala(Conexion c) {
    final sala = Sala(_codigoNuevo());
    sala.tv = c;
    c.sala = sala;
    _salas[sala.codigo] = sala;
    c.enviar(Mensaje(Tipos.salaCreada, {'codigo': sala.codigo}));
    sala.difundirLobby();
    print('Sala ${sala.codigo} creada');
  }

  void _unirse(Conexion c, Mensaje m) {
    final codigo = ((m.datos['codigo'] as String?) ?? '').trim().toUpperCase();
    var nombre = ((m.datos['nombre'] as String?) ?? '').trim();
    if (nombre.length > 16) nombre = nombre.substring(0, 16);

    final sala = _salas[codigo];
    if (sala == null) return _error(c, 'La sala "$codigo" no existe');

    final anterior = m.datos['jugadorId'];
    final Jugador j;
    if (anterior is String && sala.jugadores.containsKey(anterior)) {
      if (sala.credenciales[anterior] != m.datos['credencial'] ||
          sala.conexiones.containsKey(anterior)) {
        return _error(c, 'Sesión de jugador inválida');
      }
      j = sala.jugadores[anterior]!;
      j.conectado = true;
    } else {
      if (nombre.isEmpty) return _error(c, 'Escribe tu nombre');
      if (sala.enPartida) return _error(c, 'La partida ya empezó');
      if (sala.jugadores.length >= maxJugadoresSala) {
        return _error(c, 'La sala está llena');
      }
      final avatar = m.datos['avatar'];
      if (avatar != null && (avatar is! int || avatar < 0 || avatar >= 6))
        return _error(c, 'Elige un avatar válido');
      j = Jugador(
        id: _idNuevo(),
        nombre: nombre,
        avatar: avatar as int? ?? sala.jugadores.length % 6,
      );
      sala.jugadores[j.id] = j;
      sala.credenciales[j.id] = _idNuevo() + _idNuevo();
      sala.anfitrionId ??= j.id;
    }

    c.sala = sala;
    c.jugadorId = j.id;
    sala.conexiones[j.id] = c;
    c.enviar(
      Mensaje(Tipos.unido, {
        'jugadorId': j.id,
        'codigo': sala.codigo,
        'credencial': sala.credenciales[j.id],
      }),
    );
    sala.difundirLobby();
    if (sala.enPartida) sala.enviarEstadoA(j.id);
    print('${j.nombre} entró a la sala ${sala.codigo}');
  }

  void _alCerrar(Conexion c) {
    final sala = c.sala;
    if (sala == null) return;
    final id = c.jugadorId;

    if (id == null) {
      if (sala.tv == c) sala.tv = null;
    } else {
      if (sala.conexiones[id] != c) return;
      sala.conexiones.remove(id);
      if (sala.enPartida) {
        sala.jugadores[id]?.conectado = false;
        Future<void>.delayed(const Duration(seconds: 30), () {
          if (sala.jugadores[id]?.conectado != false) return;
          sala.quitarJugador(id);
          sala.juego = null;
          sala.difundirLobby();
        });
      } else {
        sala.quitarJugador(id);
      }
    }

    if (sala.tv == null && sala.conexiones.isEmpty) {
      _salas.remove(sala.codigo);
      print('Sala ${sala.codigo} cerrada');
    } else {
      sala.difundirLobby();
    }
  }

  // ----------------------------------------------------------------- helpers

  void _error(Conexion c, String mensaje) {
    c.enviar(Mensaje(Tipos.error, {'mensaje': mensaje}));
  }

  String _codigoNuevo() {
    const letras = 'ABCDEFGHJKLMNPQRSTUVWXYZ'; // sin I ni O
    while (true) {
      final codigo = List.generate(
        4,
        (_) => letras[_rng.nextInt(letras.length)],
      ).join();
      if (!_salas.containsKey(codigo)) return codigo;
    }
  }

  String _idNuevo() => List.generate(
    8,
    (_) => _rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
