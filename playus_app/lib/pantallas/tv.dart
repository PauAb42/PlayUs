import 'dart:async';

import 'sala_espera.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../juegos/registro.dart';
import '../net/cliente.dart';
import 'estilo.dart';

class PantallaTv extends StatefulWidget {
  const PantallaTv({super.key});

  @override
  State<PantallaTv> createState() => _PantallaTvState();
}

class _PantallaTvState extends State<PantallaTv> {
  bool _estabaEnPartida = false;
  int _cuenta = 0;
  Timer? _timerCuenta;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final c = context.read<Cliente>();
      if (await c.conectar()) c.crearSala();
    });
  }

  @override
  void dispose() {
    _timerCuenta?.cancel();
    super.dispose();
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

    final size = MediaQuery.sizeOf(context);
    final margenH = size.width * 0.05;
    final margenV = size.height * 0.05;

    if (c.lobby == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: FondoAnimado(
          child: Center(
            child: c.error != null
                ? Text(
                    c.error!,
                    style: const TextStyle(
                      fontSize: 22,
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                : const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: tinta),
                      SizedBox(height: 18),
                      Text(
                        'Preparando mesa de juegos…',
                        style: TextStyle(fontSize: 20, color: tintaSuave),
                      ),
                    ],
                  ),
          ),
        ),
      );
    }

    // T2: Cuenta regresiva
    if (c.enPartida && _cuenta > 0) {
      return Scaffold(
        backgroundColor: tinta,
        body: _CuentaRegresivaTv(c: c, cuenta: _cuenta),
      );
    }

    // T4: Resultados
    final estado = c.estadoPublico;
    if (c.enPartida &&
        estado != null &&
        (estado['fase'] == 'resultados' || estado['terminado'] == true)) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: FondoAnimado(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: margenH,
              vertical: margenV,
            ),
            child: _ResultadosTv(c: c, estado: estado),
          ),
        ),
      );
    }

    // T3: Mesa en vivo
    if (c.enPartida && estado != null) {
      final vista = vistasTv[c.juegoActivo];
      return Scaffold(
        backgroundColor: Colors.white,
        body: FondoAnimado(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: margenH,
              vertical: margenV,
            ),
            child: vista != null
                ? vista(c)
                : Center(
                    child: Text(
                      'Vista de TV en construcción: ${c.juegoActivo}',
                      style: const TextStyle(fontSize: 24, color: tinta),
                    ),
                  ),
          ),
        ),
      );
    }

    // T1: Sala de espera (solo lectura)
    return Scaffold(
      backgroundColor: Colors.white,
      body: SalaEspera(lobby: c.lobby!),
    );
  }
}

class _CuentaRegresivaTv extends StatelessWidget {
  final Cliente c;
  final int cuenta;
  const _CuentaRegresivaTv({required this.c, required this.cuenta});

  @override
  Widget build(BuildContext context) {
    final jugadores = (c.lobby?['jugadores'] as List?) ?? [];
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            (c.juegoActivo ?? 'PARTIDA').toUpperCase(),
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 20),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(
              '$cuenta',
              key: ValueKey(cuenta),
              style: const TextStyle(
                color: lima,
                fontSize: 160,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
          ),
          const SizedBox(height: 36),
          Wrap(
            spacing: 20,
            children: [
              for (int i = 0; i < jugadores.length; i++)
                Column(
                  children: [
                    AvatarJugador(indice: jugadores[i]['avatar'] as int? ?? i, tamano: 64),
                    const SizedBox(height: 8),
                    Text(
                      jugadores[i]['nombre'] as String,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ResultadosTv extends StatelessWidget {
  final Cliente c;
  final dynamic estado;
  const _ResultadosTv({required this.c, required this.estado});

  @override
  Widget build(BuildContext context) {
    final jugadores = (c.lobby?['jugadores'] as List?) ?? [];
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text('🏆', style: TextStyle(fontSize: 64)),
        const SizedBox(height: 12),
        const Text(
          'FIN DE LA PARTIDA',
          style: TextStyle(
            fontSize: 42,
            fontWeight: FontWeight.w900,
            color: tinta,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 32),
        Wrap(
          spacing: 24,
          runSpacing: 16,
          alignment: WrapAlignment.center,
          children: [
            for (int i = 0; i < jugadores.length; i++)
              Container(
                width: 220,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: i == 0 ? Colors.amber : borde,
                    width: i == 0 ? 3 : 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '${i + 1}.º',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: tintaSuave,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AvatarJugador(indice: jugadores[i]['avatar'] as int? ?? i, tamano: 60),
                    const SizedBox(height: 10),
                    Text(
                      jugadores[i]['nombre'] as String,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: tinta,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 40),
        const Text(
          'El anfitrión decide qué sigue…',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: tintaSuave,
          ),
        ),
      ],
    );
  }
}
