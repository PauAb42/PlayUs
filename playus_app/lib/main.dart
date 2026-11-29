import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'net/cliente.dart';
import 'pantallas/inicio.dart';
import 'pantallas/estilo.dart';

void main() {
  runApp(
    ChangeNotifierProvider(create: (_) => Cliente(), child: const PlayUsApp()),
  );
}

class PlayUsApp extends StatelessWidget {
  const PlayUsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PlayUs',
      debugShowCheckedModeBanner: false,
      theme: temaMesa(),
      home: const Inicio(),
    );
  }
}
