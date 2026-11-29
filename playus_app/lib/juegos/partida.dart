import 'package:material_ui/material_ui.dart';
import 'package:lottie/lottie.dart';

import '../net/cliente.dart';
import 'circuito.dart';
import 'tapete.dart';
import '../pantallas/estilo.dart';
import '../pantallas/catalogo.dart';

IconData _figura(String s) => switch (s) {
  'Gallo' || 'Pájaro' || 'Garza' || 'Cotorro' => Icons.flutter_dash,
  'Sol' || 'Estrella' => Icons.wb_sunny_outlined,
  'Luna' => Icons.dark_mode_outlined,
  'Árbol' || 'Palma' || 'Pino' || 'Nopal' => Icons.park_outlined,
  'Corazón' => Icons.favorite_outline,
  'Escalera' => Icons.stairs,
  'Paraguas' => Icons.umbrella,
  'Músico' || 'Arpa' || 'Tambor' => Icons.music_note,
  'Mundo' => Icons.public,
  'Corona' => Icons.workspace_premium,
  'Bandera' => Icons.flag,
  'Campana' => Icons.notifications,
  _ => Icons.style_outlined,
};

class Partida extends StatefulWidget {
  final Cliente cliente;
  final bool telefono;
  const Partida(this.cliente, {required this.telefono, super.key});
  @override
  State<Partida> createState() => _PartidaState();
}

class _PartidaState extends State<Partida> {
  String? origen;
  @override
  Widget build(BuildContext context) {
    final c = widget.cliente,
        tel = widget.telefono,
        e = (tel ? c.estadoPrivado : c.estadoPublico)!;
    final juego = Juego.values.byName(c.juegoActivo!),
        fin = e['resultado'] as String,
        revision = e['revision'] as int;
    final opciones = List<String>.from(e['opciones'] ?? []),
        mesa = List<String>.from(e['mesa']),
        mano = List<String>.from(e['mano'] ?? []);
    final col = e['columnas'] as int, tema = Theme.of(context).textTheme;
    final esAjedrez = juego == Juego.ajedrez, esMinas = juego == Juego.minas;
    void enviar(int i) {
      setState(() => origen = null);
      c.accion({'opcion': i, 'revision': revision});
    }

    Widget fichas(List<String> valores, {bool privadas = false}) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final v in valores)
          if (RegExp(r'^(A|[2-9]|10|J|Q|K)[♠♥♦♣]$').hasMatch(v))
            Carta(v, ancho: tel ? 52 : 78)
          else if (juego == Juego.uno &&
              const [
                'Rojo',
                'Azul',
                'Verde',
                'Amarillo',
              ].contains(v.split(' · ').first) &&
              v.contains(' · '))
            Carta(
              v.split(' · ').last,
              ancho: tel ? 54 : 78,
              color:
                  ({
                    'Rojo': coral,
                    'Verde': lima,
                    'Azul': cielo,
                    'Amarillo': const Color(0xffffd774),
                  })[v.split(' · ').first] ??
                  Colors.white,
            )
          else
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: privadas ? 18 : 12,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xffcad9d4)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                v,
                style: TextStyle(
                  fontSize: privadas ? 20 : 17,
                  fontWeight: FontWeight.w700,
                  color: v.contains('♥') || v.contains('♦')
                      ? const Color(0xffa84343)
                      : tinta,
                ),
              ),
            ),
      ],
    );
    Widget tablero() => Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: tel ? 560 : 650),
        child: GridView.count(
          primary: false,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: col,
          children: [
            for (final (i, v) in mesa.indexed)
              Builder(
                builder: (_) {
                  if (v.isEmpty) return const SizedBox();
                  final x = i % col,
                      y = i ~/ col,
                      coord =
                          '${String.fromCharCode(65 + x)}${esAjedrez ? col - y : y + 1}';
                  final desde = opciones.indexWhere(
                        (s) => s.contains(' $coord →'),
                      ),
                      ir = opciones.indexWhere(
                        (s) =>
                            origen != null &&
                            s.contains(' $origen → $coord') &&
                            s.split(' = ').first.endsWith('→ $coord'),
                      ),
                      revelar = opciones.indexOf('Revelar $coord');
                  final activo = ir >= 0 || coord == origen;
                  final color = esAjedrez
                      ? (x + y).isEven
                            ? const Color(0xfff3eee1)
                            : const Color(0xffbbcec3)
                      : v == '·'
                      ? const Color(0xffdae7e1)
                      : Colors.white;
                  return Tooltip(
                    message: coord,
                    child: InkWell(
                      onTap: tel && (desde >= 0 || ir >= 0 || revelar >= 0)
                          ? () async {
                              if (ir >= 0) {
                                final destinos = [
                                  for (final (k, s) in opciones.indexed)
                                    if (s.split(' = ').first ==
                                        opciones[ir].split(' = ').first)
                                      k,
                                ];
                                if (destinos.length == 1) {
                                  enviar(ir);
                                } else {
                                  final elegido = await showDialog<int>(
                                    context: context,
                                    builder: (d) => SimpleDialog(
                                      title: const Text('Coronar peón'),
                                      children: [
                                        for (final k in destinos)
                                          SimpleDialogOption(
                                            onPressed: () =>
                                                Navigator.pop(d, k),
                                            child: Text(
                                              const {
                                                    'D': 'Dama',
                                                    'T': 'Torre',
                                                    'A': 'Alfil',
                                                    'C': 'Caballo',
                                                  }[opciones[k]
                                                      .split(' = ')
                                                      .last] ??
                                                  opciones[k],
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                  if (mounted && elegido != null)
                                    enviar(elegido);
                                }
                              } else if (revelar >= 0) {
                                enviar(revelar);
                              } else {
                                setState(() => origen = coord);
                              }
                            }
                          : null,
                      child: Container(
                        alignment: Alignment.center,
                        margin: const EdgeInsets.all(.5),
                        color: activo ? lima : color,
                        child: FittedBox(
                          child: Text(
                            esAjedrez && v != '·'
                                ? (v.endsWith('2')
                                      ? v[0]
                                      : String.fromCharCode(
                                          v.codeUnitAt(0) - 6,
                                        ))
                                : v,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: esAjedrez ? 26 : 18,
                              color: esAjedrez && v != '·'
                                  ? const Color(0xff172c26)
                                  : tinta,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
    return ListView(
      padding: EdgeInsets.all(juego == Juego.solitario && tel ? 6 : 18),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: tel ? 640 : 1040),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  juego.nombre,
                  style: tema.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Cómo se juega'),
                  leading: const Icon(
                    Icons.menu_book_outlined,
                    color: primario,
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(e['reglas'] as String),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.all(juego == Juego.solitario ? 6 : 16),
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                      juego.color.withValues(alpha: .26),
                      Colors.white,
                    ),
                    border: Border.all(color: juego.color),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (fin.isNotEmpty)
                        Lottie.asset(
                          'assets/animaciones/fiesta.json',
                          height: 76,
                          repeat: false,
                          animate: !MediaQuery.disableAnimationsOf(context),
                        ),
                      Text(
                        fin.isNotEmpty
                            ? fin
                            : juego == Juego.loteria
                            ? (tel
                                  ? (opciones.isEmpty
                                        ? 'Esperando el siguiente canto'
                                        : 'Revisa tu tabla')
                                  : 'Carta cantada')
                            : opciones.isNotEmpty
                            ? 'Tu turno'
                            : 'Turno de ${e['turno']}',
                        style: tema.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (juego == Juego.parchis)
                        Circuito([
                          for (final h in e['fichas']) List<int>.from(h),
                        ]),
                      if (col > 0)
                        InteractiveViewer(
                          minScale: 1,
                          maxScale: 3,
                          child: tablero(),
                        )
                      else if (juego == Juego.solitario && e['pilas'] != null)
                        Tapete(estado: e, opciones: opciones, enviar: enviar)
                      else if (juego == Juego.loteria)
                        Center(
                          child: Container(
                            width: 175,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              border: Border.all(color: primario, width: 2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                Text(mesa.first),
                                const Divider(),
                                Icon(
                                  _figura(mesa.last),
                                  size: 52,
                                  color: primario,
                                ),
                                Text(
                                  mesa.last,
                                  style: tema.titleLarge,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        fichas(mesa),
                    ],
                  ),
                ),
                if (mano.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    juego == Juego.loteria ? 'Tu tabla' : 'Tu juego',
                    style: tema.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  if (juego == Juego.loteria)
                    GridView.count(
                      shrinkWrap: true,
                      primary: false,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 4,
                      childAspectRatio: 1.3,
                      children: [
                        for (final s in mano)
                          Card(
                            color: s.startsWith('✓ ')
                                ? const Color(0xffdfd7fa)
                                : Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(
                                color: s.startsWith('✓ ') ? primario : borde,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(3),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      s.startsWith('✓ ')
                                          ? Icons.check_circle
                                          : _figura(s),
                                      size: 22,
                                      color: primario,
                                    ),
                                    Text(
                                      s.replaceFirst('✓ ', ''),
                                      style: const TextStyle(
                                        color: tinta,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    )
                  else
                    fichas(mano, privadas: true),
                ],
                if (opciones.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  if (esAjedrez || esMinas)
                    Text(
                      esMinas
                          ? 'Toca una casilla cubierta.'
                          : 'Toca tu pieza y después una casilla resaltada.',
                    ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (i, s) in opciones.indexed)
                        if ((juego != Juego.solitario ||
                                const [
                                  'Deshacer',
                                  'Nueva partida',
                                  'Cerrar intento',
                                ].contains(s)) &&
                            (!esMinas || !s.startsWith('Revelar ')) &&
                            (!esAjedrez || !s.contains('→')))
                          FilledButton.tonal(
                            onPressed: () async {
                              if (juego == Juego.solitario &&
                                  (s == 'Nueva partida' ||
                                      s == 'Cerrar intento')) {
                                final aceptar = await showDialog<bool>(
                                  context: context,
                                  builder: (d) => AlertDialog(
                                    title: Text(
                                      s == 'Nueva partida'
                                          ? '¿Repartir de nuevo?'
                                          : '¿Cerrar este intento?',
                                    ),
                                    content: const Text(
                                      'Se terminará el intento actual.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(d, false),
                                        child: const Text('Seguir jugando'),
                                      ),
                                      FilledButton(
                                        onPressed: () => Navigator.pop(d, true),
                                        child: Text(s),
                                      ),
                                    ],
                                  ),
                                );
                                if (!mounted || aceptar != true) return;
                              }
                              enviar(i);
                            },
                            child: Text(s),
                          ),
                    ],
                  ),
                ],
                if (e['mensaje'] != '')
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(e['mensaje'] as String),
                  ),
                if (!tel || fin.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final j in e['marcador'])
                        Chip(
                          avatar: AvatarJugador(
                            indice: j['avatar'] as int? ?? 0,
                            tamano: 25,
                          ),
                          label: Text('${j['nombre']} · ${j['puntos']}'),
                        ),
                    ],
                  ),
                if (tel && c.error != null)
                  Text(c.error!, style: const TextStyle(color: Colors.red)),
                if (tel &&
                    c.esAnfitrion &&
                    (fin.isNotEmpty ||
                        (c.lobby?['permitirAnfitrionSolo'] == true &&
                            (c.lobby?['jugadores'] as List).length == 1)))
                  FilledButton(
                    onPressed: c.volverLobby,
                    child: const Text('Elegir otro juego'),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
