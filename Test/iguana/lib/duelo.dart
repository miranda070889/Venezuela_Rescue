/// La red de las peleas en línea: las salas donde se encuentran dos jugadores (o tres) y lo que se
/// mandan mientras pelean.
///
/// Realtime Database (en el proyecto tutoria-a7fe5; todo bajo venezuela_rescue/, el nombre con que
/// nació: si se cambia, quien no haya actualizado deja de encontrar rivales):
///   salas/m{mision}/{sala}   {estado: 'espera'|'lista', version, creada, ta, a: jugador, b: jugador}
///                            la de tres, con c (y tb): queda 'lista' al llegar el último
///
/// ta y tb: la última vez (ms del servidor) que quien espera en a o en b dijo que sigue ahí. Una sala
/// cuyo dueño calla más de [caducaSala] no sirve: nadie entra, y el primero que la ve la borra.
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
const opcionesDuelo = FirebaseOptions(apiKey: 'AIzaSyBDESYmEv55kJ8RPcz7Vl0maD1vo2vgM_Q', appId: '1:131479064527:android:e6ce45a27afe960230ccba', messagingSenderId: '131479064527', projectId: 'tutoria-a7fe5', databaseURL: 'https://tutoria-a7fe5-default-rtdb.firebaseio.com');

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
      puesto: [
        if (p is List)
          for (final id in p)
            if (id is String) id,
      ],
    );
  }
}

/// Lo que llega del rival durante la partida. [de]: el uid de quien lo manda (en la pelea de tres hay
/// dos rivales).
sealed class Evento {
  String de = '';
}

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

  /// La partida ya empezada: lo que llega del rival y lo que se le manda.
  Partida partida(String sala, String rival);

  /// Entra a una sala de [cupo] jugadores (2 o 3) que esté esperando, o abre una, y espera sin límite a que
  /// lleguen todos. Devuelve la sala, los jugadores en el orden de sus puestos y el puesto de este. null: se
  /// canceló con [cancelada]. [alContar]: cuántos hay en la sala donde espera, cada vez que cambia.
  ///
  /// Solo se juntan los que tienen la misma [version]. [alOtraVersion]: si hay alguien esperando con otra: -1,
  /// más vieja que esta; 1, más nueva; 0, ya no hay nadie así. [viejas]: las salas de versiones que no la decían.
  Future<Reunion?> buscar(int mision, Jugador yo, Future<void> cancelada, {int cupo = 2, int version = 0, List<int> viejas = const [], void Function(int enSala)? alContar, void Function(int cual)? alOtraVersion});

  /// La partida de tres: lo que llega de los dos rivales (cada evento dice de quién) y lo que se manda
  /// (una vez: lo leen los dos).
  Partida grupo(String sala, List<String> rivales);
}

/// Los que se juntaron para pelear.
typedef Reunion = ({String sala, List<Jugador> jugadores, int puesto});

/// Cada cuánto dice que sigue ahí quien espera en una sala, y cuánto silencio se le aguanta (ms).
const latidoSala = 6000, caducaSala = 25000;

bool _vencido(Object? t, int ahora) => t is! num || ahora - t > caducaSala;

/// La sala ya no sirve: está mal hecha, quien la abrió dejó de dar señales, o se llenó hace rato y
/// nadie la borró.
@visibleForTesting
bool salaVencida(Object? v, int ahora) {
  if (v is! Map) return true;
  if (v['estado'] == 'lista') return _vencido(v['llena'] ?? v['creada'], ahora);
  return v['estado'] != 'espera' || Jugador.deMapa(v['a']) == null || _vencido(v['ta'], ahora);
}

/// Un intento de entrar a una sala de [cupo] jugadores (la función de la transacción). [puesto]: el que se
/// toma (1 o 2; 0: no se pudo). Con [ahora] (la hora del servidor), no se entra a una sala cuyo dueño ya no da
/// señales, y en la de tres el segundo que calló pierde su puesto. Solo se entra a las de la misma [version].
///
/// Ojo: la primera vez Firebase llama con null porque todavía no tiene la sala en el teléfono.
/// Ahí no se puede abandonar: se devuelve null sin cambios, el servidor ve que no coincide y
/// vuelve a llamar con lo que de verdad hay.
@visibleForTesting
({Transaction cambio, int puesto}) unirse(Object? v, Jugador yo, {int cupo = 2, int version = 0, int? ahora}) {
  if (v == null) return (cambio: Transaction.success(null), puesto: 0);
  final no = (cambio: Transaction.abort(), puesto: 0);
  if (v is! Map || v['estado'] != 'espera' || (v['version'] ?? 0) != version) return no;
  final a = Jugador.deMapa(v['a']), b = Jugador.deMapa(v['b']);
  if (a == null || a.uid == yo.uid || b?.uid == yo.uid) return no;
  if (ahora != null && _vencido(v['ta'], ahora)) return no;
  if (b == null || (ahora != null && _vencido(v['tb'], ahora))) {
    return (cambio: Transaction.success({...v, 'b': yo.aMapa(), if (cupo == 2) ...{'estado': 'lista', 'llena': ?ahora} else 'tb': ?ahora}), puesto: 1);
  }
  if (cupo == 2) return no;
  return (cambio: Transaction.success({...v, 'estado': 'lista', 'c': yo.aMapa(), 'llena': ?ahora}), puesto: 2);
}

/// Quien espera en una sala (puesto 0 o 1) dice que sigue ahí. El que la abrió, de paso, saca al
/// segundo si dejó de dar señales.
@visibleForTesting
Transaction latirSala(Object? v, Jugador yo, int puesto, int ahora) {
  if (v == null) return Transaction.success(null);
  final k = puesto == 0 ? 'a' : 'b';
  if (v is! Map || v['estado'] != 'espera' || Jugador.deMapa(v[k])?.uid != yo.uid) return Transaction.abort();
  final n = {...v, 't$k': ahora};
  if (puesto == 0 && v['b'] != null && _vencido(v['tb'], ahora)) {
    n
      ..remove('b')
      ..remove('tb');
  }
  return Transaction.success(n);
}

/// Salirse de una sala que todavía espera: el que la abrió la borra; el segundo deja su puesto.
///
/// Igual que al entrar, la primera vez Firebase llama con null: abandonar ahí dejaba la sala para
/// siempre, con gente que ya no estaba.
@visibleForTesting
Transaction dejarSala(Object? v, Jugador yo, int puesto) {
  if (v == null) return Transaction.success(null);
  if (v is! Map || v['estado'] != 'espera') return Transaction.abort();
  if (puesto == 0) return Jugador.deMapa(v['a'])?.uid == yo.uid ? Transaction.success(null) : Transaction.abort();
  if (Jugador.deMapa(v['b'])?.uid != yo.uid) return Transaction.abort();
  return Transaction.success(
    {...v}
      ..remove('b')
      ..remove('tb'),
  );
}

const _letras = ['a', 'b', 'c'];

/// Los de una sala llena, en orden (null: todavía no está llena).
List<Jugador>? _completos(Object? v, int cupo) {
  if (v is! Map || v['estado'] != 'lista') return null;
  final l = [for (final k in _letras.take(cupo)) Jugador.deMapa(v[k])];
  return l.every((j) => j != null) ? l.cast<Jugador>() : null;
}

/// Dónde se guardan las salas: Firebase, o la memoria para las pruebas.
abstract class Salas {
  /// La hora del servidor (ms).
  int get ahora;
  String nueva(int mision);

  /// Todas las de una misión, por su clave.
  Future<Map<String, Object?>> leer(int mision);
  Future<Object?> una(int mision, String sala);
  Future<void> poner(int mision, String sala, Map<String, Object?> v);
  Future<void> borrar(int mision, String sala);

  /// Una transacción: si se hizo, y lo que quedó.
  Future<({bool hecho, Object? queda})> cambiar(int mision, String sala, Transaction Function(Object? v) f);

  /// Lo que hay en una sala, ahora y cada vez que cambia.
  Stream<Object?> ver(int mision, String sala);

  /// Que el servidor borre la sala (o el puesto [letra]) si este teléfono se cae, o que ya no.
  Future<void> alCaerse(int mision, String sala, [String? letra]);
  Future<void> yaNoAlCaerse(int mision, String sala, [String? letra]);

  /// Borra una sala ya llena cuando a todos les dio tiempo de leerla.
  void borrarLuego(int mision, String sala);
}

/// Una búsqueda de rivales, de principio a fin. Vuelve a empezar sola cada vez que su sala deja de servir (se
/// cayó la red un momento y el servidor la borró, se fue quien la abrió) o si hay otra mejor.
class Busqueda {
  Busqueda(this.salas, this.mision, this.yo, {this.cupo = 2, this.version = 0, this.viejas = const [], this.alContar, this.alOtraVersion, this.alCancelarLlena});
  final Salas salas;
  final int mision, cupo, version;
  final Jugador yo;
  final List<int> viejas;
  final void Function(int enSala)? alContar;
  final void Function(int cual)? alOtraVersion;

  /// Se canceló justo cuando se llenaba: hay que avisarles a los demás.
  final void Function(Reunion r)? alCancelarLlena;

  static const _tope = Duration(seconds: 15), _revisaCada = Duration(seconds: 4), _otraVez = Duration(seconds: 2);
  bool _cancelada = false;
  int _otra = 0;

  Future<Reunion?> buscar(Future<void> cancelada) async {
    unawaited(cancelada.then((_) => _cancelada = true));
    var entro = false;
    while (!_cancelada) {
      final (String, int) lugar;
      try {
        await _limpiar();
        if (_cancelada) return null;
        lugar = await _entrar().timeout(_tope);
      } catch (e) {
        // Al empezar, que se sepa que no hay red; si ya esperaba, se insiste hasta que vuelva.
        if (!entro) rethrow;
        debugPrint('Sala: $e');
        await _pausa(cancelada);
        continue;
      }
      entro = true;
      final (sala, puesto) = lugar;
      final l = await _esperar(sala, puesto, cancelada) ?? await _dejar(sala, puesto);
      if (l == null) continue;
      final r = (sala: sala, jugadores: l, puesto: puesto);
      // Ya están todos: la sala deja de existir (la partida sigue en partidas/).
      _cuidar(salas.yaNoAlCaerse(mision, sala, puesto == 0 ? null : _letras[puesto]));
      if (puesto == 0) salas.borrarLuego(mision, sala);
      if (!_cancelada) return r;
      alCancelarLlena?.call(r);
    }
    return null;
  }

  Future<void> _pausa(Future<void> cancelada) async {
    final listo = Completer<void>(), t = Timer(_otraVez, listo.complete);
    await Future.any([listo.future, cancelada]);
    t.cancel();
  }

  void _cuidar(Future<void> f) => unawaited(f.catchError((Object e) => debugPrint('Sala: $e')));

  /// Espera en su puesto a que se llene la sala. null: se canceló, o esa sala ya no sirve.
  Future<List<Jugador>?> _esperar(String sala, int puesto, Future<void> cancelada) async {
    final llena = Completer<List<Jugador>?>();
    void acaba(List<Jugador>? l) {
      if (!llena.isCompleted) llena.complete(l);
    }

    var solo = puesto == 0;

    // Lo que hay en la sala. Si parece que este jugador ya no está, se le pregunta otra vez al
    // servidor antes de creerlo: lo primero que llega puede ser de antes de entrar.
    Future<void> revisa(Object? v, {bool seguro = false}) async {
      if (llena.isCompleted) return;
      final l = _completos(v, cupo);
      if (l != null && l[puesto].uid == yo.uid) return acaba(l);
      if (l == null && v is Map && Jugador.deMapa(v[_letras[puesto]])?.uid == yo.uid) {
        final n = _letras.where((k) => v[k] != null).length;
        solo = n <= 1;
        return alContar?.call(n);
      }
      if (seguro) return acaba(null);
      try {
        await revisa(await salas.una(mision, sala).timeout(_tope), seguro: true);
      } catch (e) {
        debugPrint('Sala: $e');
        acaba(null);
      }
    }

    // Avisa que sigue ahí. Si al avisar resulta que la sala ya no existe, busca otra: el servidor la borra con
    // cualquier corte de la red, y el que esperaba se quedaba esperando en una sala que nadie podía ver.
    Future<void> late() async {
      try {
        final r = await salas.cambiar(mision, sala, (v) => latirSala(v, yo, puesto, salas.ahora));
        if (r.queda == null) acaba(null);
      } catch (e) {
        debugPrint('Sala: $e');
      }
    }

    // Solo en su sala mientras hay otra con gente: se pasa a esa. Dos que buscan a la vez abren cada uno la suya.
    Future<void> mira() async {
      try {
        final mejor = await _mirar(sala);
        if (mejor && solo) acaba(null);
      } catch (e) {
        debugPrint('Sala: $e');
      }
    }

    final sub = salas.ver(mision, sala).listen((v) => unawaited(revisa(v)), onError: (Object e) {
      debugPrint('Sala: $e');
      acaba(null);
    });
    final latido = puesto < cupo - 1 ? Timer.periodic(const Duration(milliseconds: latidoSala), (_) => unawaited(late())) : null;
    final muda = Timer.periodic(_revisaCada, (_) => unawaited(mira()));
    unawaited(mira());
    try {
      return await Future.any([llena.future, cancelada.then((_) => null)]);
    } finally {
      latido?.cancel();
      muda.cancel();
      unawaited(sub.cancel());
    }
  }

  /// Antes de buscar: borra las salas que nadie atiende y lo que este jugador dejó de otras veces. Sin
  /// esto, quien entraba después se encontraba con gente que ya se había ido.
  Future<void> _limpiar() async {
    try {
      for (final MapEntry(key: sala, value: v) in (await salas.leer(mision).timeout(_tope)).entries) {
        final espera = v is Map && v['estado'] == 'espera';
        if (salaVencida(v, salas.ahora) || (espera && Jugador.deMapa(v['a'])?.uid == yo.uid)) {
          await salas.borrar(mision, sala).timeout(_tope);
        } else if (espera && Jugador.deMapa(v['b'])?.uid == yo.uid) {
          await salas.cambiar(mision, sala, (x) => dejarSala(x, yo, 1)).timeout(_tope);
        }
      }
    } catch (e) {
      debugPrint('Sala: $e');
    }
  }

  /// Mira las demás salas: dice si hay una mejor que [sala], donde este jugador está solo (una con dos, o una
  /// más vieja: así solo se mueve uno), y avisa si hay alguien esperando con otra versión del juego.
  Future<bool> _mirar(String sala) async {
    final todas = await salas.leer(mision), ahora = salas.ahora;
    var mejor = false, otra = 0;
    bool viva(Object? v) => v is Map && v['estado'] == 'espera' && !salaVencida(v, ahora) && _letras.every((k) => Jugador.deMapa(v[k])?.uid != yo.uid);
    for (final MapEntry(:key, value: v) in todas.entries) {
      if (key == sala || !viva(v) || v is! Map) continue;
      final suya = v['version'] ?? 0;
      if (suya != version) {
        otra = suya is num && suya > version ? 1 : -1;
      } else {
        mejor = mejor || (v['b'] != null && !_vencido(v['tb'], ahora)) || key.compareTo(sala) < 0;
      }
    }
    for (final m in viejas) {
      if (otra == 0 && (await salas.leer(m)).values.any(viva)) otra = -1;
    }
    if (otra != _otra && !_cancelada) alOtraVersion?.call(_otra = otra);
    return mejor;
  }

  /// Entra a una sala que esté esperando, o abre una. Devuelve la sala y el puesto.
  Future<(String, int)> _entrar() async {
    final todas = await salas.leer(mision);
    for (final sala in todas.keys.toList()..sort()) {
      if (unirse(todas[sala], yo, cupo: cupo, version: version, ahora: salas.ahora).puesto == 0) continue;
      var puesto = 0;
      final r = await salas.cambiar(mision, sala, (v) {
        final paso = unirse(v, yo, cupo: cupo, version: version, ahora: salas.ahora);
        puesto = paso.puesto;
        return paso.cambio;
      });
      if (r.hecho && puesto > 0) {
        // Si se cae mientras espera, el puesto queda libre para otro.
        if (puesto < cupo - 1) await salas.alCaerse(mision, sala, _letras[puesto]);
        return (sala, puesto);
      }
    }
    final nueva = salas.nueva(mision);
    await salas.alCaerse(mision, nueva);
    await salas.poner(mision, nueva, {'estado': 'espera', 'version': version, 'creada': salas.ahora, 'ta': salas.ahora, 'a': yo.aMapa()});
    return (nueva, 0);
  }

  /// Se sale de una sala que todavía espera (ver [dejarSala]). Si justo se llenó, devuelve a los que están: ya
  /// cuentan con este jugador.
  Future<List<Jugador>?> _dejar(String sala, int puesto) async {
    try {
      final r = await salas.cambiar(mision, sala, (v) => dejarSala(v, yo, puesto)).timeout(_tope);
      if (!r.hecho) {
        final l = _completos(await salas.una(mision, sala).timeout(_tope), cupo);
        if (l != null && l[puesto].uid == yo.uid) return l;
      }
      _cuidar(salas.yaNoAlCaerse(mision, sala, puesto == 0 ? null : _letras[puesto]));
    } catch (e) {
      debugPrint('Sala: $e');
    }
    return null;
  }
}

abstract class Partida {
  Stream<Evento> get eventos;
  void enviarPose(List<int> datos);
  void enviarTiro(List<int> datos);
  void enviarBala(List<int> datos);

  /// De los demás solo hace falta saber por dónde van, más o menos una vez por segundo: menos trabajo para el teléfono.
  void despacio();
  Future<void> salir();
}

// ---------------------------------------------------------------------------------------------
// Firebase.

class RedFirebase extends Salas implements Red {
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
  DatabaseReference _lugar(int mision, String sala, String? letra) => _salas(mision).child(letra == null ? sala : '$sala/$letra');

  @override
  Future<Reunion?> buscar(int mision, Jugador yo, Future<void> cancelada, {int cupo = 2, int version = 0, List<int> viejas = const [], void Function(int enSala)? alContar, void Function(int cual)? alOtraVersion}) =>
      Busqueda(this, mision, yo, cupo: cupo, version: version, viejas: viejas, alContar: alContar, alOtraVersion: alOtraVersion, alCancelarLlena: (r) => _despedir(this, r, yo)).buscar(cancelada);

  @override
  int get ahora => hora ?? DateTime.now().millisecondsSinceEpoch;

  @override
  String nueva(int mision) => _salas(mision).push().key!;

  @override
  Future<Map<String, Object?>> leer(int mision) async => {for (final s in (await _salas(mision).get()).children) s.key!: s.value};

  @override
  Future<Object?> una(int mision, String sala) async => (await _salas(mision).child(sala).get()).value;

  /// La hora la pone el servidor: la de este teléfono todavía puede no estar ajustada.
  @override
  Future<void> poner(int mision, String sala, Map<String, Object?> v) => _salas(mision).child(sala).set({...v, 'creada': ServerValue.timestamp, 'ta': ServerValue.timestamp});

  @override
  Future<void> borrar(int mision, String sala) => _salas(mision).child(sala).remove();

  @override
  Future<({bool hecho, Object? queda})> cambiar(int mision, String sala, Transaction Function(Object? v) f) async {
    final r = await _salas(mision).child(sala).runTransaction(f, applyLocally: false);
    return (hecho: r.committed, queda: r.snapshot.value);
  }

  @override
  Stream<Object?> ver(int mision, String sala) => _salas(mision).child(sala).onValue.map((e) => e.snapshot.value);

  @override
  Future<void> alCaerse(int mision, String sala, [String? letra]) => _lugar(mision, sala, letra).onDisconnect().remove();

  @override
  Future<void> yaNoAlCaerse(int mision, String sala, [String? letra]) => _lugar(mision, sala, letra).onDisconnect().cancel();

  /// Un rato después: si se borra enseguida, a uno con la red lenta le puede llegar ya borrada.
  @override
  void borrarLuego(int mision, String sala) => unawaited(Future<void>.delayed(const Duration(seconds: 15), () => borrar(mision, sala)).catchError((Object e) => debugPrint('Sala: $e')));

  @override
  Partida partida(String sala, String rival) => _PartidaFirebase(_db.ref('$raizDuelo/partidas/$sala'), _uid!, [rival], _db.ref('.info/connected'));

  @override
  Partida grupo(String sala, List<String> rivales) => _PartidaFirebase(_db.ref('$raizDuelo/partidas/$sala'), _uid!, rivales, _db.ref('.info/connected'));
}

/// Se canceló justo cuando se llenaba la sala: que los demás no se queden esperando a este jugador.
void _despedir(Red red, Reunion r, Jugador yo) => unawaited(red.grupo(r.sala, [for (final j in r.jugadores) if (j.uid != yo.uid) j.uid]).salir().catchError((Object e) => debugPrint('Duelo: $e')));

class _PartidaFirebase implements Partida {
  _PartidaFirebase(this._ref, this._yo, this._rivales, DatabaseReference conectado) {
    // Cada vez que vuelve la conexión: con un corte de un segundo el servidor ya borró que está vivo.
    final vivo = _ref.child('vivo/$_yo');
    _subs.add(
      conectado.onValue.listen((e) {
        if (e.snapshot.value != true || _cerrada) return;
        unawaited(
          vivo.onDisconnect().remove().then((_) async {
            if (!_cerrada) await vivo.set(true);
          }).catchError((Object e) => debugPrint('Duelo: $e')),
        );
      }, onError: (Object e) => debugPrint('Duelo: $e')),
    );
    for (final rival in _rivales) {
      void sale(Evento e) => _salida.add(e..de = rival);
      var visto = false;
      Timer? corte;
      void sigue() {
        _cortes.remove(corte);
        corte?.cancel();
        corte = null;
      }

      _sigue[rival] = sigue;
      _poses.add(
        _ref.child('pos/$rival').onValue.listen((e) {
          final d = _enteros(e.snapshot.value, 4);
          if (d == null) return;
          sigue();
          sale(PoseRival(d));
        }),
      );
      _subs.addAll([
        // Solo los últimos: en una pelea larga son muchos, y el teléfono los guardaba todos. Pero no
        // tan pocos: si la conexión se traba unos segundos, al volver solo llegan los de la ventana, y
        // con 30 se perdían avisos (de cajas y armas sobre todo).
        _ref.child('tiros/$rival').limitToLast(200).onChildAdded.listen((e) {
          final d = _enteros(e.snapshot.value, 6);
          if (d != null) sale(TiroRival(d));
        }),
        _ref.child('balas/$rival').limitToLast(200).onChildAdded.listen((e) {
          final d = _enteros(e.snapshot.value, 7);
          if (d != null) sale(BalaRival(d));
        }),
        _ref.child('vivo/$rival').onValue.listen((e) {
          // Se fue solo si alguna vez estuvo: al principio puede no haber llegado todavía.
          // Al irse de verdad deja un false. Si solo se borró, se le cayó la red: se le espera un poco, que
          // casi siempre vuelve (antes quedaba fuera en este teléfono, y en el suyo seguía peleando).
          final v = e.snapshot.value;
          if (v == true) {
            visto = true;
            sigue();
          } else if (visto && v == false) {
            sigue();
            sale(RivalSeFue());
          } else if (visto && corte == null) {
            _cortes.add(corte = Timer(_esperaCorte, () => sale(RivalSeFue())));
          }
        }),
      ]);
    }
  }

  final DatabaseReference _ref;
  final String _yo;
  final List<String> _rivales;
  final _salida = StreamController<Evento>.broadcast();
  final _subs = <StreamSubscription<Object?>>[];

  /// Las poses de los demás; con [despacio] se cortan y se preguntan cada segundo.
  final _poses = <StreamSubscription<Object?>>[], _sigue = <String, void Function()>{};
  Timer? _pregunta;

  @override
  void despacio() {
    if (_pregunta != null || _cerrada) return;
    for (final s in _poses) {
      unawaited(s.cancel());
    }
    _poses.clear();
    final esperando = <String>{}, antes = <String, String>{};
    _pregunta = Timer.periodic(const Duration(seconds: 1), (_) {
      for (final rival in _rivales) {
        // Con la red lenta no se amontonan preguntas.
        if (!esperando.add(rival)) continue;
        unawaited(() async {
          try {
            final v = (await _ref.child('pos/$rival').get()).value, d = _enteros(v, 4);
            // La misma de antes no dice que siga ahí: es la última que dejó.
            if (d == null || _cerrada || antes[rival] == '$d') return;
            antes[rival] = '$d';
            _sigue[rival]?.call();
            _salida.add(PoseRival(d)..de = rival);
          } catch (e) {
            debugPrint('Duelo: $e');
          } finally {
            esperando.remove(rival);
          }
        }());
      }
    });
  }

  /// Los rivales a los que se les cayó la red, mientras se les espera.
  final _cortes = <Timer?>{};
  static const _esperaCorte = Duration(seconds: 7);

  /// Una lista de al menos [n] enteros, o null si llegó otra cosa.
  static List<int>? _enteros(Object? v, int n) => v is List && v.length >= n && v.every((k) => k is int) ? [for (final k in v) k as int] : null;

  void _cuidar(Future<Object?> f) => unawaited(
    f.catchError((Object e) {
      debugPrint('Duelo: $e');
      return null;
    }),
  );

  @override
  Stream<Evento> get eventos => _salida.stream;

  // Cómo se manda, para que nada espere de más:
  //
  // - Todo lo que sale en el mismo instante (la pose, un golpe, la respuesta a otro) va en un solo
  //   envío. La conexión de Firebase no manda un paquete pequeño mientras el anterior no se haya
  //   confirmado: mandados uno por uno, el golpe se quedaba esperando detrás de su propia pose.
  // - La pose sola (va 12 veces por segundo) no sale si ya hay [_maxEnViaje] sin confirmar: se guarda
  //   la última y sale al confirmarse una, o junto con el próximo golpe. Con la red lenta se
  //   amontonaban poses viejas, y los golpes hacían fila detrás de ellas.

  /// La última pose sin mandar, y los golpes y respuestas de este instante (por su ruta).
  List<int>? _pose;
  final _juntos = <String, Object?>{};
  bool _citado = false, _cerrada = false;

  /// Poses solas que el servidor todavía no confirma, y cuándo salió la última (ms).
  int _enViaje = 0, _ultimaPose = 0;
  final _reloj = Stopwatch()..start();
  static const _maxEnViaje = 2, _esperaPose = 1000;

  void _cita() {
    if (_citado || _cerrada) return;
    _citado = true;
    scheduleMicrotask(_despacha);
  }

  void _despacha() {
    _citado = false;
    if (_cerrada) return;
    final pose = _pose;
    if (_juntos.isNotEmpty) {
      // Las claves de los golpes salen en orden: llegan en el orden en que se dieron.
      final todo = {..._juntos, 'pos/$_yo': ?pose};
      _juntos.clear();
      _pose = null;
      return _cuidar(_ref.update(todo));
    }
    if (pose == null) return;
    final ahora = _reloj.elapsedMilliseconds;
    // Si una nunca se confirma, tampoco se queda callado para siempre.
    if (_enViaje >= _maxEnViaje && ahora - _ultimaPose < _esperaPose) return;
    _pose = null;
    _enViaje++;
    _ultimaPose = ahora;
    _cuidar(
      _ref.child('pos/$_yo').set(pose).whenComplete(() {
        _enViaje--;
        if (_pose != null) _cita();
      }),
    );
  }

  @override
  void enviarPose(List<int> datos) {
    _pose = datos;
    _cita();
  }

  @override
  void enviarTiro(List<int> datos) {
    _juntos['tiros/$_yo/${_ref.child('tiros/$_yo').push().key}'] = datos;
    _cita();
  }

  @override
  void enviarBala(List<int> datos) {
    _juntos['balas/$_yo/${_ref.child('balas/$_yo').push().key}'] = datos;
    _cita();
  }

  @override
  Future<void> salir() async {
    _cerrada = true;
    for (final t in _cortes) {
      t?.cancel();
    }
    _pregunta?.cancel();
    for (final s in [..._poses, ..._subs]) {
      await s.cancel();
    }
    await _salida.close();
    try {
      // Primero false, que es irse a propósito: los demás no lo esperan.
      await _ref.child('vivo/$_yo').set(false).catchError((Object e) => debugPrint('Duelo: $e'));
      await _ref.child('vivo/$_yo').remove();
      await _ref.child('vivo/$_yo').onDisconnect().cancel();
      // Lo que mandó este jugador ya no le sirve a nadie: no se deja guardado.
      for (final que in const ['pos', 'tiros', 'balas']) {
        await _ref.child('$que/$_yo').remove();
      }
    } catch (e) {
      debugPrint('Duelo: $e');
    }
  }
}

// ---------------------------------------------------------------------------------------------
// En memoria: dos jugadores del mismo proceso (pruebas).

class ServidorLocal {
  /// [retardo]: cuánto tarda cada viaje al servidor o de vuelta.
  ServidorLocal({this.retardo = Duration.zero});
  final Duration retardo;

  /// Cada sala lleva aparte su 'mision'.
  final salas = <String, Map<String, Object?>>{};
  final _cambios = StreamController<void>.broadcast(sync: true);
  final partidas = <String, StreamController<(String, Evento)>>{};
  int _n = 0;
  int Function() hora = () => DateTime.now().millisecondsSinceEpoch;

  StreamController<(String, Evento)> _partida(String sala) => partidas[sala] ??= StreamController.broadcast(sync: true);
  void _avisa() => scheduleMicrotask(() => _cambios.add(null));
}

class RedLocal extends Salas implements Red {
  RedLocal(this.servidor, this.uid);
  final ServidorLocal servidor;
  final String uid;

  @override
  bool get disponible => true;

  @override
  Future<String> conectar() async => uid;

  @override
  int? get hora => servidor.hora();

  @override
  int get ahora => servidor.hora();

  /// Lo que el servidor borra si este teléfono se cae.
  final _alCaer = <(String, String?)>{};
  bool _sinRed = false;

  /// Se cae la red: el servidor borra lo que tenía que borrar, y no llega ni sale nada hasta [volver].
  void cortar() {
    _sinRed = true;
    for (final (sala, letra) in _alCaer) {
      letra == null ? servidor.salas.remove(sala) : servidor.salas[sala]?.remove(letra);
    }
    _alCaer.clear();
    servidor._avisa();
  }

  void volver() {
    _sinRed = false;
    servidor._avisa();
  }

  Future<T> _viaje<T>(T Function() f) async {
    if (servidor.retardo > Duration.zero) await Future<void>.delayed(servidor.retardo);
    if (_sinRed) throw StateError('sin red');
    final r = f();
    if (servidor.retardo > Duration.zero) await Future<void>.delayed(servidor.retardo);
    return r;
  }

  Object? _copia(String sala, [int? mision]) {
    final s = servidor.salas[sala];
    return s == null || (mision != null && s['mision'] != mision) ? null : ({...s}..remove('mision'));
  }

  @override
  Future<Reunion?> buscar(int mision, Jugador yo, Future<void> cancelada, {int cupo = 2, int version = 0, List<int> viejas = const [], void Function(int enSala)? alContar, void Function(int cual)? alOtraVersion}) =>
      Busqueda(this, mision, yo, cupo: cupo, version: version, viejas: viejas, alContar: alContar, alOtraVersion: alOtraVersion, alCancelarLlena: (r) => _despedir(this, r, yo)).buscar(cancelada);

  @override
  String nueva(int mision) => 's${'${servidor._n++}'.padLeft(4, '0')}';

  @override
  Future<Map<String, Object?>> leer(int mision) => _viaje(() => {
    for (final k in servidor.salas.keys)
      if (_copia(k, mision) case final v?) k: v,
  });

  @override
  Future<Object?> una(int mision, String sala) => _viaje(() => _copia(sala, mision));

  @override
  Future<void> poner(int mision, String sala, Map<String, Object?> v) => _viaje(() {
    servidor.salas[sala] = {...v, 'mision': mision};
    servidor._avisa();
  });

  @override
  Future<void> borrar(int mision, String sala) => _viaje(() {
    servidor.salas.remove(sala);
    servidor._avisa();
  });

  @override
  Future<({bool hecho, Object? queda})> cambiar(int mision, String sala, Transaction Function(Object? v) f) => _viaje(() {
    // Como Firebase: la primera vez, con null.
    final antes = _copia(sala, mision);
    var t = f(null);
    if (!t.aborted && antes != null) t = f(antes);
    if (t.aborted) return (hecho: false, queda: antes);
    final v = t.value;
    v is Map ? servidor.salas[sala] = {...v.cast<String, Object?>(), 'mision': mision} : servidor.salas.remove(sala);
    servidor._avisa();
    return (hecho: true, queda: v);
  });

  @override
  Stream<Object?> ver(int mision, String sala) {
    late final StreamController<Object?> c;
    StreamSubscription<void>? sub;
    void manda() {
      if (!_sinRed && !c.isClosed) c.add(_copia(sala, mision));
    }

    c = StreamController(
      onListen: () {
        sub = servidor._cambios.stream.listen((_) => manda());
        manda();
      },
      onCancel: () => sub?.cancel(),
    );
    return c.stream;
  }

  @override
  Future<void> alCaerse(int mision, String sala, [String? letra]) => _viaje(() => _alCaer.add((sala, letra)));

  @override
  Future<void> yaNoAlCaerse(int mision, String sala, [String? letra]) => _viaje(() => _alCaer.remove((sala, letra)));

  /// Se queda: los demás todavía tienen que leerla (ya no la encuentra nadie que busque).
  @override
  void borrarLuego(int mision, String sala) {}

  @override
  Partida partida(String sala, String rival) => _PartidaLocal(servidor._partida(sala), uid, [rival]);

  @override
  Partida grupo(String sala, List<String> rivales) => _PartidaLocal(servidor._partida(sala), uid, rivales);
}

class _PartidaLocal implements Partida {
  _PartidaLocal(this._canal, this._yo, this._rivales);
  final StreamController<(String, Evento)> _canal;
  final String _yo;
  final List<String> _rivales;

  @override
  Stream<Evento> get eventos => _canal.stream.where((e) => _rivales.contains(e.$1)).map((e) => e.$2..de = e.$1);

  void _mandar(Evento e) {
    // Cada quien lee el suyo: el mismo aviso le llega a los dos rivales.
    if (!_canal.isClosed) _canal.add((_yo, e));
  }

  @override
  void enviarPose(List<int> datos) => _mandar(PoseRival(datos));

  @override
  void enviarTiro(List<int> datos) => _mandar(TiroRival(datos));

  @override
  void enviarBala(List<int> datos) => _mandar(BalaRival(datos));

  @override
  void despacio() {}

  @override
  Future<void> salir() async => _mandar(RivalSeFue());
}
