import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/carrera.dart';
import 'package:iguana/rally/escena.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/motor.dart';
import 'package:iguana/rally/pantalla_rally.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';
import 'package:iguana/rally/repeticion.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Motor implements Motor {
  Float32List f = Float32List(cabCuadro);
  @override
  Future<bool> basico() async => false;
  @override
  void alivia() {}
  @override
  Future<int?> abrir(int an, int al, {bool liviano = false, bool light = false, bool ultra = false}) async => 1;
  @override
  void poner(Uint8List m) {}
  @override
  void cuadro(Cuadro c) => f = Float32List.sublistView(c.f, 0, cabCuadro);
  @override
  void tamano(int an, int al) {}
  @override
  void suena(String cual, double fuerza) {}
  @override
  void siguen(List<(String, double, double)> sonidos) {}
  @override
  void dice(String frase) {}
  @override
  Future<(double, double)> medir() async => (60.0, 5.0);
  @override
  Future<void> cerrar() async {}
}

const _cuatro = [Corredor('José', Color4.impreza), Corredor('Turbo', Color4.lancer, maquina: true), Corredor('Ceniza', Color4.bmw, maquina: true), Corredor('Rayo', Color4.ford, maquina: true)];

void main() {
  setUpAll(() async {
    final f = File('C:/Windows/Fonts/arialbd.ttf');
    if (f.existsSync()) await (FontLoader('x')..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())))).load();
  });
  test('la repetición: las cámaras nunca quedan bajo el piso ni dentro de la pared, siempre miran al auto, y su pista cabe', () {
    final tipos = <TipoCamara>{}, que = <Que>{};
    for (final e in [finlandia, crucesDeZlin, costaVerde, altaMontana]) {
      final p = Pista(e), autos = [for (var i = 0; i < 4; i++) Auto(i, p)..aLaParrilla(i)], ch = [for (final (i, a) in autos.indexed) Chofer(a, 1.6 - i * .4, i + 3)], peli = Pelicula(4);
      for (var t = 0; t < 60 * 120; t++) {
        for (final (i, a) in autos.indexed) {
          ch[i].pensar(autos);
          a.sucesos.clear();
          a.paso(ch[i].mandos);
        }
        peli.paso(autos, 0, 0);
      }
      final antes = [for (final a in autos) (a.x, a.z, a.s)];
      final r = Repeticion(p, peli, 0, autos, meta: true, semilla: 4), esc = Escena(p, _Motor(), autos, const [Color4.chucho, Color4.impreza, Color4.citroen, Color4.lancer]);
      var bajo = 0, lejos = 0, n = 0;
      for (var k = 0; k < 18; k++) {
        tipos.add(r.toma.tipo);
        que.add(r.toma.jugada.que);
        esc.corta(r.autos, r.camara);
        for (var q = 0; q < 6 && esc.faltan(r.rango(r.toma)) > 0; q++) {
          esc.prepararPista(0, cuantos: 20, rangos: [r.rango(r.toma), if (r.proxima case final x?) r.rango(x)]);
        }
        expect(esc.faltan(r.rango(r.toma)), 0, reason: '${e.nombre} toma $k');
        do {
          final c = r.camara, q = sqrt(pow(c.x - r.mio.x, 2) + pow(c.z - r.mio.z, 2));
          final (s, d) = p.ubicar(c.x, c.z, r.mio.s);
          n++;
          expect([c.x, c.y, c.z, c.tx, c.ty, c.tz, c.abre].every((v) => v.isFinite), true);
          if (c.y < p.altura(s, d) + .3 || d.abs() > p.en(d > 0 ? p.bordeD : p.bordeI, s) + .4) bajo++;
          if (q < 1.3 || q > 130) lejos++;
        } while (r.avanzar(1 / 30));
        r.siguiente();
      }
      // ignore: avoid_print
      print('${e.nombre}: $n cuadros, $bajo mal puestos, $lejos muy lejos o muy cerca, jugadas ${peli.jugadas.length}');
      expect(bajo / n, lessThan(.01), reason: e.nombre);
      expect(lejos / n, lessThan(.03), reason: e.nombre);
      // Los de verdad no se movieron.
      expect([for (final a in autos) (a.x, a.z, a.s)], antes);
    }
    expect(tipos.length, 3);
    expect(que, containsAll([Que.salto, Que.meta]));
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('dibujar no cambia cómo se maneja el auto', () {
    final p = Pista(sabana);
    (double, double) corre(bool dibuja) {
      final a = Auto(0, p)..aLaParrilla(0), ch = Chofer(a, 1, 2), e = Escena(p, _Motor(), [a], const [Color4.chucho]);
      for (var t = 0; t < 1500; t++) {
        ch.pensar([a]);
        e.recordar();
        a.paso(ch.mandos);
        a.sucesos.clear();
        if (dibuja) e.pintar(1, 1 / 60);
      }
      return (a.x, a.z);
    }

    expect(corre(true), corre(false));
  });

  for (final solo in [false, true]) {
    testWidgets('al pasar la meta ${solo ? 'en Ultra light no hay repetición' : 'se ve la repetición, la carrera sigue por debajo, y la otra pista empieza normal'}', (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view
        ..physicalSize = const Size(720, 360)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      var ms = 0;
      final m = _Motor(), c = Carrera(corredores: _cuatro, yo: 0, etapasTotal: 2, semilla: 3, solo: solo, hora: () => ms);
      await t.pumpWidget(MaterialApp(theme: ThemeData(brightness: Brightness.dark, fontFamily: 'x'), home: PantallaCarrera(carrera: c, motor: m, sonido: false, light: solo)));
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

      await corre(5);
      final gas = await t.startGesture(t.getCenter(find.byKey(const Key('pedal_Acelerar'))));
      await corre(9);
      await gas.up();
      expect(find.byKey(const Key('rally_repeticion')), findsNothing);
      c.mio
        ..ponerEn(c.pista.meta - 12, 0)
        ..avance = c.pista.meta - 12
        ..vx = sin(c.mio.rumbo) * 30
        ..vz = -cos(c.mio.rumbo) * 30;
      await corre(1);
      expect(c.llegue, true);
      final tiempo = c.llegadas[0], x = c.mio.x;
      expect(find.byKey(const Key('rally_repeticion')), findsNothing);
      await corre(4);
      expect(find.byKey(const Key('rally_repeticion')), solo ? findsNothing : findsOneWidget);
      expect(find.byKey(const Key('pedal_Acelerar')), solo ? findsOneWidget : findsNothing);
      // La cámara se fue a otra parte; el auto de verdad sigue frenando después de la meta.
      // Las tomas salen al azar, y la de la llegada queda cerca: se mira un buen rato.
      var lejos = 0.0;
      for (var i = 0; i < 40; i++) {
        lejos = max(lejos, (m.f[0] - c.mio.x).abs() + (m.f[2] - c.mio.z).abs());
        await corre(.5);
      }
      expect(lejos, solo ? lessThan(20) : greaterThan(60));
      expect(c.mio.x, isNot(x));
      expect(c.mio.s, greaterThan(c.pista.meta));
      expect(c.llegadas[0], tiempo);
      expect(t.takeException(), null);
      for (var i = 0; i < 80 && c.momento != Momento.tabla; i++) {
        await corre(1);
      }
      expect(c.momento, Momento.tabla);
      await corre(.4);
      final boton = find.byKey(const Key('rally_ver_repeticion'));
      expect(boton, solo ? findsNothing : findsOneWidget);
      expect(find.text('ESTA ETAPA'), findsOneWidget);
      if (!solo) {
        await t.tap(boton);
        await corre(.3);
        expect(find.text('ESTA ETAPA'), findsNothing);
        await t.tap(boton);
        await corre(.3);
        expect(find.text('ESTA ETAPA'), findsOneWidget);
      }
      await corre(16);
      expect(c.etapa, 1);
      expect(find.byKey(const Key('rally_repeticion')), findsNothing);
      expect(find.byKey(const Key('pedal_Acelerar')), findsOneWidget);
      expect((m.f[0] - c.mio.x).abs() + (m.f[2] - c.mio.z).abs(), lessThan(20));
      expect(t.takeException(), null);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  }
}
