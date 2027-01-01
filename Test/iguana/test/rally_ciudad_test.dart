// La ciudad: calles que sirven, callejones que cuentan como camino sin que el juego los anuncie, y paredes que no se atraviesan.
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/ciudad.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/mallas.dart';
import 'package:iguana/rally/mundo.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';
import 'package:iguana/rally/trazado.dart';

void main() {
  final p = Pista(lyon), c = p.ciudad!;

  /// Un auto metido en la calle [k], a [t] metros de su entrada, mirando hacia adentro.
  Auto en(int k, double t) {
    final a = Auto(0, p)..ponerEn(p.cruces[k].i * 2.0, 0), i = p.inicioCalle(k) + t ~/ 2;
    a
      ..avance = a.s
      ..x = p.x[i]
      ..z = p.z[i]
      ..rumbo = p.rumbo[i]
      ..situar()
      ..y = p.altura(a.ds, a.dd);
    return a;
  }

  test('las calles: anchas y variadas, tres rotondas amplias, subidas y bajadas largas, callejones parejos con la vía y lluvia', () {
    for (var i = 1; i < p.n; i++) {
      final q = sqrt(pow(p.x[i] - p.x[i - 1], 2) + pow(p.z[i] - p.z[i - 1], 2));
      expect(q, inInclusiveRange(1.7, 2.1), reason: 'muestra $i');
      if (c.rotonda(i * 2.0) == null) expect(c.libre.$1[i] + c.libre.$2[i], greaterThan(6.5), reason: 'angosta en $i');
      // Sin escalones: se puede rodar por todas partes.
      expect((p.y[i] - p.y[i - 1]).abs(), lessThan(.8), reason: 'escalón en $i');
    }
    expect([for (final r in c.rotondas) r.radio], everyElement(greaterThanOrEqualTo(26)));
    expect(c.rotondas, hasLength(3));
    // La mitad del recorrido, en calles de más de diez metros; los callejones son pocos.
    final libres = [for (var i = 0; i < p.n; i++) c.libre.$1[i] + c.libre.$2[i]];
    expect(libres.where((w) => w > 10).length / p.n, greaterThan(.5));
    expect(libres.where((w) => w < 8).length / p.n, lessThan(.15));
    // No es plana: hay más de cuarenta metros entre lo más alto y lo más bajo, y dos bajadas largas de veinte.
    expect(p.y.reduce(max) - p.y.reduce(min), greaterThan(35));
    expect([for (final q in c.plano) if (q.sube <= -18) q], hasLength(greaterThanOrEqualTo(2)));
    // Y tiene vistas: río, parque, mirador.
    expect({...c.ladoI, ...c.ladoD}, Orilla.values.toSet());
    expect([for (var i = 0; i < c.ladoI.length; i++) if (c.ladoI[i] != Orilla.casas || c.ladoD[i] != Orilla.casas) i].length / c.ladoI.length, greaterThan(.25));
    final atajos = c.laterales.where((l) => l.atajo), falsas = c.laterales.where((l) => !l.atajo);
    expect(atajos, hasLength(2));
    expect(falsas.length, greaterThanOrEqualTo(8));
    for (final l in atajos) {
      final via = (l.vuelve - l.i) * 2;
      expect(l.largo, inInclusiveRange(via + 1, via * 1.12));
      expect(l.medio, lessThan(4));
      expect(l.ultima, lessThan(p.muestrasCalle));
    }
    expect(p.estado.lluvia, closeTo(.60, .04));
    // Con lluvia a ratos ninguno es regalado: los de lluvia agarran más mojado, pero se gastan en lo seco.
    expect(p.mejorNeumatico, Neumatico.seco);
  });

  test('de los atajos no se dice nada: ni el copiloto, ni un letrero', () {
    for (final n in notasDe(p)) {
      expect(n.texto.toLowerCase(), isNot(contains('atajo')));
      expect(n.texto.toLowerCase(), isNot(contains('callej')));
    }
    var falsas = 0;
    for (final q in p.cruces) {
      final n = p.notas.where((n) => n.s < q.i * 2 + 6 && n.hasta > q.i * 2 - 10).toList();
      if (q.atajo) {
        expect(n.any((n) => n.cruce), isFalse, reason: 'canta el atajo de ${q.i * 2}');
        expect(n.any((n) => n.lado == -q.lado), isTrue, reason: 'canta la vía de siempre');
      } else {
        expect(n.any((n) => n.cruce), isTrue, reason: 'avisa la calle que no es de ${q.i * 2}');
        falsas++;
      }
    }
    var letreros = 0;
    final m = Mundo(p);
    for (var t = 0; t < p.trozos; t++) {
      final b = m.armar(t, 0).mensaje.buffer.asByteData();
      letreros += b.getInt32((4 + Cosa.senalGira.index) * 4, Endian.little) + b.getInt32((4 + Cosa.senalDerecho.index) * 4, Endian.little);
    }
    // En las dos aceras: antes de llegar, y en la esquina.
    expect(letreros, falsas * 4);
  });

  test('por un callejón se va tan bien como por la vía: avanza, no está perdido, y sale más adelante', () {
    for (final (k, q) in p.cruces.indexed) {
      if (!q.atajo) continue;
      final a = en(k, 16);
      a.paso(Mandos());
      expect(a.calle, k);
      final l = c.laterales[k], m = Mandos();
      var antes = a.avance;
      for (var t = 0; t < 60 * 60 && a.calle == k; t++) {
        final d = p.dentroDe(k, a.ds), j = min(((d + 5) / 2).round(), l.ultima);
        var g = atan2(l.x[j] - a.x, -(l.z[j] - a.z)) - a.rumbo;
        g = (g + pi) % (2 * pi) - pi;
        m
          ..giro = (g * 3).clamp(-1.0, 1.0)
          ..acelera = a.rapidez < 6
          ..frena = a.rapidez > 7;
        a.paso(m);
        expect(a.perdido, isFalse);
        expect(a.sucesos.any((s) => s.$1 == Suceso.repuesto), isFalse, reason: 'lo devolvió');
        expect(a.avance, greaterThanOrEqualTo(antes));
        expect(a.avance - antes, lessThan(4));
        antes = a.avance;
      }
      expect(a.calle, -1);
      expect(a.s, closeTo(q.vuelve * 2, 12));
      expect(a.avance, greaterThan(q.vuelve * 2 - 14));
      // Si se queda trabado adentro, aparece ahí mismo.
      final b = en(k, l.largo / 2)..avance = q.i * 2.0;
      b
        ..paso(Mandos())
        ..reponer();
      expect(b.calle, k);
      expect(p.dentroDe(k, b.ds), closeTo(l.largo / 2, 3));
    }
  });

  test('por una calle que no es, sí está perdido, y no avanza', () {
    for (final (k, q) in p.cruces.indexed) {
      if (q.atajo) continue;
      final a = en(k, 30)..paso(Mandos());
      expect(a.calle, k);
      expect(a.perdido, isTrue);
      expect(a.avance, closeTo(q.i * 2, 3));
    }
  });

  test('nadie atraviesa una pared, maneje como maneje', () {
    for (var s = 0; s < 14; s++) {
      final azar = Random(s), a = Auto(0, p)..ponerEn(60 + s * 290.0, c.centro(60 + s * 290.0)), m = Mandos()..acelera = true;
      a.avance = a.s;
      for (var t = 0; t < 60 * 25; t++) {
        if (t % 25 == 0) {
          m
            ..giro = azar.nextInt(3) - 1.0
            ..acelera = azar.nextDouble() < .85
            ..frena = azar.nextDouble() < .12
            ..turbo = azar.nextDouble() < .1;
        }
        a.paso(m);
        a.sucesos.clear();
        expect(c.calleEn(a.x, a.z), isNotNull, reason: 'semilla $s, paso $t: salió en ${a.x}, ${a.z}');
        for (final f in c.rotondas) {
          expect(sqrt(pow(a.x - f.x, 2) + pow(a.z - f.z, 2)), greaterThan(f.isla - .6), reason: 'dentro de la isla');
        }
        expect(a.x.isFinite && a.vx.isFinite && a.rumbo.isFinite, isTrue);
      }
    }
  });

  test('las máquinas la terminan, y las dos vueltas de la rotonda sirven', () {
    for (final propia in [.3, 1.2]) {
      final a = Auto(0, p)..aLaParrilla(1), ch = Chofer(a, propia, 5);
      var k = 0;
      for (; k < 60 * 330 && a.s < p.meta; k++) {
        ch.pensar([a]);
        a.paso(ch.mandos);
        a.sucesos.clear();
      }
      expect(a.s, greaterThanOrEqualTo(p.meta));
      expect(k / 60, inInclusiveRange(150, 320));
    }
    for (final f in c.rotondas) {
      for (final d in [-f.vuelta, f.vuelta]) {
        expect(c.calleEn(p.lugar(f.i * 2.0, d).$1, p.lugar(f.i * 2.0, d).$3), -1);
      }
    }
  });

  test('los callejones están limpios: sin barro ni charcos', () {
    for (final (k, q) in p.cruces.indexed) {
      if (!q.atajo) continue;
      for (var j = 0; j < p.trozosCalle * pasosTrozo; j++) {
        expect(Superficie.values[p.sup[p.inicioCalle(k) + j]], Superficie.asfalto, reason: 'callejón $k, muestra $j');
      }
    }
  });

  test('ninguna casa se mete en otra calle ni tapa la boca de un callejón', () {
    final muros = {for (var i = 0; i < p.x.length; i += 3) ...c.cerca(p.x[i], p.z[i])}.where((m) => m.que == Orilla.casas).toList();
    expect(muros.length, greaterThan(300));
    var cortas = 0;
    for (final m in muros) {
      for (var w = 0; w < 4; w++) {
        final h = c.hondo(m, w / 4, (w + 1) / 4, Mundo.fondoCasa);
        if (h < Mundo.fondoCasa) cortas++;
        for (final f in [.1, .37, .63, .9]) {
          final g = (w + f) / 4, x = m.ax + (m.bx - m.ax) * g, z = m.az + (m.bz - m.az) * g;
          for (var e = .5; e < h; e += .2) {
            expect(c.calleEn(x - m.nx * e, z - m.nz * e), isNull, reason: 'a $e m detrás de la pared en ($x, $z)');
          }
        }
      }
    }
    expect(cortas, greaterThan(0));
  });

  test('todos los trozos caben en el motor', () {
    final m = Mundo(p);
    for (var t = 0; t < p.trozos + p.cruces.length * p.trozosCalle; t++) {
      final b = m.armar(t, 0).mensaje.buffer.asByteData();
      var n = 0;
      for (var k = 0; k < Cosa.values.length; k++) {
        n += b.getInt32((4 + k) * 4, Endian.little);
      }
      expect(n, lessThan(maxCosas), reason: 'trozo $t');
      for (var o = (12 + Cosa.values.length) * 4; o < (12 + Cosa.values.length) * 4 + filasTrozo * columnasTrozo * 32; o += 32) {
        expect(b.getFloat32(o + 4, Endian.little).isFinite, isTrue);
      }
    }
  });
}
