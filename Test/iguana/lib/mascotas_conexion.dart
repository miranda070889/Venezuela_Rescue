/// Une Pet Battle (lib/mascotas) con la red de los duelos (duelo.dart): sus salas son la 2001 (1 vs 1) y
/// la 2002 (2 vs 2), y en la partida solo viajan las órdenes de cada turno, como "tiros".
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'duelo.dart';
import 'mascotas/en_linea.dart';

class ConexionMascotasDuelo implements ConexionMascotas {
  ConexionMascotasDuelo(this.red, {this.nombre = 'Entrenador'});
  final Red red;
  final String nombre;

  static const _tope = Duration(seconds: 15);
  String? _sala;
  int _numero = 0;
  Completer<RivalEnLinea?>? _espera;
  StreamSubscription<Jugador>? _sub;

  @override
  bool get disponible => red.disponible;

  @override
  Future<RivalEnLinea?> buscar({required int porEquipo, required List<String> datos}) async {
    await cancelar();
    final espera = _espera = Completer<RivalEnLinea?>(), numero = salaMascotas(porEquipo);
    final uid = await red.conectar().timeout(_tope);
    if (espera.isCompleted) return null;
    final yo = Jugador(uid: uid, nombre: nombre, sexo: 'm', puesto: datos);
    final r = await red.buscarSala(numero, yo).timeout(_tope);
    final rival = r.rival;
    if (espera.isCompleted) {
      if (rival == null) {
        _cuidar(red.cancelarSala(numero, r.sala));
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
    _numero = numero;
    _sub = red.esperarRival(numero, r.sala).listen((j) {
      _sala = null;
      if (!espera.isCompleted) espera.complete(_encuentro(r.sala, j, anfitrion: true));
    }, onError: (Object e) {
      if (!espera.isCompleted) espera.completeError(e);
    });
    return espera.future;
  }

  RivalEnLinea _encuentro(String sala, Jugador j, {required bool anfitrion}) => RivalEnLinea(
    nombre: j.nombre,
    datos: j.puesto,
    semilla: sala.codeUnits.fold(7, (a, b) => (a * 31 + b) % 1000003),
    anfitrion: anfitrion,
    canal: _Canal(red.partida(sala, j.uid)),
  );

  void _cuidar(Future<void> f) => unawaited(f.catchError((Object e) => debugPrint('Mascotas: $e')));

  @override
  Future<void> cancelar() async {
    final e = _espera, s = _sala;
    _espera = null;
    _sala = null;
    if (e != null && !e.isCompleted) e.complete(null);
    unawaited(_sub?.cancel());
    _sub = null;
    if (s != null) _cuidar(red.cancelarSala(_numero, s));
  }
}

class _Canal implements CanalMascotas {
  /// Escucha desde ya y guarda lo que llegue hasta que la pantalla del combate lo lea: el rival puede
  /// mandar su primera orden antes de que esa pantalla exista.
  _Canal(this._p) {
    _sub = _p.eventos.listen((e) {
      if (e is TiroRival) _guardado.add(e.datos);
      if (e is RivalSeFue) _guardado.add(null);
    });
  }
  final Partida _p;
  final _guardado = StreamController<List<int>?>();
  StreamSubscription<Evento>? _sub;

  @override
  Stream<List<int>?> get llegan => _guardado.stream;

  @override
  void mandar(List<int> orden) => _p.enviarTiro(orden);

  @override
  Future<void> salir() async {
    await _sub?.cancel();
    // Sin esperar: si nadie lo escuchó nunca, el cierre no termina.
    unawaited(_guardado.close());
    await _p.salir();
  }
}
