part of 'pintor.dart';

/// El Parque Zoológico La Guaricha (mundo 8): un día radiante y mágico. Rayos de luz entre los
/// árboles, mariposas, pétalos dorados de araguaney, lagunas con tortugas gigantes, las jaulas
/// abiertas y los animales sueltos. Los animales dormidos flotan en una burbuja hasta su jaula.
extension PintorZoo on Pintor {
  // ------------------------------------------------------------ Cielo y fondo

  void _cieloZoo(Mundo m) {
    _sol(.8);
    // Nubes de algodón.
    for (var q = 0; q < 6; q++) {
      final x = (q * 400 - camX * .03 + _t * 7) % (_w + 700) - 350, y = 60.0 + q * 47 % 150;
      const b = Rect.fromLTRB(-150, -80, 150, 40);
      final im = _sprite('nubeZoo${q % 3}', b, .8, (c) {
        final rr = Random(q % 3 + 21);
        for (var k = 0; k < 7; k++) {
          final cx = -100 + k * 33.0, cy = -10 - sin(k / 6 * pi) * 34 + rr.nextDouble() * 8;
          c.drawCircle(Offset(cx, cy + 6), 32 + rr.nextDouble() * 14, Paint()..color = const Color(0xffd8ecfa));
        }
        for (var k = 0; k < 7; k++) {
          final cx = -100 + k * 33.0, cy = -14 - sin(k / 6 * pi) * 34;
          c.drawCircle(Offset(cx, cy), 28 + (k * 7 % 12), Paint()..color = const Color(0xffffffff));
        }
      });
      _pegar(im, b.shift(Offset(x, y)));
    }
    // Lomas lejanas con árboles, verdes y doradas.
    const b = Rect.fromLTWH(0, -230, 1600, 232);
    final lomas = _sprite('lomasZoo', b, .6, _lomasZoo);
    final ox = -(camX * .13) % 1600;
    for (var x = ox - 1600; x < _w; x += 1600) {
      _pegar(lomas, b.shift(Offset(x, ySuelo - 40)));
    }
  }

  static void _lomasZoo(Canvas c) {
    final r = Random(8);
    void loma(double alto, Color k, double f, double fase) {
      final o = Path()..moveTo(0, 2);
      for (var x = 0.0; x <= 1600; x += 20) {
        o.lineTo(x, -alto - sin(x / 1600 * 2 * pi * f + fase) * 30 - sin(x / 1600 * 2 * pi * f * 3) * 10);
      }
      o
        ..lineTo(1600, 2)
        ..close();
      c.drawPath(o, Paint()..color = k);
    }

    loma(150, const Color(0xff8ac8b0), 2, 0);
    loma(100, const Color(0xff6ab884), 3, 1);
    // Copas de árboles lejanos, algunas doradas de araguaney.
    for (var i = 0; i < 70; i++) {
      final x = r.nextDouble() * 1600, y = -40 - r.nextDouble() * 70, rr = 18 + r.nextDouble() * 22;
      final k = i % 9 == 0 ? const Color(0xffe8c040) : i % 13 == 0 ? const Color(0xfff09a40) : Color.lerp(const Color(0xff4a9a4a), const Color(0xff7ac060), r.nextDouble())!;
      c.drawCircle(Offset(x, y), rr, Paint()..color = k);
      c.drawCircle(Offset(x - rr * .3, y - rr * .3), rr * .5, Paint()..color = const Color(0x22ffffff));
    }
    loma(30, const Color(0xff4c9a4a), 4, 2);
  }

  /// Luz cálida al pie de los lugares de fondo.
  void _brumaZoo() => _c.drawRect(
    Rect.fromLTWH(-20, ySuelo - 220, _w + 40, 230),
    Paint()..shader = Gradient.linear(const Offset(0, ySuelo - 220), const Offset(0, ySuelo), const [Color(0x00fff6d0), Color(0x50fff6d0)]),
  );

  // ------------------------------------------------------------ Jaulas

  /// Las jaulas del recorrido: fondo, los animales que ya duermen adentro y los barrotes.
  void _jaulasZoo(Mundo m, double x0, double x1) {
    for (final (k, p) in m.postes.indexed) {
      if (p.x + 200 < x0 || p.x - 200 > x1) continue;
      _c.save();
      _c.translate(p.x, 0);
      const b = Rect.fromLTRB(-175, -360, 175, 4);
      _pegar(_sprite('jaulaFondo', b, 1, (c) => dibujarJaula(Pincel(c, 1), abierta: true, frente: false)), b);
      // Los que ya volvieron, dormidos sobre la paja.
      for (final (n, e) in p.dormidos.take(6).indexed) {
        final dx = -96 + (n % 3) * 96.0 + (n ~/ 3) * 40, s = n >= 3 ? .42 : .5;
        _c.save();
        _c.translate(dx, -56 - (n ~/ 3) * 4);
        _c.scale(s);
        _estampaDormido(e);
        _c.restore();
        if (((_t * .8 + n * .37) % 1) < .6) {
          final u = (_t * .8 + n * .37) % 1;
          texto(_c, 'z', Offset(dx + 20 + u * 20, -110 - u * 60), 16 + u * 10, al: TextAlign.center, ancho: 40, color: Color.fromRGBO(220, 240, 255, 1 - u / .6));
        }
      }
      final cerrada = p.listo;
      final f = Rect.fromLTRB(-160, -280, 160, 4);
      _pegar(_sprite('jaulaFrente$cerrada', f, 1, (c) => dibujarJaula(Pincel(c, 1), abierta: !cerrada, frente: true)), f);
      // El cartel con el nombre de sus animales.
      final nombre = animalesZoo[m.nivel.jaulas[k]]!.$2.toUpperCase();
      Pincel(_c, 1).caja(-80, -238, 160, 34, cerrada ? 0x2f9a52 : 0xfaf4e4, rad: 8);
      texto(_c, nombre, const Offset(0, -221), 20, al: TextAlign.center, ancho: 200, color: cerrada ? const Color(0xffffffff) : const Color(0xff1f6a3a));
      if (cerrada) _brillo(0, -150, 120 + sin(_t * 3) * 10, const Color(0x3070ffa0));
      _c.restore();
    }
  }

  /// Flecha sobre la jaula que ya se puede cerrar, cuántos animales faltan y el aro de progreso.
  void _avisoJaulas(Mundo m) {
    for (final (k, p) in m.postes.indexed) {
      if (p.listo || (p.x - m.x).abs() > 900) continue;
      final faltan = m.iguanas.where((i) => i.poste == k && i.viva && i.residente).length;
      if (faltan > 0) {
        final (uno, varios, los) = animalesZoo[m.nivel.jaulas[k]]!;
        final a = los.startsWith('las') ? 'a' : 'o';
        texto(_c, faltan == 1 ? '1 $uno suelt$a' : '$faltan $varios suelt${a}s', Offset(p.x, -380), 22, al: TextAlign.center, ancho: 300, color: const Color(0xffffe08a));
        continue;
      }
      texto(_c, '▼', Offset(p.x, -386 + sin(_t * 6) * 8), 34, al: TextAlign.center, ancho: 80, color: const Color(0xff70ffa0));
      texto(_c, '¡Ciérrala!', Offset(p.x, -420), 22, al: TextAlign.center, ancho: 300, color: const Color(0xffb8ffc8));
      if (p.progreso <= 0) continue;
      final r = Rect.fromCircle(center: Offset(p.x, -150), radius: 46);
      for (final (a, c) in [(2 * pi, const Color(0x99000000)), (2 * pi * p.progreso, const Color(0xff70ffa0))]) {
        _c.drawArc(r, -pi / 2, a, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..color = c);
      }
    }
  }

  void _iconoJaula(double x, bool cerrada) {
    if (cerrada) _brillo(x, 34, 24, const Color(0x9970ffa0));
    final r = Rect.fromCenter(center: Offset(x, 36), width: 24, height: 24);
    _c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)), Paint()..color = cerrada ? const Color(0xff2f9a52) : const Color(0x88303a58));
    for (var k = 1; k < 4; k++) {
      _c.drawLine(Offset(r.left + k * 6, r.top + 2), Offset(r.left + k * 6, r.bottom - 2), Paint()
        ..strokeWidth = 2
        ..color = cerrada ? const Color(0xffd8ffe0) : const Color(0x88a0a8c0));
    }
    _c.drawArc(Rect.fromCenter(center: Offset(x, 24), width: 24, height: 14), pi, pi, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = cerrada ? const Color(0xff2f9a52) : const Color(0x88303a58));
  }

  // ------------------------------------------------------------ Lagunas

  /// Juncos y lirios en las orillas, hojas de nenúfar, y las tortugas gigantes y troncos que flotan.
  void _lagunasZoo(Mundo m, double x0, double x1) {
    for (final h in m.huecos) {
      if (!h.agua || h.b < x0 - 100 || h.a > x1 + 100) continue;
      for (var x = h.a + 40; x < h.b - 30; x += 70) {
        if (m.plataformas.any((p) => x > p.x - 30 && x < p.x + p.w + 30)) continue;
        final y = 16 + sin(_t * 1.5 + x) * 1.5;
        _c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 34, height: 9), Paint()..color = const Color(0xff4aa84a));
        if ((x ~/ 70).isEven) _c.drawCircle(Offset(x + 4, y - 4), 4, Paint()..color = const Color(0xffffffff));
      }
      for (final (e, s) in [(h.a, 1.0), (h.b, -1.0)]) {
        for (var k = 0; k < 5; k++) {
          final x = e + s * (6 + k * 7.0), alto = 50.0 + k * 13 % 30;
          final v = sin(_t * 1.3 + k) * 4;
          _c.drawLine(Offset(x, 14), Offset(x + v, 14 - alto), Paint()
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xff3a8a34));
          if (k.isOdd) _c.drawOval(Rect.fromCenter(center: Offset(x + v, 10 - alto), width: 6, height: 16), Paint()..color = const Color(0xff8a5a2a));
        }
      }
    }
    for (final p in m.plataformas) {
      if ((p.tipo != 'caparazon' && p.tipo != 'troncoflota') || p.x + p.w + 60 < x0 || p.x - 60 > x1) continue;
      final y = p.y + sin(_t * 2 + p.x) * 2;
      _c.save();
      _c.translate(p.x, y);
      p.tipo == 'caparazon' ? dibujarCaparazon(Pincel(_c, 1), p.w, _t + p.x) : dibujarTroncoFlota(Pincel(_c, 1), p.w);
      _c.restore();
      // Ondas alrededor.
      final u = (_t * .7 + p.x * .01) % 1;
      _c.drawOval(Rect.fromCenter(center: Offset(p.x + p.w / 2, 14), width: p.w + 40 + 60 * u, height: 10 + 6 * u), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Color.fromRGBO(230, 255, 250, .5 * (1 - u)));
    }
  }

  // ------------------------------------------------------------ Animales

  /// Dibuja los animales del zoológico; false = es de los de siempre (iguana, mono, serpiente).
  bool _animalZoo(Mundo m, Iguana i) {
    if (i.tipo == Tipo.jefe) {
      _mandril(m, i);
      return true;
    }
    if (!i.viva) {
      _burbujaDormido(m, i);
      return true;
    }
    switch (i.tipo) {
      case Tipo.felino:
        _felino(i);
      case Tipo.caiman:
        _caiman(i);
      case Tipo.guacamaya:
        _guacamaya(i);
      case Tipo.tortuga:
        _tortuga(i);
      default:
        return false;
    }
    if (i.golpe > 0) _brillo(i.x, i.y - i.alto * .5, 80, const Color(0xaab8e8ff));
    return true;
  }

  /// Cada animal dormido, como estampa: la misma para la burbuja y para la jaula.
  void _estampaDormido(String e) {
    const b = Rect.fromLTRB(-130, -130, 130, 20);
    _pegar(_sprite('zzz/$e', b, 1, (c) {
      final p = Pincel(c, 1);
      switch (e) {
        case 'tigre' || 'leon':
          c.scale(.62);
          dibujarFelino(p, leon: e == 'leon', paso: 0, agazapa: 1, dormido: true);
        case 'caiman':
          c.scale(.55);
          dibujarCaiman(p, t: 0, dormido: true);
        case 'guacamaya':
          c.translate(0, -30);
          dibujarGuacamayaZoo(p, ala: -.2, dormida: true);
        case 'tortuga':
          c.scale(.9);
          dibujarTortuga(p, paso: 0, dormida: true);
        case 'mono':
          dibujarMono(p, t: 0, piedra: false, dormido: true);
        case 'serpiente':
          c.translate(0, -10);
          c.rotate(pi / 2);
          dibujarSerpiente(p, t: 0, alto: 70, dormida: true);
        default:
          c.scale(.7);
          dibujarIguana(p, pielVerde, t: 0, dormida: true);
      }
    }), b);
  }

  /// El animal dormido en su burbuja: se queda un momento donde cayó y después vuela en arco
  /// hasta su jaula, cada vez más pequeño, dejando una estela de brillitos.
  void _burbujaDormido(Mundo m, Iguana i) {
    final u = i.caida, s = Curva.suave(((u - duraSueno) / (duraViaje - duraSueno)).clamp(0.0, 1.0));
    final desde = Offset(i.x, i.y - i.alto * .5);
    final jaula = i.poste >= 0 ? Offset(m.postes[i.poste].x, -140) : desde + const Offset(0, -700);
    final o = Offset.lerp(desde, jaula, s)! + Offset(0, -260 * sin(s * pi));
    final crece = Curva.suave((u / .3).clamp(0.0, 1.0)), e = 1 - .6 * s;
    final r = (max(i.largo, i.alto) * .62 + 20) * crece * e;
    for (var k = 1; k <= 5 && s > 0; k++) {
      final q = max(0.0, s - k * .05), p = Offset.lerp(desde, jaula, q)! + Offset(0, -260 * sin(q * pi));
      _brillo(p.dx, p.dy, 16 - k * 2, Color.fromRGBO(190, 240, 255, .5 - k * .08));
    }
    _c.save();
    _c.translate(o.dx, o.dy + 20 * e);
    _c.scale(e * (i.tipo == Tipo.felino || i.tipo == Tipo.caiman ? .9 : 1.1));
    _estampaDormido(i.especie);
    _c.restore();
    if (r > 4) _burbuja(o, r, const Color(0xff8fd8ff), 1 - max(0.0, (u - duraViaje + .25) / .25));
    if (s < .3) {
      final z = (_t * 1.2) % 1;
      texto(_c, 'Zzz', Offset(o.dx + r * .6 + z * 16, o.dy - r - z * 30), 22, al: TextAlign.center, ancho: 80, color: Color.fromRGBO(230, 245, 255, 1 - z));
    }
  }

  void _felino(Iguana i) {
    final leon = i.especie == 'leon';
    if (i.estado == 'agazapa') _alerta(i.x + i.dir * 60, -170, 40);
    if (i.y > -40) _sombra(i.x, 150, 1 + i.y / 300);
    final q = (i.x / 9).floor() % 10, boca = (i.boca * 2).round() / 2;
    final agazapa = i.estado == 'agazapa' ? 1 : 0, salto = i.estado == 'salta' ? 1 : 0, quieto = i.estado == 'jadea' ? 1 : 0;
    const b = Rect.fromLTRB(-140, -175, 150, 10);
    final im = _sprite('felino$leon/${quieto == 1 ? 0 : q}/$boca/$agazapa/$salto', b, 1,
        (c) => dibujarFelino(Pincel(c, 1), leon: leon, paso: quieto == 1 ? 0 : q / 10 * 2 * pi, boca: boca, agazapa: agazapa.toDouble(), salto: salto.toDouble()));
    _c.save();
    _c.translate(i.x, i.y);
    _c.scale(i.dir * .95, .95);
    if (salto == 1) _c.rotate(atan2(i.vy, i.vx.abs() + 200) * .4);
    _pegar(im, b);
    _c.restore();
  }

  void _caiman(Iguana i) {
    final agua = i.estado == 'nada' || i.estado == 'burbujea';
    if (i.estado == 'burbujea') {
      for (var k = 0; k < 6; k++) {
        final u = (_t * 2.4 + k * .17) % 1;
        _c.drawCircle(Offset(i.x + (k - 2.5) * 22, 6 - 30 * u), 4 + 5 * u, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Color.fromRGBO(255, 255, 255, 1 - u));
      }
      _alerta(i.x, -90, 44);
    }
    if (!agua && i.y > -40) _sombra(i.x, 170);
    final q = (i.x / 10).floor() % 6, boca = (i.boca * 2).round() / 2;
    const b = Rect.fromLTRB(-160, -80, 150, 16);
    final im = _sprite('caiman/$q/$boca', b, 1, (c) => dibujarCaiman(Pincel(c, 1), t: q / 6 * 2 * pi, boca: boca, paso: q / 6 * 2 * pi));
    _c.save();
    if (agua) _c.clipRect(Rect.fromLTRB(i.x - 200, -300, i.x + 200, 10));
    _c.translate(i.x, i.y);
    _c.scale(i.dir * .9, .9);
    if (i.estado == 'muerde') _c.rotate(atan2(i.vy, i.vx.abs() + 100) * .5);
    _pegar(im, b);
    _c.restore();
    if (agua) {
      final u = (_t * .9) % 1;
      _c.drawOval(Rect.fromCenter(center: Offset(i.x + i.dir * 30, 12), width: 160 + 40 * u, height: 12), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Color.fromRGBO(230, 255, 250, .45 * (1 - u)));
    }
  }

  void _guacamaya(Iguana i) {
    if (i.estado == 'grazna') _alerta(i.x, i.y - 70, 36);
    final pica = i.estado == 'pica';
    final q = pica ? 3 : ((_t * 9 + i.x0) % 8).floor();
    const b = Rect.fromLTRB(-90, -80, 60, 40);
    final im = _sprite('guaca/$q', b, 1, (c) => dibujarGuacamayaZoo(Pincel(c, 1), ala: sin(q / 8 * 2 * pi)));
    _c.save();
    _c.translate(i.x, i.y - 25);
    _c.scale(i.dir * 1.15, 1.15);
    if (pica) _c.rotate(atan2(i.vy, i.vx.abs() + 1) * .7);
    _pegar(im, b);
    _c.restore();
  }

  void _tortuga(Iguana i) {
    _sombra(i.x, 100);
    final concha = i.estado == 'concha';
    final q = concha ? 0 : (i.x / 6).floor() % 6;
    const b = Rect.fromLTRB(-70, -70, 80, 12);
    final im = _sprite('tortuga/$q/$concha', b, 1, (c) => dibujarTortuga(Pincel(c, 1), paso: q / 6 * 2 * pi, concha: concha ? 1 : 0));
    _c.save();
    _c.translate(i.x, i.y);
    _c.scale(i.dir.toDouble(), 1);
    _pegar(im, b);
    _c.restore();
  }

  /// El Mandril Escurridizo: en su rama, brincando de árbol en árbol, corriendo o cansado.
  void _mandril(Mundo m, Iguana i) {
    final pose = !i.viva
        ? 3
        : switch (i.estado) {
            'brinca' => 1,
            'corre' => 2,
            'mareada' => 3,
            _ => 0,
          };
    if (i.y > -40) _sombra(i.x, 130);
    if (i.estado == 'mareada' && i.viva) {
      // Cansado: estrellitas y el aviso de que es el momento.
      for (var k = 0; k < 3; k++) {
        final a = _t * 4 + k * 2.1;
        _brillo(i.x + cos(a) * 40, -230 + sin(a) * 10, 12, const Color(0xfffff0a0));
      }
      if ((_t * 3).floor().isEven) texto(_c, '¡Está cansado!', Offset(i.x, -290), 24, al: TextAlign.center, ancho: 300, color: const Color(0xffffe08a));
    }
    _c.save();
    _c.translate(i.x, i.y);
    _c.scale(i.dir * 1.6, 1.6);
    if (pose == 1) _c.rotate(atan2(i.vy, i.vx.abs() + 300) * .35);
    dibujarMandril(
      Pincel(_c, 1),
      t: i.t,
      pose: pose,
      boca: i.boca,
      lanza: i.estado == 'lanza' ? (1 - i.reloj / .55).clamp(0.0, 1.0) : 0,
      dormido: !i.viva,
      furia: i.vida < m.nivel.vidaFuria,
    );
    _c.restore();
    if (i.golpe > 0) _brillo(i.x, i.y - 100, 110, const Color(0xaab8e8ff));
    if (!i.viva) {
      _burbuja(Offset(i.x, i.y - 100), 130, const Color(0xff8fd8ff), 1);
      final z = (_t * .9) % 1;
      texto(_c, 'Zzz', Offset(i.x + 90 + z * 20, i.y - 220 - z * 50), 34, al: TextAlign.center, ancho: 100, color: Color.fromRGBO(230, 245, 255, 1 - z));
    }
  }

  // ------------------------------------------------------------ Delante

  /// Rayos de sol entre los árboles, pétalos dorados que caen y ramas cercanas.
  void _frenteZoo(Mundo m) {
    if (!ligero) {
      final cada = 520;
      for (var i = (camX * .9 / cada).floor() - 1; i < (camX * .9 + _w) / cada + 1; i++) {
        final x = i * cada - camX * .9 + (i * 97 % 160), al = .5 * (.7 + .3 * sin(_t * .9 + i * 1.7));
        final an = 40.0 + i * 53 % 50;
        _c.drawPath(
          Path()..addPolygon([Offset(x + 220 - an * .5, -20), Offset(x + 220 + an * .5, -20), Offset(x + an * 1.6, ySuelo + 20), Offset(x - an * 1.6, ySuelo + 20)], true),
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = Gradient.linear(const Offset(0, -20), const Offset(0, ySuelo), [Color.fromRGBO(255, 246, 200, .16 * al), const Color.fromRGBO(255, 240, 170, 0)]),
        );
      }
      // Pétalos de araguaney y hojitas que caen dando vueltas.
      for (var k = 0; k < 16; k++) {
        final vel = 30.0 + k * 13 % 25;
        final y = (_t * vel + k * 173) % (altoVista + 80) - 40;
        final x = (k * 211.7 - camX * (.6 + k % 3 * .15) + sin(_t * .8 + k) * 50) % (_w + 100) - 50;
        _c.save();
        _c.translate(x, y);
        _c.rotate(_t * (1 + k % 3) + k);
        _c.scale(1, .4 + .6 * sin(_t * 3 + k).abs());
        _c.drawOval(const Rect.fromLTWH(-6, -4, 12, 8), Paint()..color = k % 4 == 0 ? const Color(0xff7ac050) : k % 5 == 0 ? const Color(0xffff9a30) : const Color(0xffffd23a));
        _c.restore();
      }
    }
    // Ramas con hojas muy cerca, arriba, verdes y con luz.
    final ox = camX * 1.3;
    for (var i = (ox / 1100).floor() - 1; i < (ox + _w) / 1100 + 1; i++) {
      final x = i * 1100.0 + (i * 331 % 300) - ox;
      const b = Rect.fromLTWH(-200, -20, 400, 150);
      final im = _sprite('ramaZoo${i % 3}', b, .8, (c) {
        final q = Random(i % 3 + 70);
        final p = Pincel(c, 1);
        p.rama(const Offset(-200, 10), const Offset(120, 60), 9, 3, 0x5a4030);
        for (var k = 0; k < 16; k++) {
          final u = k / 16, o = Offset(-200 + 320 * u, 10 + 50 * u);
          final a = pi / 2 + (q.nextDouble() - .5) * 1.6, l = 30 + q.nextDouble() * 34;
          final e = o + Offset(cos(a), sin(a)) * l, n = Offset(-sin(a), cos(a)) * 9, md = Offset.lerp(o, e, .5)!;
          c.drawPath(
            Path()
              ..moveTo(o.dx, o.dy)
              ..quadraticBezierTo(md.dx + n.dx, md.dy + n.dy, e.dx, e.dy)
              ..quadraticBezierTo(md.dx - n.dx, md.dy - n.dy, o.dx, o.dy),
            Paint()..color = Color.lerp(const Color(0xff3a8a34), const Color(0xff8ad050), q.nextDouble())!,
          );
        }
        if (i % 3 == 1) {
          for (var k = 0; k < 6; k++) {
            p.bola(-120 + k * 45.0, 40 + k * 7.0, 7, 7, 0xffd23a);
          }
        }
      });
      _pegar(im, b.shift(Offset(x, -10)));
    }
  }
}
