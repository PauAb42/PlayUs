import 'package:material_ui/material_ui.dart';

import '../net/cliente.dart';

class VistaPruebaTv extends StatelessWidget {
  final Cliente c;
  const VistaPruebaTv(this.c, {super.key});

  @override
  Widget build(BuildContext context) {
    final e = c.estadoPublico!;
    final meta = e['meta'] as int;
    final marcador = (e['marcador'] as List).cast<Map<String, dynamic>>();
    final ganador = e['ganador'] as String?;
    final estilo = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ganador == null ? '¡Toca lo más rápido que puedas!' : '🏆 Ganó $ganador',
            style: estilo.displaySmall,
          ),
          const SizedBox(height: 24),
          for (final j in marcador) ...[
            Text('${j['nombre']}  —  ${j['toques']}/$meta', style: estilo.titleLarge),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: (j['toques'] as int) / meta,
              minHeight: 16,
            ),
            const SizedBox(height: 18),
          ],
        ],
      ),
    );
  }
}

class VistaPruebaTelefono extends StatelessWidget {
  final Cliente c;
  const VistaPruebaTelefono(this.c, {super.key});

  @override
  Widget build(BuildContext context) {
    final e = c.estadoPrivado!;
    final toques = e['toques'] as int;
    final meta = e['meta'] as int;
    final terminado = e['terminado'] == true;
    final gane = e['gane'] == true;
    final estilo = Theme.of(context).textTheme;

    if (terminado) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(gane ? '¡Ganaste!' : 'Terminó la partida', style: estilo.displaySmall),
            const SizedBox(height: 24),
            if (c.esAnfitrion)
              FilledButton(onPressed: c.volverLobby, child: const Text('Volver al lobby')),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text('$toques / $meta', style: estilo.displayMedium),
          const SizedBox(height: 16),
          Expanded(
            child: SizedBox.expand(
              child: FilledButton(
                onPressed: () => c.accion({'jugada': 'tap'}),
                child: const Text('¡TOCA!', style: TextStyle(fontSize: 40)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
