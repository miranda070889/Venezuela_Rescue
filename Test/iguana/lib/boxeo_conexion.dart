/// El boxeo en línea usa la misma conexión del duelo (duelo.dart): las mismas salas y partidas de
/// Realtime Database, con un número de misión propio para no mezclarse con las del juego.
/// Es el único archivo que une lib/boxeo/ con Venezuela Rescue.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'boxeo/conexion.dart';
import 'boxeo/registro.dart';
import 'duelo.dart';

const salaBoxeo = 1001;

class ConexionDuelo implements ConexionBoxeo {
  ConexionDuelo(this.red, {required this.nombre, this.sexo = 'm'});
  final Red red;
  final String nombre, sexo;

  static const _tope = Duration(seconds: 15);
  String? _sala;
  Completer<Encuentro?>? _espera;
  StreamSubscription<Jugador>? _sub;

  @override
  bool get disponible => red.disponible;

  @override
  Future<Encuentro?> buscar({required String peleador, String atuendo = '', String apodo = '', String escenario = '', String habilidad = '', Marca? marca}) async {
    await cancelar();
    final espera = _espera = Completer<Encuentro?>();
    final uid = await red.conectar().timeout(_tope);
    if (espera.isCompleted) return null;
    // El boxeador escogido viaja donde los demás llevan su ropa.
    final yo = Jugador(uid: uid, nombre: nombre, sexo: sexo, puesto: ['boxeador:$peleador', if (atuendo.isNotEmpty) 'atuendo:$atuendo', if (apodo.isNotEmpty) 'apodo:$apodo', if (escenario.isNotEmpty) 'escenario:$escenario', if (habilidad.isNotEmpty) 'habilidad:$habilidad', if (marca != null) 'marca:${marca.codigo}']);
    final r = await red.buscarSala(salaBoxeo, yo).timeout(_tope);
    final rival = r.rival;
    if (espera.isCompleted) {
      if (rival == null) {
        _cuidar(red.cancelarSala(salaBoxeo, r.sala));
      } else {
        // Se canceló justo al encontrar a alguien: que el otro no se quede esperando.
        _cuidar(red.partida(r.sala, rival.uid).salir());
      }
      return null;
    }
    if (rival != null) {
      _espera = null;
      return _encuentro(r.sala, rival, anfitrion: false);
    }
    _sala = r.sala;
    _sub = red.esperarRival(salaBoxeo, r.sala).listen((j) {
      _sala = null;
      if (!espera.isCompleted) espera.complete(_encuentro(r.sala, j, anfitrion: true));
    }, onError: (Object e) {
      if (!espera.isCompleted) espera.completeError(e);
    });
    return espera.future;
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

  void _cuidar(Future<void> f) => unawaited(f.catchError((Object e) => debugPrint('Boxeo: $e')));

  @override
  Future<void> cancelar() async {
    final e = _espera, s = _sala;
    _espera = null;
    _sala = null;
    if (e != null && !e.isCompleted) e.complete(null);
    unawaited(_sub?.cancel());
    _sub = null;
    if (s != null) _cuidar(red.cancelarSala(salaBoxeo, s));
  }
}

class _Canal implements CanalBoxeo {
  _Canal(this._red, this._p);
  final Red _red;
  final Partida _p;

  @override
  int? get hora => _red.hora;

  @override
  Stream<Mensaje> get mensajes => _p.eventos
      .map<Mensaje?>(
        (e) => switch (e) {
          PoseRival(:final datos) => MensajeEstado(datos),
          TiroRival(:final datos) => MensajeGolpe(datos),
          BalaRival(:final datos) => MensajeResultado(datos),
          RivalSeFue() => MensajeSeFue(),
          _ => null,
        },
      )
      .where((m) => m != null)
      .cast<Mensaje>();

  @override
  void estado(List<int> datos) => _p.enviarPose(datos);
  @override
  void golpe(List<int> datos) => _p.enviarTiro(datos);
  @override
  void resultado(List<int> datos) => _p.enviarBala(datos);
  @override
  Future<void> salir() => _p.salir();
}
