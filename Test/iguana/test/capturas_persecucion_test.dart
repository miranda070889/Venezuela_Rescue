// Genera build/capturas/p*.png: la persecución por Barquisimeto, para revisar cómo se ve.
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/duelo.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

const c = barquisimeto;

void main() {
  testWidgets('capturas de la persecución', (tester) async {
    await tester.runAsync(() async {
      final letra = File('C:/Windows/Fonts/segoeuib.ttf');
      if (letra.existsSync()) {
        final f = FontLoader('Segoe UI')..addFont(letra.readAsBytes().then((b) => b.buffer.asByteData()));
        await f.load();
      }
      Directory('build/capturas').createSync(recursive: true);
      final pintor = Pintor();
      await pintor.prepararNivel(nivel14);
      Future<void> foto(String n, Mundo m) async {
        final rec = PictureRecorder();
        pintor.pintar(Canvas(rec), const Size(1600, 720), m, 0);
        final im = await rec.endRecording().toImage(1600, 720);
        File('build/capturas/$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
      }

      void solo(Mundo m, int i, int j, int d, double s, [double lado = 0]) {
        final yo = m.persecucion!.yo;
        yo
          ..i = i
          ..j = j
          ..d = d
          ..s = s
          ..lado = lado
          ..giro = -1
          ..vuelta = -1
          ..ubicar(c);
        m
          ..x = yo.x
          ..y = yo.z;
      }

      Mundo mundo([String? mascota]) => Mundo(nivel: nivel14, mascota: mascota);
      final m = mundo('tsunami');
      void corre(double s, [void Function()? f]) {
        for (var t = 0.0; t < s; t += 1 / 60) {
          f?.call();
          m.actualizar(1 / 60);
          m.sonidos.clear();
          pintor.pintar(Canvas(PictureRecorder()), const Size(1600, 720), m, 1 / 60);
        }
      }

      corre(1);
      await foto('p01_robo', m);
      corre(4, () => m.entrada.arriba = true);
      await foto('p02_huyen', m);
      // Cada sitio de la ciudad.
      for (final (n, i, j, d, s) in const [
        ('p03_letras', 1, 2, 1, 2500.0),
        ('p04_obelisco', 2, 2, 1, 1500.0),
        ('p05_flor', 4, 2, 1, 2500.0),
        ('p06_catedral', 3, 3, 0, 1500.0),
        ('p07_sol', 1, 2, 3, 100.0),
        ('p08_cuatro', 3, 2, 3, 3000.0),
        ('p09_domo', 3, 1, 0, 1500.0),
        ('p10_manto', 0, 3, 0, 2500.0),
        ('p11_mall', 4, 1, 0, 2500.0),
        ('p12_esquina', 3, 3, 2, 12500.0),
        ('p13_torres', 5, 0, 1, 5000.0),
      ]) {
        final w = mundo(const ['michu', 'drago', 'kody', 'fenix', null, 'tsunami'][n.codeUnitAt(2) % 6])..tiempo = 30;
        solo(w, i, j, d, s, 300);
        for (final (q, o) in w.persecucion!.motos.indexed) {
          o
            ..estado = 'corre'
            ..i = i
            ..j = j
            ..d = d
            ..s = s + 3000 + q * 2300
            ..lado = -500.0 + q * 500
            ..ubicar(c);
        }
        expect(c.calle(i, j, d), isTrue, reason: n);
        w.actualizar(.02);
        pintor.pintar(Canvas(PictureRecorder()), const Size(1600, 720), w, 1);
        for (var q = 0; q < 12; q++) {
          pintor.pintar(Canvas(PictureRecorder()), const Size(1600, 720), w, .2);
        }
        await foto(n, w);
      }
      // La imagen de la ficha de la misión (assets/menu/mundo14.webp).
      final f = mundo('tsunami')..tiempo = 30;
      solo(f, 1, 2, 1, 3600, 500);
      for (final (q, o) in f.persecucion!.motos.indexed) {
        o
          ..estado = 'corre'
          ..i = 1
          ..j = 2
          ..d = 1
          ..s = 3600 + const [1900, 2500, 3300][q].toDouble()
          ..lado = const [-900.0, 150.0, 1000.0][q]
          ..ubicar(c);
      }
      f.persecucion!
        ..sirena = true
        ..vecinos.clear();
      for (var q = 0; q < 20; q++) {
        pintor.pintar(Canvas(PictureRecorder()), const Size(1152, 720), f, .2, hud: false);
      }
      final rec = PictureRecorder();
      pintor.pintar(Canvas(rec), const Size(1152, 720), f, 0, hud: false);
      final im = await rec.endRecording().toImage(1152, 720);
      File('build/capturas/ficha14.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      // Los vehículos por todos los lados.
      for (final (n, vuelta) in const [('v01', .3), ('v02', 1.9), ('v03', 3.5), ('v04', 5.1)]) {
        final w = mundo('michu')..tiempo = 30;
        solo(w, 2, 2, 1, 4000, 0);
        final k = w.persecucion!, x = k.yo.x, z = k.yo.z;
        w.actualizar(.001);
        k.vecinos.removeRange(6, k.vecinos.length);
        for (final (q, v) in k.vecinos.indexed) {
          v
            ..x = x + const [1900.0, 1700, 3600, 3900, 3500, 5600][q]
            ..z = z + const [1150.0, -1250, 1000, -200, -1700, 200][q]
            ..rumbo = vuelta + q * .9;
        }
        k.vecinos[2] = Vecino(1, 0, 0, 0, 1, 0, 0, 0)
          ..x = x + 4300
          ..z = z + 1500
          ..rumbo = vuelta + 1;
        for (final (q, o) in k.motos.indexed) {
          o
            ..estado = q == 1 && n == 'v02' ? 'preso' : 'corre'
            ..cae = 2
            ..x = x + 1500 + q * 250
            ..z = z + const [520.0, -60, -640][q]
            ..rumbo = vuelta + pi / 2 + q * .7;
        }
        await foto('${n}_vehiculos', w);
      }
      // La patrulla negra del rival en el 1 contra 1.
      final s = ServidorLocal();
      const ana = Jugador(uid: 'a', nombre: 'Ana', sexo: 'f', puesto: []), beto = Jugador(uid: 'b', nombre: 'Beto', sexo: 'm', puesto: []);
      final ma = mundo('tsunami')..enLinea = true, mb = mundo('michu')..enLinea = true;
      final da = Duelo(partida: RedLocal(s, 'a').partida('x', 'b'), yo: ana, rival: beto), db = Duelo(partida: RedLocal(s, 'b').partida('x', 'a'), yo: beto, rival: ana);
      for (final (n, dd, adelante, lado) in const [('v05_rival', 1, 1500.0, -700.0), ('v06_rival_frente', 3, -9500.0, -600.0)]) {
        for (final w in [ma, mb]) {
          w
            ..tiempo = 30
            ..persecucion!.vecinos.clear();
        }
        solo(mb, 1, 2, 1, 6000, 500);
        dd == 1 ? solo(ma, 1, 2, 1, 6000 + adelante, lado) : solo(ma, 2, 2, 3, 18000 + adelante, lado);
        for (var q = 0; q < 6; q++) {
          da.cuadro(ma, pasoPose);
          db.cuadro(mb, pasoPose);
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        pintor.ponerRival(db);
        for (var q = 0; q < 12; q++) {
          pintor.pintar(Canvas(PictureRecorder()), const Size(1600, 720), mb, .2);
        }
        await foto(n, mb);
      }
      pintor.ponerRival(null);
      // Doblando.
      final g = mundo('fenix')..tiempo = 30;
      solo(g, 2, 2, 1, 14000, 600);
      for (var t = 0; t < 70; t++) {
        g.entrada.izq = false;
        g.entrada.der = true;
        g.actualizar(1 / 60);
        pintor.pintar(Canvas(PictureRecorder()), const Size(1600, 720), g, 1 / 60);
        if (t == 35) await foto('p14_dobla', g);
      }
      await foto('p15_doblo', g);
      // Media vuelta.
      g.entrada
        ..der = false
        ..salto = true;
      for (var t = 0; t < 22; t++) {
        g.actualizar(1 / 60);
        pintor.pintar(Canvas(PictureRecorder()), const Size(1600, 720), g, 1 / 60);
      }
      await foto('p16_vuelta', g);

    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
