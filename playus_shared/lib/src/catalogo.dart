import 'juego_base.dart';
import 'juegos/ajedrez.dart';
import 'juegos/cartas.dart';
import 'juegos/poker.dart';
import 'juegos/tableros.dart';
import 'juegos/juego_prueba.dart';

final Map<String, JuegoBase Function()> catalogoJuegos = {
  'poker': Poker.new,
  'uno': Uno.new,
  'solitario': Solitario.new,
  'pesca': Pesca.new,
  'blackjack': Blackjack.new,
  'minas': Minas.new,
  'ajedrez': Ajedrez.new,
  'parchis': Parchis.new,
  'loteria': Loteria.new,
  'prueba': JuegoPrueba.new,
};
