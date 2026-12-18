part of 'pintor.dart';

/// Mundo 10: la huida del cóndor. El juego corre en un espacio plano (el piso en y = 0) y aquí
/// cada cosa se baja según el desnivel de la montaña donde está: así se ve bajando el Pico
/// Espejo, colgando de las guayas, por Mucuchíes, subiendo el páramo y hasta la Laguna Negra.
extension PintorHuida on Pintor {
  /// Cuánto se baja lo que está en [x] (la montaña y, en las guayas, el valle de abajo).
  double _d(double x) => _m.huida!.desnivel(x);

  /// Lo que se hunde el terreno por debajo del camino (el valle bajo las guayas y el
  /// precipicio de la cumbre). No afecta el juego: solo el dibujo.
  double _hondo(Huida k, double x) {
    if (x < 150) return min(900, (150 - x) * 3.2);
    if (!k.enGuayas(x)) return 0;
    final u = (x - k.guayaA) / (k.guayaB - k.guayaA);
    return 1000 * pow(sin(pi * u), .7).toDouble();
  }

  void _pintarHuida(Mundo m, double dt) {
    final k = m.huida!, mt = k.montana;
    // Cámara: el jugador un poco a la izquierda; en la foto, el nido a la vista; al final,
    // la laguna.
    var meta = m.x - _w * .28;
    if (!k.corriendo) meta = min(meta, mt.nido - 520);
    if (k.final_ >= 0) meta = min(meta, mt.orilla - _w * .42);
    _camSuave = _camSuave == null || (meta - _camSuave!).abs() > 1500 ? meta : _camSuave! + (meta - _camSuave!) * min(1, dt * 6);
    camX = _camSuave!;
    // Altura: se sigue la montaña donde está el jugador; colgado se mira más hacia arriba.
    final metaY = 110.0 - (k.colgado ? 160 : 0) - (k.final_ >= 0 ? 40 : 0);
    _camYHuida = _camYHuida == null || (metaY - _camYHuida!).abs() > 600 ? metaY : _camYHuida! + (metaY - _camYHuida!) * min(1, dt * 3);
    final camY = _d(m.x) + _camYHuida!;
    _desvioY = _d(m.x) - camY;

    final x0 = camX - 120, x1 = camX + _w + 120;
    final tr = k.tramo(m.x);
    _cieloHuida(m, k, tr);
    _montesHuida(k);

    _c.save();
    _c.translate(-camX, ySuelo - camY);
    _decoradoAtras(m, k, x0, x1);
    _sueloHuida(m, k, x0, x1);
    _decoradoMedio(m, k, x0, x1);
    if (k.enGuayas(x0) || k.enGuayas(x1)) _guayas(m, k, x0, x1);
    for (final o in k.estorbos) {
      if (o.x > x1) break;
      if (o.x + o.w > x0) _estorbo(k, o);
    }
    _aros(m, k, x0, x1, frente: false);
    for (final g in m.mangos) {
      if (g.tomado || g.x < x0 || g.x > x1) continue;
      _mango(g.x, g.y + _d(g.x) + sin(_t * 3 + g.x) * 4, g.dorado);
    }
    for (final i in m.iguanas) {
      if (i.x < x0 - 200 || i.x > x1 + 200) continue;
      if (i.tipo == Tipo.zamuro) {
        _zamuroGuaya(i);
      } else {
        _c.save();
        _c.translate(0, _d(i.x));
        _iguana(m, i);
        _c.restore();
      }
    }
    _fantasma(m);
    _rival(m);
    _heroeHuida(m, k);
    _aros(m, k, x0, x1, frente: true);
    for (final p in m.proyectiles) {
      _c.save();
      _c.translate(0, _d(p.x));
      _proyectil(m, p);
      _c.restore();
    }
    for (final p in m.particulas) {
      final a = (p.vida / p.total).clamp(0.0, 1.0), col = Color(p.color), o = Offset(p.x, p.y + _d(p.x));
      _c.drawCircle(o, p.r * (.4 + a * .6), Paint()..color = col.withValues(alpha: col.a * a));
    }
    if (m.x > mt.orilla - 3000) _laguna(m, k, x0, x1);
    _condor(m, k);
    if (tr == Tramo.paramo || tr == Tramo.bajada) _mariposasHuida(x0, x1);
    _c.restore();

    _climaHuida(m, k);
    _alertaCondor(m, k);
    if (k.flash > 0) _c.drawRect(Rect.fromLTWH(0, 0, _w, altoVista), Paint()..color = Color.fromRGBO(255, 255, 255, k.flash));
  }

  // --- El cielo y las montañas de fondo ------------------------------------------------------------

  /// Colores del cielo (arriba, medio, horizonte) de cada tramo.
  static (int, int, int) _cieloDe(Tramo t) => switch (t) {
    Tramo.cumbre || Tramo.nevada || Tramo.estacion => (0x5f7288, 0x9aacbe, 0xdde4ec),
    Tramo.guayas => (0x6a7c92, 0xa8b8c8, 0xe4eaf0),
    Tramo.llegada || Tramo.pueblo => (0x4a88c8, 0x94c0e4, 0xe4eef4),
    Tramo.paramo => (0x4a2c7a, 0xc8609a, 0xffb050),
    Tramo.bajada => (0x5a3c8a, 0xe08080, 0xffcc90),
    Tramo.laguna => (0x2a6ac0, 0x80b8e8, 0xdcecf8),
  };

  /// El tramo de [x], el anterior y cuánto va del uno al otro, para que nada cambie de golpe.
  (Tramo, Tramo, double) _mezcla(Huida k, double x, [double largo = 2600]) {
    final t = k.tramo(x), i = Tramo.values.indexOf(t);
    if (i == 0) return (t, t, 1);
    final u = ((x - k.montana.inicio(t)) / largo).clamp(0.0, 1.0);
    return (Tramo.values[i - 1], t, u * u * (3 - 2 * u));
  }

  void _cieloHuida(Mundo m, Huida k, Tramo tr) {
    final (a, b, u) = _mezcla(k, m.x);
    final ca = _cieloDe(a), cb = _cieloDe(b);
    Color mez(int p, int q) => Color.lerp(Color(0xff000000 | p), Color(0xff000000 | q), u)!;
    final cols = [mez(ca.$1, cb.$1), mez(ca.$2, cb.$2), mez(ca.$3, cb.$3)];
    final r = Rect.fromLTWH(0, 0, _w, altoVista);
    _c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, cols, const [0, .55, 1]));
    // El páramo mágico: sol del atardecer, arcoíris y destellos.
    final magia = _magia(k, m.x);
    if (magia > 0) {
      _brillo(_w * .78, 250, 260, Color.fromRGBO(255, 200, 120, .45 * magia));
      _c.drawCircle(Offset(_w * .78, 250), 54, Paint()..color = Color.fromRGBO(255, 236, 190, .9 * magia));
      const arco = [0xffff4040, 0xffff9a30, 0xffffe040, 0xff50d060, 0xff40a0ff, 0xff6050e0, 0xffa050d0];
      for (final (n, col) in arco.indexed) {
        _c.drawArc(
          Rect.fromCircle(center: Offset(_w * .42, 560), radius: 520.0 - n * 13),
          pi,
          pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 13
            ..color = Color(col).withValues(alpha: .26 * magia),
        );
      }
    }
    // Nubes que pasan despacio.
    for (var i = 0; i < 6; i++) {
      final x = (i * 397 - camX * .05 + _t * 8) % (_w + 600) - 300, y = 90.0 + i * 37 % 140;
      _mancha(Rect.fromCenter(center: Offset(x, y), width: 420, height: 90), Color.fromRGBO(255, 255, 255, magia > 0 ? .35 : .55), mezcla: BlendMode.srcOver);
    }
  }

  /// Qué tanto se ve la magia del páramo (0 a 1).
  double _magia(Huida k, double x) {
    final (a, b, u) = _mezcla(k, x);
    double f(Tramo t) => t == Tramo.paramo
        ? 1
        : t == Tramo.bajada
        ? .55
        : 0;
    return f(a) + (f(b) - f(a)) * u;
  }

  static const _cajaMonte = Rect.fromLTWH(0, -440, 2400, 840), _capasMonte = [(.035, 450.0), (.09, 545.0)];

  Image _monte(String estilo, double f) => _sprite('monte_${estilo}_$f', _cajaMonte, .5, (c) => _cordillera(Pincel(c, 1, (f * 100).round()), estilo, f));

  /// Las cordilleras del fondo: sistemas montañosos extensos, de crestas irregulares con la cima
  /// nevada, o verdes con bosque, o del páramo al atardecer.
  void _montesHuida(Huida k) {
    final (a, b, u) = _mezcla(k, camX + _w / 2, 3000);
    void capa(String estilo, double f, double y, double alfa) {
      if (alfa <= .01) return;
      const r = _cajaMonte;
      final im = _monte(estilo, f);
      final dx = -(camX * f) % 2400;
      final q = Paint()..color = Color.fromRGBO(255, 255, 255, alfa);
      for (var x = dx - 2400; x < _w; x += 2400) {
        _pegar(im, Rect.fromLTWH(x - 1.5, r.top + y, r.width + 3, r.height), q); // Encimadas: sin costura.
      }
    }

    String estilo(Tramo t) => switch (t) {
      Tramo.cumbre || Tramo.nevada || Tramo.estacion || Tramo.guayas => 'nieve',
      Tramo.llegada || Tramo.pueblo => 'verde',
      Tramo.paramo || Tramo.bajada => 'paramo',
      Tramo.laguna => 'laguna',
    };
    for (final (f, y) in _capasMonte) {
      final ea = estilo(a), eb = estilo(b);
      if (ea == eb) {
        capa(eb, f, y, 1);
      } else {
        capa(ea, f, y, 1 - u);
        capa(eb, f, y, u);
      }
    }
  }

  /// Una cordillera que empalma consigo misma cada 2400: la cresta es una suma de ondas de
  /// periodo entero (grandes masas y picos agudos encima). Cada cumbre tiene su cara en sombra
  /// (una cuña que baja en diagonal), quebradas, nieve que baja más en lo alto y, en las verdes,
  /// bosque en la falda.
  static void _cordillera(Pincel p, String estilo, double f) {
    const ancho = 2400.0, paso = 8.0, n = 300;
    final lejos = f < .06, r = p.r;
    final freq = lejos ? const [1, 2, 3, 5, 7, 11, 17, 25] : const [2, 3, 5, 8, 12, 19, 29, 41];
    final fase = [for (final _ in freq) r.nextDouble() * 2 * pi];
    final crudo = <double>[];
    for (var i = 0; i <= n; i++) {
      final x = i * paso / ancho * 2 * pi;
      var h = 0.0;
      for (var k = 0; k < freq.length; k++) {
        final v = sin(freq[k] * x + fase[k]), a = 1 / pow(k + 1, 1.15);
        h += k < 3 ? a * v : a * .55 * (1 - 2 * v.abs()); // Lo fino da crestas agudas.
      }
      crudo.add(h);
    }
    final mn = crudo.reduce(min), mx = crudo.reduce(max);
    final y = [for (final h in crudo) -((lejos ? 110.0 : 60.0) + pow((h - mn) / (mx - mn), 1.3) * (lejos ? 300 : 200))];
    final (roca, nieve, verde) = switch (estilo) {
      'nieve' => (lejos ? 0x7e8aa0 : 0x5e6a80, 0xf4f8ff, 0x5e6a80),
      'verde' => (lejos ? 0x7a98a4 : 0x58788a, 0xeef4f8, 0x3f6a42),
      'paramo' => (lejos ? 0x86669a : 0x66566e, 0xffe4d8, 0x56486a),
      _ => (lejos ? 0x6a8aa4 : 0x4a7088, 0xeef4f8, 0x2f5a3a),
    };
    Color k3(int v) => Color(0xff000000 | v);
    final c = p.c;
    final cresta = Path()..moveTo(0, 400);
    for (var i = 0; i <= n; i++) {
      cresta.lineTo(i * paso, y[i]);
    }
    cresta.lineTo(ancho, 400);
    cresta.close();
    final verdeFalda = estilo == 'verde' || estilo == 'laguna';

    // Las cuñas de sombra: de cada cumbre baja una arista en diagonal, y a su derecha (donde no
    // da la luz) la roca es más oscura.
    final cunas = <Path>[];
    for (var i = 1; i < n; i++) {
      if (!(y[i] < y[i - 1] && y[i] <= y[i + 1])) continue; // Cumbre: máximo local.
      var v = i + 1;
      while (v < n && y[v] < y[v + 1]) {
        v++;
      }
      for (final off in [-ancho, 0.0, ancho]) {
        cunas.add(
          Path()
            ..moveTo(i * paso + off, y[i])
            ..addPolygon([
              for (var q = i; q <= v; q++) Offset(q * paso + off, y[q]),
              Offset(v * paso + off, 400),
              Offset(i * paso + off - 330 - (v - i) * paso * .35, 400),
            ], true),
        );
      }
    }

    c.drawPath(
      cresta,
      Paint()
        ..shader = Gradient.linear(
          const Offset(0, -420),
          const Offset(0, 80),
          [Color.lerp(k3(roca), const Color(0xffffffff), .22)!, k3(roca), Color.lerp(k3(roca), k3(verde), verdeFalda ? .85 : .5)!],
          const [0, .55, 1],
        ),
    );
    c.save();
    c.clipPath(cresta);
    for (final cu in cunas) {
      c.drawPath(
        cu,
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)
          ..shader = Gradient.linear(const Offset(0, -420), const Offset(0, 120), const [Color(0x66101830), Color(0x14101830)]),
      );
    }
    // Quebradas y estratos que bajan por la ladera.
    for (var q = 0; q < 46; q++) {
      final i = r.nextInt(n - 2);
      if (y[i] > -110) continue;
      var o = Offset(i * paso, y[i] + 6);
      final raya = Path()..moveTo(o.dx, o.dy);
      for (var s = 0; s < 6; s++) {
        o += Offset((r.nextDouble() - .55) * 26, 42 + r.nextDouble() * 20);
        raya.lineTo(o.dx, o.dy);
      }
      c.drawPath(
        raya,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 + r.nextDouble() * 4
          ..color = const Color(0x22000000),
      );
      c.drawPath(
        raya.shift(const Offset(5, 0)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0x12ffffff),
      );
    }
    if (verdeFalda && !lejos) {
      for (var q = 0; q < 320; q++) {
        final x = r.nextDouble() * ancho, yy = -4 - r.nextDouble() * 150, t = 8 + r.nextDouble() * 10;
        c.drawPath(
          Path()..addPolygon([Offset(x - t * .5, yy), Offset(x, yy - t * 2.2), Offset(x + t * .5, yy)], true),
          Paint()..color = k3(0x1f4a2a).withValues(alpha: .5),
        );
      }
    }
    c.restore();

    // Nieve en lo alto: baja más cuanto más alto es el pico, con borde irregular; las cuñas de
    // sombra se la tiñen de azul.
    final linea = verdeFalda ? (lejos ? -300.0 : -225.0) : (lejos ? -235.0 : -170.0);
    var i = 0;
    while (i < n) {
      if (y[i] >= linea) {
        i++;
        continue;
      }
      var j = i;
      while (j < n && y[j] < linea) {
        j++;
      }
      final arriba = [for (var q = i; q <= j; q++) Offset(q * paso, y[q])];
      final abajo = [
        for (var q = j; q >= i; q--) Offset(q * paso, y[q] + max(0.0, (linea - y[q]) * .9 + 12 + 15 * sin(q * .55 + fase[0]) + 9 * sin(q * 1.7 + fase[1]))),
      ];
      final nv = Path()..addPolygon([...arriba, ...abajo], true);
      c.drawPath(nv, Paint()..color = k3(nieve));
      c.save();
      c.clipPath(nv);
      for (final cu in cunas) {
        c.drawPath(
          cu,
          Paint()
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5)
            ..color = const Color(0x7a6a86b8),
        );
      }
      c.restore();
      c.drawPath(
        Path()..addPolygon(arriba, false),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0x66ffffff),
      );
      i = j + 1;
    }
    // Neblina al pie.
    c.drawRect(
      const Rect.fromLTWH(0, -120, ancho, 540),
      Paint()..shader = Gradient.linear(const Offset(0, -120), const Offset(0, 160), [const Color(0x00ffffff), const Color(0xaaf0f4f8)]),
    );
  }
}
