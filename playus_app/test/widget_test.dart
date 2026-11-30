import 'package:playus_shared/playus_shared.dart';
import 'package:playus_app/juegos/partida.dart';
import 'package:playus_app/juegos/tapete.dart';
import 'package:playus_app/net/cliente.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playus_app/pantallas/telefono.dart';
import 'package:provider/provider.dart';
import 'package:playus_app/pantallas/catalogo.dart';

class ClienteDePrueba extends Cliente {
  Map<String, dynamic>? enviada;
  @override
  void accion(Map<String, dynamic> datos) {
    enviada = datos;
  }
}

void main() {
  testWidgets('El anfitrión solo puede iniciar desde el lobby real', (
    tester,
  ) async {
    final c = ClienteDePrueba()
      ..jugadorId = 'p'
      ..codigo = 'MESA';
    for (final solo in [false, true]) {
      c.lobby = {
        'anfitrionId': 'p',
        'permitirAnfitrionSolo': solo,
        'juegoId': 'ajedrez',
        'jugadores': [
          {'id': 'p', 'nombre': 'Pau'},
        ],
        'juegos': [
          {'id': 'ajedrez', 'nombre': 'Ajedrez', 'min': 2, 'max': 2},
        ],
      };
      await tester.pumpWidget(
        ChangeNotifierProvider<Cliente>.value(
          value: c,
          child: MaterialApp(
            key: ValueKey(solo),
            home: const PantallaTelefono(),
          ),
        ),
      );
      final boton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'INICIAR PARTIDA'),
      );
      expect(boton.onPressed != null, solo);
    }
  });

  testWidgets('Solitario permite arrastrar una secuencia entre columnas', (
    tester,
  ) async {
    final estado = {
      'revision': 3,
      'reserva': 20,
      'descarte': <String>[],
      'bases': ['', '', '', ''],
      'pilas': [
        for (final v in [
          ['Q♦', 'J♣'],
          ['K♠'],
          [],
          [],
          [],
          [],
          [],
        ])
          {'ocultas': 0, 'visibles': v},
      ],
    };
    int? enviada;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: Tapete(
              estado: estado,
              opciones: const ['Q♦ → columna 2'],
              enviar: (i) => enviada = i,
            ),
          ),
        ),
      ),
    );
    final origen =
        tester.getTopLeft(find.byKey(const ValueKey('Q♦'))) +
        const Offset(8, 6);
    final destino = tester.getCenter(find.byKey(const ValueKey('columna 2')));
    final gesto = await tester.startGesture(origen);
    await gesto.moveBy(const Offset(0, -24));
    await tester.pump();
    await gesto.moveTo(destino);
    await tester.pump();
    await gesto.up();
    expect(enviada, 0);
  });

  for (final juego in Juego.values) {
    testWidgets('Control en vivo de ${juego.nombre}', (tester) async {
      final motor = catalogoJuegos[juego.name]!();
      final grupo = [
        for (
          int i = 0;
          i < (motor.maxJugadores < 4 ? motor.maxJugadores : 4);
          i++
        )
          Jugador(id: 'p$i', nombre: 'P$i'),
      ];
      motor.iniciar(grupo);
      if (motor.terminado) return;
      final titular = grupo.firstWhere(
        (j) => j.nombre == motor.estadoPublico()['turno'],
      );
      final c = ClienteDePrueba()
        ..juegoActivo = juego.name
        ..estadoPublico = motor.estadoPublico()
        ..estadoPrivado = motor.estadoPrivado(titular.id);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: Partida(c, telefono: true))),
      );
      expect(
        find.text(juego == Juego.loteria ? 'Revisa tu tabla' : 'Tu turno'),
        findsOneWidget,
      );
      if (juego != Juego.ajedrez && juego != Juego.minas) {
        if (juego == Juego.pesca &&
            find.byType(FilledButton).evaluate().isEmpty) {
          final carta = find.byType(GestureDetector).first;
          await Scrollable.ensureVisible(tester.element(carta), alignment: .5);
          await tester.tap(carta);
          await tester.pump();
        }
        final boton = juego == Juego.solitario
            ? find.bySemanticsLabel('Robar o reciclar cartas')
            : juego == Juego.blackjack
            ? find.byType(OutlinedButton).first
            : find.byType(FilledButton).first;
        await Scrollable.ensureVisible(tester.element(boton), alignment: .5);
        await tester.pumpAndSettle();
        await tester.tap(boton);
        await tester.pump();
        expect(motor.manejarAccion(titular.id, c.enviada!).ok, isTrue);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('El teléfono deja elegir avatar antes de entrar', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<Cliente>(
        create: (_) => Cliente(),
        child: const MaterialApp(
          home: PantallaTelefono(codigoInicial: 'MESA', desdeQr: true),
        ),
      ),
    );
    expect(find.text('Elige tu avatar'), findsOneWidget);
    final pixel = find.byTooltip('Pixel');
    await tester.ensureVisible(pixel);
    await tester.tap(pixel);
    await tester.pump();
    expect(find.text('UNIRME'), findsOneWidget);
  });
  for (final juego in Juego.values) {
    testWidgets('Mesa y control de ${juego.nombre}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(home: Muestra(juego: juego)));
      expect(find.text('Mesa de práctica'), findsOneWidget);
      await tester.tap(find.text('Ver TV'));
      await tester.pumpAndSettle();
      expect(find.text('Ver teléfono'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
