// El boxeo y la pelea callejera: cada uno con lo suyo, y sin cruzarse en línea.
import 'dart:io';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/conexion.dart';
import 'package:iguana/boxeo/modalidad.dart';
import 'package:iguana/boxeo/pantalla_boxeo.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';
import 'package:iguana/boxeo_conexion.dart';
import 'package:iguana/duelo.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda_boxeo.dart';

void main() {
  test('sin combos los golpes salen igual de rápido, pero sin premio', () {
    (List<double>, int, double) tira({required bool combos}) {
      final c = Combate(mio: peleadores[0], suyo: peleadores[1], combos: combos)..cambiarFase(Fase.pelea, 1, 90);
      c.yo.x = -.35;
      c.rival.x = .35;
      final salen = <double>[];
      var vistos = 0;
      const serie = [Golpe.jab, Golpe.recto, Golpe.ganchoIzq];
      for (var t = 0.0; t < 3 && c.yo.serie < 3; t += 1 / 60) {
        // Como quien toca seguido: el que sigue siempre está pedido.
        if (c.yo.enCola == null) c.lanzar(c.yo, serie[c.yo.serie]);
        if (c.yo.serie < 3) c.paso(1 / 60);
        for (final s in c.sucesos) {
          if (s.tipo == 'lanza') salen.add(t);
          if (s.tipo == 'combo') vistos++;
        }
        c.sucesos.clear();
      }
      expect(c.yo.serie, 3);
      return (salen, vistos, c.yo.potencia);
    }

    final con = tira(combos: true), sin = tira(combos: false);
    expect((con.$2, sin.$2), (1, 0));
    expect(sin.$1, con.$1);
    expect(sin.$3, lessThan(con.$3));
  });

  test('las patadas: a la cabeza o al cuerpo, solo en la calle', () {
    Combate pelea({bool patadas = true, bool remoto = false, double d = .8}) {
      final c = Combate(mio: peleadores[0], suyo: peleadores[1], patadas: patadas, remoto: remoto, semilla: 5)..cambiarFase(Fase.pelea, 1, 90);
      c.yo.x = -d / 2;
      c.rival.x = d / 2;
      return c;
    }

    void corre(Combate c, double s) {
      for (var t = 0.0; t < s; t += 1 / 60) {
        c.paso(1 / 60);
      }
    }

    final todas = Golpe.values.where((g) => g.patada).toList();
    expect(todas, [Golpe.frontal, Golpe.circular, Golpe.salto]);
    expect(todas.first.index, Golpe.letalIzq.index + 1, reason: 'por la red viaja el número: van al final');
    for (final g in todas) {
      for (final cuerpo in [false, true]) {
        final c = pelea();
        expect(c.lanzar(c.yo, g, cuerpo: cuerpo), isTrue);
        corre(c, .6);
        expect((c.rival.cabeza < 100, c.rival.cuerpo < 100), (!cuerpo, cuerpo), reason: '$g');
      }
      // Llegan más lejos que cualquier puño.
      expect(Golpe.values.where((x) => !x.patada).every((x) => x.alcance < g.alcance), isTrue);
      // En el boxeo no salen, ni las del rival.
      final c = pelea(patadas: false, remoto: true);
      expect(c.lanzar(c.yo, g), isFalse);
      c.golpeDelRival(1, g, false, 1);
      expect((c.yo.golpe, c.rival.golpe), (null, null));
    }
    // Cada una se esquiva a su manera.
    bool evita(Golpe g, Esquiva e) {
      final c = pelea();
      c.rival
        ..accion = Accion.esquiva
        ..esquiva = e
        ..tAccion = .2;
      return c.rival.evita(g, false);
    }

    expect([for (final g in todas) (evita(g, Esquiva.izquierda), evita(g, Esquiva.abajo), evita(g, Esquiva.atras))], [(true, true, true), (false, true, true), (true, false, true)]);
    // La frontal empuja.
    final c = pelea();
    c.lanzar(c.yo, Golpe.frontal, cuerpo: true);
    corre(c, 1.2);
    expect(c.distancia, closeTo(.8 + Golpe.frontal.empuje, .03));
    // Tapada no duele, pero también mueve.
    final t = pelea();
    t
      ..bloquear(t.rival, true, abajo: true)
      ..lanzar(t.yo, Golpe.frontal, cuerpo: true);
    corre(t, 1.2);
    expect((t.rival.recibido, t.distancia > .85), (0, true));
    // Con el siguiente ya pedido, quien patea sigue al otro y todo el combo alcanza.
    for (final k in Combo.values.where((k) => k.conPatadas)) {
      final c = pelea(d: .72);
      var i = 0;
      for (var s = 0.0; s < 3; s += 1 / 60) {
        if (i < k.golpes.length && c.yo.enCola == null) {
          final antes = c.yo.serie;
          c.lanzar(c.yo, k.golpes[i], cuerpo: k.alCuerpo);
          if (c.yo.serie > antes || c.yo.enCola != null) i++;
        }
        c.rival
          ..accion = Accion.libre
          ..mareo = 0
          ..cabeza = 100
          ..cuerpo = 100;
        c.paso(1 / 60);
      }
      expect(c.yo.conectados, k.golpes.length, reason: k.nombre);
    }
    // Y los combos se pueden hacer con los botones que hay en la calle.
    for (final k in Combo.values) {
      expect(k.golpes, isNot(anyOf(contains(Golpe.upper), contains(Golpe.overhead))));
    }
  });

  test('en línea, los golpes que llegan juntos: en el boxeo guardan su pausa; en la calle salen en ráfaga', () {
    for (final (g, otro) in const [(Golpe.jab, Golpe.jab), (Golpe.jab, Golpe.recto)]) {
      // Lo que tarda quien los tira de verdad, y lo que se ve si llegan todos de golpe.
      List<double> pega({required bool juntos, required bool rafagas}) {
        final c = Combate(mio: peleadores[0], suyo: peleadores[1], remoto: juntos, rafagas: rafagas)..cambiarFase(Fase.pelea, 1, 90);
        c.yo
          ..x = -.35
          ..intocable = 99;
        c.rival.x = .35;
        if (juntos) {
          for (var i = 0; i < 4; i++) {
            c.golpeDelRival(i + 1, i.isEven ? g : otro, false, 1);
          }
        }
        final salen = <double>[];
        for (var t = 0.0; t < 3; t += 1 / 60) {
          if (!juntos && c.rival.serie < 4 && c.rival.enCola == null) c.lanzar(c.rival, c.rival.serie.isEven ? g : otro);
          if (!juntos) c.rival.energia = 100;
          c.paso(1 / 60);
          for (final s in c.sucesos) {
            if (s.tipo == 'lanza' && s.aMi) salen.add(t);
          }
          c.sucesos.clear();
        }
        return [for (var i = 1; i < 4; i++) salen[i] - salen[i - 1]];
      }

      final deVerdad = pega(juntos: false, rafagas: true), boxeo = pega(juntos: true, rafagas: false), calle = pega(juntos: true, rafagas: true);
      for (var i = 0; i < 3; i++) {
        expect(boxeo[i], closeTo(deVerdad[i], .035));
        expect(calle[i], lessThan(deVerdad[i] - .04));
      }
    }
  });

  test('en línea solo se encuentran los de la misma modalidad', () async {
    final s = ServidorLocal();
    ConexionDuelo de(String u) => ConexionDuelo(RedLocal(s, u), nombre: u);
    final a = de('a'), b = de('b'), c = de('c');
    Encuentro? ea, eb;
    unawaited(a.buscar(modalidad: Modalidad.boxeo, peleador: 'joseluis').then((e) => ea = e));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    unawaited(b.buscar(modalidad: Modalidad.calle, peleador: 'yovanny').then((e) => eb = e));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect((ea, eb), (null, null));
    final ec = await c.buscar(modalidad: Modalidad.boxeo, peleador: 'arnaldo');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect((ec!.peleador, ea!.peleador, eb), ('joseluis', 'arnaldo', null));
    // Cancelar quita la sala de su modalidad.
    Iterable<Object?> esperan() => s.salas.values.where((v) => v['estado'] == 'espera').map((v) => v['mision']);
    expect(esperan().single, salaDe(Modalidad.calle));
    await b.cancelar();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(esperan(), isEmpty);
    expect({salaDe(Modalidad.boxeo), salaDe(Modalidad.calle), salaDe(Modalidad.calle, jugadores: 3)}, hasLength(3));
  });

  Future<void> hasta(WidgetTester t, bool Function() f) async {
    for (var i = 0; i < 150 && !f(); i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(f(), isTrue);
  }

  void prepara(WidgetTester t, Map<String, Object> guardado) {
    t.view
      ..physicalSize = const Size(1600, 720)
      ..devicePixelRatio = 2;
    addTearDown(t.view.reset);
    addTearDown(PantallaBoxeoState.olvidar);
    PantallaBoxeoState.olvidar();
    SharedPreferences.setMockInitialValues(guardado);
  }

  bool hay(String k) => find.byKey(Key(k)).evaluate().isNotEmpty;

  testWidgets('el boxeo: solo lo del boxeo, aunque en la calle tenga otra cosa puesta', (t) async {
    // En la calle: guantes de muay thai, cabezal, guardacamisa, mono y el Letal.
    final deCalle = const Atuendo(4, 3, tipoGuante: 2, cabezal: 3, camisa: 2, mono: 3);
    prepara(t, {'boxeo_ficha_yovanny': '${deCalle.codigo}|letal'});
    final llave = GlobalKey<PantallaBoxeoState>();
    await t.pumpWidget(MaterialApp(home: PantallaBoxeo(key: llave, modalidad: Modalidad.boxeo, sonido: false)));
    await t.pump();
    await t.pump();
    expect(hay('boxeo_combos'), isFalse);
    // Con el botón de la opción se pasa por todas, y vuelve a la primera.
    final vistos = <int>[];
    for (var i = 0; i < 6; i++) {
      final g = [for (var k = 0; k < 9; k++) if (hay('ropero_$k')) k].single;
      vistos.add(g);
      await t.tap(find.byKey(Key('ropero_$g')));
      await t.pump();
    }
    expect(vistos, [0, 1, 2, 3, 4, 5], reason: 'ni cabezal, ni poder, ni lugar');
    expect(hay('ropero_0'), isTrue);
    await verGrupo(t, 1);
    await t.pump();
    expect((hay('tipoguante_0'), hay('guante_3')), (false, true));
    await irA(t, 'yovanny');
    await t.tap(find.byKey(const Key('boxeo_practicar')));
    await hasta(t, () => hay('golpe_jab'));
    final st = llave.currentState!, c = st.combate!;
    expect((c.yo.p.id, c.yo.habilidad, c.rival.habilidad), ('yovanny', null, null));
    expect((c.yo.conCombos, c.rival.conCombos, st.lugar), (false, false, Escenario.estadio));
    final (mia, suya) = st.ropas;
    expect((mia.pantalon, mia.guante, mia.tipoGuante, mia.cabezal, mia.camisa, mia.mono), (4, 3, 0, 0, 0, 0));
    expect((suya.tipoGuante, suya.cabezal), (0, 0));
    expect(hay('habilidad'), isFalse);
    expect(hay('golpe_volado'), isTrue);
    expect((hay('golpe_upper'), hay('golpe_overhead'), hay('golpe_frontal'), hay('golpe_circular'), hay('golpe_salto')), (true, true, false, false, false));
    // Lo de la calle queda como estaba.
    final p = await SharedPreferences.getInstance();
    expect(p.getString('boxeo_ficha_yovanny'), '${deCalle.codigo}|letal');
    expect(p.getString('boxeo_ficha_ring_yovanny'), '${deCalle.deBoxeo.codigo}|');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('la calle: la ropa queda guardada aunque se salga sin pelear', (t) async {
    prepara(t, {});
    var llave = GlobalKey<PantallaBoxeoState>();
    Future<void> abrir() async {
      llave = GlobalKey<PantallaBoxeoState>();
      await t.pumpWidget(MaterialApp(home: PantallaBoxeo(key: llave, modalidad: Modalidad.calle, sonido: false, conexion: ConexionDuelo(RedLocal(ServidorLocal(), 'a'), nombre: 'Ana'))));
      await t.pump();
      await t.pump();
    }

    await abrir();
    for (final (g, k) in const [(9, 'mono_4'), (10, 'camisa_7'), (0, 'short_3')]) {
      await verGrupo(t, g);
      await t.pump();
      await t.ensureVisible(find.byKey(Key(k)));
      await t.tap(find.byKey(Key(k)));
      await t.pump();
    }
    await t.pumpWidget(const SizedBox());
    final p = await SharedPreferences.getInstance();
    final guardada = Atuendo.leer(p.getString('boxeo_ficha_joseluis')!.split('|').first, const Atuendo(0, 0));
    expect((guardada.mono, guardada.camisa, guardada.pantalon), (4, 7, 3));
    // Como si se cerrara la app y se volviera a abrir.
    PantallaBoxeoState.olvidar();
    await abrir();
    await t.tap(find.byKey(const Key('boxeo_practicar')));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byKey(const Key('practica_1v1')));
    await hasta(t, () => hay('golpe_jab'));
    final mia = llave.currentState!.ropas.$1;
    expect((mia.mono, mia.camisa, mia.pantalon), (4, 7, 3));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('la calle: tres patadas en vez del uppercut y el overhead, sin botones encimados', (t) async {
    prepara(t, {});
    final llave = GlobalKey<PantallaBoxeoState>();
    await t.pumpWidget(MaterialApp(home: PantallaBoxeo(key: llave, modalidad: Modalidad.calle, sonido: false, conexion: ConexionDuelo(RedLocal(ServidorLocal(), 'a'), nombre: 'Ana'))));
    await t.pump();
    await t.pump();
    // Abajo: el apodo a la izquierda, y a la derecha las tres maneras de pelear.
    expect((find.text('Practicar').evaluate().length, find.text('1 vs 1').evaluate().length, find.text('1 vs 2').evaluate().length), (1, 1, 1));
    Rect donde(String k) => t.getRect(find.byKey(Key(k)));
    expect(donde('apodo').left, lessThan(40));
    expect(donde('boxeo_practicar').left, greaterThan(350));
    expect(donde('boxeo_linea').left, greaterThan(donde('boxeo_practicar').right));
    expect(donde('boxeo_trio').left, greaterThan(donde('boxeo_linea').right));
    await t.tap(find.byKey(const Key('boxeo_practicar')));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byKey(const Key('practica_1v1')));
    await hasta(t, () => hay('golpe_jab'));
    const todos = ['golpe_jab', 'golpe_recto', 'golpe_gancho', 'golpe_volado', 'golpe_frontal', 'golpe_circular', 'golpe_salto', 'bloqueo', 'correr'];
    expect((hay('golpe_upper'), hay('golpe_overhead'), hay('esquiva')), (false, false, false));
    for (final a in todos) {
      for (final b in todos.where((b) => b != a)) {
        final x = donde(a), y = donde(b);
        expect((x.center - y.center).distance, greaterThan((x.width + y.width) / 2 + 3), reason: '$a y $b');
      }
    }
    final c = llave.currentState!.combate!;
    c.cambiarFase(Fase.pelea, 1, 90);
    c.yo.x = -.4;
    c.rival.x = .4;
    // Al cuerpo, con su botón de encima de la palanca.
    await t.tap(find.byKey(const Key('al_cuerpo')));
    await t.pump(const Duration(milliseconds: 50));
    for (final (k, g) in const [('golpe_frontal', Golpe.frontal), ('golpe_circular', Golpe.circular), ('golpe_salto', Golpe.salto)]) {
      c.yo.golpe = null;
      await t.tap(find.byKey(Key(k)));
      expect((c.yo.golpe, c.yo.alCuerpo), (g, true));
    }
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('la calle: practicar 1 vs 2, todos contra todos con dos máquinas', (t) async {
    prepara(t, {});
    final llave = GlobalKey<PantallaBoxeoState>();
    await t.pumpWidget(MaterialApp(home: PantallaBoxeo(key: llave, modalidad: Modalidad.calle, sonido: false)));
    await t.pump();
    await t.pump();
    await t.tap(find.byKey(const Key('boxeo_practicar')));
    await t.pump(const Duration(milliseconds: 400));
    expect((hay('practica_1v1'), hay('practica_1v2')), (true, true));
    await t.tap(find.byKey(const Key('practica_1v2')));
    await hasta(t, () => hay('golpe_jab'));
    final st = llave.currentState!, c = st.combate!;
    expect((c.trio, c.otros.length), (true, 2));
    expect({c.yo.p.id, c.rival.p.id, c.otros[1].p.id}.length, 3);
    expect(hay('presenta_tercero'), isTrue);
    // Pelean un rato los tres sin que nada falle; el que queda noqueado sale y la pelea sigue.
    c.cambiarFase(Fase.pelea, 1, 90);
    for (var i = 0; i < 120; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    c.otros[1]
      ..accion = Accion.ko
      ..conteo = 10;
    await t.pump(const Duration(milliseconds: 16));
    await t.pump(const Duration(milliseconds: 16));
    expect((c.otros[1].fuera, c.otros[1].lugar, c.fase), (true, 3, Fase.pelea));
    expect(find.textContaining('queda fuera'), findsOneWidget);
    c.rival
      ..accion = Accion.ko
      ..conteo = 10;
    for (var i = 0; i < 200; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    expect((c.fase, c.resultado, c.yo.lugar), (Fase.fin, Final.gana, 1));
    expect(find.textContaining('1.º lugar'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('buscando pelea: al salir de la aplicación deja la sala, y al volver busca otra vez', (t) async {
    prepara(t, {});
    final s = ServidorLocal();
    await t.pumpWidget(MaterialApp(home: PantallaBoxeo(modalidad: Modalidad.calle, sonido: false, conexion: ConexionDuelo(RedLocal(s, 'a'), nombre: 'Ana'))));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('boxeo_trio')));
    await t.pump(const Duration(milliseconds: 100));
    expect(s.salas.length, 1);
    // Se va a escribir a otra parte: nadie debe encontrarse con quien no está mirando.
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump(const Duration(milliseconds: 50));
    expect(s.salas, isEmpty);
    expect(find.text('Cancelar'), findsOneWidget, reason: 'sigue en la pantalla de espera');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump(const Duration(milliseconds: 50));
    expect(s.salas.length, 1);
    expect(find.text('En la sala: 1 de 3. Esperando a otros dos jugadores…'), findsOneWidget);
    await t.tap(find.text('Cancelar'));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump(const Duration(milliseconds: 50));
    expect(s.salas, isEmpty);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('la calle 1 vs 2 en línea: espera a los tres y pelean en el mismo escenario', (t) async {
    prepara(t, {});
    final s = ServidorLocal(), llave = GlobalKey<PantallaBoxeoState>();
    await t.pumpWidget(MaterialApp(home: PantallaBoxeo(key: llave, modalidad: Modalidad.calle, sonido: false, conexion: ConexionDuelo(RedLocal(s, 'a'), nombre: 'Ana'))));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('boxeo_trio')));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('En la sala: 1 de 3. Esperando a otros dos jugadores…'), findsOneWidget);
    final es = <Encuentro?>[];
    for (final (u, p) in [('b', 'arnaldo'), ('c', 'darianny')]) {
      unawaited(ConexionDuelo(RedLocal(s, u), nombre: u).buscar(modalidad: Modalidad.calle, peleador: p, apodo: 'Apodo $u', escenario: 'vistaHermosa', jugadores: 3).then(es.add));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 16));
    }
    await hasta(t, () => es.length == 2 && hay('golpe_jab'));
    final st = llave.currentState!, c = st.combate!;
    expect((c.trio, c.yo.puesto, c.anfitrion), (true, 0, true));
    expect({c.rival.p.id, c.otros[1].p.id}, {'arnaldo', 'darianny'});
    expect([for (final e in es) e!.puesto]..sort(), [1, 2]);
    expect(st.lugar, isNot(Escenario.estadio));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('el boxeo en línea: ni el rival trae ropa, poder o lugar de la calle', (t) async {
    prepara(t, {});
    final s = ServidorLocal(), llave = GlobalKey<PantallaBoxeoState>();
    final otro = ConexionDuelo(RedLocal(s, 'b'), nombre: 'Beto');
    Encuentro? e;
    unawaited(otro.buscar(modalidad: Modalidad.boxeo, peleador: 'arnaldo', atuendo: const Atuendo(1, 1, tipoGuante: 3, cabezal: 2).codigo, escenario: 'calle', habilidad: 'letal').then((x) => e = x));
    await t.pumpWidget(MaterialApp(home: PantallaBoxeo(key: llave, modalidad: Modalidad.boxeo, sonido: false, conexion: ConexionDuelo(RedLocal(s, 'a'), nombre: 'Ana'))));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('boxeo_linea')));
    await hasta(t, () => e != null && hay('golpe_jab'));
    final st = llave.currentState!, c = st.combate!;
    expect((c.anfitrion, c.rival.p.id, c.rival.habilidad, c.rival.conCombos, st.lugar), (false, 'arnaldo', null, false, Escenario.estadio));
    expect((st.ropas.$2.tipoGuante, st.ropas.$2.cabezal), (0, 0));
    expect((e!.escenario, e!.habilidad), ('estadio', ''));
    await t.pumpWidget(const SizedBox());
    await t.runAsync(e!.canal.salir);
    await t.pump(const Duration(seconds: 20));
  });

  testWidgets('el carrusel: con el dedo o las flechas, el que se ve es el escogido', (t) async {
    prepara(t, {});
    await t.pumpWidget(const MaterialApp(home: PantallaBoxeo(modalidad: Modalidad.calle, sonido: false)));
    await t.pump();
    Future<void> asienta() async {
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    expect(hay('boxeador_joseluis'), isTrue);
    expect((hay('lugar_calle'), hay('lugar_vistaHermosa'), hay('lugar_estadio')), (true, true, false), reason: 'el ring es solo del boxeo');
    await t.fling(find.byKey(const Key('boxeadores')), const Offset(-200, 0), 1200);
    await asienta();
    expect((hay('boxeador_joseluis'), hay('boxeador_yovanny')), (false, true));
    // Hacia atrás da la vuelta: antes del primero está el último.
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byKey(const Key('boxeador_antes')));
      await asienta();
    }
    expect(hay('boxeador_${peleadores.last.id}'), isTrue);
    // Lo del lado: con las flechas o pasando el dedo por los ítems.
    // En la calle el orden es: lugar, poder, short, mono, camisa...
    await t.tap(find.byKey(const Key('ropero_despues')));
    await t.pump();
    expect((hay('ropero_6'), hay('poder_letal')), (true, true));
    await t.tap(find.byKey(const Key('ropero_despues')));
    await t.pump();
    expect((hay('ropero_0'), hay('short_0')), (true, true));
    await t.fling(find.byKey(const Key('short_9')), const Offset(150, 0), 1200);
    await asienta();
    expect((hay('ropero_6'), hay('poder_letal')), (true, true));
    await t.tap(find.byKey(const Key('ropero_antes')));
    await t.pump();
    expect((hay('ropero_8'), hay('lugar_calle')), (true, true));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  for (final tam in const [Size(568, 320), Size(640, 360), Size(1280, 800)]) {
    testWidgets('cabe en ${tam.width.round()}x${tam.height.round()}', (t) async {
      prepara(t, {'boxeo_ganadas': 123, 'boxeo_perdidas': 45, 'boxeo_apodo': 'Brazos de águil'});
      t.view
        ..physicalSize = tam
        ..devicePixelRatio = 1;
      for (final m in Modalidad.values) {
        await t.pumpWidget(MaterialApp(home: PantallaBoxeo(key: ValueKey(m), modalidad: m, sonido: false)));
        for (var i = 0; i < 9; i++) {
          await t.pump(const Duration(milliseconds: 50));
          await t.tap(find.byKey(const Key('ropero_despues')));
        }
        await t.pump();
        expect(t.takeException(), isNull);
      }
      await t.pumpWidget(const SizedBox());
    });
  }

  test('cada modalidad trae su música y su fondo', () {
    for (final m in Modalidad.values) {
      final musica = File('assets/boxeo/musica_${m.name}.ogg');
      expect(String.fromCharCodes(musica.readAsBytesSync().take(4)), 'OggS');
      expect(musica.lengthSync(), lessThan(1500000));
      expect(File('assets/boxeo/fondo_${m.name}.webp').existsSync(), isTrue);
    }
  });
}
