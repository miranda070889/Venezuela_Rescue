import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'boxeo/pantalla_inicio.dart';
import 'boxeo_conexion.dart';
import 'duelo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]));
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
  final (yo, _) = await (quienJuega(), iniciarNube()).wait;
  runApp(Aplicacion(conexion: ConexionDuelo(RedFirebase(), nombre: yo.nombre, sexo: yo.sexo)));
}

/// El nombre con que lo ve el rival: el del perfil que tenía en este teléfono, si lo tenía.
Future<({String nombre, String sexo})> quienJuega() async {
  var nombre = '', sexo = '';
  try {
    final p = await SharedPreferences.getInstance();
    nombre = p.getString('nombre') ?? '';
    sexo = p.getString('sexo') ?? '';
  } catch (e) {
    debugPrint('Perfil: $e');
  }
  return (nombre: nombre.isEmpty ? 'Boxeador' : nombre, sexo: sexo == 'f' ? 'f' : 'm');
}

/// Abre en la pantalla donde se escoge entre el boxeo y la pelea callejera.
class Aplicacion extends StatelessWidget {
  const Aplicacion({super.key, this.conexion, this.sonido = true});
  final ConexionDuelo? conexion;
  final bool sonido;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Total Boxing',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(),
    home: PantallaInicio(conexion: conexion, sonido: sonido),
  );
}
