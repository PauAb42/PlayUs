import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

const tinta = Color(0xff0f172a);
const tintaSuave = Color(0xff64748b);
const panel = Color(0xfff8fafc);
const borde = Color(0xffe2e8f0);
const primario = Color(0xff4b279c);

const lima = Color(0xffd4f77a);
const lila = Color(0xffc5b8fa);
const coral = Color(0xffffab94);
const cielo = Color(0xffa1dbea);

const coloresJugador = [
  Color(0xff2563eb), // 1. Azul
  Color(0xffdc2626), // 2. Rojo
  Color(0xff16a34a), // 3. Verde
  Color(0xff9333ea), // 4. Morado
  Color(0xffea580c), // 5. Naranja
  Color(0xff0891b2), // 6. Turquesa
];

const avataresJugador = [
  Icons.circle,
  Icons.change_history,
  Icons.square_outlined,
  Icons.hexagon_outlined,
  Icons.star_outline,
  Icons.diamond_outlined,
];

Color colorDeJugador(int indice) =>
    coloresJugador[indice % coloresJugador.length];

IconData avatarDeJugador(int indice) =>
    avataresJugador[indice % avataresJugador.length];

ThemeData temaMesa() {
  const esquema = ColorScheme.light(
    primary: primario,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: tinta,
    secondary: Color(0xff62498c),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: tinta,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    dividerTheme: const DividerThemeData(color: borde, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: panel,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borde),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borde),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: tinta, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    ),
  );
}

class Marca extends StatelessWidget {
  final Color colorTexto;
  const Marca({super.key, this.colorTexto = tinta});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.casino_rounded, color: colorTexto, size: 26),
      const SizedBox(width: 8),
      Text(
        'PlayUs',
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w900,
          letterSpacing: -1.0,
          color: colorTexto,
        ),
      ),
    ],
  );
}

class AvatarJugador extends StatelessWidget {
  final int indice;
  final double tamano;
  final bool esAnfitrion;
  const AvatarJugador({
    super.key,
    required this.indice,
    this.tamano = 48,
    this.esAnfitrion = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = colorDeJugador(indice);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: tamano,
          height: tamano,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2.4),
          ),
          child: Image.asset(
            'assets/avatares/${indice % 6}.png',
            width: tamano * .87,
            height: tamano * .87,
          ),
        ),
        if (esAnfitrion)
          Positioned(
            top: -8,
            right: -6,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.amber,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.star, size: 12, color: tinta),
            ),
          ),
      ],
    );
  }
}

class Carta extends StatelessWidget {
  final String cara;
  final Color color;
  final double ancho;
  const Carta(
    this.cara, {
    super.key,
    this.color = const Color(0xfffff9ed),
    this.ancho = 62,
  });
  @override
  Widget build(BuildContext context) => Container(
    width: ancho,
    height: ancho * 1.42,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: tinta, width: 1.8),
      borderRadius: BorderRadius.circular(11),
      boxShadow: [
        BoxShadow(
          color: tinta.withValues(alpha: 0.08),
          blurRadius: 8,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    padding: const EdgeInsets.all(5),
    child: Builder(
      builder: (_) {
        final limpio = cara.replaceAll('\n', '');
        final baraja = RegExp(r'^(A|[2-9]|10|J|Q|K)[♣♠♥♦]$').hasMatch(limpio);
        final palo = baraja ? limpio.substring(limpio.length - 1) : '';
        final pigmento = palo == '♥' || palo == '♦'
            ? const Color(0xffa7384e)
            : tinta;
        final valor = baraja ? limpio.substring(0, limpio.length - 1) : cara;
        final esquina = Text(
          valor,
          style: TextStyle(
            fontSize: ancho * .22,
            fontWeight: FontWeight.w900,
            color: pigmento,
            height: 1,
          ),
        );
        return Stack(
          children: [
            if (baraja) Align(alignment: Alignment.topLeft, child: esquina),
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  baraja ? palo : valor,
                  style: TextStyle(
                    color: pigmento,
                    fontSize: ancho * .56,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            if (baraja)
              Align(
                alignment: Alignment.bottomRight,
                child: RotatedBox(quarterTurns: 2, child: esquina),
              ),
          ],
        );
      },
    ),
  );
}

class Abanico extends StatelessWidget {
  const Abanico({super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 230,
      height: 165,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final (x, y, a, c, s) in [
            (-55.0, 10.0, -24.0, lila, '4\n♣'),
            (0.0, -4.0, -4.0, coral, 'K\n♥'),
            (55.0, 7.0, 19.0, const Color(0xfffff9ed), 'A\n♠'),
          ])
            Transform.translate(
              offset: Offset(x, y),
              child: Transform.rotate(
                angle: a * math.pi / 180,
                child: Carta(s, color: c, ancho: 82),
              ),
            ),
        ],
      ),
    ),
  );
}

class EntradaSuave extends StatelessWidget {
  const EntradaSuave({super.key, required this.child, this.delayMs = 0});
  final Widget child;
  final int delayMs;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class FondoAnimado extends StatefulWidget {
  final Widget child;
  const FondoAnimado({super.key, required this.child});

  @override
  State<FondoAnimado> createState() => _FondoAnimadoState();
}

class _FondoAnimadoState extends State<FondoAnimado>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const figuras = [
      (0.06, 0.14, '♠', lila, 46.0, 0.0),
      (0.92, 0.16, '♥', coral, 44.0, 1.2),
      (0.46, 0.10, '★', lima, 38.0, 2.4),
      (0.88, 0.68, '♣', cielo, 50.0, 3.6),
      (0.08, 0.72, '♦', coral, 42.0, 4.8),
      (0.52, 0.82, '●', lila, 32.0, 0.8),
      (0.28, 0.48, '✦', cielo, 34.0, 2.0),
      (0.74, 0.42, '▲', lima, 36.0, 4.1),
    ];

    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFFFFF), Color(0xFFF6F9FC), Color(0xFFF3F7F5)],
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                final t = _ctrl.value * 2 * math.pi;
                return LayoutBuilder(
                  builder: (context, box) => Stack(
                    children: [
                      for (final (fx, fy, simbolo, color, tam, fase) in figuras)
                        Positioned(
                          left: box.maxWidth * fx + math.cos(t + fase) * 14,
                          top: box.maxHeight * fy + math.sin(t + fase) * 18,
                          child: Transform.rotate(
                            angle: math.sin(t + fase) * 0.25,
                            child: Text(
                              simbolo,
                              style: TextStyle(
                                fontSize: tam,
                                color: color.withValues(alpha: 0.45),
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}
