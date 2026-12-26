/// Une lib/boxeo/ con la red (duelo.dart). Cada modalidad tiene su sala, para que no se crucen.
library;

import 'dart:async';
import 'dart:math';

import 'package:firebase_database/firebase_database.dart' show Transaction;
import 'package:flutter/foundation.dart';

import 'boxeo/conexion.dart';
import 'boxeo/impostor/conexion_impostor.dart';
import 'boxeo/impostor/reglas.dart';
import 'boxeo/modalidad.dart';
import 'boxeo/registro.dart';
import 'boxeo/version.dart';
import 'duelo.dart';

part 'impostor_conexion.dart';

/// La sala de cada pelea. Ya no cambia de número con cada versión: cuando cambiaba, dos teléfonos con versiones
/// distintas esperaban para siempre, cada uno en la suya, sin saber por qué.
int salaDe(Modalidad m, {int jugadores = 2}) => switch (m) {
  Modalidad.calle => jugadores == 3 ? 1042 : 1041,
  Modalidad.boxeo => 1040,
};

/// Las últimas de cuando la versión era el número de la sala: solo se miran, para avisarle a quien espera.
List<int> salasViejas(Modalidad m, {int jugadores = 2}) => switch (m) {
  Modalidad.calle => jugadores == 3 ? const [1031, 1029] : const [1030, 1028],
  Modalidad.boxeo => const [1021],
};

class ConexionDuelo implements ConexionBoxeo {
  ConexionDuelo(this.red, {required this.nombre, this.sexo = 'm'});
  final Red red;
  final String nombre, sexo;

  /// Las salas del Impostor, por la misma red.
  late final impostor = ConexionImpostorDuelo(red, nombre: nombre);

  static const _tope = Duration(seconds: 15);

  /// La búsqueda que está en marcha: se completa al cancelarla.
  Completer<void>? _busca;

  @override
  bool get disponible => red.disponible;

  /// Espera, sin límite de tiempo, a que estén todos (el usuario lo pidió así: solo personas).
  @override
  Future<Encuentro?> buscar({required Modalidad modalidad, required String peleador, String atuendo = '', String apodo = '', String escenario = '', String habilidad = '', Marca? marca, int jugadores = 2, void Function(int enSala)? alContar, void Function(int cual)? alOtraVersion}) async {
    await cancelar();
    final cancela = _busca = Completer<void>();
    final uid = await red.conectar().timeout(_tope);
    if (cancela.isCompleted) return null;
    // El boxeador escogido viaja donde los demás llevan su ropa.
    final yo = Jugador(uid: uid, nombre: nombre, sexo: sexo, puesto: ['boxeador:$peleador', if (atuendo.isNotEmpty) 'atuendo:$atuendo', if (apodo.isNotEmpty) 'apodo:$apodo', if (escenario.isNotEmpty) 'escenario:$escenario', if (habilidad.isNotEmpty) 'habilidad:$habilidad', if (marca != null) 'marca:${marca.codigo}']);
    final r = await red.buscar(salaDe(modalidad, jugadores: jugadores), yo, cancela.future, cupo: jugadores, version: versionReglas, viejas: salasViejas(modalidad, jugadores: jugadores), alContar: alContar, alOtraVersion: alOtraVersion);
    if (identical(_busca, cancela)) _busca = null;
    if (r == null) return null;
    if (jugadores == 2) return _encuentro(r.sala, r.jugadores[1 - r.puesto], anfitrion: r.puesto == 0);
    final otros = [
      for (final (i, j) in r.jugadores.indexed)
        if (i != r.puesto) (i, j),
    ];
    final (_, primero) = otros.first;
    Contrincante de(int i, Jugador j) => Contrincante(nombre: j.nombre, peleador: _dato(j, 'boxeador:'), puesto: i, atuendo: _dato(j, 'atuendo:'), apodo: limpiarApodo(_dato(j, 'apodo:')), escenario: _dato(j, 'escenario:'), habilidad: _dato(j, 'habilidad:'), marca: Marca.leer(_dato(j, 'marca:')));
    return Encuentro(
      nombre: primero.nombre,
      peleador: _dato(primero, 'boxeador:'),
      atuendo: _dato(primero, 'atuendo:'),
      apodo: limpiarApodo(_dato(primero, 'apodo:')),
      escenario: _dato(r.jugadores.first, 'escenario:'),
      habilidad: _dato(primero, 'habilidad:'),
      marca: Marca.leer(_dato(primero, 'marca:')),
      semilla: r.sala.codeUnits.fold(7, (a, b) => (a * 31 + b) % 1000003),
      anfitrion: r.puesto == 0,
      otros: [for (final (i, j) in otros) de(i, j)],
      puesto: r.puesto,
      canal: _Canal(red, red.grupo(r.sala, [for (final (_, j) in otros) j.uid]), {for (final (i, j) in otros) j.uid: i}),
    );
  }

  static String _dato(Jugador j, String que) => j.puesto.where((p) => p.startsWith(que)).map((p) => p.substring(que.length)).firstOrNull ?? '';

  Encuentro _encuentro(String sala, Jugador j, {required bool anfitrion}) => Encuentro(
    nombre: j.nombre,
    peleador: _dato(j, 'boxeador:'),
    atuendo: _dato(j, 'atuendo:'),
    apodo: limpiarApodo(_dato(j, 'apodo:')),
    escenario: _dato(j, 'escenario:'),
    habilidad: _dato(j, 'habilidad:'),
    marca: Marca.leer(_dato(j, 'marca:')),
    semilla: sala.codeUnits.fold(7, (a, b) => (a * 31 + b) % 1000003),
    anfitrion: anfitrion,
    canal: _Canal(red, red.partida(sala, j.uid)),
  );

  @override
  Future<void> cancelar() async {
    final b = _busca;
    _busca = null;
    if (b != null && !b.isCompleted) b.complete();
  }
}

class _Canal implements CanalBoxeo {
  /// [puestos]: en la pelea de tres, el puesto de cada rival según su uid (vacío: la de dos).
  _Canal(this._red, this._p, [this._puestos = const {}]);
  final Red _red;
  final Partida _p;
  final Map<String, int> _puestos;

  @override
  int? get hora => _red.hora;

  @override
  Stream<Mensaje> get mensajes => _p.eventos.where((e) => _puestos.isEmpty || _puestos.containsKey(e.de)).map((e) {
    final de = _puestos[e.de];
    return switch (e) {
      PoseRival(:final datos) => MensajeEstado(datos, de),
      TiroRival(:final datos) => MensajeGolpe(datos, de),
      BalaRival(:final datos) => MensajeResultado(datos, de),
      RivalSeFue() => MensajeSeFue(de),
    };
  });

  @override
  void estado(List<int> datos) => _p.enviarPose(datos);
  @override
  void golpe(List<int> datos) => _p.enviarTiro(datos);
  @override
  void resultado(List<int> datos) => _p.enviarBala(datos);
  @override
  Future<void> salir() => _p.salir();
}
