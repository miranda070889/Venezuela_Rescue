// El Rally en línea: salas con código y colores, y cuatro teléfonos que ven la misma carrera con la red lenta.
import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/duelo.dart';
import 'package:iguana/rally/carrera.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';
import 'package:iguana/rally_conexion.dart';

/// Una red sin reloj de pared: cada mensaje llega un rato después.
class Aire {
  Aire(this.retardo, this.azar);
  final double retardo;
  final Random azar;
  double ahora = 0;
  final canales = <CanalAire>[];
  final cola = <(double, CanalAire, Evento, String)>[];
  void pasar() {
    for (final m in cola.where((m) => m.$1 <= ahora).toList()) {
      cola.remove(m);
      final c = m.$2;
      if (c.lento && m.$3 is PoseRival) {
        if (ahora - (c.ultima[m.$4] ?? -9) < 1) continue;
        c.ultima[m.$4] = ahora;
      }
      if (!c.cortado) c.salida.add(m.$3..de = m.$4);
    }
  }
}

class CanalAire implements Partida {
  CanalAire(this.aire, this.uid) {
    aire.canales.add(this);
  }
  final Aire aire;
  final String uid;
  bool cortado = false;
  final salida = StreamController<Evento>.broadcast(sync: true);
  void _manda(Evento Function() e, {bool pose = false}) {
    if (cortado) return;
    for (final o in aire.canales) {
      // La pose se pisa: una de cada veinte se pierde.
      if (identical(o, this) || (pose && aire.azar.nextInt(20) == 0)) continue;
      aire.cola.add((aire.ahora + aire.retardo * (pose ? .8 + aire.azar.nextDouble() * .5 : 1.3), o, e(), uid));
    }
  }

  @override
  Stream<Evento> get eventos => salida.stream;
  @override
  void enviarPose(List<int> d) => _manda(() => PoseRival([...d]), pose: true);
  @override
  void enviarTiro(List<int> d) => _manda(() => TiroRival([...d]));
  @override
  void enviarBala(List<int> d) => _manda(() => BalaRival([...d]));

  /// Una pose de cada quien por segundo.
  @override
  void despacio() => lento = true;
  bool lento = false;
  final ultima = <String, double>{};
  @override
  Future<void> salir() async => _manda(RivalSeFue.new);
}

class Mesa {
  Mesa(int n, double retardo, {int etapas = 1, this.ultra}) : aire = Aire(retardo, Random(4)) {
    final c = [for (var i = 0; i < n; i++) Corredor('J$i', Color4.values[i], uid: 'u$i')];
    cs = [for (var i = 0; i < n; i++) Carrera(corredores: c, yo: i, etapasTotal: etapas, semilla: 9, hora: () => (aire.ahora * 1000).round() + 5000, canal: CanalAire(aire, 'u$i'), solo: i == ultra)];
    for (final x in cs) {
      x.alCambiarPista = x.estoyListo;
      x.estoyListo();
    }
  }
  final Aire aire;

  /// Quién corre en Ultra light.
  final int? ultra;
  late final List<Carrera> cs;
  final choferes = <int, Chofer>{};
  double peor = 0, encima = 0;
  int choques = 0;
  void paso() {
    aire
      ..ahora += pasoFisica
      ..pasar();
    for (final (i, c) in cs.indexed) {
      if (aire.canales[i].cortado) continue;
      final ch = identical(choferes[i]?.auto, c.mio) ? choferes[i]! : choferes[i] = Chofer(c.mio, 1 - i * .3, i);
      ch.pensar(c.autos);
      c.mandos
        ..giro = ch.mandos.giro
        ..acelera = ch.mandos.acelera
        ..frena = ch.mandos.frena
        ..turbo = ch.mandos.turbo;
      c.paso();
      for (final a in c.autos) {
        if (a.id == i) choques += a.sucesos.where((s) => s.$1 == Suceso.golpe).length;
        a.sucesos.clear();
      }
      for (var k = 0; k < c.jugadores; k++) {
        if (k == i || !c.presente(k) || k == ultra || i == ultra) continue;
        if (c.momento == Momento.corre && c.etapa == cs[k].etapa && !aire.canales[k].cortado) {
          final a = c.autos[k], b = cs[k].autos[k];
          peor = max(peor, sqrt(pow(a.x - b.x, 2) + pow(a.z - b.z, 2)));
        }
        final s = Auto.separacion(c.mio, c.autos[k]);
        if (s != null && c.mio.fantasma <= 0 && c.autos[k].fantasma <= 0 && (c.mio.y - c.autos[k].y).abs() < 1.2) encima = max(encima, s.$3);
      }
    }
  }
}

Future<void> un([int ms = 5]) => Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  for (final (n, retardo) in [(4, .08), (4, .15), (3, .30)]) {
    test('$n teléfonos con ${(retardo * 1000).round()} ms: misma tabla, y nadie se atraviesa', () {
      final m = Mesa(n, retardo);
      var t = 0;
      while (m.cs.any((c) => c.momento != Momento.podio) && t++ < 60 * 540) {
        m.paso();
      }
      final tabla = [for (final c in m.cs) [for (var i = 0; i < n; i++) c.campeonato.total(i)]];
      // ignore: avoid_print
      print('$n con $retardo: $tabla, tiempos ${m.cs.first.campeonato.etapas}, peor diferencia ${m.peor.toStringAsFixed(1)} m, encima ${m.encima.toStringAsFixed(2)} m, golpes ${m.choques}');
      expect(m.cs.every((c) => c.momento == Momento.podio), true);
      expect(tabla.every((x) => '$x' == '${tabla.first}'), true);
      expect(tabla.first.reduce(min), inInclusiveRange(220000, 390000));
      expect(m.encima, lessThan(.25));
    });
  }

  test('Ultra light: con ese auto no choca nadie, entre los demás todo sigue igual, y la tabla es la misma para todos', () {
    final m = Mesa(3, .1, ultra: 2);
    for (var t = 0; t < 60 * 30 && !m.cs.every((c) => c.momento == Momento.corre && c.reloj > 3000 && c.mio.fantasma <= 0 && [0, 1].every((i) => c.autos[i].fantasma <= 0)); t++) {
      m.paso();
    }
    // [quien] tiene encima a [otro]: ¿chocan?
    bool chocan(int quien, int otro) {
      final a = m.cs[quien].mio, o = m.cs[quien].autos[otro], x = a.x, z = a.z, y = a.y;
      a
        ..x = o.x + .5
        ..y = o.y
        ..z = o.z;
      final antes = (a.x, a.z);
      a.chocar(o);
      final si = (a.x, a.z) != antes;
      a
        ..x = x
        ..y = y
        ..z = z;
      return si;
    }

    // En los otros teléfonos se le atraviesa; entre ellos dos sí se chocan.
    expect([chocan(0, 2), chocan(1, 2)], [false, false]);
    expect([chocan(0, 1), chocan(1, 0)], [true, true]);
    var sinEl = 0;
    for (var t = 0; t < 60 * 540 && m.cs.any((c) => c.momento != Momento.podio); t++) {
      m.paso();
      if (m.cs.every((c) => c.momento == Momento.corre) && [0, 1].any((i) => m.cs[i].autos[2].fantasma <= 0)) sinEl++;
    }
    expect(sinEl, 0);
    expect(m.encima, lessThan(.25));
    final tabla = [for (final c in m.cs) '${[for (var i = 0; i < 3; i++) c.campeonato.total(i)]}'];
    expect(tabla.toSet().length, 1);
    expect(m.cs.every((c) => c.campeonato.etapas[0]!.every((x) => x != null)), true);
  });

  test('el informe de cada etapa es el mismo en todos los teléfonos, y en Ultra light la tabla de la carrera va al día', () {
    final m = Mesa(3, .1, etapas: 2, ultra: 2);
    var peorAtraso = 0.0, medidos = 0;
    for (var t = 0; t < 60 * 1000 && m.cs.any((c) => c.momento != Momento.podio); t++) {
      m.paso();
      // En el de Ultra light, por dónde van los otros según él y según ellos.
      final u = m.cs[2];
      if (t % 60 == 0 && m.cs.every((c) => c.momento == Momento.corre && c.etapa == u.etapa && !c.llegue && c.reloj > 5000)) {
        for (final i in [0, 1]) {
          peorAtraso = max(peorAtraso, (u.autos[i].avance - m.cs[i].mio.avance).abs());
          medidos++;
        }
      }
    }
    // ignore: avoid_print
    print('ultra: los rivales, a lo sumo a ${peorAtraso.toStringAsFixed(1)} m de donde van');
    expect(medidos, greaterThan(100));
    expect(peorAtraso, lessThan(30));
    for (var e = 0; e < 2; e++) {
      for (var i = 0; i < 3; i++) {
        final x = [for (final c in m.cs) '${c.informes[e]![i]?.datos}'];
        expect(x.toSet().length, 1, reason: 'etapa $e, corredor $i: $x');
        final y = m.cs.first.informes[e]![i]!, tiempo = m.cs.first.campeonato.etapas[e]![i]!;
        expect(y.tramos.every((t) => t > 10000), true);
        expect(y.tramos.reduce((a, b) => a + b), tiempo);
        expect(y.frenadas, greaterThan(5));
        expect(y.curvas.length, inInclusiveRange(3, 6));
        expect(y.salidas.every((v) => v > 5 && v < 210), true);
      }
    }
  });

  test('Ultra light: en su teléfono tampoco lo mueve un auto que tenga encima', () {
    for (final solo in [true, false]) {
      var ms = 0;
      final c = Carrera(corredores: const [Corredor('A', Color4.impreza), Corredor('B', Color4.citroen, maquina: true)], yo: 0, etapasTotal: 1, semilla: 3, solo: solo, hora: () => ms)..estoyListo();
      while (c.momento != Momento.corre) {
        ms += 17;
        c.paso();
      }
      final a = c.mio, b = c.autos[1];
      a.sucesos.clear();
      b
        ..x = a.x + .6
        ..z = a.z;
      ms += 17;
      c.paso();
      // Lo que quede por el redondeo no cuenta.
      expect((Auto.separacion(a, b)?.$3 ?? 0) > 1e-9, solo);
    }
  });

  test('los tiempos se suman de una etapa a otra, todos salen parejos y el que se cae vuelve', () {
    final m = Mesa(2, .1, etapas: 2);
    void hasta(bool Function() f, int seg) {
      for (var t = 0; t < seg * 60 && !f(); t++) {
        m.paso();
      }
      expect(f(), true);
    }

    hasta(() => m.cs.every((c) => c.momento == Momento.corre), 20);
    // Se le va la red 9 segundos.
    m.aire.canales[1].cortado = true;
    m.aire.canales[0].salida.add(RivalSeFue()..de = 'u1');
    expect(m.cs[0].presente(1), false);
    for (var t = 0; t < 60 * 9; t++) {
      m.paso();
    }
    m.aire.canales[1].cortado = false;
    hasta(() => m.cs[0].presente(1), 3);
    hasta(() => m.cs.every((c) => c.etapa == 1), 540);
    final p = [for (var i = 0; i < 2; i++) m.cs[0].campeonato.total(i)];
    expect(m.cs[0].autos[0].s, m.cs[0].autos[1].s);
    expect(m.cs[0].pista.etapa.nombre, etapas[Carrera.sorteo(9)[1]].nombre);
    expect(m.cs[0].mio.dano, [0, 0, 0, 0]);
    hasta(() => m.cs.every((c) => c.momento == Momento.podio), 540);
    expect(m.cs[0].campeonato.total(0), greaterThan(p[0]));
    expect([for (var i = 0; i < 2; i++) m.cs[1].campeonato.total(i)], [for (var i = 0; i < 2; i++) m.cs[0].campeonato.total(i)]);
  });

  test('a quien el aviso de salida le llega tarde sale con su cuenta completa, y su tiempo no carga con el atraso', () {
    final m = Mesa(2, 6);
    for (var t = 0; t < 60 * 60 && !m.cs.every((c) => c.momento == Momento.corre); t++) {
      m.paso();
      for (final c in m.cs) {
        if (c.momento == Momento.cuenta) expect(c.reloj, lessThan(0));
        if (c.momento == Momento.corre) expect(c.reloj, lessThan(60 * 1000));
      }
    }
    // El de atrás arrancó después, pero su reloj empezó cuando arrancó él.
    expect(m.cs[0].reloj, greaterThan(m.cs[1].reloj + 3000));
  });

  test('un tiempo que llega tarde se anota igual, y del auto sin noticias no se choca', () {
    final m = Mesa(2, .1, etapas: 2);
    for (var t = 0; t < 60 * 30 && !m.cs.every((c) => c.momento == Momento.corre); t++) {
      m.paso();
    }
    for (var t = 0; t < 60 * 5; t++) {
      m.paso();
    }
    final a = m.cs[0];
    // Se corta lo que llega del otro: a los segundos ya es un fantasma.
    m.aire.canales[0].cortado = true;
    for (var t = 0; t < 60 * 3; t++) {
      m.aire
        ..ahora += pasoFisica
        ..pasar();
      a.paso();
    }
    expect(a.autos[1].fantasma, greaterThan(0));
    m.aire.canales[0].cortado = false;
    // El otro llegó, pero quien cerró no se había enterado; su aviso llega después.
    a.llegadas[0] = 200000;
    a.campeonato.anotar(0, [200000, null]);
    expect(a.campeonato.total(1), 290000);
    m.aire.canales[0].salida
      ..add(TiroRival([4, 0, 200000, -1, 0, 0])..de = 'u1')
      ..add(TiroRival([3, 0, 1, 205000, 0, 0])..de = 'u1');
    expect(a.campeonato.total(1), 205000);
  });

  test('salas: cupo, un color para cada uno, y solo empieza quien la abrió', () async {
    final s = ServidorLocal(), r = [for (var i = 0; i < 4; i++) ConexionRallyDuelo(RedLocal(s, 'u$i'))];
    final a = await r[0].crear((apodo: 'Ana', color: Color4.impreza), cupo: 3, etapas: 5);
    final b = await r[1].entrar(a.codigo, (apodo: 'Beto', color: Color4.impreza));
    final c = await r[2].entrar(a.codigo.toLowerCase(), (apodo: 'Caro', color: Color4.impreza));
    await un();
    expect({for (final g in a.gente.value) g.color}.length, 3);
    expect(a.gente.value.first.color, Color4.impreza);
    await expectLater(r[3].entrar(a.codigo, (apodo: 'Dani', color: Color4.toyota)), throwsA(isA<Object>().having((e) => '$e', 'porque', 'La sala está llena')));
    final libre = Color4.values.firstWhere((x) => a.gente.value.every((g) => g.color != x));
    expect(await b.escoger(Color4.impreza), false);
    expect(await b.escoger(libre), true);
    await un();
    expect(a.gente.value[1].color, libre);
    expect(b.mando, false);
    expect(await b.empezar(), false);
    expect(await a.empezar(), true);
    final p = await Future.wait([a.empieza, b.empieza, c.empieza]);
    expect([for (final x in p) x!.yo], [0, 1, 2]);
    expect({for (final x in p) x!.semilla}.length, 1);
    expect(p[2]!.etapas, 5);
    expect(p[2]!.corredores[1].color, libre);
  });

  test('en una sola etapa se corre la que escogió quien abrió la sala; en varias, al azar', () async {
    for (final (cuantas, sale) in [(1, 16), (3, null)]) {
      final s = ServidorLocal(), r = [for (var i = 0; i < 2; i++) ConexionRallyDuelo(RedLocal(s, 'u$i'))];
      final a = await r[0].crear((apodo: 'Ana', color: Color4.impreza), cupo: 2, etapas: cuantas, pista: 16);
      final b = await r[1].entrar(a.codigo, (apodo: 'Beto', color: Color4.toyota));
      await un();
      expect([a.pista, b.pista], [sale, sale]);
      expect(await a.empezar(), true);
      final p = await Future.wait([a.empieza, b.empieza]);
      expect([for (final x in p) x!.pista], [sale, sale]);
      final c = [for (final x in p) Carrera(corredores: x!.corredores, yo: x.yo, etapasTotal: x.etapas, semilla: x.semilla, primera: x.pista, hora: () => 0)];
      expect(c[0].pista.etapa.nombre, c[1].pista.etapa.nombre);
      if (sale != null) expect(c[0].pista.etapa.nombre, etapas[16].nombre);
    }
  });

  test('solo botones: lo decide quien abre la sala y les llega a todos; buscando rivales, cada uno con lo suyo', () async {
    for (final si in [true, false]) {
      final s = ServidorLocal(), r = [for (var i = 0; i < 2; i++) ConexionRallyDuelo(RedLocal(s, 'u$i'))];
      final a = await r[0].crear((apodo: 'Ana', color: Color4.impreza), cupo: 2, etapas: 3, soloBotones: si);
      final b = await r[1].entrar(a.codigo, (apodo: 'Beto', color: Color4.toyota));
      await un();
      expect([a.soloBotones, b.soloBotones], [si, si]);
      expect(await a.empezar(), true);
      expect([for (final p in await Future.wait([a.empieza, b.empieza])) p!.soloBotones], [si, si]);
    }
    final c = await ConexionRallyDuelo(RedLocal(ServidorLocal(), 'u')).cualquiera((apodo: 'C', color: Color4.citroen));
    expect(c.soloBotones, false);
    await c.salir();
  });

  test('buscar junta a los que buscan, y al salir se libera el puesto', () async {
    final s = ServidorLocal(), r = [for (var i = 0; i < 3; i++) ConexionRallyDuelo(RedLocal(s, 'u$i'))];
    final a = await r[0].cualquiera((apodo: 'A', color: Color4.citroen)), b = await r[1].cualquiera((apodo: 'B', color: Color4.toyota));
    expect(b.codigo, a.codigo);
    await a.salir();
    await un();
    expect(b.mando, true);
    final c = await r[2].cualquiera((apodo: 'C', color: Color4.citroen));
    expect(c.codigo, a.codigo);
    await b.salir();
    await c.salir();
    await un();
    expect(s.salas, isEmpty);
  });

  test('a cuántos segundos va cada uno del primero', () {
    var ms = 0;
    final c = Carrera(corredores: const [Corredor('A', Color4.bmw), Corredor('B', Color4.ford, maquina: true)], yo: 0, etapasTotal: 1, semilla: 3, hora: () => ms)..estoyListo();
    expect((c.atraso(0), c.atraso(1)), (null, null));
    // Yo quieto en la raya: la máquina se va, y mi atraso es lo que llevo ahí parado.
    for (var i = 0; i < 60 * 30; i++) {
      ms = i * 1000 ~/ 60;
      c.paso();
    }
    expect(c.enOrden, [1, 0]);
    expect(c.atraso(1), null);
    expect(c.atraso(0), closeTo(c.reloj / 1000, 1.5));
    // Puesto donde ella pasó hace diez segundos.
    final donde = c.autos[1].avance;
    for (var i = 60 * 30; i < 60 * 40; i++) {
      ms = i * 1000 ~/ 60;
      c.paso();
    }
    c.mio
      ..ponerEn(donde, 0)
      ..avance = donde;
    expect(c.atraso(0), closeTo(10, .4));
    c.llegadas.addAll({1: 200000, 0: 212500});
    expect((c.atraso(1), c.atraso(0)), (null, 12.5));
  });
}
