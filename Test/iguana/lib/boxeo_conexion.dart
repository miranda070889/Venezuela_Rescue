/// Une lib/boxeo/ con la red (duelo.dart). Cada modalidad tiene su sala, para que no se crucen. La
/// callejera usa la de siempre: quien no ha actualizado pelea con todo, igual que en ella.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'boxeo/conexion.dart';
import 'boxeo/modalidad.dart';
import 'boxeo/registro.dart';
import 'duelo.dart';

/// La de la calle era la 1001: cambió con las patadas, porque una versión sin ellas no las ve venir y
/// la pelea saldría dispareja; y la 1003, con las cajas, por lo mismo. Quien no haya actualizado solo se
/// encuentra con otros iguales.
int salaDe(Modalidad m, {int jugadores = 2}) => switch (m) {
  // Cambió cuántas cajas salen y dónde cae lo que traen: sala nueva, que no se crucen versiones.
  // Y la del boxeo, porque ahora quien espera avisa que sigue ahí (ver duelo.dart): una versión vieja
  // no avisa, y su sala se daría por abandonada.
  // Y todas, al cambiar el daño al cuerpo y el alcance (y en la calle, correr en vez de esquivar).
  // La de la calle, además, al traer granadas las cajas.
  // Y todas otra vez: el daño al cuerpo; la granada, la jaula, donde se trepa, y El Vacío, con su clinch.
  // Y la de la calle, al recargar menos en el descanso y durar más el clinch y la malla.
  // Y otra vez la de la calle, con la mandarria en las cajas.
  // Y otra vez: quien reparte manda dónde está cada objeto, y al que se le cae la red un momento se le espera.
  Modalidad.calle => jugadores == 3 ? 1031 : 1030,
  Modalidad.boxeo => 1021,
};

class ConexionDuelo implements ConexionBoxeo {
  ConexionDuelo(this.red, {required this.nombre, this.sexo = 'm'});
  final Red red;
  final String nombre, sexo;

  static const _tope = Duration(seconds: 15);
  String? _sala;
  int _numero = 0;
  Completer<Encuentro?>? _espera;
  StreamSubscription<Jugador>? _sub;

  /// La búsqueda de tres: se completa al cancelarla.
  Completer<void>? _trio;

  @override
  bool get disponible => red.disponible;

  @override
  Future<Encuentro?> buscar({required Modalidad modalidad, required String peleador, String atuendo = '', String apodo = '', String escenario = '', String habilidad = '', Marca? marca, int jugadores = 2, void Function(int enSala)? alContar}) async {
    await cancelar();
    final espera = _espera = Completer<Encuentro?>(), numero = salaDe(modalidad, jugadores: jugadores);
    final uid = await red.conectar().timeout(_tope);
    if (espera.isCompleted) return null;
    // El boxeador escogido viaja donde los demás llevan su ropa.
    final yo = Jugador(uid: uid, nombre: nombre, sexo: sexo, puesto: ['boxeador:$peleador', if (atuendo.isNotEmpty) 'atuendo:$atuendo', if (apodo.isNotEmpty) 'apodo:$apodo', if (escenario.isNotEmpty) 'escenario:$escenario', if (habilidad.isNotEmpty) 'habilidad:$habilidad', if (marca != null) 'marca:${marca.codigo}']);
    if (jugadores == 3) return _buscarTrio(numero, yo, espera, alContar);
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

  /// Espera, sin límite de tiempo, a que estén los tres (el usuario lo pidió así: solo personas).
  Future<Encuentro?> _buscarTrio(int numero, Jugador yo, Completer<Encuentro?> espera, void Function(int enSala)? alContar) async {
    final cancela = _trio = Completer<void>();
    unawaited(espera.future.then((_) {
      if (!cancela.isCompleted) cancela.complete();
    }));
    final r = await red.buscarTrio(numero, yo, cancela.future, alContar: alContar);
    if (identical(_trio, cancela)) _trio = null;
    if (identical(_espera, espera)) _espera = null;
    if (r == null || espera.isCompleted) return null;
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

  void _cuidar(Future<void> f) => unawaited(f.catchError((Object e) => debugPrint('Boxeo: $e')));

  @override
  Future<void> cancelar() async {
    final e = _espera, s = _sala, t = _trio;
    _espera = null;
    _sala = null;
    _trio = null;
    if (t != null && !t.isCompleted) t.complete();
    if (e != null && !e.isCompleted) e.complete(null);
    unawaited(_sub?.cancel());
    _sub = null;
    if (s != null) _cuidar(red.cancelarSala(_numero, s));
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
