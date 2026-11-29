import 'package:playus_server/servidor.dart';

Future<void> main(List<String> args) async {
  await Servidor().iniciar(
    puerto: args.isEmpty ? 8080 : int.parse(args.single),
  );
}
