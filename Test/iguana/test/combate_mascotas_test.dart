// Pet Battle: los poderes, el motor de turnos y la pantalla del combate contra la máquina.
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mascotas/combate.dart';
import 'package:iguana/mascotas/mascotas.dart';
import 'package:iguana/mascotas/pantalla_combate.dart';
import 'package:iguana/mascotas/pantalla_mascotas.dart';
import 'package:iguana/mascotas/poderes.dart';
import 'package:shared_preferences/shared_preferences.dart';

final exodia = mascotas[0], drago = mascotas[1];

Combate nuevo(int semilla, {List<Poder>? a, List<Poder>? b}) =>
    Combate([Luchador(exodia, exodia.porDefecto, a ?? poderesDe(exodia))], [Luchador(drago, drago.porDefecto, b ?? poderesDe(drago))], semilla);

void main() {
  test('cada mascota tiene seis poderes, con un básico gratis y un definitivo', () {
    for (final m in mascotas) {
      final p = poderesDe(m);
      expect(p, hasLength(6), reason: m.id);
      expect(p.first.basico, isTrue);
      expect(p.where((x) => x.basico), hasLength(1));
      expect(p.where((x) => x.unaVez), hasLength(1));
      expect(p.map((x) => x.clase).toSet(), Clase.values.toSet(), reason: 'ataque, defensa y apoyo');
      expect(poderesPorDefecto(m), hasLength(poderesEnPelea));
      expect(poderesElegidos(m, [p[2].id, p[4].id, p[5].id]), [p[0], p[2], p[4], p[5]]);
      expect(poderesElegidos(m, [p[2].id]), poderesPorDefecto(m), reason: 'una selección incompleta no vale');
    }
  });

  test('con la misma semilla y las mismas órdenes sale el mismo combate', () {
    List<String> jugar() {
      final c = nuevo(5), azar = Random(1), cuenta = <String>[];
      while (c.ganador == null && c.turnos < 200) {
        cuenta.addAll(c.turno(ordenDeMaquina(c, 0, azar), ordenDeMaquina(c, 1, azar)).map((s) => '${s.tipo.name}${s.bando}:${s.cantidad}'));
      }
      expect(c.ganador, isNotNull);
      return cuenta;
    }

    expect(jugar(), jugar());
  });

  test('la energía, la espera y el definitivo de una sola vez', () {
    final c = nuevo(1);
    final yo = c.luchador(0), coloso = yo.poderes[5], muro = yo.poderes[3];
    expect(yo.noPuede(coloso), 'Falta energía');
    expect(yo.noPuede(yo.poderes[0]), isNull);
    // Pedir uno que no se puede es usar el básico.
    final s = c.turno(const UsarPoder(5), const UsarPoder(0));
    expect(s.where((x) => x.tipo == Tipo.usa && x.bando == 0).single.poder, yo.poderes[0]);
    expect(yo.energia, closeTo(energiaInicial + yo.reparto.energiaPorTurno, 1e-9));
    c.turno(const UsarPoder(3), const UsarPoder(0));
    expect(yo.noPuede(muro), 'Listo en 2 turnos');
    yo.energia = energiaMaxima;
    c.turno(const UsarPoder(5), const UsarPoder(0));
    expect(yo.noPuede(coloso), 'Ya se usó');
  });

  test('las defensas van antes que los ataques y paran el daño', () {
    var conMuro = 0, sinMuro = 0, rebotes = 0;
    for (var k = 0; k < 200; k++) {
      final a = nuevo(k), b = nuevo(k);
      final s = a.turno(const UsarPoder(3), const UsarPoder(0));
      b.turno(const UsarPoder(0), const UsarPoder(0));
      expect(s.first.poder!.clase, Clase.defensa);
      conMuro += a.luchador(0).vidaMax - a.luchador(0).vida;
      sinMuro += b.luchador(0).vidaMax - b.luchador(0).vida;
      rebotes += s.where((x) => x.tipo == Tipo.devuelve).length;
    }
    expect(conMuro, lessThan(sinMuro * .45));
    expect(rebotes, greaterThan(100));
  });

  test('el aturdido pierde un turno y no se le puede aturdir enseguida otra vez', () {
    final c = nuevo(3);
    c.luchador(1).estados[Estado.aturdido] = 1;
    final s = c.turno(const UsarPoder(0), const UsarPoder(0));
    expect(s.where((x) => x.tipo == Tipo.pierdeTurno && x.bando == 1), hasLength(1));
    expect(s.where((x) => x.tipo == Tipo.usa && x.bando == 1), isEmpty);
    expect(c.luchador(1).estados, isNot(contains(Estado.aturdido)));
    expect(c.luchador(1).inmune[Estado.aturdido], 1);
  });

  test('la Radiación quita vida al cerrar el turno y la Garra devuelve vida', () {
    final c = nuevo(2);
    final e = c.luchador(0), d = c.luchador(1);
    e.estados[Estado.radiacion] = 2;
    d.vida = 100;
    d.energia = energiaMaxima;
    final s = c.turno(const UsarPoder(3), const UsarPoder(2));
    expect(s.where((x) => x.tipo == Tipo.radiacion && x.bando == 0).single.cantidad, (e.vidaMax * danoRadiacion).round());
    expect(e.estados[Estado.radiacion], 1);
    final golpe = s.where((x) => x.tipo == Tipo.dano && x.bando == 0);
    if (golpe.isNotEmpty) expect(s.where((x) => x.tipo == Tipo.cura && x.bando == 1).single.cantidad, (golpe.single.cantidad * .5).round());
  });

  test('con equipos, se puede cambiar de mascota y al caer una entra la siguiente', () {
    final c = Combate(
      [Luchador(exodia, exodia.porDefecto, poderesPorDefecto(exodia)), Luchador(drago, drago.porDefecto, poderesPorDefecto(drago))],
      [Luchador(drago, drago.porDefecto, poderesPorDefecto(drago)), Luchador(exodia, exodia.porDefecto, poderesPorDefecto(exodia))],
      4,
    );
    var s = c.turno(const Cambiar(1), const UsarPoder(0));
    expect(s.first.tipo, Tipo.entra);
    expect(c.luchador(0).mascota, drago);
    c.luchador(1).vida = 1;
    for (var k = 0; k < 20 && c.activo[1] == 0; k++) {
      s = c.turno(const UsarPoder(0), const UsarPoder(0));
    }
    expect(c.activo[1], 1);
    expect(s.map((x) => x.tipo), containsAllInOrder([Tipo.cae, Tipo.entra]));
    expect(c.ganador, isNull);
  });

  test('ninguna de las dos arrasa: máquina contra máquina queda cerca de la mitad', () {
    var gana = 0;
    const n = 1500;
    for (var k = 0; k < n; k++) {
      final c = nuevo(k, a: poderesPorDefecto(exodia), b: poderesPorDefecto(drago)), azar = Random(k + 99);
      while (c.ganador == null && c.turnos < 200) {
        c.turno(ordenDeMaquina(c, 0, azar), ordenDeMaquina(c, 1, azar));
      }
      expect(c.ganador, isNotNull);
      if (c.ganador == 0) gana++;
    }
    expect(gana / n, inInclusiveRange(.35, .65));
  });

  testWidgets('se escogen los poderes, se pelea contra la máquina hasta el final y se pide la revancha', (t) async {
    final raiz = File(Platform.resolvedExecutable).parent.path;
    await t.runAsync(() async {
      for (final (f, l) in [('C:/Windows/Fonts/segoeuib.ttf', 'Segoe UI'), ('$raiz/../../../../cache/artifacts/material_fonts/MaterialIcons-Regular.otf', 'MaterialIcons')]) {
        if (File(f).existsSync()) await (FontLoader(l)..addFont(File(f).readAsBytes().then((b) => b.buffer.asByteData()))).load();
      }
    });
    t.view
      ..physicalSize = const Size(1600, 720)
      ..devicePixelRatio = 2;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final borde = GlobalKey();
    Future<void> captura(String n) => t.runAsync(() async {
      final im = await (borde.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 2);
      Directory('build/capturas').createSync(recursive: true);
      File('build/capturas/$n.png').writeAsBytesSync((await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      im.dispose();
    });
    Future<void> tocar(String llave) async {
      await t.tap(find.byKey(Key(llave)));
      await t.pump(const Duration(milliseconds: 50));
    }

    await t.pumpWidget(RepaintBoundary(key: borde, child: MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Segoe UI'), home: const PantallaMascotas())));
    await t.pump(const Duration(milliseconds: 100));
    await tocar('mascota_panel');
    expect(find.text('Llevas 4 poderes a la pelea'), findsOneWidget);
    // Se deja el muro y, con uno de menos, no se sale a pelear.
    await tocar('poder_exo_muro');
    expect(find.text('Escoge 1 poder más'), findsOneWidget);
    await tocar('poder_exo_puno');
    expect(find.text('Escoge 1 poder más'), findsOneWidget, reason: 'el básico no se quita');
    await tocar('mascota_vs');
    expect(find.byType(PantallaCombate), findsNothing);
    await tocar('poder_exo_avalancha');
    expect(find.text('Llevas 4 poderes a la pelea'), findsOneWidget);
    await tocar('poder_exo_ambar');
    expect(find.text('Llevas 4 poderes a la pelea'), findsOneWidget, reason: 'no cabe un quinto');
    await captura('pet2_poderes');

    await tocar('mascota_vs');
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byType(PantallaCombate), findsOneWidget);
    expect(find.text('AVALANCHA'), findsOneWidget);
    expect(find.text('MURO DE PIEDRA'), findsNothing);
    await captura('pet3_combate');
    // Turno tras turno con el básico, hasta que alguien gane.
    var capturas = 0;
    for (var k = 0; k < 80 && find.byKey(const Key('combate_final')).evaluate().isEmpty; k++) {
      await tocar('poder_${k % 3 == 1 ? 1 : 0}');
      for (var i = 0; i < 80 && find.text('¿Qué hará Exodia?').evaluate().isEmpty && find.byKey(const Key('combate_final')).evaluate().isEmpty; i++) {
        await t.pump(const Duration(milliseconds: 250));
        if (i == 3 && capturas < 4) await captura('pet4_turno${capturas++}');
      }
    }
    expect(find.byKey(const Key('combate_final')), findsOneWidget);
    await captura('pet5_final');
    await tocar('combate_revancha');
    expect(find.byKey(const Key('combate_final')), findsNothing);
    expect(find.text('¿Qué hará Exodia?'), findsOneWidget);
    await t.tap(find.byTooltip('Salir del combate'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(PantallaCombate), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
