/// La red de las peleas en línea: las salas donde se encuentran dos jugadores (o tres) y lo que se
/// mandan mientras pelean.
///
/// Realtime Database (en el proyecto tutoria-a7fe5; todo bajo venezuela_rescue/, el nombre con que
/// nació: si se cambia, quien no haya actualizado deja de encontrar rivales):
///   salas/m{1019|1021}/{sala}         {estado: 'espera'|'lista', creada, ta, a: jugador, b: jugador}
///   salas/m1020/{sala}                la de tres: igual, con c (y tb); queda 'lista' al llegar el tercero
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

  /// Se une a una sala que esté esperando (devuelve el rival) o crea una nueva (rival null).
  Future<({String sala, Jugador? rival})> buscarSala(int mision, Jugador yo);

  /// Avisa cuando alguien se une a la sala que creó este jugador.
  Stream<Jugador> esperarRival(int mision, String sala);

  Future<void> cancelarSala(int mision, String sala);

  /// La partida ya empezada: lo que llega del rival y lo que se le manda.
  Partida partida(String sala, String rival);

  /// La pelea de tres: entra a una sala de tres que esté esperando (o abre una) y espera a que lleguen
  /// todos. Devuelve la sala, los tres en el orden de sus puestos y el puesto de este jugador. Si la sala
  /// desaparece mientras espera (el que la abrió se fue), busca otra. null: se canceló con [cancelada].
  /// [alContar]: cada vez que cambia cuántos hay en la sala donde espera (1 a 3).
  Future<({String sala, List<Jugador> jugadores, int puesto})?> buscarTrio(int mision, Jugador yo, Future<void> cancelada, {void Function(int enSala)? alContar});

  /// La partida de tres: lo que llega de los dos rivales (cada evento dice de quién) y lo que se manda
  /// (una vez: lo leen los dos).
  Partida grupo(String sala, List<String> rivales);
}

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

/// Un intento de entrar a una sala de tres (ver [unirseASala]). [puesto]: el que se toma (1 o 2). Con
/// [ahora] (la hora del servidor), no se entra a una sala cuyo dueño ya no da señales, y el segundo
/// que calló pierde su puesto.
@visibleForTesting
({Transaction cambio, int puesto}) unirseATrio(Object? v, Jugador yo, {int? ahora}) {
  if (v == null) return (cambio: Transaction.success(null), puesto: 0);
  if (v is! Map || v['estado'] != 'espera' || v['c'] != null) return (cambio: Transaction.abort(), puesto: 0);
  final a = Jugador.deMapa(v['a']), b = Jugador.deMapa(v['b']);
  if (a == null || a.uid == yo.uid || b?.uid == yo.uid) return (cambio: Transaction.abort(), puesto: 0);
  if (ahora != null && _vencido(v['ta'], ahora)) return (cambio: Transaction.abort(), puesto: 0);
  if (b == null || (ahora != null && _vencido(v['tb'], ahora))) {
    return (cambio: Transaction.success({...v, 'b': yo.aMapa(), 'tb': ?ahora}), puesto: 1);
  }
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

/// Los tres de una sala llena, en orden (null: todavía no está llena).
List<Jugador>? _losTres(Object? v) {
  if (v is! Map || v['estado'] != 'lista') return null;
  final l = [
    for (final k in const ['a', 'b', 'c']) Jugador.deMapa(v[k]),
  ];
  return l.every((j) => j != null) ? l.cast<Jugador>() : null;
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
({Transaction cambio, Jugador? rival}) unirseASala(Object? v, Jugador yo, {int? ahora}) {
  if (v == null) return (cambio: Transaction.success(null), rival: null);
  if (v is! Map || v['estado'] != 'espera' || v['b'] != null) return (cambio: Transaction.abort(), rival: null);
  final rival = Jugador.deMapa(v['a']);
  if (rival == null || rival.uid == yo.uid) return (cambio: Transaction.abort(), rival: null);
  // Quien la abrió ya no da señales: ahí no hay nadie.
  if (ahora != null && _vencido(v['ta'], ahora)) return (cambio: Transaction.abort(), rival: null);
  return (cambio: Transaction.success({...v, 'estado': 'lista', 'b': yo.aMapa(), 'llena': ?ahora}), rival: rival);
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

  int get _ahora => hora ?? DateTime.now().millisecondsSinceEpoch;

  /// Las salas donde este teléfono espera: cada una con su reloj, que avisa que sigue ahí.
  final _latidos = <String, Timer>{};

  void _latir(int mision, String sala, Jugador yo, int puesto) {
    _callar(sala);
    _latidos[sala] = Timer.periodic(const Duration(milliseconds: latidoSala), (_) {
      unawaited(_salas(mision).child(sala).runTransaction((v) => latirSala(v, yo, puesto, _ahora), applyLocally: false).then<void>((_) {}).catchError((Object e) => debugPrint('Sala: $e')));
    });
  }

  void _callar(String sala) => _latidos.remove(sala)?.cancel();

  /// Antes de buscar: borra las salas que nadie atiende y lo que este jugador dejó de otras veces. Sin
  /// esto, quien entraba después se encontraba con gente que ya se había ido.
  Future<void> _limpiar(int mision, Jugador yo) async {
    try {
      final todas = await _salas(mision).get();
      final ahora = _ahora;
      for (final s in todas.children) {
        final v = s.value, espera = v is Map && v['estado'] == 'espera';
        if (salaVencida(v, ahora) || (espera && Jugador.deMapa(v['a'])?.uid == yo.uid)) {
          await s.ref.remove();
        } else if (espera && Jugador.deMapa(v['b'])?.uid == yo.uid) {
          await s.ref.runTransaction((x) => dejarSala(x, yo, 1), applyLocally: false);
        }
      }
    } catch (e) {
      debugPrint('Sala: $e');
    }
  }

  @override
  Future<({String sala, Jugador? rival})> buscarSala(int mision, Jugador yo) async {
    await _limpiar(mision, yo);
    final libre = await _unirse(mision, yo);
    if (libre != null) return libre;
    final nueva = _salas(mision).push();
    await nueva.onDisconnect().remove();
    await nueva.set({'estado': 'espera', 'creada': ServerValue.timestamp, 'ta': ServerValue.timestamp, 'a': yo.aMapa()});
    // Los dos buscaron casi a la vez y cada uno abrió su sala: el de la sala más nueva se pasa
    // a la más vieja (solo uno se mueve, así no se cruzan).
    final otra = await _unirse(mision, yo, antesDe: nueva.key);
    if (otra != null) {
      await cancelarSala(mision, nueva.key!);
      return otra;
    }
    _latir(mision, nueva.key!, yo, 0);
    return (sala: nueva.key!, rival: null);
  }

  /// Entra a una sala que esté esperando; con [antesDe], solo a las creadas antes que esa.
  Future<({String sala, Jugador rival})?> _unirse(int mision, Jugador yo, {String? antesDe}) async {
    final esperando = await _salas(mision).orderByChild('estado').equalTo('espera').limitToFirst(6).get();
    for (final s in esperando.children) {
      if (antesDe != null && s.key!.compareTo(antesDe) >= 0) continue;
      Jugador? rival;
      final r = await s.ref.runTransaction((v) {
        final paso = unirseASala(v, yo, ahora: _ahora);
        rival = paso.rival;
        return paso.cambio;
      }, applyLocally: false);
      if (r.committed && rival != null) return (sala: s.key!, rival: rival!);
    }
    return null;
  }

  @override
  Stream<Jugador> esperarRival(int mision, String sala) => _salas(mision).child('$sala/b').onValue.map((e) => Jugador.deMapa(e.snapshot.value)).where((j) => j != null).cast<Jugador>().take(1).map((j) {
    // Ya están los dos: la sala deja de existir (la partida sigue en partidas/).
    _callar(sala);
    final ref = _salas(mision).child(sala);
    unawaited(ref.onDisconnect().cancel().then((_) => ref.remove()).catchError((Object e) => debugPrint('Sala: $e')));
    return j;
  });

  @override
  Future<void> cancelarSala(int mision, String sala) async {
    _callar(sala);
    final ref = _salas(mision).child(sala);
    await ref.remove();
    await ref.onDisconnect().cancel();
  }

  @override
  Partida partida(String sala, String rival) => _PartidaFirebase(_db.ref('$raizDuelo/partidas/$sala'), _uid!, [rival], _db.ref('.info/connected'));

  @override
  Partida grupo(String sala, List<String> rivales) => _PartidaFirebase(_db.ref('$raizDuelo/partidas/$sala'), _uid!, rivales, _db.ref('.info/connected'));

  @override
  Future<({String sala, List<Jugador> jugadores, int puesto})?> buscarTrio(int mision, Jugador yo, Future<void> cancelada, {void Function(int enSala)? alContar}) async {
    var cancelado = false;
    unawaited(cancelada.then((_) => cancelado = true));
    await _limpiar(mision, yo);
    while (!cancelado) {
      final (sala, puesto) = await _entrarTrio(mision, yo);
      final ref = _salas(mision).child(sala), mia = puesto == 0 ? ref : ref.child(puesto == 1 ? 'b' : 'c');
      final letra = const ['a', 'b', 'c'][puesto];
      final llena = Completer<List<Jugador>?>();
      var solo = puesto == 0;

      // Lo que hay en la sala. Si parece que este jugador ya no está, se le pregunta otra vez al
      // servidor antes de creerlo: lo primero que llega puede ser de antes de entrar.
      Future<void> revisa(Object? v, {bool seguro = false}) async {
        if (llena.isCompleted) return;
        final l = _losTres(v);
        if (l != null && l[puesto].uid == yo.uid) return llena.complete(l);
        if (l == null && v is Map && Jugador.deMapa(v[letra])?.uid == yo.uid) {
          final n = const ['a', 'b', 'c'].where((k) => v[k] != null).length;
          solo = n <= 1;
          alContar?.call(n);
          return;
        }
        if (!seguro) {
          try {
            return await revisa((await ref.get()).value, seguro: true);
          } catch (e) {
            debugPrint('Sala: $e');
          }
        }
        // La sala ya no está, o ya no está este jugador en ella.
        if (!llena.isCompleted) llena.complete(null);
      }

      final sub = ref.onValue.listen(
        (e) => unawaited(revisa(e.snapshot.value)),
        onError: (Object e) {
          if (!llena.isCompleted) llena.completeError(e);
        },
      );
      if (puesto < 2) _latir(mision, sala, yo, puesto);
      // Solo en su sala mientras hay otra con gente esperando: se pasa a esa, para no quedarse cada uno
      // en la suya.
      final muda = puesto != 0
          ? null
          : Timer.periodic(const Duration(seconds: 5), (_) async {
              if (solo && !llena.isCompleted && await _hayOtra(mision, sala, yo) && solo && !llena.isCompleted) llena.complete(null);
            });
      List<Jugador>? l;
      try {
        l = await Future.any([llena.future, cancelada.then((_) => null)]);
      } finally {
        muda?.cancel();
        _callar(sala);
        await sub.cancel();
      }
      if (l != null) {
        // Ya están los tres: la sala deja de existir (la partida sigue en partidas/).
        await mia.onDisconnect().cancel();
        // Un rato después: si se borra enseguida, a uno con la red lenta le puede llegar ya borrada.
        if (puesto == 0) unawaited(Future<void>.delayed(const Duration(seconds: 15), ref.remove).catchError((Object e) => debugPrint('Sala: $e')));
        return (sala: sala, jugadores: l, puesto: puesto);
      }
      await _dejarTrio(mision, sala, puesto, yo);
    }
    return null;
  }

  /// Hay otra sala de tres esperando, mejor que la de este jugador (que está solo en la suya): una con
  /// dos, o una más vieja.
  Future<bool> _hayOtra(int mision, String sala, Jugador yo) async {
    try {
      final esperando = await _salas(mision).orderByChild('estado').equalTo('espera').limitToFirst(6).get();
      final ahora = _ahora;
      return esperando.children.any((s) {
        final v = s.value;
        if (s.key == sala || v is! Map || salaVencida(v, ahora) || v['c'] != null) return false;
        if ([v['a'], v['b']].any((j) => Jugador.deMapa(j)?.uid == yo.uid)) return false;
        return (v['b'] != null && !_vencido(v['tb'], ahora)) || s.key!.compareTo(sala) < 0;
      });
    } catch (e) {
      debugPrint('Sala: $e');
      return false;
    }
  }

  /// Entra a una sala de tres que esté esperando, o abre una. Devuelve la sala y el puesto.
  Future<(String, int)> _entrarTrio(int mision, Jugador yo, {String? antesDe}) async {
    final esperando = await _salas(mision).orderByChild('estado').equalTo('espera').limitToFirst(6).get();
    for (final s in esperando.children) {
      if (antesDe != null && s.key!.compareTo(antesDe) >= 0) continue;
      var puesto = 0;
      final r = await s.ref.runTransaction((v) {
        final paso = unirseATrio(v, yo, ahora: _ahora);
        puesto = paso.puesto;
        return paso.cambio;
      }, applyLocally: false);
      if (r.committed && puesto > 0) {
        // Si se cae mientras espera, el puesto queda libre para otro.
        if (puesto == 1) await s.ref.child('b').onDisconnect().remove();
        return (s.key!, puesto);
      }
    }
    if (antesDe != null) return ('', 0);
    final nueva = _salas(mision).push();
    await nueva.onDisconnect().remove();
    await nueva.set({'estado': 'espera', 'creada': ServerValue.timestamp, 'ta': ServerValue.timestamp, 'a': yo.aMapa()});
    // Si otro abrió una casi a la vez, el de la sala más nueva se pasa a la más vieja.
    final otra = await _entrarTrio(mision, yo, antesDe: nueva.key);
    if (otra.$2 > 0) {
      await cancelarSala(mision, nueva.key!);
      return otra;
    }
    return (nueva.key!, 0);
  }

  /// Se sale de una sala de tres que todavía espera (ver [dejarSala]).
  Future<void> _dejarTrio(int mision, String sala, int puesto, Jugador yo) async {
    if (puesto > 1) return;
    final ref = _salas(mision).child(sala);
    try {
      await ref.runTransaction((v) => dejarSala(v, yo, puesto), applyLocally: false);
      await (puesto == 0 ? ref : ref.child('b')).onDisconnect().cancel();
    } catch (e) {
      debugPrint('Sala: $e');
    }
  }
}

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

      _subs.addAll([
        _ref.child('pos/$rival').onValue.listen((e) {
          final d = _enteros(e.snapshot.value, 4);
          if (d == null) return;
          sigue();
          sale(PoseRival(d));
        }),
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
    for (final s in _subs) {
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
  Partida partida(String sala, String rival) => _PartidaLocal(servidor._partida(sala), uid, [rival]);

  @override
  Partida grupo(String sala, List<String> rivales) => _PartidaLocal(servidor._partida(sala), uid, rivales);

  @override
  Future<({String sala, List<Jugador> jugadores, int puesto})?> buscarTrio(int mision, Jugador yo, Future<void> cancelada, {void Function(int enSala)? alContar}) async {
    var cancelado = false;
    // Fuera del aviso que se está dando: el controlador no deja avisar dos veces a la vez.
    void avisa() => scheduleMicrotask(() => servidor._cambios.add(null));
    unawaited(
      cancelada.then((_) {
        cancelado = true;
        avisa();
      }),
    );
    String? sala;
    var puesto = 0;
    for (final e in servidor.salas.entries) {
      final s = e.value;
      if (s['mision'] != mision || s['estado'] != 'espera' || s['c'] != null || [s['a'], s['b']].any((j) => j is Jugador && j.uid == uid)) continue;
      sala = e.key;
      puesto = s['b'] == null ? 1 : 2;
      s[puesto == 1 ? 'b' : 'c'] = yo;
      if (puesto == 2) s['estado'] = 'lista';
      avisa();
      break;
    }
    if (sala == null) {
      sala = 's${servidor._n++}';
      servidor.salas[sala] = {'mision': mision, 'estado': 'espera', 'a': yo};
    }
    while (true) {
      final s = servidor.salas[sala];
      if (s != null && s['estado'] == 'lista') {
        // Se queda: los otros dos todavía tienen que leerla (ya no la encuentra nadie que busque).
        final l = [
          for (final k in const ['a', 'b', 'c']) s[k]! as Jugador,
        ];
        return (sala: sala, jugadores: l, puesto: puesto);
      }
      if (cancelado) {
        if (puesto == 0) servidor.salas.remove(sala);
        if (puesto == 1) s?.remove('b');
        avisa();
        return null;
      }
      if (s != null) alContar?.call(const ['a', 'b', 'c'].where((k) => s[k] != null).length);
      await servidor._cambios.stream.first;
    }
  }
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
  Future<void> salir() async => _mandar(RivalSeFue());
}
