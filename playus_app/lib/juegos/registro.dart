import 'package:flutter/widgets.dart';

import '../net/cliente.dart';
import 'prueba.dart';
import 'partida.dart';
import '../pantallas/catalogo.dart';

typedef ConstructorVista = Widget Function(Cliente c);

/// Qué widget dibuja cada juego en la TV y en el teléfono.
/// Para un juego nuevo: crear sus dos vistas y añadir una línea en cada mapa.
final Map<String, ConstructorVista> vistasTv = {
  for (final juego in Juego.values)
    juego.name: (c) => Partida(c, telefono: false),
  'prueba': (c) => VistaPruebaTv(c),
};

final Map<String, ConstructorVista> vistasTelefono = {
  for (final juego in Juego.values)
    juego.name: (c) => Partida(c, telefono: true),
  'prueba': (c) => VistaPruebaTelefono(c),
};
