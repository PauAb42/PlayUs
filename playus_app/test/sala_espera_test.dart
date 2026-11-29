import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playus_app/pantallas/sala_espera.dart';
import 'package:playus_shared/playus_shared.dart';

void main() {
  for (final ancho in [360.0, 1024.0, 1440.0]) {
    testWidgets('Sala y catálogo a ${ancho}px', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(ancho, 768);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final lobby = {
        'codigo': 'MESA',
        'jugadores': [
          {'id': 'a', 'nombre': 'Pau'},
          {'id': 'b', 'nombre': 'Ami'},
          if (ancho >= 840)
            for (var i = 2; i < 6; i++)
              {'id': 'p$i', 'nombre': 'Participante $i'},
        ],
        'anfitrionId': 'a',
        'juegoId': 'uno',
        'juegos': [
          for (final f in catalogoJuegos.values)
            {
              'id': f().id,
              'nombre': f().nombre,
              'min': f().minJugadores,
              'max': f().maxJugadores,
            },
        ],
      };
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(ancho, 768),
              disableAnimations: true,
            ),
            child: Scaffold(body: SalaEspera(lobby: lobby)),
          ),
        ),
      );
      expect(find.text('MESA'), findsOneWidget);
      expect(find.text('Todo listo para jugar Uno.'), findsOneWidget);
      expect(find.text('2 jugadores'), findsNothing);
      final catalogo = find.text('Juegos disponibles (9)');
      await tester.ensureVisible(catalogo);
      await tester.pumpAndSettle();
      await tester.tap(catalogo);
      await tester.pumpAndSettle();
      expect(find.text('2 jugadores'), findsOneWidget);
      if (ancho >= 840) {
        expect(
          tester.getBottomRight(find.text('Lotería')).dy,
          lessThanOrEqualTo(768),
        );
        expect(
          tester.getTopLeft(find.text('Sala de espera')).dy,
          greaterThanOrEqualTo(0),
        );
        expect(find.byType(SingleChildScrollView), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
