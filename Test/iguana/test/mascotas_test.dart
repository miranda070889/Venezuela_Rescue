// Las mascotas: siguen al jugador, Michu ataca y Tsunami defiende. Deja fotos en build/capturas.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mascotas.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void pasos(Mundo m, double seg) {
  for (var k = 0; k < seg * 60; k++) {
    m.actualizar(1 / 60);
  }
}

void main() {
  test('sin mascota no hay nada que cambie', () {
    final m = Mundo(nivel: nivel2);
    pasos(m, 1);
    expect(m.mascota, isNull);
    expect(m.guardia, isFalse);
  });

  test('la mascota sigue al jugador a un paso', () {
    final m = Mundo(nivel: nivel2, mascota: 'michu');
    m.iguanas.clear();
    m.entrada.der = true;
    pasos(m, 2);
    expect(m.x, greaterThan(nivel2.inicio.$1 + 300));
    expect((m.petX - m.x).abs(), lessThan(220));
    expect(m.petX, lessThan(m.x), reason: 'va detrás');
    m.entrada.der = false;
    pasos(m, 1.5);
    expect((m.petX - (m.x - 82)).abs(), lessThan(12));
    expect((m.petY - m.y).abs(), lessThan(4));
  });

  test('Michu lanza su zarpazo al enemigo cercano, cada cierto tiempo', () {
    final m = Mundo(nivel: nivel2, mascota: 'michu');
    final i = m.iguanas.firstWhere((i) => i.tipo == Tipo.piso);
    m.iguanas.removeWhere((o) => o != i);
    i
      ..x = m.x + 180
      ..y = m.y;
    final vida = i.vida;
    pasos(m, 2.6);
    expect(i.vida, lessThan(vida), reason: 'el zarpazo le pegó');
    expect(m.petEspera, greaterThan(0));
    expect(m.petEspera, lessThanOrEqualTo(cadaZarpazo));
  });

  test('Michu no ataca si no hay enemigos a la vista', () {
    final m = Mundo(nivel: nivel2, mascota: 'michu');
    m.iguanas.clear();
    pasos(m, 3);
    expect(m.proyectiles.where((p) => p.poder?.id == 'michu'), isEmpty);
  });

  test('Drago vuela detrás del jugador, en el aire', () {
    final m = Mundo(nivel: nivel2, mascota: 'drago');
    m.iguanas.clear();
    m.entrada.der = true;
    pasos(m, 2);
    m.entrada.der = false;
    pasos(m, 1.5);
    expect(m.petX, lessThan(m.x - 40), reason: 'va detrás, no estorba');
    expect(m.petY, lessThan(m.y - 40), reason: 'va volando');
  });

  test('Drago echa dos ráfagas de gas en 3 líneas diagonales, cada 10 segundos', () {
    final m = Mundo(nivel: nivel2, mascota: 'drago');
    final i = m.iguanas.firstWhere((i) => i.tipo == Tipo.piso);
    m.iguanas.removeWhere((o) => o != i);
    i
      ..x = m.x + 300
      ..y = m.y
      ..vida = 999;
    var gases = 0;
    final vistos = <Proyectil>{};
    final angulos = <double>{};
    for (var k = 0; k < 4 * 60; k++) {
      m.actualizar(1 / 60);
      for (final p in m.proyectiles.where((p) => p.poder?.id == 'drago')) {
        if (vistos.add(p)) {
          gases++;
          angulos.add((p.vy / p.vx).toStringAsFixed(2).hashCode.toDouble());
        }
      }
    }
    expect(gases, rafagasDrago * 3, reason: '2 ráfagas × 3 líneas');
    expect(angulos.length, 3, reason: 'tres direcciones distintas');
    expect(i.vida, lessThan(999), reason: 'el gas le pegó');
    expect(m.petEspera, greaterThan(cadaDrago - 4.5));
  });

  test('Drago no ataca si no hay enemigos cerca', () {
    final m = Mundo(nivel: nivel2, mascota: 'drago');
    m.iguanas.clear();
    pasos(m, 4);
    expect(m.proyectiles.where((p) => p.poder?.id == 'drago'), isEmpty);
  });

  test('Tsunami cubre un golpe y luego descansa: no hace invencible', () {
    final m = Mundo(nivel: nivel2, mascota: 'tsunami');
    m.iguanas.clear();
    pasos(m, 2.2);
    expect(m.guardia, isTrue);
    final antes = m.corazones;
    m.proyectiles.add(Proyectil(TipoProy.chispa, m.x, m.y - 40, 0, 0));
    pasos(m, .1);
    expect(m.corazones, antes, reason: 'Tsunami lo cubrió');
    expect(m.guardia, isFalse);
    expect(m.burbuja, greaterThan(0), reason: 'se ve la burbuja verde');
    pasos(m, .5);
    m.proyectiles.add(Proyectil(TipoProy.chispa, m.x, m.y - 40, 0, 0));
    pasos(m, .1);
    expect(m.corazones, antes, reason: 'la burbuja sigue protegiendo');
    pasos(m, duraBurbuja);
    expect(m.burbuja, 0, reason: 'la burbuja dura $duraBurbuja s');
    m.proyectiles.add(Proyectil(TipoProy.chispa, m.x, m.y - 40, 0, 0));
    pasos(m, .1);
    expect(m.corazones, lessThan(antes), reason: 'mientras descansa, los golpes sí entran');
    pasos(m, cadaGuardia);
    expect(m.guardia, isTrue, reason: 'vuelve a estar listo');
  });

  testWidgets('capturas de las mascotas en las misiones', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf');
      if (f.existsSync()) {
        await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())))).load();
      }
      final dir = Directory('build/capturas')..createSync(recursive: true);
      final pintor = Pintor();
      await pintor.cargar();
      Future<void> foto(String n, Mundo m) async {
        pintor.camX = 0;
        final lejos = Mundo(nivel: nivel2)..x = 15000;
        pintor.pintar(Canvas(PictureRecorder()), const Size(1280, 720), lejos, .016);
        pintor.pintar(Canvas(PictureRecorder()), const Size(1280, 720), m, .9);
        final rec = PictureRecorder();
        pintor.pintar(Canvas(rec), const Size(1280, 720), m, .016);
        final im = await rec.endRecording().toImage(1280, 720);
        File('${dir.path}/$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      }

      for (final (n, nivel, id) in [('p1_ciudad_michu', nivel2, 'michu'), ('p2_bici_tsunami', nivel4, 'tsunami'), ('p3_avion_michu', nivel5, 'michu'), ('p3_avion_tsunami', nivel5, 'tsunami'), ('p5_ciudad_drago', nivel2, 'drago'), ('p6_avion_drago', nivel5, 'drago')]) {
        final m = Mundo(nivel: nivel, mascota: id);
        m.entrada.der = true;
        pasos(m, nivel == nivel5 ? 7 : 1.6);
        expect(m.perdio, isFalse);
        await foto(n, m);
      }
      // Drago echando su gas a un enemigo.
      final d = Mundo(nivel: nivel2, mascota: 'drago');
      final i = d.iguanas.firstWhere((i) => i.tipo == Tipo.piso);
      d.iguanas.removeWhere((o) => o != i);
      i
        ..x = d.x + 420
        ..y = d.y
        ..vida = 999;
      pasos(d, 2.45);
      await foto('p5_ciudad_drago_ataca', d);
      for (final id in ['michu', 'tsunami']) {
        final m = Mundo(nivel: nivel6, mascota: id)
          ..x = 10700
          ..y = -300
          ..buceo = true
          ..suelo = false;
        m.iguanas.clear();
        m.entrada.der = true;
        pasos(m, 1.5);
        await foto('p4_mar_$id', m);
      }
    });
  });
}
