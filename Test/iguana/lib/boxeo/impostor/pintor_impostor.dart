part of '../pintor_boxeo.dart';

/// Uno de más, después de los tres que ya sabe dibujar el pintor de siempre.
class _DeMas {
  _DeMas(this.b) : a = Animador(b), nadie = Boxeador(b.p, 0, 0);
  final CuerpoBoxeador b;
  final Animador a;
  final Boxeador nadie;
  final estela = <V3>[];
  List<Marco>? m;
}

/// Alguien a la vista: quién es, su cuerpo, sus marcos, cómo va y de qué mitad del atlas lee.
typedef _Gente = ({Boxeador b, CuerpoBoxeador q, List<Marco> m, Animador a, double corre, CuerpoLigero l});

/// Dibuja la partida del Impostor en La Casa: hasta seis peleadores con su bolso, las gemas, el cofre y los nombres. Con más
/// de tres van dos atlas, uno al lado del otro en la misma imagen.
class PintorImpostor extends PintorBoxeo {
  PintorImpostor._(CuerpoBoxeador yo, CuerpoBoxeador rival, Image atlas, Image publico, Image lona, double escala, Calle calle, CuerpoBoxeador tercero, List<CuerpoBoxeador> demas, this._ligeros, this._corre, this.nombres) : _demas = [for (final b in demas) _DeMas(b)], super._(yo, rival, atlas, publico, lona, escala, null, null, calle, tercero);

  /// [gente]: primero quien usa este teléfono, y los demás en el orden de Combate.otros; [nombres], por su puesto.
  static Future<PintorImpostor> crear(List<(Peleador, Atuendo)> gente, List<String> nombres) async {
    final hechos = [for (final (i, (p, ropa)) in gente.indexed) await _armar(p, i % 3, ropa.deLado(i != 0))];
    final cuerpos = [for (final (b, _) in hechos) b];
    final escala = gente.length > 3 ? .60 : .79;
    // De a uno: cada uno gasta bastante memoria mientras se arma.
    Future<(Image, double, int)> atlas(List<CuerpoBoxeador> l) async {
      final p = await Pieles.armar(l, escala: escala);
      return (await p.imagen(), p.escala, p.ancho);
    }

    final (uno, e, ancho) = await atlas(cuerpos.take(3).toList());
    var im = uno;
    if (cuerpos.length > 3) {
      final (dos, _, _) = await atlas(cuerpos.skip(3).toList());
      final rec = PictureRecorder();
      Canvas(rec)
        ..drawImage(uno, Offset.zero, Paint())
        ..drawImage(dos, Offset(ancho.toDouble(), 0), Paint());
      final pic = rec.endRecording();
      im = await pic.toImage(ancho * 2, max(uno.height, dos.height));
      pic.dispose();
      uno.dispose();
      dos.dispose();
    }
    return PintorImpostor._(cuerpos[0], cuerpos[1], im, await PintorBoxeo._nada(), await PintorBoxeo._nada(), e, await Calle.abrir(planoCasa), cuerpos[2], cuerpos.sublist(3), [for (final (_, l) in hechos) l], ancho / e, nombres);
  }

  /// El cuerpo y sus versiones ligeras, juntos: comparten los puntos.
  static Future<(CuerpoBoxeador, CuerpoLigero)> _armar(Peleador p, int n, Atuendo ropa) => Isolate.run(() {
    final b = CuerpoBoxeador(p, n, ropa);
    return (b, CuerpoLigero(b));
  });

  final List<_DeMas> _demas;

  /// Las mallas ligeras de cada uno, en el orden de siempre: quien usa este teléfono, y los demás.
  final List<CuerpoLigero> _ligeros;
  final double _corre;
  final List<String> nombres;

  /// A quién sigue la cámara cuando este jugador ya no está (null: a él).
  set mirar(Boxeador? b) {
    if (identical(b, sigue)) return;
    sigue = b;
    _primera = true;
  }

  @override
  bool get conOjos => sigue == null && super.conOjos;

  @override
  List<Marco>? _marcosDe(Boxeador? b) {
    final k = _c;
    if (k != null && b != null) {
      for (final (i, d) in _demas.indexed) {
        if (identical(b, k.otros[i + 2])) return d.m;
      }
    }
    return super._marcosDe(b);
  }

  @override
  void cuadro(Combate c, double real) {
    final dt = _quieto > 0 ? real * .08 : real;
    // Si el teléfono va justo, se empieza a simplificar más cerca; si le sobra, más lejos.
    if (real > 0) _tarda += (real.clamp(0, .1) - _tarda) * .04;
    _apuro = (_apuro + (_tarda > .024 ? -.004 : (_tarda < .019 ? .002 : 0))).clamp(.45, 1.0);
    super.cuadro(c, real);
    for (final (i, d) in _demas.indexed) {
      final b = c.otros[i + 2];
      d.a
        ..corta = conOjos ? .20 : 0
        ..cuadro(b, _miraA(c, b, d.nadie), dt, festeja: c.fase == Fase.fin && b.lugar == 1);
      final m = d.m = _levanta(b, esqueleto(d.b, d.a.q));
      PintorBoxeo._seguir(d.estela, m, b, d.a);
      _cargar(b, m, real);
    }
  }

  /// Cuánto viene tardando cada cuadro (s), y qué tanto detalle aguanta (1: todo).
  double _tarda = 1 / 60, _apuro = 1;

  /// El detalle con el que se vio cada uno la última vez: para no andar cambiando en el borde.
  final _nivel = <int, int>{};

  /// Para las pruebas: todos con el mismo detalle.
  int? detalleFijo;

  /// 0: entero; 1: a media distancia; 2: de lejos.
  int _detalle(Boxeador b, double lejos) {
    if (detalleFijo case final n?) return n;
    final antes = _nivel[b.puesto] ?? 1, l = lejos / _apuro;
    var n = l < 1.05 ? 0 : (l < 3.0 ? 1 : 2);
    if (n < antes && l > const [.92, 2.7][n]) n = antes;
    return _nivel[b.puesto] = n;
  }

  /// Una persona con lo que lleva puesto (como [PintorBoxeo._agregar], con sus mallas ligeras).
  void _persona(_Gente g, double lejos, List<Bulto> bultos) {
    final (:b, :q, :m, :a, :corre, :l) = g;
    final n = _detalle(b, lejos), rojo = .09 * (1 - b.cabeza / 100), hollin = (1 - .42 * (_tizne[b] ?? 0)) * _luzCasa(b), tinte = (hollin, hollin * (1 - rojo), hollin * (1 - rojo));
    q.viva.cara(origenCara(q.n, a.q.gesto) - origenCara(q.n, Gesto.normal));
    if (n < 2) q.viva.aplicar(a.q.muecas);
    q
      ..sangrar(b.heridas)
      ..estirarHombros(m);
    // De lejos, solo la sombra de sus propios brazos.
    final suyos = n < 2 ? bultos : [for (final u in bultos) if (u.quien == b.puesto) u];
    _escena.corre = corre;
    for (final x in l.cuerpo[n]) {
      _escena.agregarAprisa(x, m, camara, adelanto: adelantos, tinte: tinte, bultos: suyos, quien: b.puesto, grupos: grupos);
    }
    if (q.accesorios case final x?) {
      if (l.puesto case final p? when identical(p[n].de, x)) {
        _escena.agregarAprisa(p[n], m, camara, adelanto: adelantos, bultos: suyos, quien: b.puesto, grupos: grupos);
      } else {
        _escena.agregar(x, m, camara, adelanto: adelantos);
      }
    }
    _enMano(b, q, m, a, const []);
    final (tr, tg, tb) = _tonoDe(coloresBolso[b.puesto]);
    final lleno = (_c! as CombateImpostor).llevaGemas(b), f = lleno ? 1.35 + .15 * sin(_t * 5) : .85, y = lleno ? .14 : 0.0;
    _escena.agregarAprisa(l.koala.malla, m, camara, adelanto: adelantoKoala, tinte: (tr * f + y, tg * f + y, tb * f + y), bultos: suyos, quien: b.puesto, grupos: grupos);
    _escena.corre = 0;
  }

  @override
  void pintar(Canvas c, Size t, Combate k) {
    if (_mYo == null || k is! CombateImpostor) return;
    final ojos = conOjos;
    camara
      ..cx = t.width / 2
      ..cy = t.height * (ojos ? .5 : .615)
      ..foco = t.height * (ojos ? .80 : _ojoCasa.foco)
      ..lista();
    c
      ..save()
      ..clipRect(Offset.zero & t)
      ..drawRect(Offset.zero & t, Paint()..color = const Color(0xff07080c))
      ..translate(vibra.dx * t.height, vibra.dy * t.height);
    _calle!
      ..t = _t
      ..aprisa = true
      ..suelta = 1 + (1 - _apuro) * 1.4
      ..pintar(c, t, camara, 0);
    _pintarPartida(c, t, k, ojos);
    c.restore();
  }

  /// Como en La Casa de siempre (ver PintorCasa._pintarCasa), con todos y con lo del Impostor.
  void _pintarPartida(Canvas c, Size t, CombateImpostor k, bool ojos) {
    final calle = _calle!;
    _ojoCasa.ve.clear();
    final mios = ojos ? _misBrazos(k) : _mYo!;
    _mios = ojos ? mios : null;
    final gente = <_Gente>[
      if (!ojos) (b: k.yo, q: yo, m: _mYo!, a: _animYo, corre: 0, l: _ligeros[0]),
      (b: k.rival, q: rival, m: _mRival!, a: _animRival, corre: 0, l: _ligeros[1]),
      if (_mTercero case final m?) (b: k.otros[1], q: tercero!, m: m, a: _animTercero!, corre: 0, l: _ligeros[2]),
      for (final (i, d) in _demas.indexed)
        if (d.m case final m?) (b: k.otros[i + 2], q: d.b, m: m, a: d.a, corre: _corre, l: _ligeros[i + 3]),
    ];
    final cosas = <_Cosa>[], quien = <_Cosa, _Gente>{}, letreros = <_Gente>[], bultos = <Bulto>[if (ojos) ...bultosDe(yo, mios, k.yo.puesto, soloBrazos: true)];
    for (final g in gente) {
      final (:b, :q, :m, a: _, corre: _, l: _) = g;
      if (!k.seDibuja(b)) continue;
      final propio = identical(b, sigue ?? k.yo);
      if (propio && (m[mCabeza].o - camara.o).largo < .62) continue;
      final puntos = [for (final i in const [mCabeza, mPecho, mBarriga, 2, mPieI, mPieD, mGuanteI, mGuanteD]) m[i].o];
      final caja = _cajaDe(puntos, .30, t);
      if (caja == null || !propio && !puntos.any((p) => libreCasa(camara.o, p, rejas: false, cerradas: _cerradas))) continue;
      final o = b.enPie ? V3(m[mPecho].o.x, m[mBarriga].o.y, m[mPecho].o.z) : m[mBarriga].o + const V3(0, .08, 0), lejos = _lejosDe(o);
      // De lejos no se notan las sombras de los brazos, y son lo más caro.
      final conSombra = lejos < 7;
      if (conSombra) bultos.addAll(bultosDe(q, m, b.puesto));
      if (!propio && b.enPie && lejos < 14) letreros.add(g);
      final cosa = _Cosa(lejos, o, caja, () => _persona(g, lejos, conSombra ? bultos : const []), grupo: true);
      cosas.add(cosa);
      quien[cosa] = g;
    }
    _cosasCasa(c, k, t, cosas);
    _gemasYCofre(c, k, t, cosas);
    cosas.sort((a, b) => b.lejos.compareTo(a.lejos));

    // Qué paredes le quedan por delante a cada uno, una sola vez por cuadro.
    final tapados = calle.tapanTodos([for (final q in cosas) (q.o, q.caja)]);
    for (var i = 0; i < cosas.length;) {
      final a = cosas[i], tapan = tapados[i];
      var caja = a.caja, j = i + 1;
      // Los que están pegados, en un solo dibujo.
      while (a.grupo && j < cosas.length && cosas[j].grupo && (cosas[j].o - a.o).largo < 1.9 && tapados[j].igual(tapan)) {
        caja = caja.expandToInclude(cosas[j++].caja);
      }
      final capa = !tapan.nada;
      if (capa) c.saveLayer(caja, Paint());
      if (a.grupo) {
        final juntos = cosas.sublist(i, j);
        for (final q in juntos) {
          final g = quien[q]!;
          _sombraCasa(c, g.b, g.m);
          if (k.llevaGemas(g.b)) _resplandor(c, g, false);
        }
        _alumbrarEscena();
        for (final q in juntos) {
          q.pinta();
        }
        _escena.dibujar(c, _pAtlas);
        for (final q in juntos) {
          if (k.llevaGemas(quien[q]!.b)) _resplandor(c, quien[q]!, true);
        }
      } else {
        a.pinta();
      }
      if (capa) {
        calle.recortar(c, tapan);
        c.restore();
      }
      i = j;
    }
    if (ojos) {
      _alumbrarEscena();
      final suyos = bultosDe(yo, mios, k.yo.puesto, soloBrazos: true);
      _enMano(k.yo, yo, mios, _animYo, suyos);
      _escena.agregar(yo.brazos, mios, camara, adelanto: adelantos, bultos: suyos, quien: k.yo.puesto, grupos: grupos);
      if (yo.accesoriosBrazos case final q?) _escena.agregar(q, mios, camara, adelanto: adelantos, bultos: suyos, quien: k.yo.puesto, grupos: grupos);
      if (k.yo.golpe case final g? when g.patada) _escena.agregar(yo.piernas[g.izquierda ? 0 : 1], _mYo!, camara, adelanto: adelantos, bultos: suyos, quien: k.yo.puesto, grupos: grupos);
      _escena.dibujar(c, _pAtlas);
    }
    _estela(c, _estelaRival, rival.atuendo.colorGuante, PintorBoxeo._ancha(k.rival));
    if (tercero case final q?) _estela(c, _estelaTercero, q.atuendo.colorGuante, PintorBoxeo._ancha(k.otros[1]));
    for (final (i, d) in _demas.indexed) {
      _estela(c, d.estela, d.b.atuendo.colorGuante, PintorBoxeo._ancha(k.otros[i + 2]));
    }
    if (!ojos) _estela(c, _estelaYo, yo.atuendo.colorGuante, PintorBoxeo._ancha(k.yo));
    _efectos(c, t);
    for (final g in letreros) {
      _letrero(c, t, g);
    }
  }

  static Tono _tonoDe(Color c) => (c.r, c.g, c.b);

  /// La luz del bolso con gemas: igual con una que con todas. [encima]: la que tapa el bolso, solo si se ve de espaldas.
  void _resplandor(Canvas c, _Gente g, bool encima) {
    final f = g.m[g.l.koala.fila], o = f.punto(g.l.koala.centroBolso), p = camara.ver(o);
    if (p == null || p.$3 < .3) return;
    final deEspaldas = suave(-.1, .6, -f.ez.punto((camara.o - o).unidad)), alfa = encima ? .50 * deEspaldas : .75;
    if (alfa < .02) return;
    final r = camara.foco * (encima ? .24 : .52) / p.$3 * (1 + .06 * sin(_t * 5)), a = Offset(p.$1, p.$2), k = Color.lerp(coloresBolso[g.b.puesto], const Color(0xffffffff), .35)!;
    c.drawCircle(a, r, Paint()
      ..blendMode = BlendMode.plus
      ..shader = Gradient.radial(a, r, [k.withValues(alpha: alfa), k.withValues(alpha: alfa * .35), k.withValues(alpha: 0)], const [0, .45, 1]));
  }

  void _gemasYCofre(Canvas c, CombateImpostor k, Size t, List<_Cosa> cosas) {
    void pon(V3 o, double r, double aire, void Function() pinta) {
      if (_lejosDe(o) > 32) return;
      final caja = _cajaDe([o], r + aire, t);
      if (caja == null || ![o, o + V3(0, r, 0), o + camara.marco.ex * r, o - camara.marco.ex * r].any((p) => libreCasa(camara.o, p, rejas: false, cerradas: _cerradas))) return;
      cosas.add(_Cosa(_lejosDe(o), o, caja, pinta));
    }

    void luz(V3 o, double r, Color k, double alfa) {
      final p = camara.ver(o);
      if (p == null || p.$3 < .3) return;
      final a = Offset(p.$1, p.$2), rr = camara.foco * r / p.$3;
      c.drawCircle(a, rr, Paint()
        ..blendMode = BlendMode.plus
        ..shader = Gradient.radial(a, rr, [k.withValues(alpha: alfa), k.withValues(alpha: alfa * .3), k.withValues(alpha: 0)], const [0, .4, 1]));
    }

    for (final g in k.gemas) {
      if (g.sitio != SitioGema.piso) continue;
      final o = V3(g.x, g.y + .34 + .05 * sin(_t * 2.2 + g.id), g.z);
      final (tr, tg, tb) = _tonoDe(g.color.color);
      pon(o, .13, .40, () {
        final s = Path();
        for (var i = 0; i < 14; i++) {
          final a = i / 14 * 2 * pi, p = camara.ver(V3(g.x + cos(a) * .15, g.y + .015, g.z + sin(a) * .15));
          if (p == null) return;
          i == 0 ? s.moveTo(p.$1, p.$2) : s.lineTo(p.$1, p.$2);
        }
        c.drawPath(s..close(), Paint()..color = g.color.color.withValues(alpha: .35));
        luz(o, .50, g.color.color, .55);
        _alumbrarEscena();
        _escena
          ..agregar(mallaGema(), [Marco.giro(o, _t * 1.4 + g.id, .12)], camara, tinte: (tr * 1.5 + .12, tg * 1.5 + .12, tb * 1.5 + .12))
          ..dibujar(c, _pAtlas);
        // El destello, de vez en cuando.
        final f = sin(_t * 2.6 + g.id * 1.7);
        if (f > .7) luz(o + camara.marco.ex * .04 + const V3(0, .05, 0), .16, const Color(0xffffffff), (f - .7) * 3);
      });
    }
    final piso = alturaDePiso(cofreX, cofreZ, 0), o = V3(cofreX, piso + .3, cofreZ), n = k.enElCofre;
    pon(o, .5, .5, () {
      final s = Path();
      for (final (i, (x, z)) in const [(-.50, -.34), (.50, -.34), (.50, .36), (-.50, .36)].indexed) {
        final p = camara.ver(V3(cofreX + x, piso + .012, cofreZ + z));
        if (p == null) return;
        i == 0 ? s.moveTo(p.$1, p.$2) : s.lineTo(p.$1, p.$2);
      }
      c.drawPath(s..close(), Paint()
        ..color = const Color(0x66040814)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, camara.foco * .03 / max(.3, _lejosDe(o))));
      if (n > 0) luz(o + const V3(0, .1, 0), .95, const Color(0xffffc43a), .40);
      _alumbrarEscena();
      _escena
        ..agregar(mallaCofre(), List.filled(4, Marco.giro(V3(cofreX, piso, cofreZ), 0)), camara, adelanto: adelantoCofre)
        ..dibujar(c, _pAtlas);
    });
  }

  final _escritos = <String, Paragraph>{};

  /// El nombre encima de la cabeza, con el color de su bolso. Solo de quien se ve de verdad.
  void _letrero(Canvas c, Size t, _Gente g) {
    final o = g.m[mCabeza].o + const V3(0, .27, 0);
    if (!_seVe(o)) return;
    final p = camara.ver(o);
    if (p == null || p.$3 < .8) return;
    final n = nombres[g.b.puesto], alto = (t.height * .034).roundToDouble();
    final q = _escritos['$n|${g.b.puesto}|$alto'] ??= (ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, maxLines: 1, ellipsis: '…'))
          ..pushStyle(TextStyle(color: Color.lerp(coloresBolso[g.b.puesto], const Color(0xffffffff), .45), fontFamily: 'Roboto', fontSize: alto, fontWeight: FontWeight.w800, shadows: const [Shadow(blurRadius: 4), Shadow(blurRadius: 2)]))
          ..addText(n))
        .build()
      ..layout(ParagraphConstraints(width: alto * 11));
    c.drawParagraph(q, Offset(p.$1 - q.width / 2, p.$2 - q.height));
  }

  @override
  void soltar() {
    for (final q in _escritos.values) {
      q.dispose();
    }
    _escritos.clear();
    super.soltar();
  }
}
