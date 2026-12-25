// Las cajas y las armas de la pelea callejera: las reglas, y que dos teléfonos vean lo mismo.
import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/conexion.dart';
import 'package:iguana/boxeo/peleadores.dart';

void corre(Combate c, double s) {
  for (var t = 0.0; t < s; t += 1 / 60) {
    c.paso(1 / 60);
  }
}

Combate pelea({double d = .85, int semilla = 5, int objetos = 3}) {
  final c = Combate(mio: peleadores[0], suyo: peleadores[1], semilla: semilla, objetos: Objetos(objetos))..cambiarFase(Fase.pelea, 1, 100);
  c.yo.x = -d / 2;
  c.rival.x = d / 2;
  c.paso(1 / 60);
  return c;
}

/// Le pone [a] en la mano (null: una caja).
Objeto da(Combate c, Boxeador b, Arma? a) {
  final o = a == null ? c.objetos!.lista.first : Objeto(900, a);
  if (a != null) c.objetos!.lista.add(o);
  o.sitio = Sitio.mano;
  b
    ..lleva = o
    ..ultimaArma = a;
  return o;
}

/// Un canal con retardo, que entrega en orden.
class Canal implements CanalBoxeo {
  Canal(this.retardo);
  final double retardo;
  late final Canal otro;
  final _llega = StreamController<Mensaje>.broadcast(sync: true);
  final _viaje = <(double, Mensaje)>[];
  double ahora = 0;
  void pasar(double dt) {
    ahora += dt;
    while (_viaje.isNotEmpty && _viaje.first.$1 <= ahora) {
      otro._llega.add(_viaje.removeAt(0).$2);
    }
  }

  @override
  Stream<Mensaje> get mensajes => _llega.stream;
  @override
  int? get hora => null;
  @override
  void estado(List<int> d) => _viaje.add((ahora + retardo, MensajeEstado(d)));
  @override
  void golpe(List<int> d) => _viaje.add((ahora + retardo, MensajeGolpe(d)));
  @override
  void resultado(List<int> d) => _viaje.add((ahora + retardo, MensajeResultado(d)));
  @override
  Future<void> salir() async {}
}

/// Dos teléfonos con la misma pelea.
(Combate, Combate, void Function(double)) enLinea({double retardo = .1}) {
  final ca = Canal(retardo), cb = Canal(retardo);
  ca.otro = cb;
  cb.otro = ca;
  final a = Combate(mio: peleadores[0], suyo: peleadores[1], remoto: true, semilla: 1, objetos: Objetos(3));
  final b = Combate(mio: peleadores[1], suyo: peleadores[0], anfitrion: false, remoto: true, semilla: 2, objetos: Objetos(3));
  final ea = Enlace(a, ca), eb = Enlace(b, cb);
  void pasa(double s) {
    for (var t = 0.0; t < s; t += 1 / 60) {
      for (final (c, e) in [(a, ea), (b, eb)]) {
        c.paso(1 / 60);
        e.cuadro(1 / 60);
      }
      ca.pasar(1 / 60);
      cb.pasar(1 / 60);
    }
  }

  a.cambiarFase(Fase.pelea, 1, 100);
  pasa(.5);
  return (a, b, pasa);
}

/// Lo que quita el mismo golpe con el puño pelado, en el mejor momento.
double aPuno(Golpe g, bool cuerpo) {
  final c = pelea();
  c.yo
    ..sinGolpear = 9
    ..contra = 1;
  c.lanzar(c.yo, g, cuerpo: cuerpo);
  corre(c, .45);
  return 100 - (cuerpo ? c.rival.cuerpo : c.rival.cabeza);
}

void main() {
  test('el reparto: igual con la misma semilla, pocas cajas, por la orilla, y armas variadas', () {
    final cuenta = {for (final a in Arma.values) a: 0};
    var vacias = 0, cajas = 0;
    for (var s = 0; s < 400; s++) {
      final m = Objetos(s), otro = Objetos(s);
      expect([for (final o in m.lista) (o.id, o.arma, o.x, o.z, o.nivel)], [for (final o in otro.lista) (o.id, o.arma, o.x, o.z, o.nivel)]);
      expect(m.enPiso.length, cajasAlEmpezar);
      expect(m.enPiso.every((o) => o.caja), isTrue);
      expect(m.enPiso.any((o) => o.dentro.isNotEmpty), isTrue, reason: 'algo tiene que salir');
      expect({for (final o in m.lista) o.id}.length, m.lista.length);
      for (final o in m.lista) {
        if (!o.caja) {
          cuenta[o.arma!] = cuenta[o.arma!]! + 1;
          continue;
        }
        cajas++;
        if (o.dentro.isEmpty) vacias++;
        expect(o.dentro.length, lessThanOrEqualTo(5));
        expect(max(o.x.abs(), o.z.abs()), greaterThan(1.9), reason: 'el centro queda libre');
        for (final x in [-1.5, -1.0, 1.0, 1.5]) {
          expect(sqrt(pow(o.x - x, 2) + pow(o.z, 2)), greaterThan(radioCaja + .3), reason: 'ni donde arrancan');
        }
      }
    }
    // La caja médica va aparte: dos por pelea como mucho, una en promedio, y no en todas.
    final medicas = cuenta.remove(Arma.botiquin)!;
    expect(medicas / 400, closeTo(chanceBotiquin * (1 + chanceOtroBotiquin), .08));
    final madera = Arma.values.where((a) => !a.metal && a != Arma.botiquin).fold(0, (n, a) => n + cuenta[a]!), metal = Arma.values.where((a) => a.metal).fold(0, (n, a) => n + cuenta[a]!);
    // Variado: todas salen parecido (ninguna casi nunca, ninguna domina); hay más de acero que de madera
    // porque hay más armas de acero.
    expect(madera / metal, inInclusiveRange(.25, .60));
    final todas = madera + metal;
    // La mandarria, la que menos: dos de cada cien menos que las demás.
    final mandarria = cuenta.remove(Arma.mandarria)! / todas;
    var van = 0, suyas = 0;
    for (var s = 0; s < 4000; s++) {
      for (final o in Objetos(s).lista.where((o) => !o.caja && o.arma != Arma.botiquin && o.arma != Arma.estaca)) {
        van++;
        if (o.arma == Arma.mandarria) suyas++;
      }
    }
    expect((van - suyas) / 10 / van - suyas / van, closeTo(.02, .003));
    expect(cuenta.values.every((n) => n / todas > mandarria && n / todas < .18), isTrue, reason: '$cuenta');
    expect(vacias / cajas, inInclusiveRange(.08, .25));
  });

  test('la mandarria: 6 puntos siempre, con cualquier golpe, cansado, al cuerpo o lanzada', () {
    for (final (g, cuerpo, energia) in const [(Golpe.jab, false, 100.0), (Golpe.recto, false, 100.0), (Golpe.jab, true, 30.0), (Golpe.recto, true, 100.0), (Golpe.lanza, false, 100.0)]) {
      final c = pelea();
      da(c, c.yo, Arma.mandarria);
      c.yo.energia = energia;
      expect(g == Golpe.lanza ? c.lanzarObjeto(c.yo) : c.lanzar(c.yo, g, cuerpo: cuerpo), isTrue);
      // Sin contar lo que quite después una cortada.
      for (var i = 0; i < 120 && c.rival.recibido == 0; i++) {
        corre(c, 1 / 60);
      }
      expect(c.rival.recibido, closeTo(danoMandarria, 1e-6), reason: '$g cuerpo $cuerpo');
    }
  });

  test('agarrar la caja, cargarla y lanzarla: 2 puntos, se rompe y riega lo que trae', () {
    final c = pelea(d: 2);
    final o = c.objetos!.enPiso.firstWhere((o) => !c.objetos!.tapada(o));
    expect(c.agarrar(c.yo), isFalse, reason: 'está lejos');
    c.yo
      ..x = o.x * .8
      ..z = o.z * .8;
    c.rival
      ..x = 0
      ..z = 0;
    expect(c.agarrar(c.yo), isTrue);
    expect(c.yo.accion, Accion.recoge);
    corre(c, .6);
    expect((c.yo.lleva, c.yo.accion, o.sitio), (o, Accion.libre, Sitio.mano));
    // Con las manos ocupadas no se tapa ni esquiva.
    c.bloquear(c.yo, true);
    c.esquivar(c.yo, Esquiva.atras);
    expect(c.yo.accion, Accion.libre);
    // Cualquier botón de pegar la lanza.
    expect(c.lanzar(c.yo, Golpe.circular), isTrue);
    expect(c.yo.golpe, Golpe.lanza);
    corre(c, 1);
    expect(c.rival.cabeza, closeTo(100 - danoCaja, .001));
    expect((o.sitio, c.yo.lleva), (Sitio.roto, null));
    expect(o.dentro.every((d) => d.sitio == Sitio.piso), isTrue);
  });

  test('la caja: se tapa, se esquiva, y a quien la carga solo se la tumba un volado', () {
    for (final como in [Accion.bloqueo, Accion.esquiva]) {
      final c = pelea(d: 1.6);
      final o = da(c, c.yo, null);
      expect(c.lanzarObjeto(c.yo), isTrue);
      for (var t = 0.0; t < 1; t += 1 / 60) {
        if (como == Accion.bloqueo) c.bloquear(c.rival, true);
        if (como == Accion.esquiva && t > .30 && c.rival.accion == Accion.libre) c.esquivar(c.rival, Esquiva.izquierda);
        c.paso(1 / 60);
      }
      expect((c.rival.cabeza, o.sitio), (100, Sitio.roto), reason: '$como');
    }
    final c = pelea(), o = da(c, c.yo, null);
    c.lanzar(c.rival, Golpe.jab);
    corre(c, .8);
    expect((c.yo.lleva, o.sitio), (o, Sitio.mano), reason: 'un golpe sencillo no se la tumba');
    c.lanzar(c.rival, Golpe.voladoDer);
    corre(c, .6);
    expect((c.yo.lleva, o.sitio), (null, Sitio.roto));
    // Y si lo agarran agachado, no la llega a tomar.
    final d = pelea(), caja = d.objetos!.enPiso.firstWhere((o) => !d.objetos!.tapada(o));
    d.yo
      ..x = caja.x * .8
      ..z = caja.z * .8;
    d.rival
      ..x = caja.x * .55
      ..z = caja.z * .55;
    d.paso(1 / 60);
    d.lanzar(d.rival, Golpe.jab);
    corre(d, .05);
    expect(d.agarrar(d.yo), isTrue);
    corre(d, .8);
    expect((d.yo.lleva, caja.sitio), (null, Sitio.piso));
  });

  test('ningún objeto quita más del tope; tapado, la madera nada y el metal 1; duran 5 golpes', () {
    for (final a in Arma.values.where((a) => a != Arma.botiquin && a != Arma.granada)) {
      for (final g in [Golpe.jab, Golpe.recto]) {
        for (final (cuerpo, tapa) in [(false, false), (true, false), (false, true), (true, true)]) {
          final c = pelea(), o = da(c, c.yo, a);
          for (var i = 1; i <= usosArma; i++) {
            c.rival
              ..cabeza = 100
              ..cuerpo = 100
              ..mareo = 0
              ..accion = Accion.libre
              ..x = .425
              ..z = 0;
            c.yo
              ..energia = 100
              ..x = -.425
              ..z = 0;
            // El mejor momento para pegar duro: descansado y después de esquivar.
            c.yo
              ..sinGolpear = 9
              ..contra = 1;
            c.rival.ponerSangre(false, false);
            if (tapa) c.bloquear(c.rival, true, abajo: cuerpo);
            expect(c.lanzar(c.yo, g, cuerpo: cuerpo), isTrue);
            expect(c.yo.golpe!.conArma, a != Arma.cadenas);
            corre(c, .45);
            final quita = 100 - (cuerpo ? c.rival.cuerpo : c.rival.cabeza);
            if (tapa) {
              expect(quita, a.metal ? danoTapado : 0, reason: '$a $g tapado');
            } else {
              // Las cadenas suben un puño flojo hasta el tope; el que ya pega más duro se queda como está.
              expect(quita, inInclusiveRange(minimoDe(a), a == Arma.cadenas ? max(topeDe(a), aPuno(g, cuerpo)) + 1e-9 : topeDe(a)), reason: '$a $g');
            }
            corre(c, .6);
            expect((o.usos, o.sitio), i < usosArma ? (usosArma - i, Sitio.mano) : (0, Sitio.roto), reason: '$a $g golpe $i');
          }
          expect(c.yo.lleva, isNull);
        }
      }
    }
    // Al aire no se gasta.
    final c = pelea(d: 2.2), o = da(c, c.yo, Arma.bate);
    c.lanzar(c.yo, Golpe.recto);
    corre(c, 1);
    expect(o.usos, usosArma);
  });

  test('limpio, la madera quita al menos 3 y el hierro al menos 4, aunque esté cansado o pegue al cuerpo', () {
    for (final a in Arma.values.where((a) => a != Arma.botiquin && a != Arma.granada)) {
      for (final (g, cuerpo) in [(Golpe.jab, false), (Golpe.jab, true), (Golpe.recto, true)]) {
        final c = pelea();
        da(c, c.yo, a);
        // Casi sin aire: pega flojo.
        c.yo
          ..energia = 8
          ..fondo = 40;
        expect(c.lanzar(c.yo, g, cuerpo: cuerpo), isTrue);
        corre(c, .45);
        final quita = 100 - (cuerpo ? c.rival.cuerpo : c.rival.cabeza);
        expect(quita, inInclusiveRange(a == Arma.mandarria ? 6.0 : (a.metal ? 4.0 : 3.0), a == Arma.mandarria ? 6.0 : (a.metal ? 4.5 : 3.5)), reason: '$a $g');
      }
    }
  });

  test('en la calle el descanso repone 22,4 de cabeza y de cuerpo y en el boxeo, 15,4 (30 % menos que antes)', () {
    for (final calle in [true, false]) {
      final c = Combate(mio: peleadores[0], suyo: peleadores[1], objetos: calle ? Objetos(3) : null)..cambiarFase(Fase.pelea, 1, 100);
      c.yo
        ..cabeza = 50
        ..cuerpo = 40;
      c.cambiarFase(Fase.descanso, 1, 30);
      expect((c.yo.cabeza, c.yo.cuerpo), calle ? (72.4, 62.4) : (65.4, 55.4), reason: calle ? 'calle' : 'boxeo');
    }
  });

  test('usar un objeto cansa un poco más que el puño, y con él en la mano se puede patear', () {
    double gasta(Arma? a, Golpe g) {
      final c = pelea();
      if (a != null) da(c, c.yo, a);
      c.lanzar(c.yo, g);
      return 100 - c.yo.energia;
    }

    for (final a in Arma.values) {
      for (final g in [Golpe.jab, Golpe.recto]) {
        expect(gasta(a, g), greaterThan(gasta(null, g)), reason: '$a $g');
      }
      final c = pelea();
      da(c, c.yo, a);
      expect(c.lanzar(c.yo, Golpe.frontal), isTrue);
      expect(c.yo.golpe, Golpe.frontal);
    }
    // El volado y el gancho salen con la otra mano.
    final c = pelea();
    da(c, c.yo, Arma.llave);
    c.lanzar(c.yo, Golpe.voladoDer);
    expect(c.yo.golpe, Golpe.voladoIzq);
  });

  test('desarmar: solo un volado o una caída sueltan el arma, con los usos que le quedaban', () {
    for (final a in [Arma.bate, Arma.navaja, Arma.cadenas]) {
      final c = pelea(), o = da(c, c.rival, a)..usos = 2;
      for (final g in [Golpe.jab, Golpe.recto, Golpe.ganchoIzq, Golpe.upper, Golpe.frontal, Golpe.circular, Golpe.salto]) {
        c.yo
          ..x = c.rival.x - .8
          ..z = c.rival.z
          ..energia = 100;
        c.rival.mareo = 0;
        final antes = c.rival.recibido;
        c.lanzar(c.yo, g);
        corre(c, 1);
        expect(c.rival.recibido, greaterThan(antes), reason: '$g');
        expect(c.rival.lleva, o, reason: '$a: un $g no lo desarma');
      }
      c.yo
        ..x = c.rival.x - .8
        ..z = c.rival.z
        ..energia = 100;
      c.lanzar(c.yo, Golpe.voladoDer);
      corre(c, .6);
      expect(o.sitio, a == Arma.cadenas ? Sitio.mano : Sitio.piso, reason: '$a: las cadenas van amarradas');
      expect(o.usos, 2);
    }
    final c = pelea(), o = da(c, c.rival, Arma.bate);
    c.derribar(c.rival);
    expect((o.sitio, c.rival.lleva), (Sitio.piso, null));
  });

  test('sangrar: 5 cada 10 s, con madera o con metal, un minuto; se corta en el otro asalto y la marca queda', () {
    for (final (a, cuerpo) in [(Arma.bate, false), (Arma.navaja, true), (Arma.llave, false)]) {
      Combate? cortado;
      for (var s = 0; s < 200 && cortado == null; s++) {
        final c = pelea(semilla: s);
        da(c, c.yo, a);
        c.lanzar(c.yo, Golpe.recto, cuerpo: cuerpo);
        corre(c, .5);
        if (cuerpo ? c.rival.sangraCuerpo : c.rival.sangraCabeza) cortado = c;
      }
      final c = cortado!;
      double vida() => cuerpo ? c.rival.cuerpo : c.rival.cabeza;
      expect(c.rival.heridas, cuerpo ? heridaVientre : heridaFrente);
      c.restante = 500;
      final antes = vida();
      corre(c, 9);
      expect(vida(), antes);
      corre(c, 1.2);
      expect(vida(), closeTo(antes - 5, 1e-6));
      corre(c, 60);
      expect(vida(), closeTo(antes - 30, 1e-6), reason: '$a');
      expect((c.rival.sangraCabeza, c.rival.sangraCuerpo), (false, false));
      expect(c.rival.heridas, isNot(0));
      // Nunca tumba por sí solo.
    }
    // La campana: ni las de los objetos ni las de los puños siguen sangrando, pero se ven.
    final c = pelea();
    c.rival
      ..heridas = heridaOjo
      ..ponerSangre(true, true);
    expect(c.rival.cortes, 1);
    c
      ..cambiarFase(Fase.descanso, 1, 1)
      ..cambiarFase(Fase.pelea, 2, 100);
    expect((c.rival.sangraCabeza, c.rival.sangraCuerpo, c.rival.heridas), (false, false, heridaOjo));
  });

  test('cada cuánto corta: 10 % la madera y 15 % el metal', () {
    for (final a in [Arma.bate, Arma.llave]) {
      final c = pelea();
      var si = 0;
      const n = 3000;
      for (var i = 0; i < n; i++) {
        c.restante = 100;
        c.rival
          ..cabeza = 100
          ..mareo = 0
          ..accion = Accion.libre
          ..ponerSangre(false, false)
          ..x = .425
          ..z = 0;
        c.yo
          ..energia = 100
          ..x = -.425
          ..z = 0
          ..golpe = null;
        da(c, c.yo, a);
        c.objetos!.lista.removeLast();
        c.lanzar(c.yo, Golpe.jab);
        corre(c, .36);
        if (c.rival.sangraCabeza) si++;
      }
      expect(si / n, closeTo(chanceCorte(a), .025), reason: '$a');
    }
  });

  test('en cada descanso salen cajas nuevas, y la que se estaba cargando vuelve a su sitio', () {
    final c = pelea(), o = da(c, c.yo, null);
    // Sin romper ninguna: igual sale al menos una nueva cada vez, hasta el tope.
    final hay = <int>[];
    for (var a = 1; a < asaltos; a++) {
      c.cambiarFase(Fase.descanso, a, 1);
      hay.add(c.objetos!.cajas);
      c.cambiarFase(Fase.pelea, a + 1, 100);
    }
    expect(hay, [7, 8, 9, 9, 9]);
    expect((c.yo.lleva, o.sitio, o.x, o.z), (null, Sitio.piso, o.casaX, o.casaZ));
    // Rompiéndolas todas en cada asalto: cada asalto vuelve a tener cinco, cada una en un sitio libre.
    for (var s = 0; s < 30; s++) {
      final d = pelea(objetos: s);
      for (var a = 1; a < asaltos; a++) {
        for (final k in d.objetos!.enPiso.where((k) => k.caja).toList()) {
          k.sitio = Sitio.roto;
        }
        d.cambiarFase(Fase.descanso, a, 1);
        final enteras = d.objetos!.enPiso.where((k) => k.caja).toList();
        expect(enteras.length, cajasPorRound, reason: 'semilla $s, descanso $a');
        expect({for (final k in enteras) (k.x, k.z, k.nivel)}.length, enteras.length, reason: 'dos en el mismo sitio');
        d.cambiarFase(Fase.pelea, a + 1, 100);
      }
    }
  });

  test('lo que sale de una caja nunca cae donde va otra caja ni contra la cuerda', () {
    for (var s = 0; s < 200; s++) {
      final m = Objetos(s);
      for (final caja in m.lista.where((o) => o.caja)) {
        for (var k = 0; k < 5; k++) {
          final (x, z) = m.riega(caja, k, caja.x, caja.z);
          expect(max(x.abs(), z.abs()), lessThanOrEqualTo(orillaArmas));
          for (final otra in m.lista.where((o) => o.caja && (o.casaX != caja.casaX || o.casaZ != caja.casaZ))) {
            expect(sqrt(pow(otra.casaX - x, 2) + pow(otra.casaZ - z, 2)), greaterThan(radioCaja), reason: 'semilla $s, caja ${caja.id}');
          }
        }
      }
    }
  });

  test('agarrar: primero la caja médica, después las armas y por último las cajas', () {
    final c = pelea(d: 1.6), caja = c.objetos!.lista.first;
    caja
      ..sitio = Sitio.piso
      ..x = c.yo.x
      ..z = c.yo.z + .2
      ..t = 9;
    final bate = Objeto(960, Arma.bate, x: c.yo.x, z: c.yo.z + .6)
      ..sitio = Sitio.piso
      ..t = 9;
    c.objetos!.lista.add(bate);
    expect(c.alcanzable(c.yo), bate, reason: 'la caja está más cerca, pero va el arma');
    final kit = Objeto(961, Arma.botiquin, x: c.yo.x, z: c.yo.z + .7)
      ..sitio = Sitio.piso
      ..t = 9;
    c.objetos!.lista.add(kit);
    expect(c.alcanzable(c.yo), kit);
  });

  test('las cajas no se atraviesan ni encierran a nadie', () {
    for (var s = 0; s < 40; s++) {
      final c = pelea(objetos: s, d: 2), azar = Random(s);
      for (final o in c.objetos!.lista.where((o) => o.caja)) {
        o.sitio = Sitio.piso;
      }
      c.restante = 500;
      for (final o in c.objetos!.enPiso.where((o) => o.nivel == 0).toList()) {
        final a = azar.nextDouble() * 2 * pi;
        c.yo
          ..x = (o.x + sin(a) * .1).clamp(-medioRing, medioRing)
          ..z = (o.z + cos(a) * .1).clamp(-medioRing, medioRing);
        corre(c, 1);
        expect(sqrt(pow(c.yo.x - o.x, 2) + pow(c.yo.z - o.z, 2)), greaterThan(radioCaja - .03), reason: 'semilla $s, caja ${o.id}');
      }
    }
  });

  test('en línea: si los dos quieren la misma, es de uno solo, y los dos teléfonos lo saben', () {
    for (final retardo in [.05, .15, .30]) {
      for (final primero in ['anfitrión', 'invitado']) {
        final (a, b, pasa) = enLinea(retardo: retardo);
        final o = a.objetos!.enPiso.firstWhere((o) => !a.objetos!.tapada(o)), l = sqrt(o.x * o.x + o.z * o.z);
        // Uno a cada lado de la caja.
        a.yo
          ..x = o.x - o.x / l * .7 + o.z / l * .4
          ..z = o.z - o.z / l * .7 - o.x / l * .4;
        b.yo
          ..x = o.x - o.x / l * .7 - o.z / l * .4
          ..z = o.z - o.z / l * .7 + o.x / l * .4;
        pasa(.6);
        if (primero == 'anfitrión') {
          expect(a.agarrar(a.yo), isTrue);
          b.agarrar(b.yo);
        } else {
          expect(b.agarrar(b.yo), isTrue);
          pasa(.02);
          a.agarrar(a.yo);
        }
        pasa(1.6);
        final deA = a.yo.lleva != null, deB = b.yo.lleva != null;
        expect(deA != deB, isTrue, reason: '$primero, $retardo');
        expect((a.rival.lleva != null, b.rival.lleva != null), (deB, deA));
        // Se la lanza: se rompe en el mismo sitio, con lo mismo adentro.
        final (c, d) = deA ? (a, b) : (b, a);
        c.lanzarObjeto(c.yo);
        pasa(2);
        expect(d.yo.cabeza, closeTo(100 - danoCaja, .001), reason: '$primero, $retardo');
        expect(c.rival.cabeza, closeTo(100 - danoCaja, .11));
        List<Object> piso(Combate c) => [for (final o in c.objetos!.lista) (o.id, o.sitio, o.x, o.z)];
        expect(piso(a), piso(b));
      }
    }
  });

  test('en línea: pegar con un arma la gasta en los dos lados, y se rompe', () {
    final (a, b, pasa) = enLinea();
    for (final c in [a, b]) {
      c.objetos!.lista.add(Objeto(990, Arma.llave)..sitio = Sitio.piso);
    }
    b.yo
      ..x = .4
      ..z = 0;
    a.yo
      ..x = -.4
      ..z = 0;
    pasa(.6);
    expect(b.agarrar(b.yo), isTrue);
    pasa(1);
    expect((b.yo.lleva?.arma, a.rival.lleva?.arma), (Arma.llave, Arma.llave));
    var pegados = 0;
    for (var i = 0; i < 12 && b.yo.lleva != null; i++) {
      a.yo
        ..x = -.4
        ..z = 0
        ..cabeza = 100
        ..mareo = 0
        ..accion = Accion.libre;
      b.yo
        ..x = .4
        ..z = 0
        ..energia = 100;
      pasa(.5);
      b.lanzar(b.yo, Golpe.jab);
      pasa(1);
      if (a.yo.cabeza < 100) pegados++;
    }
    expect(pegados, usosArma);
    expect((a.rival.lleva, a.objetos!.por(990)!.sitio, b.objetos!.por(990)!.sitio), (null, Sitio.roto, Sitio.roto));
  });

  test('en línea: si a un teléfono no le llegó que el otro agarró el arma, igual pega con ella y se entera', () {
    final (a, b, pasa) = enLinea();
    for (final c in [a, b]) {
      c.objetos!.lista.add(Objeto(990, Arma.extintor)..sitio = Sitio.piso);
    }
    b.yo
      ..x = .4
      ..z = 0;
    a.yo
      ..x = -.4
      ..z = 0;
    pasa(.6);
    expect(b.agarrar(b.yo), isTrue);
    pasa(1);
    // Se pierde el aviso en el teléfono del anfitrión.
    final o = a.objetos!.por(990)!;
    a.rival.lleva = null;
    o.sitio = Sitio.piso;
    a.yo.accion = Accion.bloqueo;
    b.lanzar(b.yo, Golpe.jab);
    pasa(1);
    expect(a.yo.cabeza, closeTo(100 - danoTapado, .01), reason: 'tapado, el metal quita 1');
    expect(a.rival.lleva?.arma, Arma.extintor, reason: 'lo supo por el estado del otro');
  });

  test('la caja médica: devuelve 60 (primero a lo más golpeado), no se lleva, y se agarra con un arma en la mano', () {
    final c = pelea(d: 1.6), bate = da(c, c.yo, Arma.bate);
    final kit = Objeto(950, Arma.botiquin, x: c.yo.x, z: c.yo.z + .3)
      ..sitio = Sitio.piso
      ..t = 9;
    c.objetos!.lista.add(kit);
    c.yo
      ..cabeza = 30
      ..cuerpo = 70;
    // Sangrando: también la cierra.
    c.yo.heridas = heridaFrente;
    expect(c.yo.sangraCabeza, isTrue);
    expect(c.puedeAgarrar(c.yo), isTrue, reason: 'aunque lleve el bate');
    expect(c.agarrar(c.yo), isTrue);
    corre(c, 3);
    expect((kit.sitio, c.yo.lleva), (Sitio.roto, bate));
    expect(c.yo.cabeza, closeTo(90, .1));
    expect(c.yo.cuerpo, closeTo(70, .01));
    expect(c.yo.sangraCabeza, isFalse);
    // Con poco que curar arriba, lo que sobra va a lo otro; y nunca pasa de 100.
    final d = pelea(d: 1.6), otro = Objeto(951, Arma.botiquin, x: d.yo.x, z: d.yo.z + .3)
      ..sitio = Sitio.piso
      ..t = 9;
    d.objetos!.lista.add(otro);
    d.yo
      ..cabeza = 80
      ..cuerpo = 85;
    expect(d.agarrar(d.yo), isTrue);
    corre(d, 3);
    expect((d.yo.cabeza, d.yo.cuerpo), (100.0, 100.0));
    // No sale siempre, y nunca más de dos (en cajas distintas): sin exagerar.
    final cuantas = [for (var s = 0; s < 300; s++) Objetos(s).lista.where((o) => o.arma == Arma.botiquin).length];
    expect(cuantas.every((n) => n <= 2), isTrue);
    expect(cuantas.where((n) => n >= 1).length / 300, closeTo(chanceBotiquin, .08));
    expect(cuantas.where((n) => n == 2).length / 300, closeTo(chanceBotiquin * chanceOtroBotiquin, .07));
  });

  group('la granada', () {
    /// La lanza y espera a que caiga.
    Objeto lanza(Combate c, [Golpe g = Golpe.jab]) {
      final o = da(c, c.yo, Arma.granada);
      expect(c.lanzar(c.yo, g), isTrue);
      expect(c.yo.golpe, Golpe.lanza);
      for (var i = 0; i < 90 && o.sitio != Sitio.viva; i++) {
        corre(c, 1 / 60);
      }
      expect(o.sitio, Sitio.viva);
      return o;
    }

    void quita(Combate c) {
      for (final o in c.objetos!.lista) {
        o.sitio = Sitio.guardado;
      }
    }

    test('sale con cualquier golpe de mano, nunca con una patada, y no gasta el volado', () {
      for (final g in [Golpe.jab, Golpe.recto, Golpe.ganchoIzq, Golpe.ganchoDer, Golpe.voladoDer]) {
        final c = pelea(d: 2);
        quita(c);
        lanza(c, g);
        expect((c.yo.lleva, c.yo.volados), (null, voladosPorPelea), reason: '$g');
      }
      for (final g in [Golpe.frontal, Golpe.circular, Golpe.salto]) {
        final c = pelea(d: 2), o = da(c, c.yo, Arma.granada);
        c.lanzar(c.yo, g);
        corre(c, 1);
        expect((c.yo.lleva, o.sitio), (o, Sitio.mano), reason: '$g');
      }
      // Suelta en el piso no explota, y se puede agarrar.
      final c = pelea(d: 2), o = da(c, c.rival, Arma.granada);
      c.derribar(c.rival);
      corre(c, 3);
      expect(o.sitio, Sitio.piso);
    });

    test('al llegar no quita nada; a 1 s explota, quita 25 y tumba sin conteo', () {
      final c = pelea(d: 2.4);
      quita(c);
      final o = lanza(c);
      expect(sqrt(pow(o.x - c.rival.x, 2) + pow(o.z - c.rival.z, 2)), lessThan(.5), reason: 'cae a los pies del otro');
      corre(c, mechaGranada - .1);
      expect((c.rival.cabeza, c.rival.cuerpo, c.rival.accion), (100, 100, Accion.libre));
      c.sucesos.clear();
      corre(c, .2);
      expect((c.rival.cabeza, c.rival.cuerpo, c.rival.accion, c.rival.caidas), (75, 100, Accion.tumbado, 0));
      expect(o.sitio, Sitio.roto);
      expect((c.yo.cabeza, c.yo.accion), (100, Accion.libre), reason: 'el que se alejó no recibe nada');
      expect(c.sucesos.map((s) => s.tipo), containsAll(['explota', 'onda']));
      final x = c.rival.x;
      corre(c, .5);
      expect(c.rival.x, greaterThan(x), reason: 'sale hacia afuera');
      corre(c, durTumbado);
      expect((c.rival.accion, c.fase), (Accion.libre, Fase.pelea));
    });

    test('también a quien la lanzó, si está cerca, aunque se tape; y revienta las cajas de al lado', () {
      final c = pelea(d: 1);
      quita(c);
      final caja = c.objetos!.lista.first
        ..sitio = Sitio.piso
        ..x = c.rival.x + .5
        ..z = .5
        ..t = 9;
      lanza(c);
      c
        ..bloquear(c.yo, true)
        ..bloquear(c.rival, true);
      corre(c, mechaGranada + .1);
      expect((c.yo.accion, c.rival.accion), (Accion.tumbado, Accion.tumbado));
      expect((c.yo.cabeza + c.yo.cuerpo, c.rival.cabeza + c.rival.cuerpo), (175, 175));
      expect(caja.sitio, Sitio.roto);
      corre(c, durTumbado + .2);
      expect((c.yo.enPie, c.rival.enPie), (true, true));
    });

    test('sin vida que aguante, cae con conteo; y la campana apaga la que iba a explotar', () {
      final c = pelea(d: 2.4);
      quita(c);
      lanza(c);
      c.rival.cabeza = 6;
      corre(c, mechaGranada);
      expect((c.rival.accion, c.rival.caidas), (Accion.caido, 1));

      final d = pelea(d: 2.4);
      quita(d);
      final o = lanza(d);
      d.cambiarFase(Fase.descanso, 1, 9);
      corre(d, 3);
      expect((o.sitio, d.rival.cabeza, d.rival.enPie), (Sitio.roto, 100, true));
    });

    test('corriendo da tiempo de escapar, desde cualquier sitio, si se reacciona rápido', () {
      for (final (x, z) in [(0.0, 0.0), (2.5, 0.0), (2.5, 2.5), (-2.5, 2.4), (0.0, -2.6)]) {
        final c = pelea(d: 2);
        quita(c);
        c.yo
          ..x = -x.sign * 1.5
          ..z = -z.sign * 1.5;
        c.rival
          ..x = x
          ..z = z;
        final o = Objeto(950, Arma.granada, x: (x * .95).toDouble(), z: (z * .95).toDouble())
          ..sitio = Sitio.viva
          ..t = 0;
        c.objetos!.lista.add(o);
        for (var i = 0; i < 125; i++) {
          if (i > 15 && o.sitio == Sitio.viva) {
            c.rival.quiereCorrer = true;
            final (a, l) = c.salidaDe(c.rival, o);
            c.mover(c.rival, a, l);
          }
          c.paso(1 / 60);
        }
        expect((o.sitio, c.rival.cabeza), (Sitio.roto, 100), reason: '($x, $z)');
      }
    });

    test('la máquina la lanza desde lejos, y a veces escapa y a veces no', () {
      var alcanzada = 0, lanzo = 0;
      for (var s = 0; s < 60; s++) {
        final c = pelea(d: 2, semilla: s), m = Maquina(c, nivel: .55);
        quita(c);
        lanza(c);
        for (var i = 0; i < 135; i++) {
          m.paso(1 / 60);
          c.paso(1 / 60);
        }
        if (c.rival.cabeza < 100) alcanzada++;
        final d = pelea(d: 2, semilla: s), n = Maquina(d, nivel: .55);
        quita(d);
        final o = da(d, d.rival, Arma.granada);
        for (var i = 0; i < 240; i++) {
          n.paso(1 / 60);
          d.paso(1 / 60);
        }
        if (o.sitio == Sitio.viva || o.sitio == Sitio.roto) lanzo++;
      }
      // ignore: avoid_print
      print('la granada alcanza a la máquina $alcanzada de 60; la lanza $lanzo de 60');
      expect(alcanzada, inInclusiveRange(10, 50));
      expect(lanzo, greaterThan(50));
    });

    test('en línea: los dos teléfonos ven la misma granada, el mismo daño y la misma caída', () {
      for (final retardo in [.1, .3]) {
        final (a, b, pasa) = enLinea(retardo: retardo);
        for (final c in [a, b]) {
          quita(c);
          final o = Objeto(900, Arma.granada)..sitio = Sitio.mano;
          c.objetos!.lista.add(o);
          (identical(c, a) ? c.yo : c.rival)
            ..lleva = o
            ..ultimaArma = Arma.granada;
        }
        pasa(.3);
        a.lanzar(a.yo, Golpe.recto);
        pasa(1.0);
        final oa = a.objetos!.por(900)!, ob = b.objetos!.por(900)!;
        expect((oa.sitio, ob.sitio), (Sitio.viva, Sitio.viva));
        expect((oa.x, oa.z), (ob.x, ob.z));
        var tumbada = false;
        for (var i = 0; i < 24; i++) {
          pasa(.1);
          tumbada |= a.rival.accion == Accion.tumbado;
        }
        expect((oa.sitio, ob.sitio, tumbada), (Sitio.roto, Sitio.roto, true));
        pasa(2);
        expect((b.yo.cabeza, b.yo.cuerpo, b.yo.accion), (75, 100, Accion.libre));
        expect((a.rival.cabeza, a.rival.cuerpo, a.rival.accion), (75, 100, Accion.libre));
        expect((a.yo.cabeza, b.rival.cabeza), (100, 100));
      }
    });
  });

  test('en el boxeo no hay nada de esto', () {
    final c = Combate(mio: peleadores[0], suyo: peleadores[1])..cambiarFase(Fase.pelea, 1, 100);
    expect((c.agarrar(c.yo), c.puedeAgarrar(c.yo), c.lanzar(c.yo, Golpe.lanza)), (false, false, false));
    expect(c.lanzar(c.yo, Golpe.tajo), isTrue);
    expect(c.yo.golpe, Golpe.recto, reason: 'sin arma es un puño');
  });
}
