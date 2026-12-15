// Mundo 10: la huida del cóndor, del Pico Bolívar a la Laguna Negra.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';

void pasos(Mundo m, double segundos, [void Function(Mundo)? bot]) {
  for (var k = 0; k < segundos * 60; k++) {
    bot?.call(m);
    m.actualizar(1 / 60);
  }
}

/// Un jugador que mira hacia adelante: salta lo que hay en el piso, se agacha bajo las ramas,
/// cruza los aros a su altura y cambia de guaya cuando hay un zamuro.
void bot(Mundo m) {
  final k = m.huida!, e = m.entrada;
  var salta = false, largo = false, agacha = false;
  if (k.colgado) {
    final mia = k.guaya;
    final zam = m.iguanas.where((i) => i.estado == 'posado' && i.viva && i.poste == mia && i.x > m.x && i.x - m.x < 340);
    if (zam.isNotEmpty && k.cambio >= 1) {
      e.arriba = mia == 1;
      e.abajo = mia == 0;
    } else {
      e.arriba = e.abajo = false;
    }
  } else {
    final aro = k.aroSig < k.montana.aros.length ? k.montana.aros[k.aroSig] : null;
    if (aro != null && aro.$2 > 0) {
      final d = aro.$1 - m.x;
      if (aro.$2 == 1 && d < 95 && d > 0) salta = true;
      if (aro.$2 == 2 && d < 300 && d > 0) salta = largo = true;
    }
    final o = k.estorboDesde(m.x - 30);
    if (o != null && !o.golpeado) {
      final d = o.x - m.x;
      if (o.colgante && d < 160) agacha = true;
      if (!o.colgante && d < 110 && d > -o.w) salta = true;
    }
    final b = k.brechaDesde(m.x);
    if (b != null && b.a - m.x < 90 && b.a - m.x > -20) salta = true;
    e.abajo = agacha;
  }
  // Dispara a los monos que tiene adelante.
  final mono = m.iguanas.where((i) => i.tipo == Tipo.mono && i.viva && i.x > m.x && i.x - m.x < 700).firstOrNull;
  e.luz = mono != null;
  e.angulo = mono == null ? null : atan2(mono.y - 40 - (m.y - 72), mono.x - m.x);
  e.salto = salta;
  e.saltoLargo = largo;
}

void main() {
  test('los aros son los objetivos del nivel', () {
    expect(nivel10.postes, [for (final a in montanaMerida.aros) a.$1]);
    expect(nivel10.montana, isNotNull);
    expect(Mundo(nivel: nivel10, mascota: 'michu').mascota, isNull);
  });

  test('empieza con la foto al nido y luego corre solo', () {
    final m = Mundo(nivel: nivel10);
    pasos(m, 1);
    expect(m.x, lessThan(nivel10.inicio.$1));
    expect(m.huida!.corriendo, isFalse);
    pasos(m, duraIntro);
    expect(m.huida!.corriendo, isTrue);
    pasos(m, 2);
    expect(m.vx, greaterThan(veloHuida * .9));
    expect(m.dir, 1);
  });

  test('sin saltar tropieza y pierde corazones, pero nunca se detiene', () {
    final m = Mundo(nivel: nivel10)..x = montanaMerida.inicio(Tramo.nevada) + 500;
    m.huida!.intro = duraIntro;
    final antes = m.x;
    pasos(m, 6);
    expect(m.corazones < m.maxCorazones || m.vidas < vidasInicio, isTrue);
    expect(m.x - antes, greaterThan(2000));
  });

  test('el cóndor se lanza, ataca si te alcanza y luego se retira', () {
    final m = Mundo(nivel: nivel10)..x = montanaMerida.aros[1].$1 + 100;
    final k = m.huida!..intro = duraIntro;
    m.vx = veloHuida;
    k
      ..cFase = 2
      ..cT = 3
      ..condorD = visibleCondor;
    pasos(m, 2.5);
    expect(m.corazones, lessThan(m.maxCorazones));
    expect(k.cFase, 0);
    final d = k.condorD;
    pasos(m, 1);
    expect(k.condorD, greaterThan(d));
  });

  test('el cóndor se deja ver detrás y no desaparece para siempre', () {
    final m = Mundo(nivel: nivel10)..x = 5000;
    final k = m.huida!..intro = duraIntro;
    m.vx = veloHuida;
    var visto = 0, ataques = 0;
    var cor = m.corazones;
    for (var f = 0; f < 60 * 40; f++) {
      m.invul = 0;
      m.actualizar(1 / 60);
      m.corazones = m.maxCorazones;
      if (k.condorD < 640) visto++;
      if (k.ataque > .99) ataques++;
      cor = m.corazones;
    }
    expect(visto, greaterThan(60 * 6));
    expect(ataques, greaterThan(0));
    expect(cor, isNotNull);
  });

  test('en las guayas va colgado y cambia de guaya', () {
    final m = Mundo(nivel: nivel10)..x = montanaMerida.fin(Tramo.estacion) - 200;
    final k = m.huida!..intro = duraIntro;
    m.vx = veloHuida;
    pasos(m, .6);
    expect(k.colgado, isTrue);
    expect(m.y, closeTo(yGuaya[1] + cuelga, 1));
    m.entrada.arriba = true;
    pasos(m, .5);
    expect(k.guaya, 0);
    expect(m.y, closeTo(yGuaya[0] + cuelga, 1));
  });

  test('un buen jugador llega a la laguna en unos 3,5 minutos', () {
    final m = Mundo(nivel: nivel10);
    var t = 0.0;
    while (!m.gano && !m.perdio && t < 400) {
      pasos(m, 1, bot);
      t += 1;
    }
    final k = m.huida!;
    // ignore: avoid_print
    print('tiempo ${m.tiempo.toStringAsFixed(1)} aros ${m.listos}/${m.postes.length} fallados ${k.fallados} '
        'vidas ${m.vidas} corazones ${m.corazones} mangos ${m.cuentaMangos} golpes ${k.estorbos.where((o) => o.golpeado).length}/${k.estorbos.length}');
    expect(m.gano, isTrue);
    expect(m.tiempo, inInclusiveRange(190, 240));
    expect(m.listos, m.postes.length);
    expect(m.vidas, greaterThanOrEqualTo(vidasInicio)); // Sin morir (y con vidas de los mangos).
    pasos(m, 5);
    expect(k.condorY, lessThan(-700)); // Se fue a las nubes.
  });
}
