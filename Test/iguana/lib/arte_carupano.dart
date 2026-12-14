/// Mundo 9 (Carúpano): las fachadas de las calles y lo que se ve a los lados de la carretera.
/// Cada fachada es un cuadro de 512 × 384 con el suelo en y = 0 (hacia arriba es negativo):
/// se pegan a lo largo de la calle, vistas de lado.
library;

import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';
import 'arte_personajes.dart' show Pincelito;

/// Tamaño de cada fachada en el atlas.
const anchoFachada = 512.0, altoFachada = 384.0;

/// Cuántas fachadas hay y su altura en el mundo (el ancho sale de la proporción del cuadro).
const fachadas = 20;
const altoFachadaMundo = [
  1350.0, 1350, 1350, 1350, 1350, 1350, // coloniales
  2300, 2300, 2300, 2300, // comerciales
  1150, 1150, 1150, 1150, // barrio
  2600, 300, // cerro y muro del malecón
  1800, 260, 3200, 900, // talud, baranda, roca y cerca de monte
];

/// Lo que sobresale de cada fachada hacia la calle (para que las casas no se vean planas): a qué
/// altura del mundo, cuánto sale, cuánto baja hacia afuera, y el color de arriba y del borde.
/// Altura 0 = nada (cerro, muro, baranda…).
const aleroFachada = <(double, double, double, int, int)>[
  (1095, 90, 0, 0xe8a060, 0xc07030), // coloniales: pretil, tejado, pretil, tejado, tejado, pretil
  (1045, 230, 70, 0xb85a34, 0x6a3020),
  (1095, 90, 0, 0xf4f4ee, 0x3a6ab0),
  (1045, 230, 70, 0xa84e2c, 0x5a2a1a),
  (1095, 230, 70, 0xb85a34, 0x6a3020),
  (1045, 90, 0, 0xf8e070, 0x2a7ab0),
  (680, 300, 0, 0xc8c4bc, 0x2a7a4a), // comerciales: marquesina sobre las santamarías
  (680, 300, 0, 0xd0ccc4, 0x2a8a4a),
  (680, 300, 0, 0xc8c4bc, 0x8a8a90),
  (680, 300, 0, 0xc8c4bc, 0xd83a6a),
  (800, 190, 50, 0x9aa0a6, 0x6a7076), // barrio: láminas de zinc
  (800, 190, 50, 0x8a9096, 0x5a6066),
  (800, 190, 50, 0x9aa0a6, 0x6a7076),
  (800, 190, 50, 0xa8aeb4, 0x6a7076),
  (0, 0, 0, 0, 0),
  (0, 0, 0, 0, 0),
  (0, 0, 0, 0, 0),
  (0, 0, 0, 0, 0),
  (0, 0, 0, 0, 0),
  (0, 0, 0, 0, 0),
];

/// Las que son cerro o roca se inclinan hacia afuera (no son paredes).
bool fachadaInclinada(int v) => v == 14 || v == 16 || v == 18;

int _osc(int k, double f) => Pincelito.oscuro(k, f);

void dibujarFachada(Pincel p, int v) {
  if (v < 6) return _colonial(p, v);
  if (v < 10) return _comercial(p, v - 6);
  if (v < 14) return _barrio(p, v - 10);
  switch (v) {
    case 14:
      _cerro(p);
    case 15:
      _muroMalecon(p);
    case 16:
      _talud(p);
    case 17:
      _baranda(p);
    case 18:
      _roca(p);
    default:
      _cerca(p);
  }
}

// ---------------------------------------------------------------- Coloniales

void _puerta(Pincel p, double x, double w, double h, int madera, int marco, {bool arco = true}) {
  final c = p.c;
  final f = arco ? p.arco(x - 6, -h - 6, w + 12, h + 6) : (Path()..addRect(Rect.fromLTWH(x - 6, -h - 6, w + 12, h + 6)));
  p.camino(f, marco, vert: true, a: 1.2, z: .85);
  final hoja = arco ? p.arco(x, -h, w, h) : (Path()..addRect(Rect.fromLTWH(x, -h, w, h)));
  p.camino(hoja, madera, vert: true, a: 1.15, z: .7);
  c.save();
  c.clipPath(hoja);
  // Dos hojas con tableros.
  p.linea(Offset(x + w / 2, -h), Offset(x + w / 2, 0), 2, p.tono(_osc(madera, .5)));
  for (final dx in [w * .1, w * .6]) {
    for (final y in [-h * .62, -h * .32]) {
      c.drawRect(
        Rect.fromLTWH(x + dx, y, w * .3, h * .22),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = p.tono(_osc(madera, .6)),
      );
    }
  }
  c.restore();
}

void _ventanaReja(Pincel p, double x, double y, double w, double h, int marco, int madera) {
  p.caja(x - 6, y - 6, w + 12, h + 10, marco, vert: true, a: 1.2, z: .85);
  p.caja(x, y, w, h, _osc(madera, .55), vert: true);
  // Postigos entreabiertos y barrotes.
  p.caja(x, y, w * .28, h, madera, vert: true);
  p.caja(x + w * .72, y, w * .28, h, madera, vert: true);
  for (var k = 1; k < 6; k++) {
    p.linea(Offset(x + w * k / 6, y - 2), Offset(x + w * k / 6, y + h + 2), 1.6, p.tono(0x2a2622));
  }
  p.caja(x - 10, y + h + 3, w + 20, 7, marco, vert: true, a: 1.3);
}

void _tejado(Pincel p, double y) {
  p.poli([Offset(-10, y), Offset(522, y), Offset(522, y - 26), Offset(-10, y - 32)], 0xb85a34, vert: true, a: 1.25, z: .7);
  for (var x = -6.0; x < 520; x += 13) {
    p.linea(Offset(x, y - 30), Offset(x + 2, y), 1.4, p.tono(0x7a3420));
  }
  p.caja(-10, y, 532, 6, 0x5a3424, vert: true);
}

void _colonial(Pincel p, int v) {
  const muros = [0xf2e2c4, 0xf0b8a8, 0xfafaf4, 0x9fd0a8, 0xf4ecd8, 0xf6d860];
  const marcos = [0xe08a3a, 0xfafaf4, 0x3a6ab0, 0xf4f0e0, 0xd8c8a8, 0x2a7ab0];
  const maderas = [0x8a4a2a, 0x7a3020, 0x6a2a18, 0x5a3a2a, 0x7a4a2a, 0x8a3a24];
  final muro = muros[v], marco = marcos[v], madera = maderas[v];
  final alto = v.isEven ? 300.0 : 285.0;
  p.muro(0, -alto, 512, alto, muro);
  // Zócalo (el de la casa blanca es de mosaico) y cornisa.
  if (v == 2) {
    p.caja(0, -46, 512, 46, 0x2a2a2e, vert: true);
    for (var i = 0; i < 90; i++) {
      p.c.drawCircle(Offset(p.r.nextDouble() * 512, -4 - p.r.nextDouble() * 38), 2 + p.r.nextDouble() * 3, Paint()..color = p.tono(0xe8e8e0));
    }
  } else {
    p.caja(0, -40, 512, 40, _osc(marco, .9), vert: true);
  }
  p.cornisa(-6, -alto - 10, 524, marco, 12);
  if (v == 1 || v == 3 || v == 4) {
    _tejado(p, -alto - 10);
  } else {
    // Pretil con jarrones.
    p.caja(0, -alto - 40, 512, 30, muro, vert: true);
    for (var x = 30.0; x < 500; x += 120) {
      p.caja(x, -alto - 56, 18, 18, marco, rad: 6);
    }
  }
  // Pilastras.
  for (var x = 0.0; x <= 512; x += 128) {
    p.caja(x - 8, -alto, 16, alto - 40, _osc(muro, .92), a: 1.2, z: .85);
  }
  // Puertas altas y ventanas con reja, alternadas.
  final puertaPrimero = v % 3 != 1;
  for (var k = 0; k < 4; k++) {
    final x = 24.0 + k * 128;
    if ((k.isEven) == puertaPrimero) {
      _puerta(p, x + 14, 54, 205, madera, marco);
    } else {
      _ventanaReja(p, x + 14, -235, 54, 140, marco, madera);
      // Matas en el alféizar.
      for (final dx in [6.0, 34.0]) {
        p.caja(x + 14 + dx, -106, 14, 13, 0xb8583a, vert: true, rad: 2);
        p.bola(x + 21 + dx, -110, 10, 8, 0x3a8a2c);
        if ((k + v).isEven) p.c.drawCircle(Offset(x + 21 + dx, -114), 3, Paint()..color = p.tono(0xe8406a));
      }
    }
  }
  // Sombra bajo el techo, faroles de pared y el medidor de luz.
  p.c.drawRect(
    Rect.fromLTWH(0, -alto, 512, 46),
    Paint()..shader = Gradient.linear(Offset(0, -alto), Offset(0, -alto + 46), const [Color(0x55000000), Color(0x00000000)]),
  );
  for (final x in [128.0, 384.0]) {
    p.linea(Offset(x, -258), Offset(x + 16, -258), 3, p.tono(0x2a2622));
    p.caja(x + 10, -278, 14, 22, 0x2a2622, rad: 3);
    p.caja(x + 12, -274, 10, 14, 0xffe0a0, rad: 2);
  }
  p.caja(92, -150, 22, 28, 0x9aa0a6, vert: true, rad: 3);
  p.c.drawCircle(const Offset(103, -138), 5, Paint()..color = p.tono(0xe8ecf0));
  p.letrero('${12 + v * 7}', 236, -222, 11, 0x3a3a48);
  if (v == 4) {
    // Balcón de madera.
    p.caja(150, -232, 210, 10, 0x6a3a22, vert: true);
    for (var x = 154.0; x < 360; x += 9) {
      p.linea(Offset(x, -270), Offset(x, -232), 2, p.tono(0x7a4a2a));
    }
    p.caja(146, -276, 218, 8, 0x6a3a22, vert: true);
  }
  // Un aviso de comercio en algunas.
  if (v == 0) {
    p.caja(170, -272, 150, 30, 0xfafaf4, rad: 3);
    p.letrero('REPUESTOS', 245, -257, 15, 0x3a3a48);
  }
  if (v == 5) {
    p.caja(300, -272, 120, 28, 0xfafaf4, rad: 3);
    p.letrero('BOTICA', 360, -258, 15, 0x2a5a90);
  }
}

// ---------------------------------------------------------------- Comerciales

void _santamaria(Pincel p, double x, double w, double h) {
  p.caja(x, -h, w, h, 0xa8acb0, vert: true, a: 1.2, z: .75);
  for (var y = -h + 4; y < 0; y += 7) {
    p.linea(Offset(x, y), Offset(x + w, y), 1.4, p.tono(0x6a6e74));
  }
  p.caja(x - 4, -h - 10, w + 8, 10, 0x6a6e74);
}

void _comercial(Pincel p, int v) {
  const muros = [0xe07840, 0xe8e4dc, 0xf2c84a, 0xd8d4cc];
  final muro = muros[v];
  final pisos = v == 1 ? 3 : 2;
  final alto = pisos == 3 ? 372.0 : 300.0;
  p.muro(0, -alto, 512, alto, muro);
  // Planta baja: santamarías y una entrada abierta.
  for (var k = 0; k < 3; k++) {
    final x = 20.0 + k * 166;
    if (k == 1) {
      p.caja(x, -100, 140, 100, 0x2a2622, vert: true);
      for (var j = 0; j < 4; j++) {
        p.caja(x + 10 + j * 32, -70 + (j % 2) * 10, 24, 30, [0xe84a3a, 0x3a8ae0, 0xf2c030, 0x48b060][j], rad: 3);
      }
    } else {
      _santamaria(p, x, 140, 100);
    }
  }
  // Aviso grande.
  const avisos = ['COMERCIAL', 'MI CASA', 'BOUTIQUE', 'MINI MARKET'];
  const fondos = [0x2a7a4a, 0x2a8a4a, 0xf4f0e8, 0xd83a6a];
  p.caja(30, -150, 452, 40, fondos[v], rad: 4);
  p.letrero(avisos[v], 256, -130, 24, v == 2 ? 0x2a3a6a : 0xffffff);
  // Pisos de arriba: ventanas con balcón.
  for (var piso = 1; piso < pisos; piso++) {
    final y = -150.0 - piso * 100;
    for (var k = 0; k < 4; k++) {
      final x = 28.0 + k * 122;
      p.caja(x, y + 18, 84, 56, 0x2a3446, vert: true);
      p.c.drawRect(Rect.fromLTWH(x + 6, y + 22, 30, 48), Paint()..color = const Color(0x22ffffff));
      for (var b = 0; b < 9; b++) {
        p.linea(Offset(x - 4 + b * 11.5, y + 58), Offset(x - 4 + b * 11.5, y + 80), 1.8, p.tono(0x3a3a40));
      }
      p.caja(x - 6, y + 78, 96, 6, _osc(muro, .7));
      p.caja(x - 6, y + 56, 96, 3, 0x3a3a40);
    }
  }
  p.cornisa(-6, -alto - 8, 524, _osc(muro, .85), 10);
  // Sombra de la marquesina sobre las santamarías, y afiches pegados.
  p.c.drawRect(const Rect.fromLTWH(0, -110, 512, 40), Paint()..shader = Gradient.linear(const Offset(0, -110), const Offset(0, -70), const [Color(0x66000000), Color(0x00000000)]));
  for (final (x, col, txt) in const [(40.0, 0xf2e040, 'SE ALQUILA'), (378.0, 0xfafaf4, 'OFERTA')]) {
    p.caja(x, -66, 70, 30, col, rad: 2);
    p.letrero(txt, x + 35, -51, 9, 0xd02a20);
  }
  // Aires acondicionados y matas en los balcones de arriba.
  for (var piso = 1; piso < pisos; piso++) {
    final y = -150.0 - piso * 100;
    for (var k = 0; k < 4; k++) {
      final x = 28.0 + k * 122;
      if ((k + piso + v).isEven) {
        p.caja(x + 50, y + 26, 30, 22, 0xe8e8e4, vert: true, rad: 2);
        for (var j = 0; j < 4; j++) {
          p.linea(Offset(x + 53, y + 30 + j * 4.5), Offset(x + 77, y + 30 + j * 4.5), 1, p.tono(0x8a8e96));
        }
      } else {
        p.bola(x + 64, y + 52, 13, 10, 0x3a9a3a);
      }
    }
  }
  // Toldo rayado sobre la entrada.
  for (var k = 0; k < 8; k++) {
    p.poli([Offset(186.0 + k * 18, -108), Offset(204.0 + k * 18, -108), Offset(208.0 + k * 18, -84), Offset(190.0 + k * 18, -84)], k.isEven ? 0xd83a30 : 0xfafaf4);
  }
}

// ---------------------------------------------------------------- Barrio

void _barrio(Pincel p, int v) {
  const muros = [0xecd060, 0x9cc8e8, 0xf0ece0, 0xe8f4f0];
  final muro = muros[v];
  const alto = 250.0;
  p.muro(0, -alto, 512, alto, muro);
  p.caja(0, -34, 512, 34, _osc(muro, .78), vert: true);
  // Techo de zinc.
  p.caja(-8, -alto - 14, 528, 16, 0x9aa0a6, vert: true, a: 1.3, z: .7);
  for (var x = -4.0; x < 520; x += 10) {
    p.linea(Offset(x, -alto - 14), Offset(x, -alto + 2), 1.2, p.tono(0x6a7076));
  }
  if (v == 2) {
    // Segundo piso a medio hacer: bloques rojos.
    p.caja(60, -alto - 120, 380, 106, 0xb8583a, vert: true);
    for (var y = -alto - 120.0; y < -alto - 14; y += 16) {
      p.linea(Offset(60, y), Offset(440, y), 1.4, p.tono(0xe0c8b0));
      for (var x = 60.0 + (y ~/ 16).abs() % 2 * 18; x < 440; x += 36) {
        p.linea(Offset(x, y), Offset(x, y + 16), 1.4, p.tono(0xe0c8b0));
      }
    }
    for (final x in [70.0, 300.0]) {
      p.caja(x + 30, -alto - 96, 70, 54, 0x22262e);
    }
  }
  // Portón de reja, puerta y ventanas con protección.
  p.caja(40, -200, 130, 200, 0x34363c);
  for (var x = 46.0; x < 170; x += 10) {
    p.linea(Offset(x, -196), Offset(x, -4), 2.2, p.tono(v == 0 ? 0xd8b030 : 0x8a9098));
  }
  p.caja(250, -190, 64, 190, [0x3a7a4a, 0x2a4a7a, 0x8a3a2a, 0x2a8a7a][v], vert: true);
  for (final x in [360.0, 440.0]) {
    p.caja(x - 30, -180, 64, 74, 0x2a3040, vert: true);
    for (var k = 0; k < 5; k++) {
      p.linea(Offset(x - 30 + k * 16, -184), Offset(x - 30 + k * 16, -102), 2, p.tono(0xe8e8e8));
    }
    p.linea(Offset(x - 32, -142), Offset(x + 36, -142), 2, p.tono(0xe8e8e8));
  }
  // Tanque de agua azul en el techo y una mata en la puerta.
  final xt = v.isEven ? 380.0 : 90.0;
  p.caja(xt, -alto - 76, 64, 62, 0x2a6ac8, vert: true, a: 1.3, z: .7, rad: 10);
  for (var y = -alto - 66.0; y < -alto - 16; y += 14) {
    p.linea(Offset(xt + 2, y), Offset(xt + 62, y), 1.4, p.tono(0x1a4a98));
  }
  p.caja(xt + 22, -alto - 84, 20, 10, 0x1a4a98, rad: 3);
  p.caja(222, -40, 22, 34, 0xb8583a, vert: true, rad: 3);
  p.bola(233, -48, 18, 14, 0x3a8a2c);
  p.c.drawRect(
    Rect.fromLTWH(0, -alto, 512, 40),
    Paint()..shader = Gradient.linear(Offset(0, -alto), Offset(0, -alto + 40), const [Color(0x55000000), Color(0x00000000)]),
  );
  if (v == 0) {
    // Pared pintada de bodega.
    p.caja(196, -240, 46, 40, 0xd83030, rad: 3);
    p.letrero('BODEGA', 120, -226, 22, 0xc82a2a);
  }
}

// ---------------------------------------------------------------- Naturaleza

void _cerro(Pincel p) {
  final c = p.c;
  // Ladera de tierra roja con monte, como el cerro del malecón.
  final ladera = Path()
    ..moveTo(0, 0)
    ..lineTo(0, -330)
    ..cubicTo(120, -380, 260, -300, 380, -360)
    ..lineTo(512, -340)
    ..lineTo(512, 0)
    ..close();
  p.camino(ladera, 0xa8603a, vert: true, a: 1.1, z: .7);
  c.save();
  c.clipPath(ladera);
  for (var i = 0; i < 40; i++) {
    final x = p.r.nextDouble() * 512, y = -p.r.nextDouble() * 360;
    p.bola(x, y, 10 + p.r.nextDouble() * 14, 6 + p.r.nextDouble() * 8, 0x8a8478);
  }
  for (var i = 0; i < 26; i++) {
    final x = p.r.nextDouble() * 512, y = -40 - p.r.nextDouble() * 330;
    p.copa(x, y, 40 + p.r.nextDouble() * 40, 26 + p.r.nextDouble() * 22, i.isEven ? 0x4a8a34 : 0x3a7a2a, 60);
  }
  c.restore();
  p.caja(0, -16, 512, 16, 0x6a6862, vert: true);
}

void _muroMalecon(Pincel p) {
  // Murito blanco del malecón con su baranda azul.
  p.caja(0, -150, 512, 150, 0xf4f2ec, vert: true, a: 1.15, z: .8);
  p.caja(0, -160, 512, 14, 0xdcdad4, vert: true);
  for (var x = 0.0; x < 512; x += 64) {
    p.caja(x + 4, -384, 10, 230, 0x2a6ab0);
  }
  p.caja(0, -384, 512, 12, 0x2a6ab0, vert: true);
  p.caja(0, -270, 512, 8, 0x2a6ab0, vert: true);
}

void _talud(Pincel p) {
  final c = p.c;
  final b = Rect.fromLTWH(0, -384, 512, 384);
  c.drawRect(b, Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, [p.tono(0x2f6a28), p.tono(0x4a7a30), p.tono(0x7a6038)], const [0, .6, 1]));
  for (var i = 0; i < 30; i++) {
    p.copa(p.r.nextDouble() * 512, -30 - p.r.nextDouble() * 340, 36 + p.r.nextDouble() * 40, 22 + p.r.nextDouble() * 20, [0x3a7a2a, 0x4a8a34, 0x2f6a24][i % 3], 50);
  }
  for (var i = 0; i < 12; i++) {
    p.bola(p.r.nextDouble() * 512, -6 - p.r.nextDouble() * 50, 12 + p.r.nextDouble() * 10, 8, 0x8a7a64);
  }
  // Helechos en el borde.
  for (var x = 4.0; x < 512; x += 16) {
    for (var k = -2; k <= 2; k++) {
      p.linea(Offset(x, 0), Offset(x + k * 8, -30 - (k.abs() == 2 ? 0 : 14)), 2, p.tono(0x5a9a3a));
    }
  }
}

void _baranda(Pincel p) {
  // Baranda metálica de doble onda sobre postes, como en las carreteras de montaña.
  for (var x = 32.0; x < 512; x += 128) {
    p.caja(x - 10, -260, 20, 260, 0x8a9096, a: 1.3, z: .7);
  }
  final b = Rect.fromLTWH(0, -300, 512, 150);
  p.c.drawRect(
    b,
    Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, [p.tono(0xf0f4f8), p.tono(0xa8b0b8), p.tono(0xe8ecf0), p.tono(0x8a9298), p.tono(0xd8dce0)], const [0, .25, .5, .75, 1]),
  );
  p.caja(0, -300, 512, 8, 0x6a7076);
  p.caja(0, -158, 512, 8, 0x5a6066);
  // Reflectivos.
  for (var x = 96.0; x < 512; x += 128) {
    p.c.drawCircle(Offset(x, -226), 9, Paint()..color = const Color(0xffff8a20));
  }
}

void _roca(Pincel p) {
  final c = p.c;
  final b = Rect.fromLTWH(0, -384, 512, 384);
  c.drawRect(b, Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, [p.tono(0x8a7a66), p.tono(0x6a5c4c), p.tono(0x5a4e40)], const [0, .5, 1]));
  // Bloques y grietas.
  for (var i = 0; i < 26; i++) {
    final x = p.r.nextDouble() * 512, y = -p.r.nextDouble() * 384, w = 40 + p.r.nextDouble() * 80;
    p.poli([Offset(x, y), Offset(x + w, y + 6), Offset(x + w * .9, y + w * .6), Offset(x + 6, y + w * .5)], [0x7a6c5a, 0x9a8a74, 0x5e5244][i % 3]);
  }
  for (var i = 0; i < 18; i++) {
    final x = p.r.nextDouble() * 512, y = -p.r.nextDouble() * 384;
    p.linea(Offset(x, y), Offset(x + (p.r.nextDouble() - .5) * 60, y + 40 + p.r.nextDouble() * 50), 2.2, const Color(0x99302820));
  }
  // Monte arriba del talud.
  for (var x = 0.0; x < 540; x += 60) {
    p.copa(x, -370, 50, 26, 0x3a7a2a, 50);
  }
  for (var i = 0; i < 14; i++) {
    p.bola(p.r.nextDouble() * 512, -6 - p.r.nextDouble() * 30, 14 + p.r.nextDouble() * 12, 9, 0x8a7a66);
  }
}

void _cerca(Pincel p) {
  // Cerca de alambre con monte detrás.
  for (var i = 0; i < 14; i++) {
    p.copa(p.r.nextDouble() * 512, -80 - p.r.nextDouble() * 160, 50, 40, [0x4a8a34, 0x5a9a3a][i % 2], 60);
  }
  for (var x = 20.0; x < 512; x += 100) {
    p.caja(x - 5, -140, 10, 140, 0x7a5a3a);
  }
  for (final y in [-120.0, -85.0, -50.0]) {
    p.linea(Offset(0, y), Offset(512, y + 4), 1.4, p.tono(0x8a8a8a));
  }
}

// ---------------------------------------------------------------- El fondo

/// El paisaje lejano: cerros azules y verdes. Mide 2600 × 420, con la base en y = 0.
void dibujarCerrosLejanos(Pincel p) {
  void cerro(double alto, int col, double f, double fase, {bool monte = false}) {
    final o = Path()..moveTo(0, 0);
    for (var x = 0.0; x <= 2600; x += 20) {
      final u = x / 2600 * 2 * pi;
      o.lineTo(x, -alto - sin(u * f + fase) * alto * .35 - sin(u * f * 3 + fase * 2) * alto * .12);
    }
    o
      ..lineTo(2600, 0)
      ..close();
    p.camino(o, col, vert: true, a: 1.05, z: .85);
    if (!monte) return;
    p.c.save();
    p.c.clipPath(o);
    for (var i = 0; i < 160; i++) {
      final x = p.r.nextDouble() * 2600;
      final u = x / 2600 * 2 * pi;
      final y = -alto - sin(u * f + fase) * alto * .35 - sin(u * f * 3 + fase * 2) * alto * .12;
      p.c.drawCircle(Offset(x, y + 10 + p.r.nextDouble() * 120), 10 + p.r.nextDouble() * 14, Paint()..color = p.tono(_osc(col, .8 + p.r.nextDouble() * .4)));
    }
    p.c.restore();
  }

  cerro(300, 0x8aaad0, 2, 0);
  cerro(210, 0x5a8a9a, 3, 1.3);
  cerro(130, 0x3f7a40, 4, 2.1, monte: true);
}

/// Nubes del cielo de Carúpano: 2600 × 300, con la base en y = 0.
void dibujarNubesCarupano(Pincel p) {
  for (var i = 0; i < 14; i++) {
    final x = 100 + i * 185.0 + p.r.nextDouble() * 60, y = -60 - p.r.nextDouble() * 180, s = .6 + p.r.nextDouble() * .8;
    for (var k = 0; k < 7; k++) {
      final dx = (k - 3) * 34 * s, dy = -sin(k / 6 * pi) * 30 * s;
      p.c.drawOval(
        Rect.fromCenter(center: Offset(x + dx, y + dy), width: 90 * s, height: 60 * s),
        Paint()..shader = Gradient.linear(Offset(0, y + dy - 30 * s), Offset(0, y + dy + 30 * s), const [Color(0xffffffff), Color(0xffd8e4f0)]),
      );
    }
  }
}
