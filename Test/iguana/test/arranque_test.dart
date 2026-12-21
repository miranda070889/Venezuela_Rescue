// Al abrir la app se escoge entre el boxeo y la pelea callejera.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/modalidad.dart';
import 'package:iguana/boxeo/pantalla_boxeo.dart';
import 'package:iguana/boxeo/pantalla_inicio.dart';
import 'package:iguana/boxeo_conexion.dart';
import 'package:iguana/duelo.dart';
import 'package:iguana/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('la app abre en las dos modalidades, y de cada una se puede volver', (t) async {
    t.view
      ..physicalSize = const Size(1600, 720)
      ..devicePixelRatio = 2;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(Aplicacion(sonido: false, conexion: ConexionDuelo(RedLocal(ServidorLocal(), 'a'), nombre: 'Ana')));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byType(PantallaInicio), findsOneWidget);
    for (final m in Modalidad.values) {
      await t.tap(find.byKey(Key('modo_${m.name}')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(t.widget<PantallaBoxeo>(find.byType(PantallaBoxeo)).modalidad, m);
      expect(find.text(m.valeTodo ? 'ESCOGE TU PELEADOR' : 'ESCOGE TU BOXEADOR'), findsOneWidget);
      await t.tap(find.byIcon(Icons.arrow_back));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(PantallaBoxeo), findsNothing);
    }
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  test('en línea sale el nombre que ya tenía, o uno cualquiera', () async {
    SharedPreferences.setMockInitialValues({'nombre': 'Ana', 'sexo': 'f'});
    expect(await quienJuega(), (nombre: 'Ana', sexo: 'f'));
    SharedPreferences.setMockInitialValues({});
    SharedPreferences.resetStatic();
    expect(await quienJuega(), (nombre: 'Boxeador', sexo: 'm'));
  });
}
