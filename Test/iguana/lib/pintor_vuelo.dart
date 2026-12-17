part of 'pintor.dart';

/// Lo que solo se ve en el mundo del vuelo: cielo radiante, lejanías que cambian, suelo visto desde
/// el aire, incendios con su humo, obstáculos, guacamayas, la avioneta y el Águila Arpía.
extension PintorVuelo on Pintor {
  // ---------------- Cielo y fondo

  /// Sol radiante, nubes blancas y la lejanía de cada zona (el Ávila, los tepuyes o la selva).
  void _cieloVuelo(Mundo m) {
    _sol(1);
    for (var n = 0; n < 8; n++) {
      final par = .05 + n % 3 * .03;
      final x = (n * 430 - camX * par + _t * 7) % (_w + 900) - 450, y = 60.0 + n * 67 % 210;
      final w = 200.0 + n % 4 * 60, h = 34.0 + n % 3 * 10;
      final b = Rect.fromLTRB(-w, -h * 3, w, 6);
      _pegar(_sprite('nube$n', b, 1, (c) => nube(c, 0, 0, w, h, semilla: n + 40, a: .92)), b.shift(Offset(x, y)));
    }
    // La lejanía: se funde de una a otra según la zona.
    final avila = (1 - (camX - 2800) / 1400).clamp(0.0, 1.0);
    final selva = ((camX - 16800) / 1600).clamp(0.0, 1.0);
    if (avila > 0) _lejana('avila', avila);
    if (avila < 1 && selva < 1) _lejana('tepuyes', min(1 - avila, 1 - selva));
    if (selva > 0) _lejana('selva_lejos', selva);
    // Bruma sobre el horizonte.
    _c.drawRect(
      Rect.fromLTWH(-20, ySuelo - 240, _w + 40, 250),
      Paint()..shader = Gradient.linear(const Offset(0, ySuelo - 240), const Offset(0, ySuelo), const [Color(0x00e8f4fa), Color(0x55e8f4fa)]),
    );
  }

  /// Una lejanía que se repite, con su transparencia.
  void _lejana(String n, double a) {
    final p = piezas[n]!, im = _imagen(n, oscura: true);
    if (im == null) return;
    final src = Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble());
    final q = Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Color.fromRGBO(255, 255, 255, a);
    for (var x = -(camX * .13) % p.ancho - p.ancho; x < _w; x += p.ancho) {
      _c.drawImageRect(im, src, Rect.fromLTWH(x, ySuelo - p.alto, p.ancho + .5, p.alto + p.abajo), q);
    }
  }

  /// Agua que corre en las cascadas del fondo, guacamayas y bruma.
  void _fondoVuelo(Mundo m) {
    final ox = -camX * _paralaje;
    for (final (n, x) in m.nivel.fondo) {
      final sx = x + ox, base = ySuelo + 5;
      if (sx > _w + 40 || sx + piezas[n]!.ancho < -40) continue;
      switch (n) {
        case 'canaima':
          for (final (a, b, y0, y1) in caidasCanaima) {
            _chorros(sx + a, sx + b, base + y0, base + y1, a);
          }
        case 'cataratas':
          for (final (a, b, y0, y1) in caidasCataratas) {
            _chorros(sx + a, sx + b, base + y0, base + y1, a);
          }
        case 'roraima':
          for (final (cx, y0, y1) in hilosRoraima) {
            _chorros(sx + cx - 3, sx + cx + 3, base + y0, base + y1, cx, n: 2);
          }
        case 'salto_angel':
          final (cx, y0, y1) = chorroAngel;
          _chorros(sx + cx - 9, sx + cx + 9, base + y0, base + y1, cx, n: 6, abre: 24);
      }
    }
    _guacamayas();
    _c.drawRect(
      Rect.fromLTWH(-20, 200, _w + 40, ySuelo - 190),
      Paint()..shader = Gradient.linear(const Offset(0, 200), const Offset(0, ySuelo), const [Color(0x00d8ecf8), Color(0x30d8ecf8)]),
    );
  }

  /// Rayas blancas que bajan por una cortina de agua, de [a] a [b] y de [y0] a [y1].
  void _chorros(double a, double b, double y0, double y1, double semilla, {int? n, double abre = 12}) {
    final k = n ?? ((b - a) / 9).ceil();
    for (var i = 0; i < k; i++) {
      final u = (i + .5) / k, fase = (i * 37 + semilla) % 13 / 13;
      final v = (_t * (1.1 + i % 3 * .25) + fase) % 1;
      final x = a + (b - a) * u, l = (y1 - y0) * .22;
      final ya = y0 + (y1 - y0 - l) * v;
      final d = (u - .5) * abre * v;
      _c.drawLine(Offset(x + d, ya), Offset(x + d * 1.2, ya + l), Paint()
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = Color.fromRGBO(255, 255, 255, .55 * sin(v * pi)));
    }
  }

  /// Bandadas de guacamayas: de adorno, no atacan ni se les puede pegar. Cada una sigue su propio
  /// vuelo hacia la izquierda, a su ritmo: no acompañan a la avioneta aunque frene o se devuelva.
  void _guacamayas() {
    final ancho = _w + 1600;
    for (var g = 0; g < 3; g++) {
      final x = (g * 1100.0 - camX * .6 - _t * (190 + g * 45)) % ancho - 500;
      final y = 110.0 + g * 75 + sin(_t * .5 + g * 2) * 26;
      for (var k = 0; k < 3 + g % 2; k++) {
        _c.save();
        _c.translate(x + k * 52 + sin(_t * 2 + k) * 5, y + (k.isOdd ? 22 : -8) + cos(_t * 1.7 + k) * 5);
        _c.scale(-.62, .62);
        dibujarGuacamaya(Pincel(_c, 1), t: _t * 1.4 + k * .7 + g, tipo: (g + k) % 3);
        _c.restore();
      }
    }
  }

  // ---------------- Lo que pasa a la altura del juego

  void _capaVuelo(Mundo m) {
    final x0 = camX - 60, x1 = camX + _w + 60;
    bool ve(double x, double w) => x + w > x0 && x < x1;
    _tierra(m, x0, x1);
    // Árboles grandes de la selva (los de los monos y las serpientes).
    for (final x in m.arboles) {
      if (!ve(x - 252 * escalaSelva, 520 * escalaSelva)) continue;
      _c.save();
      _c.translate(x, 0);
      _c.scale(escalaSelva);
      _pieza('saman', -252, 0, 1);
      _c.restore();
    }
    for (final p in m.postes) {
      if (ve(p.x - 400, 800)) _incendio(m, p);
    }
    for (final o in m.nivel.obstaculos) {
      if (ve(o.x - o.w, o.w * 3)) _obstaculo(o);
    }
    for (final g in m.mangos) {
      if (g.tomado || !ve(g.x, 10)) continue;
      _mango(g.x, g.y + sin(_t * 3 + g.x) * 4, g.dorado);
    }
    for (final i in m.iguanas) {
      if (ve(i.x - 400, 800)) _iguana(m, i);
    }
    _mira(m);
    _fantasma(m);
    _rival(m);
    if (!(m.invul > 0 && m.muerto < 0 && (_t * 12).floor().isEven)) _conSuper(m, () => _avion(m));
    _kody(m);
    for (final p in m.proyectiles) {
      _proyectil(m, p);
    }
    for (final p in m.particulas) {
      final a = (p.vida / p.total).clamp(0.0, 1.0), k = Color(p.color);
      _c.drawCircle(Offset(p.x, p.y), p.r * (.4 + a * .6), Paint()..color = k.withValues(alpha: k.a * a));
    }
    _avisoIncendios(m);
  }

  /// El suelo visto desde el aire: pista, mar, sabana, bosque, laguna, ríos y lo quemado.
  void _tierra(Mundo m, double x0, double x1) {
    // Bosque y selva se funden con lo que tienen al lado; lo demás se alarga por debajo para no dejar huecos.
    const borde = 190.0;
    bool verde(String t) => t == 'bosque' || t == 'selva';
    final tramos = <(double, double, String)>[];
    var a = -600.0;
    for (final (b, tipo) in m.nivel.suelos) {
      final fin = min(b, m.nivel.largo + 1500);
      if (fin > x0 - borde && a < x1 + borde) tramos.add((a, fin, tipo));
      a = b;
      if (a > x1 + borde) break;
    }
    for (final (i, (a, b, tipo)) in tramos.indexed) {
      if (verde(tipo)) continue;
      final antes = i > 0 && verde(tramos[i - 1].$3), despues = i < tramos.length - 1 && verde(tramos[i + 1].$3);
      final l = max(antes ? a - borde : a, x0), r = min(despues ? b + borde : b, x1);
      if (l >= r) continue;
      _c.save();
      _c.clipRect(Rect.fromLTRB(l, -260, r, 200));
      _tramo(tipo, l, r, a, b);
      _c.restore();
    }
    for (final (i, (a, b, tipo)) in tramos.indexed) {
      if (!verde(tipo)) continue;
      final antes = i > 0 && !verde(tramos[i - 1].$3), despues = i < tramos.length - 1 && !verde(tramos[i + 1].$3);
      final l = max(antes ? a - borde : a, x0), r = min(despues ? b + borde : b, x1);
      if (l >= r) continue;
      final caja = Rect.fromLTRB(l, -260, r, 200);
      _c.saveLayer(caja, Paint());
      _c.clipRect(caja);
      _tramo(tipo, l, r, a, b);
      // Bruma clara arriba: las copas lejanas toman el color del aire, como el fondo.
      _c.drawRect(caja, Paint()
        ..blendMode = BlendMode.srcATop
        ..shader = Gradient.linear(const Offset(0, -190), const Offset(0, -30), const [Color(0x66d6e6e4), Color(0x00d6e6e4)]));
      // Los bordes se desvanecen sobre la sabana, el agua o lo quemado.
      for (final (e, d, hay) in [(a, 1.0, antes), (b, -1.0, despues)]) {
        if (!hay) continue;
        _c.drawRect(
          Rect.fromLTRB(min(e - borde * d, e + 60 * d), -260, max(e - borde * d, e + 60 * d), 200),
          Paint()
            ..blendMode = BlendMode.dstOut
            ..shader = Gradient.linear(Offset(e - borde * d, 0), Offset(e + 60 * d, 0), const [Color(0xff000000), Color(0x00000000)]),
        );
      }
      _c.restore();
    }
  }

  void _tramo(String tipo, double x0, double x1, double a, double b) {
    void fondo(List<Color> k, [double y = 0]) =>
        _c.drawRect(Rect.fromLTRB(x0, y, x1, 200), Paint()..shader = Gradient.linear(Offset(0, y), const Offset(0, 150), k, k.length == 3 ? const [0, .5, 1] : null));
    void agua(List<Color> k, Color brillo) {
      fondo(k, -4);
      for (var i = (x0 / 70).floor(); i < x1 / 70; i++) {
        final x = i * 70.0 + (_t * 20 + i * 31) % 70, y = 6.0 + i * 37 % 90;
        _c.drawLine(Offset(x, y), Offset(x + 26 + y * .2, y), Paint()
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = brillo.withValues(alpha: brillo.a * (1 - y / 120)));
      }
      final o = Path()..moveTo(x0, 4);
      for (var x = (x0 / 12).floor() * 12.0; x <= x1 + 12; x += 12) {
        o.lineTo(x, -3 + sin(x * .05 + _t * 2.2) * 2);
      }
      _c.drawPath(o, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = brillo);
    }

    void tejas(String n, Rect r, void Function(Canvas, int) dibujo, {int variantes = 3}) {
      for (var x = (x0 / r.width).floor() * r.width; x < x1; x += r.width) {
        final k = (x / r.width).round() % variantes;
        _pegar(_sprite('$n$k', r, 1, (c) => dibujo(c, k)), r.shift(Offset(x, 0)));
      }
    }

    switch (tipo) {
      case 'pista':
        fondo(const [Color(0xff6a9a44), Color(0xff2c4a24)], 24);
        _c.drawRect(Rect.fromLTRB(x0, -2, x1, 26), Paint()..shader = Gradient.linear(const Offset(0, -2), const Offset(0, 26), const [Color(0xff4a4e56), Color(0xff2c3038)]));
        for (final y in [0.0, 23.0]) {
          _c.drawLine(Offset(x0, y), Offset(x1, y), Paint()
            ..strokeWidth = 2
            ..color = const Color(0xffe8e8e8));
        }
        for (var x = (x0 / 120).floor() * 120.0; x < x1; x += 120) {
          _c.drawRect(Rect.fromLTWH(x, 10.5, 64, 3), Paint()..color = const Color(0xfff0f0f0));
          _c.drawCircle(Offset(x + 30, -4), 3, Paint()..color = (x ~/ 120).isEven ? const Color(0xffffffff) : const Color(0xffffb030));
        }
      case 'mar':
        agua(const [Color(0xff3aa0dc), Color(0xff1060a8), Color(0xff0a3870)], const Color(0xccffffff));
        // Playa a los dos lados.
        for (final (e, d) in [(a, 1.0), (b, -1.0)]) {
          _c.drawRect(Rect.fromLTRB(min(e, e + 110 * d), -4, max(e, e + 110 * d), 200), Paint()..color = const Color(0xffe8d4a0));
          _c.drawRect(Rect.fromLTRB(min(e + 110 * d, e + 140 * d), -4, max(e + 110 * d, e + 140 * d), 200), Paint()..color = const Color(0x99ffffff));
        }
      case 'laguna':
        agua(const [Color(0xffc8886c), Color(0xff8a4a34), Color(0xff4a2418)], const Color(0x99ffe8e0));
      case 'rio':
        // Agua color té que refleja el cielo, con la sombra de la selva en las orillas.
        agua(const [Color(0xffb4c4c0), Color(0xff7c7454), Color(0xff3a3020)], const Color(0x88f0f8f4));
        for (final (e, d) in [(a, 1.0), (b, -1.0)]) {
          _c.drawRect(Rect.fromLTRB(min(e, e + 50 * d), -10, max(e, e + 50 * d), 200),
              Paint()..shader = Gradient.linear(Offset(e, 0), Offset(e + 50 * d, 0), const [Color(0xaa142812), Color(0x00142812)]));
        }
      case 'sabana':
        fondo(const [Color(0xffb8b050), Color(0xff8a8a38), Color(0xff4a5224)], -2);
        tejas('paja', const Rect.fromLTRB(0, -40, 400, 40), (c, k) {
          final q = Pincel(c, 1, 60 + k);
          for (var i = 0; i < 70; i++) {
            final x = q.r.nextDouble() * 400, y = q.r.nextDouble() * 30;
            for (var j = -2; j <= 2; j++) {
              c.drawLine(Offset(x, y + 4), Offset(x + j * 3, y - 8 - q.r.nextDouble() * 6), Paint()
                ..strokeWidth = 1.4
                ..color = q.r.nextBool() ? const Color(0xffd8d070) : const Color(0xff7a7a30));
            }
          }
          if (k == 1) moriche(q, 200, 70, .5);
        });
      case 'bosque' || 'selva':
        final selva = tipo == 'selva';
        fondo(selva ? const [Color(0xff1f3c1c), Color(0xff0c180c)] : const [Color(0xff2c4c24), Color(0xff101c0c)], 10);
        tejas(selva ? 'selva' : 'dosel', const Rect.fromLTRB(0, -170, 400, 180), (c, k) => dibujarDosel(Pincel(c, 1, 3 + k * 7 + (selva ? 50 : 0)), 400, selva: selva));
      case 'quemado':
        fondo(const [Color(0xff5a4434), Color(0xff2c2018), Color(0xff140c08)], -2);
        tejas('cenizas', const Rect.fromLTRB(0, -160, 400, 40), (c, k) {
          final q = Pincel(c, 1, 80 + k);
          for (var i = 0; i < 160; i++) {
            c.drawOval(Rect.fromCenter(center: Offset(q.r.nextDouble() * 400, q.r.nextDouble() * 30), width: 6 + q.r.nextDouble() * 10, height: 3), Paint()..color = q.r.nextBool() ? const Color(0x55100806) : const Color(0x44c8b8a0));
          }
          for (var j = 0; j < 3; j++) {
            c.save();
            c.translate(50 + j * 130 + q.r.nextDouble() * 40, 6 + q.r.nextDouble() * 14);
            j == k ? dibujarSeco(q, 120 + q.r.nextDouble() * 30) : (j + k).isEven ? dibujarTocon(q) : dibujarTronco(q);
            c.restore();
          }
        });
    }
  }

  // ---------------- Incendios

  /// Árboles que arden con su columna de humo; ya apagados quedan negros, con vapor, retoños y arcoíris.
  void _incendio(Mundo m, Poste p) {
    final f = p.listo ? 0.0 : 1 - p.progreso * .55;
    const b = Rect.fromLTRB(-90, -180, 90, 12);
    for (final (k, dx) in const [(0, -96.0), (1, 4.0), (2, 100.0)]) {
      final x = p.x + dx;
      final im = _sprite(p.listo ? 'carbon$k' : 'arde$k', b, 1.2, (c) => dibujarArbolIncendio(Pincel(c, 1, 11 + k), p.listo ? 1 : .45, variante: k));
      _pegar(im, b.shift(Offset(x, 0)));
      if (p.listo) {
        // Retoños verdes que salen después de apagado.
        final r = (p.apagado / 3).clamp(0.0, 1.0);
        for (var j = 0; j < 3; j++) {
          Pincel(_c, 1).bola(x - 30 + j * 30, -6 - 6 * r, 7 * r, 5 * r, 0x5cb040);
        }
      }
    }
    if (!p.listo) {
      _brillo(p.x, -90, 300, Color.fromRGBO(255, 120, 30, .45 * f));
      for (final (k, dx) in const [(0, -96.0), (1, 4.0), (2, 100.0)]) {
        _c.save();
        _c.translate(p.x + dx, -6);
        dibujarLlamas(_c, 128, altoLlamas * 1.25, _t, f, semilla: k + p.x.round());
        _c.restore();
      }
      _humo(p.x, -150, f, oscuro: true);
    } else if (p.apagado < 6) {
      _humo(p.x, -130, 1 - p.apagado / 6, oscuro: false);
    }
    if (p.listo && p.apagado < 8) {
      // Arcoíris después de apagar el fuego.
      final a = sin(pi * (p.apagado / 8)).clamp(0.0, 1.0) * .45;
      for (final (k, col) in const [(0, 0xffff4040), (1, 0xffffa030), (2, 0xffffe040), (3, 0xff50d050), (4, 0xff40a0ff), (5, 0xff8050e0)]) {
        _c.drawArc(Rect.fromCircle(center: Offset(p.x, -30), radius: 250.0 - k * 9), pi * 1.08, pi * .84, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..color = Color(col).withValues(alpha: a));
      }
    }
  }

  /// Columna de humo (negro si arde, blanco si es vapor) que sube y se la lleva el viento.
  void _humo(double x, double y0, double f, {required bool oscuro}) {
    if (f <= 0) return;
    for (var k = 0; k < 11; k++) {
      final u = (_t * (oscuro ? .09 : .16) + k / 11 + x * .0007) % 1;
      final o = Offset(x + sin(u * 4 + k) * 22 - u * u * 190, y0 - u * (oscuro ? 560 : 300));
      final r = (oscuro ? 46 : 34) + u * (oscuro ? 130 : 80);
      final k1 = oscuro ? Color.lerp(const Color(0xff2c2826), const Color(0xff8a8682), u)! : const Color(0xfff4f8fa);
      _mancha(Rect.fromCircle(center: o, radius: r), k1.withValues(alpha: f * (oscuro ? .8 : .5) * (1 - u) * min(1, u * 8)), mezcla: BlendMode.srcOver);
    }
  }

  /// Dónde caería el agua si se suelta ahora: puntos de la caída y un aro, verde si hay fuego debajo.
  void _mira(Mundo m) {
    if (m.despegue >= 0 || m.muerto >= 0 || m.gano || m.enJefe) return;
    if (!m.postes.any((p) => !p.listo && (p.x - m.x).abs() < 750)) return;
    final f = m.incendioDebajo;
    final (xc, t) = m.caeAgua;
    final k = f != null ? const Color(0xff70f090) : const Color(0x88ffffff);
    final x0 = m.x - m.dir * 30, y0 = m.y - 8;
    for (var i = 1; i <= 8; i++) {
      final s = t * i / 8, x = x0 + (xc - x0) * i / 8, y = y0 + 120 * s + gravedadAgua * s * s / 2;
      _c.drawCircle(Offset(x, y), 2.6, Paint()..color = k.withValues(alpha: k.a * .8));
    }
    final o = Offset(xc, -copaIncendio);
    _c.drawOval(Rect.fromCenter(center: o, width: 70, height: 22), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = k);
    if (f != null) _brillo(o.dx, o.dy, 40, const Color(0x6670f090));
  }

  /// Flecha sobre cada incendio cercano y el aro de cuánto falta para apagarlo.
  void _avisoIncendios(Mundo m) {
    for (final p in m.postes) {
      if (p.listo || (p.x - m.x).abs() > 1100) continue;
      texto(_c, '▼', Offset(p.x, -440 + sin(_t * 6) * 7), 34, al: TextAlign.center, ancho: 80, color: const Color(0xffff7030));
      if (p.progreso <= 0) continue;
      final r = Rect.fromCircle(center: Offset(p.x, -380), radius: 30);
      for (final (a, k) in [(2 * pi, const Color(0x99000000)), (2 * pi * p.progreso, const Color(0xff58c8ff))]) {
        _c.drawArc(r, -pi / 2, a, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..color = k);
      }
    }
  }

  // ---------------- Obstáculos

  void _obstaculo(Obstaculo o) {
    final cx = o.x + o.w / 2;
    switch (o.tipo) {
      case 'nube':
        final h = o.abajo - o.arriba, b = Rect.fromLTRB(-o.w * .8, -h * .8, o.w * .8, h * .8);
        final rayo = (_t + o.x * .013) % 3.2 < .14;
        _pegar(_sprite('tormenta${o.x}$rayo', b, 1, (c) => dibujarTormenta(c, o.w, h, semilla: o.x.round(), rayo: rayo ? 1 : 0)), b.shift(Offset(cx, (o.arriba + o.abajo) / 2)));
        // Lluvia que cae de la nube.
        for (var k = 0; k < 14; k++) {
          final u = (_t * 1.6 + k * .37) % 1, x = o.x + 20 + (k * 53 % (o.w - 40)), y = o.abajo - 10 + u * 120;
          _c.drawLine(Offset(x, y), Offset(x - 4, y + 16), Paint()
            ..strokeWidth = 1.6
            ..color = Color.fromRGBO(200, 220, 240, .6 * (1 - u)));
        }
      case 'seco':
        final h = -o.arriba, b = Rect.fromLTRB(-90, -h - 30, 90, 10);
        _pegar(_sprite('seco${o.x}', b, 1, (c) => dibujarSeco(Pincel(c, 1, o.x.round()), h)), b.shift(Offset(cx, 0)));
      default:
        final h = -o.arriba, b = Rect.fromLTRB(-o.w, -h - 24, o.w, 10);
        _pegar(_sprite('aguja${o.x}', b, 1.2, (c) => dibujarAguja(Pincel(c, 1, o.x.round()), o.w, h)), b.shift(Offset(cx, 0)));
    }
  }

  // ---------------- La avioneta y el águila

  void _avion(Mundo m) {
    _c.save();
    _c.translate(m.x, m.y);
    _c.scale(m.dir.toDouble(), 1);
    // Se inclina al subir o bajar; al caer, da vueltas.
    _c.translate(0, -36);
    _c.rotate(m.muerto >= 0 ? m.muerto * 5 : (m.vy / veloSube).clamp(-1.0, 1.0) * .2);
    _c.translate(0, 36);
    if (m.muerto >= 0) _brillo(-60, -40, 50, const Color(0x66403020));
    dibujarAvion(
      Pincel(_c, 1),
      t: _t,
      fogonazo: m.fogonazo,
      golpe: m.invul > 1.2 ? 1 : 0,
      pasajero: m.mascota == null || mascotaVuela(m.mascota)
          ? null
          : () {
              // La mascota va en el puesto de atrás.
              final id = m.mascota!;
              _c.save();
              _c.translate(-56, id == 'tsunami' ? -34 : -40);
              _c.scale(.62);
              _estampaMascota(id, 1, 0, 0, m.petAccion);
              _c.restore();
            },
      piloto: () {
        final a = atuendo, gorro = a.cabeza;
        a.cabeza = 'piloto'; // Con el casco no se ve el sombrero.
        _c.save();
        _c.translate(-15.7, -8.6);
        _c.scale(.62);
        dibujarHeroe(Pincel(_c, 1), fase: 0, correr: 0, suelo: true, vy: 0, apunta: .3, t: _t, atuendo: a);
        dibujarCascoPiloto(Pincel(_c, 1), bufanda: a.bufanda ?? 0xe8343a, t: _t);
        _c.restore();
        a.cabeza = gorro;
      },
    );
    // Burbujas redondas que cubren toda la avioneta.
    if (m.escudo) _burbuja(const Offset(-10, -42), 122, const Color(0xff58c8ff), _parpadeo(m.escudoT));
    if (m.burbuja > 0) _burbuja(const Offset(-10, -42), 130, const Color(0xff4cff7a), _parpadeo(m.burbuja));
    _c.restore();
  }

  void _aguila(Mundo m, Iguana i) {
    final viva = i.viva;
    if (viva && i.estado == 'picada' && i.reloj < .9) {
      // Línea roja: por ahí se va a lanzar.
      final a = Offset(i.x, i.y - 120), d = Offset(i.metaX, i.metaY) - a, u = d / max(1, d.distance);
      for (var k = 0; k < 14; k++) {
        final o = a + u * (40.0 + k * 60);
        _c.drawLine(o, o + u * 32, Paint()
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..color = Color.fromRGBO(240, 40, 30, .35 + .35 * sin(_t * 20).abs()));
      }
      _alerta(i.x, i.y - 300, 46);
    }
    if (viva && (i.estado == 'lluvia' || i.estado == 'fuego' && i.reloj < .4)) _alerta(i.x, i.y - 300, 40);
    _c.save();
    _c.translate(i.x, i.y);
    _c.scale(1.3 * i.dir, 1.3);
    final viento = viva && i.estado == 'tornado' ? (1 - i.reloj / 1.1).clamp(0.0, 1.0) : 0.0;
    final rapido = i.estado == 'tornado' ? 15.0 : i.estado == 'mareada' ? 2.0 : 6.0;
    final aleteo = !viva ? sin(i.t * 3) * .4 : i.estado == 'cae' ? -1.0 : sin(i.t * rapido) * .55;
    if (i.estado == 'cae' && viva) _c.rotate(.5);
    dibujarAguila(
      Pincel(_c, 1),
      t: i.t,
      aleteo: aleteo,
      carga: viva && i.estado == 'fuego' ? i.boca : 0,
      viento: viento,
      golpe: i.golpe,
      furia: viva && i.vida < m.vidaFuriaJefe,
      cansada: viva && i.estado == 'mareada',
    );
    _c.restore();
    if (viento > 0) {
      // Rayas de viento alrededor de las alas.
      for (var k = 0; k < 5; k++) {
        final u = (_t * 2 + k / 5) % 1, y = i.y - 260 + k * 46;
        _c.drawLine(Offset(i.x - 150 + u * 300, y), Offset(i.x - 90 + u * 300, y + 6), Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = Color.fromRGBO(255, 255, 255, .7 * viento * sin(u * pi)));
      }
    }
  }

  void _proyectilVuelo(Proyectil p) {
    switch (p.tipo) {
      case TipoProy.agua:
        // Una descarga como aguacero: muchas gotas que se abren al caer.
        final r = Random(identityHashCode(p));
        final abre = 16 + min(p.t, 1.0) * 80, cola = 30 + min(p.t, 1.0) * 130;
        _mancha(Rect.fromCenter(center: Offset(p.x, p.y - cola * .45), width: abre * 2.6, height: cola * 1.3), const Color(0x4490d0ff), mezcla: BlendMode.srcOver);
        final d = Offset(p.vx, p.vy) / max(1, Offset(p.vx, p.vy).distance) * 13;
        final gota = Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round;
        gota.strokeWidth = 4;
        for (var k = 0; k < 56; k++) {
          final u = r.nextDouble(), o = Offset(p.x + (r.nextDouble() - .5) * abre * 2 * (.4 + .6 * (1 - u)), p.y - u * cola);
          gota.color = Color.fromRGBO(150 + r.nextInt(80), 215 + r.nextInt(40), 255, .9 - u * .5);
          _c.drawLine(o - d, o, gota);
        }
        _c.drawCircle(Offset(p.x, p.y), 9, Paint()..color = const Color(0xccd8f0ff));
      case TipoProy.llama:
        if (p.espera > 0) {
          // Pluma de fuego que va a caer: aviso arriba y una franja roja.
          _c.drawRect(Rect.fromLTRB(p.x - 26, -560, p.x + 26, 0), Paint()..color = Color.fromRGBO(255, 60, 30, .08 + .08 * sin(_t * 18).abs()));
          _alerta(p.x, -500, 44);
          return;
        }
        _brillo(p.x, p.y, 60, p.mia ? const Color(0xaa70d0ff) : const Color(0xaaff8a30));
        _c.save();
        _c.translate(p.x, p.y);
        _c.rotate(atan2(p.vy, p.vx) - pi / 2);
        dibujarLlamaSola(_c, const Offset(0, 14), 34, 58, _t * 3 + p.x);
        _c.restore();
        _c.drawCircle(Offset(p.x, p.y), 11, Paint()..color = const Color(0xfffff2b0));
      default:
        _c.save();
        _c.translate(p.x, p.y);
        dibujarTornado(_c, 180, _t + p.x * .01, mio: p.mia);
        _c.restore();
    }
  }

  // ---------------- Lo de adelante y el marcador

  /// Dentro de la selva: hojas que cuelgan arriba. En todo el vuelo, un viñeteado suave.
  void _frenteVuelo(Mundo m) {
    final selva = ((camX - 17000) / 800).clamp(0.0, 1.0) * (1 - ((camX - m.inicioJefe + 600) / 600).clamp(0.0, 1.0));
    if (selva > 0) {
      final ox = camX * 1.2;
      for (var i = (ox / 520).floor() - 1; i < (ox + _w) / 520 + 1; i++) {
        final x = i * 520.0 + (i * 211 % 160) - ox;
        const b = Rect.fromLTWH(-200, 0, 400, 130);
        final im = _sprite('ramas${i % 3}', b, 1, (c) {
          final q = Pincel(c, 1, 70 + i % 3);
          for (var k = 0; k < 4; k++) {
            final o = Offset(-150 + k * 100 + q.r.nextDouble() * 30, 0), l = 40 + q.r.nextDouble() * 80;
            c.drawPath(
              Path()
                ..moveTo(o.dx, o.dy)
                ..quadraticBezierTo(o.dx + 14, o.dy + l * .6, o.dx + 4, o.dy + l),
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 3
                ..color = const Color(0xff2c4a20),
            );
          }
          q.copa(0, 10, 190, 60, 0x2c5a28, 260);
        });
        _pegar(im, b.shift(Offset(x, -10)), Paint()..color = Color.fromRGBO(255, 255, 255, selva));
      }
    }
    final r = Rect.fromLTWH(-20, -20, _w + 40, altoVista + 40);
    _c.drawRect(r, Paint()..shader = Gradient.radial(r.center, _w * .7, const [Color(0x00000010), Color(0x00000010), Color(0x33000010)], const [0, .65, 1]));
  }

  /// Marcador de incendios: una llama si arde, una gota si ya se apagó.
  void _iconoIncendio(double x, bool apagado) {
    if (apagado) {
      _brillo(x, 34, 24, const Color(0x9958c8ff));
      _c.drawPath(
        Path()
          ..moveTo(x, 20)
          ..quadraticBezierTo(x + 11, 34, x + 8, 40)
          ..quadraticBezierTo(x, 50, x - 8, 40)
          ..quadraticBezierTo(x - 11, 34, x, 20),
        Paint()..color = const Color(0xff58c8ff),
      );
      _c.drawCircle(Offset(x - 3, 38), 2.4, Paint()..color = const Color(0xccffffff));
    } else {
      dibujarLlamaSola(_c, Offset(x, 46), 20, 28, _t * 2 + x);
    }
  }
}
