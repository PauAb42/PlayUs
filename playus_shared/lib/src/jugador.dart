class Jugador {
  final String id;
  String nombre;
  final int avatar;
  bool conectado;

  Jugador({
    required this.id,
    required this.nombre,
    this.avatar = 0,
    this.conectado = true,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'nombre': nombre,
    'avatar': avatar,
    'conectado': conectado,
  };
}
