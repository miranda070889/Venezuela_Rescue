part of 'pintor.dart';

/// Lo que solo se ve en el mundo de la cueva: el día, el bosque, la oscuridad y sus animales.
extension PintorCueva on Pintor {
  // ---------------- Afuera

  /// Sol, nubes blancas y montañas.
  void _dia(Mundo m) {
    final sx = _w * .74 - camX * .02;
    _brillo(sx, 100, 330, const Color(0x99fff0b0));
    _c.drawCircle(Offset(sx, 100), 46, Paint()..color = const Color(0xfffffbe0));
    for (var n = 0; n < 6; n++) {
      final x = (n * 380 - camX * .06 + _t * 7) % (_w + 600) - 300, y = 70.0 + n * 83 % 190;
      for (var q = 0; q < 5; q++) {
        _mancha(
          Rect.fromCenter(center: Offset(x + q * 46, y + sin(q * 2.3 + n) * 14), width: 190, height: 74),
          const Color(0x70ffffff),
          mezcla: BlendMode.srcOver,
        );
      }
    }
    final ox = -(camX * .13) % 1600;
    for (var x = ox - 1600; x < _w; x += 1600) {
      _pieza('montes', x, ySuelo, 1);
    }
  }

  /// Rayos de sol que se cuelan entre los árboles.
  void _rayos(Mundo m, {required double paralaje, required double f, required int cada}) {
    for (var i = (camX * paralaje / cada).floor() - 1; i < (camX * paralaje + _w) / cada + 1; i++) {
      final x = i * cada - camX * paralaje + (i * 97 % 120);
      // Solo dentro del bosque.
      final bosque = ((camX + x - 1500) / 500).clamp(0.0, 1.0) * ((m.nivel.boca! + 60 - camX - x) / 400).clamp(0.0, 1.0);
      if (bosque <= 0) continue;
      final an = 46.0 + i * 53 % 60, al = f * bosque * (.7 + .3 * sin(_t * .9 + i * 1.7));
      for (final (g, k) in const [(1.0, .25), (.75, .25), (.5, .25), (.25, .25)]) {
        _c.drawPath(
          Path()..addPolygon([
            Offset(x + 250 - an * g * .6, -20), Offset(x + 250 + an * g * .6, -20), //
            Offset(x + an * g * 1.7, ySuelo + 10), Offset(x - an * g * 1.7, ySuelo + 10),
          ], true),
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = Gradient.linear(const Offset(0, -20), const Offset(0, ySuelo), [Color.fromRGBO(255, 244, 190, al * k), Color.fromRGBO(255, 236, 160, 0)]),
        );
      }
      // Polvo que flota en la luz.
      for (var q = 0; q < 3; q++) {
        final u = (_t * .05 + q * .37 + i * .13) % 1;
        _brillo(x + 220 - 200 * u + sin(_t + q * 2) * 14, 60 + 480 * u, 7, Color.fromRGBO(255, 248, 200, al * 1.6 * sin(u * pi)));
      }
    }
  }

  /// Acerca la cámara a la boca mientras el jugador entra.
  void _acercar(Mundo m) {
    final u = (m.entrando / duraEntrada).clamp(0.0, 1.0), z = 1 + .55 * u * u;
    final o = Offset(m.nivel.boca! - bocaInicio.dx + bocaCentro.dx - camX, ySuelo + bocaCentro.dy);
    _c
      ..translate(o.dx, o.dy)
      ..scale(z)
      ..translate(-o.dx, -o.dy);
  }

  /// Pantalla negra al entrar, que se aclara ya adentro.
  void _telon(Mundo m) {
    final a = m.entrando >= 0 ? ((m.entrando / duraEntrada - .6) / .4).clamp(0.0, 1.0) : m.dentro ? (1 - m.dentroT / duraAclara).clamp(0.0, 1.0) : 0.0;
    if (a > 0) _c.drawRect(Rect.fromLTWH(-20, -20, _w + 40, altoVista + 40), Paint()..color = Color.fromRGBO(0, 0, 0, a));
  }

  // ---------------- Adentro

  void _pared() {
    final ox = -(camX * _paralaje) % 1400;
    for (var x = ox - 1400; x < _w; x += 1400) {
      _pieza('pared_cueva', x, ySuelo, 1);
    }
  }

  /// Techo, entrada vista desde adentro y guácharos.
  void _muros(Mundo m, double x0, double x1) {
    for (var x = (x0 / 900).floor() * 900.0; x < x1; x += 900) {
      _pieza('techo_cueva', x, 240 - ySuelo, 1);
    }
    final e = m.nivel.dentro - 240;
    if (x0 < e + 260) {
      // Por aquí se entró: se ve el día afuera.
      final hueco = Path()
        ..moveTo(e - 120, 4)
        ..quadraticBezierTo(e - 130, -260, e - 20, -330)
        ..quadraticBezierTo(e + 80, -300, e + 110, 4)
        ..close();
      _c.drawRect(Rect.fromLTRB(x0 - 400, -ySuelo, e - 60, 4), Paint()..color = const Color(0xff1c120c));
      _c.drawPath(hueco, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 36
        ..color = const Color(0xff4a3422));
      _c.drawPath(hueco, Paint()..shader = Gradient.linear(Offset(0, -320), const Offset(0, 0), const [Color(0xfff4fbe8), Color(0xffa8d488), Color(0xff5c9048)], const [0, .7, 1]));
    }
    for (final g in m.guacharos) {
      if (g.x < x0 - 60 || g.x > x1 + 60) continue;
      _c.save();
      _c.translate(g.x, g.y);
      if (g.corneta.x < g.x) _c.scale(-1, 1);
      dibujarGuacharo(Pincel(_c, 1), t: _t + g.x % 9, sueno: g.sueno);
      _c.restore();
    }
  }

  void _cornetas(Mundo m, double x0, double x1) {
    for (final p in m.postes) {
      if (p.x < x0 - 200 || p.x > x1 + 200) continue;
      final y = m.yPoste(p), ritmo = (_t * 2.4 + p.x * .01) % 1, golpe = pow(1 - ritmo, 3).toDouble();
      if (!p.listo) {
        // Ondas de la bulla.
        for (var k = 0; k < 3; k++) {
          final u = (_t * 1.2 + k / 3) % 1, k2 = colorVivo(_t * 160 + k * 60).withValues(alpha: .6 * (1 - u));
          for (final s in [0.0, pi]) {
            _c.drawArc(Rect.fromCircle(center: Offset(p.x, y - 60), radius: 56 + 110 * u), s - .6, 1.2, false, Paint()
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeWidth = 5 * (1 - u) + 1
              ..color = k2);
          }
        }
      }
      _c.save();
      _c.translate(p.x, y);
      dibujarCorneta(Pincel(_c, 1), golpe: golpe, encendida: !p.listo, t: _t);
      _c.restore();
    }
  }

  /// Charcos: el hoyo, detrás del jugador.
  void _pozos(Mundo m, double x0, double x1) {
    for (final h in m.nivel.pozos) {
      if (h.b < x0 || h.a > x1) continue;
      _c.drawPath(
        Path()..addPolygon([Offset(h.a - 4, -1), Offset(h.a + 60, hondoPozo), Offset(h.b - 60, hondoPozo), Offset(h.b + 4, -1)], true),
        Paint()..shader = Gradient.linear(Offset.zero, const Offset(0, hondoPozo), const [Color(0xff3c2a18), Color(0xff120c08)]),
      );
      // El muro reflejado en dorado.
      _mancha(Rect.fromCenter(center: Offset((h.a + h.b) / 2, 12), width: (h.b - h.a) * .9, height: 34), const Color(0x88e8a840));
    }
  }

  /// El agua del río y de los charcos, delante del jugador.
  void _aguaPozos(Mundo m, double x0, double x1) {
    for (final h in m.huecos) {
      if (h.b < x0 || h.a > x1) continue;
      final o = Path()..moveTo(h.a, 160);
      for (var x = h.a; x <= h.b; x += 10) {
        o.lineTo(x, 16 + sin(x * .035 + _t * 3) * 4 + sin(x * .09 + _t * 4) * 2);
      }
      o
        ..lineTo(h.b, 160)
        ..close();
      _c.drawPath(o, Paint()..shader = Gradient.linear(const Offset(0, 12), const Offset(0, 140), const [Color(0xa03c90b0), Color(0xf0082030)]));
      // Corriente y espuma.
      for (var k = 0; k < (h.b - h.a) / 45; k++) {
        final x = h.a + (k * 83 + _t * (90 + k % 3 * 40)) % (h.b - h.a - 60), y = 22.0 + k * 29 % 90;
        _c.drawLine(Offset(x, y), Offset(x + 50, y + sin(_t * 3 + k) * 2), Paint()
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = Color.fromRGBO(200, 240, 255, .5 - y * .003));
      }
    }
    for (final h in m.nivel.pozos) {
      if (h.b < x0 || h.a > x1) continue;
      final o = Path()..moveTo(h.a + 6, 5);
      for (var x = h.a + 6; x <= h.b - 6; x += 8) {
        o.lineTo(x, 5 + sin(x * .06 + _t * 2) * 1.2);
      }
      o
        ..lineTo(h.b - 60, hondoPozo + 2)
        ..lineTo(h.a + 60, hondoPozo + 2)
        ..close();
      _c.drawPath(o, Paint()..shader = Gradient.linear(const Offset(0, 4), const Offset(0, hondoPozo), const [Color(0x90d8a848), Color(0xb8584018)]));
      for (var k = 0; k < 5; k++) {
        final x = h.a + 40 + (k * 67 + _t * 12) % (h.b - h.a - 110), y = 8.0 + k % 3 * 6;
        _c.drawLine(Offset(x, y), Offset(x + 26, y), Paint()
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..color = const Color(0x66fff0c0));
      }
    }
  }

  /// Casi no hay luz: todo es sombra salvo lo que alumbran el jugador, las cornetas y los disparos.
  void _oscuridad(Mundo m) {
    final todo = Rect.fromLTWH(-20, -20, _w + 40, altoVista + 40);
    final fuerza = m.gano ? .82 - .5 * (m.ganoT / 3).clamp(0.0, 1.0) : m.enJefe ? .66 : .84;
    _c.saveLayer(todo, Paint());
    _c.drawRect(todo, Paint()..color = Color.fromRGBO(5, 4, 12, fuerza));
    _c.save();
    _c.translate(-camX, ySuelo);
    const b = Rect.fromLTWH(-64, -64, 128, 128);
    final halo = _sprite('luz', b, 1, (c) {
      c.drawCircle(Offset.zero, 64, Paint()..shader = Gradient.radial(Offset.zero, 64, const [Color(0xffffffff), Color(0xb0ffffff), Color(0x00ffffff)], const [0, .5, 1]));
    });
    void luz(double x, double y, double r, [double f = 1]) {
      if (x + r < camX || x - r > camX + _w) return;
      _pegar(halo, Rect.fromCircle(center: Offset(x, y), radius: r), Paint()
        ..blendMode = BlendMode.dstOut
        ..color = Color.fromRGBO(0, 0, 0, f));
    }

    luz(m.x, m.y - 60, 300 + sin(_t * 5) * 5);
    if (m.muerto < 0) {
      // El haz de la linterna.
      _c.save();
      _c.translate(m.x, m.y - 72 + 28 * m.agache);
      _c.scale(m.dir.toDouble(), 1);
      _c.rotate(m.apunta);
      for (final (an, f) in const [(150.0, .5), (85.0, .6)]) {
        _c.drawPath(
          Path()
            ..moveTo(0, -14)
            ..lineTo(560, -an)
            ..quadraticBezierTo(620, 0, 560, an)
            ..lineTo(0, 14)
            ..close(),
          Paint()
            ..blendMode = BlendMode.dstOut
            ..shader = Gradient.radial(Offset.zero, 590, [Color.fromRGBO(0, 0, 0, f), Color.fromRGBO(0, 0, 0, f * .6), const Color(0x00000000)], const [0, .55, 1]),
        );
      }
      _c.restore();
    }
    luz(m.nivel.dentro - 260, -120, 480);
    for (final p in m.postes) {
      p.listo ? luz(p.x, m.yPoste(p) - 150, 380, .6) : luz(p.x, m.yPoste(p) - 120, 360 + 22 * sin(_t * 15), .85);
    }
    for (final g in m.guacharos) {
      luz(g.x, g.y - 40, 120, .55);
    }
    for (final h in m.nivel.pozos) {
      luz((h.a + h.b) / 2, 10, (h.b - h.a) * .6, .4);
    }
    for (final h in m.huecos) {
      for (var x = h.a + 60; x < h.b; x += 170) {
        luz(x, 30, 190, .5);
      }
    }
    for (final p in m.plataformas) {
      // Los peldaños siempre se ven bien.
      if (p.tipo == 'peldano') luz(p.x + 70, p.y + 10, 170, .8);
    }
    for (final g in m.mangos) {
      if (!g.tomado) luz(g.x, g.y, 46, .6);
    }
    for (final i in m.iguanas) {
      if (i.tipo == Tipo.jefe) {
        luz(i.x, i.y - 80, 300, .8);
      } else {
        luz(i.x, i.y - 24, 110, .65);
      }
    }
    for (final p in m.proyectiles) {
      luz(p.x, p.y, 80, .8);
    }
    _c.restore();
    _c.restore();

    // Lo que brilla por encima de la sombra.
    _c.save();
    _c.translate(-camX, ySuelo);
    for (final i in m.iguanas) {
      if (i.tipo != Tipo.murcielago || !i.viva || (i.x - m.x).abs() > 1400) continue;
      for (final dx in [-6.0, 10.0]) {
        _brillo(i.x + dx * i.dir, i.y - 40, 11, const Color(0xaaffe050));
      }
    }
    for (final g in m.guacharos) {
      if (g.sueno > .9 && g.x > camX - 80 && g.x < camX + _w + 80) _zzz(g);
    }
    _c.restore();
  }

  void _zzz(Guacharo g) {
    const b = Rect.fromLTWH(-20, -22, 40, 44);
    for (var k = 0; k < 3; k++) {
      final u = (_t * .38 + k / 3 + g.x * .013) % 1, r = 8 + 9 * u;
      final o = Offset(g.x + 16 + 26 * u + sin(u * 7 + k) * 6, g.y - 86 - 56 * u);
      final im = _sprite('z', b, 2, (c) => texto(c, k.isEven ? 'Z' : 'Z', Offset.zero, 30, al: TextAlign.center, ancho: 60, color: const Color(0xffd8e8ff)));
      _pegar(im, Rect.fromCenter(center: o, width: r * 2, height: r * 2.2), Paint()..color = Color.fromRGBO(255, 255, 255, sin(u * pi)));
    }
  }

  // ---------------- Animales

  void _alerta(double x, double y, [double tam = 30]) {
    if ((_t * 10).floor().isEven) texto(_c, '!', Offset(x, y), tam, al: TextAlign.center, ancho: 60, color: const Color(0xffff5030));
  }

  void _murcielago(Mundo m, Iguana i) {
    if (i.estado == 'mira' && i.viva) _alerta(i.x, i.y - 86);
    _c.save();
    _c.translate(i.x, i.y - 24);
    if (!i.viva) _c.rotate(i.caida * 7);
    _c.scale(i.dir.toDouble(), 1);
    if (i.estado == 'pica') _c.rotate(atan2(i.vy, i.vx.abs() + 60) * .5);
    dibujarMurcielago(Pincel(_c, 1), t: i.t, boca: i.boca, golpe: i.golpe, muerto: !i.viva);
    _c.restore();
  }

  void _murcielagon(Mundo m, Iguana i) {
    if (i.viva && (i.estado == 'picada' || i.estado == 'cae')) {
      // Sombra roja donde va a caer.
      _c.drawOval(Rect.fromCenter(center: Offset(i.x, 5), width: 270, height: 24), Paint()..color = Color.fromRGBO(230, 30, 20, .35 + .3 * sin(_t * 20).abs()));
      _alerta(i.x, -60, 46);
    } else if (i.y > -200) {
      _sombra(i.x, 260);
    }
    _c.save();
    _c.translate(i.x, i.y - 72);
    _c.scale(2.75 * i.dir, 2.75);
    if (!i.viva) _c.scale(1, -1);
    if (i.estado == 'cae') _c.rotate(.3);
    dibujarMurcielago(
      Pincel(_c, 1),
      t: i.t * .55,
      boca: i.boca,
      golpe: i.golpe,
      furia: i.vida < m.nivel.vidaFuria,
      mareado: i.estado == 'mareada',
      muerto: !i.viva,
      patas: i.estado == 'arrastra' || i.estado == 'mareada',
      piel: 0x6c3440,
    );
    _c.restore();
  }

  void _serpiente(Mundo m, Iguana i) {
    if (i.estado == 'avisa' && i.viva) _alerta(i.x, i.y - 46, 34);
    _c.save();
    _c.translate(i.x + (i.estado == 'avisa' ? sin(_t * 40) * 3 : 0), i.y);
    if (!i.viva) _c.rotate(i.caida * 5);
    dibujarSerpiente(Pincel(_c, 1), t: i.t, alto: i.viva ? i.y + 290 : 90, boca: i.boca, dir: i.dir, muerta: !i.viva);
    _c.restore();
    if (i.golpe > 0) _brillo(i.x, i.y - 30, 60, const Color(0xaafff6d0));
  }

  void _mono(Mundo m, Iguana i) {
    _c.save();
    _c.translate(i.x, i.y);
    if (!i.viva) _c.rotate(i.caida * 7);
    _c.scale(i.dir.toDouble(), 1);
    final cerca = (i.x - m.x).abs() < 640;
    dibujarMono(Pincel(_c, 1), t: i.t, lanza: cerca ? (1 - i.reloj / .7).clamp(0.0, 1.0) : 0, muerto: !i.viva);
    _c.restore();
    if (i.golpe > 0) _brillo(i.x, i.y - 40, 70, const Color(0xaafff6d0));
  }

  /// Onda de sonido: arcos que crecen hacia donde van.
  void _ondaSonido(Proyectil p) {
    _brillo(p.x, p.y, 46, p.mia ? const Color(0xaa60d0ff) : const Color(0x88c060ff));
    _c.save();
    _c.translate(p.x, p.y);
    _c.rotate(atan2(p.vy, p.vx));
    for (var k = 0; k < 3; k++) {
      _c.drawArc(Rect.fromCircle(center: Offset(-26.0 + k * 11, 0), radius: 12.0 + k * 7 + sin(_t * 18 - k) * 2), -.8, 1.6, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 4
        ..color = (p.mia ? const Color(0xffa0e8ff) : const Color(0xffe8b0ff)).withValues(alpha: .55 + .2 * k));
    }
    _c.restore();
  }

  /// Aro que se llena mientras el jugador apaga la corneta, y flecha que la señala.
  void _avisoCornetas(Mundo m) {
    for (final p in m.postes) {
      if (p.listo || (p.x - m.x).abs() > 700) continue;
      final y = m.yPoste(p);
      texto(_c, '▼', Offset(p.x, y - 166 + sin(_t * 6) * 7), 30, al: TextAlign.center, ancho: 80, color: const Color(0xff70e0ff));
      if (p.progreso <= 0) continue;
      final r = Rect.fromCircle(center: Offset(p.x, y - 64), radius: 50);
      for (final (a, k) in [(2 * pi, const Color(0x99000000)), (2 * pi * p.progreso, const Color(0xff58d8ff))]) {
        _c.drawArc(r, -pi / 2, a, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..color = k);
      }
    }
  }
}
