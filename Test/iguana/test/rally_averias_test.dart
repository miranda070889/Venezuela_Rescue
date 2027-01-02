// El motor que se recalienta, el caucho que revienta, el rebufo, y cómo lo saben los demás teléfonos.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:iguana/rally/carrera.dart';
import 'package:iguana/rally/exportar.dart';
import 'package:iguana/rally/fantasma.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/informe.dart';
import 'package:iguana/rally/pantalla_rally.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';

import 'rally_pantalla_test.dart' show MotorMudo, app, foto, preparar;
import 'rally_red_test.dart' show Aire, CanalAire;

class MotorOye extends MotorMudo {
  final dichos = <String>[];
  @override
  void dice(String frase) => dichos.add(frase);
}

/// Lanzado a [v] km/h por una recta.
Auto lanzado(double v, {Tiempo t = Tiempo.seco}) {
  final a = Auto(0, Pista(const Etapa('recta', [Seccion(Bioma.montana, [Pieza(9000, sup: Superficie.asfalto)])]), tiempo: t))..ponerEn(600, 0);
  return a
    ..avance = a.s
    ..vx = sin(a.rumbo) * v / 3.6
    ..vz = -cos(a.rumbo) * v / 3.6;
}

/// Mantiene la temperatura como si fuera a [v] km/h.
double calienta(double v, double segundos, {bool gas = true, double desde = calorSale}) {
  final a = Auto(0, Pista(etapas[2]))
    ..calor = desde
    ..vx = v / 3.6;
  final m = Mandos()..acelera = gas;
  for (var k = 0; k < segundos * 60; k++) {
    a.calentar(m);
  }
  return a.calor;
}

void main() {
  test('el motor: se calienta a fondo, no corriendo suave; en rojo, a menos de 80 o soltando se salva', () {
    expect(calienta(90, 300), lessThan(calorRojo));
    expect(calienta(145, 30), inInclusiveRange(.6, calorRojo));
    expect(calienta(145, 60), 1);
    expect(calienta(75, 12, desde: .92), lessThan(calorRojo));
    expect(calienta(130, 5, gas: false, desde: .90), lessThan(calorRojo));
    // Nunca queda más frío que recién prendido y un poco.
    expect(calienta(20, 300, gas: false), closeTo(calorSale * .8, 1e-9));
  });

  test('al explotar va perdiendo velocidad hasta quedarse parado, y no revive', () {
    final a = lanzado(140)..calor = .9999, m = Mandos()..acelera = true;
    final sucesos = <Suceso>[], v = <double>[];
    for (var k = 0; k < 60 * 30; k++) {
      // Derecho por el centro.
      m.giro = (-(a.d) * .1 - a.gira).clamp(-1.0, 1.0);
      m.turbo = k > 0;
      a.paso(m);
      sucesos.addAll(a.sucesos.map((x) => x.$1));
      a.sucesos.clear();
      if (k % 60 == 0) v.add(a.rapidez * 3.6);
    }
    expect(sucesos.where((s) => s == Suceso.explota).length, 1);
    expect(sucesos, isNot(contains(Suceso.turbo)));
    expect(sucesos, isNot(contains(Suceso.repuesto)));
    expect(v[3], greaterThan(40));
    expect(v[10], lessThan(v[3]));
    expect(a.rapidez, lessThan(.6));
    expect(a.retirado, true);
    a.aLaParrilla(0);
    expect((a.fundido, a.retirado, a.calor), (false, false, calorSale));
  });

  test('el caucho de lluvia gastado revienta a fondo por lo seco; despacio o mojado, no; y después rueda a 80, y el intermedio a 70', () {
    Auto corre(double v, {double desgaste = 1, Tiempo t = Tiempo.seco, double segundos = 5, Neumatico n = Neumatico.lluvia}) {
      final a = lanzado(v, t: t)
        ..neumatico = n
        ..desgaste = desgaste;
      final m = Mandos();
      for (var k = 0; k < segundos * 60; k++) {
        m
          ..acelera = a.rapidez * 3.6 < v
          ..giro = (-(a.d) * .1 - a.gira).clamp(-1.0, 1.0);
        a.paso(m);
      }
      return a;
    }

    expect(corre(135).reventado, inInclusiveRange(0, 3));
    // A más de 110 basta con dos segundos; a menos, o si afloja antes, no.
    expect(corre(118, segundos: 2.3).reventado, inInclusiveRange(0, 3));
    expect(corre(118, segundos: 1.7).reventado, -1);
    expect(corre(104).reventado, -1);
    // El intermedio aguanta menos: revienta a más de 100.
    expect(corre(106, n: Neumatico.intermedio).reventado, inInclusiveRange(0, 3));
    expect(corre(95, n: Neumatico.intermedio).reventado, -1);
    expect(corre(106, n: Neumatico.intermedio, t: Tiempo.lluvia).reventado, -1);
    expect(corre(135, n: Neumatico.seco).reventado, -1);
    for (final n in Neumatico.values) {
      expect(n.avisaDesde, lessThan(n.revientaDesde));
      expect(n.topeReventado, lessThan(n.revientaDesde));
    }
    expect(corre(135, desgaste: .5).reventado, -1);
    expect(corre(135, t: Tiempo.lluvia).reventado, -1);
    for (final (n, rueda) in [(Neumatico.lluvia, 80), (Neumatico.intermedio, 70)]) for (var cual = 0; cual < 4; cual++) {
      final a = lanzado(130)..neumatico = n..reventado = cual, m = Mandos()..acelera = true;
      var peor = 0.0;
      for (var k = 0; k < 60 * 12; k++) {
        m.giro = (-(a.d) * .25 - a.gira * 1.5).clamp(-1.0, 1.0);
        final antes = a.rapidez;
        a.paso(m);
        peor = max(peor, antes - a.rapidez);
      }
      // Baja rápido, pero no como contra una pared; y se queda en lo suyo, todavía manejable.
      expect(peor, lessThan(.5), reason: '$cual');
      expect(a.rapidez * 3.6, inInclusiveRange(rueda - 9, rueda + 2), reason: '${n.name} $cual');
      expect(a.d.abs(), lessThan(5), reason: '$cual');
    }
  });

  test('las máquinas terminan todas las pistas con los tres cauchos y ninguna se queda parada', () {
    for (final e in [etapas[2], etapas[7], etapas[13]]) {
      for (final n in Neumatico.values) {
        final p = Pista(e, tiempo: Tiempo.seco), a = Auto(0, p)
          ..aLaParrilla(1)
          ..neumatico = n
          ..calienta = calorMas;
        final c = Chofer(a, 1.5, 3);
        var k = 0;
        while (k++ < 60 * 500 && a.s < p.meta) {
          c.pensar([a]);
          a.paso(c.mandos);
          a.sucesos.clear();
        }
        expect(a.s, greaterThanOrEqualTo(p.meta), reason: '${e.nombre} ${n.name}');
        expect(a.fundido, false);
      }
    }
  });

  test('el calor pasa casi todo a la etapa que sigue, y el motor que explotó se cambia', () {
    var ms = 0;
    final c = Carrera(corredores: const [Corredor('A', Color4.chucho), Corredor('B', Color4.lancer, maquina: true)], yo: 0, etapasTotal: 3, semilla: 5, hora: () => ms)..estoyListo();
    void hasta(Momento m) {
      for (var k = 0; k < 60 * 100 && c.momento != m; k++) {
        ms += 17;
        c.paso();
      }
      expect(c.momento, m);
    }

    void llegan() {
      for (final a in c.autos) {
        a
          ..ponerEn(c.pista.meta - 30, a.id * 3.0 - 1.5)
          ..avance = c.pista.meta - 30
          ..vx = sin(a.rumbo) * 15
          ..vz = -cos(a.rumbo) * 15;
      }
    }

    expect(c.mio.calor, calorSale);
    expect(c.mio.calienta, inInclusiveRange(calorMenos, calorMas));
    expect(c.autos[1].calienta, c.mio.calienta);
    hasta(Momento.corre);
    llegan();
    c.mio.calor = .80;
    hasta(Momento.tabla);
    final quedo = c.mio.calor;
    // Quien acaba en rojo sale casi en rojo.
    expect(calorSale + (.95 - calorSale) * calorQueda, greaterThanOrEqualTo(.84));
    hasta(Momento.espera);
    expect(c.mio.calor, closeTo(calorSale + (quedo - calorSale) * calorQueda, .03));
    c.estoyListo();
    hasta(Momento.corre);
    c.mio.calor = 2;
    c.paso();
    expect(c.mio.fundido, true);
    c.autos[1]
      ..ponerEn(c.pista.meta - 30, 0)
      ..avance = c.pista.meta - 30;
    // Parado el uno y en la meta el otro: no se espera el minuto.
    final antes = ms;
    hasta(Momento.tabla);
    expect(ms - antes, lessThan(45000));
    expect(puntosDeEtapa(c.campeonato.etapas[1]!), [0, 10]);
    expect(c.informes[1]![0]!.exploto, true);
    expect(informeEnTexto(c), allOf(contains('Motor: explotó'), contains('puntos')));
    hasta(Momento.espera);
    expect((c.mio.fundido, c.mio.calor), (false, calorSale));
  });

  test('en línea: los demás ven el humo, el caucho y al que se quedó, y si explotan todos la etapa cierra sola', () {
    final aire = Aire(.1, Random(2)), q = [for (var i = 0; i < 2; i++) Corredor('J$i', Color4.values[i], uid: 'u$i')];
    final cs = [for (var i = 0; i < 2; i++) Carrera(corredores: q, yo: i, etapasTotal: 2, semilla: 9, hora: () => (aire.ahora * 1000).round() + 5000, canal: CanalAire(aire, 'u$i'))..estoyListo()];
    void corre(double s) {
      for (var i = 0; i < s * 60; i++) {
        aire
          ..ahora += pasoFisica
          ..pasar();
        for (final c in cs) {
          c.paso();
        }
      }
    }

    corre(7);
    expect(cs[0].momento, Momento.corre);
    cs[0].mio
      ..calor = .9
      ..reventado = 3;
    corre(.5);
    final ve = cs[1].autos[0];
    expect((ve.enRojo, ve.fundido, ve.reventado, ve.retirado), (true, false, 3, false));
    expect(ve.sucesos.where((s) => s.$1 == Suceso.revienta).length, 1);
    cs[0].mio.calor = 2;
    corre(.5);
    expect((ve.fundido, ve.retirado), (true, false));
    expect(ve.sucesos.where((s) => s.$1 == Suceso.explota).length, 1);
    corre(25);
    expect((cs[0].mio.retirado, ve.retirado), (true, true));
    expect([for (final c in cs) c.momento], [Momento.corre, Momento.corre]);
    cs[1].mio.calor = 2;
    corre(30);
    for (final c in cs) {
      expect(c.campeonato.etapas[0], [null, null]);
      expect([c.campeonato.puntos(0), c.campeonato.puntos(1)], [0, 0]);
    }
  });

  test('el rebufo: derecho detrás jala, de lado, lejos o pegado no; y se gana velocidad sin pasarse', () {
    double jala(double lejos, double lado, {bool sale = false}) {
      var ms = 0;
      final c = Carrera(corredores: const [Corredor('A', Color4.chucho), Corredor('B', Color4.lancer, maquina: true)], yo: 0, etapasTotal: 1, semilla: 5, primera: 2, hora: () => ms)..estoyListo();
      while (c.momento != Momento.corre) {
        ms += 17;
        c.paso();
      }
      const s0 = 600.0;
      for (var k = 0; k < 90; k++) {
        ms += 17;
        for (final (a, s, d) in [(c.mio, s0, 0.0), (c.autos[1], s0 + lejos, lado)]) {
          a
            ..ponerEn(s, d)
            ..avance = s
            ..vx = sin(a.rumbo) * 33
            ..vz = -cos(a.rumbo) * 33;
        }
        c.paso();
      }
      return c.mio.rebufo;
    }

    expect(jala(14, 0), greaterThan(.9));
    expect(jala(34, 0), inInclusiveRange(.2, .6));
    expect(jala(60, 0), 0);
    expect(jala(14, 4), 0);
    expect(jala(-14, 0), 0);
    double llega(double rebufo) {
      final a = lanzado(120), m = Mandos()..acelera = true;
      for (var k = 0; k < 240; k++) {
        a.rebufo = rebufo;
        m.giro = (-(a.d) * .1 - a.gira).clamp(-1.0, 1.0);
        a.paso(m);
      }
      return a.rapidez * 3.6;
    }

    expect(llega(1) - llega(0), inInclusiveRange(3, 13));
  });

  test('la repetición y el informe lo llevan; lo de otro teléfono se lee igual', () {
    final p = Pista(etapas[2]), a = Auto(0, p)..aLaParrilla(0), g = Grabador();
    for (var k = 0; k < 240; k++) {
      if (k == 60) a.reventado = 3;
      if (k == 120) a.calor = .9;
      if (k == 180) a.calor = 2;
      a.paso(Mandos()..acelera = true);
      g.paso(a, Mandos());
    }
    final f = g.cinta(), b = Auto(0, p)..ponerEn(Pista.salida, 0);
    final ve = [for (final s in [.5, 1.5, 2.5, 3.5]) (f.pon(b, s), b.reventado, b.enRojo, b.fundido)];
    expect([for (final v in ve) (v.$2, v.$3, v.$4)], [(-1, false, false), (3, false, false), (3, true, false), (3, true, true)]);
    final x = Informe(Informe.curvasDe(p))..paso(a, 0, 0), y = Informe.leer(x.datos, x.curvas)!;
    expect((y.revento, y.exploto, y.calor, y.neumatico), (true, true, 100, Neumatico.seco));
  });

  for (final (n, tam) in [('chico', const Size(640, 360)), ('honor', const Size(806, 360)), ('ancho', const Size(915, 412))]) {
    testWidgets('el medidor se ve sin estorbar ($n), y se advierte aunque el copiloto esté callado', (t) async {
      await preparar(t, tam);
      var ms = 0;
      final m = MotorOye();
      final c = Carrera(corredores: const [Corredor('José', Color4.impreza), Corredor('Turbo', Color4.citroen, maquina: true)], yo: 0, etapasTotal: 2, semilla: 3, primera: 2, escogen: true, hora: () => ms);
      await t.pumpWidget(app(PantallaCarrera(carrera: c, motor: m, copiloto: false)));
      for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
      Future<void> corre(double seg, [void Function()? hace]) async {
        for (var i = 0; i < seg * 30; i++) {
          ms += 33;
          hace?.call();
          await t.pump(const Duration(milliseconds: 33));
        }
      }

      await corre(1);
      await t.tap(find.byKey(const Key('caucho_lluvia')));
      await t.tap(find.byKey(const Key('rally_cauchos_listo')));
      await corre(4.5);
      expect(c.momento, Momento.corre);
      void va(double v) {
        c.mio
          ..vx = sin(c.mio.rumbo) * v / 3.6
          ..vz = -cos(c.mio.rumbo) * v / 3.6;
      }

      await corre(1, () {
        c.mio.calor = .5;
        va(115);
      });
      expect(m.dichos, isEmpty);
      await corre(.5, () {
        c.mio.calor = .92;
        va(60);
      });
      expect(m.dichos, isEmpty);
      await corre(1, () {
        c.mio.calor = .92;
        va(115);
      });
      expect(m.dichos, ['Motor recalentado, reduce la velocidad']);
      // A tres cifras, que es cuando más ocupa.
      final medidor = t.getRect(find.byKey(const Key('rally_calor')));
      for (final k in ['pedal_Derecha', 'pedal_Frenar', 'pedal_Turbo', 'rally_reponer', 'rally_caucho']) {
        expect(medidor.overlaps(t.getRect(find.byKey(Key(k)))), false, reason: k);
      }
      final letras = t.getRect(find.text(' km/h')).expandToInclude(t.getRect(find.text('${(c.mio.rapidez * 3.6).round()}')));
      for (final k in ['pedal_Derecha', 'pedal_Frenar', 'rally_calor', 'rally_caucho']) {
        expect(letras.overlaps(t.getRect(find.byKey(Key(k)))), false, reason: 'rapidez y $k');
      }
      await foto(t, 'motor_rojo_$n');
      await corre(4, () {
        c.mio
          ..calor = .5
          ..desgaste = 1;
        va(112);
      });
      expect(m.dichos, ['Motor recalentado, reduce la velocidad', 'Neumáticos degradados, reduce la velocidad']);
      // En la pantalla no sale ningún texto que lo explique.
      for (final no in ['recalent', 'degrad', 'Motor', 'explot']) {
        expect(find.textContaining(no), findsNothing);
      }
      expect(t.takeException(), null);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  }
}
