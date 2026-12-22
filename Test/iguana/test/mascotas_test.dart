// Pet Battle: los elementos, el reparto de puntos y la pantalla donde se escoge la mascota.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mascotas/elementos.dart';
import 'package:iguana/mascotas/mascotas.dart';
import 'package:iguana/mascotas/pantalla_mascotas.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('cada elemento le gana a dos y pierde contra dos, sin contradicciones', () {
    for (final e in Elemento.values) {
      expect(e.leGanaA, hasLength(2));
      expect(e.pierdeContra, hasLength(2));
      expect(e.contra(e), 1);
      for (final o in e.leGanaA) {
        expect(o.leGanaA, isNot(contains(e)));
        expect(e.contra(o), ventaja);
        expect(o.contra(e), desventaja);
      }
    }
  });

  test('las mascotas vienen con los 300 puntos repartidos dentro de los límites', () {
    for (final m in mascotas) {
      expect(m.porDefecto.valido, isTrue, reason: m.id);
      expect(m.porDefecto.libres, 0, reason: m.id);
    }
  });

  test('el reparto no pasa de los puntos ni de los límites', () {
    const r = Reparto(80, 65, 85, 30, 40);
    expect(r.valido, isTrue);
    expect(r.con(Habilidad.poder, 90), r, reason: 'sin puntos libres no sube');
    final menos = r.con(Habilidad.vida, 10);
    expect(menos.vida, minimoHabilidad);
    expect(menos.libres, 50);
    expect(menos.con(Habilidad.poder, 200).poder, maximoHabilidad);
    expect(menos.con(Habilidad.agilidad, 100).agilidad, 80, reason: 'solo hasta donde alcanzan los libres');
    expect(Reparto.deTexto(menos.texto), menos);
    expect(Reparto.deTexto('100,100,100,100,100'), isNull);
    expect(Reparto.deTexto('hola'), isNull);
  });

  testWidgets('se escoge la mascota, se cambian sus puntos y queda guardado', (t) async {
    t.view
      ..physicalSize = const Size(1600, 720)
      ..devicePixelRatio = 2;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    Future<void> abrir() async {
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(const MaterialApp(home: PantallaMascotas(sonido: false)));
      await t.pump(const Duration(milliseconds: 100));
    }

    String valor(Habilidad h) => t.widget<Text>(find.byKey(Key('hab_${h.name}_valor'))).data!;
    Future<void> tocar(String llave) async {
      await t.tap(find.byKey(Key(llave)));
      await t.pump(const Duration(milliseconds: 50));
    }

    await abrir();
    expect(find.byKey(const Key('mascota_exodia')), findsOneWidget);
    expect(valor(Habilidad.defensa), '70');
    expect(find.text('Repartiste los 300 puntos'), findsOneWidget);
    // Sin puntos libres, el más no hace nada.
    await tocar('hab_poder_mas');
    expect(valor(Habilidad.poder), '55');
    await tocar('hab_vida_menos');
    await tocar('hab_vida_menos');
    expect(find.text('Te quedan 2 puntos por repartir'), findsOneWidget);
    await tocar('hab_poder_mas');
    expect(valor(Habilidad.vida), '83');
    expect(valor(Habilidad.poder), '56');
    // La otra mascota tiene lo suyo; se escoge.
    await tocar('mascota_despues');
    expect(find.byKey(const Key('mascota_drago')), findsOneWidget);
    expect(valor(Habilidad.agilidad), '55');
    await tocar('mascota_elegir');
    // Lo dicen la chapa de la tarjeta y el botón.
    expect(find.text('ELEGIDA'), findsNWidgets(2));

    // Al volver a entrar está todo como se dejó.
    await abrir();
    expect(find.byKey(const Key('mascota_drago')), findsOneWidget);
    await tocar('mascota_antes');
    expect(valor(Habilidad.vida), '83');
    expect(valor(Habilidad.poder), '56');
    await tocar('mascota_defecto');
    expect(valor(Habilidad.vida), '85');
    expect(valor(Habilidad.poder), '55');

    // El 2 vs 2: Cerberus entra al equipo como segunda, detrás de Drago, y queda guardado.
    await tocar('mascota_panel_combate');
    await tocar('modo_2vs2');
    await tocar('duracion_larga');
    await tocar('mascota_despues');
    await tocar('mascota_despues');
    expect(find.byKey(const Key('mascota_cerberus')), findsOneWidget);
    expect(find.text('AL EQUIPO'), findsOneWidget);
    await tocar('mascota_elegir');
    expect(find.text('2ª DEL EQUIPO'), findsOneWidget);
    expect(find.textContaining('Tu equipo: Drago y Cerberus'), findsOneWidget);
    await abrir();
    await tocar('mascota_panel_combate');
    expect(find.textContaining('Tu equipo: Drago y Cerberus'), findsOneWidget);
    expect(find.text('2 VS 2'), findsWidgets);
    // Sin conexión, en línea solo avisa.
    await tocar('mascota_en_linea');
    expect(find.textContaining('Sin conexión'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
