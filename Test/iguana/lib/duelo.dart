/// Duelo en línea: dos jugadores en la misma misión al mismo tiempo.
///
/// Cada teléfono tiene su copia del nivel (igual en los dos: el azar tiene semilla fija), pero
/// los enemigos los mueve uno solo, el anfitrión, para que los dos vean los mismos:
/// - el anfitrión los simula (cada uno va por el jugador que tenga más cerca) y manda una foto
///   10 veces por segundo, más cada bala que disparan;
/// - el invitado los dibuja entre foto y foto, un poco atrás (como al rival), y deja que sus
///   balas vuelen por su cuenta: cada jugador decide si a él lo alcanzaron;
/// - el invitado ve sus golpes al momento y se los manda al anfitrión, que los cuenta y anota
///   quién venció a cada enemigo (el jefe tiene una sola vida, la del anfitrión).
/// Además viajan dónde está cada uno (10 veces por segundo), cada disparo (para verlo salir de
/// la mano del rival), lo que cada uno tomó primero (mango, corneta: el primero se lo queda) y
/// el final de cada uno.
///
/// En la carrera y en la huida (mundos 9 y 10) cada teléfono mueve a sus enemigos
/// ([Mundo.cadaUno]), pero los mangos y los objetivos también son del primero que llega. Los
/// animales de la carrera son de cada quien: sus claves llevan '_a' o '_b'.
///
/// Con la pose viaja lo que se le ve al otro: su mascota, el superpoder que tiene encendido, la
/// bolsa que carga y por dónde va su camión (mundo 13). Lo que lanza su mascota y las bolsas que
/// arroja van como un disparo más.
///
/// La salida es pareja: cada teléfono avisa cuando terminó de cargar la misión (con la hora del
/// servidor) y los dos arrancan a la misma hora, [cuentaSalida] después de que cargó el último.
///
/// Realtime Database (en el proyecto tutoria-a7fe5, que ya la tiene; todo bajo venezuela_rescue/):
///   salas/m1/{sala}            {estado: 'espera'|'lista', creada, a: jugador, b: jugador}
///   partidas/{sala}/pos/{uid}  [ms, x, y, banderas, hora en que terminó de cargar (0: aún no),
///                                mascota, gracia de la mascota, superpoder, bolsa, camión]
///   partidas/{sala}/tiros/{uid}/{push}  [ms, x, y, vx, vy, poder]
///   partidas/{sala}/enemigos/{uid}      [ms, (id, tipo, x, y, banderas, vida, boca, reloj)…]  (anfitrión)
///   partidas/{sala}/balas/{uid}/{push}  [ms, tipo, x, y, vx, vy, espera]                    (anfitrión)
///   partidas/{sala}/tomados/{clave} = uid de quien se lo queda (los enemigos los anota el anfitrión)
///   partidas/{sala}/golpes/{push}   {u: uid, e: enemigo, f: fuerza}                         (invitado)
///   partidas/{sala}/fin/{uid}       {puntos, gano}
///   partidas/{sala}/vivo/{uid}      true mientras esté conectado
/// La campaña (los mismos dos, misión tras misión) está en campana.dart.
library;

import 'dart:async';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import 'fantasma.dart' show Modo, Pose, modoDe;
import 'mascotas.dart' show mascotas;
import 'mundo.dart';

part 'campana.dart';

/// Misiones que se pueden jugar en línea. Se van abriendo de a una: cada una necesita que su
/// forma de moverse, sus enemigos y su jefe viajen bien por la red.
const misionesEnLinea = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14};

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
const xpDueloObjetivo = 20, xpDueloEnemigo = 5, xpDueloMango = 1, xpDueloDorado = 10, xpDueloJefe = 100;

/// Cada cuánto se manda la posición (segundos) y cuánto atrás se dibuja al rival para que
/// siempre haya dos muestras entre las que moverlo suave.
const pasoPose = .1, retrasoRival = .15;

/// La cuenta antes de arrancar, desde que cargó el último (en ms): alcanza para que el aviso
/// llegue al otro teléfono. Y cuánto se espera (en segundos) a un rival que no termina de cargar.
const cuentaSalida = 3000, esperaRival = 90.0;

/// Estados de los enemigos tal como viajan en la foto (por su número). Uno que no esté aquí
/// llega como 'espera'. Solo se agregan al final: el número de cada uno no cambia.
const estadosEnemigo = [
  'espera', 'avisa', 'ataca', 'sube', 'mira', 'pica', 'baja', 'grita', 'sonido', 'picada', 'cae', //
  'mareada', 'tierra', 'arrastra', 'llama', 'vuela', 'salta', 'salto', 'aire', 'asoma', 'carga', //
  'corre', 'embiste', 'lanza', 'nada', 'burbujea', 'pisoteo', 'pisoton', 'jaula', 'roca',
  'escupe', 'rueda', // La Iguanota (mundo 2).
  'cardumen', 'ola', // El Bagre (mundo 3).
  'posado', // Zamuros en las guayas (mundo 10).
  'escombro', 'ratones', // La Rata Terremoto (mundo 4).
  'fuego', 'tornado', 'lluvia', // El Águila Arpía (mundo 5).
  'canto', 'grito', 'hechizo', 'huye', 'vuelve', 'descarga', // La Sirena, sus sardinas y las medusas (mundo 6).
  'barriles', 'emboscada', 'acecha', // Barrilón y los tiburones (mundo 7).
  'agazapa', 'brinca', 'camina', 'concha', 'grazna', 'jadea', 'muerde', 'ronda', // El zoológico (mundo 8).
  'oculto', 'hunde', // El escorpión y las serpientes de la arena (mundo 11).
  'patrulla', 'apunta', 'dispara', 'pausa', 'trepa', 'clava', // Las ratas mineras y los Ratazo (mundo 12).
  'aletea', // El Zamurote (mundo 13).
];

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

/// Un disparo del rival: [ms, x, y, vx, vy, poder].
class TiroRival extends Evento {
  TiroRival(this.datos);
  final List<int> datos;
}

/// La foto de los enemigos que manda el anfitrión.
class EnemigosRival extends Evento {
  EnemigosRival(this.datos);
  final List<int> datos;
}

/// Una bala de un enemigo que mandó el anfitrión: [ms, tipo, x, y, vx, vy, espera].
class BalaRival extends Evento {
  BalaRival(this.datos);
  final List<int> datos;
}

/// Un golpe del invitado a un enemigo (lo cuenta el anfitrión).
class GolpeEnemigo extends Evento {
  GolpeEnemigo(this.uid, this.enemigo, this.fuerza);
  final String uid;
  final int enemigo, fuerza;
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

  /// La hora del servidor (ms), la misma para los dos teléfonos; null: todavía no se sabe.
  int? get hora;

  /// Se une a una sala que esté esperando (devuelve el rival) o crea una nueva (rival null).
  Future<({String sala, Jugador? rival})> buscarSala(int mision, Jugador yo);

  /// Avisa cuando alguien se une a la sala que creó este jugador.
  Stream<Jugador> esperarRival(int mision, String sala);

  Future<void> cancelarSala(int mision, String sala);

  /// La partida ya empezada: lo que llega del rival y lo que se le manda.
  Partida partida(String sala, String rival);

  // --- Campaña (ver campana.dart) ---

  /// Crea una campaña y devuelve su código.
  Future<String> crearCampana(Jugador yo);

  /// Entra (o vuelve a entrar) con el código. null: no existe o ya tiene dos jugadores.
  Future<Campana?> unirseCampana(String codigo, Jugador yo);

  /// La campaña cada vez que cambia.
  Stream<Campana> verCampana(String codigo);

  /// Este jugador está listo para jugar la ronda [ronda] (0: ya no).
  Future<void> listoCampana(String codigo, String uid, int ronda);

  /// Cambia la misión de la ronda [ronda] (si todavía es la que toca).
  Future<void> elegirMisionCampana(String codigo, int ronda, int mision);

  /// Los puntos y las vidas de este jugador en [ronda] (que fue [mision]); si era la que tocaba,
  /// la campaña sigue con la próxima.
  Future<void> anotarCampana(String codigo, String uid, int ronda, int mision, int puntos, int vidas);
}

abstract class Partida {
  Stream<Evento> get eventos;
  void enviarPose(List<int> datos);
  void enviarTiro(List<int> datos);
  void enviarEnemigos(List<int> datos);
  void enviarBala(List<int> datos);

  /// Se queda con [clave] si nadie la tomó antes; [para]: a nombre de otro (el anfitrión anota
  /// los enemigos que venció el invitado).
  void reclamar(String clave, {String? para});
  void golpear(int enemigo, int fuerza);
  void terminar(int puntos, {required bool gano});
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

  DatabaseReference _campana(String codigo) => _db.ref('$raizDuelo/campanas/$codigo');

  @override
  Future<String> crearCampana(Jugador yo) async {
    // El código se escoge al azar: si ya existe (casi nunca), se prueba otro.
    for (var k = 0; k < 8; k++) {
      final codigo = codigoCampana();
      final r = await _campana(codigo).runTransaction(
        (v) => v == null ? Transaction.success({...nuevaCampana(yo), 'creada': DateTime.now().millisecondsSinceEpoch}) : Transaction.abort(),
        applyLocally: false,
      );
      if (r.committed) return codigo;
    }
    throw StateError('No se pudo crear la campaña');
  }

  @override
  Future<Campana?> unirseCampana(String codigo, Jugador yo) async {
    final r = await _campana(codigo).runTransaction((v) {
      // Como en las salas: la primera vez llega null aunque exista; el servidor vuelve a llamar.
      if (v == null) return Transaction.success(null);
      final n = v is Map ? unirseACampana(v, yo) : null;
      return n == null ? Transaction.abort() : Transaction.success(n);
    }, applyLocally: false);
    final c = Campana.deMapa(codigo, r.snapshot.value);
    return c != null && c.tiene(yo.uid) ? c : null;
  }

  @override
  Stream<Campana> verCampana(String codigo) =>
      _campana(codigo).onValue.map((e) => Campana.deMapa(codigo, e.snapshot.value)).where((c) => c != null).cast<Campana>();

  @override
  Future<void> listoCampana(String codigo, String uid, int ronda) => _campana(codigo).child('listos/$uid').set(ronda);

  @override
  Future<void> elegirMisionCampana(String codigo, int ronda, int mision) async {
    await _campana(codigo).runTransaction((v) {
      if (v == null) return Transaction.success(null);
      return v is Map ? Transaction.success(elegirEnCampana(v, ronda, mision)) : Transaction.abort();
    }, applyLocally: false);
  }

  @override
  Future<void> anotarCampana(String codigo, String uid, int ronda, int mision, int puntos, int vidas) async {
    await _campana(codigo).runTransaction((v) {
      if (v == null) return Transaction.success(null);
      return v is Map ? Transaction.success(anotarEnCampana(v, uid, ronda, mision, puntos, vidas)) : Transaction.abort();
    }, applyLocally: false);
  }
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
      _ref.child('tomados').onChildAdded.listen((e) {
        final u = e.snapshot.value;
        if (u is String && e.snapshot.key != null) _salida.add(Tomado(e.snapshot.key!, u));
      }),
      // Solo los últimos: en una misión larga son miles, y el teléfono los guardaba todos.
      _ref.child('tiros/$_rival').limitToLast(30).onChildAdded.listen((e) {
        final d = _enteros(e.snapshot.value, 6);
        if (d != null) _salida.add(TiroRival(d));
      }),
      _ref.child('balas/$_rival').limitToLast(60).onChildAdded.listen((e) {
        final d = _enteros(e.snapshot.value, 7);
        if (d != null) _salida.add(BalaRival(d));
      }),
      _ref.child('enemigos/$_rival').onValue.listen((e) {
        final d = _enteros(e.snapshot.value, 1);
        if (d != null) _salida.add(EnemigosRival(d));
      }),
      _ref.child('golpes').onChildAdded.listen((e) {
        final v = e.snapshot.value;
        if (v is Map && v['u'] is String && v['e'] is int && v['f'] is int) _salida.add(GolpeEnemigo(v['u'] as String, v['e'] as int, v['f'] as int));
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
  void enviarEnemigos(List<int> datos) => _cuidar(_ref.child('enemigos/$_yo').set(datos));

  @override
  void enviarBala(List<int> datos) => _cuidar(_ref.child('balas/$_yo').push().set(datos));

  @override
  void reclamar(String clave, {String? para}) =>
      _cuidar(_ref.child('tomados/$clave').runTransaction((v) => v == null ? Transaction.success(para ?? _yo) : Transaction.abort(), applyLocally: false));

  @override
  void golpear(int enemigo, int fuerza) => _cuidar(_ref.child('golpes').push().set({'u': _yo, 'e': enemigo, 'f': fuerza}));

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
  final campanas = <String, Map<Object?, Object?>>{};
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

  @override
  Future<String> crearCampana(Jugador yo) async {
    var codigo = codigoCampana(Random(servidor._n++));
    while (servidor.campanas.containsKey(codigo)) {
      codigo = codigoCampana(Random(servidor._n++));
    }
    servidor.campanas[codigo] = nuevaCampana(yo);
    servidor._cambios.add(null);
    return codigo;
  }

  @override
  Future<Campana?> unirseCampana(String codigo, Jugador yo) async {
    final v = servidor.campanas[codigo];
    final n = v == null ? null : unirseACampana(v, yo);
    if (n == null) return null;
    servidor.campanas[codigo] = n;
    servidor._cambios.add(null);
    return Campana.deMapa(codigo, n);
  }

  @override
  Stream<Campana> verCampana(String codigo) {
    StreamSubscription<void>? s;
    late final StreamController<Campana> c;
    void mandar() {
      final x = Campana.deMapa(codigo, servidor.campanas[codigo]);
      if (x != null) c.add(x);
    }

    c = StreamController(
      onListen: () {
        s = servidor._cambios.stream.listen((_) => mandar());
        mandar();
      },
      onCancel: () => s?.cancel(),
    );
    return c.stream;
  }

  @override
  Future<void> listoCampana(String codigo, String uid, int ronda) async {
    final v = servidor.campanas[codigo];
    if (v == null) return;
    servidor.campanas[codigo] = {
      ...v,
      'listos': {...?(v['listos'] as Map?), uid: ronda},
    };
    servidor._cambios.add(null);
  }

  @override
  Future<void> elegirMisionCampana(String codigo, int ronda, int mision) async {
    final v = servidor.campanas[codigo];
    if (v == null) return;
    servidor.campanas[codigo] = elegirEnCampana(v, ronda, mision);
    servidor._cambios.add(null);
  }

  @override
  Future<void> anotarCampana(String codigo, String uid, int ronda, int mision, int puntos, int vidas) async {
    final v = servidor.campanas[codigo];
    if (v == null) return;
    servidor.campanas[codigo] = anotarEnCampana(v, uid, ronda, mision, puntos, vidas);
    servidor._cambios.add(null);
  }
}

class _PartidaLocal implements Partida {
  _PartidaLocal(this._p, this._yo, this._rival);
  final ({Map<String, String> tomados, StreamController<(String, Evento)> canal}) _p;
  final String _yo, _rival;

  /// Todos reciben los reclamos y los golpes (también los propios, como en Firebase);
  /// lo demás, solo el rival.
  @override
  Stream<Evento> get eventos => _p.canal.stream.where((e) => e.$1 == _rival || e.$2 is Tomado || e.$2 is GolpeEnemigo).map((e) => e.$2);

  void _mandar(Evento e) {
    if (!_p.canal.isClosed) _p.canal.add((_yo, e));
  }

  @override
  void enviarPose(List<int> datos) => _mandar(PoseRival(datos));

  @override
  void enviarTiro(List<int> datos) => _mandar(TiroRival(datos));

  @override
  void enviarEnemigos(List<int> datos) => _mandar(EnemigosRival(datos));

  @override
  void enviarBala(List<int> datos) => _mandar(BalaRival(datos));

  @override
  void reclamar(String clave, {String? para}) {
    if (_p.tomados.containsKey(clave)) return;
    _p.tomados[clave] = para ?? _yo;
    _mandar(Tomado(clave, para ?? _yo));
  }

  @override
  void golpear(int enemigo, int fuerza) => _mandar(GolpeEnemigo(_yo, enemigo, fuerza));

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
  Duelo({required this.partida, required this.yo, required this.rival, this.hora}) : _reloj = Stopwatch()..start() {
    _sub = partida.eventos.listen(_recibir);
  }

  final Partida partida;
  final Jugador yo, rival;

  // --- La salida ---------------------------------------------------------------------------------

  /// La hora del servidor (ver [Red.hora]).
  final int? Function()? hora;

  /// Cuándo terminó de cargar cada uno (hora del servidor) y a qué hora de [_reloj] arrancan.
  int? _listoYo, _listoRival;
  double? _arranque, _desdeListo;

  /// El rival ya está jugando: usa una versión del juego que no espera.
  bool _rivalNoEspera = false;

  /// Este teléfono terminó de cargar la misión. Se puede llamar en cada cuadro.
  void preparado() {
    _desdeListo ??= _ahora;
    if (_listoYo != null) return;
    // La hora del servidor llega al conectarse; si no llega, sirve la del teléfono.
    final h = hora?.call();
    if (h == null && hora != null && _ahora - _desdeListo! < 4) return;
    _listoYo = h ?? DateTime.now().millisecondsSinceEpoch;
    _paraPose = 0; // Que el rival se entere ya.
  }

  /// Segundos que faltan para arrancar (0 o menos: ya); null: falta que cargue alguno de los dos.
  double? get falta {
    final a = _arranque;
    if (a != null) return a - _ahora;
    final y = _listoYo, r = _listoRival;
    if (y == null) return null;
    if (_rivalNoEspera || estadoRival != EstadoRival.jugando || _ahora - _desdeListo! > esperaRival) {
      _arranque = _ahora;
    } else if (r != null) {
      // Los dos hacen la misma cuenta, así que arrancan a la vez. Con tope, por si un reloj anda mal.
      final h = hora?.call() ?? DateTime.now().millisecondsSinceEpoch;
      _arranque = _ahora + ((max(y, r) + cuentaSalida - h) / 1000).clamp(0.0, cuentaSalida / 1000 + 1);
    } else {
      return null;
    }
    return _arranque! - _ahora;
  }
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
        'c' => xpDueloObjetivo,
        'e' => xpDueloEnemigo,
        'j' => xpDueloJefe,
        'm' => _dorado(c) ? xpDueloDorado : xpDueloMango,
        _ => 0,
      };
    }
    return n;
  }

  bool _dorado(String c) {
    final m = _mundo, k = int.tryParse(c.substring(1).split('_').first) ?? -1;
    return m != null && k >= 0 && k < m.mangos.length && m.mangos[k].dorado;
  }

  // --- La pose del rival -----------------------------------------------------------------------

  /// Últimas muestras recibidas: [ms del rival, x, y, banderas].
  final _muestras = <List<int>>[];
  double? _desfase;
  final Stopwatch _reloj;
  double get _ahora => _reloj.elapsedMicroseconds / 1e6;

  /// El momento del rival (en sus ms) que se dibuja ahora: un poco atrás, para tener siempre
  /// dos muestras entre las que moverse. null = todavía no se sabe.
  double? get _tRival {
    final d = _desfase;
    return d == null ? null : (_ahora - d - retrasoRival) * 1000;
  }

  /// Las dos muestras de [l] (cada una empieza con sus ms) alrededor de [t], y cuánto se ha
  /// avanzado de una a otra.
  static (List<int>, List<int>, double) _tramo(List<List<int>> l, double t) {
    var a = l.first, b = a;
    for (final m in l) {
      b = m;
      if (m[0] >= t) break;
      a = m;
    }
    final span = b[0] - a[0];
    return (a, b, span <= 0 ? 1.0 : ((t - a[0]) / span).clamp(0.0, 1.0));
  }

  /// Banderas de la pose.
  static const _izq = 1, _suelo = 2, _agachado = 4, _oculto = 8, _escudo = 16, _burbuja = 32, _renace = 64;

  /// Dónde dibujar al rival ahora; null = todavía no se sabe o no se ve.
  Pose? poseRival() {
    final t = _tRival;
    if (t == null || _muestras.isEmpty) return null;
    final (a, b, f) = _tramo(_muestras, t);
    final span = b[0] - a[0];
    var dx = (b[1] - a[1]).toDouble(), dy = (b[2] - a[2]).toDouble();
    final k = f < .5 ? a[3] : b[3], modo = Modo.values[((k >> 8) & 15).clamp(0, Modo.values.length - 1)];
    // Reapareció en otro lado: no se desliza por el mapa. Los carros sí avanzan mucho en cada muestra.
    final salto = modo == Modo.camion || modo == Modo.patrulla ? 2400 : 300;
    if (dx.abs() > salto || dy.abs() > salto) dx = dy = 0;
    final dt = span <= 0 ? pasoPose : span / 1000;
    return (
      x: a[1] + dx * f,
      y: a[2] + dy * f,
      vx: dx / dt,
      vy: dy / dt,
      izq: k & _izq != 0,
      suelo: k & _suelo != 0,
      agachado: k & _agachado != 0,
      oculto: k & _oculto != 0,
      modo: modo,
    );
  }

  bool get escudoRival => _muestras.isNotEmpty && _muestras.last[3] & _escudo != 0;

  /// La muestra que se está dibujando ahora (la misma de [poseRival]).
  List<int>? get _ahoraRival {
    final t = _tRival;
    if (t == null || _muestras.isEmpty) return null;
    final (a, b, f) = _tramo(_muestras, t);
    return f < .5 ? a : b;
  }

  /// Lo que viene después de la hora de carga: 0 si el otro juega una versión que no lo manda.
  int _extra(int k) {
    final m = _ahoraRival;
    return m != null && m.length > k ? m[k] : 0;
  }

  static T? _uno<T>(List<T> l, int n) => n > 0 && n <= l.length ? l[n - 1] : null;

  /// La mascota que acompaña al rival, y de 1 a 0 mientras hace su gracia.
  String? get mascotaRival => _uno(mascotas, _extra(5))?.id;
  double get graciaRival => (_extra(6) / 100).clamp(0.0, 1.0);

  /// El superpoder que el rival tiene encendido (null: ninguno).
  Superpoder? get superRival => _uno(superpoderes, _extra(7));

  /// La forma de la bolsa de basura que lleva al hombro (null: ninguna).
  int? get bolsaRival => _extra(8) > 0 ? _extra(8) - 1 : null;

  /// La burbuja verde de su Tsunami, y si su Fénix lo está levantando.
  bool get burbujaRival => (_ahoraRival?[3] ?? 0) & _burbuja != 0;
  bool get renaceRival => (_ahoraRival?[3] ?? 0) & _renace != 0;

  /// Por dónde va su camión del aseo, entre una muestra y otra.
  double? get camionRival {
    final t = _tRival;
    if (t == null || _muestras.isEmpty) return null;
    final (a, b, f) = _tramo(_muestras, t);
    if (a.length < 10 || b.length < 10) return null;
    return (b[9] - a[9]).abs() > 300 ? b[9].toDouble() : a[9] + (b[9] - a[9]) * f;
  }

  /// Hacia dónde mira su patrulla (en radianes), entre una muestra y otra.
  double get rumboRival {
    final t = _tRival;
    if (t == null || _muestras.isEmpty) return 0;
    final (a, b, f) = _tramo(_muestras, t);
    if (a.length < 10 || b.length < 10) return 0;
    return _entreRumbos(a[9], b[9], f);
  }

  /// De un rumbo a otro (en grados) por el lado más corto; en radianes.
  static double _entreRumbos(int a, int b, double f) => (a + ((b - a + 540) % 360 - 180) * f) * pi / 180;

  void _nuevaPose(List<int> p) {
    if (_muestras.isNotEmpty && p[0] <= _muestras.last[0]) return; // Llegó tarde o repetida.
    _muestras.add(p);
    if (_muestras.length > 8) _muestras.removeAt(0);
    // Diferencia entre los relojes, suavizada para que los saltos de la red no se noten.
    final d = _ahora - p[0] / 1000, antes = _desfase;
    _desfase = antes == null || (d - antes).abs() > 1 ? d : antes + (d - antes) * .1;
  }

  /// Para los enemigos: dónde está el rival según lo último que llegó (sin el retraso con que
  /// se dibuja, para que no apunten tan atrás).
  void _ponerRival(Mundo m) {
    final b = _muestras.lastOrNull;
    if (b == null || m.cadaUno || estadoRival != EstadoRival.jugando || b[3] & _oculto != 0) {
      m.rival = null;
      return;
    }
    final a = _muestras.length > 1 ? _muestras[_muestras.length - 2] : b, dt = (b[0] - a[0]) / 1000;
    m.rival = (x: b[1].toDouble(), y: b[2].toDouble(), vx: dt > 0 && (b[1] - a[1]).abs() < 300 ? (b[1] - a[1]) / dt : 0.0);
    if (b[1] > m.inicioJefe) m.rivalEnJefe = true;
  }

  // --- Lo que hace el rival a su hora ------------------------------------------------------------

  /// Disparos del rival y balas de los enemigos: salen cuando el dibujo llega a su momento, así
  /// el disparo sale de la mano del rival y la bala de la boca del enemigo.
  final _porSalir = <(int, void Function(Mundo, double))>[];

  void _programar(List<int> d, void Function(Mundo, List<int>, double) hacer) => _porSalir.add((d[0], (m, atraso) => hacer(m, d.sublist(1), atraso)));

  void _soltar(Mundo m) {
    if (_porSalir.isEmpty) return;
    final t = _tRival;
    _porSalir.removeWhere((e) {
      if (t != null && e.$1 > t) return false;
      final atraso = t == null ? 0.0 : (t - e.$1) / 1000;
      if (atraso < 1) e.$2(m, atraso); // Si se atrasó más de un segundo, ya pasó.
      return true;
    });
  }

  // --- Los enemigos ------------------------------------------------------------------------------

  /// El que mueve a los enemigos: uno solo, el mismo en los dos teléfonos.
  bool get anfitrion => yo.uid.compareTo(rival.uid) < 0;

  /// Datos por enemigo en la foto: id, tipo, x, y, banderas, vida, boca y reloj (en centésimas).
  static const _porEnemigo = 8;

  /// Hasta dónde (de cualquiera de los dos jugadores) se mandan los enemigos.
  static const _alcanceFoto = 1600;

  /// Las últimas fotos del anfitrión (el invitado las dibuja como al rival: un poco atrás).
  final _fotos = <List<int>>[];

  /// La foto de los motorizados (mundo 14): número, 0 (para que otra versión la ignore), x, z,
  /// rumbo en grados, velocidad, vida y estado.
  static const _estadosMoto = ['robo', 'corre', 'preso'];

  /// La foto de los enemigos que están cerca de alguno de los dos.
  List<int> _foto(Mundo m, int ms) {
    final k = m.persecucion;
    if (k != null) {
      return [
        ms,
        for (final o in k.motos) ...[o.n, 0, o.x.round(), o.z.round(), (o.rumbo * 180 / pi).round(), o.velo.round(), o.vida, max(0, _estadosMoto.indexOf(o.estado))],
      ];
    }
    final r = m.rival, f = [ms];
    for (final i in m.iguanas) {
      if (!i.viva || i.id < 0) continue;
      if ((i.x - m.x).abs() > _alcanceFoto && (r == null || (i.x - r.x).abs() > _alcanceFoto)) continue;
      final e = estadosEnemigo.indexOf(i.estado);
      f.addAll([
        i.id,
        i.tipo.index,
        i.x.round(),
        i.y.round(),
        (i.dir > 0 ? 1 : 0) | (i.alta ? 2 : 0) | max(0, e) << 2,
        i.vida,
        (i.boca * 100).round(),
        (i.reloj * 100).round().clamp(-99999, 99999),
      ]);
    }
    return f;
  }

  /// Las balas nuevas de los enemigos, para que el rival las vea (si le quedan cerca).
  void _enviarBalas(Mundo m, int ms) {
    final r = m.rival;
    for (final p in m.proyectiles) {
      if (p.enviado || p.poder != null || p.mia || p.ajeno || p.tipo == TipoProy.luz) continue;
      p.enviado = true;
      if (r == null || (p.x - r.x).abs() > _alcanceFoto) continue;
      partida.enviarBala([ms, p.tipo.index, p.x.round(), p.y.round(), p.vx.round(), p.vy.round(), (p.espera * 1000).round()]);
    }
  }

  void _nuevaFoto(List<int> f) {
    if (_fotos.isNotEmpty && f[0] <= _fotos.last[0]) return;
    _fotos.add(f);
    if (_fotos.length > 8) _fotos.removeAt(0);
  }

  /// El invitado: pone a cada enemigo donde estaba en ese momento según el anfitrión.
  void _moverEnemigos(Mundo m) {
    if (_fotos.isEmpty) return;
    final (a, b, f) = _tramo(_fotos, _tRival ?? _fotos.last[0].toDouble());
    final dt = b[0] > a[0] ? (b[0] - a[0]) / 1000 : pasoPose;
    final enA = {for (var k = 1; k + _porEnemigo <= a.length; k += _porEnemigo) a[k]: k};
    if (m.persecucion != null) {
      for (var k = 1; k + _porEnemigo <= b.length; k += _porEnemigo) {
        final ka = enA[b[k]], p = ka == null ? b : a, kp = ka ?? k;
        double entre(int c) => p[kp + c] + (b[k + c] - p[kp + c]) * f;
        m.motoRemota(b[k], entre(2), entre(3), _entreRumbos(p[kp + 4], b[k + 4], f), entre(5), b[k + 6], _estadosMoto[b[k + 7].clamp(0, 2)]);
      }
      return;
    }
    for (var k = 1; k + _porEnemigo <= b.length; k += _porEnemigo) {
      final tipo = b[k + 1];
      if (tipo < 0 || tipo >= Tipo.values.length) continue;
      // Si no estaba en la foto anterior, se queda en la nueva.
      final ka = enA[b[k]], p = ka == null ? b : a, kp = ka ?? k;
      var dx = (b[k + 2] - p[kp + 2]).toDouble(), dy = (b[k + 3] - p[kp + 3]).toDouble();
      final salto = dx.abs() > 400 || dy.abs() > 400;
      final u = salto ? 1.0 : f, ex = p[kp + 2] + dx * u, ey = p[kp + 3] + dy * u;
      if (salto) dx = dy = 0;
      final i = m.enemigoRed(b[k], Tipo.values[tipo], ex, ey);
      if (i == null) continue;
      final (q, kq) = u < .5 ? (p, kp) : (b, k);
      final banderas = q[kq + 4], antes = i.estado;
      i
        ..x = ex
        ..y = ey
        ..vx = dx / dt
        ..vy = dy / dt
        ..dir = banderas & 1 != 0 ? 1 : -1
        ..alta = banderas & 2 != 0
        ..estado = estadosEnemigo[min(banderas >> 2, estadosEnemigo.length - 1)]
        ..boca = q[kq + 6] / 100
        ..reloj = q[kq + 7] / 100;
      // La vida solo baja: los golpes propios ya se descontaron aquí antes de que el anfitrión
      // los cuente; si baja más, fue el anfitrión quien le pegó.
      if (q[kq + 5] < i.vida) {
        i
          ..vida = q[kq + 5]
          ..golpe = .16;
      }
      // La planeadora que ya aterrizó camina (no se sabe por la foto: sigue 'vuela').
      if (i.tipo == Tipo.planea && i.estado == 'vuela' && ey >= 0) i.bajo = true;
      if (i.estado != antes) m.cambioRemoto(i, antes);
    }
  }

  // --- Cada cuadro -------------------------------------------------------------------------------

  double _paraPose = 0;
  bool _fotoVacia = false;

  /// Envía lo que pasó en este cuadro y pone lo del rival. Casi siempre no hay nada que enviar:
  /// solo la pose (y, del anfitrión, la foto de los enemigos) cada 0,1 s.
  void cuadro(Mundo m, double dt) {
    _mundo = m;
    if (cerrado) return;
    // Si el anfitrión ya no juega, el invitado mueve a los enemigos desde donde quedaron.
    m.enemigosRemotos = !anfitrion && !m.cadaUno && estadoRival == EstadoRival.jugando;
    _ponerRival(m);
    if (m.basurero) m.camionRival = estadoRival == EstadoRival.jugando ? camionRival : null;
    _soltar(m);
    if (m.enemigosRemotos) _moverEnemigos(m);
    final propia = anfitrion ? '_a' : '_b';
    for (final r in m.reclamos) {
      final c = m.carrera != null && r[0] == 'e' ? '$r$propia' : r;
      if (!suyos.contains(c)) partida.reclamar(c);
    }
    m.reclamos.clear();
    for (final c in m.bajasRival) {
      partida.reclamar(c, para: rival.uid);
    }
    m.bajasRival.clear();
    for (final (id, f) in m.golpes) {
      partida.golpear(id, f);
    }
    m.golpes.clear();
    final ms = (_ahora * 1000).round();
    for (final t in m.tiros) {
      partida.enviarTiro([ms, ...t]);
    }
    m.tiros.clear();
    if (anfitrion && !m.cadaUno) _enviarBalas(m, ms);
    _paraPose -= dt;
    if (_paraPose <= 0) {
      _paraPose = pasoPose;
      final oculto = m.muerto >= 0 || m.entrando >= 0 || m.gano;
      partida.enviarPose([
        ms,
        m.x.round(),
        m.y.round(),
        (m.dir < 0 ? _izq : 0) | (m.suelo ? _suelo : 0) | (m.agachado ? _agachado : 0) | (oculto ? _oculto : 0) | (m.escudo ? _escudo : 0) | (m.burbuja > 0 ? _burbuja : 0) | (m.resucitando ? _renace : 0) | modoDe(m).index << 8,
        _listoYo ?? 0,
        mascotas.indexWhere((p) => p.id == m.mascota) + 1,
        (m.petAccion * 100).round(),
        m.superT > 0 ? superpoderes.indexWhere((s) => s.id == m.superpoder?.id) + 1 : 0,
        (m.bolsaEnMano?.forma ?? -1) + 1,
        m.basurero
            ? m.camion.x.round()
            : m.persecucion != null
            ? (m.persecucion!.yo.rumbo * 180 / pi).round()
            : 0,
      ]);
      if (anfitrion && !m.perdio && !m.cadaUno) {
        final f = _foto(m, ms);
        // Sin enemigos cerca no hay nada que contar: la foto vacía se manda una sola vez.
        if (f.length > 1 || !_fotoVacia) partida.enviarEnemigos(f);
        _fotoVacia = f.length == 1;
      }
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
        if (datos.length < 5) {
          _rivalNoEspera = true;
        } else if (datos[4] > 0) {
          _listoRival = datos[4];
        }
        _nuevaPose(datos);
        return; // No cambia el marcador.
      case TiroRival(:final datos):
        _programar(datos, (m, d, atraso) => m.tiroRival(d, atraso));
        return;
      case BalaRival(:final datos):
        if (!anfitrion) _programar(datos, (m, d, atraso) => m.balaRemota(d, atraso));
        return;
      case EnemigosRival(:final datos):
        if (!anfitrion) _nuevaFoto(datos);
        return;
      case GolpeEnemigo(:final uid, :final enemigo, :final fuerza):
        if (uid != yo.uid && anfitrion) _mundo?.golpeDelRival(enemigo, fuerza);
        return;
      case Tomado(:final clave, :final uid):
        if (uid == yo.uid) {
          mios.add(clave);
          // Un enemigo que el anfitrión le anotó a este jugador: aquí ya debería haber caído.
          if (clave[0] == 'e' || clave[0] == 'j') _mundo?.tomadoPorRival(clave);
        } else {
          suyos.add(clave);
          _mundo?.tomadoPorRival(clave);
        }
      case FinRival(:final gano):
        estadoRival = gano ? EstadoRival.gano : EstadoRival.perdio;
        // Si el anfitrión terminó fue porque cayó el jefe, que es el mismo de los dos. Este aviso
        // llega antes que el de quién lo venció: no hay que quedarse peleando solo mientras tanto.
        final m = _mundo;
        if (gano && !anfitrion && m != null && !m.cadaUno && !m.gano) m.tomadoPorRival('jefe');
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
