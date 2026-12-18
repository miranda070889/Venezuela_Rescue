/// Mundo 14: los vehículos, con volumen (modelo.dart): la patrulla, los carros, los autobuses y las
/// motos con sus ratas. Y la hoja de calcomanías: las letras, las placas y los vidrios pintados
/// que van pegados en sus latas.
library;

import 'dart:math';
import 'dart:ui';

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_patrulla.dart';
import 'modelo.dart';

const _negro = 0x1c1e22, _naranja = 0xf07a1c, _vidrio = 0x1e2a36;

/// La patrulla del jugador, blanca; la del rival, negra.
const patrullaBlanca = 0xf2f4f6, patrullaNegra = 0x1b1d23;

// ---------------------------------------------------------------- Las calcomanías

const ladoHoja = 1024.0;
const _rBlanco = Rect.fromLTWH(0, 0, 16, 16),
    _rVidrio = Rect.fromLTWH(20, 0, 472, 136),
    _rCompuerta = Rect.fromLTWH(0, 150, 568, 160),
    _rPolicia = Rect.fromLTWH(0, 320, 400, 150),
    _rPuerta = Rect.fromLTWH(410, 320, 180, 160),
    _rLara = Rect.fromLTWH(600, 320, 180, 160),
    _rPlaca = Rect.fromLTWH(600, 150, 128, 48),
    _rParrilla = Rect.fromLTWH(740, 150, 280, 90),
    _rCapo = Rect.fromLTWH(740, 250, 280, 60),
    _rBusLado = Rect.fromLTWH(0, 490, 1024, 330),
    _rBusFrente = Rect.fromLTWH(0, 825, 290, 199),
    _rBusAtras = Rect.fromLTWH(300, 825, 290, 199),
    _rCarroFrente = Rect.fromLTWH(600, 830, 240, 80),
    _rCarroPlaca = Rect.fromLTWH(600, 920, 120, 40);

void _letras(Canvas c, String t, double x, double y, double tam, int color) {
  final b = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, fontSize: tam))
    ..pushStyle(TextStyle(color: Color(0xff000000 | color), fontFamily: 'Segoe UI', fontSize: tam, fontWeight: FontWeight.w900, letterSpacing: tam * .03))
    ..addText(t);
  final g = b.build()..layout(const ParagraphConstraints(width: 900));
  c.drawParagraph(g, Offset(x - 450, y - g.height / 2));
}

/// La hoja con todas las calcomanías. [oscura]: las de la patrulla negra, con letras blancas.
void dibujarHojaVehiculos(Canvas c, Atuendo chofer, {bool oscura = false}) {
  final tinta = oscura ? 0xf4f6f8 : 0x16181c;
  c.drawRect(_rBlanco, Paint()..color = const Color(0xffffffff));
  void en(Rect r, double escX, double escY, void Function(Pincel p) f) {
    c.save();
    c.clipRect(r);
    c.translate(r.left, r.top);
    c.scale(escX, escY);
    f(Pincel(c, 1));
    c.restore();
  }

  // El vidrio de atrás, con el chofer al volante.
  en(_rVidrio, 2, 2, (p) {
    c.drawRect(const Rect.fromLTWH(0, 0, 236, 68), Paint()..shader = Gradient.linear(Offset.zero, const Offset(0, 68), const [Color(0xff52667c), Color(0xff1a222c)]));
    c.save();
    c.translate(118, 264);
    p.caja(xChoferPatrulla - 18, -236, 36, 44, 0x3a3a40, vert: true, rad: 8);
    p.caja(34, -236, 36, 44, 0x3a3a40, vert: true, rad: 8);
    dibujarChoferPatrulla(c, chofer);
    c.restore();
    c.drawPath(Path()..addPolygon(const [Offset(44, 0), Offset(84, 0), Offset(52, 68), Offset(12, 68)], true), Paint()..color = const Color(0x2affffff));
    c.drawPath(Path()..addPolygon(const [Offset(142, 0), Offset(158, 0), Offset(126, 68), Offset(110, 68)], true), Paint()..color = const Color(0x18ffffff));
  });
  // La compuerta: la franja naranja con el escudo, las letras y la manilla.
  en(_rCompuerta, 2, 2, (p) {
    p.poli(const [Offset(202, 0), Offset(284, 0), Offset(284, 80), Offset(176, 80)], _naranja, vert: true, a: 1.12, z: .9);
    escudoPolicia(p, 242, 34, 21);
    _letras(c, 'POLICÍA', 92, 20, 31, tinta);
    _letras(c, 'NACIONAL BOLIVARIANA', 88, 44, 10.5, tinta);
    _letras(c, 'LARA-0042', 88, 64, 17, tinta);
    p.caja(152, 2, 36, 7, oscura ? 0x50545c : _negro, rad: 3);
    c.drawRect(const Rect.fromLTWH(1, 1, 282, 78), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = oscura ? const Color(0x66ffffff) : const Color(0x55405060));
  });
  en(_rPolicia, 1, 1, (p) {
    _letras(c, 'POLICÍA', 200, 52, 84, tinta);
    _letras(c, 'NACIONAL BOLIVARIANA', 200, 118, 29, tinta);
  });
  en(_rPuerta, 1, 1, (p) {
    p.caja(0, 0, 180, 160, _naranja, vert: true, a: 1.1, z: .9);
    escudoPolicia(p, 90, 78, 46);
  });
  en(_rLara, 1, 1, (p) {
    _letras(c, 'LARA', 90, 46, 58, tinta);
    _letras(c, '0042', 90, 108, 40, tinta);
  });
  for (final r in const [_rPlaca, _rCarroPlaca]) {
    en(r, 1, 1, (p) {
      final verde = r == _rPlaca;
      p.caja(0, 0, r.width, r.height, verde ? 0x1c7a3c : 0xf4f4ee, rad: 6);
      _letras(c, verde ? '4-00LA' : 'AB·124', r.width / 2, r.height / 2, r.height * .6, verde ? 0xffffff : 0x1c2a50);
    });
  }
  en(_rParrilla, 1, 1, (p) {
    p.caja(0, 0, 280, 90, _negro, vert: true, a: 1.6);
    for (var y = 12.0; y < 84; y += 18) {
      p.caja(8, y, 264, 8, 0x9aa0a8, vert: true, a: 1.3, z: .7);
    }
    p.bola(140, 45, 24, 16, 0xe0e4ea);
  });
  en(_rCapo, 1, 1, (p) => _letras(c, 'POLICÍA', 140, 30, 52, tinta));
  // El costado del autobús: ventanas, franjas y letras.
  en(_rBusLado, 1, 1, (p) {
    p.caja(0, 0, 1024, 330, 0x84262a, vert: true, a: 1.1, z: .86);
    p.caja(10, 22, 1004, 116, 0x141a22);
    for (var q = 0; q < 8; q++) {
      final r = Rect.fromLTWH(16 + q * 125, 28, 117, 104);
      c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(9)), Paint()..shader = Gradient.linear(r.topLeft, r.bottomRight, const [Color(0xff6c8ca4), Color(0xff2c3c4c), Color(0xff1c2630)], const [0, .5, 1]));
      // Los pasajeros, a contraluz.
      if (q % 3 != 1) {
        p.bola(r.left + 40, 92, 15, 18, 0x2a2420);
        p.bola(r.left + 40, 136, 28, 30, const [0x4a6a8a, 0x8a5a4a, 0x5a7a50][q % 3]);
      }
      c.drawPath(Path()..addPolygon([Offset(r.left + 70, 28), Offset(r.left + 94, 28), Offset(r.left + 62, 132), Offset(r.left + 38, 132)], true), Paint()..color = const Color(0x22ffffff));
    }
    for (final (i, k) in const [0xf0c020, 0x2850a8, 0xd02c34].indexed) {
      p.caja(0, 152.0 + i * 15, 1024, 12, k);
    }
    _letras(c, 'TRANSBARCA', 512, 246, 66, 0xffffff);
    for (final x in const [330.0, 694.0]) {
      p.linea(Offset(x, 200), Offset(x, 326), 2, const Color(0x55000000));
    }
  });
  en(_rBusFrente, 1, 1, (p) {
    p.caja(0, 0, 290, 199, 0x84262a, vert: true, a: 1.1, z: .86);
    p.caja(56, 8, 178, 26, 0x14161a, rad: 4);
    _letras(c, 'OBELISCO', 145, 21, 19, 0xffb020);
    const r = Rect.fromLTWH(14, 38, 262, 88);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(12)), Paint()..shader = Gradient.linear(r.topLeft, r.bottomRight, const [Color(0xff7898b0), Color(0xff2c3c4c), Color(0xff1c2630)], const [0, .5, 1]));
    p.bola(206, 98, 13, 15, 0x3a2c24);
    p.bola(206, 132, 24, 22, 0x9ab0c8);
    c.drawRect(const Rect.fromLTWH(14, 126, 262, 12), Paint()..color = const Color(0xff701e22));
    p.linea(const Offset(145, 40), const Offset(145, 124), 4, const Color(0xff14181c));
    p.caja(90, 146, 110, 24, 0x1c1c22, rad: 4);
    _letras(c, 'TRANSBARCA', 145, 158, 13, 0xe8ecf0);
  });
  en(_rBusAtras, 1, 1, (p) {
    p.caja(0, 0, 290, 199, 0x84262a, vert: true, a: 1.1, z: .86);
    const r = Rect.fromLTWH(34, 22, 222, 66);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(10)), Paint()..shader = Gradient.linear(r.topLeft, r.bottomRight, const [Color(0xff5c7a90), Color(0xff26343f), Color(0xff1c2630)], const [0, .5, 1]));
    _letras(c, 'TRANSBARCA', 145, 104, 21, 0xffffff);
    for (var y = 124.0; y < 160; y += 9) {
      p.caja(70, y, 150, 5, 0x501418);
    }
    p.caja(112, 168, 66, 22, 0xf4f4ee, rad: 3);
    _letras(c, 'L-0217', 145, 179, 14, 0x1c2a50);
  });
  en(_rCarroFrente, 1, 1, (p) {
    p.caja(0, 8, 240, 60, _negro, vert: true, a: 1.6, rad: 10);
    for (var y = 18.0; y < 62; y += 14) {
      p.caja(10, y, 220, 6, 0xb0b6be, rad: 3);
    }
    p.bola(120, 38, 15, 15, 0xe8ecf0);
  });
}

// ---------------------------------------------------------------- Los carros

/// Una rueda de cada lado a la distancia [z]: la banda va detrás de la lata y la cara, por encima.
void _ruedas(Taller t, double medio, double z, double r, double ancho, {bool guardafango = true, int n = 16, bool rayos = true}) {
  for (final s in const [-1.0, 1.0]) {
    t.capa = -1;
    t.caucho(s * (medio - ancho), s * (medio - 2), r, z, r, n: n);
    if (guardafango) {
      t.capa = 1;
      t.guardafango(s * (medio + 1), r, z, r * 1.2, s);
    }
    t.capa = 2;
    rayos ? t.rin(s * (medio + 3), r, z, r, s, n: n) : t.disco(s * (medio + 3), r, z, r, s, n);
  }
}

/// Luz redonda o cuadrada pegada en la trompa o la cola: (x, y) su centro.
void _foco(Taller t, double x, double y, double z, double w, double h, double mira, int color, int hecho) {
  t.cuadro((x - w * -mira, y - h, z), (x + w * -mira, y - h, z), (x + w * -mira, y + h, z), (x - w * -mira, y + h, z), (0, 0, mira), color, hecho: hecho);
}

Modelo modeloCarro(int color, {int detalle = 2}) {
  const l = 980.0, w = 222.0;
  final t = Taller();
  _ruedas(t, w, 190, 66, 60, n: const [7, 10, 14][detalle], rayos: detalle > 0, guardafango: detalle > 0);
  _ruedas(t, w, 790, 66, 60, n: const [7, 10, 14][detalle], rayos: detalle > 0, guardafango: detalle > 0);
  // La lata de abajo, de la cola a la trompa.
  t.capa = 0;
  final cuerpo = [
    corteCuerpo(0, w * .84, 84, 186),
    corteCuerpo(16, w * .95, 62, 206),
    corteCuerpo(90, w, 52, 216),
    corteCuerpo(330, w, 50, 220),
    corteCuerpo(660, w, 50, 220),
    corteCuerpo(860, w * .985, 52, 200),
    corteCuerpo(950, w * .93, 60, 176),
    corteCuerpo(l, w * .8, 84, 156),
  ];
  // Las puntas de abajo son los parachoques, de plástico negro.
  t.grilla(cuerpo, (0, 130, 480), (i, j) => j >= 8 && j < 15 || j == 7 && (i == 0 || i == 6) ? (0x24262c, Hecho.mate) : (color, Hecho.pintura));
  t.tapa(cuerpo.first, const (0, 0, -1), color, Hecho.pintura);
  t.tapa(cuerpo.last, const (0, 0, 1), color, Hecho.pintura);
  t.capa = 1;
  for (final s in const [-1.0, 1.0]) {
    // Las calaveras y los faros.
    _foco(t, s * 138, 158, -3, 40, 18, -1, 0xd01c18, Hecho.freno);
    _foco(t, s * 132, 130, l + 3, 38, 16, 1, 0xfff6d8, Hecho.luz);
    if (detalle < 2) continue;
    // Las líneas de las puertas, la manilla y la moldura.
    for (final z in const [318.0, 500.0, 690.0]) {
      t.cuadro((s * (w + 1.5), 80, z), (s * (w + 1.5), 80, z + 5), (s * (w + 1.5), 208, z + 5), (s * (w + 1.5), 208, z), (s, 0, 0), 0x30343a);
    }
    for (final z in const [340.0, 520.0]) {
      t.cuadro((s * (w + 2), 180, z), (s * (w + 2), 180, z + 34), (s * (w + 2), 189, z + 34), (s * (w + 2), 189, z), (s, 0, 0), 0xc8ccd2, hecho: Hecho.pintura);
    }
    t.cuadro((s * (w + 1.5), 112, 280), (s * (w + 1.5), 112, 700), (s * (w + 1.5), 124, 700), (s * (w + 1.5), 124, 280), (s, 0, 0), 0x2a2c32);
  }
  if (detalle > 0) t.cuadro(const (-44, 92, -4), const (44, 92, -4), const (44, 122, -4), const (-44, 122, -4), const (0, 0, -1), 0xffffff, dibujo: _rCarroPlaca);
  t.cuadro(const (88, 104, l + 4), const (-88, 104, l + 4), const (-88, 150, l + 4), const (88, 150, l + 4), const (0, 0, 1), 0xffffff, dibujo: _rCarroFrente);
  // La cabina: los vidrios por los cuatro lados, con los parales del color del carro.
  t.capa = 3;
  final cabina = [
    corteCabina(206, w * .93, 168, 742, r: 46),
    corteCabina(222, w * .92, 176, 730, r: 46),
    corteCabina(326, w * .76, 268, 590, r: 50),
    corteCabina(340, w * .73, 284, 572, r: 50),
    corteCabina(348, w * .62, 320, 536, r: 50),
  ];
  // Los flancos rectos (entre esquina y esquina) son los vidrios.
  t.grilla(cabina, (0, 250, 450), (i, j) => i == 1 && j % 4 == 3 ? (_vidrio, Hecho.vidrio) : (color, Hecho.pintura));
  t.tapa(cabina.last, const (0, 1, 0), color, Hecho.pintura);
  t.capa = 4;
  for (final s in const [-1.0, 1.0]) {
    // El paral del medio.
    t.cuadro((s * (w * .92 + 2), 222, 446), (s * (w * .92 + 2), 222, 474), (s * (w * .76 + 2), 326, 466), (s * (w * .76 + 2), 326, 446), (s, .35, 0), color, hecho: Hecho.pintura);
    if (detalle == 0) continue;
    t
      ..lado = s.toInt()
      ..capa = 5;
    t.bola((s * (w + 24), 238, 672), 24, 17, 12, color, hecho: Hecho.pintura, n: 7);
    t.lado = 0;
  }
  return t.listo();
}

Modelo modeloBus({int detalle = 2}) {
  const l = 1700.0, w = 286.0, rojo = 0x84262a;
  final t = Taller();
  for (final z in const [360.0, 1330.0]) {
    _ruedas(t, w, z, 92, 80, n: const [7, 10, 18][detalle], rayos: detalle > 0, guardafango: detalle > 0);
  }
  t.capa = 0;
  final cuerpo = [
    corteCuerpo(0, w * .95, 80, 640, r: 60),
    corteCuerpo(26, w, 66, 662, r: 66),
    for (var q = 1; q < detalle * 3; q++) corteCuerpo(26 + (l - 66) * q / (detalle * 3), w, 64, 664, r: 66),
    corteCuerpo(l - 40, w, 66, 660, r: 66),
    corteCuerpo(l, w * .94, 84, 630, r: 60),
  ];
  t.grilla(cuerpo, (0, 360, 850), (i, j) => j > 7 && j < 15 ? (0x24262c, Hecho.mate) : j < 7 && j != 3 ? (0xe6dcd4, Hecho.pintura) : j == 3 ? (0xf0eae4, Hecho.pintura) : (rojo, Hecho.pintura));
  t.tapa(cuerpo.first, const (0, 0, -1), rojo, Hecho.pintura);
  t.tapa(cuerpo.last, const (0, 0, 1), rojo, Hecho.pintura);
  t.capa = .5;
  for (final s in const [-1.0, 1.0]) {
    // a, abajo a la izquierda según se mira: del lado derecho, la cola; del izquierdo, la trompa.
    final za = s > 0 ? 34.0 : l - 48, zb = s > 0 ? l - 48 : 34.0, x = s * (w + 1.5);
    t.cuadro((x, 92, za), (x, 92, zb), (x, 596, zb), (x, 596, za), (s, 0, 0), 0xffffff, hecho: Hecho.pintura, dibujo: _rBusLado, pu: const [3, 6, 10][detalle], pv: detalle == 0 ? 1 : 3);
  }
  t.capa = 1;
  const x0 = 250.0;
  t.cuadro(const (-x0, 120, -3), const (x0, 120, -3), const (x0, 608, -3), const (-x0, 608, -3), const (0, 0, -1), 0xffffff, hecho: Hecho.pintura, dibujo: _rBusAtras, pu: 3, pv: 3);
  t.cuadro(const (x0, 120, l + 3), const (-x0, 120, l + 3), const (-x0, 608, l + 3), const (x0, 608, l + 3), const (0, 0, 1), 0xffffff, hecho: Hecho.pintura, dibujo: _rBusFrente, pu: 3, pv: 3);
  t.capa = 1.5;
  for (final s in const [-1.0, 1.0]) {
    _foco(t, s * 212, 236, -6, 26, 46, -1, 0xd01c18, Hecho.freno);
    _foco(t, s * 212, 172, -6, 26, 12, -1, 0xf29a20, Hecho.pintura);
    _foco(t, s * 196, 176, l + 6, 42, 26, 1, 0xfff6d8, Hecho.luz);
  }
  // El aire acondicionado del techo.
  t.capa = 5;
  t.caja(-150, 662, 420, 150, 706, 860, 0xd8d4ce, hecho: Hecho.pintura);
  t.caja(-110, 662, 1120, 110, 690, 1320, 0xd8d4ce, hecho: Hecho.pintura);
  for (final s in const [-1.0, 1.0]) {
    t
      ..lado = s.toInt()
      ..capa = 6;
    t.bola((s * (w + 44), 470, l - 20), 24, 52, 14, _negro, hecho: Hecho.pintura, n: 8);
    t.lado = 0;
  }
  return t.listo();
}

// ---------------------------------------------------------------- La patrulla

/// Hasta dónde llega la tolva, y dónde se para la mascota en ella.
const _finTolva = 470.0, mascotaTolva = (105.0, 168.0, 250.0);

/// La camioneta: la cabina y el capó son una pieza, la tolva otra y los parachoques van en cada
/// punta. Lo de la tolva en capa negativa se pinta antes que la mascota.
Modelo modeloPatrulla(int color) {
  const w = 306.0, l = 1240.0;
  final t = Taller(cortes: const [0, _finTolva, l]);
  // ---- El parachoques de atrás, con la placa.
  t.pieza = 0;
  t.caja(-300, 88, -44, 300, 132, -2, _negro, hecho: Hecho.pintura);
  t.capa = 1;
  t.cuadro(const (-110, 133, -40), const (110, 133, -40), const (110, 133, -6), const (-110, 133, -6), const (0, 1, 0), 0x50545c);
  t.cuadro(const (-58, 90, -46), const (58, 90, -46), const (58, 130, -46), const (-58, 130, -46), const (0, 0, -1), 0xffffff, dibujo: _rPlaca);
  // ---- La tolva.
  t.pieza = 1;
  const alto = 262.0, piso = 160.0, g = 22.0;
  _ruedas(t, w, 235, 100, 86, n: 20);
  t.capa = -.8;
  t.cuadro(const (-w + g, piso, 10), const (w - g, piso, 10), const (w - g, piso, _finTolva), const (-w + g, piso, _finTolva), const (0, 1, 0), 0x44484e, pv: 3);
  t.capa = -.7;
  for (var k = -5; k <= 5; k++) {
    t.cuadro((k * 48.0 - 5, piso + 1, 14), (k * 48.0 + 5, piso + 1, 14), (k * 48.0 + 5, piso + 1, _finTolva - 4), (k * 48.0 - 5, piso + 1, _finTolva - 4), const (0, 1, 0), 0x2c2f34, pv: 3);
  }
  t.capa = -.6;
  final sombra = color == patrullaNegra ? 0x30343c : 0xb8bcc2;
  for (final s in const [-1.0, 1.0]) {
    t.cuadro((s * (w - g), piso, 10), (s * (w - g), piso, _finTolva), (s * (w - g), alto, _finTolva), (s * (w - g), alto, 10), (-s, 0, 0), sombra, pu: 2);
    t.cuadro((s * (w - g), piso, 130), (s * (w - g - 46), piso, 130), (s * (w - g - 46), piso + 40, 130), (s * (w - g), piso + 40, 130), const (0, 0, -1), sombra);
    t.cuadro((s * (w - g - 46), piso, 130), (s * (w - g - 46), piso, 340), (s * (w - g - 46), piso + 40, 340), (s * (w - g - 46), piso + 40, 130), (-s, 0, 0), sombra);
    t.cuadro((s * (w - g - 46), piso + 40, 130), (s * (w - g), piso + 40, 130), (s * (w - g), piso + 40, 340), (s * (w - g - 46), piso + 40, 340), const (0, 1, 0), sombra);
  }
  t.cuadro(const (w - g, piso, 12), const (-w + g, piso, 12), const (-w + g, alto, 12), const (w - g, alto, 12), const (0, 0, 1), sombra);
  // La barra antivuelco, pegada a la cabina.
  t.capa = -.5;
  for (final s in const [-1.0, 1.0]) {
    t.tubo([(s * 262, 200, 430), (s * 256, 330, 440), (s * 226, 462, 452)], const [11, 11, 11], _negro, hecho: Hecho.pintura, n: 6);
    t.tubo([(s * 250, 300, 438), (s * 262, 268, 250)], const [9, 9], _negro, hecho: Hecho.pintura, n: 6);
  }
  t.tubo(const [(-226, 462, 452), (226, 462, 452)], const [11, 11], _negro, hecho: Hecho.pintura, n: 6);
  // La lata de afuera: los dos costados y la compuerta, en una sola vuelta con esquinas redondas.
  t.capa = 0;
  List<P3> vuelta(double y, double k) => [
    for (final (x, z) in [(-w * k, _finTolva), (-w * k, 350.0), (-w * k, 120.0), (-w * k, 34.0), (-w * k + 9, 12.0), (-w * k + 32, 0.0), (w * k - 32, 0.0), (w * k - 9, 12.0), (w * k, 34.0), (w * k, 120.0), (w * k, 350.0), (w * k, _finTolva)]) (x, y, z),
  ];
  t.grilla([vuelta(88, .97), vuelta(110, 1), vuelta(235, 1), vuelta(alto, .985)], (0, 170, 300), (i, j) => i == 0 ? (0x2a2c32, Hecho.mate) : (color, Hecho.pintura), cerrada: false);
  // El borde de arriba.
  t.capa = .5;
  for (final s in const [-1.0, 1.0]) {
    t.cuadro((s * w * .985, alto, 12), (s * (w - g), alto, 12), (s * (w - g), alto, _finTolva), (s * w * .985, alto, _finTolva), const (0, 1, 0), _negro, hecho: Hecho.pintura, pv: 3);
  }
  t.cuadro(const (-w * .93, alto, 0), const (w * .93, alto, 0), const (w * .93, alto, 16), const (-w * .93, alto, 16), const (0, 1, 0), color, hecho: Hecho.pintura);
  t.capa = 1;
  t.cuadro(const (-240, 126, -1.5), const (240, 126, -1.5), const (240, 256, -1.5), const (-240, 256, -1.5), const (0, 0, -1), 0xffffff, hecho: Hecho.pintura, dibujo: _rCompuerta, pu: 4, pv: 2);
  for (final s in const [-1.0, 1.0]) {
    // Las calaveras, que doblan hacia el costado.
    _foco(t, s * 259, 214, -2, 17, 36, -1, 0xc81a18, Hecho.freno);
    _foco(t, s * 259, 163, -2, 17, 13, -1, 0xf4f4f0, Hecho.pintura);
    _foco(t, s * 259, 139, -2, 17, 9, -1, 0xf29a20, Hecho.pintura);
    t.cuadro((s * (w + 1.5), 150, 36), (s * (w + 1.5), 150, 62), (s * (w + 1.5), 248, 62), (s * (w + 1.5), 248, 36), (s, 0, 0), 0xc81a18, hecho: Hecho.freno);
    final za = s > 0 ? 72.0 : 462.0, zb = s > 0 ? 462.0 : 72.0;
    t.capa = 1.2;
    t.cuadro((s * (w + 2), 206, za), (s * (w + 2), 206, zb), (s * (w + 2), 256, zb), (s * (w + 2), 256, za), (s, 0, 0), 0xffffff, hecho: Hecho.pintura, dibujo: const Rect.fromLTWH(0, 322, 400, 90), pu: 4);
    t.capa = 1;
  }
  // ---- La cabina y el capó.
  t.pieza = 2;
  _ruedas(t, w, 1010, 100, 86, n: 20);
  t.capa = 0;
  final cuerpo = [
    corteCuerpo(_finTolva + 4, w, 88, 266, r: 22),
    corteCuerpo(700, w, 88, 270, r: 26),
    corteCuerpo(880, w, 88, 276, r: 34),
    corteCuerpo(1080, w * .995, 92, 262, r: 44),
    corteCuerpo(1190, w * .97, 100, 246, r: 50),
    corteCuerpo(l, w * .88, 112, 226, r: 44),
  ];
  t.grilla(cuerpo, (0, 180, 850), (i, j) => j >= 8 && j < 15 ? (0x2a2c32, Hecho.mate) : (color, Hecho.pintura));
  t.tapa(cuerpo.first, const (0, 0, -1), color, Hecho.pintura);
  t.tapa(cuerpo.last, const (0, 0, 1), color, Hecho.pintura);
  t.capa = 1;
  t.cuadro(const (130, 134, l + 2), const (-130, 134, l + 2), const (-130, 214, l + 2), const (130, 214, l + 2), const (0, 0, 1), 0xffffff, hecho: Hecho.pintura, dibujo: _rParrilla, pu: 2);
  t.cuadro(const (130, 271, 1030), const (-130, 271, 1030), const (-130, 278, 930), const (130, 278, 930), const (0, 1, .1), 0xffffff, hecho: Hecho.pintura, dibujo: _rCapo, pu: 2);
  for (final s in const [-1.0, 1.0]) {
    _foco(t, s * 194, 184, l + 2, 46, 24, 1, 0xfff6d8, Hecho.luz);
    // Las puertas: la de atrás naranja con el escudo; la de adelante con el número.
    void puerta(double a, double b, double y0, double y1, Rect r) {
      final za = s > 0 ? a : b, zb = s > 0 ? b : a;
      t.cuadro((s * (w + 1.5), y0, za), (s * (w + 1.5), y0, zb), (s * (w + 1.5), y1, zb), (s * (w + 1.5), y1, za), (s, 0, 0), 0xffffff, hecho: Hecho.pintura, dibujo: r, pu: 2);
    }

    puerta(_finTolva + 14, 676, 110, 242, _rPuerta);
    puerta(706, 850, 112, 236, _rLara);
    for (final z in const [_finTolva + 8, 680.0, 884.0]) {
      t.cuadro((s * (w + 2), 108, z), (s * (w + 2), 108, z + 5), (s * (w + 2), 244, z + 5), (s * (w + 2), 244, z), (s, 0, 0), 0x3a3e46);
    }
    t.caja(min(s * (w - 4), s * (w + 26)), 92, 500, max(s * (w - 4), s * (w + 26)), 102, 880, _negro);
  }
  t.capa = 3;
  final cabina = [
    corteCabina(246, w * .955, 484, 1010, r: 40),
    corteCabina(282, w * .94, 490, 986, r: 40),
    corteCabina(452, w * .77, 534, 820, r: 46),
    corteCabina(476, w * .74, 548, 800, r: 46),
    corteCabina(488, w * .62, 590, 760, r: 46),
  ];
  t.grilla(cabina, (0, 350, 700), (i, j) => i == 1 && j % 4 == 3 ? (_vidrio, Hecho.vidrio) : (color, Hecho.pintura));
  t.tapa(cabina.last, const (0, 1, 0), color, Hecho.pintura);
  t.capa = 4;
  // El vidrio de atrás, con el chofer, y los parales del medio.
  t.cuadro(const (-236, 290, 490), const (236, 290, 490), const (190, 444, 530), const (-190, 444, 530), const (0, .2, -1), 0xffffff, hecho: Hecho.pintura, dibujo: _rVidrio, pu: 4, pv: 2);
  for (final s in const [-1.0, 1.0]) {
    t.cuadro((s * (w * .94 + 2), 282, 676), (s * (w * .94 + 2), 282, 704), (s * (w * .77 + 2), 452, 696), (s * (w * .77 + 2), 452, 672), (s, .3, 0), color, hecho: Hecho.pintura);
  }
  // La coctelera.
  t.capa = 5;
  t.caja(-196, 486, 636, 196, 498, 712, _negro);
  t.capa = 5.5;
  t.caja(-190, 498, 642, -16, 534, 706, 0x2a5ac8, hecho: Hecho.azulIzq);
  t.caja(16, 498, 642, 190, 534, 706, 0x2a5ac8, hecho: Hecho.azulDer);
  t.caja(-16, 498, 642, 16, 536, 706, 0xd8dce2, hecho: Hecho.pintura);
  for (final s in const [-1.0, 1.0]) {
    t
      ..lado = s.toInt()
      ..capa = 6;
    t.tubo([(s * 280, 296, 902), (s * 336, 306, 906)], const [9, 9], _negro, n: 5);
    t.bola((s * 346, 322, 902), 32, 32, 14, _negro, hecho: Hecho.pintura, n: 9);
    t.lado = 0;
  }
  // ---- El mataburros de adelante.
  t
    ..pieza = 3
    ..capa = 0;
  t.caja(-300, 84, l + 2, 300, 136, l + 46, _negro, hecho: Hecho.pintura);
  t.capa = 1;
  t.cuadro(const (58, 90, l + 48), const (-58, 90, l + 48), const (-58, 130, l + 48), const (58, 130, l + 48), const (0, 0, 1), 0xffffff, dibujo: _rPlaca);
  return t.listo();
}

/// Dónde alumbra cada mitad de la coctelera (a la izquierda; la otra, en espejo).
const lucesPatrulla = (103.0, 520.0, 674.0);

// ---------------------------------------------------------------- Las ratas en moto

const _pelo = 0x756658, _peloOsc = 0x463b34, _rosa = 0xe8a49c, _panza = 0xa39483;

/// Los bordes de la ropa: el de la negra, gris claro para que se distinga de la calle.
int _filo(int color) => color == 0x24242c ? 0xc8ccd4 : 0xffffff;

void _moto(Taller t, int color, int n, int detalle) {
  for (final (z, g) in const [(-82.0, 11.0), (84.0, 9.0)]) {
    t.caucho(-g, g, 38, z, 38, n: n + 6);
    for (final s in const [-1.0, 1.0]) {
      detalle == 2 ? t.rin(s * (g + .6), 38, z, 38, s, n: n + 6) : t.disco(s * (g + .6), 38, z, 38, s, n + 4);
    }
  }
  // El cuadro, el motor, el tubo de escape y las horquillas.
  t.caja(-13, 34, -34, 13, 78, 34, 0x5a5e68, hecho: Hecho.pintura);
  for (var y = 44.0; y < 76 && detalle == 2; y += 10) {
    t.caja(-17, y, 2, 17, y + 4, 30, 0x8a8e98, hecho: Hecho.pintura);
  }
  t.tubo(const [(19, 46, 20), (21, 36, -10), (23, 38, -60), (24, 46, -112)], const [5, 6, 9, 10], 0xc4c8d0, hecho: Hecho.pintura, n: max(3, n - 2));
  for (final s in const [-1.0, 1.0]) {
    t.tubo([(s * 13, 38, 84), (s * 12, 128, 56)], const [5, 5], 0xc0c4cc, hecho: Hecho.pintura, n: 5);
    if (detalle == 0) continue;
    t.tubo([(s * 13, 38, -82), (s * 11, 62, -20)], const [6, 6], 0x3a3c42, n: 5);
    // Los manubrios y los espejos.
    t.tubo([(0, 132, 56), (s * 30, 140, 52), (s * 58, 134, 38)], const [4, 4, 5.5], 0x24262c, n: 5);
    t.tubo([(s * 46, 138, 46), (s * 58, 166, 50)], const [2.5, 2.5], 0x24262c, n: 4);
    t.bola((s * 60, 170, 50), 13, 9, 4, 0x2a2e36, hecho: Hecho.pintura, n: 7);
  }
  // El tanque, el asiento, los guardafangos, el faro y la luz de atrás.
  t.bola(const (0, 102, 24), 19, 20, 38, color, hecho: Hecho.pintura, n: n + 2);
  t.bola(const (0, 92, -58), 18, 15, 52, color, hecho: Hecho.pintura, n: n + 2);
  t.bola(const (0, 103, -46), 17, 9, 46, 0x1e1e24, n: n);
  t.bola(const (0, 80, 84), 12, 8, 34, color, hecho: Hecho.pintura, n: n);
  t.bola(const (0, 118, 66), 22, 20, 17, color, hecho: Hecho.pintura, n: n);
  t.bola(const (0, 117, 83), 14, 14, 10, 0xfff4c8, hecho: Hecho.luz, n: n);
  t.caja(-15, 84, -122, 15, 97, -112, 0xff2a1c, hecho: Hecho.luz);
  t.cuadro(const (-12, 58, -112), const (12, 58, -112), const (12, 76, -112), const (-12, 76, -112), const (0, 0, -1), 0xf4f4ee);
}

/// La rata: el tronco va de [cadera] a [cuello]; las manos y las patas, donde se le diga.
void _rata(Taller t, int color, int n, {required P3 cadera, required P3 cuello, required P3 codo, required P3 mano, required P3 rodilla, required P3 pie, required bool morral}) {
  t.bola((cadera.$1, cadera.$2, cadera.$3), 24, 20, 22, _peloOsc, n: n);
  P3 entre(double u) => (cadera.$1 + (cuello.$1 - cadera.$1) * u, cadera.$2 + (cuello.$2 - cadera.$2) * u, cadera.$3 + (cuello.$3 - cadera.$3) * u);
  // El chaleco, con su franja.
  t.tubo([entre(.02), entre(.3), entre(.46), entre(.58), entre(.9), entre(1.06)], const [23, 27, 28.5, 29, 28, 17], color, n: n + 2, tinte: (i) => i == 2 ? _filo(color) : color, chato: 1.08);
  final (cx, cy, cz) = cuello;
  for (final s in const [-1.0, 1.0]) {
    P3 de(P3 q) => (q.$1 * s, q.$2, q.$3);
    final hombro = (s * 25, cy - 6, cz - 2);
    t.bola(hombro, 12, 12, 12, color, n: max(3, n - 2));
    t.tubo([hombro, de(codo), de(mano)], const [10, 9, 7], _pelo, n: max(3, n - 2));
    t.bola(de(mano), 9, 8, 9, _rosa, n: max(3, n - 2));
    final muslo = (cadera.$1 + s * 14, cadera.$2 - 2, cadera.$3 + 6);
    t.tubo([muslo, de(rodilla), de(pie)], const [14, 12, 8], _peloOsc, n: max(3, n - 2));
    t.bola(de(rodilla), 12.5, 12.5, 12.5, _peloOsc, n: max(3, n - 2));
    t.bola((pie.$1 * s, pie.$2 - 4, pie.$3 + 8), 9, 7, 17, _rosa, n: max(3, n - 2));
  }
  if (morral) {
    t.bola((cx, cy - 34, cz - 36), 23, 31, 17, 0x8a6a3a, n: n);
    t.bola((cx, cy - 46, cz - 50), 15, 13, 8, 0x6a4e28, n: max(3, n - 2));
  }
  // El rabo, al viento.
  t.tubo([
    (cadera.$1, cadera.$2 - 4, cadera.$3 - 16),
    (cadera.$1 + 14, cadera.$2 - 18, cadera.$3 - 44),
    (cadera.$1 + 34, cadera.$2 - 14, cadera.$3 - 66),
    (cadera.$1 + 44, cadera.$2 + 4, cadera.$3 - 86),
    (cadera.$1 + 62, cadera.$2 + 8, cadera.$3 - 104),
  ], const [6.5, 5.5, 4.5, 3.5, 2], _rosa, n: 5);
  // La cabeza: el hocico largo, los bigotes, los dientes, los ojos y las orejotas.
  final hy = cy + 32, hz = cz + 16;
  t.bola((cx, hy, hz), 25, 23, 25, _pelo, n: n + 2);
  t.tubo([(cx, hy - 4, hz + 12), (cx, hy - 8, hz + 32), (cx, hy - 10, hz + 47)], const [19, 13, 6], _panza, n: n);
  t.bola((cx, hy - 8, hz + 49), 6.5, 6, 5.5, 0xe07a86, n: max(3, n - 2));
  t.caja(cx - 5, hy - 25, hz + 36, cx + 5, hy - 14, hz + 40, 0xfff4d8);
  for (final s in const [-1.0, 1.0]) {
    t.bola((cx + s * 13, hy + 2, hz + 20), 5.5, 6.5, 5, 0x0c0808, hecho: Hecho.vidrio, n: max(3, n - 2));
    t.bola((cx + s * 28, hy + 15, hz - 6), 17, 18, 5, _pelo, n: n);
    t.bola((cx + s * 28, hy + 14, hz - 1), 11.5, 12.5, 3, _rosa, n: n - 1);
  }
  // El casco, con su borde.
  t.bola((cx, hy + 6, hz - 1), 27, 24, 27.5, color, hecho: Hecho.pintura, n: n + 2, media: true, tinte: (v) => v < .05 ? _filo(color) : color);
}

/// La rata en su moto (con los cauchos en el origen). [presa]: la moto tirada y ella de rodillas,
/// con las manos arriba.
Modelo modeloMoto(int color, {bool morral = false, bool presa = false, int detalle = 2}) {
  final t = Taller(esc: 1.95), n = const [4, 6, 8][detalle];
  if (!presa) {
    _moto(t, color, n, detalle);
    _rata(t, color, n, cadera: const (0, 116, -46), cuello: const (0, 176, -10), codo: const (47, 150, 16), mano: const (54, 139, 40), rodilla: const (34, 92, 8), pie: const (27, 44, -10), morral: morral);
    return t.listo();
  }
  t
    ..giraZ = -pi * .46
    ..giraY = .5
    ..corre = (46, 8, 30);
  _moto(t, color, n, detalle);
  t
    ..giraZ = 0
    ..giraY = pi * .9
    ..corre = (-72, -62, -20);
  _rata(t, color, n, cadera: const (0, 112, -10), cuello: const (0, 176, 0), codo: const (50, 190, 4), mano: const (44, 232, 8), rodilla: const (20, 74, 14), pie: const (18, 72, -30), morral: false);
  return t.listo();
}
