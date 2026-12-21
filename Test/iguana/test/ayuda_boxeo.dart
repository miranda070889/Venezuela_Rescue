import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pasa de boxeador con la flecha hasta que [id] sea el que está en pantalla.
Future<void> irA(WidgetTester t, String id) async {
  for (var i = 0; i < 6 && find.byKey(Key('boxeador_$id')).evaluate().isEmpty; i++) {
    await t.tap(find.byKey(const Key('boxeador_despues')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 50));
  }
  expect(find.byKey(Key('boxeador_$id')), findsOneWidget);
}

/// Pasa de opción con la flecha hasta la del grupo [g] del ropero (8: el lugar).
Future<void> verGrupo(WidgetTester t, int g) async {
  for (var i = 0; i < 10 && find.byKey(Key('ropero_$g')).evaluate().isEmpty; i++) {
    await t.tap(find.byKey(const Key('ropero_despues')));
    await t.pump();
  }
  expect(find.byKey(Key('ropero_$g')), findsOneWidget);
}
