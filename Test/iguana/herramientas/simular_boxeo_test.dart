/// Mide si las peleas en línea son parejas: dos teléfonos simulados, con retardo en la red, y una
/// máquina manejando a cada boxeador. No es una prueba que pase o falle: imprime las cuentas.
///
///   flutter test herramientas/simular_boxeo_test.dart
///
/// Se ajusta con variables de entorno: PELEAS (por pareja y retardo), REDES (retardos en ms, con
/// comas), ESTILOS (nivel de las máquinas, con comas) y MODO (calle, o boxeo: sin combos ni ráfagas).
library;

import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/conexion.dart';
import 'package:iguana/boxeo/peleadores.dart';

const todosLosPeleadores = peleadores;

/// Un lado de la red: lo que sale tarda [retardo] segundos, más un temblor, y llega en orden.
class CanalLento implements CanalBoxeo {
  CanalLento(this.retardo, this._azar);
  final double retardo;
  final Random _azar;
  late final CanalLento otro;
  final _llega = StreamController<Mensaje>.broadcast(sync: true);
  final _viaje = <(double, Mensaje)>[];
  double ahora = 0, _ultimo = 0;

  void _manda(Mensaje m) {
    var t = ahora + retardo * (.8 + .5 * _azar.nextDouble());
    // De vez en cuando la red se tranca, y todo llega junto.
    if (retardo > 0 && _azar.nextDouble() < .006) t += retardo * 3;
    _ultimo = max(_ultimo, t);
    _viaje.add((_ultimo, m));
  }

  void pasar(double dt) {
    ahora += dt;
    while (_viaje.isNotEmpty && _viaje.first.$1 <= ahora) {
      otro._llega.add(_viaje.removeAt(0).$2);
    }
  }

  @override
  Stream<Mensaje> get mensajes => _llega.stream;
  @override
  int? get hora => null;
  @override
  void estado(List<int> d) => _manda(MensajeEstado(d));
  @override
  void golpe(List<int> d) => _manda(MensajeGolpe(d));
  @override
  void resultado(List<int> d) => _manda(MensajeResultado(d));
  @override
  Future<void> salir() async {}
}

/// Alguien que pelea como la gente: no sabe hasta dónde llegan sus brazos, avanza y retrocede sin
/// mucho orden, tira seguido y se tapa a veces. [cuerpo]: qué parte de sus golpes van al cuerpo.
class Persona {
  Persona(this.c, this.azar, {this.cuerpo = .2, this.combos = .3, this.objetos = true, this.patadas = false});
  final Combate c;

  /// Solo patea, desde lejos, y no va por los objetos: lo que hacía el rival del usuario.
  final bool patadas;

  /// Va por las cajas y las armas.
  final bool objetos;
  final Random azar;
  final double cuerpo, combos;
  double _meta = .9, _cambia = 0, _tapa = 0, _espera = 0, _pausa = 0;
  int _visto = 0;
  bool _baja = false;
  final _cola = <(Golpe, bool)>[];
  Objeto? _quiere;
  double _antoja = 4, _clinch = 0, _nota = 0;
  bool _lucha = true;

  void paso(double dt) {
    final yo = c.yo, r = c.rival;
    if (yo.accion == Accion.caido) {
      if (azar.nextDouble() < dt * 6) c.empujon(yo);
      if (yo.conteo >= 1) c.usarHabilidad(yo);
      return;
    }
    if (!c.peleando) return c.mover(yo, 0, 0);
    if (yo.habilidad == Habilidad.recuperacion || (yo.habilidad == Habilidad.energizer && yo.fondo < 70)) c.usarHabilidad(yo);
    if (yo.habilidad == Habilidad.letal && c.asalto > 1 && c.distancia < .9 && azar.nextDouble() < dt) c.usarHabilidad(yo);
    // De una granada encendida se aleja, si se da cuenta a tiempo.
    if (c.amenaza(yo, .2) case final o? when o.t > .25 + (o.id * 37 % 100) / 100 * .9 && yo.golpe == null) {
      final (adelante, lado) = c.salidaDe(yo, o);
      yo.quiereCorrer = true;
      c.bloquear(yo, false);
      return c.mover(yo, adelante, lado);
    }
    // Va por las cajas y las armas como la gente: sin mirar mucho si el otro está cerca.
    if (c.objetos case final m? when objetos && !patadas) {
      if (yo.accion == Accion.recoge) return;
      if (yo.conCaja) {
        c.mover(yo, .5, 0);
        if (azar.nextDouble() < dt * 1.6) c.lanzarObjeto(yo);
        return;
      }
      if ((_antoja -= dt) <= 0 && yo.lleva == null) {
        _antoja = 6 + azar.nextDouble() * 8;
        double lejos(Objeto o) => pow(o.x - yo.x, 2) + pow(o.z - yo.z, 2).toDouble();
        final l = m.enPiso.where((o) => !m.tapada(o)).toList()..sort((p, q) => lejos(p).compareTo(lejos(q)));
        _quiere = l.firstOrNull;
      }
      if (_quiere case final o?) {
        if (o.sitio != Sitio.piso || yo.lleva != null || _antoja < 3 || c.agarrar(yo)) {
          _quiere = null;
        } else {
          final dx = o.x - yo.x, dz = o.z - yo.z, s = sin(yo.giro), k = cos(yo.giro), l = max(.01, sqrt(dx * dx + dz * dz));
          return c.mover(yo, (s * dx + k * dz) / l, (k * dx - s * dz) / l);
        }
      }
    }
    if (c.vacio) {
      // En el clinch casi siempre se da cuenta de que tiene que empujar; y agarra al que ve al borde.
      double lejos(Boxeador k) => sqrt(k.x * k.x + k.z * k.z);
      final o = c.enClinchCon(yo);
      if (o == null) {
        _clinch = _atento ? -.2 : -.25 - azar.nextDouble() * .6;
        _lucha = _atento || azar.nextDouble() < .85;
        yo.quiereClinch = false;
        if (yo.accion == Accion.clinch) return;
        if (c.distancia < 1.2 && yo.energia > 25 && azar.nextDouble() < dt * (lejos(r) > 1.7 ? .8 : .12) && c.clinchar(yo)) return;
      } else {
        yo.quiereClinch = _lucha && (yo.agarra || (_clinch += dt) > 0);
        return c.mover(yo, 0, lejos(yo) > lejos(o) ? 1 : 0);
      }
    }
    if ((_cambia -= dt) <= 0) {
      _cambia = .4 + azar.nextDouble();
      _meta = patadas ? yo.p.alcance * 1.02 + azar.nextDouble() * .16 : .68 + azar.nextDouble() * .42;
      if (yo.energia < 25) _meta = 1.6;
    }
    if (r.golpe != null && r.serie != _visto && r.tGolpe > .08) {
      _visto = r.serie;
      final x = azar.nextDouble();
      if (x < .12) c.esquivar(yo, Esquiva.values[azar.nextInt(4)]);
      if (x > .60) {
        _tapa = .4 + azar.nextDouble() * .4;
        _baja = azar.nextDouble() < .75 ? r.alCuerpo : !r.alCuerpo;
      }
    }
    c
      ..bloquear(yo, (_tapa -= dt) > 0, abajo: _baja)
      ..mover(yo, ((_meta - c.distancia) * -4).clamp(-1.0, 1.0), .2);
    if (c.vacio && sqrt(yo.x * yo.x + yo.z * yo.z) > 2.0 && c.distancia < 1.5) {
      // Con el borde a la espalda rodea al otro, si se dio cuenta (casi siempre).
      if (_nota > 0) c.mover(yo, -.1, 1);
      if ((_nota -= dt) < -.6) _nota = _atento || azar.nextDouble() < .7 ? 1.2 : 0;
    }
    yo.quiereCorrer = c.distancia > 1.9;
    _pausa -= dt;
    if (_tapa > 0 || (_espera -= dt) > 0 || yo.sinFuerza) return;
    if (_cola.isEmpty) {
      if (_pausa > 0 || c.distancia > (patadas ? yo.p.alcance * 1.18 + .04 : 1.12) || yo.energia < 12) return;
      final abajo = azar.nextDouble() < cuerpo;
      final x = azar.nextDouble();
      if (patadas) {
        const l = [Golpe.frontal, Golpe.circular, Golpe.salto];
        for (var i = azar.nextInt(2); i >= 0; i--) {
          _cola.add((l[azar.nextInt(3)], abajo));
        }
      } else if (x < combos) {
        final l = Combo.values.where((k) => k.alCuerpo == abajo).toList();
        _cola.addAll([for (final g in l[azar.nextInt(l.length)].golpes) (_calle || !g.patada ? g : (g == Golpe.frontal ? Golpe.upper : Golpe.overhead), abajo)]);
      } else if (yo.puedeVolado && x > .95) {
        _cola.add((yo.suVolado, false));
      } else {
        final sueltos = [Golpe.jab, Golpe.recto, Golpe.ganchoIzq, Golpe.ganchoDer, if (_calle) ...[Golpe.frontal, Golpe.circular, Golpe.salto] else ...[Golpe.upper, Golpe.overhead]];
        for (var i = azar.nextInt(3); i >= 0; i--) {
          _cola.add((sueltos[azar.nextInt(sueltos.length)], abajo));
        }
      }
      _pausa = .9 + azar.nextDouble() * .8;
    }
    final (g, abajo) = _cola.removeAt(0);
    c.lanzar(yo, g, cuerpo: abajo);
    _espera = g.impacto + .17;
  }
}

final _calle = Platform.environment['MODO'] != 'boxeo';

/// LUGAR=jaula o vacio: con las reglas de ese escenario.
/// ATENTO=si: en El Vacío se defienden como quien ya sabe jugar (empujan enseguida y siempre dan la vuelta).
final _atento = Platform.environment['ATENTO'] == 'si';
final _sitio = Platform.environment['LUGAR'];

/// CAJAS=no: la calle sin objetos, para comparar.
final _cajas = Platform.environment['CAJAS'] != 'no';

class Cuenta {
  int caen = 0, peleas = 0, nocauts = 0, primerAsalto = 0, asaltos = 0, toman = 0, conArma = 0, cajazos = 0, cortes = 0;

  /// Cuántas peleas acaban en cada asalto.
  final fin = <int, int>{};
  double gana = 0, dura = 0;

  /// Golpes que a quien pega le parecieron buenos, y de esos, los que el otro teléfono dio por fallados.
  final vistos = <String, int>{}, perdidos = <String, int>{};
}

void pelear(Peleador p, Peleador q, {required double retardo, required double nivel, required int semilla, required bool primero, required Cuenta k, Habilidad? ha, Habilidad? hb, double? cuerpo, double? cuerpoB, double? combos, bool pateaA = false, bool pateaB = false}) {
  final azar = Random(semilla);
  final ca = CanalLento(retardo, azar), cb = CanalLento(retardo, azar);
  ca.otro = cb;
  cb.otro = ca;
  final a = Combate(mio: p, suyo: q, anfitrion: primero, remoto: true, semilla: semilla * 2 + 1, miHabilidad: ha, suHabilidad: hb, combos: _calle, rafagas: _calle, patadas: _calle, correr: _calle, jaula: _sitio == 'jaula', vacio: _sitio == 'vacio', objetos: _calle && _cajas ? Objetos(semilla) : null);
  final b = Combate(mio: q, suyo: p, anfitrion: !primero, remoto: true, semilla: semilla * 2 + 2, miHabilidad: hb, suHabilidad: ha, combos: _calle, rafagas: _calle, patadas: _calle, correr: _calle, jaula: _sitio == 'jaula', vacio: _sitio == 'vacio', objetos: _calle && _cajas ? Objetos(semilla) : null);
  final ea = Enlace(a, ca), eb = Enlace(b, cb);
  // El nivel -1 es gente; el de la izquierda puede pegar más al cuerpo o tirar más combos.
  final pa = Persona(a, Random(semilla + 5), cuerpo: cuerpo ?? .2, combos: combos ?? .3, patadas: pateaA), pb = Persona(b, Random(semilla + 99), cuerpo: cuerpoB ?? .2, patadas: pateaB);
  final na = Maquina(a, nivel: nivel, quien: a.yo), nb = Maquina(b, nivel: nivel, quien: b.yo);
  final ma = nivel < 0 ? pa.paso : na.paso, mb = nivel < 0 ? pb.paso : nb.paso;
  var t = 0.0;
  while ((a.fase != Fase.fin || b.fase != Fase.fin) && t < 1000) {
    t += 1 / 60;
    for (final (c, e, m, pega) in [(a, ea, ma, p), (b, eb, mb, q)]) {
      m(1 / 60);
      c.paso(1 / 60);
      for (final s in c.sucesos) {
        if (s.tipo == 'toma' && s.aMi) k.toman++;
        if (s.tipo == 'impacto' && s.aMi && s.resultado == Resultado.limpio && s.arma != null) k.conArma++;
        if (s.tipo == 'impacto' && s.aMi && s.resultado == Resultado.limpio && s.golpe == Golpe.lanza) k.cajazos++;
        if (s.tipo == 'herida' && s.aMi) k.cortes++;
        if (s.tipo == 'impacto' && !s.aMi && c.yo.golpe != null) k.vistos[pega.id] = (k.vistos[pega.id] ?? 0) + 1;
      }
      for (final r in c.resultadosPorMandar) {
        final otro = identical(pega, p) ? q : p;
        if (r.resultado == Resultado.falla) k.perdidos[otro.id] = (k.perdidos[otro.id] ?? 0) + 1;
      }
      c.sucesos.clear();
      e.cuadro(1 / 60);
    }
    ca.pasar(1 / 60);
    cb.pasar(1 / 60);
  }
  k
    ..peleas += 1
    ..dura += t
    ..asaltos += a.asalto
    ..fin[a.asalto] = (k.fin[a.asalto] ?? 0) + 1
    ..gana += a.resultado == Final.gana ? 1 : (a.resultado == Final.empate ? .5 : 0)
    ..caen += a.motivo.startsWith('Cayó') ? 1 : 0
    ..nocauts += a.motivo.startsWith('Nocaut') ? 1 : 0
    ..primerAsalto += a.asalto == 1 ? 1 : 0;
  unawaited(ea.cerrar());
  unawaited(eb.cerrar());
}

void main() {
  List<double> lista(String que, String si) => (Platform.environment[que] ?? si).split(',').map(double.parse).toList();
  final n = int.parse(Platform.environment['PELEAS'] ?? '60');
  // QUIENES=ids: solo esos boxeadores.
  final peleadores = Platform.environment['QUIENES'] == null ? todosLosPeleadores : Platform.environment['QUIENES']!.split(',').map(peleadorDe).toList();
  test('parejas', () {
    for (final nivel in lista('ESTILOS', '.7')) {
      for (final ms in lista('REDES', '0,120,250')) {
        final total = {for (final p in peleadores) p.id: 0.0};
        final lineas = <String>[];
        var dura = 0.0, nocauts = 0, primero = 0.0, peleas = 0, caen = 0;
        final fin = <int, int>{};
        for (var i = 0; i < peleadores.length; i++) {
          for (var j = i + 1; j < peleadores.length; j++) {
            final p = peleadores[i], q = peleadores[j], k = Cuenta();
            for (var s = 0; s < n; s++) {
              final antes = k.gana;
              pelear(p, q, retardo: ms / 1000, nivel: nivel, semilla: s * 31 + i * 7 + j, primero: s.isEven, k: k);
              primero += s.isEven ? k.gana - antes : 1 - (k.gana - antes);
            }
            total[p.id] = total[p.id]! + k.gana / n;
            total[q.id] = total[q.id]! + 1 - k.gana / n;
            dura += k.dura;
            nocauts += k.nocauts;
            caen += k.caen;
            k.fin.forEach((a, v) => fin[a] = (fin[a] ?? 0) + v);
            peleas += n;
            String x(Peleador p) => '${p.id} vio ${((k.vistos[p.id] ?? 0) / n).round()}/pelea, al aire allá ${((k.perdidos[p.id] ?? 0) / n).round()}';
            lineas.add('  ${p.id} ${(100 * k.gana / n).round()} % a ${q.id} · ${x(p)} · ${x(q)}');
          }
        }
        // ignore: avoid_print
        print(
          'nivel $nivel, red ${ms.round()} ms: ${total.entries.map((e) => '${e.key} ${(100 * e.value / (peleadores.length - 1)).round()} %').join(', ')}'
          ' · anfitrión ${(100 * primero / peleas).round()} % · ${(dura / peleas).round()} s · nocauts ${(100 * nocauts / peleas).round()} %, al vacío ${(100 * caen / peleas).round()} % · acaban en el asalto ${[for (var a = 1; a <= 6; a++) '$a: ${(100 * (fin[a] ?? 0) / peleas).round()} %'].join(', ')}\n${lineas.join('\n')}',
        );
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  // Lo que vale pelear solo a patadas, desde lejos: cada pareja, con gente, uno pateando y el otro con todo.
  test('patadas', () {
    final quienes = (Platform.environment['QUIENES'] ?? 'joseluis,yovanny').split(',').map(peleadorDe).toList();
    for (final p in quienes) {
      for (final q in quienes) {
        if (identical(p, q)) continue;
        for (final (pa, pb) in const [(false, false), (false, true), (true, false)]) {
          final k = Cuenta();
          for (var s = 0; s < n; s++) {
            pelear(p, q, retardo: .12, nivel: -1, semilla: s * 13 + 5, primero: s.isEven, k: k, pateaA: pa, pateaB: pb);
          }
          // ignore: avoid_print
          print('${p.id}${pa ? ' (solo patadas)' : ''} contra ${q.id}${pb ? ' (solo patadas)' : ''}: gana ${(100 * k.gana / n).round()} % · ${(k.dura / n).round()} s · primer asalto ${(100 * k.primerAsalto / n).round()} % · golpes con arma ${(k.conArma / n).toStringAsFixed(1)}');
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  // Cuánto vale cada manera de pelear y cada habilidad: gente contra gente, cada boxeador contra sí mismo.
  test('maneras', () {
    final [parte, de] = (Platform.environment['PARTE'] ?? '0/1').split('/').map(int.parse).toList();
    var cual = 0;
    void mide(String que, {double? cuerpo, double? cuerpoB, double? combos, Habilidad? ha, Habilidad? hb}) {
      // PARTE=0/3: solo una de cada tres, para correrlas a la vez.
      if (cual++ % de != parte) return;
      final k = Cuenta();
      for (var s = 0; s < n * 2; s++) {
        final p = peleadores[s % peleadores.length];
        pelear(p, p, retardo: .1, nivel: -1, semilla: s * 17 + 3, primero: s ~/ 4 % 2 == 0, k: k, cuerpo: cuerpo, cuerpoB: cuerpoB, combos: combos, ha: ha, hb: hb);
      }
      // ignore: avoid_print
      print('$que: gana ${(100 * k.gana / k.peleas).round()} % · ${(k.dura / k.peleas).round()} s · nocauts ${(100 * k.nocauts / k.peleas).round()} % · al vacío ${(100 * k.caen / k.peleas).round()} % · acaban en el primer asalto ${(100 * k.primerAsalto / k.peleas).round()} % · ${(k.asaltos / k.peleas).toStringAsFixed(1)} asaltos (${[for (var i = 1; i <= asaltos; i++) '$i: ${k.fin[i] ?? 0}'].join(', ')}) · por pelea: agarran ${(k.toman / k.peleas).toStringAsFixed(1)}, golpes con arma ${(k.conArma / k.peleas).toStringAsFixed(1)}, lanzamientos ${(k.cajazos / k.peleas).toStringAsFixed(1)}, heridas ${(k.cortes / k.peleas).toStringAsFixed(1)}');
    }

    mide('todo a la cabeza', cuerpo: 0);
    mide('mitad al cuerpo', cuerpo: .5);
    mide('casi todo al cuerpo', cuerpo: .9);
    mide('solo cuerpo contra solo cabeza', cuerpo: 1, cuerpoB: 0);
    mide('sin combos', combos: 0);
    mide('muchos combos', combos: .7);
    for (final h in Habilidad.values) {
      mide('${h.nombre} contra nadie', ha: h);
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
