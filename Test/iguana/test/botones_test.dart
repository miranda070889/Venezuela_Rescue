import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/main.dart';

void main() {
  // Mientras el escudo se recargaba el aro tenía un margen negativo: recuadro rojo y, al
  // terminar la misión, «_dependents.isEmpty». Se prueba en sus tres estados.
  for (final v in [1.0, .5, 0.0, -.4]) {
    testWidgets('el botón de escudo se dibuja sin errores con carga $v', (t) async {
      final carga = ValueNotifier<double>(v);
      await t.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: BotonEscudo(carga, () {})))));
      expect(t.takeException(), isNull);
      // Cambia de estado y se quita, como al terminar la misión.
      carga.value = v < 0 ? .3 : -.2;
      await t.pump();
      expect(t.takeException(), isNull);
      await t.pumpWidget(const MaterialApp(home: SizedBox()));
      expect(t.takeException(), isNull);
    });
  }
}
