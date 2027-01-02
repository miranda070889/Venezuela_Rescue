// El modo espectador, y los iconos de la lista: qué cauchos lleva cada quien y qué se le dañó.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/carrera.dart';
import 'package:iguana/rally/motor.dart';
import 'package:iguana/rally/pantalla_rally.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';

import 'rally_pantalla_test.dart' show MotorMudo, app, foto, preparar;
import 'rally_red_test.dart' show Aire, CanalAire;

class _Motor extends MotorMudo {
  double x = 0, z = 0;
  @override
  void cuadro(Cuadro c) {
    x = c.f[0];
    z = c.f[2];
    super.cuadro(c);
  }
}

const _cuatro = [Corredor('José Luis', Color4.impreza), Corredor('Yovanny', Color4.citroen, maquina: true), Corredor('Dariana', Color4.lancer, maquina: true), Corredor('Arnaldo', Color4.ford, maquina: true)];

void main() {
  for (final (n, tam, roto, solo) in [('meta', const Size(915, 412), false, false), ('motor', const Size(640, 360), true, false), ('ultra', const Size(806, 360), false, true)]) {
    testWidgets('espectador ($n)', (t) async {
      await preparar(t, tam);
      var ms = 0;
      final m = _Motor(), c = Carrera(corredores: _cuatro, yo: 0, etapasTotal: 2, semilla: 3, escogen: true, solo: solo, hora: () => ms);
      await t.pumpWidget(app(PantallaCarrera(carrera: c, motor: m, sonido: false, light: solo)));
      for (var i = 0; i < 60 && find.byType(Texture).evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
      Future<void> corre(double seg) async {
        for (var i = 0; i < seg * 30; i++) {
          ms += 33;
          await t.pump(const Duration(milliseconds: 33));
        }
      }

      double lejos(int i) => sqrt(pow(m.x - c.autos[i].x, 2) + pow(m.z - c.autos[i].z, 2));
      // A quién dice la pantalla que se está viendo.
      int visto() => [for (var i = 0; i < 4; i++) if (find.descendant(of: find.byKey(const Key('rally_mirando')), matching: find.text(c.corredores[i].apodo)).evaluate().isNotEmpty) i].single;
      final boton = find.byKey(const Key('rally_espectador'));
      await corre(1);
      await t.tap(find.byKey(const Key('rally_cauchos_listo')));
      await corre(16);
      expect(c.momento, Momento.corre);
      expect(boton, findsNothing);
      for (var i = 0; i < 4; i++) {
        expect(find.byKey(Key('rally_goma_$i')), findsOneWidget);
        expect(find.byKey(Key('rally_motor_$i')), findsNothing);
      }
      if (roto) {
        c.mio
          ..calor = 2
          ..reventado = 2;
        await corre(1);
        expect(boton, findsNothing);
        expect(find.byKey(const Key('rally_motor_0')), findsOneWidget);
        await foto(t, 'motor_roto');
        // Quieto del todo.
        for (var i = 0; i < 40 && !c.mio.retirado; i++) {
          await corre(1);
        }
        expect(c.mio.retirado, true);
      } else {
        c.mio
          ..ponerEn(c.pista.meta - 12, 0)
          ..avance = c.pista.meta - 12
          ..vx = sin(c.mio.rumbo) * 30
          ..vz = -cos(c.mio.rumbo) * 30;
        await corre(4);
        expect(c.llegue, true);
      }
      await corre(.3);
      if (solo) {
        expect(boton, findsNothing);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 1));
        return;
      }
      expect(boton, findsOneWidget);
      if (roto) {
        for (final k in ['pedal_Acelerar', 'pedal_Turbo', 'pedal_Derecha', 'rally_reponer', 'rally_danos', 'rally_calor', 'rally_lista']) {
          expect(t.getRect(boton).overlaps(t.getRect(find.byKey(Key(k)))), false, reason: k);
        }
      }
      await foto(t, 'espectador_boton_$n');
      final mio = (c.llegadas[0], c.mio.s);
      await t.tap(boton);
      await corre(1);
      // Detrás del que va de primero de los que siguen; al otro lado, el que le sigue; y da la vuelta.
      final vistos = <int>{};
      for (var k = 0; k < 3; k++) {
        final i = visto();
        vistos.add(i);
        expect(lejos(i), lessThan(9));
        expect(find.byKey(const Key('pedal_Acelerar')), findsNothing);
        if (k == 0) await foto(t, 'espectador_$n');
        await t.tap(find.byKey(const Key('rally_mira_luego')));
        await corre(1);
      }
      expect(vistos, {1, 2, 3});
      // Ver no cambia nada de lo propio.
      expect(c.llegadas[0], mio.$1);
      if (roto) expect(c.mio.s, closeTo(mio.$2, .5));
      // Se sale, y se vuelve a entrar.
      await t.tap(find.byKey(const Key('rally_mira_fuera')));
      await corre(1);
      expect(find.byKey(const Key('rally_mirando')), findsNothing);
      expect(find.byKey(const Key('rally_repeticion')), roto ? findsNothing : findsOneWidget);
      if (roto) expect(lejos(0), lessThan(9));
      await t.tap(boton);
      await corre(.5);
      // El que se ve llega: a los tres segundos se pasa a otro, y al final sale la tabla sin nada encima.
      final i = visto();
      c.autos[i]
        ..ponerEn(c.pista.meta - 12, 0)
        ..avance = c.pista.meta - 12
        ..vx = sin(c.autos[i].rumbo) * 30
        ..vz = -cos(c.autos[i].rumbo) * 30;
      await corre(5.5);
      expect(c.llegadas.containsKey(i), true);
      expect(visto(), isNot(i));
      expect(lejos(visto()), lessThan(9));
      for (var k = 0; k < 90 && c.momento == Momento.corre; k++) {
        await corre(1);
      }
      expect(c.momento, Momento.tabla);
      await corre(.5);
      expect(find.byKey(const Key('rally_mirando')), findsNothing);
      expect(boton, findsNothing);
      expect(find.text('ESTA ETAPA'), findsOneWidget);
      await corre(16);
      expect(c.etapa, 1);
      expect(t.takeException(), null);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  }

  test('en línea: se puede ver a los que siguen corriendo, y sus cauchos y averías llegan solos', () {
    final aire = Aire(.12, Random(4)), q = [for (var i = 0; i < 3; i++) Corredor('J$i', Color4.values[i], uid: 'u$i')];
    final cs = [for (var i = 0; i < 3; i++) Carrera(corredores: q, yo: i, etapasTotal: 1, semilla: 9, escogen: true, orden: const [4], hora: () => (aire.ahora * 1000).round() + 5000, canal: CanalAire(aire, 'u$i'))..estoyListo()];
    void corre(double s) {
      for (var i = 0; i < s * 60; i++) {
        aire
          ..ahora += pasoFisica
          ..pasar();
        for (final c in cs) {
          c.mandos.acelera = true;
          c.paso();
        }
      }
    }

    corre(1);
    for (final (i, n) in Neumatico.enFila.indexed) {
      cs[i]
        ..escogeNeumatico(n)
        ..neumaticoListo();
    }
    corre(9);
    expect(cs.every((c) => c.momento == Momento.corre && c.paraVer.isEmpty), true);
    for (final c in cs) {
      expect([for (final a in c.autos) a.neumatico], Neumatico.enFila);
    }
    cs[1].mio.reventado = 3;
    cs[0].mio
      ..ponerEn(cs[0].pista.meta - 12, 0)
      ..avance = cs[0].pista.meta - 12;
    corre(4);
    expect(cs[0].llegue, true);
    expect(cs[0].paraVer.toSet(), {1, 2});
    expect(cs[1].paraVer, isEmpty);
    expect(cs[0].autos[1].reventado, 3);
  });
}
