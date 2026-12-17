part of 'pintor.dart';

/// Horizonte del lago en la pantalla: el ojo queda 230 por encima del agua.
const _hLago = ySuelo - 230.0;

/// El puente sobre el lago: cruza la línea de juego (Z = 1) en x = 3000, se aparta hasta Z = 2 y
/// corre casi paralelo a la moto (de Z 2 a 3,4) hasta x = 12000, con sus torres y tirantes bien
/// a la vista. Después se aleja hasta perderse (Z = 26 en x = 20000).
const _cruce = 3000.0, _xLado = 3640.0, _xVa = 12000.0, _xFin = 20000.0, _zLado = 2.0, _zVa = 3.4;
const _torresPuente = [3150.0, 3600.0, 4050.0, 4500.0, 4950.0, 5850.0, 6750.0, 7650.0, 8550.0, 9450.0, 10350.0, 11250.0];

/// Colores que toma el cielo del Catatumbo después de cada relámpago.
const _tintes = [Color(0xffff4fd8), Color(0xff4fe8ff), Color(0xffffb23f), Color(0xffa070ff), Color(0xff5cff9a)];

/// Lo de fondo de la zona petrolera: (x, profundidad, 0 balancín / 1 torre).
const _petroleros = [
  (13500.0, 3.0, 0), (13850.0, 6.0, 1), (14300.0, 4.2, 0), (14600.0, 8.0, 1), (14900.0, 2.6, 0), //
  (15300.0, 5.0, 1), (15600.0, 3.6, 0), (15950.0, 7.0, 1), (16300.0, 4.6, 0),
];

/// Marcos de los sprites que se preparan al cargar el mundo.
const _bTiburon = Rect.fromLTRB(-150, -128, 140, 18), _bBarrilon = Rect.fromLTRB(-390, -400, 300, 40), _bMoto = Rect.fromLTRB(-120, -90, 135, 20);
const _bBarril = Rect.fromLTRB(-30, -38, 30, 38), _bAleta = Rect.fromLTRB(-30, -56, 30, 8);

/// Tamaño real de los balancines y de las torres frente a su dibujo: son máquinas enormes.
const _escBalancin = 2.2, _escTorre = 2.6;

/// El mundo 7, el Lago de Maracaibo. Todo el fondo se dibuja en perspectiva sobre el plano del
/// agua: un punto (x, Z) del lago (Z = 1 es la línea donde se juega, Z mayor más lejos) cae en la
/// pantalla en x = (x - camX - mitad) / Z + mitad, y su tamaño es 1 / Z. Así el puente, los
/// palafitos y la isla se alejan de verdad y no parecen pegados.
extension PintorLago on Pintor {
  Image _imTiburon(int q, int boca) => _sprite('tiburon$q/$boca', _bTiburon, 1, (c) => dibujarTiburon(Pincel(c, 1), cola: sin(q / 6 * 2 * pi), boca: boca.toDouble()));
  Image _imBarrilon(double boca, bool furia) => _sprite('barrilon$boca/$furia', _bBarrilon, .85, (c) => dibujarBarrilon(Pincel(c, 1), boca: boca, furia: furia));
  Image _imMoto(int q) => _sprite('moto$q', _bMoto, 1.3, (c) => dibujarMoto(Pincel(c, 1), t: q / 4 * 2 * pi));
  Image get _imBarril => _sprite('barril', _bBarril, 1.2, (c) => dibujarBarril(Pincel(c, 1)));

  /// Al cargar el mundo se dibujan de una vez el jefe, los tiburones y la moto: si se crearan
  /// en plena pelea, el teléfono se trabaría un momento justo cuando aparece Barrilón.
  void _precalentarLago() {
    for (var q = 0; q < 6; q++) {
      _imTiburon(q, 0);
      _imTiburon(q, 1);
    }
    for (final boca in const [0.0, .5, 1.0]) {
      _imBarrilon(boca, false);
      _imBarrilon(boca, true);
    }
    for (var q = 0; q < 4; q++) {
      _imMoto(q);
    }
    _imBarril;
    _sprite('aleta', _bAleta, 1.2, (c) => dibujarAleta(Pincel(c, 1)));
  }

  double _px(double x, double z) => (x - camX - _w * .5) / z + _w * .5;
  double _py(double z, [double h = 0]) => _hLago + (ySuelo - _hLago - h) / z;

  /// Pega una imagen parada sobre el agua en (x, Z), levantada [h].
  void _plano(Image im, Rect b, double x, double z, [double h = 0, Paint? q, double k = 1]) {
    final s = k / z, sx = _px(x, z), sy = _py(z, h);
    _pegar(im, Rect.fromLTRB(sx + b.left * s, sy + b.top * s, sx + b.right * s, sy + b.bottom * s), q);
  }

  bool _seVe(double x, double z, Rect b) {
    final s = 1 / z, sx = _px(x, z);
    return sx + b.right * s > -30 && sx + b.left * s < _w + 30;
  }

  /// Lo lejano se pierde en la calina; [peso] lo desvanece al cambiar de zona.
  Paint _bruma(double z, double peso, Color k) => Paint()
    ..color = Color.fromRGBO(0, 0, 0, peso)
    ..colorFilter = ColorFilter.mode(k.withValues(alpha: ((z - 1) / 16).clamp(0.0, .62)), BlendMode.srcATop);

  /// Qué tanto se ve la zona [n] desde la cámara (0 a 1, con transiciones suaves).
  double _zona(Mundo m, String n) {
    final wx = camX + _w * .5;
    var a = -1e9;
    for (final (b, z) in m.nivel.zonas) {
      if (z == n) return (min(wx - a, b - wx) / 900 + .5).clamp(0.0, 1.0);
      a = b;
    }
    return 0;
  }

  /// Relámpagos del fondo (los lleva el mundo, que también hace sonar los truenos):
  /// cuál va y qué tanto ha pasado de él (0 recién caído, 1 ya se apagó).
  (int, double) _cicloRayo(Mundo m) => (m.rayoFondo, m.rayoFondoT / .95);

  static double _suave(double u) {
    final v = 1 - u.clamp(0.0, 1.0);
    return 1 - v * v;
  }

  double _tormenta(Mundo m) => m.tormentaEn(camX + _w * .5);

  Color _colorHorizonte(double f) => Color.lerp(const Color(0xffffe6a0), const Color(0xffc070d0), f)!;

  /// Qué tan limpia quedó el agua en x (0 sucia, 1 azul).
  double _limpio(Mundo m, double x) {
    // Vencido Barrilón, todo el lago queda azul.
    var l = _lagoLimpio(m);
    for (final p in m.postes) {
      if (!p.listo) continue;
      final g = _suave(p.apagado / 1.6);
      l = max(l, (1 - ((x - p.x).abs() - 560 * g) / 160).clamp(0.0, 1.0) * g);
    }
    return l;
  }

  // ------------------------------------------------------------ Cielo y agua

  void _cieloLago(Mundo m) {
    final f = _tormenta(m);
    final (n, u) = _cicloRayo(m);
    final tinte = _tintes[n % _tintes.length];
    // Cielo caliente de día; morado y cambiante en el Catatumbo.
    final k = [
      Color.lerp(const Color(0xff0a72f4), Color.lerp(const Color(0xff10042a), tinte, .14)!, f)!,
      Color.lerp(const Color(0xff36c4ff), Color.lerp(const Color(0xff8a24b8), tinte, .3)!, f)!,
      Color.lerp(const Color(0xffffe08a), const Color(0xffff70b8), f)!,
    ];
    final r = Rect.fromLTWH(-20, -20, _w + 40, altoVista + 40);
    _c.drawRect(r, Paint()..shader = Gradient.linear(Offset.zero, const Offset(0, _hLago), k, const [0, .6, 1]));
    if (f < 1) _solLago(1 - f);
    _nubesLago(m, f, n, u, tinte);
    if (f > 0) {
      // Relámpagos lejanos que caen al lago, uno tras otro.
      // Varios a la vez, cada uno a su ritmo: la tormenta no para.
      if (u < .24) _rayoLejano(n, u, f, tinte);
      for (final (j, periodo) in const [(1, 1.37)]) {
        final c = _t / periodo + j * .41, nj = c.floor(), uj = c - nj;
        if (uj < .24) _rayoLejano(nj * 3 + j * 17, uj, f * .8, _tintes[(nj + j) % 5]);
      }
    }
    _costaLago(m, f);
    _aguaLago(m, f, n, u);
  }

  /// Sol enorme y caliente, con rayos que giran despacio.
  void _solLago(double a) {
    final sx = _w * .80 - camX * .004, sy = 118.0;
    _brillo(sx, sy, 420, Color.fromRGBO(255, 214, 110, .55 * a));
    _brillo(sx, sy, 220, Color.fromRGBO(255, 240, 170, .6 * a));
    final rayos = Path();
    for (var k = 0; k < 16; k++) {
      final g = k / 16 * 2 * pi + _t * .08, l = k.isEven ? 250.0 : 175.0;
      rayos.addPolygon([Offset(sx + cos(g - .07) * 70, sy + sin(g - .07) * 70), Offset(sx + cos(g) * l, sy + sin(g) * l), Offset(sx + cos(g + .07) * 70, sy + sin(g + .07) * 70)], true);
    }
    _c.drawPath(rayos, Paint()
      ..blendMode = BlendMode.plus
      ..shader = Gradient.radial(Offset(sx, sy), 250, [Color.fromRGBO(255, 230, 120, .5 * a), Color.fromRGBO(255, 190, 80, 0)]));
    _c.drawCircle(Offset(sx, sy), 66, Paint()
      ..color = Color.fromRGBO(255, 255, 255, a)
      ..shader = Gradient.radial(Offset(sx - 16, sy - 16), 90, [Color.fromRGBO(255, 255, 240, a), Color.fromRGBO(255, 226, 90, a), Color.fromRGBO(255, 150, 40, a)], const [0, .5, 1]));
  }

  void _nubesLago(Mundo m, double f, int n, double u, Color tinte) {
    // Nubes blancas de algodón (de día).
    if (f < 1) {
      for (var q = 0; q < 5; q++) {
        final x = (q * 420 - camX * .03 + _t * 8) % (_w + 700) - 350, y = 64.0 + q * 53 % 150;
        const b = Rect.fromLTRB(-150, -80, 150, 40);
        final im = _sprite('nube${q % 3}', b, .8, (c) {
          final rr = Random(q % 3 + 4);
          for (var k = 0; k < 7; k++) {
            final cx = -100 + k * 33.0, cy = -10 - sin(k / 6 * pi) * 34 + rr.nextDouble() * 8;
            c.drawCircle(Offset(cx, cy + 6), 32 + rr.nextDouble() * 14, Paint()..color = const Color(0xffd8e8f8));
          }
          for (var k = 0; k < 7; k++) {
            final cx = -100 + k * 33.0, cy = -14 - sin(k / 6 * pi) * 34;
            c.drawCircle(Offset(cx, cy), 28 + (k * 7 % 12), Paint()..color = const Color(0xffffffff));
          }
        });
        _pegar(im, b.shift(Offset(x, y)), Paint()..color = Color.fromRGBO(0, 0, 0, 1 - f));
      }
    }
    // Nubarrones del Catatumbo que se encienden por dentro.
    if (f > 0) {
      for (var q = 0; q < 8; q++) {
        final x = (q * 300 - camX * .05 + _t * 12) % (_w + 700) - 350, y = 40.0 + q * 61 % 170;
        _mancha(Rect.fromCenter(center: Offset(x, y), width: 560, height: 170), Color.fromRGBO(40, 14, 70, .7 * f), mezcla: BlendMode.srcOver);
        if ((q + n) % 4 == 0 && u < .3) _mancha(Rect.fromCenter(center: Offset(x, y + 10), width: 380, height: 120), tinte.withValues(alpha: .7 * f * (1 - u / .3)));
      }
    }
  }

  void _rayoLejano(int n, double u, double f, Color tinte) {
    final s = n % 6, x = (n * 211 % 1000) / 1000 * _w;
    const b = Rect.fromLTRB(-130, -20, 130, 360);
    final im = _sprite('rayo$s', b, .6, (c) => dibujarRayo(c, 340, s));
    final a = f * (1 - u / .24).clamp(0.0, 1.0);
    final alto = (_hLago - 30) / 340, ancho = .7 + s % 3 * .2;
    _pegar(im, Rect.fromLTRB(x + b.left * ancho, 30 + b.top * alto, x + b.right * ancho, 30 + b.bottom * alto), Paint()
      ..color = Color.fromRGBO(0, 0, 0, a)
      ..colorFilter = ColorFilter.mode(Color.lerp(tinte, const Color(0xffffffff), .45)!, BlendMode.modulate));
    _brillo(x, _hLago, 160, tinte.withValues(alpha: .6 * a));
    // El destello ilumina todo el cielo un instante.
    if (u < .1) _c.drawRect(Rect.fromLTWH(-20, -20, _w + 40, _hLago + 20), Paint()..color = Color.lerp(tinte, const Color(0xffffffff), .6)!.withValues(alpha: .28 * f * (1 - u / .1)));
  }

  /// La otra orilla del lago, baja y lejana; en el Catatumbo, la sierra detrás y lucecitas.
  void _costaLago(Mundo m, double f) {
    if (f > 0) {
      final o = Path()..moveTo(-20, _hLago + 2);
      for (var x = -20.0; x <= _w + 20; x += 18) {
        final v = (x + camX * .015) / 240;
        o.lineTo(x, _hLago - 30 - 34 * (.5 + .5 * sin(v)) - 16 * sin(v * 2.3 + 1).abs());
      }
      o
        ..lineTo(_w + 20, _hLago + 2)
        ..close();
      _c.drawPath(o, Paint()..color = Color.fromRGBO(70, 36, 120, .85 * f));
    }
    final o = Path()..moveTo(-20, _hLago + 2);
    for (var x = -20.0; x <= _w + 20; x += 16) {
      final v = (x + camX * .02) / 170;
      o.lineTo(x, _hLago - 8 - 7 * sin(v) - 4 * sin(v * 3.1 + 2));
    }
    o
      ..lineTo(_w + 20, _hLago + 2)
      ..close();
    _c.drawPath(o, Paint()..color = Color.lerp(const Color(0xff6aa888), const Color(0xff3a2058), f)!);
    if (f > 0) {
      for (var k = 0; k < 40; k++) {
        final x = (k * 97.0 - camX * .02) % (_w + 40) - 20;
        _c.drawCircle(Offset(x, _hLago - 5 - k * 7 % 9), 1.4, Paint()..color = Color.fromRGBO(255, 220, 120, f * (.5 + .5 * sin(_t * 3 + k))));
      }
    }
  }

  /// Qué tanto se ha aclarado todo el lago al vencer a Barrilón (0 a 1, en unos 2,5 s).
  double _lagoLimpio(Mundo m) => m.gano ? _suave(m.ganoT / 2.5) : 0;

  void _aguaLago(Mundo m, double f, int n, double u) {
    // Verde de agua sucia: clara al fondo (refleja el cielo) y oscura cerca. Al vencer a
    // Barrilón se vuelve un azul limpio y hermoso, de orilla a orilla.
    final r = Rect.fromLTRB(-20, _hLago, _w + 20, altoVista + 20), azul = _lagoLimpio(m);
    _c.drawRect(r, Paint()
      ..shader = Gradient.linear(r.topCenter, r.bottomCenter, [
        Color.lerp(Color.lerp(const Color(0xffc4e8a0), const Color(0xff9a5ab8), f)!, const Color(0xffb4ecff), azul)!,
        Color.lerp(Color.lerp(const Color(0xff4cb468), const Color(0xff2e5a64), f)!, const Color(0xff3ab8f0), azul)!,
        Color.lerp(Color.lerp(const Color(0xff1c7240), const Color(0xff12382e), f)!, const Color(0xff1468c8), azul)!,
      ], const [0, .22, 1]));
    // El agua limpia que deja cada mancha absorbida: azul transparente que se va abriendo.
    for (final p in m.postes) {
      if (!p.listo) continue;
      final g = _suave(p.apagado / 1.6), a = 560 * g + 120;
      if (_px(p.x + a, 1) < -40 || _px(p.x - a, 1) > _w + 40 && _px(p.x - a * 3, 4) > _w + 40) continue;
      final z1 = 1 + 3.2 * g;
      final zona = Path()
        ..addPolygon([
          Offset(_px(p.x - a * 1.2, z1), _py(z1)),
          Offset(_px(p.x + a * 1.2, z1), _py(z1)),
          Offset(_px(p.x + a, .55), _py(.55)),
          Offset(_px(p.x - a, .55), _py(.55)),
        ], true);
      _c.drawPath(zona, Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16)
        ..shader = Gradient.linear(Offset(0, _py(z1)), Offset(0, altoVista), [Color.fromRGBO(140, 228, 255, .9 * g), Color.fromRGBO(30, 160, 230, .92 * g)]));
      // Destellos del agua limpia.
      for (var k = 0; k < 14; k++) {
        final zz = 1 + (k * 37 % 100) / 100 * 2.4 * g, xx = p.x + ((k * 53 % 100) / 50 - 1) * a * .9;
        final b = .5 + .5 * sin(_t * 3 + k * 1.9);
        _c.drawLine(Offset(_px(xx, zz) - 10 / zz, _py(zz)), Offset(_px(xx, zz) + 10 / zz, _py(zz)), Paint()
          ..strokeWidth = 2.4 / zz + .6
          ..strokeCap = StrokeCap.round
          ..color = Color.fromRGBO(255, 255, 255, .8 * b * g));
      }
    }
    // Manchas de crudo regadas por el lago, más pequeñas mientras más lejos.
    for (final (fila, z) in const [11.0, 7.5, 5.2, 3.8, 2.8, 2.1, 1.6].indexed) {
      final paso = 430 * z, c0 = camX + _w * .5 - (_w * .5 + 250) * z, c1 = camX + _w * .5 + (_w * .5 + 250) * z;
      for (var i = (c0 / paso).floor(); i * paso < c1; i++) {
        final h = (i * 73 + fila * 131) % 97;
        if (h % 3 == 0) continue;
        final x = i * paso + h * 37 % 300;
        if (x < 2400 && z < 2.5 || _limpio(m, x) > .3 || z < 2 && m.postes.any((p) => !p.listo && (p.x - x).abs() < 800)) continue;
        final w = 300 * (1 + h % 3 * .45) / z, sx = _px(x, z), sy = _py(z);
        if (sx + w < 0 || sx - w > _w) continue;
        final hh = max(2.0, w * .23 / z);
        const b = Rect.fromLTRB(-160, -36, 160, 36);
        _pegar(_sprite('crudo${h % 4}', b, .5, (c) => dibujarMancha(c, h % 4)), Rect.fromCenter(center: Offset(sx, sy), width: w * 320 / 300, height: hh * 72 / 60));
      }
    }
    // Reflejo del sol (o de los relámpagos) que tiembla en el agua.
    final sx = _w * .80 - camX * .004;
    final refl = Paint()
      ..blendMode = BlendMode.plus
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 34; k++) {
      final d = k / 34, y = _hLago + 3 + d * d * (altoVista - _hLago), mw = (8 + d * 110) * (.45 + .55 * sin(_t * 3 + k * 1.7).abs());
      refl
        ..strokeWidth = 1.5 + d * 3
        ..color = Color.fromRGBO(255, 236, 170, .55 * (1 - f) * (1 - d * .5));
      _c.drawLine(Offset(sx - mw + sin(k * 2.3) * 20 * d, y), Offset(sx + mw + sin(k * 2.3) * 20 * d, y), refl);
    }
    if (f > 0 && u < .24) {
      final x = (n * 211 % 1000) / 1000 * _w, a = f * (1 - u / .24);
      for (var k = 0; k < 16; k++) {
        final d = k / 16, y = _hLago + 3 + d * d * 200, mw = 6 + d * 50;
        refl
          ..strokeWidth = 1.5 + d * 2
          ..color = _tintes[n % 5].withValues(alpha: .6 * a);
        _c.drawLine(Offset(x - mw, y), Offset(x + mw, y), refl);
      }
    }
    // Ondas que pasan.
    final onda = Paint()..strokeCap = StrokeCap.round;
    for (var k = 0; k < 70; k++) {
      final d = (k * 37 % 100) / 100, y = _hLago + 3 + d * d * (altoVista - _hLago), z = (ySuelo - _hLago) / (y - _hLago);
      final x = (k * 173.0 - camX / z + _t * (4 + 14 * d)) % (_w + 140) - 70;
      onda
        ..strokeWidth = .8 + 2.4 * d
        ..color = Color.fromRGBO(255, 255, 255, (.1 + .35 * d) * (.5 + .5 * sin(_t * 2.2 + k)));
      _c.drawLine(Offset(x, y), Offset(x + 6 + 34 * d, y - 1), onda);
    }
  }

  // ------------------------------------------------------------ Fondo por zonas

  void _fondoLago(Mundo m) {
    final f = _tormenta(m), bruma = _colorHorizonte(f);
    final pPuente = max(_zona(m, 'puente'), _zona(m, 'petroleo') * .8);
    if (pPuente > 0) _puente(m, pPuente, bruma, 1, 26);
    _malecon();
    final pCastillo = _zona(m, 'castillo');
    if (pCastillo > 0) {
      // La isla con el castillo, grande y cerca para que se contemple bien.
      const b = Rect.fromLTRB(-60, -270, 1460, 30);
      const z = 2.8, x = 27900.0, k = 2.1;
      if (_seVe(x, z, Rect.fromLTRB(b.left * k, b.top * k, b.right * k, b.bottom * k))) {
        _plano(_sprite('isla', b, 1.0, (c) => dibujarIslaSanCarlos(Pincel(c, 1, 3))), b, x, z, 0, _bruma(z, pCastillo, bruma), k);
      }
    }
    final pCata = _zona(m, 'catatumbo');
    if (pCata > 0) _congo(m, pCata, bruma);
    final pPala = _zona(m, 'palafitos');
    if (pPala > 0) _palafitos(m, pPala, bruma);
    final pPetro = _zona(m, 'petroleo');
    if (pPetro > 0) _campoPetrolero(m, pPetro, bruma);
    // Calina sobre el horizonte: lo de lejos se funde con el cielo.
    _c.drawRect(
      Rect.fromLTRB(-20, _hLago - 60, _w + 20, _hLago + 40),
      Paint()..shader = Gradient.linear(const Offset(0, _hLago - 60), const Offset(0, _hLago + 40), [bruma.withValues(alpha: 0), bruma.withValues(alpha: .35), bruma.withValues(alpha: 0)], const [0, .55, 1]),
    );
    _manchas(m);
  }

  /// El malecón donde se sube a la moto: un espigón con un árbol y faroles. Detrás sigue el lago.
  /// (El letrero de MARACAIBO está al comienzo del paseo a pie.)
  void _malecon() {
    const z0 = 1.6, z1 = 2.35, x0 = -1600.0, x1 = 2100.0, h = 26.0;
    if (_px(x1, z0) < -20) return;
    // Cara del frente: concreto con la franja amarilla.
    final frente = Rect.fromLTRB(_px(x0, z0), _py(z0, h), _px(x1, z0), _py(z0, -4));
    _c.drawRect(frente, Paint()..color = const Color(0xff9a9ca4));
    _c.drawRect(Rect.fromLTRB(frente.left, frente.top, frente.right, frente.top + frente.height * .45), Paint()..color = const Color(0xfff2c418));
    // Costado del final del espigón.
    _c.drawPath(Path()..addPolygon([Offset(_px(x1, z0), _py(z0, h)), Offset(_px(x1, z1), _py(z1, h)), Offset(_px(x1, z1), _py(z1, -4)), Offset(_px(x1, z0), _py(z0, -4))], true), Paint()..color = const Color(0xff7a7c84));
    // Piso: acera gris adelante y grama atrás.
    Path franja(double za, double zb) => Path()..addPolygon([Offset(_px(x0, zb), _py(zb, h)), Offset(_px(x1, zb), _py(zb, h)), Offset(_px(x1, za), _py(za, h)), Offset(_px(x0, za), _py(za, h))], true);
    _c.drawPath(franja(z0, 1.95), Paint()..color = const Color(0xffd4d2cc));
    _c.drawPath(franja(1.95, z1), Paint()..color = const Color(0xff4fa83c));
    // El árbol de la orilla y los faroles.
    const ba = Rect.fromLTRB(-140, -270, 140, 10);
    _plano(_sprite('arbolMalecon', ba, .8, (c) => dibujarArbolMalecon(Pincel(c, 1))), ba, -350, 2.2, h);
    for (var x = -1300.0; x < x1; x += 520) {
      final pie = Offset(_px(x, 1.75), _py(1.75, h)), cima = Offset(pie.dx, _py(1.75, h + 210));
      _c.drawLine(pie, cima, Paint()
        ..strokeWidth = 5 / 1.75
        ..color = const Color(0xff3a3e48));
      _c.drawCircle(cima, 9 / 1.75 * 1.6, Paint()..color = const Color(0xfffff0c0));
    }
  }

  double _zPuente(double x) => x <= _xLado
      ? 1 + (x - _cruce) / (_xLado - _cruce) * (_zLado - 1)
      : x <= _xVa
          ? _zLado + (x - _xLado) / (_xVa - _xLado) * (_zVa - _zLado)
          : _zVa + (x - _xVa) / (_xFin - _xVa) * (26 - _zVa);
  double _xPuente(double z) => z <= _zLado
      ? _cruce + (z - 1) / (_zLado - 1) * (_xLado - _cruce)
      : z <= _zVa
          ? _xLado + (z - _zLado) / (_zVa - _zLado) * (_xVa - _xLado)
          : _xVa + (z - _zVa) / (26 - _zVa) * (_xFin - _xVa);

  /// Alto del tablero: sube a 300 en todo el tramo de las torres.
  double _hPuente(double x) => 190 + 110 * ((x - 2600) / 300).clamp(0.0, 1.0) * ((11900 - x) / 400).clamp(0.0, 1.0);

  /// El puente sobre el lago entre las profundidades [z0] y [z1]: pilas, tablero con carritos,
  /// las cinco torres y los tirantes.
  void _puente(Mundo m, double peso, Color bruma, double z0, double z1) {
    // Pilas, de lejos a cerca. Entre las torres no hay: por ahí pasan los barcos.
    final pilas = [for (var x = _xFin; x >= 11700; x -= 260) x, 2760.0];
    for (final x in pilas) {
      final z = _zPuente(x);
      if (z < z0 || z >= z1) continue;
      final h = (_hPuente(x) / 10).round() * 10.0;
      final b = Rect.fromLTRB(-40, -h - 14, 40, 30);
      if (!_seVe(x, z, b)) continue;
      _plano(_sprite('pila$h', b, 1, (c) => dibujarPila(Pincel(c, 1), h)), b, x, z, 0, _bruma(z, peso, bruma));
    }
    // Tablero.
    final arriba = <Offset>[], abajo = <Offset>[];
    final zs = <double>[];
    final xa = _xPuente(z0), xb = _xPuente(z1);
    for (var x = xa;; ) {
      final z = _zPuente(x), h = _hPuente(x);
      zs.add(z);
      arriba.add(Offset(_px(x, z), _py(z, h)));
      abajo.add(Offset(_px(x, z), _py(z, h - 24)));
      if (x >= xb) break;
      x = min(xb, x + max(15.0, 60 * z));
    }
    final tablero = Path()..addPolygon([...arriba, ...abajo.reversed], true);
    _c.drawPath(tablero, Paint()..color = Color.lerp(const Color(0xffeee8d8), bruma, .25)!.withValues(alpha: peso));
    final sombra = Path()..addPolygon([...abajo, for (final (i, o) in abajo.reversed.indexed) o + Offset(0, 9 / zs[zs.length - 1 - i])], true);
    _c.drawPath(sombra, Paint()..color = Color.fromRGBO(70, 70, 80, .55 * peso));
    _c.drawPoints(PointMode.polygon, [for (final (i, o) in arriba.indexed) o - Offset(0, 5 / zs[i])], Paint()
      ..strokeWidth = 1.4
      ..color = Color.fromRGBO(120, 120, 130, peso));
    // Carritos que cruzan el puente.
    for (var j = 0; j < 14; j++) {
      final ida = j.isEven, x = 2700 + (j * 1240 + _t * (ida ? 150 : -150)) % 17300;
      final z = _zPuente(x);
      if (z < z0 || z >= z1 || 30 / z < 1.5) continue;
      final o = Offset(_px(x, z), _py(z, _hPuente(x)));
      _c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(o.dx - 15 / z, o.dy - 14 / z, 30 / z, 12 / z), Radius.circular(3 / z)),
          Paint()..color = const [Color(0xffe8382c), Color(0xffffd23a), Color(0xff2a7ae8), Color(0xfff4f4f4), Color(0xff3ab84a)][j % 5].withValues(alpha: peso));
    }
    // Torres y tirantes.
    const bt = Rect.fromLTRB(-80, -620, 80, 20);
    final torre = _sprite('torre', bt, .8, (c) => dibujarTorre(Pincel(c, 1), 560));
    final tirante = Paint()..color = Color.fromRGBO(250, 250, 250, .8 * peso);
    for (final t in _torresPuente.reversed) {
      final zt = _zPuente(t);
      if (zt < z0 || zt >= z1 || !_seVe(t, zt, const Rect.fromLTRB(-500, -620, 500, 20))) continue;
      final cima = Offset(_px(t, zt), _py(zt, 520));
      tirante.strokeWidth = max(.6, 1.6 / zt);
      for (var k = -5; k <= 5; k++) {
        if (k == 0) continue;
        final xd = t + k * 80, zd = _zPuente(xd);
        _c.drawLine(cima + Offset(k.sign * 4 / zt, 0), Offset(_px(xd, zd), _py(zd, _hPuente(xd))), tirante);
      }
      _plano(torre, bt, t, zt, 0, _bruma(zt, peso, bruma));
    }
  }

  /// Palafitos de Santa Rosa en tres filas, unidos por puentecitos de tablas.
  void _palafitos(Mundo m, double peso, Color bruma) {
    const b = Rect.fromLTRB(-10, -450, 310, 40);
    for (final (fila, (z, paso)) in const [(6.2, 520.0), (3.8, 600.0), (2.4, 700.0)].indexed) {
      Offset? antes;
      for (var i = 0;; i++) {
        final x = 15600 + i * paso + (i * 97 + fila * 31) % 160;
        if (x > 20200) break;
        final v = (i + fila * 2) % 4, sx = _px(x, z), sy = _py(z, 170);
        if (antes != null && antes.dx < _w && sx > 0) {
          // Pasarela entre casas, a la altura del piso.
          _c.drawLine(antes, Offset(sx, sy), Paint()
            ..strokeWidth = 8 / z
            ..color = Color.lerp(const Color(0xff8a5a32), bruma, ((z - 1) / 16).clamp(0, .6))!.withValues(alpha: peso));
        }
        antes = Offset(_px(x + 300, z), sy);
        if (!_seVe(x, z, b)) continue;
        _plano(_sprite('palafito$v', b, .8, (c) => dibujarPalafito(Pincel(c, 1, v), 300, v)), b, x, z, 0, _bruma(z, peso, bruma));
        if ((i + fila) % 3 == 1) {
          const bl = Rect.fromLTRB(-20, -80, 160, 20);
          _plano(_sprite('lancha', bl, .8, (c) => dibujarLancha(Pincel(c, 1), 140)), bl, x + 330, z * .92, sin(_t * 2 + i) * 2, _bruma(z, peso, bruma));
        }
      }
    }
  }

  /// En el Catatumbo, los palafitos de Congo Mirador en la sombra, con sus ventanas encendidas.
  void _congo(Mundo m, double peso, Color bruma) {
    const b = Rect.fromLTRB(-10, -450, 310, 40), z = 6.5;
    final oscuro = Paint()
      ..color = Color.fromRGBO(0, 0, 0, peso)
      ..colorFilter = const ColorFilter.mode(Color(0xcc281444), BlendMode.srcATop);
    for (var i = 0;; i++) {
      final x = 19600 + i * 560.0 + i * 71 % 140;
      if (x > 26600) break;
      if (!_seVe(x, z, b)) continue;
      final v = i % 4;
      _plano(_sprite('palafito$v', b, .8, (c) => dibujarPalafito(Pincel(c, 1, v), 300, v)), b, x, z, 0, oscuro);
      for (final dx in const [80.0, 200.0]) {
        _c.drawRect(Rect.fromCenter(center: Offset(_px(x + dx, z), _py(z, 270)), width: 26 / z, height: 22 / z), Paint()..color = Color.fromRGBO(255, 210, 110, peso * (.7 + .3 * sin(_t * 2 + i + dx))));
      }
    }
  }

  /// Campo petrolero: balancines que cabecean, torres y el crudo derramado alrededor.
  void _campoPetrolero(Mundo m, double peso, Color bruma) {
    const bb = Rect.fromLTRB(-125, -165, 125, 45), bz = Rect.fromLTRB(-140, -50, 100, 50), bt = Rect.fromLTRB(-70, -320, 70, 40);
    const bm = Rect.fromLTRB(-160, -36, 160, 36);
    final lista = [..._petroleros]..sort((a, b) => b.$2.compareTo(a.$2));
    for (final (x, z, tipo) in lista) {
      if (!_seVe(x, z, const Rect.fromLTRB(-700, -900, 700, 50))) continue;
      final q = _bruma(z, peso, bruma), k = tipo == 0 ? _escBalancin : _escTorre;
      // Crudo regado alrededor.
      final sx = _px(x, z), sy = _py(z);
      _pegar(_sprite('crudo${(x ~/ 50) % 4}', bm, .5, (c) => dibujarMancha(c, (x ~/ 50) % 4)),
          Rect.fromCenter(center: Offset(sx + 60 / z, sy + 6 / z), width: 1100 / z, height: 1100 / z * .3 / z + 8), Paint()..color = Color.fromRGBO(0, 0, 0, peso));
      if (tipo == 0) {
        _plano(_sprite('balancinB', bb, .8, (c) => dibujarBaseBalancin(Pincel(c, 1))), bb, x, z, 0, q, k);
        _c.save();
        _c.translate(sx, _py(z, 150 * k));
        _c.scale(k / z);
        _c.rotate(sin(_t * 1.7 + x) * .24);
        _pegar(_sprite('balancinA', bz, .8, (c) => dibujarBrazoBalancin(Pincel(c, 1))), bz, q);
        _c.restore();
      } else {
        _plano(_sprite('torreta', bt, .8, (c) => dibujarTorreta(Pincel(c, 1))), bt, x, z, 0, q, k);
        // Chorro de crudo que se sale del tubo roto.
        final o = Offset(sx + 50 * k / z, _py(z, 60 * k));
        final chorro = Path()
          ..moveTo(o.dx, o.dy)
          ..quadraticBezierTo(o.dx + 30 * k / z, o.dy, o.dx + 36 * k / z, sy);
        _c.drawPath(chorro, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7 * k / z
          ..color = Color.fromRGBO(16, 12, 10, peso));
        final g = (_t * 1.4 + x) % 1;
        _c.drawCircle(Offset(o.dx + 34 * k / z * min(1, g * 1.4), o.dy + (sy - o.dy) * g), 4 * k / z, Paint()..color = Color.fromRGBO(16, 12, 10, peso));
      }
    }
  }

  /// Las manchas de petróleo por limpiar, con su barrera de boyas, a ras de la línea de juego.
  void _manchas(Mundo m) {
    const b = Rect.fromLTRB(-160, -36, 160, 36);
    for (final (k, p) in m.postes.indexed) {
      if (p.listo || _px(p.x + 420, 1) < -40 || _px(p.x - 420, 1) > _w + 40) continue;
      final q = 1 - .75 * p.progreso, sy = _py(1.05), sx = _px(p.x, 1.05);
      // Brillo tornasol que late: esta es la mancha que hay que absorber.
      final late = .5 + .5 * sin(_t * 4);
      _c.drawOval(Rect.fromCenter(center: Offset(sx, sy), width: 700 * q + 30 * late, height: 165 * q + 10 * late), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5)
        ..shader = Gradient.sweep(Offset(sx, sy), const [Color(0xffff4fd8), Color(0xff4fe8ff), Color(0xff5cff9a), Color(0xffffe040), Color(0xffff4fd8)], const [0, .25, .5, .75, 1], TileMode.clamp, 0, 2 * pi));
      _pegar(_sprite('crudoG$k', b, 1.8, (c) => dibujarMancha(c, k + 11)),
          Rect.fromCenter(center: Offset(sx, sy), width: 680 * q, height: 160 * q));
      // Boyas amarillas de la barrera alrededor de la mancha.
      for (var j = 0; j < 16; j++) {
        final a = j / 16 * 2 * pi, z = 1.05 + sin(a) * .2, x = p.x + cos(a) * 380;
        final o = Offset(_px(x, z), _py(z) - 4 / z + sin(_t * 3 + j) * 1.5);
        _c.drawOval(Rect.fromCenter(center: o, width: 22 / z, height: 13 / z), Paint()..color = const Color(0xffffc21a));
        _c.drawOval(Rect.fromCenter(center: o - Offset(0, 2 / z), width: 12 / z, height: 4 / z), Paint()..color = const Color(0xaaffffff));
      }
    }
  }

  // ------------------------------------------------------------ Juego

  void _capaLago(Mundo m) {
    final x0 = camX - 80, x1 = camX + _w + 80;
    bool ve(double x, double w) => x + w > x0 && x < x1;
    for (final r in m.nivel.rampas) {
      const b = Rect.fromLTRB(-200, -100, 20, 30);
      if (ve(r - 200, 220)) _pegar(_sprite('rampa', b, 1, (c) => dibujarRampa(Pincel(c, 1))), b.shift(Offset(r, sin(_t * 2 + r) * 1.5)));
    }
    for (final (k, o) in m.obstaculosLago.indexed) {
      if (ve(o.x - 60, o.w + 120)) _obstaculo(o, k);
    }
    for (final c in m.canones) {
      if (ve(c.c.x - 120, 240)) _canon(m, c);
    }
    for (final (k, b) in m.nivel.banderas.indexed) {
      if (!ve(b - 60, 160)) continue;
      _c.drawOval(Rect.fromCenter(center: Offset(b, -4 + sin(_t * 2 + k) * 2), width: 60, height: 22), Paint()..color = const Color(0xffff7a1a));
      _bandera(m, b, k);
    }
    for (final g in m.mangos) {
      if (g.tomado || !ve(g.x, 10)) continue;
      _mango(g.x, g.y + sin(_t * 3 + g.x) * 4, g.dorado);
    }
    for (final i in m.iguanas) {
      if (ve(i.x - 400, 800)) _iguana(m, i);
    }
    _estela(m);
    _fantasma(m);
    _rival(m);
    if (!(m.invul > 0 && m.muerto < 0 && (_t * 12).floor().isEven)) _conSuper(m, () => _motoHeroe(m));
    _kody(m);
    for (final p in m.proyectiles) {
      _proyectil(m, p);
    }
    for (final p in m.particulas) {
      final a = (p.vida / p.total).clamp(0.0, 1.0), k = Color(p.color);
      _c.drawCircle(Offset(p.x, p.y), p.r * (.4 + a * .6), Paint()..color = k.withValues(alpha: k.a * a));
    }
    // Barra de lo que falta para limpiar la mancha.
    for (final p in m.postes) {
      if (p.listo || p.progreso <= 0 || !ve(p.x - 100, 200)) continue;
      final r = Rect.fromCenter(center: Offset(p.x, -250), width: 150, height: 14);
      _c.drawRRect(RRect.fromRectAndRadius(r.inflate(3), const Radius.circular(9)), Paint()..color = const Color(0xaa000000));
      _c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.left, r.top, r.width * p.progreso, r.height), const Radius.circular(7)), Paint()..color = const Color(0xff4fd8ff));
    }
  }

  void _obstaculo(Obstaculo o, int k) {
    final bob = sin(_t * 2.2 + o.x) * 2;
    switch (o.tipo) {
      case 'barril':
        _c.save();
        _c.translate(o.x + 30, -26 + bob);
        _c.rotate(sin(_t * 1.6 + o.x) * .12);
        _pegar(_imBarril, _bBarril);
        _c.restore();
      case 'tubo' || 'tronco' || 'pasarela' || 'lancha':
        final b = Rect.fromLTRB(-20, -90, o.w + 20, 50);
        final im = _sprite('${o.tipo}${o.w.round()}', b, 1, (c) {
          final p = Pincel(c, 1, k);
          switch (o.tipo) {
            case 'tubo':
              dibujarTubo(p, o.w);
            case 'tronco':
              dibujarTroncoLago(p, o.w);
            case 'pasarela':
              dibujarPasarela(p, o.w);
            default:
              dibujarLancha(p, o.w);
          }
        });
        _pegar(im, b.shift(Offset(o.x, o.tipo == 'pasarela' ? 0 : bob)));
      case 'plataforma':
        final b = Rect.fromLTRB(-20, -380, o.w + 20, 40);
        _pegar(_sprite('plataforma${o.w.round()}', b, 1, (c) => dibujarPlataforma(Pincel(c, 1), o.w)), b.shift(Offset(o.x, 0)));
      case 'casa':
        const b = Rect.fromLTRB(-10, -450, 310, 40);
        final v = (k + 1) % 4;
        _pegar(_sprite('palafito$v', b, .8, (c) => dibujarPalafito(Pincel(c, 1, v), 300, v)), b.shift(Offset(o.x, 0)));
      case 'muro':
        final h = -o.arriba + 40, b = Rect.fromLTRB(-40, -130, o.w + 40, h + 10);
        _pegar(_sprite('muro${o.w.round()}x${h.round()}', b, 1, (c) => dibujarMuroAgua(Pincel(c, 1, k), o.w, h)), b.shift(Offset(o.x, o.arriba)));
      case 'tanque':
        final h = -o.arriba, b = Rect.fromLTRB(-40, -h - 10, o.w + 40, 20);
        _pegar(_sprite('tanque${o.w.round()}x${h.round()}', b, 1, (c) => dibujarTanque(Pincel(c, 1, k), o.w, h)), b.shift(Offset(o.x, bob)));
      case 'arco':
        final b = Rect.fromLTRB(-30, -450, o.w + 30, 30);
        _pegar(_sprite('arco${o.w.round()}', b, 1, (c) => dibujarArco(Pincel(c, 1, k), o.w)), b.shift(Offset(o.x, 0)));
      case 'baluarte':
        final b = Rect.fromLTRB(-16, -86, o.w + 16, 26);
        _pegar(_sprite('baluarte${o.w.round()}', b, 1, (c) => dibujarBaluarte(Pincel(c, 1, k), o.w)), b.shift(Offset(o.x, 0)));
    }
  }

  /// Espuma que deja la moto atrás y el rocío de la nariz.
  void _estela(Mundo m) {
    if (m.muerto >= 0 || m.y < -30) return;
    final d = m.dir.toDouble(), corre = (m.vx.abs() / veloTurbo).clamp(0.0, 1.0);
    for (var k = 0; k < 6; k++) {
      final x = m.x - d * (110 + k * 40 + _t * 160 % 40);
      _mancha(Rect.fromCenter(center: Offset(x, 4), width: 90 - k * 8, height: 22 - k * 2), Color.fromRGBO(255, 255, 255, (.6 - k * .09) * (.4 + .6 * corre)), mezcla: BlendMode.srcOver);
    }
    if (corre > .6) {
      for (var k = 0; k < 6; k++) {
        final u = (_t * 3 + k / 6) % 1;
        _c.drawCircle(Offset(m.x + d * (100 - 50 * u), -10 - 40 * sin(u * pi)), 3 + k % 2 * 1.5, Paint()..color = Color.fromRGBO(255, 255, 255, .8 * (1 - u)));
      }
    }
  }

  /// La moto de agua con el niño manejando y la mascota sentada detrás.
  void _motoHeroe(Mundo m) {
    _c.save();
    _c.translate(m.x, m.y + (m.suelo && m.y > -1 ? sin(_t * 5) * 2 : 0));
    _c.scale(m.dir.toDouble(), 1);
    if (m.muerto >= 0) {
      _c.translate(0, -40);
      _c.rotate(-m.muerto * 5);
      _c.translate(0, 40);
    } else if (!m.suelo) {
      _c.rotate((m.vy / 1000).clamp(-.8, .8) * .3);
    } else if (m.y < -1) {
      _c.rotate(-.26); // Subiendo la rampa.
    }
    _pegar(_imMoto((_t * 8).floor() % 4), _bMoto);
    final id = m.mascota;
    _c.save();
    _c.translate(3, -8);
    dibujarHeroe(
      Pincel(_c, 1),
      fase: m.fase,
      correr: 0,
      suelo: true,
      pedal: .6,
      montura: id == null || mascotaVuela(id)
          ? null
          : () {
              _c.save();
              _c.translate(-60, -46 + sin(_t * 4) * 1.5);
              _c.scale(.55);
              _estampaMascota(id, 1, 0, 0, m.petAccion);
              _c.restore();
              if (m.guardia) _brillo(-66, -108, 18 + sin(_t * 5) * 4, const Color(0xaaffe050));
            },
      vy: m.vy,
      apunta: m.apunta,
      t: _t,
      fogonazo: m.fogonazo,
      atuendo: atuendo,
    );
    _c.restore();
    if (m.escudo || m.burbuja > 0) _escudo(m);
    _c.restore();
  }

  void _medusaLago(Mundo m, Iguana i) {
    _medusa(i);
    // La parte de abajo queda en el agua turbia.
    final k = Color.lerp(const Color(0xff1f7a44), const Color(0xff2aa8e0), _limpio(m, i.x))!;
    _mancha(Rect.fromLTRB(i.x - 90, -6, i.x + 90, i.y + 60), k.withValues(alpha: .75), mezcla: BlendMode.srcOver);
  }

  /// Tiburón: bajo el agua solo se ve la aleta y su sombra; al asomarse saca la cabeza con la
  /// boca abierta, como para morder la moto.
  void _tiburonLago(Mundo m, Iguana i) {
    if (i.viva && i.estado == 'asoma') {
      final u = (1 - i.reloj / duraAsoma).clamp(0.0, 1.0), sube = sin(u * pi);
      final boca = i.boca > .4 ? 1 : 0, q = (i.t * 10).floor() % 6;
      _c.save();
      _c.clipRect(Rect.fromLTRB(i.x - 260, -500, i.x + 260, 4));
      _c.translate(i.x, 90 - 190 * sube);
      _c.scale(i.dir * .95, .95);
      _c.rotate(-1.05);
      _c.translate(-70, 30);
      _pegar(_imTiburon(q, boca), _bTiburon);
      if (i.golpe > 0) _brillo(0, -50, 110, const Color(0xaafff6d0));
      _c.restore();
      // Agua que se abre alrededor.
      _mancha(Rect.fromCenter(center: Offset(i.x + i.dir * 20, 2), width: 190 * (.4 + sube), height: 30), const Color(0xddffffff), mezcla: BlendMode.srcOver);
      return;
    }
    if (!i.viva) {
      // Panza arriba, hundiéndose.
      _c.save();
      _c.clipRect(Rect.fromLTRB(i.x - 200, -400, i.x + 200, 4));
      _c.translate(i.x, min(i.y, 40) - 20);
      _c.scale(i.dir * .9, -.9);
      _pegar(_imTiburon(0, 0), _bTiburon);
      _c.restore();
      return;
    }
    final acecha = i.estado == 'acecha';
    _c.drawOval(Rect.fromCenter(center: Offset(i.x, 26), width: 180, height: 26), Paint()..color = const Color(0x66061810));
    _c.save();
    _c.translate(i.x, 3);
    _c.scale(i.dir * (acecha ? 1.25 : 1.0), acecha ? 1.25 : 1.0);
    _pegar(_sprite('aleta', _bAleta, 1.2, (c) => dibujarAleta(Pincel(c, 1))), _bAleta);
    _c.restore();
    _mancha(Rect.fromCenter(center: Offset(i.x - i.dir * 30, 4), width: acecha ? 120 : 70, height: 14), const Color(0x88ffffff), mezcla: BlendMode.srcOver);
    if (acecha) _alerta(i.x, -110, 40);
  }

  /// Barrilón: medio cuerpo fuera del agua; la otra mitad la tapa el crudo.
  void _barrilon(Mundo m, Iguana i) {
    final furia = i.vida < m.vidaFuriaJefe;
    // Sombra enorme bajo el agua.
    _c.drawOval(Rect.fromCenter(center: Offset(i.x, 34), width: 560, height: 50), Paint()..color = Color.fromRGBO(4, 12, 8, .53 * (1 - _lagoLimpio(m))));
    if (i.viva && i.estado == 'acecha') {
      // Aro que avisa por dónde va a salir.
      final u = (_t * 3) % 1;
      _c.drawOval(Rect.fromCenter(center: Offset(i.x, 4), width: 260 + 80 * u, height: 40 + 12 * u), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = Color.fromRGBO(255, 60, 40, .9 * (1 - u)));
      _alerta(i.x, -140, 50);
    }
    final alza = switch (i.estado) {
      'barriles' => (1 - i.reloj / .9).clamp(0.0, 1.0),
      'ola' => (1 - i.reloj).clamp(0.0, 1.0),
      _ => 0.0,
    };
    if (i.y < 260) {
      final boca = (i.boca * 2).round() / 2;
      _c.save();
      _c.clipRect(Rect.fromLTRB(i.x - 500, -900, i.x + 500, 4));
      _c.translate(i.x, i.y + sin(_t * 2) * 3);
      _c.scale(i.dir * .9, .9);
      final tinte = !i.viva ? (Paint()..colorFilter = const ColorFilter.mode(Color(0xff8a8a8a), BlendMode.modulate)) : null;
      _pegar(_imBarrilon(boca, furia), _bBarrilon, tinte);
      if (i.golpe > 0) _brillo(60, -160, 200, const Color(0xaafff6d0));
      _c.restore();
      // Espuma donde el cuerpo corta el agua.
      for (var k = 0; k < 5; k++) {
        _mancha(Rect.fromCenter(center: Offset(i.x + i.dir * (90 - k * 85), 2 + sin(_t * 4 + k) * 2), width: 120, height: 24), const Color(0xbbffffff), mezcla: BlendMode.srcOver);
      }
    }
    if (i.viva && alza > 0) {
      _c.save();
      _c.clipRect(Rect.fromLTRB(i.x - 600, -900, i.x + 600, 4));
      _c.translate(i.x - i.dir * 380, 0);
      _c.scale(-i.dir.toDouble(), 1);
      dibujarColaJefe(Pincel(_c, 1), alza: alza);
      _c.restore();
      _mancha(Rect.fromCenter(center: Offset(i.x - i.dir * 380, 0), width: 160, height: 26), const Color(0xccffffff), mezcla: BlendMode.srcOver);
    }
    if (i.viva && i.estado == 'mareada') {
      for (var k = 0; k < 3; k++) {
        final a = _t * 4 + k * 2 * pi / 3;
        _c.drawCircle(Offset(i.x + i.dir * 120 + cos(a) * 60, i.y - 330 + sin(a) * 16), 9, Paint()..color = const Color(0xffffe050));
      }
    }
  }

  void _proyectilLago(Mundo m, Proyectil p) {
    switch (p.tipo) {
      case TipoProy.barril:
        if (p.espera > 0 || p.vy > 0) {
          // Aviso de dónde va a caer.
          final u = p.espera > 0 ? 1 - (p.espera / 1.4).clamp(0.0, 1.0) : 1.0;
          _c.drawOval(Rect.fromCenter(center: Offset(p.x, 4), width: 50 + 60 * u, height: 14 + 6 * u), Paint()..color = Color.fromRGBO(230, 30, 20, .3 + .4 * u));
          if (p.espera > 0) {
            _alerta(p.x, -160, 44);
            return;
          }
        }
        _c.save();
        _c.translate(p.x, p.y);
        _c.rotate(p.t * 5);
        _c.scale(1.15);
        _pegar(_imBarril, _bBarril);
        _c.restore();
      case TipoProy.rayo:
        if (p.espera > 0) {
          // Aro brillante en el agua: ahí va a caer.
          final u = (_t * 4) % 1, a = 1 - (p.espera / avisoRayo).clamp(0.0, 1.0);
          _c.drawOval(Rect.fromCenter(center: Offset(p.x, 4), width: p.radio * 2.4, height: 34), Paint()..color = Color.fromRGBO(255, 230, 90, .25 + .35 * a));
          _c.drawOval(Rect.fromCenter(center: Offset(p.x, 4), width: p.radio * (1.2 + 1.4 * u), height: 18 + 22 * u), Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..color = Color.fromRGBO(255, 255, 180, 1 - u));
          return;
        }
        final s = (p.x ~/ 37) % 6;
        const b = Rect.fromLTRB(-130, -20, 130, 360);
        final largo = ySuelo + 30.0, e = largo / 340;
        _pegar(_sprite('rayo$s', b, .6, (c) => dibujarRayo(c, 340, s)), Rect.fromLTRB(p.x + b.left * 1.3, -largo + b.top * e, p.x + b.right * 1.3, -largo + b.bottom * e));
        _brillo(p.x, 0, 220, const Color(0xccfff0ff));
      case TipoProy.aceite:
        final a = atan2(p.vy, p.vx);
        for (var k = 0; k < 4; k++) {
          _c.drawCircle(Offset(p.x - cos(a) * k * 10, p.y - sin(a) * k * 10), 15 - k * 3, Paint()..color = Color.fromRGBO(20, 14, 10, 1 - k * .2));
        }
        _c.drawCircle(Offset(p.x - 5, p.y - 5), 4, Paint()..color = const Color(0x99c8b0ff));
      default:
    }
  }

  // ------------------------------------------------------------ Delante

  void _frenteLago(Mundo m) {
    // El tramo del puente que queda más cerca que la moto.
    if (camX < 4200) _puente(m, 1, _colorHorizonte(_tormenta(m)), .3, 1);
    // El fogonazo de un relámpago que cae cerca.
    for (final p in m.proyectiles) {
      if (p.tipo == TipoProy.rayo && p.espera <= 0) {
        _c.drawRect(Rect.fromLTWH(-20, -20, _w + 40, altoVista + 40), Paint()..color = Color.fromRGBO(255, 250, 255, .35 * (1 - p.vivo / duraRayo).clamp(0.0, 1.0)));
        break;
      }
    }
    final f = _tormenta(m);
    final (_, u) = _cicloRayo(m);
    if (f > 0 && u < .08) _c.drawRect(Rect.fromLTWH(-20, -20, _w + 40, altoVista + 40), Paint()..color = Color.fromRGBO(255, 255, 255, .12 * f * (1 - u / .08)));
    // Calor: el resplandor del sol de día.
    if (f < 1) _brillo(_w * .8, 118, 520, Color.fromRGBO(255, 200, 90, .12 * (1 - f)));
    // Recién subido a la moto: la escena entra con un destello de agua.
    if (m.montadoT < .7) {
      _c.drawRect(Rect.fromLTWH(-20, -20, _w + 40, altoVista + 40), Paint()..color = Color.fromRGBO(235, 250, 255, .9 * (1 - m.montadoT / .7)));
    }
  }

  /// Icono de cada mancha en el marcador: gota azul si ya está limpia.
  void _iconoMancha(double x, bool limpia) {
    if (limpia) _brillo(x, 34, 24, const Color(0x9958c8ff));
    final gota = Path()
      ..moveTo(x, 20)
      ..quadraticBezierTo(x + 13, 36, x + 9, 42)
      ..quadraticBezierTo(x, 50, x - 9, 42)
      ..quadraticBezierTo(x - 13, 36, x, 20);
    _c.drawPath(gota, Paint()..color = limpia ? const Color(0xff4fc8ff) : const Color(0xff141010));
    _c.drawCircle(Offset(x - 3, 38), 3, Paint()..color = limpia ? const Color(0xccffffff) : const Color(0x66c8a0ff));
  }
}
