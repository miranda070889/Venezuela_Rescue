import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'boxeo/pantalla_inicio.dart';
import 'boxeo_conexion.dart';
import 'duelo.dart';
import 'mascotas/pantalla_mascotas.dart';
import 'mascotas/vista.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]));
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
  await iniciarNube();
  // Al rival le llega el apodo. El nombre del perfil de Venezuela Rescue sigue guardado en algunos
  // teléfonos, pero ya no hay dónde cambiarlo: no se manda.
  runApp(Aplicacion(conexion: ConexionDuelo(RedFirebase(), nombre: 'Boxeador')));
}

/// Pet Battle: la tercera manera de jugar. Vive en lib/mascotas y el boxeo no sabe de ella.
final modoMascotas = ModoExtra(
  id: 'mascotas',
  nombre: 'Pet Battle',
  lema: 'Duelo de mascotas',
  reglas: 'Escoge tu mascota y reparte sus puntos a tu manera',
  color: const Color(0xff8a5cff),
  portada: (_) => const PortadaMascotas(),
  abrir: (c) => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => const PantallaMascotas())),
);

/// Abre en la pantalla donde se escoge entre el boxeo, la pelea callejera y las mascotas.
class Aplicacion extends StatelessWidget {
  const Aplicacion({super.key, this.conexion, this.sonido = true});
  final ConexionDuelo? conexion;
  final bool sonido;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Total Boxing',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(),
    home: PantallaInicio(conexion: conexion, sonido: sonido, extras: [modoMascotas]),
  );
}
