import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';

void main() {
  for (final (etapa, espejo) in [for (final e in etapas) (e, false), (vueltaCompleta, true)]) {
    test('${etapa.nombre} es continua y no se pisa a sí misma (espejo $espejo)', () {
      final p = Pista(etapa, espejo: espejo);
      for (var i = 1; i < p.n; i++) {
        final h = sqrt(pow(p.x[i] - p.x[i - 1], 2) + pow(p.z[i] - p.z[i - 1], 2));
        expect(h, closeTo(paso, .02));
        expect((p.y[i] - p.y[i - 1]).abs() / paso, lessThan(.36), reason: 'cuesta en $i');
        expect(p.curva[i].abs() * (p.bordeD[i] + 1), lessThan(.85), reason: 'curva muy cerrada en $i');
      }
      var cerca = 1e9;
      var donde = '';
      for (var i = 0; i < p.n; i += 2) {
        for (var j = i + 30; j < min(p.n, i + 260); j += 2) {
          final h = sqrt(pow(p.x[i] - p.x[j], 2) + pow(p.z[i] - p.z[j], 2));
          if (h < cerca) {
            cerca = h;
            donde = '$i y $j de ${p.n}';
          }
        }
      }
      expect(cerca, greaterThan(24), reason: donde);
      for (var t = 0; t < p.trozos; t++) {
        for (final o in p.obstaculos(t)) {
          if (o.tipo == TipoObstaculo.cono || o.tipo == TipoObstaculo.llantas) continue;
          final (s, d) = p.ubicar(o.x, o.z, t * 48.0 + 24);
          expect(d.abs() - o.radio, greaterThan(p.en(p.ancho, s) - .3), reason: 'roca en el camino, trozo $t');
        }
      }
    });
  }

  for (final etapa in etapas) {
  test('cuatro máquinas corren ${etapa.nombre} entera, sin atravesarse', () {
    final p = Pista(etapa), autos = [for (var i = 0; i < 4; i++) Auto(i, p)..aLaParrilla(i)];
    final choferes = [for (final (i, a) in autos.indexed) Chofer(a, 1 - i * .25, i)];
    final llega = <int, double>{}, repuestos = List.filled(4, 0);
    var t = 0.0, golpes = 0, tope = 0.0, aire = 0;
    while (llega.length < 4 && t < 700) {
      for (final (i, a) in autos.indexed) {
        choferes[i].pensar(autos);
        a.paso(choferes[i].mandos);
        tope = max(tope, a.rapidez);
        if (a.enAire) aire++;
        for (final e in a.sucesos) {
          if (e.$1 == Suceso.repuesto) repuestos[i]++;
        }
        a.sucesos.clear();
      }
      for (var i = 0; i < 4; i++) {
        for (var j = 0; j < i; j++) {
          if (autos[i].chocar(autos[j], parte: 1) > .5) golpes++;
          final r = Auto.separacion(autos[i], autos[j]);
          if (r != null && autos[i].fantasma <= 0 && autos[j].fantasma <= 0 && (autos[i].y - autos[j].y).abs() < 1.3) expect(r.$3, lessThan(.35));
        }
      }
      t += pasoFisica;
      for (final a in autos) {
        if (a.s >= p.meta) llega.putIfAbsent(a.id, () => t);
      }
    }
    // ignore: avoid_print
    print('${etapa.nombre}: largo ${p.meta - Pista.salida} m, llegan $llega, choques $golpes, repuestos $repuestos, tope ${(tope * 3.6).round()} km/h, en el aire ${aire / 60} s, daño ${[for (final a in autos) a.dano]}, s ${[for (final a in autos) a.s.round()]}');
    expect(llega.length, 4);
    expect(llega.values.reduce(min), inInclusiveRange(190, 340));
  });
  }

  test('el turbo da treinta más por diez segundos, y hay que esperar veinte', () {
    final p = Pista(const Etapa('recta', [Seccion(Bioma.montana, [Pieza(9000, sup: Superficie.asfalto)])])), a = Auto(0, p)..ponerEn(60, 0), m = Mandos()..acelera = true;
    void corre(double seg) {
      for (var i = 0; i < seg * 60; i++) {
        a.paso(m);
      }
    }

    corre(25);
    final normal = a.rapidez * 3.6;
    m.turbo = true;
    corre(9.9);
    final con = a.rapidez * 3.6;
    expect(a.turbo, greaterThan(0));
    print('normal $normal, con turbo $con');
    expect(normal, inInclusiveRange(163, 176));
    expect(con - normal, inInclusiveRange(24, 31));
    // Con el botón apretado no vuelve hasta que pasan los veinte.
    corre(19.9);
    expect(a.turbo, 0);
    expect(a.rapidez * 3.6, closeTo(normal, 3));
    corre(.4);
    expect(a.turbo, greaterThan(9));
  });

  test('después de un salto cae y obedece: en las bajadas no queda colgado en el aire', () {
    var peor = 0;
    for (final etapa in etapas) {
      final p = Pista(etapa), a = Auto(0, p)..aLaParrilla(1), chofer = Chofer(a, 1, 7);
      // Un tramo sin control: en el aire, contando los toques de suelo de tres pasos o menos.
      var tramo = 0, suelo = 0;
      for (var i = 0; i < 60 * 400 && a.avance < p.meta; i++) {
        chofer.pensar([a]);
        a.paso(chofer.mandos);
        a.sucesos.clear();
        if (a.enAire) {
          tramo++;
          suelo = 0;
        } else if (tramo > 0) {
          tramo++;
          if (++suelo > 3) tramo = suelo = 0;
        }
        peor = max(peor, tramo - suelo);
      }
    }
    expect(peor / 60, lessThan(2.5));
  });

  test('a toda velocidad dobla, derrapa un poco y no se va de cola', () {
    // Un plano ancho, para medir solo el auto.
    for (final (kmh, mano) in [(80.0, false), (120.0, false), (165.0, false), (195.0, false), (165.0, true)]) {
      final p = Pista(const Etapa('plano', [Seccion(Bioma.bosque, [Pieza(9000, ancho: 900)])])), a = Auto(0, p)..ponerEn(2000, 0)..avance = 2000;
      a.vz = -kmh / 3.6;
      final m = Mandos()..acelera = true..giro = 1..mano = mano;
      var peor = 0.0, r1 = 0.0;
      for (var i = 0; i < 90; i++) {
        a.paso(m);
        if (i == 29) r1 = a.rumbo;
        peor = max(peor, atan2(a.deLado.abs(), a.haciaAdelante) * 180 / pi);
      }
      final gira = a.rumbo * 180 / pi, lado = a.x;
      m
        ..giro = 0
        ..mano = false;
      final va0 = a.rumbo;
      for (var i = 0; i < 60; i++) {
        a.paso(m);
      }
      final queda = atan2(a.deLado.abs(), a.haciaAdelante) * 180 / pi;
      print('$kmh km/h mano=$mano: en medio segundo ${(r1 * 180 / pi).toStringAsFixed(1)}°, en 1,5 s ${gira.toStringAsFixed(1)}° y ${lado.toStringAsFixed(1)} m; de lado hasta ${peor.toStringAsFixed(1)}°; al soltar gira ${((a.rumbo - va0) * 180 / pi).toStringAsFixed(1)}° y queda ${queda.toStringAsFixed(1)}°; ${(a.rapidez * 3.6).round()} km/h');
      expect(gira, greaterThan(28), reason: 'dobla');
      expect(peor, lessThan(mano ? 42 : 25), reason: 'no se va de cola');
      expect(queda, lessThan(3), reason: 'se endereza');
    }
  });

  test('en los túneles nadie toca la pared de afuera ni hay obstáculos', () {
    for (final e in [sierraNevada, altaMontana, costaVerde, nocheDeMontana, pasoDelCondor]) {
      final p = Pista(e);
      var hay = 0;
      for (var i = 1; i < p.n; i++) {
        if (p.tunel[i] == 0) continue;
        hay++;
        expect(p.bordeD[i], lessThanOrEqualTo(6.76));
        expect(p.bordeI[i], lessThanOrEqualTo(6.76));
        expect(p.ancho[i], lessThanOrEqualTo(5.56));
      }
      expect(hay, greaterThan(60), reason: e.nombre);
    }
  });

  test('un choque de frente a toda velocidad quita el diez por ciento, y en la parrilla sale nuevo', () {
    final a = Auto(0, Pista(vueltaCompleta))..aLaParrilla(0);
    a.golpe(30, -sin(a.rumbo), cos(a.rumbo));
    expect(a.dano, [3, 0, 0, 0]);
    expect(a.topeVelocidad, closeTo(velocidadMaxima * .9, 1e-9));
    a.aLaParrilla(1);
    expect(a.dano, [0, 0, 0, 0]);
    expect(a.topeVelocidad, velocidadMaxima);
  });

  test('gana el menor tiempo acumulado; un minuto para llegar, y quien no llega: el del primero más minuto y medio', () {
    // Llegar a los 60 s justos vale; después, o no llegar, es el del primero más 90 s.
    expect(tiemposDeEtapa([300000, 310000, 360000, 360001]), [300000, 310000, 360000, 390000]);
    expect(tiemposDeEtapa([null, 200000, null, 200000]), [290000, 200000, 290000, 200000]);
    expect(tiemposDeEtapa([null, null]), [750000, 750000]);
    expect(puestosDeEtapa([300000, 310000, null, 300000]), [0, 2, null, 0]);
    final c = Campeonato(3)
      ..anotar(0, [100000, 101000, null])
      ..anotar(1, [130000, 100000, 101000]);
    expect([for (var i = 0; i < 3; i++) c.total(i)], [230000, 201000, 291000]);
    // Ganar más etapas no basta: cuenta el tiempo.
    expect(c.orden, [1, 0, 2]);
    // Empate en tiempo: gana quien tiene más victorias.
    final e = Campeonato(2)
      ..anotar(0, [100000, 101000])
      ..anotar(1, [101000, 100500])
      ..anotar(2, [100000, 100500]);
    expect(e.total(0), lessThan(e.total(1)));
    expect({...Campeonato(4).parrilla(9)}, {0, 1, 2, 3});
  });

  test('los cuatro salen de la misma raya, dentro del camino y sin tocarse', () {
    for (final etapa in etapas) {
      final p = Pista(etapa), autos = [for (var i = 0; i < 4; i++) Auto(i, p)..aLaParrilla(i)];
      expect({for (final a in autos) a.s}, {Pista.salida});
      for (final a in autos) {
        expect(a.d.abs() + medioAncho, lessThan(p.en(p.ancho, a.s)), reason: etapa.nombre);
        for (final o in autos) {
          if (a.id < o.id) expect(Auto.separacion(a, o), null);
        }
      }
    }
  });
}
