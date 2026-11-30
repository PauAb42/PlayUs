import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../pantallas/estilo.dart';

class MesaMinas extends StatefulWidget {
  final Map<String, dynamic> estado;
  final List<String> opciones;
  final ValueChanged<int> enviar;
  final bool esTv;

  const MesaMinas({
    super.key,
    required this.estado,
    required this.opciones,
    required this.enviar,
    this.esTv = false,
  });

  @override
  State<MesaMinas> createState() => _MesaMinasState();
}

class _MesaMinasState extends State<MesaMinas> {
  final Set<int> _banderas = {};
  int? _celdaActiva;
  int _ultimoSeqExp = 0;
  int? _celdaExplosion;
  Timer? _timerExplosion;

  @override
  void initState() {
    super.initState();
    _revisarExplosion();
  }

  @override
  void didUpdateWidget(MesaMinas old) {
    super.didUpdateWidget(old);
    if (old.estado['revision'] != widget.estado['revision']) {
      _celdaActiva = null;
      // Limpia banderas locales en casillas que ya fueron reveladas
      final mesa = List<String>.from(widget.estado['mesa'] as List);
      _banderas.removeWhere((i) => i < mesa.length && mesa[i] != '·');
    }
    _revisarExplosion();
  }

  void _revisarExplosion() {
    final exp = widget.estado['explosion'] as Map?;
    if (exp == null) return;
    final seq = exp['seq'] as int? ?? 0;
    if (seq > _ultimoSeqExp) {
      _ultimoSeqExp = seq;
      _timerExplosion?.cancel();
      setState(() => _celdaExplosion = exp['celda'] as int?);
      _timerExplosion = Timer(const Duration(milliseconds: 850), () {
        if (mounted) setState(() => _celdaExplosion = null);
      });
    }
  }

  @override
  void dispose() {
    _timerExplosion?.cancel();
    super.dispose();
  }

  static Color _colorNumero(String n) => switch (n) {
    '1' => const Color(0xff1976d2),
    '2' => const Color(0xff388e3c),
    '3' => const Color(0xffd32f2f),
    '4' => const Color(0xff7b1fa2),
    '5' => const Color(0xffff8f00),
    '6' => const Color(0xff00838f),
    '7' => const Color(0xff374151),
    _ => const Color(0xff6b7280),
  };

  @override
  Widget build(BuildContext context) {
    final mesa = List<String>.from(widget.estado['mesa'] as List);
    final lado = (widget.estado['lado'] as int?) ?? 16;
    final marcador = List.from(widget.estado['marcador'] as List);
    final turno = widget.estado['turno'] as String?;
    final minasRestantes = (widget.estado['minasRestantes'] as int?) ?? 0;
    final bombardear = widget.estado['bombardear'] == true;

    final idxBomba = widget.opciones.indexWhere(
      (s) => s == 'Usar bomba 5 × 5' || s == 'Cancelar bomba',
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Marcador adaptable (1 a 6 jugadores sin overflow)
        if (marcador.isNotEmpty) ...[
          LayoutBuilder(
            builder: (_, box) {
              final total = marcador.length;
              final cols = widget.esTv
                  ? math.min(total, 6)
                  : (total <= 2 ? total : 3);
              final gap = widget.esTv ? 10.0 : 6.0;
              final ancho = (box.maxWidth - gap * (cols - 1)) / cols;

              return Wrap(
                alignment: WrapAlignment.center,
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (int i = 0; i < total; i++)
                    SizedBox(
                      width: total == 1 ? math.min(180, box.maxWidth) : ancho,
                      child: _ChipJugadorMinas(
                        nombre: marcador[i]['nombre'] as String,
                        avatar: marcador[i]['avatar'] as int? ?? i,
                        banderas: marcador[i]['puntos'] as int? ?? 0,
                        enTurno: marcador[i]['nombre'] == turno,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
        ],

        // Contenedor principal estilo Google Minesweeper, adaptado al alto del celular
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: widget.esTv
                  ? 560
                  : math.min(460, MediaQuery.sizeOf(context).height * 0.50),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Barra superior verde olivo
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    color: const Color(0xff4a752c),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.flag_rounded,
                          color: Color(0xffef4444),
                          size: 22,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '$minasRestantes',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        ),
                        const Spacer(),
                        if (!widget.esTv && idxBomba >= 0)
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: bombardear
                                  ? const Color(0xffef4444)
                                  : Colors.white,
                              foregroundColor: bombardear
                                  ? Colors.white
                                  : const Color(0xff365314),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () => widget.enviar(idxBomba),
                            icon: Icon(
                              bombardear
                                  ? Icons.close_rounded
                                  : Icons.crisis_alert_rounded,
                              size: 15,
                            ),
                            label: Text(
                              bombardear ? 'Cancelar' : 'Bomba 5×5',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '$lado × $lado',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Tablero dinámico + menú flotante (Pala / Bandera) + explosión
                  AspectRatio(
                    aspectRatio: 1,
                    child: LayoutBuilder(
                      builder: (_, box) {
                        final tamTablero = box.maxWidth;
                        final tamCelda = tamTablero / lado;

                        return Stack(
                          children: [
                            GridView.builder(
                              padding: EdgeInsets.zero,
                              primary: false,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: lado,
                                  ),
                              itemCount: mesa.length,
                              itemBuilder: (_, i) {
                                final x = i % lado;
                                final y = i ~/ lado;
                                final par = (x + y).isEven;
                                final v = mesa[i];
                                final cubierta = v == '·';
                                final esMina = v == '⚑';
                                final tieneBandera =
                                    cubierta && _banderas.contains(i);
                                final seleccionada = _celdaActiva == i;

                                final fondo = esMina
                                    ? const Color(0xffef4444)
                                    : cubierta
                                    ? (par
                                          ? const Color(0xffaad751)
                                          : const Color(0xffa2d149))
                                    : (par
                                          ? const Color(0xffe5c29f)
                                          : const Color(0xffd7b899));

                                return GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    if (widget.esTv) return;
                                    if (bombardear) {
                                      final coord =
                                          '${String.fromCharCode(65 + x)}${y + 1}';
                                      final idx = widget.opciones.indexOf(
                                        'Revelar $coord',
                                      );
                                      if (idx >= 0) widget.enviar(idx);
                                      return;
                                    }
                                    if (!cubierta) {
                                      if (_celdaActiva != null) {
                                        setState(() => _celdaActiva = null);
                                      }
                                      return;
                                    }
                                    setState(() {
                                      _celdaActiva = _celdaActiva == i
                                          ? null
                                          : i;
                                    });
                                  },
                                  child: Container(
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: fondo,
                                      border: seleccionada
                                          ? Border.all(
                                              color: const Color(0xff365314),
                                              width: 2.5,
                                            )
                                          : !cubierta && !esMina
                                          ? Border.all(
                                              color: const Color(0xff87af3a)
                                                  .withValues(alpha: 0.22),
                                              width: 0.4,
                                            )
                                          : null,
                                    ),
                                    child: esMina
                                        ? const FittedBox(
                                            child: Padding(
                                              padding: EdgeInsets.all(2),
                                              child: Icon(
                                                Icons.brightness_7_rounded,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                            ),
                                          )
                                        : tieneBandera
                                        ? const FittedBox(
                                            child: Padding(
                                              padding: EdgeInsets.all(2),
                                              child: Icon(
                                                Icons.flag_rounded,
                                                color: Color(0xffe53935),
                                                size: 20,
                                              ),
                                            ),
                                          )
                                        : (!cubierta && v != '0')
                                        ? FittedBox(
                                            child: Padding(
                                              padding: const EdgeInsets.all(1),
                                              child: Text(
                                                v,
                                                style: TextStyle(
                                                  color: _colorNumero(v),
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 18,
                                                  height: 1,
                                                ),
                                              ),
                                            ),
                                          )
                                        : null,
                                  ),
                                );
                              },
                            ),

                            // Animación de explosión sobre la mina descubierta
                            if (_celdaExplosion != null &&
                                _celdaExplosion! < mesa.length)
                              Positioned(
                                left:
                                    (_celdaExplosion! % lado) * tamCelda -
                                    tamCelda * 0.8,
                                top:
                                    (_celdaExplosion! ~/ lado) * tamCelda -
                                    tamCelda * 0.8,
                                child: IgnorePointer(
                                  child: _EfectoExplosion(
                                    key: ValueKey('exp_$_ultimoSeqExp'),
                                    tamano: tamCelda * 2.6,
                                  ),
                                ),
                              ),

                            // Menú flotante (Bandera / Cavar) estilo Google Minesweeper
                            if (!widget.esTv && _celdaActiva != null)
                              Builder(
                                builder: (_) {
                                  final i = _celdaActiva!;
                                  final x = i % lado;
                                  final y = i ~/ lado;
                                  final coord =
                                      '${String.fromCharCode(65 + x)}${y + 1}';
                                  final idxCavar = widget.opciones.indexOf(
                                    'Revelar $coord',
                                  );
                                  final yaConBandera = _banderas.contains(i);

                                  const anchoMenu = 104.0;
                                  const altoMenu = 48.0;
                                  final left =
                                      ((x + 0.5) * tamCelda - anchoMenu / 2)
                                          .clamp(
                                            6.0,
                                            tamTablero - anchoMenu - 6.0,
                                          );
                                  final arriba = y * tamCelda - altoMenu - 6;
                                  final top = arriba >= 6
                                      ? arriba
                                      : (y + 1) * tamCelda + 6;

                                  return Positioned(
                                    left: left,
                                    top: top.clamp(
                                      6.0,
                                      tamTablero - altoMenu - 6.0,
                                    ),
                                    child: Container(
                                      width: anchoMenu,
                                      height: altoMenu,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xff365314),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.35,
                                            ),
                                            blurRadius: 10,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceEvenly,
                                        children: [
                                          // Botón Bandera (poner / quitar)
                                          GestureDetector(
                                            onTap: () {
                                              setState(() {
                                                if (!_banderas.remove(i)) {
                                                  _banderas.add(i);
                                                }
                                                _celdaActiva = null;
                                              });
                                            },
                                            child: Stack(
                                              clipBehavior: Clip.none,
                                              children: [
                                                Container(
                                                  width: 38,
                                                  height: 38,
                                                  decoration:
                                                      const BoxDecoration(
                                                        color: Color(
                                                          0xff4a752c,
                                                        ),
                                                        shape: BoxShape.circle,
                                                      ),
                                                  child: const Icon(
                                                    Icons.flag_rounded,
                                                    color: Color(0xffef4444),
                                                    size: 22,
                                                  ),
                                                ),
                                                if (yaConBandera)
                                                  Positioned(
                                                    right: -2,
                                                    top: -2,
                                                    child: Container(
                                                      width: 15,
                                                      height: 15,
                                                      decoration:
                                                          const BoxDecoration(
                                                            color: Colors.white,
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                      child: const Icon(
                                                        Icons.close_rounded,
                                                        size: 11,
                                                        color: Color(
                                                          0xff365314,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),

                                          // Botón Pala (Cavar)
                                          GestureDetector(
                                            onTap: idxCavar >= 0
                                                ? () {
                                                    setState(() {
                                                      _banderas.remove(i);
                                                      _celdaActiva = null;
                                                    });
                                                    widget.enviar(idxCavar);
                                                  }
                                                : null,
                                            child: Opacity(
                                              opacity: idxCavar >= 0 ? 1 : 0.4,
                                              child: Container(
                                                width: 38,
                                                height: 38,
                                                decoration: const BoxDecoration(
                                                  color: Color(0xff4a752c),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons.hardware_rounded,
                                                  color: Colors.white,
                                                  size: 21,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EfectoExplosion extends StatelessWidget {
  final double tamano;
  const _EfectoExplosion({super.key, required this.tamano});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.15, end: 1.0),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Opacity(
        opacity: (1.0 - v).clamp(0.0, 1.0),
        child: Transform.scale(
          scale: 0.5 + v * 1.15,
          child: Container(
            width: tamano,
            height: tamano,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xfffef08a).withValues(alpha: 0.95),
                  const Color(0xfff97316).withValues(alpha: 0.8),
                  const Color(0xffdc2626).withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChipJugadorMinas extends StatelessWidget {
  final String nombre;
  final int avatar;
  final int banderas;
  final bool enTurno;

  const _ChipJugadorMinas({
    required this.nombre,
    required this.avatar,
    required this.banderas,
    required this.enTurno,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: enTurno ? const Color(0xfff0fdf4) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: enTurno ? const Color(0xff4a752c) : borde,
          width: enTurno ? 2 : 1.1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                AvatarJugador(indice: avatar, tamano: 22),
                const SizedBox(width: 4),
                const Icon(
                  Icons.flag_rounded,
                  size: 13,
                  color: Color(0xffef4444),
                ),
                Text(
                  '$banderas',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    color: tinta,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            nombre,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 11.5,
              color: tinta,
            ),
          ),
        ],
      ),
    );
  }
}
