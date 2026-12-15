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
  1350, 1350, 1350, 1350, // comerciales: casas viejas con local abajo (una sola de dos pisos)
  1150, 1150, 1150, 1150, // barrio
  2600, 300, // cerro y muro del malecón
  1800, 260, 3200, 900, // talud, baranda, roca y cerca de monte
];

/// Lo que sobresale de cada fachada hacia la calle (para que las casas no se vean planas): a qué
/// altura del mundo, cuánto sale, cuánto baja hacia afuera, y el color de arriba y del borde.
/// Altura 0 = nada (cerro, muro, baranda…).
const aleroFachada = <(double, double, double, int, int)>[
  (1095, 90, 0, 0xc8a070, 0x9a7048), // coloniales: pretil, tejado, pretil, tejado, tejado, pretil
  (1045, 230, 70, 0x9a5a3a, 0x5a3424),
  (1095, 90, 0, 0xd8d4c8, 0x5a7090),
  (1045, 230, 70, 0x8e5236, 0x4e2e20),
  (1095, 230, 70, 0x9a5a3a, 0x5a3424),
  (1045, 90, 0, 0xd4c488, 0x4a6a88),
  (700, 200, 0, 0xa8a49c, 0x5a6a5a), // comerciales: alero de zinc sobre las santamarías
  (700, 200, 0, 0xa8a49c, 0x7a5a4a),
  (700, 200, 0, 0xa09c94, 0x6a6a70),
  (700, 200, 0, 0xa8a49c, 0x8a5a5a),
  (800, 190, 50, 0x8a8e90, 0x5a5e62), // barrio: láminas de zinc oxidadas
  (800, 190, 50, 0x8a7e72, 0x5a5048),
  (800, 190, 50, 0x8a8e90, 0x5a5e62),
  (800, 190, 50, 0x968a7c, 0x5e544a),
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
  // Pintura vieja, desteñida por el sol y la sal: nada recién pintado.
  const muros = [0xdccfb4, 0xcfaea0, 0xdedad0, 0xa9bfa6, 0xd6cdb8, 0xd8c588];
  const marcos = [0xb88a5a, 0xd8d4c8, 0x5a7090, 0xd4d0c2, 0xb8ac94, 0x4a6a88];
  const maderas = [0x6a4a34, 0x5e3a2a, 0x54362a, 0x4e3e32, 0x5e4630, 0x6a4030];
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
  _vejez(p, alto, v);
}

/// Los años encima: la pintura lavada por el sol, desconchones que dejan ver el friso y los
/// bloques, chorreados de lluvia desde arriba, humedad verdosa abajo y alguna grieta.
void _vejez(Pincel p, double alto, int v) {
  final c = p.c, r = Random(40 + v);
  final pared = Rect.fromLTWH(0, -alto, 512, alto);
  c.save();
  c.clipRect(pared);
  // Todo un poco lavado y amarillento.
  c.drawRect(pared, Paint()..color = const Color(0x22a89880));
  // Chorreados oscuros que bajan desde el techo.
  for (var i = 0; i < 9; i++) {
    final x = r.nextDouble() * 512, w = 6 + r.nextDouble() * 18, h = alto * (.15 + r.nextDouble() * .45);
    c.drawRect(
      Rect.fromLTWH(x, -alto, w, h),
      Paint()..shader = Gradient.linear(Offset(0, -alto), Offset(0, -alto + h), const [Color(0x40302418), Color(0x00302418)]),
    );
  }
  // Desconchones: se cae la pintura y asoma el friso gris (y a veces los bloques).
  for (var i = 0; i < 5; i++) {
    final cx = 20 + r.nextDouble() * 472, cy = -alto + 30 + r.nextDouble() * (alto - 90);
    final w = 26 + r.nextDouble() * 46, h = 14 + r.nextDouble() * 26;
    final mancha = Path();
    for (var k = 0; k < 9; k++) {
      final a = k / 9 * 2 * pi, f = .7 + r.nextDouble() * .5;
      final o = Offset(cx + cos(a) * w / 2 * f, cy + sin(a) * h / 2 * f);
      k == 0 ? mancha.moveTo(o.dx, o.dy) : mancha.lineTo(o.dx, o.dy);
    }
    mancha.close();
    c.drawPath(mancha, Paint()..color = const Color(0xffb0a898));
    if (i.isEven) {
      c.save();
      c.clipPath(mancha);
      for (var y = cy - h; y < cy + h; y += 9) {
        for (var x = cx - w + (y ~/ 9).abs() % 2 * 9; x < cx + w; x += 18) {
          c.drawRect(Rect.fromLTWH(x, y, 16, 7), Paint()..color = const Color(0xffa8604a));
        }
      }
      c.restore();
    }
    c.drawPath(
      mancha,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0x66403428),
    );
  }
  // Humedad abajo, con el borde de arriba disparejo.
  final humedad = Path()..moveTo(0, 0);
  for (var x = 0.0; x <= 512; x += 32) {
    humedad.lineTo(x, -40 - r.nextDouble() * 34);
  }
  humedad
    ..lineTo(512, 0)
    ..close();
  c.drawPath(humedad, Paint()..shader = Gradient.linear(const Offset(0, -74), Offset.zero, const [Color(0x10404a30), Color(0x60384030)]));
  // Una o dos grietas.
  for (var i = 0; i < 2; i++) {
    var o = Offset(40 + r.nextDouble() * 430, -alto + 10 + r.nextDouble() * 40);
    final grieta = Path()..moveTo(o.dx, o.dy);
    for (var k = 0; k < 6; k++) {
      o += Offset((r.nextDouble() - .5) * 22, 12 + r.nextDouble() * 14);
      grieta.lineTo(o.dx, o.dy);
    }
    c.drawPath(
      grieta,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = const Color(0x8a2a2018),
    );
  }
  c.restore();
}

// ---------------------------------------------------------------- Comerciales

void _santamaria(Pincel p, double x, double w, double h) {
  p.caja(x, -h, w, h, 0xa8acb0, vert: true, a: 1.2, z: .75);
  for (var y = -h + 4; y < 0; y += 7) {
    p.linea(Offset(x, y), Offset(x + w, y), 1.4, p.tono(0x6a6e74));
  }
  p.caja(x - 4, -h - 10, w + 8, 10, 0x6a6e74);
}

/// Casa vieja con el local abajo: santamarías, un aviso pintado a mano y el alero de zinc. Solo
/// la [v] = 1 tiene un segundo piso (en Carúpano casi no hay edificios altos).
void _comercial(Pincel p, int v) {
  const muros = [0xc89a76, 0xd6d0c4, 0xd8c07a, 0xc4bfb4];
  final muro = muros[v];
  final pisos = v == 1 ? 2 : 1;
  final alto = pisos == 2 ? 360.0 : 250.0;
  p.muro(0, -alto, 512, alto, muro);
  // Planta baja: santamarías (una abierta, con la mercancía).
  for (var k = 0; k < 3; k++) {
    final x = 16.0 + k * 168;
    if (k == 1) {
      p.caja(x, -170, 150, 170, 0x2a2622, vert: true);
      // La santamaría enrollada arriba.
      p.caja(x - 4, -178, 158, 14, 0x8a8e92, vert: true, rad: 5);
      for (var j = 0; j < 4; j++) {
        p.caja(x + 12 + j * 34, -66 + (j % 2) * 10, 26, 30, [0xc84a3a, 0x3a7ac0, 0xd8b030, 0x48985a][j], rad: 3);
      }
      p.caja(x + 8, -36, 134, 8, 0x6a4a34);
    } else {
      _santamaria(p, x, 150, 170);
      // Óxido en la lámina y algo escrito.
      p.c.drawRect(Rect.fromLTWH(x, -60, 150, 60), Paint()..shader = Gradient.linear(const Offset(0, -60), Offset.zero, const [Color(0x008a4a20), Color(0x558a4a20)]));
      if ((k + v).isEven) p.letrero(['NO ESTACIONAR', 'SE VENDE', 'J+M', 'CERRADO'][v], x + 75, -100, 11, 0x2a2a30);
    }
  }
  // Aviso pintado sobre la pared (ya medio borrado).
  const avisos = ['ABASTO EL CARMEN', 'FERRETERÍA', 'VARIEDADES', 'FARMACIA'];
  const letras = [0x2a5a3a, 0x8a2a20, 0x2a3a6a, 0x2a6a4a];
  p.caja(40, -232, 432, 40, _osc(muro, 1.06), rad: 2);
  p.letrero(avisos[v], 256, -212, 22, letras[v]);
  p.c.drawRect(const Rect.fromLTWH(40, -232, 432, 40), Paint()..color = const Color(0x30d8d0c0));
  if (pisos == 2) {
    // Segundo piso: ventanas con su balconcito de hierro y un aire acondicionado viejo.
    for (var k = 0; k < 3; k++) {
      final x = 50.0 + k * 160;
      p.caja(x, -338, 90, 76, 0x2a3040, vert: true);
      p.caja(x + 4, -334, 38, 68, 0x6a5a48, vert: true);
      for (var b = 0; b < 9; b++) {
        p.linea(Offset(x - 6 + b * 12.5, -284), Offset(x - 6 + b * 12.5, -258), 1.8, p.tono(0x3a3a40));
      }
      p.caja(x - 8, -260, 106, 6, _osc(muro, .7));
    }
    p.caja(384, -334, 34, 24, 0xc8c4b8, vert: true, rad: 2);
    p.cornisa(-6, -alto - 8, 524, _osc(muro, .85), 10);
  } else {
    // Pretil sencillo arriba.
    p.caja(0, -alto - 24, 512, 24, muro, vert: true);
    p.cornisa(-6, -alto - 30, 524, _osc(muro, .85), 8);
  }
  // Sombra del alero sobre las santamarías.
  p.c.drawRect(const Rect.fromLTWH(0, -190, 512, 40), Paint()..shader = Gradient.linear(const Offset(0, -190), const Offset(0, -150), const [Color(0x66000000), Color(0x00000000)]));
  // El medidor de luz y su cable.
  p.caja(470, -150, 20, 26, 0x8a9096, vert: true, rad: 3);
  p.linea(const Offset(480, -150), Offset(500, -alto + 10), 1.6, p.tono(0x1a1a1e));
  _vejez(p, alto, v + 6);
}

// ---------------------------------------------------------------- Barrio

void _barrio(Pincel p, int v) {
  const muros = [0xd2c07c, 0xa4b8c6, 0xd8d2c4, 0xc6d0c8];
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
  _vejez(p, alto, v + 10);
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
