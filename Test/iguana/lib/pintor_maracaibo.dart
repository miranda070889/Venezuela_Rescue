part of 'pintor.dart';

/// El paseo a pie por Maracaibo (mundo 7, antes de subirse a la moto): un día radiante con
/// nubes blancas y la ciudad lejana; cerca del muelle aparecen el lago y el puente en el
/// horizonte. Al final del muelle espera la moto de agua.
extension PintorMaracaibo on Pintor {
  /// Qué tanto se ve ya el lago: nada en la ciudad, todo al llegar al malecón.
  double _vistaLago(Mundo m) => ((m.x - (m.nivel.muelle! - 4200)) / 2400).clamp(0.0, 1.0);

  void _cieloPaseo(Mundo m) {
    _sol(1);
    // Nubes blancas y gorditas.
    for (var n = 0; n < 7; n++) {
      final x = (n * 380 - camX * .04 + _t * 8) % (_w + 800) - 400, y = 70.0 + n * 61 % 170;
      for (var q = 0; q < 4; q++) {
        _mancha(Rect.fromCenter(center: Offset(x + q * 60, y + sin(q * 2.1 + n) * 12), width: 210, height: 84), const Color(0xd8ffffff), mezcla: BlendMode.srcOver);
      }
    }
    final lago = _vistaLago(m);
    // La ciudad lejana, clarita por la distancia.
    const b = Rect.fromLTWH(0, -260, 1600, 262);
    final ciudad = _sprite('ciudadMaracaibo', b, .7, _ciudadLejos);
    final q = Paint()..color = Color.fromRGBO(255, 255, 255, 1 - lago * .55);
    final ox = -(camX * .13) % 1600;
    for (var x = ox - 1600; x < _w; x += 1600) {
      _pegar(ciudad, b.shift(Offset(x, ySuelo - 70)), q);
    }
    if (lago <= 0) return;
    // El lago al fondo y el puente en el horizonte. Verde y con manchas de crudo, como lo
    // encuentra la moto: el derrame ya llegó a la orilla.
    final hz = ySuelo - 175.0;
    final agua = Rect.fromLTRB(-20, hz, _w + 20, ySuelo + 10);
    _c.drawRect(agua, Paint()..shader = Gradient.linear(agua.topCenter, agua.bottomCenter, [const Color(0xffb0dc94).withValues(alpha: lago), const Color(0xff4cb468).withValues(alpha: lago), const Color(0xff1c7240).withValues(alpha: lago)], const [0, .3, 1]));
    for (var k = 0; k < 9; k++) {
      final d = (k * 41 % 100) / 100, y = hz + 14 + d * 140, w = 60 + d * 150;
      final x = (k * 311.0 - camX * (.05 + d * .2)) % (_w + 300) - 150;
      const b = Rect.fromLTRB(-160, -36, 160, 36);
      _pegar(_sprite('crudo${k % 4}', b, .5, (c) => dibujarMancha(c, k % 4)), Rect.fromCenter(center: Offset(x, y), width: w, height: w * .16), Paint()..color = Color.fromRGBO(0, 0, 0, .85 * lago));
    }
    for (var k = 0; k < 26; k++) {
      final d = (k * 37 % 100) / 100, y = hz + 6 + d * 150, x = (k * 173.0 - camX * (.05 + d * .2) + _t * 9) % (_w + 100) - 50;
      _c.drawLine(Offset(x, y), Offset(x + 10 + 26 * d, y), Paint()
        ..strokeWidth = 1 + 1.6 * d
        ..color = Color.fromRGBO(255, 255, 255, (.2 + .3 * d) * lago));
    }
    _puenteLejos(hz, lago);
  }

  /// El puente sobre el lago visto de lejos: tablero largo con las cinco torres y sus tirantes.
  void _puenteLejos(double hz, double f) {
    final x0 = _w * .22 - (camX % 4000) * .02, y = hz - 6;
    final k = Color.fromRGBO(240, 236, 226, f), tirante = Paint()
      ..strokeWidth = .8
      ..color = Color.fromRGBO(250, 250, 250, .8 * f);
    _c.drawLine(Offset(x0 - 200, y + 4), Offset(x0 + 1100, y - 2), Paint()
      ..strokeWidth = 4
      ..color = k);
    for (var i = 0; i < 26; i++) {
      final px = x0 - 190 + i * 50.0;
      _c.drawLine(Offset(px, y + 3), Offset(px, hz + 8), Paint()
        ..strokeWidth = 2
        ..color = k);
    }
    for (var t = 0; t < 5; t++) {
      final tx = x0 + 330 + t * 110.0, cima = Offset(tx, y - 62);
      _c.drawPath(Path()..addPolygon([Offset(tx - 10, y), Offset(tx - 2, y - 62), Offset(tx + 2, y - 62), Offset(tx + 10, y)], false), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = k);
      for (var c = 1; c <= 4; c++) {
        _c.drawLine(cima, Offset(tx - c * 13, y), tirante);
        _c.drawLine(cima, Offset(tx + c * 13, y), tirante);
      }
    }
  }

  /// Bruma clarita al pie de los lugares de fondo, para que no se peguen a la calle.
  void _brumaPaseo() => _c.drawRect(
    Rect.fromLTWH(-20, ySuelo - 200, _w + 40, 210),
    Paint()..shader = Gradient.linear(const Offset(0, ySuelo - 200), const Offset(0, ySuelo), const [Color(0x00fff4e0), Color(0x40fff4e0)]),
  );

  /// En la calle: matas, las banderas de control y, al final del muelle, el lago con la moto
  /// de agua esperando.
  void _orillaPaseo(Mundo m, double x0, double x1) {
    final mx = m.nivel.muelle!;
    bool ve(double x, double w) => x + w > x0 && x < x1;
    for (var i = ((x0 - 160) / 197).floor(); i * 197.0 < x1; i++) {
      final x = i * 197.0 + 30;
      if (i % 3 != 0 || x > mx - 900 || x < m.nivel.desde) continue;
      if (m.plataformas.any((p) => p.tipo == 'bus' && x > p.x - 130 && x < p.x + p.w)) continue;
      if (m.nivel.carteles.any((c) => x > c.$2 - 60 && x < c.$2 + piezas[c.$1]!.ancho)) continue;
      _pieza('mata', x, 2, 1);
    }
    for (final (k, b) in m.nivel.banderas.indexed) {
      if (b < mx && ve(b - 60, 160)) _bandera(m, b, k);
    }
    if (x1 < mx - 40) return;
    // El agua del lago pasado el muelle, con su oleaje.
    final agua = Rect.fromLTRB(mx, 6, x1 + 40, 180);
    _c.drawRect(agua, Paint()..shader = Gradient.linear(agua.topCenter, agua.bottomCenter, const [Color(0xff4cb468), Color(0xff1c7240), Color(0xff12482c)], const [0, .45, 1]));
    final borde = Path()..moveTo(mx, 14);
    for (var x = mx; x <= x1 + 40; x += 14) {
      borde.lineTo(x, 6 + sin(x * .05 + _t * 2.4) * 3);
    }
    borde
      ..lineTo(x1 + 40, 14)
      ..close();
    _c.drawPath(borde, Paint()..color = const Color(0xaad8f4c8));
    // Manchas de crudo flotando junto al muelle.
    for (var k = 0; k < 3; k++) {
      final x = mx + 260 + k * 420.0 + sin(_t * .5 + k) * 20;
      if (x > x1 + 200) break;
      const b = Rect.fromLTRB(-160, -36, 160, 36);
      _pegar(_sprite('crudo${k % 4}', b, .5, (c) => dibujarMancha(c, k % 4)), Rect.fromCenter(center: Offset(x, 40.0 + k * 30), width: 220 - k * 30, height: 34));
    }
    for (var k = 0; k < 8; k++) {
      final x = mx + 30 + ((k * 97 + _t * 26) % max(60, x1 - mx)), y = 30.0 + k * 17;
      _c.drawLine(Offset(x, y), Offset(x + 34, y), Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x55ffffff));
    }
    // Pilotes del final del muelle.
    for (final dx in const [-30.0, -110.0]) {
      Pincel(_c, 1).caja(mx + dx, -2, 16, 150, 0x6a4a30, a: 1.3, z: .55, rad: 3);
    }
    // La moto de agua, amarrada, meciéndose.
    final o = Offset(mx + 140, 4 + sin(_t * 2) * 3);
    _c.drawLine(Offset(mx - 22, -8), o + const Offset(-110, -30), Paint()
      ..strokeWidth = 2.5
      ..color = const Color(0xffc8a86a));
    _pegar(_imMoto(0), _bMoto.shift(o));
    if (m.x > mx - 700) _alerta(mx + 140, -190, 40);
  }

  /// Edificios de la ciudad a lo lejos, en azules claros, con ventanitas y palmeras.
  static void _ciudadLejos(Canvas c) {
    final r = Random(11);
    for (var i = 0; i < 44; i++) {
      final x = i * 36.4 + r.nextDouble() * 8, w = 24 + r.nextDouble() * 30;
      final h = 40 + r.nextDouble() * (i % 6 == 0 ? 200 : 90);
      final k = Color.lerp(const Color(0xff8fb6e4), const Color(0xffc4d6f0), r.nextDouble())!;
      c.drawRect(Rect.fromLTWH(min(x, 1600 - w), -h, w, h), Paint()..color = k);
      for (var y = -h + 8; y < -10; y += 12) {
        for (var q = 4.0; q < w - 6; q += 9) {
          if (r.nextDouble() < .45) c.drawRect(Rect.fromLTWH(min(x, 1600 - w) + q, y, 4, 5), Paint()..color = const Color(0x66ffffff));
        }
      }
    }
    for (var i = 0; i < 12; i++) {
      final x = 60 + i * 130.0 + r.nextDouble() * 40, h = 60 + r.nextDouble() * 30;
      c.drawLine(Offset(x, 0), Offset(x + 6, -h), Paint()
        ..strokeWidth = 4
        ..color = const Color(0xff7ea8d0));
      for (var k = 0; k < 6; k++) {
        final a = -pi + k * pi / 5;
        c.drawLine(Offset(x + 6, -h), Offset(x + 6 + cos(a) * 26, -h + sin(a) * 12 + 10), Paint()
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xff7ea8d0));
      }
    }
  }
}
