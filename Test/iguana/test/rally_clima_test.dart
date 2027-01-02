// El clima de cada carrera, los récords por clima, y lo que se gastan o patinan los cauchos.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/carrera.dart';
import 'package:iguana/rally/fantasma.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/mundo.dart';
import 'package:iguana/rally/obrero.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/records.dart';
import 'package:iguana/rally/reglas.dart';

bool p0(Etapa e) => e.plano != null;

void main() {
  test('el clima solo cambia dónde llueve: el camino, el piso, los charcos y lo que estorba son los mismos', () {
    for (final e in etapas) {
      final a = Pista(e);
      for (final t in Tiempo.values) {
        final b = Pista(e, tiempo: t), que = '${e.nombre} ${t.name}';
        expect(b.meta, a.meta, reason: que);
        for (final (u, v) in [(a.x, b.x), (a.y, b.y), (a.z, b.z), (a.rumbo, b.rumbo), (a.ancho, b.ancho), (a.bordeI, b.bordeI), (a.bordeD, b.bordeD), (a.niebla, b.niebla), (a.techo, b.techo)]) {
          expect(v, u, reason: que);
        }
        // En la ciudad los charcos son de la lluvia: el día seco no los hay.
        final sinCharcos = p0(e) && t == Tiempo.seco;
        if (!sinCharcos) expect(b.sup, a.sup, reason: que);
        if (!sinCharcos) expect(b.zonas, a.zonas, reason: que);
        expect([for (final n in b.notas) n.toString()].length, a.notas.length, reason: que);
        expect([for (var k = 0; k < a.trozos; k += 5) b.obstaculos(k).length], [for (var k = 0; k < a.trozos; k += 5) a.obstaculos(k).length], reason: que);
        if (t == Tiempo.propio) expect(b.lluvia, a.lluvia, reason: que);
        if (t == Tiempo.seco) expect(b.estado.lluvia, 0, reason: que);
        final nieve = a.estado.pisos[Superficie.nieve] ?? 0;
        if (t == Tiempo.lluvia && nieve < .1) expect(b.estado.lluvia, greaterThan(.7), reason: que);
        if (t == Tiempo.ratos && nieve < .1) expect(b.estado.lluvia, inInclusiveRange(.35, .92), reason: que);
        for (var i = 0; i < b.lluvia.length; i++) {
          expect(b.lluvia[i], inInclusiveRange(-1e-9, 1.0000001), reason: que);
        }
        // La luz siempre tiene números buenos, también lloviendo de noche o al amanecer.
        for (var s = 0.0; s < b.meta; s += 97) {
          final l = Ambiente.en(b, s);
          expect(l.length, 17);
          expect(l.every((v) => v.isFinite && v >= 0), true, reason: que);
        }
      }
    }
  });

  test('el sorteo del clima: el mismo para todos, parejo dentro de cada carrera, y en desorden', () {
    Tiempo toca(Etapa e, int semilla, int k, int total) {
      final t = Tiempo.sorteado(e, semilla, k, total);
      expect(Tiempo.sorteado(e, semilla, k, total), t);
      if (t != Tiempo.propio) return t;
      expect(Tiempo.habitual(e), isNot(Tiempo.ratos));
      return Tiempo.habitual(e);
    }

    const tres = [Tiempo.seco, Tiempo.ratos, Tiempo.lluvia];
    for (final total in [1, 2, 3, 5, 10, 20]) {
      final porEtapa = [for (var k = 0; k < total; k++) {for (final t in tres) t: 0}];
      for (var s = 1; s <= 1500; s++) {
        final n = {for (final t in tres) t: 0};
        for (var k = 0; k < total; k++) {
          final t = toca(etapas[(k + s) % etapas.length], s * 7919 % 1000003, k, total);
          n[t] = n[t]! + 1;
          porEtapa[k][t] = porEtapa[k][t]! + 1;
        }
        expect(n.values.reduce(max) - n.values.reduce(min), lessThanOrEqualTo(1), reason: '$total $s');
      }
      for (final (k, n) in porEtapa.indexed) {
        for (final t in tres) {
          expect(n[t], inInclusiveRange(420, 580), reason: 'etapa $k de $total, ${t.name}');
        }
      }
    }
    expect({for (final e in etapas) Tiempo.habitual(e)}, tres.toSet());
  });

  test('a ratos llueve más o menos en la mitad de la pista: ningún caucho es lo seguro', () {
    // Qué parte del camino está mojado, de la salida a la meta.
    double moja(Etapa e) {
      final p = Pista(e, tiempo: Tiempo.ratos), a = p.muestra(Pista.salida), b = p.muestra(p.meta);
      return [for (var i = a; i < b; i++) if (p.lluvia[i] > .3) i].length / (b - a);
    }

    expect([for (final e in etapas) moja(e)].reduce((a, b) => a + b) / etapas.length, inInclusiveRange(.46, .56));
  });

  test('en la carrera toca el mismo clima en los teléfonos, cambia entre carreras, y sin cauchos es el de siempre', () {
    Carrera c(int semilla, int yo, bool escogen) => Carrera(corredores: const [Corredor('A', Color4.chucho), Corredor('B', Color4.lancer)], yo: yo, etapasTotal: 2, semilla: semilla, primera: 3, escogen: escogen, hora: () => 0);
    final vistos = <Tiempo>{};
    for (var s = 7919; s < 7919 * 25; s += 7919) {
      final a = c(s, 0, true), b = c(s, 1, true);
      expect(a.pista.tiempo, b.pista.tiempo);
      expect(a.pista.lluvia, b.pista.lluvia);
      vistos.add(a.pista.tiempo);
      expect(c(s, 0, false).pista.tiempo, Tiempo.propio);
    }
    expect(vistos.length, 3);
  });

  test('el otro hilo dibuja la misma pista, con el mismo clima', () async {
    final p = Pista(etapas[1], tiempo: Tiempo.lluvia), o = Obrero(p);
    addTearDown(o.cerrar);
    Future<void> hasta(bool Function() f) async {
      for (var i = 0; i < 1500 && !f() && !o.roto; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    }

    await hasta(() => o.libre);
    for (var t = 6; t < 12; t++) {
      o.pedir(t);
      await hasta(() => o.listos.containsKey(t));
      expect(o.listos[t]!.mensaje, Mundo(p).armar(t, 0).mensaje, reason: '$t');
    }
  });

  test('los récords van por pista y clima; si con ese clima no hay, se corre contra otro y se dice', () async {
    final d = Directory.systemTemp.createTempSync('clima'), e = etapas[0];
    addTearDown(() => d.deleteSync(recursive: true));
    Records r() => Records(null, () async => d);
    final g = Grabador(), a = Auto(0, Pista(e))..aLaParrilla(0);
    for (var i = 0; i < 600; i++) {
      a.paso(Mandos()..acelera = true);
      g.paso(a, Mandos());
    }
    Fantasma f(int ms, String n) => g.cierra(ms, a, nombre: n, color: Color4.ford);
    expect(await r().rival(e, Tiempo.seco), null);
    expect(await r().anotar(e, f(300000, 'Mojado'), linea: false, tiempo: Tiempo.lluvia), true);
    var v = await r().rival(e, Tiempo.seco);
    expect((v!.f.nombre, v.igual), ('Mojado', false));
    expect(await r().anotar(e, f(280000, 'Siempre'), linea: false), true);
    v = await r().rival(e, Tiempo.seco);
    expect((v!.f.nombre, v.igual), ('Siempre', false));
    // Más lento que los otros dos, pero es el primero con este clima.
    expect(await r().anotar(e, f(310000, 'Seco'), linea: false, tiempo: Tiempo.seco), true);
    v = await r().rival(e, Tiempo.seco);
    expect((v!.f.nombre, v.igual), ('Seco', true));
    expect((await r().rival(e, Tiempo.lluvia))!.f.nombre, 'Mojado');
    expect((await r().mejor(e))!.nombre, 'Siempre');
    // El de siempre no cambia de nombre: los récords que ya hay siguen valiendo.
    expect(Fantasma.clave(e), 'v${versionRecords}_${e.semilla}');
    expect({for (final t in Tiempo.values) Fantasma.clave(e, t)}.length, 4);
  });

  test('los de lluvia se gastan del todo a los cincuenta segundos de piso seco, y los intermedios a los treinta; con agua casi nada, y los de seco nunca', () {
    double gasta(Tiempo t, Neumatico n, int segundos) {
      final p = Pista(etapas[2], tiempo: t), a = Auto(0, p)
        ..aLaParrilla(1)
        ..neumatico = n;
      final c = Chofer(a, 1.2, 5);
      for (var k = 0; k < 60 * segundos; k++) {
        c.pensar([a]);
        a.paso(c.mandos);
        a.sucesos.clear();
      }
      final q = a.desgaste;
      a.aLaParrilla(1);
      expect(a.desgaste, 0);
      return q;
    }

    expect(gasta(Tiempo.seco, Neumatico.lluvia, 45), inInclusiveRange(.7, .99));
    expect(gasta(Tiempo.seco, Neumatico.lluvia, 56), 1);
    expect(gasta(Tiempo.seco, Neumatico.intermedio, 26), inInclusiveRange(.7, .99));
    expect(gasta(Tiempo.seco, Neumatico.intermedio, 35), 1);
    expect(gasta(Tiempo.lluvia, Neumatico.intermedio, 60), lessThan(.35));
    expect(gasta(Tiempo.lluvia, Neumatico.lluvia, 60), lessThan(.25));
    expect(gasta(Tiempo.seco, Neumatico.seco, 60), 0);
  });

  test('en los charcos los de seco son los que más patinan, y fuera de ellos siguen igual', () {
    for (final s in [Superficie.charco, Superficie.vado]) {
      expect(Neumatico.seco.en(s, 0), lessThan(Neumatico.lluvia.en(s, 0) * .65));
    }
    expect(Neumatico.seco.en(Superficie.asfalto, 0), 1);
  });
}
