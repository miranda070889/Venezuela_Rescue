import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/carrera.dart';
import 'package:iguana/rally/escena.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/mallas.dart';
import 'package:iguana/rally/mundo.dart';
import 'package:iguana/rally/obrero.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';
import 'package:iguana/rally/trazado.dart';

void main() {
  test('las luces de la patrulla: dos destellos rojos, dos azules, y nunca a la vez', () {
    var cambios = '';
    for (var ms = 0; ms < 1440; ms++) {
      final r = patrulla(ms / 1000, rojo: true), a = patrulla(ms / 1000, rojo: false), q = r ? 'r' : a ? 'a' : '-';
      expect(r && a, false);
      if (!cambios.endsWith(q)) cambios += q;
    }
    expect(cambios.replaceAll('-', ''), 'rraarraa');
  });

  for (final (etapa, espejo) in [for (final e in etapas) if (e.plano == null) (e, false), (vueltaCompleta, true)]) {
    test('${etapa.nombre} es continua y no se pisa a sí misma (espejo $espejo)', () {
      final p = Pista(etapa, espejo: espejo);
      for (var i = 1; i < p.n; i++) {
        final h = sqrt(pow(p.x[i] - p.x[i - 1], 2) + pow(p.z[i] - p.z[i - 1], 2));
        expect(h, closeTo(paso, .02));
        expect((p.y[i] - p.y[i - 1]).abs() / paso, lessThan(.36), reason: 'cuesta en $i');
        expect(p.curva[i].abs() * ((p.curva[i] > 0 ? p.bordeD[i] : p.bordeI[i]) + 1), lessThan(.85), reason: 'curva muy cerrada en $i');
      }
      var cerca = 1e9;
      var donde = '';
      for (var i = 0; i < p.n; i += 2) {
        for (var j = i + 30; j < p.n; j += 2) {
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
          if (o.tipo.cede || o.tipo == TipoObstaculo.poste) continue;
          final (s, d) = p.ubicar(o.x, o.z, t * 48.0 + 24);
          expect(d.abs() - o.radio, greaterThan(p.en(p.ancho, s) - .3), reason: 'roca en el camino, trozo $t');
        }
      }
    });
  }

  for (final etapa in etapas) {
  test('cuatro máquinas corren ${etapa.nombre} entera, sin atravesarse', () {
    final p = Pista(etapa), autos = [for (var i = 0; i < 4; i++) Auto(i, p)..aLaParrilla(i)..neumatico = p.mejorNeumatico];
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
    expect(llega.values.reduce(min), inInclusiveRange(etapa.plano != null ? 180 : 220, 380));
  });
  }

  test('el turbo da treinta más por diez segundos, y hay que esperar cuarenta', () {
    final p = Pista(const Etapa('recta', [Seccion(Bioma.montana, [Pieza(9000, sup: Superficie.asfalto)])])), a = Auto(0, p)..neumatico = Neumatico.seco..ponerEn(60, 0)..avance = 60, m = Mandos()..acelera = true;
    void corre(double seg) {
      for (var i = 0; i < seg * 60; i++) {
        (a..calor = calorSale).paso(m);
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
    expect(con - normal, inInclusiveRange(24, 34));
    // Con el botón apretado no vuelve hasta que pasan los cuarenta.
    corre(39.9);
    expect(a.turbo, 0);
    expect(a.rapidez * 3.6, closeTo(normal, 3));
    corre(.4);
    expect(a.turbo, greaterThan(9));
  });

  test('nadie tiene turbo hasta los veinte segundos de la salida, y la cuenta no corre antes', () {
    final p = Pista(const Etapa('recta', [Seccion(Bioma.montana, [Pieza(9000, sup: Superficie.asfalto)])])), a = Auto(0, p)..aLaParrilla(1), m = Mandos()
      ..acelera = true
      ..turbo = true;
    for (var i = 0; i < 60 * 15; i++) {
      a.paso(m, suelto: false);
    }
    expect((a.turbo, a.recarga), (0, turboAlSalir));
    var k = 0;
    while (a.turbo <= 0 && k < 60 * 60) {
      a.paso(m);
      k++;
    }
    expect(k / 60, closeTo(20, .05));
    // Después, lo de siempre: diez de turbo y cuarenta de espera.
    k = 0;
    while (a.turbo > 0 && k < 60 * 60) {
      a.paso(m);
      k++;
    }
    expect(k / 60, closeTo(10, .05));
    expect(a.recarga, closeTo(40, .1));
  });

  test('con el gas a fondo la dirección responde: al salir y a media velocidad', () {
    final p = Pista(etapas.first);
    // Cuánto dobla (grados) en [seg] segundos de botón, después de [antes] segundos acelerando desde la salida.
    double dobla(double antes, double seg) {
      final a = Auto(0, p)..aLaParrilla(1), m = Mandos()..acelera = true;
      for (var k = 0; k < antes * 60; k++) {
        a.paso(m);
      }
      final r = a.rumbo;
      m.giro = 1;
      for (var k = 0; k < seg * 60; k++) {
        a.paso(m);
      }
      return (a.rumbo - r) * 180 / pi;
    }

    // Antes eran 49, 37 y 28: se sentía como si siguiera derecho.
    expect(dobla(.5, 1), greaterThan(56));
    expect(dobla(1, 1), greaterThan(42));
    expect(dobla(2, 1), greaterThan(32));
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

  Pista plano(Superficie s) => Pista(Etapa('plano', [Seccion(Bioma.bosque, [Pieza(9000, ancho: 900, sup: s)])]));
  // Con los cauchos buenos para ese piso: lo que pasa con los otros se prueba en rally_cauchos_test.
  Neumatico bueno(Superficie s) => Neumatico.values.reduce((a, b) => b.en(s, 0) > a.en(s, 0) ? b : a);
  Auto lanzado(Superficie s, double kmh) => Auto(0, plano(s))
    ..neumatico = bueno(s)
    ..ponerEn(2000, 0)
    ..avance = 2000
    ..vz = -kmh / 3.6;
  double angulo(Auto a) => atan2(a.deLado.abs(), a.haciaAdelante) * 180 / pi;

  test('no se puede ir siempre a fondo: acelerando la curva se abre, y frenando antes se toma', () {
    // Una curva de 30 metros a 120 km/h no cabe en ningún piso; a 55, en tierra, sí.
    double radio(Superficie s, double kmh, bool gas) {
      final a = lanzado(s, kmh), m = Mandos()..giro = 1..acelera = gas;
      for (var i = 0; i < 60; i++) {
        a.paso(m);
      }
      return a.rapidez / a.gira.abs();
    }

    for (final s in [Superficie.asfalto, Superficie.tierra, Superficie.nieve]) {
      expect(radio(s, 120, true), greaterThan(55), reason: s.name);
    }
    expect(radio(Superficie.tierra, 55, false), lessThan(28));
    double frena(Superficie s) {
      final a = lanzado(s, 100), z = a.z, m = Mandos()..frena = true;
      while (a.haciaAdelante > .6) {
        a.paso(m);
      }
      return z - a.z;
    }

    final asfalto = frena(Superficie.asfalto), tierra = frena(Superficie.tierra), nieve = frena(Superficie.nieve);
    print('de 100 a 0: asfalto ${asfalto.round()} m, tierra ${tierra.round()} m, nieve ${nieve.round()} m');
    expect(asfalto, inInclusiveRange(16, 23));
    expect(tierra, greaterThan(asfalto * 1.15));
    expect(nieve, greaterThan(tierra * 1.1));
  });

  test('el carro aguanta uno o dos choques de frente antes del rojo, menos a gran velocidad', () {
    int tras(double kmh, int veces, {int pasos = 60}) {
      final a = lanzado(Superficie.asfalto, 50);
      for (var k = 0; k < veces; k++) {
        a.golpe(kmh / 3.6, -sin(a.rumbo), cos(a.rumbo));
        for (var i = 0; i < pasos; i++) {
          a.paso(Mandos());
        }
      }
      return a.dano[0];
    }

    expect([for (var k = 1; k <= 3; k++) tras(60, k)], [1, 2, 3]);
    expect([for (var k = 1; k <= 2; k++) tras(90, k)], [2, 3]);
    expect(tras(110, 1), 3);
    expect(tras(30, 9), 1);
    expect(tras(15, 9), 0);
    // Los rebotes de un mismo choque son uno solo.
    expect(tras(60, 4, pasos: 3), 1);
  });

  test('frenar girando también frena: derrapa un poco, no se atraviesa ni sigue de largo', () {
    for (final s in [Superficie.asfalto, Superficie.tierra, Superficie.grava, Superficie.nieve, Superficie.lodo]) {
      for (final kmh in [60.0, 100.0, 140.0]) {
        double para(double giro) {
          final a = lanzado(s, kmh), x = a.x, z = a.z, m = Mandos()..frena = true..giro = giro;
          var pasos = 0;
          while (a.rapidez > 1) {
            a.paso(m);
            if (a.rapidez > 5) expect(angulo(a), lessThan(s.agarre < .6 ? 38 : 28), reason: '${s.name} $kmh');
            expect(++pasos, lessThan(400), reason: '${s.name} $kmh');
          }
          return sqrt((a.x - x) * (a.x - x) + (a.z - z) * (a.z - z));
        }

        expect(para(1), lessThan(para(0)), reason: '${s.name} $kmh');
        // Medio segundo frenando y girando: la cola se corre un poco; y al soltar el freno y el botón, se endereza.
        if (kmh < 100) continue;
        final a = lanzado(s, kmh), m = Mandos()..frena = true..giro = 1;
        for (var i = 0; i < 30; i++) {
          a.paso(m);
        }
        expect(angulo(a), inInclusiveRange(8, 20), reason: '${s.name} $kmh');
        for (var i = 0; i < 50; i++) {
          a.paso(Mandos()..acelera = true);
        }
        expect(angulo(a), lessThan(s == Superficie.lodo ? 8 : 4), reason: '${s.name} $kmh');
      }
    }
  });

  test('el freno de mano suelta la cola, el derrape se sostiene con el gas en piso suelto, y nunca da un trompo', () {
    for (final s in [Superficie.asfalto, Superficie.tierra, Superficie.grava, Superficie.nieve]) {
      for (final kmh in [60.0, 90.0, 130.0, 165.0]) {
        final a = lanzado(s, kmh), m = Mandos()..giro = 1;
        var peor = 0.0, sostiene = 0.0;
        for (var i = 0; i < 120; i++) {
          m
            ..mano = i < 24
            ..acelera = i >= 24;
          a.paso(m);
          peor = max(peor, angulo(a));
          if (i == 70) sostiene = angulo(a);
        }
        m.giro = 0;
        for (var i = 0; i < 90; i++) {
          a.paso(m);
        }
        print('${s.name} a ${kmh.round()}: hasta ${peor.round()}°, sostiene ${sostiene.round()}°, al soltar ${angulo(a).round()}°');
        expect(peor, inInclusiveRange(17, 56), reason: '${s.name} $kmh');
        if (s != Superficie.asfalto && kmh < 140) expect(sostiene, greaterThan(9), reason: '${s.name} $kmh');
        expect(angulo(a), lessThan(4), reason: 'se endereza: ${s.name} $kmh');
      }
    }
    // Con el freno de mano pegado todo el tiempo tampoco se va de cola.
    final a = lanzado(Superficie.tierra, 130), m = Mandos()..giro = 1..mano = true..acelera = true;
    for (var i = 0; i < 150; i++) {
      a.paso(m);
      expect(angulo(a), lessThan(62));
    }
  });

  test('las pistas son de rally: casi todo curvas, con subidas, y siempre la misma para la misma semilla', () {
    for (final e in etapas) {
      if (e.plano != null) continue; // La ciudad es otra cosa: ver rally_ciudad_test.dart.
      final p = Pista(e), q = Pista(e), a = p.muestra(Pista.salida), b = p.muestra(p.meta);
      expect(p.n, q.n);
      expect(p.x, q.x);
      expect(p.y, q.y);
      var recto = 0, racha = 0, larga = 0, cerradas = 0;
      for (var i = a; i < b; i++) {
        final k = p.curva[i].abs();
        racha = k < 1 / 300 ? racha + 1 : 0;
        if (racha > 0) recto++;
        larga = max(larga, racha);
        if (k > 1 / 60) cerradas++;
      }
      final nombre = e.nombre;
      // La de los cruces lleva a propósito más rectas: en ellas están los desvíos a 90°. Y Finlandia, para los saltos.
      expect(recto / (b - a), lessThan(identical(e, finlandia) ? .46 : identical(e, crucesDeZlin) ? .38 : .33), reason: nombre);
      expect(larga * paso, lessThan(270), reason: nombre);
      expect(cerradas / (b - a), greaterThan(.20), reason: nombre);
      expect(b * paso - a * paso, inInclusiveRange(6000, 7200), reason: nombre);
      expect(p.notas.length, greaterThan(50), reason: nombre);
      for (var i = 1; i < p.notas.length; i++) {
        expect(p.notas[i].s, greaterThanOrEqualTo(p.notas[i - 1].s - 13), reason: nombre);
      }
    }
    // El azar propio: estos números no pueden cambiar de un teléfono a otro ni de una versión a otra sin subir versionRally.
    final z = Azar(77);
    expect([for (var i = 0; i < 4; i++) z.hasta(1000)], [563, 538, 55, 89]);
  });

  test('el copiloto canta todo el recorrido: frases cortas, a tiempo, y sin pisarse', () {
    for (final e in etapas) {
      final p = Pista(e), c = Copiloto(), dichas = <(double, String)>[];
      const v = 22.0;
      for (var s = Pista.salida; s < p.meta; s += v / 60) {
        final f = c.toca(p.notas, s, v);
        if (f != null) dichas.add((s, f));
      }
      expect(dichas.length, greaterThan(30), reason: e.nombre);
      expect(dichas.first.$1, lessThan(Pista.salida + 250), reason: e.nombre);
      var juntas = 0;
      for (final (i, (s, f)) in dichas.indexed) {
        expect(f.length, lessThan(75), reason: f);
        // Lo que tarda en decirla (a unas 19 letras por segundo) cabe antes de la siguiente.
        if (i > 0 && (s - dichas[i - 1].$1) / v < dichas[i - 1].$2.length / 19) juntas++;
      }
      print('${e.nombre}: ${dichas.length} frases, $juntas cortadas; ${dichas.take(4).map((x) => x.$2).join(' / ')}');
      expect(juntas / dichas.length, lessThan(.2), reason: e.nombre);
    }
  });

  test('por el portón y entre las pacas siempre queda por dónde pasar', () {
    var cuantos = 0;
    for (final e in etapas) {
      final p = Pista(e);
      for (final q in p.detalles) {
        final filas = <double, List<Obstaculo>>{};
        for (var t = max(0, q.s ~/ 48 - 1); t <= (q.s + q.largo) ~/ 48 + 1; t++) {
          for (final o in p.obstaculos(t)) {
            if (o.tipo == TipoObstaculo.poste || o.tipo == TipoObstaculo.paca && o.s > q.s && o.s < q.s + q.largo) (filas[(o.s * 10).roundToDouble()] ??= []).add(o);
          }
        }
        for (final f in filas.values) {
          final w = p.ancho[p.muestra(f.first.s)];
          var hueco = 0.0, va = 0.0;
          for (var d = -w; d <= w; d += .05) {
            va = f.any((o) => (o.d - d).abs() < o.radio) ? 0 : va + .05;
            hueco = max(hueco, va);
          }
          cuantos++;
          expect(hueco, q.que == Detalle.portonAngosto ? inInclusiveRange(medioAncho * 2 + .5, medioAncho * 2 + 1) : greaterThan(medioAncho * 2 + 1.5), reason: '${e.nombre} ${q.que}');
        }
      }
    }
    expect(cuantos, greaterThan(20));
  });

  test('con el botón apretado no deja de doblar, y al pasar al otro lado obedece enseguida', () {
    double camino(Auto a) => atan2(a.vx, -a.vz);
    for (final (s, kmh, minimo) in [(Superficie.tierra, 35.0, 30), (Superficie.tierra, 100.0, 22), (Superficie.tierra, 150.0, 22), (Superficie.asfalto, 150.0, 30), (Superficie.nieve, 120.0, 15)]) {
      final a = lanzado(s, kmh), m = Mandos()..giro = 1..acelera = true;
      // Tres segundos apretado: el camino y la carrocería siguen girando siempre.
      for (var i = 1; i <= 180; i++) {
        final antes = camino(a);
        a.paso(m);
        final dobla = (camino(a) - antes) * 60 * 180 / pi;
        if (i > 20) {
          expect(a.gira * 180 / pi, greaterThan(8), reason: '${s.name} $kmh, paso $i');
          expect(dobla, greaterThan(12), reason: '${s.name} $kmh, paso $i');
        }
        if (i == 60) expect(camino(a) * 180 / pi, greaterThan(minimo * .8), reason: '${s.name} $kmh');
      }
      final b = lanzado(s, kmh);
      for (var i = 0; i < 36; i++) {
        b.paso(m);
      }
      m.giro = -1;
      var pasos = 0;
      for (var va = camino(b) - 1; camino(b) >= va && pasos < 200; pasos++) {
        va = camino(b);
        b.paso(m);
      }
      expect(pasos, lessThan(s == Superficie.nieve ? 21 : 18), reason: '${s.name} $kmh');
    }
  });

  test('los trozos que arma el otro hilo son idénticos a los de siempre, y se corre sin armar casi nada aquí', () async {
    for (final etapa in const [crucesDeZlin, finlandia]) {
    final p = Pista(etapa), m = Mundo(p), o = Obrero(p);
    Future<void> espera(bool Function() ya) async {
      for (var i = 0; i < 500 && !ya(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(ya(), true);
    }

    await espera(() => o.libre);
    for (final t in [0, 5, 40, if (p.cruces.isNotEmpty) p.trozos + 1]) {
      o.pedir(t);
      await espera(() => o.listos.containsKey(t));
      final a = o.listos[t]!, b = m.armar(t, 0);
      expect(a.mensaje, b.mensaje);
      expect(a.rayos, b.rayos);
    }
    expect(o.roto, false);
    o.cerrar();
    }
  });

  test('la dirección responde siempre, también si el carro despega un poco al salir de una curva', () {
    var clavado = 0, veces = 0;
    for (final e in etapas) {
      final p = Pista(e), a = Auto(0, p)..aLaParrilla(0), ch = Chofer(a, 1, 1);
      for (var t = 0; a.s < p.meta - 80 && t < 40000; t++) {
        ch.pensar([a]);
        a.paso(ch.mandos);
        if (!a.enAire || a.rapidez < 9) continue;
        for (final g in const [-1.0, 1.0]) {
          final b = Auto(1, p)
            ..x = a.x
            ..y = a.y
            ..z = a.z
            ..vx = a.vx
            ..vy = a.vy
            ..vz = a.vz
            ..s = a.s
            ..d = a.d
            ..rumbo = a.rumbo
            ..avance = a.avance
            ..enAire = true;
          final m = Mandos()
            ..giro = g
            ..acelera = true;
          for (var i = 0; i < 24; i++) {
            b.paso(m);
          }
          veces++;
          if ((b.rumbo - a.rumbo) * g * 180 / pi < 3.5) clavado++;
        }
      }
    }
    print('en el aire: $veces intentos, $clavado sin girar');
    expect(veces, greaterThan(500));
    expect(clavado / veces, lessThan(.02));
  });

  test('las calles cerradas: pocas, en algunas pistas, lejos del resto del camino y siempre las mismas', () {
    var con = 0;
    for (final e in etapas) {
      if (e.plano != null) continue; // La ciudad es otra cosa: ver rally_ciudad_test.dart.
      final p = Pista(e), otra = Pista(e);
      if (!identical(e, crucesDeZlin)) expect(p.cruces.length, lessThanOrEqualTo(8), reason: e.nombre);
      expect([for (final c in p.cruces) (c.i, c.lado, c.cierre)], [for (final c in otra.cruces) (c.i, c.lado, c.cierre)]);
      if (p.cruces.isNotEmpty) con++;
      for (final (k, c) in p.cruces.indexed) {
        final b = p.inicioCalle(k);
        // Donde empalma está a la altura del camino, y sin escalones en todo lo que mide.
        expect(p.y[b], closeTo(p.y[c.i], .3));
        for (var j = 1; j < p.muestrasCalle; j++) {
          expect((p.y[b + j] - p.y[b + j - 1]).abs() / paso, lessThan(.36), reason: '${e.nombre} $k $j');
          for (var i = 0; i < p.n; i += 2) {
            if (i > c.i - 26 && i < c.i + 50) continue;
            expect(pow(p.x[i] - p.x[b + j], 2) + pow(p.z[i] - p.z[b + j], 2), greaterThan(36 * 36), reason: '${e.nombre} $k');
          }
        }
      }
    }
    expect(con, inInclusiveRange(8, 14));
    expect(Pista(valleDelMosela).cruces.length, greaterThanOrEqualTo(5));
  });

  test('quien se mete por una calle cerrada topa con las vallas, y sale en reversa', () {
    var cuantas = 0;
    for (final e in etapas) {
      for (final espejo in [false, true]) {
        final p = Pista(e, espejo: espejo);
        for (final (k, c) in p.cruces.indexed) {
          if (c.abierto) continue;
          final a = Auto(0, p)..ponerEn(c.i * paso - 6, 0), b = p.inicioCalle(k), m = Mandos();
          a.avance = a.s;
          a.fantasma = 0;
          var lejos = 0.0;
          for (var t = 0; t < 420; t++) {
            // Sigue por el centro de la otra calle, despacio.
            final s = p.enCalle(k, a.x, a.z).$1, q = b + ((s + 7) / paso).round().clamp(0, Cruce.muestras - 1);
            var g = atan2(p.x[q] - a.x, -(p.z[q] - a.z)) - a.rumbo;
            g = (g + pi) % (2 * pi) - pi;
            m
              ..giro = (g * 3).clamp(-1.0, 1.0)
              ..acelera = a.rapidez < 11;
            if (a.rapidez < 2 && t > 200) break;
            a.paso(m);
            lejos = max(lejos, p.enCalle(k, a.x, a.z).$1);
          }
          expect(lejos, inInclusiveRange(c.cierre * paso - 7, c.cierre * paso + .5), reason: '${e.nombre} $k espejo $espejo');
          expect(a.dano[0], lessThan(3));
          final (s0, _) = p.enCalle(k, a.x, a.z);
          for (var t = 0; t < 120; t++) {
            a.paso(Mandos()..frena = true);
          }
          expect(p.enCalle(k, a.x, a.z).$1, lessThan(s0 - 4), reason: '${e.nombre} $k: no sale');
          cuantas++;
        }
      }
    }
    expect(cuantas, greaterThan(40));
  });

  // Lleva el auto por el centro de la calle [k], para allá o de vuelta.
  void porLaCalle(Pista p, Auto a, int k, Mandos m, {bool vuelve = false}) {
    final t = p.enCalle(k, a.x, a.z).$1 + (vuelve ? -7 : 7), q = p.inicioCalle(k) + (t / paso).round().clamp(0, p.muestrasCalle - 1);
    final g = (atan2(p.x[q] - a.x, -(p.z[q] - a.z)) - a.rumbo + pi) % (2 * pi) - pi;
    m
      ..giro = (g * 3).clamp(-1.0, 1.0)
      ..frena = false
      ..acelera = a.rapidez < 12;
  }

  test('por una calle abierta se puede ir, el juego avisa, no se avanza, y se regresa manejando', () {
    var cuantas = 0;
    for (final espejo in [false, true]) {
      final p = Pista(bosqueDelAlba, espejo: espejo);
      expect(p.cruces.length, greaterThanOrEqualTo(6));
      for (final (k, c) in p.cruces.indexed) {
        final que = 'calle $k espejo $espejo', a = Auto(0, p)..ponerEn(c.i * paso - 6, 0), m = Mandos();
        a
          ..avance = a.s
          ..fantasma = 0;
        var lejos = 0.0, yAntes = a.y, salto = 0.0, repuesto = false, avisado = 0;
        void anda({bool vuelve = false}) {
          porLaCalle(p, a, k, m, vuelve: vuelve);
          a.paso(m);
          repuesto |= a.sucesos.any((e) => e.$1 == Suceso.repuesto);
          a.sucesos.clear();
          salto = max(salto, (a.y - yAntes).abs());
          yAntes = a.y;
          if (a.perdido) avisado++;
        }

        for (var t = 0; t < 60 * 15; t++) {
          anda();
          lejos = max(lejos, p.enCalle(k, a.x, a.z).$1);
          if (lejos > 126) break;
        }
        expect(lejos, greaterThan(125), reason: que);
        expect(a.calle, k, reason: que);
        expect(a.perdido, true, reason: que);
        expect(avisado, greaterThan(60), reason: que);
        expect(a.avance, lessThan(c.i * paso + 60), reason: que);
        // De regreso: mirando para el camino ya no hace falta el aviso.
        final t0 = p.enCalle(k, a.x, a.z).$1;
        a
          ..vx = 0
          ..vz = 0
          ..rumbo += pi;
        for (var t = 0; t < 60; t++) {
          anda(vuelve: true);
        }
        expect(p.enCalle(k, a.x, a.z).$1, lessThan(t0), reason: que);
        expect(a.perdido, false, reason: que);
        for (var t = 0; t < 60 * 14 && a.calle >= 0; t++) {
          anda(vuelve: true);
        }
        expect(a.calle, -1, reason: que);
        expect(repuesto, false, reason: que);
        // Ni al entrar ni al salir hay escalones, y el auto no se dañó.
        expect(salto, lessThan(.25), reason: que);
        cuantas++;
      }
    }
    expect(cuantas, greaterThan(11));
  });

  test('donde se acaba la calle abierta hay vallas, y de ahí también se sale', () {
    final p = Pista(bosqueDelAlba);
    for (final (k, c) in p.cruces.indexed) {
      final a = Auto(0, p)..neumatico = Neumatico.lluvia..ponerEn(c.i * paso - 6, 0), m = Mandos();
      a.avance = a.s;
      var lejos = 0.0;
      for (var t = 0; t < 60 * 20 && !a.sucesos.any((e) => e.$1 == Suceso.repuesto); t++) {
        porLaCalle(p, a, k, m);
        a.paso(m);
        lejos = max(lejos, p.enCalle(k, a.x, a.z).$1);
      }
      expect(lejos, inInclusiveRange(c.fin * paso - 7, c.fin * paso + 1), reason: '$k');
      expect(a.calle, -1, reason: 'si se queda pegado contra las vallas, lo devuelven');
      expect(a.s, lessThan(c.i * paso + 60));
    }
  });

  test('la de los cruces: muchos y de todo tipo, siempre avisados a tiempo y para donde es, y quien se equivoca entra, topa y vuelve', () {
    for (final espejo in [false, true]) {
      final p = Pista(crucesDeZlin, espejo: espejo);
      expect(p.cruces.length, greaterThanOrEqualTo(14));
      final derecho = p.cruces.where((c) => c.recta).length, izquierda = p.cruces.where((c) => !c.recta && c.lado > 0).length, derecha = p.cruces.where((c) => !c.recta && c.lado < 0).length;
      // Ninguna respuesta es la obvia: hay parecido de las tres.
      expect([derecho, izquierda, derecha], everyElement(inInclusiveRange(4, 6)));
      // Donde se doblan noventa grados la callecita es tan angosta y cerrada como las que no son.
      expect(p.cruces.where((c) => !c.recta && !c.escuadra && (p.rumbo[c.i + 16] - p.rumbo[c.i - 2]).abs() > 1.3).length, greaterThanOrEqualTo(5));
      for (final c in p.cruces) {
        expect(p.ancho[c.i], closeTo(Cruce.medio, .25));
        expect([c.borra(0), c.borra(20), c.borra(40)], [1, 1, 0]);
      }
      expect(p.cruces.where((c) => !c.recta && c.escuadra).length, greaterThanOrEqualTo(2), reason: 'las T');
      expect(p.lluvia.take(p.n).reduce(min), greaterThan(.99));
      for (final (k, c) in p.cruces.indexed) {
        final que = 'cruce $k espejo $espejo', s = c.i * paso;
        // La nota dice lo que hace el camino de verdad.
        final n = p.notas.where((n) => n.cruce && (n.s - s).abs() < 24).toList();
        expect(n.length, 1, reason: que);
        final dobla = p.rumbo[c.i + 20] - p.rumbo[c.i];
        expect(n.single.lado, c.recta ? 0 : dobla.sign.toInt(), reason: que);
        if (c.recta) expect(dobla.abs(), lessThan(.2), reason: que);
        if (!c.recta) expect(c.lado, -n.single.lado, reason: que);
        // A 100 km/h el copiloto lo dice al menos dos segundos antes, y la palabra es la correcta.
        final voz = Copiloto();
        double? donde;
        var frase = '';
        for (var a = max(41.0, s - 400); a < s && donde == null; a += .5) {
          final f = voz.toca(p.notas, a, 27.8);
          if (f != null && f.contains('cruce') && n.single.s - a < 200) (donde, frase) = (a, f);
        }
        expect(donde, isNotNull, reason: que);
        expect(s - donde!, greaterThan(56), reason: '$que: $frase');
        final dice = frase.substring(frase.indexOf('cruce'));
        expect(dice, startsWith(c.recta ? 'cruce, sigue derecho' : 'cruce, '), reason: que);
        if (!c.recta) expect(dice.indexOf(n.single.lado > 0 ? 'derecha' : 'izquierda'), inInclusiveRange(0, 20), reason: '$que: $frase');
        // Las señales, a los dos lados, por fuera de donde llega el auto.
        final m = Mundo(p);
        var senales = 0;
        for (final t in {(c.i - 44) ~/ pasosTrozo, (c.i - 20) ~/ pasosTrozo}) {
          senales += m.armar(t, 0).mensaje.buffer.asByteData().getInt32((4 + (c.recta ? Cosa.senalDerecho : Cosa.senalGira).index) * 4, Endian.little);
        }
        expect(senales, greaterThanOrEqualTo(4), reason: que);
        // Nada tapa la entrada: se llega a las vallas, que están adentro, y de ahí se vuelve.
        expect((c.fin - c.cierre) * paso, 60);
        final a = Auto(0, p)..ponerEn(s - 6, 0), md = Mandos();
        a.avance = a.s;
        var lejos = 0.0;
        for (var t = 0; t < 900 && lejos < c.fin * paso - 14; t++) {
          porLaCalle(p, a, k, md);
          if (c.escuadra && lejos < 30) md.acelera = a.rapidez < 7;
          a.paso(md);
          lejos = max(lejos, p.enCalle(k, a.x, a.z).$1);
        }
        expect(lejos, greaterThan(c.fin * paso - 15), reason: que);
        expect(a.perdido, true, reason: que);
        expect(a.sucesos.any((e) => e.$1 == Suceso.golpe || e.$1 == Suceso.repuesto), false, reason: que);
        a
          ..vx = 0
          ..vz = 0
          ..rumbo += pi;
        for (var t = 0; t < 900 && a.calle >= 0; t++) {
          porLaCalle(p, a, k, md, vuelve: true);
          a.paso(md);
        }
        expect(a.calle, -1, reason: que);
        expect(a.sucesos.any((e) => e.$1 == Suceso.repuesto), false, reason: que);
      }
    }
    // Agarra menos que las demás, igual que Finlandia (mojada a propósito).
    expect([for (final e in etapas) if (e.agarre != 1) e.nombre], [crucesDeZlin.nombre, finlandia.nombre, lyon.nombre]);
  });

  test('la etapa del amanecer: sale de noche, a mitad de camino aclara y termina con sol', () {
    final p = Pista(bosqueDelAlba), l = p.meta - Pista.salida;
    double n(double f) => p.noche(Pista.salida + l * f);
    expect(n(0), inInclusiveRange(.8, .95));
    expect(n(.37), inInclusiveRange(.2, .7));
    expect(n(.55), 0);
    for (var f = .0; f < 1; f += .01) {
      expect(n(f + .01), lessThanOrEqualTo(n(f)));
    }
    double luz(double f) => Ambiente.en(p, Pista.salida + l * f).take(6).reduce((a, b) => a + b);
    expect(luz(.8), greaterThan(luz(0) * 2.5));
    expect(Pista(valleDelMosela).noche(900), 0);
    expect(Pista(nocheDeMontana).noche(900), 1);
    // Tiene de todo: barro y grava enteros, portones angostos, rectas largas que acaban en U.
    for (final q in [Superficie.lodo, Superficie.grava, Superficie.asfalto]) {
      expect(p.sup.take(p.n).where((x) => x == q.index).length * paso, greaterThan(500), reason: '$q');
    }
    expect(p.detalles.where((d) => d.que == Detalle.portonAngosto).length, greaterThanOrEqualTo(3));
  });

  test('las pistas salen al azar, sin repetir, y si se escoge una es la primera', () {
    for (var s = 0; s < 60; s++) {
      final l = Carrera.sorteo(s), con = Carrera.sorteo(s, 16);
      expect({...l}.length, etapas.length);
      expect({...con}.length, etapas.length);
      expect(con.first, 16);
      expect(Carrera.sorteo(s), l);
    }
    // Todas tienen la misma suerte de salir primero.
    final veces = List.filled(etapas.length, 0);
    for (var s = 0; s < 1700; s++) {
      veces[Carrera.sorteo(s * 7919).first]++;
    }
    expect(veces.reduce(min), greaterThan(55));
    expect(veces.reduce(max), lessThan(160));
    expect(maxEtapas, etapas.length);
  });

  test('no frenar nunca y apoyarse en las vallas es más lento que manejar limpio, y con todo dañado igual se llega', () {
    // El mismo piloto con botones y una décima de reacción: frenando, sin frenar nunca, y con el auto destruido.
    double corre(Pista p, {bool frena = true, bool roto = false}) {
      final a = Auto(0, p)..aLaParrilla(1), ch = Chofer(a, 2, 1), m = Mandos(), cola = <(double, bool)>[];
      if (roto) a.dano.fillRange(0, 4, 3);
      var g = 0.0, k = 0;
      for (; a.s < p.meta && k < 60 * 720; k++) {
        ch.pensar([a]);
        cola.add((ch.mandos.giro, ch.mandos.frena));
        if (cola.length <= 6) continue;
        final (giro, freno) = cola.removeAt(0);
        g = giro.abs() > .33 ? giro.sign : (giro.abs() < .16 ? 0 : g);
        a.paso(m
          ..giro = g
          ..frena = frena && freno
          ..acelera = !(frena && freno));
      }
      return k / 60;
    }

    var limpio = 0.0, bruto = 0.0;
    for (final e in etapas) {
      final p = Pista(e);
      limpio += corre(p) / etapas.length;
      bruto += corre(p, frena: false) / etapas.length;
      expect(corre(p, roto: true), lessThan(600), reason: e.nombre);
    }
    print('por etapa: limpio ${limpio.toStringAsFixed(1)} s, sin frenar ${bruto.toStringAsFixed(1)} s');
    expect(bruto, greaterThan(limpio + 5));
  });

  test('Finlandia: saltos altos con curva al caer, y árboles donde el auto se queda trabado y sale en reversa', () {
    final p = Pista(finlandia);
    // Solo ella tiene árboles, nunca encima del camino, y caben en la cuenta de cada trozo.
    for (final e in etapas) {
      final q = Pista(e);
      final n = [for (var t = 0; t < q.trozos; t++) q.obstaculos(t)];
      expect(n.expand((l) => l).where((o) => o.tipo == TipoObstaculo.arbol).length, e.arboles ? greaterThan(1200) : 0, reason: e.nombre);
      if (!e.arboles) continue;
      for (final l in n) {
        expect(l.length, lessThan(60));
        expect({for (final o in l) o.id}.length, l.length);
        for (final o in l.where((o) => o.tipo == TipoObstaculo.arbol)) {
          expect(o.d.abs() - o.radio, greaterThan(q.en(q.ancho, o.s) + 1.4));
          expect(o.d.abs(), lessThan(q.en(o.d > 0 ? q.bordeD : q.bordeI, o.s)));
        }
      }
    }
    // Una curva empieza a menos de noventa metros de donde acaba cada salto alto.
    var saltos = 0;
    for (var i = p.muestra(300); i < p.muestra(p.meta); i++) {
      if (p.cresta[i] < 4 || p.cresta[i + 1] >= 4) continue;
      saltos++;
      expect([for (var k = i; k < i + 45; k++) p.curva[k].abs()].reduce(max), greaterThan(1 / 70), reason: '${i * paso}');
    }
    expect(saltos, greaterThanOrEqualTo(6));
    // Angosta, siempre con lluvia, y con horquillas de sobra: varias al final de una recta larga.
    final fin = p.muestra(p.meta), horquillas = [for (final q in p.notas) if (q.severidad == 1 && q.s > 200) q];
    expect([for (var i = 60; i < fin; i++) p.ancho[i] * 2].reduce((a, b) => a + b) / (fin - 60), lessThan(7.2));
    expect([for (var i = 60; i < fin; i++) p.lluvia[i]].reduce(min), greaterThan(.7));
    expect(horquillas.length, greaterThanOrEqualTo(12));
    expect(horquillas.where((q) => [for (var i = p.muestra(q.s) - 65; i < p.muestra(q.s) - 5; i++) p.curva[i].abs()].reduce(max) < 1 / 300).length, greaterThanOrEqualTo(4));
    expect(p.notas.where((q) => q.extras.contains('angosto')), isEmpty);
    // De frente contra un árbol, desde muchos sitios: se para, se daña, y con el freno sale para atrás.
    var choques = 0, parados = 0, salen = 0;
    for (var s = 400.0; s < p.meta - 200; s += 90) {
      for (final l in const [-1.0, 1.0]) {
        final a = Auto(0, p)
          ..neumatico = Neumatico.lluvia
          ..ponerEn(s, 0)
          ..avance = s;
        a
          ..rumbo += l * .45
          ..vx = sin(a.rumbo) * 25
          ..vz = -cos(a.rumbo) * 25;
        final m = Mandos()..acelera = true;
        for (var t = 0; t < 110; t++) {
          a.paso(m);
        }
        if (a.dano.every((d) => d == 0)) continue;
        choques++;
        if (a.rapidez > 3) continue;
        parados++;
        final x = a.x, z = a.z;
        for (var t = 0; t < 70; t++) {
          a.paso(Mandos()..frena = true);
        }
        if (sqrt((a.x - x) * (a.x - x) + (a.z - z) * (a.z - z)) > 1.5) salen++;
      }
    }
    print('Finlandia: $saltos saltos, $choques choques contra árboles, $parados quedan parados, $salen salen en reversa, horquillas en ${[for (final q in horquillas) q.s.round()]}');
    expect(choques, greaterThan(70));
    expect(parados / choques, greaterThan(.45));
    expect(salen / parados, greaterThan(.85));
  });

  test('la ayuda al soltar los botones es leve, dura un instante y no maneja sola', () {
    // Sin tocar la dirección: cuánto tarda en dar con una valla, con la ayuda y sin ella.
    double solo(bool ayuda) {
      final l = <double>[];
      for (final e in etapas) {
        final p = Pista(e);
        for (var s = 200.0; s < p.meta - 600; s += 120) {
          final a = Auto(0, p)
            ..ponerEn(s, 0)
            ..avance = s;
          a
            ..vx = sin(a.rumbo) * 60 / 3.6
            ..vz = -cos(a.rumbo) * 60 / 3.6;
          final m = Mandos();
          var k = 0;
          for (; k < 1200 && !a.sucesos.any((q) => q.$1 == Suceso.golpe || q.$1 == Suceso.roce); k++) {
            a.sucesos.clear();
            final v = ayuda ? a.acomoda(k / 60, 0) : 0.0;
            expect(v.abs(), lessThanOrEqualTo(.15));
            if (k >= 36) expect(v, 0);
            a.paso(m
              ..giro = v
              ..acelera = a.rapidez < 60 / 3.6);
          }
          l.add(k / 60);
        }
      }
      return (l..sort())[l.length ~/ 2];
    }

    final sin_ = solo(false), con = solo(true);
    print('sin tocar la dirección a 60: valla a los ${sin_.toStringAsFixed(1)} s, con la ayuda ${con.toStringAsFixed(1)} s');
    expect(con, lessThan(sin_ + 1.2));
    // Derrapando o cruzado no se mete.
    final a = lanzado(Superficie.tierra, 90);
    a.rumbo += .05;
    expect(a.acomoda(0, 0), isNot(0));
    // Ni deshace el giro que se acaba de dar.
    expect(a.acomoda(0, 1), 0);
    a.rumbo += .3;
    expect(a.derrape, greaterThan(.7));
    expect(a.acomoda(0, 0), 0);
  });

  test('por el puente angosto cabe un auto solo, y se pasa limpio si se va despacio', () {
    var cuantos = 0;
    for (final e in etapas) {
      final p = Pista(e);
      for (var i = 1; i < p.n; i++) {
        if (p.rio[i] != 3 || p.rio[i - 1] == 3) continue;
        cuantos++;
        for (var j = i; p.rio[j] == 3; j++) {
          final cabe = p.bordeI[j] + p.bordeD[j];
          expect(cabe, inInclusiveRange(medioAncho * 2 + 1.2, medioAncho * 4), reason: '${e.nombre} $j');
        }
        final a = Auto(0, p)..ponerEn(i * paso - 50, 0), ch = Chofer(a, 1, 1);
        a
          ..avance = a.s
          ..fantasma = 0;
        var t = 0;
        while (a.s < i * paso + 60 && t++ < 1500) {
          ch.pensar([a]);
          a.paso(ch.mandos);
        }
        expect(t, lessThan(1500));
        expect(a.sucesos.where((x) => x.$1 == Suceso.golpe || x.$1 == Suceso.repuesto), isEmpty, reason: e.nombre);
      }
    }
    expect(cuantos, inInclusiveRange(5, 9));
  });

  test('en las pistas quebradas las horquillas suben o bajan en plena vuelta y cambian de agarre', () {
    for (final e in etapas) {
      if (!(e.receta?.quebradas ?? false)) continue;
      final p = Pista(e), u = p.notas.where((n) => n.severidad == 1).toList();
      var quebradas = 0, sueltas = 0;
      for (final n in u) {
        if ((p.en(p.y, n.hasta) - p.en(p.y, n.s)).abs() > 3) quebradas++;
        final pisos = {for (var s = n.s; s < n.hasta; s += 2) for (final d in const [-3.0, 0.0, 3.0]) p.superficie(s, d)};
        if (pisos.length > 1) sueltas++;
      }
      print('${e.nombre}: ${u.length} horquillas, $quebradas quebradas, $sueltas con otro piso');
      expect(quebradas, greaterThanOrEqualTo(2), reason: e.nombre);
      expect(sueltas, greaterThanOrEqualTo(2), reason: e.nombre);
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
      expect(hay, greaterThanOrEqualTo(60), reason: e.nombre);
    }
  });

  test('cada daño quita velocidad y aceleración: amarillo 2 %, naranja 8 %, rojo 15 %; se suman, y en la parrilla sale nuevo', () {
    final a = Auto(0, Pista(vueltaCompleta))..aLaParrilla(0);
    a.golpe(30, -sin(a.rumbo), cos(a.rumbo));
    expect(a.dano, [3, 0, 0, 0]);
    expect(a.topeVelocidad, closeTo(velocidadMaxima * .85, 1e-9));
    for (final (d, queda) in [([1, 0, 0, 0], .98), ([0, 0, 2, 0], .92), ([0, 1, 2, 3], .75), ([3, 3, 3, 3], .55)]) {
      a.dano.setAll(0, d);
      expect(a.fuerza, closeTo(queda, 1e-9), reason: '$d');
      // De verdad llega a eso, y no más; y sale más despacio.
      double corre(List<int> dano, int pasos) {
        final b = lanzado(Superficie.asfalto, 1), m = Mandos()..acelera = true;
        b.dano.setAll(0, dano);
        for (var i = 0; i < pasos; i++) {
          // El motor fresco: aquí se mide solo el daño.
          b
            ..calor = calorSale
            ..paso(m);
        }
        return b.rapidez;
      }

      expect(corre(d, 2400) / corre([0, 0, 0, 0], 2400), closeTo(queda, .02), reason: '$d');
      expect(corre(d, 90) / corre([0, 0, 0, 0], 90), inInclusiveRange(queda - .06, queda + .04), reason: '$d');
    }
    a.aLaParrilla(1);
    expect(a.dano, [0, 0, 0, 0]);
    expect(a.topeVelocidad, velocidadMaxima);
  });

  test('gana quien suma más puntos: 10, 8, 6, 4, y nada a quien no llega en el minuto', () {
    expect(puntosDeEtapa([300000, 310000, 360000, 360001]), [10, 8, 6, 0]);
    expect(puntosDeEtapa([4, 3, 2, 1].map((i) => 200000 + i).toList()), [4, 6, 8, 10]);
    expect(puntosDeEtapa([null, null]), [0, 0]);
    expect(puestosDeEtapa([300000, 310000, null, 300000]), [0, 2, null, 0]);
    expect(tiemposDeEtapa([null, 200000, null, 200000]), [290000, 200000, 290000, 200000]);
    final c = Campeonato(3)
      ..anotar(0, [100000, 140000, null])
      ..anotar(1, [101000, 100000, 102000])
      ..anotar(2, [101000, 100000, 102000]);
    expect([for (var i = 0; i < 3; i++) c.puntos(i)], [26, 28, 12]);
    // Cuentan los puntos, no el tiempo.
    expect(c.total(1), greaterThan(c.total(0)));
    expect(c.orden, [1, 0, 2]);
    // Empate en puntos y en victorias: el menor tiempo de todo.
    final e = Campeonato(2)
      ..anotar(0, [100000, 101000])
      ..anotar(1, [101000, 100500]);
    expect((e.puntos(0), e.puntos(1)), (18, 18));
    expect(e.orden, [0, 1]);
    // Empate en puntos: primero las victorias.
    final v = Campeonato(3)
      ..anotar(0, [100000, 101000, 102000])
      ..anotar(1, [102000, 101000, 100000]);
    expect((v.puntos(0), v.puntos(1)), (16, 16));
    expect(v.orden.last, 1);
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
