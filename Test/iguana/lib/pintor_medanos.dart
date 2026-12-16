part of 'pintor.dart';

/// Línea del horizonte de las carreteras (por encima del piso del juego) y desde dónde se ven
/// venir los rústicos.
const _horizonteVia = 190.0;

/// Los Médanos de Coro (mundo 11): atardecer de fantasía que se vuelve noche de luna llena.
/// El fondo son cordilleras de dunas en relieve, cada una más lejos y más brumosa; las
/// carreteras se van hacia el horizonte en perspectiva; en las salinas el agua rosada llega
/// del fondo hasta el frente. Mariposas de día, luciérnagas de noche y flores donde se clava
/// cada letrero.
extension PintorMedanos on Pintor {
  /// Las dunas del fondo, los peces, el letrero y las flores tardan en dibujarse la primera
  /// vez: se preparan al cargar recorriendo el nivel, para que no den tirones jugando.
  void _precalentarMedanos(Nivel nivel) {
    final (t, cam, suave, mundo) = (_t, camX, _camSuave, _mm);
    listo = true; // Si no, pintar solo muestra «Cargando…».
    try {
      final rec = PictureRecorder(), lienzo = Canvas(rec);
      final m = Mundo(nivel: nivel);
      for (final (k, p) in m.postes.indexed) {
        p
          ..listo = k.isEven
          ..apagado = 3;
      }
      for (var x = 0.0; x <= nivel.largo; x += 900) {
        m
          ..x = x
          ..enJefe = x > nivel.inicioJefe;
        _camSuave = null;
        pintar(lienzo, const Size(1600, altoVista), m, 0, hud: false);
      }
      rec.endRecording().dispose();
    } finally {
      _t = t;
      camX = cam;
      _camSuave = suave;
      if (mundo != null) _m = mundo;
      listo = false;
    }
  }

  // ------------------------------------------------------------ Zonas

  /// Qué tanto se ve la zona [z] alrededor de [wx]: 1 adentro, 0 lejos, con 500 de transición.
  double _pesoZona(Mundo m, String z, double wx) {
    var a = -1e9;
    var mejor = 0.0;
    for (final (b, n) in m.nivel.zonas) {
      if (n == z) mejor = max(mejor, (min(wx - a, b - wx) / 500 + .5).clamp(0.0, 1.0));
      a = b;
    }
    return mejor;
  }

  /// Dónde está la luna en la pantalla: sale de detrás de las dunas al caer la noche.
  Offset _luna(Mundo m) {
    final u = ((m.noche - .2) / .65).clamp(0.0, 1.0);
    final s = u * u * (3 - 2 * u);
    return Offset(_w * .26 - camX * .004 % 40, ySuelo - 60 + (120 - (ySuelo - 60)) * s);
  }

  // ------------------------------------------------------------ Cielo

  void _cieloMedanos(Mundo m) {
    final n = m.noche;
    // El sol se pone a la derecha, grande y anaranjado.
    if (n < .75) {
      final f = (1 - n / .75).clamp(0.0, 1.0);
      final o = Offset(_w * .74 - camX * .006 % 60, ySuelo - 300 + n * 420);
      _brillo(o.dx, o.dy, 380, Color.fromRGBO(255, 150, 60, .55 * f));
      _brillo(o.dx, o.dy, 170, Color.fromRGBO(255, 220, 120, .6 * f));
      _c.drawCircle(o, 66, Paint()..shader = Gradient.radial(o.translate(-12, -14), 80, [Color.fromRGBO(255, 250, 210, f), Color.fromRGBO(255, 190, 80, f), Color.fromRGBO(255, 100, 70, f)], const [0, .55, 1]));
    }
    // Nubes alargadas encendidas por debajo.
    for (var q = 0; q < 7; q++) {
      final x = (q * 330 - camX * .025 + _t * 5) % (_w + 600) - 300, y = 70.0 + q * 61 % 230;
      const b = Rect.fromLTRB(-210, -40, 210, 30);
      final im = _sprite('nubeMed${q % 3}', b, .6, (c) {
        final rr = Random(q % 3 + 31);
        for (var k = 0; k < 6; k++) {
          final cx = -150 + k * 60.0 + rr.nextDouble() * 20, w = 120 + rr.nextDouble() * 80;
          c.drawOval(Rect.fromCenter(center: Offset(cx, -4 + rr.nextDouble() * 10), width: w, height: 26 + rr.nextDouble() * 12), Paint()..color = const Color(0xffb85a9a));
          c.drawOval(Rect.fromCenter(center: Offset(cx + 8, 6), width: w * .8, height: 12), Paint()..color = const Color(0xffffb070));
        }
      });
      _pegar(im, b.shift(Offset(x, y)), Paint()..color = Color.fromRGBO(255, 255, 255, .8 - n * .45));
    }
    // Estrellas, nebulosas de colores y alguna estrella fugaz.
    if (n > .05) {
      final az = Random(11);
      for (var s = 0; s < (ligero ? 50 : 140); s++) {
        final x = az.nextDouble() * 2400 % _w, y = az.nextDouble() * 360;
        final br = .3 + .7 * (.5 + .5 * sin(_t * (1 + az.nextDouble() * 2.5) + s));
        _c.drawCircle(Offset(x, y), .6 + az.nextDouble() * 1.4, Paint()..color = Color.fromRGBO(255, 250, 235, br * n * (1 - y / 420)));
      }
      for (final (k, col) in const [0x6a40d0ff, 0x5af060c8, 0x4a40ffb0, 0x50a060ff].indexed) {
        final x = (_w * (.15 + k * .25) - camX * .01 + sin(_t * .1 + k) * 40) % (_w + 400) - 200;
        _mancha(Rect.fromCenter(center: Offset(x, 110.0 + k * 37 % 90), width: 520, height: 170), Color(col).withValues(alpha: Color(col).a * n));
      }
      final ff = _t % 7;
      if (ff < .6 && n > .6) {
        final o = Offset(_w * (.3 + (_t ~/ 7) * .37 % .5), 60 + (_t ~/ 7) * 41 % 80) + Offset(ff * 520, ff * 160);
        _c.drawLine(o, o - const Offset(120, 37), Paint()
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..shader = Gradient.linear(o, o - const Offset(120, 37), [Color.fromRGBO(255, 255, 255, 1 - ff / .6), const Color(0x00ffffff)]));
      }
    }
    // La luna llena.
    if (n > .2) {
      final o = _luna(m), f = ((n - .2) * 4).clamp(0.0, 1.0);
      _brillo(o.dx, o.dy, 300, Color.fromRGBO(170, 200, 255, .35 * f));
      _brillo(o.dx, o.dy, 130, Color.fromRGBO(220, 235, 255, .5 * f));
      _c.drawCircle(o, 58, Paint()..shader = Gradient.radial(o.translate(-14, -16), 80, [Color.fromRGBO(255, 255, 248, f), Color.fromRGBO(236, 238, 250, f), Color.fromRGBO(190, 198, 222, f)], const [0, .55, 1]));
      for (final (x, y, q) in const [(-18.0, -10.0, 11.0), (16.0, 14.0, 14.0), (22.0, -22.0, 7.0), (-8.0, 24.0, 8.0), (-28.0, 16.0, 5.0)]) {
        _c.drawCircle(o + Offset(x, y), q, Paint()..color = Color.fromRGBO(150, 158, 190, .35 * f));
      }
    }
  }

  // ------------------------------------------------------------ Fondo en capas

  /// Cordilleras de dunas: (paralaje, alto, base sobre el piso, colores, semilla).
  static const _capasDuna = [
    (.08, 150.0, 120.0, TonosDuna(0xf0b070, 0xd89060, 0xb06a5a, 0x8a4a5a, 0xd88a8a, .55), 3),
    (.17, 190.0, 80.0, TonosDuna(0xf8c070, 0xe89a50, 0xc06a40, 0x9a4a3a, 0xe89a80, .32), 5),
    (.3, 230.0, 34.0, TonosDuna(0xffcc6a, 0xf0a048, 0xc86a38, 0x9a4030, 0xf0a070, .14), 7),
  ];

  void _fondoMedanos(Mundo m) {
    final cx = camX + _w / 2;
    final sal = _pesoZona(m, 'salinas', cx), hond = _pesoZona(m, 'hondonada', cx), poz = _pesoZona(m, 'pozos', cx);
    // El cerro Santa Ana, a lo lejos, violeta.
    {
      const b = Rect.fromLTWH(0, -230, 1600, 232);
      final im = _sprite('cerroMed', b, .5, (c) {
        final o = Path()..moveTo(0, 2);
        for (var x = 0.0; x <= 1600; x += 16) {
          final u = (x - 1050) / 420;
          o.lineTo(x, -40 - 160 * exp(-u * u * 2) - 30 * exp(-pow((x - 300) / 260, 2).toDouble()) - sin(x * .02) * 6);
        }
        o
          ..lineTo(1600, 2)
          ..close();
        c.drawPath(o, Paint()..shader = Gradient.linear(const Offset(0, -220), const Offset(0, 0), const [Color(0xff8a5ab0), Color(0xffc07aa8)]));
        // Laderas con sombra para que tenga volumen.
        final s = Path()
          ..moveTo(1050, -200)
          ..quadraticBezierTo(1000, -120, 900, 2)
          ..lineTo(700, 2)
          ..quadraticBezierTo(860, -80, 1050, -200);
        c.drawPath(s, Paint()..color = const Color(0x40401860));
      });
      final ox = -(camX * .04) % 1600;
      for (var x = ox - 1600; x < _w; x += 1600) {
        _pegar(im, b.shift(Offset(x, ySuelo - 150)));
      }
    }
    // Las cordilleras, de la más lejana a la más cercana.
    for (final (k, (par, alto, base, tonos, sem)) in _capasDuna.indexed) {
      final b = Rect.fromLTWH(0, -alto - 4, 1600, alto + 6);
      final im = _sprite('cordillera$k', b, .6, (c) => dibujarCordillera(c, 1600, alto, sem, tonos, dunas: 6 - k));
      final ox = -(camX * par) % 1600;
      // Cerca de las salinas, las cercanas se hunden detrás del agua.
      final baja = k == 2 ? max(sal, poz) * 120 : k == 1 ? max(sal, poz) * 40 : 0.0;
      for (var x = ox - 1600; x < _w; x += 1600) {
        _pegar(im, b.shift(Offset(x, ySuelo - base + baja)));
      }
      if (k == 1) _torres(m);
    }
    // Las salinas: agua rosada del fondo hasta el terraplén, con el cielo reflejado.
    if (sal > 0) {
      final top = ySuelo - 120.0;
      final r = Rect.fromLTRB(-20, top, _w + 20, ySuelo + 4);
      final n = m.noche;
      _c.drawRect(r, Paint()
        ..shader = Gradient.linear(r.topCenter, r.bottomCenter, [
          Color.lerp(const Color(0xffffa8d0), const Color(0xff8a7ad8), n)!.withValues(alpha: sal),
          Color.lerp(const Color(0xfff070b0), const Color(0xff5a4aa8), n)!.withValues(alpha: sal),
        ]));
      for (var k = 0; k < 26; k++) {
        final y = top + 6 + k * k * .17, x = (k * 173.3 - camX * (.3 + k * .025) + sin(_t + k) * 10) % (_w + 200) - 100;
        _c.drawLine(Offset(x, y), Offset(x + 40 + k * 3, y), Paint()
          ..strokeWidth = 1.5
          ..color = Color.fromRGBO(255, 240, 250, .45 * sal));
      }
      // El reflejo de la luna (o del sol) temblando en el agua.
      final o = n > .4 ? _luna(m) : Offset(_w * .74, 0);
      for (var k = 0; k < 9; k++) {
        final y = top + 8 + k * 13.0, w = 30 + k * 9 + sin(_t * 3 + k) * 8;
        _c.drawLine(Offset(o.dx - w / 2, y), Offset(o.dx + w / 2, y), Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..blendMode = BlendMode.plus
          ..color = (n > .4 ? const Color(0xffd8e8ff) : const Color(0xffffc890)).withValues(alpha: .4 * sal * (1 - k / 10)));
      }
      _flamencos(m, sal, top);
    }
    if (poz > 0) _llanura(poz);
    // Dunas cercanas, justo detrás del camino. En la hondonada, altas y oscuras.
    {
      const alto = 200.0;
      final b = Rect.fromLTWH(0, -alto - 4, 1600, alto + 6);
      final im = _sprite('cordillera3', b, .6, (c) => dibujarCordillera(c, 1600, alto, 9, const TonosDuna(0xffd070, 0xf5a448, 0xd06a34, 0xa04028, 0xf0a868, 0), dunas: 4));
      final ox = -(camX * .5) % 1600;
      final h = alto * (1 + .7 * hond) * (1 - max(sal, poz));
      if (h > 4) {
        for (var x = ox - 1600; x < _w; x += 1600) {
          _pegar(im, Rect.fromLTWH(x, ySuelo + 6 - h, 1600, h + 2 * (1 + .7 * hond)));
        }
      }
    }
    // Bruma dorada (o plateada de noche) donde el fondo se junta con el piso.
    _c.drawRect(
      Rect.fromLTWH(-20, ySuelo - 140, _w + 40, 150),
      Paint()..shader = Gradient.linear(const Offset(0, ySuelo - 140), const Offset(0, ySuelo + 6), [const Color(0x00ffd0a0), Color.lerp(const Color(0x40ffc890), const Color(0x30a0b0e0), m.noche)!]),
    );
  }

  /// Torres de alta tensión en las dunas del medio, con sus cables colgando.
  void _torres(Mundo m) {
    const cada = 520.0, par = .17;
    final ox = camX * par;
    Offset? antes;
    for (var i = (ox / cada).floor() - 1; i < (ox + _w) / cada + 1; i++) {
      final x = i * cada - ox, y = ySuelo - 74 - (i * 37 % 20);
      const b = Rect.fromLTRB(-26, -96, 26, 2);
      final im = _sprite('torreMed', b, 1, (c) {
        final q = Paint()
          ..strokeWidth = 1.6
          ..color = const Color(0xff5a4a60);
        c.drawLine(const Offset(-14, 0), const Offset(-3, -90), q);
        c.drawLine(const Offset(14, 0), const Offset(3, -90), q);
        for (var k = 0; k < 6; k++) {
          final y0 = -k * 15.0, w0 = 14 - k * 1.8;
          c.drawLine(Offset(-w0, y0), Offset(w0 - 1.8, y0 - 15), q);
          c.drawLine(Offset(w0, y0), Offset(-w0 + 1.8, y0 - 15), q);
        }
        c.drawLine(const Offset(-22, -78), const Offset(22, -78), q..strokeWidth = 2.4);
        c.drawLine(const Offset(-16, -66), const Offset(16, -66), q);
      });
      _pegar(im, b.shift(Offset(x, y)));
      final p = Offset(x - 22, y - 78);
      if (antes != null) {
        final md = Offset.lerp(antes, p, .5)! + const Offset(0, 16);
        _c.drawPath(Path()
          ..moveTo(antes.dx, antes.dy)
          ..quadraticBezierTo(md.dx, md.dy, p.dx, p.dy), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0x995a4a60));
      }
      antes = Offset(x + 22, y - 78);
    }
  }

  /// Flamencos parados en el agua de las salinas, lejos.
  void _flamencos(Mundo m, double sal, double top) {
    for (var k = 0; k < 7; k++) {
      final x = (k * 430.0 + 200 - camX * .4) % (_w + 400) - 200, y = top + 40 + k * 23 % 50;
      final e = .5 + (y - top) / 120;
      _c.save();
      _c.translate(x, y);
      _c.scale(e * (k.isEven ? 1 : -1), e);
      final k1 = Color.fromRGBO(255, 110, 150, sal);
      _c.drawLine(const Offset(0, 0), const Offset(0, -26), Paint()
        ..strokeWidth = 1.6
        ..color = k1);
      _c.drawOval(const Rect.fromLTWH(-10, -36, 20, 12), Paint()..color = k1);
      _c.drawPath(Path()
        ..moveTo(6, -32)
        ..quadraticBezierTo(14, -46 - sin(_t + k) * 3, 8, -54), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = k1);
      _c.drawCircle(const Offset(8, -55), 3, Paint()..color = k1);
      _c.restore();
    }
  }

  // ------------------------------------------------------------ El recorrido

  /// Altura de la arena en [x], contando las dunas que se pisan (para poner flores encima).
  double _alturaArena(Mundo m, double x) {
    var y = 0.0;
    for (final p in m.plataformas) {
      if (p.tipo != 'duna' || x < p.x - faldaDuna || x > p.x + p.w + faldaDuna) continue;
      final u = x < p.x ? (x - p.x + faldaDuna) / faldaDuna : x > p.x + p.w ? (p.x + p.w + faldaDuna - x) / faldaDuna : 1.0;
      y = min(y, p.y * (u * u * (3 - 2 * u)));
    }
    return y;
  }

  void _capaMedanos(Mundo m) {
    final x0 = camX - 60, x1 = camX + _w + 60;
    bool ve(double x, double w) => x + w > x0 && x < x1;
    // Lo lejano de las carreteras y los rústicos que vienen.
    for (final (k, v) in m.nivel.vias.indexed) {
      if ((v - camX - _w / 2).abs() < _w * 1.6) _via(m, k, v, cerca: false);
    }
    // Árboles secos y cardones, detrás de todo.
    for (final (i, x) in m.arboles.indexed) {
      if (!ve(x - 280, 560)) continue;
      const b = Rect.fromLTRB(-290, -370, 290, 12);
      _pegar(_sprite('arbolSeco${i % 2}', b, .9, (c) => dibujarArbolSeco(Pincel(c, 1), i % 2 + 3)), b.shift(Offset(x, 0)));
    }
    for (final (i, x) in m.nivel.cactus.indexed) {
      if (!ve(x - 80, 160)) continue;
      final cerca = m.postes.any((p) => p.listo && (p.x - x).abs() < 700);
      const b = Rect.fromLTRB(-70, -220, 70, 4);
      _pegar(_sprite('cactus${i % 3}/$cerca', b, 1, (c) => dibujarCactus(Pincel(c, 1), i % 3, flor: cerca || i % 4 == 0)), b.shift(Offset(x, 2)));
    }
    // Las dunas que se pisan, los peces de mosaico, las piedras y los troncos.
    for (final (k, p) in m.plataformas.indexed) {
      if (p.tipo == 'duna' && ve(p.x - faldaDuna, p.w + 2 * faldaDuna)) {
        final b = Rect.fromLTRB(-faldaDuna - 4, p.y - 8, p.w + faldaDuna + 4, 6);
        _pegar(_sprite('duna/${p.w.round()}/${p.y.round()}/${k % 3}', b, .9, (c) => dibujarDuna(Pincel(c, 1), p.w, -p.y, k)), b.shift(Offset(p.x, 0)));
      } else if (p.tipo == 'pez' && ve(p.x - 70, p.w + 140)) {
        final b = Rect.fromLTRB(-70, -50, p.w + 10, -p.y + 4);
        _pegar(_sprite('pez/${p.y.round()}/${k % 4}', b, .9, (c) => dibujarPezMosaico(Pincel(c, 1), p.w, -p.y, k)), b.shift(Offset(p.x, p.y)));
      } else if (p.tipo == 'piedra' && ve(p.x, p.w)) {
        const b = Rect.fromLTRB(-8, -70, 80, 6);
        _pegar(_sprite('piedraMed', b, 1, (c) => dibujarPiedraArenisca(Pincel(c, 1))), b.shift(Offset(p.x, p.y + 62)));
      } else if (p.tipo == 'tronco' && ve(p.x, p.w)) {
        final b = Rect.fromLTRB(-4, -76, p.w + 4, 4);
        _pegar(_sprite('troncoMed${p.w.round()}', b, 1, (c) => dibujarTroncoSeco(Pincel(c, 1), p.w)), b.shift(Offset(p.x, 0)));
      }
    }
    _sueloMedanos(m, x0, x1);
    for (final (k, v) in m.nivel.vias.indexed) {
      if (ve(v - 300, 600)) _via(m, k, v, cerca: true, soloPiso: true);
    }
    for (final p in m.plataformas) {
      if (p.tipo != 'islote' || !ve(p.x - 10, p.w + 20)) continue;
      final y = sin(_t * 1.6 + p.x) * 1.2;
      final b = Rect.fromLTRB(-8, -22, p.w + 8, 14);
      _pegar(_sprite('islote${p.w.round()}', b, 1, (c) => dibujarIslote(Pincel(c, 1), p.w)), b.shift(Offset(p.x, y)));
    }
    _letreros(m, x0, x1);
    for (final g in m.mangos) {
      if (g.tomado || !ve(g.x, 10)) continue;
      _mango(g.x, g.y + sin(_t * 3 + g.x) * 4, g.dorado);
    }
    for (final i in m.iguanas) {
      if (ve(i.x - 350, 700)) _iguana(m, i);
    }
    _fantasma(m);
    _rival(m);
    _mascota(m);
    if (!(m.invul > 0 && m.muerto < 0 && (_t * 12).floor().isEven)) _conSuper(m, () => _heroe(m));
    // Los rústicos que cruzan pasan por delante del jugador.
    for (final (k, v) in m.nivel.vias.indexed) {
      if (ve(v - 300, 600)) _via(m, k, v, cerca: true);
    }
    _avisoLetreros(m);
    for (final p in m.proyectiles) {
      _proyectil(m, p);
    }
    for (final p in m.particulas) {
      final a = (p.vida / p.total).clamp(0.0, 1.0), k = Color(p.color);
      _c.drawCircle(Offset(p.x, p.y), p.r * (.4 + a * .6), Paint()..color = k.withValues(alpha: k.a * a));
    }
    _mariposasMedanos(m, x0, x1);
  }

  /// El piso: arena con ondas, los oasis turquesa y, en las salinas, el terraplén con agua
  /// rosada por delante.
  void _sueloMedanos(Mundo m, double x0, double x1) {
    const b = Rect.fromLTWH(0, -4, 400, 184);
    final im = _sprite('sueloMed', b, .7, (c) {
      final r = Random(41);
      c.drawRect(b, Paint()..shader = Gradient.linear(const Offset(0, -4), const Offset(0, 180), const [Color(0xffffd48a), Color(0xfff0a860), Color(0xffc8783e)], const [0, .3, 1]));
      for (var k = 0; k < 40; k++) {
        final y = 6 + pow(r.nextDouble(), 1.6).toDouble() * 170, x = r.nextDouble() * 400, l = 14 + y * .25;
        c.drawPath(Path()
          ..moveTo(x - l, y + 2)
          ..quadraticBezierTo(x, y - 3, x + l, y + 1), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 + y * .01
          ..color = const Color(0x40903c28));
        c.drawPath(Path()
          ..moveTo(x - l, y)
          ..quadraticBezierTo(x, y - 5, x + l, y - 1), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = const Color(0x50fff0d0));
      }
      for (var k = 0; k < 18; k++) {
        c.drawOval(Rect.fromCenter(center: Offset(r.nextDouble() * 400, 20 + r.nextDouble() * 150), width: 4 + r.nextDouble() * 6, height: 3), Paint()..color = const Color(0x55804030));
      }
      c.drawLine(const Offset(0, -1), const Offset(400, -1), Paint()
        ..strokeWidth = 3
        ..color = const Color(0x66fff2d0));
    });
    _c.drawRect(Rect.fromLTRB(x0, 170, x1, 420), Paint()..shader = Gradient.linear(const Offset(0, 170), const Offset(0, 420), const [Color(0xffc8783e), Color(0xff6a3420)]));
    for (var x = (x0 / 400).floor() * 400.0; x < x1; x += 400) {
      _pegar(im, Rect.fromLTRB(x - 1, b.top, x + b.width + 1, b.bottom));
    }
    _canales(m, x0, x1);
    // Las salinas: el terraplén y el agua rosada delante.
    var a = -1e9;
    for (final (fin, z) in m.nivel.zonas) {
      if (z == 'salinas' && fin > x0 && a < x1) {
        final r = Rect.fromLTRB(max(a, x0), 36, min(fin, x1), 420);
        _c.drawRect(r, Paint()..shader = Gradient.linear(const Offset(0, 36), const Offset(0, 182), const [Color(0xfff27ab8), Color(0xffc04a98)]));
        for (var k = 0; k < 10; k++) {
          final y = 44.0 + k * 13, x = (k * 97 + _t * 14) % 300;
          for (var q = r.left - (r.left % 300) + x; q < r.right; q += 300) {
            _c.drawLine(Offset(q, y), Offset(q + 50, y), Paint()
              ..strokeWidth = 2
              ..color = const Color(0x66ffe0f0));
          }
        }
        _c.drawRect(Rect.fromLTRB(r.left, 26, r.right, 38), Paint()..color = const Color(0xffa8846a));
        for (var q = r.left - r.left % 40; q < r.right; q += 40) {
          _c.drawOval(Rect.fromLTWH(q, 30, 24, 10), Paint()..color = const Color(0xffc8a888));
        }
      }
      a = fin;
    }
    // Oasis y huecos del terraplén.
    for (final h in m.huecos) {
      if (h.b < x0 || h.a > x1) continue;
      final rosa = m.zonaMedanos((h.a + h.b) / 2) == 'salinas';
      // La boca de un pozo: el agua del canal sube hasta arriba.
      final pozo = m.canalEn((h.a + h.b) / 2) != null;
      final r = Rect.fromLTRB(h.a, 4, h.b, pozo ? techoCanal + 6 : 420);
      _c.drawRect(r, Paint()
        ..shader = Gradient.linear(const Offset(0, 4), Offset(0, pozo ? techoCanal + 6 : 160), rosa ? const [Color(0xffff8ac8), Color(0xff8a2a78)] : pozo ? const [Color(0xff3ae0d0), Color(0xff22b8c8)] : const [Color(0xff3ae0d0), Color(0xff0a5a78)]));
      final o = Path()..moveTo(h.a, 18);
      for (var x = h.a; x <= h.b; x += 8) {
        o.lineTo(x, 10 + sin(x * .06 + _t * 2.4) * 3);
      }
      o
        ..lineTo(h.b, 18)
        ..close();
      _c.drawPath(o, Paint()..color = rosa ? const Color(0x99ffd0ec) : const Color(0x99b8fff4));
      for (final (e, s) in [(h.a, 1.0), (h.b, -1.0)]) {
        _c.drawPath(Path()
          ..moveTo(e - s * 14, -2)
          ..quadraticBezierTo(e + s * 10, 4, e + s * 4, 30)
          ..lineTo(e - s * 14, 30)
          ..close(), Paint()..color = const Color(0xffe8a860));
        if (rosa) continue;
        if (pozo) {
          // Piedras alrededor de la boca del pozo.
          for (var k = 0; k < 3; k++) {
            Pincel(_c, 1).bola(e - s * (8 + k * 14.0), -4 + k * 3.0, 12 - k * 2.0, 8, 0x9a8070);
          }
          continue;
        }
        // Juncos y palmeras del oasis.
        for (var k = 0; k < 4; k++) {
          final x = e + s * (10 + k * 8.0);
          _c.drawLine(Offset(x, 10), Offset(x + sin(_t + k) * 4, -34 - k * 9.0), Paint()
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xff3a9a40));
        }
        const pb = Rect.fromLTRB(-200, -340, 200, 6);
        _pegar(_sprite('palmaMed', pb, .7, (c) => Pincel(c, 1).palma(0, 280, .95)), pb.shift(Offset(e - s * 50, 0)), null);
      }
    }
  }

  /// Los canales de agua bajo la arena: luz de los pozos que baja en rayos, burbujas, algas
  /// que brillan, pececitos y el fondo de arena.
  void _canales(Mundo m, double x0, double x1) {
    for (final (k, c) in m.nivel.canales.indexed) {
      if (c.b < x0 || c.a > x1) continue;
      final a = max(c.a, x0 - 10), b = min(c.b, x1 + 10);
      _c.save();
      final borde = RRect.fromLTRBAndCorners(c.a, techoCanal - 6, c.b, fondoCanal + 30, bottomLeft: const Radius.circular(60), bottomRight: const Radius.circular(60));
      _c.clipRRect(borde);
      _c.drawRect(Rect.fromLTRB(a, techoCanal - 6, b, fondoCanal + 30), Paint()
        ..shader = Gradient.linear(const Offset(0, techoCanal), const Offset(0, fondoCanal + 30), const [Color(0xff1fb0c0), Color(0xff0e5a8a), Color(0xff0a2c58)], const [0, .5, 1]));
      // Rayos de luz que bajan por cada pozo.
      for (final h in m.huecos) {
        if (h.a < c.a || h.b > c.b) continue;
        final w = h.b - h.a;
        for (var q = 0; q < 4; q++) {
          final f = .5 + .5 * sin(_t * (1.1 + q * .4) + q * 2 + h.a), x = h.a + w * (.15 + q * .23), d = 40 + q * 22.0;
          _c.drawPath(
            Path()..addPolygon([Offset(x - 8, techoCanal - 6), Offset(x + 8, techoCanal - 6), Offset(x + d + 22, fondoCanal + 30), Offset(x + d - 6, fondoCanal + 30)], true),
            Paint()
              ..blendMode = BlendMode.plus
              ..shader = Gradient.linear(const Offset(0, techoCanal), const Offset(0, fondoCanal + 30), [Color.fromRGBO(190, 250, 255, .22 * f), const Color(0x00b0f0ff)]),
          );
        }
      }
      // Ondas de luz (cáusticas) bajo la costra.
      for (var q = 0; q < 3; q++) {
        final o = Path()..moveTo(a, techoCanal + 8 + q * 9);
        for (var x = a; x <= b; x += 16) {
          o.lineTo(x, techoCanal + 8 + q * 9 + sin(x * .05 + _t * (2 + q * .5) + q) * 3);
        }
        _c.drawPath(o, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Color.fromRGBO(200, 255, 255, .22 - q * .05));
      }
      // El fondo de arena, con ondas.
      final fondo = Path()..moveTo(a, fondoCanal + 30);
      for (var x = a; x <= b; x += 20) {
        fondo.lineTo(x, fondoCanal + 4 + sin(x * .02) * 6);
      }
      fondo
        ..lineTo(b, fondoCanal + 30)
        ..close();
      _c.drawPath(fondo, Paint()..color = const Color(0xffb8804a));
      // Algas mágicas que se mecen y brillan.
      for (var x = (a / 55).floor() * 55.0; x < b; x += 55) {
        final q = (x / 55).round(), alto = 26.0 + q * 37 % 40, v = sin(_t * 1.4 + q) * 6;
        final col = const [Color(0xff40e0a0), Color(0xffff70c0), Color(0xff70a8ff), Color(0xffffd040)][q % 4];
        _c.drawPath(Path()
          ..moveTo(x, fondoCanal + 6)
          ..quadraticBezierTo(x + v, fondoCanal + 6 - alto * .6, x + v * 1.6, fondoCanal + 6 - alto), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = col);
        _brillo(x + v * 1.6, fondoCanal + 6 - alto, 12, col.withValues(alpha: .5));
      }
      // Burbujas que suben y pececitos de colores.
      for (var q = 0; q < 14; q++) {
        final x = c.a + 40 + (q * 97.3 % (c.b - c.a - 80)), u = (_t * (.25 + q % 3 * .08) + q * .37) % 1;
        if (x < a || x > b) continue;
        _c.drawCircle(Offset(x + sin(_t * 3 + q) * 4, fondoCanal - u * (fondoCanal - techoCanal)), 2 + q % 3.0, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = Color.fromRGBO(220, 250, 255, .7 * (1 - u * .5)));
      }
      for (var q = 0; q < 6; q++) {
        final w = c.b - c.a - 100, u = (_t * (.06 + q * .015) + q * .3 + k * .5) % 2;
        final ida = u < 1, x = c.a + 50 + w * (ida ? u : 2 - u), y = techoCanal + 50 + q * 27 % 130 + sin(_t * 2 + q) * 6;
        if (x < a - 20 || x > b + 20) continue;
        _c.save();
        _c.translate(x, y);
        _c.scale(ida ? 1 : -1, 1);
        final col = const [Color(0xffffa030), Color(0xff60e0ff), Color(0xffff60a0)][q % 3];
        _c.drawOval(const Rect.fromLTWH(-10, -4, 20, 8), Paint()..color = col);
        _c.drawPath(Path()..addPolygon(const [Offset(-9, 0), Offset(-16, -5), Offset(-16, 5)], true), Paint()..color = col);
        _c.restore();
      }
      _c.restore();
      // La costra de arena: su borde de abajo, con raíces que cuelgan.
      _c.drawRect(Rect.fromLTRB(a, techoCanal - 8, b, techoCanal - 2), Paint()..color = const Color(0xff8a4a28));
      for (var x = (a / 70).floor() * 70.0 + 20; x < b; x += 70) {
        if (m.huecoEn(x) != null) continue;
        final l = 14.0 + (x / 70).round() * 13 % 22;
        _c.drawLine(Offset(x, techoCanal - 3), Offset(x + sin(_t + x) * 3, techoCanal + l), Paint()
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xff6a4030));
      }
    }
  }

  /// La llanura de los pozos, como en las fotos de Coro: un mar de arena lleno de surcos en
  /// forma de media luna, más chicos y juntos a lo lejos, y lagunitas que reflejan el cielo.
  /// Tres franjas a distinta velocidad: la de adelante corre más que la del fondo.
  void _llanura(double poz) {
    const franjas = [(.2, 130.0, 82.0, .35, .6), (.32, 82.0, 36.0, .6, 1.0), (.45, 36.0, -6.0, 1.0, 1.5)];
    for (final (k, (par, arriba, abajo, s0, s1)) in franjas.indexed) {
      final alto = arriba - abajo;
      final b = Rect.fromLTWH(0, 0, 1600, alto + 2);
      final im = _sprite('llanura$k', b, .6, (c) {
        final r = Random(60 + k);
        c.drawRect(b, Paint()..shader = Gradient.linear(Offset.zero, Offset(0, alto), [Color.lerp(const Color(0xffe8b070), const Color(0xfff6b860), k / 2)!, const Color(0xfff0a050)]));
        if (k == 0) {
          // Matorrales verdes en el horizonte.
          for (var q = 0; q < 60; q++) {
            c.drawOval(Rect.fromCenter(center: Offset(r.nextDouble() * 1600, 4 + r.nextDouble() * 4), width: 20 + r.nextDouble() * 40, height: 8 + r.nextDouble() * 5), Paint()..color = const Color(0xff4a7a3a));
          }
        }
        // Lagunitas aplanadas por la perspectiva.
        for (var q = 0; q < (k == 0 ? 2 : 3); q++) {
          final cy = alto * (.35 + r.nextDouble() * .4), s = s0 + (s1 - s0) * cy / alto;
          final o = Rect.fromCenter(center: Offset(100 + r.nextDouble() * 1400, cy), width: 160 * s, height: 16 * s);
          c.drawOval(o.inflate(3 * s), Paint()..color = const Color(0xffffe0a8));
          c.drawOval(o, Paint()..shader = Gradient.linear(o.topCenter, o.bottomCenter, const [Color(0xff8ac8e8), Color(0xff3a8ab0)]));
          c.drawLine(o.centerLeft + Offset(o.width * .25, -1), o.centerRight - Offset(o.width * .3, 1), Paint()
            ..strokeWidth = 1.4
            ..color = const Color(0xaaffffff));
        }
        // Surcos en media luna, fila por fila.
        var y = 3.0;
        while (y < alto) {
          final s = s0 + (s1 - s0) * y / alto;
          for (var x = -30.0 + r.nextDouble() * 30; x < 1630; x += (36 + r.nextDouble() * 24) * s) {
            final w = (30 + r.nextDouble() * 26) * s, h = (4 + r.nextDouble() * 3) * s;
            final luna = Path()
              ..moveTo(x, y)
              ..quadraticBezierTo(x + w / 2, y + h * 1.6, x + w, y)
              ..quadraticBezierTo(x + w / 2, y + h * .5, x, y)
              ..close();
            c.drawPath(luna, Paint()..color = const Color(0x88a8582a));
            c.drawPath(Path()
              ..moveTo(x, y)
              ..quadraticBezierTo(x + w / 2, y - h * .5, x + w, y), Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = .8 * s
              ..color = const Color(0x88fff0d0));
          }
          y += 3 + 7 * s;
        }
      });
      final ox = -(camX * par) % 1600;
      for (var x = ox - 1600; x < _w; x += 1600) {
        _pegar(im, b.shift(Offset(x, ySuelo - arriba)), Paint()..color = Color.fromRGBO(255, 255, 255, poz));
      }
    }
  }

  /// Una carretera que se va hacia el horizonte. [cerca]: lo que queda delante del piso del
  /// juego (con [soloPiso], el asfalto; sin él, el rústico que pasa por delante del jugador).
  void _via(Mundo m, int k, double v, {required bool cerca, bool soloPiso = false}) {
    final cx = camX + _w / 2;
    double xs(double s) => cx + (v - cx) * s;
    if (!cerca || soloPiso) {
      final (s0, s1) = cerca ? (1.0, 1 + 184 / _horizonteVia) : (.02, 1.0);
      final asfalto = Path()
        ..moveTo(xs(s0) - anchoVia / 2 * s0, (s0 - 1) * _horizonteVia)
        ..lineTo(xs(s1) - anchoVia / 2 * s1, (s1 - 1) * _horizonteVia)
        ..lineTo(xs(s1) + anchoVia / 2 * s1, (s1 - 1) * _horizonteVia)
        ..lineTo(xs(s0) + anchoVia / 2 * s0, (s0 - 1) * _horizonteVia)
        ..close();
      // Bordes de arena sobre el asfalto, y el asfalto.
      _c.drawPath(asfalto, Paint()..color = const Color(0xffd8985a));
      final borde = Path()
        ..moveTo(xs(s0) - anchoVia * .42 * s0, (s0 - 1) * _horizonteVia)
        ..lineTo(xs(s1) - anchoVia * .42 * s1, (s1 - 1) * _horizonteVia)
        ..lineTo(xs(s1) + anchoVia * .42 * s1, (s1 - 1) * _horizonteVia)
        ..lineTo(xs(s0) + anchoVia * .42 * s0, (s0 - 1) * _horizonteVia)
        ..close();
      _c.drawPath(borde, Paint()..shader = Gradient.linear(Offset(0, (s0 - 1) * _horizonteVia), Offset(0, (s1 - 1) * _horizonteVia), const [Color(0xff6a5a68), Color(0xff3a3440)]));
      // Rayas amarillas del centro, cada vez más cortas a lo lejos.
      for (var q = 0; q < 14; q++) {
        final sa = s0 + (s1 - s0) * pow(q / 14, 1.6).toDouble(), sb = s0 + (s1 - s0) * pow((q + .5) / 14, 1.6).toDouble();
        _c.drawLine(Offset(xs(sa), (sa - 1) * _horizonteVia), Offset(xs(sb), (sb - 1) * _horizonteVia), Paint()
          ..strokeWidth = 4 * (sa + sb) / 2
          ..color = const Color(0xffffd23a));
      }
      if (soloPiso) return;
    }
    // El rústico.
    final f = m.faseCarro(k);
    double s;
    if (f < avisoCarro) {
      final q = f / avisoCarro;
      s = .04 + .96 * q * q;
    } else {
      final u = (f - avisoCarro) / cruzaCarro;
      if (u > 2.2) return;
      s = 1 + u * .45;
    }
    if (cerca != (s >= 1)) return;
    final o = Offset(xs(s), (s - 1) * _horizonteVia);
    final e = s * .95;
    // Faros: de lejos son el aviso de que viene.
    final luz = .5 + .5 * m.noche;
    for (final d in [-54.0, 54.0]) {
      _brillo(o.dx + d * e, o.dy - 56 * e, 40 + 40 * e, Color.fromRGBO(255, 240, 190, .7 * luz));
    }
    if (s < .5) return;
    _c.drawOval(Rect.fromCenter(center: o.translate(0, 2), width: 170 * e, height: 22 * e), Paint()..color = const Color(0x55000000));
    _c.save();
    _c.translate(o.dx, o.dy);
    _c.scale(e);
    const b = Rect.fromLTRB(-84, -150, 84, 4);
    _pegar(_sprite('rustico', b, 1.2, (c) => dibujarRustico(Pincel(c, 1))), b);
    _c.restore();
    // Polvo que levanta.
    for (var q = 0; q < 5; q++) {
      final a = (_t * 2 + q * .2) % 1;
      _brillo(o.dx + (q - 2) * 40 * e, o.dy - 10 - a * 40, 30 * e * (1 + a), Color.fromRGBO(240, 200, 150, .3 * (1 - a)));
    }
  }

  // ------------------------------------------------------------ Letreros y flores

  void _letreros(Mundo m, double x0, double x1) {
    for (final (k, p) in m.postes.indexed) {
      if (p.x + 760 < x0 || p.x - 760 > x1) continue;
      final f = m.florece(p);
      if (f > 0) _flores(m, k, p, f);
      if (!p.listo) {
        // Donde va el letrero: un círculo de luz en la arena.
        final u = .5 + .5 * sin(_t * 4);
        _c.drawOval(Rect.fromCenter(center: Offset(p.x, 6), width: 170 + u * 30, height: 30 + u * 6), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = Color.fromRGBO(120, 255, 170, .5 + .4 * u));
        _brillo(p.x, 0, 110, Color.fromRGBO(120, 255, 170, .3 + .2 * u));
        continue;
      }
      // Clavado: sube de la arena y queda brillando.
      final sube = (p.apagado / .5).clamp(0.0, 1.0);
      _brillo(p.x, -170, 150, Color.fromRGBO(140, 255, 190, .25 * (1 - f * .5)));
      _c.save();
      _c.clipRect(Rect.fromLTRB(p.x - 140, -400, p.x + 140, 4));
      const b = Rect.fromLTRB(-120, -272, 120, 6);
      _pegar(_sprite('letrero', b, 1.4, (c) => dibujarLetrero(Pincel(c, 1))), b.shift(Offset(p.x, 260 * (1 - Curva.suave(sube)))));
      _c.restore();
    }
  }

  /// Las flores que salen alrededor de un letrero: primero las de cerca y luego las de lejos,
  /// también sobre las dunas. De noche, el polen brilla.
  void _flores(Mundo m, int k, Poste p, double f) {
    final r = Random(k * 31 + 7);
    for (var q = 0; q < 44; q++) {
      final d = (r.nextDouble() * 2 - 1) * 680, x = p.x + d;
      final tipo = r.nextInt(coloresFlor.length);
      if (m.huecoEn(x) != null) continue;
      final g = (f * 1.8 - d.abs() / 680 * .8).clamp(0.0, 1.0);
      if (g <= 0) continue;
      final y = _alturaArena(m, x) + 4 + r.nextDouble() * 6;
      const b = Rect.fromLTRB(-14, -44, 14, 2);
      _c.save();
      _c.translate(x, y);
      _c.scale(g * (.8 + r.nextDouble() * .5));
      _c.rotate(sin(_t * 1.5 + q) * .08);
      _pegar(_sprite('flor$tipo', b, 1.5, (c) => dibujarFlor(c, tipo, 30)), b);
      _c.restore();
      if (q % 3 == 0) {
        _c.drawLine(Offset(x + 8, y), Offset(x + 12 + sin(_t + q) * 2, y - 16 * g), Paint()
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xff4ab84a));
      }
    }
  }

  /// La flecha sobre el próximo letrero y el aro de progreso mientras se clava.
  void _avisoLetreros(Mundo m) {
    for (final p in m.postes) {
      if (p.listo || (p.x - m.x).abs() > 900) continue;
      texto(_c, '▼', Offset(p.x, -150 + sin(_t * 6) * 8), 34, al: TextAlign.center, ancho: 80, color: const Color(0xff70ffa0));
      texto(_c, 'Clava el letrero aquí', Offset(p.x, -188), 22, al: TextAlign.center, ancho: 300, color: const Color(0xffd8ffe0));
      if (p.progreso <= 0) continue;
      final r = Rect.fromCircle(center: Offset(p.x, -110), radius: 40);
      for (final (a, c) in [(2 * pi, const Color(0x99000000)), (2 * pi * p.progreso, const Color(0xff70ffa0))]) {
        _c.drawArc(r, -pi / 2, a, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..color = c);
      }
    }
  }

  void _iconoLetrero(double x, bool on) {
    if (on) _brillo(x, 34, 24, const Color(0x9970ffa0));
    _c.drawRect(Rect.fromLTWH(x - 2, 34, 4, 16), Paint()..color = on ? const Color(0xff8a5a30) : const Color(0x88303a58));
    _c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 30), width: 26, height: 17), const Radius.circular(3)), Paint()..color = on ? const Color(0xff2a8a4a) : const Color(0x88303a58));
    _c.drawRect(Rect.fromCenter(center: Offset(x, 32), width: 18, height: 6), Paint()..color = on ? const Color(0xfffcfaf0) : const Color(0x55a0a8c0));
  }

  // ------------------------------------------------------------ Mariposas y luciérnagas

  /// De día, muchísimas mariposas de colores sobre el desierto; se van retirando con la noche.
  void _mariposasMedanos(Mundo m, double x0, double x1) {
    final dia = 1 - m.noche;
    if (dia <= .02 || ligero) return;
    const colores = [
      (0xff3ab8ff, 0xff0a5cd8), (0xffffa21f, 0xffd84a0a), (0xffffe040, 0xffd09a00), (0xffff70c0, 0xffb02a80),
      (0xff70ffb0, 0xff1a9a5a), (0xffb07aff, 0xff5a2ac8), (0xffff5a5a, 0xffa01a2a), (0xff7af0ff, 0xff1a8ab0),
    ];
    const cada = 140.0;
    for (var i = (x0 / cada).floor(); i < x1 / cada; i++) {
      final h = (i * 7919 % 101) / 101;
      if (h > dia * .9) continue;
      final a = _t * (.5 + i % 4 * .15) + i;
      final o = Offset(i * cada + 70 + cos(a) * 80, -60 - i * 53 % 260 + sin(a * 1.7) * 34);
      final (luz, sombra) = colores[i % colores.length];
      final ala = sin(_t * 14 + i * 3).abs() * .8 + .2, e = .8 + i % 3 * .2;
      _c.save();
      _c.translate(o.dx, o.dy);
      _c.rotate(sin(a) * .3);
      _c.scale(e);
      for (final s in [-1.0, 1.0]) {
        _c.save();
        _c.scale(s * ala, 1);
        _c.drawOval(const Rect.fromLTWH(0, -15, 17, 15), Paint()..color = Color(luz));
        _c.drawOval(const Rect.fromLTWH(0, -2, 11, 11), Paint()..color = Color(sombra));
        _c.drawCircle(const Offset(9, -8), 2.4, Paint()..color = const Color(0xccffffff));
        _c.restore();
      }
      _c.drawLine(const Offset(0, -10), const Offset(0, 8), Paint()
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xff2a1c18));
      _c.restore();
    }
  }

  /// De noche, luciérnagas en la hondonada, en los oasis y donde ya florecieron las dunas.
  /// Se dibujan después de la noche: brillan de verdad.
  void _luciernagas(Mundo m) {
    final n = m.noche;
    if (n < .3 || ligero) return;
    const cada = 70.0;
    final x0 = camX - 40, x1 = camX + _w + 40;
    for (var i = (x0 / cada).floor(); i < x1 / cada; i++) {
      final wx = i * cada;
      final zona = m.zonaMedanos(wx) == 'hondonada' || m.huecos.any((h) => wx > h.a - 500 && wx < h.b + 500) || m.postes.any((p) => p.listo && (p.x - wx).abs() < 650);
      if (!zona || i * 37 % 5 == 0) continue;
      final x = wx + sin(_t * .6 + i * 1.7) * 50 - camX, y = ySuelo - 40 - (i * 73 % 200) + sin(_t * 1.1 + i) * 26;
      final f = pow(max(0, sin(_t * 1.8 + i * 2.1)), 2).toDouble() * n;
      if (f < .03) continue;
      _brillo(x, y, 22, Color.fromRGBO(200, 255, 110, .6 * f));
      _c.drawCircle(Offset(x, y), 2.4, Paint()..color = Color.fromRGBO(240, 255, 190, f));
    }
  }

  // ------------------------------------------------------------ Delante: la noche y la luna

  void _frenteMedanos(Mundo m) {
    final n = m.noche, cx = camX + _w / 2;
    final r = Rect.fromLTWH(-20, -20, _w + 40, altoVista + 200);
    // Atardecer: luz dorada que entra por la derecha, desde el sol.
    if (n < .8) {
      _c.drawRect(r, Paint()
        ..blendMode = BlendMode.plus
        ..shader = Gradient.radial(Offset(_w * .8, ySuelo - 120), _w * .8, [Color.fromRGBO(255, 140, 60, .22 * (1 - n / .8)), const Color(0x00ff8040)]));
    }
    if (n > 0) {
      // De noche todo se apaga a azul y solo alumbra la luna (más oscuro en la hondonada).
      final hond = _pesoZona(m, 'hondonada', cx);
      final k = Color.lerp(const Color(0xffffffff), Color.lerp(const Color(0xff4a5aa8), const Color(0xff24305e), hond)!, n * .85)!;
      _c.drawRect(r, Paint()
        ..blendMode = BlendMode.multiply
        ..color = k);
      final o = _luna(m);
      // La luz de la luna: baña el lado de la escena que mira hacia ella.
      _c.drawRect(r, Paint()
        ..blendMode = BlendMode.plus
        ..shader = Gradient.radial(o, _w * 1.1, [Color.fromRGBO(150, 175, 255, .2 * n), Color.fromRGBO(120, 140, 220, .06 * n), const Color(0x00000000)], const [0, .5, 1]));
      // La luna vuelve a brillar sobre la noche.
      _brillo(o.dx, o.dy, 80, Color.fromRGBO(255, 255, 255, .7 * n));
      _brillo(o.dx, o.dy, 220, Color.fromRGBO(190, 215, 255, .2 * n));
      // El jugador, los disparos y el escorpión fluorescente brillan con la luna.
      _brillo(m.x - camX, ySuelo + m.y - 60, 95, Color.fromRGBO(150, 180, 255, .3 * n));
      for (final p in m.proyectiles) {
        if (p.tipo == TipoProy.luz) _brillo(p.x - camX, ySuelo + p.y, 40, Color.fromRGBO(255, 240, 180, .45 * n));
        if (p.tipo == TipoProy.veneno) _brillo(p.x - camX, ySuelo + p.y, 34, Color.fromRGBO(150, 255, 80, .6 * n));
      }
      final j = m.jefe;
      if (j != null && j.viva && m.enJefe && j.estado != 'oculto') {
        _brillo(j.x - camX, ySuelo + j.y - 30, 110, Color.fromRGBO(80, 255, 230, .45 * n));
      }
      for (final i in m.iguanas) {
        if (i.viva && i.tipo == Tipo.murcielago && (i.x - cx).abs() < _w) _brillo(i.x - camX + i.dir * 10, ySuelo + i.y - 30, 14, Color.fromRGBO(255, 80, 80, .5 * n));
      }
      _luciernagas(m);
    }
    // Granitos de arena dorados que vuela el viento.
    if (!ligero) {
      for (var k = 0; k < 26; k++) {
        final x = (k * 131.7 + _t * (60 + k % 5 * 25) - camX * .2) % (_w + 100) - 50;
        final y = ySuelo - 40 + (k * 37 % 150) + sin(_t * 2 + k) * 10;
        _c.drawCircle(Offset(x, y), 1.2 + k % 3 * .6, Paint()..color = Color.fromRGBO(255, 230, 170, .5 - n * .25));
      }
    }
    _c.drawRect(r, Paint()..shader = Gradient.radial(r.center, _w * .66, [const Color(0x00000010), const Color(0x00000010), Color.fromRGBO(20, 0, 30, .3 + .15 * n)], const [0, .6, 1]));
  }

  // ------------------------------------------------------------ Animales

  /// Los animales propios del desierto; false = de los de siempre (iguana, murciélago, la
  /// serpiente del árbol).
  bool _animalMedanos(Mundo m, Iguana i) {
    switch (i.tipo) {
      case Tipo.jefe:
        _escorpion(m, i);
      case Tipo.guacamaya:
        _cardenal(i);
      case Tipo.caiman:
        _lagarto(i);
      case Tipo.serpiente when i.especie == 'arena':
        _culebra(i);
      default:
        return false;
    }
    return true;
  }

  void _cardenal(Iguana i) {
    if (i.estado == 'grazna' && i.viva) _alerta(i.x, i.y - 60, 30);
    final pica = i.estado == 'pica';
    final q = (i.t * 14).floor() % 8;
    const b = Rect.fromLTRB(-50, -40, 46, 24);
    _c.save();
    _c.translate(i.x, i.y);
    if (!i.viva) _c.rotate(i.caida * 7);
    _c.scale(i.dir * 1.15, 1.15);
    if (pica) _c.rotate(.5);
    _pegar(_sprite('cardenal/$q/$pica', b, 1.3, (c) => dibujarCardenal(Pincel(c, 1), (sin(q / 8 * 2 * pi) + 1) / 2, pica: pica)), b);
    _c.restore();
    if (i.golpe > 0) _brillo(i.x, i.y - 10, 50, const Color(0xaafff6d0));
  }

  void _lagarto(Iguana i) {
    final agua = i.estado == 'nada' || i.estado == 'burbujea';
    if (agua && i.viva) {
      // Solo asoman los ojos y el lomo.
      final y = 12 + sin(_t * 2 + i.x) * 2;
      for (var k = 0; k < 2; k++) {
        final u = (_t * .8 + k * .5) % 1;
        _c.drawOval(Rect.fromCenter(center: Offset(i.x, 14), width: 60 + 70 * u, height: 8 + 5 * u), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Color.fromRGBO(230, 255, 250, .5 * (1 - u)));
      }
      _c.drawOval(Rect.fromCenter(center: Offset(i.x, y), width: 70, height: 10), Paint()..color = const Color(0xff2a8860));
      for (final d in [10.0, 22.0]) {
        _c.drawCircle(Offset(i.x + i.dir * d, y - 5), 4, Paint()..color = const Color(0xff3aa878));
        _c.drawCircle(Offset(i.x + i.dir * d, y - 6), 2, Paint()..color = const Color(0xffffe860));
      }
      if (i.estado == 'burbujea') {
        for (var k = 0; k < 4; k++) {
          _c.drawCircle(Offset(i.x - 30 + k * 18.0, 8 - (_t * 40 + k * 9) % 14), 3, Paint()..color = const Color(0xaae8fffa));
        }
      }
      return;
    }
    if (i.viva && i.y > -20) _sombra(i.x, 120);
    final q = (i.x / 8).floor() % 8, boca = (i.boca * 2).round() / 2;
    const b = Rect.fromLTRB(-110, -50, 84, 6);
    _c.save();
    _c.translate(i.x, i.y);
    if (!i.viva) _c.rotate(i.caida * 6);
    _c.scale(i.dir.toDouble(), 1);
    _pegar(_sprite('lagarto/$q/$boca', b, 1.2, (c) => dibujarLagarto(Pincel(c, 1), q / 8 * 2 * pi, boca)), b);
    _c.restore();
    if (i.golpe > 0) _brillo(i.x, i.y - 20, 70, const Color(0xaafff6d0));
  }

  void _culebra(Iguana i) {
    final u = !i.viva
        ? .8
        : switch (i.estado) {
            'ataca' => ((1.15 - i.reloj) / .18).clamp(0.0, 1.0),
            'hunde' => (i.reloj / .4).clamp(0.0, 1.0),
            _ => 0.0,
          };
    if (i.estado == 'avisa' && i.viva) {
      // La arena se mueve un poquito: algo hay debajo.
      final s = sin(_t * 50) * 2;
      _c.drawOval(Rect.fromCenter(center: Offset(i.x + s, 2), width: 46, height: 12), Paint()..color = const Color(0xffe0a060));
    }
    if (u <= 0) return;
    _c.save();
    _c.translate(i.x, 4);
    if (!i.viva) {
      _c.translate(0, i.caida * 200);
      _c.rotate(i.caida * 6);
    }
    _c.drawOval(const Rect.fromLTWH(-24, -6, 48, 12), Paint()..color = const Color(0xff6a3a28));
    _c.scale(i.dir.toDouble(), 1);
    dibujarCulebra(Pincel(_c, 1), u, i.t, i.boca);
    _c.restore();
    if (i.golpe > 0) _brillo(i.x, -40, 50, const Color(0xaafff6d0));
  }

  /// El Escorpión Fantasma. Bajo la arena no se ve nada: ni sombra, ni marca.
  void _escorpion(Mundo m, Iguana i) {
    if (i.viva && (i.estado == 'oculto' || !m.enJefe && !m.rivalEnJefe)) return;
    final u = !i.viva
        ? 1.0
        : switch (i.estado) {
            'asoma' => (1 - i.reloj / .3).clamp(0.0, 1.0),
            'hunde' => (i.reloj / .28).clamp(0.0, 1.0),
            _ => 1.0,
          };
    if (u < 1 && i.viva) {
      // Arena que salta mientras sale o se mete.
      for (var k = 0; k < 6; k++) {
        final a = (_t * 3 + k * .17) % 1;
        _c.drawCircle(Offset(i.x - 50 + k * 20.0, -a * 40 * u), 4 * (1 - a), Paint()..color = const Color(0xffe8b070));
      }
    }
    if (u >= 1 && i.viva) _sombra(i.x, 140);
    // Brilla como los escorpiones bajo la luna.
    if (i.viva) _brillo(i.x, i.y - 30, 90 * u, const Color(0x5560fff0));
    _c.save();
    _c.clipRect(Rect.fromLTRB(i.x - 200, -400, i.x + 200, 6));
    _c.translate(i.x, i.y + (1 - u) * 72);
    if (!i.viva) {
      _c.translate(0, -26);
      _c.scale(1, -1);
    }
    _c.scale(i.dir * 1.35, 1.35);
    final paso = i.estado == 'carga' ? i.t * 30 : i.t * 12;
    dibujarEscorpion(
      Pincel(_c, 1),
      paso: paso,
      cola: i.estado == 'escupe' ? (1 - i.reloj / .4).clamp(0.0, 1.0) : 0,
      pinzas: i.estado == 'carga' ? 1 : i.boca,
      furia: i.vida < m.vidaFuriaJefe,
      brillo: .6 + .4 * sin(_t * 5).abs(),
    );
    _c.restore();
    if (i.golpe > 0) _brillo(i.x, i.y - 30, 90, const Color(0xccb8fff0));
  }

  /// Una gota de veneno verde que cae en arco.
  void _venenoCae(Proyectil p) {
    _brillo(p.x, p.y, 30, const Color(0x8890ff40));
    _c.save();
    _c.translate(p.x, p.y);
    _c.rotate(atan2(p.vy, p.vx) - pi / 2);
    _c.drawPath(Path()
      ..moveTo(0, 16)
      ..quadraticBezierTo(12, -2, 0, -12)
      ..quadraticBezierTo(-12, -2, 0, 16), Paint()..color = const Color(0xffa8ff3a));
    _c.drawCircle(const Offset(-3, -4), 3, Paint()..color = const Color(0xccffffff));
    _c.restore();
  }
}
