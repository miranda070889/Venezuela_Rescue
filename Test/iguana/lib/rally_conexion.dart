/// Las salas del Rally, sobre la misma red de las peleas (duelo.dart):
///   salas/m1060/{código}  {estado: 'espera'|'va', version, abierta, creada, cupo, etapas, pista (si es una sola y se escogió),
///                          botones (true: todos giran con los botones), a..d: jugador (con su color y lo que ha corrido),
///                          ta..td: su última señal, van: los que corren, en orden, orden: las pistas que tocan, partida: su clave, llena: cuándo empezó}
library;

import 'dart:async';
import 'dart:math';

import 'package:firebase_database/firebase_database.dart' show Transaction;
import 'package:flutter/foundation.dart';

import 'duelo.dart';
import 'rally/bolsa.dart';
import 'rally/carrera.dart';
import 'rally/conexion_rally.dart';
import 'rally/pista.dart' show etapas;
import 'rally/records.dart';
import 'rally/reglas.dart';

const salaRally = 1060;

/// Los récords: salas/m1061/{pista}, uno por pista (ver Fantasma.aMapa). Quien ponga un tiempo mejor reemplaza el que había.
const salaRecords = 1061;
const _puestos = ['a', 'b', 'c', 'd'];

/// Sin letras que se confundan al dictarlas.
const letrasCodigo = 'ABCDEFGHJKMNPQRSTUVWXYZ', largoCodigo = 4;
String limpiarCodigo(String t) => t.toUpperCase().replaceAll(RegExp('[^A-Z]'), '');

bool _calla(Object? t, int ahora) => t is! num || ahora - t > caducaSala;
int _entero(Object? v, int si, int de, int a) => v is num ? v.toInt().clamp(de, a) : si;

/// La pista escogida: solo cuenta en las carreras de una etapa.
int? _pistaDe(Object? v, int cuantas) => cuantas == 1 && v is num && v >= 0 && v < etapas.length ? v.toInt() : null;

Map<String, Jugador> _presentes(Map<Object?, Object?> v, int ahora) => {
  for (final k in _puestos)
    if (Jugador.deMapa(v[k]) case final j? when !_calla(v['t$k'], ahora)) k: j,
};

Color4? colorDe(Jugador j) => Color4.values.where((c) => j.puesto.contains('auto:${c.name}')).firstOrNull;
Jugador _pintado(Jugador j, Color4 c) => Jugador(uid: j.uid, nombre: j.nombre, sexo: j.sexo, puesto: ['auto:${c.name}', ...j.puesto.where((x) => !x.startsWith('auto:'))]);

const _pistas = 'pistas:';
Iterable<String> _historias(Iterable<Jugador> l) => [for (final j in l) for (final x in j.puesto) if (x.startsWith(_pistas)) x.substring(_pistas.length)];

bool _libre(Object? v, int ahora) {
  if (v is! Map) return true;
  if (v['estado'] == 'va') return _calla(v['llena'], ahora);
  return v['estado'] != 'espera' || _presentes(v, ahora).isEmpty;
}

/// Sentarse (la función de la transacción): en qué letra, o por qué no. Si su color ya lo tiene otro, le toca el primero
/// libre. Con [crea] (cupo y etapas), si no existe se abre. La primera vez Firebase llama con null aunque la sala exista.
@visibleForTesting
({Transaction cambio, String? letra, String porque}) sentarseRally(Object? v, Jugador yo, {required int ahora, ({int cupo, int etapas, int? pista, bool abierta, bool botones})? crea}) {
  ({Transaction cambio, String? letra, String porque}) no(String porque) => (cambio: Transaction.abort(), letra: null, porque: porque);
  if (v == null || _libre(v, ahora)) {
    if (crea == null) return v == null ? (cambio: Transaction.success(null), letra: null, porque: 'No hay ninguna sala con ese código') : no('Esa sala ya no está');
    return (cambio: Transaction.success({'estado': 'espera', 'version': versionRally, 'abierta': crea.abierta, 'cupo': crea.cupo, 'etapas': crea.etapas, 'pista': ?_pistaDe(crea.pista, crea.etapas), if (crea.botones) 'botones': true, 'creada': ahora, 'a': yo.aMapa(), 'ta': ahora}), letra: 'a', porque: '');
  }
  final s = v as Map, suya = s['version'];
  if (suya != versionRally) return no(suya is num && suya > versionRally ? 'Esa sala usa una versión más nueva del juego: actualiza la tuya' : 'Esa sala usa una versión más vieja del juego: tienen que actualizarla');
  if (s['estado'] == 'va') return no('Esa carrera ya empezó');
  final hay = _presentes(s, ahora), mia = hay.entries.where((e) => e.value.uid == yo.uid).firstOrNull?.key;
  final cupo = _entero(s['cupo'], maxAutos, 2, maxAutos);
  final letra = mia ?? (hay.length >= cupo ? null : _puestos.where((k) => !hay.containsKey(k)).firstOrNull);
  if (letra == null) return no('La sala está llena');
  final usados = {for (final e in hay.entries) if (e.key != letra) colorDe(e.value)};
  final quiere = colorDe(yo) ?? Color4.values.first, color = usados.contains(quiere) ? Color4.values.firstWhere((c) => !usados.contains(c)) : quiere;
  final n = {...s};
  for (final k in _puestos) {
    if (hay.containsKey(k)) continue;
    n
      ..remove(k)
      ..remove('t$k');
  }
  return (cambio: Transaction.success({...n, letra: _pintado(yo, color).aMapa(), 't$letra': ahora}), letra: letra, porque: '');
}

class ConexionRallyDuelo implements ConexionRally, RecordsEnLinea {
  ConexionRallyDuelo(this.red);
  final Red red;
  @override
  String historia = '';
  Salas get _salas => red as Salas;
  static const _tope = Duration(seconds: 15);
  final _azar = Random();

  @override
  bool get disponible => red.disponible;

  @override
  Future<Object?> record(String pista) async {
    if (!disponible) throw StateError('sin conexión');
    await red.conectar();
    return _salas.una(salaRecords, pista);
  }

  static bool _gana(Map<String, Object?> v, Object? antes) => antes is! Map || antes['t'] is! num || (v['t']! as num) < (antes['t'] as num);

  @override
  Future<bool> mejorar(String pista, Map<String, Object?> v) async {
    // Primero se mira: casi nunca es récord, y así no se manda nada de más.
    if (!_gana(v, await record(pista))) return false;
    final r = await _salas.cambiar(salaRecords, pista, (antes) => _gana(v, antes) ? Transaction.success(v) : Transaction.abort());
    return r.hecho;
  }

  Future<Jugador> _yo(FichaRally f) async => _pintado(Jugador(uid: await red.conectar().timeout(_tope), nombre: f.apodo.isEmpty ? 'Piloto' : f.apodo, sexo: 'm', puesto: [if (historia.isNotEmpty) '$_pistas$historia']), f.color);

  Future<_Sala> _sentar(String codigo, Jugador yo, {({int cupo, int etapas, int? pista, bool abierta, bool botones})? crea}) async {
    var r = sentarseRally(null, yo, ahora: _salas.ahora);
    final t = await _salas.cambiar(salaRally, codigo, (v) => (r = sentarseRally(v, yo, ahora: _salas.ahora, crea: crea)).cambio).timeout(_tope);
    final letra = r.letra, q = t.queda;
    if (!t.hecho || letra == null || q is! Map) throw RallyNoSePudo(r.porque.isEmpty ? 'No se pudo entrar a la sala' : r.porque);
    await _salas.alCaerse(salaRally, codigo, letra).timeout(_tope);
    final cuantas = _entero(q['etapas'], etapasPorDefecto, 1, maxEtapas);
    return _Sala(this, codigo, yo, letra, cupo: _entero(q['cupo'], maxAutos, 2, maxAutos), etapas: cuantas, pista: _pistaDe(q['pista'], cuantas), soloBotones: q['botones'] == true);
  }

  String _codigoNuevo(Iterable<String> usados) {
    while (true) {
      final c = [for (var i = 0; i < largoCodigo; i++) letrasCodigo[_azar.nextInt(letrasCodigo.length)]].join();
      if (!usados.contains(c)) return c;
    }
  }

  /// Todas las salas. De paso borra las que nadie atiende.
  Future<Map<String, Object?>> _leer() async {
    final l = await _salas.leer(salaRally).timeout(_tope), ahora = _salas.ahora;
    for (final k in l.keys.where((k) => _libre(l[k], ahora)).toList()) {
      l.remove(k);
      unawaited(_salas.borrar(salaRally, k).catchError((Object e) => debugPrint('Rally: $e')));
    }
    return l;
  }

  @override
  Future<SalaRally> cualquiera(FichaRally f) async {
    final yo = await _yo(f), l = await _leer(), ahora = _salas.ahora;
    int cuantos(String k) => _presentes(l[k]! as Map, ahora).length;
    final abiertas = [for (final MapEntry(:key, :value) in l.entries) if (value is Map && value['abierta'] == true && value['estado'] == 'espera' && value['version'] == versionRally) key]..sort((a, b) => cuantos(b) != cuantos(a) ? cuantos(b) - cuantos(a) : a.compareTo(b));
    for (final k in abiertas) {
      try {
        return await _sentar(k, yo);
      } on RallyNoSePudo {
        continue; // Se llenó o empezó justo ahora.
      }
    }
    return _sentar(_codigoNuevo(l.keys), yo, crea: (cupo: maxAutos, etapas: etapasPorDefecto, pista: null, abierta: true, botones: false));
  }

  @override
  Future<SalaRally> crear(FichaRally f, {required int cupo, required int etapas, int? pista, bool soloBotones = false}) async {
    final yo = await _yo(f), l = await _leer();
    return _sentar(_codigoNuevo(l.keys), yo, crea: (cupo: cupo, etapas: etapas, pista: pista, abierta: false, botones: soloBotones));
  }

  @override
  Future<SalaRally> entrar(String codigo, FichaRally f) async {
    final c = limpiarCodigo(codigo);
    if (c.length != largoCodigo) throw const RallyNoSePudo('El código es de $largoCodigo letras');
    return _sentar(c, await _yo(f));
  }
}

class _Sala implements SalaRally {
  _Sala(this._de, this.codigo, this._yo, this._letra, {required this.cupo, required this.etapas, this.pista, this.soloBotones = false}) {
    _sub = _salas.ver(salaRally, codigo).listen((v) => unawaited(_revisa(v)), onError: (Object e) => debugPrint('Rally: $e'));
    _late = Timer.periodic(const Duration(milliseconds: latidoSala), (_) => latir());
  }
  final ConexionRallyDuelo _de;
  Salas get _salas => _de._salas;
  @override
  final String codigo;
  @override
  final int cupo, etapas;
  @override
  final int? pista;
  @override
  final bool soloBotones;
  Jugador _yo;
  String _letra;
  late final StreamSubscription<Object?> _sub;
  late final Timer _late;
  bool _cerrada = false, _sentandose = false;
  final _empieza = Completer<PartidaRally?>();

  @override
  final ValueNotifier<List<EnSalaRally>> gente = ValueNotifier<List<EnSalaRally>>(const []);
  @override
  bool get mando => gente.value.firstOrNull?.soyYo ?? false;
  @override
  Future<PartidaRally?> get empieza => _empieza.future;

  Future<void> _revisa(Object? v) async {
    if (_cerrada) return;
    if (v is Map && v['estado'] == 'va') {
      final l = [for (final k in '${v['van'] ?? ''}'.split('')) Jugador.deMapa(v[k])], mio = l.indexWhere((j) => j?.uid == _yo.uid);
      if (mio >= 0 && l.every((j) => j != null)) return _arranca(l.cast<Jugador>(), mio, '${v['partida']}', v['orden']);
      if (!_calla(v['llena'], _salas.ahora)) return _acaba(null); // Empezó sin este jugador: se le había ido la red.
    }
    if (v is Map) {
      final hay = _presentes(v, _salas.ahora);
      if (hay[_letra]?.uid == _yo.uid) {
        _yo = hay[_letra]!;
        gente.value = [for (final MapEntry(:key, value: j) in hay.entries) EnSalaRally(letra: key, soyYo: j.uid == _yo.uid, apodo: j.nombre, color: colorDe(j) ?? Color4.values.first)];
        return;
      }
    }
    await _volver();
  }

  /// Con un corte de la red el servidor le quita el puesto: se vuelve a sentar solo.
  Future<void> _volver() async {
    if (_sentandose || _cerrada) return;
    _sentandose = true;
    try {
      var r = sentarseRally(null, _yo, ahora: _salas.ahora);
      final t = await _salas.cambiar(salaRally, codigo, (v) => (r = sentarseRally(v, _yo, ahora: _salas.ahora, crea: (cupo: cupo, etapas: etapas, pista: pista, abierta: false, botones: soloBotones))).cambio).timeout(ConexionRallyDuelo._tope);
      if (_cerrada) return;
      if (t.hecho && r.letra != null) {
        _letra = r.letra!;
        await _salas.alCaerse(salaRally, codigo, _letra).timeout(ConexionRallyDuelo._tope);
      } else {
        _acaba(null);
      }
    } catch (e) {
      debugPrint('Rally: $e'); // Sin red: lo intenta otra vez en el próximo latido.
    } finally {
      _sentandose = false;
    }
  }

  bool _mia(Object? v) => v is Map && v['estado'] == 'espera' && Jugador.deMapa(v[_letra])?.uid == _yo.uid;

  @override
  void latir() {
    if (_cerrada || _sentandose) return;
    unawaited(() async {
      try {
        final r = await _salas.cambiar(salaRally, codigo, (v) => v == null ? Transaction.success(null) : (_mia(v) ? Transaction.success({...v as Map, 't$_letra': _salas.ahora}) : Transaction.abort()));
        await _revisa(r.queda);
      } catch (e) {
        debugPrint('Rally: $e');
      }
    }());
  }

  @override
  Future<bool> escoger(Color4 c) async {
    if (_cerrada) return false;
    final r = await _salas.cambiar(salaRally, codigo, (v) {
      if (v == null) return Transaction.success(null);
      if (!_mia(v)) return Transaction.abort();
      final hay = _presentes(v as Map, _salas.ahora);
      if (hay.entries.any((e) => e.key != _letra && colorDe(e.value) == c)) return Transaction.abort();
      return Transaction.success({...v, _letra: _pintado(_yo, c).aMapa(), 't$_letra': _salas.ahora});
    }).timeout(ConexionRallyDuelo._tope);
    return r.hecho && r.queda != null;
  }

  @override
  Future<bool> empezar() async {
    if (_cerrada || !mando) return false;
    final partida = _salas.nueva(salaRally);
    final r = await _salas.cambiar(salaRally, codigo, (v) {
      if (v == null) return Transaction.success(null);
      if (!_mia(v)) return Transaction.abort();
      final hay = _presentes(v as Map, _salas.ahora);
      if (hay.length < 2 || hay.keys.first != _letra) return Transaction.abort();
      return Transaction.success({...v, 'orden': BolsaPistas.saca(etapas, _historias(hay.values), _de._azar).join('.'), 'estado': 'va', 'van': hay.keys.join(), 'partida': partida, 'llena': _salas.ahora});
    }).timeout(ConexionRallyDuelo._tope);
    if (!r.hecho || r.queda == null) return false;
    _salas.borrarLuego(salaRally, codigo);
    return true;
  }

  void _arranca(List<Jugador> l, int mio, String partida, Object? orden) {
    if (_cerrada) return;
    unawaited(_salas.yaNoAlCaerse(salaRally, codigo, _letra).catchError((Object e) => debugPrint('Rally: $e')));
    _acaba(PartidaRally(
      corredores: [for (final j in l) Corredor(j.nombre, colorDe(j) ?? Color4.values.first, uid: j.uid)],
      yo: mio,
      etapas: etapas,
      pista: pista,
      orden: pista != null || orden is! String ? null : [for (final x in orden.split('.')) int.tryParse(x) ?? -1],
      soloBotones: soloBotones,
      semilla: '$codigo$partida'.codeUnits.fold(7, (a, b) => (a * 31 + b) % 1000003),
      canal: _de.red.grupo(partida, [for (final (i, j) in l.indexed) if (i != mio) j.uid]),
      hora: () => _salas.ahora,
    ));
  }

  void _acaba(PartidaRally? p) {
    if (_cerrada) return;
    _cerrada = true;
    _late.cancel();
    unawaited(_sub.cancel());
    _empieza.complete(p);
  }

  @override
  Future<void> salir() async {
    if (_cerrada) return;
    _acaba(null);
    try {
      await _salas.cambiar(salaRally, codigo, (v) {
        if (v == null) return Transaction.success(null);
        if (!_mia(v)) return Transaction.abort();
        final n = {...v as Map}
          ..remove(_letra)
          ..remove('t$_letra');
        return Transaction.success(_presentes(n, _salas.ahora).isEmpty ? null : n);
      }).timeout(ConexionRallyDuelo._tope);
      await _salas.yaNoAlCaerse(salaRally, codigo, _letra).timeout(ConexionRallyDuelo._tope);
    } catch (e) {
      debugPrint('Rally: $e');
    }
  }
}
