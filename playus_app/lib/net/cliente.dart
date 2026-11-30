import 'package:flutter/foundation.dart';
import 'package:playus_shared/playus_shared.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Conexión WebSocket + estado que reciben la TV y los teléfonos.
/// Las pantallas se redibujan solas cuando llega algo del servidor.
class Cliente extends ChangeNotifier {
  static const puertoServidor = int.fromEnvironment(
    'PLAYUS_WS_PORT',
    defaultValue: 8080,
  );

  WebSocketChannel? _canal;

  /// En web usa el mismo host desde el que se abrió la página.
  /// En Android (APK) hay que escribirlo en la pantalla de unirse.
  String host = kIsWeb ? Uri.base.host : '';

  bool conectado = false;
  bool _cerrado = false;
  String? _credencial;
  String _nombre = '';
  String? codigo;
  String? jugadorId;
  String? error;
  Map<String, dynamic>? lobby;
  Map<String, dynamic>? estadoPublico;
  Map<String, dynamic>? estadoPrivado;
  String? juegoActivo;

  bool get esAnfitrion =>
      jugadorId != null && lobby?['anfitrionId'] == jugadorId;
  bool get enPartida => lobby?['enPartida'] == true;

  Future<bool> conectar() async {
    try {
      final canal = WebSocketChannel.connect(
        Uri.parse('ws://$host:$puertoServidor'),
      );
      await canal.ready;
      if (_cerrado) {
        await canal.sink.close();
        return false;
      }
      _canal = canal;
      conectado = true;
      error = null;
      canal.stream.listen(
        _alRecibir,
        onDone: _alCerrar,
        onError: (_) => _alCerrar(),
      );
      notifyListeners();
      return true;
    } catch (_) {
      if (_cerrado) return false;
      error = 'No pude conectar con el servidor ($host:$puertoServidor)';
      notifyListeners();
      return false;
    }
  }

  void _alRecibir(dynamic raw) {
    if (_cerrado) return;
    final m = Mensaje.decodificar(raw as String);
    switch (m.tipo) {
      case Tipos.salaCreada:
        codigo = m.datos['codigo'] as String?;
      case Tipos.unido:
        _credencial = m.datos['credencial'] as String?;
        jugadorId = m.datos['jugadorId'] as String?;
        codigo = m.datos['codigo'] as String?;
      case Tipos.lobby:
        lobby = m.datos;
        if (!enPartida) {
          estadoPublico = null;
          estadoPrivado = null;
          juegoActivo = null;
        }
      case Tipos.estadoPublico:
        juegoActivo = m.datos['juego'] as String?;
        estadoPublico = (m.datos['estado'] as Map).cast<String, dynamic>();
      case Tipos.estadoPrivado:
        juegoActivo = m.datos['juego'] as String?;
        estadoPrivado = (m.datos['estado'] as Map).cast<String, dynamic>();
      case Tipos.error:
        error = m.datos['mensaje'] as String?;
    }
    notifyListeners();
  }

  void _alCerrar() {
    if (_cerrado || !conectado) return;
    conectado = false;
    error = 'Se perdió la conexión con el servidor';
    notifyListeners();
  }

  Future<void> reanudar() async {
    if (await conectar()) unirse(codigo!, _nombre);
  }

  void _enviar(String tipo, [Map<String, dynamic> datos = const {}]) {
    error = null;
    _canal?.sink.add(Mensaje(tipo, datos).codificar());
  }

  // ------------------------------------------------------------ acciones

  void crearSala() => _enviar(Tipos.crearSala);

  void unirse(String codigo, String nombre, {int? avatar}) {
    _nombre = nombre;
    _enviar(Tipos.unirse, {
      'codigo': codigo,
      'nombre': nombre,
      if (avatar != null) 'avatar': avatar,
      if (jugadorId != null) 'jugadorId': jugadorId,
      if (_credencial != null) 'credencial': _credencial,
    });
  }

  void elegirJuego(String id) => _enviar(Tipos.elegirJuego, {'juego': id});
  void iniciar() => _enviar(Tipos.iniciar);
  void volverLobby() => _enviar(Tipos.volverLobby);
  void accion(Map<String, dynamic> datos) => _enviar(Tipos.accion, datos);
  void salir() {
    _canal?.sink.close();
    _canal = null;
    conectado = false;
    jugadorId = null;
    codigo = null;
    _credencial = null;
    lobby = null;
    estadoPublico = null;
    estadoPrivado = null;
    juegoActivo = null;
    error = null;
    notifyListeners();
  }

  void volverAlLobby() {
    _enviar(Tipos.volverLobby);
    juegoActivo = null;
    estadoPublico = null;
    estadoPrivado = null;
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _cerrado = true;
    _canal?.sink.close();
    super.dispose();
  }
}
