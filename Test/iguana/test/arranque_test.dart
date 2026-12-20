// Al abrir la app se llega directo a escoger boxeador.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/pantalla_boxeo.dart';
import 'package:iguana/boxeo_conexion.dart';
import 'package:iguana/duelo.dart';
import 'package:iguana/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('la app abre en la pantalla de escoger, sin flecha de volver', (t) async {
    t.view
      ..physicalSize = const Size(1600, 720)
      ..devicePixelRatio = 2;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(Aplicacion(sonido: false, conexion: ConexionDuelo(RedLocal(ServidorLocal(), 'a'), nombre: 'Ana')));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byType(PantallaBoxeo), findsOneWidget);
    expect(find.text('ESCOGE TU BOXEADOR'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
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
