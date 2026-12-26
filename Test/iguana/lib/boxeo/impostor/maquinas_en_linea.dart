part of '../conexion.dart';

/// Las máquinas que completan una partida en línea. Las lleva el teléfono del anfitrión, cada una como si fuera un teléfono
/// más: su propio [CombateImpostor], su enlace y quien decide por ella. Así ni las reglas ni los demás notan la diferencia.
///
/// Todo lo de ellas sale por el canal del anfitrión, marcado:
/// - estado: [-1, y por cada uno de los suyos (él primero): su puesto, el número de ese estado, cuántos datos son, y los datos];
/// - golpes y resultados: -(puesto + 1) por delante de lo de siempre.
class Cruce {
  /// [maquinas]: sus puestos; [lleva]: el puesto del que las lleva.
  Cruce(this._red, {required this.maquinas, required this.lleva, required int yo}) : _yo = yo {
    _mio = _CanalCruce(this, yo);
    if (yo == lleva) {
      for (final p in maquinas) {
        _suyos[p] = _CanalCruce(this, p);
      }
    }
    _sub = _red.mensajes.listen(_llega);
  }
  final CanalBoxeo _red;
  final List<int> maquinas;
  final int lleva, _yo;
  late final _CanalCruce _mio;
  final _suyos = <int, _CanalCruce>{};
  late final StreamSubscription<Mensaje> _sub;
  CanalBoxeo get mio => _mio;
  CanalBoxeo canalDe(int maquina) => _suyos[maquina]!;

  /// Lo que pasa entre los de este mismo teléfono: se entrega en el próximo paso, no en medio de este.
  final _cola = <(_CanalCruce, Mensaje)>[];

  /// El último estado de cada uno de los de este teléfono y su número, y los que ya se leyeron de los del anfitrión.
  final _estados = <int, List<int>>{}, _numero = <int, int>{}, _visto = <int, int>{};
  bool _pendiente = false, _cerrado = false;
  double _falta = 0;

  void _llega(Mensaje m) {
    if (_yo == lleva) {
      _mio._recibe(m);
      for (final c in _suyos.values) {
        c._recibe(m);
      }
      return;
    }
    if (m.de != lleva) return _mio._recibe(m);
    switch (m) {
      case MensajeEstado(:final datos) when datos.isNotEmpty && datos.first == -1:
        for (var i = 1; i + 3 <= datos.length;) {
          final p = datos[i], n = datos[i + 1], van = datos[i + 2], fin = i + 3 + van;
          if (van < 0 || fin > datos.length) return;
          if ((p == lleva || maquinas.contains(p)) && _visto[p] != n) {
            _visto[p] = n;
            _mio._recibe(MensajeEstado(datos.sublist(i + 3, fin), p));
          }
          i = fin;
        }
      case MensajeGolpe(:final datos) when datos.isNotEmpty && datos.first < 0:
        if (maquinas.contains(-datos.first - 1)) _mio._recibe(MensajeGolpe(datos.sublist(1), -datos.first - 1));
      case MensajeResultado(:final datos) when datos.isNotEmpty && datos.first < 0:
        if (maquinas.contains(-datos.first - 1)) _mio._recibe(MensajeResultado(datos.sublist(1), -datos.first - 1));
      case MensajeSeFue():
        // Se van con él.
        _mio._recibe(m);
        for (final p in maquinas) {
          _mio._recibe(MensajeSeFue(p));
        }
      default:
        _mio._recibe(m);
    }
  }

  /// Un mensaje de uno de los de aquí, para los otros de aquí.
  void _adentro(int de, Mensaje m) {
    for (final c in [_mio, ..._suyos.values]) {
      if (c.puesto != de) _cola.add((c, m));
    }
  }

  void _estado(int de, List<int> datos) {
    if (_yo != lleva) return _red.estado(datos);
    _estados[de] = datos;
    _numero[de] = (_numero[de] ?? 0) + 1;
    _pendiente = true;
    _adentro(de, MensajeEstado(datos, de));
    // El del anfitrión sale ya, y con él los de todos.
    if (de == lleva) _suelta();
  }

  void _suelta() {
    if (!_pendiente || _cerrado) return;
    _pendiente = false;
    _falta = Enlace.paso;
    _red.estado([
      -1,
      for (final MapEntry(:key, :value) in _estados.entries) ...[key, _numero[key]!, value.length, ...value],
    ]);
  }

  /// Un golpe no puede llegar antes que el estado de quien lo dio.
  void _golpe(int de, List<int> datos) {
    if (_yo != lleva) return _red.golpe(datos);
    if (de == lleva) {
      _red.golpe(datos);
    } else {
      _suelta();
      _red.golpe([-de - 1, ...datos]);
    }
    _adentro(de, MensajeGolpe(datos, de));
  }

  void _resultado(int de, List<int> datos) {
    if (_yo != lleva) return _red.resultado(datos);
    if (de == lleva) {
      _red.resultado(datos);
    } else {
      _suelta();
      _red.resultado([-de - 1, ...datos]);
    }
    _adentro(de, MensajeResultado(datos, de));
  }

  /// Entrega lo de adentro, y manda lo de las máquinas si ya toca.
  void pasar(double dt) {
    final l = [..._cola];
    _cola.clear();
    for (final (c, m) in l) {
      c._recibe(m);
    }
    if ((_falta -= dt) <= 0) _suelta();
  }

  Future<void> _salir(int de) async {
    if (de != _yo || _cerrado) return;
    _cerrado = true;
    await _sub.cancel();
    await _red.salir();
  }
}

class _CanalCruce implements CanalBoxeo {
  _CanalCruce(this._de, this.puesto);
  final Cruce _de;
  final int puesto;
  final _llegan = StreamController<Mensaje>.broadcast(sync: true);
  void _recibe(Mensaje m) {
    if (m.de != puesto) _llegan.add(m);
  }

  @override
  Stream<Mensaje> get mensajes => _llegan.stream;
  @override
  int? get hora => _de._red.hora;
  @override
  void estado(List<int> datos) => _de._estado(puesto, datos);
  @override
  void golpe(List<int> datos) => _de._golpe(puesto, datos);
  @override
  void resultado(List<int> datos) => _de._resultado(puesto, datos);
  @override
  Future<void> salir() => _de._salir(puesto);
}

/// Una de esas máquinas.
class TelefonoMaquina {
  TelefonoMaquina(this.c, CanalBoxeo canal) : enlace = EnlaceImpostor(c, canal), _piensa = MaquinaImpostor(c, c.yo);
  final CombateImpostor c;
  final EnlaceImpostor enlace;
  final MaquinaImpostor _piensa;

  void paso(double dt) {
    _piensa.paso(dt);
    if (!enlace.listo && c.fase == Fase.presentacion) c.restante = segundosPresentacion;
    c.paso(dt);
    enlace.cuadro(dt);
    c.sucesos.clear();
  }
}
