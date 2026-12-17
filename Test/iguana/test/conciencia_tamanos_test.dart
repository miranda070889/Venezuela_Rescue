// La introducción no se desborda ni se desliza en ningún tamaño de pantalla.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/main.dart';
import 'package:iguana/pantalla_conciencia.dart';

void main() {
  const tamanos = [
    Size(568, 280), Size(640, 300), Size(700, 320), Size(740, 340), Size(800, 360), Size(850, 393), Size(915, 412),
    Size(960, 440), Size(1024, 600), Size(1280, 720), Size(1920, 1080), Size(2560, 1000),
    Size(320, 480), Size(360, 640), Size(400, 820), Size(412, 915), Size(600, 960), Size(768, 1024),
  ];
  for (final tam in tamanos) {
    testWidgets('sin desbordes ${tam.width.round()}x${tam.height.round()}', (t) async {
      t.view
        ..physicalSize = tam * 2
        ..devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData.dark(), home: Scaffold(body: PantallaConciencia(JuegoIguanas()))));
      for (var k = 0; k < 50; k++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(t.takeException(), isNull, reason: 'página 1');
      await t.tap(find.text('Siguiente'));
      for (var k = 0; k < 50; k++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(t.takeException(), isNull, reason: 'página 2');
      expect(find.text('¡Entendido!'), findsOneWidget);
      // Nada se sale de la pantalla.
      final r = t.getRect(find.text('¡Entendido!'));
      expect(r.bottom, lessThanOrEqualTo(tam.height));
      expect(r.right, lessThanOrEqualTo(tam.width));
    });
  }
}
