// Las reglas del Impostor: las gemas, el robo, el cofre, el ataque especial, las puertas, la votación y los finales.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/impostor/reglas.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';

const dt = 1 / 60;

CombateImpostor partida(int semilla, {int n = 6, int puesto = 0, bool remoto = false}) {
  final azar = Random(semilla);
  return CombateImpostor(mio: peleadores[puesto], rivales: [for (var i = 0; i < n; i++) if (i != puesto) peleadores[i]], semillaPartida: semilla, puesto: puesto, remoto: remoto, habilidades: [for (var i = 1; i < n; i++) null], ropas: Atuendo.variosDistintos([for (var i = 0; i < n; i++) Atuendo.alAzar(azar).deCalle], semilla));
}

void pasa(CombateImpostor c, double t) {
  for (var i = 0; i < t * 60; i++) {
    c.paso(dt);
  }
}

void hasta(CombateImpostor c, Fase f) {
  for (var i = 0; i < 9000 && c.fase != f; i++) {
    c.paso(dt);
  }
  expect(c.fase, f);
}

/// Los demás, lejos y quietos en la calle.
void aparta(CombateImpostor c, List<Boxeador> menos) {
  for (final (i, b) in c.todos.indexed) {
    if (!menos.contains(b)) {
      b
        ..x = -30.0 + 3 * i
        ..z = -1
        ..alto = 0;
    }
  }
}

void junta(CombateImpostor c, Boxeador a, Boxeador b) {
  aparta(c, [a, b]);
  a
    ..x = 0
    ..z = 0
    ..alto = 0;
  b
    ..x = .8
    ..z = 0
    ..alto = 0;
}

void dale(CombateImpostor c, Boxeador b, int n) {
  for (final g in c.gemas.where((g) => g.sitio == SitioGema.piso).take(n).toList()) {
    g.enElBolso(b.puesto);
  }
}

void main() {
  test('las gemas: dos por jugador, en sitios libres a los que se llega, y separadas', () {
    final malos = <String>[];
    for (final (x, z, p) in sitiosGemas) {
      final y = alturaDePiso(x, z, p);
      final (u, v) = fueraDeParedes(x, z, y);
      if ((u - x).abs() + (v - z).abs() > .35) malos.add('($x, $z, $p) contra una pared: libre en ${u.toStringAsFixed(2)}, ${v.toStringAsFixed(2)}');
      if (pisoDeCasa(y) != p) malos.add('($x, $z, $p) no es ese piso: $y');
      // Desde algún sitio de paso se llega derecho.
      final l = [for (final s in sitiosCasa) if ((s - V3(u, y, v)).largo < 14 && (s.y - y).abs() < 2.5) s]..sort((a, b) => (a - V3(u, y, v)).largo.compareTo((b - V3(u, y, v)).largo));
      if (!l.any((s) => caminoCasa(s, V3(u, y, v)))) malos.add('($x, $z, $p) a $y no se llega; cerca: ${l.take(3).map((s) => '${s.x} ${s.y} ${s.z}').join(' / ')}');
      if (cajasCasa.any((c) => c.$3 == p && (c.$1 - x).abs() + (c.$2 - z).abs() < .45)) malos.add('($x, $z, $p) encima de una caja');
    }
    expect(malos, isEmpty, reason: malos.join('\n'));
    for (var s = 0; s < 60; s++) {
      for (final n in const [3, 4, 5, 6]) {
        final l = repartirGemas(gemasPara(n), s);
        expect(l.length, 2 * n);
        expect(l.toSet().length, 2 * n);
      }
    }
  });

  test('el impostor es uno solo, al azar, y el mismo en todos los teléfonos', () {
    final veces = List.filled(6, 0);
    for (var s = 0; s < 3000; s++) {
      veces[impostorDe(6, s * 331 + 7)]++;
    }
    expect(veces.every((v) => v > 400 && v < 600), isTrue, reason: '$veces');
    final l = [for (var p = 0; p < 6; p++) partida(77, puesto: p, remoto: true)];
    expect({for (final c in l) c.impostor.puesto}.length, 1);
    expect(l.where((c) => c.soyImpostor).length, 1);
    expect({for (final c in l) c.gemas.map((g) => '${g.x} ${g.z} ${g.color}').join()}.length, 1);
  });

  test('las pistas nunca señalan a uno solo', () {
    for (var s = 0; s < 300; s++) {
      final azar = Random(s), n = 3 + s % 4;
      final ropas = Atuendo.variosDistintos([for (var i = 0; i < n; i++) Atuendo.alAzar(azar).deCalle], s), imp = impostorDe(n, s);
      final l = pistasDe(ropas, imp, (imp + 1) % n, s);
      expect(l.length, 4);
      // Con otro impostor que cumpla lo mismo, la misma pista sale: cada una sirve para al menos dos.
      for (final p in l) {
        final sirve = [for (var i = 0; i < n; i++) if (pistasDe(ropas, i, 0, s).contains(p)) i];
        expect(p.contains(' o ') || sirve.length > 1, isTrue, reason: p);
      }
    }
  });

  test('se recoge pasando por encima; al que tumban se le van todas a quien lo tumbó', () {
    final c = partida(5);
    hasta(c, Fase.pelea);
    final a = c.todos[1], b = c.yo, g = c.gemas.first;
    aparta(c, [a, b]);
    b
      ..x = g.x
      ..z = g.z
      ..alto = g.y;
    c.paso(dt);
    expect(c.llevaGemas(b), isTrue);
    dale(c, b, 2);
    final tenia = c.bolsoDe(b).length;
    junta(c, a, b);
    b
      ..cabeza = 1
      ..caidas = 0;
    c.sucesos.clear();
    for (var i = 0; i < 1200 && b.enPie; i++) {
      c.encarar(a, b.x, b.z);
      c.encarar(b, a.x, a.z);
      if (a.golpe == null) c.lanzar(a, Golpe.recto);
      b.cabeza = min(b.cabeza, 1);
      c.paso(dt);
    }
    expect(b.enPie, isFalse);
    expect(c.bolsoDe(b), isEmpty);
    expect(c.bolsoDe(a).length, tenia);
    expect(c.sucesos.where((s) => s.tipo == 'robado').single.numero, tenia);
    // Se queda diez segundos en el piso, aunque ya le alcance para pararse.
    var t = 0.0;
    while (!b.enPie && t < 20 && b.accion != Accion.ko) {
      c.empujon(b);
      c.paso(dt);
      t += dt;
    }
    expect(b.enPie, isTrue);
    expect(t, inInclusiveRange(9.5, 10.6));
  });

  test('el que no se para en diez segundos muere, y ya no vuelve en el otro round', () {
    final c = partida(6), b = c.todos[2];
    hasta(c, Fase.pelea);
    if (identical(b, c.impostor)) return;
    c.derribar(b, conConteo: true);
    pasa(c, 11);
    expect(b.fuera, isTrue);
    expect(c.fase, Fase.pelea);
    hasta(c, Fase.descanso);
    hasta(c, Fase.pelea);
    expect(c.asalto, 2);
    expect(b.fuera, isTrue);
    expect(c.seDibuja(b), isFalse);
  });

  test('en el cofre se guardan todas, y con todas guardadas ganan los vecinos', () {
    final c = partida(8), b = c.todos.firstWhere((b) => !identical(b, c.impostor));
    hasta(c, Fase.pelea);
    aparta(c, [b]);
    dale(c, b, 12);
    expect(c.puedeGuardar(b), isFalse);
    b
      ..x = cofreX - 1.2
      ..z = cofreZ
      ..alto = cyGarage;
    expect(c.puedeGuardar(b), isFalse, reason: 'por entre la baranda no se puede');
    b
      ..x = 3.05
      ..z = 9.95;
    expect(c.guardar(b), isTrue);
    expect(c.enElCofre, 12);
    c.paso(dt);
    expect(c.fin, FinImpostor.cofre);
    expect(c.resultado, c.soyImpostor ? Final.pierde : Final.gana);
  });

  test('se corre más que en Street Fight, y cansa la mitad', () {
    double corre(Combate c, Boxeador b) {
      b
        ..x = -30
        ..z = 1
        ..alto = 0
        ..giro = pi / 2
        ..energia = 100
        ..quiereCorrer = true;
      final x0 = b.x;
      for (var i = 0; i < 180; i++) {
        b.giro = pi / 2;
        c.mover(b, 1, 0);
        c.paso(dt);
      }
      return b.x - x0;
    }

    final c = partida(8), n = Combate(mio: peleadores[0], suyo: peleadores[1], correr: true, casa: true, semilla: 1);
    hasta(c, Fase.pelea);
    n.cambiarFase(Fase.pelea, 1, 90);
    aparta(c, []);
    n.rival
      ..x = 5
      ..z = 0;
    final a = corre(c, c.yo), gasto = 100 - c.yo.energia, b = corre(n, n.yo);
    expect(a / b, inInclusiveRange(1.2, 1.4));
    expect(gasto, closeTo((100 - n.yo.energia) / 2, 1.5));
  });

  test('el impostor gana con la mitad de las gemas encima', () {
    final c = partida(9);
    hasta(c, Fase.pelea);
    aparta(c, []);
    dale(c, c.impostor, 5);
    c.paso(dt);
    expect(c.fase, Fase.pelea);
    dale(c, c.impostor, 1);
    c.paso(dt);
    expect(c.fin, FinImpostor.gemas);
  });

  test('el ataque especial: solo el impostor, mata cerca de la mitad, uno por round y uno por minuto', () {
    var mato = 0, veces = 0;
    for (var s = 0; s < 240; s++) {
      final c = partida(s), a = c.impostor, v = c.todos.firstWhere((b) => !identical(b, a));
      hasta(c, Fase.pelea);
      junta(c, a, v);
      expect(c.especial(a), isFalse, reason: 'al empezar el round hay que esperar');
      c.restante = segundosAsalto - graciaEspecial - 1;
      expect(c.especial(v), isFalse);
      expect(c.especial(a), isTrue);
      veces++;
      expect(c.especial(a), isFalse);
      pasa(c, 1.5);
      if (v.fuera) {
        mato++;
        c.faltaEspecial = 0;
        final otro = c.todos.firstWhere((b) => !b.fuera && !identical(b, a));
        junta(c, a, otro);
        a
          ..accion = Accion.libre
          ..golpe = null;
        expect(c.especial(a), isFalse, reason: 'uno por round');
      } else {
        expect(v.enPie, isTrue);
        expect(c.faltaEspecial, inInclusiveRange(57, 60));
      }
    }
    expect(mato / veces, inInclusiveRange(.35, .55), reason: '$mato de $veces');
  });

  test('la puerta trancada: un minuto, o a empujones; el impostor la abre', () {
    final c = partida(12), a = c.impostor, v = c.todos.firstWhere((b) => !identical(b, a));
    hasta(c, Fase.pelea);
    aparta(c, [a, v]);
    final p = puertasCasa[0];
    for (final b in [a, v]) {
      b
        ..x = p.cx + (identical(b, a) ? .8 : -.8)
        ..z = p.cz
        ..alto = sueloCasa(p.cx + .8, p.cz, 1);
    }
    expect(c.puertaCerca(a), 0);
    expect(c.trancar(v), isFalse);
    expect(c.trancar(a), isTrue);
    expect(c.puertaCerrada(0), isTrue);
    expect(c.puerta(v), isFalse);
    expect(c.moverPuerta(v), isFalse);
    for (var i = 0; i < toquesPuerta - 1; i++) {
      c.forzar(v);
    }
    expect(c.puertaCerrada(0), isTrue);
    c.forzar(v);
    expect(c.puertaCerrada(0), isFalse);
    expect(c.trancar(a), isFalse, reason: 'hay que esperar para trancar otra');
  });

  test('los votos: el más votado sale; con empate, nadie; y se dice si era', () {
    expect(CombateImpostor.contarVotos([1, 1, 2, -1]), (1, 2));
    expect(CombateImpostor.contarVotos([1, 1, 2, 2]).$1, -1);
    expect(CombateImpostor.contarVotos([-1, -1, 2]).$1, -1);
    expect(CombateImpostor.contarVotos([]).$1, -1);
    final c = partida(14), otro = c.todos.firstWhere((b) => !identical(b, c.impostor));
    hasta(c, Fase.pelea);
    c.restante = .01;
    hasta(c, Fase.descanso);
    expect(c.votando, isTrue);
    expect(c.restante, closeTo(segundosVoto + segundosVeredicto, .1));
    for (final b in c.todos) {
      c.votar(b, identical(b, otro) ? null : otro);
      c.votar(b, null); // El segundo no cuenta.
    }
    pasa(c, .1);
    expect(c.votando, isFalse, reason: 'ya votaron todos: no se espera');
    expect(c.veredicto!.quien, otro.puesto);
    expect(otro.fuera, isTrue);
    pasa(c, 7);
    expect((c.fase, c.asalto), (Fase.pelea, 2));
    c.restante = .01;
    hasta(c, Fase.descanso);
    for (final b in c.todos) {
      c.votar(b, c.impostor);
    }
    pasa(c, 7);
    expect(c.fin, FinImpostor.expulsado);
  });

  test('son siete rounds; si nadie lo saca, gana el impostor', () {
    final c = partida(15);
    for (var r = 1; r <= rondas; r++) {
      hasta(c, Fase.pelea);
      expect(c.asalto, r);
      aparta(c, []);
      c.restante = .01;
      hasta(c, Fase.descanso);
    }
    hasta(c, Fase.fin);
    expect(c.fin, FinImpostor.tiempo);
  });
}
