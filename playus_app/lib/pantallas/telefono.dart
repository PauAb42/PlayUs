import 'catalogo.dart';
import 'sala_espera.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../juegos/registro.dart';
import '../net/cliente.dart';
import 'estilo.dart';

class PantallaTelefono extends StatefulWidget {
  final String? codigoInicial;
  final bool desdeQr;
  const PantallaTelefono({super.key, this.codigoInicial, this.desdeQr = false});

  @override
  State<PantallaTelefono> createState() => _PantallaTelefonoState();
}

class _PantallaTelefonoState extends State<PantallaTelefono> {
  int avatarElegido = 0;
  final _nombre = TextEditingController();
  final _host = TextEditingController();
  late final List<TextEditingController> _letras;
  late final List<FocusNode> _focos;

  bool _estabaEnPartida = false;
  int _cuenta = 0;
  Timer? _timerCuenta;

  @override
  void initState() {
    super.initState();
    final inicial = (widget.codigoInicial ?? '').toUpperCase();
    _letras = List.generate(
      4,
      (i) => TextEditingController(text: i < inicial.length ? inicial[i] : ''),
    );
    _focos = List.generate(4, (_) => FocusNode());
  }

  @override
  void dispose() {
    _timerCuenta?.cancel();
    _nombre.dispose();
    _host.dispose();
    for (final c in _letras) {
      c.dispose();
    }
    for (final f in _focos) {
      f.dispose();
    }
    super.dispose();
  }

  String get _codigoCompleto => widget.desdeQr
      ? (widget.codigoInicial ?? '').toUpperCase()
      : _letras.map((c) => c.text.trim().toUpperCase()).join();

  int _miIndice(Cliente c) {
    final jugadores = (c.lobby?['jugadores'] as List?) ?? [];
    final idx = jugadores.indexWhere((j) => j['id'] == c.jugadorId);
    return idx < 0 ? avatarElegido : jugadores[idx]['avatar'] as int? ?? idx;
  }

  void _iniciarCuentaRegresiva() {
    _timerCuenta?.cancel();
    setState(() => _cuenta = 3);
    _timerCuenta = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_cuenta <= 1) {
        t.cancel();
        setState(() => _cuenta = 0);
      } else {
        setState(() => _cuenta--);
      }
    });
  }

  Future<void> _unirse() async {
    final c = context.read<Cliente>();
    if (!kIsWeb && _host.text.trim().isNotEmpty) c.host = _host.text.trim();
    if (!c.conectado && !await c.conectar()) return;
    c.unirse(_codigoCompleto, _nombre.text.trim(), avatar: avatarElegido);
  }

  Future<void> _confirmarSalida() async {
    final salir = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('¿Salir de la sala?'),
        content: const Text('¿Seguro? Perderás tu lugar en la partida.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );
    if (salir == true && mounted) {
      context.read<Cliente>().volverAlLobby();
    }
  }

  void _abrirSelectorJuego(Cliente c) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => ListenableBuilder(
        listenable: c,
        builder: (_, child) {
          final l = c.lobby!;
          final jugadores = (l['jugadores'] as List).where(
            (j) => j['conectado'] != false,
          );
          final juegos = (l['juegos'] as List)
              .where((g) => g['id'] != 'prueba')
              .toList();
          bool admite(dynamic g) =>
              (l['permitirAnfitrionSolo'] == true && jugadores.length == 1) ||
              (jugadores.length >= g['min'] && jugadores.length <= g['max']);
          final ordenados = [
            ...juegos.where(admite),
            ...juegos.where((g) => !admite(g)),
          ];
          final juegoActual = l['juegoId'];
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            maxChildSize: 0.9,
            builder: (_, scroll) => ListView(
              controller: scroll,
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Elegir juego',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: tinta,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Al tocar un juego, la TV se actualiza al instante.',
                  style: TextStyle(color: tintaSuave),
                ),
                const SizedBox(height: 16),
                for (final g in ordenados) ...[
                  Builder(
                    builder: (_) {
                      final min = g['min'] as int;
                      final max = g['max'] as int;
                      final disponible = admite(g);
                      final activo = g['id'] == juegoActual;
                      final ficha = Juego.values
                          .where((j) => j.name == g['id'])
                          .firstOrNull;
                      final motivo = jugadores.length < min
                          ? 'Necesita al menos $min jugadores'
                          : 'Máximo $max jugadores';

                      return Opacity(
                        opacity: disponible ? 1.0 : 0.45,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: activo ? tinta : panel,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: activo ? tinta : borde),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: ficha?.color ?? lila,
                              child: Icon(
                                ficha?.icono ?? Icons.casino,
                                color: tinta,
                              ),
                            ),
                            title: Text(
                              g['nombre'] as String,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: activo ? Colors.white : tinta,
                              ),
                            ),
                            subtitle: Text(
                              disponible
                                  ? (jugadores.length == 1 && min > 1
                                        ? 'Con rival automático'
                                        : rangoJuego(g))
                                  : motivo,
                              style: TextStyle(
                                color: activo ? Colors.white70 : tintaSuave,
                              ),
                            ),
                            trailing: Icon(
                              activo
                                  ? Icons.check_circle_rounded
                                  : Icons.chevron_right_rounded,
                              color: activo ? lima : tintaSuave,
                            ),
                            onTap: () {
                              c.elegirJuego(g['id'] as String);
                              Navigator.pop(sheetCtx);
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<Cliente>();

    if (c.enPartida && !_estabaEnPartida) {
      _estabaEnPartida = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _iniciarCuentaRegresiva();
      });
    } else if (!c.enPartida && _estabaEnPartida) {
      _estabaEnPartida = false;
      _timerCuenta?.cancel();
      _cuenta = 0;
    }

    final miIdx = _miIndice(c);
    final miColor = colorDeJugador(miIdx);

    // C3: Cuenta regresiva (fondo del color del jugador)
    if (c.jugadorId != null && c.enPartida && _cuenta > 0) {
      return Scaffold(
        backgroundColor: miColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AvatarJugador(indice: miIdx, tamano: 84),
              const SizedBox(height: 16),
              Text(
                '$_cuenta',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 130,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Text(
                '¡Mira la TV!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget cuerpo;
    if (c.jugadorId == null) {
      cuerpo = _vistaUnirse(c);
    } else if (c.enPartida && c.estadoPrivado != null) {
      final estado = c.estadoPrivado!;
      if (estado['fase'] == 'resultados' || estado['terminado'] == true) {
        cuerpo = _vistaResultados(c);
      } else {
        final vista = vistasTelefono[c.juegoActivo];
        cuerpo = vista != null
            ? vista(c)
            : Center(
                child: Text(
                  'Control en construcción: ${c.juegoActivo}',
                  style: const TextStyle(fontSize: 18),
                ),
              );
      }
    } else {
      cuerpo = _vistaLobby(c, miIdx);
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: primario,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            if (c.jugadorId != null) ...[
              AvatarJugador(indice: miIdx, tamano: 32),
              const SizedBox(width: 10),
            ],
            Text(
              c.codigo != null ? 'PlayUs | ${c.codigo}' : 'PlayUs',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          if (c.jugadorId != null)
            TextButton(
              onPressed: _confirmarSalida,
              child: const Text(
                'Salir',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (c.jugadorId != null && !c.conectado)
              Container(
                width: double.infinity,
                color: Colors.amber.shade700,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Reconectando…',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextButton(
                      onPressed: c.reanudar,
                      child: const Text(
                        'Reintentar',
                        style: TextStyle(
                          color: Colors.white,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(child: cuerpo),
          ],
        ),
      ),
    );
  }

  // C1: Unirse
  Widget _vistaUnirse(Cliente c) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Unirse a una sala',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: tinta,
                ),
              ),
              const SizedBox(height: 20),
              if (widget.desdeQr) ...[
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: panel,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borde),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'SALA',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: tintaSuave,
                          letterSpacing: 1.4,
                        ),
                      ),
                      Text(
                        _codigoCompleto,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 6,
                          color: tinta,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                const Text(
                  'Código de 4 letras',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: tintaSuave,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int i = 0; i < 4; i++) ...[
                      SizedBox(
                        width: 58,
                        child: TextField(
                          controller: _letras[i],
                          focusNode: _focos[i],
                          textAlign: TextAlign.center,
                          maxLength: 1,
                          textCapitalization: TextCapitalization.characters,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                          decoration: const InputDecoration(counterText: ''),
                          onChanged: (v) {
                            if (v.isNotEmpty && i < 3) {
                              _focos[i + 1].requestFocus();
                            } else if (v.isEmpty && i > 0) {
                              _focos[i - 1].requestFocus();
                            }
                          },
                        ),
                      ),
                      if (i < 3) const SizedBox(width: 10),
                    ],
                  ],
                ),
              ],
              const SizedBox(height: 20),
              TextField(
                controller: _nombre,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Tu nombre'),
              ),
              const SizedBox(height: 18),
              const Text(
                'Elige tu avatar',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: tinta,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (i, n) in [
                    'Nova',
                    'Orbit',
                    'Pixel',
                    'Cobre',
                    'Cosmo',
                    'Brisa',
                  ].indexed)
                    Semantics(
                      selected: avatarElegido == i,
                      button: true,
                      label: n,
                      child: Tooltip(
                        message: n,
                        child: InkWell(
                          onTap: () => setState(() => avatarElegido = i),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: avatarElegido == i ? lila : panel,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: avatarElegido == i ? primario : borde,
                              ),
                            ),
                            child: AvatarJugador(indice: i, tamano: 42),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (!kIsWeb) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _host,
                  decoration: const InputDecoration(
                    labelText: 'IP del servidor (ej. 192.168.1.10)',
                  ),
                ),
              ],
              const SizedBox(height: 22),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: primario),
                onPressed: _unirse,
                child: const Text('UNIRME'),
              ),
              if (c.error != null) ...[
                const SizedBox(height: 14),
                Text(
                  c.error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // C2: Sala de espera (diferenciada para Jugador vs Anfitrión)
  Widget _vistaLobby(Cliente c, int miIdx) {
    final l = c.lobby;
    if (l == null) return const Center(child: CircularProgressIndicator());

    final jugadores = l['jugadores'] as List;
    final juegos = l['juegos'] as List;
    final juegoId = l['juegoId'] as String?;
    final elegido = juegos.where((g) => g['id'] == juegoId).firstOrNull;
    final anfitrion = jugadores
        .where((j) => j['id'] == l['anfitrionId'])
        .firstOrNull;

    final cantidad = jugadores.where((j) => j['conectado'] != false).length;
    final solo = l['permitirAnfitrionSolo'] == true && cantidad == 1;
    final puedeIniciar =
        elegido != null &&
        (solo ||
            (cantidad >= (elegido['min'] as int) &&
                cantidad <= (elegido['max'] as int)));

    String motivoBloqueo = '';
    if (elegido == null) {
      motivoBloqueo = 'Primero elige un juego';
    } else if (jugadores.length < (elegido['min'] as int)) {
      final faltan = (elegido['min'] as int) - jugadores.length;
      motivoBloqueo =
          'Falta${faltan == 1 ? '' : 'n'} $faltan jugador${faltan == 1 ? '' : 'es'}';
    } else if (jugadores.length > (elegido['max'] as int)) {
      motivoBloqueo = 'Máximo ${elegido['max']} jugadores para este juego';
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xfff1ecfa),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    AvatarJugador(indice: miIdx, tamano: 60),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            jugadores
                                    .where((j) => j['id'] == c.jugadorId)
                                    .firstOrNull?['nombre'] ??
                                'Mi lugar',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 24,
                              color: tinta,
                            ),
                          ),
                          Text(
                            'Sala ${c.codigo} · ${c.esAnfitrion ? 'Anfitrión' : 'Jugador'}',
                            style: const TextStyle(
                              color: primario,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.sports_esports_outlined),
                label: const Text('Probar los juegos'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(
                        title: const Text('Elige un juego para probar'),
                      ),
                      body: const SafeArea(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.all(20),
                          child: Catalogo(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (!c.esAnfitrion)
                Text(
                  elegido == null
                      ? 'Esperando a que ${anfitrion?['nombre'] ?? 'el anfitrión'} elija el juego…'
                      : 'Juego: ${elegido['nombre']}. Esperando a que inicie…',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: tintaSuave, fontSize: 15),
                ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: panel,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borde),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < jugadores.length; i++)
                      ListTile(
                        dense: true,
                        leading: AvatarJugador(
                          indice: jugadores[i]['avatar'] as int? ?? i,
                          tamano: 36,
                          esAnfitrion: jugadores[i]['id'] == l['anfitrionId'],
                        ),
                        title: Text(
                          '${jugadores[i]['nombre']}${jugadores[i]['id'] == c.jugadorId ? ' (tú)' : ''}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Zona del pulgar (solo anfitrión ve controles)
        if (c.esAnfitrion)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: borde)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    side: const BorderSide(color: tinta, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => _abrirSelectorJuego(c),
                  icon: const Icon(Icons.sports_esports_rounded, color: tinta),
                  label: Text(
                    elegido == null
                        ? 'Elegir juego'
                        : 'Juego: ${elegido['nombre']} (Cambiar)',
                    style: const TextStyle(
                      color: tinta,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: primario),
                  onPressed: puedeIniciar ? c.iniciar : null,
                  child: const Text('INICIAR PARTIDA'),
                ),
                if (!puedeIniciar) ...[
                  const SizedBox(height: 6),
                  Text(
                    motivoBloqueo,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: tintaSuave,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  // C5: Resultados
  Widget _vistaResultados(Cliente c) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '🎉',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 56),
          ),
          const SizedBox(height: 12),
          const Text(
            'Fin de la partida',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: tinta,
            ),
          ),
          const SizedBox(height: 28),
          if (c.esAnfitrion) ...[
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: primario),
              onPressed: c.iniciar,
              child: const Text('Jugar otra vez'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: () => _abrirSelectorJuego(c),
              child: const Text('Elegir otro juego'),
            ),
          ] else
            const Text(
              'Esperando al anfitrión…',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: tintaSuave,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}
