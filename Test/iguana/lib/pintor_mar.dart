part of 'pintor.dart';

/// Piezas de fondo que solo se ven bajo el agua.
const _piezasBajoAgua = {'arrecife', 'arrecife_b', 'naufragio'};

/// Línea del horizonte del mar, en la pantalla.
const _horizonte = ySuelo - 250;

/// Lo que solo se ve en Margarita: el mar embravecido detrás de los castillos, las murallas,
/// los cañones, la playa y, bajo el agua, los arrecifes, las medusas, los peces y la sirena.
extension PintorMar on Pintor {
  // ------------------------------------------------------------ Cielo y fondo

  void _cieloMar(Mundo m) {
    if (m.buceo) return _aguaHonda(m);
    // Sol tapado por nubes suaves.
    final sx = _w * .74 - camX * .006;
    _brillo(sx, 120, 300, const Color(0x70fff4d0));
    _c.drawCircle(Offset(sx, 120), 40, Paint()..color = const Color(0xccfffbe8));
    for (var n = 0; n < 9; n++) {
      final x = (n * 330 - camX * .04 + _t * 7) % (_w + 800) - 400, y = 60.0 + n * 71 % 200;
      for (var q = 0; q < 5; q++) {
        _mancha(Rect.fromCenter(center: Offset(x + q * 56, y + sin(q * 2.1 + n) * 14), width: 220, height: 90),
            Color.lerp(const Color(0xfff4f6f8), const Color(0xff9aaabb), (n % 3) / 3 * .6 + q % 2 * .1)!.withValues(alpha: .55), mezcla: BlendMode.srcOver);
      }
    }
    // Islas lejanas en el horizonte (Coche y Cubagua) y la costa.
    final islas = Path()..moveTo(-20, _horizonte + 2);
    for (var x = -20.0; x <= _w + 20; x += 16) {
      final u = (x + camX * .03) / 460;
      islas.lineTo(x, _horizonte - max(0, 26 * sin(u) + 16 * sin(u * 2.7 + 1) + 5 * sin(u * 7) - 8));
    }
    islas
      ..lineTo(_w + 20, _horizonte + 2)
      ..close();
    _c.drawPath(islas, Paint()..color = const Color(0xb07a98ac));
    // El mar: oscuro y movido, con espuma en las crestas.
    final r = Rect.fromLTRB(-20, _horizonte, _w + 20, ySuelo + 10);
    _c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xff2a6a98), Color(0xff2a86aa), Color(0xff3aa4b4)], const [0, .5, 1]));
    for (var k = 0; k < 90; k++) {
      final d = (k * 37 % 100) / 100, yy = _horizonte + 4 + d * 240, x = (k * 173.0 - camX * (.05 + d * .3) + _t * (6 + 18 * d)) % (_w + 140) - 70;
      final late = .5 + .5 * sin(_t * 2.4 + k);
      _c.drawLine(Offset(x, yy), Offset(x + 8 + 30 * d, yy - 1), Paint()
        ..strokeWidth = 1 + 2.2 * d
        ..strokeCap = StrokeCap.round
        ..color = Color.fromRGBO(255, 255, 255, .15 + .55 * late * d));
    }
    // Oleaje: lomos de ola que vienen hacia la playa.
    for (var n = 0; n < 4; n++) {
      final u = (_t * .14 + n / 4) % 1, yy = _horizonte + 60 + 170 * u;
      final o = Path()..moveTo(-20, yy);
      for (var x = -20.0; x <= _w + 20; x += 20) {
        o.lineTo(x, yy + sin((x + camX * .45) * .013 + n * 2) * (4 + 8 * u));
      }
      _c.drawPath(o, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 + 6 * u
        ..color = Color.fromRGBO(255, 255, 255, .55 * sin(u * pi)));
    }
    // La costa a lo lejos: una franja de arena y monte bajo donde se asientan el pueblo,
    // la basílica y los castillos. Termina en punta antes del fortín, que queda en su morro.
    final fin = _finTierra;
    if (fin > -40) {
      final ox = camX * _paralaje;
      double lomo(double x) {
        final cae = ((fin - x) / 300).clamp(0.0, 1.0);
        return ySuelo + 8 - (40 + 9 * sin((x + ox) / 130) + 5 * sin((x + ox) / 47 + 1)) * cae * (2 - cae);
      }

      final hasta = min(_w + 20, fin);
      final t = Path()..moveTo(-20, ySuelo + 10);
      for (var x = -20.0; x < hasta; x += 16) {
        t.lineTo(x, lomo(x));
      }
      t
        ..lineTo(hasta, lomo(hasta))
        ..lineTo(hasta, ySuelo + 10)
        ..close();
      _c.drawPath(t, Paint()..shader = Gradient.linear(const Offset(0, ySuelo - 46), const Offset(0, ySuelo + 6), const [Color(0xffeadcb6), Color(0xffcfb688)]));
      // Matas de playa sobre el médano.
      for (var k = ((ox - 60) / 64).floor(); k * 64 < ox + _w + 60; k++) {
        if (k % 4 == 0) continue;
        final x = k * 64.0 + k * 37 % 40 - ox;
        if (x > fin - 220) continue;
        _c.drawOval(Rect.fromCenter(center: Offset(x, lomo(x) + 3), width: 44.0 + k * 13 % 30, height: 15), Paint()..color = k.isEven ? const Color(0xff7f9c62) : const Color(0xff6a8c58));
      }
    }
  }

  /// Hasta dónde llega, en la pantalla, la costa del fondo.
  double get _finTierra => 4590 - camX * _paralaje;

  /// Bajo el agua: azul que se oscurece hacia el fondo, la superficie brillando arriba y rayos de sol.
  void _aguaHonda(Mundo m) {
    final r = Rect.fromLTWH(-20, -20, _w + 40, altoVista + 40);
    _c.drawRect(r, Paint()..shader = Gradient.linear(Offset.zero, const Offset(0, ySuelo), const [Color(0xff6ad0e4), Color(0xff1e86b4), Color(0xff0c4a7c)], const [0, .35, 1]));
    // La superficie vista desde abajo.
    final s = Path()..moveTo(-20, 0);
    for (var x = -20.0; x <= _w + 20; x += 12) {
      s.lineTo(x, 12 + sin((x + camX) * .03 + _t * 2) * 4 + sin((x + camX) * .011 - _t) * 3);
    }
    s
      ..lineTo(_w + 20, 0)
      ..close();
    _c.drawPath(s, Paint()..color = const Color(0xffbff0f8));
    _c.drawRect(Rect.fromLTWH(-20, 0, _w + 40, 6), Paint()..color = const Color(0xffe8fcff));
    // Rayos de sol que entran inclinados y se mueven despacito.
    for (var k = 0; k < 7; k++) {
      final x = (k * 260 - camX * .2 + sin(_t * .4 + k) * 40) % (_w + 400) - 200, w = 50 + k % 3 * 30;
      _c.drawPath(
        Path()..addPolygon([Offset(x, 0), Offset(x + w, 0), Offset(x + w + 260, ySuelo), Offset(x + 160, ySuelo)], true),
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = Gradient.linear(Offset.zero, const Offset(0, ySuelo), [Color.fromRGBO(200, 245, 255, .13 + .05 * sin(_t + k)), const Color(0x00c8f4ff)]),
      );
    }
    // Arrecife lejano en sombra.
    for (final (f, k, alto) in const [(.12, Color(0xff15587e), 150.0), (.25, Color(0xff10486a), 110.0)]) {
      final o = Path()..moveTo(-20, ySuelo + 10);
      for (var x = -20.0; x <= _w + 20; x += 14) {
        final u = (x + camX * f) / 180;
        o.lineTo(x, ySuelo - alto * (.45 + .3 * sin(u) + .15 * sin(u * 2.7 + 1) + .1 * sin(u * 6.3)));
      }
      o
        ..lineTo(_w + 20, ySuelo + 10)
        ..close();
      _c.drawPath(o, Paint()..color = k);
    }
    // Cardúmenes lejanos que pasan.
    for (var n = 0; n < 3; n++) {
      final cx = (n * 640 - _t * (30 + n * 12) - camX * .15) % (_w + 600) - 300, cy = 140.0 + n * 110;
      for (var k = 0; k < 14; k++) {
        final x = cx + (k * 37 % 90) - 45 + sin(_t * 2 + k) * 6, y = cy + (k * 53 % 50) - 25;
        _c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 14, height: 5), Paint()..color = const Color(0x5590c8e0));
      }
    }
  }

  /// Lo que va entre el fondo y el juego: la rompiente al pie de los castillos, o la bruma del agua.
  void _fondoMar(Mundo m) {
    if (m.buceo) {
      _c.drawRect(
        Rect.fromLTWH(-20, 60, _w + 40, ySuelo - 40),
        Paint()..shader = Gradient.linear(const Offset(0, 60), const Offset(0, ySuelo + 20), const [Color(0x001a6a98), Color(0x551a5a88)]),
      );
      return;
    }
    // La rompiente: espuma al pie de las rocas, solo donde hay mar (no delante de la costa).
    final mar = _finTierra - 120;
    if (mar < _w + 40) {
      _c.drawRect(Rect.fromLTRB(max(-20, mar + 60), ySuelo - 30, _w + 40, ySuelo + 10), Paint()..shader = Gradient.linear(const Offset(0, ySuelo - 30), const Offset(0, ySuelo + 6), const [Color(0x0058c8d0), Color(0xcce8fbff)]));
      for (var k = 0; k < 26; k++) {
        final x = (k * 97.0 - camX * .55) % (_w + 200) - 100, sube = .5 + .5 * sin(_t * 1.8 + k * 1.3), a = ((x - mar) / 160).clamp(0.0, 1.0);
        if (a <= 0) continue;
        _mancha(Rect.fromCenter(center: Offset(x, ySuelo - 6 - 16 * sube), width: 110 + 40 * sube, height: 26 + 26 * sube), Color.fromRGBO(255, 255, 255, (.5 + .4 * sube) * a), mezcla: BlendMode.srcOver);
      }
      // Rocío que salta cuando revientan las olas.
      for (var k = 0; k < 6; k++) {
        final u = (_t * .5 + k / 6) % 1, x = (k * 263.0 - camX * .55) % (_w + 200) - 100;
        if (x < mar + 100) continue;
        for (var q = 0; q < 6; q++) {
          _c.drawCircle(Offset(x + (q - 2.5) * 10, ySuelo - 20 - 70 * sin(u * pi) * (.6 + q % 3 * .2)), 2.5 + q % 2, Paint()..color = Color.fromRGBO(255, 255, 255, .7 * (1 - u)));
        }
      }
    }
    // Bruma marina suave entre el fondo y la playa.
    _c.drawRect(
      Rect.fromLTWH(-20, 200, _w + 40, ySuelo - 190),
      Paint()..shader = Gradient.linear(const Offset(0, 200), const Offset(0, ySuelo), const [Color(0x00d8e8f0), Color(0x30d8e8f0)]),
    );
  }

  // ------------------------------------------------------------ Juego

  void _capaMar(Mundo m) {
    final x0 = camX - 60, x1 = camX + _w + 60;
    bool ve(double x, double w) => x + w > x0 && x < x1;
    if (!m.buceo) {
      for (var i = 0; i < 68; i++) {
        final x = 90.0 + i * 257;
        if (i % 3 == 1 && x > m.nivel.palmas.$1 && x < m.nivel.palmas.$2 && ve(x, 400)) _pieza('palma', x, 3, 1);
      }
      for (final p in m.plataformas) {
        if (p.tipo == 'muralla' && ve(p.x - 60, p.w + 120)) _muralla(p);
      }
      for (final (n, x) in m.nivel.carteles) {
        if (ve(x, piezas[n]!.ancho)) _pieza(n, x, 0, 1);
      }
    }
    _suelo(m, x0, x1);
    if (!m.buceo) {
      for (final (k, b) in m.nivel.banderas.indexed) {
        if (ve(b - 60, 160)) _bandera(m, b, k);
      }
      for (final c in m.canones) {
        if (ve(c.c.x - 120, 240)) _canon(m, c);
      }
    } else {
      for (var k = (x0 / 520).floor(); k < x1 / 520; k++) {
        final x = k * 520.0 + (k * 211 % 160);
        if (x < m.nivel.fondoMar - 400) continue;
        final b = const Rect.fromLTWH(-110, -180, 220, 200);
        _pegar(_sprite('coralito${k % 6}', b, 1.2, (c) => dibujarCoralito(Pincel(c, 1, k % 6), k % 6)), b.shift(Offset(x, 6)));
      }
      _basura(m);
      for (final (k, p) in m.postes.indexed) {
        if (ve(p.x - 600, 1200)) _pezAtrapado(m, p, k);
      }
    }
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
    if (!(m.invul > 0 && m.muerto < 0 && m.zambullida < 0 && (_t * 12).floor().isEven)) _conSuper(m, () => _heroe(m));
    if (!m.buceo) _olaDelante(m, x0, x1);
    for (final p in m.proyectiles) {
      _proyectil(m, p);
    }
    for (final p in m.particulas) {
      final a = (p.vida / p.total).clamp(0.0, 1.0), k = Color(p.color);
      _c.drawCircle(Offset(p.x, p.y), p.r * (.4 + a * .6), Paint()..color = k.withValues(alpha: k.a * a));
    }
    if (m.buceo) {
      _burbujas(m, x0, x1);
      _avisoPeces(m);
      _hechizoSirena(m);
    }
  }

  /// Muralla del castillo: el adarve es la plataforma; el frente baja hasta la arena.
  void _muralla(Plataforma p) {
    final h = -p.y;
    final b = Rect.fromLTWH(-30, -110, p.w + 60, h + 120);
    _pegar(_sprite('muralla${p.w.round()}x${h.round()}', b, 1.2, (c) {
      final q = Pincel(c, 1, p.w.round());
      dibujarMuralla(q, p.w, h);
      c.save();
      c.translate(0, -34);
      dibujarGarita(q);
      c.translate(p.w, 0);
      dibujarGarita(q);
      c.restore();
    }), b.shift(Offset(p.x, p.y)));
  }

  void _canon(Mundo m, Canion c) {
    final mecha = c.mecha ? (1 - c.reloj / mechaCanon).clamp(0.0, 1.0) : 0.0;
    _c.save();
    _c.translate(c.c.x, c.c.y);
    _c.scale(c.c.dir * escCanon, escCanon);
    dibujarCanon(Pincel(_c, 1), mecha: mecha, fuego: c.fuego, t: _t);
    _c.restore();
    if (mecha > 0 && (m.x - c.c.x).abs() < alcanceCanon) _alerta(c.c.x - c.c.dir * 30, c.c.y - 150, 42);
  }

  /// Bandera de control: a media asta hasta que se alcanza; luego sube.
  void _bandera(Mundo m, double x, int k) {
    final alcanzada = m.puntoX >= x;
    final p = Pincel(_c, 1);
    p.caja(x - 12, -10, 24, 10, 0x9a8c74, vert: true, rad: 3);
    p.linea(Offset(x, -8), Offset(x, -190), 4, p.tono(0xe0dcd4));
    p.bola(x, -193, 5, 5, 0xe8c040);
    final y = alcanzada ? -186.0 : -110.0;
    ondearBandera(p, x + 2, y, 78, 50, _t + k);
    if (alcanzada) _brillo(x + 40, y + 25, 60, const Color(0x55fff0a0));
  }

  /// Fondo de arena en la orilla: plano en la playa y, ya dentro del mar, bajando cada vez más.
  double _lechoOrilla(double x, double a) => x < a - 20 ? 0 : min(190.0, 60 * pow((x - a + 20) / 150, 2).toDouble());

  /// La orilla: arena mojada, la espuma que sube y baja, y el mar que se va haciendo hondo
  /// sobre la arena que baja. Tapa al jugador cuando entra.
  void _olaDelante(Mundo m, double x0, double x1) {
    final a = m.nivel.orilla!;
    if (x1 < a - 600) return;
    final sube = sin(_t * 1.3), punta = a - 190 - 70 * sube;
    double sup(double x) {
      final entra = ((x - punta) / 190).clamp(0.0, 1.0);
      return 3 - 17 * entra + sin(x * .04 + _t * 2.6) * 4 * entra;
    }

    // Arena mojada: se oscurece poco a poco hacia el agua.
    _c.drawRect(Rect.fromLTRB(a - 560, 0, x1 + 40, 180), Paint()..shader = Gradient.linear(Offset(a - 560, 0), Offset(a - 80, 0), const [Color(0x00705030), Color(0x70705030)]));
    // Brillo de la arena recién mojada, por donde acaba de pasar la ola.
    _c.drawRect(Rect.fromLTRB(a - 330, 0, a - 20, 5), Paint()..shader = Gradient.linear(Offset(a - 330, 0), Offset(a - 20, 0), const [Color(0x00d8f4ff), Color(0x66d8f4ff)]));
    // El mar: una lámina fina sobre la arena y, más adentro, toda el agua hasta el fondo que baja.
    final agua = Path()..moveTo(punta, 4);
    for (var x = punta; x <= x1 + 20; x += 12) {
      agua.lineTo(x, sup(x));
    }
    agua.lineTo(x1 + 20, _lechoOrilla(x1 + 20, a));
    for (var x = x1 + 20; x >= a - 20; x -= 20) {
      agua.lineTo(x, _lechoOrilla(x, a));
    }
    agua
      ..lineTo(punta, 5)
      ..close();
    _c.drawPath(agua, Paint()..shader = Gradient.linear(const Offset(0, -16), const Offset(0, 180), const [Color(0xa070d4e4), Color(0xd83a9cc0), Color(0xf2125a8a)], const [0, .3, 1]));
    // El fondo de arena que baja, visto a través del agua.
    final lecho = Path()..moveTo(a - 20, 0);
    for (var x = a - 20; x <= min(x1 + 20, a + 260); x += 10) {
      lecho.lineTo(x, _lechoOrilla(x, a));
    }
    _c.drawPath(lecho, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x66f4e4b8));
    // Reflejos de luz dentro del agua.
    for (var k = 0; k < 14; k++) {
      final x = a + 30 + k * 97.0 + sin(_t * .9 + k) * 20, y = 14.0 + k * 37 % 120;
      if (x > x1 + 20 || y > _lechoOrilla(x, a) - 8) continue;
      _c.drawLine(Offset(x, y), Offset(x + 34, y + sin(_t * 2 + k) * 2), Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = Color.fromRGBO(210, 245, 255, .22 + .1 * sin(_t * 1.7 + k)));
    }
    // La superficie: una línea clara y la espuma de las olitas.
    final cresta = Path()..moveTo(punta, sup(punta));
    for (var x = punta; x <= x1 + 20; x += 12) {
      cresta.lineTo(x, sup(x));
    }
    _c.drawPath(cresta, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xaaeafcff));
    for (var x = a - 60; x < x1; x += 34) {
      _c.drawOval(Rect.fromCenter(center: Offset(x + sin(_t * 2 + x) * 8, sup(x) + 1), width: 40, height: 8), Paint()..color = const Color(0xbbffffff));
    }
    // La espuma de la ola que sube por la arena y se retira: borde festoneado y burbujas que quedan.
    final borde = Path()..moveTo(punta + 150, 2);
    for (var k = 0; k <= 12; k++) {
      final u = k / 12, x = punta + 150 - 150 * u;
      borde.quadraticBezierTo(x + 9, -3 - 5 * (1 - u), x, 2.5 + (k.isEven ? 1.5 : 0));
    }
    _c.drawPath(borde, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = Color.fromRGBO(255, 255, 255, .7 + .25 * sube));
    for (var k = 0; k < 16; k++) {
      final x = a - 250 + k * 13.0 + sin(k * 3.1) * 5;
      if (x > punta) continue;
      _c.drawCircle(Offset(x, 5 + k % 3 * 2.0), 1.6 + k % 2, Paint()..color = Color.fromRGBO(255, 255, 255, .5 * (.5 - .5 * sube)));
    }
  }

  /// Basura que flota: va desapareciendo a medida que se liberan los peces.
  void _basura(Mundo m) {
    final queda = m.gano ? 0 : (14 * (1 - m.listos / m.postes.length)).round();
    for (var k = 0; k < queda; k++) {
      final x = (k * 313.0 - camX * .1 + sin(_t * .3 + k) * 60) % (_w + 300) - 150 + camX, y = -120.0 - k * 47 % 380 + sin(_t * .8 + k) * 12;
      final p = Pincel(_c, 1);
      _c.save();
      _c.translate(x, y);
      _c.rotate(sin(_t * .6 + k) * .5);
      if (k % 3 == 0) {
        // Botella.
        p.caja(-14, -5, 28, 10, 0x8ad0b0, rad: 5);
        p.caja(14, -3, 7, 6, 0x3a7a5a);
      } else if (k % 3 == 1) {
        // Bolsa.
        _c.drawPath(
          Path()
            ..moveTo(-14, -16)
            ..quadraticBezierTo(0, -22, 14, -16)
            ..quadraticBezierTo(20, 10, 6, 18)
            ..quadraticBezierTo(-10, 20, -16, 10)
            ..close(),
          Paint()..color = const Color(0x88f0f4f8),
        );
      } else {
        // Anillos de latas.
        for (var q = 0; q < 3; q++) {
          _c.drawOval(Rect.fromCenter(center: Offset(-14 + q * 14.0, 0), width: 13, height: 10), Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..color = const Color(0xaae8f0f4));
        }
      }
      _c.restore();
    }
  }

  /// Pez atado con plástico a un peso del fondo; al liberarlo se va nadando feliz.
  void _pezAtrapado(Mundo m, Poste p, int k) {
    final y = m.yPoste(p);
    final sale = p.listo ? p.apagado : 0.0;
    if (sale > 6) return;
    final d = k.isEven ? 1.0 : -1.0;
    final x = p.x + d * sale * 190, yy = y - sale * 30 + sin(_t * (p.listo ? 6 : 2.4) + k) * (p.listo ? 14 : 6);
    if (!p.listo) {
      // El hilo de pescar y el caucho viejo en el fondo.
      _c.drawLine(Offset(x + 30, yy + 104), Offset(p.x + 14, -18), Paint()
        ..strokeWidth = 1.6
        ..color = const Color(0xaaf0f0f0));
      final q = Pincel(_c, 1);
      _c.drawOval(Rect.fromCenter(center: Offset(p.x + 14, -12), width: 64, height: 26), Paint()..color = const Color(0xff1e1e22));
      _c.drawOval(Rect.fromCenter(center: Offset(p.x + 14, -14), width: 30, height: 9), Paint()..color = const Color(0xff4a5a5a));
      q.caja(p.x - 30, -16, 14, 16, 0x8ad0b0, rad: 4);
      if (p.progreso > 0) _brillo(x, yy, 70 * p.progreso, const Color(0x88c8f4ff));
    } else {
      // Corazones de alegría.
      for (var q = 0; q < 2; q++) {
        final u = (_t * .6 + q / 2) % 1, hx = x + (q - .5) * 30, hy = yy - 40 - 60 * u;
        _c.drawPath(
          Path()
            ..moveTo(hx, hy + 9)
            ..cubicTo(hx - 14, hy - 1, hx - 6, hy - 10, hx, hy - 3)
            ..cubicTo(hx + 6, hy - 10, hx + 14, hy - 1, hx, hy + 9),
          Paint()..color = const Color(0xffff6fa8).withValues(alpha: (1 - u) * (1 - sale / 6)),
        );
      }
    }
    _c.save();
    _c.translate(x, yy);
    _c.scale(p.listo ? d * 1.3 : -1.3, 1.3);
    dibujarPezAtrapado(Pincel(_c, 1), t: _t + k, libre: p.listo, especie: k);
    _c.restore();
  }

  /// Flecha sobre el pez que falta y el aro que se llena al liberarlo.
  void _avisoPeces(Mundo m) {
    for (final p in m.postes) {
      if (p.listo || (p.x - m.x).abs() > 900 || m.enJefe) continue;
      final y = m.yPoste(p);
      texto(_c, '▼', Offset(p.x, y - 84 + sin(_t * 6) * 7), 32, al: TextAlign.center, ancho: 80, color: const Color(0xffffe060));
      if (p.progreso <= 0) continue;
      final r = Rect.fromCircle(center: Offset(p.x, y), radius: 54);
      for (final (a, k) in [(2 * pi, const Color(0x66000000)), (2 * pi * p.progreso, const Color(0xffc8f4ff))]) {
        _c.drawArc(r, -pi / 2, a, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round
          ..color = k);
      }
    }
  }

  /// Burbujas: las del buzo y las que suben del arrecife.
  void _burbujas(Mundo m, double x0, double x1) {
    final q = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xaae8fcff);
    if (m.muerto < 0) {
      for (var k = 0; k < 4; k++) {
        final u = (_t * .9 + k / 4) % 1;
        _c.drawCircle(Offset(m.x + m.dir * 6 + sin(_t * 5 + k) * 5, m.y - 70 - u * 140), 3 + k % 2 * 2 + u * 2, q);
      }
    }
    for (var k = (x0 / 300).floor(); k < x1 / 300; k++) {
      final u = (_t * .25 + (k * .37) % 1) % 1;
      _c.drawCircle(Offset(k * 300.0 + sin(_t + k) * 10, -u * 600), 2 + k % 3 * 1.5, q..color = Color.fromRGBO(232, 252, 255, .6 * (1 - u)));
    }
  }

  /// El hechizo de la sirena: ondas rosadas que arrastran al buzo.
  void _hechizoSirena(Mundo m) {
    final j = m.jefe;
    if (j == null || !m.enJefe || !j.viva || j.estado != 'hechizo') return;
    for (var k = 0; k < 4; k++) {
      final u = (_t * 1.2 + k / 4) % 1, o = Offset.lerp(Offset(m.x, m.y - altoNado / 2), Offset(j.x, j.y - 70), u)!;
      _c.drawCircle(o, 16 + 26 * (1 - u), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Color.fromRGBO(255, 140, 210, .7 * (1 - u)));
    }
  }

  // ------------------------------------------------------------ Personajes

  /// El buzo nadando de lado, con la cabeza hacia donde va.
  void _buzo(Mundo m) {
    final incl = (m.vy / veloBucea).clamp(-1.0, 1.0) * .35;
    final giro = 1.35 + incl;
    _c.save();
    _c.translate(m.x, m.y - altoNado / 2);
    _c.scale(m.dir.toDouble(), 1);
    if (m.muerto >= 0) _c.rotate(-m.giroMuerte * .6);
    _c.save();
    _c.rotate(giro);
    _c.translate(0, 62);
    dibujarHeroe(
      Pincel(_c, 1),
      fase: m.fase,
      correr: .7,
      suelo: true,
      vy: 0,
      apunta: m.apunta - giro,
      t: _t,
      fogonazo: m.fogonazo,
      atuendo: atuendo,
      buceo: m.margarita,
    );
    _c.restore();
    _c.restore();
    if (m.escudo || m.burbuja > 0) {
      _c.save();
      _c.translate(m.x, m.y + 2);
      _escudo(m);
      _c.restore();
    }
  }

  void _sardinaMar(Iguana i) {
    if (i.estado == 'avisa' && i.viva) _alerta(i.x, i.y - 50, 30);
    _c.save();
    _c.translate(i.x, i.y - 15);
    if (!i.viva) {
      _c.rotate(i.caida * 9);
    } else if (i.estado == 'carga') {
      _c.scale(i.vx >= 0 ? 1 : -1, 1);
      _c.rotate(atan2(i.vy, i.vx.abs() + 1));
    } else {
      _c.scale(i.dir.toDouble(), 1);
    }
    _c.scale(1.3);
    dibujarSardina(Pincel(_c, 1), i.t * (i.estado == 'carga' ? 2.5 : 1));
    _c.restore();
    if (i.estado == 'carga' && i.viva) {
      // Estela de burbujas.
      for (var k = 1; k < 4; k++) {
        _c.drawCircle(Offset(i.x - i.vx * .03 * k, i.y - 15 - i.vy * .03 * k), 4.0 - k, Paint()..color = const Color(0x99e8fcff));
      }
    }
  }

  void _medusa(Iguana i) {
    final carga = i.estado == 'carga' ? i.boca : 0.0, descarga = i.estado == 'descarga';
    if (descarga && i.viva) {
      // La descarga: un anillo de rayos alrededor.
      final r = Random((_t * 30).floor());
      for (var k = 0; k < 14; k++) {
        final a = k * pi / 7 + r.nextDouble() * .2;
        var o = Offset(i.x, i.y - 48);
        final rayo = Path()..moveTo(o.dx, o.dy);
        for (var q = 1; q <= 5; q++) {
          o = Offset(i.x, i.y - 48) + Offset(cos(a), sin(a)) * (q * 30.0) + Offset((r.nextDouble() - .5) * 18, (r.nextDouble() - .5) * 18);
          rayo.lineTo(o.dx, o.dy);
        }
        _c.drawPath(rayo, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = const Color(0xffd8f8ff));
      }
      _brillo(i.x, i.y - 48, 170, const Color(0x8890e8ff));
    }
    if (carga > .3 && i.viva) _alerta(i.x, i.y - 130, 30);
    _c.save();
    _c.translate(i.x, i.y);
    if (!i.viva) {
      _c.rotate(i.caida * 2);
      _c.scale(max(0, 1 - i.caida * .6));
    }
    dibujarMedusa(Pincel(_c, 1), t: i.t + i.x0, carga: (carga * 2).round() / 2, descarga: descarga && (_t * 20).floor().isEven);
    if (i.golpe > 0) _brillo(0, -56, 60, const Color(0xaafff6d0));
    _c.restore();
  }

  void _sirena(Mundo m, Iguana i) {
    // Aviso de la embestida: línea roja hacia donde se va a lanzar.
    if (i.viva && i.estado == 'embiste' && i.reloj <= .5) {
      _c.drawLine(Offset(i.x, i.y - 60), Offset(i.metaX, i.metaY), Paint()
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..color = Color.fromRGBO(255, 40, 30, .35 + .3 * sin(_t * 30).abs()));
      _alerta(i.x, i.y - 170, 46);
    }
    if (i.viva && (i.estado == 'canto' || i.estado == 'grito' || i.estado == 'cardumen')) {
      final bx = i.x + i.dir * 96, by = i.y - 84;
      _brillo(bx, by, 40 + 40 * i.boca + sin(_t * 20) * 6, i.estado == 'grito' ? const Color(0x88c060ff) : const Color(0x88ff80c8));
      if (i.estado == 'grito') _alerta(i.x, i.y - 170, 40);
    }
    _c.save();
    _c.translate(i.x, i.y);
    _c.scale(i.dir * 1.1, 1.1);
    if (!i.viva) _c.rotate(-min(.6, i.caida * .3));
    if (i.estado == 'nada') _c.rotate(atan2(i.vy, i.vx.abs() + 1) * .6);
    final furia = i.vida < m.vidaFuriaJefe && i.viva;
    dibujarSirena(
      Pincel(_c, 1),
      t: i.t * (i.estado == 'nada' ? 2.2 : 1),
      boca: i.boca,
      golpe: i.golpe,
      furia: furia,
      mareada: i.viva && i.estado == 'mareada',
      canta: i.estado == 'hechizo' || i.estado == 'canto',
    );
    _c.restore();
    if (i.viva && i.estado == 'mareada') {
      // Estrellitas de mareo.
      for (var k = 0; k < 3; k++) {
        final a = _t * 4 + k * 2.1;
        texto(_c, '★', Offset(i.x + i.dir * 100 + cos(a) * 34, i.y - 150 + sin(a) * 10), 20, al: TextAlign.center, ancho: 40, color: const Color(0xffffe060));
      }
    }
  }

  void _proyectilMar(Proyectil p) {
    switch (p.tipo) {
      case TipoProy.bala:
        // Humo que deja la bala.
        // Estela: la bala viene rápido y deja humo y un rastro de aire.
        final d = p.vx.sign, r = p.radio;
        for (var k = 1; k < 7; k++) {
          _c.drawCircle(Offset(p.x - d * k * r * .8, p.y + sin(k + _t * 6) * 3), r * (.45 + k * .1), Paint()..color = Color.fromRGBO(220, 216, 208, .42 - k * .06));
        }
        for (final (dy, largo) in const [(-.6, 3.2), (0.0, 4.6), (.6, 3.0)]) {
          _c.drawLine(Offset(p.x - d * r * .9, p.y + dy * r), Offset(p.x - d * r * largo, p.y + dy * r), Paint()
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..color = const Color(0x66ffffff));
        }
        if (!p.mia) _brillo(p.x + d * r * .5, p.y, r * 1.6, const Color(0x44ff9a40));
        if (p.mia) _brillo(p.x, p.y, 50, const Color(0xaa70d0ff));
        _c.save();
        _c.translate(p.x, p.y);
        dibujarBala(Pincel(_c, 1), p.radio);
        _c.restore();
      case TipoProy.nota:
        if (p.mia) _brillo(p.x, p.y, 44, const Color(0xaa70d0ff));
        _c.save();
        _c.translate(p.x, p.y + sin(p.t * 9) * 3);
        dibujarNota(Pincel(_c, 1), p.t);
        _c.restore();
      default:
    }
  }

  // ------------------------------------------------------------ Delante

  void _frenteMar(Mundo m) {
    final r = Rect.fromLTWH(-20, -20, _w + 40, altoVista + 40);
    if (m.buceo) {
      // Luz que tiembla sobre todo (cáusticas) y el borde oscuro del agua.
      for (var k = 0; k < 18; k++) {
        final x = (k * 151.0 - camX * .9 + sin(_t * .7 + k) * 30) % (_w + 200) - 100, y = (k * 97.0) % 520 + 40;
        _mancha(Rect.fromCenter(center: Offset(x, y), width: 120 + 30 * sin(_t * 1.3 + k), height: 46), const Color(0x1ad8fcff));
      }
      _c.drawRect(r, Paint()..shader = Gradient.radial(r.center, _w * .7, const [Color(0x00062038), Color(0x00062038), Color(0x77062038)], const [0, .55, 1]));
    } else {
      _c.drawRect(r, Paint()..shader = Gradient.radial(r.center, _w * .7, const [Color(0x00000010), Color(0x00000010), Color(0x33000010)], const [0, .6, 1]));
    }
    // Al zambullirse, todo se pone azul y luego aparece el fondo del mar.
    if (m.zambullida >= 0) {
      final u = m.zambullida;
      final a = u < .7 ? 0.0 : u < 1.1 ? (u - .7) / .4 : max(0.0, 1 - (u - 1.1) / .8);
      if (a > 0) _c.drawRect(r, Paint()..color = Color.fromRGBO(20, 110, 160, a));
    }
  }

  /// Ícono del HUD: un pez, gris y enredado en plástico hasta que se libera.
  void _iconoPez(double x, bool libre) {
    if (libre) _brillo(x, 34, 24, const Color(0x9958e0ff));
    _c.save();
    _c.translate(x, 34);
    _c.scale(.42);
    if (!libre) _c.saveLayer(const Rect.fromLTWH(-70, -50, 140, 100), Paint()..colorFilter = const ColorFilter.mode(Color(0xff8890a8), BlendMode.modulate));
    dibujarPezAtrapado(Pincel(_c, 1), t: 0, libre: true, especie: (x / 34).round());
    if (!libre) {
      _c.restore();
      _c.drawOval(Rect.fromCenter(center: Offset.zero, width: 34, height: 58), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = const Color(0xccffffff));
    }
    _c.restore();
  }
}
