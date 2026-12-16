part of 'pintor.dart';

/// Mundo 10, segunda parte del dibujo: el suelo, el decorado, las guayas, los obstáculos, los
/// aros, el jugador, el cóndor, la laguna y el clima.
extension PintorHuida2 on Pintor {
  /// Color del suelo de cada tramo: (de arriba, de abajo, del borde).
  static (int, int, int) _sueloDe(Tramo t) => switch (t) {
    Tramo.cumbre || Tramo.nevada || Tramo.estacion => (0xe8f0fa, 0x8a9aae, 0xffffff),
    Tramo.guayas => (0x8a8e96, 0x3a3e48, 0xe8f0fa),
    Tramo.llegada || Tramo.pueblo => (0x6a8a48, 0x3a3020, 0xb8b2a8),
    Tramo.paramo => (0x9aa04a, 0x5a5030, 0xc8c870),
    Tramo.bajada => (0x5a8a3a, 0x3a2c1c, 0x7aaa4a),
    Tramo.laguna => (0x4a8a3a, 0x2a2418, 0x6aaa4a),
  };

  void _sueloHuida(Mundo m, Huida k, double x0, double x1) {
    // Un pedazo por tramo.
    var a = (x0 / 32).floor() * 32.0;
    while (a < x1) {
      final t = k.tramo(a + 1);
      final fin = t == Tramo.laguna ? x1 : min(x1, k.montana.fin(t)); // Más allá del final, todo es laguna.
      final arriba = <Offset>[];
      for (var x = a;; x += 32) {
        final xx = min(x, fin);
        arriba.add(Offset(xx, _d(xx) + _hondo(k, xx)));
        if (xx >= fin) break;
      }
      final (c1, c2, borde) = _sueloDe(t);
      final top = arriba.map((o) => o.dy).reduce(min), abajo = arriba.map((o) => o.dy).reduce(max) + 1200;
      final path = Path()..addPolygon([...arriba, Offset(arriba.last.dx + 1, abajo), Offset(arriba.first.dx - 1, abajo)], true);
      _c.drawPath(path, Paint()
        ..shader = Gradient.linear(Offset(0, top), Offset(0, top + 520), [Color(0xff000000 | c1), Color(0xff000000 | c2)]));
      // El borde: nieve, empedrado o hierba.
      final calle = t == Tramo.pueblo || t == Tramo.llegada;
      _c.drawPoints(PointMode.polygon, arriba, Paint()
        ..strokeWidth = calle ? 10 : 7
        ..strokeCap = StrokeCap.round
        ..color = Color(0xff000000 | borde));
      if (calle) {
        // La calle empedrada: una franja de piedra sobre la tierra.
        _c.drawPoints(PointMode.polygon, [for (final o in arriba) o + const Offset(0, 30)], Paint()
          ..strokeWidth = 58
          ..color = const Color(0xff9a948a));
        _c.drawPoints(PointMode.polygon, [for (final o in arriba) o + const Offset(0, 60)], Paint()
          ..strokeWidth = 5
          ..color = const Color(0xff6a645a));
        // Piedras de la calle.
        for (var x = (a / 46).ceil() * 46.0; x < fin; x += 46) {
          _c.drawOval(Rect.fromLTWH(x, _d(x) + 10 + (x / 46).round() % 2 * 10, 38, 12), Paint()..color = const Color(0x26000000));
        }
      } else if (t == Tramo.paramo || t == Tramo.bajada || t == Tramo.laguna) {
        final pasto = Paint()
          ..strokeWidth = 3
          ..color = Color(0xff000000 | (t == Tramo.paramo ? 0xb8b860 : 0x6aa040));
        for (var x = (a / 28).ceil() * 28.0; x < fin; x += 28) {
          final y = _d(x), h = 10 + (x * 7 % 13);
          _c.drawLine(Offset(x, y + 2), Offset(x + 4, y - h), pasto);
        }
      }
      a = fin;
    }
    // Las grietas: hondas y oscuras, con el borde de nieve.
    for (final h in k.brechas) {
      if (h.b < x0 || h.a > x1) continue;
      final ya = _d(h.a), yb = _d(h.b);
      _c.drawPath(
        Path()..addPolygon([Offset(h.a, ya - 3), Offset(h.b, yb - 3), Offset(h.b - 20, yb + 420), Offset(h.a + 20, ya + 420)], true),
        Paint()..shader = Gradient.linear(Offset(0, ya), Offset(0, ya + 300), [const Color(0xff2a3448), const Color(0xff05070c)]),
      );
      for (final (x, y) in [(h.a, ya), (h.b, yb)]) {
        _c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 46, height: 18), Paint()..color = const Color(0xffe8f0fa));
      }
    }
  }

  // --- El decorado -----------------------------------------------------------------------------------

  /// Un sprite del decorado (hecho una vez) puesto en [x] sobre la montaña. [modo]: 0 vertical,
  /// 1 apoyado en la ladera (se inclina con ella). [cim]: construcción con cimiento, que se
  /// apoya en el punto más alto de su terreno y rellena lo que baja. [bruma]: lo lejano.
  void _cosa(String n, Rect b, double x, void Function(Pincel) f,
      {double dy = 0, double esc = 1, double alfa = 1, int modo = 0, double bruma = 0, (double, double)? cim}) {
    final k = _m.huida!;
    final im = _sprite('hu_$n', b, 1, (c) => f(Pincel(c, 1, n.hashCode & 0xff)));
    final base = cim == null ? _d(x) + dy : min(_d(x + cim.$1 * esc), _d(x + cim.$2 * esc)) + dy;
    _c.save();
    _c.translate(x, base);
    if (modo == 1) _c.rotate(atan(k.inclinacion(x)));
    if (esc != 1) _c.scale(esc);
    if (bruma < .01) {
      _mancha(Rect.fromCenter(center: const Offset(0, 5), width: b.width * .85, height: 26), const Color(0x66000000), mezcla: BlendMode.srcOver);
    }
    if (cim != null) {
      // El cimiento de piedra: llena hasta el suelo de los dos lados.
      final (l, r) = cim;
      final yl = (_d(x + l * esc) - base) / esc, yr = (_d(x + r * esc) - base) / esc;
      final pie = Path()..addPolygon([Offset(l - 8, -8), Offset(r + 8, -8), Offset(r + 8, yr + 34), Offset(l - 8, yl + 34)], true);
      _c.drawPath(pie, Paint()
        ..shader = Gradient.linear(Offset(0, -8), Offset(0, max(yl, yr) + 34), const [Color(0xff9a8e7a), Color(0xff4e4438)]));
      for (var q = l; q < r; q += 34) {
        _c.drawLine(Offset(q, -6), Offset(q + 12, max(yl, yr) + 30), Paint()
          ..strokeWidth = 2
          ..color = const Color(0x33000000));
      }
    }
    Paint? q;
    if (bruma > .01 || alfa < 1) {
      q = Paint()..color = Color.fromRGBO(255, 255, 255, alfa);
      if (bruma > .01) q.colorFilter = ColorFilter.mode(Color.fromRGBO(206, 216, 230, bruma), BlendMode.srcATop);
    }
    _pegar(im, b, q);
    if (cim == null && bruma < .01 && k.tramo(x) != Tramo.pueblo && k.tramo(x) != Tramo.llegada) {
      // El pie hundido en el suelo: un montículo del color del terreno.
      _c.drawOval(Rect.fromCenter(center: const Offset(0, 7), width: b.width * .5, height: 22), Paint()..color = Color(0xf0000000 | PintorHuida2._sueloDe(k.tramo(x)).$1));
    }
    _c.restore();
  }

  bool _ve(double x0, double x1, double x, double w) => x + w > x0 && x < x1;

  /// Los lugares de Mucuchíes y del páramo.
  List<(double, String)> _lugares(Montana mt) {
    final p = mt.fin(Tramo.llegada), q = mt.fin(Tramo.pueblo);
    return [(p + 2600, 'iglesia'), (p + 9600, 'plaza'), (p + 17000, 'capilla'), (q + 7600, 'casita'), (q + 21000, 'casita')];
  }

  bool _libre(Montana mt, double x, double w) => _lugares(mt).every((l) => x + w < l.$1 - 320 || x > l.$1 + 640);

  /// Hay un obstáculo cerca: ahí no se pone decorado, para que no se confunda.
  bool _junto(Huida k, double x, double w) => k.estorbos.any((o) => o.x < x + w + 90 && o.x + o.w > x - 90);

  /// Lo de más atrás: árboles lejanos, casitas y los lugares de verdad. Se dibuja antes que el
  /// suelo, así que todo queda plantado en él; y con bruma, para que se vea que es fondo.
  void _decoradoAtras(Mundo m, Huida k, double x0, double x1) {
    final mt = k.montana;
    for (var i = (x0 / 240).floor() - 2; i < x1 / 240; i++) {
      final x = i * 240.0 + (i * 97 % 110);
      if (x < 400 || k.enGuayas(x)) continue;
      final t = k.tramo(x), v = i * 7919 % 5;
      switch (t) {
        case Tramo.cumbre || Tramo.nevada:
          if (v < 3 && !_junto(k, x, 120)) _cosa('pinoN$v', const Rect.fromLTWH(-100, -310, 200, 314), x, (p) => dibujarPino(p, 260.0 + v * 30, nieve: true), dy: 4, esc: .8, bruma: .3);
        case Tramo.pueblo || Tramo.llegada:
          if (v.isEven && _libre(mt, x, 260) && !_junto(k, x, 260)) {
            final w = 200.0 + v * 30, pared = const [0xf0ece0, 0xe8d8b8, 0xd8e0e8, 0xf0dcc8, 0xe0e8d0][v];
            _cosa('casa$v', Rect.fromLTWH(-30, -330, w + 60, 334), x + 80, (p) => dibujarCasaAndina(p, w, 190.0 + v * 12, pared: pared), dy: 6, esc: .6, bruma: .4);
          }
        case Tramo.paramo:
          // Dos filas de frailejones: la de lejos, chica y entre la bruma, y la de cerca.
          final far = i * 31 % 3;
          // Una tercera fila, diminuta y casi perdida en la bruma, llena el fondo.
          if (!_junto(k, x + 60, 60)) {
            _cosa('fraiM${i % 2}', const Rect.fromLTWH(-60, -280, 120, 284), x + 60, (p) => dibujarFrailejon(p, 170.0 + i % 2 * 25, flores: i % 2 == 1), dy: 4, esc: .34, bruma: .62, alfa: .85);
          }
          if (far != 0 && !_junto(k, x + 120, 100)) {
            _cosa('fraiL$far', const Rect.fromLTWH(-60, -280, 120, 284), x + 120, (p) => dibujarFrailejon(p, 190.0 + far * 15, flores: far == 2), dy: 4, esc: .5, bruma: .5);
          }
          if (v < 4 && !_junto(k, x, 100)) {
            _cosa('frai$v', const Rect.fromLTWH(-60, -320, 120, 324), x, (p) => dibujarFrailejon(p, 210.0 + v * 22, flores: v != 1), dy: 4, esc: .9, bruma: .22);
          }
        case Tramo.bajada || Tramo.laguna:
          if (v < 3 && x < mt.orilla - 300 && !_junto(k, x, 200)) {
            _cosa('arbol$v', const Rect.fromLTWH(-200, -440, 400, 444), x, (p) => dibujarArbolAndino(p, 360.0 + v * 40, col: const [0x3f7a33, 0x4a8a3a, 0x356a2c][v]), dy: 6, esc: .8, bruma: .35);
          }
        default:
      }
    }
    final est = mt.fin(Tramo.nevada);
    if (_ve(x0, x1, est - 200, 1200)) {
      _cosa('baranda', const Rect.fromLTWH(-10, -90, 920, 94), est - 150, (p) => dibujarBarandaVidrio(p, 900), dy: 2);
      _cosa('virgen', const Rect.fromLTWH(-100, -330, 200, 334), est + 320, dibujarVirgen, dy: 2);
    }
    final ga = k.guayaA;
    if (_ve(x0, x1, ga - 760, 900)) _cosa('espejo', const Rect.fromLTWH(-40, -620, 900, 624), ga - 700, dibujarEstacionEspejo, dy: 2);
    if (_ve(x0, x1, k.guayaB - 120, 720)) _cosa('baja', const Rect.fromLTWH(-60, -340, 720, 344), k.guayaB - 80, dibujarEstacionBaja, dy: 2);
    for (final (x, n) in _lugares(mt)) {
      if (!_ve(x0, x1, x - 300, 700)) continue;
      switch (n) {
        case 'iglesia':
          _cosa('iglesia', const Rect.fromLTWH(-20, -600, 340, 604), x, dibujarIglesiaBlanca, dy: 6, cim: (0, 300));
        case 'plaza':
          for (final dx in [-240.0, 240.0]) {
            _cosa('palma', const Rect.fromLTWH(-130, -470, 260, 474), x + dx, (p) => dibujarPalmaReal(p, 380), dy: 4);
          }
          _cosa('bolivar', const Rect.fromLTWH(-120, -440, 240, 444), x, dibujarBolivarEcuestre, dy: 4, cim: (-110, 110));
        case 'capilla':
          _cosa('capilla', const Rect.fromLTWH(-10, -380, 240, 384), x, dibujarCapillaPiedra, dy: 6, cim: (0, 220));
        case 'casita':
          _cosa('casita', const Rect.fromLTWH(-30, -230, 280, 234), x, dibujarCasaParamo, dy: 6, cim: (0, 220));
          // Humo de la chimenea.
          for (var q = 0; q < 5; q++) {
            final u = (_t * .25 + q / 5) % 1;
            _mancha(Rect.fromCenter(center: Offset(x + 165 + u * 60, _d(x) - 230 - u * 160), width: 40 + u * 70, height: 30 + u * 50),
                Color.fromRGBO(240, 240, 240, .5 * (1 - u)), mezcla: BlendMode.srcOver);
          }
      }
    }
    // Los árboles de los monos (en la rama de la derecha se sienta el mono).
    for (final x in mt.monos) {
      if (!_ve(x0, x1, x - 200, 500)) continue;
      _cosa('arbolMono', const Rect.fromLTWH(-200, -470, 420, 474), x, (p) {
        p.caja(-14, -300, 28, 302, 0x5a3c22, a: 1.3, z: .55);
        p.rama(const Offset(0, -200), const Offset(150, -214), 11, 6, 0x5a3c22);
        p.rama(const Offset(0, -230), const Offset(-120, -260), 9, 5, 0x5a3c22);
        p.copa(0, -340, 170, 110, 0x3f7a33, 500);
      }, dy: 6);
    }
  }

  /// La calle de Mucuchíes: casas coloniales grandes y juntas, a ras de la calle, para que se
  /// pase entre ellas (el jugador corre por delante de sus paredes).
  void _casasCalle(Mundo m, Huida k, double x0, double x1) {
    final mt = k.montana, ini = mt.fin(Tramo.llegada) + 250, fin = mt.fin(Tramo.pueblo) - 200;
    var x = ini, i = 0;
    while (x < min(fin, x1)) {
      final v = (i * 7919 + 13) % 5, w = 200.0 + v * 28, esc = 1.3 + (i % 3) * .08, ancho = (w + 20) * esc;
      if (x + ancho > x0 && _libre(mt, x, ancho)) {
        final pared = const [0xf0ece0, 0xe8d8b8, 0xd8e0e8, 0xf0dcc8, 0xe0e8d0][v];
        _cosa('casaC$v', Rect.fromLTWH(-30, -330, w + 60, 334), x, (p) => dibujarCasaAndina(p, w, 190.0 + v * 12, pared: pared, chimenea: v == 1), esc: esc, dy: 4, cim: (0, w));
      }
      x += ancho + 24 + (i * 53 % 70);
      i++;
    }
  }

  /// Delante del fondo: faroles de la calle; y en la cumbre, el nido, la roca y el busto.
  void _decoradoMedio(Mundo m, Huida k, double x0, double x1) {
    final mt = k.montana;
    _casasCalle(m, k, x0, x1);
    for (var i = (x0 / 700).floor() - 1; i < x1 / 700; i++) {
      final x = i * 700.0 + 300;
      if (k.tramo(x) != Tramo.pueblo || !_libre(mt, x, 60) || _junto(k, x, 60)) continue;
      _cosa('farol', const Rect.fromLTWH(-40, -280, 80, 284), x, dibujarFaroColonial, dy: 2);
    }
    // La cumbre del Pico Bolívar: el precipicio de roca detrás del nido, el nido y el busto.
    if (x0 < 1600) {
      _c.drawPath(
        Path()..addPolygon(const [Offset(176, 2), Offset(120, 80), Offset(140, 200), Offset(50, 330), Offset(80, 520), Offset(-60, 900), Offset(-60, 1400), Offset(260, 1400), Offset(250, 40)], true),
        Paint()..shader = Gradient.linear(const Offset(0, 0), const Offset(0, 900), [const Color(0xff6a6670), const Color(0xff2a2830)]),
      );
      _cosa('cumbre', const Rect.fromLTWH(-230, -170, 460, 176), 120, (p) => dibujarRoca(p, 380, 120, nieve: true), dy: 50);
      _cosa('nido', const Rect.fromLTWH(-100, -100, 200, 104), mt.nido, dibujarNido, dy: 4);
      _cosa('busto', const Rect.fromLTWH(-70, -240, 140, 244), 1100, (p) {
        // El busto del Libertador en la cumbre: pedestal blanco, hombros con charreteras y cabeza.
        p.caja(-34, -112, 68, 112, 0xe4e0d4);
        p.cornisa(-40, -118, 80, 0xd0ccc0, 8);
        p.caja(-22, -70, 44, 22, 0xb89a50, rad: 3);
        p.poli(const [Offset(-46, -120), Offset(46, -120), Offset(30, -168), Offset(-30, -168)], 0x3a4a44, a: 1.3, z: .6);
        for (final s in [-1.0, 1.0]) {
          p.bola(s * 30, -164, 14, 7, 0xb89a50);
        }
        p.caja(-8, -184, 16, 18, 0x3a4a44);
        p.bola(0, -202, 17, 21, 0x3a4a44);
        p.poli(const [Offset(-17, -206), Offset(-12, -224), Offset(14, -224), Offset(18, -204)], 0x2a3632);
      }, dy: 2);
    }
  }

  // --- Las guayas del teleférico ---------------------------------------------------------------------

  void _guayas(Mundo m, Huida k, double x0, double x1) {
    final a = max(x0, k.guayaA - 60), b = min(x1, k.guayaB + 40);
    // Torres en el valle.
    for (var x = (k.guayaA / 4000).ceil() * 4000.0; x < k.guayaB - 1000; x += 4000) {
      if (!_ve(x0, x1, x - 100, 200)) continue;
      final pie = _d(x) + _hondo(k, x), alto = pie - (_d(x) + yGuaya[0] - 110);
      _c.save();
      _c.translate(x, pie);
      dibujarTorreGuaya(Pincel(_c, .85), alto);
      _c.restore();
    }
    // La guaya del fondo, con las cabinas que suben.
    final lejos = <Offset>[for (var x = a; x <= b + 100; x += 100) Offset(x, _d(x) + yGuaya[0] - 110)];
    _c.drawPoints(PointMode.polygon, lejos, Paint()
      ..strokeWidth = 3
      ..color = const Color(0xaa404850));
    final largo = k.guayaB - k.guayaA;
    const caja = Rect.fromLTWH(-80, -20, 160, 230);
    for (var q = 0; q < 3; q++) {
      final cx = k.guayaB - ((_t * 240 + q * largo / 3) % largo);
      if (!_ve(x0, x1, cx - 120, 240)) continue;
      _c.save();
      _c.translate(cx, _d(cx) + yGuaya[0] - 110);
      _c.scale(.6);
      _pegar(_sprite('hu_cabina', caja, 1, (c) => dibujarCabina(Pincel(c, 1))), caja, Paint()..color = const Color(0xccffffff));
      _c.restore();
    }
    // Las dos guayas del jugador.
    for (final g in [0, 1]) {
      final pts = <Offset>[for (var x = a; x <= b + 100; x += 100) Offset(x, _d(x) + yGuaya[g])];
      _c.drawPoints(PointMode.polygon, pts, Paint()
        ..strokeWidth = 6
        ..color = const Color(0xff2a2e34));
      _c.drawPoints(PointMode.polygon, [for (final o in pts) o + const Offset(0, -2)], Paint()
        ..strokeWidth = 2
        ..color = const Color(0x88d8dce4));
    }
  }

  void _zamuroGuaya(Iguana i) {
    final pose = (i.t * 1.3).floor() % 3;
    const b = Rect.fromLTWH(-105, -155, 210, 160);
    final im = _sprite('hu_zam$pose', b, 1, (c) => dibujarZamuroPosado(Pincel(c, 1), pose));
    _c.save();
    _c.translate(i.x, i.y + _d(i.x) + 2);
    if (!i.viva) _c.rotate(i.caida * 6);
    _c.scale(-.62, .62);
    _pegar(im, b);
    _c.restore();
    if (i.golpe > 0) _brillo(i.x, i.y + _d(i.x) - 40, 60, const Color(0xaafff6d0));
  }

  // --- Los obstáculos y los aros ---------------------------------------------------------------------

  void _estorbo(Huida k, Estorbo o) {
    final t = k.tramo(o.x), nieve = t == Tramo.nevada || t == Tramo.cumbre;
    final cx = o.x + o.w / 2;
    // Todo lo que golpea tiene un resplandor ámbar en el piso: así no se confunde con el decorado.
    if (!o.golpeado) {
      _mancha(Rect.fromCenter(center: Offset(cx, _d(cx) + 10), width: o.w + 110, height: 34),
          Color.fromRGBO(255, 190, 60, .5 + .2 * sin(_t * 5 + o.x)));
    }
    switch (o.tipo) {
      case 'roca':
        _cosa('roca$nieve', const Rect.fromLTWH(-60, -90, 120, 96), cx, (p) => dibujarRoca(p, 100, 66, nieve: nieve), dy: 5, modo: 1);
      case 'pena':
        _cosa('pena$nieve', const Rect.fromLTWH(-85, -120, 170, 126), cx, (p) => dibujarRoca(p, 150, 96, nieve: nieve, col: 0x5a5660), dy: 5, modo: 1);
      case 'tronco':
        _cosa('tronco$nieve', const Rect.fromLTWH(-95, -80, 190, 84), cx, (p) => dibujarTroncoCaido(p, 170, nieve: nieve), dy: 3, modo: 1);
      case 'frailejon':
        _cosa('fraiO', const Rect.fromLTWH(-60, -180, 120, 184), cx, (p) => dibujarFrailejon(p, 110), dy: 3);
      case 'rama':
        _cosa('rama$nieve', const Rect.fromLTWH(-50, -340, 290, 344), o.x, (p) => dibujarRamaBaja(p, 180, nieve: nieve), dy: 4);
      case 'cornisa':
        _cosa('cornisa', const Rect.fromLTWH(-80, -350, 300, 356), o.x, (p) => dibujarCornisaRoca(p, 190), dy: 4);
      case 'carreta':
        _cosa('carreta', const Rect.fromLTWH(-80, -100, 210, 104), cx, dibujarCarreta, dy: 3, modo: 1);
      case 'matera':
        _cosa('matera', const Rect.fromLTWH(-50, -100, 100, 104), cx, dibujarMatera, dy: 3, modo: 1);
      case 'banco':
        _cosa('banco', const Rect.fromLTWH(-80, -70, 160, 74), cx, dibujarBancoMadera, dy: 3, modo: 1);
      case 'cerca':
        _cosa('cerca', const Rect.fromLTWH(-50, -90, 100, 94), cx, dibujarCerca, dy: 3, modo: 1);
    }
  }

  void _aros(Mundo m, Huida k, double x0, double x1, {required bool frente}) {
    for (final (n, (x, h)) in k.montana.aros.indexed) {
      if (!_ve(x0, x1, x - 100, 200)) continue;
      final estado = m.postes[n].listo ? 1 : k.fallados.contains(n) ? 2 : 0;
      final y = _d(x) + altoAro[h];
      if (!frente && estado == 0) _brillo(x, y, radioAro * 1.6, Color.fromRGBO(255, 220, 120, .25 + .1 * sin(_t * 4)));
      _c.save();
      _c.translate(x, y);
      dibujarMedioAro(_c, radioAro, frente: frente, estado: estado, t: _t);
      _c.restore();
      // Flechitas en el piso: a qué altura hay que saltar.
      if (!frente && estado == 0 && h > 0) {
        for (var q = 0; q < h; q++) {
          texto(_c, '▲', Offset(x - 260, _d(x - 260) - 30 - q * 26), 24, al: TextAlign.center, ancho: 60, color: const Color(0xddffe070));
        }
      }
    }
  }

  // --- El jugador y el cóndor ------------------------------------------------------------------------

  void _heroeHuida(Mundo m, Huida k) {
    if (k.sumergido) {
      // Bajo el agua: solo burbujas.
      for (var q = 0; q < 4; q++) {
        final u = (_t * .8 + q / 4) % 1;
        _c.drawCircle(Offset(m.x + sin(_t * 3 + q) * 10, _d(m.x) + 40 - u * 60), 4 + q * 1.5, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Color.fromRGBO(230, 245, 255, 1 - u));
      }
      return;
    }
    _c.save();
    _c.translate(0, _d(m.x));
    if (k.colgado && m.muerto < 0) {
      // La polea sobre la guaya y la barra de donde se agarra.
      // La polea sobre la guaya y el arnés que baja hasta la cintura.
      final arriba = m.y - cuelga;
      final cinta = Paint()
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xffe8501c);
      _c.drawLine(Offset(m.x, arriba + 10), Offset(m.x - 6, m.y - 60), cinta);
      _c.drawLine(Offset(m.x, arriba + 10), Offset(m.x + 8, m.y - 62), cinta);
      _c.drawCircle(Offset(m.x, arriba + 14), 6, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xffc8ccd4));
      _c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(m.x, arriba + 2), width: 30, height: 14), const Radius.circular(5)), Paint()..color = const Color(0xff5a6068));
      _c.drawCircle(Offset(m.x, arriba), 5, Paint()..color = const Color(0xfff0c020));
    }
    if (!(m.invul > 0 && m.muerto < 0 && k.corriendo && (_t * 12).floor().isEven)) _conSuper(m, () => _heroe(m));
    // La foto al nido.
    if (!k.corriendo && k.intro > 1.2 && k.intro < condorSale + .3) {
      _c.save();
      _c.translate(m.x + m.dir * 40, m.y - 100);
      _c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-15, -11, 30, 22), const Radius.circular(4)), Paint()..color = const Color(0xff202228));
      _c.drawCircle(Offset(m.dir * 7.0, 0), 7, Paint()..color = const Color(0xff5a7aa0));
      _c.drawCircle(Offset(m.dir * 7.0, 0), 3, Paint()..color = const Color(0xffc0d8f0));
      _c.restore();
    }
    _c.restore();
  }

  void _condor(Mundo m, Huida k) {
    final x = k.condorX;
    if (x < camX - 400 || x > camX + _w + 400) return;
    final y = k.condorY + _d(x);
    final rapido = k.arremete > 0 || !k.corriendo;
    final ala = sin(_t * (rapido ? 9 : 5.5));
    if (k.ataque > 0) _brillo(x + 60, y, 140, Color.fromRGBO(255, 60, 40, .25 * k.ataque));
    _c.save();
    _c.translate(x, y);
    _c.scale(1.32);
    dibujarCondor(Pincel(_c, 1), ala: k.ataque > .2 ? -.6 : ala, picada: k.ataque > .2, golpe: (k.golpeCondor / .3).clamp(0.0, 1.0));
    _c.restore();
  }

  /// Si el cóndor viene cerca pero todavía no se ve, una alerta roja en el borde.
  void _alertaCondor(Mundo m, Huida k) {
    if (!k.corriendo || k.final_ >= 0 || m.muerto >= 0) return;
    if (k.condorX + 160 > camX || k.condorD > 950) return;
    final f = (1 - (k.condorD - 400) / 550).clamp(.25, 1.0) * (.6 + .4 * sin(_t * 10));
    final y = (ySuelo + _desvioY + m.y - 260).clamp(80.0, 600.0);
    _mancha(Rect.fromCenter(center: Offset(0, y), width: 170, height: 280), Color.fromRGBO(255, 40, 30, .55 * f), mezcla: BlendMode.srcOver);
    texto(_c, '!', Offset(26, y), 46, al: TextAlign.center, ancho: 60, color: Color.fromRGBO(255, 240, 220, f));
  }

  // --- La Laguna Negra -------------------------------------------------------------------------------

  void _laguna(Mundo m, Huida k, double x0, double x1) {
    final o = k.montana.orilla, nivel = _d(o) + 8;
    // Guacamayas en los árboles de la orilla.
    for (var q = 0; q < 3; q++) {
      final x = o - 1500 + q * 480;
      if (!_ve(x0, x1, x - 200, 400)) continue;
      _cosa('arbolLago$q', const Rect.fromLTWH(-200, -440, 400, 444), x, (p) => dibujarArbolAndino(p, 380, col: 0x2f6a2a), dy: -10);
      _c.save();
      _c.translate(x + 60, _d(x) - 300);
      _c.scale(1.1);
      dibujarGuacamaya(Pincel(_c, 1), t: _t + q, tipo: q);
      _c.restore();
    }
    if (x1 < o - 100) return;
    // La orilla: una playita de arena que baja al agua.
    _c.drawPath(
      Path()..addPolygon([Offset(o - 120, _d(o - 120) + 2), Offset(o + 60, nivel + 40), Offset(o + 60, nivel + 400), Offset(o - 120, nivel + 400)], true),
      Paint()..color = const Color(0xffc8b088),
    );
    final r = Rect.fromLTRB(max(o - 20, x0), nivel, x1 + 200, nivel + 1400);
    _c.drawRect(r, Paint()
      ..shader = Gradient.linear(Offset(0, nivel), Offset(0, nivel + 420), [const Color(0xff3a9ae0), const Color(0xff12407a), const Color(0xff06182e)], const [0, .4, 1]));
    // Reflejos y ondas.
    for (var i = (r.left / 90).floor(); i < r.right / 90; i++) {
      final x = i * 90.0 + sin(_t + i) * 14, y = nivel + 14 + (i * 37 % 120);
      _c.drawLine(Offset(x, y), Offset(x + 40, y), Paint()
        ..strokeWidth = 3
        ..color = Color.fromRGBO(220, 240, 255, .3 + .2 * sin(_t * 2 + i)));
    }
    _c.drawPath(
      Path()..addPolygon([Offset(o - 20, nivel), Offset(o + 60, nivel + 40), Offset(o + 60, nivel + 400), Offset(o - 20, nivel + 400)], true),
      Paint()..color = const Color(0x55c8b088),
    );
    _c.drawLine(Offset(r.left, nivel), Offset(r.right, nivel), Paint()
      ..strokeWidth = 4
      ..color = const Color(0xccdff2ff));
    // Tortugas en sus piedras y patos nadando.
    for (var q = 0; q < 4; q++) {
      final x = o + 420 + q * 520;
      if (!_ve(x0, x1, x - 100, 200)) continue;
      _c.save();
      _c.translate(x, nivel + 4);
      dibujarPiedraLaguna(Pincel(_c, 1), 130);
      _c.translate(0, -22);
      _c.scale(.55 * (q.isEven ? 1 : -1), .55);
      dibujarTortuga(Pincel(_c, 1), paso: 0);
      _c.restore();
    }
    for (var q = 0; q < 3; q++) {
      final x = o + 700 + q * 640 + sin(_t * .4 + q) * 60;
      _c.save();
      _c.translate(x, nivel + 2);
      _c.scale(q.isEven ? 1 : -1, 1);
      dibujarPato(Pincel(_c, 1), _t + q);
      _c.restore();
    }
  }

  // --- El clima --------------------------------------------------------------------------------------

  void _climaHuida(Mundo m, Huida k) {
    final n = k.niebla(m.x), s = k.nieve(m.x);
    // Neblina: un velo y bancos que pasan.
    if (n > 0) {
      final r = Rect.fromLTWH(0, 0, _w, altoVista);
      final mag = _magia(k, m.x), tinte = Color.lerp(const Color(0xffebf0f6), const Color(0xffe6d0ee), mag)!;
      _c.drawRect(r, Paint()
        ..shader = Gradient.linear(r.topCenter, r.bottomCenter, [tinte.withValues(alpha: .1 * n), tinte.withValues(alpha: .46 * n)]));
      for (var i = 0; i < 7; i++) {
        final x = (i * 331 - camX * .6 - _t * 40) % (_w + 900) - 450, y = 160.0 + i * 97 % 420;
        _mancha(Rect.fromCenter(center: Offset(x, y), width: 760, height: 240), tinte.withValues(alpha: .42 * n), mezcla: BlendMode.srcOver);
      }
    }
    // Nieve que cae.
    if (s > 0 && !ligero) {
      final pinta = Paint()..color = const Color(0xddffffff);
      final cuantos = (150 * s).round();
      for (var i = 0; i < cuantos; i++) {
        final x = (i * 97.3 + _t * (40 + i % 5 * 14) - camX * .3) % _w;
        final y = (i * 53.7 + _t * (70 + i % 7 * 16)) % altoVista;
        _c.drawCircle(Offset(x, y), 1.6 + i % 3, pinta);
      }
    }
    // Destellos mágicos del páramo.
    final magia = _magia(k, m.x);
    if (magia > 0) {
      for (var i = 0; i < 18; i++) {
        final f = sin(_t * 2.2 + i * 1.7);
        if (f < 0) continue;
        final x = (i * 211.0 - camX * .2) % _w, y = 120.0 + i * 61 % 420;
        _brillo(x, y, 10 + 8 * f, Color.fromRGBO(255, 240, 200, .7 * f * magia));
      }
    }
  }

  void _mariposasHuida(double x0, double x1) {
    const colores = [(0xff3ab8ff, 0xff0a5cd8), (0xffffa21f, 0xffd84a0a), (0xffffe040, 0xffd09a00), (0xffff70c0, 0xffb02a80)];
    const cada = 700.0;
    for (var i = (x0 / cada).floor(); i < x1 / cada; i++) {
      final a = _t * (.55 + i % 3 * .15) + i;
      final x = i * cada + 300 + cos(a) * 90;
      final o = Offset(x, _d(x) - 130 - i * 53 % 120 + sin(a * 1.7) * 36);
      final (luz, sombra) = colores[i % colores.length];
      final ala = sin(_t * 13 + i * 3).abs() * .8 + .2;
      _c.save();
      _c.translate(o.dx, o.dy);
      _c.rotate(sin(a) * .3);
      for (final s in [-1.0, 1.0]) {
        _c.save();
        _c.scale(s * ala, 1);
        _c.drawOval(const Rect.fromLTWH(0, -15, 17, 15), Paint()..color = Color(luz));
        _c.drawOval(const Rect.fromLTWH(0, -2, 11, 11), Paint()..color = Color(sombra));
        _c.restore();
      }
      _c.drawLine(const Offset(0, -10), const Offset(0, 8), Paint()
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xff2a1c18));
      _c.restore();
    }
  }
}
