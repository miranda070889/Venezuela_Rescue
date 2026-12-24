// Mide el forcejeo de El Vacío: cada cuánto se cae alguien en un solo clinch, y cómo acaban las peleas con la máquina.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/peleadores.dart';

void main() {
  test('un clinch', () {
    final azar = Random(5);
    // De dónde parte el que está más afuera, si el de adentro también gira en contra, y si el de afuera empuja.
    for (final (que, afuera, contra, empuja) in [('en el centro', .5, 0.0, true), ('a medio camino', 1.7, 0.0, true), ('al borde, gira', 2.5, 0.0, true), ('al borde, gira y el otro lo sigue', 2.5, -1.0, true), ('al borde, sin defenderse', 2.5, 0.0, false)]) {
      var cae = 0, caeOtro = 0;
      var movio = 0.0, gasto = 0.0, dura = 0.0;
      const n = 400;
      for (var i = 0; i < n; i++) {
        final c = Combate(mio: peleadores[0], suyo: peleadores[1], vacio: true, correr: true, semilla: i)..cambiarFase(Fase.pelea, 1, 90);
        // La mitad de las veces agarra el de afuera.
        final dentro = i.isEven ? c.yo : c.rival, fuera = i.isEven ? c.rival : c.yo;
        fuera.x = afuera;
        dentro.x = afuera - .8;
        fuera.z = dentro.z = 0;
        for (final b in c.todos) {
          b
            ..energia = 45 + 55 * azar.nextDouble()
            ..cabeza = 40 + 60 * azar.nextDouble()
            ..cuerpo = 40 + 60 * azar.nextDouble();
        }
        for (var t = 0.0; t < .3; t += 1 / 60) {
          c.paso(1 / 60);
        }
        final quien = i % 4 < 2 ? dentro : fuera;
        if (!c.clinchar(quien)) continue;
        final x0 = fuera.x, z0 = fuera.z, e0 = fuera.energia;
        var t = 0.0;
        for (; t < durClinch + 2; t += 1 / 60) {
          final dentroMas = sqrt(dentro.x * dentro.x + dentro.z * dentro.z) > sqrt(fuera.x * fuera.x + fuera.z * fuera.z) + .05;
          final esperan = t < .45;
          dentro.quiereClinch = !esperan;
          fuera.quiereClinch = empuja && !esperan;
          c
            ..mover(fuera, 0, empuja && !esperan ? (dentroMas ? contra : 1) : 0)
            ..mover(dentro, 0, esperan ? 0 : (dentroMas ? 1 : contra));
          c.paso(1 / 60);
          if (t > .6 && c.enClinchCon(quien) == null) break;
        }
        dura += t;
        gasto += e0 - fuera.energia;
        movio += sqrt(pow(fuera.x - x0, 2) + pow(fuera.z - z0, 2));
        if (fuera.cayendo) cae++;
        if (dentro.cayendo) caeOtro++;
      }
      // ignore: avoid_print
      print('$que: cae ${(100 * cae / n).round()} %, tira al otro ${(100 * caeOtro / n).round()} % · se mueve ${(movio / n).toStringAsFixed(2)} m en ${(dura / n).toStringAsFixed(1)} s · gasta ${(gasto / n).round()}');
    }
  });

  // Parado en la orilla, sin hacer nada: la máquina lo tiene que sacar.
  for (final (que, nivel, x) in [('en la orilla', .5, 2.9), ('en la orilla', 1.0, 2.9), ('a un paso de la orilla', .5, 2.4), ('en el centro', .5, .6)]) {
    test('quieto $que, nivel $nivel', () {
      final tardan = <double>[], como = <String, int>{};
      var limpios = 0, empujones = 0, agarres = 0, arriba = 0.0, total = 0.0;
      for (var s = 0; s < 40; s++) {
        final c = Combate(mio: peleadores[s % 2], suyo: peleadores[1 - s % 2], vacio: true, correr: true, combos: true, rafagas: true, patadas: true, objetos: Objetos(s), semilla: s)..cambiarFase(Fase.pelea, 1, 90);
        final m = Maquina(c, nivel: nivel);
        c.yo.x = x;
        c.yo.z = 0;
        c.rival.x = x - 1;
        c.rival.z = 0;
        var t = 0.0;
        for (; t < 300 && c.fase != Fase.fin && !c.yo.cayendo; t += 1 / 60) {
          c.mover(c.yo, 0, 0);
          m.paso(1 / 60);
          c.paso(1 / 60);
          total += 1 / 60;
          arriba += c.distancia < 1.3 ? 1 / 60 : 0;
          for (final x in c.sucesos) {
            if (x.tipo == 'impacto' && x.aMi && x.resultado == Resultado.limpio) x.golpe!.patada ? empujones++ : limpios++;
            if (x.tipo == 'agarra' && x.aMi) agarres++;
          }
          c.sucesos.clear();
        }
        tardan.add(t);
        final k = c.yo.cayendo ? 'cae' : (c.fase == Fase.fin ? c.motivo : 'nada');
        como[k] = (como[k] ?? 0) + 1;
      }
      tardan.sort();
      // ignore: avoid_print
      print('quieto $que, nivel $nivel: $como · tarda ${tardan[4].round()} / ${tardan[20].round()} / ${tardan[35].round()} s · por minuto: puños ${(limpios / total * 60).toStringAsFixed(1)}, patadas ${(empujones / total * 60).toStringAsFixed(1)}, agarres ${(agarres / total * 60).toStringAsFixed(1)} · cerca ${(100 * arriba / total).round()} %');
    });
  }

  for (final nivel in [.7, 1.0]) {
    test('caídas con nivel $nivel', () {
    var clinch = 0, golpe = 0, nocaut = 0, jueces = 0;
    final asaltos = <int, int>{};
    for (var s = 0; s < 60; s++) {
      final c = Combate(mio: peleadores[0], suyo: peleadores[1], vacio: true, correr: true, combos: true, rafagas: true, patadas: true, objetos: Objetos(s), semilla: s)..cambiarFase(Fase.pelea, 1, 90);
      final m = [Maquina(c, nivel: nivel), Maquina(c, nivel: nivel, quien: c.yo)];
      var agarrados = 9.0;
      for (var t = 0.0; t < 900 && c.fase != Fase.fin; t += 1 / 60) {
        for (final x in m) {
          x.paso(1 / 60);
        }
        agarrados = c.enClinchCon(c.yo) != null || c.enClinchCon(c.rival) != null ? 0 : agarrados + 1 / 60;
        c.paso(1 / 60);
        for (final x in c.sucesos) {
          if (x.tipo == 'vacio') agarrados < .1 ? clinch++ : golpe++;
        }
        c.sucesos.clear();
      }
      if (c.motivo.startsWith('Nocaut')) nocaut++;
      if (c.motivo.startsWith('Dec')) jueces++;
      asaltos[c.asalto] = (asaltos[c.asalto] ?? 0) + 1;
    }
    // ignore: avoid_print
    print('máquinas $nivel, 60 peleas: caen en clinch $clinch, por golpe $golpe, nocaut $nocaut, jueces $jueces · asalto en que acaban $asaltos');
  }, timeout: const Timeout(Duration(minutes: 4)));
  }
}
