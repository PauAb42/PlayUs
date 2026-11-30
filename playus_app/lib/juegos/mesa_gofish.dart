import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../pantallas/estilo.dart';

class MesaGoFish extends StatefulWidget {
  final Map<String, dynamic> estado;
  final List<String> opciones;
  final List<String> mano;
  final ValueChanged<int> enviar;
  final bool esTv;

  const MesaGoFish({
    super.key,
    required this.estado,
    required this.opciones,
    required this.mano,
    required this.enviar,
    this.esTv = false,
  });

  @override
  State<MesaGoFish> createState() => _MesaGoFishState();
}

class _MesaGoFishState extends State<MesaGoFish> {
  String? _valorElegido;
  int _ultimoSeq = 0;
  Map? _eventoVisible;
  Timer? _timerEvento;

  @override
  void initState() {
    super.initState();
    _revisarEvento();
  }

  @override
  void didUpdateWidget(MesaGoFish old) {
    super.didUpdateWidget(old);
    if (old.estado['revision'] != widget.estado['revision']) {
      _valorElegido = null;
    }
    _revisarEvento();
  }

  void _revisarEvento() {
    final ev = widget.estado['evento'] as Map?;
    if (ev == null) return;
    final seq = ev['seq'] as int? ?? 0;
    if (seq > _ultimoSeq) {
      _ultimoSeq = seq;
      _timerEvento?.cancel();
      setState(() => _eventoVisible = ev);
      _timerEvento = Timer(const Duration(milliseconds: 2200), () {
        if (mounted) setState(() => _eventoVisible = null);
      });
    }
  }

  @override
  void dispose() {
    _timerEvento?.cancel();
    super.dispose();
  }

  String _valorDeCarta(String c) =>
      c.length > 1 ? c.substring(0, c.length - 1) : c;

  @override
  Widget build(BuildContext context) {
    final e = widget.estado;
    final lago = (e['lago'] as int?) ?? 0;
    final cantidades = List<int>.from(e['cantidades'] ?? []);
    final librosRaw = (e['libros'] as List?) ?? [];
    final marcador = List.from(e['marcador'] as List);
    final turno = e['turno'] as String?;

    final idxPescar = widget.opciones.indexOf('Pescar');

    // Jugadores a los que se les puede pedir el valor seleccionado
    final destinos = <(String nombre, int opcionIdx)>[];
    if (!widget.esTv && _valorElegido != null) {
      final prefijo = 'Pedir $_valorElegido a ';
      for (int i = 0; i < widget.opciones.length; i++) {
        if (widget.opciones[i].startsWith(prefijo)) {
          destinos.add((widget.opciones[i].substring(prefijo.length), i));
        }
      }
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Mesa de Lago azul radial (estilo Solitario / Poker)
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: widget.esTv ? 780 : 560),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.esTv ? 22 : 12,
                    vertical: widget.esTv ? 22 : 16,
                  ),
                  decoration: BoxDecoration(
                    gradient: const RadialGradient(
                      center: Alignment(0, -0.1),
                      radius: 1.05,
                      colors: [Color(0xff0284c7), Color(0xff0c4a6e)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: const Color(0xff38bdf8).withValues(alpha: 0.6),
                      width: widget.esTv ? 4 : 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xff0284c7).withValues(alpha: 0.25),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Cuadrícula adaptable de jugadores (hasta 6 sin overflow)
                      if (marcador.isNotEmpty)
                        LayoutBuilder(
                          builder: (_, box) {
                            final total = marcador.length;
                            final cols = widget.esTv
                                ? math.min(total, 6)
                                : (total <= 2 ? 2 : 3);
                            final gap = widget.esTv ? 10.0 : 6.0;
                            final ancho =
                                (box.maxWidth - gap * (cols - 1)) / cols;

                            return Wrap(
                              alignment: WrapAlignment.center,
                              spacing: gap,
                              runSpacing: gap,
                              children: [
                                for (int i = 0; i < total; i++)
                                  SizedBox(
                                    width: ancho,
                                    child: _JugadorGoFish(
                                      nombre: marcador[i]['nombre'] as String,
                                      avatar:
                                          marcador[i]['avatar'] as int? ?? i,
                                      cartas: i < cantidades.length
                                          ? cantidades[i]
                                          : 0,
                                      cuartetos:
                                          marcador[i]['puntos'] as int? ?? 0,
                                      libros: i < librosRaw.length
                                          ? List<String>.from(
                                              librosRaw[i] as List,
                                            )
                                          : const [],
                                      enTurno: marcador[i]['nombre'] == turno,
                                      esTv: widget.esTv,
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      SizedBox(height: widget.esTv ? 24 : 16),

                      // Centro: El Lago (mazo para pescar)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              if (lago > 2)
                                Transform.translate(
                                  offset: const Offset(-5, 4),
                                  child: _ReversoLago(
                                    ancho: widget.esTv ? 86 : 64,
                                  ),
                                ),
                              if (lago > 0)
                                _ReversoLago(ancho: widget.esTv ? 86 : 64)
                              else
                                Container(
                                  width: widget.esTv ? 86 : 64,
                                  height: (widget.esTv ? 86 : 64) * 1.4,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.white24,
                                      width: 1.4,
                                    ),
                                  ),
                                  child: const Text(
                                    'Vacío',
                                    style: TextStyle(
                                      color: Colors.white60,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              Positioned(
                                right: -8,
                                bottom: -8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xfffbbf24),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Text(
                                    '$lago',
                                    style: const TextStyle(
                                      color: tinta,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 18),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'EL LAGO',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11.5,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$lago cartas',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: widget.esTv ? 22 : 17,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '4 iguales = 1 punto',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Animación flotante de Acierto / ¡A pescar! / ¡Cuarteto!
                if (_eventoVisible != null)
                  TweenAnimationBuilder<double>(
                    key: ValueKey('ev_$_ultimoSeq'),
                    tween: Tween(begin: 0.5, end: 1.0),
                    duration: const Duration(milliseconds: 340),
                    curve: Curves.elasticOut,
                    builder: (_, s, child) =>
                        Transform.scale(scale: s, child: child),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: _eventoVisible!['tipo'] == 'libro'
                            ? const Color(0xfff59e0b)
                            : _eventoVisible!['tipo'] == 'acierto'
                            ? const Color(0xff16a34a)
                            : const Color(0xff0369a1),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white, width: 2.2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 16,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _eventoVisible!['tipo'] == 'libro'
                                ? Icons.emoji_events_rounded
                                : _eventoVisible!['tipo'] == 'acierto'
                                ? Icons.check_circle_rounded
                                : Icons.waves_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              _eventoVisible!['texto'] as String? ?? '',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // Zona interactiva del celular
        if (!widget.esTv) ...[
          const SizedBox(height: 14),

          // Paso 2: Si ya eligió una carta de su mano, elige a qué jugador pedirla
          if (destinos.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xff0284c7), width: 1.6),
              ),
              child: Column(
                children: [
                  Text(
                    '¿A quién le pides $_valorElegido?',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 14.5,
                      color: tinta,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (nombre, idx) in destinos)
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xff0284c7),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            setState(() => _valorElegido = null);
                            widget.enviar(idx);
                          },
                          icon: const Icon(Icons.person_rounded, size: 17),
                          label: Text(
                            nombre,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            )
          else if (idxPescar >= 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xff0284c7),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                ),
                onPressed: () => widget.enviar(idxPescar),
                icon: const Icon(Icons.waves_rounded),
                label: const Text(
                  'Pescar del lago',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            )
          else if (widget.opciones.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Text(
                'Toca una carta de tu mano para pedirla',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: tintaSuave,
                ),
              ),
            ),

          // Mano del jugador ordenada por valor
          if (widget.mano.isNotEmpty)
            SizedBox(
              height: 126,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                itemCount: widget.mano.length,
                separatorBuilder: (_, __) => const SizedBox(width: 7),
                itemBuilder: (_, i) {
                  final carta = widget.mano[i];
                  final val = _valorDeCarta(carta);
                  final puedePedir = widget.opciones.any(
                    (o) => o.startsWith('Pedir $val a '),
                  );
                  final seleccionada = _valorElegido == val;

                  return GestureDetector(
                    onTap: puedePedir
                        ? () => setState(() {
                            _valorElegido = seleccionada ? null : val;
                          })
                        : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      transform: Matrix4.translationValues(
                        0,
                        seleccionada ? -12 : 0,
                        0,
                      ),
                      child: _NaipeGoFish(
                        valor: carta,
                        ancho: 70,
                        resaltada: seleccionada,
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ],
    );
  }
}

class _JugadorGoFish extends StatelessWidget {
  final String nombre;
  final int avatar;
  final int cartas;
  final int cuartetos;
  final List<String> libros;
  final bool enTurno;
  final bool esTv;

  const _JugadorGoFish({
    required this.nombre,
    required this.avatar,
    required this.cartas,
    required this.cuartetos,
    required this.libros,
    required this.enTurno,
    required this.esTv,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: EdgeInsets.symmetric(
        horizontal: esTv ? 8 : 6,
        vertical: esTv ? 8 : 6,
      ),
      decoration: BoxDecoration(
        color: enTurno
            ? Colors.white.withValues(alpha: 0.20)
            : Colors.black.withValues(alpha: 0.20),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: enTurno ? const Color(0xfffbbf24) : Colors.white24,
          width: enTurno ? 2.2 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              AvatarJugador(indice: avatar, tamano: esTv ? 34 : 26),
              Positioned(
                right: -6,
                bottom: -3,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: tinta,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white, width: 1.1),
                  ),
                  child: Text(
                    '$cartas',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            nombre,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: esTv ? 13 : 11.5,
            ),
          ),
          Text(
            '$cuartetos ${cuartetos == 1 ? 'cuarteto' : 'cuartetos'}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: cuartetos > 0 ? const Color(0xfffde68a) : Colors.white70,
              fontSize: esTv ? 11.5 : 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (esTv && libros.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 3,
              runSpacing: 3,
              children: [
                for (final v in libros)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xfffbbf24),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      v,
                      style: const TextStyle(
                        color: tinta,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ReversoLago extends StatelessWidget {
  final double ancho;
  const _ReversoLago({required this.ancho});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ancho,
      height: ancho * 1.4,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff0369a1), Color(0xff0ea5e9)],
          ),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Center(
          child: Icon(
            Icons.waves_rounded,
            color: Colors.white.withValues(alpha: 0.85),
            size: ancho * 0.44,
          ),
        ),
      ),
    );
  }
}

class _NaipeGoFish extends StatelessWidget {
  final String valor;
  final double ancho;
  final bool resaltada;

  const _NaipeGoFish({
    required this.valor,
    required this.ancho,
    this.resaltada = false,
  });

  @override
  Widget build(BuildContext context) {
    final alto = ancho * 1.40;
    final palo = valor.isEmpty ? '' : valor.substring(valor.length - 1);
    final numero = valor.length > 1
        ? valor.substring(0, valor.length - 1)
        : valor;
    final esRoja = palo == '♦' || palo == '♥';
    final colorTexto = esRoja
        ? const Color(0xffc92a2a)
        : const Color(0xff0f172a);

    return Container(
      width: ancho,
      height: alto,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: resaltada ? const Color(0xff0284c7) : const Color(0xffcbd5e1),
          width: resaltada ? 2.6 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: (resaltada ? const Color(0xff0284c7) : Colors.black)
                .withValues(alpha: resaltada ? 0.35 : 0.16),
            blurRadius: resaltada ? 10 : 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Stack(
          children: [
            Align(
              alignment: Alignment.topLeft,
              child: Text(
                '$numero$palo',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: colorTexto,
                  fontSize: ancho * 0.27,
                  height: 1.0,
                ),
              ),
            ),
            Align(
              alignment: const Alignment(0, 0.30),
              child: Text(
                palo,
                style: TextStyle(
                  color: colorTexto,
                  fontSize: ancho * 0.54,
                  height: 1.0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
