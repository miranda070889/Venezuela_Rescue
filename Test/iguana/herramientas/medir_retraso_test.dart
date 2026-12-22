/// Mide el retraso que se siente en línea: tres teléfonos simulados (o dos), cada uno con su máquina,
/// y una red con retardo. No pasa ni falla: imprime las cuentas.
///
///   flutter test herramientas/medir_retraso_test.dart
///
/// Variables de entorno: REDES (retardos en ms, con comas), PELEAS, JUGADORES (2 o 3).
///
/// - «se ve salir»: desde que uno tira un golpe hasta que los otros lo ven empezar;
/// - «responde»: desde que al que pega le parece que el golpe llegó hasta que el otro le dice en qué
///   terminó (ahí cambia la vida que ve);
/// - «vida»: cuánto tiempo pasa, en promedio, mostrando una vida del rival distinta de la de verdad.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/conexion.dart';
import 'package:iguana/boxeo/peleadores.dart';

class Mesa {
  Mesa(this.retardo, this.azar);
  final double retardo;
  final Random azar;
  final canales = <Canal>[];
  double ahora = 0;
  int mensajes = 0;

  void pasar(double dt) {
    ahora += dt;
    for (final c in canales) {
      while (c._viaje.isNotEmpty && c._viaje.first.$1 <= ahora) {
        c._llega.add(c._viaje.removeAt(0).$2);
      }
    }
  }
}

class Canal implements CanalBoxeo {
  Canal(this.mesa, this.puesto, {this.conPuesto = true}) {
    mesa.canales.add(this);
  }
  final Mesa mesa;
  final int puesto;
  final bool conPuesto;
  final _llega = StreamController<Mensaje>.broadcast(sync: true);
  final _viaje = <(double, Mensaje)>[];
  double _ultimo = 0;

  void _manda(Mensaje Function(int? de) m) {
    mesa.mensajes++;
    for (final c in mesa.canales) {
      if (identical(c, this)) continue;
      var t = mesa.ahora + mesa.retardo * (.8 + .5 * mesa.azar.nextDouble());
      // De vez en cuando la red se tranca, y todo llega junto.
      if (mesa.retardo > 0 && mesa.azar.nextDouble() < .006) t += mesa.retardo * 3;
      t = max(t, c._ultimo);
      c._ultimo = t;
      c._viaje.add((t, m(conPuesto ? puesto : null)));
    }
  }

  @override
  Stream<Mensaje> get mensajes => _llega.stream;
  @override
  int? get hora => null;
  @override
  void estado(List<int> d) => _manda((de) => MensajeEstado(d, de));
  @override
  void golpe(List<int> d) => _manda((de) => MensajeGolpe(d, de));
  @override
  void resultado(List<int> d) => _manda((de) => MensajeResultado(d, de));
  @override
  Future<void> salir() async {}
}

/// GENTE=1: en vez de la máquina, alguien que se pega al otro y machaca los botones sin parar.
final _gente = Platform.environment['GENTE'] == '1';

void _machaca(Combate c, Random azar) {
  final yo = c.yo;
  if (yo.accion == Accion.caido) return c.empujon(yo);
  if (!c.peleando) return c.mover(yo, 0, 0);
  c.mover(yo, ((.8 - c.distancia) * -4).clamp(-1.0, 1.0), 0);
  if (c.distancia > 1.1 || yo.energia < 8) return;
  const l = [Golpe.jab, Golpe.recto, Golpe.ganchoIzq, Golpe.ganchoDer, Golpe.jab, Golpe.frontal];
  if (azar.nextDouble() < .5) c.lanzar(yo, l[azar.nextInt(l.length)], cuerpo: azar.nextDouble() < .3);
}

class Cuenta {
  final sale = <double>[], responde = <double>[];
  double vida = 0, cruda = 0, pelea = 0, mensajes = 0, segundos = 0;
  /// Golpes que parecieron limpios y lo fueron; que lo parecieron y no; y limpios que no lo parecieron.
  int aciertos = 0, vistos = 0, perdidos = 0;
}

String _r(List<double> l) {
  if (l.isEmpty) return 'nada';
  final o = [...l]..sort();
  int ms(double v) => (v * 1000).round();
  return 'media ${ms(o.reduce((a, b) => a + b) / o.length)} ms, 90 % bajo ${ms(o[(o.length * .9).floor().clamp(0, o.length - 1)])}, peor ${ms(o.last)}';
}

void pelear(int n, double retardo, int semilla, Cuenta k) {
  final mesa = Mesa(retardo, Random(semilla));
  final ps = [peleadores[semilla % peleadores.length], peleadores[(semilla + 1) % peleadores.length], peleadores[(semilla + 2) % peleadores.length]];
  final cs = <Combate>[
    for (var i = 0; i < n; i++)
      if (n == 3)
        Combate(mio: ps[i], suyo: [for (var j = 0; j < 3; j++) if (j != i) ps[j]][0], mas: [[for (var j = 0; j < 3; j++) if (j != i) ps[j]][1]], puesto: i, remoto: true, semilla: semilla * 7 + i, objetos: Objetos(semilla))
      else
        Combate(mio: ps[i], suyo: ps[1 - i], anfitrion: i == 0, remoto: true, semilla: semilla * 7 + i, objetos: Objetos(semilla)),
  ];
  final canales = [for (var i = 0; i < n; i++) Canal(mesa, i, conPuesto: n == 3)];
  final es = [for (var i = 0; i < n; i++) Enlace(cs[i], canales[i])];
  final ms = [for (final c in cs) Maquina(c, quien: c.yo, nivel: .7)];
  final azares = [for (var i = 0; i < n; i++) Random(semilla * 13 + i)];
  // Por golpe (quién, serie): cuándo salió, cuándo le pareció que llegó.
  final salio = <(int, int), double>{}, llego = <(int, int), double>{};
  final ultima = List.filled(n, 0);
  final parecio = <(int, int), bool>{};
  for (var i = 0; i < n; i++) {
    canales[i].mensajes.listen((m) {
      if (m is! MensajeResultado) return;
      final pego = n == 3 ? m.datos[6] - 1 : i;
      if (pego != i) return;
      // Lo que a quien pegó le pareció, contra lo que dijo el otro teléfono.
      final limpio = m.datos[4] == Resultado.limpio.index;
      if (parecio.remove((i, m.datos[1])) ?? false) {
        limpio ? k.aciertos++ : k.vistos++;
      } else if (limpio) {
        k.perdidos++;
      }
      if (m.datos[4] == Resultado.falla.index) return;
      final t = llego.remove((i, m.datos[1]));
      if (t != null) k.responde.add(mesa.ahora - t);
    });
  }
  var t = 0.0;
  while (cs.any((c) => c.fase != Fase.fin) && t < 1000) {
    t += 1 / 60;
    for (var i = 0; i < n; i++) {
      final c = cs[i];
      if (_gente) {
        _machaca(c, azares[i]);
      } else {
        ms[i].paso(1 / 60);
      }
      if (!es[i].listo && c.fase == Fase.presentacion) c.restante = segundosPresentacion;
      c.paso(1 / 60);
      for (final g in c.golpesPorMandar) {
        salio[(i, g.serie)] = mesa.ahora;
      }
      if (c.ultimaLlegada != ultima[i]) {
        ultima[i] = c.ultimaLlegada;
        if (c.llegadas & 1 == 1) llego[(i, ultima[i])] = mesa.ahora;
      }
      for (final s in c.sucesos) {
        final de = s.de;
        if (s.tipo == 'lanza' && de != null && !identical(de, c.yo)) {
          final t0 = salio[(de.puesto, de.serie)];
          if (t0 != null) k.sale.add(mesa.ahora - t0);
        }
        if (s.tipo == 'impacto' && !s.aMi && identical(s.de, c.yo) && s.resultado == Resultado.limpio && c.yo.golpe == s.golpe) parecio[(i, c.yo.serie)] = true;
      }
      c.sucesos.clear();
      es[i].cuadro(1 / 60);
    }
    mesa.pasar(1 / 60);
    if (cs.every((c) => c.fase == Fase.pelea)) {
      k.pelea += 1 / 60;
      for (final c in cs) {
        for (final b in c.otros) {
          final v = cs[b.puesto].yo;
          k.vida += ((b.cabezaVista - v.cabeza).abs() + (b.cuerpoVisto - v.cuerpo).abs()) / 60 / (n * (n - 1));
          k.cruda += ((b.cabeza - v.cabeza).abs() + (b.cuerpo - v.cuerpo).abs()) / 60 / (n * (n - 1));
        }
      }
    }
  }
  k
    ..mensajes += mesa.mensajes / n
    ..segundos += t;
  for (final e in es) {
    unawaited(e.cerrar());
  }
}

void main() {
  final redes = (Platform.environment['REDES'] ?? '0,120,250,400').split(',').map(double.parse).toList();
  final peleas = int.parse(Platform.environment['PELEAS'] ?? '6'), n = int.parse(Platform.environment['JUGADORES'] ?? '3');
  test('retraso', () {
    for (final ms in redes) {
      final k = Cuenta();
      for (var s = 0; s < peleas; s++) {
        pelear(n, ms / 1000, s + 1, k);
      }
      // ignore: avoid_print
      print(
        '$n jugadores, red ${ms.round()} ms\n'
        '  se ve salir: ${_r(k.sale)}\n'
        '  responde:    ${_r(k.responde)}\n'
        '  vida distinta: ${(k.vida / max(1, k.pelea)).toStringAsFixed(2)} puntos en promedio (sin adelantar el daño: ${(k.cruda / max(1, k.pelea)).toStringAsFixed(2)}) · ${(k.mensajes / k.segundos).toStringAsFixed(1)} mensajes por segundo y teléfono\n'
        '  golpes que parecieron limpios: ${k.aciertos} lo fueron, ${k.vistos} no; ${k.perdidos} limpios que no lo parecieron',
      );
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
