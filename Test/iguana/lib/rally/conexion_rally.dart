/// Lo que el Rally necesita para jugar en línea. Aquí no se nombra ningún servicio (ver lib/rally_conexion.dart).
library;

import 'package:flutter/foundation.dart';

import '../duelo.dart' show Partida;
import 'carrera.dart';
import 'reglas.dart';

class EnSalaRally {
  const EnSalaRally({required this.letra, required this.soyYo, required this.apodo, required this.color});
  final String letra, apodo;
  final bool soyYo;
  final Color4 color;
}

class PartidaRally {
  const PartidaRally({required this.corredores, required this.yo, required this.etapas, required this.semilla, required this.canal, required this.hora, this.pista, this.orden, this.soloBotones = false});
  final List<Corredor> corredores;
  final int yo, etapas, semilla;

  /// La que se escogió, si es una sola etapa (null: al azar).
  final int? pista;

  /// Las pistas que tocan, en orden: las sacó de la bolsa quien dio la salida, contando lo que ha corrido cada uno.
  final List<int>? orden;

  /// Todos giran con los botones, sin importar lo que cada uno tenga escogido.
  final bool soloBotones;
  final Partida canal;
  final int Function() hora;
}

/// Por qué no se pudo entrar, para decirlo tal cual.
class RallyNoSePudo implements Exception {
  const RallyNoSePudo(this.porque);
  final String porque;
  @override
  String toString() => porque;
}

abstract class SalaRally {
  String get codigo;

  /// Hasta cuántos jugadores, y cuántas etapas: lo escogió quien la abrió.
  int get cupo;
  int get etapas;

  /// Con una sola etapa, la que se escogió (null: al azar).
  int? get pista;

  /// Quien la abrió apagó el volante y la inclinación: todos giran con los botones.
  bool get soloBotones;
  ValueListenable<List<EnSalaRally>> get gente;

  /// El primero de la lista decide cuándo empezar.
  bool get mando;

  /// Cambia de auto, si nadie tiene ese.
  Future<bool> escoger(Color4 c);
  Future<bool> empezar();

  /// Se completa cuando empieza (null: se salió, o la sala dejó de servir).
  Future<PartidaRally?> get empieza;
  void latir();
  Future<void> salir();
}

typedef FichaRally = ({String apodo, Color4 color});

abstract class ConexionRally {
  /// Lo que ha corrido este jugador ([BolsaPistas.texto]), para que las pistas se repartan parejo.
  String historia = '';
  bool get disponible;
  Future<SalaRally> cualquiera(FichaRally yo);
  Future<SalaRally> crear(FichaRally yo, {required int cupo, required int etapas, int? pista, bool soloBotones});
  Future<SalaRally> entrar(String codigo, FichaRally yo);
}
