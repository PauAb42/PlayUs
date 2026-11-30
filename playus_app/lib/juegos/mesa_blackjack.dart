import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../pantallas/estilo.dart';

class MesaBlackjack extends StatelessWidget {
  final Map<String, dynamic> estado;
  final List<String> opciones;
  final ValueChanged<int> enviar;
  final bool esTv;

  const MesaBlackjack({
    super.key,
    required this.estado,
    required this.opciones,
    required this.enviar,
    this.esTv = false,
  });

  @override
  Widget build(BuildContext context) {
    final fase = (estado['fase'] as String?) ?? 'apuestas';
    final banca = List<String>.from(estado['banca'] ?? []);
    final totalBanca = (estado['totalBanca'] as int?) ?? 0;
    final subActiva = (estado['subActiva'] as int?) ?? 0;
    final jugadores = List.from(estado['jugadores'] ?? []);
    final marcador = List.from(estado['marcador'] as List);
    final turno = estado['turno'] as String?;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Tapete verde de casino estilo Solitario / Poker
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: esTv ? 800 : 560),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: esTv ? 22 : 12,
                vertical: esTv ? 22 : 16,
              ),
              decoration: BoxDecoration(
                gradient: const RadialGradient(
                  center: Alignment(0, -0.2),
                  radius: 1.1,
                  colors: [Color(0xff1e7a56), Color(0xff104933)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: const Color(0xff6b4c3b),
                  width: esTv ? 8 : 5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.20),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Zona del Crupier (Banca)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'CRUPIER',
                        style: TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          letterSpacing: 1.4,
                        ),
                      ),
                      if (banca.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.30),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$totalBanca',
                            style: const TextStyle(
                              color: Color(0xfffbbf24),
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (banca.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: const Text(
                        'Esperando apuestas para repartir...',
                        style: TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    )
                  else
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: esTv ? 8 : 6,
                      runSpacing: 6,
                      children: [
                        for (final c in banca)
                          _Naipe21(
                            valor: c,
                            oculta: c == 'Oculta',
                            ancho: esTv ? 72 : 54,
                          ),
                      ],
                    ),

                  Padding(
                    padding: EdgeInsets.symmetric(vertical: esTv ? 18 : 12),
                    child: Divider(
                      color: Colors.white.withValues(alpha: 0.16),
                      height: 1,
                    ),
                  ),

                  // Cuadrícula de jugadores (1 a 6 sin overflow)
                  LayoutBuilder(
                    builder: (_, box) {
                      final total = marcador.length;
                      final cols = esTv
                          ? math.min(total, 3)
                          : (total == 1 ? 1 : 2);
                      final gap = esTv ? 12.0 : 8.0;
                      final ancho = (box.maxWidth - gap * (cols - 1)) / cols;

                      return Wrap(
                        alignment: WrapAlignment.center,
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (int i = 0; i < total; i++)
                            SizedBox(
                              width: total == 1
                                  ? math.min(340, box.maxWidth)
                                  : ancho,
                              child: _AsientoBlackjack(
                                nombre: marcador[i]['nombre'] as String,
                                avatar: marcador[i]['avatar'] as int? ?? i,
                                fichas: marcador[i]['puntos'] as int? ?? 0,
                                manos: i < jugadores.length
                                    ? List.from(
                                        jugadores[i]['manos'] as List? ?? [],
                                      )
                                    : const [],
                                enTurno:
                                    fase != 'fin' &&
                                    marcador[i]['nombre'] == turno,
                                subActiva: subActiva,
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

        // Controles del celular (Apuestas o Acciones)
        if (!esTv && opciones.isNotEmpty) ...[
          const SizedBox(height: 16),
          if (fase == 'apuestas')
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Elige tu apuesta para esta mano',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: tintaSuave,
                ),
              ),
            ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, s) in opciones.indexed)
                _BotonBlackjack(texto: s, onTap: () => enviar(i)),
            ],
          ),
        ],
      ],
    );
  }
}

class _AsientoBlackjack extends StatelessWidget {
  final String nombre;
  final int avatar;
  final int fichas;
  final List manos;
  final bool enTurno;
  final int subActiva;
  final bool esTv;

  const _AsientoBlackjack({
    required this.nombre,
    required this.avatar,
    required this.fichas,
    required this.manos,
    required this.enTurno,
    required this.subActiva,
    required this.esTv,
  });

  Color _colorEstado(String res) => switch (res) {
    'Blackjack' => const Color(0xfff59e0b),
    'Gana' => const Color(0xff16a34a),
    'Empate' => const Color(0xff0284c7),
    'Se pasó' || 'Pierde' => const Color(0xffdc2626),
    _ => Colors.white24,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(esTv ? 10 : 8),
      decoration: BoxDecoration(
        color: enTurno
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: enTurno ? const Color(0xfffbbf24) : Colors.white24,
          width: enTurno ? 2.2 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              AvatarJugador(indice: avatar, tamano: esTv ? 28 : 22),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  nombre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: esTv ? 13.5 : 12,
                  ),
                ),
              ),
              Text(
                '$fichas',
                style: const TextStyle(
                  color: Color(0xfffde68a),
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          if (manos.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (int m = 0; m < manos.length; m++) ...[
              if (m > 0) const SizedBox(height: 6),
              Builder(
                builder: (_) {
                  final mano = manos[m];
                  final cartas = List<String>.from(mano['cartas'] ?? []);
                  final tot = mano['total'] as int? ?? 0;
                  final apuesta = mano['apuesta'] as int? ?? 0;
                  final res = (mano['resultado'] as String?) ?? '';
                  final activa = enTurno && manos.length > 1 && m == subActiva;

                  return Container(
                    padding: const EdgeInsets.all(5),
                    decoration: activa
                        ? BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xfffbbf24),
                              width: 1.5,
                            ),
                          )
                        : null,
                    child: Column(
                      children: [
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            for (final c in cartas)
                              _Naipe21(valor: c, ancho: esTv ? 48 : 38),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 5,
                          runSpacing: 4,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: tot > 21
                                    ? const Color(0xffdc2626)
                                    : Colors.black.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$tot pts',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                            if (apuesta > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xfffbbf24),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'Ap: $apuesta',
                                  style: const TextStyle(
                                    color: tinta,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ),
                            if (res.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: _colorEstado(res),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  res.toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _BotonBlackjack extends StatelessWidget {
  final String texto;
  final VoidCallback onTap;
  const _BotonBlackjack({required this.texto, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final esPedir = texto == 'Pedir carta' || texto.startsWith('Apostar');
    final esPlantarse = texto == 'Plantarse';
    final esEspecial = texto == 'Doblar' || texto == 'Separar el par';

    final fondo = esPedir
        ? const Color(0xff1e7a56)
        : esEspecial
        ? const Color(0xfffef3c7)
        : Colors.white;

    final colorTexto = esPedir
        ? Colors.white
        : esEspecial
        ? const Color(0xff92400e)
        : esPlantarse
        ? const Color(0xffbe123c)
        : tinta;

    final colorBorde = esPedir
        ? const Color(0xff1e7a56)
        : esEspecial
        ? const Color(0xfffbbf24)
        : esPlantarse
        ? const Color(0xfffecdd3)
        : borde;

    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        backgroundColor: fondo,
        foregroundColor: colorTexto,
        side: BorderSide(color: colorBorde, width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      onPressed: onTap,
      child: Text(
        texto,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
      ),
    );
  }
}

class _Naipe21 extends StatelessWidget {
  final String valor;
  final bool oculta;
  final double ancho;

  const _Naipe21({
    required this.valor,
    this.oculta = false,
    required this.ancho,
  });

  @override
  Widget build(BuildContext context) {
    final alto = ancho * 1.40;
    if (oculta) {
      return Container(
        width: ancho,
        height: alto,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xff991b1b), Color(0xffdc2626)],
            ),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Center(
            child: Icon(
              Icons.diamond_rounded,
              color: Colors.white.withValues(alpha: 0.75),
              size: ancho * 0.42,
            ),
          ),
        ),
      );
    }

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
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xffcbd5e1), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.20),
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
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
                  fontSize: ancho * 0.28,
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