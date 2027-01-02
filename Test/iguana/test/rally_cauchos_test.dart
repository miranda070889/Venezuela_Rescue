// Los cauchos, y la bolsa con que se reparten las pistas.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/duelo.dart';
import 'package:iguana/rally/bolsa.dart';
import 'package:iguana/rally/carrera.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/informe.dart';
import 'package:iguana/rally/neumaticos.dart';
import 'package:iguana/rally/pantalla_rally.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/pronostico.dart';
import 'package:iguana/rally/reglas.dart';
import 'package:iguana/rally_conexion.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'rally_pantalla_test.dart' show MotorMudo, app, foto, preparar;
import 'rally_red_test.dart' show Aire, CanalAire;

void main() {
  test('cada caucho sirve para lo suyo, el apropiado agarra como antes de que hubiera, y ninguno es lo seguro', () {
    Neumatico mejor(double h) => Neumatico.values.reduce((a, b) => b.agarre(h) > a.agarre(h) ? b : a);
    // El orden viaja por la red y está en los récords: los nuevos van al final.
    expect(Neumatico.values, [Neumatico.seco, Neumatico.lluvia, Neumatico.intermedio]);
    expect([mejor(0), mejor(.3), mejor(.5), mejor(1)], [Neumatico.seco, Neumatico.intermedio, Neumatico.intermedio, Neumatico.lluvia]);
    // El intermedio: mejor que el equivocado en las dos puntas, y peor que el apropiado.
    for (final (h, bueno, malo) in [(0.0, Neumatico.seco, Neumatico.lluvia), (1.0, Neumatico.lluvia, Neumatico.seco)]) {
      expect(Neumatico.intermedio.agarre(h), allOf(lessThan(bueno.agarre(h)), greaterThan(malo.agarre(h))));
    }
    // Que exista no hace colear a los otros dos.
    expect([Neumatico.seco.falla(Superficie.tierra, 0), Neumatico.lluvia.falla(Superficie.asfalto, .9)], [0, 0]);
    expect([Neumatico.seco.agarre(0), Neumatico.lluvia.agarre(1)], [1, closeTo(1, 1e-9)]);
    double pierde(Neumatico n, double h) => 1 - n.agarre(h) / mejor(h).agarre(h);
    expect(pierde(Neumatico.seco, 1), inInclusiveRange(.13, .17));
    expect(pierde(Neumatico.lluvia, 0), inInclusiveRange(.10, .13));
    // Gastado pierde más, pero todavía se puede manejar.
    expect(Neumatico.lluvia.en(Superficie.asfalto, 0, 1), inInclusiveRange(.78, .83));
  });

  test('con los cauchos que no son el auto colea y frena más lejos; con los buenos, igual que siempre', () {
    // Lo más que se cruza doblando a fondo de un lado al otro, donde el camino va más derecho.
    double cruza(Tiempo t, Neumatico n) {
      final p = Pista(etapas[2], tiempo: t), sitios = [for (var i = 100; i < p.n - 200; i += 10) i];
      double dobla(int i) => [for (var j = i; j < i + 60; j++) p.curva[j].abs() + (t == Tiempo.seco ? 0 : 1 - p.lluvia[j]) * .01].reduce(max);
      sitios.sort((a, b) => dobla(a).compareTo(dobla(b)));
      var suma = 0.0;
      for (final i in sitios.take(6)) {
        final a = Auto(0, p)
          ..ponerEn(i * 2.0, 0)
          ..neumatico = n;
        a
          ..avance = a.s
          ..vx = sin(a.rumbo) * 30
          ..vz = -cos(a.rumbo) * 30;
        final m = Mandos()..acelera = true;
        var mas = 0.0;
        for (var k = 0; k < 90; k++) {
          m.giro = k < 30 ? 1 : k < 60 ? -1 : 0;
          a.paso(m);
          if (a.rapidez > 4) mas = max(mas, atan2(a.deLado.abs(), a.haciaAdelante.abs()));
        }
        suma += mas;
      }
      return suma;
    }

    expect(Neumatico.seco.falla(Superficie.asfalto, 0), 0);
    expect(Neumatico.lluvia.falla(Superficie.asfalto, 1), 0);
    for (final (t, bueno, malo) in [(Tiempo.lluvia, Neumatico.lluvia, Neumatico.seco), (Tiempo.seco, Neumatico.seco, Neumatico.lluvia)]) {
      expect(cruza(t, malo), greaterThan(cruza(t, bueno) * 1.4), reason: '$t');
    }
  });

  test('en cada pista los porcentajes tienen sentido', () {
    for (final e in etapas) {
      final q = Pista(e).estado;
      expect(q.lluvia, inInclusiveRange(0, 1));
      expect(q.humedad, greaterThanOrEqualTo(q.lluvia * .2));
      expect(q.pisos.values.reduce((a, b) => a + b), closeTo(1, 1e-6));
    }
  });

  test('en la práctica: quince segundos para escoger, LISTO sale de una vez, y las máquinas también escogen', () {
    var ms = 0;
    Carrera nueva() => Carrera(corredores: const [Corredor('Jo', Color4.chucho), Corredor('M', Color4.lancer, maquina: true)], yo: 0, etapasTotal: 1, semilla: 3, primera: 0, escogen: true, hora: () => ms)..estoyListo();
    void corre(Carrera c, int cuanto) {
      for (var i = 0; i < cuanto / 20; i++) {
        ms += 20;
        c.paso();
      }
    }

    // Sin tocar nada: quince segundos, después la cuenta de siempre, y sale con los de seco.
    var c = nueva();
    corre(c, 40);
    expect((c.escogiendo, c.quedaEscoger, c.mio.neumatico), (true, 15, Neumatico.seco));
    corre(c, 14900);
    expect(c.escogiendo, true);
    corre(c, 200);
    expect((c.escogiendo, c.momento), (false, Momento.cuenta));
    corre(c, 3700);
    expect(c.momento, Momento.corre);
    // Ya corriendo no se cambian.
    c.escogeNeumatico(Neumatico.lluvia);
    expect(c.mio.neumatico, Neumatico.seco);
    c = nueva();
    corre(c, 1000);
    c
      ..escogeNeumatico(Neumatico.lluvia)
      ..neumaticoListo();
    expect(c.escogiendo, false);
    corre(c, 3700);
    expect((c.momento, c.mio.neumatico), (Momento.corre, Neumatico.lluvia));
    // Las máquinas, según su pronóstico: salen de los tres.
    expect({for (var s = 1; s < 30; s++) Carrera(corredores: const [Corredor('Jo', Color4.chucho), Corredor('M', Color4.lancer, maquina: true)], yo: 0, etapasTotal: 1, semilla: s * 7919, primera: 0, escogen: true, hora: () => 0).autos[1].neumatico}, Neumatico.values.toSet());
  });

  test('en línea: salen todos a la vez aunque uno esté listo antes, y cada quien ve los cauchos de los demás', () {
    final aire = Aire(.12, Random(4));
    final q = [for (var i = 0; i < 3; i++) Corredor('J$i', Color4.values[i], uid: 'u$i')], salieron = <int, double>{};
    final cs = [for (var i = 0; i < 3; i++) Carrera(corredores: q, yo: i, etapasTotal: 1, semilla: 9, escogen: true, orden: const [4], alSalir: (p) {
      expect(p, 4);
      salieron[i] = aire.ahora;
    }, hora: () => (aire.ahora * 1000).round() + 5000, canal: CanalAire(aire, 'u$i'))..estoyListo()];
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

    corre(1);
    expect(cs.every((c) => c.escogiendo), true);
    cs[1]
      ..escogeNeumatico(Neumatico.lluvia)
      ..neumaticoListo();
    cs[2].escogeNeumatico(Neumatico.seco);
    corre(1);
    expect([for (final c in cs) c.escogiendo], [true, false, true]);
    // La pista no se le muestra a nadie: tampoco al que ya escogió.
    expect(cs.every((c) => c.tapada), true);
    expect([for (final c in cs) c.yaEligio(1)], [true, true, true]);
    expect(cs[1].yaEligio(0), false);
    corre(12);
    expect(cs[0].escogiendo, true);
    corre(8);
    expect(cs.every((c) => c.momento == Momento.corre && !c.escogiendo), true);
    expect(salieron.values.reduce(max) - salieron.values.reduce(min), lessThan(.05));
    for (final c in cs) {
      expect([for (final a in c.autos) a.neumatico], [Neumatico.seco, Neumatico.lluvia, Neumatico.seco]);
    }
  });

  test('en línea, cuando todos dicen LISTO, la pista aparece y la cuenta empieza para todos a la vez', () {
    final aire = Aire(.12, Random(4)), q = [for (var i = 0; i < 3; i++) Corredor('J$i', Color4.values[i], uid: 'u$i')], salieron = <int, double>{};
    final cs = [for (var i = 0; i < 3; i++) Carrera(corredores: q, yo: i, etapasTotal: 1, semilla: 9, escogen: true, orden: const [4], alSalir: (_) => salieron[i] = aire.ahora, hora: () => (aire.ahora * 1000).round() + 5000, canal: CanalAire(aire, 'u$i'))..estoyListo()];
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

    expect(cs.every((c) => c.tapada), true);
    corre(1);
    cs[0].neumaticoListo();
    cs[1].neumaticoListo();
    corre(2);
    expect(cs.every((c) => c.tapada), true);
    cs[2].neumaticoListo();
    corre(1.6);
    expect(cs.every((c) => !c.tapada && c.momento == Momento.cuenta), true);
    corre(3.6);
    expect(cs.every((c) => c.momento == Momento.corre), true);
    expect(salieron.values.reduce(max) - salieron.values.reduce(min), lessThan(.05));
  });

  test('a quien el aviso le llega tarde también le queda para escoger', () {
    var ms = 100000;
    final aire = Aire(0, Random(1)), otro = CanalAire(aire, 'a');
    final c = Carrera(corredores: const [Corredor('A', Color4.chucho, uid: 'a'), Corredor('B', Color4.lancer, uid: 'b')], yo: 1, etapasTotal: 1, semilla: 9, escogen: true, hora: () => ms, canal: CanalAire(aire, 'b'))..estoyListo();
    otro
      ..enviarTiro([1, 0, 0, 0, 0, 0])
      ..enviarTiro([2, 0, ms + 300, 0, 0, 0]);
    aire.pasar();
    c.paso();
    expect((c.momento, c.escogiendo), (Momento.cuenta, true));
    expect(c.quedaEscoger, greaterThanOrEqualTo(8));
    ms += 12000;
    c.paso();
    expect(c.momento, Momento.corre);
  });

  test('el pronóstico: 60 % de acierto para cada piloto, con cuatro nunca aciertan todos, y no llevan siempre los mismos cauchos', () {
    var iguales = 0, etapasVistas = 0;
    final cuantos = {for (final a in Acierto.values) a: 0};
    for (var semilla = 1; semilla <= 400; semilla++) {
      final suyos = List.filled(4, 0);
      for (var k = 0; k < 10; k++) {
        final hoy = Tiempo.sorteado(etapas[(semilla + k) % etapas.length], semilla, k, 10), real = hoy == Tiempo.propio ? Tiempo.habitual(etapas[(semilla + k) % etapas.length]) : hoy;
        final l = [for (var i = 0; i < 4; i++) Pronostico.para(real, semilla: semilla, etapa: k, piloto: i)];
        final bien = l.where((p) => p.acierto == Acierto.cierto).length;
        expect(bien, inInclusiveRange(2, 3));
        for (final (i, p) in l.indexed) {
          cuantos[p.acierto] = cuantos[p.acierto]! + 1;
          if (p.acierto == Acierto.cierto) suyos[i]++;
          final bueno = switch (real) { Tiempo.seco => Neumatico.seco, Tiempo.ratos => Neumatico.intermedio, _ => Neumatico.lluvia };
          if (p.acierto == Acierto.cierto) expect(p.sugiere, bueno);
          if (p.acierto == Acierto.falso) expect(p.sugiere, isNot(bueno));
          expect([p.cae, p.humedad], everyElement(inInclusiveRange(1, 99)));
        }
        etapasVistas++;
        if ({for (final p in l) p.sugiere}.length == 1) iguales++;
      }
      // A todos les toca lo mismo de bueno.
      expect(suyos, [6, 6, 6, 6]);
    }
    print('pronósticos: $cuantos, todos con el mismo caucho ${(iguales / etapasVistas * 100).toStringAsFixed(1)} %');
    expect(iguales / etapasVistas, lessThan(.25));
    expect(cuantos[Acierto.confuso]! / (etapasVistas * 4), closeTo(.25, .03));
  });

  test('todos los teléfonos sacan el mismo pronóstico para cada piloto', () {
    final q = [for (var i = 0; i < 3; i++) Corredor('J$i', Color4.values[i], uid: 'u$i')];
    final cs = [for (var i = 0; i < 3; i++) Carrera(corredores: q, yo: i, etapasTotal: 3, semilla: 77, escogen: true, hora: () => 0)];
    for (var i = 0; i < 3; i++) {
      expect({for (final c in cs) '${c.pronostico(i).clima}${c.pronostico(i).cae}/${c.pronostico(i).humedad}'}.length, 1);
    }
    expect({for (var i = 0; i < 3; i++) '${cs[0].pronostico(i).cae}/${cs[0].pronostico(i).humedad}'}.length, greaterThan(1));
  });

  test('el informe lleva los cauchos, y se lee igual', () {
    final p = Pista(etapas.first), a = Auto(0, p)..neumatico = Neumatico.lluvia, x = Informe(Informe.curvasDe(p));
    a.aLaParrilla(0);
    x.paso(a, 0, 0);
    expect(Informe.leer(x.datos, x.curvas)!.neumatico, Neumatico.lluvia);
  });

  test('la bolsa: ninguna pista repite hasta que salen todas, sin importar cuántas etapas, y todas salen lo mismo', () async {
    SharedPreferences.setMockInitialValues({});
    final n = etapas.length;
    for (final cuantas in [1, 3, 5, 7]) {
      final b = BolsaPistas('p$cuantas'), azar = Random(cuantas), veces = List.filled(n, 0), dentro = List.filled(n, 0);
      var antes = <int>{};
      for (var k = 0; k < 400; k++) {
        final l = b.tocan(cuantas, azar);
        expect((l.length, l.toSet().length), (cuantas, cuantas));
        // De una carrera a la otra no repite.
        expect(antes.intersection(l.toSet()), isEmpty, reason: '$cuantas etapas, carrera $k: $antes, $l');
        antes = l.toSet();
        b.nueva();
        for (final i in l) {
          veces[i]++;
          b.corrio(i);
        }
        dentro[l.first]++;
        // Con la carrera terminada: a mitad de una puede faltar la que cierra la vuelta.
        expect(veces.reduce(max) - veces.reduce(min), lessThanOrEqualTo(1));
      }
      // Tampoco hay una que siempre salga de primera.
      expect(dentro.reduce(min), greaterThan(0));
    }
  });

  test('la bolsa se guarda, aguanta datos dañados, y una pista nueva no sale en todas las carreras', () async {
    SharedPreferences.setMockInitialValues({'x': ['basura', '1:2', '${etapas[0].semilla}:9:1', for (final e in etapas.skip(2)) '${e.semilla}:9:0']});
    final b = BolsaPistas('x');
    await b.leer();
    expect(b.texto.length, etapas.length);
    // La 1 no está guardada: cuenta como las demás. La 0 salió en la última: espera.
    expect(b.texto[1], b.texto[2]);
    expect({for (var k = 0; k < 40; k++) ...b.tocan(5, Random(k))}, isNot(contains(0)));
    b
      ..nueva()
      ..corrio(3);
    await Future<void>.delayed(Duration.zero);
    final o = BolsaPistas('x');
    await o.leer();
    expect(o.texto, b.texto);
    // La escogida va de primera, y no se repite después.
    final l = o.tocan(6, Random(2), primera: 3);
    expect((l.first, l.length, l.toSet().length), (3, 6, 6));
  });

  test('entre varios: salen las que menos han corrido entre todos, y a la sala le llega el mismo orden', () async {
    SharedPreferences.setMockInitialValues({});
    final sv = ServidorLocal(), n = etapas.length, bolsas = [BolsaPistas('a'), BolsaPistas('b')];
    final r = [for (final u in ['a', 'b']) ConexionRallyDuelo(RedLocal(sv, u))];
    // Ana corrió las cinco primeras; Beto, las cinco que siguen.
    for (var i = 0; i < 5; i++) {
      bolsas[0].corrio(i);
      bolsas[1].corrio(i + 5);
    }
    final salieron = <int>{};
    for (var k = 0; k < 2; k++) {
      for (var j = 0; j < 2; j++) {
        r[j].historia = bolsas[j].texto;
      }
      final a = await r[0].crear((apodo: 'Ana', color: Color4.impreza), cupo: 2, etapas: 4), b = await r[1].entrar(a.codigo, (apodo: 'Beto', color: Color4.lancer));
      await b.escoger(Color4.bmw);
      await a.empezar();
      final p = await Future.wait([a.empieza, b.empieza]);
      expect(p[0]!.orden, p[1]!.orden);
      final cs = [for (final x in p) Carrera(corredores: x!.corredores, yo: x.yo, etapasTotal: x.etapas, semilla: x.semilla, orden: x.orden, hora: () => 0)];
      expect([for (var i = 0; i < 4; i++) cs[0].pistaDe(i).nombre], [for (var i = 0; i < 4; i++) cs[1].pistaDe(i).nombre]);
      expect(p[0]!.orden!.every((i) => i >= 10 && i < n), true, reason: '${p[0]!.orden}');
      expect(salieron.intersection(p[0]!.orden!.toSet()), isEmpty);
      salieron.addAll(p[0]!.orden!);
      for (final q in bolsas) {
        q.nueva();
        p[0]!.orden!.forEach(q.corrio);
      }
      for (final x in p) {
        await x!.canal.salir();
      }
    }
  });

  test('un orden dañado no tumba la carrera: sale el sorteo', () {
    for (final malo in [<int>[], [1, 1], [-1, 2], [99]]) {
      final c = Carrera(corredores: const [Corredor('Jo', Color4.chucho)], yo: 0, etapasTotal: 3, semilla: 3, orden: malo, hora: () => 0);
      expect(c.pistaDe(0).nombre, etapas[Carrera.sorteo(3).first].nombre);
    }
  });

  for (final (n, tam) in [('chico', const Size(640, 360)), ('honor', const Size(806, 360)), ('ancho', const Size(915, 412))]) {
    testWidgets('la ventana de los cauchos ($n): se lee entera, se escoge, y con LISTO empieza la cuenta', (t) async {
      await preparar(t, tam);
      var ms = 0;
      final c = Carrera(corredores: const [Corredor('José', Color4.impreza), Corredor('Turbo', Color4.citroen, maquina: true)], yo: 0, etapasTotal: 3, semilla: 3, primera: 5, escogen: true, hora: () => ms);
      await t.pumpWidget(app(PantallaCarrera(carrera: c, motor: MotorMudo(), sonido: false)));
      for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
      Future<void> corre(double seg) async {
        for (var i = 0; i < seg * 30; i++) {
          ms += 33;
          await t.pump(const Duration(milliseconds: 33));
        }
      }

      await corre(1);
      expect(find.byType(EscogeNeumaticos), findsOneWidget);
      // Lo de atrás no se ve: diría el clima antes de tiempo.
      expect(find.byKey(const Key('rally_fondo')), findsOneWidget);
      // Su pronóstico y los tres cauchos, pero ni la pista ni el piso, ni que pueda fallar.
      for (final si in ['rally_pronostico', 'rally_estimado', 'caucho_seco', 'caucho_intermedio', 'caucho_lluvia']) {
        expect(find.byKey(Key(si)), findsOneWidget);
      }
      expect(find.textContaining('Humedad: ${c.pronostico(0).humedad} %'), findsOneWidget);
      for (final no in ['Piso', 'aciert', 'equivoc', c.pista.etapa.nombre, c.pista.etapa.nombre.split(',').first]) {
        expect(find.textContaining(no), findsNothing);
      }
      // Detrás de la ventana los controles no se tocan.
      await t.tapAt(t.getCenter(find.byKey(const Key('pedal_Acelerar'))));
      await corre(.2);
      expect(c.mandos.acelera, false);
      await t.tap(find.byKey(const Key('caucho_lluvia')));
      await corre(.2);
      expect(c.mio.neumatico, Neumatico.lluvia);
      final salir = t.getRect(find.byKey(const Key('rally_salir'))), reloj = t.getRect(find.byKey(const Key('rally_faltan')));
      expect(salir.overlaps(reloj), false);
      await foto(t, 'cauchos_$n');
      await t.tap(find.byKey(const Key('rally_cauchos_listo')));
      await corre(.3);
      expect(find.byType(EscogeNeumaticos), findsNothing);
      // En la cuenta ya se dice qué pista es.
      expect((t.widget(find.byKey(const Key('rally_pista'))) as Text).data, c.pista.etapa.nombre);
      expect(t.getRect(find.byKey(const Key('rally_pista'))).bottom, lessThan(t.getRect(find.byKey(const Key('rally_reponer'))).top));
      expect(find.byKey(const Key('rally_goma_0')), findsNothing);
      await foto(t, 'cauchos_cuenta_$n');
      await corre(3.8);
      expect((c.momento, c.mio.neumatico), (Momento.corre, Neumatico.lluvia));
      expect(find.byKey(const Key('rally_caucho')), findsOneWidget);
      expect(find.byKey(const Key('rally_goma_1')), findsOneWidget);
      expect(t.takeException(), null);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  }
}
