import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'boxeo/pantalla_inicio.dart';
import 'boxeo_conexion.dart';
import 'duelo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]));
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
  await iniciarNube();
  // Al rival le llega el apodo. El nombre del perfil de Venezuela Rescue sigue guardado en algunos
  // teléfonos, pero ya no hay dónde cambiarlo: no se manda.
  runApp(Aplicacion(conexion: ConexionDuelo(RedFirebase(), nombre: 'Boxeador')));
}

/// Abre en la pantalla donde se escoge entre el boxeo, la pelea callejera y el Impostor.
class Aplicacion extends StatelessWidget {
  const Aplicacion({super.key, this.conexion, this.sonido = true});
  final ConexionDuelo? conexion;
  final bool sonido;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Total Boxing',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(),
    home: PantallaInicio(conexion: conexion, impostor: conexion?.impostor, sonido: sonido),
  );
}
