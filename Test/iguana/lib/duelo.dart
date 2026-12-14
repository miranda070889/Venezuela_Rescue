/// Duelo en línea (prueba, solo la Misión 1): dos jugadores en la misma misión al mismo tiempo.
///
/// Cada teléfono simula su propia copia del nivel (es igual en los dos: el azar tiene semilla
/// fija). Por la red solo viaja lo mínimo:
/// - dónde está cada uno, 10 veces por segundo, para dibujar al rival con sus colores;
/// - lo que cada uno tomó primero (mango, enemigo, corneta, jefe): el primero que lo reclama
///   se lo queda y al otro le desaparece sin premio;
/// - los golpes al jefe, que comparten su vida;
/// - el final de cada uno.
///
/// Realtime Database (en el proyecto tutoria-a7fe5, que ya la tiene; todo bajo venezuela_rescue/):
///   salas/m1/{sala}            {estado: 'espera'|'lista', creada, a: jugador, b: jugador}
///   partidas/{sala}/pos/{uid}  [ms, x, y, banderas]
///   partidas/{sala}/tomados/{clave} = uid
///   partidas/{sala}/golpes/{push}   {u: uid, f: fuerza}
///   partidas/{sala}/fin/{uid}       {puntos, gano}
///   partidas/{sala}/vivo/{uid}      true mientras esté conectado
library;

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import 'fantasma.dart' show Modo, Pose;
import 'mundo.dart';

/// Misiones que se pueden jugar en línea (por ahora, la prueba con la primera).
const misionesEnLinea = {1};

/// La base de datos en tiempo real está en otro proyecto de Firebase (tutoria-a7fe5), donde la
/// app está registrada. Allí el juego entra como usuario anónimo; Google sigue siendo del
/// proyecto del juego (récords y fantasmas).
const opcionesDuelo = FirebaseOptions(
  apiKey: 'AIzaSyBDESYmEv55kJ8RPcz7Vl0maD1vo2vgM_Q',
  appId: '1:131479064527:android:e6ce45a27afe960230ccba',
  messagingSenderId: '131479064527',
  projectId: 'tutoria-a7fe5',
  databaseURL: 'https://tutoria-a7fe5-default-rtdb.firebaseio.com',
);

/// Todo lo del duelo cuelga de aquí, separado de lo demás de esa base de datos.
const raizDuelo = 'venezuela_rescue';

/// Puntos (XP) del duelo por cada cosa que se toma primero.
const xpDueloCorneta = 20, xpDueloEnemigo = 5, xpDueloMango = 1, xpDueloDorado = 10, xpDueloJefe = 100;

/// Cada cuánto se manda la posición (segundos) y cuánto atrás se dibuja al rival para que
/// siempre haya dos muestras entre las que moverlo suave.
const pasoPose = .1, retrasoRival = .15;

class Jugador {
  const Jugador({required this.uid, required this.nombre, required this.sexo, required this.puesto});
  final String uid, nombre, sexo;
  final List<String> puesto;

  Map<String, Object> aMapa() => {'uid': uid, 'nombre': nombre, 'sexo': sexo, 'puesto': puesto};

  static Jugador? deMapa(Object? v) {
    if (v is! Map) return null;
    final uid = v['uid'], nombre = v['nombre'];
    if (uid is! String || nombre is! String) return null;
    final p = v['puesto'];
    return Jugador(
      uid: uid,
      nombre: nombre.length > 20 ? nombre.substring(0, 20) : nombre,
      sexo: v['sexo'] == 'f' ? 'f' : 'm',
      puesto: [if (p is List) for (final id in p) if (id is String) id],
    );
  }
}

/// Lo que llega del rival durante la partida.
sealed class Evento {}

class PoseRival extends Evento {
  PoseRival(this.datos);
  final List<int> datos;
}

class Tomado extends Evento {
  Tomado(this.clave, this.uid);
  final String clave, uid;
}

class GolpeJefe extends Evento {
  GolpeJefe(this.uid, this.fuerza);
  final String uid;
  final int fuerza;
}

class FinRival extends Evento {
  FinRival(this.puntos, {required this.gano});
  final int puntos;
  final bool gano;
}

/// El rival cerró el juego, perdió la conexión o abandonó.
class RivalSeFue extends Evento {}

/// El transporte: Firebase en el teléfono, o en memoria para las pruebas.
abstract class Red {
  /// Hay cómo conectarse (Firebase está listo).
  bool get disponible;

  /// Entra a la red del duelo y devuelve el identificador de este jugador allí.
  Future<String> conectar();

  /// Se une a una sala que esté esperando (devuelve el rival) o crea una nueva (rival null).
  Future<({String sala, Jugador? rival})> buscarSala(int mision, Jugador yo);

  /// Avisa cuando alguien se une a la sala que creó este jugador.
  Stream<Jugador> esperarRival(int mision, String sala);

  Future<void> cancelarSala(int mision, String sala);

  /// La partida ya empezada: lo que llega del rival y lo que se le manda.
  Partida partida(String sala, String rival);
}

abstract class Partida {
  Stream<Evento> get eventos;
  void enviarPose(List<int> datos);
  void reclamar(String clave);
  void golpear(int fuerza);
  void terminar(int puntos, {required bool gano});
  Future<void> salir();
}

// ---------------------------------------------------------------------------------------------
// Firebase.

class RedFirebase implements Red {
  FirebaseApp? _app;
  String? _uid;
  FirebaseDatabase get _db => FirebaseDatabase.instanceFor(app: _app!, databaseURL: opcionesDuelo.databaseURL);

  @override
  bool get disponible => Firebase.apps.isNotEmpty;

  @override
  Future<String> conectar() async {
    final app = _app ??= Firebase.apps.where((a) => a.name == 'duelo').firstOrNull ?? await Firebase.initializeApp(name: 'duelo', options: opcionesDuelo);
    final auth = FirebaseAuth.instanceFor(app: app);
    return _uid = auth.currentUser?.uid ?? (await auth.signInAnonymously()).user!.uid;
  }

  DatabaseReference _salas(int mision) => _db.ref('$raizDuelo/salas/m$mision');

  @override
  Future<({String sala, Jugador? rival})> buscarSala(int mision, Jugador yo) async {
    final esperando = await _salas(mision).orderByChild('estado').equalTo('espera').limitToFirst(6).get();
    for (final s in esperando.children) {
      final ref = s.ref;
      Jugador? rival;
      final r = await ref.runTransaction((v) {
        if (v is! Map || v['estado'] != 'espera' || v['b'] != null) return Transaction.abort();
        rival = Jugador.deMapa(v['a']);
        if (rival == null || rival!.uid == yo.uid) return Transaction.abort();
        return Transaction.success({...v, 'estado': 'lista', 'b': yo.aMapa()});
      }, applyLocally: false);
      if (r.committed && rival != null) return (sala: s.key!, rival: rival);
    }
    final nueva = _salas(mision).push();
    await nueva.onDisconnect().remove();
    await nueva.set({'estado': 'espera', 'creada': ServerValue.timestamp, 'a': yo.aMapa()});
    return (sala: nueva.key!, rival: null);
  }

  @override
  Stream<Jugador> esperarRival(int mision, String sala) => _salas(mision)
      .child('$sala/b')
      .onValue
      .map((e) => Jugador.deMapa(e.snapshot.value))
      .where((j) => j != null)
      .cast<Jugador>()
      .take(1)
      .map((j) {
        // Ya están los dos: la sala deja de existir (la partida sigue en partidas/).
        final ref = _salas(mision).child(sala);
        unawaited(ref.onDisconnect().cancel().then((_) => ref.remove()).catchError((Object e) => debugPrint('Sala: $e')));
        return j;
      });

  @override
  Future<void> cancelarSala(int mision, String sala) async {
    final ref = _salas(mision).child(sala);
    await ref.onDisconnect().cancel();
    await ref.remove();
  }

  @override
  Partida partida(String sala, String rival) => _PartidaFirebase(_db.ref('$raizDuelo/partidas/$sala'), _uid!, rival);
}

class _PartidaFirebase implements Partida {
  _PartidaFirebase(this._ref, this._yo, this._rival) {
    final vivo = _ref.child('vivo/$_yo');
    unawaited(vivo.onDisconnect().remove().then((_) => vivo.set(true)).catchError((Object e) => debugPrint('Duelo: $e')));
    _subs.addAll([
      _ref.child('pos/$_rival').onValue.listen((e) {
        final v = e.snapshot.value;
        if (v is List && v.length >= 4 && v.every((n) => n is int)) _salida.add(PoseRival([for (final n in v) n as int]));
      }),
      _ref.child('tomados').onChildAdded.listen((e) {
        final u = e.snapshot.value;
        if (u is String && e.snapshot.key != null) _salida.add(Tomado(e.snapshot.key!, u));
      }),
      _ref.child('golpes').onChildAdded.listen((e) {
        final v = e.snapshot.value;
        if (v is Map && v['u'] is String && v['f'] is int) _salida.add(GolpeJefe(v['u'] as String, v['f'] as int));
      }),
      _ref.child('fin/$_rival').onValue.listen((e) {
        final v = e.snapshot.value;
        if (v is Map && v['puntos'] is int) _salida.add(FinRival(v['puntos'] as int, gano: v['gano'] == true));
      }),
      _ref.child('vivo/$_rival').onValue.listen((e) {
        // Se fue solo si alguna vez estuvo: al principio puede no haber llegado todavía.
        if (e.snapshot.value == true) {
          _visto = true;
        } else if (_visto) {
          _salida.add(RivalSeFue());
        }
      }),
    ]);
  }

  final DatabaseReference _ref;
  final String _yo, _rival;
  final _salida = StreamController<Evento>.broadcast();
  final _subs = <StreamSubscription<Object?>>[];
  bool _visto = false;

  void _cuidar(Future<Object?> f) => unawaited(f.catchError((Object e) {
    debugPrint('Duelo: $e');
    return null;
  }));

  @override
  Stream<Evento> get eventos => _salida.stream;

  @override
  void enviarPose(List<int> datos) => _cuidar(_ref.child('pos/$_yo').set(datos));

  @override
  void reclamar(String clave) => _cuidar(_ref.child('tomados/$clave').runTransaction((v) => v == null ? Transaction.success(_yo) : Transaction.abort(), applyLocally: false));

  @override
  void golpear(int fuerza) => _cuidar(_ref.child('golpes').push().set({'u': _yo, 'f': fuerza}));

  @override
  void terminar(int puntos, {required bool gano}) => _cuidar(_ref.child('fin/$_yo').set({'puntos': puntos, 'gano': gano}));

  @override
  Future<void> salir() async {
    for (final s in _subs) {
      await s.cancel();
    }
    await _salida.close();
    try {
      await _ref.child('vivo/$_yo').remove();
      await _ref.child('vivo/$_yo').onDisconnect().cancel();
    } catch (e) {
      debugPrint('Duelo: $e');
    }
  }
}

// ---------------------------------------------------------------------------------------------
// En memoria: dos jugadores del mismo proceso (pruebas).

class ServidorLocal {
  final salas = <String, Map<String, Object?>>{};
  final _cambios = StreamController<void>.broadcast(sync: true);
  final partidas = <String, ({Map<String, String> tomados, StreamController<(String, Evento)> canal})>{};
  int _n = 0;

  ({Map<String, String> tomados, StreamController<(String, Evento)> canal}) _partida(String sala) =>
      partidas[sala] ??= (tomados: {}, canal: StreamController.broadcast(sync: true));
}

class RedLocal implements Red {
  RedLocal(this.servidor, this.uid);
  final ServidorLocal servidor;
  final String uid;

  @override
  bool get disponible => true;

  @override
  Future<String> conectar() async => uid;

  @override
  Future<({String sala, Jugador? rival})> buscarSala(int mision, Jugador yo) async {
    for (final e in servidor.salas.entries) {
      final s = e.value;
      if (s['mision'] != mision || s['estado'] != 'espera' || (s['a']! as Jugador).uid == uid) continue;
      s
        ..['estado'] = 'lista'
        ..['b'] = yo;
      servidor._cambios.add(null);
      return (sala: e.key, rival: s['a'] as Jugador);
    }
    final sala = 's${servidor._n++}';
    servidor.salas[sala] = {'mision': mision, 'estado': 'espera', 'a': yo};
    return (sala: sala, rival: null);
  }

  @override
  Stream<Jugador> esperarRival(int mision, String sala) async* {
    while (true) {
      final b = servidor.salas[sala]?['b'];
      if (b is Jugador) {
        servidor.salas.remove(sala);
        yield b;
        return;
      }
      if (!servidor.salas.containsKey(sala)) return;
      await servidor._cambios.stream.first;
    }
  }

  @override
  Future<void> cancelarSala(int mision, String sala) async {
    servidor.salas.remove(sala);
    servidor._cambios.add(null);
  }

  @override
  Partida partida(String sala, String rival) => _PartidaLocal(servidor._partida(sala), uid, rival);
}

class _PartidaLocal implements Partida {
  _PartidaLocal(this._p, this._yo, this._rival);
  final ({Map<String, String> tomados, StreamController<(String, Evento)> canal}) _p;
  final String _yo, _rival;

  /// Todos reciben los reclamos y los golpes (también los propios, como en Firebase);
  /// lo demás, solo el rival.
  @override
  Stream<Evento> get eventos => _p.canal.stream.where((e) => e.$1 == _rival || e.$2 is Tomado || e.$2 is GolpeJefe).map((e) => e.$2);

  void _mandar(Evento e) {
    if (!_p.canal.isClosed) _p.canal.add((_yo, e));
  }

  @override
  void enviarPose(List<int> datos) => _mandar(PoseRival(datos));

  @override
  void reclamar(String clave) {
    if (_p.tomados.containsKey(clave)) return;
    _p.tomados[clave] = _yo;
    _mandar(Tomado(clave, _yo));
  }

  @override
  void golpear(int fuerza) => _mandar(GolpeJefe(_yo, fuerza));

  @override
  void terminar(int puntos, {required bool gano}) => _mandar(FinRival(puntos, gano: gano));

  @override
  Future<void> salir() async => _mandar(RivalSeFue());
}

// ---------------------------------------------------------------------------------------------
// El duelo durante la partida.

/// Cómo va el rival.
enum EstadoRival { jugando, gano, perdio, seFue }

class Duelo extends ChangeNotifier {
  Duelo({required this.partida, required this.yo, required this.rival}) : _reloj = Stopwatch()..start() {
    _sub = partida.eventos.listen(_recibir);
  }

  final Partida partida;
  final Jugador yo, rival;
  late final StreamSubscription<Evento> _sub;
  Mundo? _mundo;

  /// Lo que se quedó cada uno (confirmado por la red).
  final mios = <String>{}, suyos = <String>{};
  EstadoRival estadoRival = EstadoRival.jugando;
  bool _termine = false, cerrado = false;

  int get misPuntos => _puntos(mios);
  int get puntosRival => _puntos(suyos);

  /// Ya se sabe quién ganó: terminaron los dos, o el rival se fue.
  bool get decidido => _termine && estadoRival != EstadoRival.jugando;

  int _puntos(Set<String> claves) {
    var n = 0;
    for (final c in claves) {
      n += switch (c[0]) {
        'c' => xpDueloCorneta,
        'e' => xpDueloEnemigo,
        'j' => xpDueloJefe,
        'm' => _dorado(c) ? xpDueloDorado : xpDueloMango,
        _ => 0,
      };
    }
    return n;
  }

  bool _dorado(String c) {
    final m = _mundo, k = int.tryParse(c.substring(1)) ?? -1;
    return m != null && k >= 0 && k < m.mangos.length && m.mangos[k].dorado;
  }

  // --- La pose del rival -----------------------------------------------------------------------

  /// Últimas muestras recibidas: [ms del rival, x, y, banderas].
  final _muestras = <List<int>>[];
  double? _desfase;
  final Stopwatch _reloj;
  double get _ahora => _reloj.elapsedMicroseconds / 1e6;

  /// Banderas de la pose.
  static const _izq = 1, _suelo = 2, _agachado = 4, _oculto = 8, _escudo = 16;

  /// Dónde dibujar al rival ahora; null = todavía no se sabe o no se ve.
  Pose? poseRival() {
    final d = _desfase;
    if (d == null || _muestras.isEmpty) return null;
    final t = (_ahora - d - retrasoRival) * 1000;
    var a = _muestras.first, b = a;
    for (final m in _muestras) {
      b = m;
      if (m[0] >= t) break;
      a = m;
    }
    final span = b[0] - a[0];
    final f = span <= 0 ? 1.0 : ((t - a[0]) / span).clamp(0.0, 1.0);
    var dx = (b[1] - a[1]).toDouble(), dy = (b[2] - a[2]).toDouble();
    // Reapareció en otro lado: no se desliza por el mapa.
    if (dx.abs() > 300 || dy.abs() > 300) dx = dy = 0;
    final k = f < .5 ? a[3] : b[3], dt = span <= 0 ? pasoPose : span / 1000;
    return (
      x: a[1] + dx * f,
      y: a[2] + dy * f,
      vx: dx / dt,
      vy: dy / dt,
      izq: k & _izq != 0,
      suelo: k & _suelo != 0,
      agachado: k & _agachado != 0,
      oculto: k & _oculto != 0,
      modo: Modo.values[(k >> 8).clamp(0, Modo.values.length - 1)],
    );
  }

  bool get escudoRival => _muestras.isNotEmpty && _muestras.last[3] & _escudo != 0;

  void _nuevaPose(List<int> p) {
    if (_muestras.isNotEmpty && p[0] <= _muestras.last[0]) return; // Llegó tarde o repetida.
    _muestras.add(p);
    if (_muestras.length > 8) _muestras.removeAt(0);
    // Diferencia entre los relojes, suavizada para que los saltos de la red no se noten.
    final d = _ahora - p[0] / 1000, antes = _desfase;
    _desfase = antes == null || (d - antes).abs() > 1 ? d : antes + (d - antes) * .1;
  }

  // --- Cada cuadro -------------------------------------------------------------------------------

  double _paraPose = 0;

  /// Envía lo que pasó en este cuadro. Casi siempre no hay nada: solo la pose cada 0,1 s.
  void cuadro(Mundo m, double dt) {
    _mundo = m;
    if (cerrado) return;
    if (m.reclamos.isNotEmpty) {
      for (final c in m.reclamos) {
        if (!suyos.contains(c)) partida.reclamar(c);
      }
      m.reclamos.clear();
    }
    if (m.golpesJefe.isNotEmpty) {
      m.golpesJefe.forEach(partida.golpear);
      m.golpesJefe.clear();
    }
    _paraPose -= dt;
    if (_paraPose <= 0) {
      _paraPose = pasoPose;
      final oculto = m.muerto >= 0 || m.entrando >= 0 || m.gano;
      partida.enviarPose([
        (_ahora * 1000).round(),
        m.x.round(),
        m.y.round(),
        (m.dir < 0 ? _izq : 0) | (m.suelo ? _suelo : 0) | (m.agachado ? _agachado : 0) | (oculto ? _oculto : 0) | (m.escudo ? _escudo : 0) | Modo.pie.index << 8,
      ]);
    }
  }

  /// Este jugador terminó (ganó o se quedó sin vidas).
  void terminar({required bool gano}) {
    if (_termine) return;
    _termine = true;
    if (!cerrado) partida.terminar(misPuntos, gano: gano);
    notifyListeners();
  }

  void _recibir(Evento e) {
    if (cerrado) return;
    switch (e) {
      case PoseRival(:final datos):
        _nuevaPose(datos);
        return; // No cambia el marcador.
      case Tomado(:final clave, :final uid):
        if (uid == yo.uid) {
          mios.add(clave);
        } else {
          suyos.add(clave);
          _mundo?.tomadoPorRival(clave);
        }
      case GolpeJefe(:final uid, :final fuerza):
        if (uid == yo.uid) return;
        _mundo?.golpeRivalAlJefe(fuerza);
        return;
      case FinRival(:final gano):
        estadoRival = gano ? EstadoRival.gano : EstadoRival.perdio;
      case RivalSeFue():
        if (estadoRival == EstadoRival.jugando) estadoRival = EstadoRival.seFue;
    }
    notifyListeners();
  }

  /// Se acabó el duelo para este jugador: deja de escuchar y avisa que se fue.
  Future<void> cerrar() async {
    if (cerrado) return;
    cerrado = true;
    await _sub.cancel();
    await partida.salir();
  }
}
