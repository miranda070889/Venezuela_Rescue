// La pelea de tres, todos contra todos: el motor solo, tres teléfonos con la red lenta, y la sala.
import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/conexion.dart';
import 'package:iguana/boxeo/modalidad.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo_conexion.dart';
import 'package:iguana/duelo.dart';

/// Lo que sale de un teléfono llega a los otros dos, cada uno con su retardo (y en orden).
class Mesa {
  Mesa(this.retardo, this.azar);
  final double retardo;
  final Random azar;
  final canales = <CanalMesa>[];
  double ahora = 0;

  void pasar(double dt) {
    ahora += dt;
    for (final c in canales) {
      while (c._viaje.isNotEmpty && c._viaje.first.$1 <= ahora) {
        final (_, m) = c._viaje.removeAt(0);
        c._llega.add(m);
      }
    }
  }
}

class CanalMesa implements CanalBoxeo {
  CanalMesa(this.mesa, this.puesto) {
    mesa.canales.add(this);
  }
  final Mesa mesa;
  final int puesto;
  final _llega = StreamController<Mensaje>.broadcast(sync: true);
  final _viaje = <(double, Mensaje)>[];
  double _ultimo = 0;
  bool callado = false;

  void _manda(Mensaje Function(int de) m) {
    if (callado) return;
    for (final c in mesa.canales) {
      if (identical(c, this)) continue;
      var t = mesa.ahora + mesa.retardo * (.8 + .5 * mesa.azar.nextDouble());
      t = max(t, c._ultimo);
      c._ultimo = t;
      c._viaje.add((t, m(puesto)));
    }
  }

  @override
  Stream<Mensaje> get mensajes => _llega.stream;
  @override
  int? get hora => null;
  @override
  void estado(List<int> d) => _manda((de) => MensajeEstado(d, de));
  @override
  void golpe(List<int> d) => _manda((de) => MensajeGolpe(d, de));
  @override
  void resultado(List<int> d) => _manda((de) => MensajeResultado(d, de));
  @override
  Future<void> salir() async => _manda(MensajeSeFue.new);
}

Combate trio(int puesto, {bool remoto = true, int semilla = 1, bool jaula = false, bool vacio = false}) {
  final ps = [peleadores[0], peleadores[1], peleadores[4]];
  final otros = [for (var i = 0; i < 3; i++) if (i != puesto) ps[i]];
  return Combate(mio: ps[puesto], suyo: otros[0], mas: [otros[1]], puesto: puesto, remoto: remoto, jaula: jaula, vacio: vacio, correr: jaula || vacio, semilla: semilla * 7 + puesto, objetos: Objetos(semilla), masHabilidades: [Habilidad.energizer], suHabilidad: Habilidad.recuperacion, miHabilidad: Habilidad.letal);
}

void main() {
  test('tres en un mismo teléfono: cada uno mira al más cercano y gana el último en pie', () {
    for (var s = 0; s < 4; s++) {
      final c = trio(0, remoto: false, semilla: s);
      expect(c.todos.map((b) => b.puesto), [0, 1, 2]);
      // En triángulo, sin encimarse.
      for (final a in c.todos) {
        for (final b in c.todos) {
          if (!identical(a, b)) expect(sqrt(pow(a.x - b.x, 2) + pow(a.z - b.z, 2)), greaterThan(2));
        }
      }
      final maquinas = [for (final b in c.todos) Maquina(c, quien: b, nivel: .7)];
      final fuera = <int>[];
      var t = 0.0;
      while (c.fase != Fase.fin && t < 1000) {
        t += 1 / 60;
        for (final m in maquinas) {
          m.paso(1 / 60);
        }
        c.paso(1 / 60);
        for (final e in c.sucesos) {
          if (e.tipo == 'fuera') fuera.add(e.quien!.puesto);
          if (e.tipo == 'impacto') expect(e.quien, isNot(same(e.de)), reason: 'nadie se pega solo');
        }
        c.sucesos.clear();
        for (final b in c.todos) {
          if (!b.fuera) expect(c.blancoDe(b), isNot(same(b)));
        }
      }
      expect(c.fase, Fase.fin, reason: 'semilla $s');
      final lugares = [for (final b in c.todos) b.lugar]..sort();
      expect(lugares, [1, 2, 3], reason: 'semilla $s: $fuera, ${c.motivo}');
      // Si los dos últimos se noquean a la vez no queda nadie en pie: gana el que aguantó más.
      expect(c.todos.where((b) => b.lugar == 1).single.fuera, c.todos.every((b) => b.fuera), reason: 'semilla $s');
    }
  });

  test('tres teléfonos con la red lenta: todos ven lo mismo y terminan con el mismo ganador', () {
    for (final ms in [0, 180]) {
      for (var s = 0; s < 3; s++) {
        final mesa = Mesa(ms / 1000, Random(s));
        final cs = [for (var i = 0; i < 3; i++) trio(i, semilla: s)];
        final es = [for (final (i, c) in cs.indexed) Enlace(c, CanalMesa(mesa, i))];
        final ms_ = [for (final c in cs) Maquina(c, quien: c.yo, nivel: .7)];
        var t = 0.0, distinto = 0.0;
        while (cs.any((c) => c.fase != Fase.fin) && t < 1000) {
          t += 1 / 60;
          for (var i = 0; i < 3; i++) {
            ms_[i].paso(1 / 60);
            // Nadie arranca hasta que todos tengan la pelea cargada.
            if (!es[i].listo && cs[i].fase == Fase.presentacion) cs[i].restante = segundosPresentacion;
            cs[i].paso(1 / 60);
            cs[i].sucesos.clear();
            es[i].cuadro(1 / 60);
          }
          mesa.pasar(1 / 60);
          // La vida de cada uno la dice su teléfono: los otros dos la ven igual, con un poco de atraso.
          if (cs.every((c) => c.fase == Fase.pelea)) {
            for (var i = 0; i < 3; i++) {
              for (final b in cs[i].otros) {
                distinto += (b.cabeza - cs[b.puesto].yo.cabeza).abs() / 60;
              }
            }
          }
        }
        final ganadores = [for (final c in cs) c.todos.where((b) => b.lugar == 1).map((b) => b.puesto).firstOrNull];
        final resultados = [for (final c in cs) c.resultado];
        // ignore: avoid_print
        print('red $ms ms, semilla $s: ${t.round()} s, ${cs.first.motivo}, ganó ${ganadores.first}, resultados $resultados, diferencia ${(distinto / max(1, t)).toStringAsFixed(2)} puntos');
        expect(cs.map((c) => c.fase), everyElement(Fase.fin));
        expect(resultados.where((r) => r == Final.gana).length, 1, reason: 'uno solo gana');
        final quien = cs.indexWhere((c) => c.resultado == Final.gana);
        expect(ganadores.whereType<int>(), everyElement(quien), reason: 'todos dicen lo mismo');
        expect(distinto / max(1, t), lessThan(3), reason: 'la vida se ve igual en los tres');
        for (final e in es) {
          unawaited(e.cerrar());
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  for (final lugar in ['jaula', 'vacio']) {
    test('tres teléfonos en $lugar: terminan con el mismo ganador y nadie queda colgado', () {
      var caidas = 0;
      for (var s = 0; s < 4; s++) {
        final mesa = Mesa(.12, Random(s));
        final cs = [for (var i = 0; i < 3; i++) trio(i, semilla: s, jaula: lugar == 'jaula', vacio: lugar == 'vacio')];
        final es = [for (final (i, c) in cs.indexed) Enlace(c, CanalMesa(mesa, i))];
        final ms = [for (final c in cs) Maquina(c, quien: c.yo, nivel: .7)];
        var t = 0.0;
        while (cs.any((c) => c.fase != Fase.fin) && t < 1000) {
          t += 1 / 60;
          for (var i = 0; i < 3; i++) {
            ms[i].paso(1 / 60);
            if (!es[i].listo && cs[i].fase == Fase.presentacion) cs[i].restante = segundosPresentacion;
            cs[i].paso(1 / 60);
            if (cs[i].sucesos.any((e) => e.tipo == 'vacio' && identical(e.quien, cs[i].yo))) caidas++;
            cs[i].sucesos.clear();
            es[i].cuadro(1 / 60);
          }
          mesa.pasar(1 / 60);
        }
        final ganadores = [for (final c in cs) c.todos.where((b) => b.lugar == 1).map((b) => b.puesto).firstOrNull];
        // ignore: avoid_print
        print('trio $lugar semilla $s: ${t.round()} s, gana ${ganadores.first}, ${cs[0].motivo}, caídas $caidas');
        expect(cs.map((c) => c.fase), everyElement(Fase.fin), reason: 'semilla $s');
        expect(ganadores.toSet().length, 1, reason: 'semilla $s: $ganadores');
        expect(cs.where((c) => c.resultado == Final.gana).length, 1, reason: 'semilla $s');
      }
      if (lugar == 'vacio') expect(caidas, greaterThan(0));
    });
  }

  test('si uno se va, queda fuera y los otros dos siguen; el reloj pasa al siguiente', () async {
    final mesa = Mesa(.05, Random(1));
    final cs = [for (var i = 0; i < 3; i++) trio(i)];
    final canales = [for (var i = 0; i < 3; i++) CanalMesa(mesa, i)];
    final es = [for (var i = 0; i < 3; i++) Enlace(cs[i], canales[i])];
    void corre(double s, {Set<int> callados = const {}}) {
      for (var t = 0.0; t < s; t += 1 / 60) {
        for (var i = 0; i < 3; i++) {
          if (callados.contains(i)) continue;
          cs[i].paso(1 / 60);
          cs[i].sucesos.clear();
          es[i].cuadro(1 / 60);
        }
        mesa.pasar(1 / 60);
      }
    }

    corre(9);
    expect(cs.map((c) => c.fase), everyElement(Fase.pelea));
    expect((cs[0].anfitrion, cs[1].anfitrion), (true, false));
    // El anfitrión cierra la app.
    await es[0].cerrar();
    canales[0].callado = true;
    corre(1, callados: {0});
    for (final c in cs.skip(1)) {
      expect(c.todos[0].fuera, isTrue);
      expect(c.todos[0].lugar, 3);
      expect(c.fase, Fase.pelea, reason: 'los otros dos siguen');
    }
    expect((cs[1].anfitrion, cs[2].anfitrion), (true, false), reason: 'el reloj lo lleva el siguiente');
    final antes = cs[2].restante;
    corre(3, callados: {0});
    expect(cs[2].restante, lessThan(antes - 2), reason: 'el reloj sigue andando');
  });

  test('la sala de tres se llena con tres, cada uno con su puesto; cancelar antes deja el lugar libre', () async {
    final s = ServidorLocal();
    ConexionDuelo de(String u) => ConexionDuelo(RedLocal(s, u), nombre: u);
    final a = de('a'), b = de('b'), c = de('c'), d = de('d');
    final ea = a.buscar(modalidad: Modalidad.calle, peleador: 'joseluis', jugadores: 3);
    await pumpEventQueue();
    // El segundo se arrepiente: su puesto lo toma otro.
    final eb = b.buscar(modalidad: Modalidad.calle, peleador: 'yovanny', jugadores: 3);
    await pumpEventQueue();
    await b.cancelar();
    expect(await eb, isNull);
    final ec = c.buscar(modalidad: Modalidad.calle, peleador: 'darianny', jugadores: 3);
    await pumpEventQueue();
    // Uno que busca la de dos no se mezcla.
    unawaited(b.buscar(modalidad: Modalidad.calle, peleador: 'yovanny'));
    final ed = d.buscar(modalidad: Modalidad.calle, peleador: 'arnaldo', jugadores: 3);
    final l = await Future.wait([ea, ec, ed]);
    expect(l.map((e) => e!.puesto), [0, 1, 2]);
    expect(l.map((e) => e!.anfitrion), [true, false, false]);
    expect(l.map((e) => e!.semilla).toSet().length, 1, reason: 'la misma semilla');
    expect(l[0]!.otros.map((o) => (o.puesto, o.peleador)), [(1, 'darianny'), (2, 'arnaldo')]);
    expect(l[2]!.otros.map((o) => (o.puesto, o.peleador)), [(0, 'joseluis'), (1, 'darianny')]);
    // Lo que manda uno les llega a los otros dos, diciendo de quién es.
    final llegan = <(int, int?)>[];
    for (final (i, e) in l.indexed) {
      e!.canal.mensajes.listen((m) => llegan.add((i, m.de)));
    }
    l[1]!.canal.estado([1, 2, 3, 4]);
    expect(llegan, [(0, 1), (2, 1)]);
    await b.cancelar();
  });
}
