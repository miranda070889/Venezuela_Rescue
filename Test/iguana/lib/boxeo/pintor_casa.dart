part of 'pintor_boxeo.dart';

/// Lo que recuerda la cámara en La Casa.
class _OjoCasa {
  /// De qué lado de la pareja está (rad, contando desde la línea que los une), y cuánto falta para volver a pensarlo.
  double lado = -1.37, piensa = 0;

  /// Lo que se abre la vista, a qué distancia va de verdad (sin meterse en una pared) y cuánto mira hacia abajo.
  double foco = 1.0, libre = 2.6, baja = .16;

  /// Cuánto se alza la cámara para ver por encima de lo que tiene detrás.
  double alza = 0;

  /// Cuánto va girada cada puerta (0 cerrada, 1 abierta).
  final hojas = List.filled(puertasCasa.length, 0.0);

  /// Dónde estaba el jugador: si saltó lejos (otro asalto), la cámara no viaja, aparece allá.
  V3 antes = V3.cero;

  /// Qué puntos se ven en este cuadro, por cuartos de metro.
  final ve = <(int, int, int), bool>{};
}

/// Algo que se dibuja sobre la casa ya pintada: dónde está, lo que ocupa en la pantalla y cómo se pinta.
class _Cosa {
  _Cosa(this.lejos, this.o, this.caja, this.pinta, {this.grupo = false});
  final double lejos;
  final V3 o;
  final Rect caja;
  final void Function() pinta;

  /// Es una persona: las que estén pegadas van en un solo dibujo, para que los brazos se crucen bien.
  final bool grupo;
}

/// La Casa: primero todo lo quieto, de atrás hacia adelante, y encima la gente y las cosas, cada una recortada por las
/// paredes, rejas y escalones que de verdad le quedan por delante.
extension PintorCasa on PintorBoxeo {
  bool get _enCasa => _c?.casa ?? false;

  /// Las puertas cerradas, para lo que ve la cámara. Quien está metido en el closet ve el cuarto a través de sus puertas;
  /// nadie más.
  int get _cerradas => (_c?.cerradas ?? 0) & ~(_escondido ? 1 << puertaCloset : 0);
  bool get _escondido => _c != null && _c!.escondido(sigue ?? _c!.yo);

  /// Se ve desde la cámara (los barrotes no tapan). Fuera de La Casa, siempre.
  bool _seVe(V3 p) {
    if (!_enCasa) return true;
    return _ojoCasa.ve[((p.x * 4).round(), (p.y * 4).round(), (p.z * 4).round())] ??= libreCasa(camara.o, p, rejas: false, cerradas: _cerradas);
  }

  /// Como [Camara.ver], pero lo que queda detrás de una pared no se ve: así un chispazo no delata a nadie.
  (double, double, double)? _ver(V3 p) => _seVe(p) ? camara.ver(p) : null;

  /// A dónde mira y apunta quien no tiene a nadie enfrente: derecho hacia adelante.
  Boxeador _miraA(Combate c, Boxeador b, Boxeador nadie) {
    if (c.enGuardia(b)) return c.blancoDe(b);
    return nadie
      ..x = b.x + sin(b.giro) * 2.5
      ..z = b.z + cos(b.giro) * 2.5
      ..alto = b.alto
      ..giro = b.giro + pi;
  }

  /// Bajo techo hay menos luz.
  double _luzCasa(Boxeador b) => !_enCasa || libreCasa(V3(b.x, b.alto + 1.7, b.z), V3(b.x, b.alto + 6, b.z), rejas: false, cerradas: _cerradas) ? 1 : .87;

  void _pintarCasa(Canvas c, Size t, Combate k, bool ojos) {
    final calle = _calle!;
    _ojoCasa.ve.clear();
    final mios = ojos ? _misBrazos(k) : _mYo!;
    _mios = ojos ? mios : null;
    final gente = [
      (k.rival, rival, _mRival!, _animRival),
      if (k.trio && tercero != null && _mTercero != null) (k.otros[1], tercero!, _mTercero!, _animTercero!),
      if (!ojos) (k.yo, yo, _mYo!, _animYo),
    ];
    final cosas = <_Cosa>[], bultos = <Bulto>[if (ojos) ...bultosDe(yo, mios, yo.n, soloBrazos: true)];
    for (final (b, q, m, a) in gente) {
      // Con la espalda contra la pared, la cámara queda encima: el propio cuerpo no puede tapar todo.
      if (identical(b, k.yo) && (m[mCabeza].o - camara.o).largo < .62) continue;
      final puntos = [for (final i in const [mCabeza, mPecho, mBarriga, 2, mPieI, mPieD, mGuanteI, mGuanteD]) m[i].o];
      final caja = _cajaDe(puntos, .30, t);
      if (caja == null || !identical(b, k.yo) && !puntos.any((p) => libreCasa(camara.o, p, rejas: false, cerradas: _cerradas))) continue;
      bultos.addAll(bultosDe(q, m, q.n));
      final o = b.enPie ? V3(m[mPecho].o.x, m[mBarriga].o.y, m[mPecho].o.z) : m[mBarriga].o + const V3(0, .08, 0);
      cosas.add(_Cosa(_lejosDe(o), o, caja, () {
        _agregar(q, m, a, b, bultos);
        _enMano(b, q, m, a, bultos);
      }, grupo: true));
    }
    _cosasCasa(c, k, t, cosas);
    cosas.sort((a, b) => b.lejos.compareTo(a.lejos));

    for (var i = 0; i < cosas.length;) {
      final a = cosas[i], tapan = calle.tapan(a.o, a.caja);
      var caja = a.caja, j = i + 1;
      while (a.grupo && j < cosas.length && cosas[j].grupo && (cosas[j].o - a.o).largo < 1.9 && calle.tapan(cosas[j].o, cosas[j].caja).igual(tapan)) {
        caja = caja.expandToInclude(cosas[j++].caja);
      }
      final capa = !tapan.nada;
      if (capa) c.saveLayer(caja, Paint());
      if (a.grupo) {
        for (final (b, _, m, _) in gente) {
          if (cosas.sublist(i, j).any((q) => (V3(m[mPecho].o.x, q.o.y, m[mPecho].o.z) - q.o).largo < .25)) _sombraCasa(c, b, m);
        }
        _alumbrarEscena();
        for (final q in cosas.sublist(i, j)) {
          q.pinta();
        }
        _escena.dibujar(c, _pAtlas);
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
      _enMano(k.yo, yo, mios, _animYo, bultos);
      _escena.agregar(yo.brazos, mios, camara, adelanto: adelantos, bultos: bultos, quien: yo.n, grupos: grupos);
      _accesorios(yo, yo.accesoriosBrazos, mios, bultos);
      if (k.yo.golpe case final g? when g.patada) _escena.agregar(yo.piernas[g.izquierda ? 0 : 1], _mYo!, camara, adelanto: adelantos, bultos: bultos, quien: yo.n, grupos: grupos);
      _escena.dibujar(c, _pAtlas);
    }
    _estela(c, _estelaRival, rival.atuendo.colorGuante, PintorBoxeo._ancha(k.rival));
    if (k.trio && tercero != null) _estela(c, _estelaTercero, tercero!.atuendo.colorGuante, PintorBoxeo._ancha(k.otros[1]));
    if (!ojos) _estela(c, _estelaYo, yo.atuendo.colorGuante, PintorBoxeo._ancha(k.yo));
    _efectos(c, t);
  }

  /// Para las pruebas: qué le tapa al jugador cada parte del cuerpo, y si de verdad está delante (ver [Calle.borran]).
  List<(int, String, bool)> loQueMeTapa(Size t) {
    final m = _mYo!, l = const [mCabeza, mPecho, mBarriga, 2, mPieI, mPieD, mGuanteI, mGuanteD];
    final caja = _cajaDe([for (final i in l) m[i].o], .30, t), calle = _calle!;
    if (caja == null) return const [];
    final q = calle.tapan(V3(m[mPecho].o.x, m[mBarriga].o.y, m[mPecho].o.z), caja);
    return [for (final i in l) for (final (z, cierto) in calle.borran(q, m[i].o)) (i, z, cierto)];
  }

  /// Lo que ocupan esos puntos en la pantalla, con [aire] metros alrededor (null: no se ve nada).
  Rect? _cajaDe(List<V3> l, double aire, Size t) {
    Rect? r;
    for (final q in l) {
      final p = camara.ver(q);
      // Alguno quedó pegado a la cámara: por si acaso, toda la pantalla.
      if (p == null || p.$3 < .25) {
        if (_lejosDe(q) > -.5) return (Offset.zero & t).inflate(t.height * .1);
        continue;
      }
      final a = Rect.fromCircle(center: Offset(p.$1, p.$2), radius: camara.foco * aire / p.$3);
      r = r?.expandToInclude(a) ?? a;
    }
    final pantalla = (Offset.zero & t).inflate(t.height * .1);
    return r == null || !r.overlaps(pantalla) ? null : r.intersect(pantalla);
  }

  /// La sombra, pegada al piso aunque esté inclinado o sea una escalera.
  void _sombraCasa(Canvas c, Boxeador b, List<Marco> m) {
    void mancha(V3 o, double r, double alfa) {
      final s = Path(), y = sueloCasa(o.x, o.z, b.alto + .1);
      if (b.alto - y > 1.6) return;
      for (var i = 0; i < 14; i++) {
        final a = i / 14 * 2 * pi, x = o.x + cos(a) * r, z = o.z + sin(a) * r, h = sueloCasa(x, z, y + .1);
        final p = camara.ver(V3(x, (h - y).abs() < .4 ? h + .01 : y + .01, z));
        if (p == null) return;
        i == 0 ? s.moveTo(p.$1, p.$2) : s.lineTo(p.$1, p.$2);
      }
      final lejos = camara.ver(V3(o.x, y, o.z))?.$3 ?? 1;
      c.drawPath(s..close(), Paint()
        ..color = Color.fromRGBO(4, 8, 20, alfa)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, camara.foco * r * .16 / lejos));
    }

    mancha(m[2].o, .46, .38);
    if (!b.enPie) mancha(m[mCabeza].o, .22, .16);
    mancha(m[mPieI].punto(const V3(0, 0, .04)), .13, .46);
    mancha(m[mPieD].punto(const V3(0, 0, .04)), .13, .46);
  }

  /// Las cajas, las armas, las granadas y lo que va por el aire.
  void _cosasCasa(Canvas c, Combate k, Size t, List<_Cosa> cosas) {
    void pon(V3 o, double r, void Function() pinta, {double aire = 0}) {
      if (_lejosDe(o) > 26) return;
      final caja = _cajaDe([o], r + aire, t);
      if (caja == null || ![o, o + V3(0, r, 0), o + camara.marco.ex * r, o - camara.marco.ex * r].any((p) => libreCasa(camara.o, p, rejas: false, cerradas: _cerradas))) return;
      cosas.add(_Cosa(_lejosDe(o), o, caja, pinta));
    }

    void enElSuelo(double y, void Function() pinta) {
      _pisoY = y + .012;
      pinta();
      _pisoY = 0;
    }

    // Lo quemado va primero: queda debajo de todo.
    if (_quemados.isNotEmpty || (k.objetos?.lista.any((o) => o.sitio == Sitio.viva) ?? false)) {
      for (final (x, y, z) in [for (final q in _quemados) (q.x, q.y, q.z), for (final o in k.objetos?.lista ?? const <Objeto>[]) if (o.sitio == Sitio.viva) (o.x, o.y, o.z)]) {
        final o = V3(x, y + .06, z), caja = _cajaDe([o], radioGranada * 1.15, t);
        if (caja != null && _lejosDe(o) < 26 && _seVe(o)) {
          cosas.add(_Cosa(_lejosDe(o) + 1.5, o, caja, () => enElSuelo(y, () => _pisoGranadas(c, k))));
        }
      }
    }
    final m = k.objetos;
    if (m == null) return;
    void malla(Malla q, Marco f, {Tono tinte = (1, 1, 1), double alfa = 1}) {
      _alumbrarEscena();
      _escena
        ..agregar(q, [f], camara, tinte: tinte, alfa: alfa)
        ..dibujar(c, _pAtlas);
    }

    final mia = k.puedeAgarrar(k.yo) ? k.alcanzable(k.yo) : null, luz = .5 + .5 * sin(_t * 4);
    for (final o in m.enPiso) {
      final y = o.y + PintorBoxeo._altura(o), p = V3(o.x, o.caja ? y : y + .06, o.z);
      pon(p, o.caja ? .42 : .30, aire: .14, () {
        enElSuelo(o.y, () {
          final s = o.caja ? (o.nivel == 0 ? _enPiso(o.x, o.z, (_) => .36, 16) : null) : _enPiso(o.x, o.z, (_) => .27, 16);
          if (s != null) {
            c.drawPath(s, Paint()..color = o.caja ? const Color(0x57040814) : Color.fromRGBO(255, 214, 90, .20 + .14 * luz));
            if (!o.caja) {
              c.drawPath(s, Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.6
                ..color = Color.fromRGBO(255, 224, 120, .55 + .25 * luz));
            }
          }
          if (!identical(o, mia)) return;
          final r = (o.caja ? .44 : .30) + .02 * sin(_t * 7), e = _enPiso(o.x, o.z, (_) => r, 16);
          if (e != null) {
            c.drawPath(e, Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.6
              ..color = const Color(0xddffc43a));
          }
        });
        malla(o.caja ? mallaCaja() : mallaArma(o.arma!), o.caja ? Marco.giro(p, o.giro) : enElPiso(o, y), alfa: suave(.35, .8, _lejosDe(p)));
      });
    }
    for (final o in m.lista) {
      if (o.sitio != Sitio.viva) continue;
      final (x, y, z) = PintorBoxeo._rueda(o);
      final p = V3(x, o.y + y + .052, z), pulsa = PintorBoxeo._late(o);
      pon(p, .2, () => malla(mallaArma(o.arma!), Marco.giro(p, o.giro, (1 - suave(0, .75, o.t)) * 11), tinte: (1, 1 - .5 * pulsa, 1 - .5 * pulsa)));
    }
    for (final v in k.vuelos) {
      final f = v.k, p = V3(v.x0 + (v.x1 - v.x0) * f, v.alto0 + (v.alto1 - v.alto0) * f + 1.50 - .15 * f + .8 * v.dura * f * (1 - f) * 2, v.z0 + (v.z1 - v.z0) * f);
      pon(p, .4, () => malla(v.o.caja ? mallaCaja() : mallaArma(v.o.arma!), Marco.giro(p, atan2(v.x1 - v.x0, v.z1 - v.z0), v.t * (v.o.caja ? 6 : 17))));
    }
  }

  // --- La cámara ------------------------------------------------------------------------------

  static double _gira(double a, double b) => atan2(sin(a - b), cos(a - b));

  /// Andando solo va detrás del jugador y se acomoda sola hacia donde camina; con alguien enfrente se pone de lado, como
  /// en los demás escenarios, por donde quepa. Nunca se mete en una pared.
  void _camaraCasa(Combate c, double dt) {
    final a = sigue ?? c.yo, e = _ojoCasa, aqui = V3(a.x, a.alto, a.z);
    _moverHojas(dt);
    _calle?.mira = aqui + const V3(0, 1.1, 0);
    final oculto = c.escondido(a);
    _calle?.traslucida = oculto ? puertaCloset : null;
    final nueva = _primera || (aqui - e.antes).largo > 1.6;
    e.antes = aqui;
    _primera = false;
    final b = c.blancoDe(a), pelea = c.enGuardia(a) && c.fase != Fase.presentacion;
    if (nueva) _giroCam = a.giro;
    V3 donde(Boxeador k, List<Marco>? m) => k.enPie || m == null ? V3(k.x, k.alto, k.z) : V3(m[mPecho].o.x, k.alto, m[mPecho].o.z);
    final mio = donde(a, _marcosDe(a));
    double giro, lejos, baja, foco;
    V3 centro;
    if (pelea) {
      final l = [mio, for (final o in sigue == null ? c.otros : c.todos.where((o) => !identical(o, a))) if (identical(o, b) || (!o.fuera && (V3(o.x, o.alto, o.z) - aqui).largo < 3.6 && _seVenTodos(c, o))) donde(o, _marcosDe(o))];
      centro = l.reduce((p, q) => p + q) * (1 / l.length);
      var d = 0.0;
      for (final p in l) {
        for (final q in l) {
          d = max(d, (p - q).largo);
        }
      }
      centro = centro + V3(0, c.alguienCaido ? .72 : .98, 0);
      // Entre los dos puede haber un mueble o el borde de la placa: nunca del otro lado de una pared.
      centro = _sinPared(mio + V3(0, a.enPie ? 1.25 : .7, 0), centro);
      lejos = 2.0 + d * .56 + .25 * _pateando;
      baja = .19;
      foco = 1.12;
      final linea = atan2(b.x - a.x, b.z - a.z);
      e.piensa -= dt;
      if (e.piensa <= 0 || nueva) {
        e.piensa = .22;
        double nota(double lado, double cuesta) {
          final f = Marco.giro(V3.cero, linea + lado, baja).ez;
          final cabe = hastaPared(centro, centro - f * lejos, gordo: .10, cerradas: _cerradas, camara: true) / lejos;
          return min(cabe, .78) - cuesta - .05 * _gira(linea + lado, _giroCam).abs();
        }

        // La que ya tiene vale un poco más: que no ande saltando de un lado a otro.
        const lados = [(-1.37, .0), (1.37, .02), (-.95, .07), (.95, .07), (-.55, .17), (.55, .17), (-2.1, .16), (2.1, .16), (.22, .26)];
        var mejor = e.lado, n = nota(e.lado, lados.firstWhere((l) => l.$1 == e.lado).$2) + .07;
        for (final (l, cuesta) in lados) {
          final v = nota(l, cuesta);
          if (v > n) {
            n = v;
            mejor = l;
          }
        }
        e.lado = mejor;
      }
      giro = linea + e.lado;
      _giroCam += _gira(giro, _giroCam) * (1 - exp(-4.5 * dt));
    } else {
      centro = mio + V3(0, a.enPie ? 1.42 : .7, 0);
      lejos = c.fase == Fase.presentacion ? 3.2 : 2.7;
      foco = 1.0;
      // Escondido en el closet: desde el cuarto, de frente a sus puertas.
      if (oculto) {
        centro = V3((closetX0 + closetX1) / 2, centro.y - .1, 19.75);
        _giroCam += _gira(pi, _giroCam) * (nueva ? 1 : 1 - exp(-5 * dt));
      }
      // Con el techo bajito, casi derecha.
      final aire = hastaPared(centro, centro + const V3(0, 1.6, 0), rejas: false, cerradas: _cerradas, camara: true);
      baja = .07 + .13 * suave(.55, 1.4, aire);
      final v = sqrt(a.vx * a.vx + a.vz * a.vz);
      // Caminando hacia la cámara no gira: se puede retroceder.
      if (v > .4 && !oculto && a.accion != Accion.muro) _giroCam += sin(_gira(atan2(a.vx, a.vz), _giroCam)) * min(1, v / 2.2) * 2.1 * dt;
      double cabe(double g) => hastaPared(centro, centro - Marco.giro(V3.cero, g, baja).ez * lejos, gordo: .12, cerradas: _cerradas, camara: true);
      final n = cabe(_giroCam);
      if (n < 1.5 && !oculto) {
        // Hay una pared detrás: se va abriendo hacia donde haya más sitio.
        final i = cabe(_giroCam - .7), d = cabe(_giroCam + .7);
        if (max(i, d) > n + .1) _giroCam += (d > i ? 1 : -1) * 1.5 * (1.5 - n) * dt;
      }
    }
    // Al trepar, al bajarse de un borde o de espaldas a un muro, lo que queda detrás se comía la cámara: se alza un poco y
    // mira por encima, si arriba hay más sitio.
    double hasta(double alza) => hastaPared(centro, centro - Marco.giro(V3.cero, _giroCam, baja + alza).ez * lejos, gordo: .12, cerradas: _cerradas, camara: true);
    var alza = 0.0, cupo = hasta(0);
    if (a.accion == Accion.muro) {
      alza = .20;
    } else if (cupo < 1.35) {
      for (final x in const [.28, .52, .76]) {
        final v = hasta(x);
        if (v > cupo + .30) {
          cupo = v;
          alza = x;
          if (v > 1.35) break;
        }
      }
    }
    e.alza += (alza - e.alza) * (nueva ? 1 : 1 - exp(-(alza > e.alza ? 9 : 2.5) * dt));
    baja += e.alza;
    // En lo estrecho se abre la vista, para que se vea el cuarto y no solo las espaldas.
    foco -= .30 * (1 - suave(.7, 2.0, e.libre));
    final k = nueva ? 1.0 : 1 - exp(-3.5 * dt);
    _medio += (centro - _medio) * (nueva ? 1 : 1 - exp(-11 * dt));
    // Lo que mira viene un poco atrasado: al cambiar de piso o cruzar una puerta no puede quedar metido en la losa ni en la
    // pared, que se verían por dentro.
    _medio = _sinPared(centro, _medio);
    _distCam += (lejos - _distCam) * k;
    e
      ..baja += (baja - e.baja) * (nueva ? 1 : 1 - exp(-7 * dt))
      ..foco += (foco - e.foco) * k;
    _cerca += (max(_sacude * .10, _empuje * .13) - _cerca) * (1 - exp(-20 * dt));
    final f = Marco.giro(V3.cero, _giroCam, e.baja).ez, quiere = _distCam * (1 - _cerca);
    // Contra una pared entra de una vez; al salir, despacio.
    final cabe = max(.12, hastaPared(_medio, _medio - f * quiere, gordo: .10, cerradas: _cerradas, camara: true));
    e.libre = nueva || cabe < e.libre ? cabe : e.libre + (cabe - e.libre) * (1 - exp(-3 * dt));
    final tiembla = _sacude * _sacude * .030;
    camara
      ..giro = _giroCam + tiembla * sin(_t * 71)
      ..baja = e.baja + tiembla * sin(_t * 83)
      ..lado = tiembla * .6 * sin(_t * 63)
      ..o = _medio - f * e.libre;
  }

  /// El punto más cercano a [b] al que se llega derecho desde [a], sin tocar ninguna pared.
  V3 _sinPared(V3 a, V3 b) {
    final d = b - a, l = d.largo;
    if (l < .001) return a;
    final llega = hastaPared(a, b, gordo: .11, cerradas: _cerradas, camara: true);
    return llega >= l - .001 ? b : a + d * (max(0, llega - .01) / l);
  }

  /// Gira las hojas de las puertas hasta donde les toca.
  void _moverHojas(double dt) {
    for (var i = 0; i < puertasCasa.length; i++) {
      final meta = (_c?.cerradas ?? 0) & 1 << i != 0 ? 0.0 : 1.0, d = meta - _ojoCasa.hojas[i];
      _ojoCasa.hojas[i] += d.clamp(-dt / .30, dt / .30);
    }
    _calle?.hojas = [for (final h in _ojoCasa.hojas) (h * (pasosHoja - 1)).round()];
  }

  bool _seVenTodos(Combate c, Boxeador o) => c.seVen(c.yo, o);
}
