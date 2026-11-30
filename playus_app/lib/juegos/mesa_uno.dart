import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../pantallas/estilo.dart';

class MesaUno extends StatefulWidget {
  final Map<String, dynamic> estado;
  final List<String> opciones;
  final List<String> mano;
  final ValueChanged<int> enviar;
  final bool esTv;

  const MesaUno({
    super.key,
    required this.estado,
    required this.opciones,
    required this.mano,
    required this.enviar,
    this.esTv = false,
  });

  @override
  State<MesaUno> createState() => _MesaUnoState();
}

class _MesaUnoState extends State<MesaUno> with SingleTickerProviderStateMixin {
  late final AnimationController _giroSentido;
  String? _comodinPendiente;
  int _ultimoSeqCastigo = 0;
  Map? _castigoVisible;
  Timer? _timerCastigo;

  static const coloresUno = {
    'Rojo': Color(0xffe52521),
    'Azul': Color(0xff0065bd),
    'Verde': Color(0xff3ca337),
    'Amarillo': Color(0xfff5c400),
  };

  @override
  void initState() {
    super.initState();
    _giroSentido = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
    _revisarCastigo();
  }

  @override
  void didUpdateWidget(MesaUno old) {
    super.didUpdateWidget(old);
    if (old.estado['revision'] != widget.estado['revision']) {
      _comodinPendiente = null;
    }
    _revisarCastigo();
  }

  void _revisarCastigo() {
    final castigo = widget.estado['castigo'] as Map?;
    if (castigo == null) return;
    final seq = castigo['seq'] as int? ?? 0;
    if (seq > _ultimoSeqCastigo) {
      _ultimoSeqCastigo = seq;
      _timerCastigo?.cancel();
      setState(() => _castigoVisible = castigo);
      _timerCastigo = Timer(const Duration(milliseconds: 1600), () {
        if (mounted) setState(() => _castigoVisible = null);
      });
    }
  }

  @override
  void dispose() {
    _timerCastigo?.cancel();
    _giroSentido.dispose();
    super.dispose();
  }

  Color _colorPorNombre(String nombre) =>
      coloresUno[nombre] ?? const Color(0xff1e293b);

  int _indiceCartaEnOpciones(String carta) {
    if (carta == 'Comodín') {
      return widget.opciones.indexWhere((o) => o.startsWith('Comodín → '));
    }
    return widget.opciones.indexOf(carta);
  }

  void _tocarCarta(String carta) {
    if (widget.esTv) return;
    if (carta == 'Comodín') {
      if (_indiceCartaEnOpciones(carta) >= 0) {
        setState(() => _comodinPendiente = carta);
      }
      return;
    }
    final idx = widget.opciones.indexOf(carta);
    if (idx >= 0) widget.enviar(idx);
  }

  void _elegirColor(String colorNombre) {
    final prefijo = _comodinPendiente != null
        ? '$_comodinPendiente → $colorNombre'
        : 'Elegir $colorNombre';
    final idx = widget.opciones.indexOf(prefijo);
    if (idx >= 0) {
      setState(() => _comodinPendiente = null);
      widget.enviar(idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.estado;
    final cartaCima = (e['cartaCima'] as String?) ?? '';
    final colorActivo = (e['colorActivo'] as String?) ?? 'Rojo';
    final sentido = (e['sentido'] as int?) ?? 1;
    final mazoRestante = (e['mazoRestante'] as int?) ?? 0;
    final eligeColor = e['eligeColor'] == true;
    final cantidades = List<int>.from(e['cantidades'] ?? []);
    final marcador = List.from(e['marcador'] as List);
    final turno = e['turno'] as String?;

    final idxRobar = widget.opciones.indexOf('Robar una carta');
    final idxGritarUno = widget.opciones.indexOf('Gritar UNO');
    final idxAtraparUno = widget.opciones.indexOf('Atrapar UNO (+2)');
    final colorMesa = _colorPorNombre(colorActivo);
    final pedirColor = !widget.esTv && (_comodinPendiente != null || eligeColor);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Mesa principal con animación de +2 / +4
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: widget.esTv ? 24 : 14,
                vertical: widget.esTv ? 26 : 18,
              ),
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.0,
                  colors: [
                    colorMesa.withValues(alpha: 0.22),
                    const Color(0xff0f172a).withValues(alpha: 0.94),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: colorMesa.withValues(alpha: 0.7),
                  width: 2.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: colorMesa.withValues(alpha: 0.22),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  if (marcador.isNotEmpty)
                    LayoutBuilder(
                      builder: (_, box) {
                        final total = marcador.length;
                        final cols = widget.esTv
                            ? math.min(total, 6)
                            : (total <= 2 ? 2 : 3);
                        final gap = widget.esTv ? 10.0 : 6.0;
                        final anchoFicha =
                            (box.maxWidth - gap * (cols - 1)) / cols;

                        return Wrap(
                          alignment: WrapAlignment.center,
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (int i = 0; i < total; i++)
                              SizedBox(
                                width: anchoFicha,
                                child: _FichaJugadorUno(
                                  nombre: marcador[i]['nombre'] as String,
                                  avatar: marcador[i]['avatar'] as int? ?? i,
                                  cartas: i < cantidades.length
                                      ? cantidades[i]
                                      : 0,
                                  enTurno: marcador[i]['nombre'] == turno,
                                  esTv: widget.esTv,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  SizedBox(height: widget.esTv ? 28 : 18),

                  SizedBox(
                    height: widget.esTv ? 185 : 145,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: _giroSentido,
                          builder: (_, __) {
                            final ang =
                                _giroSentido.value * 2 * math.pi * sentido;
                            return Transform.rotate(
                              angle: ang,
                              child: CustomPaint(
                                size: Size(
                                  widget.esTv ? 240 : 185,
                                  widget.esTv ? 240 : 185,
                                ),
                                painter: _AnilloSentidoPainter(
                                  color: colorMesa,
                                  sentido: sentido,
                                ),
                              ),
                            );
                          },
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GestureDetector(
                              onTap: !widget.esTv && idxRobar >= 0
                                  ? () => widget.enviar(idxRobar)
                                  : null,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  CartaUno(
                                    texto: '',
                                    reverso: true,
                                    ancho: widget.esTv ? 92 : 70,
                                    resaltada: !widget.esTv && idxRobar >= 0,
                                  ),
                                  Positioned(
                                    right: -6,
                                    bottom: -6,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: tinta,
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.4,
                                        ),
                                      ),
                                      child: Text(
                                        '$mazoRestante',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: widget.esTv ? 28 : 18),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              transitionBuilder: (child, anim) =>
                                  ScaleTransition(
                                    scale: CurvedAnimation(
                                      parent: anim,
                                      curve: Curves.easeOutBack,
                                    ),
                                    child: child,
                                  ),
                              child: Transform.rotate(
                                key: ValueKey('${e['revision']}_$cartaCima'),
                                angle: -0.06,
                                child: CartaUno(
                                  texto: cartaCima,
                                  colorForzado:
                                      (cartaCima == 'Comodín' ||
                                          cartaCima == '+4')
                                      ? colorMesa
                                      : null,
                                  ancho: widget.esTv ? 98 : 74,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colorMesa,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          sentido > 0
                              ? Icons.rotate_right_rounded
                              : Icons.rotate_left_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          colorActivo.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Animación automática de +2 / +4
            if (_castigoVisible != null)
              TweenAnimationBuilder<double>(
                key: ValueKey('castigo_$_ultimoSeqCastigo'),
                tween: Tween(begin: 0.4, end: 1.0),
                duration: const Duration(milliseconds: 350),
                curve: Curves.elasticOut,
                builder: (_, s, child) =>
                    Transform.scale(scale: s, child: child),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xffe52521),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xfffbbf24), width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '+${_castigoVisible!['cantidad']} 🃏',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '${_castigoVisible!['jugador']} toma ${_castigoVisible!['cantidad']} cartas',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),

        if (!widget.esTv) ...[
          const SizedBox(height: 14),

          if (pedirColor)
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: borde, width: 1.5),
              ),
              child: Column(
                children: [
                  const Text(
                    'Elige el nuevo color',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: tinta,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      for (final entry in coloresUno.entries)
                        GestureDetector(
                          onTap: () => _elegirColor(entry.key),
                          child: Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: entry.value,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: entry.value.withValues(alpha: 0.45),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

          if (idxGritarUno >= 0 || idxAtraparUno >= 0)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                if (idxGritarUno >= 0)
                  GestureDetector(
                    onTap: () => widget.enviar(idxGritarUno),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xffff512f), Color(0xffdd2476)],
                        ),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: const Color(0xfffbbf24),
                          width: 2.5,
                        ),
                      ),
                      child: const Text(
                        'GRITAR UNO',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                if (idxAtraparUno >= 0)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xffe52521),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => widget.enviar(idxAtraparUno),
                    icon: const Icon(Icons.warning_amber_rounded),
                    label: const Text('¡No dijo UNO! (+2)'),
                  ),
              ],
            ),
          const SizedBox(height: 10),

          SizedBox(
            height: 138,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              itemCount: widget.mano.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final carta = widget.mano[i];
                final jugable = _indiceCartaEnOpciones(carta) >= 0;
                return GestureDetector(
                  onTap: jugable ? () => _tocarCarta(carta) : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    transform: Matrix4.translationValues(
                      0,
                      jugable ? -10 : 4,
                      0,
                    ),
                    child: Opacity(
                      opacity: jugable ? 1.0 : 0.48,
                      child: CartaUno(
                        texto: carta,
                        ancho: 76,
                        resaltada: jugable,
                      ),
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

class _FichaJugadorUno extends StatelessWidget {
  final String nombre;
  final int avatar;
  final int cartas;
  final bool enTurno;
  final bool esTv;

  const _FichaJugadorUno({
    required this.nombre,
    required this.avatar,
    required this.cartas,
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
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.06),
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
              AvatarJugador(indice: avatar, tamano: esTv ? 34 : 28),
              Positioned(
                right: -6,
                bottom: -3,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: cartas == 1 ? const Color(0xffe52521) : tinta,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white, width: 1.2),
                  ),
                  child: Text(
                    cartas == 1 ? 'UNO' : '$cartas',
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
        ],
      ),
    );
  }
}

class _AnilloSentidoPainter extends CustomPainter {
  final Color color;
  final int sentido;
  _AnilloSentidoPainter({required this.color, required this.sentido});

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    final radio = size.width * 0.45;
    final pincel = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 2; i++) {
      final inicio = i * math.pi + 0.3;
      const barrido = 2.2;
      canvas.drawArc(
        Rect.fromCircle(center: centro, radius: radio),
        inicio,
        barrido,
        false,
        pincel,
      );
    }
  }

  @override
  bool shouldRepaint(_AnilloSentidoPainter old) =>
      old.color != color || old.sentido != sentido;
}

class CartaUno extends StatelessWidget {
  final String texto;
  final bool reverso;
  final double ancho;
  final bool resaltada;
  final Color? colorForzado;

  const CartaUno({
    super.key,
    required this.texto,
    this.reverso = false,
    this.ancho = 76,
    this.resaltada = false,
    this.colorForzado,
  });

  @override
  Widget build(BuildContext context) {
    final alto = ancho * 1.46;

    if (reverso) {
      return Container(
        width: ancho,
        height: alto,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: resaltada ? const Color(0xfffbbf24) : Colors.white,
            width: resaltada ? 2.6 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xff111827),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Transform.rotate(
              angle: -0.32,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: ancho * 0.14,
                  vertical: ancho * 0.08,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffe52521),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xfffbbf24), width: 2),
                ),
                child: Text(
                  'UNO',
                  style: TextStyle(
                    color: const Color(0xfffbbf24),
                    fontWeight: FontWeight.w900,
                    fontSize: ancho * 0.24,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final partes = texto.split(' · ');
    final esComodin = texto == 'Comodín' || texto == '+4';
    final colorBase = colorForzado ??
        (esComodin
            ? const Color(0xff111827)
            : _MesaUnoState.coloresUno[partes.first] ??
                const Color(0xff1e293b));

    final tipo = esComodin ? texto : (partes.length > 1 ? partes.last : texto);
    final simbolo = switch (tipo) {
      'Salto' => '⊘',
      'Reversa' => '⇄',
      'Comodín' => '✦',
      _ => tipo,
    };

    return Container(
      width: ancho,
      height: alto,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: resaltada ? const Color(0xfffbbf24) : Colors.white,
          width: resaltada ? 2.6 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (resaltada ? const Color(0xfffbbf24) : Colors.black)
                .withValues(alpha: resaltada ? 0.45 : 0.25),
            blurRadius: resaltada ? 10 : 6,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colorBase,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(
          children: [
            Center(
              child: Transform.rotate(
                angle: 0.42,
                child: Container(
                  width: ancho * 0.72,
                  height: alto * 0.78,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 3,
              left: 5,
              child: Text(
                simbolo,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: ancho * 0.22,
                  shadows: const [
                    Shadow(color: Colors.black38, blurRadius: 2),
                  ],
                ),
              ),
            ),
            Center(
              child: esComodin && tipo == 'Comodín'
                  ? _OvaloCuatroColores(tamano: ancho * 0.48)
                  : Text(
                      simbolo,
                      style: TextStyle(
                        color: colorBase,
                        fontWeight: FontWeight.w900,
                        fontSize: simbolo.length > 1
                            ? ancho * 0.38
                            : ancho * 0.48,
                        shadows: const [
                          Shadow(
                            color: Colors.black26,
                            offset: Offset(1, 2),
                            blurRadius: 2,
                          ),
                        ],
                      ),
                    ),
            ),
            Positioned(
              bottom: 3,
              right: 5,
              child: RotatedBox(
                quarterTurns: 2,
                child: Text(
                  simbolo,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: ancho * 0.22,
                    shadows: const [
                      Shadow(color: Colors.black38, blurRadius: 2),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OvaloCuatroColores extends StatelessWidget {
  final double tamano;
  const _OvaloCuatroColores({required this.tamano});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: tamano,
      height: tamano,
      child: GridView.count(
        crossAxisCount: 2,
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          ColoredBox(color: Color(0xffe52521)),
          ColoredBox(color: Color(0xff0065bd)),
          ColoredBox(color: Color(0xfff5c400)),
          ColoredBox(color: Color(0xff3ca337)),
        ],
      ),
    );
  }
}
