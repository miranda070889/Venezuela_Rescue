import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'arte_base.dart';
import 'arte_fauna.dart' show dibujarMono;

/// Fondo de la tienda y del perfil: la selva, sencilla y de colores vivos, con dos monos en
/// una rama. Se mueve apenas (los monos, unas hojas y unas lucecitas) para no distraer de lo
/// que se va a comprar.
///
/// Lo quieto se dibuja una sola vez como imagen; en cada cuadro solo se pinta lo poco que se mueve.
class FondoSelva extends StatefulWidget {
  const FondoSelva({super.key, this.animar = true, this.child});
  final bool animar;
  final Widget? child;

  @override
  State<FondoSelva> createState() => _FondoSelvaState();
}

class _FondoSelvaState extends State<FondoSelva> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tic);
  final _t = ValueNotifier<double>(0);
  final _quieto = _Quieto();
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
  void didUpdateWidget(FondoSelva old) {
    super.didUpdateWidget(old);
    if (old.animar != widget.animar) _encender();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    _quieto.imagen?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pr = MediaQuery.devicePixelRatioOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(painter: _PintaSelva(_quieto, _t, pr), child: const SizedBox.expand()),
        ),
        ?widget.child,
      ],
    );
  }
}

/// La imagen de lo que no se mueve, para el tamaño de pantalla actual.
class _Quieto {
  ui.Image? imagen;
  Size tam = Size.zero;
}

/// Alto de la escena: todo se dibuja en estas medidas y se ajusta a la pantalla.
const _alto = 720.0;

/// Altura de la rama de los monos (justo debajo de la barra de arriba).
const _yRama = 64.0;

class _PintaSelva extends CustomPainter {
  _PintaSelva(this.q, this.t, this.pr) : super(repaint: t);
  final _Quieto q;
  final ValueNotifier<double> t;
  final double pr;

  /// Hoja grande de selva, con su nervio: nace en el origen y apunta hacia arriba.
  static void _hoja(Canvas c, double largo, double ancho, Color k1, Color k2) {
    final h = Path()
      ..moveTo(0, 0)
      ..cubicTo(-ancho, -largo * .3, -ancho * .8, -largo * .8, 0, -largo)
      ..cubicTo(ancho * .8, -largo * .8, ancho, -largo * .3, 0, 0);
    c.drawPath(h, Paint()..shader = ui.Gradient.linear(Offset(-ancho, 0), Offset(ancho, 0), [k1, k2]));
    final n = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x55f0ffc0);
    c.drawLine(Offset.zero, Offset(0, -largo * .94), n);
    for (var k = 1; k < 6; k++) {
      final y = -largo * k / 6.4;
      final a = ancho * .62 * sin(k / 6 * pi);
      c.drawLine(Offset(0, y), Offset(-a, y - largo * .08), n..strokeWidth = 1.3);
      c.drawLine(Offset(0, y), Offset(a, y - largo * .08), n);
    }
  }

  void _pintaQuieto(Canvas c, double w) {
    // Luz de selva: verde vivo arriba, verde azulado abajo.
    c.drawRect(
      Rect.fromLTWH(0, 0, w, _alto),
      Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(0, _alto), const [Color(0xff2fc060), Color(0xff159a6a), Color(0xff0c6e68), Color(0xff0a5260)], const [0, .35, .75, 1]),
    );
    // Rayos de sol que entran por arriba a la izquierda.
    for (var k = 0; k < 5; k++) {
      final x = w * (.08 + k * .17);
      c.drawPath(
        Path()..addPolygon([Offset(x, -10), Offset(x + 70, -10), Offset(x + 330, _alto), Offset(x + 150, _alto)], true),
        Paint()..shader = ui.Gradient.linear(Offset(x, 0), Offset(x + 200, _alto), const [Color(0x30fff8a0), Color(0x00fff8a0)]),
      );
    }
    // Copas lejanas, apenas más claras: dan profundidad sin distraer.
    final r = Random(7);
    for (final (y, k, n) in [(250.0, const Color(0x2060f0a0), 16), (430.0, const Color(0x2238d890), 14), (610.0, const Color(0x2a20b888), 12)]) {
      for (var i = 0; i < n; i++) {
        c.drawCircle(Offset(r.nextDouble() * w, y + r.nextDouble() * 90), 60 + r.nextDouble() * 80, Paint()..color = k);
      }
    }
    // Troncos a los lados.
    for (final (x, g) in [(-18.0, 76.0), (w - 58, 76.0)]) {
      c.drawRect(
        Rect.fromLTWH(x, 0, g, _alto),
        Paint()..shader = ui.Gradient.linear(Offset(x, 0), Offset(x + g, 0), const [Color(0xff3a2416), Color(0xff8a5a30), Color(0xff4a2e1a)], const [0, .45, 1]),
      );
      for (var y = 30.0; y < _alto; y += 46 + r.nextDouble() * 30) {
        c.drawArc(Rect.fromLTWH(x + 10, y, g - 20, 16), .2, pi - .4, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0x55241208));
      }
    }
    // La rama de los monos, de lado a lado.
    final rama = Path()
      ..moveTo(-10, _yRama + 10)
      ..quadraticBezierTo(w * .3, _yRama - 12, w * .5, _yRama)
      ..quadraticBezierTo(w * .75, _yRama + 12, w + 10, _yRama - 6);
    c.drawPath(rama, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 17
      ..color = const Color(0xff4a2e1a));
    c.drawPath(rama.shift(const Offset(0, -4)), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = const Color(0xff9a6a3a));
    // Hojitas de la rama y lianas que cuelgan.
    for (var x = 70.0; x < w - 60; x += 58 + r.nextDouble() * 50) {
      final y = _yRama + 6 + sin(x / w * 2 * pi) * 5;
      c.save();
      c.translate(x, y);
      c.rotate(pi + (r.nextDouble() - .5) * 1.1);
      _hoja(c, 30 + r.nextDouble() * 18, 9, const Color(0xff60e060), const Color(0xff22a848));
      c.restore();
    }
    for (final (f, largo) in [(.105, 250.0), (.2, 150.0), (.83, 190.0), (.915, 300.0)]) {
      final x = w * f;
      final l = Path()
        ..moveTo(x, _yRama)
        ..quadraticBezierTo(x + 16, _yRama + largo * .5, x - 6, _yRama + largo);
      c.drawPath(l, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..color = const Color(0xff1c8a40));
      for (final me in l.computeMetrics()) {
        for (var d = 26.0; d < me.length; d += 34) {
          final p = me.getTangentForOffset(d)!.position;
          c.drawOval(Rect.fromCenter(center: p + Offset(d % 68 < 34 ? 9 : -9, 0), width: 18, height: 9), Paint()..color = const Color(0xff48d058));
        }
      }
    }
    // Matas del piso: una franja baja, con unas flores.
    for (var x = -20.0; x < w + 40; x += 44) {
      final h = 46 + r.nextDouble() * 46;
      for (final a in [-.5, 0.0, .5]) {
        c.save();
        c.translate(x + r.nextDouble() * 16, _alto + 8);
        c.rotate(a + (r.nextDouble() - .5) * .3);
        _hoja(c, h, 12, const Color(0xff3ad060), const Color(0xff128a48));
        c.restore();
      }
    }
    for (var k = 0; k < 9; k++) {
      final o = Offset(w * (.06 + k * .11) + r.nextDouble() * 30, _alto - 22 - r.nextDouble() * 26);
      final col = const [Color(0xffffd030), Color(0xffff7028), Color(0xffffffff)][k % 3];
      for (var j = 0; j < 5; j++) {
        c.drawCircle(o + Offset(cos(j * 1.257) * 6, sin(j * 1.257) * 6), 4.6, Paint()..color = col);
      }
      c.drawCircle(o, 3.4, Paint()..color = const Color(0xffe04828));
    }
    // El centro un poco más oscuro: ahí va lo que se lee.
    c.drawRect(
      Rect.fromLTWH(0, 0, w, _alto),
      Paint()..shader = ui.Gradient.radial(Offset(w / 2, _alto * .55), max(w, _alto) * .62, const [Color(0x3a002028), Color(0x00002028)]),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final e = size.height / _alto, w = size.width / e;
    if (q.imagen == null || q.tam != size) {
      // Lo quieto, una sola vez por tamaño de pantalla.
      final esc = e * pr.clamp(1.0, 1.5);
      final rec = ui.PictureRecorder();
      final c = Canvas(rec)..scale(esc);
      _pintaQuieto(c, w);
      final foto = rec.endRecording();
      q.imagen?.dispose();
      q.imagen = foto.toImageSync((w * esc).ceil(), (_alto * esc).ceil());
      q.tam = size;
      foto.dispose();
    }
    final im = q.imagen!;
    canvas.drawImageRect(im, Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()), Offset.zero & size, Paint()..filterQuality = FilterQuality.low);
    canvas.save();
    canvas.scale(e);
    final s = t.value;
    // Hojas grandes en las esquinas, que se mecen despacio.
    for (final (x, a, f) in [(34.0, .5, 0.0), (70.0, .95, 1.3), (w - 34, -.5, 2.1), (w - 70, -.95, 3.4)]) {
      canvas.save();
      canvas.translate(x, _alto + 14);
      canvas.rotate(a + sin(s * .8 + f) * .035);
      _hoja(canvas, 250, 44, const Color(0xff58e868), const Color(0xff139a4c));
      canvas.restore();
    }
    // Los monos en la rama: uno a cada lado, mirándose.
    for (final (f, d) in [(.36, 1.0), (.64, -1.0)]) {
      canvas.save();
      canvas.translate(w * f, _yRama - 6 + sin(s * 1.3 + f * 9) * 1.5);
      canvas.scale(d * .74, .74);
      dibujarMono(Pincel(canvas, 1), t: s * .6 + f * 5, piedra: false);
      canvas.restore();
    }
    // Lucecitas que flotan.
    for (var k = 0; k < 10; k++) {
      final u = (s * .035 + k * .37) % 1;
      final o = Offset(w * ((k * .173 + .05) % 1) + sin(s * .5 + k) * 22, _alto * (1 - u));
      final b = sin(u * pi) * (.35 + .25 * sin(s * 2 + k * 2));
      canvas.drawCircle(o, 7, Paint()..color = Color.fromRGBO(255, 250, 170, b * .35));
      canvas.drawCircle(o, 2.4, Paint()..color = Color.fromRGBO(255, 255, 220, b));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PintaSelva o) => false;
}
