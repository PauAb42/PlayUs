import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../pantallas/estilo.dart';

class MesaPoker extends StatelessWidget {
  final Map<String, dynamic> estado;
  final List<String> opciones;
  final List<String> mano;
  final ValueChanged<int> enviar;
  final bool esTv;

  const MesaPoker({
    super.key,
    required this.estado,
    required this.opciones,
    required this.mano,
    required this.enviar,
    this.esTv = false,
  });

  @override
  Widget build(BuildContext context) {
    final bote = (estado['bote'] as int?) ?? 0;
    final fase = (estado['fase'] as String?) ?? 'PRE-FLOP';
    final boton = (estado['boton'] as int?) ?? 0;
    final comunidad = List<String>.from(estado['comunidad'] ?? []);
    final puestos = List<int>.from(estado['puestos'] ?? []);
    final retirados = Set<int>.from(estado['retirados'] ?? []);
    final reveladas = Map<String, dynamic>.from(estado['reveladas'] ?? {});
    final marcador = List.from(estado['marcador'] as List);
    final turno = estado['turno'] as String?;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Tapete verde estilo Solitario
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: esTv ? 780 : 560),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: esTv ? 20 : 10,
                vertical: esTv ? 20 : 14,
              ),
              decoration: BoxDecoration(
                gradient: const RadialGradient(
                  center: Alignment(0, -0.1),
                  radius: 1.05,
                  colors: [Color(0xff1e7a56), Color(0xff13543b)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: const Color(0xff6b4c3b),
                  width: esTv ? 8 : 5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Fase + Bote central
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          fase,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xfffbbf24),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.monetization_on_rounded,
                              size: 16,
                              color: tinta,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Bote: $bote',
                              style: const TextStyle(
                                color: tinta,
                                fontWeight: FontWeight.w900,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: esTv ? 18 : 12),

                  // 5 Cartas comunitarias adaptables (cero overflow)
                  LayoutBuilder(
                    builder: (_, box) {
                      final gap = esTv ? 10.0 : 5.0;
                      final anchoCarta = math.min(
                        (box.maxWidth - gap * 4) / 5,
                        esTv ? 78.0 : 58.0,
                      );
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (int i = 0; i < 5; i++) ...[
                            if (i > 0) SizedBox(width: gap),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 260),
                              transitionBuilder: (child, anim) =>
                                  ScaleTransition(
                                    scale: CurvedAnimation(
                                      parent: anim,
                                      curve: Curves.easeOutBack,
                                    ),
                                    child: child,
                                  ),
                              child: i < comunidad.length
                                  ? _NaipePoker(
                                      key: ValueKey('com_${i}_${comunidad[i]}'),
                                      valor: comunidad[i],
                                      ancho: anchoCarta,
                                    )
                                  : _NaipePoker(
                                      key: ValueKey('hueco_$i'),
                                      valor: '',
                                      hueco: true,
                                      ancho: anchoCarta,
                                    ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  SizedBox(height: esTv ? 20 : 14),

                  // Cuadrícula de jugadores (soporta hasta 6 de forma limpia)
                  LayoutBuilder(
                    builder: (_, box) {
                      final total = marcador.length;
                      final cols = esTv
                          ? math.min(total, 6)
                          : (total <= 2 ? 2 : 3);
                      final gap = esTv ? 10.0 : 6.0;
                      final anchoAsiento =
                          (box.maxWidth - gap * (cols - 1)) / cols;

                      return Wrap(
                        alignment: WrapAlignment.center,
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (int i = 0; i < total; i++)
                            SizedBox(
                              width: anchoAsiento,
                              child: _AsientoPoker(
                                nombre: marcador[i]['nombre'] as String,
                                avatar: marcador[i]['avatar'] as int? ?? i,
                                fichas: marcador[i]['puntos'] as int? ?? 0,
                                apuestaRonda: i < puestos.length
                                    ? puestos[i]
                                    : 0,
                                esDealer: i == boton,
                                retirado: retirados.contains(i),
                                enTurno: marcador[i]['nombre'] == turno,
                                cartasReveladas: reveladas['$i'] != null
                                    ? List<String>.from(reveladas['$i'] as List)
                                    : const [],
                                esTv: esTv,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),

        // Zona privada del celular: tus 2 cartas + botones de acción
        if (!esTv) ...[
          if (mano.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < mano.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Transform.rotate(
                    angle: i == 0 ? -0.05 : 0.05,
                    child: _NaipePoker(valor: mano[i], ancho: 74),
                  ),
                ],
              ],
            ),
          ],
          if (opciones.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, s) in opciones.indexed)
                  _BotonAccionPoker(texto: s, onTap: () => enviar(i)),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

class _AsientoPoker extends StatelessWidget {
  final String nombre;
  final int avatar;
  final int fichas;
  final int apuestaRonda;
  final bool esDealer;
  final bool retirado;
  final bool enTurno;
  final List<String> cartasReveladas;
  final bool esTv;

  const _AsientoPoker({
    required this.nombre,
    required this.avatar,
    required this.fichas,
    required this.apuestaRonda,
    required this.esDealer,
    required this.retirado,
    required this.enTurno,
    required this.cartasReveladas,
    required this.esTv,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: retirado ? 0.45 : 1.0,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: esTv ? 8 : 6,
          vertical: esTv ? 8 : 6,
        ),
        decoration: BoxDecoration(
          color: enTurno
              ? Colors.white.withValues(alpha: 0.18)
              : Colors.black.withValues(alpha: 0.24),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: enTurno ? const Color(0xfffbbf24) : Colors.white24,
            width: enTurno ? 2.0 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AvatarJugador(indice: avatar, tamano: esTv ? 34 : 28),
                if (esDealer)
                  Positioned(
                    right: -5,
                    bottom: -3,
                    child: Container(
                      width: 17,
                      height: 17,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: tinta, width: 1),
                      ),
                      child: const Text(
                        'D',
                        style: TextStyle(
                          color: tinta,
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
              retirado
                  ? 'Retirado'
                  : fichas == 0
                  ? 'ALL-IN'
                  : '$fichas${apuestaRonda > 0 ? ' (+$apuestaRonda)' : ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fichas == 0 && !retirado
                    ? const Color(0xfffbbf24)
                    : Colors.white70,
                fontSize: esTv ? 11.5 : 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (cartasReveladas.isNotEmpty) ...[
              const SizedBox(height: 5),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final c in cartasReveladas)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                      child: _NaipePoker(valor: c, ancho: esTv ? 34 : 26),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BotonAccionPoker extends StatelessWidget {
  final String texto;
  final VoidCallback onTap;
  const _BotonAccionPoker({required this.texto, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final esRetiro = texto == 'Retirarme';
    final esAllIn = texto.startsWith('All-in');
    final esSubir = texto.startsWith('Subir') || texto.startsWith('Apostar');

    final fondo = esRetiro
        ? const Color(0xfffff1f2)
        : esAllIn
        ? const Color(0xfffef3c7)
        : esSubir
        ? const Color(0xff1e7a56)
        : Colors.white;

    final colorTexto = esRetiro
        ? const Color(0xffbe123c)
        : esAllIn
        ? const Color(0xff92400e)
        : esSubir
        ? Colors.white
        : tinta;

    final colorBorde = esRetiro
        ? const Color(0xfffecdd3)
        : esAllIn
        ? const Color(0xfffbbf24)
        : esSubir
        ? const Color(0xff1e7a56)
        : borde;

    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        backgroundColor: fondo,
        foregroundColor: colorTexto,
        side: BorderSide(color: colorBorde, width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      onPressed: onTap,
      child: Text(
        texto,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
      ),
    );
  }
}

class _NaipePoker extends StatelessWidget {
  final String valor;
  final bool hueco;
  final double ancho;

  const _NaipePoker({
    super.key,
    required this.valor,
    this.hueco = false,
    required this.ancho,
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
        color: hueco ? Colors.black.withValues(alpha: 0.16) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: hueco
              ? Colors.white.withValues(alpha: 0.24)
              : const Color(0xffcbd5e1),
          width: 1.2,
        ),
        boxShadow: hueco
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.20),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: hueco
          ? null
          : Padding(
              padding: const EdgeInsets.all(3),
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