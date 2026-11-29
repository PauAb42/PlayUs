import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'telefono.dart';
import 'tv.dart';

class Inicio extends StatelessWidget {
  const Inicio({super.key});

  @override
  Widget build(BuildContext context) {
    final sala = kIsWeb ? Uri.base.queryParameters['sala'] : null;
    if (sala != null && sala.isNotEmpty) {
      return PantallaTelefono(codigoInicial: sala, desdeQr: true);
    }

    final ancho = MediaQuery.sizeOf(context).width;
    if (ancho >= 720) {
      return const PantallaTv();
    }
    return const PantallaTelefono();
  }
}