part of 'pintor.dart';

/// Piezas que se estiran hasta el ancho de su plataforma: nombre -> ancho del dibujo original.
const _estiradas = {'escombro': 120.0, 'derrumbe': 120.0, 'contenedor': 150.0, 'losa': 400.0, 'pasarela': 400.0, 'colgante': 400.0};

/// Lo que solo se ve en el mundo del sismo: cielo radiante, montaña, mar, teleférico, bicicleta y derrumbes.
extension PintorCosta on Pintor {
  /// Sol, nubes, la gran montaña y, al bajar del cerro, el mar.
  void _cieloCosta(Mundo m) {
    final sx = _w * .8 - camX * .008;
    _brillo(sx, 110, 360, const Color(0xaafff0b0));
    _c.drawCircle(Offset(sx, 110), 44, Paint()..color = const Color(0xfffffbe0));
    for (var n = 0; n < 7; n++) {
      final x = (n * 350 - camX * .05 + _t * 8) % (_w + 700) - 350, y = 70.0 + n * 83 % 170;
      for (var q = 0; q < 6; q += ligero ? 2 : 1) {
        _mancha(Rect.fromCenter(center: Offset(x + q * 42, y + sin(q * 2.3 + n) * 16), width: 170, height: 84), const Color(0xa0ffffff), mezcla: BlendMode.srcOver);
      }
    }
    final mar = ((camX - 5600) / 1800).clamp(0.0, 1.0);
    if (mar < 1) {
      for (var x = -(camX * .1) % 1600 - 1600; x < _w; x += 1600) {
        _pieza('macizo', x, ySuelo, 1 - mar);
      }
    }
    if (mar > 0) _mar(mar);
  }

  void _mar(double f) {
    const y = ySuelo - 225;
    // Montañas azules que entran al mar.
    final lej = Path()..moveTo(-20, y + 4);
    for (var x = -20.0; x <= _w + 20; x += 20) {
      final u = (x + camX * .03) / 520;
      lej.lineTo(x, y - max(0, 34 * sin(u) + 22 * sin(u * 2.3 + 1) + 8 * sin(u * 6)));
    }
    lej
      ..lineTo(_w + 20, y + 4)
      ..close();
    _c.drawPath(lej, Paint()..color = const Color(0xff7cacc4).withValues(alpha: .8 * f));
    final r = Rect.fromLTRB(-20, y, _w + 20, ySuelo + 10);
    _c.drawRect(
      r,
      Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, [const Color(0xff1c74c4).withValues(alpha: f), const Color(0xff20a4d0).withValues(alpha: f), const Color(0xff58dcd4).withValues(alpha: f)], const [0, .5, 1]),
    );
    // Brillos y olas con espuma.
    for (var k = 0; k < (ligero ? 24 : 60); k++) {
      final d = (k * 37 % 100) / 100, yy = y + 5 + d * 190, x = (k * 173.0 - camX * (.06 + d * .25) + _t * (4 + 10 * d)) % (_w + 120) - 60;
      _c.drawLine(Offset(x, yy), Offset(x + 10 + 26 * d, yy), Paint()
        ..strokeWidth = 1 + 1.6 * d
        ..strokeCap = StrokeCap.round
        ..color = Color.fromRGBO(255, 255, 255, f * (.2 + .4 * (.5 + .5 * sin(_t * 2 + k)))));
    }
    for (var n = 0; n < 3; n++) {
      final u = (_t * .12 + n / 3) % 1, yy = y + 110 + 100 * u;
      final o = Path()..moveTo(-20, yy);
      for (var x = -20.0; x <= _w + 20; x += 24) {
        o.lineTo(x, yy + sin((x + camX * .4) * .016 + n * 2) * 7);
      }
      _c.drawPath(o, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 + 4 * u
        ..color = Color.fromRGBO(255, 255, 255, f * .7 * sin(u * pi)));
    }
    // Veleros.
    for (var n = 0; n < 3; n++) {
      final x = (n * 690 + 200 - camX * .07 + _t * 5) % (_w + 300) - 150, yy = y + 22 + n * 16, s = .7 + n * .25;
      _c.drawPath(Path()..addPolygon([Offset(x, yy - 46 * s), Offset(x + 24 * s, yy - 6), Offset(x, yy - 6)], true), Paint()..color = const Color(0xffffffff).withValues(alpha: f));
      _c.drawPath(Path()..addPolygon([Offset(x - 4, yy - 38 * s), Offset(x - 20 * s, yy - 6), Offset(x - 4, yy - 6)], true), Paint()..color = [const Color(0xffff7050), const Color(0xffffc840), const Color(0xffff70b0)][n].withValues(alpha: f));
      _c.drawPath(Path()..addPolygon([Offset(x - 22 * s, yy - 4), Offset(x + 26 * s, yy - 4), Offset(x + 16 * s, yy + 5), Offset(x - 14 * s, yy + 5)], true), Paint()..color = const Color(0xff8c4c2c).withValues(alpha: f));
    }
  }

  /// Teleféricos: van y vienen a lo largo de toda la ciudad y se acaban al llegar al cerro.
  void _telefericos() {
    const q = .75, torre = 900.0, fin = 3500.0;
    if (camX * q > fin + 200) return;
    final ox = -camX * q;
    for (final (dy, sentido) in const [(0.0, 1), (62.0, -1)]) {
      double y(double x) {
        final u = (x % torre) / torre, sube = max(0.0, x - fin + 700) / 700;
        return 96 + dy + 34 * 4 * u * (1 - u) - 420 * sube * sube;
      }

      final cable = Path();
      for (var x = -60 - ox; x < _w - ox + 60 && x < fin + 200; x += 20) {
        x == -60 - ox ? cable.moveTo(x + ox, y(x)) : cable.lineTo(x + ox, y(x));
      }
      _c.drawPath(cable, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = dy == 0 ? 2.6 : 3.6
        ..color = const Color(0xff2c3038));
      final e = dy == 0 ? .62 : .82;
      for (var k = -1; k < 12; k++) {
        final x = -300 + (k * 440 + sentido * _t * 46 + dy * 3) % (fin + 900);
        if (x + ox < -200 || x + ox > _w + 200 || y(x) < -260) continue;
        _c.save();
        _c.translate(x + ox, y(x) - 4);
        _c.rotate(sin(_t * 1.3 + k) * .03);
        _c.scale(e);
        _pieza('cabina', -80, 0, 1);
        _c.restore();
      }
      if (dy > 0) continue;
      // Torres que sostienen las guayas.
      for (var x = torre; x < fin - 700; x += torre) {
        final sx = x + ox;
        if (sx < -120 || sx > _w + 120) continue;
        final p = Pincel(_c, 1);
        for (final d in [-26.0, 26.0]) {
          p.rama(Offset(sx + d, ySuelo - 60), Offset(sx + d * .3, 92), 5, 3.4, 0xa0a8b0);
        }
        for (var yy = 130.0; yy < ySuelo - 70; yy += 44) {
          final u = .3 + .7 * (yy - 92) / (ySuelo - 152);
          _c.drawLine(Offset(sx - 26 * u, yy), Offset(sx + 26 * u, yy + 26), Paint()
            ..strokeWidth = 2.4
            ..color = const Color(0xff8c949c));
        }
        p.caja(sx - 44, 92, 88, 9, 0x707880, rad: 3);
        p.caja(sx - 44, 154, 88, 9, 0x707880, rad: 3);
      }
    }
  }

  /// Plataforma o montón de escombros.
  void _estirada(Plataforma p) {
    final q = _estiradas[p.tipo]!;
    _c.save();
    _c.translate(p.x, p.y);
    _c.scale(p.w / q, p.solida && p.tipo != 'contenedor' ? -p.y / 62 : 1);
    _pieza(p.tipo, -10, 0, 1);
    _c.restore();
  }

  void _acopios(Mundo m, double x0, double x1) {
    for (final p in m.postes) {
      if (p.x < x0 - 200 || p.x > x1 + 200) continue;
      _pieza('acopio', p.x - 130, 3, 1);
      if (p.listo) {
        _brillo(p.x, -236, 70, const Color(0x66ff70b0));
        // Corazones de agradecimiento.
        for (var k = 0; k < 3; k++) {
          final u = (_t * .35 + k / 3) % 1;
          final x = p.x + (k - 1) * 34 + sin(_t * 2 + k) * 8, y = -150 - 130 * u;
          _c.drawPath(
            Path()
              ..moveTo(x, y + 12)
              ..cubicTo(x - 20, y - 2, x - 9, y - 14, x, y - 4)
              ..cubicTo(x + 9, y - 14, x + 20, y - 2, x, y + 12),
            Paint()..color = const Color(0xffff4f9c).withValues(alpha: 1 - u),
          );
        }
      }
    }
  }

  /// Flecha sobre el centro que falta, y el aro que se llena al entregar.
  void _avisoAcopios(Mundo m) {
    for (final p in m.postes) {
      if (p.listo || (p.x - m.x).abs() > 900) continue;
      texto(_c, '▼', Offset(p.x, -288 + sin(_t * 6) * 7), 34, al: TextAlign.center, ancho: 80, color: const Color(0xffff4f9c));
      if (p.progreso <= 0) continue;
      final r = Rect.fromCircle(center: Offset(p.x, -236), radius: 36);
      for (final (a, k) in [(2 * pi, const Color(0x99000000)), (2 * pi * p.progreso, const Color(0xffff4f9c))]) {
        _c.drawArc(r, -pi / 2, a, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..color = k);
      }
    }
  }

  /// Grietas que avisan: el piso se raja cada vez más, y a los dos segundos se abre.
  void _derrumbes(Mundo m) {
    for (final d in m.derrumbes) {
      final u = (d.t / sismoAviso).clamp(0.0, 1.0), late = .5 + .5 * sin(_t * 18), az = Random(d.x.round());
      _mancha(Rect.fromCenter(center: Offset(d.x, 4), width: sismoAncho * (1.2 + .6 * u), height: 70), Color.fromRGBO(255, 60, 20, .3 + .35 * u * late));
      for (var k = 0; k < 7; k++) {
        var o = Offset(d.x + (k - 3) * sismoAncho / 7, 0);
        final rayo = Path()..moveTo(o.dx, o.dy);
        for (var q = 0; q < 5; q++) {
          o += Offset((az.nextDouble() - .5) * 34 * u, 8 + 14 * u);
          rayo.lineTo(o.dx, o.dy);
        }
        _c.drawPath(rayo, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 + 5 * u
          ..color = const Color(0xee140a08));
      }
      // Raja a lo largo, en la superficie.
      final raja = Path()..moveTo(d.x - sismoAncho * (.3 + .4 * u), 2);
      for (var q = -5; q <= 5; q++) {
        raja.lineTo(d.x + q * sismoAncho * (.06 + .08 * u), 2 + (q.isEven ? -3 : 4) * u);
      }
      _c.drawPath(raja, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 + 4 * u
        ..color = const Color(0xff1c0e0a));
      // Polvo y piedritas que saltan.
      for (var k = 0; k < 6; k++) {
        final v = (_t * 2.2 + k * .29) % 1;
        _c.drawCircle(Offset(d.x + (k - 2.5) * 24, -40 * sin(v * pi) * u), 3 + k % 3, Paint()..color = const Color(0xff9c9080));
      }
      if (late > .35) texto(_c, '!', Offset(d.x, -90), 66, al: TextAlign.center, ancho: 120, color: const Color(0xffff4020));
    }
  }

  /// Bordes rotos de los hoyos que dejó el sismo.
  void _hoyos(Mundo m, double x0, double x1) {
    for (final h in m.huecos) {
      if (!h.grieta || h.b < x0 - 60 || h.a > x1 + 60) continue;
      final az = Random(h.a.round());
      for (final (e, s) in [(h.a, -1.0), (h.b, 1.0)]) {
        final o = <Offset>[Offset(e, -2)];
        for (var k = 0; k < 6; k++) {
          o.add(Offset(e + s * (6 + az.nextDouble() * 22), 10 + k * 24));
        }
        o.add(Offset(e + s * 40, 170));
        o.add(Offset(e + s * 40, -2));
        _c.drawPath(Path()..addPolygon(o, true), Paint()..color = const Color(0xff4a4440));
        _c.drawPath(Path()..addPolygon(o.sublist(0, 7), false), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xff8c8478));
        // Rajaduras alrededor.
        for (var k = 0; k < 3; k++) {
          var p = Offset(e + s * 30, 0);
          for (var q = 0; q < 3; q++) {
            final n = p + Offset(s * (10 + az.nextDouble() * 18), 6 + az.nextDouble() * 10);
            _c.drawLine(p, n, Paint()
              ..strokeWidth = 2.6 - q * .6
              ..color = const Color(0xcc241c1c));
            p = n;
          }
        }
        // Pedazos de asfalto levantados.
        Pincel(_c, 1).poli([Offset(e + s * 4, 1), Offset(e + s * 26, -9), Offset(e + s * 44, 2)], 0x6c6864, vert: true);
      }
    }
  }

  void _zamuro(Iguana i) {
    if (i.estado == 'avisa' && i.viva) _alerta(i.x, i.y - 62, 34);
    _c.save();
    _c.translate(i.x + (i.estado == 'avisa' ? sin(_t * 40) * 3 : 0), i.y - 18);
    _c.scale(i.dir.toDouble(), 1);
    if (!i.viva) {
      _c.rotate(i.caida * 6);
    } else if (i.estado == 'pica') {
      _c.rotate(atan2(i.vy, i.vx.abs() + 1) * .8);
    }
    // 12 cuadros de aleteo por pose, preparados una sola vez.
    final pica = i.estado == 'pica', lleva = i.alta && i.reloj < 1.3, ladrillo = lleva && !_m.basurero, muerto = !i.viva;
    const ciclo = 2 * pi / 7, b = Rect.fromLTRB(-92, -62, 82, 64);
    final q = pica || muerto ? 0 : ((i.t + i.x0 % 3) % ciclo / ciclo * 12).floor() % 12;
    _pegar(_sprite('zamuro/$q/$pica/$ladrillo/$muerto', b, 1.2, (c) => dibujarZamuro(Pincel(c, 1), t: q / 12 * ciclo, pica: pica, ladrillo: ladrillo, muerto: muerto)), b);
    // En el basurero lo que trae en las patas es una bolsa.
    if (_m.basurero && lleva && !muerto) _bolsaSF(0, 66, i.id.abs() % 4, 0);
    if (i.golpe > 0) _brillo(0, 0, 70, const Color(0xaafff6d0));
    _c.restore();
  }

  void _raton(Iguana i) {
    if (i.viva) _sombra(i.x, 60);
    _c.save();
    _c.translate(i.x, i.y + 2);
    _c.scale(i.dir.toDouble(), 1);
    if (!i.viva) _c.rotate(i.caida * 8);
    dibujarRaton(Pincel(_c, 1), t: i.t, muerto: !i.viva);
    _c.restore();
  }

  void _rata(Mundo m, Iguana i) {
    _sombra(i.x, 330);
    _c.save();
    _c.translate(i.x, i.y + 2);
    _c.scale(i.dir.toDouble(), 1);
    if (!i.viva) {
      _c.rotate(-pi / 2 * min(1, i.caida * 2));
      _c.translate(30 * min(1, i.caida * 2), 0);
    }
    final corre = i.estado == 'embiste' && i.reloj <= 0;
    dibujarRata(
      Pincel(_c, 1),
      t: i.t * (corre ? 2 : 1),
      paso: i.viva && (corre || i.estado == 'espera') ? 1 : 0,
      boca: i.boca,
      golpe: i.golpe,
      // Se alza, tiembla arriba y baja de golpe.
      pisa: i.estado == 'pisoton' && i.viva ? min(1, (1 - i.reloj) * 1.6).clamp(0.0, 1.0) * min(1, max(0, i.reloj) * 14) : 0,
      furia: i.vida < m.vidaFuriaJefe,
      cansada: !i.viva || i.estado == 'mareada',
      brazo: i.estado == 'escombro',
    );
    _c.restore();
    if (i.viva && i.estado == 'pisoton') _alerta(i.x, -330, 56);
  }
}
