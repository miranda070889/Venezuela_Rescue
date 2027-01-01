/// Lo que hizo cada quien en una etapa, para comparar al final («Ver detalles»). Mientras se corre solo suma contadores: no
/// dibuja, no manda nada y no toca la física. Cada teléfono manda el suyo una vez, al llegar.
library;

import 'dart:math';

import 'fisica.dart';
import 'pista.dart';
import 'reglas.dart';

class Informe {
  Informe(this.curvas) : entradas = List.filled(curvas.length, -1), salidas = List.filled(curvas.length, -1);

  static const partes = 4, _fijos = 7 + partes, maxCurvas = 6;

  /// Las curvas que se miden: las más cerradas de la pista, en orden. Iguales para todos.
  final List<Nota> curvas;

  /// Con qué velocidad (km/h) entró y salió de cada una; -1: no pasó.
  final List<int> entradas, salidas;

  /// Cuántas veces frenó, los golpes que dejan marca y los turbos.
  int frenadas = 0, golpes = 0, turbos = 0;

  /// Pasos de la física con el freno puesto, y tocando la valla.
  int _pasosFreno = 0, _pasosValla = 0;
  double get frenando => _pasosFreno * pasoFisica;
  double get enValla => _pasosValla * pasoFisica;

  /// Lo que tardó en cada cuarto de la pista (ms); -1: no lo terminó.
  final tramos = List.filled(partes, -1);

  /// Cuadros por segundo: el promedio y el peor segundo; -1: no se sabe.
  int cuadros = -1, peorCuadros = -1;
  double _sumaCuadros = 0;
  int _medidas = 0;

  /// Con qué cauchos corrió (null: no se sabe).
  Neumatico? neumatico;

  /// Si se le reventó un caucho o le explotó el motor, y lo más que se calentó (por ciento).
  bool revento = false, exploto = false;
  int calor = 0;

  bool _frenaba = false;
  int _curva = 0, _tramo = 0, _desde = 0;

  static List<Nota> curvasDe(Pista p) {
    final l = [for (final n in p.notas) if (n.lado != 0 && n.hasta > n.s && n.hasta < p.meta) n]
      ..sort((a, b) => a.severidad != b.severidad ? a.severidad - b.severidad : a.s.compareTo(b.s));
    final o = <Nota>[];
    for (final n in l) {
      if (o.length == maxCurvas) break;
      if (o.every((x) => n.s >= x.hasta || n.hasta <= x.s)) o.add(n);
    }
    return o..sort((a, b) => a.s.compareTo(b.s));
  }

  /// Después de cada paso de la carrera. [reloj]: ms desde la salida; [nuevo]: desde cuál suceso no se ha contado.
  void paso(Auto a, int reloj, int nuevo) {
    neumatico = a.neumatico;
    revento = a.reventado >= 0;
    exploto = a.fundido;
    calor = max(calor, (a.calor * 100).round());
    final frena = a.frenando && a.haciaAdelante > 2;
    if (frena) {
      _pasosFreno++;
      if (!_frenaba) frenadas++;
    }
    _frenaba = frena;
    if (a.enValla) _pasosValla++;
    for (var k = nuevo; k < a.sucesos.length; k++) {
      final (que, f) = a.sucesos[k];
      if (que == Suceso.golpe && f >= golpeLeve) golpes++;
      if (que == Suceso.turbo) turbos++;
    }
    while (_tramo < partes - 1 && a.avance >= Pista.salida + (a.pista.meta - Pista.salida) * (_tramo + 1) / partes) {
      _cierra(reloj);
    }
    if (_curva < curvas.length) {
      final c = curvas[_curva];
      if (entradas[_curva] < 0 && a.avance >= c.s) entradas[_curva] = (a.rapidez * 3.6).round();
      if (a.avance >= c.hasta) salidas[_curva++] = (a.rapidez * 3.6).round();
    }
  }

  void _cierra(int ms) {
    tramos[_tramo++] = max(0, ms - _desde);
    _desde = ms;
  }

  /// Pasó la meta con ese tiempo.
  void llego(int tiempo) {
    if (_tramo == partes - 1) _cierra(tiempo);
  }

  /// Los cuadros que se dibujaron en el último segundo.
  void midio(double fps) {
    if (fps <= 0) return;
    final q = fps.round();
    _sumaCuadros += fps;
    cuadros = (_sumaCuadros / ++_medidas).round();
    peorCuadros = peorCuadros < 0 ? q : min(peorCuadros, q);
  }

  /// Para mandarlo: puros enteros.
  List<int> get datos => [
    frenadas, (frenando * 10).round(), golpes, (enValla * 10).round(), turbos, cuadros, peorCuadros, ...tramos, //
    for (var k = 0; k < curvas.length; k++) ...[entradas[k], salidas[k]],
    neumatico?.index ?? -1, (revento ? 1 : 0) | (exploto ? 2 : 0), calor,
  ];

  /// El de otro teléfono, o null si vino incompleto.
  static Informe? leer(List<int> d, List<Nota> curvas) {
    if (d.length < _fijos + curvas.length * 2) return null;
    final o = Informe(curvas)
      ..frenadas = d[0]
      .._pasosFreno = (d[1] / 10 / pasoFisica).round()
      ..golpes = d[2]
      .._pasosValla = (d[3] / 10 / pasoFisica).round()
      ..turbos = d[4]
      ..cuadros = d[5]
      ..peorCuadros = d[6];
    for (var k = 0; k < partes; k++) {
      o.tramos[k] = d[7 + k];
    }
    for (var k = 0; k < curvas.length; k++) {
      o.entradas[k] = d[_fijos + k * 2];
      o.salidas[k] = d[_fijos + k * 2 + 1];
    }
    final q = d.length > _fijos + curvas.length * 2 ? d[_fijos + curvas.length * 2] : -1;
    if (q >= 0 && q < Neumatico.values.length) o.neumatico = Neumatico.values[q];
    final m = _fijos + curvas.length * 2 + 1;
    if (d.length > m + 1) {
      o
        ..revento = d[m] & 1 != 0
        ..exploto = d[m] & 2 != 0
        ..calor = d[m + 1];
    }
    return o;
  }
}
