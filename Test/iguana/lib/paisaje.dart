import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'arte_base.dart';
import 'arte_personajes.dart' show dibujarIguana, dibujarMango, pielVerde;
import 'arte_vuelo.dart' show dibujarGuacamaya, nube;

/// El paisaje del logo, vivo: cielo con sol y arcoíris, el tepuy con su cascada, la cueva,
/// la selva, la torre de luz y el mar con reflejos, botes que suben con las olas, la iguana,
/// las cajas de medicina, guacamayas, helicóptero y mariposas.
///
/// Para que no pese: lo que no se mueve se dibuja una sola vez como imagen (por tamaño de
/// pantalla) y en cada cuadro solo se pinta lo que se mueve. Con [animar] en falso se queda
/// quieto (por ejemplo, cuando otra pantalla lo tapa).
class Paisaje extends StatefulWidget {
  const Paisaje({super.key, this.animar = true, this.velo = 0});
  final bool animar;

  /// Oscurece un poco el paisaje (0 a 1) para que se lea lo que va encima.
  final double velo;

  @override
  State<Paisaje> createState() => _PaisajeState();
}

class _PaisajeState extends State<Paisaje> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tic);
  final _t = ValueNotifier<double>(0);
  final _escena = _Escena();
  Duration _antes = Duration.zero;

  void _tic(Duration d) {
    final dt = (d - _antes).inMicroseconds / 1e6;
    _antes = d;
    _t.value += dt.clamp(0.0, .1);
  }

  void _encender() {
    _antes = Duration.zero;
    if (widget.animar && !_ticker.isActive) _ticker.start();
    if (!widget.animar && _ticker.isActive) _ticker.stop();
  }

  @override
  void initState() {
    super.initState();
    _encender();
  }

  @override
  void didUpdateWidget(Paisaje old) {
    super.didUpdateWidget(old);
    if (old.animar != widget.animar) _encender();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    _escena.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pr = MediaQuery.devicePixelRatioOf(context);
    return RepaintBoundary(
      child: CustomPaint(
        painter: _PintaPaisaje(_escena, _t, pr, widget.velo),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _PintaPaisaje extends CustomPainter {
  _PintaPaisaje(this.e, this.t, this.pr, this.velo) : super(repaint: t);
  final _Escena e;
  final ValueNotifier<double> t;
  final double pr, velo;

  @override
  void paint(Canvas canvas, Size size) {
    e.pintar(canvas, size, t.value, pr);
    if (velo > 0) canvas.drawRect(Offset.zero & size, Paint()..color = Color.fromRGBO(4, 16, 40, velo));
  }

  @override
  bool shouldRepaint(_PintaPaisaje old) => old.e != e || old.pr != pr || old.velo != velo;
}

/// Alto del dibujo; el ancho depende de la pantalla.
const _alto = 900.0, _yAgua = 585.0;

class _Escena {
  Size? _tam;
  double _pr = 0;
  double w = 1600;
  ui.Image? _cielo, _tierra, _frente;
  final _sprites = <String, ui.Image>{};

  void dispose() {
    for (final im in [_cielo, _tierra, _frente, ..._sprites.values]) {
      im?.dispose();
    }
    _cielo = _tierra = _frente = null;
    _sprites.clear();
  }

  // ------------------------------------------------------------------ Armado

  /// Las capas quietas, al tamaño justo de la pantalla.
  void _rehacer(Size tam, double pr) {
    dispose();
    _tam = tam;
    _pr = pr;
    w = max(1200.0, _alto * tam.width / tam.height);
    try {
      _cielo = _capa(_pintaCielo);
      _tierra = _capa(_pintaTierra);
      _frente = _capa(_pintaFrente);
    } catch (_) {
      _tam = null; // Se vuelve a intentar en el próximo cuadro.
      rethrow;
    }
  }

  ui.Image _capa(void Function(Canvas) f) {
    final e = _tam!.height / _alto * _pr;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec)..scale(e);
    f(c);
    final pic = rec.endRecording();
    final im = pic.toImageSync(max(1, (w * e).ceil()), max(1, (_alto * e).ceil()));
    pic.dispose();
    return im;
  }

  ui.Image _sprite(String n, Rect b, void Function(Canvas) f, [double esc = 1]) => _sprites.putIfAbsent(n, () {
    final rec = ui.PictureRecorder();
    final e = esc * _tam!.height / _alto * _pr;
    f(
      Canvas(rec)
        ..scale(e)
        ..translate(-b.left, -b.top),
    );
    final pic = rec.endRecording();
    final im = pic.toImageSync(max(1, (b.width * e).ceil()), max(1, (b.height * e).ceil()));
    pic.dispose();
    return im;
  });

  void _pegar(Canvas c, ui.Image im, Rect dst, [Paint? p]) => c.drawImageRect(
    im,
    Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
    dst,
    (p ?? Paint())..filterQuality = FilterQuality.low,
  );

  // ------------------------------------------------------------------ Cada cuadro

  void pintar(Canvas c, Size tam, double t, double pr) {
    if (tam.isEmpty) return;
    pr = pr.clamp(1.0, 1.5);
    if (_tam != tam || _pr != pr) _rehacer(tam, pr);
    if (_cielo == null || _tierra == null || _frente == null) return;
    final s = tam.height / _alto;
    c.save();
    c.clipRect(Offset.zero & tam);
    c.scale(s);
    final todo = Rect.fromLTWH(0, 0, w, _alto);
    _pegar(c, _cielo!, todo);
    _rayosSol(c, t);
    _nubes(c, t);
    _pegar(c, _tierra!, todo);
    _cascada(c, t);
    _chispaTorre(c, t);
    _murcielagos(c, t);
    _guacamayas(c, t);
    _helicoptero(c, t);
    _agua(c, t);
    _botes(c, t);
    _pegar(c, _frente!, todo);
    _iguana(c, t);
    _mangos(c, t);
    _mariposas(c, t);
    _destellos(c, t);
    c.restore();
  }

  /// Altura de las olas en x: los botes y los mangos suben y bajan con ella.
  double _ola(double x, double t, double base) => base + 7 * sin(x * .012 - t * 1.6) + 4 * sin(x * .027 + t * 1.1);

  // ------------------------------------------------------------------ Cielo (quieto)

  Offset get _sol => Offset(w * .8, 165);

  void _pintaCielo(Canvas c) {
    final r = Rect.fromLTWH(0, 0, w, _yAgua + 4);
    c.drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, r.bottom), const [Color(0xff1478ee), Color(0xff3aa8ff), Color(0xff8fd8ff), Color(0xffffe7b8)], const [0, .42, .78, 1]),
    );
    // Arcoíris suave detrás de las montañas.
    final o = Offset(w * .5, _yAgua + 160);
    const colores = [0xffff3b3b, 0xffff9a2a, 0xffffe23a, 0xff52d64a, 0xff2fb4ff, 0xff4a5cff, 0xffa84aff];
    c.save();
    c.clipRect(Rect.fromLTWH(0, 0, w, _yAgua));
    for (var k = 0; k < colores.length; k++) {
      c.drawCircle(o, 640 - k * 15.0, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..color = Color(colores[k]).withValues(alpha: .2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    }
    c.restore();
    // El sol.
    final sol = _sol;
    c.drawCircle(sol, 280, Paint()..shader = ui.Gradient.radial(sol, 280, const [Color(0xaafff4c0), Color(0x33ffe8a0), Color(0x00ffe8a0)], const [0, .4, 1]));
    c.drawCircle(sol, 64, Paint()..shader = ui.Gradient.radial(sol - const Offset(14, 14), 80, const [Color(0xffffffff), Color(0xfffff3a0), Color(0xffffc83a)], const [0, .5, 1]));
  }

  void _rayosSol(Canvas c, double t) {
    final o = _sol;
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(t * .06);
    final p = Paint()
      ..blendMode = BlendMode.plus
      ..shader = ui.Gradient.linear(const Offset(0, -70), const Offset(0, -330), const [Color(0x40fff0b0), Color(0x00fff0b0)]);
    final rayo = Path()..addPolygon(const [Offset(-9, -70), Offset(9, -70), Offset(30, -330), Offset(-30, -330)], true);
    for (var n = 0; n < 12; n++) {
      c.rotate(pi / 6);
      c.drawPath(rayo, p);
    }
    c.restore();
  }

  void _nubes(Canvas c, double t) {
    for (var n = 0; n < 5; n++) {
      final ancho = 230.0 + n * 37 % 120, alto = ancho * .32;
      final b = Rect.fromLTRB(-ancho, -alto * 3, ancho, 6);
      final im = _sprite('nube$n', b, (k) => nube(k, 0, 0, ancho, alto, semilla: n + 3));
      final x = (n * 431 + t * (9 + n * 2.5)) % (w + 600) - 300, y = 120.0 + n * 71 % 190;
      _pegar(c, im, b.shift(Offset(x, y)), Paint()..color = const Color(0xf0ffffff));
    }
  }

  // ------------------------------------------------------------------ Tierra (quieta)

  /// Cascada del tepuy: de dónde a dónde cae.
  double get _xCascada => w * .55;
  static const _cascadaArriba = 402.0, _cascadaAbajo = 528.0;

  /// Punta de la torre de luz.
  Offset get _puntaTorre => Offset(w * .705, 262);

  /// Boca de la cueva.
  Offset get _cueva => Offset(w * .13, 505);

  void _pintaTierra(Canvas c) {
    final az = Random(11);
    // Montañas lejanas, azules y lilas.
    void cordillera(double base, double alto, double f, List<Color> k, int semilla) {
      final r = Random(semilla);
      final fase = r.nextDouble() * 9;
      final o = Path()..moveTo(0, _yAgua + 2);
      for (var x = 0.0; x <= w + 20; x += 20) {
        o.lineTo(x, base - alto * (.55 + .3 * sin(x / w * pi * f + fase) + .15 * sin(x / w * pi * f * 3.3 + fase * 2)));
      }
      o
        ..lineTo(w, _yAgua + 2)
        ..close();
      c.drawPath(o, Paint()..shader = ui.Gradient.linear(Offset(0, base - alto), Offset(0, _yAgua), k));
    }

    cordillera(470, 200, 2.2, const [Color(0xffa8b4ff), Color(0xffd2dcff)], 1);
    cordillera(510, 160, 3.1, const [Color(0xff6e8ef0), Color(0xffa6c8ff)], 2);

    // El tepuy: mesa de roca roja, paredes casi verticales y la cumbre verde.
    // Más bajo y a la derecha: el logo del menú queda en el cielo, sin taparlo.
    final x0 = w * .46, x1 = w * .63, arriba = 380.0, base = _yAgua - 30;
    final borde = <Offset>[Offset(x0 - 34, base)];
    for (var y = base; y > arriba + 24; y -= 34) {
      borde.add(Offset(x0 - 34 * (y - arriba) / (base - arriba) + az.nextDouble() * 10, y));
    }
    borde.add(Offset(x0 + 6, arriba + 10));
    for (var x = x0 + 30; x < x1 - 20; x += 26) {
      borde.add(Offset(x, arriba + az.nextDouble() * 9 - (x - x0) / (x1 - x0) * 6));
    }
    borde.add(Offset(x1 - 4, arriba + 6));
    for (var y = arriba + 30; y < base; y += 34) {
      borde.add(Offset(x1 + 44 * (y - arriba) / (base - arriba) - az.nextDouble() * 10, y));
    }
    borde.add(Offset(x1 + 44, base));
    final mesa = Path()..addPolygon(borde, true);
    c.drawPath(
      mesa,
      Paint()..shader = ui.Gradient.linear(Offset(x0, 0), Offset(x1 + 44, 0), const [Color(0xffffa860), Color(0xffef7a3c), Color(0xffc8502e), Color(0xff8a3426)], const [0, .3, .7, 1]),
    );
    c.save();
    c.clipPath(mesa);
    // Cara del lado derecho, en sombra: así se ve en 3D.
    c.drawPath(
      Path()..addPolygon([Offset(x1 - 70, arriba), Offset(x1 + 10, arriba), Offset(x1 + 60, base), Offset(x1 - 40, base)], true),
      Paint()..shader = ui.Gradient.linear(Offset(x1 - 70, 0), Offset(x1 + 50, 0), const [Color(0x00501820), Color(0x66501820)]),
    );
    // Surcos verticales suaves, de la lluvia de millones de años.
    for (var k = 0; k < 16; k++) {
      final x = x0 - 10 + (k + az.nextDouble() * .6) * (x1 - x0 + 30) / 16;
      final surco = Path()
        ..moveTo(x, arriba + 14)
        ..quadraticBezierTo(x + (az.nextDouble() - .5) * 26, (arriba + base) / 2, x + (az.nextDouble() - .5) * 20, base);
      c.drawPath(surco, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6 + az.nextDouble() * 12
        ..color = Color.fromRGBO(90, 20, 10, .10 + az.nextDouble() * .08)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      c.drawPath(surco.shift(const Offset(-7, 0)), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0x22ffe0b0)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
    }
    // Borde de arriba iluminado, y bruma al pie.
    c.drawRect(Rect.fromLTRB(x0 - 40, arriba - 4, x1 + 60, arriba + 22), Paint()..shader = ui.Gradient.linear(Offset(0, arriba), Offset(0, arriba + 22), const [Color(0x66fff0c0), Color(0x00fff0c0)]));
    c.drawRect(Rect.fromLTRB(x0 - 60, base - 140, x1 + 80, base), Paint()..shader = ui.Gradient.linear(Offset(0, base - 140), Offset(0, base), const [Color(0x00c8e8ff), Color(0x77c8e8ff)]));
    c.restore();
    // Cumbre verde: matas de todos los tamaños, algunas asomando por el borde.
    for (var k = 0; k < 22; k++) {
      final x = x0 + 4 + az.nextDouble() * (x1 - x0 - 8);
      _arbolito(c, x, arriba + 2 + az.nextDouble() * 8, 6 + az.nextDouble() * 11, k);
    }
    // Agua quieta de la cascada (lo que se mueve va encima).
    final cx = _xCascada;
    c.drawRect(
      Rect.fromLTRB(cx - 16, _cascadaArriba, cx + 16, _cascadaAbajo),
      Paint()..shader = ui.Gradient.linear(Offset(cx - 16, 0), Offset(cx + 16, 0), const [Color(0xbbbfefff), Color(0xffffffff), Color(0xbb9fdcff)], const [0, .5, 1]),
    );

    // Colinas de selva: muchas copas redondas y brillantes, encimadas, de atrás hacia adelante.
    void colinas(double base, double alto, int n, int col, int semilla) {
      final r = Random(semilla);
      double cresta(double x) => base - alto * (.6 + .25 * sin(x * .006 + semilla) + .15 * sin(x * .017 + semilla * 2));
      final o = Path()..moveTo(0, _yAgua + 4);
      for (var x = 0.0; x <= w + 20; x += 24) {
        o.lineTo(x, cresta(x) + 18);
      }
      o
        ..lineTo(w, _yAgua + 4)
        ..close();
      c.drawPath(o, Paint()..color = Color(0xff000000 | col));
      final copas = [
        for (var k = 0; k < n; k++)
          () {
            final x = r.nextDouble() * (w + 60) - 30;
            return (x, cresta(x) + 8 + pow(r.nextDouble(), 1.6) * (_yAgua - cresta(x)), 16 + r.nextDouble() * 26);
          }(),
      ]..sort((a, b) => a.$2.compareTo(b.$2));
      for (final (k, (x, y, rad)) in copas.indexed) {
        _arbolito(c, x, y, rad, k + semilla);
      }
    }

    colinas(548, 70, 140, 0x23843c, 3);
    // Neblina de la cascada.
    for (var k = 0; k < 5; k++) {
      c.drawOval(Rect.fromCenter(center: Offset(cx + (k - 2) * 26, _cascadaAbajo + 4), width: 90, height: 40), Paint()
        ..color = const Color(0x88ffffff)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));
    }
    colinas(592, 46, 110, 0x1a7034, 7);

    // La torre de luz con sus guayas.
    _torre(c);

    // El acantilado con la cueva, y las palmeras encima.
    _acantilado(c);
  }

  /// Copa redonda con luz arriba a la izquierda: se ve en 3D.
  void _arbolito(Canvas c, double x, double y, double r, int semilla) {
    const verdes = [(0xff8ae86a, 0xff36b44c, 0xff176a2e), (0xffb4f06a, 0xff58c234, 0xff257a26), (0xff7adc8c, 0xff2aa860, 0xff0f6038)];
    final (a, b, k) = verdes[semilla % 3];
    c.drawCircle(Offset(x + r * .25, y + r * .3), r, Paint()..color = const Color(0x33002a10));
    c.drawCircle(Offset(x, y), r, Paint()..shader = ui.Gradient.radial(Offset(x - r * .35, y - r * .4), r * 1.5, [Color(a), Color(b), Color(k)], const [0, .45, 1]));
  }

  void _torre(Canvas c) {
    final p = _puntaTorre, base = _yAgua - 6;
    final metal = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xffd8e2ec);
    final sombra = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xff8a98a8);
    final l = Offset(p.dx - 52, base), r = Offset(p.dx + 52, base), a = Offset(p.dx - 8, p.dy), b = Offset(p.dx + 8, p.dy);
    c.drawLine(l, a, metal);
    c.drawLine(r, b, sombra);
    for (var k = 0; k < 8; k++) {
      final u0 = k / 8, u1 = (k + 1) / 8;
      final i0 = Offset.lerp(l, a, u0)!, d0 = Offset.lerp(r, b, u0)!, i1 = Offset.lerp(l, a, u1)!, d1 = Offset.lerp(r, b, u1)!;
      c.drawLine(i0, d1, sombra..strokeWidth = 2.2);
      c.drawLine(d0, i1, metal..strokeWidth = 2.2);
      c.drawLine(i1, d1, metal);
    }
    for (final (y, ancho) in [(p.dy + 40, 70.0), (p.dy + 90, 56.0)]) {
      c.drawLine(Offset(p.dx - ancho, y), Offset(p.dx + ancho, y), metal..strokeWidth = 4);
      for (final s in [-1.0, 1.0]) {
        c.drawCircle(Offset(p.dx + s * ancho, y + 6), 4, Paint()..color = const Color(0xff4ac0ff));
      }
    }
    // Guayas hasta el borde.
    for (final (y, ancho) in [(p.dy + 46, 70.0), (p.dy + 96, 56.0)]) {
      for (final s in [-1.0, 1.0]) {
        final o = Offset(p.dx + s * ancho, y), fin = Offset(s < 0 ? w * .3 : w + 20, y + 40);
        c.drawPath(
          Path()
            ..moveTo(o.dx, o.dy)
            ..quadraticBezierTo((o.dx + fin.dx) / 2, max(o.dy, fin.dy) + 30, fin.dx, fin.dy),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = const Color(0x99304050),
        );
      }
    }
  }

  void _acantilado(Canvas c) {
    final cu = _cueva;
    final roca = Path()
      ..moveTo(0, _yAgua + 30)
      ..lineTo(0, 250)
      ..cubicTo(w * .05, 200, w * .12, 215, w * .17, 262)
      ..cubicTo(w * .22, 300, w * .245, 380, w * .26, 450)
      ..cubicTo(w * .275, 520, w * .29, 560, w * .3, _yAgua + 30)
      ..close();
    c.drawPath(
      roca,
      Paint()..shader = ui.Gradient.linear(Offset(0, 220), Offset(w * .3, _yAgua), const [Color(0xffc8b8a8), Color(0xff9a8878), Color(0xff6a5a52)], const [0, .5, 1]),
    );
    c.save();
    c.clipPath(roca);
    final az = Random(4);
    // Facetas de roca: unas iluminadas y otras en sombra.
    for (var k = 0; k < 26; k++) {
      final o = Offset(az.nextDouble() * w * .3, 240 + az.nextDouble() * 360), t = 30 + az.nextDouble() * 60;
      final cara = Path()
        ..addPolygon([
          for (var q = 0; q < 5; q++) o + Offset(cos(q * 2 * pi / 5 + k) * t * (.7 + az.nextDouble() * .5), sin(q * 2 * pi / 5 + k) * t * .6 * (.7 + az.nextDouble() * .5)),
        ], true);
      final luz = az.nextBool();
      c.drawPath(cara, Paint()..color = luz ? const Color(0x1effffff) : const Color(0x1a2a1810));
      c.drawPath(cara, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = luz ? const Color(0x22ffffff) : const Color(0x182a1810));
    }
    // Luz en el borde de la derecha: volumen.
    c.drawPath(roca.shift(const Offset(-10, 6)), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..color = const Color(0x22ffffff)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    // La boca de la cueva.
    final boca = Path()
      ..moveTo(cu.dx - 120, _yAgua + 20)
      ..cubicTo(cu.dx - 120, cu.dy - 150, cu.dx + 110, cu.dy - 170, cu.dx + 125, _yAgua + 20)
      ..close();
    c.drawPath(boca, Paint()..shader = ui.Gradient.radial(Offset(cu.dx, cu.dy), 170, const [Color(0xff0e0a16), Color(0xff2a1e28), Color(0xff4a3a3a)], const [0, .6, 1]));
    for (var k = 0; k < 9; k++) {
      final x = cu.dx - 90 + k * 22.0, y = cu.dy - 110 + (k - 4).abs() * 9.0;
      c.drawPath(Path()..addPolygon([Offset(x - 9, y - 6), Offset(x + 9, y - 6), Offset(x + 1, y + 22 + az.nextDouble() * 16)], true), Paint()..color = const Color(0xff6a5a52));
    }
    c.restore();
    // Musgo y matas arriba.
    for (var k = 0; k < 22; k++) {
      final u = k / 21, x = u * w * .2, y = 250 - sin(u * pi) * 40 + (u > .8 ? (u - .8) * 120 : 0);
      _arbolito(c, x, y, 18 + az.nextDouble() * 12, k);
    }
    // Palmeras del logo.
    for (final (x, h, s) in [(w * .05, 150.0, .75), (w * .12, 190.0, .85)]) {
      c.save();
      c.translate(0, 236);
      Pincel(c, 1, 3).palma(x, h, s);
      c.restore();
    }
  }

  // ------------------------------------------------------------------ Frente (quieto)

  /// Roca de la iguana.
  Offset get _roca => Offset(w * .62, 808);

  void _pintaFrente(Canvas c) {
    // Playa a la izquierda, con flores.
    final playa = Path()
      ..moveTo(0, 660)
      ..cubicTo(w * .12, 650, w * .2, 690, w * .3, 760)
      ..cubicTo(w * .34, 800, w * .36, 860, w * .38, _alto)
      ..lineTo(0, _alto)
      ..close();
    c.drawPath(playa.shift(const Offset(0, -6)), Paint()..color = const Color(0x88ffffff));
    c.drawPath(playa, Paint()..shader = ui.Gradient.linear(const Offset(0, 650), const Offset(0, _alto), const [Color(0xffffe6a0), Color(0xfff2c46c), Color(0xffd89a48)], const [0, .5, 1]));
    final az = Random(9);
    for (var k = 0; k < 30; k++) {
      final x = az.nextDouble() * w * .3, y = 700 + az.nextDouble() * 190;
      if (x > w * .3 * (y - 650) / 250 + w * .08) continue;
      _mata(c, x, y, k);
    }
    // Roca de la iguana, con cajas de medicina.
    final r = _roca;
    final roca = Path()
      ..moveTo(r.dx - 160, _alto)
      ..cubicTo(r.dx - 150, r.dy - 10, r.dx - 100, r.dy - 70, r.dx - 10, r.dy - 74)
      ..cubicTo(r.dx + 120, r.dy - 80, w + 40, r.dy - 40, w + 40, r.dy + 40)
      ..lineTo(w + 40, _alto)
      ..close();
    c.drawPath(roca.shift(const Offset(0, 12)), Paint()..color = const Color(0x55002040));
    c.drawPath(roca, Paint()..shader = ui.Gradient.linear(Offset(r.dx - 200, r.dy - 80), Offset(r.dx + 160, _alto), const [Color(0xffb8a898), Color(0xff8a7868), Color(0xff4e4038)], const [0, .45, 1]));
    c.save();
    c.clipPath(roca);
    c.drawOval(Rect.fromCenter(center: Offset(r.dx - 60, r.dy - 60), width: 260, height: 60), Paint()
      ..color = const Color(0x55ffffff)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
    c.restore();
    for (var k = 0; k < 6; k++) {
      _mata(c, r.dx - 90 + k * 34.0, r.dy - 60 + (k % 2) * 8 + (k - 2.5).abs() * 4, k + 3);
    }
    // Cajas de medicina, como en el logo.
    _caja(c, r.dx + 70, r.dy - 56, 58);
    _caja(c, r.dx + 124, r.dy - 58, 58);
    _caja(c, r.dx + 96, r.dy - 110, 58);
  }

  void _mata(Canvas c, double x, double y, int k) {
    const flores = [0xffff3b3b, 0xffffd23a, 0xffff8a2a, 0xffffffff, 0xffe8281e];
    for (var h = 0; h < 5; h++) {
      final a = -pi / 2 + (h - 2) * .38;
      c.drawPath(
        Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(x + cos(a) * 18 - 4, y + sin(a) * 18, x + cos(a) * 30, y + sin(a) * 30),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = Color(h.isEven ? 0xff3cc24a : 0xff23963a),
      );
    }
    if (k % 2 == 0) {
      final o = Offset(x + 4, y - 26);
      for (var p = 0; p < 5; p++) {
        final a = p * 2 * pi / 5;
        c.drawCircle(o + Offset(cos(a), sin(a)) * 6, 5, Paint()..color = Color(flores[k % flores.length]));
      }
      c.drawCircle(o, 3.5, Paint()..color = const Color(0xffffef9a));
    }
  }

  /// Caja de medicina en 3D: frente, tapa y lado, con su cruz roja.
  void _caja(Canvas c, double x, double y, double s) {
    final f = Rect.fromLTWH(x, y, s, s * .8);
    final d = Offset(s * .32, -s * .22);
    final tapa = Path()..addPolygon([f.topLeft, f.topLeft + d, f.topRight + d, f.topRight], true);
    final lado = Path()..addPolygon([f.topRight, f.topRight + d, f.bottomRight + d, f.bottomRight], true);
    c.drawPath(lado, Paint()..shader = ui.Gradient.linear(f.topRight, f.topRight + Offset(d.dx, 0), const [Color(0xffc4ced8), Color(0xffa4b0bc)]));
    c.drawPath(tapa, Paint()..color = const Color(0xffffffff));
    c.drawRect(f, Paint()..shader = ui.Gradient.linear(f.topLeft, f.bottomRight, const [Color(0xffffffff), Color(0xffe4eaf0)]));
    for (final p in [tapa, lado]) {
      c.drawPath(p, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0x557890a0));
    }
    c.drawRect(f, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0x557890a0));
    final o = f.center, g = s * .13, l = s * .27;
    final rojo = Paint()..color = const Color(0xffe8282c);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: l * 2, height: g * 2), const Radius.circular(2)), rojo);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: g * 2, height: l * 2), const Radius.circular(2)), rojo);
    // Cruz del lado, inclinada.
    c.save();
    c.translate(f.right + d.dx / 2, f.center.dy + d.dy / 2);
    c.transform(Float64List.fromList([.45, -.32, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]));
    c.drawRect(Rect.fromCenter(center: Offset.zero, width: l * 2, height: g * 2), rojo..color = const Color(0xffc81e24));
    c.drawRect(Rect.fromCenter(center: Offset.zero, width: g * 2, height: l * 2), rojo);
    c.restore();
  }

  // ------------------------------------------------------------------ Lo que se mueve

  void _cascada(Canvas c, double t) {
    final cx = _xCascada, largo = _cascadaAbajo - _cascadaArriba;
    final p = Paint()
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 9; k++) {
      final x = cx - 12 + k * 3.0, u = (t * .9 + k * .37) % 1;
      final y = _cascadaArriba + u * largo;
      c.drawLine(Offset(x, y), Offset(x, min(_cascadaAbajo, y + 26)), p..color = Color.fromRGBO(255, 255, 255, .85 * (1 - u * .5)));
    }
    for (var k = 0; k < 4; k++) {
      final u = (t * .6 + k / 4) % 1;
      c.drawCircle(Offset(cx + (k - 1.5) * 18, _cascadaAbajo - 4 - u * 24), 10 + 14 * u, Paint()..color = Color.fromRGBO(255, 255, 255, .35 * (1 - u)));
    }
  }

  void _chispaTorre(Canvas c, double t) {
    final u = t % 3.4;
    if (u > .5) return;
    final p = _puntaTorre + const Offset(30, -26), f = sin(u / .5 * pi);
    final im = _sprite('destello', const Rect.fromLTWH(-32, -32, 64, 64), _destello);
    _pegar(c, im, Rect.fromCircle(center: p, radius: 50 * f), Paint()
      ..blendMode = BlendMode.plus
      ..colorFilter = const ColorFilter.mode(Color(0xffffe040), BlendMode.modulate));
    final rayo = Path()..addPolygon([p + const Offset(4, -30), p + const Offset(-10, 2), p + const Offset(0, 2), p + const Offset(-6, 30), p + const Offset(12, -6), p + const Offset(2, -6)], true);
    c.drawPath(rayo, Paint()..color = Color.fromRGBO(255, 230, 60, f));
    c.drawPath(rayo, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Color.fromRGBO(255, 255, 255, f));
  }

  void _murcielagos(Canvas c, double t) {
    final cu = _cueva;
    for (var k = 0; k < 3; k++) {
      final a = t * (.7 + k * .15) + k * 2.1;
      final o = cu + Offset(cos(a) * (60 + k * 25), -120 + sin(a * 1.3) * 26 - k * 16);
      final aleteo = sin(t * 14 + k);
      c.save();
      c.translate(o.dx, o.dy);
      c.scale(.8);
      final ala = Paint()..color = const Color(0xff3a2c48);
      for (final s in [-1.0, 1.0]) {
        c.drawPath(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(s * 14, -14 * aleteo - 6, s * 26, -6 * aleteo)
            ..quadraticBezierTo(s * 18, 2, s * 12, 6)
            ..quadraticBezierTo(s * 6, 2, 0, 4)
            ..close(),
          ala,
        );
      }
      c.drawOval(const Rect.fromLTWH(-5, -4, 10, 12), Paint()..color = const Color(0xff4c3c5c));
      c.drawCircle(const Offset(-2, -1), 1.3, Paint()..color = const Color(0xffffe060));
      c.drawCircle(const Offset(2, -1), 1.3, Paint()..color = const Color(0xffffe060));
      c.restore();
    }
  }

  void _guacamayas(Canvas c, double t) {
    for (var k = 0; k < 3; k++) {
      final x = (t * 70 + k * 95) % (w + 500) - 250, y = 250.0 + k * 34 + sin(t * 1.3 + k) * 22;
      c.save();
      c.translate(x, y);
      c.scale(.9 - k * .1);
      dibujarGuacamaya(Pincel(c, 1), t: t + k * .7, tipo: k);
      c.restore();
    }
  }

  void _helicoptero(Canvas c, double t) {
    final x = w + 250 - (t * 55 + w * .6) % (w + 600), y = 120 + sin(t * .9) * 14;
    c.save();
    c.translate(x, y);
    c.rotate(-.05 + sin(t * .9) * .02);
    // Cola.
    c.drawPath(Path()..addPolygon(const [Offset(30, -6), Offset(120, -14), Offset(122, -4), Offset(30, 10)], true), Paint()..shader = ui.Gradient.linear(const Offset(0, -14), const Offset(0, 10), const [Color(0xffff6a4a), Color(0xffc8281e)]));
    c.drawPath(Path()..addPolygon(const [Offset(112, -14), Offset(128, -38), Offset(134, -36), Offset(124, -6)], true), Paint()..color = const Color(0xffe03a28));
    // Rotor de la cola, girando.
    c.save();
    c.translate(126, -12);
    c.rotate(t * 30);
    c.drawLine(const Offset(-14, 0), const Offset(14, 0), Paint()
      ..strokeWidth = 3
      ..color = const Color(0x99303840));
    c.restore();
    // Cabina en 3D.
    final cuerpo = Rect.fromCenter(center: Offset.zero, width: 96, height: 56);
    c.drawOval(cuerpo, Paint()..shader = ui.Gradient.radial(const Offset(-14, -16), 70, const [Color(0xffffffff), Color(0xfff0f4f8), Color(0xffb8c4d0)], const [0, .5, 1]));
    c.drawPath(
      Path()..addArc(cuerpo.deflate(2), .3, 2.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..color = const Color(0xffe8342a),
    );
    c.drawPath(
      Path()
        ..moveTo(-44, -4)
        ..quadraticBezierTo(-42, -26, -14, -26)
        ..lineTo(-10, -2)
        ..close(),
      Paint()..shader = ui.Gradient.linear(const Offset(-40, -26), const Offset(-10, 0), const [Color(0xffbff0ff), Color(0xff3aa0e0)]),
    );
    c.drawLine(const Offset(-36, -20), const Offset(-24, -22), Paint()
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xccffffff));
    // Cruz de rescate.
    c.drawRect(const Rect.fromLTWH(10, -10, 16, 5), Paint()..color = const Color(0xffe8282c));
    c.drawRect(const Rect.fromLTWH(15.5, -15.5, 5, 16), Paint()..color = const Color(0xffe8282c));
    // Patines.
    final metal = Paint()
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xff505a66);
    c.drawLine(const Offset(-30, 40), const Offset(34, 40), metal);
    c.drawLine(const Offset(-16, 26), const Offset(-20, 40), metal);
    c.drawLine(const Offset(16, 26), const Offset(20, 40), metal);
    // Rotor grande: un disco borroso que gira.
    c.drawLine(const Offset(0, -28), const Offset(0, -36), metal);
    final g = sin(t * 40);
    c.drawOval(Rect.fromCenter(center: const Offset(0, -38), width: 170, height: 10), Paint()..color = const Color(0x33303840));
    c.drawLine(Offset(-85 * g, -38), Offset(85 * g, -38), Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x99303840));
    c.restore();
  }

  void _agua(Canvas c, double t) {
    final r = Rect.fromLTRB(0, _yAgua, w, _alto);
    c.drawRect(
      r,
      Paint()..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xff8eeaff), Color(0xff2ec4f2), Color(0xff1290de), Color(0xff0a5cbc)], const [0, .2, .55, 1]),
    );
    // Reflejo del sol: rayas de luz que titilan.
    final sx = _sol.dx;
    final luz = Paint()
      ..blendMode = BlendMode.plus
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 20; k++) {
      final y = _yAgua + 8 + k * 15.0, f = .5 + .5 * sin(t * 3 + k * 1.7);
      final ancho = (40 + k * 9) * (.4 + .6 * f);
      c.drawLine(Offset(sx - ancho + sin(t + k) * 10, y), Offset(sx + ancho + sin(t + k) * 10, y), luz
        ..strokeWidth = 3 + k * .2
        ..color = Color.fromRGBO(255, 248, 210, (.5 - k * .02) * f));
    }
    // Olas que corren.
    for (var n = 0; n < 6; n++) {
      final y0 = _yAgua + 30 + n * n * 9.0 + n * 20;
      final o = Path()..moveTo(-10, y0);
      for (var x = -10.0; x <= w + 30; x += 30) {
        o.lineTo(x, y0 + sin(x * (.02 - n * .002) - t * (1.6 + n * .2) + n) * (3 + n));
      }
      c.drawPath(o, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 + n * .5
        ..color = Color.fromRGBO(255, 255, 255, .18 + n * .02));
    }
    // Espuma en la orilla de la playa y de la roca.
    for (var k = 0; k < 3; k++) {
      final u = (t * .5 + k / 3) % 1;
      c.drawArc(Rect.fromCenter(center: Offset(w * .2 + 30 * u, 700 + 18 * u), width: 260 + 60 * u, height: 40), pi * 1.05, pi * .6, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = Color.fromRGBO(255, 255, 255, .6 * (1 - u)));
      c.drawArc(Rect.fromCenter(center: _roca + Offset(-100 - 40 * u, -40 + 10 * u), width: 200 + 80 * u, height: 50), pi * 1.1, pi * .7, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = Color.fromRGBO(255, 255, 255, .55 * (1 - u)));
    }
  }

  /// Destellos de luz sobre el agua y en el aire: estrellitas que titilan.
  void _destellos(Canvas c, double t) {
    final im = _sprite('destello', const Rect.fromLTWH(-32, -32, 64, 64), _destello);
    final az = Random(5);
    final p = Paint()..blendMode = BlendMode.plus;
    for (var k = 0; k < 26; k++) {
      final x = az.nextDouble() * w, y = _yAgua + 20 + az.nextDouble() * 280, fase = az.nextDouble() * 9, vel = 1.5 + az.nextDouble() * 2;
      final f = pow(max(0.0, sin(t * vel + fase)), 4).toDouble();
      if (f < .05) continue;
      _pegar(c, im, Rect.fromCircle(center: Offset(x, y), radius: 8 + 16 * f), p..color = Color.fromRGBO(255, 255, 255, f));
    }
    // Chispitas mágicas que suben despacio.
    const colores = [Color(0xffffd860), Color(0xff8affff), Color(0xffffe36a), Color(0xff90ff9a)];
    for (var k = 0; k < 14; k++) {
      final x = az.nextDouble() * w + sin(t * .6 + k) * 30, vel = 14 + az.nextDouble() * 18;
      final y = _alto - (t * vel + az.nextDouble() * _alto) % (_alto - 120);
      final f = .45 + .55 * sin(t * 3 + k).abs();
      _pegar(c, im, Rect.fromCircle(center: Offset(x, y), radius: 9 * f + 4), Paint()
        ..blendMode = BlendMode.plus
        ..colorFilter = ColorFilter.mode(colores[k % 4].withValues(alpha: f * .9), BlendMode.modulate));
    }
  }

  static void _destello(Canvas c) {
    c.drawCircle(Offset.zero, 30, Paint()..shader = ui.Gradient.radial(Offset.zero, 30, const [Color(0x88ffffff), Color(0x00ffffff)]));
    final estrella = Path()
      ..moveTo(0, -30)
      ..quadraticBezierTo(3, -3, 30, 0)
      ..quadraticBezierTo(3, 3, 0, 30)
      ..quadraticBezierTo(-3, 3, -30, 0)
      ..quadraticBezierTo(-3, -3, 0, -30)
      ..close();
    c.drawPath(estrella, Paint()..color = const Color(0xffffffff));
  }

  void _botes(Canvas c, double t) {
    // Velero de colores, lejos.
    final xv = (t * 16 + w * .58) % (w + 300) - 150;
    _flotando(c, xv, _yAgua + 34, .62, t, (c) => _velero(c));
    // Curiara.
    final xc = w * .3 + sin(t * .2) * 60;
    _flotando(c, xc, _yAgua + 82, .8, t, (c) => _curiara(c, t));
    // La lancha de rescate, cerca.
    final xl = w * .47 + sin(t * .25) * 30;
    _flotando(c, xl, 742, 1.2, t, (c) => _lancha(c, t));
  }

  /// Algo que sube y baja con las olas, y se inclina con ellas.
  void _flotando(Canvas c, double x, double base, double esc, double t, void Function(Canvas) dibujo) {
    final y = _ola(x, t, base), pend = (_ola(x + 20, t, base) - _ola(x - 20, t, base)) / 40;
    c.save();
    c.translate(x, y);
    c.rotate(atan(pend) * .9);
    c.scale(esc);
    c.drawOval(const Rect.fromLTWH(-80, 2, 160, 14), Paint()..color = const Color(0x33003060));
    dibujo(c);
    c.restore();
  }

  void _lancha(Canvas c, double t) {
    // Estela de espuma.
    for (var k = 0; k < 4; k++) {
      final u = (t * 1.2 + k / 4) % 1;
      c.drawOval(Rect.fromCenter(center: Offset(-90 - u * 70, 6), width: 30 + 30 * u, height: 8), Paint()..color = Color.fromRGBO(255, 255, 255, .7 * (1 - u)));
    }
    // Casco gris y flotadores naranjas.
    c.drawPath(
      Path()
        ..moveTo(-82, -6)
        ..lineTo(74, -6)
        ..quadraticBezierTo(96, -6, 90, 6)
        ..lineTo(-78, 8)
        ..close(),
      Paint()..color = const Color(0xff505c68),
    );
    final tubo = RRect.fromRectAndRadius(const Rect.fromLTWH(-88, -26, 184, 26), const Radius.circular(13));
    c.drawRRect(tubo, Paint()..shader = ui.Gradient.linear(const Offset(0, -26), const Offset(0, 0), const [Color(0xffffc070), Color(0xffff7a1a), Color(0xffc84a08)], const [0, .45, 1]));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-80, -23, 160, 6), const Radius.circular(3)), Paint()..color = const Color(0x88ffffff));
    for (final x in [-50.0, 0.0, 50.0]) {
      c.drawRect(Rect.fromLTWH(x, -26, 6, 26), Paint()..color = const Color(0xff2a2a30));
    }
    // Motor fuera de borda.
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-112, -44, 26, 34), const Radius.circular(6)), Paint()..shader = ui.Gradient.linear(const Offset(-112, 0), const Offset(-86, 0), const [Color(0xff3a4048), Color(0xff1a1e24)]));
    c.drawLine(const Offset(-100, -10), const Offset(-102, 10), Paint()
      ..strokeWidth = 5
      ..color = const Color(0xff1a1e24));
    // Banderita con la cruz.
    c.drawLine(const Offset(70, -26), const Offset(70, -78), Paint()
      ..strokeWidth = 3
      ..color = const Color(0xff6a6a70));
    final flamea = sin(t * 6) * 4;
    final bandera = Path()
      ..moveTo(70, -78)
      ..quadraticBezierTo(84, -80 + flamea, 98, -74)
      ..lineTo(98, -54)
      ..quadraticBezierTo(84, -60 + flamea, 70, -56)
      ..close();
    c.drawPath(bandera, Paint()..color = const Color(0xffffffff));
    c.drawRect(const Rect.fromLTWH(80, -69, 10, 3.5), Paint()..color = const Color(0xffe8282c));
    c.drawRect(const Rect.fromLTWH(83.2, -72, 3.5, 10), Paint()..color = const Color(0xffe8282c));
    // Salvavidas.
    c.drawCircle(const Offset(20, -36), 12, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..shader = const SweepGradient(colors: [Color(0xffffffff), Color(0xffff3030), Color(0xffffffff), Color(0xffff3030), Color(0xffffffff)]).createShader(Rect.fromCircle(center: const Offset(20, -36), radius: 12)));
  }

  void _velero(Canvas c) {
    c.drawPath(
      Path()
        ..moveTo(-50, -4)
        ..lineTo(50, -4)
        ..lineTo(36, 10)
        ..lineTo(-38, 10)
        ..close(),
      Paint()..shader = ui.Gradient.linear(const Offset(0, -4), const Offset(0, 10), const [Color(0xff4a7ad8), Color(0xff20408c)]),
    );
    c.drawLine(const Offset(0, -4), const Offset(0, -120), Paint()
      ..strokeWidth = 3
      ..color = const Color(0xff704a2c));
    // Vela blanca con franjas rojas, de marinero.
    const franjas = [Color(0xffffffff), Color(0xffe8342c), Color(0xffffffff), Color(0xffe8342c), Color(0xffffffff)];
    for (var k = 0; k < franjas.length; k++) {
      final y0 = -116 + k * 21.0, y1 = y0 + 21;
      c.drawPath(Path()..addPolygon([Offset(4, y0), Offset(4 + 62 * (y0 + 120) / 112, y0), Offset(4 + 62 * (y1 + 120) / 112, y1), Offset(4, y1)], true), Paint()..color = franjas[k]);
    }
    c.drawPath(Path()..addPolygon(const [Offset(-4, -100), Offset(-44, -12), Offset(-4, -12)], true), Paint()..color = const Color(0xfffffcf0));
  }

  void _curiara(Canvas c, double t) {
    c.drawPath(
      Path()
        ..moveTo(-70, -12)
        ..quadraticBezierTo(0, 6, 70, -12)
        ..quadraticBezierTo(50, 10, 0, 10)
        ..quadraticBezierTo(-50, 10, -70, -12)
        ..close(),
      Paint()..shader = ui.Gradient.linear(const Offset(0, -12), const Offset(0, 10), const [Color(0xffd08a48), Color(0xff8a4c20)]),
    );
    // Remo que va y viene.
    final a = sin(t * 2.2) * .5;
    c.save();
    c.translate(10, -14);
    c.rotate(.5 + a);
    c.drawLine(const Offset(0, -20), const Offset(0, 40), Paint()
      ..strokeWidth = 3.5
      ..color = const Color(0xff6a3c18));
    c.drawOval(const Rect.fromLTWH(-6, 32, 12, 20), Paint()..color = const Color(0xff8a5228));
    c.restore();
    // Remero con sombrero.
    c.drawOval(const Rect.fromLTWH(-6, -40, 22, 28), Paint()..color = const Color(0xff2aa8e8));
    c.drawCircle(const Offset(5, -48), 9, Paint()..color = const Color(0xffc8864c));
    c.drawOval(const Rect.fromLTWH(-12, -60, 34, 8), Paint()..color = const Color(0xffffd23a));
    c.drawOval(const Rect.fromLTWH(-3, -66, 16, 10), Paint()..color = const Color(0xffffd23a));
  }

  void _iguana(Canvas c, double t) {
    final r = _roca;
    c.save();
    c.translate(r.dx - 6, r.dy - 72 + sin(t * 2) * 1.2);
    c.scale(-1.05, 1.05);
    // Respira, mueve la cola y abre la boca de vez en cuando.
    final boca = max(0.0, sin(t * .9) - .85) * 6;
    dibujarIguana(Pincel(c, 1), pielVerde, t: t * .5, boca: boca.clamp(0, 1));
    c.restore();
  }

  void _mangos(Canvas c, double t) {
    final im = _sprite('destello', const Rect.fromLTWH(-32, -32, 64, 64), _destello);
    for (final (k, x, base, dorado) in [(0, w * .36, 830.0, false), (1, w * .44, 856.0, true), (2, w * .53, 815.0, false)]) {
      final y = _ola(x, t, base) - 8;
      c.save();
      c.translate(x, y);
      c.rotate(sin(t * 1.4 + k) * .25);
      c.scale(1.1);
      dibujarMango(Pincel(c, 1), 0, dorado);
      c.restore();
      final f = pow(max(0.0, sin(t * 1.8 + k * 2)), 8).toDouble();
      if (f > .05) _pegar(c, im, Rect.fromCircle(center: Offset(x + 10, y - 16), radius: 26 * f), Paint()..blendMode = BlendMode.plus);
    }
  }

  void _mariposas(Canvas c, double t) {
    const colores = [(0xff2ab0ff, 0xff0a5cd8)];
    for (var k = 0; k < 1; k++) {
      final a = t * (.5 + k * .13) + k * 2;
      final o = Offset(w * (.1 + k * .09) + cos(a) * 70, 700 + sin(a * 1.7) * 40 - k * 30);
      final (luz, sombra) = colores[k];
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(sin(a) * .3);
      final ala = (sin(t * 13 + k * 3)).abs() * .8 + .2;
      for (final s in [-1.0, 1.0]) {
        c.save();
        c.scale(s * ala, 1);
        c.drawOval(const Rect.fromLTWH(0, -16, 18, 16), Paint()..shader = ui.Gradient.radial(const Offset(6, -10), 16, [Color(luz), Color(sombra)]));
        c.drawOval(const Rect.fromLTWH(0, -2, 12, 12), Paint()..color = Color(sombra));
        c.drawCircle(const Offset(10, -9), 2.5, Paint()..color = const Color(0xccffffff));
        c.restore();
      }
      c.drawLine(const Offset(0, -10), const Offset(0, 8), Paint()
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xff2a1c18));
      c.restore();
    }
  }
}
