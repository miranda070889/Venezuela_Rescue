import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';
import 'arte_personajes.dart' show Pincelito;

/// El mundo 5: el vuelo de Maiquetía al Amazonas. Paisajes, avioneta, guacamayas y el águila arpía.
/// Dibujos originales. Suelo en y = 0, hacia arriba negativo.

Color _k(int v, [double a = 1]) => Color(0xff000000 | v).withValues(alpha: a);

void _forma(Pincel p, List<Offset> o, Color arriba, Color abajo) {
  final f = Path()..addPolygon(o, true);
  final b = f.getBounds();
  p.c.drawPath(f, Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, [arriba, abajo]));
}

/// Perfil que se repite cada [ancho]: sirve para cerros que empalman con la pieza siguiente.
List<Offset> _perfil(double ancho, double Function(double u) alto, {double paso = 12}) => [
  Offset(0, 4),
  for (var x = 0.0; x <= ancho; x += paso) Offset(x, -alto(x / ancho * 2 * pi)),
  Offset(ancho, 4),
];

/// Nube blanca y esponjosa, de base plana en [y] (la base) y [w] de ancho.
void nube(Canvas c, double x, double y, double w, double h, {int semilla = 1, double a = 1, Color sombra = const Color(0xffc4d2e4)}) {
  final r = Random(semilla);
  final forma = Path();
  final n = max(6, (w / (h * 1.1)).ceil());
  for (var i = 0; i < n; i++) {
    final u = i / (n - 1), rad = h * (.42 + .58 * sin(pi * (.1 + .8 * u))) * (.8 + .35 * r.nextDouble());
    forma.addOval(Rect.fromCircle(center: Offset(x - w / 2 + rad * .8 + (w - rad * 1.6) * u, y - rad * .55 - r.nextDouble() * h * .15), radius: rad));
  }
  c.save();
  c.clipRect(Rect.fromLTRB(x - w, y - h * 3, x + w, y));
  c.drawPath(
    forma,
    Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5)
      ..shader = Gradient.linear(Offset(x, y - h * 1.6), Offset(x, y), [Color.fromRGBO(255, 255, 255, a), Color.fromRGBO(255, 255, 255, a), sombra.withValues(alpha: a)], const [0, .45, 1]),
  );
  // Brillos de las motas de arriba.
  for (var i = 0; i < 4; i++) {
    final o = Offset(x - w * .3 + r.nextDouble() * w * .5, y - h * (.9 + r.nextDouble() * .4));
    c.drawCircle(o, h * .35, Paint()
      ..color = Color.fromRGBO(255, 255, 255, .35 * a)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * .15));
  }
  c.restore();
}

/// Neblina suave: óvalos blancos borrosos.
void neblina(Canvas c, double x, double y, double w, double h, {double a = .6, int semilla = 1}) {
  final r = Random(semilla);
  for (var i = 0; i < 6; i++) {
    final o = Offset(x + (r.nextDouble() - .5) * w * .7, y - r.nextDouble() * h * .5);
    c.drawOval(Rect.fromCenter(center: o, width: w * (.35 + r.nextDouble() * .3), height: h * (.6 + r.nextDouble() * .4)), Paint()
      ..color = Color.fromRGBO(255, 255, 255, a * (.4 + r.nextDouble() * .4))
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * .3));
  }
}

/// Bruma que sube desde el pie de una pieza: la funde con el cielo.
void _bruma(Pincel p, Rect r, Color k) =>
    p.c.drawRect(r, Paint()..shader = Gradient.linear(r.bottomCenter, r.topCenter, [k, k.withValues(alpha: 0)]));

/// Bordes de la pieza que se desvanecen, para que no se note dónde termina.
void _desvanecer(Pincel p, double ancho, double alto, [double borde = 160]) {
  for (final (x, d) in [(0.0, 1.0), (ancho, -1.0)]) {
    p.c.drawRect(
      Rect.fromLTRB(min(x, x + borde * d), -alto - 10, max(x, x + borde * d), 20),
      Paint()
        ..blendMode = BlendMode.dstOut
        ..shader = Gradient.linear(Offset(x, 0), Offset(x + borde * d, 0), const [Color(0xff000000), Color(0x00000000)]),
    );
  }
}

/// Copas de selva vistas desde arriba: muchas bolitas verdes con luz arriba a la izquierda.
void _copitas(Pincel p, Rect r, int n, {int col = 0x3f7c38, double tam = 14, double Function(Offset)? dentro}) {
  for (var i = 0; i < n; i++) {
    final o = Offset(r.left + p.r.nextDouble() * r.width, r.top + p.r.nextDouble() * r.height);
    if (dentro != null && dentro(o) <= 0) continue;
    final s = tam * (.55 + p.r.nextDouble() * .6) * (.55 + .45 * (o.dy - r.top) / max(1, r.height));
    final f = .7 + p.r.nextDouble() * .5;
    p.c.drawOval(Rect.fromCenter(center: o + Offset(s * .15, s * .2), width: s * 2.1, height: s * 1.5), Paint()..color = p.tono(col, .42 * f));
    p.c.drawOval(Rect.fromCenter(center: o, width: s * 2, height: s * 1.4), Paint()..color = p.tono(col, f));
    p.c.drawOval(Rect.fromCenter(center: o - Offset(s * .35, s * .3), width: s * .9, height: s * .6), Paint()..color = p.tono(col, f * 1.35).withValues(alpha: .7));
  }
}

/// Palma de moriche: abanicos redondos en lo alto de un tallo recto.
void moriche(Pincel p, double x, double h, [double s = 1]) {
  p.rama(Offset(x, 2), Offset(x + 6 * s, -h), 6 * s, 4.5 * s, 0x8a7458);
  for (var y = -12.0; y > -h + 10; y -= 14 * s) {
    p.linea(Offset(x - 5 * s, y), Offset(x + 6 * s, y - 2), 1.2, const Color(0x33201008));
  }
  final o = Offset(x + 6 * s, -h);
  for (var k = 0; k < 11; k++) {
    final a = -pi + k * pi / 10 + (p.r.nextDouble() - .5) * .2, l = (34 + p.r.nextDouble() * 10) * s;
    final punta = o + Offset(cos(a) * l, sin(a) * l * .8 + (k == 0 || k == 10 ? 14 * s : 0));
    p.linea(o, punta, 2 * s, p.tono(0x6a7c3a));
    // El abanico: hojitas que salen de la punta del peciolo.
    for (var q = -3; q <= 3; q++) {
      final b = a + q * .13;
      p.linea(punta, punta + Offset(cos(b), sin(b) * .9 + .25) * 16 * s, 2.2 * s, p.tono(0x5c8a34, .8 + (q + 3) * .07));
    }
  }
  p.bola(o.dx, o.dy + 6 * s, 7 * s, 6 * s, 0x8a4a24);
}

// ---------------- Lejanías (se repiten cada 1600)

/// El Ávila detrás del aeropuerto: montaña grande, verde azulada, con nubes en la cresta.
void avila(Pincel p) {
  final c = p.c;
  _forma(p, _perfil(1600, (u) => 250 + 40 * sin(u + .8) + 22 * sin(u * 3 + 1) + 8 * sin(u * 9)), const Color(0xff86aac4), const Color(0xffa8c4d0));
  _forma(p, _perfil(1600, (u) => 205 + 46 * sin(u * 2 + 2.4) + 14 * sin(u * 5) + 6 * sin(u * 13 + 1)), const Color(0xff5c9478), const Color(0xff86b08c));
  // Quebradas: líneas oscuras que bajan de la cresta.
  for (var i = 0; i < 40; i++) {
    final x = 20 + i * 40.0 + p.r.nextDouble() * 20, u = x / 1600 * 2 * pi;
    final y0 = -(205 + 46 * sin(u * 2 + 2.4) + 14 * sin(u * 5) + 6 * sin(u * 13 + 1)) + 14;
    c.drawPath(
      Path()
        ..moveTo(x, y0)
        ..quadraticBezierTo(x + 14, y0 + 60, x + 4, y0 + 130),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0x22183c28),
    );
  }
  _forma(p, _perfil(1600, (u) => 120 + 30 * sin(u * 3 + 4) + 12 * sin(u * 7)), const Color(0xff4a845a), const Color(0xff6a9c6c));
  for (var i = 0; i < 380; i++) {
    final x = p.r.nextDouble() * 1600, u = x / 1600 * 2 * pi, tope = 120 + 30 * sin(u * 3 + 4) + 12 * sin(u * 7);
    final y = -p.r.nextDouble() * tope * .9;
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 16, height: 10), Paint()..color = p.r.nextBool() ? const Color(0x2a1c4c28) : const Color(0x2aa8d090));
  }
  // Nubes que se pegan a la cresta.
  for (var i = 0; i < 6; i++) {
    final x = 120 + i * 270.0, u = x / 1600 * 2 * pi;
    nube(c, x, -(250 + 40 * sin(u + .8)) + 46, 300, 38, semilla: i + 3, a: .6);
  }
  // La costa: casitas blancas al pie del cerro.
  for (var i = 0; i < 70; i++) {
    final x = 10 + i * 22.6 + p.r.nextDouble() * 6, h = 8 + p.r.nextDouble() * 16;
    c.drawRect(Rect.fromLTWH(x, -h, 14, h), Paint()..color = _k(p.r.nextBool() ? 0xe8e2d4 : 0xd4c8b8));
    c.drawRect(Rect.fromLTWH(x - 1, -h - 3, 16, 4), Paint()..color = _k(0xb85a3c));
  }
}

/// Tepuyes lejanos, azulados por la distancia, sobre la sabana.
void tepuyes(Pincel p) {
  final c = p.c;
  _forma(p, _perfil(1600, (u) => 60 + 14 * sin(u * 2 + 1) + 6 * sin(u * 7)), const Color(0xffa8b8c8), const Color(0xffc8d2c0));
  void mesa(double x0, double x1, double alto, double talud, Color k) {
    final o = <Offset>[Offset(x0 - talud, 0), Offset(x0 - talud * .4, -alto * .35), Offset(x0, -alto * .62)];
    for (var x = x0; x <= x1; x += 18) {
      o.add(Offset(x, -alto - (sin(x * .05) + sin(x * .013)) * 3));
    }
    o.addAll([Offset(x1, -alto * .62), Offset(x1 + talud * .4, -alto * .35), Offset(x1 + talud, 0)]);
    _forma(p, o, k, Color.lerp(k, const Color(0xffc8d4d8), .6)!);
    // Paredes verticales con vetas.
    for (var x = x0 + 6; x < x1 - 6; x += 9 + p.r.nextDouble() * 10) {
      c.drawLine(Offset(x, -alto + 6), Offset(x + (p.r.nextDouble() - .5) * 4, -alto * (.62 + p.r.nextDouble() * .2)), Paint()
        ..strokeWidth = 2
        ..color = const Color(0x16000020));
    }
  }

  mesa(90, 420, 230, 70, const Color(0xff8e9cc4));
  mesa(560, 700, 175, 50, const Color(0xff9ca8cc));
  mesa(830, 1180, 262, 80, const Color(0xff8494be));
  mesa(1290, 1470, 200, 60, const Color(0xff9aa6ca));
  for (var i = 0; i < 5; i++) {
    nube(c, 160 + i * 330.0, -120 - (i * 37 % 60), 220, 24, semilla: 20 + i, a: .45);
  }
  _bruma(p, const Rect.fromLTWH(0, -90, 1600, 94), const Color(0xaad8e4c8));
}

/// Selva sin fin hasta el horizonte, para el Amazonas.
void selvaLejana(Pincel p) {
  _forma(p, _perfil(1600, (u) => 150 + 24 * sin(u * 2) + 10 * sin(u * 5 + 1)), const Color(0xff7aa69a), const Color(0xff8cb49a));
  _forma(p, _perfil(1600, (u) => 92 + 16 * sin(u * 3 + 2) + 6 * sin(u * 9)), const Color(0xff4c8a5c), const Color(0xff3c7448));
  _copitas(p, const Rect.fromLTWH(0, -100, 1600, 100), 900, col: 0x3c7a3c, tam: 7, dentro: (o) {
    final u = o.dx / 1600 * 2 * pi;
    return o.dy + 92 + 16 * sin(u * 3 + 2) + 6 * sin(u * 9) - 4;
  });
  _bruma(p, const Rect.fromLTWH(0, -170, 1600, 120), const Color(0x00ffffff));
}

// ---------------- Lugares

/// El aeropuerto de Maiquetía: hangares de techo verde, la torre de oficinas y la terminal de vidrio.
void maiquetia(Pincel p) {
  final c = p.c;
  // Plataforma de concreto.
  p.caja(0, -16, 1700, 18, 0xb4b6b4, vert: true);
  // Hangares y la terminal vieja, de techos verdes.
  for (final (x, w, h) in const [(30.0, 280.0, 92.0), (300.0, 240.0, 118.0)]) {
    p.muro(x, -h, w, h - 14, 0xe4ded2);
    for (var k = 0; k < (w - 30) / 26; k++) {
      p.caja(x + 16 + k * 26, -h + 22, 16, 26, 0x384858, vert: true, a: 1.4, z: .8);
    }
    p.caja(x + 8, -36, w - 16, 18, 0x9aa0a4);
    p.poli([Offset(x - 10, -h), Offset(x + 18, -h - 26), Offset(x + w - 18, -h - 26), Offset(x + w + 10, -h)], 0x4f9c5a, vert: true, a: 1.25, z: .8);
    c.drawLine(Offset(x - 10, -h), Offset(x + w + 10, -h), Paint()
      ..strokeWidth = 3
      ..color = p.tono(0x2e6a3a));
  }
  // La torre de oficinas: franjas de concreto y de vidrio oscuro.
  const tx = 560.0, tw = 300.0, th = 360.0;
  p.muro(tx, -th, tw, th - 14, 0xe2ded6);
  for (var y = -th + 34; y < -60; y += 42) {
    p.caja(tx + 8, y, tw - 16, 18, 0x2a323e, vert: true, a: 1.5, z: .8);
    for (var x = tx + 14; x < tx + tw - 20; x += 22) {
      c.drawLine(Offset(x, y + 2), Offset(x, y + 16), Paint()
        ..strokeWidth = 1.4
        ..color = const Color(0x55a8b8c8));
    }
    c.drawRect(Rect.fromLTWH(tx + 8, y + 2, tw - 16, 4), Paint()..color = const Color(0x2290b8ff));
  }
  // Planta baja con columnas.
  p.caja(tx - 10, -58, tw + 20, 10, 0xcac4b8);
  for (var x = tx + 6; x < tx + tw; x += 36) {
    p.caja(x, -48, 10, 34, 0xd8d2c6);
  }
  p.caja(tx + 4, -46, tw - 8, 30, 0x3a4450, vert: true);
  // Casetas en la azotea y la torre de control.
  p.caja(tx + 30, -th - 26, 90, 26, 0xd0cac0);
  p.caja(tx + 190, -th - 40, 64, 40, 0xd0cac0);
  p.caja(tx + 196, -th - 92, 52, 52, 0xc8c2b6);
  p.poli([Offset(tx + 182, -th - 96), Offset(tx + 262, -th - 96), Offset(tx + 252, -th - 128), Offset(tx + 192, -th - 128)], 0x2c3a48, vert: true, a: 1.6, z: .9);
  for (var x = tx + 198.0; x < tx + 250; x += 12) {
    c.drawLine(Offset(x, -th - 124), Offset(x - 1, -th - 100), Paint()
      ..strokeWidth = 2
      ..color = const Color(0x66d8f0ff));
  }
  p.caja(tx + 186, -th - 134, 72, 8, 0xe8e4dc);
  p.linea(Offset(tx + 222, -th - 134), Offset(tx + 222, -th - 178), 3, p.tono(0x8a8e94));
  c.drawCircle(Offset(tx + 222, -th - 180), 4, Paint()..color = const Color(0xffff4030));
  // Bandera de Venezuela en la azotea.
  p.linea(Offset(tx + 60, -th - 26), Offset(tx + 60, -th - 110), 2.4, p.tono(0xd8d8dc));
  for (final (k, col) in const [(0, 0xffd21f), (1, 0x1f3fa8), (2, 0xd8202c)]) {
    c.drawRect(Rect.fromLTWH(tx + 61, -th - 108 + k * 10.0, 46, 10), Paint()..color = _k(col));
  }
  for (var k = 0; k < 8; k++) {
    final a = pi * (.15 + .7 * k / 7);
    c.drawCircle(Offset(tx + 84 - cos(a) * 9, -th - 95 - sin(a) * 4), 1.2, Paint()..color = const Color(0xffffffff));
  }
  p.letrero('MAIQUETÍA', tx + tw / 2, -th + 12, 26, 0x1f5fb0);
  // Terminal nueva: techo curvo y fachada de vidrio.
  const nx = 900.0, nw = 760.0;
  final techo = Path()
    ..moveTo(nx, -60)
    ..quadraticBezierTo(nx + 20, -190, nx + 180, -196)
    ..lineTo(nx + nw - 60, -180)
    ..quadraticBezierTo(nx + nw, -170, nx + nw, -60)
    ..close();
  c.drawPath(techo, Paint()..shader = Gradient.linear(Offset(nx, -196), Offset(nx + 200, -40), [p.tono(0x8ab8d8, 1.25), p.tono(0x4a7ca4), p.tono(0x2c5a7c)], const [0, .5, 1]));
  c.save();
  c.clipPath(techo);
  for (var x = nx + 10; x < nx + nw; x += 34) {
    c.drawLine(Offset(x, -200), Offset(x - 8, -50), Paint()
      ..strokeWidth = 2.4
      ..color = const Color(0x99f0f4f8));
  }
  for (var y = -180.0; y < -60; y += 30) {
    c.drawLine(Offset(nx, y), Offset(nx + nw, y + 6), Paint()
      ..strokeWidth = 1.6
      ..color = const Color(0x66f0f4f8));
  }
  c.drawPath(
    Path()..addPolygon([Offset(nx + 60, -200), Offset(nx + 200, -200), Offset(nx + 120, -40), Offset(nx - 20, -40)], true),
    Paint()..color = const Color(0x22ffffff),
  );
  c.restore();
  c.drawPath(techo, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 5
    ..color = p.tono(0xf0f0f0));
  p.caja(nx - 6, -62, nw + 12, 46, 0xe8e8e6);
  for (var x = nx + 10; x < nx + nw - 20; x += 40) {
    p.caja(x, -54, 26, 30, 0x40586c, vert: true);
  }
  // Puentes de abordaje y aviones estacionados (sin marcas de ninguna aerolínea).
  for (final (x, col) in const [(1020.0, 0x1f5fb0), (1340.0, 0xd8202c)]) {
    p.poli([Offset(x, -78), Offset(x + 120, -44), Offset(x + 120, -30), Offset(x, -62)], 0xb8bcc0, vert: true);
    p.caja(x + 112, -36, 14, 36, 0x8a8e94);
    _avionGrande(p, x + 110, -14, col);
  }
  // Palmeras y matas en la entrada.
  for (final x in [520.0, 880.0, 1660.0]) {
    p.palma(x, 210, .62);
  }
  for (var x = 40.0; x < 1680; x += 90 + p.r.nextDouble() * 60) {
    if (x > 1000 && x < 1640) continue;
    p.arbusto(x, -14, 18);
  }
  _desvanecer(p, 1700, 470, 90);
}

/// Avión de pasajeros visto de lado, mirando a la izquierda (genérico).
void _avionGrande(Pincel p, double x, double y, int col) {
  final c = p.c;
  final cuerpo = Path()
    ..moveTo(x - 10, y - 38)
    ..quadraticBezierTo(x - 30, y - 37, x - 34, y - 24)
    ..quadraticBezierTo(x - 28, y - 12, x, y - 12)
    ..lineTo(x + 230, y - 14)
    ..lineTo(x + 272, y - 40)
    ..lineTo(x + 250, y - 42)
    ..close();
  c.drawPath(cuerpo, Paint()..shader = Gradient.linear(Offset(x, y - 42), Offset(x, y - 12), [p.tono(0xffffff, 1.1), p.tono(0xd8dce0), p.tono(0xa8b0b8)], const [0, .6, 1]));
  // Cola y franja con el color de la casa.
  p.poli([Offset(x + 236, y - 40), Offset(x + 262, y - 92), Offset(x + 284, y - 92), Offset(x + 272, y - 40)], col, vert: true);
  c.drawRect(Rect.fromLTWH(x - 20, y - 24, 250, 4), Paint()..color = p.tono(col));
  for (var k = 0; k < 22; k++) {
    c.drawCircle(Offset(x + 16 + k * 9.5, y - 30), 1.8, Paint()..color = const Color(0xff2c3a48));
  }
  p.poli([Offset(x - 24, y - 32), Offset(x - 14, y - 34), Offset(x - 14, y - 28), Offset(x - 27, y - 27)], 0x2c3a48);
  // Ala, motor y ruedas.
  p.poli([Offset(x + 90, y - 18), Offset(x + 150, y - 18), Offset(x + 190, y - 6), Offset(x + 160, y - 6)], 0xb8c0c8);
  p.caja(x + 104, y - 14, 46, 14, 0x9aa2ac, rad: 6);
  c.drawOval(Rect.fromLTWH(x + 100, y - 14, 10, 14), Paint()..color = const Color(0xff303840));
  for (final dx in [20.0, 150.0, 170.0]) {
    c.drawCircle(Offset(x + dx, y - 4), 5, Paint()..color = const Color(0xff202428));
  }
}

/// La Gran Sabana: lomas doradas, morichales junto a un caño y un tepuy al fondo.
/// [b] cambia la forma para que dos seguidas no se vean iguales.
void sabana(Pincel p, {bool b = false}) {
  final c = p.c;
  final f = b ? 1.7 : 0.0;
  // Tepuy a media distancia.
  final tx = b ? 260.0 : 1020.0, tw = b ? 330.0 : 420.0, th = b ? 250.0 : 285.0;
  final mesa = <Offset>[Offset(tx - 90, -60), Offset(tx - 30, -th * .55), Offset(tx, -th + 10)];
  for (var x = tx; x <= tx + tw; x += 15) {
    mesa.add(Offset(x, -th - sin(x * .04 + f) * 4 - (x - tx) / tw * 8));
  }
  mesa.addAll([Offset(tx + tw, -th * .7), Offset(tx + tw + 40, -th * .45), Offset(tx + tw + 110, -60)]);
  _forma(p, mesa, const Color(0xff9a8aa8), const Color(0xffb4b4b0));
  for (var x = tx + 4; x < tx + tw - 4; x += 8 + p.r.nextDouble() * 9) {
    c.drawLine(Offset(x, -th + 8), Offset(x + 2, -th * (.5 + p.r.nextDouble() * .2)), Paint()
      ..strokeWidth = 2.2
      ..color = p.r.nextBool() ? const Color(0x22301828) : const Color(0x22fff0e0));
  }
  nube(c, tx + tw * .5, -th * .36, tw * .95, 30, semilla: 7 + f.round(), a: .8);
  // Lomas: tres capas.
  _forma(p, _perfil(1600, (u) => 128 + 26 * sin(u * 2 + f) + 12 * sin(u * 5 + 1)), const Color(0xffb8c070), const Color(0xffa0ac5c));
  _forma(p, _perfil(1600, (u) => 86 + 22 * sin(u * 3 + 2 + f) + 8 * sin(u * 7)), const Color(0xffc4b858), const Color(0xff9aa048));
  _forma(p, _perfil(1600, (u) => 42 + 12 * sin(u * 4 + f) + 5 * sin(u * 11 + 2)), const Color(0xffa8a440), const Color(0xff7c8434));
  // Pajonal: rayitas de paja.
  for (var i = 0; i < 900; i++) {
    final x = p.r.nextDouble() * 1600, u = x / 1600 * 2 * pi, tope = 128 + 26 * sin(u * 2 + f);
    final y = -p.r.nextDouble() * tope;
    c.drawLine(Offset(x, y), Offset(x + 2, y - 6), Paint()
      ..strokeWidth = 1.2
      ..color = p.r.nextBool() ? const Color(0x30f8f0b0) : const Color(0x305a5420));
  }
  // Caño con su morichal.
  final cano = Path()..moveTo(-10, -40);
  for (var x = 0.0; x <= 1610; x += 40) {
    cano.lineTo(x, -40 - sin(x * .006 + f) * 16 - sin(x * .02) * 4);
  }
  c.drawPath(cano, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 7
    ..color = const Color(0xff7c5a3c));
  c.drawPath(cano.shift(const Offset(0, -2)), Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = const Color(0x88d8ecf4));
  for (var x = 30.0; x < 1580; x += 26 + p.r.nextDouble() * 50) {
    if ((x ~/ 300).isOdd == b) continue;
    final y = -40 - sin(x * .006 + f) * 16 - sin(x * .02) * 4;
    c.save();
    c.translate(0, y);
    moriche(p, x, 70 + p.r.nextDouble() * 46, .62 + p.r.nextDouble() * .2);
    c.restore();
  }
  // Rocas de arenisca sueltas.
  for (var k = 0; k < 5; k++) {
    final x = 100 + k * 330.0 + p.r.nextDouble() * 120;
    p.poli([Offset(x, -6), Offset(x + 6, -28), Offset(x + 30, -34), Offset(x + 44, -12), Offset(x + 40, -2)], 0x8a7a68, vert: true, a: 1.3, z: .7);
  }
}

/// Canaima: la laguna rosada, los saltos que caen en cortinas, palmeras, curiaras y tepuyes detrás.
/// Las cortinas de agua están en [caidasCanaima] para animarlas: (izquierda, derecha, arriba, abajo).
const caidasCanaima = [(300.0, 500.0, -176.0, -78.0), (590.0, 790.0, -184.0, -78.0), (880.0, 1060.0, -180.0, -78.0), (1150.0, 1280.0, -172.0, -78.0)];

void canaima(Pincel p) {
  final c = p.c;
  // Tepuyes al fondo.
  _forma(p, [const Offset(40, -200), const Offset(120, -360), const Offset(150, -392), for (var x = 150.0; x < 640; x += 20) Offset(x, -404 - sin(x * .03) * 4), const Offset(670, -360), const Offset(760, -200)],
      const Color(0xff7a86a8), const Color(0xff9aa4b4));
  _forma(p, [const Offset(820, -200), const Offset(900, -330), for (var x = 930.0; x < 1460; x += 20) Offset(x, -350 - sin(x * .02) * 5), const Offset(1500, -310), const Offset(1580, -200)],
      const Color(0xff6c7a9c), const Color(0xff8e9aac));
  for (final (x0, x1, y) in const [(150.0, 640.0, -404.0), (930.0, 1460.0, -350.0)]) {
    for (var x = x0 + 8; x < x1 - 8; x += 9 + (x * 7 % 9)) {
      c.drawLine(Offset(x, y + 6), Offset(x + 2, y + 90 + (x * 13 % 60)), Paint()
        ..strokeWidth = 2
        ..color = const Color(0x1a201830));
    }
  }
  nube(c, 330, -300, 300, 34, semilla: 31, a: .7);
  nube(c, 1230, -262, 300, 30, semilla: 32, a: .7);
  // Selva sobre la cornisa de los saltos.
  _forma(p, [const Offset(0, -170), for (var x = 0.0; x <= 1600; x += 40) Offset(x, -222 - sin(x * .02) * 12 - sin(x * .07) * 5), const Offset(1600, -170)], const Color(0xff3c7a40), const Color(0xff2c5c30));
  _copitas(p, const Rect.fromLTWH(0, -240, 1600, 70), 800, col: 0x3f8040, tam: 11);
  // La cornisa de roca oscura.
  p.poli([const Offset(0, -70), const Offset(0, -176), const Offset(1600, -176), const Offset(1600, -70)], 0x4a302a, vert: true, a: 1.1, z: .55);
  for (var x = 6.0; x < 1600; x += 14 + p.r.nextDouble() * 18) {
    c.drawLine(Offset(x, -170), Offset(x + 3, -80), Paint()
      ..strokeWidth = 3
      ..color = const Color(0x22000000));
  }
  // Las cortinas de agua, color té con espuma blanca.
  for (final (a, b, y0, y1) in caidasCanaima) {
    final cortina = Path()
      ..moveTo(a, y0)
      ..quadraticBezierTo((a + b) / 2, y0 - 8, b, y0)
      ..lineTo(b + 10, y1)
      ..lineTo(a - 10, y1)
      ..close();
    c.drawPath(cortina, Paint()..shader = Gradient.linear(Offset(0, y0), Offset(0, y1), const [Color(0xffe8c8b0), Color(0xfff4e8e0), Color(0xffffffff)], const [0, .5, 1]));
    for (var x = a; x < b; x += 4 + p.r.nextDouble() * 6) {
      c.drawLine(Offset(x, y0 + 4), Offset(x + (x - (a + b) / 2) * .05, y1), Paint()
        ..strokeWidth = 1.4 + p.r.nextDouble() * 1.4
        ..color = p.r.nextDouble() < .4 ? const Color(0x55a06048) : const Color(0x88ffffff));
    }
    // Rocas que asoman entre los chorros y el borde mellado de arriba.
    for (var k = 1; k < 3; k++) {
      final x = a + (b - a) * k / 3 + (p.r.nextDouble() - .5) * 20;
      p.poli([Offset(x - 9, y0 - 4), Offset(x + 8, y0 - 2), Offset(x + 4, y0 + 30 + p.r.nextDouble() * 30), Offset(x - 3, y0 + 40)], 0x4a302a);
    }
    for (var x = a - 6; x < b + 6; x += 16) {
      p.bola(x + 8, y0 - 2, 11, 6, 0x4a302a);
    }
  }
  // Islotes entre los saltos, con palmeras.
  for (final (a, b) in const [(-20.0, 300.0), (500.0, 590.0), (790.0, 880.0), (1060.0, 1150.0), (1280.0, 1620.0)]) {
    _forma(p, [Offset(a, -70), Offset(a + 8, -176), Offset(b - 8, -176), Offset(b, -70)], const Color(0xff4a8a44), const Color(0xff2c5a2c));
    _copitas(p, Rect.fromLTRB(a + 8, -186, b - 8, -76), ((b - a) * 1.5).round(), col: 0x3f8a3c, tam: 10);
  }
  for (final (x, h) in const [(110.0, 170.0), (220.0, 140.0), (545.0, 150.0), (1105.0, 160.0), (1380.0, 150.0), (1500.0, 175.0)]) {
    c.save();
    c.translate(0, -150);
    p.palma(x, h, .42);
    c.restore();
  }
  // La laguna, color té por los taninos, con los saltos reflejados.
  c.drawRect(const Rect.fromLTRB(0, -80, 1600, 6), Paint()..shader = Gradient.linear(const Offset(0, -80), const Offset(0, 6), const [Color(0xffd0987c), Color(0xffa05a40), Color(0xff6a3424)], const [0, .5, 1]));
  for (final (a, b, _, _) in caidasCanaima) {
    c.drawRect(Rect.fromLTRB(a - 6, -78, b + 6, -20), Paint()..shader = Gradient.linear(const Offset(0, -78), const Offset(0, -20), const [Color(0x66fff4ec), Color(0x00fff4ec)]));
    neblina(c, (a + b) / 2, -70, b - a + 70, 34, a: .75, semilla: a.round());
  }
  for (var k = 0; k < 80; k++) {
    final x = p.r.nextDouble() * 1600, y = -60 + p.r.nextDouble() * 62;
    c.drawLine(Offset(x, y), Offset(x + 12 + p.r.nextDouble() * 24, y), Paint()
      ..strokeWidth = 1.4
      ..color = const Color(0x55ffe8e0));
  }
  // Playa rosada y curiaras de colores.
  c.drawPath(Path()..addPolygon(const [Offset(1160, 6), Offset(1250, -18), Offset(1600, -24), Offset(1600, 6)], true), Paint()..color = p.tono(0xf0c8a8));
  for (final (k, col) in const [(0, 0xe8b020), (1, 0xd83a2c), (2, 0x2c9a4c), (3, 0x2c6ad8), (4, 0xe86a20)]) {
    final x = 1270.0 + k * 62, y = -8.0 - k % 2 * 5;
    p.poli([Offset(x, y - 9), Offset(x + 56, y - 9), Offset(x + 46, y), Offset(x + 7, y)], col, vert: true, a: 1.3, z: .7);
    c.drawLine(Offset(x + 2, y - 9), Offset(x + 54, y - 9), Paint()
      ..strokeWidth = 1.6
      ..color = const Color(0xff4a2c18));
  }
  _desvanecer(p, 1600, 470, 200);
}

/// Roraima: el tepuy enorme, de paredes verticales, con hilos de agua y un mar de nubes al pie.
/// Las cascadas están en [hilosRoraima] para animarlas.
const hilosRoraima = [(420.0, -472.0, -230.0), (690.0, -486.0, -250.0), (1010.0, -480.0, -236.0)];

void roraima(Pincel p) {
  final c = p.c;
  const x0 = 210.0, x1 = 1290.0;
  double tope(double x) => -478 - sin(x * .011) * 8 - sin(x * .043 + 1) * 4;
  // Talud verde.
  _forma(p, [const Offset(0, 4), const Offset(60, -80), const Offset(150, -190), const Offset(x0, -246), const Offset(x1, -236), const Offset(1360, -180), const Offset(1440, -80), const Offset(1500, 4)],
      const Color(0xff4c8a44), const Color(0xff2f6430));
  // La pared.
  final pared = [const Offset(x0 - 14, -240), Offset(x0, tope(x0)), for (var x = x0; x <= x1; x += 12) Offset(x, tope(x)), Offset(x1, tope(x1)), const Offset(x1 + 16, -232)];
  c.drawPath(
    Path()..addPolygon(pared, true),
    Paint()..shader = Gradient.linear(const Offset(x0, -480), const Offset(x1, -240), [p.tono(0xc88850, 1.15), p.tono(0xa8643c), p.tono(0x7a4a30), p.tono(0xb07040, 1.05)], const [0, .35, .7, 1]),
  );
  c.save();
  c.clipPath(Path()..addPolygon(pared, true));
  for (var x = x0; x < x1; x += 4 + p.r.nextDouble() * 10) {
    final y = tope(x) + p.r.nextDouble() * 30, l = 60 + p.r.nextDouble() * 190;
    c.drawLine(Offset(x, y), Offset(x + (p.r.nextDouble() - .5) * 6, y + l), Paint()
      ..strokeWidth = 1 + p.r.nextDouble() * 4
      ..color = p.r.nextDouble() < .55 ? const Color(0x30281408) : const Color(0x26ffe0b0));
  }
  // Franjas horizontales de la roca y manchas de musgo.
  for (var y = -460.0; y < -250; y += 26 + p.r.nextDouble() * 20) {
    c.drawLine(Offset(x0, y), Offset(x1, y + (p.r.nextDouble() - .5) * 10), Paint()
      ..strokeWidth = 2
      ..color = const Color(0x1a000000));
  }
  for (var k = 0; k < 40; k++) {
    c.drawOval(Rect.fromCenter(center: Offset(x0 + p.r.nextDouble() * (x1 - x0), -300 + p.r.nextDouble() * 60), width: 30 + p.r.nextDouble() * 40, height: 10), Paint()..color = const Color(0x553c6a2c));
  }
  c.restore();
  // La cima, oscura y con vegetación.
  c.drawPath(
    Path()..addPolygon([for (var x = x0 - 6; x <= x1 + 6; x += 12) Offset(x, tope(x) + 2), for (var x = x1 + 6; x >= x0 - 6; x -= 12) Offset(x, tope(x) - 6 - (x * 7 % 5))], true),
    Paint()..color = p.tono(0x3a3a2c),
  );
  _copitas(p, const Rect.fromLTRB(x0, -500, x1, -478), 160, col: 0x4a6a34, tam: 5, dentro: (o) => o.dy - tope(o.dx) + 12);
  // Cascadas: hilos blancos que se deshacen en neblina.
  for (final (x, y0, y1) in hilosRoraima) {
    c.drawLine(Offset(x, y0), Offset(x + 2, y1), Paint()
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..shader = Gradient.linear(Offset(0, y0), Offset(0, y1), const [Color(0xffffffff), Color(0x88ffffff)]));
    neblina(c, x, y1 + 6, 90, 30, a: .7, semilla: x.round());
  }
  // Selva del talud y mar de nubes al pie.
  _copitas(p, const Rect.fromLTRB(40, -240, 1460, -40), 900, col: 0x3c7a38, tam: 9, dentro: (o) => (o.dy + 236) * (o.dx < x0 ? (o.dx - 20) / (x0 - 20) : o.dx > x1 ? (1480 - o.dx) / (1480 - x1) : 1) + (o.dx < x0 || o.dx > x1 ? 0 : 10));
  for (var k = 0; k < 9; k++) {
    nube(c, 40 + k * 180.0, 6 - (k * 29 % 30), 320, 70, semilla: 50 + k, a: .95);
  }
  _desvanecer(p, 1500, 560, 120);
}

/// Salto Ángel: la pared enorme del Auyantepuy y el chorro que cae desde la cima, hundido en neblina.
/// El chorro está en [chorroAngel] para animarlo.
const chorroAngel = (586.0, -548.0, -150.0);

void saltoAngel(Pincel p) {
  final c = p.c;
  double tope(double x) => -560 - sin(x * .017) * 10 - sin(x * .05) * 5 + (x - 600).abs() * .02;
  final pared = <Offset>[const Offset(0, -120), const Offset(40, -330), const Offset(110, -470), for (var x = 140.0; x <= 1060; x += 14) Offset(x, tope(x)), const Offset(1100, -470), const Offset(1170, -330), const Offset(1200, -120)];
  c.drawPath(
    Path()..addPolygon(pared, true),
    Paint()..shader = Gradient.linear(const Offset(100, -560), const Offset(1100, -120), [p.tono(0xb06440, 1.1), p.tono(0x8a4430), p.tono(0x5a3a2c), p.tono(0x9a5a38)], const [0, .4, .7, 1]),
  );
  c.save();
  c.clipPath(Path()..addPolygon(pared, true));
  // Grietas verticales y repisas verdes.
  for (var x = 20.0; x < 1180; x += 5 + p.r.nextDouble() * 12) {
    final y = tope(x.clamp(140, 1060)) + p.r.nextDouble() * 40, l = 80 + p.r.nextDouble() * 300;
    c.drawLine(Offset(x, y), Offset(x + (p.r.nextDouble() - .5) * 10, y + l), Paint()
      ..strokeWidth = 1 + p.r.nextDouble() * 5
      ..color = p.r.nextDouble() < .6 ? const Color(0x3a1c0c08) : const Color(0x22ffd8b0));
  }
  for (var k = 0; k < 26; k++) {
    final x = 60 + p.r.nextDouble() * 1080, y = -480 + p.r.nextDouble() * 300;
    _copitas(p, Rect.fromCenter(center: Offset(x, y), width: 70 + p.r.nextDouble() * 60, height: 14), 26, col: 0x3c7034, tam: 6);
  }
  c.restore();
  // El salto: cae en un hilo que se abre y se vuelve espuma.
  final (cx, y0, y1) = chorroAngel;
  final chorro = Path()
    ..moveTo(cx - 8, y0)
    ..lineTo(cx + 8, y0)
    ..quadraticBezierTo(cx + 18, (y0 + y1) / 2, cx + 34, y1)
    ..lineTo(cx - 28, y1)
    ..quadraticBezierTo(cx - 14, (y0 + y1) / 2, cx - 8, y0)
    ..close();
  c.drawPath(chorro, Paint()..shader = Gradient.linear(Offset(0, y0), Offset(0, y1), const [Color(0xffffffff), Color(0xeef0f4f8), Color(0x99ffffff)], const [0, .5, 1]));
  c.drawPath(Path()..addRect(Rect.fromLTWH(cx - 10, y0 - 8, 20, 12)), Paint()..color = p.tono(0x5a3a2c));
  for (var k = 0; k < 6; k++) {
    neblina(c, cx + (k - 2.5) * 30, y1 + 30 - k % 2 * 30, 160, 70, a: .7, semilla: 80 + k);
  }
  // Nubes que rozan la cima.
  for (final (x, y) in const [(180.0, -560.0), (900.0, -575.0), (1080.0, -500.0)]) {
    nube(c, x, y + 40, 300, 44, semilla: x.round(), a: .85);
  }
  // La selva al pie.
  _forma(p, [const Offset(-10, 4), for (var x = -10.0; x <= 1210; x += 30) Offset(x, -150 - sin(x * .02) * 14 - sin(x * .09) * 6), const Offset(1210, 4)], const Color(0xff3c7a3c), const Color(0xff1f4a24));
  _copitas(p, const Rect.fromLTRB(0, -176, 1200, 0), 1100, col: 0x3c8038, tam: 13, dentro: (o) => o.dy + 150 + sin(o.dx * .02) * 14);
  _desvanecer(p, 1200, 600, 110);
}

/// Cataratas anchas en dos escalones, en plena selva, con arcoíris en la neblina.
/// Las cortinas están en [caidasCataratas] para animarlas.
const caidasCataratas = [(200.0, 460.0, -262.0, -160.0), (560.0, 900.0, -274.0, -160.0), (1000.0, 1290.0, -262.0, -160.0), (330.0, 1170.0, -150.0, -62.0)];

void cataratas(Pincel p) {
  final c = p.c;
  // Selva alta detrás.
  _forma(p, [const Offset(0, -250), for (var x = 0.0; x <= 1500; x += 30) Offset(x, -344 - sin(x * .012) * 30 - sin(x * .05) * 10), const Offset(1500, -250)], const Color(0xff4a8a50), const Color(0xff2c5c34));
  _copitas(p, const Rect.fromLTWH(0, -386, 1500, 130), 900, col: 0x3f8040, tam: 12, dentro: (o) => o.dy + 344 + sin(o.dx * .012) * 30);
  // Escalones de roca.
  p.poli([const Offset(60, -156), const Offset(110, -270), const Offset(1390, -270), const Offset(1440, -156)], 0x4c3a30, vert: true, a: 1.2, z: .6);
  p.poli([const Offset(0, -60), const Offset(40, -156), const Offset(1460, -156), const Offset(1500, -60)], 0x3e3028, vert: true, a: 1.2, z: .6);
  for (final (a, b, y0, y1) in caidasCataratas) {
    final cortina = Path()
      ..moveTo(a, y0)
      ..lineTo(b, y0)
      ..lineTo(b + 14, y1)
      ..lineTo(a - 14, y1)
      ..close();
    c.drawPath(cortina, Paint()..shader = Gradient.linear(Offset(0, y0), Offset(0, y1), const [Color(0xffd8e8e8), Color(0xffeef6f6), Color(0xffffffff)], const [0, .5, 1]));
    for (var x = a; x < b; x += 4 + p.r.nextDouble() * 6) {
      c.drawLine(Offset(x, y0 + 3), Offset(x + (x - (a + b) / 2) * .05, y1), Paint()
        ..strokeWidth = 1.4 + p.r.nextDouble()
        ..color = p.r.nextDouble() < .4 ? const Color(0x5578909c) : const Color(0x99ffffff));
    }
    c.drawLine(Offset(a, y0), Offset(b, y0), Paint()
      ..strokeWidth = 3
      ..color = const Color(0x99406870));
    neblina(c, (a + b) / 2, y1 + 6, b - a + 60, 30, a: .7, semilla: a.round() + 7);
  }
  // Islotes con árboles entre las caídas de arriba, y orillas.
  for (final (a, b) in const [(-10.0, 200.0), (460.0, 560.0), (900.0, 1000.0), (1290.0, 1510.0)]) {
    _forma(p, [Offset(a, -158), Offset(a + 10, -276), Offset(b - 10, -276), Offset(b, -158)], const Color(0xff3f7c3c), const Color(0xff25502a));
    _copitas(p, Rect.fromLTRB(a + 6, -290, b - 6, -164), ((b - a) * 1.6).round(), col: 0x3f8a3c, tam: 11);
  }
  for (final (a, b) in const [(-10.0, 330.0), (1170.0, 1510.0)]) {
    _forma(p, [Offset(a, -56), Offset(a + 10, -158), Offset(b - 10, -158), Offset(b, -56)], const Color(0xff3a7438), const Color(0xff204824));
    _copitas(p, Rect.fromLTRB(a + 6, -170, b - 6, -60), ((b - a) * 1.4).round(), col: 0x3a8038, tam: 12);
  }
  // Arcoíris en la neblina.
  for (final (k, col) in const [(0, 0xff4040), (1, 0xffa030), (2, 0xffe040), (3, 0x50d050), (4, 0x40a0ff), (5, 0x8050e0)]) {
    c.drawArc(Rect.fromCircle(center: const Offset(750, -40), radius: 190.0 - k * 6), pi * 1.12, pi * .76, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = _k(col, .2));
  }
  // El río abajo.
  c.drawRect(const Rect.fromLTRB(0, -64, 1500, 6), Paint()..shader = Gradient.linear(const Offset(0, -64), const Offset(0, 6), const [Color(0xffb8d0c8), Color(0xff7a8a70), Color(0xff4a5a40)], const [0, .5, 1]));
  for (var k = 0; k < 60; k++) {
    final x = p.r.nextDouble() * 1500, y = -54 + p.r.nextDouble() * 56;
    c.drawLine(Offset(x, y), Offset(x + 16 + p.r.nextDouble() * 16, y), Paint()
      ..strokeWidth = 1.5
      ..color = const Color(0x77ffffff));
  }
  _desvanecer(p, 1500, 480, 110);
}

/// Ríos que serpentean por la selva, vistos desde el aire: copas de muchos verdes,
/// algunos araguaneyes amarillos y apamates rosados.
void rioSelva(Pincel p, {bool b = false}) {
  final c = p.c;
  final f = b ? 2.0 : 0.0;
  const horizonte = -262.0, hondo = 272.0;
  // Cerros azulados muy lejos, y la selva que llega hasta el horizonte.
  _forma(p, [const Offset(0, horizonte + 4), for (var x = 0.0; x <= 1600; x += 20) Offset(x, horizonte - 14 - sin(x * .004 + f) * 12 - max(0, sin(x * .0025 + 1 + f)) * 34), const Offset(1600, horizonte + 4)],
      const Color(0xffa8c0cc), const Color(0xff98b4bc));
  _forma(p, [const Offset(0, 4), for (var x = 0.0; x <= 1600; x += 20) Offset(x, horizonte - sin(x * .011 + f) * 2), const Offset(1600, 4)], const Color(0xff7c9e84), const Color(0xff2c5a30));

  // Perspectiva: v va de 0 (horizonte) a 1 (cerca). Lo lejano se junta mucho.
  double yDe(double v) => horizonte + hondo * pow(v, 1.7).toDouble();
  double vDe(double y) => pow(((y - horizonte) / hondo).clamp(0.0, 1.0), 1 / 1.7).toDouble();
  // Cada río nace en el horizonte y viene serpenteando hacia nosotros, cada vez más ancho.
  final rios = [(b ? 330.0 : 470.0, f + .4, -1.0), (b ? 1160.0 : 1210.0, f + 2.1, 1.0)];
  (double, double) rio(double v, (double, double, double) r) {
    final (x0, ph, lado) = r;
    final x = x0 + (14 + 150 * v) * sin(v * 6.5 + ph) + lado * 260 * v * v;
    return (x, 2 + 74 * pow(v, 1.8).toDouble());
  }

  // Un río grande que corre a lo largo del horizonte: solo una raya que brilla.
  final lejos = Path();
  for (var x = 0.0; x <= 1600; x += 10) {
    final y = horizonte + 5 + sin(x * .006 + f) * 1.5;
    x == 0 ? lejos.moveTo(x, y) : lejos.lineTo(x, y);
  }
  c.drawPath(lejos, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..color = const Color(0xaad8e4e4));

  for (final r in rios) {
    final izq = <Offset>[], der = <Offset>[];
    for (var v = 0.0; v <= 1.0001; v += .01) {
      final (x, g) = rio(v, r);
      final y = yDe(v);
      // El ancho visto de lado: en las curvas se ve más ancho.
      final (x2, _) = rio(min(1, v + .01), r);
      final dy = max(.6, yDe(min(1, v + .01)) - y), inc = ((x2 - x) / dy).abs();
      final w = g * (1 + .9 * min(inc, 4) / 4);
      izq.add(Offset(x - w / 2, y));
      der.add(Offset(x + w / 2, y));
    }
    final agua = Path()..addPolygon([...izq, ...der.reversed], true);
    // Orilla en sombra bajo los árboles.
    c.drawPath(agua, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = const Color(0xff1c3a20));
    // El agua refleja el cielo: clara a lo lejos, color té oscuro cerca.
    c.drawPath(agua, Paint()..shader = Gradient.linear(const Offset(0, horizonte), const Offset(0, 10), const [Color(0xffdce8f0), Color(0xffa6b8b0), Color(0xff86704a)], const [0, .3, 1]));
    c.save();
    c.clipPath(agua);
    // Brillo largo que sigue la corriente, y la sombra de la orilla de la izquierda.
    for (final (dx, ancho, k) in const [(-.32, .22, Color(0x55203018)), (.12, .1, Color(0x88ffffff))]) {
      final brillo = Path();
      for (var v = 0.0; v <= 1.0001; v += .01) {
        final (x, g) = rio(v, r);
        final o = Offset(x + g * dx, yDe(v));
        v == 0 ? brillo.moveTo(o.dx, o.dy) : brillo.lineTo(o.dx, o.dy);
      }
      c.drawPath(brillo, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7 * ancho / .1
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3)
        ..color = k);
    }
    c.restore();
  }
  // Una laguna de meandro, aplastada por la distancia.
  for (final (x, v) in [(b ? 820.0 : 860.0, .35), (b ? 1450.0 : 150.0, .62)]) {
    final y = yDe(v), w = 30 + 140 * v, h = 3 + 22 * v * v;
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: w + 6, height: h + 3), Paint()..color = const Color(0xff1c3a20));
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: w, height: h), Paint()..color = Color.lerp(const Color(0xffd0e0e8), const Color(0xff7a7a58), v)!);
  }

  bool seco(Offset o) {
    final v = vDe(o.dy);
    for (final r in rios) {
      final (x, g) = rio(v, r);
      if ((o.dx - x).abs() < g * .9 + 6) return false;
    }
    return true;
  }

  // Copas de muchos tonos, chiquitas y azuladas a lo lejos.
  const verdes = [0x3c7a38, 0x4a8a3c, 0x2f6a34, 0x5a9a44, 0x3a7040];
  for (var i = 0; i < 4200; i++) {
    final v = pow(p.r.nextDouble(), .8).toDouble();
    final o = Offset(p.r.nextDouble() * 1600, yDe(v) + 2);
    if (!seco(o)) continue;
    final s = 1.5 + 15 * v * (.7 + p.r.nextDouble() * .6);
    final flor = p.r.nextDouble();
    final col = flor < .006 ? 0xf0c020 : flor < .01 ? 0xe880b8 : verdes[p.r.nextInt(verdes.length)];
    final g = .75 + p.r.nextDouble() * .4;
    final k = Color.lerp(const Color(0xff98b0b0), p.tono(col, g), .35 + .65 * v)!;
    c.drawOval(Rect.fromCenter(center: o + Offset(s * .2, s * .25), width: s * 2.1, height: s * 1.3), Paint()..color = p.tono(col, .4 * g).withValues(alpha: v));
    c.drawOval(Rect.fromCenter(center: o, width: s * 2, height: s * 1.2), Paint()..color = k);
    if (v > .3) c.drawOval(Rect.fromCenter(center: o - Offset(s * .4, s * .3), width: s * .9, height: s * .45), Paint()..color = p.tono(col, g * 1.4).withValues(alpha: .6));
  }
  // Bruma sobre el horizonte: lo que está lejos se ve claro.
  c.drawRect(const Rect.fromLTRB(0, horizonte - 50, 1600, horizonte + 60),
      Paint()..shader = Gradient.linear(const Offset(0, horizonte - 50), const Offset(0, horizonte + 60), const [Color(0x00c8dce4), Color(0x88c8dce4), Color(0x00c8dce4)], const [0, .45, 1]));
  for (var k = 0; k < 4; k++) {
    nube(c, 200 + k * 400.0, -282 - k * 13 % 30, 220, 20, semilla: 90 + k + f.round(), a: .5);
  }
  _desvanecer(p, 1600, 330, 140);
}

/// La selva talada y quemada: troncos cortados, árboles secos, tierra pelada y humo.
void quemado(Pincel p) {
  final c = p.c;
  // Bosque vivo al fondo, para que se note lo que falta.
  _forma(p, [const Offset(0, -150), for (var x = 0.0; x <= 1300; x += 30) Offset(x, -280 - sin(x * .01) * 30 - sin(x * .04) * 10), const Offset(1300, -150)], const Color(0xff4a7a50), const Color(0xff345a38));
  _copitas(p, const Rect.fromLTWH(0, -320, 1300, 160), 500, col: 0x3c6a38, tam: 12, dentro: (o) => o.dy + 280 + sin(o.dx * .01) * 30);
  // Ladera pelada: tierra roja y ceniza.
  _forma(p, [const Offset(-10, 4), for (var x = -10.0; x <= 1310; x += 20) Offset(x, -170 - sin(x * .006) * 40 - sin(x * .03) * 8), const Offset(1310, 4)], const Color(0xff8a6a4c), const Color(0xff4a3a2c));
  for (var i = 0; i < 700; i++) {
    final x = p.r.nextDouble() * 1300, y = -p.r.nextDouble() * (170 + sin(x * .006) * 40);
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 6 + p.r.nextDouble() * 10, height: 3), Paint()..color = p.r.nextBool() ? const Color(0x33201410) : const Color(0x33c8b8a0));
  }
  // Tocones y troncos tumbados.
  for (var k = 0; k < 18; k++) {
    final x = 30 + k * 72.0 + p.r.nextDouble() * 30, y = -p.r.nextDouble() * 120 - 6, s = .5 + (y + 130) / 130 * .6;
    c.save();
    c.translate(x, y);
    c.scale(s);
    k % 3 == 0 ? dibujarTronco(p) : dibujarTocon(p);
    c.restore();
  }
  // Árboles secos y negros.
  for (final (x, h) in const [(160.0, 250.0), (470.0, 300.0), (760.0, 230.0), (1080.0, 280.0)]) {
    c.save();
    c.translate(x, -100 - sin(x * .006) * 20);
    dibujarSeco(p, h * .8);
    c.restore();
  }
  // Humo gris que todavía sube.
  for (var k = 0; k < 7; k++) {
    final x = 100 + k * 190.0;
    for (var q = 0; q < 4; q++) {
      final r = 40.0 + q * 26;
      c.drawCircle(Offset(x + q * 30, -150 - q * 70), r, Paint()
        ..color = Color.fromRGBO(120, 116, 112, .14 - q * .025)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16));
    }
  }
  _desvanecer(p, 1300, 380, 100);
}

// ---------------- Cosas del camino (se dibujan en vivo o se guardan una sola vez)

/// Tocón de un árbol talado: base en y = 0.
void dibujarTocon(Pincel p) {
  p.poli(const [Offset(-26, 2), Offset(-20, -30), Offset(20, -32), Offset(28, 2)], 0x6a4a30, a: 1.3, z: .6);
  p.c.drawOval(const Rect.fromLTWH(-21, -38, 42, 14), Paint()..color = p.tono(0xd8b080));
  for (final r in [14.0, 9.0, 4.0]) {
    p.c.drawOval(Rect.fromCenter(center: const Offset(0, -31), width: r * 2.6, height: r * .9), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = p.tono(0x9a6a40));
  }
  for (final (a, b) in const [(Offset(-26, 0), Offset(-44, 6)), (Offset(24, 0), Offset(42, 5))]) {
    p.linea(a, b, 5, p.tono(0x5a3a24));
  }
}

/// Tronco cortado, tirado en el suelo.
void dibujarTronco(Pincel p) {
  p.caja(-60, -26, 110, 26, 0x6a4a30, vert: true, a: 1.3, z: .6, rad: 12);
  p.c.drawOval(const Rect.fromLTWH(40, -28, 18, 28), Paint()..color = p.tono(0xd8b080));
  p.c.drawOval(const Rect.fromLTWH(45, -20, 8, 12), Paint()
    ..style = PaintingStyle.stroke
    ..color = p.tono(0x9a6a40));
  for (var x = -50.0; x < 36; x += 16) {
    p.linea(Offset(x, -22), Offset(x + 10, -6), 1.4, const Color(0x44201008));
  }
}

/// Árbol seco y quemado, sin hojas: base en y = 0, mide [h].
void dibujarSeco(Pincel p, double h) {
  p.poli([Offset(-16, 2), Offset(-9, -h * .5), Offset(-5, -h), Offset(4, -h), Offset(9, -h * .5), Offset(18, 2)], 0x3a2c24, a: 1.3, z: .5);
  for (final (y, l, a) in [(.42, .32, -.9), (.55, .28, .8), (.7, .24, -1.1), (.82, .18, .95), (.9, .14, -.6)]) {
    final o = Offset(0, -h * y), e = o + Offset(sin(a) * h * l, -cos(a) * h * l * .6);
    p.rama(o, e, 4.5, 1.8, 0x2c221c);
    p.rama(e, e + Offset(sin(a) * h * .06, -h * .08), 1.8, 1, 0x2c221c);
  }
  // Brasas apagadas y carbón.
  for (var k = 0; k < 8; k++) {
    p.c.drawCircle(Offset((p.r.nextDouble() - .5) * 14, -p.r.nextDouble() * h * .8), 2 + p.r.nextDouble() * 2, Paint()..color = const Color(0x44000000));
  }
}

/// Aguja de arenisca, como las de los tepuyes: base en y = 0, de [h] de alto y [w] de ancho.
void dibujarAguja(Pincel p, double w, double h) {
  final o = <Offset>[Offset(-w * .6, 4)];
  for (var k = 0; k <= 8; k++) {
    final u = k / 8;
    o.add(Offset(-w * (.6 - .18 * u) + sin(k * 2.1) * 4, -h * u));
  }
  for (var k = 8; k >= 0; k--) {
    final u = k / 8;
    o.add(Offset(w * (.55 - .16 * u) + cos(k * 1.7) * 4, -h * u + (k == 8 ? 6 : 0)));
  }
  final f = Path()..addPolygon(o, true);
  p.c.drawPath(f, Paint()..shader = Gradient.linear(Offset(-w * .6, 0), Offset(w * .6, 0), [p.tono(0xc88a58, 1.2), p.tono(0x9a6040), p.tono(0x5a3828)], const [0, .5, 1]));
  p.c.save();
  p.c.clipPath(f);
  for (var y = -h + 16; y < 0; y += 18 + p.r.nextDouble() * 14) {
    p.c.drawLine(Offset(-w, y), Offset(w, y + (p.r.nextDouble() - .5) * 8), Paint()
      ..strokeWidth = 2.5
      ..color = const Color(0x2a201008));
  }
  for (var x = -w * .5; x < w * .5; x += 7 + p.r.nextDouble() * 8) {
    p.c.drawLine(Offset(x, -h * (.1 + p.r.nextDouble() * .8)), Offset(x + 2, -h * (.05 + p.r.nextDouble() * .3)), Paint()
      ..strokeWidth = 1.6
      ..color = const Color(0x22ffe8c0));
  }
  p.c.restore();
  // Matas en la cima.
  _copitas(p, Rect.fromLTRB(-w * .4, -h - 8, w * .38, -h + 6), 18, col: 0x4a7a34, tam: 6);
}

/// Nube de tormenta: gris oscuro, con relámpagos si [rayo] > 0. Centrada; mide [w] x [h].
void dibujarTormenta(Canvas c, double w, double h, {int semilla = 1, double rayo = 0}) {
  final r = Random(semilla);
  final bolas = [
    for (var i = 0; i < 11; i++) (Offset((r.nextDouble() - .5) * w * .78, (r.nextDouble() - .5) * h * .5), (.18 + r.nextDouble() * .14) * w),
  ];
  for (final (o, br) in bolas) {
    c.drawCircle(o + Offset(0, br * .3), br, Paint()..color = const Color(0xff3a404c));
  }
  for (final (o, br) in bolas) {
    c.drawCircle(o, br * .92, Paint()..shader = Gradient.linear(o - Offset(0, br), o + Offset(0, br), const [Color(0xff9aa2b0), Color(0xff5a6270), Color(0xff3c424e)], const [0, .5, 1]));
  }
  if (rayo <= 0) return;
  var o = Offset((r.nextDouble() - .5) * w * .3, h * .3);
  final camino = Path()..moveTo(o.dx, o.dy);
  for (var k = 0; k < 6; k++) {
    o += Offset((r.nextDouble() - .5) * 40, 26 + r.nextDouble() * 18);
    camino.lineTo(o.dx, o.dy);
  }
  c.drawPath(camino, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 9
    ..color = Color.fromRGBO(255, 250, 180, .35 * rayo)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
  c.drawPath(camino, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..color = Color.fromRGBO(255, 255, 230, rayo));
}

/// Copas del bosque visto de lado, en una franja de [ancho] que empalma con la siguiente.
/// [selva]: más tupida y oscura. Base en y = 0; las copas suben hasta unos 110.
void dibujarDosel(Pincel p, double ancho, {bool selva = false}) {
  final c = p.c;
  c.save();
  c.clipRect(Rect.fromLTRB(0, -200, ancho, 200));
  c.drawRect(Rect.fromLTRB(0, -30, ancho, 200), Paint()..shader = Gradient.linear(const Offset(0, -30), const Offset(0, 170), [p.tono(selva ? 0x1f4a24 : 0x2c5a2c), p.tono(0x10200f)]));
  final copas = [
    for (var i = 0; i < (selva ? 14 : 10); i++) (p.r.nextDouble() * ancho, -40 - p.r.nextDouble() * (selva ? 60 : 44), 38 + p.r.nextDouble() * 22, p.r.nextInt(3)),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  const tonos = [0x3f7c38, 0x4a8a3c, 0x356c34];
  for (final (x, y, r, k) in copas) {
    for (final dx in [-ancho, 0.0, ancho]) {
      p.rama(Offset(x + dx, 30), Offset(x + dx + 2, y + r * .4), 6, 4, 0x5a4a38);
      p.copa(x + dx, y, r, r * .72, selva ? tonos[k] - 0x080808 : tonos[k], 110);
    }
  }
  c.restore();
}

/// Árbol del incendio: [quemado] 0 = verde, 1 = carbón. Base en y = 0, mide unos 160.
void dibujarArbolIncendio(Pincel p, double quemado, {int variante = 0}) {
  final tronco = quemado > .5 ? 0x2a201a : 0x5a4232;
  p.rama(const Offset(0, 6), const Offset(2, -96), 9, 6, tronco);
  p.rama(const Offset(1, -70), const Offset(-30, -112), 4, 2.4, tronco);
  p.rama(const Offset(1, -78), const Offset(32, -118), 4, 2.4, tronco);
  if (quemado >= .95) {
    // Solo quedan ramas negras.
    for (final (a, b) in const [(Offset(-30, -112), Offset(-46, -138)), (Offset(32, -118), Offset(50, -142)), (Offset(2, -96), Offset(-4, -150))]) {
      p.rama(a, b, 2.4, 1.2, 0x241c18);
    }
    for (var k = 0; k < 10; k++) {
      p.c.drawCircle(Offset((p.r.nextDouble() - .5) * 90, -100 - p.r.nextDouble() * 50), 5 + p.r.nextDouble() * 6, Paint()..color = const Color(0x553a3430));
    }
    return;
  }
  final col = Color.lerp(_k(variante.isEven ? 0x4a8a3c : 0x3f7c38), _k(0x6a5a3a), quemado)!.toARGB32() & 0xffffff;
  p.copa(-4, -118, 62, 44, col, 160);
  // Hojas tostadas por el calor.
  for (var k = 0; k < 26; k++) {
    p.c.drawCircle(Offset((p.r.nextDouble() - .5) * 110, -100 - p.r.nextDouble() * 60), 3 + p.r.nextDouble() * 4, Paint()..color = Color.fromRGBO(150, 80, 30, .45 * (.4 + quemado)));
  }
}

/// Llamas que bailan: base en y = 0, de [w] de ancho y [h] de alto. [f] de 0 a 1 es cuánto fuego queda.
void dibujarLlamas(Canvas c, double w, double h, double t, double f, {int semilla = 0}) {
  if (f <= 0) return;
  final r = Random(semilla);
  final n = (w / 26).ceil();
  for (var capa = 0; capa < 3; capa++) {
    for (var i = 0; i < n; i++) {
      final x = -w / 2 + (i + .5) * w / n + (r.nextDouble() - .5) * 14;
      final fase = r.nextDouble() * 6, v = 5 + r.nextDouble() * 4;
      final alto = h * f * (.45 + .55 * r.nextDouble()) * (1 - capa * .28) * (.82 + .18 * sin(t * v + fase));
      final ancho = (w / n) * (1.3 - capa * .3);
      final mece = sin(t * 3.1 + fase) * ancho * .35;
      // Cada llama nace a una altura distinta: así no queda una raya plana abajo.
      final base = 8 - r.nextDouble() * h * .32 * (1 - capa * .3);
      final llama = Path()
        ..moveTo(x - ancho / 2, base)
        ..quadraticBezierTo(x - ancho * .7, base - alto * .45, x + mece, base - alto)
        ..quadraticBezierTo(x + ancho * .7, base - alto * .45, x + ancho / 2, base)
        ..close();
      final k = const [
        [Color(0xddd8301c), Color(0x00ff5020)],
        [Color(0xeeff7a1c), Color(0x00ff9a30)],
        [Color(0xfffff0a0), Color(0x00ffd060)],
      ][capa];
      c.drawPath(llama, Paint()..shader = Gradient.linear(Offset(x, base), Offset(x, base - alto), [k[0].withValues(alpha: 0), k[0], k[0], k[1]], const [0, .3, .5, 1]));
    }
  }
}

// ---------------- La avioneta

/// Avioneta roja de bomberos con el rayo en la cola: ruedas en (0,0), mira a la derecha. Mide unos 175 x 95.
/// [piloto] dibuja la cabeza del jugador en la cabina (ya recortada).
/// [pasajero] dibuja a la mascota en el puesto de atrás.
void dibujarAvion(Pincel p, {required double t, double fogonazo = 0, double golpe = 0, void Function()? piloto, void Function()? pasajero}) {
  final c = p.c;
  const rojo = 0xe0302c, oscuro = 0x9a1418, amarillo = 0xffc828;
  // Ala de atrás: asoma por encima del cuerpo.
  p.poli(const [Offset(-26, -46), Offset(-14, -62), Offset(22, -62), Offset(20, -46)], oscuro, vert: true);
  // Estabilizador de atrás.
  p.poli(const [Offset(-96, -44), Offset(-104, -54), Offset(-82, -54), Offset(-70, -44)], oscuro);
  // Cuerpo.
  final cuerpo = Path()
    ..moveTo(-92, -50)
    ..quadraticBezierTo(-40, -58, 0, -60)
    ..quadraticBezierTo(48, -62, 58, -54)
    ..quadraticBezierTo(70, -46, 66, -26)
    ..quadraticBezierTo(60, -14, 20, -14)
    ..quadraticBezierTo(-40, -16, -92, -38)
    ..close();
  c.drawPath(cuerpo, Paint()..shader = Gradient.linear(const Offset(0, -62), const Offset(0, -14), [p.tono(0xff7a6a, 1.05), p.tono(rojo), p.tono(oscuro, .9)], const [0, .45, 1]));
  // Franja amarilla con rayo.
  c.save();
  c.clipPath(cuerpo);
  c.drawPath(
    Path()..addPolygon(const [Offset(-92, -44), Offset(-30, -40), Offset(-22, -46), Offset(10, -38), Offset(18, -44), Offset(70, -38), Offset(70, -32), Offset(14, -36), Offset(6, -30), Offset(-26, -38), Offset(-34, -33), Offset(-92, -38)], true),
    Paint()..color = p.tono(amarillo, 1.1),
  );
  // Capó del motor, más oscuro, con remaches.
  c.drawRect(const Rect.fromLTRB(40, -70, 80, 0), Paint()..color = const Color(0x33000000));
  for (final y in [-54.0, -24.0]) {
    for (var x = 44.0; x < 64; x += 6) {
      c.drawCircle(Offset(x, y), 1.2, Paint()..color = const Color(0x66000000));
    }
  }
  c.restore();
  c.drawPath(cuerpo, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = p.tono(0x6a0c10));
  // Tubos de escape.
  for (final y in [-30.0, -24.0]) {
    p.caja(30, y, 14, 4, 0x8a8e94, rad: 2);
  }
  // Tanque de agua en la panza.
  p.caja(-30, -20, 60, 14, 0x2f7fd8, vert: true, a: 1.35, z: .7, rad: 7);
  c.drawLine(const Offset(-24, -17), const Offset(18, -17), Paint()
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round
    ..color = const Color(0x99ffffff));
  p.caja(-36, -12, 10, 6, 0x6a7078, rad: 2);
  // Cola con el rayo.
  final cola = Path()..addPolygon(const [Offset(-90, -48), Offset(-106, -94), Offset(-86, -96), Offset(-64, -52)], true);
  c.drawPath(cola, Paint()..shader = Gradient.linear(const Offset(-106, -96), const Offset(-70, -50), [p.tono(0xff6a5a), p.tono(rojo), p.tono(oscuro)], const [0, .5, 1]));
  p.poli(const [Offset(-86, -90), Offset(-96, -72), Offset(-89, -72), Offset(-95, -56), Offset(-79, -78), Offset(-86, -78), Offset(-79, -90)], amarillo);
  // El puesto de atrás, para la mascota.
  if (pasajero != null) {
    c.save();
    c.clipRect(const Rect.fromLTRB(-96, -170, -36, -53));
    pasajero();
    c.restore();
    c.drawPath(
      Path()
        ..moveTo(-76, -52)
        ..quadraticBezierTo(-58, -57, -42, -56),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = p.tono(0x5a1a14),
    );
  }
  // La cabina: el piloto asoma por encima del borde.
  if (piloto != null) {
    c.save();
    c.clipRect(const Rect.fromLTRB(-60, -160, 20, -55));
    piloto();
    c.restore();
  }
  c.drawPath(
    Path()
      ..moveTo(-36, -57)
      ..quadraticBezierTo(-12, -63, 8, -59),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = p.tono(0x5a1a14),
  );
  // Parabrisas.
  final vidrio = Path()
    ..moveTo(6, -59)
    ..quadraticBezierTo(10, -78, 22, -80)
    ..lineTo(26, -60)
    ..close();
  c.drawPath(vidrio, Paint()..color = const Color(0x88bfe8ff));
  c.drawPath(vidrio, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = p.tono(0x40484c));
  c.drawLine(const Offset(12, -66), const Offset(18, -76), Paint()
    ..strokeWidth = 2
    ..color = const Color(0xccffffff));
  // Ala de adelante, hacia quien mira.
  final ala = Path()..addPolygon(const [Offset(-28, -30), Offset(30, -30), Offset(20, -6), Offset(-44, -8)], true);
  c.drawPath(ala, Paint()..shader = Gradient.linear(const Offset(0, -30), const Offset(0, -6), [p.tono(0xff6a5a), p.tono(rojo), p.tono(oscuro)], const [0, .5, 1]));
  p.poli(const [Offset(-44, -8), Offset(-40, -14), Offset(16, -14), Offset(20, -6)], amarillo);
  c.drawPath(ala, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..color = p.tono(0x6a0c10));
  // Cañón del poder en la punta del ala.
  p.caja(10, -27, 26, 6, 0x50565e, rad: 3);
  // Ruedas.
  for (final (a, b) in const [(Offset(-6, -14), Offset(-12, -6)), (Offset(22, -14), Offset(28, -6))]) {
    p.linea(a, b, 3, p.tono(0x40444c));
    c.drawCircle(b, 6.5, Paint()..color = const Color(0xff1c1c22));
    c.drawCircle(b, 2.6, Paint()..color = p.tono(0xc8ccd0));
  }
  // Hélice: un disco borroso y dos palas que giran.
  final g = t * 46;
  c.drawOval(const Rect.fromLTRB(70, -76, 82, -4), Paint()..color = const Color(0x33ffffff));
  for (final d in [0.0, pi]) {
    final s = sin(g + d);
    c.drawOval(Rect.fromCenter(center: Offset(76, -40 + s * 18), width: 6, height: (s * 34).abs() + 4), Paint()..color = p.tono(0x30343a));
  }
  p.poli(const [Offset(66, -50), Offset(84, -40), Offset(66, -30)], amarillo, vert: true);
  if (fogonazo > 0) p.resplandor(40, -24, 30 + fogonazo * 220, const Color(0xfffff0b0));
  if (golpe > 0) p.resplandor(-10, -40, 110, const Color(0x88fff6d0));
}

/// Casco de aviador con gafas, en las coordenadas del niño (la cara mira a la derecha).
void dibujarCascoPiloto(Pincel p, {int bufanda = 0xe8343a, double t = 0}) {
  final c = p.c;
  // Bufanda al viento.
  for (final d in [0.0, 7.0]) {
    final o = sin(t * 14 + d) * 5;
    p.poli([const Offset(-14, -98), Offset(-52, -104 + o + d), Offset(-70, -96 + o * 1.4 + d), Offset(-48, -94 + o + d), const Offset(-12, -90)], d == 0 ? bufanda : Pincelito.oscuro(bufanda, .8));
  }
  // Casco de cuero.
  final casco = Path()
    ..moveTo(-21, -104)
    ..quadraticBezierTo(-26, -150, 6, -152)
    ..quadraticBezierTo(34, -150, 32, -124)
    ..quadraticBezierTo(16, -130, 2, -128)
    ..quadraticBezierTo(-8, -126, -9, -112)
    ..quadraticBezierTo(-10, -100, -14, -94)
    ..close();
  c.drawPath(casco, Paint()..shader = Gradient.radial(const Offset(-2, -146), 46, [p.tono(0xb07a48, 1.2), p.tono(0x7a4a2a), p.tono(0x4a2c18)], const [0, .55, 1]));
  c.drawPath(
    Path()
      ..moveTo(-12, -150)
      ..quadraticBezierTo(4, -134, 2, -128),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0x66000000),
  );
  // Gafas sobre la frente.
  c.drawLine(const Offset(-16, -134), const Offset(32, -136), Paint()
    ..strokeWidth = 4
    ..color = p.tono(0x2a2a2a));
  for (final x in [10.0, 24.0]) {
    c.drawCircle(Offset(x, -137), 7, Paint()..color = p.tono(0xc8a040));
    c.drawCircle(Offset(x, -137), 5, Paint()..shader = Gradient.linear(Offset(x - 4, -141), Offset(x + 4, -133), const [Color(0xffc8f0ff), Color(0xff4a8ac0)]));
    c.drawCircle(Offset(x - 2, -139), 1.4, Paint()..color = const Color(0xffffffff));
  }
}

// ---------------- Las aves

/// Guacamaya volando: centrada, mira a la derecha, mide unos 90 con la cola.
/// [tipo]: 0 bandera (roja, amarilla y azul), 1 azul y amarilla, 2 verde y roja.
void dibujarGuacamaya(Pincel p, {required double t, int tipo = 0}) {
  final c = p.c;
  final (cuerpo, ala, punta, pecho) = switch (tipo) {
    1 => (0x2c7ad8, 0x2c6ac8, 0x1c3c98, 0xffc828),
    2 => (0xd8282c, 0x2c9a4c, 0x1c4cb0, 0xd8282c),
    _ => (0xe02a24, 0xffc828, 0x2c6ad8, 0xe02a24),
  };
  final aleteo = sin(t * 9);
  // Cola larga.
  p.poli(const [Offset(-14, -2), Offset(-62, 6), Offset(-58, 12), Offset(-12, 4)], cuerpo == 0x2c7ad8 ? cuerpo : 0xd8282c);
  p.poli(const [Offset(-16, 0), Offset(-56, 12), Offset(-48, 14), Offset(-14, 5)], punta);
  // Ala de atrás.
  p.poli([const Offset(-4, -4), Offset(-14, -4 - 30 * aleteo), Offset(10, -8 - 26 * aleteo), const Offset(10, -2)], Pincelito.oscuro(ala, .7));
  // Cuerpo y cabeza.
  p.bola(0, 0, 18, 9, cuerpo);
  p.bola(4, 4, 10, 5, pecho);
  p.bola(18, -4, 9, 8, cuerpo);
  c.drawOval(const Rect.fromLTWH(18, -9, 8, 8), Paint()..color = p.tono(0xf4f0e8));
  c.drawCircle(const Offset(22, -6), 1.8, Paint()..color = const Color(0xff10141c));
  // Pico curvo.
  p.poli(const [Offset(25, -8), Offset(34, -5), Offset(31, 2), Offset(26, 0)], tipo == 1 ? 0x2a2a2a : 0xe8dcc8);
  // Ala de adelante, con las puntas azules.
  final arriba = -34 * aleteo;
  p.poli([const Offset(-8, -2), Offset(-16, arriba), Offset(6, arriba - 4), const Offset(12, -2)], ala);
  p.poli([Offset(-16, arriba), Offset(-22, arriba - 6 * aleteo.sign), Offset(0, arriba - 9 * aleteo.sign), Offset(6, arriba - 4)], punta);
}

/// El Águila Arpía: garras en (0, 0), mira a la derecha, mide unos 190 de alto y 320 con las alas.
/// [aleteo] es el ángulo de las alas; [carga] de 0 a 1 enciende la boca antes de escupir fuego
/// y [viento] blanquea las alas antes de lanzar un tornado.
void dibujarAguila(Pincel p, {required double t, double aleteo = 0, double carga = 0, double viento = 0, double golpe = 0, bool furia = false, bool cansada = false, bool muerto = false}) {
  final c = p.c;
  const gris = 0x8a8c90, negro = 0x2a2a30, blanco = 0xf0ece4;
  void ala(double ang, double f, bool cerca) {
    c.save();
    c.translate(-10, -118);
    c.rotate(ang);
    final col = cerca ? negro : Pincelito.oscuro(negro, .7);
    // Cubiertas y plumas primarias, como dedos.
    p.poli([const Offset(0, -14), const Offset(70, -30), const Offset(150 * 1.0, -26), const Offset(150, 8), const Offset(40, 22), const Offset(0, 16)], col, vert: true, a: 1.25, z: .8);
    for (var k = 0; k < 7; k++) {
      final x = 66.0 + k * 14, l = 44.0 - (k - 3).abs() * 4;
      p.poli([Offset(x, 2), Offset(x + 8, 2), Offset(x + 16 + l * .3, 2 + l), Offset(x + 6 + l * .3, 6 + l)], k.isEven ? col : Pincelito.oscuro(col, .85));
    }
    // Barras grises por debajo.
    for (var k = 0; k < 4; k++) {
      c.drawLine(Offset(20.0 + k * 30, 12), Offset(40.0 + k * 30, 18), Paint()
        ..strokeWidth = 4
        ..color = p.tono(gris, .9 * f));
    }
    if (viento > 0) {
      c.drawPath(
        Path()..addPolygon(const [Offset(0, -14), Offset(150, -26), Offset(170, 40), Offset(40, 22)], true),
        Paint()..color = Color.fromRGBO(220, 240, 255, .55 * viento),
      );
    }
    if (furia) {
      for (var k = 0; k < 5; k++) {
        final x = 100.0 + k * 14;
        dibujarLlamaSola(c, Offset(x + 10, 46 - (k - 2).abs() * 4), 12, 24, t * 7 + k);
      }
    }
    c.restore();
  }

  final flap = muerto ? .3 : aleteo;
  ala(-2.2 + .2 + flap * .9, .7, false);
  // Cola barrada.
  p.poli(const [Offset(-46, -96), Offset(-138, -70), Offset(-134, -44), Offset(-44, -76)], gris, vert: true);
  for (final u in [.3, .55, .8]) {
    c.drawLine(Offset(-46 - 92 * u, -96 + 26 * u), Offset(-44 - 90 * u, -76 + 32 * u), Paint()
      ..strokeWidth = 7
      ..color = p.tono(negro));
  }
  // Patas: muslos emplumados y garras amarillas enormes.
  for (final (dx, f) in const [(-6.0, .8), (12.0, 1.0)]) {
    p.bola(dx, -62, 18, 24, Pincelito.oscuro(blanco, f));
    for (var k = 0; k < 6; k++) {
      c.drawCircle(Offset(dx - 8 + k % 3 * 8, -70 + k ~/ 3 * 12), 2.4, Paint()..color = p.tono(negro, .9));
    }
    miembroAve(p, Offset(dx + 4, -44), Offset(dx + 8, -14), 7, 0xe8b030);
    for (final (a, l) in const [(-.5, 18.0), (.2, 22.0), (.9, 20.0), (2.6, 14.0)]) {
      final o = Offset(dx + 8, -12), e = o + Offset(cos(a), sin(a) * .6 + .3) * l;
      p.linea(o, e, 6, p.tono(0xe8b030, f));
      p.linea(e, e + Offset(cos(a + .9), sin(a + .9)) * 8, 4, p.tono(0x18181c));
    }
  }
  // Cuerpo: espalda oscura, pecho blanco.
  p.bola(-6, -104, 50, 40, negro);
  p.bola(4, -96, 38, 34, blanco);
  // La banda negra del pecho.
  c.drawPath(
    Path()
      ..moveTo(-8, -138)
      ..quadraticBezierTo(24, -128, 44, -136)
      ..lineTo(42, -118)
      ..quadraticBezierTo(18, -108, -14, -118)
      ..close(),
    Paint()..color = p.tono(negro),
  );
  ala(-2.2 + flap, 1, true);
  // Cabeza gris con la doble cresta.
  for (final (o, a) in const [(Offset(26, -170), -2.3), (Offset(40, -172), -1.9)]) {
    p.poli([o, o + Offset(cos(a) * 34 - 6, sin(a) * 34), o + Offset(cos(a) * 30 + 6, sin(a) * 30), o + const Offset(8, 2)], negro);
  }
  p.bola(38, -148, 30, 28, gris);
  p.bola(46, -144, 18, 16, 0xb8b8bc);
  // Pico ganchudo.
  final pico = Path()
    ..moveTo(60, -158)
    ..quadraticBezierTo(84, -160, 86, -136)
    ..quadraticBezierTo(80, -146, 70, -140)
    ..lineTo(60, -140)
    ..close();
  c.drawPath(pico, Paint()..color = p.tono(0x1c1c20));
  if (carga > 0) {
    // Abre el pico: sale el resplandor del fuego.
    p.poli([const Offset(62, -140), Offset(80, -136 + 10 * carga), const Offset(64, -132)], 0x601010);
    p.resplandor(82, -136, 20 + 50 * carga, Color.fromRGBO(255, 140, 40, .9 * carga));
  }
  p.caja(56, -160, 8, 6, 0x6a6a70, rad: 2);
  // Ojo fiero bajo la ceja.
  if (cansada || muerto) {
    p.linea(const Offset(42, -154), const Offset(54, -152), 2.6, p.tono(0x101014));
    if (cansada && !muerto) {
      for (var k = 0; k < 3; k++) {
        final a = t * 4 + k * 2.1;
        c.drawCircle(Offset(40 + cos(a) * 30, -194 + sin(a) * 8), 4, Paint()..color = const Color(0xffffe060));
      }
    }
  } else {
    c.drawCircle(const Offset(49, -153), 7.5, Paint()..color = furia ? const Color(0xffff8a20) : const Color(0xfff0d8a0));
    c.drawCircle(const Offset(51, -153), 4, Paint()..color = const Color(0xff201008));
    c.drawCircle(const Offset(52, -155), 1.4, Paint()..color = const Color(0xffffffff));
    if (furia) p.resplandor(49, -153, 22, const Color(0xaaff7020));
  }
  p.poli(const [Offset(36, -164), Offset(60, -160), Offset(58, -156), Offset(38, -158)], 0x3a3a40);
  if (golpe > 0) p.resplandor(10, -110, 150, const Color(0xaafff6d0));
}

/// Pata de ave: un tubo de [a] a [b].
void miembroAve(Pincel p, Offset a, Offset b, double g, int col) => p.rama(a, b, g, g * .8, col);

/// Una sola llama pequeña (para las plumas del águila y las bolas de fuego).
void dibujarLlamaSola(Canvas c, Offset o, double w, double h, double t) {
  final m = sin(t * 3) * w * .3;
  final l = Path()
    ..moveTo(o.dx - w / 2, o.dy)
    ..quadraticBezierTo(o.dx - w * .6, o.dy - h * .5, o.dx + m, o.dy - h)
    ..quadraticBezierTo(o.dx + w * .6, o.dy - h * .5, o.dx + w / 2, o.dy)
    ..close();
  c.drawPath(l, Paint()..shader = Gradient.linear(o, o - Offset(0, h), const [Color(0xffffe080), Color(0xffff7a20), Color(0x00d02010)], const [0, .5, 1]));
}

/// Tornado de viento: centrado, de [h] de alto. Gira con [t].
void dibujarTornado(Canvas c, double h, double t, {bool mio = false}) {
  for (var k = 0; k < 9; k++) {
    final u = k / 8, y = -h / 2 + u * h, r = 12 + 44 * (1 - u) + sin(t * 9 + k) * 3;
    final x = sin(t * 6 + u * 4) * 10 * u;
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: r * 2, height: 16), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = (mio ? const Color(0xffa0e8ff) : const Color(0xffe8f0f4)).withValues(alpha: .35 + .4 * (1 - u)));
    c.drawArc(Rect.fromCenter(center: Offset(x, y), width: r * 2, height: 16), t * 8 + k, 2, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xffffffff));
  }
  // Hojas y ramitas que arrastra.
  for (var k = 0; k < 5; k++) {
    final a = t * 7 + k * 1.3, y = -h / 2 + (k * .23 + t * .4) % 1 * h;
    c.drawCircle(Offset(cos(a) * (40 - (y + h / 2) / h * 26), y), 3, Paint()..color = const Color(0xff6a8a3c));
  }
}
