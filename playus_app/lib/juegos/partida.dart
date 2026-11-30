import 'dart:async';

import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import '../net/cliente.dart';
import '../pantallas/catalogo.dart';
import '../pantallas/estilo.dart';
import 'mesa_blackjack.dart';
import 'mesa_gofish.dart';
import 'mesa_minas.dart';
import 'mesa_loteria.dart';
import 'mesa_ajedrez.dart';
import 'circuito.dart';
import 'mesa_poker.dart';
import 'mesa_uno.dart';
import 'tapete.dart';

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
  int _segundos = 0;
  Timer? _cronometro;
  bool _terminado = false;

  @override
  void initState() {
    super.initState();
    _iniciarCronometro();
  }

  void _iniciarCronometro() {
    _cronometro?.cancel();
    _cronometro = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _terminado) return;
      setState(() => _segundos++);
    });
  }

  @override
  void dispose() {
    _cronometro?.cancel();
    super.dispose();
  }

  String _formatoTiempo(int total) {
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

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

    if (fin.isNotEmpty && !_terminado) {
      _terminado = true;
    } else if (fin.isEmpty && _terminado) {
      _terminado = false;
      _segundos = 0;
    }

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
                                  if (mounted && elegido != null) {
                                    enviar(elegido);
                                  }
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
      padding: EdgeInsets.all(juego == Juego.solitario && tel ? 10 : 18),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: tel ? 640 : 1040),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        juego.nombre,
                        style: tema.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: tinta,
                        ),
                      ),
                    ),
                    // Contador de tiempo
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: panel,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: borde),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.timer_outlined,
                            size: 16,
                            color: tinta,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _formatoTiempo(_segundos),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: tinta,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Tarjeta blanca limpia (sin fondo azul)
                Container(
                  padding: EdgeInsets.all(juego == Juego.solitario ? 12 : 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: borde, width: 1.4),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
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
                      if (fin.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _PodioPartida(estado: e),
                        const SizedBox(height: 16),
                      ],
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
                          fontWeight: FontWeight.w800,
                          color: tinta,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (juego == Juego.parchis)
                        Circuito(
                          estado: e,
                          opciones: opciones,
                          enviar: enviar,
                          esTv: !tel,
                        )
                      else if (juego == Juego.uno)
                        MesaUno(
                          estado: e,
                          opciones: opciones,
                          mano: mano,
                          enviar: enviar,
                          esTv: !tel,
                        )
                      else if (juego == Juego.ajedrez)
                        MesaAjedrez(
                          estado: e,
                          opciones: opciones,
                          mano: mano,
                          enviar: enviar,
                          esTv: !tel,
                        )
                      else if (juego == Juego.poker)
                        MesaPoker(
                          estado: e,
                          opciones: opciones,
                          mano: mano,
                          enviar: enviar,
                          esTv: !tel,
                        )
                      else if (juego == Juego.blackjack)
                        MesaBlackjack(
                          estado: e,
                          opciones: opciones,
                          enviar: enviar,
                          esTv: !tel,
                        )
                      else if (juego == Juego.minas)
                        MesaMinas(
                          estado: e,
                          opciones: opciones,
                          enviar: enviar,
                          esTv: !tel,
                        )
                      else if (col > 0)
                        InteractiveViewer(
                          minScale: 1,
                          maxScale: 3,
                          child: tablero(),
                        )
                      else if (juego == Juego.solitario && e['pilas'] != null)
                        Tapete(
                          estado: e,
                          opciones: opciones,
                          enviar: enviar,
                          esTv: !tel,
                        )
                      else if (juego == Juego.loteria)
                        MesaLoteria(
                          estado: e,
                          opciones: opciones,
                          mano: mano,
                          enviar: enviar,
                          esTv: !tel,
                        )
                      else if (juego == Juego.pesca)
                        MesaGoFish(
                          estado: e,
                          opciones: opciones,
                          mano: mano,
                          enviar: enviar,
                          esTv: !tel,
                        )
                      else
                        fichas(mesa),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Cómo se juega'),
                  leading: const Icon(Icons.menu_book_outlined, color: tinta),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(e['reglas'] as String),
                    ),
                  ],
                ),

                if (mano.isNotEmpty &&
                    juego != Juego.parchis &&
                    juego != Juego.uno &&
                    juego != Juego.ajedrez &&
                    juego != Juego.poker &&
                    juego != Juego.loteria &&
                    juego != Juego.minas &&
                    juego != Juego.pesca &&
                    juego != Juego.blackjack) ...[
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

                if (opciones.isNotEmpty &&
                    juego != Juego.parchis &&
                    juego != Juego.uno &&
                    juego != Juego.ajedrez &&
                    juego != Juego.poker &&
                    juego != Juego.loteria &&
                    juego != Juego.minas &&
                    juego != Juego.pesca &&
                    juego != Juego.blackjack) ...[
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
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: s == 'Cerrar intento'
                                  ? const Color(0xfffff1f2)
                                  : Colors.white,
                              foregroundColor: s == 'Cerrar intento'
                                  ? const Color(0xffbe123c)
                                  : tinta,
                              side: BorderSide(
                                color: s == 'Cerrar intento'
                                    ? const Color(0xfffecdd3)
                                    : borde,
                                width: 1.4,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: Icon(
                              s == 'Deshacer'
                                  ? Icons.undo_rounded
                                  : s == 'Nueva partida'
                                  ? Icons.refresh_rounded
                                  : s == 'Cerrar intento'
                                  ? Icons.flag_outlined
                                  : Icons.play_arrow_rounded,
                              size: 18,
                            ),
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
                                        style: FilledButton.styleFrom(
                                          backgroundColor: tinta,
                                        ),
                                        onPressed: () => Navigator.pop(d, true),
                                        child: Text(s),
                                      ),
                                    ],
                                  ),
                                );
                                if (!mounted || aceptar != true) return;
                                if (s == 'Nueva partida') {
                                  setState(() => _segundos = 0);
                                }
                              }
                              enviar(i);
                            },
                            label: Text(
                              s,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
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
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: tinta),
                      onPressed: c.volverLobby,
                      child: const Text('Elegir otro juego'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PodioPartida extends StatelessWidget {
  final Map<String, dynamic> estado;
  const _PodioPartida({required this.estado});

  @override
  Widget build(BuildContext context) {
    final marcador = List.from(estado['marcador'] as List);
    final podioNombres = List<String>.from(estado['podio'] ?? []);

    // Ordena según el podio oficial (ej. Parchís) o por puntos de mayor a menor
    final ordenados = podioNombres.isNotEmpty
        ? [
            for (final nombre in podioNombres)
              ...marcador.where((m) => m['nombre'] == nombre),
          ]
        : (List.from(marcador)..sort(
            (a, b) => (b['puntos'] as int).compareTo(a['puntos'] as int),
          ));

    Widget escalon(int pos, double altura, Color color) {
      if (pos >= ordenados.length) return const SizedBox();
      final j = ordenados[pos];
      return Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AvatarJugador(indice: j['avatar'] as int? ?? pos, tamano: 44),
            const SizedBox(height: 6),
            Text(
              j['nombre'] as String,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, color: tinta),
            ),
            const SizedBox(height: 6),
            Container(
              height: altura,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
              ),
              child: Text(
                '${pos + 1}.º',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borde),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (ordenados.length >= 2)
                escalon(1, 64, const Color(0xff94a3b8)), // 2.º Plata
              escalon(0, 92, const Color(0xfff59e0b)), // 1.º Oro
              if (ordenados.length >= 3)
                escalon(2, 48, const Color(0xffb45309)), // 3.º Bronce
            ],
          ),
          if (ordenados.length > 3)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                '4.º ${ordenados[3]['nombre']}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: tintaSuave,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
