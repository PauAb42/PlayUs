import 'dart:math';

import 'package:playus_shared/playus_shared.dart';
import 'package:test/test.dart';

void main() {
  test('Deshacer restaura el reparto sin reutilizar la revisión anterior', () {
    final juego = catalogoJuegos['solitario']!()
      ..iniciar([Jugador(id: 'p', nombre: 'Pau')]);
    final anterior = juego.estadoPrivado('p');
    void jugar(String opcion) {
      final e = juego.estadoPrivado('p');
      expect(
        juego.manejarAccion('p', {
          'opcion': (e['opciones'] as List).indexOf(opcion),
          'revision': e['revision'],
        }).ok,
        isTrue,
      );
    }

    jugar('Voltear hasta tres cartas');
    expect(juego.estadoPublico()['reserva'], 21);
    jugar('Deshacer');
    final ahora = juego.estadoPrivado('p');
    expect(ahora['revision'], 2);
    for (final campo in [
      'reserva',
      'descarte',
      'bases',
      'pilas',
      'marcador',
      'opciones',
    ]) {
      expect(ahora[campo], anterior[campo]);
    }
  });

  test(
    'Ajedrez clásico empieza con 20 jugadas y reconoce el mate del loco',
    () {
      final juego = catalogoJuegos['ajedrez']!();
      juego.iniciar([
        Jugador(id: 'w', nombre: 'Blancas'),
        Jugador(id: 'b', nombre: 'Negras'),
      ]);
      expect(juego.maxJugadores, 2);
      expect(juego.estadoPublico()['mesa'], hasLength(64));
      expect(juego.estadoPrivado('w')['opciones'], hasLength(20));
      for (final (id, jugada) in [
        ('w', 'F2 → F3'),
        ('b', 'E7 → E5'),
        ('w', 'G2 → G4'),
        ('b', 'D8 → H4'),
      ]) {
        final e = juego.estadoPrivado(id);
        final moves = List<String>.from(e['opciones']);
        final i = moves.indexWhere((s) => s.endsWith(jugada));
        expect(
          juego.manejarAccion(id, {'opcion': i, 'revision': e['revision']}).ok,
          isTrue,
        );
      }
      expect(juego.estadoPublico()['resultado'], contains('Jaque mate'));
    },
  );

  test('Lotería acepta respuestas de dos teléfonos al mismo canto', () {
    final juego = catalogoJuegos['loteria']!();
    juego.iniciar([
      Jugador(id: 'a', nombre: 'Ana'),
      Jugador(id: 'b', nombre: 'Bea'),
    ]);
    final canto = juego.estadoPrivado('a')['revision'];
    final accion = {'revision': canto, 'opcion': 0};
    expect(juego.estadoPrivado('b')['revision'], canto);
    expect(juego.manejarAccion('b', accion).ok, isTrue);
    expect(juego.manejarAccion('b', accion).ok, isFalse);
    expect(juego.estadoPrivado('a')['revision'], canto);
    expect(juego.manejarAccion('a', accion).ok, isTrue);
    expect(juego.estadoPrivado('b')['revision'], canto + 1);
    expect(juego.manejarAccion('a', accion).ok, isFalse);
  });

  for (final id in catalogoJuegos.keys.where((id) => id != 'prueba')) {
    test('$id valida turnos y recorre una partida completa', () {
      final random = Random(42);
      final juego = catalogoJuegos[id]!();
      final jugadores = [
        for (
          int i = 0;
          i < (juego.maxJugadores < 4 ? juego.maxJugadores : 4);
          i++
        )
          Jugador(id: 'p$i', nombre: 'Jugador $i'),
      ];
      juego.iniciar(jugadores);
      int jugadas = 0;
      while (!juego.terminado && jugadas < 30000) {
        final publico = juego.estadoPublico();
        expect(publico.containsKey('mano'), false);
        final p = jugadores.singleWhere((j) => j.nombre == publico['turno']);
        final privado = juego.estadoPrivado(p.id);
        final opciones = List<String>.from(privado['opciones']);
        expect(opciones, isNotEmpty);
        final otro = jugadores.firstWhere((j) => j != p);
        if (id != 'loteria')
          expect(juego.estadoPrivado(otro.id)['opciones'], isEmpty);
        final i = switch (id) {
          'poker' => 0,
          'solitario' =>
            jugadas > 45
                ? opciones.length - 1
                : random.nextInt(
                    opciones.length - 1 == 0 ? 1 : opciones.length - 1,
                  ),
          'uno' => random.nextInt(
            opciones.length > 1 ? opciones.length - 1 : 1,
          ),
          _ => random.nextInt(opciones.length),
        };
        final datos = {'revision': privado['revision'], 'opcion': i};
        if (id != 'loteria')
          expect(juego.manejarAccion(otro.id, datos).ok, false);
        expect(juego.manejarAccion(p.id, datos).ok, true);
        expect(juego.manejarAccion(p.id, datos).ok, false);
        jugadas++;
      }
      expect(juego.terminado, true);
      expect(juego.estadoPublico()['resultado'], isNotEmpty);
    });
  }
}
