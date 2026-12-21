/// La red de las peleas en línea: las salas donde se encuentran dos jugadores y lo que se mandan
/// mientras pelean.
///
/// Realtime Database (en el proyecto tutoria-a7fe5; todo bajo venezuela_rescue/, el nombre con que
/// nació: si se cambia, quien no haya actualizado deja de encontrar rivales):
///   salas/m{1002|1003}/{sala}         {estado: 'espera'|'lista', creada, a: jugador, b: jugador}
///   partidas/{sala}/pos/{uid}           lo último que hace cada uno
///   partidas/{sala}/tiros/{uid}/{push}  los golpes que lanza
///   partidas/{sala}/balas/{uid}/{push}  en qué terminó cada golpe
///   partidas/{sala}/vivo/{uid}          true mientras esté conectado
library;

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

/// Conecta con Firebase. Por ahora solo Android está configurado
/// (android/app/google-services.json). Si falla, se puede practicar igual.
Future<void> iniciarNube() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase no disponible: $e');
  }
}

/// La base de datos en tiempo real está en otro proyecto de Firebase (tutoria-a7fe5), donde la
/// app está registrada. Allí se entra como usuario anónimo.
const opcionesDuelo = FirebaseOptions(
  apiKey: 'AIzaSyBDESYmEv55kJ8RPcz7Vl0maD1vo2vgM_Q',
  appId: '1:131479064527:android:e6ce45a27afe960230ccba',
  messagingSenderId: '131479064527',
  projectId: 'tutoria-a7fe5',
  databaseURL: 'https://tutoria-a7fe5-default-rtdb.firebaseio.com',
);

/// Todo lo del duelo cuelga de aquí, separado de lo demás de esa base de datos.
const raizDuelo = 'venezuela_rescue';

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

/// Un golpe que lanzó el rival.
class TiroRival extends Evento {
  TiroRival(this.datos);
  final List<int> datos;
}

/// En qué terminó un golpe.
class BalaRival extends Evento {
  BalaRival(this.datos);
  final List<int> datos;
}

/// El rival cerró el juego, perdió la conexión o abandonó.
class RivalSeFue extends Evento {}

/// El transporte: Firebase en el teléfono, o en memoria para las pruebas.
abstract class Red {
  /// Hay cómo conectarse (Firebase está listo).
  bool get disponible;

  /// Entra a la red del duelo y devuelve el identificador de este jugador allí.
  Future<String> conectar();

  /// La hora del servidor (ms), la misma para los dos teléfonos; null: todavía no se sabe.
  int? get hora;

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
  void enviarTiro(List<int> datos);
  void enviarBala(List<int> datos);
  Future<void> salir();
}

// ---------------------------------------------------------------------------------------------
// Firebase.

/// Un intento de unirse a una sala (la función de la transacción).
///
/// Ojo: la primera vez Firebase llama con null porque todavía no tiene la sala en el teléfono.
/// Ahí no se puede abandonar: se devuelve null sin cambios, el servidor ve que no coincide y
/// vuelve a llamar con lo que de verdad hay.
@visibleForTesting
({Transaction cambio, Jugador? rival}) unirseASala(Object? v, Jugador yo) {
  if (v == null) return (cambio: Transaction.success(null), rival: null);
  if (v is! Map || v['estado'] != 'espera' || v['b'] != null) return (cambio: Transaction.abort(), rival: null);
  final rival = Jugador.deMapa(v['a']);
  if (rival == null || rival.uid == yo.uid) return (cambio: Transaction.abort(), rival: null);
  return (cambio: Transaction.success({...v, 'estado': 'lista', 'b': yo.aMapa()}), rival: rival);
}

class RedFirebase implements Red {
  FirebaseApp? _app;
  String? _uid;
  FirebaseDatabase get _db => FirebaseDatabase.instanceFor(app: _app!, databaseURL: opcionesDuelo.databaseURL);

  @override
  bool get disponible => Firebase.apps.isNotEmpty;

  @override
  int? get hora {
    final d = _desfaseHora;
    return d == null ? null : DateTime.now().millisecondsSinceEpoch + d;
  }

  /// Cuánto se diferencia el reloj de este teléfono del reloj del servidor (ms).
  int? _desfaseHora;
  StreamSubscription<DatabaseEvent>? _subHora;

  @override
  Future<String> conectar() async {
    final app = _app ??= Firebase.apps.where((a) => a.name == 'duelo').firstOrNull ?? await Firebase.initializeApp(name: 'duelo', options: opcionesDuelo);
    final auth = FirebaseAuth.instanceFor(app: app);
    final uid = _uid = auth.currentUser?.uid ?? (await auth.signInAnonymously()).user!.uid;
    _subHora ??= _db.ref('.info/serverTimeOffset').onValue.listen((e) {
      final v = e.snapshot.value;
      if (v is num) _desfaseHora = v.round();
    }, onError: (Object e) => debugPrint('Duelo: $e'));
    return uid;
  }

  DatabaseReference _salas(int mision) => _db.ref('$raizDuelo/salas/m$mision');

  @override
  Future<({String sala, Jugador? rival})> buscarSala(int mision, Jugador yo) async {
    final libre = await _unirse(mision, yo);
    if (libre != null) return libre;
    final nueva = _salas(mision).push();
    await nueva.onDisconnect().remove();
    await nueva.set({'estado': 'espera', 'creada': ServerValue.timestamp, 'a': yo.aMapa()});
    // Los dos buscaron casi a la vez y cada uno abrió su sala: el de la sala más nueva se pasa
    // a la más vieja (solo uno se mueve, así no se cruzan).
    final otra = await _unirse(mision, yo, antesDe: nueva.key);
    if (otra != null) {
      await cancelarSala(mision, nueva.key!);
      return otra;
    }
    return (sala: nueva.key!, rival: null);
  }

  /// Entra a una sala que esté esperando; con [antesDe], solo a las creadas antes que esa.
  Future<({String sala, Jugador rival})?> _unirse(int mision, Jugador yo, {String? antesDe}) async {
    final esperando = await _salas(mision).orderByChild('estado').equalTo('espera').limitToFirst(6).get();
    for (final s in esperando.children) {
      if (antesDe != null && s.key!.compareTo(antesDe) >= 0) continue;
      Jugador? rival;
      final r = await s.ref.runTransaction((v) {
        final paso = unirseASala(v, yo);
        rival = paso.rival;
        return paso.cambio;
      }, applyLocally: false);
      if (r.committed && rival != null) return (sala: s.key!, rival: rival!);
    }
    return null;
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
        final d = _enteros(e.snapshot.value, 4);
        if (d != null) _salida.add(PoseRival(d));
      }),
      // Solo los últimos: en una pelea larga son muchos, y el teléfono los guardaba todos.
      _ref.child('tiros/$_rival').limitToLast(30).onChildAdded.listen((e) {
        final d = _enteros(e.snapshot.value, 6);
        if (d != null) _salida.add(TiroRival(d));
      }),
      _ref.child('balas/$_rival').limitToLast(60).onChildAdded.listen((e) {
        final d = _enteros(e.snapshot.value, 7);
        if (d != null) _salida.add(BalaRival(d));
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

  /// Una lista de al menos [n] enteros, o null si llegó otra cosa.
  static List<int>? _enteros(Object? v, int n) => v is List && v.length >= n && v.every((k) => k is int) ? [for (final k in v) k as int] : null;

  void _cuidar(Future<Object?> f) => unawaited(f.catchError((Object e) {
    debugPrint('Duelo: $e');
    return null;
  }));

  @override
  Stream<Evento> get eventos => _salida.stream;

  @override
  void enviarPose(List<int> datos) => _cuidar(_ref.child('pos/$_yo').set(datos));

  @override
  void enviarTiro(List<int> datos) => _cuidar(_ref.child('tiros/$_yo').push().set(datos));

  @override
  void enviarBala(List<int> datos) => _cuidar(_ref.child('balas/$_yo').push().set(datos));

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
  final partidas = <String, StreamController<(String, Evento)>>{};
  int _n = 0;

  StreamController<(String, Evento)> _partida(String sala) => partidas[sala] ??= StreamController.broadcast(sync: true);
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
  int? get hora => DateTime.now().millisecondsSinceEpoch;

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
  _PartidaLocal(this._canal, this._yo, this._rival);
  final StreamController<(String, Evento)> _canal;
  final String _yo, _rival;

  @override
  Stream<Evento> get eventos => _canal.stream.where((e) => e.$1 == _rival).map((e) => e.$2);

  void _mandar(Evento e) {
    if (!_canal.isClosed) _canal.add((_yo, e));
  }

  @override
  void enviarPose(List<int> datos) => _mandar(PoseRival(datos));

  @override
  void enviarTiro(List<int> datos) => _mandar(TiroRival(datos));

  @override
  void enviarBala(List<int> datos) => _mandar(BalaRival(datos));

  @override
  Future<void> salir() async => _mandar(RivalSeFue());
}
