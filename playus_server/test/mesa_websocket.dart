import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:playus_server/servidor.dart';
import 'package:playus_shared/playus_shared.dart';

class Dispositivo {
  final WebSocket web;
  late final eventos = StreamIterator(web);
  Dispositivo(this.web);
  void enviar(String tipo, [Map<String, dynamic> datos = const {}]) =>
      web.add(Mensaje(tipo, datos).codificar());
  Future<Map<String, dynamic>> esperar(String tipo) async {
    while (await eventos.moveNext().timeout(const Duration(seconds: 12))) {
      final m = Mensaje.decodificar(eventos.current as String);
      if (m.tipo == tipo) return m.datos;
      if (m.tipo == Tipos.error) throw StateError(m.datos.toString());
    }
    throw StateError('Se cerró la conexión');
  }
}

Future<void> main(List<String> args) async {
  final cantidad = args.isEmpty ? 4 : int.parse(args.single);
  final listo = ReceivePort();
  final servidor = await Isolate.spawn((SendPort puerto) async {
    final listener = await Servidor(pausaRival: Duration.zero)
        .iniciar(puerto: 0);
    puerto.send(listener.port);
  }, listo.sendPort);
  final puerto = await listo.first;
  listo.close();
  Future<Dispositivo> conectar() async =>
      Dispositivo(await WebSocket.connect('ws://127.0.0.1:$puerto'));
  final tv = await conectar(), jugadores = <Dispositivo>[];
  try {
    tv.enviar(Tipos.crearSala);
    final sala = (await tv.esperar(Tipos.salaCreada))['codigo'];
    tv.enviar(Tipos.elegirJuego, {'juego': 'poker'});
    do {} while ((await tv.esperar(Tipos.lobby))['juegoId'] != 'poker');
    for (int i = 0; i < cantidad; i++) {
      final j = await conectar();
      jugadores.add(j);
      j.enviar(Tipos.unirse, {'codigo': sala, 'nombre': 'P$i'});
      await j.esperar(Tipos.unido);
    }
    final host = jugadores.first, random = Random(1);
    for (final id in catalogoJuegos.keys.where(
      (v) =>
          v != 'prueba' &&
          (cantidad == 1 || catalogoJuegos[v]!().minJugadores <= cantidad) &&
          catalogoJuegos[v]!().maxJugadores >= cantidad,
    )) {
      host.enviar(Tipos.elegirJuego, {'juego': id});
      host.enviar(Tipos.iniciar);
      int jugadas = 0;
      int? ultimoCanto;
      while (true) {
        final e = (await tv.esperar(Tipos.estadoPublico))['estado'];
        if (e.containsKey('mano')) throw StateError('Mano expuesta en TV');
        final estados = await Future.wait(
          jugadores.map((j) => j.esperar(Tipos.estadoPrivado)),
        );
        if (e['resultado'] != '') break;
        if (cantidad == 1 &&
            (estados.single['estado']['opciones'] as List).isEmpty)
          continue;
        final p = cantidad == 1
            ? 0
            : int.parse((e['turno'] as String).substring(1));
        final opciones = estados[p]['estado']['opciones'] as List;
        if (opciones.isEmpty) throw StateError('$id sin acciones');
        for (int i = 0; i < cantidad; i++) {
          if (id != 'loteria' &&
              i != p &&
              (estados[i]['estado']['opciones'] as List).isNotEmpty)
            throw StateError('Control fuera de turno');
        }
        final i = switch (id) {
          'poker' => 0,
          'solitario' => jugadas > 10 ? opciones.length - 1 : 0,
          'uno' => random.nextInt(max(1, opciones.length - 1)),
          _ => random.nextInt(opciones.length),
        };
        if (cantidad == 1 && id == 'loteria') {
          final canto = estados[p]['estado']['revision'] as int;
          if (canto == ultimoCanto) continue;
          ultimoCanto = canto;
        }
        jugadores[p].enviar(Tipos.accion, {
          'revision': estados[p]['estado']['revision'],
          'opcion': i,
        });
        if (++jugadas > 20000) throw StateError('Sin desenlace: $id');
      }
      host.enviar(Tipos.volverLobby);
      do {} while ((await tv.esperar(Tipos.lobby))['enPartida'] == true);
      print('$id OK · $jugadas jugadas');
    }
  } finally {
    for (final j in [tv, ...jugadores]) {
      await j.web.close();
    }
    servidor.kill(priority: Isolate.immediate);
  }
}
