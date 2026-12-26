// Pinta los dibujos de la Calle Páez y los trazos que comparten las calles (ver lib/boxeo/calle.dart).
// Los de Vista Hermosa están en pintar_vista_hermosa.dart. Solo se usa al hornear.
import 'dart:math';
import 'dart:ui';

import 'package:iguana/boxeo/calle.dart';
import 'package:iguana/boxeo/casa_mapa.dart';

part 'pintar_casa.dart';
part 'pintar_casa_barrio.dart';
part 'pintar_casa_dentro.dart';
part 'pintar_jaula.dart';
part 'pintar_vacio.dart';
part 'pintar_fabrica.dart';
part 'pintar_placa.dart';
part 'pintar_vista_hermosa.dart';
part 'pintar_vista_resto.dart';

var _azar = Random(11);
double _r([double a = 0, double b = 1]) => a + _azar.nextDouble() * (b - a);
Paint _p(int c, [double? borra]) => Paint()
  ..color = Color(c)
  ..maskFilter = borra == null ? null : MaskFilter.blur(BlurStyle.normal, borra);
Paint _raya(int c, double g) => Paint()
  ..color = Color(c)
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;
Rect _b(double x0, double y0, double x1, double y1) => Rect.fromLTRB(x0, y0, x1, y1);
Paint _baja(Rect z, List<int> colores, [List<double>? paradas]) => Paint()..shader = Gradient.linear(z.topLeft, z.bottomLeft, [for (final k in colores) Color(k)], paradas ?? [for (var i = 0; i < colores.length; i++) i / (colores.length - 1)]);
Paint _cruza(Rect z, List<int> colores, [List<double>? paradas]) => Paint()..shader = Gradient.linear(z.topLeft, z.topRight, [for (final k in colores) Color(k)], paradas ?? [for (var i = 0; i < colores.length; i++) i / (colores.length - 1)]);
int _tono(int c, double k) {
  int f(int s) => ((c >> s & 255) * k).clamp(0, 255).round();
  return c & 0xff000000 | f(16) << 16 | f(8) << 8 | f(0);
}

Future<Image> pintarCalle() {
  _azar = Random(11);
  final como = <String, void Function(Canvas, double, double)>{
    'casa': _casa,
    'muro': _muro,
    'patio': _patio,
    'rosa': _rosa,
    'concreto': _concreto,
    'turquesa': _turquesa,
    'murito': _murito,
    'crema': _crema,
    'blanco': _blanco,
    'blancoPuerta': (c, w, h) => _blanco(c, w, h, puerta: true),
    'naranja': _naranja,
    'verdeLado': _verdeLado,
    'verdeFrente': _verdeFrente,
    'hilera': _hilera,
    'fondoIzq': _fondoIzq,
    'fondoDer': _fondoDer,
    'cerroA': (c, w, h) => _cerro(c, w, h, 1),
    'cerroB': (c, w, h) => _cerro(c, w, h, 2),
    'cielo': _cielo,
    'asfalto': _asfalto,
    'tiza': _tiza,
    'acera': _acera,
    'bordillo': _bordillo,
    'teja': (c, w, h) => _teja(c, w, h, false),
    'tejaVieja': (c, w, h) => _teja(c, w, h, true),
    'moto': _moto,
    'camion': _camion,
    'carro': _carro,
    'poste': _poste,
  };
  // La de la puerta va de última: así el azar de las demás no cambia.
  final zonas = planoPaez.zonas;
  return _pintar(planoPaez, [...zonas.values.where((z) => z.nombre != 'blancoPuerta'), zonas['blancoPuerta']!], como);
}

Future<Image> _pintar(Plano plano, Iterable<Zona> zonas, Map<String, void Function(Canvas, double, double)> como) async {
  final rec = PictureRecorder(), c = Canvas(rec);
  for (final z in zonas) {
    c
      ..save()
      ..translate(z.origen.dx, z.origen.dy)
      ..clipRect(Offset.zero & Size(z.w.toDouble(), z.h.toDouble()))
      ..scale(z.w / z.ancho, z.h / z.alto);
    como[z.nombre]!(c, z.ancho, z.alto);
    c.restore();
  }
  final pic = rec.endRecording(), im = await pic.toImage(anchoCalle, plano.alto);
  pic.dispose();
  return im;
}

// --- Trazos de todos (en metros) -----------------------------------------------------------------

/// Manchas suaves de humedad y de sol.
void _manchas(Canvas c, Rect z, int n, int color, double tam, {double alfa = .12}) {
  c
    ..save()
    ..clipRect(z);
  for (var i = 0; i < n; i++) {
    final t = tam * _r(.4, 1.5);
    c.drawOval(
      Rect.fromCenter(center: Offset(_r(z.left, z.right), _r(z.top, z.bottom)), width: t * _r(.7, 2), height: t),
      Paint()
        ..color = Color(color).withValues(alpha: alfa * _r(.3, 1))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, t * .3),
    );
  }
  c.restore();
}

/// Chorreras que bajan desde [y].
void _chorreras(Canvas c, double x0, double x1, double y, double largo, int n, int color) {
  for (var i = 0; i < n; i++) {
    final x = _r(x0, x1), z = _b(x, y, x + _r(.02, .09), y + largo * _r(.3, 1));
    c.drawRect(
      z,
      _baja(z, [(_r(.12, .45) * 255).round() << 24 | color & 0xffffff, color & 0xffffff])..maskFilter = const MaskFilter.blur(BlurStyle.normal, .018),
    );
  }
}

void _grano(Canvas c, Rect z, int n, double tam, double alfa) {
  for (var i = 0; i < n; i++) {
    c.drawCircle(Offset(_r(z.left, z.right), _r(z.top, z.bottom)), tam * _r(.4, 1.2), Paint()..color = Color(_azar.nextBool() ? 0xffffffff : 0xff000000).withValues(alpha: alfa * _azar.nextDouble()));
  }
}

void _grieta(Canvas c, Offset o, double a, double largo, double g, int color, {int ramas = 2}) {
  final r = Path()..moveTo(o.dx, o.dy);
  var p = o;
  for (var l = 0.0; l < largo;) {
    final s = _r(.05, .16);
    a += _r(-.55, .55);
    p += Offset(cos(a), sin(a)) * s;
    l += s;
    r.lineTo(p.dx, p.dy);
    if (ramas > 0 && _azar.nextDouble() < .10) _grieta(c, p, a + (_azar.nextBool() ? 1 : -1) * _r(.6, 1.3), largo * _r(.25, .5), g * .7, color, ramas: ramas - 1);
  }
  c.drawPath(r, _raya(color, g));
}

/// Ladrillos: filas corridas, cada uno de su tono.
void _ladrillos(Canvas c, Path forma, int base, int junta, {double w = .22, double h = .075}) {
  final z = forma.getBounds();
  c
    ..save()
    ..clipPath(forma)
    ..drawRect(z, _p(junta));
  for (var f = 0; z.top + f * h < z.bottom; f++) {
    for (var x = z.left - (f.isOdd ? w / 2 : 0); x < z.right; x += w) {
      c.drawRect(Rect.fromLTWH(x + .006, z.top + f * h + .006, w - .012, h - .012), _p(_tono(base, _r(.72, 1.2))));
    }
  }
  c.restore();
}

/// Piedras irregulares.
void _piedras(Canvas c, Rect z, int base, int junta, double tam) {
  c
    ..save()
    ..clipRect(z)
    ..drawRect(z, _p(junta));
  for (var y = z.top; y < z.bottom + tam; y += tam * .62) {
    for (var x = z.left - _r(0, tam); x < z.right + tam; x += tam * .86) {
      final o = Offset(x + _r(-.2, .2) * tam, y + _r(-.15, .15) * tam), n = 6 + _azar.nextInt(3), w = tam * _r(.42, .56), h = tam * _r(.27, .37);
      final r = Path()
        ..addPolygon([
          for (var i = 0; i < n; i++)
            () {
              final a = i / n * 2 * pi + _r(-.2, .2);
              return o + Offset(cos(a) * w, sin(a) * h);
            }(),
        ], true);
      c
        ..drawPath(r.shift(Offset(0, tam * .05)), _p(_tono(junta, .7)))
        ..drawPath(r, _baja(Rect.fromCenter(center: o, width: w * 2, height: h * 2), [_tono(base, _r(1.0, 1.2)), _tono(base, _r(.72, .9))]));
    }
  }
  c.restore();
}

/// Barrotes de una reja, con su brillo.
void _barrotes(Canvas c, Rect z, double paso, int color, double g, {int travesanos = 2}) {
  for (var x = z.left + paso / 2; x < z.right; x += paso) {
    c
      ..drawLine(Offset(x, z.top), Offset(x, z.bottom), _raya(_tono(color, .55), g))
      ..drawLine(Offset(x - g * .18, z.top), Offset(x - g * .18, z.bottom), _raya(color, g * .55));
  }
  for (var i = 0; i < travesanos; i++) {
    final y = z.top + z.height * (i + .5) / travesanos;
    c.drawLine(Offset(z.left, y), Offset(z.right, y), _raya(_tono(color, .9), g * 1.3));
  }
}

/// Los rizos de hierro que llevan arriba las rejas.
void _rizos(Canvas c, double x0, double x1, double y, double t, int color, double g) {
  for (var x = x0 + t; x < x1 - t * .5; x += t * 2) {
    for (final l in const [-1.0, 1.0]) {
      c.drawPath(
        Path()
          ..moveTo(x, y + t * 1.6)
          ..cubicTo(x + l * t, y + t, x + l * t * 1.1, y - t * .4, x + l * t * .45, y - t * .2)
          ..cubicTo(x + l * t * .1, y, x + l * t * .35, y + t * .5, x + l * t * .6, y + t * .2),
        _raya(color, g),
      );
    }
  }
}

/// Matas y copas de árbol: muchas hojas, oscuras abajo y claras arriba.
void _follaje(Canvas c, Offset o, double w, double h, int color, int n, double hoja) {
  for (var i = 0; i < n; i++) {
    final a = _r(0, 2 * pi), k = sqrt(_azar.nextDouble()) * (.84 + .16 * sin(a * 5 + o.dx)), q = o + Offset(cos(a) * w / 2 * k, sin(a) * h / 2 * k);
    final luz = .42 + .85 * i / n * (.55 - .45 * sin(a) * k) + _r(-.08, .08);
    c
      ..save()
      ..translate(q.dx, q.dy)
      ..rotate(_r(0, pi))
      ..drawOval(Rect.fromCenter(center: Offset.zero, width: hoja * _r(.8, 1.7), height: hoja * _r(.5, .9)), _p(_tono(color, luz.clamp(.25, 1.35))))
      ..restore();
  }
}

/// Sombra suave que baja desde el borde de arriba de [z].
void _sombra(Canvas c, Rect z, [double alfa = .5]) => c.drawRect(z, _baja(z, [(alfa * 255).round() << 24 | 0x0e1222, 0x000e1222]));

/// Lo sucio que está todo al pie de las paredes.
void _pie(Canvas c, double w, double h, [double alto = .16]) {
  final z = _b(0, h - alto, w, h);
  c.drawRect(z, _baja(z, const [0x00241e1c, 0xaa241e1c]));
}

/// Tejas vistas de frente: una fila de medias cañas.
void _cana(Canvas c, Rect z, double l, List<int> colores) {
  for (var x = z.left; x < z.right; x += l) {
    final q = _b(x, z.top, min(z.right, x + l), z.bottom);
    c.drawRect(q, _cruza(q, colores));
  }
}

void _ventana(Canvas c, Rect z, int marco, int vidrio, {int? reja, double paso = .11}) {
  c
    ..drawRect(z.inflate(.05), _p(marco))
    ..drawRect(z, _baja(z, [_tono(vidrio, 1.25), _tono(vidrio, .65)]))
    ..drawRect(_b(z.left, z.top, z.right, z.top + .06), _p(0x66000000));
  if (reja != null) _barrotes(c, z.inflate(.03), paso, reja, .022);
}

// --- La casa blanca (foto 1, en los puntos de la foto) -----------------------------------------------

void _casa(Canvas c, double w, double h) {
  c
    ..scale(w / 705, h / 411)
    ..translate(-10, -195);
  const pared = 0xffc3c7d6;
  final todo = _b(10, 195, 715, 606);
  c.drawRect(todo, _baja(todo, const [0xffc6ccda, 0xffc3c6d8, 0xffc9c8da, 0xffb3b7c6]));
  // Desconchados y humedad.
  for (var i = 0; i < 70; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(_r(180, 480), _r(255, 288)), width: _r(6, 40), height: _r(4, 14)), _p(_azar.nextBool() ? 0x2290b8d8 : 0x33e8edf4, 3));
  }
  for (var i = 0; i < 110; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(_r(10, 715), _r(196, 600)), width: _r(10, 80), height: _r(8, 50)), _p(const [0x0c5a6070, 0x10ffffff, 0x0cb08a98, 0x0a7090b0][_azar.nextInt(4)], 9));
  }
  // Lo alto de la pared, negro de los años.
  c.drawPath(
    Path()..addPolygon([const Offset(10, 190), for (var x = 10.0; x <= 715; x += 7) Offset(x, 197 + _r(0, 9)), const Offset(715, 190)], true),
    _p(0xff4a4a4c),
  );
  for (var i = 0; i < 90; i++) {
    final x = _r(10, 715), z = _b(x, 198, x + _r(1, 7), 198 + _r(8, 60));
    c.drawRect(z, _baja(z, [(_r(.1, .5) * 255).round() << 24 | 0x3c4048, 0x003c4048])..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1));
  }
  // Los bloques calados.
  for (final (x0, x1, y0, y1) in const [(72.0, 214.0, 226.0, 275.0), (487.0, 601.0, 245.0, 286.0)]) {
    final bw = (x1 - x0) / 3, bh = (y1 - y0) / 2;
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 2; j++) {
        final z = Rect.fromLTWH(x0 + i * bw + 2, y0 + j * bh + 1.5, bw - 4, bh - 3);
        c
          ..save()
          ..clipRect(z)
          ..drawRect(z, _p(0xff20242c))
          ..drawLine(z.topLeft, z.bottomRight, _raya(0xffb9bfcc, 4.2))
          ..drawLine(z.topRight, z.bottomLeft, _raya(0xffcdd2dc, 4.2))
          ..restore()
          ..drawRect(z, _raya(0xffd5d9e2, 1.6));
      }
    }
  }
  // Sombra del alero (las tejas van aparte, salidas de la pared).
  _sombra(c, _b(10, 308, 715, 344), .42);
  c
    ..drawRect(_b(188, 314, 207, 324), _p(0xff2b2a2c))
    ..drawLine(const Offset(10, 326), const Offset(715, 330), _raya(0x557f8698, 1.4));
  // Las columnas de los lados.
  for (final (x, l) in const [(10.0, 22.0), (704.0, 703.0)]) {
    c
      ..drawRect(_b(x, 320, x + 12, 606), _p(0x33ffffff))
      ..drawLine(Offset(l, 320), Offset(l, 606), _raya(0x66666c7e, 1.2));
  }
  // La puerta: el hueco de arriba tapiado, el fondo oscuro y la reja blanca.
  c
    ..drawRect(_b(82, 345, 212, 388), _p(0xffbcc0d0))
    ..drawRect(_b(82, 345, 212, 388), _raya(0x887a8092, 1.2))
    ..drawRect(_b(86, 392, 212, 590), _p(0xff10131a))
    ..drawRect(_b(94, 440, 108, 586), _p(0xff2a2e38, 2))
    ..drawRect(_b(86, 392, 212, 590), _raya(0xff8e8f94, 3));
  for (var i = 0; i < 8; i++) {
    final x = 112 + i * 13.0;
    c
      ..drawLine(Offset(x + 1, 398), Offset(x + 1, 586), _raya(0xff55565c, 5))
      ..drawLine(Offset(x, 398), Offset(x, 586), _raya(0xffd2d1cc, 3.2));
  }
  for (final y in const [399.0, 508.0, 584.0]) {
    c.drawLine(Offset(110, y), Offset(208, y), _raya(0xffc9c7c0, 4.5));
  }
  c
    ..drawRect(_b(112, 500, 128, 516), _p(0xffb3a68a))
    ..drawCircle(const Offset(120, 508), 2.4, _p(0xff2a2620))
    // El adorno de la pared.
    ..drawOval(_b(277, 360, 299, 382), _p(0xff3d4436))
    ..drawOval(_b(281, 363, 295, 374), _p(0xff77806a, 1))
    ..drawOval(_b(282, 372, 293, 379), _p(0xff6d3f3a, 1))
    // La ventana con su reja de hierro.
    ..drawRect(_b(478, 334, 620, 482), _p(0xffd3cfd0))
    ..drawRect(_b(486, 342, 611, 474), _p(0xff3b4a4e));
  for (final z in [_b(490, 347, 538, 467), _b(549, 347, 605, 467)]) {
    c
      ..drawRect(z, _baja(z, const [0xff55686a, 0xff3c5050, 0xff6a7c7a]))
      ..drawRect(z, _raya(0xff9a948e, 3));
    for (var y = 356.0; y < 466; y += 9) {
      c.drawLine(Offset(z.left + 2, y), Offset(z.right - 2, y), _raya(0x33182224, 1.2));
    }
  }
  c.drawRect(_b(538, 342, 549, 474), _p(0xffaaa39c));
  const hierro = 0xff453c40;
  c.drawRect(_b(482, 338, 616, 478), _raya(hierro, 2.6));
  for (final x in const [505.0, 527.0, 571.0, 593.0]) {
    c.drawLine(Offset(x, 338), Offset(x, 478), _raya(hierro, 1.7));
  }
  for (final y in const [366.0, 450.0]) {
    c.drawLine(Offset(482, y), Offset(616, y), _raya(hierro, 1.7));
  }
  for (final t in const [12.0, 26.0, 42.0]) {
    c.drawPath(Path()..addPolygon([Offset(549, 408 - t), Offset(549 + t, 408), Offset(549, 408 + t), Offset(549 - t, 408)], true), _raya(hierro, 1.8));
  }
  for (final x in const [493.0, 605.0]) {
    for (final y in const [380.0, 408.0, 436.0]) {
      c.drawCircle(Offset(x, y), 7, _raya(hierro, 1.5));
    }
  }
  c.drawLine(const Offset(480, 483), const Offset(620, 483), _raya(0x665a6074, 3));
  // El zócalo de piedra pintada.
  _piedras(c, _b(214, 552, 715, 606), 0xff9eabbc, 0xff6d7888, 22);
  _piedras(c, _b(10, 540, 84, 606), 0xff9eabbc, 0xff6d7888, 22);
  c
    ..drawPath(Path()..addPolygon([const Offset(214, 540), for (var x = 214.0; x <= 716; x += 10) Offset(x, 552 + _r(0, 9)), const Offset(716, 540)], true), _p(pared))
    ..drawPath(Path()..addPolygon(const [Offset(212, 536), Offset(240, 556), Offset(252, 606), Offset(212, 606)], true), _p(0xaa6a6a70, 4))
    ..drawRect(_b(10, 594, 715, 606), _baja(_b(10, 594, 715, 606), const [0x00302c2c, 0xaa302c2c]));
}

// --- El muro de ladrillo con arcos (foto 2) --------------------------------------------------------

void _muro(Canvas c, double w, double h) {
  const ladrillo = 0xff8a4636, junta = 0xff59382f, hierro = 0xff39424c, lamina = 0xff6f8294;
  // Los huecos: de izquierda a derecha, portón, arco, puerta, arco y portón grande.
  Path hueco(double x0, double x1, double y0, double y1, double ra, double rb, [double abajo = 0]) => Path()
    ..addRRect(RRect.fromRectAndCorners(_b(x0, y0, x1, y1), topLeft: Radius.circular(ra), topRight: Radius.circular(rb), bottomLeft: Radius.circular(ra * abajo), bottomRight: Radius.circular(rb * abajo)));
  final huecos = [hueco(.62, 2.42, .60, h, .42, .42), hueco(2.86, 3.80, .58, 2.12, .40, .30, .8), hueco(4.18, 4.95, .62, h, 0, 0), hueco(5.28, 6.34, .58, 2.12, .34, .44, .8), hueco(6.74, 8.84, .56, h, .55, .10)];
  var muro = Path()..addRect(_b(0, .20, w, h));
  for (final a in huecos) {
    muro = Path.combine(PathOperation.difference, muro, a);
  }
  // Las rejas, detrás del ladrillo.
  for (final (i, a) in huecos.indexed) {
    final z = a.getBounds(), porton = i.isEven;
    c
      ..save()
      ..clipPath(a);
    _barrotes(c, _b(z.left, z.top, z.right, porton ? z.bottom - .78 : z.bottom), .105, hierro, .022, travesanos: 1);
    _rizos(c, z.left, z.right, z.top + .20, .13, hierro, .018);
    if (porton) {
      // Las láminas de abajo, con su rejilla.
      final l = _b(z.left, z.bottom - .80, z.right, z.bottom - .06), n = (l.width / .52).round();
      c.drawRect(l, _p(lamina));
      for (var k = 0; k < n; k++) {
        for (var j = 0; j < 2; j++) {
          final q = _b(l.left + l.width * k / n + .035, l.top + .37 * j + .035, l.left + l.width * (k + 1) / n - .035, l.top + .37 * (j + 1) - .025);
          c.drawRect(q, _p((k + j).isOdd ? 0xff8b8272 : 0xff5c6c7c));
          for (var y = q.top + .03; y < q.bottom; y += .042) {
            c.drawLine(Offset(q.left, y), Offset(q.right, y), _raya(0x77202830, .013));
          }
        }
      }
      c.drawRect(l, _raya(_tono(lamina, .7), .03));
      final hojas = i == 2 ? 2 : 1;
      for (var k = 0; k <= hojas; k++) {
        final x = z.left + .03 + (z.width - .06) * k / hojas;
        c.drawLine(Offset(x, z.top), Offset(x, z.bottom), _raya(_tono(lamina, .85), .05));
      }
    } else {
      _rizos(c, z.left, z.right, z.bottom - .42, .13, hierro, .018);
    }
    c.restore();
  }
  // Un bajante blanco, al final del portón grande.
  c
    ..drawLine(const Offset(8.62, .75), const Offset(8.62, 3.0), _raya(0xff9aa0a6, .10))
    ..drawLine(const Offset(8.60, .75), const Offset(8.60, 3.0), _raya(0xffe2e4e6, .055));
  _ladrillos(c, muro, ladrillo, junta);
  // El grueso de los arcos.
  for (final a in huecos) {
    c
      ..save()
      ..clipPath(muro)
      ..drawPath(a, _raya(0xffa65b46, .13))
      ..drawPath(a.shift(const Offset(.02, .03)), _raya(0x66201010, .035))
      ..restore();
  }
  // Las dos jardineras con su losa.
  for (final (x0, x1) in const [(2.66, 4.02), (5.10, 6.58)]) {
    _ladrillos(c, Path()..addRect(_b(x0, 2.08, x1, h)), _tono(ladrillo, 1.06), junta);
    final q = _b(x0 + .16, 2.36, x1 - .16, 2.80);
    c
      ..drawRect(_b(x0, 2.06, x1, 2.15), _p(0xffa8604a))
      ..drawRect(_b(x0, 2.15, x1, 2.20), _p(0x55100808))
      ..drawRect(q, _p(0xffb5aa9c))
      ..save()
      ..clipRect(q);
    for (var x = q.left; x < q.right; x += .11) {
      for (var y = q.top; y < q.bottom; y += .11) {
        c.drawPath(Path()..addPolygon([Offset(x + .055, y + .01), Offset(x + .10, y + .055), Offset(x + .055, y + .10), Offset(x + .01, y + .055)], true), _p(_tono(0xff9c8c7c, _r(.8, 1.15))));
      }
    }
    c
      ..restore()
      ..drawRect(q, _raya(0x66302018, .02));
  }
  _follaje(c, const Offset(5.68, 1.95), .95, .34, 0xff5f8a44, 520, .05);
  _follaje(c, const Offset(3.30, 2.02), .5, .16, 0xff567a42, 160, .05);
  // La sombra de las tejas y lo sucio, solo sobre el ladrillo.
  c
    ..save()
    ..clipPath(muro);
  _sombra(c, _b(0, .20, w, .50), .55);
  _chorreras(c, 0, w, .3, .7, 26, 0xff2a1a18);
  _pie(c, w, h);
  c.restore();
}

/// Lo que se ve por las rejas y por encima del muro: la casa, el balcón con la ropa y la mata de mango.
void _patio(Canvas c, double w, double h) {
  double y(double alto) => h - alto;
  _follaje(c, Offset(w * .74, y(6.0)), 4.0, 3.0, 0xff5c8148, 5200, .13);
  _follaje(c, Offset(w * .66, y(5.6)), 2.2, 1.9, 0xff6d9450, 1600, .12);
  // El segundo piso.
  c.drawRect(_b(0, y(5.0), w, h), _p(0xff8d8884));
  _manchas(c, _b(0, y(5), w, y(3)), 40, 0xff3c4048, .6);
  _ladrillos(c, Path()..addRect(_b(1.4, y(4.75), 4.2, y(3.9))), 0xff8a5a4a, 0xff6e5a50);
  _ventana(c, _b(2.1, y(4.45), 3.4, y(3.55)), 0xff6a4a3a, 0xff3a3a40, reja: 0xff3a3c42);
  // El balcón techado y en sombra, con la ropa tendida.
  c
    ..drawRect(_b(4.6, y(5.0), w, y(3.35)), _p(0xff3c3b42))
    ..drawRect(_b(7.5, y(4.6), 8.1, y(3.9)), _p(0xff6d4a3a))
    ..drawRect(_b(4.5, y(5.25), w, y(4.98)), _p(0xff767a80))
    ..drawRect(_b(4.5, y(5.25), w, y(5.19)), _p(0xffa4a8ac))
    ..drawRect(_b(4.45, y(5.0), 4.72, y(3.2)), _p(0xffa2a09c))
    ..drawRect(_b(9.0, y(5.0), 9.25, y(3.2)), _p(0xff9a9894));
  const ropa = [0xffc9d8ee, 0xff9fb8dc, 0xffe6e8ee, 0xff6f86b4, 0xffd8c8d4];
  for (var i = 0; i < 9; i++) {
    final x = 4.9 + i * .31;
    c.drawPath(Path()..addPolygon([Offset(x, y(4.12)), Offset(x + .29, y(4.10)), Offset(x + .27, y(_r(3.55, 3.75))), Offset(x + .02, y(_r(3.55, 3.75)))], true), _p(_tono(ropa[i % 5], .85)));
  }
  _barrotes(c, _b(1.2, y(4.0), w, y(3.15)), .11, 0xff4a4c54, .02);
  _rizos(c, 1.2, w, y(3.75), .14, 0xff4a4c54, .016);
  _follaje(c, Offset(7.0, y(4.25)), 1.7, 1.5, 0xff86a860, 1100, .09);
  // El techito de tejas del frente y la pared rosada.
  _cana(c, _b(0, y(3.15), w, y(2.75)), .16, const [0xff6e4a40, 0xffa87a68, 0xff5c3c36]);
  final pared = _b(0, y(2.75), w, h);
  c.drawRect(pared, _baja(pared, const [0xff6a5450, 0xffb08e86, 0xff9a7c76], const [0, .35, 1]));
  _manchas(c, pared, 30, 0xff402c2c, .6);
  // A la izquierda, la pared gris de bloques.
  c.drawRect(_b(0, y(2.75), 2.6, h), _p(0xff5c6068));
  for (var yy = 0.0; yy < 2.7; yy += .2) {
    c.drawLine(Offset(0, y(yy)), Offset(2.6, y(yy)), _raya(0x55303440, .015));
  }
  _ventana(c, _b(3.2, y(2.0), 4.3, y(1.0)), 0xff5c4036, 0xff2c2e34, reja: 0xffa8a8a4);
  // Puerta de madera con su vidrio, y las dos columnas blancas.
  c
    ..drawRect(_b(8.0, y(2.15), 8.9, h), _p(0xff4a2e26))
    ..drawRect(_b(8.12, y(2.0), 8.78, y(1.25)), _p(0xff20242a))
    ..drawRect(_b(8.15, y(1.1), 8.75, y(.2)), _p(0xff5e3c30));
  _barrotes(c, _b(8.12, y(2.0), 8.78, y(1.25)), .10, 0xff8a8478, .02);
  for (final x in const [5.3, 7.2]) {
    final z = _b(x, y(2.75), x + .24, h);
    c
      ..drawRect(z, _cruza(z, const [0xff8f9094, 0xffe2e2e0, 0xff9a9a9e]))
      ..drawRect(_b(x - .05, y(.35), x + .29, h), _p(0xffb4b2b0));
  }
  // Matas del patio y un tanque tapado.
  _follaje(c, Offset(5.1, y(1.2)), 1.5, 2.0, 0xff4c7040, 1300, .09);
  _follaje(c, Offset(3.0, y(.9)), 1.3, 1.3, 0xff48683c, 800, .09);
  c
    ..drawRRect(RRect.fromRectAndRadius(_b(3.9, y(1.1), 4.9, h), const Radius.circular(.12)), _p(0xff49525e))
    ..drawOval(_b(3.88, y(1.2), 4.92, y(1.0)), _p(0xff76818e));
  _sombra(c, _b(0, y(2.75), w, y(1.9)), .55);
}

// --- Las demás casas ---------------------------------------------------------------------------------

/// Cerámica: baldosas de [l] metros con su veta.
void _ceramica(Canvas c, Path f, double l, int color, int junta) {
  final z = f.getBounds();
  c
    ..save()
    ..clipPath(f)
    ..drawRect(z, _p(junta));
  for (var x = z.left; x < z.right; x += l) {
    for (var y = z.top; y < z.bottom; y += l) {
      final q = Rect.fromLTWH(x, y, l, l);
      c
        ..drawRect(q.deflate(.008), _p(_tono(color, _r(.93, 1.07))))
        ..drawLine(q.topLeft + Offset(l * .2, l * .2), q.topRight + Offset(-l * .25, l * .3), _raya(0x30ffffff, .03))
        ..drawLine(q.centerLeft + Offset(l * .15, l * .2), q.centerRight + Offset(-l * .2, l * .1), _raya(0x20302020, .03));
    }
  }
  c.restore();
}

void _rosa(Canvas c, double w, double h) {
  double y(double a) => h - a;
  // Arriba: pared blanca al fondo del balcón, en la sombra del techo.
  final balcon = _b(0, y(5.0), w, y(3.7));
  c
    ..drawRect(_b(0, 0, w, h), _p(0xff8e9299))
    ..drawRect(balcon, _baja(balcon, const [0xff5c6470, 0xffb9bdc6]));
  _ventana(c, _b(5.6, y(4.7), 6.2, y(3.72)), 0xff4a3832, 0xff2c2624);
  _ventana(c, _b(2.6, y(4.6), 3.3, y(3.75)), 0xff4a3832, 0xff2c2624);
  // Losa con vigas azules y el canal blanco.
  c
    ..drawRect(_b(8.3, y(5.1), w, y(3.0)), _p(0xff74777c))
    ..drawRect(_b(0, 0, w, y(5.05)), _p(0xff5a7f9e))
    ..drawRect(_b(0, 0, w, .12), _p(0xffe0e2e4))
    ..drawRect(_b(0, .12, w, .17), _p(0xff8f979e));
  for (var x = .3; x < w; x += .95) {
    c.drawLine(Offset(x, .2), Offset(x + .25, .62), _raya(0xff39424c, .05));
  }
  _ceramica(c, Path()..addRect(_b(0, y(3.75), w, y(2.75))), .30, 0xffcda18c, 0xffb08470);
  // Abajo: los huecos con reja y lo que hay detrás.
  final huecos = [_b(.5, y(2.35), 2.5, y(.75)), _b(3.1, y(2.4), 5.2, y(.75)), _b(5.75, y(2.4), 7.1, y(.12)), _b(8.2, y(2.05), 8.95, y(.12))];
  c.drawRect(_b(0, y(2.75), w, h), _p(0xff4b4547));
  _ventana(c, _b(3.6, y(2.1), 4.5, y(1.2)), 0xffcfc8c2, 0xff33363c);
  _ventana(c, _b(1.1, y(2.1), 1.8, y(1.2)), 0xffcfc8c2, 0xff33363c);
  c
    ..drawRect(_b(6.1, y(2.1), 6.8, h), _p(0xff5c3a2c))
    ..drawRect(_b(8.2, y(2.05), 8.95, h), _p(0xff39302e));
  for (final a in huecos.take(3)) {
    _barrotes(c, a, .12, 0xffd8d8d4, .022);
    _rizos(c, a.left, a.right, a.top + .2, .14, 0xffd8d8d4, .016);
  }
  final formas = [for (final (i, a) in huecos.indexed) Path()..addRRect(RRect.fromRectAndRadius(a, Radius.circular(i == 0 ? a.height * .3 : .05)))];
  var abajo = Path()..addRect(_b(0, y(2.75), w, h));
  for (final f in formas) {
    abajo = Path.combine(PathOperation.difference, abajo, f);
  }
  _ceramica(c, abajo, .30, 0xffcda18c, 0xffb08470);
  for (final f in formas) {
    c.drawPath(f, _raya(0x66402820, .03));
  }
  c
    ..drawRect(_b(5.7, y(.30), 7.2, h), _p(0xff9c5236))
    ..drawRect(_b(5.7, y(.30), 7.2, y(.24)), _p(0xffc07050));
  _sombra(c, _b(0, y(2.75), w, y(2.45)), .35);
  _manchas(c, _b(0, y(2.7), w, h), 26, 0xff5a3a30, .5);
  _chorreras(c, 0, w, y(3.75), .6, 24, 0xff5a4038);
  _pie(c, w, h, .22);
}

void _concreto(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff747c88));
  _manchas(c, z, 60, 0xff30343c, 1.0);
  _manchas(c, z, 40, 0xffb8c0c8, .8);
  for (var y = .4; y < h; y += .9) {
    c.drawLine(Offset(0, y), Offset(w, y), _raya(0x33222630, .03));
  }
  _chorreras(c, 0, w, 0, 2.4, 34, 0xff22262c);
  c.drawRect(_b(0, 0, w, .14), _p(0xff3c4450));
}

void _turquesa(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final pared = _b(0, .25, w, h);
  c.drawRect(pared, _baja(pared, const [0xff2a93a4, 0xff1f8496, 0xff176a7c]));
  _manchas(c, pared, 50, 0xff0c4454, .7);
  _cana(c, _b(0, 0, w, .32), .2, const [0xff6c4a40, 0xffb58872, 0xff5a3c34]);
  _sombra(c, _b(0, .32, w, .62), .5);
  for (final x in const [.25, .75, 3.6, 4.1]) {
    final z = _b(x, y(2.85), x + .42, y(2.5));
    c
      ..drawRect(z, _p(0xff17303a))
      ..drawCircle(z.center, .13, _raya(0xffd6dadc, .05))
      ..drawRect(z, _raya(0xffc8d0d2, .035));
  }
  _ventana(c, _b(.5, y(2.2), 1.7, y(1.05)), 0xff17303a, 0xff2c3438, reja: 0xff1c2024);
  _ventana(c, _b(3.9, y(2.2), 5.2, y(1.05)), 0xff17303a, 0xff2c3438, reja: 0xff1c2024);
  c.drawRect(_b(2.35, y(2.15), 3.2, h), _p(0xff4a2c20));
  _barrotes(c, _b(2.35, y(2.15), 3.2, h), .12, 0xff20242a, .025);
  _follaje(c, Offset(.6, y(.95)), 1.4, .9, 0xff4f8048, 700, .09);
  _follaje(c, Offset(5.0, y(.9)), 1.2, .8, 0xff5a8a4c, 500, .09);
}

void _murito(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff18a0b4, 0xff0f7f94, 0xff0b6376]));
  _manchas(c, z, 30, 0xff063c4a, .4);
  c
    ..drawRect(_b(0, 0, w, .10), _p(0xff3fbccb))
    ..drawRect(_b(0, .10, w, .13), _p(0x55042c38))
    // La reja de la entrada.
    ..drawRect(_b(2.4, 0, 3.3, h), _p(0xff0c3a46));
  _barrotes(c, _b(2.4, 0, 3.3, h), .11, 0xffd6dcdc, .026);
  _pie(c, w, h);
}

void _crema(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final todo = _b(0, 0, w, h);
  c.drawRect(todo, _baja(todo, const [0xffcfcbbd, 0xffd9d4c4, 0xffc6c1b2]));
  _manchas(c, todo, 46, 0xff8a8270, .7);
  _sombra(c, _b(0, .18, w, .55), .45);
  _piedras(c, _b(0, y(.95), w, h), 0xff74757e, 0xff45464e, .34);
  for (final x in const [1.1, 4.1, 7.2]) {
    final z = _b(x, y(2.75), x + 1.15, y(.22));
    // El marco de piedra y la puerta de hierro blanca.
    _piedras(c, z.inflate(.17), 0xff85827e, 0xff5a5854, .20);
    c
      ..drawRect(z, _p(0xff62666e))
      ..drawRect(_b(x - .32, y(3.12), x + 1.47, y(2.98)), _p(0xffe4e0d4))
      ..drawRect(_b(x - .32, y(2.98), x + 1.47, y(2.92)), _p(0x55302c28));
    _barrotes(c, z, .105, 0xffe6e8ec, .042, travesanos: 3);
    c
      ..drawRect(z, _raya(0xffd4d6da, .05))
      ..drawRect(_b(x + .95, y(1.45), x + 1.08, y(1.25)), _p(0xff8a7a50));
  }
  _chorreras(c, 0, w, .2, 1.5, 22, 0xff7aa0a0);
  _pie(c, w, h);
}

void _blanco(Canvas c, double w, double h, {bool puerta = false}) {
  double y(double a) => h - a;
  final todo = _b(0, 0, w, h);
  c.drawRect(todo, _baja(todo, const [0xffb8b6b4, 0xffc9c5c2, 0xffada8a4]));
  _manchas(c, todo, 60, 0xff6a6660, .7);
  _chorreras(c, 0, w, 0, 1.6, 44, 0xff44464a);
  c
    ..drawRect(_b(0, 0, w, .12), _p(0xff6a6866))
    ..drawRect(_b(0, y(.45), w, h), _p(0x55605850));
  // Portón de lámina (o la puerta vieja) y una ventana.
  if (puerta) {
    _puertaVieja(c, _b(1.75, y(2.25), 2.95, y(.10)));
  } else {
    final z = _b(1.0, y(2.4), 3.6, y(.12));
    c.drawRect(z, _p(0xff7c8890));
    for (var x = z.left; x < z.right; x += .13) {
      c.drawLine(Offset(x, z.top), Offset(x, z.bottom), _raya(0x55303840, .03));
    }
    c.drawRect(z, _raya(0xff565e66, .06));
  }
  _ventana(c, _b(5.0, y(2.2), 6.6, y(1.1)), 0xffd8d4d0, 0xff3c444a, reja: 0xff33363c);
  _pie(c, w, h);
}

/// Puerta de tablas de madera marrón, gastada por el sol y la lluvia, con su marco.
void _puertaVieja(Canvas c, Rect z) {
  c
    ..drawRect(z.inflate(.16), _p(0x66302820)..maskFilter = const MaskFilter.blur(BlurStyle.normal, .06))
    ..drawRect(_b(z.left - .12, z.top - .12, z.right + .12, z.bottom), _p(0xff4a2c1a))
    ..drawRect(_b(z.left - .12, z.top - .12, z.right + .12, z.top - .08), _p(0xff7c5434));
  const n = 6;
  final t = z.width / n;
  for (var i = 0; i < n; i++) {
    final r = _b(z.left + i * t, z.top, z.left + (i + 1) * t, z.bottom);
    c.drawRect(r, _baja(r, const [[0xff6e4426, 0xff7d5030, 0xff5a3820], [0xff7a4c2a, 0xff875834, 0xff634026], [0xff633c22, 0xff74492b, 0xff50311c]][i % 3]));
    // Las vetas.
    for (var k = 0; k < 9; k++) {
      final x = _r(r.left + .02, r.right - .02), y0 = _r(r.top, r.bottom - .3);
      c.drawLine(Offset(x, y0), Offset(x + _r(-.01, .01), min(r.bottom, y0 + _r(.3, 1.2))), _raya(_azar.nextBool() ? 0x553a2010 : 0x44b08458, .012));
    }
    c.drawLine(r.topLeft, r.bottomLeft, _raya(0xff2c1a0e, .02));
  }
  // Los tres travesaños, con sus clavos.
  for (final a in const [.10, .48, .86]) {
    final r = _b(z.left + .03, z.top + z.height * a, z.right - .03, z.top + z.height * a + .15);
    c
      ..drawRect(r.translate(0, .03), _p(0x77201208))
      ..drawRect(r, _baja(r, const [0xff8e5e38, 0xff6a4226]));
    for (var i = 0; i < n; i++) {
      c.drawCircle(Offset(z.left + (i + .5) * t, r.center.dy), .014, _p(0xff2a1c14));
    }
  }
  // La madera podrida de abajo, la cerradura y el pomo.
  final pie = _b(z.left, z.bottom - .35, z.right, z.bottom);
  c
    ..drawRect(pie, _baja(pie, const [0x00201208, 0xaa201208]))
    ..drawRect(_b(z.right - .17, z.center.dy - .02, z.right - .08, z.center.dy + .16), _p(0xff3a342c))
    ..drawCircle(Offset(z.right - .125, z.center.dy + .04), .035, _p(0xffb0935a));
}

void _naranja(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final casa = _b(0, 0, 5.2, h), tapia = _b(5.2, .3, w, h);
  c.drawRect(casa, _baja(casa, const [0xffd08a34, 0xffc07a2c, 0xff8f5a28]));
  _manchas(c, casa, 30, 0xff5a3a1c, .6);
  _ventana(c, _b(3.2, y(2.1), 4.5, y(1.1)), 0xffe0c8a0, 0xff2c2c30, reja: 0xff2a2622);
  c.drawRect(_b(2.0, y(2.2), 2.8, h), _p(0xff3a2c24));
  _ladrillos(c, Path()..addRect(tapia), 0xff9a7a60, 0xff7a6a58, w: .38, h: .2);
  _manchas(c, tapia, 40, 0xff403028, .6);
  c.drawRect(_b(7.6, y(2.1), 9.8, h), _p(0xff5a6a70));
  for (var x = 7.6; x < 9.8; x += .16) {
    c.drawLine(Offset(x, y(2.1)), Offset(x, h), _raya(0x66303c44, .04));
  }
  _follaje(c, const Offset(.7, .6), 2.0, 1.1, 0xff6c8c4c, 900, .13);
  _follaje(c, Offset(6.2, y(.4)), 1.6, 1.0, 0xff55763c, 500, .12);
}

/// La casa de la esquina (foto 3): arriba, cerámica gris; abajo, verde menta.
void _verde(Canvas c, double w, double h) {
  double y(double a) => h - a;
  _ceramica(c, Path()..addRect(_b(0, 0, w, y(2.95))), .34, 0xff9a9ca8, 0xff7e808c);
  _manchas(c, _b(0, 0, w, y(2.95)), 26, 0xff4c4e5a, .7);
  final bajo = _b(0, y(2.75), w, h);
  c
    ..drawRect(_b(0, 0, w, .12), _p(0xff3a3c46))
    ..drawRect(bajo, _baja(bajo, const [0xff8ed8c4, 0xff9ee4d0, 0xff86cdb8]));
  _manchas(c, bajo, 22, 0xff4c8a7a, .6);
  _cana(c, _b(0, y(2.98), w, y(2.72)), .17, const [0xff704438, 0xffb87a62, 0xff5e382e]);
  _sombra(c, _b(0, y(2.72), w, y(2.4)), .4);
  c.drawRect(_b(0, y(.45), w, h), _p(0xffa8a8a6));
  _grano(c, _b(0, y(.45), w, h), 600, .03, .25);
}

void _verdeLado(Canvas c, double w, double h) {
  double y(double a) => h - a;
  _verde(c, w, h);
  for (final x in const [1.1, 5.5]) {
    _ventana(c, _b(x, y(4.75), x + 1.2, y(3.55)), 0xff7c7e8a, 0xff2c2e36, reja: 0xff17181c, paso: .14);
  }
  final puerta = _b(1.7, y(2.35), 2.95, y(.12));
  c.drawRect(puerta, _p(0xff1c1e22));
  _barrotes(c, puerta, .14, 0xff4a4c50, .035, travesanos: 3);
}

void _verdeFrente(Canvas c, double w, double h) {
  double y(double a) => h - a;
  _verde(c, w, h);
  _ventana(c, _b(3.2, y(5.0), 7.2, y(3.6)), 0xff7c7e8a, 0xff23252c, reja: 0xff16171b, paso: .16);
  c.drawRect(_b(2.0, y(2.3), 2.9, y(.12)), _p(0xff26302e));
  _ventana(c, _b(4.4, y(2.2), 7.0, y(1.0)), 0xffd4dcd8, 0xff3a4644, reja: 0xffc8d0cc, paso: .2);
}

/// Casas más lejanas, en fila: la de ladrillo, la del tanque azul y los bloques sin frisar.
void _hilera(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final tanque = _b(4.6, 0, 6.2, y(3.55));
  c.drawRRect(RRect.fromRectAndRadius(tanque, const Radius.circular(.2)), _cruza(tanque, const [0xff2c6cae, 0xff5aa4e0, 0xff24588e]));
  c.drawRect(_b(3.2, y(3.7), 9.5, y(2.98)), _p(0xffc9b98c));
  _ladrillos(c, Path()..addRect(_b(0, y(2.8), 7, h)), 0xffa45238, 0xff7c4636, w: .5, h: .2);
  for (final x in const [.8, 3.6, 5.6]) {
    _ventana(c, _b(x, y(2.1), x + 1.2, y(1.0)), 0xffe6e6e2, 0xff8c98a0, reja: 0xffe6e6e2, paso: .3);
  }
  c
    ..drawRect(_b(2.4, y(2.2), 3.2, h), _p(0xffdcdcd8))
    ..drawRect(_b(0, y(3.0), 7, y(2.78)), _p(0xff8a5a48));
  _ladrillos(c, Path()..addRect(_b(7, y(3.0), 14, h)), 0xffa08a72, 0xff82705e, w: .5, h: .24);
  _manchas(c, _b(7, y(3), 14, h), 30, 0xff5a4838, .7);
  c
    ..drawRect(_b(9.0, y(2.2), 11.2, h), _p(0xff76868a))
    ..drawRect(_b(14, y(2.6), w, h), _p(0xff9ab0ac));
  _ventana(c, _b(15, y(2.0), 16.6, y(1.0)), 0xffd8dcda, 0xff3c4648, reja: 0xffd8dcda, paso: .3);
  c
    ..drawRect(_b(17.8, y(2.1), 18.8, h), _p(0xff4c3c34))
    ..drawRect(_b(13.8, y(2.8), w, y(2.55)), _p(0xff7c8488));
  _follaje(c, Offset(20.5, y(1.8)), 3, 3, 0xff55723e, 700, .3);
}

/// El final de la curva (foto 4).
void _fondoIzq(Canvas c, double w, double h) {
  double y(double a) => h - a;
  _follaje(c, Offset(20, y(4.2)), 30, 3.0, 0xff46603a, 2600, .5);
  // La casa ocre y el edificio de dos pisos de techo blanco.
  c
    ..drawRect(_b(0, y(3.0), 4, h), _p(0xffb48a5c))
    ..drawRect(_b(4, y(4.6), 13.5, h), _p(0xff8e9088))
    ..drawRect(_b(3.6, y(4.9), 14, y(4.55)), _p(0xffdfe3e4));
  for (var x = 5.0; x < 13; x += 2.2) {
    _ventana(c, _b(x, y(4.1), x + 1.3, y(3.2)), 0xffa8aaa4, 0xff3a4048);
  }
  c
    ..drawRect(_b(4, y(2.5), 13.5, y(2.3)), _p(0xffc8ccca))
    ..drawRect(_b(13.5, y(2.7), 20, h), _p(0xff46a0b4))
    ..drawRect(_b(13.5, y(2.95), 20, y(2.68)), _p(0xff6c5048));
  for (final x in const [14.2, 16.0, 17.8]) {
    _ventana(c, _b(x, y(2.1), x + 1.2, y(1.0)), 0xffe0e6e6, 0xff54646a, reja: 0xffe0e6e6, paso: .3);
  }
  c.drawRect(_b(20, y(2.8), 27, h), _p(0xff9a958c));
  _manchas(c, _b(20, y(2.8), 27, h), 24, 0xff50483c, .8);
  for (final x in const [21.0, 24.0]) {
    c.drawRect(_b(x, y(2.1), x + 1.6, h), _p(0xff4c5458));
  }
  c
    ..drawRect(_b(19.8, y(3.1), 27.2, y(2.78)), _p(0xff6a6660))
    ..drawRect(_b(27, y(2.6), w, h), _p(0xffa8a296))
    ..drawRect(_b(26.8, y(3.0), w, y(2.55)), _p(0xffb44a3c))
    ..drawRect(_b(28, y(2.3), 31, h), _p(0xff3c3c40));
}

/// El final de la otra punta (foto 3).
void _fondoDer(Canvas c, double w, double h) {
  double y(double a) => h - a;
  _follaje(c, Offset(13, y(3.6)), 25, 3.4, 0xff4c6a3c, 2400, .5);
  c.drawRect(_b(2, y(4.4), 8, y(3.1)), _p(0xff8d8678));
  for (final x in const [3.0, 5.6]) {
    _ventana(c, _b(x, y(4.1), x + 1.4, y(3.4)), 0xff8d8678, 0xff24262a);
  }
  c
    ..drawRect(_b(1.8, y(4.6), 8.3, y(4.35)), _p(0xff5c5a56))
    ..drawRect(_b(0, y(3.2), 9, h), _p(0xffa49078));
  _manchas(c, _b(0, y(3.2), 9, h), 26, 0xff5c4a38, .8);
  c
    ..drawRect(_b(9, y(2.6), 17, h), _p(0xff5cb4bc))
    ..drawRect(_b(9, y(2.8), 17, y(2.55)), _p(0xffdfe6e6));
  for (var x = 9.4; x < 17; x += .4) {
    c.drawLine(Offset(x, y(2.3)), Offset(x, h), _raya(0x99e6f0f0, .10));
  }
  c.drawRect(_b(17, y(2.9), w, h), _p(0xff9c9488));
  _manchas(c, _b(17, y(2.9), w, h), 22, 0xff50483c, .8);
  c.drawRect(_b(19, y(2.2), 21.2, h), _p(0xff5a6468));
}

// --- El cerro, el cielo y el suelo ----------------------------------------------------------------------

void _cerro(Canvas c, double w, double h, int cual) {
  double loma(double u, double alto, double centro, double ancho) => alto * exp(-pow((u - centro) / ancho, 2));
  double cima(double x) {
    final u = x / w;
    final alto = cual == 1 ? loma(u, .80, .40, .23) + loma(u, .50, .74, .17) : loma(u, .74, .62, .22) + loma(u, .44, .28, .17);
    return h * (1 - (alto * .84 + .07 + .012 * sin(u * 41) + .008 * sin(u * 97)) * max(0, sin(pi * u)));
  }

  final r = Path()..addPolygon([Offset(0, h), for (var x = 0.0; x <= w; x += .8) Offset(x, cima(x) + _r(-.22, .22)), Offset(w, h)], true);
  c
    ..drawPath(r, _baja(_b(0, 0, w, h), const [0xff64794f, 0xff4f6841, 0xff3c5232]))
    ..save()
    ..clipPath(r);
  // Quebradas en sombra y lomas con sol, y encima miles de copas.
  for (var i = 0; i < 46; i++) {
    final x = _r(0, w), y0 = cima(x);
    c.drawOval(Rect.fromCenter(center: Offset(x, y0 + _r() * (h - y0)), width: _r(3, 13), height: _r(3, 9)), _p(_azar.nextBool() ? 0x33122014 : 0x33a6b46a, 1.6));
  }
  for (var i = 0; i < 9000; i++) {
    final x = _r(0, w), y0 = cima(x), f = _azar.nextDouble(), q = Offset(x, y0 + f * (h - y0)), t = _r(.28, .75) * (.7 + .5 * f);
    final k = _tono(const [0xff5c7846, 0xff6a8650, 0xff4a6438, 0xff7c8c54, 0xff3c5430][_azar.nextInt(5)], _r(.85, 1.12));
    c
      ..drawOval(Rect.fromCenter(center: q + Offset(.08, t * .35), width: t * 1.5, height: t), _p(0x55182814))
      ..drawOval(Rect.fromCenter(center: q, width: t * 1.4, height: t), _p(k));
  }
  // Los claros de tierra, y la bruma de la distancia.
  for (var i = 0; i < 9; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(_r(w * .2, w * .8), h - _r(2, 6)), width: _r(2, 7), height: _r(.4, 1.2)), _p(0x77b09a70, .4));
  }
  c
    ..drawRect(_b(0, 0, w, h), _p(0x26a8c8e0))
    ..restore();
}

void _cielo(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff2f86d6, 0xff5aa8e6, 0xff9ccdf0, 0xffcfe4f2], const [0, .4, .75, 1]));
  for (var i = 0; i < 17; i++) {
    final o = Offset(_r(0, w), _r(h * .16, h * .74)), t = _r(.7, 2.1);
    for (final (dy, k, a) in const [(.55, 0xff8ea4ba, .16), (.0, 0xffffffff, .22), (-.35, 0xffffffff, .26)]) {
      for (var j = 0; j < 44; j++) {
        final x = (_r(-1, 1) + _r(-1, 1)) * 3.6 * t, alto = (1 - (x / (7.4 * t)).abs()).clamp(0.0, 1.0);
        final z = Rect.fromCenter(center: o + Offset(x, dy * t * .8 - _r(0, 1.1) * t * alto), width: _r(.8, 2.2) * t, height: _r(.5, 1.3) * t * (.4 + alto * .7));
        final p = Paint()
          ..color = Color(k).withValues(alpha: a)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, .17 * t);
        // Lo que se sale por un lado entra por el otro: así se repite sin costura.
        for (final l in [-w, 0.0, w]) {
          c.drawOval(z.shift(Offset(l, 0)), p);
        }
      }
    }
  }
}

void _asfalto(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff7c7a7b));
  _manchas(c, z, 80, 0xff4a4848, .9, alfa: .10);
  _manchas(c, z, 70, 0xffb0acaa, .9, alfa: .10);
  for (var i = 0; i < 42000; i++) {
    c.drawCircle(Offset(_r(0, w), _r(0, h)), _r(.006, .016), _p(_azar.nextBool() ? 0x40ffffff : 0x50181818));
  }
  // Grietas largas, como una piel seca.
  for (final (x, y, a, l) in const [(.0, 2.2, .1, 7.0), (2.6, .0, 1.4, 6.0), (6.4, .3, 1.8, 6.5), (8.4, 5.6, 3.2, 6.5), (1.2, 8.4, -1.1, 5.0), (4.4, 4.2, .6, 4.5)]) {
    _grieta(c, Offset(x, y), a, l, .022, 0xbb2c2a2a, ramas: 3);
  }
  for (var i = 0; i < 5; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(_r(.8, w - .8), _r(.8, h - .8)), width: _r(.3, .9), height: _r(.2, .5)), _p(0x33201c1c, .10));
  }
}

/// El cuadro de la pelea, marcado con tiza sobre el asfalto.
void _tiza(Canvas c, double w, double h) {
  void tiza(Path r, double g) {
    for (final m in r.computeMetrics()) {
      for (var s = 0.0; s < m.length; s += .012) {
        final q = m.getTangentForOffset(s)!.position;
        for (var k = 0; k < 4; k++) {
          c.drawCircle(q + Offset(_r(-.5, .5) * g, _r(-.5, .5) * g), _r(.006, .017), _p(_azar.nextDouble() < .8 ? 0xb8f4f2ea : 0x55f4f2ea));
        }
      }
    }
  }

  tiza(Path()..addRect(_b(.25, .25, w - .25, h - .25)), .085);
  tiza(Path()..addOval(Rect.fromCircle(center: Offset(w / 2, h / 2), radius: 1.15)), .06);
  c
    ..saveLayer(_b(0, 0, w, h), Paint())
    ..translate(w / 2, h / 2);
  for (final (s, y) in const [('TOTAL', -.50), ('BOXING', .00)]) {
    final p =
        (ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, fontSize: 44, fontWeight: FontWeight.w900))
              ..pushStyle(TextStyle(color: const Color(0xd8f4f2ea), letterSpacing: 2, fontFamily: 'Segoe UI'))
              ..addText(s))
            .build()
          ..layout(const ParagraphConstraints(width: 600));
    c
      ..save()
      ..scale(.0098)
      ..drawParagraph(p, Offset(-300, y / .0098))
      ..restore();
    p.dispose();
  }
  // La tiza no agarra en todos los poros.
  for (var i = 0; i < 5000; i++) {
    c.drawCircle(Offset(_r(-1.1, 1.1), _r(-.6, .7)), _r(.005, .014), Paint()..blendMode = BlendMode.clear);
  }
  c.restore();
}

void _acera(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xffa09a92));
  _manchas(c, z, 40, 0xff5c5650, .7);
  _manchas(c, z, 30, 0xffcac4ba, .6);
  _grano(c, z, 5000, .012, .3);
  for (final x in const [1.43, 2.87]) {
    c
      ..drawLine(Offset(x, 0), Offset(x, h), _raya(0xaa4a4540, .03))
      ..drawLine(Offset(x + .02, 0), Offset(x + .02, h), _raya(0x44d8d2c8, .015));
  }
  // El borde que da a la calle queda abajo en el dibujo.
  c
    ..drawRect(_b(0, h - .26, w, h), _p(0xff8f8a84))
    ..drawLine(Offset(0, h - .26), Offset(w, h - .26), _raya(0xaa4a4540, .03));
  _grieta(c, const Offset(.2, .4), .5, 2.2, .016, 0x99443e3a);
  _grieta(c, const Offset(3.2, 1.7), -1.2, 1.6, .016, 0x99443e3a);
  _manchas(c, _b(0, 0, w, .3), 14, 0xff3a3028, .3, alfa: .4);
}

void _bordillo(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff88837c, 0xff4c4844, 0xff2c2a2a]));
  _manchas(c, z, 40, 0xff141414, .2, alfa: .4);
  c.drawLine(const Offset(2.1, 0), Offset(2.1, h), _raya(0xff24211f, .02));
}

void _teja(Canvas c, double w, double h, bool vieja) {
  const n = 12;
  final l = w / n;
  for (var i = 0; i < n; i++) {
    final x = i * l, k = vieja ? _r(.8, 1.1) : _r(.88, 1.1), z = _b(x, 0, x + l, h - .05);
    final colores = [for (final q in vieja ? const [0xff6a6c74, 0xffd4d6da, 0xff55565c] : const [0xff8a4c38, 0xffd08a68, 0xff70392a]) _tono(q, k)];
    c
      ..drawRect(z, _cruza(z, colores))
      ..drawOval(_b(x + .01, h - .13, x + l - .01, h + .03), _p(vieja ? 0xff34353a : 0xff45241c))
      ..drawArc(_b(x + .01, h - .13, x + l - .01, h + .05), pi, pi, false, _raya(colores[1], .022));
    if (vieja && _azar.nextDouble() < .75) c.drawOval(_b(x, h * .25, x + l, h * .85), _p(0x99202226, .04));
  }
  c.drawRect(_b(0, 0, w, .05), _p(0x55000000));
}

// --- Lo suelto ------------------------------------------------------------------------------------------

/// La moto de la puerta (de perfil, mirando hacia la derecha).
void _moto(Canvas c, double w, double h) {
  const negro = 0xff17181c, rosa = 0xffa82a70, metal = 0xffb8bcc2;
  double y(double a) => h - a;
  Path forma(List<(double, double)> l) => Path()..addPolygon([for (final (a, b) in l) Offset(a, y(b))], true);
  c.drawOval(_b(.1, y(.09), 2.0, y(-.05)), _p(0x77000000, .04));
  for (final x in const [.36, 1.70]) {
    final o = Offset(x, y(.33));
    c
      ..drawCircle(o, .28, _raya(negro, .09))
      ..drawCircle(o, .235, _raya(0xff3a3c42, .02));
    for (var i = 0; i < 6; i++) {
      final a = i * pi / 3 + .3;
      c.drawLine(o, o + Offset(cos(a), sin(a)) * .23, _raya(0xff2a2b30, .035));
    }
    c
      ..drawCircle(o, .10, _raya(0xff9a9ea6, .02))
      ..drawCircle(o, .05, _p(0xff6c7078));
  }
  // Horquilla, chasis, motor y escape.
  c
    ..drawLine(Offset(1.70, y(.33)), Offset(1.44, y(.98)), _raya(0xff2c2e34, .07))
    ..drawLine(Offset(1.69, y(.33)), Offset(1.43, y(.98)), _raya(metal, .025))
    ..drawPath(forma(const [(.75, .28), (1.30, .26), (1.36, .62), (.72, .64)]), _p(0xff26282e))
    ..drawRRect(RRect.fromRectAndRadius(_b(.90, y(.46), 1.22, y(.24)), const Radius.circular(.05)), _p(0xff5c6068))
    ..drawCircle(Offset(1.02, y(.34)), .085, _p(0xff8a8f98));
  for (var i = 0; i < 4; i++) {
    c.drawLine(Offset(1.02, y(.50 + i * .035)), Offset(1.28, y(.52 + i * .035)), _raya(0xff7c828a, .014));
  }
  c
    ..drawLine(Offset(.20, y(.36)), Offset(.95, y(.22)), _raya(0xff50545a, .085))
    ..drawLine(Offset(.20, y(.375)), Offset(.72, y(.28)), _raya(0xffdfe2e6, .05))
    ..drawLine(Offset(1.15, y(.22)), Offset(1.32, y(.02)), _raya(negro, .03));
  // Cola, tapas, asiento, tanque y guardabarros.
  final tanque = Path()
    ..moveTo(.94, y(.76))
    ..quadraticBezierTo(1.08, y(1.0), 1.40, y(.94))
    ..lineTo(1.46, y(.74))
    ..quadraticBezierTo(1.2, y(.66), .96, y(.68))
    ..close();
  c
    ..drawPath(forma(const [(.05, .76), (.50, .80), (.74, .56), (.30, .60)]), _p(rosa))
    ..drawPath(forma(const [(.66, .68), (.98, .70), (.90, .48), (.70, .50)]), _p(_tono(rosa, .8)))
    ..drawPath(
      Path()
        ..moveTo(.10, y(.84))
        ..quadraticBezierTo(.5, y(.92), .98, y(.80))
        ..lineTo(1.0, y(.73))
        ..lineTo(.14, y(.76))
        ..close(),
      _p(negro),
    )
    ..drawPath(tanque, _baja(_b(0, y(.98), 1, y(.66)), const [0xffd8559c, 0xffa82a70, 0xff5c1640]))
    ..drawLine(Offset(1.04, y(.80)), Offset(1.38, y(.82)), _raya(0xff201018, .045))
    ..drawPath(
      Path()
        ..moveTo(1.44, y(.56))
        ..quadraticBezierTo(1.74, y(.78), 2.0, y(.44))
        ..quadraticBezierTo(1.74, y(.66), 1.48, y(.50))
        ..close(),
      _p(rosa),
    );
  // Manubrio, faro, espejo y la parrilla de atrás.
  c
    ..drawLine(Offset(1.44, y(.98)), Offset(1.28, y(1.06)), _raya(negro, .04))
    ..drawCircle(Offset(1.56, y(.92)), .095, _p(negro))
    ..drawCircle(Offset(1.60, y(.92)), .065, _p(0xffd8dee4))
    ..drawLine(Offset(1.38, y(1.02)), Offset(1.32, y(1.22)), _raya(negro, .02))
    ..drawOval(_b(1.22, y(1.28), 1.40, y(1.18)), _p(0xff24262c))
    ..drawOval(_b(1.24, y(1.265), 1.38, y(1.195)), _p(0xff9ab0bc))
    ..drawLine(Offset(.02, y(.90)), Offset(.44, y(.88)), _raya(negro, .035))
    ..drawOval(_b(.02, y(.72), .10, y(.64)), _p(0xffd03020))
    ..drawCircle(Offset(1.50, y(.80)), .03, _p(0xffe08a20));
}

void _camion(Canvas c, double w, double h) {
  final cabina = _b(.2, .1, w - .2, 2.2);
  c
    ..drawOval(_b(.1, h - .16, w - .1, h), _p(0x88000000, .06))
    ..drawRRect(RRect.fromRectAndRadius(cabina, const Radius.circular(.16)), _baja(cabina, const [0xfff2f4f6, 0xffc4cad0]))
    ..drawRRect(RRect.fromRectAndRadius(_b(.36, .55, w - .36, 1.25), const Radius.circular(.08)), _p(0xff27313c))
    ..drawPath(Path()..addPolygon(const [Offset(.5, .6), Offset(1.0, .6), Offset(.7, 1.2), Offset(.42, 1.2)], true), _p(0x33ffffff))
    ..drawRect(_b(.4, 1.4, w - .4, 2.1), _p(0xff23262b))
    ..drawRect(_b(.16, 2.05, w - .16, 2.45), _p(0xff2e3238));
  for (final l in const [-1, 1]) {
    final m = w / 2;
    c
      ..drawCircle(Offset(m + l * .77, 2.0), .12, _p(0xffe8ecee))
      ..drawRect(Rect.fromCenter(center: Offset(m + l * .78, 2.58), width: .38, height: .36), _p(0xff121317))
      ..drawRect(Rect.fromCenter(center: Offset(m + l * 1.16, .95), width: .18, height: .5), _p(0xff1c1f24));
  }
}

void _carro(Canvas c, double w, double h) {
  final caja = _b(.08, .58, w - .08, 1.25);
  c
    ..drawOval(_b(.05, h - .14, w - .05, h), _p(0x88000000, .05))
    ..drawPath(Path()..addPolygon([const Offset(.40, .10), Offset(w - .40, .10), Offset(w - .18, .62), const Offset(.18, .62)], true), _p(0xff1c3f7c))
    ..drawPath(Path()..addPolygon([const Offset(.48, .18), Offset(w - .48, .18), Offset(w - .30, .58), const Offset(.30, .58)], true), _p(0xff1c2630))
    ..drawRRect(RRect.fromRectAndRadius(caja, const Radius.circular(.12)), _baja(caja, const [0xff3c74c8, 0xff1d3f84]))
    ..drawRect(_b(.7, .86, w - .7, 1.0), _p(0xffd8dce0));
  for (final l in const [-1, 1]) {
    c
      ..drawRect(Rect.fromCenter(center: Offset(w / 2 + l * .67, .77), width: .28, height: .14), _p(0xffd03a2c))
      ..drawRect(Rect.fromCenter(center: Offset(w / 2 + l * .61, 1.34), width: .28, height: .26), _p(0xff121317));
  }
}

void _poste(Canvas c, double w, double h) {
  final palo = _b(.08, 0, .26, h - .5), blanco = _b(.08, h - 2.0, .26, h - .5), base = _b(0, h - .5, w, h);
  c
    ..drawRect(palo, _cruza(palo, const [0xffa8a8a4, 0xffc8c6c0, 0xff6a6864]))
    ..drawRect(blanco, _cruza(blanco, const [0xffc8c8c4, 0xffeceae4, 0xff8a8884]))
    ..drawRect(base, _cruza(base, const [0xff8a867e, 0xffa29e96, 0xff55524e]));
  for (final y in const [1.2, 1.9, 2.5]) {
    c.drawRect(_b(0, y, w, y + .07), _p(0xff3a3c40));
  }
  _chorreras(c, .08, .22, 0, 4, 10, 0xff3a3834);
}
