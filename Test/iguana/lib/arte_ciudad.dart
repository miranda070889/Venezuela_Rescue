import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'arte_base.dart';
import 'arte_basurero.dart' show dibujarMonton;
import 'arte_cascada.dart';
import 'arte_costa.dart';
import 'arte_cueva.dart';
import 'arte_maracaibo.dart';
import 'arte_margarita.dart';
import 'arte_maturin.dart';
import 'arte_mundo2.dart';
import 'arte_mundo2b.dart';
import 'arte_sanfernando.dart';
import 'arte_vuelo.dart';
import 'arte_zoo.dart';

/// Dibujo original de cada lugar. Suelo en y = 0, hacia arriba negativo.
class Pieza {
  const Pieza(this.ancho, this.alto, this.dibujar, {this.abajo = 0, this.fija = false});

  /// Se ve igual con o sin apagón: basta una imagen.
  final bool fija;
  final double ancho, alto, abajo;
  final void Function(Pincel) dibujar;
}

final piezas = <String, Pieza>{
  'catedral': const Pieza(980, 610, _catedral, abajo: 10),
  'centro': const Pieza(760, 600, _centro, abajo: 10),
  'comercios': const Pieza(860, 380, _comercios),
  'casas': const Pieza(780, 270, _casas),
  'edificio': const Pieza(360, 560, _edificio),
  'laguna': const Pieza(1500, 520, laguna),
  'entrada': const Pieza(1000, 560, entradaCascada),
  'arboleda': const Pieza(720, 330, _arboleda),
  'saman': const Pieza(520, 450, _saman, abajo: 12),
  'palma': Pieza(380, 430, (p) => p.palma(170, 280), abajo: 4),
  'mata': Pieza(150, 110, (p) => p.arbusto(75, 4, 52, flores: true), abajo: 12),
  'poste': const Pieza(200, 460, _poste),
  'caja': const Pieza(62, 62, _caja),
  'toldo': const Pieza(230, 150, _toldo),
  'bus': const Pieza(440, 186, _bus, abajo: 4),
  'banco': const Pieza(150, 70, _banco),
  'tabla': const Pieza(180, 4, _tabla, abajo: 30),
  'acera': Pieza(400, 2, (p) => _piso(p, 'acera'), abajo: 170),
  'cesped': Pieza(400, 16, (p) => _piso(p, 'cesped'), abajo: 170),
  'plaza': Pieza(400, 2, (p) => _piso(p, 'plaza'), abajo: 170),
  'paseo': Pieza(400, 2, (p) => _piso(p, 'paseo'), abajo: 170),
  'balancin': const Pieza(1500, 520, balancin, abajo: 14),
  'brazo': const Pieza(340, 60, brazoBalancin, abajo: 180),
  'redoma': const Pieza(1400, 600, redoma, abajo: 12),
  'locales': const Pieza(850, 300, locales),
  'torre': const Pieza(280, 605, torre),
  'cartel_balancin': const Pieza(200, 356, cartelBalancin),
  'cartel_redoma': const Pieza(360, 170, cartelRedoma, abajo: 12),
  'barra': const Pieza(150, 152, barrera),
  'apamate': const Pieza(520, 450, _apamate, abajo: 12),
  // Mundo de la cueva
  'montes': const Pieza(1600, 330, montes, fija: true),
  'monumento': const Pieza(900, 540, monumento, abajo: 20, fija: true),
  'selva': const Pieza(900, 588, selva, abajo: 10, fija: true),
  'letrero_cueva': const Pieza(520, 250, letreroCueva, fija: true),
  'boca': const Pieza(1100, 600, boca, abajo: 60, fija: true),
  'pared_cueva': const Pieza(1400, 600, paredCueva, abajo: 10, fija: true),
  'techo_cueva': const Pieza(900, 240, techoCueva, fija: true),
  'suelo_cueva': const Pieza(400, 4, sueloCueva, abajo: 166, fija: true),
  'repisa': const Pieza(220, 160, repisa, fija: true),
  'peldano': const Pieza(180, 10, peldano, abajo: 360, fija: true),
  'roca': const Pieza(62, 64, roca, fija: true),
  // Mundo del sismo
  'macizo': const Pieza(1600, 450, macizo, abajo: 4, fija: true),
  'ladera': const Pieza(1700, 500, ladera, abajo: 4, fija: true),
  'urbe': const Pieza(1500, 350, urbe, abajo: 6, fija: true),
  'cabina': const Pieza(160, 8, cabina, abajo: 200, fija: true),
  'puerto': const Pieza(1500, 460, puerto, abajo: 6, fija: true),
  'playa': const Pieza(1600, 340, playa, abajo: 8, fija: true),
  'escombrera': const Pieza(1400, 150, escombrera, abajo: 8, fija: true),
  'ruina_torre': const Pieza(600, 530, ruinaTorre, abajo: 8, fija: true),
  'ruina_lado': const Pieza(780, 340, ruinaLado, abajo: 24, fija: true),
  'ruina_losas': const Pieza(860, 370, ruinaLosas, abajo: 8, fija: true),
  'muelle_roto': const Pieza(900, 330, muelleRoto, abajo: 8, fija: true),
  'campamento': const Pieza(900, 200, campamento, abajo: 8, fija: true),
  'hotel_roto': const Pieza(820, 560, hotelRoto, abajo: 8, fija: true),
  'acopio': const Pieza(260, 264, acopio, abajo: 4, fija: true),
  // Mundo del vuelo
  'avila': const Pieza(1600, 330, avila, fija: true),
  'tepuyes': const Pieza(1600, 330, tepuyes, fija: true),
  'selva_lejos': const Pieza(1600, 330, selvaLejana, fija: true),
  'maiquetia': const Pieza(1700, 560, maiquetia, abajo: 6, fija: true),
  'sabana': Pieza(1600, 330, (p) => sabana(p), abajo: 6, fija: true),
  'sabana_b': Pieza(1600, 330, (p) => sabana(p, b: true), abajo: 6, fija: true),
  'canaima': const Pieza(1600, 470, canaima, abajo: 6, fija: true),
  'roraima': const Pieza(1500, 560, roraima, abajo: 6, fija: true),
  'salto_angel': const Pieza(1200, 600, saltoAngel, abajo: 6, fija: true),
  'cataratas': const Pieza(1500, 480, cataratas, abajo: 6, fija: true),
  'rio_selva': Pieza(1600, 330, (p) => rioSelva(p), abajo: 6, fija: true),
  'rio_selva_b': Pieza(1600, 330, (p) => rioSelva(p, b: true), abajo: 6, fija: true),
  'quemado': const Pieza(1300, 380, quemado, abajo: 6, fija: true),
  'letrero_guaira': const Pieza(170, 500, letreroGuaira, abajo: 2, fija: true),
  'escombro': Pieza(140, 24, (p) => _corrida(p, escombro), abajo: 66, fija: true),
  'derrumbe': Pieza(140, 24, (p) => _corrida(p, derrumbeTierra), abajo: 66, fija: true),
  'contenedor': Pieza(170, 4, (p) => _corrida(p, contenedor), abajo: 64, fija: true),
  'losa': Pieza(420, 4, (p) => _corrida(p, losa), abajo: 190, fija: true),
  'pasarela': Pieza(420, 4, (p) => _corrida(p, pasarela), abajo: 310, fija: true),
  'colgante': Pieza(420, 484, (p) => _corrida(p, colgante), abajo: 60, fija: true),
  'carretera': const Pieza(400, 16, carretera, abajo: 170, fija: true),
  'muelle': const Pieza(400, 2, muelle, abajo: 170, fija: true),
  'malecon': const Pieza(400, 2, malecon, abajo: 170, fija: true),
  'rota': const Pieza(400, 8, rota, abajo: 170, fija: true),
  // Mundo de la inundación
  'letras': const Pieza(900, 520, letrasMaturin, abajo: 10),
  'farmatodo': const Pieza(1000, 430, farmatodo, abajo: 10),
  'plaza_indio': const Pieza(1300, 560, plazaIndio, abajo: 10),
  'distribuidor': const Pieza(1700, 600, distribuidor, abajo: 10),
  'avion': const Pieza(1000, 570, avion, abajo: 10),
  'epa': const Pieza(800, 620, epa, abajo: 10),
  'monagas_plaza': const Pieza(1420, 540, monagasPlaza, abajo: 10),
  'valvula': const Pieza(150, 150, valvula),
  'balsa': const Pieza(180, 4, balsa, abajo: 30),
  'datilera': Pieza(400, 430, (p) => datilera(p, 180, 265), abajo: 14),
  // Mundo de Margarita
  'pampatar': const Pieza(1150, 340, pampatar, abajo: 6, fija: true),
  'castillo_san_carlos': const Pieza(1300, 470, castilloSanCarlos, abajo: 6, fija: true),
  'basilica': Pieza(800, 600, (p) => _escalada(p, .8, basilica), abajo: 6, fija: true),
  'castillo_santa_rosa': const Pieza(1150, 540, castilloSantaRosa, abajo: 6, fija: true),
  'fortin': const Pieza(520, 480, fortin, abajo: 6, fija: true),
  'faro': const Pieza(420, 560, faro, abajo: 6, fija: true),
  'bienvenidos': const Pieza(560, 280, bienvenidos, abajo: 2, fija: true),
  'arrecife': Pieza(1600, 440, (p) => arrecife(p), abajo: 6, fija: true),
  'arrecife_b': Pieza(1600, 440, (p) => arrecife(p, b: true), abajo: 6, fija: true),
  'naufragio': const Pieza(1400, 460, naufragio, abajo: 6, fija: true),
  for (final t in ['arena', 'empedrado', 'orilla', 'mar', 'lecho']) t: Pieza(400, 2, (p) => sueloMargarita(p, t), abajo: 170, fija: true),
  // Mundo 7: el paseo por Maracaibo.
  'letrero_maracaibo': const Pieza(1700, 470, letreroMaracaiboPaseo, abajo: 4, fija: true),
  'casas_carabobo': Pieza(1600, 520, (p) => casasCarabobo(p), abajo: 6, fija: true),
  'casas_carabobo_b': Pieza(1600, 520, (p) => casasCarabobo(p, v: 1), abajo: 6, fija: true),
  'plaza_chinita': const Pieza(1700, 640, plazaChinita, abajo: 6, fija: true),
  'san_sebastian': const Pieza(700, 560, sanSebastian, abajo: 4, fija: true),
  // Mundo 8: el Parque Zoológico La Guaricha.
  'guaricha_entrada': const Pieza(1500, 600, guarichaEntrada, abajo: 6, fija: true),
  'guaricha_plaza': const Pieza(1600, 600, guarichaPlaza, abajo: 6, fija: true),
  'guaricha_laguna': Pieza(1700, 600, (p) => guarichaLaguna(p), abajo: 6, fija: true),
  'guaricha_laguna_b': Pieza(1700, 600, (p) => guarichaLaguna(p, b: true), abajo: 6, fija: true),
  'guaricha_jaulas': Pieza(1600, 600, (p) => guarichaJaulas(p), abajo: 6, fija: true),
  'guaricha_jaulas_b': Pieza(1600, 600, (p) => guarichaJaulas(p, b: true), abajo: 6, fija: true),
  'guaricha_bosque': const Pieza(1800, 620, guarichaBosque, abajo: 6, fija: true),
  'zoo_camino': const Pieza(400, 2, pisoZoo, abajo: 170, fija: true),
  'araguaney': Pieza(520, 450, (p) => _saman(p, 0xf2c418), abajo: 12, fija: true),
  'bucare': Pieza(520, 450, (p) => _saman(p, 0xff7a1e), abajo: 12, fija: true),
  // Mundo 13: San Fernando de Apure. Fachadas sueltas: el pintor las para en tres dimensiones.
  'sf_puente': const Pieza(1500, 420, puenteMariaNieves, abajo: 6, fija: true),
  'sf_ribera': const Pieza(1600, 190, riberaApure, abajo: 4, fija: true),
  'sf_baranda': const Pieza(400, 66, barandaMalecon, abajo: 2, fija: true),
  'sf_fuente': const Pieza(1000, 505, fuenteCaimanes, abajo: 46, fija: true),
  'sf_obelisco': const Pieza(160, 602, obeliscoApure, abajo: 2, fija: true),
  'sf_federal': const Pieza(900, 350, edificioFederal, abajo: 2, fija: true),
  'sf_negro': const Pieza(620, 625, negroPrimero, abajo: 4, fija: true),
  'sf_farol': const Pieza(160, 354, farolRojo, abajo: 4, fija: true),
  'sf_casona': const Pieza(1200, 450, casonaPlaza, abajo: 2, fija: true),
  'sf_busto': const Pieza(120, 262, bustoPlaza, abajo: 4, fija: true),
  'sf_palacio': const Pieza(980, 526, palacioBarbarito, abajo: 2, fija: true),
  'sf_musica': const Pieza(900, 660, monumentoMusica, abajo: 4, fija: true),
  'sf_amarilla': const Pieza(900, 350, casaAmarilla, abajo: 2, fija: true),
  'sf_rosado': const Pieza(700, 420, edificioRosado, abajo: 2, fija: true),
  'sf_mujer': const Pieza(220, 570, mujerLlanera, abajo: 4, fija: true),
  'sf_museo': const Pieza(1100, 462, museoColonial, abajo: 2, fija: true),
  'sf_casas': const Pieza(1300, 372, casasPueblo, abajo: 2, fija: true),
  'sf_casas_b': Pieza(1300, 372, (p) => casasPueblo(p, 1), abajo: 2, fija: true),
  'sf_barrio': const Pieza(1300, 540, barrioBloque, abajo: 2, fija: true),
  'sf_monton': Pieza(1000, 330, (p) => dibujarMonton(p, 1000, 300, 5, tupida: true), abajo: 4, fija: true),
  for (final t in ['calle', 'acera', 'ladrillo', 'losas', 'grama', 'tierra']) 'sf_p_$t': Pieza(400, 0, (p) => pisoApure(p, t), abajo: 400, fija: true),
};

/// Dibuja más pequeño, desde el suelo.
void _escalada(Pincel p, double e, void Function(Pincel) f) {
  p.c.scale(e);
  f(p);
}

/// Deja un borde de 10 a cada lado, para lo que se estira.
void _corrida(Pincel p, void Function(Pincel) f) {
  p.c.translate(10, 0);
  f(p);
}

const _crema = 0xe6c583, _blanco = 0xf2e8d2, _teja = 0xa83a26, _ocre = 0xa87444;

void _catedral(Pincel p) {
  // Cuerpo de la nave, que se ve hacia la derecha.
  p.muro(520, -235, 400, 235, _crema, a: .88, z: .6);
  p.poli(const [Offset(505, -232), Offset(560, -318), Offset(905, -318), Offset(935, -232)], _teja,
      vert: true, a: 1.15, z: .6);
  for (var i = 0; i < 46; i++) {
    p.linea(Offset(512 + i * 9.1, -233), Offset(560 + i * 7.5, -317), 1, p.tono(_teja, .45));
  }
  p.cornisa(512, -236, 418, _blanco);
  for (var i = 0; i < 6; i++) {
    p.ventana(566 + i * 60, -185, 26, 110, ar: true);
    p.caja(538 + i * 60, -230, 11, 230, _ocre, a: .95, z: .6);
  }
  p.caja(520, -26, 400, 26, _ocre, a: .9, z: .6);
  // Gran cúpula.
  const dx = 690.0;
  p.muro(dx - 122, -345, 244, 46, _crema);
  p.cornisa(dx - 128, -350, 256, _blanco);
  p.muro(dx - 104, -420, 208, 72, _crema);
  for (var i = 0; i < 7; i++) {
    final a = (i - 3) / 3.4 * pi / 2, w = 18 * cos(a * .85);
    p.ventana(dx + sin(a) * 98 - w / 2, -407, w, 48, ar: true);
  }
  p.cornisa(dx - 114, -428, 228, _blanco);
  p.cupula(dx, -428, 112, 112, _teja);
  p.muro(dx - 15, -566, 30, 30, _blanco);
  p.ventana(dx - 4, -560, 8, 20, ar: true, marco: false);
  p.cupula(dx, -565, 17, 14, _teja);
  p.cruz(dx, -577, 24);
  // Fachada central.
  p.muro(190, -300, 240, 300, _crema);
  p.poli(const [Offset(180, -300), Offset(310, -374), Offset(440, -300)], _blanco, z: .8);
  p.poli(const [Offset(206, -305), Offset(310, -364), Offset(414, -305)], _crema, z: .8);
  p.cornisa(180, -306, 260, _blanco, 10);
  p.cornisa(190, -172, 240, _blanco, 9);
  p.cruz(310, -372, 44);
  // Rosetón.
  p.bola(310, -236, 47, 47, _blanco);
  p.c.drawCircle(const Offset(310, -236), 39,
      Paint()..color = Color.lerp(const Color(0xff1a2344), const Color(0xffffa24a), p.l)!);
  const vitral = [Color(0xffff5a3c), Color(0xff4aa8ff), Color(0xffffd84a)];
  for (var k = 0; k < 12; k++) {
    final a = k * pi / 6;
    p.c.drawCircle(Offset(310 + cos(a) * 25, -236 + sin(a) * 25), 8.5,
        Paint()..color = Color.lerp(const Color(0xff27345c), vitral[k % 3], p.l)!);
    p.linea(const Offset(310, -236), Offset(310 + cos(a) * 40, -236 + sin(a) * 40), 2, p.tono(_blanco, .9));
  }
  p.bola(310, -236, 8, 8, _blanco);
  p.reflector(310, -236, 90, .35);
  // Tres puertas.
  for (final (x, w, h) in [(206.0, 52.0, 118.0), (280.0, 60.0, 138.0), (362.0, 52.0, 118.0)]) {
    p.camino(p.arco(x - 7, -h - 8, w + 14, h + 8), _blanco);
    p.camino(p.arco(x, -h, w, h), 0x4e2e1c);
    p.ventana(x + 4, -h + 4, w - 8, w * .42, ar: true, marco: false);
    p.linea(Offset(x + w / 2, -h + w * .55), Offset(x + w / 2, 0), 2, const Color(0xaa000000));
    for (var q = 0; q < 2; q++) {
      p.c.drawRect(Rect.fromLTWH(x + 7 + q * w / 2, -h * .48, w / 2 - 13, h * .34),
          Paint()..color = const Color(0x44000000));
    }
  }
  // Torres.
  for (final x in [78.0, 426.0]) {
    p.muro(x, -392, 116, 392, _crema, a: 1.2, z: .62);
    p.caja(x - 3, -392, 15, 392, _blanco, z: .75);
    p.caja(x + 104, -392, 15, 392, _blanco, z: .75);
    p.caja(x - 6, -30, 128, 30, _ocre);
    for (final y in [-124.0, -252.0, -394.0]) {
      p.cornisa(x - 9, y, 134, _blanco, 10);
    }
    p.ventana(x + 43, -92, 30, 58, ar: true);
    p.ventana(x + 40, -218, 36, 84, ar: true);
    p.ventana(x + 40, -352, 36, 88, ar: true);
    p.muro(x + 12, -468, 92, 76, _crema, a: 1.2, z: .6);
    for (var i = 0; i < 3; i++) {
      p.ventana(x + 22 + i * 28, -456, 16, 52, ar: true);
    }
    p.cornisa(x + 4, -474, 108, _blanco);
    p.cupula(x + 58, -474, 50, 60, _teja);
    p.muro(x + 51, -548, 14, 18, _blanco);
    p.cupula(x + 58, -547, 9, 8, _teja);
    p.cruz(x + 58, -554, 30);
    p.reflector(x + 58, -10, 190, .5);
    p.reflector(x + 58, -400, 100, .3);
  }
  for (var i = 0; i < 4; i++) {
    p.caja(184 - i * 12, -20 + i * 5, 252 + i * 24, 6, _blanco, vert: true);
  }
  p.reflector(310, -20, 200, .4);
  for (var i = 0; i < 3; i++) {
    p.reflector(600 + i * 130, -5, 150, .4);
  }
  p.reflector(dx, -370, 130, .3);
  for (var i = 0; i < 9; i++) {
    if (i != 2 && i != 3) p.arbusto(40 + i * 108, 6, 34, flores: i.isEven);
  }
}

void _centro(Pincel p) {
  // Edificio de esquina con perspectiva: cada cara se achica al alejarse.
  const ex = 330.0;
  Offset q(bool d, double u, double y) {
    final s = 1 - (d ? .20 : .24) * u;
    return Offset(ex + (d ? 360 : -280) * u, -60 + (y + 60) * s);
  }

  Path cuad(bool d, double u0, double u1, double y0, double y1) =>
      Path()..addPolygon([q(d, u0, y0), q(d, u1, y0), q(d, u1, y1), q(d, u0, y1)], true);
  void cara(bool d, double u0, double u1, double y0, double y1, int col) {
    p.c.drawPath(
      cuad(d, u0, u1, y0, y1),
      Paint()
        ..shader = Gradient.linear(q(d, u0, y0), q(d, u1, y0),
            [p.tono(col, d ? .86 : 1.15), p.tono(col, d ? .66 : .98)]),
    );
  }

  for (final d in [false, true]) {
    cara(d, 0, 1, -548, 0, 0x57565c);
    for (var i = 0; i < 8; i++) {
      final y = -112.0 - i * 53;
      for (var k = 0; k < 9; k++) {
        final u0 = .03 + k * .107, u1 = u0 + .092, m = (u0 + u1) / 2;
        final on = p.r.nextDouble() < .62, frio = p.r.nextDouble() < .25;
        final a = p.tono(0x2c3a58), b = frio ? const Color(0xffd6e8ff) : const Color(0xffffcb78);
        p.c.drawPath(
          cuad(d, u0, u1, y - 53, y - 20),
          Paint()
            ..shader = Gradient.linear(q(d, u0, y - 53), q(d, u1, y - 20), [
              Color.lerp(a, b, on ? p.l : p.l * .08)!,
              Color.lerp(a, b, on ? p.l * .75 : 0)!,
            ]),
        );
        p.linea(q(d, m, y - 53), q(d, m, y - 20), 1.4, p.tono(0x8f8a80, .6));
        if (on && p.l > .5 && k % 3 == 0) {
          final o = q(d, m, y - 36);
          p.resplandor(o.dx, o.dy, 34, b.withValues(alpha: .12));
        }
      }
      // Antepecho de concreto, filo claro y sombra.
      cara(d, 0, 1, y - 22, y + 2, 0xb4ada2);
      cara(d, 0, 1, y - 25, y - 21, 0xe0d8c8);
      p.c.drawPath(cuad(d, 0, 1, y + 2, y + 10), Paint()..color = const Color(0x66000000));
      for (var s = 0; s < 16; s++) {
        final u = p.r.nextDouble();
        p.linea(q(d, u, y - 21), q(d, u, y - 13 + p.r.nextDouble() * 14), 1 + p.r.nextDouble() * 2.5,
            const Color(0x1e000000));
      }
      for (var s = 0; s < 2; s++) {
        final u = .1 + p.r.nextDouble() * .75;
        cara(d, u, u + .05, y - 42, y - 25, 0xd8d4c8);
        p.c.drawCircle(q(d, u + .025, y - 33), 5, Paint()..color = const Color(0x66000000));
      }
    }
    cara(d, 0, 1, -562, -540, 0xb4ada2);
    cara(d, .25, .9, -590, -562, 0x8a857c);
    // Planta baja: vitrinas y letrero inventado (sin marcas reales).
    for (var k = 0; k < 6; k++) {
      final u0 = .04 + k * .16;
      p.c.drawPath(
        cuad(d, u0, u0 + .13, -66, 0),
        Paint()
          ..shader = Gradient.linear(q(d, u0, -66), q(d, u0, 0), [
            Color.lerp(const Color(0xff1b2540), const Color(0xfffff0c8), p.l)!,
            Color.lerp(const Color(0xff141a2c), const Color(0xffe89a48), p.l)!,
          ]),
      );
    }
    cara(d, -.02, 1.02, -116, -70, 0x1c4d92);
    cara(d, -.02, 1.02, -119, -115, 0xf0e6d0);
    final o = q(d, .5, -93), g = q(d, 1, -93) - q(d, 0, -93);
    p.c.save();
    p.c.translate(o.dx, o.dy);
    p.c.transform(Float64List.fromList([1, g.dy / g.dx, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]));
    p.letrero('TEJIDOS FERNANDEZ', 0, 0, d ? 27 : 21, 0xfff6e0);
    p.c.restore();
  }
  p.linea(const Offset(ex, -560), const Offset(ex, -2), 2, const Color(0x44ffffff));
  for (final x in [120.0, 260.0, 420.0, 600.0]) {
    p.reflector(x, -30, 130, .4);
  }
  // Puesto con paraguas.
  p.rama(const Offset(590, 0), const Offset(590, -62), 2, 2, 0x8a7a66);
  p.poli(const [Offset(540, -58), Offset(590, -88), Offset(640, -58)], 0xd23a34);
  p.caja(560, -30, 60, 30, 0x9a6a3a);
  p.arbusto(60, 4, 34, flores: true);
  p.arbusto(710, 4, 36);
}

void _comercios(Pincel p) {
  var x = 4.0;
  const d = [
    ('PANADERÍA', 190.0, 250.0, 0xb0533c, 0x7c2018),
    ('AREPERA EL CATIRE', 245.0, 205.0, 0x4d8a94, 0xc98a1c),
    ('FARMACIA', 180.0, 320.0, 0xbdb08c, 0x1c7a3c),
    ('LA BODEGUITA', 220.0, 225.0, 0xd08a34, 0x24407e),
  ];
  for (final (t, w, h, col, rot) in d) {
    if (h < 300) {
      p.caja(x + w * .6, -h - 54, 52, 44, 0x2d5a9c, rad: 6);
      p.linea(Offset(x + w * .6, -h - 40), Offset(x + w * .6 + 52, -h - 40), 2, const Color(0x44000000));
    }
    p.muro(x, -h, w, h, col);
    p.cornisa(x - 3, -h - 12, w + 6, _blanco, 13);
    for (var y = -h + 22; y < -195; y += 72) {
      for (var k = 0; k < 3; k++) {
        p.ventana(x + w * (k + .5) / 3 - 17, y, 34, 44);
      }
    }
    for (var k = 0; k < 3; k++) {
      final a = x + 10 + k * (w - 20) / 3, b = (w - 20) / 3 - 8;
      if (k == 1) {
        p.ventana(a, -88, b, 88, marco: false, vid: 0xffd890);
      } else {
        p.caja(a, -88, b, 88, 0x9aa0a6);
        for (var q = 0; q < 14; q++) {
          p.linea(Offset(a, -84 + q * 6), Offset(a + b, -84 + q * 6), 1.6, const Color(0x44000000));
        }
      }
    }
    p.caja(x + 4, -146, w - 8, 40, rot, vert: true, rad: 4);
    p.letrero(t, x + w / 2, -126, t.length > 13 ? 18 : 23, 0xfff0cc);
    for (var q = 0; q < 9; q++) {
      final a = x + 2 + q * (w - 4) / 9, b = x + 2 + (q + 1) * (w - 4) / 9;
      p.poli([Offset(a, -106), Offset(b, -106), Offset(b, -82), Offset((a + b) / 2, -76), Offset(a, -82)],
          q.isEven ? rot : 0xe8dfca,
          vert: true);
    }
    p.reflector(x + w / 2, -40, 130, .45);
    x += w + 3;
  }
}

void _casas(Pincel p) {
  var x = 10.0;
  for (final (w, h, col) in [
    (185.0, 150.0, 0xd99a3c),
    (175.0, 168.0, 0x3f8f98),
    (200.0, 146.0, 0xc2565a),
    (180.0, 172.0, 0x6f9a4e),
  ]) {
    p.muro(x, -h, w, h, col);
    p.caja(x, -30, w, 30, _ocre);
    p.poli([
      Offset(x - 8, -h),
      Offset(x + 14, -h - 70),
      Offset(x + w - 14, -h - 70),
      Offset(x + w + 8, -h),
    ], _teja, vert: true, a: 1.2, z: .7);
    for (var i = 0; i <= w / 11; i++) {
      final u = i / (w / 11);
      p.linea(Offset(x + 14 + u * (w - 28), -h - 69), Offset(x - 8 + u * (w + 16), -h - 1), 4.5, p.tono(_teja, .62));
      p.linea(Offset(x + 12 + u * (w - 28), -h - 69), Offset(x - 11 + u * (w + 16), -h - 1), 1.6, p.tono(_teja, 1.5));
    }
    p.cornisa(x - 9, -h, w + 18, 0x6a4630, 6);
    p.caja(x + w / 2 - 25, -108, 50, 108, _blanco);
    p.caja(x + w / 2 - 20, -102, 40, 102, 0x6a3c22);
    p.linea(Offset(x + w / 2, -102), Offset(x + w / 2, 0), 1.6, const Color(0x88000000));
    for (final u in [.18, .82]) {
      final a = x + w * u - 19;
      p.ventana(a, -104, 38, 58);
      for (var q = 0; q < 6; q++) {
        p.linea(Offset(a + q * 7.6, -106), Offset(a + q * 7.6, -44), 1.5, p.tono(0x1c1c22));
      }
    }
    if (p.l > 0) p.resplandor(x + w / 2, -118, 14, const Color(0xffffe2a0));
    p.reflector(x + w / 2, -90, 110, .45);
    x += w + 3;
  }
}

void _edificio(Pincel p) {
  p.caja(250, -552, 60, 50, 0x2d5a9c, rad: 6);
  p.muro(10, -500, 330, 500, 0xb5a596);
  p.muro(135, -530, 78, 530, 0xa84a30);
  p.cornisa(4, -506, 342, _blanco, 12);
  for (var f = 0; f < 7; f++) {
    final y = -86.0 - f * 66;
    for (final x in [22.0, 222.0]) {
      p.ventana(x + 8, y - 48, 46, 46);
      p.ventana(x + 66, y - 42, 30, 30);
      p.cornisa(x - 4, y, 112, 0xc8beb0, 6);
      for (var q = 0; q < 12; q++) {
        p.linea(Offset(x + q * 9.5, y), Offset(x + q * 9.5, y - 22), 1.5, p.tono(0x2a2a30));
      }
      p.linea(Offset(x - 4, y - 23), Offset(x + 108, y - 23), 3, p.tono(0xd8d0c4));
      if ((f + x) % 3 < 1) {
        for (var q = 0; q < 3; q++) {
          p.caja(x + 20 + q * 20, y - 20, 14, 18, [0xc04040, 0x4070c0, 0xe0d060][q]);
        }
      }
    }
    p.ventana(158, y - 40, 32, 22, vid: 0xd8ecff);
  }
  for (final x in [70.0, 270.0]) {
    p.reflector(x, -20, 120, .4);
  }
}

void _arboleda(Pincel p) {
  p.c.translate(45, 0);
  for (var i = 0; i < 4; i++) {
    final x = 80 + i * 150.0, h = 110 + p.r.nextDouble() * 40;
    p.rama(Offset(x, 0), Offset(x + 6, -h), 11, 7, 0x6a5040);
    p.copa(x + 6, -h - 70, 105, 85, 0x376a34, 420);
  }
  for (var i = 0; i < 8; i++) {
    p.arbusto(20 + i * 82, 4, 40, flores: i % 3 == 0);
  }
}

void _apamate(Pincel p) => _saman(p, 0xd878a8);

void _saman(Pincel p, [int? flor]) {
  p.c.translate(32, 0);
  const t = 0x6e5642;
  p.rama(const Offset(220, 8), const Offset(214, -120), 25, 17, t);
  p.rama(const Offset(214, -115), const Offset(110, -235), 13, 6, t);
  p.rama(const Offset(214, -118), const Offset(230, -270), 14, 6, t);
  p.rama(const Offset(214, -110), const Offset(335, -225), 12, 6, t);
  p.poli(const [Offset(192, 8), Offset(160, 10), Offset(200, -34), Offset(242, -34), Offset(276, 10)], t);
  for (var i = 0; i < 26; i++) {
    final x = 202 + p.r.nextDouble() * 34, y = -p.r.nextDouble() * 110;
    p.linea(Offset(x, y), Offset(x + 2, y - 14), 1.5, const Color(0x40000000));
  }
  p.copa(110, -270, 110, 75, flor ?? 0x3f7c38, 480);
  p.copa(345, -262, 108, 75, flor ?? 0x3a7434, 480);
  p.copa(225, -330, 140, 90, flor ?? 0x4a8c40, 640);
  // Rama baja donde se paran las iguanas.
  p.rama(const Offset(217, -150), const Offset(318, -226), 8, 4, t);
}

void _poste(Pincel p) {
  p.rama(const Offset(100, 0), const Offset(100, -440), 9, 6, 0x8d7a66);
  for (var i = 0; i < 16; i++) {
    p.linea(Offset(97 + p.r.nextDouble() * 7, -i * 27), Offset(98 + p.r.nextDouble() * 7, -i * 27 - 18), 1,
        const Color(0x55000000));
  }
  p.caja(36, -402, 128, 10, 0x6a5848, vert: true);
  for (final x in [44.0, 72.0, 128.0, 156.0]) {
    p.bola(x, -408, 5, 8, 0xd8d0c8);
  }
  // Transformador.
  p.bola(118, -358, 4, 8, 0xb06a4a);
  p.bola(138, -358, 4, 8, 0xb06a4a);
  p.caja(108, -352, 42, 62, 0x8f979e, rad: 8);
  for (var i = 0; i < 5; i++) {
    p.linea(Offset(113 + i * 8, -344), Offset(113 + i * 8, -300), 2, const Color(0x44000000));
  }
  // Brazo con farol.
  p.rama(const Offset(100, -300), const Offset(46, -326), 4, 3, 0x7a7f86);
  p.poli(const [Offset(22, -326), Offset(32, -338), Offset(54, -334), Offset(60, -322)], 0x5c6168);
  p.c.drawOval(const Rect.fromLTWH(26, -328, 30, 11),
      Paint()..color = Color.lerp(const Color(0xff39435c), const Color(0xfffff2c8), p.l)!);
  if (p.l > 0) p.resplandor(41, -318, 40, const Color(0xbfffd07a));
  // Caja eléctrica.
  p.caja(88, -120, 24, 40, 0xe0b030, rad: 3);
  p.poli(const [
    Offset(101, -114), Offset(94, -99), Offset(100, -99), //
    Offset(97, -86), Offset(107, -103), Offset(101, -103),
  ], 0x26221c);
}

void _caja(Pincel p) {
  p.caja(0, -62, 62, 62, 0xa87842);
  for (var i = 0; i < 4; i++) {
    p.caja(5, -57 + i * 13.5, 52, 12, 0xb98a50, vert: true, a: 1.15, z: .8);
    for (var k = 0; k < 4; k++) {
      p.linea(Offset(8 + p.r.nextDouble() * 20, -54 + i * 13.5 + k * 2),
          Offset(34 + p.r.nextDouble() * 20, -53 + i * 13.5 + k * 2), .8, const Color(0x33301808));
    }
  }
  p.poli(const [Offset(4, -10), Offset(10, -4), Offset(58, -52), Offset(52, -58)], 0x9a6c3a);
  for (final r in const [
    Rect.fromLTWH(0, -62, 62, 8),
    Rect.fromLTWH(0, -8, 62, 8),
    Rect.fromLTWH(0, -62, 8, 62),
    Rect.fromLTWH(54, -62, 8, 62),
  ]) {
    p.caja(r.left, r.top, r.width, r.height, 0x8a5e30, vert: r.width > r.height);
  }
  for (final o in const [Offset(5, -57), Offset(57, -57), Offset(5, -5), Offset(57, -5)]) {
    p.bola(o.dx, o.dy, 2, 2, 0xd0d0d0);
  }
}

void _toldo(Pincel p) {
  for (final x in [26.0, 200.0]) {
    p.caja(x, -128, 7, 128, 0xa8a8ae);
  }
  p.caja(20, -52, 192, 52, 0x9a6a3c, vert: true, rad: 3);
  p.caja(14, -60, 204, 10, 0xc08a50, vert: true, rad: 3);
  for (var i = 0; i < 13; i++) {
    p.bola(28 + i * 14.5, -68, 8, 8, [0xf0a020, 0xd03a30, 0x6aa83a][i ~/ 4 % 3]);
  }
  for (var q = 0; q < 10; q++) {
    final a = 10 + q * 21.0;
    p.poli([Offset(a, -138), Offset(a + 21, -138), Offset(a + 21, -112), Offset(a + 10.5, -102), Offset(a, -112)],
        q.isEven ? 0xd63c34 : 0xf4ead6,
        vert: true, a: 1.2);
  }
  p.caja(8, -141, 214, 7, 0xf0e6d2, vert: true, rad: 3);
}

/// Autobús vinotinto con franja negra. Mira a la derecha; el techo está en -172.
void _bus(Pincel p) {
  const vino = 0x7c2226, negro = 0x1c1c22;
  // Aire acondicionado y escotilla del techo.
  p.caja(120, -183, 130, 14, 0x6a1e22, vert: true, rad: 6);
  p.caja(300, -178, 44, 9, 0x6a1e22, vert: true, rad: 4);
  final cuerpo = Path()
    ..moveTo(10, -30)
    ..lineTo(9, -152)
    ..quadraticBezierTo(10, -172, 32, -172)
    ..lineTo(384, -172)
    ..quadraticBezierTo(408, -171, 415, -148)
    ..quadraticBezierTo(427, -104, 429, -70)
    ..lineTo(430, -34)
    ..quadraticBezierTo(428, -22, 412, -22)
    ..lineTo(18, -22)
    ..close();
  p.camino(cuerpo, vino, vert: true, a: 1.2, z: .7);
  p.c.save();
  p.c.clipPath(cuerpo);
  // Franja negra: cubre las ventanas y baja hacia la puerta.
  p.poli(const [
    Offset(0, -158), Offset(404, -158), Offset(440, -98), Offset(372, -98), //
    Offset(352, -52), Offset(84, -52), Offset(56, -92), Offset(0, -92),
  ], negro, vert: true, a: 1.5, z: .8);
  p.caja(0, -34, 440, 14, 0x3a2224, vert: true);
  p.linea(const Offset(0, -164), const Offset(440, -164), 2, const Color(0x44ffffff));
  p.linea(const Offset(0, -46), const Offset(440, -46), 1.4, const Color(0x66000000));
  for (final x in [70.0, 150.0, 372.0]) {
    p.linea(Offset(x, -90), Offset(x, -34), 1, const Color(0x44000000));
  }
  p.c.restore();
  // Ventanas, con la hoja corrediza de arriba entreabierta.
  void vidrio(Path f) {
    final b = f.getBounds();
    p.c.drawPath(f, Paint()
      ..shader = Gradient.linear(b.topLeft, b.bottomRight, [
        Color.lerp(const Color(0xff3c4c6c), const Color(0xff8c8468), p.l)!,
        Color.lerp(const Color(0xff141a2c), const Color(0xff3c3428), p.l)!,
      ]));
    p.c.save();
    p.c.clipPath(f);
    p.c.drawPath(
      Path()..addPolygon([b.topLeft + Offset(b.width * .2, 0), b.topLeft + Offset(b.width * .55, 0), b.bottomLeft + Offset(b.width * .25, 0), b.bottomLeft], true),
      Paint()..color = const Color(0x2affffff),
    );
    p.c.restore();
  }

  for (final (x, w) in [(22.0, 52.0), (80.0, 56.0), (142.0, 56.0), (204.0, 56.0), (326.0, 50.0)]) {
    vidrio(Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, -150, w, 46), const Radius.circular(4))));
    p.caja(x + w * .48, -150, w * .48, 18, 0x0a0a10, a: 1, z: 1);
    p.linea(Offset(x, -131), Offset(x + w, -131), 1.6, p.tono(0x60646c));
  }
  // Puerta.
  p.caja(267, -152, 52, 126, 0x0e0e14, rad: 4);
  for (final x in [271.0, 294.0]) {
    vidrio(Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, -146, 20, 108), const Radius.circular(3))));
  }
  p.linea(const Offset(293, -150), const Offset(293, -30), 1.6, p.tono(0x8a8e96));
  // Parabrisas visto de lado.
  vidrio(Path()..addPolygon(const [Offset(384, -154), Offset(402, -154), Offset(412, -138), Offset(423, -96), Offset(386, -96)], true));
  // Retrovisor.
  p.linea(const Offset(402, -168), const Offset(430, -160), 3, p.tono(0x24262c));
  p.caja(425, -162, 10, 28, 0x1a1c22, rad: 4);
  // Rótulo.
  for (final (i, k) in const [0xf0c020, 0x2850a8, 0xd02c34].indexed) {
    p.poli([Offset(76 + i * 6, -94), Offset(82 + i * 6, -94), Offset(92 + i * 6, -72), Offset(86 + i * 6, -72)], k);
  }
  p.letrero('Gobierno Bolivariano', 184, -87, 12.5, 0xffffff);
  p.letrero('de Venezuela', 184, -70, 12.5, 0xffffff);
  p.letrero('9947', 390, -82, 14, 0xffffff);
  // Faro, luz de cruce y parachoques.
  p.poli(const [Offset(404, -72), Offset(428, -74), Offset(429, -54), Offset(410, -56)], 0xfff2c8, a: 1.2, z: 1);
  p.bola(407, -62, 4, 5, 0xf09020);
  p.caja(402, -46, 30, 22, 0x54565e, vert: true, rad: 5);
  p.caja(6, -44, 18, 20, 0x44464e, vert: true, rad: 4);
  p.caja(9, -84, 5, 22, 0xd02020, rad: 2);
  if (p.l > 0) p.resplandor(426, -64, 46, const Color(0x88fff0c0));
  for (final x in [92.0, 358.0]) {
    p.c.drawArc(Rect.fromCircle(center: Offset(x, -26), radius: 33), pi, pi, true, Paint()..color = p.tono(0x141016));
    p.bola(x, -24, 26, 26, 0x2a2a2e);
    p.bola(x, -24, 14, 14, 0xb0b0b6);
    p.bola(x, -24, 6, 6, 0x5a5a60);
    for (var k = 0; k < 8; k++) {
      final a = k * pi / 4;
      p.c.drawCircle(Offset(x + cos(a) * 10, -24 + sin(a) * 10), 1.4, Paint()..color = const Color(0xaa202024));
    }
  }
}

void _banco(Pincel p) {
  for (final x in [22.0, 118.0]) {
    p.caja(x, -46, 12, 46, 0x50545c);
  }
  for (var i = 0; i < 2; i++) {
    p.caja(10, -50 + i * 9, 130, 8, 0xa8703c, vert: true, rad: 3);
  }
}

void _tabla(Pincel p) {
  for (var i = 0; i < 3; i++) {
    p.caja(2 + i * 59, 0, 57, 18, 0xa8743e, vert: true, a: 1.3, z: .6, rad: 4);
  }
  p.bola(30, 16, 16, 7, 0x507a3c);
  p.bola(140, 17, 20, 6, 0x507a3c);
}

void _piso(Pincel p, String t) {
  if (t == 'cesped') {
    p.caja(0, 0, 400, 170, 0x6a4c34, vert: true, a: 1, z: .4);
    for (var i = 0; i < 60; i++) {
      p.bola(p.r.nextDouble() * 400, 40 + p.r.nextDouble() * 125, 3 + p.r.nextDouble() * 8,
          2 + p.r.nextDouble() * 5, 0x8a7058);
    }
    p.caja(0, 0, 400, 26, 0x4c8a3a, vert: true, a: 1.1, z: .6);
    for (var i = 0; i < 260; i++) {
      final x = p.r.nextDouble() * 400, h = 6 + p.r.nextDouble() * 10, y = p.r.nextDouble() * 24;
      p.linea(Offset(x, y + 6), Offset(x + (p.r.nextDouble() - .5) * 8, y + 4 - h), 1.8,
          p.tono(0x5ea044, .6 + p.r.nextDouble() * .7));
    }
    return;
  }
  p.caja(0, 30, 400, 140, t == 'acera' ? 0x4c4c54 : t == 'plaza' ? 0x5a4a44 : 0x50505a, vert: true, a: 1, z: .45);
  if (t == 'acera') {
    // Asfalto con raya amarilla.
    p.caja(40, 92, 130, 9, 0xd8b040);
    p.caja(240, 92, 130, 9, 0xd8b040);
    p.caja(0, 18, 400, 26, 0x9c9890, vert: true, a: 1.05, z: .55);
    for (var i = 0; i < 8; i++) {
      p.caja(i * 50, 26, 25, 18, 0xe0b83c, vert: true, a: 1, z: .6);
    }
    p.caja(0, 0, 400, 20, 0xc4beb2, vert: true, a: 1.15, z: .85);
    for (var i = 0; i <= 4; i++) {
      p.linea(Offset(i * 100, 0), Offset(i * 100 - 8, 20), 2, const Color(0x55000000));
    }
  } else {
    for (var f = 0; f < 3; f++) {
      for (var i = 0; i < 10; i++) {
        p.caja(i * 40.0 + 1, 18 + f * 15, 38, 13, (t == 'plaza' ? const [0xb0654a, 0xc07a58, 0xa05840] : const [0x8e9098, 0xa4a6ac, 0x7c7e88])[(i + f) % 3], vert: true, rad: 2);
      }
    }
    p.caja(0, 0, 400, 18, t == 'plaza' ? 0xd8c8a8 : 0xbcbec4, vert: true, a: 1.15, z: .8);
    for (var i = 0; i < 5; i++) {
      p.linea(Offset(i * 80, 0), Offset(i * 80 - 8, 18), 2, const Color(0x44000000));
    }
  }
  p.linea(Offset.zero, const Offset(400, 0), 2.4, p.tono(0xffffff, .9).withValues(alpha: .5));
}
