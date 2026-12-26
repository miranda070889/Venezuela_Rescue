part of 'boxeo_conexion.dart';

// Las salas del Impostor. Van aparte de las peleas (otro número de misión), y cada una se llama como su código:
//   salas/m1050/{código}  {estado: 'espera'|'va', version, abierta, creada, a..f: jugador, ta..tf: su última señal,
//                          van: 'abd' (los que juegan, en orden), maquinas: cuántas completan, partida: la clave de la partida, llena: cuándo empezó}

/// El número de las salas del Impostor.
const salaImpostor = 1050;
const _puestosImpostor = ['a', 'b', 'c', 'd', 'e', 'f'];

bool _calla(Object? t, int ahora) => t is! num || ahora - t > caducaSala;

/// Los que siguen ahí, por su letra.
Map<String, Jugador> _presentes(Map<Object?, Object?> v, int ahora) => {
  for (final k in _puestosImpostor)
    if (Jugador.deMapa(v[k]) case final j? when !_calla(v['t$k'], ahora)) k: j,
};

/// La sala ya no la atiende nadie, o la partida empezó hace rato: su código queda libre.
@visibleForTesting
bool salaLibre(Object? v, int ahora) {
  if (v is! Map) return true;
  if (v['estado'] == 'va') return _calla(v['llena'], ahora);
  return v['estado'] != 'espera' || _presentes(v, ahora).isEmpty;
}

/// Sentarse en una sala (la función de la transacción): en qué letra, o por qué no. Con [crea], si no existe se abre.
/// Como en las demás salas, la primera vez Firebase llama con null aunque la sala exista.
@visibleForTesting
({Transaction cambio, String? letra, String porque}) sentarse(Object? v, Jugador yo, {required int version, required int ahora, required bool crea, bool abierta = false}) {
  ({Transaction cambio, String? letra, String porque}) no(String porque) => (cambio: Transaction.abort(), letra: null, porque: porque);
  if (v == null || salaLibre(v, ahora)) {
    if (!crea) return v == null ? (cambio: Transaction.success(null), letra: null, porque: 'No hay ninguna sala con ese código') : no('Esa sala ya no está');
    return (cambio: Transaction.success({'estado': 'espera', 'version': version, 'abierta': abierta, 'creada': ahora, 'a': yo.aMapa(), 'ta': ahora}), letra: 'a', porque: '');
  }
  final s = v as Map, suya = s['version'];
  if (suya != version) return no(suya is num && suya > version ? 'Esa sala usa una versión más nueva del juego: actualiza la tuya' : 'Esa sala usa una versión más vieja del juego: tienen que actualizarla');
  if (s['estado'] == 'va') return no('Esa partida ya empezó');
  final hay = _presentes(s, ahora), mia = hay.entries.where((e) => e.value.uid == yo.uid).firstOrNull?.key;
  final letra = mia ?? _puestosImpostor.where((k) => !hay.containsKey(k)).firstOrNull;
  if (letra == null) return no('La sala está llena');
  final n = {...s};
  for (final k in _puestosImpostor) {
    if (hay.containsKey(k)) continue;
    n
      ..remove(k)
      ..remove('t$k');
  }
  return (cambio: Transaction.success({...n, letra: yo.aMapa(), 't$letra': ahora}), letra: letra, porque: '');
}

class ConexionImpostorDuelo implements ConexionImpostor {
  ConexionImpostorDuelo(this.red, {required this.nombre});
  final Red red;
  final String nombre;
  Salas get _salas => red as Salas;
  static const _tope = Duration(seconds: 15);
  final _azar = Random();

  @override
  bool get disponible => red.disponible;

  Future<Jugador> _yo(MiFicha f) async {
    final uid = await red.conectar().timeout(_tope);
    return Jugador(uid: uid, nombre: nombre, sexo: 'm', puesto: ['boxeador:${f.peleador}', if (f.atuendo.isNotEmpty) 'atuendo:${f.atuendo}', if (f.apodo.isNotEmpty) 'apodo:${f.apodo}', if (f.habilidad.isNotEmpty) 'habilidad:${f.habilidad}']);
  }

  Future<_SalaDuelo> _sentar(String codigo, Jugador yo, {required bool crea, bool abierta = false}) async {
    var r = sentarse(null, yo, version: versionImpostor, ahora: _salas.ahora, crea: false);
    final t = await _salas.cambiar(salaImpostor, codigo, (v) => (r = sentarse(v, yo, version: versionImpostor, ahora: _salas.ahora, crea: crea, abierta: abierta)).cambio).timeout(_tope);
    final letra = r.letra;
    if (!t.hecho || letra == null) throw NoSePudo(r.porque.isEmpty ? 'No se pudo entrar a la sala' : r.porque);
    await _salas.alCaerse(salaImpostor, codigo, letra).timeout(_tope);
    final queda = t.queda;
    return _SalaDuelo(this, codigo, yo, letra, abierta: queda is Map && queda['abierta'] == true);
  }

  String _codigoNuevo(Iterable<String> usados) {
    while (true) {
      final c = [for (var i = 0; i < largoCodigo; i++) letrasCodigo[_azar.nextInt(letrasCodigo.length)]].join();
      if (!usados.contains(c)) return c;
    }
  }

  /// Todas las salas. De paso borra las que nadie atiende.
  Future<Map<String, Object?>> _leer() async {
    final l = await _salas.leer(salaImpostor).timeout(_tope), ahora = _salas.ahora;
    for (final k in l.keys.where((k) => salaLibre(l[k], ahora)).toList()) {
      l.remove(k);
      unawaited(_salas.borrar(salaImpostor, k).catchError((Object e) => debugPrint('Impostor: $e')));
    }
    return l;
  }

  @override
  Future<SalaImpostor> cualquiera(MiFicha f) async {
    final yo = await _yo(f), l = await _leer(), ahora = _salas.ahora;
    int cuantos(String k) => _presentes(l[k]! as Map, ahora).length;
    // La más llena primero: así empieza antes.
    final abiertas = [for (final MapEntry(:key, :value) in l.entries) if (value is Map && value['abierta'] == true && value['estado'] == 'espera' && value['version'] == versionImpostor) key]..sort((a, b) => cuantos(b) != cuantos(a) ? cuantos(b) - cuantos(a) : a.compareTo(b));
    for (final k in abiertas) {
      try {
        return await _sentar(k, yo, crea: false);
      } on NoSePudo {
        continue; // Se llenó o empezó justo ahora.
      }
    }
    return _sentar(_codigoNuevo(l.keys), yo, crea: true, abierta: true);
  }

  @override
  Future<SalaImpostor> crear(MiFicha f) async {
    final yo = await _yo(f), l = await _leer();
    return _sentar(_codigoNuevo(l.keys), yo, crea: true);
  }

  @override
  Future<SalaImpostor> entrar(String codigo, MiFicha f, {bool vuelve = false}) async {
    final c = limpiarCodigo(codigo);
    if (c.length != largoCodigo) throw const NoSePudo('El código es de $largoCodigo letras');
    return _sentar(c, await _yo(f), crea: vuelve);
  }
}

class _SalaDuelo implements SalaImpostor {
  _SalaDuelo(this._de, this.codigo, this._yo, this._letra, {required this.abierta}) {
    _sub = _salas.ver(salaImpostor, codigo).listen((v) => unawaited(_revisa(v)), onError: (Object e) => debugPrint('Impostor: $e'));
    _late = Timer.periodic(const Duration(milliseconds: latidoSala), (_) => latir());
  }
  final ConexionImpostorDuelo _de;
  Salas get _salas => _de._salas;
  @override
  final String codigo;
  @override
  final bool abierta;
  final Jugador _yo;
  String _letra;
  late final StreamSubscription<Object?> _sub;
  late final Timer _late;
  bool _cerrada = false, _sentandose = false;
  final _empieza = Completer<PartidaImpostor?>();

  @override
  final ValueNotifier<List<EnSala>> gente = ValueNotifier<List<EnSala>>(const []);
  @override
  bool get mando => gente.value.firstOrNull?.soyYo ?? false;
  @override
  Future<PartidaImpostor?> get empieza => _empieza.future;

  Future<void> _revisa(Object? v) async {
    if (_cerrada) return;
    if (v is Map && v['estado'] == 'va') {
      final van = '${v['van'] ?? ''}'.split(''), l = [for (final k in van) Jugador.deMapa(v[k])];
      final mio = l.indexWhere((j) => j?.uid == _yo.uid);
      if (mio >= 0 && l.every((j) => j != null)) return _arranca(l.cast<Jugador>(), mio, '${v['partida']}', switch (v['maquinas']) {
        final num n => n.toInt().clamp(0, maxJugadores - l.length),
        _ => 0,
      });
      // Empezó sin este jugador: se le había ido la red.
      if (!_calla(v['llena'], _salas.ahora)) return _acaba(null);
    }
    if (v is Map) {
      final hay = _presentes(v, _salas.ahora);
      if (hay[_letra]?.uid == _yo.uid) {
        gente.value = [for (final MapEntry(:key, value: j) in hay.entries) EnSala(letra: key, soyYo: j.uid == _yo.uid, peleador: ConexionDuelo._dato(j, 'boxeador:'), apodo: limpiarApodo(ConexionDuelo._dato(j, 'apodo:')))];
        return;
      }
    }
    await _volver();
  }

  /// Con un corte de la red el servidor le quita el puesto: se vuelve a sentar en la misma sala, sin decirle nada.
  Future<void> _volver() async {
    if (_sentandose || _cerrada) return;
    _sentandose = true;
    try {
      var r = sentarse(null, _yo, version: versionImpostor, ahora: _salas.ahora, crea: false);
      final t = await _salas.cambiar(salaImpostor, codigo, (v) => (r = sentarse(v, _yo, version: versionImpostor, ahora: _salas.ahora, crea: true, abierta: abierta)).cambio).timeout(ConexionImpostorDuelo._tope);
      if (_cerrada) return;
      if (t.hecho && r.letra != null) {
        _letra = r.letra!;
        await _salas.alCaerse(salaImpostor, codigo, _letra).timeout(ConexionImpostorDuelo._tope);
      } else {
        _acaba(null);
      }
    } catch (e) {
      debugPrint('Impostor: $e'); // Sin red: lo intenta otra vez en el próximo latido.
    } finally {
      _sentandose = false;
    }
  }

  @override
  void latir() {
    if (_cerrada || _sentandose) return;
    unawaited(() async {
      try {
        final r = await _salas.cambiar(salaImpostor, codigo, (v) {
          if (v == null) return Transaction.success(null);
          if (v is! Map || v['estado'] != 'espera' || Jugador.deMapa(v[_letra])?.uid != _yo.uid) return Transaction.abort();
          return Transaction.success({...v, 't$_letra': _salas.ahora});
        });
        await _revisa(r.queda);
      } catch (e) {
        debugPrint('Impostor: $e');
      }
    }());
  }

  @override
  Future<bool> empezar({bool completa = false}) async {
    if (_cerrada || !mando) return false;
    final partida = _salas.nueva(salaImpostor);
    final r = await _salas.cambiar(salaImpostor, codigo, (v) {
      if (v == null) return Transaction.success(null);
      if (v is! Map || v['estado'] != 'espera') return Transaction.abort();
      final hay = _presentes(v, _salas.ahora);
      if (hay.length < (completa ? minConMaquinas : minJugadores) || hay.keys.first != _letra) return Transaction.abort();
      return Transaction.success({...v, 'estado': 'va', 'van': hay.keys.join(), 'maquinas': completa ? maxJugadores - hay.length : 0, 'partida': partida, 'llena': _salas.ahora});
    }).timeout(ConexionImpostorDuelo._tope);
    if (!r.hecho || r.queda == null) return false;
    _salas.borrarLuego(salaImpostor, codigo);
    return true;
  }

  void _arranca(List<Jugador> l, int mio, String partida, int maquinas) {
    if (_cerrada) return;
    final red = _de.red;
    unawaited(_salas.yaNoAlCaerse(salaImpostor, codigo, _letra).catchError((Object e) => debugPrint('Impostor: $e')));
    final otros = [for (final (i, j) in l.indexed) if (i != mio) (i, j)];
    _acaba(PartidaImpostor(
      puesto: mio,
      maquinas: maquinas,
      semilla: '$codigo$partida'.codeUnits.fold(7, (a, b) => (a * 31 + b) % 1000003),
      otros: [for (final (i, j) in otros) Contrincante(nombre: j.nombre, peleador: ConexionDuelo._dato(j, 'boxeador:'), puesto: i, atuendo: ConexionDuelo._dato(j, 'atuendo:'), apodo: limpiarApodo(ConexionDuelo._dato(j, 'apodo:')), habilidad: ConexionDuelo._dato(j, 'habilidad:'))],
      canal: _Canal(red, red.grupo(partida, [for (final (_, j) in otros) j.uid]), {for (final (i, j) in otros) j.uid: i}),
    ));
  }

  void _acaba(PartidaImpostor? p) {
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
      await _salas.cambiar(salaImpostor, codigo, (v) {
        if (v == null) return Transaction.success(null);
        if (v is! Map || v['estado'] != 'espera' || Jugador.deMapa(v[_letra])?.uid != _yo.uid) return Transaction.abort();
        final n = {...v}
          ..remove(_letra)
          ..remove('t$_letra');
        return Transaction.success(_presentes(n, _salas.ahora).isEmpty ? null : n);
      }).timeout(ConexionImpostorDuelo._tope);
      await _salas.yaNoAlCaerse(salaImpostor, codigo, _letra).timeout(ConexionImpostorDuelo._tope);
    } catch (e) {
      debugPrint('Impostor: $e');
    }
  }
}
