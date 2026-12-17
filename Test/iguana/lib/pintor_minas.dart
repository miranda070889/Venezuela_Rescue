part of 'pintor.dart';

/// Altura del techo del túnel de la mina, y cada cuánto van los arcos de madera y los faroles.
const _techoMina = -300.0, _cadaArco = 300.0;

/// Excavadoras que abren camino detrás de la vía, y el tren de vagones cargados.
const _excavadoras = [4200.0, 8050.0, 20000.0];
const _trenMina = 7000.0;

/// Las minas del sur de Bolívar (mundo 12): mediodía de sol fuerte sobre la selva. Al fondo,
/// montañas azules; más cerca, los tajos a cielo abierto con sus terrazas rojas y anaranjadas,
/// los caminos en zigzag por donde bajan las volquetas y las lagunas verdes; delante, la
/// selva, los campamentos de lona, las excavadoras y la tierra roja que sube y baja. Los pozos
/// brillan dorados y la mina es oscura: solo la alumbran los faroles y el faro del carrito.
extension PintorMinas on Pintor {
  /// El fondo, el piso y las ratas tardan en dibujarse la primera vez: se preparan al cargar.
  void _precalentarMinas(Nivel nivel) {
    final (t, cam, suave, mundo, sube) = (_t, camX, _camSuave, _mm, _subeMin);
    listo = true; // Si no, pintar solo muestra «Cargando…».
    try {
      final rec = PictureRecorder(), lienzo = Canvas(rec);
      final m = Mundo(nivel: nivel);
      for (var x = 0.0; x <= nivel.largo; x += 800) {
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
      _subeMin = sube;
      if (mundo != null) _m = mundo;
      listo = false;
    }
  }

  /// Cuánto se corre la vista hacia abajo: sube con las colinas y baja al bucear.
  void _camaraMinas(Mundo m, double dt) {
    final meta = m.alturaColina(m.x) * .8 - (m.nada ? 120 : 0);
    _subeMin += (meta - _subeMin) * min(1, dt * 3.5);
    _desvioY = _subeMin;
    _c.translate(0, _subeMin);
  }

  // ------------------------------------------------------------ Cielo

  void _cieloMinas(Mundo m) {
    final r = Rect.fromLTWH(-20, -600, _w + 40, altoVista + 1200);
    _c.drawRect(r, Paint()
      ..shader = Gradient.linear(const Offset(0, -120), const Offset(0, ySuelo - 90), const [Color(0xff1658b8), Color(0xff3f96e2), Color(0xff8ccdf0), Color(0xfff6e2a8)], const [0, .42, .74, 1]));
    // El sol de mediodía, arriba a la derecha.
    final sol = Offset(_w * .8 - camX * .004 % 50, 110);
    _brillo(sol.dx, sol.dy, 420, const Color(0x55fff0b0));
    _brillo(sol.dx, sol.dy, 170, const Color(0x99fff8d0));
    _c.drawCircle(sol, 54, Paint()..shader = Gradient.radial(sol.translate(-10, -10), 64, const [Color(0xffffffff), Color(0xfffff4c0), Color(0xffffd870)], const [0, .6, 1]));
    // Nubes de algodón con la barriga gris.
    for (var q = 0; q < 6; q++) {
      final x = (q * 410 - camX * .03 + _t * 6) % (_w + 700) - 350, y = 60.0 + q * 53 % 200;
      const b = Rect.fromLTRB(-230, -110, 230, 40);
      final im = _sprite('nubeMin${q % 3}', b, .6, (c) {
        final rr = Random(q % 3 + 71);
        for (var k = 0; k < 9; k++) {
          final cx = -170 + k * 42.0 + rr.nextDouble() * 20, rad = 34 + rr.nextDouble() * 34 - (k - 4).abs() * 4;
          final o = Offset(cx, -rad * .6 + 10);
          c.drawCircle(o, rad, Paint()..shader = Gradient.radial(o.translate(-rad * .3, -rad * .4), rad * 1.4, const [Color(0xffffffff), Color(0xfff2f6fa), Color(0xffbccad8)], const [0, .55, 1]));
        }
        c.drawRect(const Rect.fromLTRB(-230, 18, 230, 40), Paint()..blendMode = BlendMode.clear);
      });
      _pegar(im, b.shift(Offset(x, y)), Paint()..color = const Color(0xf0ffffff));
    }
    // Zamuros dando vueltas a lo lejos.
    for (var q = 0; q < 4; q++) {
      final a = _t * (.35 + q * .07) + q * 1.7;
      final o = Offset((_w * (.2 + q * .22) - camX * .02) % (_w + 200) - 100 + cos(a) * 60, 190 + q * 23 + sin(a) * 22);
      final ala = sin(_t * 5 + q) * 3;
      _c.drawPath(
        Path()
          ..moveTo(o.dx - 14, o.dy - 2 + ala)
          ..quadraticBezierTo(o.dx - 6, o.dy - 6, o.dx, o.dy)
          ..quadraticBezierTo(o.dx + 6, o.dy - 6, o.dx + 14, o.dy - 2 + ala),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xaa1e1a1c),
      );
    }
  }

  // ------------------------------------------------------------ Fondo en capas

  void _fondoMinas(Mundo m) {
    _c.save();
    // Lo lejano casi no se mueve con las colinas.
    _c.translate(0, -_subeMin * .7);
    // 1. Las montañas azules de la selva, a lo lejos.
    {
      const b = Rect.fromLTWH(0, -330, 1600, 332);
      final im = _sprite('montMin', b, .5, (c) {
        void sierra(double alto, int col, int semilla, double f) {
          final r = Random(semilla);
          final o = Path()..moveTo(0, 2);
          for (var x = 0.0; x <= 1600; x += 20) {
            final u = x / 1600 * 2 * pi;
            o.lineTo(x, -alto - sin(u * f) * 60 - sin(u * f * 2.3 + 1) * 34 - r.nextDouble() * 6);
          }
          o
            ..lineTo(1600, 2)
            ..close();
          c.drawPath(o, Paint()..shader = Gradient.linear(Offset(0, -alto - 90), const Offset(0, 0), [Color(0xff000000 | col), Color(0xff000000 | Pincelito.oscuro(col, .82))]));
        }

        sierra(200, 0x8aaac4, 3, 2);
        sierra(130, 0x5e8a8a, 5, 3);
      });
      final ox = -(camX * .05) % 1600;
      for (var x = ox - 1600; x < _w; x += 1600) {
        _pegar(im, Rect.fromLTWH(x - 1, ySuelo - 330 - 80, b.width + 2, b.height));
      }
    }
    // 2. Los tajos a cielo abierto: terrazas rojas en la selva, caminos y lagunas verdes.
    {
      const b = Rect.fromLTWH(0, -270, 1600, 272);
      final ox = -(camX * .12) % 1600;
      for (var k = 0; k < 2; k++) {
        final x = ox + (k - 1) * 1600.0;
        if (x > _w) continue;
        final v = (k + ((camX * .12) ~/ 1600)) % 2;
        _pegar(_sprite('tajo$v', b, .6, (c) => _tajo(c, v)), Rect.fromLTWH(x - 1, ySuelo - 270 - 130, b.width + 2, b.height));
        _volquetas(x, ySuelo - 130, v);
      }
    }
    // Bruma dorada del polvo de la mina sobre el horizonte.
    _c.drawRect(Rect.fromLTWH(-20, ySuelo - 260, _w + 40, 240), Paint()
      ..shader = Gradient.linear(const Offset(0, ySuelo - 260), const Offset(0, ySuelo - 20), const [Color(0x00f8d890), Color(0x66f0c070)]));
    // 3. La selva cercana, con las estructuras de la mina.
    {
      const b = Rect.fromLTWH(0, -210, 1600, 212);
      final ox = -(camX * .26) % 1600;
      for (var k = 0; k < 2; k++) {
        final x = ox + (k - 1) * 1600.0;
        if (x > _w) continue;
        final v = (k + ((camX * .26) ~/ 1600)) % 2;
        _pegar(_sprite('selvaMin$v', b, .6, (c) => _selvaMina(c, v)), Rect.fromLTWH(x - 1, ySuelo - 210 + 30, b.width + 2, b.height));
      }
    }
    _c.restore();
  }

  /// Un tajo de la mina a cielo abierto, como en las fotos: la selva verde, cortada por
  /// terrazas escalonadas de tierra roja, ocre y anaranjada, con caminos en zigzag, una laguna
  /// verde en el fondo, casitas y tolvas.
  static void _tajo(Canvas c, int v) {
    final r = Random(v * 13 + 5);
    // La loma de selva.
    final loma = Path()..moveTo(0, 2);
    for (var x = 0.0; x <= 1600; x += 16) {
      loma.lineTo(x, -150 - sin(x / 1600 * pi * (2 + v)) * 50 - r.nextDouble() * 8);
    }
    loma
      ..lineTo(1600, 2)
      ..close();
    c.drawPath(loma, Paint()..shader = Gradient.linear(const Offset(0, -210), Offset.zero, const [Color(0xff4e8a4a), Color(0xff2e5a34)]));
    // Árboles sueltos en el borde de la selva.
    for (var q = 0; q < 90; q++) {
      final x = r.nextDouble() * 1600, y = -150 - sin(x / 1600 * pi * (2 + v)) * 50 + 4 + r.nextDouble() * 30;
      final o = Offset(x, y), rad = 7 + r.nextDouble() * 9;
      c.drawCircle(o, rad, Paint()..shader = Gradient.radial(o.translate(-rad * .3, -rad * .4), rad * 1.3, [Color.fromRGBO(70, 130 + r.nextInt(40), 60, 1), Color.fromRGBO(30, 70 + r.nextInt(20), 40, 1)]));
    }
    // Los cortes: escalones de colores de la tierra, abiertos en la loma.
    for (final (cx, ancho, hondo) in v == 0 ? const [(420.0, 520.0, 120.0), (1220.0, 360.0, 100.0)] : const [(800.0, 640.0, 130.0)]) {
      final n = (hondo / 22).floor();
      for (var q = 0; q < n; q++) {
        final u = q / n, w = ancho * (1 - u * .72), y = -hondo + q * 22.0 + 10;
        final col = const [0xffc8642a, 0xffb04a24, 0xffd8903a, 0xff9a5a30, 0xffe0a860][q % 5];
        final fila = Path()
          ..moveTo(cx - w / 2, y)
          ..lineTo(cx + w / 2, y)
          ..lineTo(cx + w / 2 - 12, y + 22)
          ..lineTo(cx - w / 2 + 12, y + 22)
          ..close();
        c.drawPath(fila, Paint()..color = Color(col));
        c.drawLine(Offset(cx - w / 2 + 4, y + 2), Offset(cx + w / 2 - 4, y + 2), Paint()
          ..strokeWidth = 2
          ..color = const Color(0x66fff0d0));
        c.drawLine(Offset(cx - w / 2 + 12, y + 21), Offset(cx + w / 2 - 12, y + 21), Paint()
          ..strokeWidth = 3
          ..color = const Color(0x44401808));
      }
      // El camino en zigzag que baja por las terrazas.
      final cam = Path()..moveTo(cx - ancho / 2 + 10, -hondo + 14);
      for (var q = 1; q < n; q += 2) {
        final w = ancho * (1 - q / n * .72);
        cam.lineTo(q % 4 == 1 ? cx + w / 2 - 20 : cx - w / 2 + 20, -hondo + q * 22.0 + 16);
      }
      c.drawPath(cam, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xccf4d8a0));
      // La laguna verde del fondo.
      c.drawOval(Rect.fromCenter(center: Offset(cx, -18), width: ancho * .3, height: 18), Paint()..color = const Color(0xff58b89a));
      c.drawOval(Rect.fromCenter(center: Offset(cx - 10, -21), width: ancho * .16, height: 5), Paint()..color = const Color(0x88d8fff0));
    }
    // Casitas de techo azul, tolvas y torres a lo lejos.
    for (var q = 0; q < 7; q++) {
      final x = 60 + r.nextDouble() * 1480, y = -60 - r.nextDouble() * 70;
      c.drawRect(Rect.fromLTWH(x, y, 16, 10), Paint()..color = const Color(0xffe8e0d0));
      c.drawPath(Path()..addPolygon([Offset(x - 2, y), Offset(x + 8, y - 6), Offset(x + 18, y)], true), Paint()..color = Color(q.isEven ? 0xff2a6ac8 : 0xff8a8a90));
    }
  }

  /// Volquetas chiquitas que bajan y suben por los caminos de los tajos (le dan vida al fondo).
  void _volquetas(double x0, double y0, int v) {
    for (var q = 0; q < 2; q++) {
      final u = (_t * .035 + q * .5 + v * .25) % 1;
      final ida = u < .5, s = ida ? u * 2 : 2 - u * 2;
      final cx = v == 0 ? 420.0 : 800.0, ancho = v == 0 ? 520.0 : 640.0;
      final px = x0 + cx - ancho * .4 + s * ancho * .8, py = y0 - 120 + s * 90;
      _c.save();
      _c.translate(px, py);
      _c.scale(ida ? .14 : -.14, .14);
      dibujarVolqueta(Pincel(_c, 1));
      _c.restore();
      if (q == 0) _brillo(px, py - 4, 16, const Color(0x44ffe0a0));
    }
  }

  /// La selva de adelante: copas tupidas de muchos verdes, palmeras y las estructuras de la
  /// mina (tolva, cinta transportadora y lonas azules).
  static void _selvaMina(Canvas c, int v) {
    final r = Random(v * 31 + 7);
    final p = Pincel(c, 1);
    // Tolva y cinta transportadora (como la estructura de hierro de las fotos).
    final tx = v == 0 ? 380.0 : 1100.0;
    c.drawPath(Path()..addPolygon([Offset(tx - 70, -150), Offset(tx + 70, -150), Offset(tx + 30, -90), Offset(tx - 30, -90)], true), Paint()..color = const Color(0xff8a5a3a));
    for (final x in [tx - 26, tx + 22]) {
      c.drawRect(Rect.fromLTWH(x, -92, 6, 92), Paint()..color = const Color(0xff5a4030));
    }
    c.drawLine(Offset(tx + 60, -140), Offset(tx + 300, -40), Paint()
      ..strokeWidth = 8
      ..color = const Color(0xff4a4440));
    for (var q = 0; q < 6; q++) {
      final x = tx + 80 + q * 40.0;
      c.drawLine(Offset(x, -132 + q * 16.6), Offset(x, 0), Paint()
        ..strokeWidth = 3
        ..color = const Color(0xff4a4440));
    }
    // Copas de la selva.
    for (var q = 0; q < 70; q++) {
      final x = r.nextDouble() * 1600, h = 60 + r.nextDouble() * 110, rad = 26 + r.nextDouble() * 34;
      if ((x - tx).abs() < 90 && h > 90) continue;
      final verde = [0xff2e6a34, 0xff3e7e3a, 0xff27583a, 0xff4a8a3a, 0xff356a2a][q % 5];
      c.drawLine(Offset(x, 0), Offset(x, -h + rad), Paint()
        ..strokeWidth = 5
        ..color = const Color(0xff4a3a2a));
      for (var k = 0; k < 4; k++) {
        final o = Offset(x + (k - 1.5) * rad * .5, -h + sin(k * 2.0) * 8);
        c.drawCircle(o, rad * (.7 + k % 2 * .2), Paint()..shader = Gradient.radial(o.translate(-rad * .3, -rad * .4), rad * 1.2, [Color(verde).withValues(alpha: 1), Color(Pincelito.oscuro(verde & 0xffffff, .6) | 0xff000000)]));
      }
    }
    for (var q = 0; q < 5; q++) {
      p.palma(r.nextDouble() * 1600, 150 + r.nextDouble() * 50, .55);
    }
    // Lonas azules entre los árboles.
    for (var q = 0; q < 3; q++) {
      final x = 200 + q * 500.0 + r.nextDouble() * 100;
      c.drawPath(Path()..addPolygon([Offset(x, -50), Offset(x + 80, -64), Offset(x + 90, -20), Offset(x - 6, -14)], true), Paint()..color = const Color(0xff2a6ac8));
    }
    c.drawRect(const Rect.fromLTRB(0, -24, 1600, 2), Paint()..shader = Gradient.linear(const Offset(0, -24), Offset.zero, const [Color(0x00203820), Color(0xaa203820)]));
  }

  // ------------------------------------------------------------ La capa del juego

  void _capaMinas(Mundo m) {
    final x0 = camX - 80, x1 = camX + _w + 80;
    bool ve(double x, double w) => x + w > x0 && x < x1;
    final mina = m.nivel.mina!;
    if (ve(mina.$1 - 500, mina.$2 - mina.$1 + 1000)) _montanaMina(m, x0, x1);
    // El tren de vagones cargados, detrás de la vía.
    if (ve(_trenMina - 60, 900)) {
      const b = Rect.fromLTRB(-90, -100, 830, 6);
      _pegar(_sprite('trenMin', b, .9, (c) {
        final p = Pincel(c, 1);
        c.drawRect(const Rect.fromLTRB(-90, -4, 830, 4), Paint()..color = const Color(0xff5a4030));
        for (var q = 0; q < 4; q++) {
          c.save();
          c.translate(q * 190.0 + 90, 0);
          dibujarVagonCarga(p, 170, carga: q == 2 ? 2 : q % 2);
          c.restore();
        }
      }), b.shift(Offset(_trenMina, m.pisoEn(_trenMina) - 8)), Paint()..color = const Color(0xffe8d8c8));
    }
    // Las excavadoras abriendo camino (al fondo, más chicas).
    for (final x in _excavadoras) {
      if (!ve(x - 260, 520)) continue;
      _c.save();
      _c.translate(x, m.pisoEn(x) - 10);
      _c.scale(.62);
      dibujarExcavadora(Pincel(_c, .92), t: _t + x);
      _c.restore();
    }
    // Árboles y campamentos.
    for (var i = 0; i < m.arboles.length; i++) {
      final x = m.arboles[i];
      if (ve(x - 252, 520)) _pieza(const ['saman', 'bucare', 'saman'][i % 3], x - 252, m.pisoEn(x) + 2, 1);
    }
    for (final (k, x) in m.nivel.campamentos.indexed) {
      if (!ve(x - 200, 400)) continue;
      const b = Rect.fromLTRB(-190, -175, 200, 4);
      _pegar(_sprite('campMin${k % 3}', b, .9, (c) => dibujarCampamento(Pincel(c, 1), k % 3)), b.shift(Offset(x, m.pisoEn(x) + 2)));
    }
    // Los bancos de tierra y las tablas.
    for (final p in m.plataformas) {
      if (!ve(p.x - 20, p.w + 40)) continue;
      if (p.tipo == 'banco') {
        final b = Rect.fromLTRB(-14, -8, p.w + 14, -p.y + 6);
        _pegar(_sprite('banco/${p.w.round()}/${p.y.round()}', b, .9, (c) => _banco(c, p.w, -p.y)), b.shift(Offset(p.x, p.y)));
      } else {
        final b = Rect.fromLTRB(-6, -8, p.w + 6, -p.y + 4);
        _pegar(_sprite('tabla/${p.w.round()}/${p.y.round()}', b, 1, (c) => _tabla(c, p.w, -p.y)), b.shift(Offset(p.x, p.y)));
      }
    }
    _sueloMinas(m, x0, x1);
    _pozosMin(m, x0, x1, atras: true);
    if (ve(mina.$1 - 400, mina.$2 - mina.$1 + 800)) _rielesMina(m, x0, x1);
    _avisoPozos(m);
    for (final g in m.mangos) {
      if (g.tomado || !ve(g.x, 10)) continue;
      _mango(g.x, g.y + sin(_t * 3 + g.x) * 4, g.dorado);
    }
    for (final g in m.gruas) {
      if (!ve(g.x - largoGrua * .6, largoGrua * 1.2)) continue;
      _sombra(g.x, largoGrua * .72);
      _c.save();
      _c.translate(g.x, m.pisoEn(g.x) + 2);
      _c.scale(escalaGrua);
      dibujarGrua(Pincel(_c, 1), t: g.t);
      _c.restore();
    }
    if (ve(m.paredIzqMina - 700, 700)) _paredArena(m.paredIzqMina, -1);
    if (ve(m.paredDerMina, 700)) _paredArena(m.paredDerMina, 1);
    for (final i in m.iguanas) {
      if (ve(i.x - 350, 700)) _iguana(m, i);
    }
    _fantasma(m);
    _rival(m);
    _mascota(m);
    if (!(m.invul > 0 && m.muerto < 0 && (_t * 12).floor().isEven)) _conSuper(m, () => _heroe(m));
    for (final p in m.proyectiles) {
      _proyectil(m, p);
    }
    for (final p in m.particulas) {
      final a = (p.vida / p.total).clamp(0.0, 1.0), k = Color(p.color);
      _c.drawCircle(Offset(p.x, p.y), p.r * (.4 + a * .6), Paint()..color = k.withValues(alpha: k.a * a));
    }
    _pozosMin(m, x0, x1, atras: false);
  }

  /// Una pared del tajo a un lado de la arena de los Ratazos: roca cortada a pico, con capas
  /// de colores, por donde ellos trepan. [lado] -1: la pared de la izquierda (la roca queda a la
  /// izquierda de [x]); 1: la de la derecha.
  void _paredArena(double x, int lado) {
    const b = Rect.fromLTRB(0, -760, 700, 8);
    final im = _sprite('paredArena', b, .7, (c) {
      // Dibujada como la de la derecha: la cara está en x=0 y la roca sigue hacia la derecha.
      final cara = Path()..moveTo(0, 8);
      final r = Random(77);
      for (var y = 0.0; y >= -760; y -= 38) {
        cara.lineTo(r.nextDouble() * 14 - 4, y);
      }
      cara
        ..lineTo(700, -760)
        ..lineTo(700, 8)
        ..close();
      c.drawPath(cara, Paint()..shader = Gradient.linear(Offset.zero, const Offset(220, 0), const [Color(0xffb0582a), Color(0xff8a3e1e), Color(0xff6a2c16)], const [0, .3, 1]));
      c.save();
      c.clipPath(cara);
      for (var y = -740.0; y < 0; y += 30) {
        final col = const [0x44ffd090, 0x33401808, 0x44e0a050, 0x22000000][(y ~/ 30).abs() % 4];
        c.drawRect(Rect.fromLTWH(0, y, 700, 14), Paint()..color = Color(col));
      }
      // Grietas, raíces y piedras salientes donde se agarran las garras.
      for (var k = 0; k < 26; k++) {
        final o = Offset(10 + r.nextDouble() * 120, -20 - r.nextDouble() * 720);
        c.drawOval(Rect.fromCenter(center: o, width: 22 + r.nextDouble() * 20, height: 12 + r.nextDouble() * 8), Paint()..color = const Color(0x55401808));
        c.drawOval(Rect.fromCenter(center: o.translate(-2, -3), width: 16, height: 6), Paint()..color = const Color(0x33ffe0b0));
      }
      for (var k = 0; k < 6; k++) {
        final y = -60 - k * 120.0;
        c.drawLine(Offset(4, y), Offset(30, y + 50), Paint()
          ..strokeWidth = 3
          ..color = const Color(0xff4a2a14));
      }
      c.restore();
      // La luz del borde.
      c.drawLine(const Offset(4, 8), const Offset(4, -760), Paint()
        ..strokeWidth = 5
        ..color = const Color(0x55ffd8a0));
      // Selva colgando arriba.
      for (var k = 0; k < 9; k++) {
        final o = Offset(k * 80.0 + 20, -760 + r.nextDouble() * 20);
        c.drawCircle(o, 46, Paint()..color = Color(k.isEven ? 0xff3a7a36 : 0xff2e6230));
      }
    });
    _c.save();
    _c.translate(x, 0);
    if (lado < 0) _c.scale(-1, 1);
    _pegar(im, b);
    _c.restore();
  }

  /// Un banco de la mina: escalón de tierra con capas de colores y la orilla cortada.
  static void _banco(Canvas c, double w, double alto) {
    final f = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w + 12, alto)
      ..lineTo(-12, alto)
      ..close();
    c.drawPath(f, Paint()..shader = Gradient.linear(Offset.zero, Offset(0, alto), const [Color(0xffd8843a), Color(0xffb0522a), Color(0xff7a3a1e)], const [0, .5, 1]));
    for (var y = 14.0; y < alto - 6; y += 18) {
      c.drawLine(Offset(-y / alto * 12, y), Offset(w + y / alto * 12, y), Paint()
        ..strokeWidth = 4
        ..color = Color(y ~/ 18 % 2 == 0 ? 0x33ffe0a0 : 0x33401808));
    }
    c.drawRect(Rect.fromLTWH(-4, -6, w + 8, 8), Paint()..color = const Color(0xffe8a050));
    for (var x = 6.0; x < w; x += 22) {
      c.drawLine(Offset(x, -6), Offset(x + 4, -12), Paint()
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xff5a9a3a));
    }
  }

  /// Una tabla de madera sobre dos palos.
  static void _tabla(Canvas c, double w, double alto) {
    for (final x in [14.0, w - 20]) {
      c.drawRect(Rect.fromLTWH(x, 0, 7, alto), Paint()..color = const Color(0xff6a4a2c));
    }
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-4, -6, w + 8, 12), const Radius.circular(3)), Paint()..shader = Gradient.linear(const Offset(0, -6), const Offset(0, 6), const [Color(0xffc89058), Color(0xff8a5a30)]));
    for (var x = 30.0; x < w; x += 34) {
      c.drawLine(Offset(x, -6), Offset(x, 6), Paint()
        ..strokeWidth = 1.2
        ..color = const Color(0xff5a3a1c));
    }
  }

  /// La tierra roja que sube y baja con las colinas: la textura sigue la forma del terreno,
  /// con matas de monte arriba, huellas de cauchos en las carreteras y charcos dorados.
  void _sueloMinas(Mundo m, double x0, double x1) {
    const b = Rect.fromLTWH(0, -4, 400, 184);
    final im = _sprite('sueloMin', b, .7, (c) {
      final r = Random(43);
      c.drawRect(b, Paint()..shader = Gradient.linear(const Offset(0, -4), const Offset(0, 180), const [Color(0xffe08a44), Color(0xffc0602c), Color(0xff8a3a1c)], const [0, .28, 1]));
      for (var k = 0; k < 60; k++) {
        final y = 8 + pow(r.nextDouble(), 1.5).toDouble() * 168, x = r.nextDouble() * 400;
        c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 4 + r.nextDouble() * 10, height: 2 + r.nextDouble() * 4), Paint()..color = Color(r.nextBool() ? 0x44602010 : 0x33ffd8a0));
      }
      for (var k = 0; k < 6; k++) {
        final y = 30.0 + k * 26;
        c.drawLine(Offset(0, y), Offset(400, y + sin(k * 1.7) * 6), Paint()
          ..strokeWidth = 2
          ..color = const Color(0x22501a08));
      }
      c.drawLine(const Offset(0, -1), const Offset(400, -1), Paint()
        ..strokeWidth = 3
        ..color = const Color(0x66ffe0b0));
    });
    // El relleno de abajo (siempre tapa, aunque el terreno suba).
    final borde = Path()..moveTo(x0, 440);
    for (var x = x0; x <= x1 + 12; x += 12) {
      borde.lineTo(x, m.pisoEn(x) + 150);
    }
    borde
      ..lineTo(x1 + 12, 440)
      ..close();
    _c.drawPath(borde, Paint()..color = const Color(0xff7a3218));
    // Columnas angostas, cada una a la altura del terreno (en lo plano, más anchas).
    const col = 8.0;
    final paso = im.width / b.width;
    for (var x = (x0 / col).floor() * col; x < x1; x += col) {
      final y = m.pisoEn(x + col / 2);
      final u = x % 400;
      _c.drawImageRect(im, Rect.fromLTWH(u * paso, 0, col * paso, im.height.toDouble()), Rect.fromLTWH(x - .5, y - 4, col + 1, 184), Paint()..filterQuality = FilterQuality.low);
    }
    final mina = m.nivel.mina!;
    // Matas de monte en las colinas y huellas en las carreteras.
    for (var x = (x0 / 46).floor() * 46.0; x < x1; x += 46) {
      if (m.dentroMina(x) || m.huecoEn(x) != null || m.huecoEn(x + 20) != null) continue;
      final carretera = m.nivel.gruas.any((z) => x > z.$1 - 200 && x < z.$2 + 100);
      final y = m.pisoEn(x);
      if (carretera) {
        _c.drawLine(Offset(x, y + 16), Offset(x + 46, m.pisoEn(x + 46) + 16), Paint()
          ..strokeWidth = 5
          ..color = const Color(0x55501a08));
        _c.drawLine(Offset(x, y + 40), Offset(x + 46, m.pisoEn(x + 46) + 40), Paint()
          ..strokeWidth = 6
          ..color = const Color(0x44501a08));
        continue;
      }
      final h = (x * 7.3) % 5;
      if (h < 2.4) {
        for (var q = 0; q < 4; q++) {
          _c.drawLine(Offset(x + q * 4, y + 2), Offset(x + q * 4 + sin(_t * 1.5 + x + q) * 2 - 3 + q * 2, y - 10 - q % 2 * 6), Paint()
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round
            ..color = Color(q.isEven ? 0xff4e8a30 : 0xff6aa83a));
        }
      }
    }
    // Charcos dorados en el piso plano, que reflejan el cielo.
    for (var k = (x0 / 530).floor(); k < x1 / 530 + 1; k++) {
      final x = k * 530.0 + (k * 211 % 180);
      if (m.dentroMina(x) || m.huecoEn(x) != null || m.huecoEn(x + 80) != null || m.alturaColina(x) > 1 || x < 300 || x > m.finArena) continue;
      final r = Rect.fromCenter(center: Offset(x, 22), width: 120 + k % 3 * 30, height: 16);
      _c.drawOval(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const [Color(0xfff0c860), Color(0xffb07a20)]));
      _c.drawOval(r.deflate(4).shift(Offset(sin(_t * 1.3 + k) * 6, -1)), Paint()..color = const Color(0x55fff8d0));
    }
    // Los bordes de la mina y la bocamina, delante de la tierra.
    if (x0 < mina.$1 + 200 && x1 > mina.$1 - 200) _portal(m, mina.$1, entrada: true);
    if (x0 < mina.$2 + 200 && x1 > mina.$2 - 200) _portal(m, mina.$2, entrada: false);
  }

  /// La entrada (o la salida) de la mina: marco de madera con su letrero.
  void _portal(Mundo m, double x, {required bool entrada}) {
    const b = Rect.fromLTRB(-60, -340, 60, 6);
    _pegar(_sprite('portalMin$entrada', b, 1, (c) {
      final p = Pincel(c, 1);
      for (final dx in [-52.0, 30.0]) {
        p.caja(dx, -300, 22, 300, 0x7a4a24);
        c.drawLine(Offset(dx + 6, -290), Offset(dx + 6, -10), Paint()
          ..strokeWidth = 1.4
          ..color = const Color(0xff4a2810));
      }
      p.caja(-60, -330, 120, 34, 0x8a5a2c);
      p.caja(-46, -326, 92, 22, 0xf0d060);
      p.letrero(entrada ? 'MINA' : 'SALIDA', 0, -308, 14, 0x2a1a0a);
      // Puntales en diagonal.
      for (final s in [-1.0, 1.0]) {
        c.drawLine(Offset(s * 40, -300), Offset(s * 58, -250), Paint()
          ..strokeWidth = 8
          ..color = const Color(0xff6a4020));
      }
    }), b.shift(Offset(x, 0)));
  }

  /// La montaña donde está la mina, y el túnel por dentro: roca, arcos de madera, faroles,
  /// tuberías y las piedras de las paredes.
  void _montanaMina(Mundo m, double x0, double x1) {
    final (a, b) = m.nivel.mina!;
    // La montaña: rojiza con capas y selva arriba.
    final mont = Path()
      ..moveTo(a - 520, 10)
      ..quadraticBezierTo(a - 260, -260, a - 120, -560)
      ..lineTo(b + 120, -560)
      ..quadraticBezierTo(b + 260, -260, b + 520, 10)
      ..close();
    _c.drawPath(mont, Paint()..shader = Gradient.linear(const Offset(0, -560), const Offset(0, 10), const [Color(0xff9a5a34), Color(0xff7a3e22), Color(0xff5a2a16)], const [0, .5, 1]));
    for (var y = -520.0; y < 0; y += 34) {
      _c.drawLine(Offset(max(x0, a - 500 - y * .9), y), Offset(min(x1, b + 500 + y * .9), y + 6), Paint()
        ..strokeWidth = 7
        ..color = Color(y ~/ 34 % 2 == 0 ? 0x22ffc080 : 0x22301008));
    }
    // La selva en la cumbre.
    for (var x = max(x0, a - 140); x < min(x1, b + 140); x += 38) {
      final h = 30 + (x * 3.7) % 40;
      _c.drawCircle(Offset(x, -560 - h * .3), 26 + h * .2, Paint()..color = Color((x ~/ 38).isEven ? 0xff3a7a36 : 0xff2e6230));
    }
    // El túnel por dentro.
    final t0 = max(x0, a), t1 = min(x1, b);
    if (t1 <= t0) return;
    final tunel = Rect.fromLTRB(t0, _techoMina, t1, 12);
    _c.drawRect(tunel, Paint()..shader = Gradient.linear(const Offset(0, _techoMina), const Offset(0, 12), const [Color(0xff2a1810), Color(0xff4a2c1a), Color(0xff3a2014)], const [0, .55, 1]));
    // Las piedras de la pared, en mosaico.
    const tb = Rect.fromLTWH(0, 0, 520, 320);
    final roca = _sprite('rocaMina', tb, .6, (c) {
      final r = Random(23);
      for (var k = 0; k < 80; k++) {
        final o = Offset(r.nextDouble() * 520, r.nextDouble() * 320), rad = 10 + r.nextDouble() * 26;
        c.drawOval(Rect.fromCenter(center: o, width: rad * 2, height: rad * 1.4), Paint()..shader = Gradient.radial(o.translate(-rad * .3, -rad * .3), rad * 1.3, [Color.fromRGBO(130, 84, 54, .55), Color.fromRGBO(50, 28, 16, .55)]));
      }
      // Vetas doradas en la roca.
      for (var k = 0; k < 7; k++) {
        final o = Offset(r.nextDouble() * 520, r.nextDouble() * 320);
        c.drawLine(o, o + Offset(30 + r.nextDouble() * 40, 8 - r.nextDouble() * 16), Paint()
          ..strokeWidth = 2.2
          ..color = const Color(0xaaf0c040));
      }
    });
    _c.save();
    _c.clipRect(tunel);
    for (var x = (t0 / 520).floor() * 520.0; x < t1; x += 520) {
      _pegar(roca, Rect.fromLTWH(x, _techoMina, 520, 320));
    }
    _c.restore();
    // La tubería y el cable del techo.
    _c.drawLine(Offset(t0, _techoMina + 24), Offset(t1, _techoMina + 24), Paint()
      ..strokeWidth = 9
      ..color = const Color(0xff5a5a5e));
    final cable = Path()..moveTo(t0, _techoMina + 40);
    for (var x = (t0 / 150).floor() * 150.0; x < t1 + 150; x += 150) {
      cable.quadraticBezierTo(x + 75, _techoMina + 56, x + 150, _techoMina + 40);
    }
    _c.drawPath(cable, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xff1a1a1a));
    // Los arcos de madera y los faroles.
    const ab = Rect.fromLTRB(-140, -340, 156, 4);
    final arco = _sprite('arcoMina', ab, .8, (c) => dibujarArcoMina(Pincel(c, 1), -_techoMina));
    for (var x = (t0 / _cadaArco).floor() * _cadaArco; x < t1 + 140; x += _cadaArco) {
      if (x < a + 60 || x > b - 60) continue;
      _pegar(arco, ab.shift(Offset(x, 0)));
      _c.save();
      _c.translate(x + _cadaArco / 2, -190);
      dibujarFarolMina(Pincel(_c, 1), t: _t + x);
      _c.restore();
    }
  }

  /// Los rieles de la mina, el riel roto (un foso oscuro) y los derrumbes.
  void _rielesMina(Mundo m, double x0, double x1) {
    final (a, b) = m.nivel.mina!;
    final t0 = max(x0, a - 120), t1 = min(x1, b + 120);
    if (t1 <= t0) return;
    final huecos = m.huecos.where((h) => !h.agua).toList();
    bool roto(double x) => huecos.any((h) => x > h.a - 6 && x < h.b + 6);
    // Los durmientes.
    for (var x = (t0 / 34).floor() * 34.0; x < t1; x += 34) {
      if (roto(x) || roto(x + 22)) continue;
      _c.drawRect(Rect.fromLTWH(x, 2, 22, 9), Paint()..color = const Color(0xff5a3a20));
    }
    // Los fosos del riel roto.
    for (final h in huecos) {
      if (h.b < t0 || h.a > t1) continue;
      _c.drawRect(Rect.fromLTRB(h.a, -2, h.b, 440), Paint()..shader = Gradient.linear(const Offset(0, 0), const Offset(0, 160), const [Color(0xff1a0e08), Color(0xff000000)]));
      for (final (e, s) in [(h.a, 1.0), (h.b, -1.0)]) {
        // El riel doblado hacia el foso.
        _c.drawLine(Offset(e - s * 30, -3), Offset(e + s * 8, 14), Paint()
          ..strokeWidth = 5
          ..color = const Color(0xff9a9aa4));
      }
    }
    // El riel.
    var desde = t0;
    for (final h in [...huecos.where((h) => h.b > t0 && h.a < t1), Hueco(t1, t1)]) {
      final hasta = min(h.a, t1);
      if (hasta > desde) {
        _c.drawLine(Offset(desde, -2), Offset(hasta, -2), Paint()
          ..strokeWidth = 5
          ..color = const Color(0xffb0b0ba));
        _c.drawLine(Offset(desde, -4), Offset(hasta, -4), Paint()
          ..strokeWidth = 1.4
          ..color = const Color(0xffe8e8f0));
      }
      desde = max(desde, h.b);
    }
    // Los derrumbes.
    for (final r in m.nivel.rocasMina) {
      if (r < x0 - 80 || r > x1 + 80) continue;
      const db = Rect.fromLTRB(-64, -88, 64, 6);
      _pegar(_sprite('derrumbe', db, 1, (c) => dibujarDerrumbe(Pincel(c, 1))), db.shift(Offset(r, 0)));
    }
    // El carrito estacionado en la entrada, esperando al jugador.
    if (m.x < a - 2 && a > x0 - 100 && a < x1 + 100) {
      _c.save();
      _c.translate(a + 50, 0);
      dibujarCarrito(Pincel(_c, 1), rueda: 0, faro: false);
      _c.restore();
    }
  }

  /// Los pozos de agua dorada. [atras]: las paredes, el agua, el fondo y la pepita (antes del
  /// jugador); si no, la superficie y el tinte del agua por encima (el jugador queda adentro).
  void _pozosMin(Mundo m, double x0, double x1, {required bool atras}) {
    for (final (k, c) in m.nivel.canales.indexed) {
      if (c.b < x0 || c.a > x1) continue;
      final p = m.postes[k];
      final agua = Rect.fromLTRB(c.a, 6, c.b, fondoCanal + 18);
      if (!atras) {
        // El tinte del agua sobre lo que está adentro y la superficie que brilla.
        _c.drawRect(agua, Paint()..shader = Gradient.linear(const Offset(0, 6), const Offset(0, fondoCanal + 18), const [Color(0x40ffd060), Color(0x55a06818)]));
        final o = Path()..moveTo(c.a, 14);
        for (var x = c.a; x <= c.b; x += 8) {
          o.lineTo(x, 9 + sin(x * .05 + _t * 2.2) * 2.5);
        }
        o
          ..lineTo(c.b, 14)
          ..close();
        _c.drawPath(o, Paint()..color = const Color(0xccffe8a0));
        for (var q = 0; q < 4; q++) {
          final x = c.a + 30 + ((q * 71 + _t * 18) % (c.b - c.a - 60));
          _c.drawLine(Offset(x, 11), Offset(x + 26, 11), Paint()
            ..strokeWidth = 2
            ..color = const Color(0x99ffffff));
        }
        continue;
      }
      // Las paredes del pozo: tierra roja con raíces.
      _c.drawRect(Rect.fromLTRB(c.a - 2, -2, c.b + 2, fondoCanal + 60), Paint()..color = const Color(0xff6a2c16));
      // El agua dorada, del color del oro de la tierra.
      _c.drawRect(agua, Paint()..shader = Gradient.linear(const Offset(0, 6), const Offset(0, fondoCanal + 18), const [Color(0xffe8b448), Color(0xffb8822a), Color(0xff6a4414)], const [0, .45, 1]));
      // Rayos de sol que bajan por el agua.
      _c.save();
      _c.clipRect(agua);
      for (var q = 0; q < 4; q++) {
        final x = c.a + (q + .5) * (c.b - c.a) / 4 + sin(_t * .7 + q) * 14;
        _c.drawPath(
          Path()..addPolygon([Offset(x - 10, 8), Offset(x + 14, 8), Offset(x + 56, fondoCanal + 18), Offset(x + 10, fondoCanal + 18)], true),
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = Gradient.linear(const Offset(0, 8), const Offset(0, fondoCanal), const [Color(0x40fff0b0), Color(0x00fff0b0)]),
        );
      }
      // Reflejos que se mueven en el agua (cáusticas).
      for (var q = 0; q < 14; q++) {
        final x = c.a + (q * 53.3 + sin(_t + q) * 10) % (c.b - c.a), y = 40 + (q * 37 % 170.0);
        _c.drawOval(Rect.fromCenter(center: Offset(x, y + sin(_t * 1.6 + q) * 4), width: 26, height: 5), Paint()..color = const Color(0x30fff4c0));
      }
      // Burbujas que suben.
      for (var q = 0; q < 6; q++) {
        final u = (_t * .3 + q / 6) % 1;
        _c.drawCircle(Offset(c.a + 30 + q * (c.b - c.a - 60) / 5 + sin(_t * 3 + q) * 5, fondoCanal - u * (fondoCanal - 20)), 2.4 + q % 3, Paint()..color = const Color(0x55fffbe0));
      }
      _c.restore();
      // El fondo: barro con chispitas de oro.
      final fondo = Path()..moveTo(c.a, fondoCanal + 20);
      for (var x = c.a; x <= c.b; x += 10) {
        fondo.lineTo(x, fondoCanal - 4 - sin((x - c.a) / (c.b - c.a) * pi) * 14 + sin(x * .3) * 2);
      }
      fondo
        ..lineTo(c.b, fondoCanal + 20)
        ..close();
      _c.drawPath(fondo, Paint()..color = const Color(0xff7a4a1c));
      for (var q = 0; q < 12; q++) {
        final x = c.a + 12 + (q * 29.7) % (c.b - c.a - 24);
        final br = .5 + .5 * sin(_t * 4 + q * 1.9);
        _c.drawCircle(Offset(x, fondoCanal - 2 + (q % 3) * 4), 1.4 + br, Paint()..color = Color.fromRGBO(255, 230, 120, .4 + br * .5));
      }
      // La pepita (el objetivo), o el brillo de cuando se acaba de sacar.
      if (!p.listo) {
        _c.save();
        _c.translate(p.x, fondoCanal - 22);
        _c.scale(1.15);
        dibujarPepita(Pincel(_c, 1), t: _t + k);
        _c.restore();
      } else if (p.apagado < 2) {
        _brillo(p.x, fondoCanal - 40 - p.apagado * 60, 70 * (1 - p.apagado / 2), const Color(0xaaffe070));
      }
      // Las orillas: tierra erosionada con raíces y piedras.
      for (final (e, s) in [(c.a, 1.0), (c.b, -1.0)]) {
        _c.drawPath(
          Path()
            ..moveTo(e - s * 26, -2)
            ..quadraticBezierTo(e + s * 12, 2, e + s * 6, 40)
            ..lineTo(e - s * 2, 60)
            ..lineTo(e - s * 26, 60)
            ..close(),
          Paint()..color = const Color(0xffc8642e),
        );
        _c.drawLine(Offset(e, 12), Offset(e + s * 18, 46), Paint()
          ..strokeWidth = 2
          ..color = const Color(0xff5a3a1e));
        Pincel(_c, 1).bola(e - s * 14, -3, 11, 7, 0x9a8070);
      }
    }
  }

  /// La flecha dorada sobre el próximo pozo con pepita.
  void _avisoPozos(Mundo m) {
    for (final p in m.postes) {
      if (p.listo || (p.x - m.x).abs() > 900 || m.enPozo) continue;
      final y = -150 + sin(_t * 4) * 10;
      _brillo(p.x, y, 50, const Color(0x66ffd040));
      _c.drawPath(
        Path()..addPolygon([Offset(p.x - 18, y - 14), Offset(p.x + 18, y - 14), Offset(p.x, y + 12)], true),
        Paint()..color = const Color(0xffffd040),
      );
      _c.drawPath(
        Path()..addPolygon([Offset(p.x - 18, y - 14), Offset(p.x + 18, y - 14), Offset(p.x, y + 12)], true),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = const Color(0xff7a4a08),
      );
      break;
    }
  }

  // ------------------------------------------------------------ Lo de adelante

  void _frenteMinas(Mundo m) {
    final r = Rect.fromLTWH(-20, -300, _w + 40, altoVista + 600);
    final (a, b) = m.nivel.mina!;
    final sa = a - camX, sb = b - camX;
    final enTunel = sb > -40 && sa < _w + 40;
    if (enTunel) _oscuridadMina(m, sa, sb);
    // La luz dorada del sol (no entra a la mina).
    _c.save();
    if (enTunel) _c.clipRect(Rect.fromLTRB(sa < 0 ? max(-20, sb) : -20, -300, sa > 0 ? sa : _w + 40, altoVista + 300));
    if (!enTunel || sa > 0 || sb < _w) {
      _c.drawRect(r, Paint()
        ..blendMode = BlendMode.plus
        ..shader = Gradient.radial(Offset(_w * .82, 60), _w * .9, const [Color(0x30ffd890), Color(0x00ffc060)]));
      // Polvo dorado en el aire.
      if (!ligero) {
        for (var k = 0; k < 22; k++) {
          final x = (k * 151.3 + _t * (30 + k % 4 * 18) - camX * .15) % (_w + 100) - 50;
          final y = ySuelo - 60 + (k * 41 % 260) - 200 + sin(_t * 1.7 + k) * 12;
          _c.drawCircle(Offset(x, y), 1.4 + k % 3 * .7, Paint()..color = const Color(0x88ffe8a0));
        }
      }
    }
    _c.restore();
    _c.drawRect(r, Paint()..shader = Gradient.radial(Offset(_w / 2, altoVista / 2), _w * .7, const [Color(0x00000000), Color(0x00000000), Color(0x40100800)], const [0, .62, 1]));
  }

  /// Dentro de la mina todo está oscuro: solo alumbran los faroles de las paredes, el faro del
  /// carrito, los disparos y los ojos rojos de las ratas.
  void _oscuridadMina(Mundo m, double sa, double sb) {
    final (a, b) = m.nivel.mina!;
    final caja = Rect.fromLTRB(max(-20, sa - 300), -300, min(_w + 20, sb + 300), altoVista + 300);
    _c.saveLayer(caja, Paint());
    // La oscuridad entra poco a poco por la bocamina y se va en la salida.
    _c.drawRect(
      caja,
      Paint()
        ..shader = Gradient.linear(
          Offset(sa - 60, 0),
          Offset(sb + 60, 0),
          const [Color(0x00060308), Color(0xf2060308), Color(0xf2060308), Color(0x00060308)],
          [0, 280 / (sb - sa + 120), 1 - 280 / (sb - sa + 120), 1],
        ),
    );
    _c.save();
    _c.translate(-camX, ySuelo);
    const hb = Rect.fromLTWH(-64, -64, 128, 128);
    final halo = _sprite('luz', hb, 1, (c) {
      c.drawCircle(Offset.zero, 64, Paint()..shader = Gradient.radial(Offset.zero, 64, const [Color(0xffffffff), Color(0xb0ffffff), Color(0x00ffffff)], const [0, .5, 1]));
    });
    void luz(double x, double y, double rad, [double f = 1]) {
      if (x + rad < camX || x - rad > camX + _w) return;
      _pegar(halo, Rect.fromCircle(center: Offset(x, y), radius: rad), Paint()
        ..blendMode = BlendMode.dstOut
        ..color = Color.fromRGBO(0, 0, 0, f));
    }

    for (var x = (camX / _cadaArco).floor() * _cadaArco + _cadaArco / 2; x < camX + _w + 300; x += _cadaArco) {
      if (x < a + 60 || x > b - 60) continue;
      luz(x + 20, -196, 230 + sin(_t * 9 + x) * 6, .9);
    }
    luz(m.x, m.y - 60, 210, .8);
    if (m.muerto < 0 && m.enVagon) {
      // El faro del carrito alumbra el riel por delante.
      _c.drawPath(
        Path()
          ..moveTo(m.x + 58, m.y - 70)
          ..lineTo(m.x + 640, m.y - 230)
          ..quadraticBezierTo(m.x + 700, m.y - 60, m.x + 640, m.y + 40)
          ..close(),
        Paint()
          ..blendMode = BlendMode.dstOut
          ..shader = Gradient.radial(Offset(m.x + 58, m.y - 70), 660, const [Color(0xee000000), Color(0x88000000), Color(0x00000000)], const [0, .5, 1]),
      );
    }
    for (final p in m.proyectiles) {
      luz(p.x, p.y, p.tipo == TipoProy.tiro ? 46 : 80, .8);
    }
    for (final g in m.mangos) {
      if (!g.tomado && m.dentroMina(g.x)) luz(g.x, g.y, 46, .6);
    }
    for (final p in m.particulas) {
      luz(p.x, p.y, 30, .5);
    }
    _c.restore();
    _c.restore();
    // El color cálido de los faroles y los ojos de las ratas, por encima.
    for (var x = (camX / _cadaArco).floor() * _cadaArco + _cadaArco / 2; x < camX + _w + 300; x += _cadaArco) {
      if (x < a + 60 || x > b - 60) continue;
      _brillo(x + 20 - camX, ySuelo - 196, 120, const Color(0x55ff9a40));
    }
    if (m.enVagon && m.muerto < 0) _brillo(m.x + 58 - camX, ySuelo + m.y - 70, 40, const Color(0xaafff0b0));
    for (final i in m.iguanas) {
      if (!i.viva || i.especie != 'rataMina' || (i.x - camX - _w / 2).abs() > _w) continue;
      final o = Offset(i.x - camX + i.dir * 30, ySuelo + i.y - 84);
      _brillo(o.dx, o.dy, 12, const Color(0xccff2a1a));
    }
  }

  // ------------------------------------------------------------ Animales

  /// Las ratas armadas, los hermanos Ratazo y las guacamayas; false = de los de siempre.
  bool _animalMinas(Mundo m, Iguana i) {
    if (i.tipo == Tipo.guacamaya) {
      _guacamaya(i);
      return true;
    }
    if (i.tipo != Tipo.jefe && !i.especie.startsWith('rata')) return false;
    final jefe = i.tipo == Tipo.jefe;
    final e = jefe ? 1.6 : .92;
    final pared = jefe && (i.estado == 'trepa' || i.estado == 'acecha');
    final aire = i.vy != 0 || (jefe && (i.estado == 'clava' || i.estado == 'salta'));
    if (i.viva && !pared && !aire && i.especie != 'rataArbol') _sombra(i.x, jefe ? 150 : 74);
    // La pose: caminando, apuntando o disparando.
    final apunta = const {'apunta', 'dispara'}.contains(i.estado) || i.especie == 'rataArbol';
    final mueve = !apunta && !aire && i.viva && const {'patrulla', 'carga', 'corre', 'trepa'}.contains(i.estado);
    final fog = i.boca > .5;
    const ciclo = 2 * pi;
    final q = mueve ? (i.t * (jefe ? 2.4 : 1.9) % 1 * 16).floor() % 16 : 0;
    _c.save();
    _c.translate(i.x, i.y);
    if (pared) {
      // Trepa erguida, de cara a la roca: pies y manos contra la pared, un poco inclinada
      // hacia ella. El dibujo mira a la derecha; se voltea para mirar a su pared.
      final haciaPared = i.x < (m.inicioJefe + m.finArena) / 2 ? -1.0 : 1.0;
      _c.translate(-haciaPared * 58, 0);
      _c.scale(haciaPared, 1);
      _c.rotate(.14 + (i.estado == 'trepa' ? sin(_t * 14) * .05 : 0));
    } else {
      _c.scale(i.dir.toDouble(), 1);
      if (aire && i.viva) _c.rotate((i.vy / 1400).clamp(-.5, .5) * .6);
    }
    if (!i.viva) {
      if (jefe) {
        _c.rotate(-pi / 2 * min(1, i.caida * 3));
      } else {
        _c.rotate(i.caida * 7);
      }
    }
    _c.scale(e);
    const b = Rect.fromLTRB(-110, -125, 110, 8);
    final im = _sprite('rataMin/$jefe/$q/$apunta/$fog/${!i.viva}', b, jefe ? 1.4 : 1.1, (c) {
      dibujarRataMinera(Pincel(c, 1), paso: q / 16 * ciclo, corre: mueve ? 1 : 0, apunta: apunta ? 1 : 0, fogonazo: fog ? 1 : 0, boca: fog || (jefe && apunta) ? 1 : 0, jefe: jefe, muerta: !i.viva, t: q / 16 * ciclo);
    });
    final mareada = jefe && i.estado == 'mareada';
    _pegar(im, b, mareada ? (Paint()..colorFilter = const ColorFilter.mode(Color(0xffd8c8ff), BlendMode.modulate)) : null);
    _c.restore();
    if (mareada) {
      // Estrellitas de mareo.
      for (var k = 0; k < 3; k++) {
        final a = _t * 5 + k * 2.1;
        _brillo(i.x + cos(a) * 40, i.y - 190 + sin(a) * 10, 10, const Color(0xccfff080));
      }
    }
    if (jefe && i.viva && i.vida < m.vidaFuriaJefe) _brillo(i.x, i.y - 90, 120, Color.fromRGBO(255, 60, 30, .18 + .1 * sin(_t * 8)));
    if (i.golpe > 0) _brillo(i.x, i.y - i.alto * .5, jefe ? 140 : 70, const Color(0xaafff6d0));
    return true;
  }

  /// La bala de una rata: una estela corta y brillante.
  void _tiroMina(Proyectil p) {
    final d = Offset(p.vx, p.vy) / max(1.0, sqrt(p.vx * p.vx + p.vy * p.vy));
    final o = Offset(p.x, p.y);
    _c.drawLine(o - d * 26, o, Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..shader = Gradient.linear(o - d * 26, o, const [Color(0x00ffb040), Color(0xffffe8a0)]));
    _c.drawCircle(o, 3.2, Paint()..color = const Color(0xffffffff));
    _brillo(p.x, p.y, 16, const Color(0x88ffc060));
  }

  /// Las dos barras de vida de los hermanos Ratazo.
  void _hudRatazos(Mundo m) {
    final js = m.iguanas.where((i) => i.tipo == Tipo.jefe).toList();
    if (!m.enJefe || js.every((j) => !j.viva)) return;
    texto(_c, m.nivel.jefe, Offset(_w / 2, 62), 20, al: TextAlign.center, color: const Color(0xffffd8a0));
    for (final (k, j) in js.indexed) {
      final b = Rect.fromLTWH(_w / 2 - 236 + k * 242, 78, 230, 18);
      _c.drawRRect(RRect.fromRectAndRadius(b.inflate(3), const Radius.circular(12)), Paint()..color = const Color(0xbb000000));
      if (!j.viva) continue;
      _c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(b.left, b.top, b.width * j.vida.clamp(0, m.vidaMaxJefe) / m.vidaMaxJefe, 18), const Radius.circular(9)),
        Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, const [Color(0xffffc040), Color(0xffc06010)]),
      );
    }
  }
}
