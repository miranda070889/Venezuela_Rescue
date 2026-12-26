/// Lo que el Impostor necesita para jugar en línea. Aquí no se nombra ningún servicio (ver lib/impostor_conexion.dart).
library;

import 'package:flutter/foundation.dart';

import '../conexion.dart';

/// Sube cuando dos teléfonos con versiones distintas no harían lo mismo en el Impostor. También hay que subirla cuando
/// sube versionReglas: las peleas son las mismas.
const versionImpostor = 2;

/// Uno de los que esperan en la sala.
class EnSala {
  const EnSala({required this.letra, required this.soyYo, required this.peleador, required this.apodo});
  final String letra, peleador, apodo;
  final bool soyYo;
}

/// Lo que se lleva a la sala.
typedef MiFicha = ({String peleador, String atuendo, String apodo, String habilidad});

/// Una partida que empieza: los demás (con sus puestos), el puesto de este jugador y por dónde se hablan.
class PartidaImpostor {
  const PartidaImpostor({required this.otros, required this.puesto, required this.semilla, required this.canal, this.maquinas = 0});
  final List<Contrincante> otros;
  final int puesto, semilla;

  /// Cuántas máquinas completan: van en los puestos que siguen a las personas, y las lleva el teléfono del puesto 0.
  final int maquinas;
  final CanalBoxeo canal;
}

/// Por qué no se pudo entrar, para decirlo tal cual.
class NoSePudo implements Exception {
  const NoSePudo(this.porque);
  final String porque;
  @override
  String toString() => porque;
}

/// La sala donde se espera. La cierra [salir], o que empiece la partida.
abstract class SalaImpostor {
  String get codigo;

  /// Puede entrar cualquiera, sin saber el código.
  bool get abierta;

  /// Los que hay, en orden: el primero es quien decide cuándo empezar.
  ValueListenable<List<EnSala>> get gente;
  bool get mando;

  /// Empieza con los que haya; con [completa], las máquinas ocupan los puestos libres. Dice si se pudo.
  Future<bool> empezar({bool completa = false});

  /// Se completa cuando empieza (null: se salió, o la sala dejó de servir).
  Future<PartidaImpostor?> get empieza;

  /// Volvió a la aplicación: que se sepa ya que sigue aquí.
  void latir();
  Future<void> salir();
}

abstract class ConexionImpostor {
  bool get disponible;

  /// Entra a una sala abierta, o abre una.
  Future<SalaImpostor> cualquiera(MiFicha yo);

  /// Abre una a la que solo se entra con el código.
  Future<SalaImpostor> crear(MiFicha yo);

  /// Entra con el código. Con [vuelve], si ya no existe se abre otra vez: así el grupo sigue junto en la próxima.
  Future<SalaImpostor> entrar(String codigo, MiFicha yo, {bool vuelve = false});
}

/// Sin letras ni números que se confundan al dictarlos.
const letrasCodigo = 'ABCDEFGHJKMNPQRSTUVWXYZ', largoCodigo = 4;
String limpiarCodigo(String t) => t.toUpperCase().replaceAll(RegExp('[^A-Z]'), '');
