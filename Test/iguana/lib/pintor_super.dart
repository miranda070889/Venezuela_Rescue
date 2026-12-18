part of 'pintor.dart';

/// Lo que se ve de los superpoderes: el jugador transparente, los relámpagos de la tormenta,
/// el aura del imán, de la regeneración y del super salto, y lo que queda en el HUD.
extension PintorSuper on Pintor {
  /// Dibuja al jugador con [dibujar] (a pie, en la moto, la avioneta...) y encima el efecto
  /// del superpoder. Todo en coordenadas del mundo.
  void _conSuper(Mundo m, void Function() dibujar) {
    final sp = m.superpoder;
    if (m.resucitando) {
      // El Fénix lo levanta entre llamas.
      dibujar();
      _c.save();
      _c.translate(m.x, m.y - m.alto / 2);
      dibujarRenacer(_c, _t, m.muerto / duraRenacer);
      _c.restore();
      return;
    }
    if (sp == null || m.superT <= 0) {
      dibujar();
      _relampagos(m);
      return;
    }
    final k = Color(sp.color), cy = m.y - m.alto / 2, pulso = .5 + .5 * sin(_t * 8);
    if (m.invisible) {
      // Transparente y azulado, como un fantasma; parpadea al final para avisar que se acaba.
      final fin = m.superT < 2.5 && (_t * 8).floor().isEven;
      final a = fin ? .7 : .34 + .08 * pulso;
      _c.saveLayer(
        Rect.fromCenter(center: Offset(m.x, cy), width: 900, height: 800),
        Paint()..colorFilter = ColorFilter.matrix([.6, 0, 0, 0, 40, 0, .75, 0, 0, 50, 0, 0, .9, 0, 80, 0, 0, 0, a, 0]),
      );
      dibujar();
      _c.restore();
      _brillo(m.x, cy, 90 + 10 * pulso, const Color(0x339ad8ff));
    } else {
      // Un aura del color del poder detrás del jugador.
      _brillo(m.x, cy, 110 + 16 * pulso, k.withValues(alpha: .35));
      dibujar();
      if (m.imanCosmico) {
        // Anillos que se cierran sobre el jugador.
        for (var i = 0; i < 3; i++) {
          final u = (_t * .9 + i / 3) % 1, r = 260 * (1 - u) + 30;
          _c.drawCircle(Offset(m.x, cy), r, Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5 * (1 - u) + 1
            ..color = k.withValues(alpha: .55 * u));
        }
      }
      if (m.superSalto) {
        // Resortes de luz en los pies.
        for (final d in [-14.0, 14.0]) {
          _brillo(m.x + d, m.y - 4, 22 + 6 * pulso, k.withValues(alpha: .55));
        }
      }
      if (m.regenerando) {
        // Corazoncitos que suben alrededor.
        for (var i = 0; i < 4; i++) {
          final u = (_t * .7 + i / 4) % 1;
          dibujarCorazon(_c, Offset(m.x + sin(i * 2.1 + _t * 2) * 50, cy + 40 - u * 140), 9, alfa: (1 - u) * .9);
        }
      }
    }
    _relampagos(m);
  }

  /// Los relámpagos de la tormenta: bajan del cielo en zigzag hasta el enemigo o el suelo.
  void _relampagos(Mundo m) => _dibujarRelampagos(m.relampagos);

  void _dibujarRelampagos(List<Relampago> rayos) {
    for (final r in rayos) {
      final u = r.t / Relampago.dura, a = (1 - u).clamp(0.0, 1.0);
      final arriba = r.y - 1300;
      final rnd = Random((r.x * 7 + r.y).round());
      final rayo = Path()..moveTo(r.x + r.ancla * 260, arriba);
      const pasos = 9;
      for (var i = 1; i <= pasos; i++) {
        final f = i / pasos, x = r.x + r.ancla * 260 * (1 - f) + (i < pasos ? (rnd.nextDouble() - .5) * 90 : 0);
        rayo.lineTo(x, arriba + (r.y - arriba) * f);
      }
      _c.drawPath(rayo, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeJoin = StrokeJoin.round
        ..color = Color.fromRGBO(255, 230, 120, .25 * a));
      _c.drawPath(rayo, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeJoin = StrokeJoin.round
        ..color = Color.fromRGBO(255, 248, 190, .9 * a));
      _c.drawPath(rayo, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..color = Color.fromRGBO(255, 255, 255, a));
      _brillo(r.x, r.y, 70 * a + 20, Color.fromRGBO(255, 240, 150, .5 * a));
    }
  }

  /// En el HUD: la pantalla destella con la tormenta, y abajo de los corazones queda el
  /// superpoder que está activo con lo que le falta.
  void _hudSuper(Mundo m) {
    if (m.mascota == 'fenix') {
      // Las dos llamas del Fénix: la del recorrido y la del jefe. Se apaga la que ya se usó.
      for (final (i, queda) in [m.fenixRuta, m.fenixJefe].indexed) {
        _llamaFenix(Offset(296 + i * 26, 84), queda);
      }
    }
    final sp = m.superpoder;
    if (sp == null || m.superT <= 0) return;
    if (m.tormenta) {
      // Cielo oscuro de tormenta y un destello con cada rayo nuevo.
      _c.drawRect(Rect.fromLTWH(0, 0, _w, altoVista), Paint()..color = const Color(0x3a101830));
      final nuevo = m.relampagos.where((r) => r.t < .08).length;
      if (nuevo > 0) _c.drawRect(Rect.fromLTWH(0, 0, _w, altoVista), Paint()..color = Color.fromRGBO(255, 250, 220, min(.3, .1 * nuevo)));
    }
    final k = Color(sp.color), u = m.superT / sp.dura;
    const x = 26.0, y = 96.0, ancho = 220.0;
    final caja = RRect.fromRectAndRadius(const Rect.fromLTWH(x, y, ancho, 30), const Radius.circular(15));
    _c.drawRRect(caja, Paint()..color = const Color(0xaa0a1020));
    _c.save();
    _c.clipRRect(caja);
    _c.drawRect(Rect.fromLTWH(x, y, ancho * u, 30), Paint()..color = k.withValues(alpha: .55));
    _c.restore();
    _c.drawRRect(caja, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = k);
    texto(_c, '${sp.nombre}  ${m.superT.ceil()}s', const Offset(x + 14, y + 8), 17);
  }

  void _llamaFenix(Offset o, bool queda) {
    if (queda) _brillo(o.dx, o.dy - 8, 20 + 3 * sin(_t * 6 + o.dx), const Color(0xaaff4020));
    for (final (e, k) in queda ? const [(1.0, Color(0xffe02818)), (.68, Color(0xffff8a20)), (.36, Color(0xfffff0a0))] : const [(1.0, Color(0x99303850)), (.62, Color(0x99485068))]) {
      _c.drawPath(
        Path()
          ..moveTo(o.dx, o.dy)
          ..cubicTo(o.dx - 14 * e, o.dy - 2 * e, o.dx - 9 * e, o.dy - 13 * e, o.dx - 2 * e, o.dy - 25 * e)
          ..cubicTo(o.dx + 1 * e, o.dy - 17 * e, o.dx + 5 * e, o.dy - 17 * e, o.dx + 6 * e, o.dy - 20 * e)
          ..cubicTo(o.dx + 12 * e, o.dy - 11 * e, o.dx + 12 * e, o.dy - 1 * e, o.dx, o.dy)
          ..close(),
        Paint()..color = k,
      );
    }
  }
}
