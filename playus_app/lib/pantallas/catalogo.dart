import 'package:material_ui/material_ui.dart';

import 'estilo.dart';
import '../juegos/partida.dart';
import '../net/cliente.dart';

import 'package:playus_shared/playus_shared.dart';

enum Juego {
  poker("Texas Hold’em", 'Cartas comunitarias', Icons.style_rounded, lila),
  uno('Uno', 'Descarte rápido', Icons.filter_2_rounded, coral),
  solitario('Solitario', 'Secuencias', Icons.view_week_rounded, cielo),
  pesca('Go Fish', 'Colección de cartas', Icons.set_meal_rounded, lima),
  blackjack(
    '21 Blackjack',
    'Mano contra la banca',
    Icons.casino_rounded,
    coral,
  ),
  minas('Buscaminas competitivo', 'Deducción', Icons.flag_rounded, cielo),
  ajedrez('Ajedrez', 'Estrategia', Icons.castle_rounded, lila),
  parchis('Parchís', 'Carrera de fichas', Icons.grain_rounded, lima),
  loteria('Lotería', 'Tablas ilustradas', Icons.wb_sunny_rounded, coral);

  final String nombre, tipo;
  final IconData icono;
  final Color color;
  const Juego(this.nombre, this.tipo, this.icono, this.color);
}

class Catalogo extends StatelessWidget {
  const Catalogo({super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columnas = box.maxWidth >= 860
          ? 3
          : box.maxWidth >= 580
          ? 2
          : 1;
      return Wrap(
        spacing: 14,
        runSpacing: 14,
        children: [
          for (final juego in Juego.values)
            SizedBox(
              width: (box.maxWidth - 14 * (columnas - 1)) / columnas,
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  hoverColor: panel,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => Muestra(juego: juego)),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: borde),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: juego.color.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(juego.icono, color: tinta, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                juego.nombre,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15.5,
                                  color: tinta,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                juego.tipo,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: tintaSuave,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: tintaSuave,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class Muestra extends StatefulWidget {
  final Juego juego;
  const Muestra({super.key, required this.juego});
  @override
  State<Muestra> createState() => _MuestraState();
}

class _Ensayo extends Cliente {
  final JuegoBase motor;
  late final List<Jugador> participantes;
  _Ensayo(Juego juego) : motor = catalogoJuegos[juego.name]!() {
    juegoActivo = juego.name;
    participantes = List.generate(
      motor.minJugadores,
      (i) => Jugador(id: 'p$i', nombre: 'Jugador ${i + 1}', avatar: i),
    );
    motor.iniciar(participantes);
    actualizar();
  }
  void actualizar() {
    estadoPublico = motor.estadoPublico();
    jugadorId = participantes
        .firstWhere((p) => p.nombre == estadoPublico!['turno'])
        .id;
    estadoPrivado = motor.estadoPrivado(jugadorId!);
  }

  @override
  void accion(Map<String, dynamic> datos) {
    motor.manejarAccion(jugadorId!, datos);
    actualizar();
    notifyListeners();
  }
}

class _MuestraState extends State<Muestra> {
  late final ensayo = _Ensayo(widget.juego);
  bool telefono = true;
  @override
  void dispose() {
    ensayo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mesa de práctica')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: ensayo,
        builder: (context, _) => Column(
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text('Control de ${ensayo.estadoPublico!['turno']}'),
                TextButton.icon(
                  onPressed: () => setState(() => telefono = !telefono),
                  icon: Icon(telefono ? Icons.tv : Icons.phone_android),
                  label: Text(telefono ? 'Ver TV' : 'Ver teléfono'),
                ),
              ],
            ),
            Expanded(child: Partida(ensayo, telefono: telefono)),
          ],
        ),
      ),
    ),
  );
}
