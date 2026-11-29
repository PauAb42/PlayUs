import 'package:playus_shared/playus_shared.dart';
import 'package:playus_shared/src/juegos/cartas.dart';
import 'package:test/test.dart';

void main() {
  for (final cantidad in [2, 3]) {
    test('Reversa con $cantidad jugadores', () {
      final juego = Uno()
        ..iniciar([
          for (int i = 0; i < cantidad; i++) Jugador(id: 'p$i', nombre: 'P$i'),
        ]);
      juego.turno = 0;
      juego.sentido = 1;
      juego.eligeColor = false;
      juego.color = 0;
      juego.manos[0]
        ..clear()
        ..addAll([11, 2]);
      final opciones = juego.estadoPrivado('p0')['opciones'] as List;
      final i = opciones.indexWhere((s) => s.contains('Reversa'));
      expect(
        juego.manejarAccion('p0', {'revision': 0, 'opcion': i}).ok,
        isTrue,
      );
      expect(juego.turno, cantidad == 2 ? 0 : 2);
    });
  }
}
