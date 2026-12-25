part of 'pintor_boxeo.dart';

/// Algo que se dibuja en La Fábrica, y a qué distancia de la cámara está: de lejos a cerca, con el agua en medio.
typedef _Puesto = (double lejos, void Function() dibuja);

/// La Fábrica: dos pisos, tres cadenas y el agua. Se arma por capas, porque nada aquí sabe qué tapa a qué: lo
/// de abajo con el agua entre uno y otro, las plataformas, y lo de arriba (al revés si la cámara está abajo).
extension _PintorFabrica on PintorBoxeo {
  static const _colorPeligro = Color(0xffff3a28);

  /// Una altura del piso en ese punto (m).
  double _pisoEn(double x, double z, double y) => _enCasa ? sueloCasa(x, z, y) : (_c?.fabrica ?? false) && x > 2.7 ? pisoAlto : 0;

  /// Va con los de arriba: después de las plataformas. El que sube la escalera pasa por delante del rellano.
  bool _deArriba(Boxeador b) => b.accion == Accion.escala ? camara.o.y > pisoAlto - .1 && b.alto > .8 : b.alto > 1.3;

  double _lejosDe(V3 p) => (p - camara.o).punto(camara.marco.ez);

  void _pintarFabrica(Canvas c, Size t, Combate k, bool ojos) {
    final calle = _calle!, agua = k.agua, desdeArriba = camara.o.y > pisoAlto - .1;
    final mios = ojos ? _misBrazos(k) : _mYo!;
    _mios = ojos ? mios : null;
    final gente = [
      (k.rival, rival, _mRival!, _animRival),
      if (k.trio && tercero != null && _mTercero != null) (k.otros[1], tercero!, _mTercero!, _animTercero!),
      if (!ojos) (k.yo, yo, _mYo!, _animYo),
    ];
    final bultos = [for (final (_, q, m, _) in gente) ...bultosDe(q, m, q.n), if (ojos) ...bultosDe(yo, mios, yo.n, soloBrazos: true)];
    final cerca = ojos ? 0.0 : [for (final (b, _, m, _) in gente) if (!b.fuera || identical(b, k.yo)) _lejosDe(m[mPecho].o)].fold(99.0, min);
    // Lo que queda entre la cámara y la pelea se transparenta.
    double seVe(double lejos) => ojos ? 1 : .26 + .74 * suave(-.5, .15, lejos - cerca);

    void persona((Boxeador, CuerpoBoxeador, List<Marco>, Animador) g) {
      final (b, q, m, a) = g;
      _alumbrarEscena();
      _agregar(q, m, a, b, bultos);
      _enMano(b, q, m, a, bultos);
      _escena.dibujar(c, _pAtlas);
      if (agua > .05 && b.alto < .3) _espuma(c, m, agua, b);
    }

    void pisos() {
      for (final (i, x, z) in const [(piezaPlataforma, xPlatFabrica, zPlatFabrica), (piezaRellano, xRellanoFabrica, zPlatFabrica)]) {
        final encima = k.todos.any((b) => _deArriba(b) && (b.x - x).abs() < 1.9), l = _lejosDe(V3(x, pisoAlto, z));
        calle.pieza(c, camara, i, encima ? 1 : seVe(l + .8));
      }
      if (!desdeArriba) return;
      _pisoY = pisoAlto;
      _pisoGranadas(c, k);
      _sombras(c, ojos);
      _sombrasObjetos(c, k);
      _pisoY = 0;
    }

    void arriba() {
      final l = <_Puesto>[
        for (final g in gente)
          if (_deArriba(g.$1)) (_lejosDe(g.$3[mPecho].o) - .02, () => persona(g)),
        for (final (l, f) in _objetosFabrica(c, k, seVe, true)) (l, f),
        for (var i = 1; i <= 3; i++) (_lejosDe(V3(k.puntaCadena(i), 4.6, zCadenas)), () => _cadena(c, k, i)),
      ]..sort((a, b) => b.$1.compareTo(a.$1));
      for (final (_, dibuja) in l) {
        dibuja();
      }
    }

    void abajo() {
      _pisoGranadas(c, k);
      _sombras(c, ojos);
      _pisoY = max(0, agua);
      _sombrasObjetos(c, k);
      _pisoY = 0;
      final escalera = _lejosDe(const V3(xEscaleraFabrica, 1.2, (z0EscaleraFabrica + z1EscaleraFabrica) / 2));
      final patas = _lejosDe(const V3(xPlatFabrica, 1.2, zPlatFabrica)), patasR = _lejosDe(const V3(xRellanoFabrica, 1.2, zPlatFabrica + .4));
      final l = <_Puesto>[
        (escalera, () => calle.pieza(c, camara, piezaEscalera, k.yo.accion == Accion.escala ? 1 : seVe(escalera))),
        (patas, () => calle.pieza(c, camara, piezaPatas, seVe(patas))),
        (patasR, () => calle.pieza(c, camara, piezaPatas + 1, seVe(patasR))),
        for (final g in gente)
          if (!_deArriba(g.$1)) (g.$1.accion == Accion.escala ? min(escalera, _lejosDe(g.$3[mPecho].o)) - .01 : _lejosDe(g.$3[mPecho].o), () => persona(g)),
        for (final (l, f) in _objetosFabrica(c, k, seVe, false)) (l, f),
      ]..sort((a, b) => b.$1.compareTo(a.$1));
      final forma = agua > .01 ? _formaAgua(agua) : null;
      var antes = 200.0;
      for (final (lejos, dibuja) in l) {
        if (forma != null && lejos > .3 && lejos < antes) {
          _franjaAgua(c, t, forma, agua, antes, lejos);
          antes = lejos;
        }
        dibuja();
      }
      if (forma != null) _franjaAgua(c, t, forma, agua, antes, .1);
    }

    if (desdeArriba) {
      abajo();
      pisos();
      arriba();
    } else {
      arriba();
      pisos();
      abajo();
    }
    _haciaLaEscalera(c, k);
    if (ojos) {
      _alumbrarEscena();
      _enMano(k.yo, yo, mios, _animYo, bultos);
      _escena.agregar(yo.brazos, mios, camara, adelanto: adelantos, bultos: bultos, quien: yo.n, grupos: grupos);
      _accesorios(yo, yo.accesoriosBrazos, mios, bultos);
      if (k.yo.golpe case final g? when g.patada) _escena.agregar(yo.piernas[g.izquierda ? 0 : 1], _mYo!, camara, adelanto: adelantos, bultos: bultos, quien: yo.n, grupos: grupos);
      _escena.dibujar(c, _pAtlas);
    }
    _estela(c, _estelaRival, rival.atuendo.colorGuante, PintorBoxeo._ancha(k.rival));
    if (k.trio && tercero != null) _estela(c, _estelaTercero, tercero!.atuendo.colorGuante, PintorBoxeo._ancha(k.otros[1]));
    if (!ojos) _estela(c, _estelaYo, yo.atuendo.colorGuante, PintorBoxeo._ancha(k.yo));
    // La alarma: la nave late en rojo cuando ya casi tapa y el jugador sigue abajo.
    if (k.peleando && k.faltaInundar < 30 && k.faltaInundar > 0 && !_deArriba(k.yo)) {
      final u = 1 - k.faltaInundar / 30, late = .5 + .5 * sin(_t * (4 + 5 * u));
      c.drawRect((Offset.zero & t).inflate(t.height * .1), Paint()..color = _colorPeligro.withValues(alpha: (.05 + .16 * u) * late));
    }
  }

  // --- El agua --------------------------------------------------------------------------------

  /// La superficie, de pared a pared, en la pantalla.
  Path? _formaAgua(double y) {
    final m = camara.marco, l = [for (final (x, z) in const [(naveX0, naveZ0), (naveX1, naveZ0), (naveX1, naveZ1), (naveX0, naveZ1)]) V3(x, y, z) - camara.o].map((d) => V3(d.punto(m.ex), d.punto(m.ey), d.punto(m.ez))).toList();
    final p = Path();
    var hay = false;
    void pon(V3 q) {
      final x = camara.cx + camara.foco * q.x / q.z, y = camara.cy - camara.foco * q.y / q.z;
      hay ? p.lineTo(x, y) : p.moveTo(x, y);
      hay = true;
    }

    for (var i = 0; i < 4; i++) {
      final a = l[i], b = l[(i + 1) % 4];
      if (a.z >= .1) pon(a);
      if ((a.z >= .1) != (b.z >= .1)) pon(V3.mezcla(a, b, (.1 - a.z) / (b.z - a.z)));
    }
    return hay ? (p..close()) : null;
  }

  /// A qué altura de la pantalla queda el agua que está a [lejos] m de la cámara.
  double _lineaAgua(double y, double lejos) {
    final m = camara.marco, h = V3(m.ez.x, 0, m.ez.z).unidad;
    // Sobre el agua, derecho al frente, el punto que queda a esa distancia.
    final cae = (y - camara.o.y) * m.ez.y, s = (lejos - cae) / max(.05, h.punto(m.ez)), d = h * s + V3(0, y - camara.o.y, 0);
    return camara.cy - camara.foco * d.punto(m.ey) / max(.05, lejos);
  }

  /// La parte del agua que queda entre [desde] y [hasta] metros de la cámara.
  void _franjaAgua(Canvas c, Size t, Path forma, double y, double desde, double hasta) {
    final alto = t.height * 3, y0 = desde > 100 ? -alto : _lineaAgua(y, desde), y1 = hasta < .2 ? alto * 2 : _lineaAgua(y, hasta);
    if (y1 <= y0) return;
    final lejana = _lineaAgua(y, 16), cercana = _lineaAgua(y, 1.4);
    c
      ..save()
      ..clipRect(Rect.fromLTRB(-t.width, y0, t.width * 2, y1), doAntiAlias: false)
      ..drawPath(forma, Paint()..shader = Gradient.linear(Offset(0, lejana), Offset(0, max(lejana + 1, cercana)), const [Color(0xd896c8cc), Color(0xc0388a94), Color(0xa8125a68)], const [0, .35, 1]))
      ..restore();
    // El brillo de las olas: cada una va en la franja que le toca.
    final p = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final cx = (camara.o.x + camara.marco.ez.x * 4).roundToDouble(), cz = (camara.o.z + camara.marco.ez.z * 4).roundToDouble();
    for (var i = -7; i <= 7; i++) {
      for (var j = -7; j <= 7; j++) {
        final gx = cx + i * .8, gz = cz + j * .8, a = gx * 12.9898 + gz * 78.233, r = (sin(a) * 43758.5453) % 1;
        final x = gx + .30 * sin(_t * .7 + r * 9), z = gz + .30 * cos(_t * .6 + r * 14);
        if (x < naveX0 || x > naveX1 || z < naveZ0 || z > naveZ1) continue;
        final q = V3(x, y, z), lejos = _lejosDe(q);
        if (lejos > desde || lejos <= hasta || lejos < .9) continue;
        final ex = camara.marco.ex * (.10 + .16 * r), u = camara.ver(q - ex), m = camara.ver(q + V3(0, .012, 0)), v = camara.ver(q + ex);
        if (u == null || v == null || m == null) continue;
        final f = .5 + .5 * sin(_t * 1.9 + r * 30);
        p
          ..strokeWidth = max(.8, camara.foco * .010 / lejos)
          ..color = Color.fromRGBO(226, 250, 250, .42 * f * (1 - suave(5, 9, lejos)));
        c.drawPath(
          Path()
            ..moveTo(u.$1, u.$2)
            ..quadraticBezierTo(m.$1, m.$2 - camara.foco * .02 / lejos, v.$1, v.$2),
          p,
        );
      }
    }
  }

  /// La espuma alrededor de quien está metido en el agua.
  void _espuma(Canvas c, List<Marco> m, double agua, Boxeador b) {
    final o = m[mBarriga].o, tendido = !b.enPie, lejos = _lejosDe(o);
    if (lejos < .5) return;
    _pisoY = agua;
    final mueve = min(1.0, sqrt(b.vx * b.vx + b.vz * b.vz));
    for (var i = 0; i < 2; i++) {
      final f = (_t * (.7 + .8 * mueve) + i * .5) % 1, r = (tendido ? .42 : .20) + (.22 + .16 * mueve) * f, s = _enPiso(o.x, o.z, (k) => r * (1 + .06 * sin(k * 1.7 + _t * 5)), 20);
      if (s == null) continue;
      c.drawPath(s, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = camara.foco * .016 / lejos
        ..color = Color.fromRGBO(235, 252, 252, (.30 + .30 * mueve) * (1 - f)));
    }
    _pisoY = 0;
  }

  /// Salpica: [f], con cuánta fuerza.
  void _salpicar(V3 o, double f) {
    double r() => _azar.nextDouble();
    for (var i = 0; i < 46 * f; i++) {
      final a = r() * 2 * pi, v = .6 + 1.6 * r();
      _gotas.add(_Gota(o + V3(cos(a) * .2, .02, sin(a) * .2), V3(cos(a) * v, 1.6 + 3.2 * r() * f, sin(a) * v), .45 + .45 * r()));
    }
    for (var i = 0; i < 12 * f; i++) {
      final a = r() * 2 * pi;
      _humos.add(_Humo(o + V3(cos(a) * .25, .05, sin(a) * .25), V3(cos(a) * 1.4, 1.2 + 1.4 * r(), sin(a) * 1.4), .03 * r(), .35 + .35 * r(), .06, .24 + .16 * r(), 5, .55));
    }
  }

  // --- Las cadenas ----------------------------------------------------------------------------

  /// Hasta dónde baja la punta: donde agarran las manos.
  static const _altoGancho = 4.52;

  void _cadena(Canvas c, Combate k, int i) {
    final quien = k.todos.where((b) => b.accion == Accion.cadena && k.sitioDe(b) == i).firstOrNull, manos = _marcosDe(quien);
    final x = manos == null ? k.puntaCadena(i) : (manos[mGuanteI].o.x + manos[mGuanteD].o.x) / 2, arriba = V3(xCadenas[i - 1], altoVigaFabrica, zCadenas), punta = V3(x, _altoGancho, zCadenas);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const n = 17;
    Offset? antes;
    for (var j = 0; j <= n; j++) {
      final q = camara.ver(V3.mezcla(arriba, punta, j / n));
      if (q == null || q.$3 < .3) {
        antes = null;
        continue;
      }
      final o = Offset(q.$1, q.$2), g = camara.foco / q.$3;
      if (antes != null) {
        // Un eslabón de frente y el otro de canto.
        final d = o - antes, medio = (o + antes) / 2, largo = d.distance * 1.28;
        c
          ..save()
          ..translate(medio.dx, medio.dy)
          ..rotate(atan2(d.dy, d.dx));
        final forma = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: largo, height: g * (j.isEven ? .062 : .022)), Radius.circular(g * .03));
        c
          ..drawRRect(forma, p
            ..strokeWidth = max(1.2, g * .024)
            ..color = const Color(0xff141b20))
          ..drawRRect(forma, p
            ..strokeWidth = max(.7, g * .013)
            ..color = j.isEven ? const Color(0xffc8d6de) : const Color(0xff8ea2ae))
          ..restore();
      }
      antes = o;
    }
    // El gancho. Sin señales: cuándo saltar lo decide el jugador, mirando cómo se mecen.
    final q = camara.ver(punta);
    if (q == null || q.$3 < .3) return;
    final g = camara.foco / q.$3, o = Offset(q.$1, q.$2);
    final gancho = Path()
      ..moveTo(o.dx, o.dy - g * .10)
      ..lineTo(o.dx, o.dy - g * .02)
      ..arcTo(Rect.fromCircle(center: o + Offset(0, g * .06), radius: g * .08), -pi / 2, pi * 1.35, false);
    c
      ..drawPath(gancho, p
        ..strokeWidth = max(2, g * .050)
        ..color = const Color(0xff2a1408))
      ..drawPath(gancho, p
        ..strokeWidth = max(1.2, g * .030)
        ..color = const Color(0xffff9a2c));
  }

  // --- Lo que hay en cada piso ----------------------------------------------------------------

  /// Flotando se mece.
  double _flota(Combate k, Objeto o) => k.alturaDe(o) > 0 ? pisoAlto : max(0, k.agua - (o.caja ? ladoCaja * .55 : .02)) + (k.agua > .15 ? .025 * sin(_t * 1.7 + o.x * 5) : 0);

  List<_Puesto> _objetosFabrica(Canvas c, Combate k, double Function(double) seVe, bool alto) {
    final m = k.objetos, l = <_Puesto>[];
    if (m == null) return l;
    void pon(V3 p, Malla malla, List<Marco> marcos, {double alfa = 1, Tono tinte = (1, 1, 1)}) => l.add((_lejosDe(p), () {
      if (alfa < .03) return;
      _alumbrarEscena();
      _escena
        ..agregar(malla, marcos, camara, alfa: alfa, tinte: tinte)
        ..dibujar(c, _pAtlas);
    }));

    for (final o in m.enPiso) {
      if ((k.alturaDe(o) > 0) != alto) continue;
      final y = PintorBoxeo._altura(o) + _flota(k, o), p = V3(o.x, y, o.z), lejos = _lejosDe(p);
      if (lejos < .4) continue;
      final alfa = seVe(lejos + .1);
      o.caja ? pon(p, mallaCaja(), [Marco.giro(p, o.giro)], alfa: alfa) : pon(p, mallaArma(o.arma!), [enElPiso(o, y)], alfa: alfa);
    }
    for (final o in m.lista) {
      if (o.sitio != Sitio.viva || (k.alturaDe(o) > 0) != alto) continue;
      final (x, y, z) = PintorBoxeo._rueda(o);
      final pulsa = PintorBoxeo._late(o), p = V3(x, y + .052 + _flota(k, o), z);
      pon(p, mallaArma(o.arma!), [Marco.giro(p, o.giro, (1 - suave(0, .75, o.t)) * 11)], tinte: (1, 1 - .5 * pulsa, 1 - .5 * pulsa));
    }
    for (final v in k.vuelos) {
      final f = v.k, y = v.alto0 + (v.alto1 - v.alto0) * f;
      if ((y > 1.3) != alto) continue;
      final p = V3(v.x0 + (v.x1 - v.x0) * f, y + 1.50 - .15 * f + .8 * v.dura * f * (1 - f) * 2, v.z0 + (v.z1 - v.z0) * f);
      pon(p, v.o.caja ? mallaCaja() : mallaArma(v.o.arma!), [Marco.giro(p, atan2(v.x1 - v.x0, v.z1 - v.z0), v.t * (v.o.caja ? 6 : 17))]);
    }
    return l;
  }

  /// Unas flechas que suben por la escalera: cuando está al lado, o cuando el agua ya apura.
  void _haciaLaEscalera(Canvas c, Combate k) {
    final b = k.yo;
    if (!k.peleando || !k.abajo(b) || !b.enPie || !(k.puedeSubir(b) || k.faltaInundar < 60)) return;
    for (var i = 0; i < 4; i++) {
      final f = (_t * .7 + i / 4) % 1, o = V3(xEscaleraFabrica, .55 + altoFabrica * f, z0EscaleraFabrica + (z1EscaleraFabrica - z0EscaleraFabrica) * f), s = Path();
      var bien = true;
      for (final (j, (x, z)) in const [(-.24, -.14), (0.0, .08), (.24, -.14)].indexed) {
        final p = camara.ver(o + camara.marco.ex * x + V3(0, z, 0));
        if (p == null || p.$3 < .3) {
          bien = false;
          break;
        }
        j == 0 ? s.moveTo(p.$1, p.$2) : s.lineTo(p.$1, p.$2);
      }
      if (!bien) continue;
      c.drawPath(s, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = (k.faltaInundar < 30 ? _colorPeligro : const Color(0xffffcd46)).withValues(alpha: .90 * sin(f * pi)));
    }
    if (conOjos || k.puedeSubir(b)) return;
    // Y en el piso, una flecha hacia allá.
    final a = atan2(pieEscalera.$1 - b.x, pieEscalera.$2 - b.z), l = .80 + .06 * sin(_t * 6), y = k.agua + .02, f = Path();
    for (final (i, (u, v)) in const [(0.0, .26), (.17, -.04), (0.0, .05), (-.17, -.04)].indexed) {
      final p = camara.ver(V3(b.x + sin(a) * (l + v) + cos(a) * u, y, b.z + cos(a) * (l + v) - sin(a) * u));
      if (p == null) return;
      i == 0 ? f.moveTo(p.$1, p.$2) : f.lineTo(p.$1, p.$2);
    }
    c.drawPath(f..close(), Paint()..color = _colorPeligro.withValues(alpha: .85));
  }

  // --- La cámara ------------------------------------------------------------------------------

  /// Que no se salga de la nave ni se meta debajo del agua.
  void _camaraEnLaNave(double agua) {
    final o = camara.o;
    camara.o = V3(o.x.clamp(naveX0 + .5, naveX1 - .5), o.y.clamp(agua + .40, naveAlto - .5), o.z.clamp(naveZ0 + .5, naveZ1 - .5));
  }
}
