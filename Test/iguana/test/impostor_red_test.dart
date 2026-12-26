// El Impostor en línea: las salas con código, y que todos los teléfonos vean lo mismo.
import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/conexion.dart';
import 'package:iguana/boxeo/impostor/conexion_impostor.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo_conexion.dart';
import 'package:iguana/duelo.dart';

const dt = 1 / 60;
MiFicha ficha(int i) => (peleador: peleadores[i % peleadores.length].id, atuendo: const Atuendo(3, 2).deCalle.codigo, apodo: 'J$i', habilidad: '');
Future<void> un([int ms = 5]) => Future<void>.delayed(Duration(milliseconds: ms));

/// Una red sin reloj de pared: cada mensaje llega [retardo] segundos después (del juego), y en orden.
class Aire {
  Aire(this.retardo);
  final double retardo;
  double ahora = 0;
  final canales = <CanalAire>[];
  final cola = <(double, CanalAire, Mensaje)>[];
  void pasar() {
    while (cola.isNotEmpty && cola.first.$1 <= ahora) {
      final (_, a, m) = cola.removeAt(0);
      if (!a.cerrado) a.salida.add(m);
    }
  }
}

class CanalAire implements CanalBoxeo {
  CanalAire(this.aire, this.puesto) {
    aire.canales.add(this);
  }
  final Aire aire;
  final int puesto;
  final salida = StreamController<Mensaje>.broadcast(sync: true);
  bool cerrado = false, mudo = false;
  void _manda(Mensaje m) {
    if (cerrado || mudo) return;
    for (final o in aire.canales) {
      if (!identical(o, this) && !o.mudo) aire.cola.add((aire.ahora + aire.retardo, o, m));
    }
  }

  @override
  Stream<Mensaje> get mensajes => salida.stream;
  @override
  int? get hora => (aire.ahora * 1000).round() + 5000;
  @override
  void estado(List<int> d) => _manda(MensajeEstado([...d], puesto));
  @override
  void golpe(List<int> d) => _manda(MensajeGolpe([...d], puesto));
  @override
  void resultado(List<int> d) => _manda(MensajeResultado([...d], puesto));
  @override
  Future<void> salir() async {
    _manda(MensajeSeFue(puesto));
    cerrado = true;
  }
}

/// [personas] con su teléfono, y [maquinas] que lleva el primero (como PantallaImpostor._empezarEnLinea).
class MesaMixta {
  MesaMixta(this.personas, int maquinas, int semilla, {double retardo = .15}) : aire = Aire(retardo) {
    final n = personas + maquinas, azar = Random(semilla), ropas = Atuendo.variosDistintos([for (var i = 0; i < n; i++) Atuendo.alAzar(azar).deCalle], semilla);
    CombateImpostor de(int p) => CombateImpostor(mio: peleadores[p], rivales: [for (var i = 0; i < n; i++) if (i != p) peleadores[i]], semillaPartida: semilla, puesto: p, remoto: true, habilidades: [for (var i = 1; i < n; i++) null], ropas: ropas);
    for (var p = 0; p < personas; p++) {
      final c = de(p), x = Cruce(CanalAire(aire, p), maquinas: [for (var i = personas; i < n; i++) i], lleva: 0, yo: p);
      cs.add(c);
      cruces.add(x);
      es.add(EnlaceImpostor(c, x.mio));
      ms.add(MaquinaImpostor(c, c.yo));
      if (p == 0) bots.addAll([for (var i = personas; i < n; i++) TelefonoMaquina(de(i), x.canalDe(i))]);
    }
  }
  final int personas;
  final Aire aire;
  final cs = <CombateImpostor>[], es = <EnlaceImpostor>[], ms = <MaquinaImpostor>[], cruces = <Cruce>[], bots = <TelefonoMaquina>[];
  final fuera = <int>{};
  var _turno = false;

  void paso() {
    aire.ahora += dt;
    for (var p = 0; p < personas; p++) {
      if (fuera.contains(p)) continue;
      ms[p].paso(dt);
      if (!es[p].listo && cs[p].fase == Fase.presentacion) cs[p].restante = segundosPresentacion;
      if (p == 0) {
        _turno = !_turno;
        for (final (i, b) in bots.indexed) {
          if (i.isEven == _turno) b.paso(1 / 30);
        }
      }
      cruces[p].pasar(dt);
      cs[p].paso(dt);
      es[p].cuadro(dt);
      cs[p].sucesos.clear();
    }
    aire.pasar();
  }
}

class Mesa {
  Mesa(this.n, int semilla, {double retardo = .15}) : aire = Aire(retardo) {
    final azar = Random(semilla), ropas = Atuendo.variosDistintos([for (var i = 0; i < n; i++) Atuendo.alAzar(azar).deCalle], semilla);
    for (var p = 0; p < n; p++) {
      final c = CombateImpostor(mio: peleadores[p], rivales: [for (var i = 0; i < n; i++) if (i != p) peleadores[i]], semillaPartida: semilla, puesto: p, remoto: true, habilidades: [for (var i = 1; i < n; i++) null], ropas: ropas);
      cs.add(c);
      final canal = CanalAire(aire, p);
      canales.add(canal);
      es.add(EnlaceImpostor(c, canal));
      ms.add(MaquinaImpostor(c, c.yo));
    }
  }
  final int n;
  final Aire aire;
  final cs = <CombateImpostor>[], es = <EnlaceImpostor>[], ms = <MaquinaImpostor>[], canales = <CanalAire>[];
  final fuera = <int>{};

  void paso({bool maquinas = true}) {
    aire.ahora += dt;
    for (var p = 0; p < n; p++) {
      if (fuera.contains(p)) continue;
      if (maquinas) ms[p].paso(dt);
      if (!es[p].listo && cs[p].fase == Fase.presentacion) cs[p].restante = segundosPresentacion;
      cs[p].paso(dt);
      es[p].cuadro(dt);
      cs[p].sucesos.clear();
    }
    aire.pasar();
  }

  Iterable<CombateImpostor> get vivos => [for (var p = 0; p < n; p++) if (!fuera.contains(p)) cs[p]];
  static String gemas(CombateImpostor c) => c.gemas.map((g) => '${g.sitio.name}${g.dueno}').join(' ');
}

void main() {
  test('las salas: con código, cualquiera, el anfitrión decide, y no se cruzan', () async {
    final s = ServidorLocal();
    ConexionImpostorDuelo tel(int i) => ConexionDuelo(RedLocal(s, 'u$i'), nombre: 'x').impostor;
    final a = await tel(0).crear(ficha(0));
    expect(a.codigo, matches(RegExp(r'^[A-Z]{4}$')));
    final b = await tel(1).entrar(a.codigo.toLowerCase(), ficha(1));
    // Quien busca cualquiera no cae en una con código.
    final z = await tel(8).cualquiera(ficha(8)), y = await tel(9).cualquiera(ficha(9));
    expect(z.codigo, isNot(a.codigo));
    expect(y.codigo, z.codigo);
    await un();
    expect(a.mando, isTrue);
    expect(b.mando, isFalse);
    expect(await a.empezar(), isFalse, reason: 'hacen falta tres');
    final d = [for (var i = 2; i < 6; i++) await tel(i).entrar(a.codigo, ficha(i))];
    await un();
    expect(a.gente.value.map((e) => e.apodo), ['J0', 'J1', 'J2', 'J3', 'J4', 'J5']);
    await expectLater(tel(7).entrar(a.codigo, ficha(7)), throwsA(isA<NoSePudo>().having((e) => e.porque, 'porque', contains('llena'))));
    await expectLater(tel(7).entrar('ZZZZ', ficha(7)), throwsA(isA<NoSePudo>().having((e) => e.porque, 'porque', contains('No hay'))));
    // Se va el anfitrión: manda el que sigue, y su puesto queda libre.
    await a.salir();
    await un();
    expect(b.mando, isTrue);
    final x = await tel(7).entrar(a.codigo, ficha(7));
    await un();
    expect(await d[0].empezar(), isFalse, reason: 'solo el anfitrión');
    expect(x.mando || b.mando, isTrue);
    final jefe = x.mando ? x : b;
    expect(await jefe.empezar(), isTrue);
    final ps = [for (final q in [x, b, ...d]) await q.empieza.timeout(const Duration(seconds: 2))];
    expect({for (final p in ps) p!.puesto}, {0, 1, 2, 3, 4, 5});
    expect({for (final p in ps) p!.semilla}.length, 1);
    expect(ps.every((p) => p!.otros.length == 5), isTrue);
    await expectLater(tel(8).entrar(a.codigo, ficha(8)), throwsA(isA<NoSePudo>().having((e) => e.porque, 'porque', contains('ya empezó'))));
    // Un rato después, el grupo vuelve al mismo código.
    s.hora = () => DateTime.now().millisecondsSinceEpoch + 60000;
    final otra = await tel(3).entrar(a.codigo, ficha(3), vuelve: true);
    final otro = await tel(4).entrar(a.codigo, ficha(4), vuelve: true);
    await un();
    expect(otra.gente.value.length, 2);
    for (final q in [otra, otro, z, y]) {
      await q.salir();
    }
    await un();
    expect(s.salas.values.where((v) => v['estado'] == 'espera'), isEmpty);
  });

  test('a uno se le cae la red en la sala: vuelve a su sitio solo', () async {
    final s = ServidorLocal(), red = RedLocal(s, 'b');
    final a = await ConexionDuelo(RedLocal(s, 'a'), nombre: 'x').impostor.crear(ficha(0));
    final b = await ConexionDuelo(red, nombre: 'x').impostor.entrar(a.codigo, ficha(1));
    await un();
    red.cortar();
    await un();
    expect(a.gente.value.length, 1);
    red.volver();
    b.latir();
    await un(20);
    expect(a.gente.value.length, 2);
    expect(b.gente.value.length, 2);
    await b.salir();
    await a.salir();
  });

  for (final n in const [3, 6]) {
    test('$n teléfonos ven lo mismo: gemas, votos, muertos y final', () {
      final m = Mesa(n, 40 + n);
      var distinto = 0.0, peor = 0.0, t = 0.0;
      for (; t < 900 && m.cs.any((c) => c.fase != Fase.fin); t += dt) {
        m.paso();
        final iguales = {for (final c in m.vivos) Mesa.gemas(c)}.length == 1 && {for (final c in m.vivos) (c.muertos.toList()..sort()).join()}.length == 1;
        distinto = iguales ? 0 : distinto + dt;
        peor = max(peor, distinto);
      }
      // ignore: avoid_print
      print('$n: ${m.cs.first.fin} en el round ${m.cs.first.asalto}; lo más que estuvieron distintos: ${peor.toStringAsFixed(2)} s');
      expect({for (final c in m.cs) c.fin}.length, 1);
      expect(m.cs.first.fin, isNotNull);
      expect(peor, lessThan(2.5));
      for (final c in m.cs) {
        expect(c.resultado, c.soyImpostor == c.fin!.impostor ? Final.gana : Final.pierde);
      }
    }, timeout: const Timeout(Duration(minutes: 4)));
  }

  for (final (n, s) in const [(2, 51), (4, 52), (4, 57)]) {
    test('$n personas y ${6 - n} máquinas en línea ($s): todos ven lo mismo hasta el final', () {
      final m = MesaMixta(n, 6 - n, s);
      var distinto = 0.0, peor = 0.0, t = 0.0, golpes = 0;
      final todos = [...m.cs, for (final b in m.bots) b.c];
      final caidas = <int>{};
      for (; t < 900 && todos.any((c) => c.fase != Fase.fin); t += dt) {
        m.paso();
        final iguales = {for (final c in todos) Mesa.gemas(c)}.length == 1 && {for (final c in todos) (c.muertos.toList()..sort()).join()}.length == 1;
        distinto = iguales ? 0 : distinto + dt;
        peor = max(peor, distinto);
        for (final b in m.cs.last.todos.skip(n)) {
          if (b.golpe != null) golpes++;
          if (!b.enPie) caidas.add(b.puesto);
        }
      }
      // ignore: avoid_print
      print('$n y ${6 - n}: ${m.cs.first.fin} en el round ${m.cs.first.asalto}; distintos ${peor.toStringAsFixed(2)} s; las máquinas, vistas desde el otro teléfono: golpes $golpes, caídas $caidas');
      expect({for (final c in todos) c.fin}.length, 1);
      expect(m.cs.first.fin, isNotNull);
      expect(peor, lessThan(2.5));
      expect(golpes, greaterThan(0));
      expect(todos.where((c) => c.soyImpostor).length, 1);
    }, timeout: const Timeout(Duration(minutes: 4)));
  }

  test('se va el que lleva las máquinas: se van con él, y los demás siguen', () async {
    final m = MesaMixta(4, 2, 53);
    for (var i = 0; i < 60 * 20; i++) {
      m.paso();
    }
    await m.es.first.cerrar();
    m.fuera.add(0);
    for (var i = 0; i < 60 * 3; i++) {
      m.paso();
    }
    for (final c in m.cs.skip(1)) {
      expect(c.todos[0].fuera && c.todos[4].fuera && c.todos[5].fuera, isTrue);
    }
    expect({for (final c in m.cs.skip(1)) c.fase}.length, 1);
  });

  test('la sala de dos se completa con cuatro máquinas; uno solo no puede', () async {
    final s = ServidorLocal();
    ConexionImpostorDuelo tel(int i) => ConexionDuelo(RedLocal(s, 'u$i'), nombre: 'x').impostor;
    final a = await tel(0).crear(ficha(0));
    await un();
    expect(await a.empezar(completa: true), isFalse);
    final b = await tel(1).entrar(a.codigo, ficha(1));
    await un();
    expect(await a.empezar(), isFalse);
    expect(await a.empezar(completa: true), isTrue);
    for (final (i, q) in [a, b].indexed) {
      final p = await q.empieza.timeout(const Duration(seconds: 2));
      expect((p!.maquinas, p.otros.length, p.puesto), (4, 1, i));
    }
  });

  test('se va el anfitrión: la partida sigue, sus gemas quedan en el piso y nadie revive', () async {
    final m = Mesa(5, 91);
    // Que el que se va no sea el impostor.
    if (m.cs.first.soyImpostor) return fail('otra semilla');
    for (var i = 0; i < 60 * 20; i++) {
      m.paso(maquinas: false);
    }
    expect(m.cs.every((c) => c.fase == Fase.pelea), isTrue);
    m.cs.first.gemas.first.enElBolso(0);
    m.cs.first.cambio = true;
    for (var i = 0; i < 60; i++) {
      m.paso(maquinas: false);
    }
    expect(m.cs[3].llevaGemas(m.cs[3].todos[0]), isTrue);
    await m.es.first.cerrar();
    m.fuera.add(0);
    for (var i = 0; i < 60 * 3; i++) {
      m.paso(maquinas: false);
    }
    for (final c in m.vivos) {
      expect(c.todos[0].fuera, isTrue);
      expect(c.gemas.first.sitio, SitioGema.piso);
      expect(c.fase, Fase.pelea);
    }
    expect(m.cs[1].anfitrion, isTrue);
    for (var i = 0; i < 60 * 130; i++) {
      m.paso(maquinas: false);
    }
    expect({for (final c in m.vivos) (c.asalto, c.fase)}.length, 1);
    expect(m.cs[2].asalto, 2);
  });
}
