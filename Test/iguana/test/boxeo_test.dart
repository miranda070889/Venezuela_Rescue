// El boxeo: reglas, pelea entre dos teléfonos (red en memoria) y pantallas.
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/animacion.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/conexion.dart';
import 'package:iguana/boxeo/pancartas.dart';
import 'package:iguana/boxeo/modalidad.dart';
import 'package:iguana/boxeo/pantalla_boxeo.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/cuerpo.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart' show Escenario;
import 'package:iguana/boxeo/registro.dart';
import 'package:iguana/boxeo/rostro.dart';
import 'package:iguana/boxeo_conexion.dart';
import 'package:iguana/duelo.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda_boxeo.dart';

final jose = peleadores[0], yovanny = peleadores[1], arnaldo = peleadores[2];

void corre(Combate c, double s, [void Function()? f]) {
  for (var t = 0.0; t < s; t += 1 / 60) {
    f?.call();
    c.paso(1 / 60);
    c.sucesos.clear();
  }
}

/// Ya peleando, a [d] metros.
Combate pelea([double d = .85]) {
  final c = Combate(mio: jose, suyo: yovanny);
  corre(c, segundosPresentacion + .1);
  c.yo.x = -d / 2;
  c.rival.x = d / 2;
  return c;
}

void main() {
  group('reglas', () {
    test('las fichas son las pedidas', () {
      expect((jose.nombre, jose.edad, jose.estatura), ('José Luis', jose.edadEl(DateTime.now()), 1.66));
      expect((yovanny.nombre, yovanny.edad, yovanny.estatura), ('Yovanny', yovanny.edadEl(DateTime.now()), 1.85));
      // La edad cambia sola el día del cumpleaños.
      int el(Peleador p, int a, int m, int d) => p.edadEl(DateTime(a, m, d));
      expect((el(jose, 2026, 8, 6), el(jose, 2026, 8, 7)), (36, 37));
      expect((el(arnaldo, 2026, 5, 9), el(arnaldo, 2026, 5, 10)), (43, 44));
      expect((el(yovanny, 2026, 3, 25), el(yovanny, 2026, 3, 26)), (26, 27));
      expect(yovanny.alcance, greaterThan(jose.alcance));
      expect((arnaldo.nombre, arnaldo.edad, arnaldo.estatura), ('Arnaldo', arnaldo.edadEl(DateTime.now()), 1.84));
      // Arnaldo es distinto a los dos: más aguante y contragolpe, menos velocidad.
      for (final p in [jose, yovanny]) {
        expect(arnaldo.aguante, greaterThan(p.aguante));
        expect(arnaldo.contragolpe, greaterThan(p.contragolpe));
        expect(arnaldo.velocidad, lessThan(p.velocidad));
        expect(arnaldo.piernas, lessThan(p.piernas));
      }
      expect({for (final p in peleadores) p.id}, hasLength(peleadores.length));
      expect(peleadorDe('arnaldo'), arnaldo);
      final jesus = peleadorDe('jesusdaniel');
      expect((jesus.nombre, jesus.estatura, jesus.edadEl(DateTime(2026, 12, 19))), ('Jesús Daniel', 1.73, 18));
      final ella = peleadorDe('darianny');
      expect((ella.nombre, ella.estatura, ella.edadEl(DateTime(2026, 12, 19)), ella.mujer), ('Darianny Alexandra', 1.73, 18, true));
      for (final p in peleadores) {
        expect(File('assets/boxeo/piel_${p.id}.webp').existsSync(), isTrue, reason: 'falta hornear la piel de ${p.id}');
      }
      // Con camiseta, su tatuaje va siempre en una pierna.
      for (final l in Lugar.values) {
        expect(deMujer(const Atuendo(4, 2).con(tatuaje: 1, lugar: l.index)).lugar, greaterThanOrEqualTo(Lugar.piernaIzq.index));
      }
    });

    test('las pancartas son de los dos que pelean, y de nadie más', () {
      for (final p in peleadores) {
        for (final q in peleadores) {
          final l = Pancartas.de(p, q);
          expect(l.toSet(), {...p.porras, ...q.porras});
          expect(l, hasLength(l.toSet().length));
          expect(l.length, lessThanOrEqualTo(Pancartas.cuantas));
        }
      }
    });

    test('cada quien le puede ganar a cada quien', () {
      for (final p in peleadores) {
        for (final q in peleadores) {
          if (p == q) continue;
          var golpes = 0;
          final c = Combate(mio: p, suyo: q);
          corre(c, segundosPresentacion + .1);
          while (c.rival.enPie && golpes < 90) {
            c.yo
              ..x = -.35
              ..energia = 100;
            c.rival.x = .35;
            c.lanzar(c.yo, Golpe.ganchoIzq);
            corre(c, .7);
            golpes++;
          }
          expect(golpes, inInclusiveRange(15, 80), reason: '${p.nombre} a ${q.nombre}');
        }
      }
    });

    test('un golpe limpio quita; de lejos no llega', () {
      final c = pelea();
      c.lanzar(c.yo, Golpe.recto);
      corre(c, .7);
      expect(c.rival.cabeza, lessThan(99));
      expect(c.yo.conectados, 1);
      final l = pelea(1.8);
      l.lanzar(l.yo, Golpe.recto);
      corre(l, .7);
      expect(l.rival.cabeza, 100);
    });

    test('al cuerpo quita cuerpo, y el bloqueo de la cabeza no lo tapa', () {
      final c = pelea();
      c.bloquear(c.rival, true);
      c.lanzar(c.yo, Golpe.recto, cuerpo: true);
      corre(c, .7);
      expect(c.rival.cabeza, 100);
      expect(c.rival.cuerpo, lessThan(99));
    });

    test('la guardia tapa lo que se escoge: la cabeza o el cuerpo, no los dos', () {
      double quita({required bool abajo, required bool cuerpo}) {
        final c = pelea(.75);
        c
          ..bloquear(c.rival, true, abajo: abajo)
          ..lanzar(c.yo, Golpe.recto, cuerpo: cuerpo);
        corre(c, .7);
        return c.rival.recibido;
      }

      expect(quita(abajo: true, cuerpo: true), lessThan(quita(abajo: false, cuerpo: true) * .3));
      expect(quita(abajo: false, cuerpo: false), lessThan(quita(abajo: true, cuerpo: false) * .3));
      // Se cambia sin soltar el bloqueo, y cada bloqueo nuevo empieza arriba.
      final c = pelea();
      c.bloquear(c.yo, true);
      expect(c.yo.guardiaBaja, isFalse);
      c.bloquear(c.yo, true, abajo: true);
      c.bloquear(c.yo, true);
      expect(c.yo.guardiaBaja, isTrue);
      c
        ..bloquear(c.yo, false)
        ..bloquear(c.yo, true);
      expect(c.yo.guardiaBaja, isFalse);
    });

    test('con el cuerpo castigado, los combos y el volado tumban más: hasta 12 puntos', () {
      double cae(bool volado, double cuerpo) {
        var n = 0;
        const veces = 1500;
        for (var s = 0; s < veces; s++) {
          final c = Combate(mio: jose, suyo: yovanny, semilla: s)..cambiarFase(Fase.pelea, 1, 90);
          c.yo.x = -.35;
          c.rival
            ..x = .35
            ..cuerpo = cuerpo;
          if (volado) {
            c.lanzar(c.yo, c.yo.suVolado);
          } else {
            for (final g in const [Golpe.jab, Golpe.recto, Golpe.ganchoIzq]) {
              c.yo.encadenar(g, false);
              c.yo
                ..cadenaToca = true
                ..sinGolpear = 0;
            }
            // El golpe que cierra: ya viene con su combo.
            final k = c.yo.combo!;
            c.lanzar(c.yo, Golpe.ganchoIzq);
            c.yo.combo = k;
          }
          corre(c, .6);
          if (!c.rival.enPie) n++;
        }
        return n / veces;
      }

      expect(cae(false, 100), 0);
      expect(cae(false, 1), closeTo(.12, .03));
      expect(cae(true, 100), closeTo(.08, .03));
      expect(cae(true, 1), closeTo(.20, .04));
    });

    test('el overhead abre la frente y el gancho la ceja, 3 % de las veces; sangrar quita 1 % cada 15 s', () {
      (int, int) abre(Golpe g, {bool cuerpo = false, bool tapa = false}) {
        var si = 0, cual = 0;
        for (var s = 0; s < 2000; s++) {
          final c = Combate(mio: jose, suyo: yovanny, semilla: s)..cambiarFase(Fase.pelea, 1, 90);
          c.yo.x = -.35;
          c.rival.x = .35;
          c.bloquear(c.rival, tapa);
          c.lanzar(c.yo, g, cuerpo: cuerpo);
          corre(c, .6);
          if (c.rival.heridas != 0) si++;
          cual |= c.rival.heridas;
        }
        return (si, cual);
      }

      final (f, frente) = abre(Golpe.overhead);
      final (o, ojo) = abre(Golpe.ganchoIzq);
      expect((frente, ojo), (heridaFrente, heridaOjo));
      expect(f, inInclusiveRange(36, 86));
      expect(o, inInclusiveRange(36, 86));
      expect(abre(Golpe.jab).$1, 0);
      expect(abre(Golpe.recto).$1, 0);
      expect(abre(Golpe.ganchoIzq, cuerpo: true).$1, 0);
      expect(abre(Golpe.ganchoIzq, tapa: true).$1, 0);

      for (final (heridas, quita) in const [(0, 0.0), (heridaFrente, 2.0), (heridaFrente | heridaOjo, 4.0)]) {
        final c = pelea(2);
        c.rival.heridas = heridas;
        corre(c, 30);
        expect(100 - c.rival.cabeza, closeTo(quita, .05));
      }
      // Sola, la herida no tumba a nadie, y en el descanso no corre.
      final c = pelea(2);
      c.rival
        ..heridas = 3
        ..cabeza = 1.5;
      corre(c, 60);
      expect((c.rival.cabeza, c.rival.enPie), (1, true));
    });

    test('el volado: con su mano, solo cinco, el que más quita y más cansa', () {
      expect((jose.zurdo, yovanny.zurdo, arnaldo.zurdo), (false, true, false));
      expect(pelea().yo.suVolado, Golpe.voladoDer);
      expect(pelea().rival.suVolado.nombre, 'Volado de izquierda');
      (double, double) con(Golpe g) {
        final c = pelea(.75);
        final e = c.yo.energia;
        expect(c.lanzar(c.yo, g, cuerpo: g.volado), isTrue);
        final gasto = e - c.yo.energia;
        corre(c, .6);
        expect(c.rival.cuerpo, 100, reason: 'el volado siempre va a la cabeza');
        return (100 - c.rival.cabeza, gasto);
      }

      final v = con(Golpe.voladoDer);
      for (final g in Golpe.values.where((g) => !g.volado && g.index <= Golpe.salto.index)) {
        final o = con(g);
        expect(v.$1, greaterThan(o.$1 * 1.8));
        expect(v.$2, greaterThan(o.$2 * 1.5));
      }
      expect((voladosPorPelea, chanceNocaut), (5, .08));
      final c = pelea(2);
      for (var i = 0; i < voladosPorPelea; i++) {
        expect(c.yo.volados, voladosPorPelea - i);
        expect(c.lanzar(c.yo, c.yo.suVolado), isTrue);
        // Cinco segundos hasta el siguiente; los demás golpes sí salen.
        corre(c, 4.8);
        c.yo.energia = 100;
        expect(c.lanzar(c.yo, c.yo.suVolado), isFalse);
        corre(c, .3);
      }
      expect(c.lanzar(c.yo, c.yo.suVolado), isFalse);
      expect(c.yo.volados, 0);
    });

    test('el volado limpio echa al rival unos centímetros hacia atrás, y ahí se queda', () {
      final c = pelea(.75);
      final x = c.rival.x;
      c.lanzar(c.yo, Golpe.voladoDer);
      corre(c, 1.5);
      expect((c.rival.x - x).abs(), inInclusiveRange(.15, .40));
      final quieto = c.rival.x;
      corre(c, .5);
      expect(c.rival.x, closeTo(quieto, .01));
    });

    test('el que cae llega a la lona, en teléfonos rápidos y lentos', () {
      for (final cps in [30, 60, 90, 120]) {
        final c = pelea(), a = Animador(CuerpoBoxeador(yovanny, 1, const Atuendo(1, 1)));
        c.derribar(c.rival);
        for (var i = 0; i < cps * 1.2; i++) {
          a.cuadro(c.rival, c.yo, 1 / cps);
        }
        expect(a.cae, greaterThan(.9), reason: '$cps cuadros por segundo');
      }
    });

    test('el volado limpio noquea cerca del 8 % de las veces; bloqueado, nunca', () {
      var ko = 0;
      const n = 2000;
      for (var i = 0; i < n; i++) {
        final tapado = i >= n - 400;
        final c = Combate(mio: jose, suyo: yovanny, semilla: i)..cambiarFase(Fase.pelea, 2, 90);
        c.yo.x = -.38;
        c.rival.x = .38;
        c.bloquear(c.rival, tapado);
        c.lanzar(c.yo, Golpe.voladoDer);
        corre(c, .6);
        if (tapado) {
          expect(c.rival.enPie, isTrue);
        } else if (c.fase == Fase.fin) {
          ko++;
          expect((c.resultado, c.motivo), (Final.gana, 'Nocaut'));
        }
      }
      expect(ko / (n - 400), closeTo(chanceNocaut, .025));
    });

    test('el recto limpio a la cabeza tumba el 2 % de las veces, con conteo; tapado o al cuerpo, nunca', () {
      expect(chanceRecto, .02);
      (int, int) tira(int n, {bool tapado = false, bool cuerpo = false}) {
        var cae = 0, entra = 0;
        for (var i = 0; i < n; i++) {
          final c = Combate(mio: jose, suyo: yovanny, semilla: i)..cambiarFase(Fase.pelea, 2, 90);
          c.yo.x = -.38;
          c.rival.x = .38;
          c.rival.caidasAsalto = 2;
          c.bloquear(c.rival, tapado);
          c.lanzar(c.yo, Golpe.recto, cuerpo: cuerpo);
          corre(c, .4);
          if (c.yo.conectados > 0) entra++;
          if (!c.rival.enPie) cae++;
          expect(c.fase, Fase.pelea, reason: 'ni en la tercera caída del asalto acaba ahí mismo');
        }
        return (cae, entra);
      }

      final (cae, entra) = tira(4000);
      expect(entra, 4000);
      expect(cae / entra, closeTo(chanceRecto, .008));
      expect(tira(500, tapado: true).$1, 0);
      expect(tira(500, cuerpo: true).$1, 0);
    });

    test('en el primer asalto el volado tumba, pero con conteo: no acaba la pelea', () {
      var cae = 0;
      for (var i = 0; i < 1000; i++) {
        final c = Combate(mio: jose, suyo: yovanny, semilla: i)..cambiarFase(Fase.pelea, 1, 90);
        c.yo.x = -.38;
        c.rival.x = .38;
        c.lanzar(c.yo, Golpe.voladoDer);
        corre(c, .6);
        expect(c.fase, Fase.pelea);
        if (!c.rival.enPie) cae++;
      }
      expect(cae / 1000, closeTo(chanceNocaut, .03));
    });

    test('bien tapado no duele ningún golpe, ni sin aire; por el lado abierto, sí', () {
      for (final g in Golpe.values.where((g) => !g.letal && g.index <= Golpe.salto.index)) {
        for (final cuerpo in [false, if (!g.volado) true]) {
          for (final energia in [100.0, 1.0]) {
            double recibe({required bool abajo}) {
              final c = pelea(.7);
              final (a, d) = g == c.yo.suVolado || !g.volado ? (c.yo, c.rival) : (c.rival, c.yo);
              d.energia = energia;
              c
                ..bloquear(d, true, abajo: abajo)
                ..lanzar(a, g, cuerpo: cuerpo);
              corre(c, .6);
              expect(a.lanzados, 1);
              return d.recibido;
            }

            expect(recibe(abajo: cuerpo), 0, reason: '$g cuerpo $cuerpo');
            expect(recibe(abajo: !cuerpo), greaterThan(0), reason: '$g cuerpo $cuerpo');
          }
        }
      }
    });

    test('el mismo golpe quita un poco más al cuerpo que a la cabeza', () {
      double quita({required bool cuerpo}) {
        final c = pelea(.7);
        c.lanzar(c.yo, Golpe.recto, cuerpo: cuerpo);
        corre(c, .6);
        return c.rival.recibido;
      }

      expect(quita(cuerpo: true) / quita(cuerpo: false), closeTo(1.0, .001));
    });

    test('sosteniendo la esquiva hace sombras para todos lados, y es más difícil tumbarlo', () {
      final c = pelea(1.6), b = c.yo..quiereSombra = true, vistas = <Esquiva>{};
      c.esquivar(b, Esquiva.abajo);
      corre(c, .2);
      expect(b.sombra, isFalse); // Un toque solo no cuenta.
      for (var i = 0; i < 30; i++) {
        corre(c, .25);
        expect(b.accion, Accion.esquiva);
        vistas.add(b.esquiva);
      }
      expect(b.sombra, isTrue);
      expect(vistas, Esquiva.values.toSet());
      expect(b.x, closeTo(pelea(1.6).yo.x, .01)); // No se va del sitio.
      b.cuerpo = 0;
      expect(b.chanceCaer(chanceNocaut), closeTo((chanceNocaut + chancePorCuerpo) * .70, 1e-9));
      // El golpe pedido sale al terminar la esquiva.
      c.lanzar(b, Golpe.jab);
      corre(c, .55);
      expect(b.lanzados, 1);
      b.quiereSombra = false;
      corre(c, 1);
      expect((b.sombra, b.accion), (false, Accion.libre));
      expect(b.chanceCaer(chanceNocaut), closeTo(chanceNocaut + b.flaqueza, 1e-9));
    });

    test('cada esquiva sirve contra lo suyo y deja listo el contragolpe', () {
      Resultado que(Golpe g, Esquiva e, {bool cuerpo = false}) {
        final c = pelea(.70);
        c.rival
          ..accion = Accion.esquiva
          ..esquiva = e
          ..tAccion = .2;
        return c.juzgar(c.yo, c.rival, g, cuerpo);
      }

      expect(que(Golpe.jab, Esquiva.izquierda), Resultado.esquivado);
      expect(que(Golpe.ganchoIzq, Esquiva.izquierda), Resultado.limpio);
      expect(que(Golpe.ganchoIzq, Esquiva.abajo), Resultado.esquivado);
      expect(que(Golpe.upper, Esquiva.abajo), Resultado.limpio);
      expect(que(Golpe.upper, Esquiva.atras), Resultado.esquivado);
      expect(que(Golpe.jab, Esquiva.abajo, cuerpo: true), Resultado.limpio);

      final c = pelea();
      c.lanzar(c.yo, Golpe.jab);
      corre(c, .05);
      c.esquivar(c.rival, Esquiva.izquierda);
      corre(c, .25);
      expect(c.rival.cabeza, 100);
      expect(c.rival.contra, greaterThan(0));
    });

    test('los golpes cansan y la energía vuelve', () {
      final c = pelea(2);
      for (var i = 0; i < 4; i++) {
        c.lanzar(c.yo, Golpe.upper);
        corre(c, .8);
      }
      final e = c.yo.energia;
      expect(e, lessThan(90));
      corre(c, 2);
      expect(c.yo.energia, greaterThan(e + 5));
    });

    test('sin parar de pegar, cada golpe pega menos; respirando, vuelve la fuerza', () {
      final c = pelea();
      final danos = <double>[];
      for (var i = 0; i < 60; i++) {
        final antes = c.rival.recibido;
        c.rival
          ..cabeza = 100
          ..mareo = 0
          ..accion = Accion.libre;
        c.lanzar(c.yo, Golpe.recto);
        // Agotado no pega: se mira hasta ahí.
        if (c.yo.agotado > 0) break;
        corre(c, .7);
        danos.add(c.rival.recibido - antes);
      }
      expect(danos[8], lessThan(danos[1]));
      expect(danos.last, lessThan(danos[1] * .7));
      expect(c.yo.cansado, isTrue);
      expect(c.yo.ritmo, lessThan(c.yo.p.velocidad * .9));
      expect(c.yo.fondo, lessThan(95));
      corre(c, segundosAgotado + 12);
      expect(c.yo.energia, closeTo(c.yo.fondo, .5));
      expect(c.yo.vigor, 1);
    });

    test('en cero de energía no pega: abraza, y tarda en empezar a recuperarse', () {
      final c = pelea(1);
      c.yo.energia = 3;
      expect(c.lanzar(c.yo, Golpe.recto), isTrue);
      corre(c, .7);
      expect((c.yo.energia, c.yo.sinFuerza, c.yo.poder), (0, true, 0));
      final recibido = c.rival.recibido, lanzados = c.yo.lanzados, volados = c.yo.volados;
      for (final g in [Golpe.jab, Golpe.voladoDer]) {
        expect(c.lanzar(c.yo, g), isFalse);
      }
      expect(c.yo.accion, Accion.abrazo);
      corre(c, .6);
      expect(c.yo.agarra, isTrue);
      // El abrazado tampoco pega ni esquiva, ni le pueden pegar al que abraza.
      expect(c.lanzar(c.rival, Golpe.jab), isFalse);
      c.esquivar(c.rival, Esquiva.atras);
      expect(c.rival.accion, Accion.libre);
      expect(c.juzgar(c.rival, c.yo, Golpe.recto, false), Resultado.falla);
      corre(c, durAbrazo + .3);
      expect(c.yo.accion, Accion.libre);
      // A los 2,5 segundos ya empezó a recuperarse.
      expect(segundosAgotado, 2.5);
      expect(c.yo.energia, greaterThan(0));
      corre(c, .4);
      expect(c.distancia, greaterThan(.6));
      expect(c.lanzar(c.rival, Golpe.jab), isTrue);
      expect((c.rival.recibido, c.yo.lanzados, c.yo.volados), (recibido, lanzados, volados));
      corre(c, 1);
      expect(c.yo.energia, greaterThan(3));
      expect(c.lanzar(c.yo, Golpe.jab), isTrue);
    });

    test('la energía rinde según el aguante de cada boxeador', () {
      final golpes = <int>[], gasto = <double>[];
      for (final p in [yovanny, jose, arnaldo]) {
        final c = Combate(mio: p, suyo: p);
        corre(c, segundosPresentacion + .1);
        // Sin parar, a buen ritmo.
        while (c.yo.agotado <= 0 && c.yo.lanzados < 99) {
          c.lanzar(c.yo, c.yo.lanzados.isEven ? Golpe.jab : Golpe.recto);
          if (c.yo.lanzados == 1) gasto.add(100 - c.yo.energia);
          corre(c, .6);
        }
        golpes.add(c.yo.lanzados);
      }
      // ignore: avoid_print
      print('golpes seguidos hasta agotarse: $golpes');
      expect(gasto.first, closeTo(Golpe.jab.gasto * 1.1 / rindeEnergia, .01));
      expect(golpes[1], greaterThanOrEqualTo(golpes[0]));
      expect(golpes[2], greaterThanOrEqualTo(golpes[1]));
      expect(golpes[2], greaterThan(golpes[0]));
    });

    test('el abrazo se puede esquivar, y los golpes del otro no agotan sin fin', () {
      final c = pelea(1.1);
      c.yo.energia = 0;
      corre(c, .05);
      c.lanzar(c.yo, Golpe.jab);
      corre(c, .1);
      c.esquivar(c.rival, Esquiva.izquierda);
      corre(c, .4);
      expect(c.yo.agarra, isFalse);
      expect(c.yo.accion, Accion.libre);
      expect(c.rival.contra, greaterThan(0));
      // Ya recuperándose, un golpe que lo devuelve a cero no lo agota otra vez.
      corre(c, segundosAgotado - .35);
      expect(c.yo.agotado, 0);
      c.yo.energia = 0;
      corre(c, .1);
      expect(c.yo.agotado, 0);
    });

    test('el daño recibido debilita los ataques', () {
      double pega(double cabeza, double cuerpo) {
        final c = pelea();
        c.yo
          ..cabeza = cabeza
          ..cuerpo = cuerpo;
        c.lanzar(c.yo, Golpe.recto);
        corre(c, .8);
        return c.rival.recibido;
      }

      expect(pega(30, 100), lessThan(pega(100, 100)));
      expect(pega(100, 30), lessThan(pega(30, 100)));
      expect(pega(30, 30), lessThan(pega(100, 100) * .72));
    });

    test('la pelea dura: hacen falta muchos golpes buenos para tumbar', () {
      final c = pelea(.72);
      var n = 0;
      while (c.rival.enPie && n < 200) {
        n++;
        c.yo.energia = 100;
        c.rival.mareo = 0;
        c.lanzar(c.yo, Golpe.ganchoIzq);
        corre(c, .8);
        c.rival.accion = c.rival.enPie ? Accion.libre : c.rival.accion;
      }
      expect(n, inInclusiveRange(35, 80));
    });

    test('en cola: el segundo golpe de la combinación sale solo', () {
      final c = pelea();
      c.lanzar(c.yo, Golpe.jab);
      corre(c, .1);
      expect(c.lanzar(c.yo, Golpe.recto), isFalse);
      corre(c, .25);
      expect(c.yo.golpe, Golpe.recto);
    });

    test('nadie se sale del ring ni se mete en el otro', () {
      final c = pelea();
      corre(c, 6, () => c.mover(c.yo, -1, .4));
      expect(c.yo.x.abs(), lessThanOrEqualTo(medioRing));
      expect(c.yo.z.abs(), lessThanOrEqualTo(medioRing));
      corre(c, 8, () => c.mover(c.yo, 1, 0));
      expect(c.distancia, greaterThan(distanciaMinima - .02));
    });

    test('a la lona: se levanta a tiempo, o es nocaut', () {
      final c = pelea();
      c
        ..derribar(c.yo)
        ..yo.sePara = true;
      corre(c, 4, () => c.empujon(c.yo));
      expect(c.yo.enPie, isTrue);
      // Se para con 30 puntos de cabeza y 50 de cuerpo, tuviera lo que tuviera.
      expect((c.yo.cabeza, c.yo.cuerpo), (30.0, 50.0));
      c.derribar(c.yo);
      final reloj = c.restante;
      corre(c, 5);
      expect(c.restante, reloj, reason: 'el reloj se detiene en el conteo');
      corre(c, 7);
      expect((c.fase, c.resultado, c.motivo), (Fase.fin, Final.pierde, 'Nocaut'));
    });

    test('cada caída deja menos chance de pararse, por más que toque', () {
      for (var caida = 1; caida <= 6; caida++) {
        var arriba = 0;
        const n = 1500;
        for (var i = 0; i < n; i++) {
          final c = Combate(mio: jose, suyo: yovanny, semilla: i * 7 + caida)..cambiarFase(Fase.pelea, 1, 90);
          c.yo.caidas = caida - 1;
          c.derribar(c.yo);
          for (var t = 0.0; t < 12 && c.yo.accion == Accion.caido; t += .05) {
            c.empujon(c.yo);
            c.paso(.05);
          }
          if (c.yo.enPie) arriba++;
        }
        expect(arriba / n, closeTo(chancePararse[min(caida, 5) - 1], .04), reason: 'caída $caida');
      }
    });

    test('siempre hay un volado por asalto, aunque se gasten los cinco en el primero', () {
      final c = pelea();
      c.yo.volados = c.rival.volados = 0;
      for (var a = 2; a <= asaltos; a++) {
        c.cambiarFase(Fase.descanso, a - 1, 1);
        expect(c.yo.volados, 0);
        c.cambiarFase(Fase.pelea, a, 90);
        expect((c.yo.volados, c.rival.volados), (1, 1));
        c.yo.volados = c.rival.volados = 0;
      }
      c.yo.volados = 3;
      c
        ..cambiarFase(Fase.descanso, 4, 1)
        ..cambiarFase(Fase.pelea, 5, 90);
      expect(c.yo.volados, 3, reason: 'no se acumulan');
    });

    test('los combos: el último pega más, si antes hubo contacto y van seguidos', () {
      Combo? tira(List<Golpe> l, {double d = .72, double pausa = .45, bool cuerpo = false}) {
        final c = pelea(d);
        for (final g in l) {
          c.rival
            ..accion = Accion.libre
            ..mareo = 0;
          expect(c.lanzar(c.yo, g, cuerpo: cuerpo), isTrue);
          if (identical(g, l.last) && c.yo.lanzados == l.length) break;
          corre(c, pausa);
          c.yo.x = -d / 2;
          c.rival.x = d / 2;
        }
        return c.yo.combo;
      }

      for (final x in Combo.values) {
        expect(tira(x.golpes, cuerpo: x.alCuerpo), x);
        expect(tira(x.golpes, cuerpo: x.alCuerpo, d: 2.5), isNull, reason: 'al aire no vale');
        expect(tira(x.golpes, cuerpo: x.alCuerpo, pausa: 1.4), isNull, reason: 'muy separados');
      }
      expect(tira(const [Golpe.jab, Golpe.recto, Golpe.ganchoDer]), Combo.unoDosTres, reason: 'con cualquier mano');
      expect(tira(Combo.rompecostillas.golpes), isNull, reason: 'ese va al cuerpo');
    });

    test('tres caídas en un asalto: nocaut técnico', () {
      final c = pelea();
      for (var i = 0; i < 3; i++) {
        c.derribar(c.rival);
        corre(c, 5, () => c.empujon(c.rival));
      }
      expect((c.resultado, c.motivo), (Final.gana, 'Nocaut técnico'));
    });

    test('sin nocaut, deciden los golpes', () {
      final c = pelea();
      c.rival.recibido = 30;
      corre(c, asaltos * segundosAsalto + (asaltos - 1) * segundosDescanso + 2);
      expect((c.fase, c.asalto, c.resultado), (Fase.fin, asaltos, Final.gana));
    });

    test('la máquina pelea: contra quien no se defiende, gana; y se le puede ganar', () {
      var gano = 0;
      for (var s = 1; s <= 24; s++) {
        final c = Combate(mio: jose, suyo: yovanny, semilla: s), m = Maquina(c);
        corre(c, 700, () => m.paso(1 / 60));
        expect(c.resultado, Final.pierde);
        // El mismo combate con alguien que se acerca y tira combinaciones.
        final d = Combate(mio: jose, suyo: yovanny, semilla: s), n = Maquina(d);
        var t = 0.0;
        corre(d, 700, () {
          n.paso(1 / 60);
          t += 1 / 60;
          final yo = d.yo;
          if (yo.accion == Accion.caido) return d.empujon(yo);
          final cubre = d.rival.golpe != null && yo.golpe == null;
          d
            ..mover(yo, d.distancia > .74 ? 1 : 0, .2)
            ..bloquear(yo, cubre);
          if (!cubre && yo.golpe == null && yo.energia > 20 && d.distancia < .9) d.lanzar(yo, [Golpe.jab, Golpe.recto, Golpe.ganchoIzq, Golpe.upper][(t * 2).floor() % 4]);
        });
        if (d.resultado == Final.gana) gano++;
      }
      // Antes ganaba casi siempre: la máquina se quedaba descansando para siempre cuando le bajaba el
      // fondo. Ya no se traba, y aun así se le gana (más o menos una de cada siete: con seis peleas no basta).
      expect(gano, greaterThan(0));
    });
  });

  group('habilidades', () {
    Combate con(Habilidad h, {Habilidad? suya, int semilla = 1}) {
      final c = Combate(mio: jose, suyo: yovanny, semilla: semilla, miHabilidad: h, suHabilidad: suya);
      corre(c, segundosPresentacion + .1);
      c.yo.x = -.4;
      c.rival.x = .4;
      return c;
    }

    test('Recuperación: solo en rojo, 70 puntos rápido, queda en verde, y una sola vez', () {
      final c = con(Habilidad.recuperacion);
      c.yo.cabeza = 26;
      expect(c.usarHabilidad(c.yo), isFalse, reason: 'todavía no está en rojo');
      c.yo.cabeza = 20;
      expect(c.usarHabilidad(c.yo), isTrue);
      corre(c, 1.7);
      expect(c.yo.cabeza, closeTo(90, .01));
      expect(c.yo.cuerpo, 100);
      c.yo.cuerpo = 4;
      expect(c.usarHabilidad(c.yo), isFalse, reason: 'ya la usó');

      // Con el cuerpo en rojo cura el cuerpo: con 70 puntos, aun desde muy abajo queda en verde.
      final d = con(Habilidad.recuperacion);
      d.yo.cuerpo = 4;
      d.usarHabilidad(d.yo);
      corre(d, 1.7);
      expect(d.yo.cabeza, 100);
      expect(d.yo.cuerpo, closeTo(74, .01));
      expect(d.yo.cuerpo, greaterThan(vidaVerde));
    });

    test('Resurrección: se para siempre, aunque no le tocara, en cualquier momento del conteo', () {
      for (var s = 1; s < 12; s++) {
        final c = con(Habilidad.resurreccion, semilla: s);
        expect(c.usarHabilidad(c.yo), isFalse, reason: 'de pie no sirve');
        c.derribar(c.yo);
        c.yo.sePara = false;
        corre(c, 3);
        expect(c.usarHabilidad(c.yo), isTrue);
        corre(c, .1);
        expect((c.yo.enPie, c.yo.caidas, c.yo.habilidadLista), (true, 1, false));
        // La segunda vez sigue el conteo de siempre.
        c.derribar(c.yo);
        c.yo.sePara = false;
        expect(c.usarHabilidad(c.yo), isFalse);
        corre(c, 12);
        expect(c.resultado, Final.pierde);
      }
      final tarde = con(Habilidad.resurreccion);
      tarde.derribar(tarde.yo);
      tarde.yo.sePara = false;
      corre(tarde, segundoConteo * 9.1);
      expect((tarde.yo.conteo, tarde.usarHabilidad(tarde.yo)), (9, true));
      corre(tarde, .1);
      expect(tarde.yo.enPie, isTrue);
      final ko = con(Habilidad.resurreccion);
      ko.noquear(ko.yo);
      expect(ko.usarHabilidad(ko.yo), isFalse, reason: 'sin conteo no sirve');
    });

    test('Letal: sin energía, tumba 60 % de las veces si entra, con conteo; tapado o esquivado, nunca', () {
      var tumba = 0;
      const n = 1500;
      for (var s = 0; s < n; s++) {
        final c = con(Habilidad.letal, semilla: s);
        c.yo
          ..energia = 0
          ..agotado = 2;
        c.rival.caidasAsalto = 2;
        expect(c.usarHabilidad(c.yo), isTrue);
        expect((c.yo.golpe!.letal, c.yo.volados), (true, voladosPorPelea));
        corre(c, .9);
        expect(c.rival.accion, isNot(Accion.ko));
        if (c.rival.accion == Accion.caido) tumba++;
        expect(c.usarHabilidad(c.yo), isFalse);
        expect(c.lanzar(c.yo, Golpe.letalDer), isFalse);
      }
      expect(tumba / n, closeTo(chanceLetal, .035));
      for (var s = 0; s < 60; s++) {
        for (final abajo in [true, false]) {
          final c = con(Habilidad.letal, semilla: s);
          c.usarHabilidad(c.yo);
          corre(c, .9, () => c.bloquear(c.rival, true, abajo: abajo));
          expect(c.rival.enPie, isTrue);
        }
        for (final e in Esquiva.values) {
          final c = con(Habilidad.letal, semilla: s);
          c.usarHabilidad(c.yo);
          corre(c, .26);
          c.esquivar(c.rival, e);
          corre(c, .6);
          expect((c.rival.cabeza, c.rival.enPie), (100, true));
        }
      }
    });

    test('Energizer: la energía y su tope vuelven a 100, y después se gastan como siempre', () {
      final c = con(Habilidad.energizer);
      c.yo
        ..fondo = 45
        ..energia = 0
        ..agotado = 2;
      expect(c.usarHabilidad(c.yo), isTrue);
      expect((c.yo.fondo, c.yo.energia, c.yo.sinFuerza), (100, 100, false));
      expect(c.lanzar(c.yo, Golpe.recto), isTrue);
      expect(c.yo.energia, lessThan(100));
      expect(c.yo.fondo, lessThan(100));
    });

    test('sin usarla, la pelea es la misma de siempre', () {
      String pelea(Habilidad? h) {
        final c = Combate(mio: jose, suyo: yovanny, semilla: 9, miHabilidad: h), m = Maquina(c);
        corre(c, 120, () => m.paso(1 / 60));
        return '${c.yo.cabeza} ${c.yo.cuerpo} ${c.yo.caidas} ${c.rival.energia}';
      }

      for (final h in Habilidad.values) {
        expect(pelea(h), pelea(null));
      }
    });
  });

  group('en línea', () {
    /// Dos teléfonos que se encuentran.
    Future<(Combate, Enlace, Combate, Enlace)> dos() async {
      final s = ServidorLocal();
      final ca = ConexionDuelo(RedLocal(s, 'a'), nombre: 'Ana'), cb = ConexionDuelo(RedLocal(s, 'b'), nombre: 'Beto');
      final fa = ca.buscar(modalidad: Modalidad.calle, peleador: 'joseluis');
      await Future<void>.delayed(Duration.zero);
      final eb = (await cb.buscar(modalidad: Modalidad.calle, peleador: 'yovanny'))!, ea = (await fa)!;
      expect((ea.nombre, ea.peleador, ea.anfitrion), ('Beto', 'yovanny', true));
      expect((eb.nombre, eb.peleador, eb.anfitrion), ('Ana', 'joseluis', false));
      final a = Combate(mio: jose, suyo: peleadorDe(ea.peleador), anfitrion: true, remoto: true, semilla: 3);
      final b = Combate(mio: yovanny, suyo: peleadorDe(eb.peleador), anfitrion: false, remoto: true);
      return (a, Enlace(a, ea.canal), b, Enlace(b, eb.canal));
    }

    Future<void> juntos(Combate a, Enlace ea, Combate b, Enlace eb, double s, [void Function()? f]) async {
      for (var t = 0.0; t < s; t += 1 / 60) {
        f?.call();
        a.paso(1 / 60);
        ea.cuadro(1 / 60);
        b.paso(1 / 60);
        eb.cuadro(1 / 60);
        a.sucesos.clear();
        b.sucesos.clear();
        await Future<void>.delayed(Duration.zero);
      }
    }

    test('las sombras se ven en el otro teléfono', () async {
      final (a, ea, b, eb) = await dos();
      await juntos(a, ea, b, eb, segundosPresentacion + 1.4);
      a.yo.quiereSombra = true;
      final antes = b.rival.esquivas;
      await juntos(a, ea, b, eb, 3);
      expect((b.rival.sombra, b.rival.accion), (true, Accion.esquiva));
      expect(b.rival.esquivas - antes, greaterThan(3));
      // Cada esquiva empieza de nuevo, no se queda pegada.
      expect(b.rival.tAccion, lessThan(durEsquiva + .1));
    });

    test('se ven igual, se pegan y acaban con el mismo resultado', () async {
      final (a, ea, b, eb) = await dos();
      await juntos(a, ea, b, eb, segundosPresentacion + 1.4);
      expect((a.fase, b.fase), (Fase.pelea, Fase.pelea));
      await juntos(a, ea, b, eb, 2, () {
        a.mover(a.yo, a.distancia > .8 ? 1 : 0, 0);
        b.mover(b.yo, 0, 0);
      });
      expect(a.distancia, closeTo(b.distancia, .06));
      expect(b.rival.x, closeTo(a.yo.x, .06));

      // Un golpe limpio le quita al otro en los dos teléfonos.
      a.lanzar(a.yo, Golpe.recto);
      await juntos(a, ea, b, eb, 1);
      expect(b.yo.cabeza, lessThan(98.5));
      expect(a.rival.cabeza, closeTo(b.yo.cabeza, .1));
      expect(a.yo.conectados, 1);

      // Bloqueado.
      final antes = b.yo.cabeza;
      await juntos(a, ea, b, eb, 1, () {
        b.bloquear(b.yo, true);
        if (a.yo.golpe == null && a.yo.lanzados < 2) a.lanzar(a.yo, Golpe.jab);
      });
      expect(b.yo.cabeza, antes);
      expect(b.yo.accion, Accion.bloqueo);
      expect(a.rival.accion, Accion.bloqueo);

      // La guardia baja y las heridas se ven en el otro teléfono.
      b.yo.heridas = heridaOjo;
      await juntos(a, ea, b, eb, .5, () => b.bloquear(b.yo, true, abajo: true));
      expect((a.rival.guardiaBaja, a.rival.heridas, a.yo.heridas), (true, heridaOjo, 0));

      // Nocaut.
      b
        ..bloquear(b.yo, false)
        ..derribar(b.yo);
      await juntos(a, ea, b, eb, 13);
      expect((a.resultado, a.motivo), (Final.gana, 'Nocaut'));
      expect((b.resultado, b.motivo), (Final.pierde, 'Nocaut'));
      await ea.cerrar();
      await eb.cerrar();
    });

    test('el volado viaja, noquea en los dos teléfonos y no hay más de cinco', () async {
      final (a, ea, b, eb) = await dos();
      await juntos(a, ea, b, eb, segundosPresentacion + 1.4);
      b.lanzar(b.yo, b.yo.suVolado);
      await juntos(a, ea, b, eb, .3);
      expect(a.rival.golpe, Golpe.voladoIzq);
      expect((b.yo.volados, a.rival.volados), (4, 4));
      // Uno de más, de un teléfono tramposo, no cuenta.
      a.rival
        ..golpe = null
        ..volados = 0;
      a.golpeDelRival(99, Golpe.voladoIzq, false, 1);
      expect(a.rival.golpe, isNull);
      await juntos(a, ea, b, eb, 1);
      b.noquear(b.yo);
      await juntos(a, ea, b, eb, 1);
      expect((a.resultado, a.motivo), (Final.gana, 'Nocaut'));
      expect((b.resultado, b.motivo), (Final.pierde, 'Nocaut'));
      await ea.cerrar();
      await eb.cerrar();
    });

    test('nadie tiene ventaja por la hora de su teléfono, y los golpes pegados no se pierden', () {
      final c = Combate(mio: jose, suyo: jose, remoto: true)..cambiarFase(Fase.pelea, 1, 90);
      c.yo.x = -.35;
      c.rival.x = .35;
      c.golpeDelRival(1, Golpe.jab, false, 1);
      expect(c.rival.tGolpe, 0, reason: 'siempre se ve venir completo');
      corre(c, .05);
      c.golpeDelRival(2, Golpe.recto, false, 1);
      corre(c, .5);
      expect([for (final r in c.resultadosPorMandar) (r.serie, r.resultado)], [(1, Resultado.limpio), (2, Resultado.limpio)]);
    });

    test('si el golpe alcanza lo dice quien lo tira, aunque aquí se vea más lejos', () {
      for (final (alcanzo, resultado) in [(true, Resultado.limpio), (false, Resultado.falla)]) {
        final c = Combate(mio: yovanny, suyo: jose, anfitrion: false, remoto: true)..cambiarFase(Fase.pelea, 1, 90);
        c.yo.x = alcanzo ? .6 : .4;
        c.rival.x = alcanzo ? -.6 : -.4;
        c.llegadasDelRival(0, 0);
        c.golpeDelRival(1, Golpe.recto, false, 1);
        corre(c, .25);
        expect(c.resultadosPorMandar, isEmpty, reason: 'espera a saber');
        c.llegadasDelRival(1, alcanzo ? 1 : 0);
        corre(c, .1);
        expect(c.resultadosPorMandar.single.resultado, resultado);
      }
      // Ni diciéndolo se puede pegar de una punta a la otra del ring.
      final c = Combate(mio: yovanny, suyo: jose, remoto: true)..cambiarFase(Fase.pelea, 1, 90);
      c.yo.x = -2;
      c.rival.x = 2;
      c
        ..llegadasDelRival(1, 1)
        ..golpeDelRival(1, Golpe.recto, false, 1);
      corre(c, .5);
      expect(c.resultadosPorMandar.single.resultado, Resultado.falla);
    });

    test('la habilidad viaja: el otro la ve, y el Letal pega una sola vez', () async {
      final (a, ea, b, eb) = await dos();
      a.yo.habilidad = b.rival.habilidad = Habilidad.letal;
      b.yo.habilidad = a.rival.habilidad = Habilidad.energizer;
      await juntos(a, ea, b, eb, segundosPresentacion + 1.4);
      await juntos(a, ea, b, eb, 1.5, () => a.mover(a.yo, a.distancia > .8 ? 1 : 0, 0));
      a.mover(a.yo, 0, 0);
      b.usarHabilidad(b.yo);
      a.usarHabilidad(a.yo);
      await juntos(a, ea, b, eb, .2);
      expect((a.rival.habilidadLista, b.rival.habilidadLista, b.rival.golpe), (false, false, Golpe.letalDer));
      await juntos(a, ea, b, eb, 1);
      expect(b.yo.cabeza, lessThan(99));
      // Un segundo Letal, de un teléfono tramposo, no cuenta.
      b.rival.golpe = null;
      b.golpeDelRival(99, Golpe.letalDer, false, 1);
      expect(b.rival.golpe, isNull);
      await ea.cerrar();
      await eb.cerrar();
    });

    test('el apodo y el récord llegan al otro teléfono, limpios', () async {
      final s = ServidorLocal();
      final ca = ConexionDuelo(RedLocal(s, 'a'), nombre: 'Ana'), cb = ConexionDuelo(RedLocal(s, 'b'), nombre: 'Beto');
      final fa = ca.buscar(modalidad: Modalidad.calle, peleador: 'joseluis', apodo: 'Manos de acero', marca: const Marca(12, 3));
      await Future<void>.delayed(Duration.zero);
      final eb = (await cb.buscar(modalidad: Modalidad.calle, peleador: 'arnaldo', apodo: 'Pecho "frío" larguísimo'))!, ea = (await fa)!;
      expect((eb.apodo, eb.marca?.codigo), ('Manos de acero', '12-3'));
      expect((ea.apodo, ea.marca), ('Pecho frío larg', null));
      expect(conApodo('José Luis', eb.apodo), 'José Luis "Manos de acero"');
      expect(Marca.leer('muchas'), isNull);
      await ea.canal.salir();
      await eb.canal.salir();
    });

    test('el agotado y su abrazo se ven en los dos teléfonos', () async {
      final (a, ea, b, eb) = await dos();
      await juntos(a, ea, b, eb, segundosPresentacion + .4);
      await juntos(a, ea, b, eb, 1.2, () => a.mover(a.yo, a.distancia > .9 ? 1 : 0, 0));
      a
        ..mover(a.yo, 0, 0)
        ..yo.energia = 0;
      await juntos(a, ea, b, eb, .3);
      expect(b.rival.agotado, greaterThan(1.8));
      a.lanzar(a.yo, Golpe.jab);
      await juntos(a, ea, b, eb, .9);
      expect((a.yo.agarra, b.rival.agarra), (true, true));
      expect(b.lanzar(b.yo, Golpe.recto), isFalse);
      await juntos(a, ea, b, eb, durAbrazo + .6);
      expect((a.yo.accion, b.rival.accion), (Accion.libre, Accion.libre));
      expect(b.lanzar(b.yo, Golpe.recto), isTrue);
      await ea.cerrar();
      await eb.cerrar();
    });

    test('la decisión es la misma en los dos', () async {
      final (a, ea, b, eb) = await dos();
      await juntos(a, ea, b, eb, segundosPresentacion + 1.4);
      a.yo.recibido = 40;
      a
        ..asalto = asaltos
        ..restante = .3;
      await juntos(a, ea, b, eb, 1);
      expect((a.resultado, b.resultado), (Final.pierde, Final.gana));
      expect(b.motivo, 'Decisión de los jueces');
    });

    test('si el rival se va, la pelea termina; y se puede dejar de buscar', () async {
      final (a, ea, b, eb) = await dos();
      await juntos(a, ea, b, eb, 1);
      await eb.cerrar();
      await Future<void>.delayed(Duration.zero);
      expect((a.resultado, a.motivo), (Final.gana, 'Tu rival se retiró'));

      final s = ServidorLocal(), c = ConexionDuelo(RedLocal(s, 'x'), nombre: 'X');
      final f = c.buscar(modalidad: Modalidad.calle, peleador: 'joseluis');
      await Future<void>.delayed(Duration.zero);
      expect(s.salas, hasLength(1));
      await c.cancelar();
      expect(await f, isNull);
      expect(s.salas, isEmpty);
    });

    test('un rival que deja de dar señales pierde', () async {
      final (a, ea, b, eb) = await dos();
      await juntos(a, ea, b, eb, 1);
      corre(a, 11, () => ea.cuadro(1 / 60));
      expect((a.resultado, a.motivo), (Final.gana, 'Tu rival perdió la conexión'));
    });
  });

  group('ropa', () {
    test('nunca los mismos guantes, y los dos teléfonos llegan a lo mismo', () {
      for (var g = 0; g < guantes.length; g++) {
        for (var s = 0; s < 40; s++) {
          final (a, b) = Atuendo.distintos(Atuendo(1, g), Atuendo(3, g), s);
          expect(a, Atuendo(1, g));
          expect(b.guante, isNot(g));
          expect(b.guante, inInclusiveRange(0, guantes.length - 1));
          expect(b.pantalon, 3);
          expect(Atuendo.distintos(Atuendo(1, g), Atuendo(3, g), s).$2, b);
        }
      }
      expect(Atuendo.distintos(const Atuendo(1, 2), const Atuendo(3, 4), 9), (const Atuendo(1, 2), const Atuendo(3, 4)));
    });

    test('lo que llega de la red se revisa', () {
      const si = Atuendo(1, 1);
      expect(Atuendo.leer(const Atuendo(5, 3).codigo, si), const Atuendo(5, 3));
      for (final malo in ['', 'x', '5', '999.2.1', '-3.-1', 'a.b']) {
        expect(Atuendo.leer(malo, si), si);
      }
      expect(Atuendo.leer('999.2', si), const Atuendo(1, 2));
    });

    test('los accesorios viajan completos, y lo de una versión vieja se entiende', () {
      const todo = Atuendo(16, 3, diseno: 4, tatuaje: 2, lugar: 2, vendas: 9, zapato: 3, colorZapato: 5, medias: 7);
      const si = Atuendo(1, 1, tatuaje: 3, vendas: 15);
      expect(Atuendo.leer(todo.codigo, si), todo);
      expect(todo.venda(vendaBrazoI) && todo.venda(vendaPiernaD) && !todo.venda(vendaBrazoD), isTrue);
      // En la pelea, lo del costado que no se ve pasa al que sí; lo demás queda igual.
      const uno = Atuendo(1, 1, tatuaje: 3, vendas: vendaBrazoI | vendaPiernaD);
      expect(uno.deLado(false), const Atuendo(1, 1, tatuaje: 3, lugar: 1, vendas: vendaBrazoD | vendaPiernaD));
      expect(uno.deLado(true), const Atuendo(1, 1, tatuaje: 3, vendas: vendaBrazoI | vendaPiernaI));
      expect((si.deLado(false).vendas, todo.deLado(true).donde), (15, Lugar.espalda));
      expect(todo.tatuado(Lugar.espalda) && !todo.tatuado(Lugar.pecho), isTrue);
      expect(todo.colorMedia, isNull);
      // Solo short y guantes: lo demás se queda como estaba.
      expect(Atuendo.leer('5.3', si), si.con(pantalon: 5, guante: 3));
      // Lo que no existe no se pone.
      expect(Atuendo.leer('5.3.99.99.99.99.99.99.99', si), si.con(pantalon: 5, guante: 3));
      final azar = Random(4);
      for (var i = 0; i < 200; i++) {
        final a = Atuendo.alAzar(azar);
        expect(Atuendo.leer(a.codigo, si), a);
      }
    });

    test('los guantes nuevos y el cabezal viajan al final, y una versión vieja se entiende', () {
      const si = Atuendo(1, 1), todo = Atuendo(16, 3, diseno: 4, medias: 7, tipoGuante: 2, cabezal: 3, colorCabezal: 5);
      expect(Atuendo.leer(todo.codigo, si), todo);
      // Los nueve números de antes: sin cabezal y con guantes de boxeo.
      expect(Atuendo.leer('16.3.4.0.0.0.0.0.7', si), todo.con(tipoGuante: 0, cabezal: 0, colorCabezal: si.colorCabezal));
      expect(todo.codigo, startsWith('16.3.4.0.0.0.0.0.7.'));
      // Lo que no existe no se pone.
      expect(Atuendo.leer('16.3.4.0.0.0.0.0.7.99.99.99', si), Atuendo.leer('16.3.4.0.0.0.0.0.7', si));
    });

    test('el cabezal y los guantes solo adornan: ponerlos y quitarlos deja el cuerpo igual', () {
      for (final (n, p) in peleadores.indexed) {
        final b = CuerpoBoxeador(p, n % 2, const Atuendo(0, 0)), malla = b.viva.malla;
        final antes = [...malla.pos], brazos = [...b.brazos.pos];
        expect((b.accesorios, b.accesoriosBrazos), (null, null));
        int visibles() => [for (var i = 0; i < malla.vertices; i++) if (malla.marco[i] == mSangre && malla.pos[i * 3 + 2] != 0) i].length;
        b.sangrar(heridaFrente | heridaOjo);
        final sangre = visibles();
        b.sangrar(0);
        for (final t in TipoGuante.values) {
          for (var k = 0; k < cabezales.length; k++) {
            b.vestir(Atuendo(0, 0, tipoGuante: t.index, cabezal: k));
            expect(b.accesoriosBrazos == null, t == TipoGuante.boxeo);
            expect(b.accesorios?.vertices ?? 0, lessThan(4200), reason: 'tiene que ser barato');
            for (final m in [b.accesorios, b.accesoriosBrazos].nonNulls) {
              expect(m.pos.every((x) => x.isFinite) && m.nor.every((x) => x.isFinite), isTrue);
            }
            b.sangrar(heridaFrente | heridaOjo);
            expect(visibles(), sangre, reason: 'sangra igual');
            b.sangrar(0);
          }
        }
        b.vestir(const Atuendo(0, 0));
        expect(malla.pos, antes);
        expect(b.brazos.pos, brazos);
      }
      // La pelea no sabe nada de la ropa.
      for (final f in ['combate', 'maquina']) {
        final archivo = File('lib/boxeo/$f.dart');
        if (archivo.existsSync()) expect(archivo.readAsStringSync(), isNot(contains('cabezal')));
      }
    });

    test('el golpe que cierra un combo avisa de su poder al llegar; los demás, no', () {
      expect(asaltos, 6);
      final c = Combate(mio: peleadores[0], suyo: peleadores[1]);
      while (c.fase != Fase.pelea) {
        c.paso(1 / 60);
      }
      c.yo.x = -.38;
      c.rival.x = .38;
      final vistos = <Combo?>[];
      for (final g in Combo.unoDosTres.golpes) {
        c.lanzar(c.yo, g);
        for (var t = 0.0; t < g.total + .02; t += 1 / 60) {
          c.paso(1 / 60);
          c.rival
            ..accion = Accion.libre
            ..cabeza = 100;
        }
        vistos.addAll([for (final s in c.sucesos) if (s.tipo == 'impacto') s.combo]);
        c.sucesos.clear();
      }
      expect(vistos, [null, null, Combo.unoDosTres]);
    });

    test('en línea viaja y la semilla es la misma', () async {
      final s = ServidorLocal();
      final ca = ConexionDuelo(RedLocal(s, 'a'), nombre: 'Ana'), cb = ConexionDuelo(RedLocal(s, 'b'), nombre: 'Beto');
      final fa = ca.buscar(modalidad: Modalidad.calle, peleador: 'joseluis', atuendo: '2.5');
      await Future<void>.delayed(Duration.zero);
      final eb = (await cb.buscar(modalidad: Modalidad.calle, peleador: 'yovanny', atuendo: '7.5'))!, ea = (await fa)!;
      expect((ea.atuendo, eb.atuendo), ('7.5', '2.5'));
      expect(ea.semilla, eb.semilla);
      await ea.canal.salir();
      await eb.canal.salir();
    });
  });

  group('cuerpo', () {
    test('el más bajo se mueve más rápido, y hacia atrás se puede huir', () {
      double corrido(Peleador p, double adelante) {
        final c = Combate(mio: p, suyo: jose)..cambiarFase(Fase.pelea, 1, 90);
        c.yo.x = 0;
        c.rival.x = 2;
        final x = c.yo.x;
        for (var t = 0.0; t < .5; t += 1 / 60) {
          c
            ..mover(c.yo, adelante, 0)
            ..paso(1 / 60);
        }
        return (c.yo.x - x).abs();
      }

      expect(corrido(jose, -1), greaterThan(corrido(yovanny, -1) * 1.1));
      expect(corrido(yovanny, -1), greaterThan(.9));
    });

    test('los ojos quedan abiertos al pelear y después de levantarse', () {
      for (final p in peleadores) {
        final c = Combate(mio: p, suyo: jose);
        final a = Animador(CuerpoBoxeador(p, 0, const Atuendo(0, 0)));
        double cerrados(double s) {
          var n = 0, total = 0;
          for (var t = 0.0; t < s; t += 1 / 60) {
            a.cuadro(c.yo, c.rival, 1 / 60);
            total++;
            if (a.q.gesto == Gesto.parpadeo) n++;
          }
          return n / total;
        }

        expect(cerrados(8), lessThan(.12));
        c.yo.accion = Accion.caido;
        cerrados(2);
        c.yo.accion = Accion.libre;
        cerrados(2);
        expect(cerrados(8), lessThan(.12));
        expect(a.q.gesto, isNot(Gesto.dolor));
      }
    });

    test('las heridas van pegadas a la cara, y solo cuando las hay', () {
      for (final (n, p) in peleadores.indexed) {
        final b = CuerpoBoxeador(p, n % 2, const Atuendo(0, 0)), m = esqueleto(b, Postura()..x = 2), malla = b.viva.malla;
        expect(m[mSangre].o.x, m[mCabeza].o.x);
        int visibles() => [for (var i = 0; i < malla.vertices; i++) if (malla.marco[i] == mSangre && malla.pos[i * 3 + 2] != 0) i].length;
        expect(visibles(), 0);
        b.sangrar(heridaFrente);
        final una = visibles();
        expect(una, greaterThan(0));
        b.sangrar(heridaFrente | heridaOjo);
        expect(visibles(), una * 2);
      }
    });

    test('el castigo se marca donde pega, y la cara responde', () {
      final c = Combate(mio: jose, suyo: yovanny)..cambiarFase(Fase.pelea, 1, 90);
      c.yo.x = -.38;
      c.rival.x = .38;
      c.paso(1 / 60);
      c.lanzar(c.yo, Golpe.ganchoIzq);
      final a = Animador(CuerpoBoxeador(yovanny, 1, const Atuendo(1, 1)));
      var boca = 0.0;
      for (var t = 0.0; t < .5; t += 1 / 60) {
        c.paso(1 / 60);
        a.cuadro(c.rival, c.yo, 1 / 60);
        if (a.q.muecas[Mueca.boca.index] > boca) boca = a.q.muecas[Mueca.boca.index];
      }
      expect(c.rival.marcas[0], greaterThan(0), reason: 'la izquierda le cae en su lado derecho');
      expect(c.rival.marcas[1], 0);
      expect(boca, greaterThan(.15));
    });
  });

  testWidgets('escoger, practicar, pelear y volver', (t) async {
    t.view
      ..physicalSize = const Size(1600, 720)
      ..devicePixelRatio = 2;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'boxeo_ganadas': 7, 'boxeo_perdidas': 1});
    final llave = GlobalKey<PantallaBoxeoState>();
    await t.pumpWidget(MaterialApp(home: PantallaBoxeo(key: llave, modalidad: Modalidad.calle, sonido: false)));
    Future<void> hasta(Finder f) async {
      for (var i = 0; i < 100 && f.evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await t.pump(const Duration(milliseconds: 16));
      }
      expect(f, findsOneWidget);
    }

    // Uno solo en pantalla, y ese es el escogido.
    expect(find.text('José Luis'), findsOneWidget);
    expect(find.text('Yovanny'), findsNothing);
    // Sin internet, 1 vs 1 y 1 vs 2 lo dicen.
    expect(find.text('Sin conexión'), findsNWidgets(2));
    await irA(t, 'yovanny');
    // Tocarlo acerca el rostro (se van los datos), y otra vez lo aleja.
    final datos = find.descendant(of: find.byKey(const Key('boxeador_yovanny')), matching: find.text('Aguante'));
    expect(datos, findsOneWidget);
    await t.tap(find.byKey(const Key('boxeador_yovanny')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(datos, findsNothing);
    await t.tap(find.byKey(const Key('boxeador_yovanny')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(datos, findsOneWidget);
    await verGrupo(t, 0);
    await t.tap(find.byKey(const Key('short_5')));
    await t.pump();
    await verGrupo(t, 1);
    await t.pump();
    await t.tap(find.byKey(const Key('guante_3')));
    await t.pump();
    // El apodo: quince letras a lo sumo, y queda guardado.
    await t.pump();
    expect(find.text('Récord: 7 victorias · 1 derrota'), findsOneWidget);
    await t.tap(find.byKey(const Key('apodo')));
    await t.pump(const Duration(milliseconds: 400));
    await t.enterText(find.byKey(const Key('apodo_texto')), 'Brazos de águila');
    await t.tap(find.byKey(const Key('apodo_listo')));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('"Brazos de águil"'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('boxeo_apodo'), 'Brazos de águil');
    await t.tap(find.byKey(const Key('boxeo_practicar')));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byKey(const Key('practica_1v1')));
    await hasta(find.byKey(const Key('golpe_jab')));
    final c = llave.currentState!.combate!;
    expect(c.yo.p.id, 'yovanny');
    expect(c.rival.p.id, isNot('yovanny'));
    final (mia, suya) = llave.currentState!.ropas;
    expect(mia, const Atuendo(5, 3).deCalle, reason: 'en la calle no hay guantes de boxeo');
    expect(suya.guante, isNot(3));
    Future<void> pasa(double s) async {
      for (var i = 0.0; i < s; i += .05) {
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    await pasa(1);
    expect(find.descendant(of: find.byKey(const Key('presenta_yo')), matching: find.text('"Brazos de águil"')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('presenta_yo')), matching: find.text('Récord: 7 victorias · 1 derrota')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('presenta_rival')), matching: find.textContaining('Récord')), findsNothing, reason: 'la máquina no tiene récord');
    await pasa(segundosPresentacion);
    expect(c.fase, Fase.pelea);
    // La máquina pega cuando quiere: que no interrumpa justo el golpe que se prueba.
    void libre() {
      // Ni un volado con suerte, de cualquiera de los dos, que acabe la pelea antes de tiempo.
      c.rival
        ..golpe = null
        ..intocable = 99;
      c.yo
        ..intocable = 99
        ..golpe = null
        ..accion = Accion.libre;
    }

    // La palanca mueve y los botones pegan, a la vez.
    libre();
    c.yo.x = -1;
    c.rival.x = 1.5;
    final x = c.yo.x;
    final dedo = await t.startGesture(t.getBottomLeft(find.byKey(const Key('palanca'))) + const Offset(110, -100));
    await dedo.moveBy(const Offset(60, 0));
    await pasa(.4);
    expect(c.yo.x, greaterThan(x + .1));
    libre();
    await t.tap(find.byKey(const Key('golpe_jab')));
    expect(c.yo.golpe, Golpe.jab);
    await pasa(.6);
    libre();
    await t.tap(find.byKey(const Key('golpe_volado')));
    expect(c.yo.golpe, Golpe.voladoIzq, reason: 'Yovanny es zurdo');
    expect(c.yo.volados, 4);
    await pasa(.2);
    expect(find.text('VOLADO ×4'), findsOneWidget);
    // Apagado unos segundos, sin decir cuántos.
    await pasa(1);
    libre();
    await t.tap(find.byKey(const Key('golpe_volado')));
    expect((c.yo.golpe, c.yo.volados), (null, 4));
    // Se apunta con los dos botones de encima de la palanca; la palanca solo mueve, vaya para donde vaya.
    for (final (mueve, toca, abajo) in const [(Offset(-20, 40), 'al_cuerpo', true), (Offset(10, -40), null, true), (Offset(-5, -40), 'a_cabeza', false), (Offset(5, 40), null, false)]) {
      await dedo.moveBy(mueve);
      if (toca != null) await t.tap(find.byKey(Key(toca)));
      await pasa(.1);
      libre();
      await t.tap(find.byKey(const Key('golpe_jab')));
      expect((c.yo.golpe, c.yo.alCuerpo), (Golpe.jab, abajo), reason: '$mueve');
      expect(sqrt(c.yo.vx * c.yo.vx + c.yo.vz * c.yo.vz), greaterThan(.1), reason: 'sigue avanzando');
    }
    await dedo.up();
    // Bloqueando, la palanca hacia abajo tapa el cuerpo.
    c.yo.golpe = null;
    final escudo = await t.startGesture(t.getCenter(find.byKey(const Key('bloqueo'))));
    final mando = await t.startGesture(t.getBottomLeft(find.byKey(const Key('palanca'))) + const Offset(110, -100));
    await mando.moveBy(const Offset(0, 60));
    for (var i = 0; i < 60 && !c.yo.guardiaBaja; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect((c.yo.accion, c.yo.guardiaBaja), (Accion.bloqueo, true));
    await mando.up();
    await escudo.up();
    await t.tap(find.byKey(const Key('camara')));
    await pasa(.6);
    expect(t.takeException(), isNull);
    await t.tap(find.byKey(const Key('dejar')));
    await pasa(.5);
    await t.tap(find.text('Dejarla'));
    await pasa(.5);
    expect(find.byKey(const Key('boxeadores')), findsOneWidget);
    expect(llave.currentState!.registro.marca.codigo, '7-1', reason: 'dejar la práctica no cuenta');

    // Ganar una y perder otra, con boxeadores distintos: el récord es del jugador.
    for (final (quien, f, va) in [('joseluis', Final.gana, '8-1'), ('arnaldo', Final.pierde, '8-2')]) {
      await irA(t, quien);
      await t.tap(find.byKey(const Key('boxeo_practicar')));
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(find.byKey(const Key('practica_1v1')));
      await hasta(find.byKey(const Key('golpe_jab')));
      final c = llave.currentState!.combate!;
      c.terminar(f, 'Nocaut');
      await pasa(4);
      final gano = f == Final.gana ? 'José Luis "Brazos de águil"' : c.rival.p.nombre;
      expect(find.text('Ganó $gano'), findsOneWidget);
      expect(llave.currentState!.registro.marca.codigo, va);
      await t.tap(find.byKey(const Key('boxeo_otra')));
      await pasa(.5);
    }
    final p = await SharedPreferences.getInstance();
    expect((p.getInt('boxeo_ganadas'), p.getInt('boxeo_perdidas')), (8, 2));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('lo último con lo que peleó cada boxeador vuelve al abrir la app', (t) async {
    t.view
      ..physicalSize = const Size(1600, 720)
      ..devicePixelRatio = 2;
    addTearDown(t.view.reset);
    addTearDown(PantallaBoxeoState.olvidar);
    SharedPreferences.setMockInitialValues({});
    PantallaBoxeoState.olvidar();
    Future<GlobalKey<PantallaBoxeoState>> abre() async {
      final llave = GlobalKey<PantallaBoxeoState>();
      await t.pumpWidget(MaterialApp(home: PantallaBoxeo(key: llave, modalidad: Modalidad.calle, sonido: false)));
      await t.pump();
      await t.pump();
      return llave;
    }

    Future<void> toca(String k) async {
      await t.ensureVisible(find.byKey(Key(k)));
      await t.tap(find.byKey(Key(k)));
      await t.pump();
    }

    Future<Combate> pelea(GlobalKey<PantallaBoxeoState> llave) async {
      await toca('boxeo_practicar');
      await t.pump(const Duration(milliseconds: 400));
      await toca('practica_1v1');
      for (var i = 0; i < 100 && find.byKey(const Key('golpe_jab')).evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await t.pump(const Duration(milliseconds: 16));
      }
      return llave.currentState!.combate!;
    }

    // Dos boxeadores, cada uno con lo suyo; Arnaldo se cambia, y aunque no pelea queda guardado.
    for (final (quien, short, poder) in [('joseluis', 4, Habilidad.letal), ('yovanny', 6, Habilidad.energizer)]) {
      final llave = await abre();
      await irA(t, quien);
      await verGrupo(t, 0);
      await toca('short_$short');
      await verGrupo(t, 6);
      await toca('poder_${poder.name}');
      expect((await pelea(llave)).yo.habilidad, poder);
      await t.pumpWidget(const SizedBox());
    }
    final otra = await abre();
    await irA(t, 'arnaldo');
    await verGrupo(t, 0);
    await toca('short_5');
    expect(otra.currentState, isNotNull);
    await t.pumpWidget(const SizedBox());

    // Se cierra la app y se abre de nuevo.
    for (final (quien, short, poder) in [('joseluis', 4, Habilidad.letal), ('yovanny', 6, Habilidad.energizer), ('arnaldo', 5, Habilidad.recuperacion)]) {
      PantallaBoxeoState.olvidar();
      final llave = await abre();
      await irA(t, quien);
      final c = await pelea(llave);
      expect((c.yo.p.id, c.yo.habilidad, llave.currentState!.ropas.$1.pantalon), (quien, poder, short));
      await t.pumpWidget(const SizedBox());
    }
  });

  for (final primero in [true, false]) {
    testWidgets('en línea, el escenario lo pone el primero en entrar (${primero ? 'yo' : 'el rival'}) y se ve el récord del rival', (t) async {
      t.view
        ..physicalSize = const Size(1600, 720)
        ..devicePixelRatio = 2;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({'boxeo_ganadas': 7, 'boxeo_perdidas': 1});
      final s = ServidorLocal(), llave = GlobalKey<PantallaBoxeoState>();
      final otro = ConexionDuelo(RedLocal(s, 'b'), nombre: 'Beto');
      Future<Encuentro?> entra() => otro.buscar(modalidad: Modalidad.calle, peleador: 'yovanny', apodo: 'El Rayo', escenario: 'vistaHermosa', marca: const Marca(12, 3));
      Future<void> hasta(bool Function() f) async {
        for (var i = 0; i < 150 && !f(); i++) {
          await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
          await t.pump(const Duration(milliseconds: 16));
        }
        expect(f(), isTrue);
      }

      await t.pumpWidget(MaterialApp(home: PantallaBoxeo(key: llave, modalidad: Modalidad.calle, sonido: false, conexion: ConexionDuelo(RedLocal(s, 'a'), nombre: 'Ana'))));
      Encuentro? e;
      if (!primero) unawaited(entra().then((x) => e = x));
      await hasta(() => find.byKey(const Key('boxeo_linea')).evaluate().isNotEmpty);
      await t.pump(const Duration(milliseconds: 500));
      await t.tap(find.byKey(const Key('boxeo_linea')));
      await t.pump(const Duration(milliseconds: 50));
      if (primero) unawaited(entra().then((x) => e = x));
      await hasta(() => e != null && find.byKey(const Key('golpe_jab')).evaluate().isNotEmpty);
      expect((e!.anfitrion, e!.escenario, e!.marca?.codigo), (!primero, 'calle', '7-1'));
      expect(llave.currentState!.lugar, primero ? Escenario.calle : Escenario.vistaHermosa);

      final c = Combate(mio: peleadorDe('yovanny'), suyo: peleadorDe(e!.peleador), anfitrion: e!.anfitrion, remoto: true);
      final enlace = Enlace(c, e!.canal);
      final ficha = find.byKey(const Key('presenta_rival'));
      for (var i = 0; i < 40 && ficha.evaluate().isEmpty; i++) {
        c.paso(.05);
        enlace.cuadro(.05);
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.textContaining('Beto'), findsNothing, reason: 'solo se muestra el apodo');
      for (final x in ['Rival', '"El Rayo"', 'Récord: 12 victorias · 3 derrotas']) {
        expect(find.descendant(of: ficha, matching: find.text(x)), findsOneWidget);
      }
      await t.pumpWidget(const SizedBox());
      await t.runAsync(enlace.cerrar);
      await t.pump(const Duration(seconds: 20));
    });
  }

  test('la carpeta del boxeo no depende del resto del juego', () {
    for (final f in Directory('lib/boxeo').listSync().whereType<File>()) {
      for (final l in f.readAsLinesSync().where((l) => l.startsWith('import '))) {
        expect(l.contains("'../") || l.contains('package:iguana') || l.contains('firebase'), isFalse, reason: '${f.path}: $l');
      }
    }
  });
}
