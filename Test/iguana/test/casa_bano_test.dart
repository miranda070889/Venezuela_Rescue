// El baño, la ducha y el closet de La Casa: se abren, se entra, se cierran, y a quien se esconde no lo ve nadie. Y las
// calles nuevas y sus porches, caminándolos.
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/combate.dart';

import 'casa_test.dart' show casa, dt, pon, ve;
import 'sincronia_test.dart' show Mesa;

void main() {
  test('al baño y a la ducha se entra abriendo cada puerta, y por dentro se cierran', () {
    final c = casa(3, tres: false);
    pon(c.rival, 12, 0, 0);
    pon(c.yo, 3.02, 22.4, 0);
    c.paso(dt);
    expect((c.puertaCerrada(3), c.puertaCerca(c.yo)), (true, 3));
    expect(c.moverPuerta(c.yo), isTrue);
    ve(c, 3.02, 24.0);
    expect(c.puertaCerca(c.yo), 3);
    expect(c.moverPuerta(c.yo), isTrue, reason: 'por dentro se cierra');
    expect(c.puertaCerrada(3), isTrue);
    // La ducha, con su hoja rodante.
    ve(c, 3.55, 24.0);
    expect(c.puertaCerca(c.yo), puertaDucha);
    expect(c.moverPuerta(c.yo), isTrue);
    ve(c, 4.5, 24.0);
    expect(c.puertaCerca(c.yo), puertaDucha);
    expect(c.moverPuerta(c.yo), isTrue);
    ve(c, 4.5, 25.2);
    expect(c.puertaCerrada(puertaDucha), isTrue);
    // Hay sitio para pelear, sin que sobre: de pared a pared, unos tres metros por dos y pico.
    expect(banoX1 - banoX0, closeTo(3.2, .2));
    expect(banoZ1 - dzBano, closeTo(2.35, .2));
  });

  test('metido en el closet cerrado ni lo ven ni le pegan; al abrirlo, sí', () {
    final c = casa(4, tres: false), a = c.yo, b = c.rival;
    pon(a, 3.74, 20.1, 0);
    pon(b, 12, 0, 0);
    c.paso(dt);
    expect(c.puertaCerca(a), puertaCloset);
    expect(c.moverPuerta(a), isTrue);
    ve(c, 3.74, 19.08);
    expect((c.puertaCerca(a), c.escondido(a)), (puertaCloset, false));
    expect(c.moverPuerta(a), isTrue);
    c.paso(dt);
    expect(c.escondido(a), isTrue);
    pon(b, 3.74, 20.1, 0);
    final vida = a.cabeza;
    for (var i = 0; i < 300; i++) {
      if (i % 30 == 0) c.lanzar(b, Golpe.recto);
      c.paso(dt);
      expect((c.seVen(b, a), c.sinEstorbo(b, a), c.enGuardia(b)), (false, false, false));
    }
    expect(a.cabeza, greaterThanOrEqualTo(vida));
    expect(c.moverPuerta(b), isTrue);
    c.paso(dt);
    expect((c.escondido(a), c.seVen(b, a)), (false, true));
  });

  test('una máquina en el cuarto no va por el que está escondido', () {
    var lo = 0;
    for (var s = 1; s < 7; s++) {
      final c = casa(s, tres: false), a = c.yo, m = Maquina(c, quien: c.rival, nivel: .8);
      pon(a, 3.74, 19.08, 0);
      pon(c.rival, 2.6, 21.6, 0);
      c.paso(dt);
      expect(c.escondido(a), isTrue);
      for (var i = 0; i < 60 * 12 && c.fase == Fase.pelea; i++) {
        m.paso(dt);
        c.paso(dt);
      }
      if (!c.escondido(a)) lo++;
    }
    // Puede que alguna abra el closet de paso, como cualquiera que revise el cuarto.
    expect(lo, lessThan(3));
  });

  test('en línea: las puertas del baño, la ducha y el closet quedan igual en los tres', () {
    final m = Mesa(6, n: 3, casa: true, trancones: false, demora: .2, pierde: .03)..corre(segundosPresentacion + 2.5);
    const donde = [(3, 3.02, 22.5), (4, 3.4, 24.0), (5, 3.74, 20.0)];
    for (final (k, (puerta, x, z)) in donde.indexed) {
      void sitio() {
        for (final (i, c) in m.cs.indexed) {
          pon(c.yo, i == k ? x : 8.0 + i * 2, i == k ? z : -1.0, 0);
        }
      }

      m.corre(1.5, antes: sitio);
      final c = m.cs[k];
      expect(c.puertaCerca(c.yo), puerta);
      final antes = c.puertaCerrada(puerta);
      expect(c.moverPuerta(c.yo), isTrue);
      m.corre(6, antes: sitio);
      expect([for (final q in m.cs) q.puertaCerrada(puerta)], everyElement(!antes));
      expect({for (final q in m.cs) q.cerradas}.length, 1);
    }
    m.cerrar();
  });

  test('por las calles nuevas y sus porches se camina, y en su esquina se acaban', () {
    final c = casa(5, tres: false);
    pon(c.rival, 0, 19, 2);
    // La naranja: la escalera, hasta arriba y de vuelta.
    pon(c.yo, -10.1, 5.5, 0);
    ve(c, -10.1, 8.85);
    expect(c.yo.alto, closeTo(eyDescanso, .05));
    ve(c, -10.45, 9.6);
    ve(c, -10.45, 13.0);
    expect(c.yo.alto, closeTo(eyArriba, .05));
    ve(c, -10.45, 9.6);
    ve(c, -10.1, 6.0);
    // El porche de la azul y la verde.
    ve(c, -8.0, -5.2);
    ve(c, -5.6, -7.9);
    ve(c, -11.8, -7.9);
    // La calle A hasta la esquina, y la placita.
    ve(c, -14.0, 0);
    ve(c, -18.6, -2);
    ve(c, -18.6, -48, hasta: 60);
    ve(c, -26, -50.5);
    ve(c, -18.6, -55.4);
    expect(() => ve(c, -18.6, -60, hasta: 4), throwsA(isA<TestFailure>()));
    // La calle B, su porche verde y la terraza.
    pon(c.yo, 14.7, 0, 0);
    ve(c, 14.7, -25.4, hasta: 40);
    ve(c, 8.6, -25.6);
    ve(c, 8.6, -29.8);
    ve(c, 8.6, -25.6);
    ve(c, 14.7, -28.2);
    ve(c, 22, -28.2);
    expect(c.yo.alto, greaterThan(.4));
    ve(c, 14.7, -28.2);
    ve(c, 14.7, -55.4, hasta: 40);
    // El callejón no tiene salida.
    pon(c.yo, -34, 0, 0);
    expect(() => ve(c, -46, 0, hasta: 8), throwsA(isA<TestFailure>()));
    expect(c.yo.x, greaterThan(bxFondo));
  });

  test('cajas médicas: entre una y tres por pelea, y la primera al empezar', () {
    final cuantas = <int>{};
    for (var s = 1; s < 80; s++) {
      final o = casaDe(s), n = o.lista.where((x) => x.arma == Arma.botiquin).length;
      cuantas.add(n);
      expect(o.lista.where((x) => x.caja).take(cajasAlEmpezar).expand((x) => x.dentro).where((x) => x.arma == Arma.botiquin).length, 1);
    }
    expect(cuantas, {1, 2, 3});
  });
}

Objetos casaDe(int s) => Objetos(s)..porLaCasa();
