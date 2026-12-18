// Mundo 9: el Malibú por Carúpano y el camión de asfalto estacionado en cada zona.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/fantasma.dart';
import 'package:iguana/mundo.dart';

void pasos(Mundo m, double segundos) {
  for (var k = 0; k < segundos * 60; k++) {
    m.actualizar(1 / 60);
  }
}

void main() {
  test('las zonas de asfaltado coinciden con los objetivos', () {
    expect(nivel9.postes, [for (final p in rutaCarupano.paradas) p * largoTramo]);
    expect(nivel9.largo, rutaCarupano.tramos * largoTramo);
    expect(rutaCarupano.rocas.length, 15);
    expect(nivel9.postes.length, 6);
  });

  test('el camión avanza solo', () {
    final m = Mundo(nivel: nivel9);
    pasos(m, 3);
    expect(m.x, greaterThan(5000));
    expect(m.vx, greaterThan(2500));
  });

  test('tocar ✔ en la zona de asfaltado la asfalta sin detenerse y sin huecos', () {
    final m = Mundo(nivel: nivel9)
      ..x = nivel9.postes[0] - 2700
      ..vx = veloCamion
      ..invul = 99;
    final k = m.carrera!;
    final suyos = k.hoyos.where((h) => h.parada == 0).toList();
    expect(suyos.length, greaterThan(8));
    expect(k.danadoEn(k.zParada(0) + 3000), isTrue);
    m.entrada.salto = true;
    pasos(m, .1);
    m.entrada.salto = false;
    expect(k.asfaltando, 0);
    expect(m.vx, greaterThan(veloCamion * .9), reason: 'el ✔ no frena');
    pasos(m, duraAsfalto + .2);
    expect(m.reparados, 1);
    expect(m.postes[0].listo, isTrue);
    expect(suyos.every((h) => h.tapado), isTrue);
    expect(suyos.any((h) => h.pisado), isFalse, reason: 'el asfalto nuevo va delante del carro');
    expect(k.asfaltadoEn(k.zParada(0) + 3000), isTrue);
    expect(k.danadoEn(k.zParada(0) + 3000), isFalse);
    expect(m.vx, greaterThan(veloCamion * .9));
  });

  test('el ✔ fuera de la zona no hace nada (ni frena)', () {
    final m = Mundo(nivel: nivel9)
      ..x = nivel9.postes[0] - 12000
      ..vx = veloCamion
      ..invul = 99;
    final k = m.carrera!;
    m.entrada.salto = true;
    pasos(m, .5);
    expect(k.asfaltando, -1);
    expect(m.vx, greaterThan(veloCamion * .9));
    // Mantenerlo pulsado al entrar a la zona tampoco cuenta: hay que tocarlo allí.
    m.x = nivel9.postes[0] - 2000;
    pasos(m, .2);
    expect(k.asfaltando, -1);
  });

  test('el deportivo pasa al jugador, y si lo adelanta vuelve a alcanzarlo', () {
    final m = Mundo(nivel: nivel9, mascota: null)..invul = 99;
    final k = m.carrera!;
    k.hoyos.clear();
    k.carros.clear();
    k.buses.clear();
    k.animales.clear();
    m
      ..x = 30000
      ..vx = veloCamion
      ..y = -350;
    pasos(m, 6);
    final d = k.deportivo;
    expect(d.estado, 'corre');
    expect(d.z, greaterThan(m.x), reason: 'ya lo pasó');
    expect(d.z - m.x, lessThan(20000), reason: 'se queda a la vista');
    // Después de pasarlo no frena: sigue más rápido que el carro.
    expect(d.velo, greaterThan(veloCamion + 500));
    // Con turbo el jugador lo alcanza y lo deja atrás…
    m.entrada.turbo = true;
    pasos(m, 14);
    expect(d.z, lessThan(m.x));
    // …y sin turbo, el deportivo lo vuelve a pasar.
    m.entrada.turbo = false;
    pasos(m, 10);
    expect(d.z, greaterThan(m.x));
  });

  test('pasar de largo no cumple el objetivo', () {
    final m = Mundo(nivel: nivel9)
      ..x = nivel9.postes[1] - 3000
      ..vx = veloCamion
      ..invul = 99;
    pasos(m, 2.5);
    expect(m.x, greaterThan(nivel9.postes[1] + despuesCheck));
    expect(m.postes[1].listo, isFalse);
    expect(m.carrera!.pasadas, contains(1));
  });

  test('un hueco bajo la rueda hace daño y frena; entre las ruedas no', () {
    final m = Mundo(nivel: nivel9);
    final k = m.carrera!;
    final h = k.hoyos.firstWhere((h) => h.parada < 0 && h.z > 8000);
    k.animales.clear();
    m
      ..x = h.z - 1200
      ..vx = 1000
      ..y = h.lado - ladoRueda;
    pasos(m, .6);
    expect(h.pisado, isTrue);
    expect(m.corazones, lessThan(m.maxCorazones));

    final n = Mundo(nivel: nivel9);
    final h2 = Hoyo(12000, 0, 110, -1);
    n.carrera!.hoyos
      ..clear()
      ..add(h2);
    n
      ..x = h2.z - 1200
      ..vx = 1000
      ..y = h2.lado;
    pasos(n, .6);
    expect(h2.pisado, isFalse);
  });

  test('el derrumbe: al pasar las 15 rocas se completa la misión', () {
    final m = Mundo(nivel: nivel9)
      ..x = rutaCarupano.inicioRocas * largoTramo + 10
      ..vx = veloDerrumbe;
    // Esquiva: se aparta de cada roca que se acerca.
    for (var k = 0; k < 40 * 60 && !m.gano; k++) {
      final cerca = m.carrera!.rocas.where((o) => o.rota < 0 && o.z - m.x < 5000 && o.z > m.x - 200).toList();
      // Busca el lugar más lejos de las rocas que vienen (y, si da igual, el más cercano).
      var meta = m.y, mejor = -1.0;
      for (var l = -ladoMax; l <= ladoMax; l += 20) {
        var d = 9999.0;
        for (final o in cerca) {
          d = min(d, (o.lado - l).abs());
        }
        final v = min(d, 700.0) - (l - m.y).abs() * .05;
        if (v > mejor) {
          mejor = v;
          meta = l;
        }
      }
      m.entrada
        ..izq = m.y > meta + 40
        ..der = m.y < meta - 40;
      m.actualizar(1 / 60);
    }
    expect(m.gano, isTrue);
    expect(m.carrera!.rocasPasadas, 15);
    expect(m.perdio, isFalse);
  });

  test('las rocas golpean si no se esquivan', () {
    final m = Mundo(nivel: nivel9, mascota: null)
      ..x = rutaCarupano.inicioRocas * largoTramo + 10
      ..vx = veloDerrumbe;
    pasos(m, 6);
    expect(m.corazones < m.maxCorazones || m.vidas < vidasInicio, isTrue);
  });

  test('al perder una vida revive en la última calle asfaltada', () {
    final m = Mundo(nivel: nivel9)
      ..x = 60000
      ..vx = veloCamion;
    m.puntoX = 24000;
    m.corazones = .5;
    final h = m.carrera!.hoyos.firstWhere((h) => h.z > 62000 && h.tapado == false);
    m.y = h.lado + ladoRueda;
    m.x = h.z - 1500;
    pasos(m, 3);
    expect(m.vidas, vidasInicio - 1);
    expect(m.x, lessThan(40000));
    expect(h.pisado, isFalse);
  });

  test('el poder derriba a los zamuros', () {
    final m = Mundo(nivel: nivel9)
      ..x = rutaCarupano.zamuros.first * largoTramo - 8000
      ..vx = veloCamion;
    pasos(m, .2);
    final k = m.carrera!;
    expect(k.animales.where((a) => a.plaga == Plaga.zamuro), hasLength(2));
    m.entrada.luz = true;
    pasos(m, 2.5);
    expect(k.animales.where((a) => a.plaga == Plaga.zamuro && a.vivo), isEmpty);
  });

  test('chocar un autobús estacionado no deja el camión encerrado', () {
    final m = Mundo(nivel: nivel9, mascota: null)..invul = 99;
    final k = m.carrera!;
    final bus = k.buses.firstWhere((b) => b.b.velo == 0);
    k.animales.clear();
    k.carros.clear();
    k.hoyos.clear();
    m
      ..x = bus.z - 4000
      ..y = bus.b.lado
      ..vx = veloCamion;
    pasos(m, 1.5);
    // Quedó pegado detrás del autobús…
    expect(m.x, lessThan(bus.z));
    expect(m.vx, lessThan(200));
    // …pero puede girar y seguir su camino.
    m.entrada.izq = bus.b.lado > 0;
    m.entrada.der = bus.b.lado < 0;
    pasos(m, 1);
    m.entrada
      ..izq = false
      ..der = false;
    pasos(m, 2);
    expect(m.x, greaterThan(bus.z + 3000));
  });

  test('al perder todas las vidas termina la partida', () {
    final m = Mundo(nivel: nivel9)..vx = veloCamion;
    final k = m.carrera!;
    var cuadros = 0;
    while (!m.perdio && cuadros < 60 * 60) {
      if (m.muerto < 0 && m.invul <= 0) {
        m.corazones = .5;
        k.hoyos.add(Hoyo(m.x + 1000, m.y + ladoRueda, 150, -1));
        k.hoyos.sort((a, b) => a.z.compareTo(b.z));
      }
      m.actualizar(1 / 60);
      cuadros++;
    }
    expect(m.perdio, isTrue);
  });

  test('un carro de frente choca si no se esquiva', () {
    final m = Mundo(nivel: nivel9, mascota: null);
    final k = m.carrera!;
    final c = k.carros.firstWhere((c) => !c.parado);
    k.animales.clear();
    m
      ..x = c.z0 - 30000
      ..y = c.lado0
      ..vx = veloCamion;
    pasos(m, 5);
    expect(c.estado, anyOf('choca', 'fuera'));
    expect(m.corazones, lessThan(m.maxCorazones));

    // Por el carril derecho pasa de largo.
    final n = Mundo(nivel: nivel9, mascota: null);
    final c2 = n.carrera!.carros.firstWhere((c) => !c.parado);
    n.carrera!.animales.clear();
    n.carrera!.hoyos.clear();
    n.carrera!.buses.clear();
    n.carrera!.zamuroSig = 99;
    n
      ..x = c2.z0 - 30000
      ..y = 600
      ..vx = veloCamion;
    pasos(n, 5);
    expect(c2.estado, 'fuera');
    expect(n.corazones, n.maxCorazones);
  });

  test('los zamuros rondan a la vista antes de picar a la gente de arriba', () {
    final m = Mundo(nivel: nivel9, mascota: null)
      ..x = rutaCarupano.zamuros.first * largoTramo - 11000
      ..vx = veloCamion;
    final k = m.carrera!;
    // Solo los zamuros: nada contra qué chocar (el carro de la prueba no se mueve de carril).
    k.hoyos.clear();
    k.buses.clear();
    pasos(m, 2.5);
    final z = k.animales.where((a) => a.plaga == Plaga.zamuro).toList();
    expect(z, hasLength(2));
    // Delante del camión y no muy lejos: se ven grandes.
    for (final a in z) {
      expect(a.z - m.x, inInclusiveRange(1000, 6000));
    }
    expect(k.apuntado, isNotNull);
    pasos(m, 4);
    expect(m.corazones, lessThan(m.maxCorazones));
  });

  test('el fantasma graba el camión', () {
    final m = Mundo(nivel: nivel9);
    final g = Grabacion();
    for (var k = 0; k < 120; k++) {
      m.actualizar(1 / 60);
      g.tomar(m);
    }
    final f = Fantasma(nombre: 'a', sexo: 'm', puesto: const [], estrellas: 1, tiempo: 2, datos: g.comprimir());
    final p = f.en(1.5)!;
    expect(p.modo, Modo.camion);
    expect(p.x, greaterThan(1000));
    expect(p.vx, greaterThan(1000)); // Se desliza entre muestra y muestra.
  });

  test('la vía no está llena: pocos carros y autobuses, y siempre hay por dónde pasar', () {
    final k = Mundo(nivel: nivel9).carrera!;
    expect(k.buses.length, lessThanOrEqualTo(8));
    expect(k.carros.where((c) => !c.parado).length, inInclusiveRange(4, 10));
    expect(k.carros.where((c) => c.parado).length, inInclusiveRange(3, 10));
    // Lo estacionado nunca queda frente a frente a los dos lados de la vía.
    final parados = [
      for (final b in k.buses)
        if (b.b.velo == 0) (b.z, b.b.lado),
      for (final c in k.carros)
        if (c.parado) (c.z0, c.lado0),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    for (var i = 1; i < parados.length; i++) {
      expect(parados[i].$1 - parados[i - 1].$1, greaterThan(3000));
    }
  });

  test('el camión de asfalto está estacionado en cada zona, y no hay nada estacionado encima', () {
    final m = Mundo(nivel: nivel9);
    final k = m.carrera!;
    for (var i = 0; i < nivel9.postes.length; i++) {
      final a = k.zAsfaltadora(i);
      // A un lado, en la zona donde hay que frenar.
      expect(a, inInclusiveRange(nivel9.postes[i] - antesParada, nivel9.postes[i]));
      expect(ladoAsfaltadora - medioAsfaltadora, greaterThan(350 + medioCamion), reason: 'por el carril derecho se pasa');
      for (final b in k.buses.where((b) => b.b.velo == 0)) {
        final cruza = b.z < a + largoAsfaltadora && b.z + largoBus > a && (b.b.lado - ladoAsfaltadora).abs() < medioBus + medioAsfaltadora;
        expect(cruza, isFalse, reason: 'autobús encima del camión de la zona $i');
      }
      for (final c in k.carros.where((c) => c.parado)) {
        final cruza = c.z < a + largoAsfaltadora && c.z + largoCarro > a && (c.lado - ladoAsfaltadora).abs() < medioCarro + medioAsfaltadora;
        expect(cruza, isFalse, reason: 'carro encima del camión de la zona $i');
      }
    }
  });

  test('chocar por detrás el camión de asfalto frena y hace daño', () {
    final m = Mundo(nivel: nivel9, mascota: null)..invul = 0;
    final k = m.carrera!;
    k.hoyos.clear();
    k.carros.clear();
    m
      ..x = k.zAsfaltadora(0) - 5000
      ..y = ladoAsfaltadora
      ..vx = veloCamion;
    pasos(m, 1.5);
    expect(m.x, lessThan(k.zAsfaltadora(0)));
    expect(m.corazones, lessThan(m.maxCorazones));
  });

  test('la mascota corre al lado del carro y el carro nunca la pisa', () {
    final m = Mundo(nivel: nivel9, mascota: 'tsunami')..invul = 99;
    final k = m.carrera!;
    k.hoyos.clear();
    k.carros.clear();
    k.buses.clear();
    m.vx = veloCamion;
    pasos(m, 1);
    expect(k.petLado - m.y, greaterThan(medioCamion), reason: 'va a la derecha');
    expect(k.petZ - m.x, inInclusiveRange(0, 600), reason: 'al lado, un poco atrás');
    // El carro se le echa encima hacia la derecha: ella se aparta y nunca queda debajo.
    var minimo = 1e9;
    m.entrada.der = true;
    for (var j = 0; j < 180; j++) {
      m.actualizar(1 / 60);
      if (k.petZ > m.x && k.petZ < m.x + largoCamion) minimo = min(minimo, (k.petLado - m.y).abs());
    }
    expect(minimo, greaterThanOrEqualTo(medioCamion));
    expect(k.petLado.abs(), lessThanOrEqualTo(medioVia + anchoAcera), reason: 'no se sale de la acera');
  });
}

/// Jugador automático del mundo 9: esquiva lo que viene, asfalta cada zona y dispara a los zamuros.
void manejar(Mundo m, double t) {
  final k = m.carrera!, e = m.entrada;
  final cerca = <(double, double)>[
    for (final o in k.rocas)
      if (o.rota < 0 && o.z - m.x < 5000 && o.z > m.x - 200) (o.lado, 360),
    for (final o in k.buses)
      if (o.z - m.x < 4000 && o.z + largoBus > m.x - 200) (o.b.lado, medioBus + medioCamion + 60),
    for (final c in k.carros)
      if (c.z - m.x < 6000 && c.z + largoCarro > m.x - 200) (c.lado, medioCarro + medioCamion + 60),
    if (k.deportivo.estado != 'espera' && k.deportivo.z - m.x < 3000 && k.deportivo.z > m.x - 1300) (k.deportivo.lado, 2 * medioCamion + 80),
    for (var i = 0; i < m.postes.length; i++)
      if (k.zAsfaltadora(i) - m.x < 4000 && k.zAsfaltadora(i) + largoAsfaltadora > m.x - 200) (ladoAsfaltadora, medioAsfaltadora + medioCamion + 60),
    for (final h in k.hoyos)
      if (!h.tapado && h.z - m.x < 2500 && h.z > m.x - 100) (h.lado, 250),
  ];
  var meta = m.y, mejor = -1e9;
  for (var l = -ladoMax; l <= ladoMax; l += 20) {
    var d = 9999.0;
    for (final (lado, ancho) in cerca) {
      d = min(d, (lado - l).abs() - ancho);
    }
    final v = min(d, 300.0) - (l - m.y).abs() * .05;
    if (v > mejor) {
      mejor = v;
      meta = l;
    }
  }
  e
    ..izq = m.y > meta + 40
    ..der = m.y < meta - 40
    ..abajo = k.montanaEn(m.x + 3000) && m.vx > veloCamion * .8 && k.curvaEn(m.x + 2000).abs() > .02
    ..luz = true
    ..angulo = -pi / 2
    // El ✔ en cada zona de asfaltado (soltar y volver a pulsar).
    ..salto = m.postes.any((p) => !p.listo && m.x > p.x - antesCheck && m.x < p.x + despuesCheck) && !e.salto;
}
