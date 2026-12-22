// Pet Battle: los poderes, el motor de turnos y la pantalla del combate contra la máquina.
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/duelo.dart';
import 'package:iguana/mascotas/combate.dart';
import 'package:iguana/mascotas/en_linea.dart';
import 'package:iguana/mascotas/mascotas.dart';
import 'package:iguana/mascotas/pantalla_combate.dart';
import 'package:iguana/mascotas/pantalla_mascotas.dart';
import 'package:iguana/mascotas/poderes.dart';
import 'package:iguana/mascotas_conexion.dart';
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
      expect(p.map((x) => x.id).toSet(), hasLength(6));
      expect(p.every((x) => x.costo <= energiaMaxima), isTrue);
    }
    // Ningún poder se repite entre mascotas.
    expect(mascotas.expand(poderesDe).map((x) => x.nombre).toSet(), hasLength(mascotas.length * 6));
    expect(poderesEnPelea, 6);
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
    expect(yo.noPuede(muro), 'Listo en 3 turnos');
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
      [Luchador(exodia, exodia.porDefecto, poderesDe(exodia)), Luchador(drago, drago.porDefecto, poderesDe(drago))],
      [Luchador(drago, drago.porDefecto, poderesDe(drago)), Luchador(exodia, exodia.porDefecto, poderesDe(exodia))],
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

  test('los combates duran: máquina contra máquina, ningún cruce se acaba en menos de 12 turnos de media', () {
    for (final a in mascotas) {
      for (final b in mascotas) {
        var gana = 0, turnos = 0;
        const n = 200;
        for (var k = 0; k < n; k++) {
          final c = Combate([Luchador(a, a.porDefecto, poderesDe(a))], [Luchador(b, b.porDefecto, poderesDe(b))], k), azar = Random(k + 99);
          while (c.ganador == null && c.turnos < 300) {
            c.turno(ordenDeMaquina(c, 0, azar), ordenDeMaquina(c, 1, azar));
          }
          expect(c.ganador, isNotNull, reason: '${a.id} vs ${b.id}: el furor del público acaba con los combates eternos');
          if (c.ganador == 0) gana++;
          turnos += c.turnos;
        }
        expect(turnos / n, greaterThan(12), reason: '${a.id} vs ${b.id}');
        if (a == b) expect(gana / n, inInclusiveRange(.35, .65), reason: a.id);
      }
    }
  });

  Combate entre(Mascota a, Mascota b, int semilla, {double multVida = 1}) =>
      Combate([Luchador(a, a.porDefecto, poderesDe(a), multVida: multVida)], [Luchador(b, b.porDefecto, poderesDe(b), multVida: multVida)], semilla);
  final cerberus = mascotaDe('cerberus')!, fenix = mascotaDe('fenix')!;

  test('la vida se duplicó y la duración la multiplica', () {
    expect(const Reparto(50, 50, 50, 50, 100).vidaTotal, 800);
    final c = entre(exodia, drago, 1, multVida: 1.5);
    expect(c.luchador(0).vidaMax, (exodia.porDefecto.vidaTotal * 1.5).round());
    expect(c.luchador(0).vida, c.luchador(0).vidaMax);
  });

  test('la Triple mordida pega tres veces y las Cadenas no fallan y roban energía', () {
    final c = entre(cerberus, drago, 2);
    var s = c.turno(const UsarPoder(0), const UsarPoder(0));
    final golpes = s.where((x) => x.tipo == Tipo.dano && x.bando == 1 && x.cantidad > 0);
    expect(golpes.length, anyOf(0, 3), reason: 'o falla toda, o muerden las tres');
    c.luchador(1).energia = 6;
    final antes = c.luchador(0).energia;
    s = c.turno(const UsarPoder(2), const UsarPoder(0));
    expect(s.where((x) => x.tipo == Tipo.falla && x.bando == 0), isEmpty);
    final robo = s.where((x) => x.tipo == Tipo.energia).single;
    expect(robo.cantidad, 3);
    expect(c.luchador(0).energia, closeTo(min(energiaMaxima, antes - 2 + 3 + cerberus.porDefecto.energiaPorTurno), 1e-9));
  });

  test('la Quemadura quita vida al cerrar el turno y deja curarse solo la mitad', () {
    final c = entre(exodia, fenix, 3);
    final e = c.luchador(0);
    e.estados[Estado.quemado] = 3;
    e.vida = 300;
    e.energia = energiaMaxima;
    final s = c.turno(const UsarPoder(4), const UsarPoder(0));
    final cura = s.where((x) => x.tipo == Tipo.cura && x.bando == 0).single.cantidad;
    expect(cura, (e.vidaMax * poderesDe(exodia)[4].cura).round() ~/ 2);
    expect(s.where((x) => x.tipo == Tipo.quemadura && x.bando == 0).single.cantidad, (e.vidaMax * danoQuemadura).round());
  });

  test('el Fénix renace una vez si cae con Renacer puesto', () {
    final c = entre(fenix, exodia, 4);
    final f = c.luchador(0);
    f.energia = energiaMaxima;
    c.turno(const UsarPoder(5), const UsarPoder(3));
    expect(f.estados, contains(Estado.renacer));
    f.vida = 1;
    List<Suceso> s = [];
    for (var k = 0; k < 10 && !s.any((x) => x.tipo == Tipo.renace); k++) {
      s = c.turno(const UsarPoder(0), const UsarPoder(0));
    }
    expect(s.map((x) => x.tipo), contains(Tipo.renace));
    expect(s.map((x) => x.tipo), isNot(contains(Tipo.cae)));
    expect(c.ganador, isNull);
    expect(f.estados, isNot(contains(Estado.renacer)));
  });

  test('el Ala veloz ataca antes que un ataque más rápido, y el furor sube el daño', () {
    final c = entre(exodia, fenix, 5);
    final s = c.turno(const UsarPoder(0), const UsarPoder(0));
    expect(s.firstWhere((x) => x.tipo == Tipo.usa).bando, 1);
    c.turnos = furorDesde + 4;
    expect(c.furor, closeTo(1 + 5 * furorPorTurno, 1e-9));
  });

  test('en línea solo viajan los repartos y las órdenes', () {
    final d = datosDe([(exodia, exodia.porDefecto), (fenix, const Reparto(60, 60, 60, 60, 60))], Duracion.epica);
    final l = leerDatos(d, 2)!;
    expect(l.equipo.map((x) => x.$1), [exodia, fenix]);
    expect(l.equipo[1].$2, const Reparto(60, 60, 60, 60, 60));
    expect(l.duracion, Duracion.epica);
    expect(leerDatos(d, 1), isNull, reason: 'trae dos y la sala es de uno');
    expect(leerDatos(['mascota:nadie:1,2,3,4,5'], 1), isNull);
    final (turno, o) = leerOrden(ordenATexto(7, const Cambiar(1)))!;
    expect(turno, 7);
    expect(o, isA<Cambiar>().having((x) => x.i, 'i', 1));
    expect(leerOrden(ordenATexto(0, const UsarPoder(4)))!.$2, isA<UsarPoder>().having((x) => x.i, 'i', 4));
  });

  test('en línea, los dos jugadores se encuentran en la sala y les sale el mismo combate', () async {
    final servidor = ServidorLocal();
    final a = ConexionMascotasDuelo(RedLocal(servidor, 'a')), b = ConexionMascotasDuelo(RedLocal(servidor, 'b'));
    final fa = a.buscar(porEquipo: 1, datos: datosDe([(exodia, exodia.porDefecto)], Duracion.normal));
    await Future<void>.delayed(Duration.zero);
    final rb = (await b.buscar(porEquipo: 1, datos: datosDe([(cerberus, cerberus.porDefecto)], Duracion.larga)))!;
    final ra = (await fa)!;
    expect(ra.anfitrion, isTrue);
    expect(rb.anfitrion, isFalse);
    expect(ra.semilla, rb.semilla);
    expect(leerDatos(ra.datos, 1)!.equipo.single.$1, cerberus);
    expect(leerDatos(ra.datos, 1)!.duracion, Duracion.larga);
    expect(leerDatos(rb.datos, 1)!.equipo.single.$1, exodia);
    final llegaB = <List<int>?>[];
    rb.canal.llegan.listen(llegaB.add);
    ra.canal.mandar(ordenATexto(0, const UsarPoder(2)));
    await Future<void>.delayed(Duration.zero);
    expect(leerOrden(llegaB.single!)!.$2, isA<UsarPoder>().having((x) => x.i, 'i', 2));
    // Con la misma semilla y las mismas órdenes, cada teléfono cuenta lo mismo.
    List<int> jugar() {
      final c = Combate([Luchador(exodia, exodia.porDefecto, poderesDe(exodia))], [Luchador(cerberus, cerberus.porDefecto, poderesDe(cerberus))], ra.semilla);
      final azar = Random(3), vidas = <int>[];
      while (c.ganador == null) {
        c.turno(ordenDeMaquina(c, 0, azar), ordenDeMaquina(c, 1, azar));
        vidas.addAll([c.luchador(0).vida, c.luchador(1).vida]);
      }
      return vidas;
    }

    expect(jugar(), jugar());
    await ra.canal.salir();
    await rb.canal.salir();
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

    await t.pumpWidget(RepaintBoundary(key: borde, child: MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Segoe UI'), home: const PantallaMascotas(sonido: false))));
    await t.pump(const Duration(milliseconds: 100));
    await tocar('mascota_panel_poderes');
    for (final p in poderesDe(exodia)) {
      expect(find.byKey(Key('poder_${p.id}')), findsOneWidget);
    }
    await captura('pet2_poderes');
    await tocar('mascota_panel_combate');
    await captura('pet2_combate');

    await tocar('mascota_vs');
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byType(PantallaCombate), findsOneWidget);
    // Los seis poderes, en una sola fila.
    for (final p in poderesDe(exodia)) {
      expect(find.text(p.nombre.toUpperCase()), findsOneWidget);
    }
    expect(t.getBottomLeft(find.byKey(const Key('poder_5'))).dy - t.getTopLeft(find.byKey(const Key('poder_0'))).dy, lessThan(60));
    await captura('pet3_combate');
    // Turno tras turno con el básico, hasta que alguien gane.
    var capturas = 0;
    for (var k = 0; k < 200 && find.byKey(const Key('combate_final')).evaluate().isEmpty; k++) {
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
