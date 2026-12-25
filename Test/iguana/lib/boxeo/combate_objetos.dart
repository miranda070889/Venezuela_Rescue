part of 'combate.dart';

/// Cuánto dura agacharse a agarrar algo y en qué momento lo toma. Mientras tanto está regalado.
const durRecoge = .52, _tomaEn = .28;

/// En línea: cuánto más vale lo que se pidió después de la espera (s), y cuánto tiene que durar una diferencia
/// entre dos teléfonos para corregirla (s). Menos sería corregir lo que solo viene en camino.
const _pideVale = 6.0, aguantaDiferencia = 2.0;
const _alcanceCaja = .98, _alcanceArma = .90;

/// A qué velocidad vuela lo que se lanza (m/s), y cuánto hay que correrse para que pase de largo (m).
const _vuelo = 7.5, _anchoVuelo = .48;

/// Agarrar, lanzar, pegar con objetos y las cortadas. Solo en la pelea callejera.
extension CombateObjetos on Combate {
  /// Este teléfono decide lo que hace [b].
  bool _manda(Boxeador b) => !remoto || identical(b, yo);

  /// Este teléfono decide de quién es lo que está en el piso.
  bool get _reparte => !remoto || anfitrion;
  /// El boxeador del puesto [n] (0: el anfitrión).
  Boxeador _numero(int n) => todos.firstWhere((b) => b.puesto == n, orElse: () => yo);

  /// Algo que decide este teléfono: pasa aquí y se le avisa al otro.
  /// [alto]: en La Casa, a qué altura queda (sin decirlo, donde estaba).
  void _avisa(QueObjeto que, Objeto o, {int n = 0, double x = 0, double z = 0, double? alto}) {
    z = _zConPiso(z, alto ?? o.y);
    // Lo mismo que va a leer el otro.
    final a = (que: que, id: o.id, n: n, x: (x * 1000).round() / 1000, z: (z * 1000).round() / 1000);
    if (remoto) objetosPorMandar.add(a);
    if (que != QueObjeto.pide) objeto(a);
  }

  /// Le pasa algo a un objeto. También la llama la red: [de] dice quién lo mandó (sin decirlo, el rival).
  void objeto(AvisoObjeto a, {bool delRival = false, Boxeador? de}) {
    if (a.que == QueObjeto.puerta) return _ponerPuerta(a.id, a.n == 1);
    final o = objetos?.por(a.id);
    if (o == null || o.sitio == Sitio.roto) return;
    void quita() {
      for (final b in todos) {
        if (identical(b.lleva, o)) b.lleva = null;
      }
      o.t = 0;
    }

    switch (a.que) {
      case QueObjeto.aparece:
        if (o.sitio != Sitio.guardado) return;
        o
          ..sitio = Sitio.piso
          ..t = 0;
      case QueObjeto.pide:
        final quien = de ?? rival;
        if (delRival && _reparte && o.arma != Arma.botiquin) {
          final tiene = quien.lleva;
          if (tiene != null && tiene.t > 3) {
            // Quien pide tiene las manos vacías: lo que aquí se creía que llevaba, no lo lleva. Si es lo mismo
            // que pide, no le llegó la respuesta: se le dice otra vez.
            if (identical(tiene, o)) return _avisa(QueObjeto.toma, o, n: quien.puesto);
            _avisa(QueObjeto.suelta, tiene, n: tiene.usos, x: quien.x, z: quien.z, alto: quien.alto);
          }
        }
        if (delRival && _reparte && o.sitio == Sitio.piso && !objetos!.tapada(o) && (quien.lleva == null || o.arma == Arma.botiquin) && !quien.fuera) _avisa(QueObjeto.toma, o, n: quien.puesto);
      case QueObjeto.toma:
        final b = _numero(a.n);
        if (delRival && identical(b, yo) && (!yo.puedeActuar && yo.accion != Accion.recoge || fase != Fase.pelea || yo._pide != o.id || (yo.lleva != null && o.arma != Arma.botiquin))) {
          // Llegó tarde: ya lo golpearon, o está en la lona. Se queda en el piso.
          return _avisa(QueObjeto.suelta, o, n: o.usos, x: o.x, z: o.z);
        }
        if (o.arma == Arma.botiquin) {
          // La caja médica no se lleva: cura a quien la agarra, y se gasta.
          o
            ..sitio = Sitio.roto
            ..t = 0;
          b._pide = -1;
          // En [numero], si además le curó una lesión.
          final sana = b.lesion != Lesion.ninguna;
          if (_manda(b)) _curar(b);
          sucesos.add(Suceso('cura', numero: sana ? 1 : 0, aMi: identical(b, yo), objeto: o, quien: b));
          return;
        }
        // De uno solo: quien aquí la tuviera, ya no.
        quita();
        o.sitio = Sitio.mano;
        b
          ..lleva = o
          .._pide = -1;
        if (o.arma case final arma?) b.ultimaArma = arma;
        sucesos.add(Suceso('toma', aMi: identical(b, yo), objeto: o, quien: b));
        // Con el brazo lastimado no la puede cargar: la rompe ahí mismo, para ver qué trae.
        if (b.manco) _soltar(b);
      case QueObjeto.suelta:
        if (_esMio(o, delRival)) return;
        quita();
        o
          ..sitio = Sitio.piso
          ..nivel = 0
          ..usos = a.n;
        _poner(o, a.x, a.z);
      case QueObjeto.rompe:
        if (_esMio(o, delRival)) return;
        quita();
        o.sitio = Sitio.roto;
        _poner(o, a.x, a.z);
        for (final (k, d) in o.dentro.take(a.n).indexed) {
          final double x, z;
          if (casa) {
            (x, z) = _riegaCasa(o, k);
          } else {
            final (rx, rz) = objetos!.riega(o, k, a.x, a.z);
            (x, z) = adentro(rx, rz, .3);
          }
          d
            ..sitio = Sitio.piso
            ..x = x
            ..z = z
            ..y = casa ? alturaDePiso(x, z, pisoDeCasa(o.y)) : 0
            ..t = 0;
        }
        sucesos.add(Suceso('rompe', objeto: o));
      case QueObjeto.puerta:
        return; // No es un objeto: ya se atendió arriba.
      case QueObjeto.ceba:
        // Si aquí ya cayó, sigue su cuenta: solo se corrige dónde está.
        if (o.sitio != Sitio.viva) _enciende(o, a.x, a.z);
        _poner(o, a.x, a.z);
    }
  }

  /// Lo tiene este jugador en la mano: ahí manda él, digan lo que digan los otros teléfonos.
  bool _esMio(Objeto o, bool delRival) => delRival && identical(yo.lleva, o);

  /// La granada [o] queda encendida en el piso.
  void _enciende(Objeto o, double x, double z) {
    final v = vuelos.where((v) => identical(v.o, o)).firstOrNull;
    vuelos.remove(v);
    for (final b in todos) {
      if (identical(b.lleva, o)) b.lleva = null;
    }
    o
      ..sitio = Sitio.viva
      ..t = 0;
    _poner(o, x, z);
    o
      ..desdeX = v?.x1 ?? o.x
      ..desdeZ = v?.z1 ?? o.z;
    sucesos.add(Suceso('ceba', objeto: o));
  }

  /// Las granadas encendidas a las que se les acabó el tiempo.
  void _mechas() {
    for (final o in [...?objetos?.lista.where((o) => o.sitio == Sitio.viva && o.t >= mechaGranada)]) {
      _explotar(o);
    }
  }

  /// Le hace daño a todo el que esté cerca, incluido quien la lanzó. Cada teléfono decide por el suyo, con lo
  /// que ve en su pantalla.
  void _explotar(Objeto o) {
    o
      ..sitio = Sitio.roto
      ..t = 0;
    explosion = (o.x, o.z);
    sucesos.add(Suceso('explota', objeto: o));
    if (fase != Fase.pelea) return;
    for (final b in todos) {
      final lejos = _hastaGranada(b, o);
      if (!b.enPie || b.fuera || lejos > radioGranada) continue;
      if (_manda(b)) {
        if (b.intocable <= 0) _volarPorLosAires(b, o.x, o.z);
      } else if (lejos < radioGranada * .8) {
        // Lo dirá su teléfono; mientras tanto se le ve el golpe y se le baja la barra.
        b
          ..tSacudida = 0
          ..fuerzaSacudida = 1.2
          ..golpeSacudida = Golpe.voladoDer
          ..sacudidaObjeto = true
          ..sacudidaCuerpo = false;
        _prever(b, -1 - o.id, false, danoGranada);
      }
    }
    if (!_reparte) return;
    for (final k in objetos!.enPiso.where((k) => k.caja && sqrt(pow(k.x - o.x, 2) + pow(k.z - o.z, 2)) < radioCajas && (!casa || pisoDeCasa(k.y) == pisoDeCasa(o.y))).toList()) {
      _rompe(k, k.x, k.z);
    }
  }

  void _volarPorLosAires(Boxeador b, double x, double z) {
    if (b.lleva?.arma != Arma.cadenas) _soltar(b);
    final dx = b.x - x, dz = b.z - z, l = sqrt(dx * dx + dz * dz);
    b.porMalla = false;
    encarar(b, x, z);
    // Si la tenía justo debajo, sale hacia atrás.
    final (ux, uz) = l < .05 ? (-sin(b.giro), -cos(b.giro)) : (dx / l, dz / l);
    // En lo alto empuja la mitad: si no, cualquier granada sacaba al que estuviera cerca del borde.
    final e = (1.15 - .45 * l / radioGranada) * (enLoAlto(b) ? .5 : 1) * _freno;
    b
      ..cabeza = max(0, b.cabeza - danoGranada)
      ..recibido += danoGranada
      ..mareo = 0
      ..golpe = null
      ..enCola = null
      ..agarro = false
      ..corriendo = false
      ..sombra = false
      .._pide = -1
      ..vx = 0
      ..vz = 0;
    if (b.cabeza <= 0) {
      derribar(b, conConteo: true);
    } else {
      b
        ..accion = Accion.tumbado
        ..tAccion = 0;
      sucesos.add(Suceso('onda', aMi: identical(b, yo), quien: b));
    }
    b
      ..arrastreX = ux * e
      ..arrastreZ = uz * e;
  }

  /// Queda mirando hacia la explosión: así cae de espaldas, alejándose de ella.
  void encarar(Boxeador b, double x, double z) {
    if (pow(b.x - x, 2) + pow(b.z - z, 2) > .0025) b.giro = atan2(x - b.x, z - b.z);
  }

  /// Hacia dónde tiene que caminar [b] para salirse del alcance de la granada encendida [o] (adelante y a su
  /// lado, como en [mover]): lejos de ella, y contra el borde, hacia donde haya campo.
  (double, double) salidaDe(Boxeador b, Objeto o) {
    var mejor = (0.0, 0.0), puntos = -9.0;
    for (var i = 0; i < 16; i++) {
      final a = i * pi / 8;
      final (x, z) = _enSuPiso(b, b.x + sin(a) * 1.4, b.z + cos(a) * 1.4);
      var p = sqrt(pow(x - o.x, 2) + pow(z - o.z, 2)) - .25 * sqrt(pow(x - b.x, 2) + pow(z - b.z, 2));
      // Que el otro no estorbe el paso.
      for (final k in todos) {
        if (!identical(k, b) && k.enPie && pow(b.x + sin(a) * .7 - k.x, 2) + pow(b.z + cos(a) * .7 - k.z, 2) < .3) p -= 1;
      }
      if (p > puntos) {
        puntos = p;
        mejor = (cos(a - b.giro), sin(a - b.giro));
      }
    }
    return mejor;
  }

  /// La granada encendida que alcanzaría a [b] si explotara ahora (con [margen] m de más).
  Objeto? amenaza(Boxeador b, [double margen = 0]) => objetos?.lista.where((o) => o.sitio == Sitio.viva && _hastaGranada(b, o) < radioGranada + margen).firstOrNull;

  /// Qué tan lejos tiene [b] la granada [o]: guindado arriba en la malla también cuenta la altura.
  double _hastaGranada(Boxeador b, Objeto o) => casa && !libreCasa(CombateCasa._pecho(b), V3(o.x, o.y + .5, o.z), cerradas: cerradas) ? 99 : sqrt(pow(o.x - b.x, 2) + pow(o.z - b.z, 2) + pow(b.alto - alturaDe(o), 2));

  /// El teléfono de [b] dice que lleva el objeto [id] en la mano: si aquí no se supo (se perdió el
  /// aviso), se le pone. Solo hacia ese lado: soltarlo o lanzarlo siempre llega con su propio aviso.
  void llevaDeRed(Boxeador b, int id) {
    final o = objetos?.por(id);
    if (o == null || identical(b.lleva, o) || o.arma == Arma.botiquin || o.sitio == Sitio.roto || o.sitio == Sitio.vuela || o.sitio == Sitio.viva) return;
    // Recién soltado: ese estado salió antes de soltarlo y llegó tarde.
    if (o.sitio == Sitio.piso && o.t < 1.5) return;
    // Aquí la tiene otro: puede que ese estado sea viejo. Si sigue diciéndolo, ver [corregirLleva].
    if (todos.any((k) => identical(k.lleva, o))) return;
    _ponerEnMano(b, o);
  }

  /// El teléfono de [b] lleva rato diciendo que tiene [id] en la mano (-1: nada), y aquí se cree otra cosa: en
  /// su mano manda él.
  void corregirLleva(Boxeador b, int id) {
    final o = id < 0 ? null : objetos?.por(id), tenia = b.lleva;
    if (objetos == null || (identical(o, tenia) && !identical(o, yo.lleva)) || o?.arma == Arma.botiquin) return;
    if (o != null && identical(yo.lleva, o)) {
      // Los dos creen tenerla: se la queda el de puesto más bajo, y en todos los teléfonos sale igual.
      if (yo.puesto < b.puesto) return;
      yo.lleva = null;
    }
    b.lleva = null;
    // Lo que se creía que llevaba quedó en algún sitio: quien reparte dice dónde.
    if (tenia != null && !identical(tenia, o) && tenia.sitio == Sitio.mano) {
      if (_reparte) {
        final (x, z) = _enSuPiso(b, b.x, b.z, .25);
        _avisa(QueObjeto.suelta, tenia, n: tenia.usos, x: x, z: z, alto: b.alto);
      } else {
        tenia.t = 0;
      }
    }
    if (o != null) _ponerEnMano(b, o);
  }

  void _ponerEnMano(Boxeador b, Objeto o) {
    vuelos.removeWhere((v) => identical(v.o, o));
    for (final k in todos) {
      if (identical(k.lleva, o)) k.lleva = null;
    }
    o
      ..sitio = Sitio.mano
      ..t = 0;
    b
      ..lleva = o
      .._pide = -1;
    if (o.arma case final arma?) b.ultimaArma = arma;
  }

  /// Quien reparte recoge lo que quedó en el limbo porque se perdió un aviso: en la mano de nadie, o volando sin
  /// llegar nunca. Así nada se vuelve imposible de agarrar.
  void _repasar() {
    if (!_reparte || fase != Fase.pelea) return;
    for (final o in objetos?.lista ?? const <Objeto>[]) {
      if (o.sitio == Sitio.mano && o.t > aguantaDiferencia && !todos.any((b) => identical(b.lleva, o))) {
        _avisa(QueObjeto.suelta, o, n: o.usos, x: o.x, z: o.z);
      } else if (o.sitio == Sitio.vuela && o.t > 4 && !vuelos.any((v) => identical(v.o, o))) {
        _rompe(o, o.x, o.z);
      }
    }
  }

  /// Dónde está cada objeto según quien reparte, para que los demás se corrijan: por cada uno que se ve,
  /// [objeto, usos·10 + (0: en el piso; si no, el puesto de quien lo lleva + 1), x·1000, z·1000].
  List<int> tablaObjetos() => [
    for (final o in objetos?.lista ?? const <Objeto>[])
      if (o.sitio == Sitio.piso || o.sitio == Sitio.mano)
        ...[o.id, o.usos * 10 + (o.sitio == Sitio.piso ? 0 : (todos.where((b) => identical(b.lleva, o)).firstOrNull?.puesto ?? -1) + 1), (o.x * 1000).round(), (_zConPiso(o.z, o.y) * 1000).round()],
  ];

  /// Lo que dice quien reparte. Solo se corrige lo que lleva rato distinto: lo demás viene en camino. Lo que
  /// alguien lleva en la mano no se toca aquí: eso lo dice su propio teléfono.
  void leerTabla(List<int> t, double pasaron) {
    final m = objetos;
    if (m == null || fase != Fase.pelea) return;
    final dice = <int, (int, double, double)>{
      for (var i = 0; i + 3 < t.length; i += 4) t[i]: (t[i + 1], t[i + 2] / 1000, t[i + 3] / 1000),
    };
    for (final o in m.lista) {
      final d = dice[o.id], enMano = todos.any((b) => identical(b.lleva, o));
      final bool distinto;
      if (enMano) {
        distinto = false;
      } else if (d == null) {
        // Allá ya no existe (o todavía no sale).
        distinto = o.sitio == Sitio.piso || o.sitio == Sitio.mano || (o.sitio == Sitio.vuela && o.t > 2);
      } else {
        distinto = d.$1 % 10 == 0 && (o.sitio != Sitio.piso || pow(o.x - d.$2, 2) + pow(_zConPiso(o.z, o.y) - d.$3, 2) > .04);
      }
      if (!distinto) {
        o.distinto = 0;
        continue;
      }
      o.distinto += pasaron;
      if (o.distinto < aguantaDiferencia || (o.t < aguantaDiferencia && o.sitio != Sitio.guardado)) continue;
      o
        ..distinto = 0
        ..t = 0;
      vuelos.removeWhere((v) => identical(v.o, o));
      if (d == null) {
        o.sitio = Sitio.roto;
      } else {
        o
          ..sitio = Sitio.piso
          ..usos = d.$1 ~/ 10;
        _poner(o, d.$2, d.$3);
        if (o.x != o.casaX || o.z != o.casaZ) o.nivel = 0;
      }
    }
  }

  /// [quien]: en el piso de quién queda (en La Fábrica hay dos).
  /// [alto]: en La Casa, a qué altura (sin decirlo, la de [quien] o la que tenía).
  void _rompe(Objeto o, double x, double z, {Boxeador? quien, double? alto}) {
    if (alto == null) (x, z) = quien == null ? adentro(x, z) : _enSuPiso(quien, x, z);
    final caben = max(0, armasEnElPiso - objetos!.enPiso.where((k) => !k.caja).length);
    _avisa(QueObjeto.rompe, o, n: min(o.dentro.length, caben), x: x, z: z, alto: alto ?? quien?.alto);
  }

  /// Se le cae el arma, a un lado y hacia atrás. Una caja se rompe a sus pies.
  void _soltar(Boxeador b, {double lejos = .60}) {
    final o = b.lleva;
    if (o == null || !_manda(b)) return;
    if (o.caja) return _rompe(o, b.x + sin(b.giro) * .30, b.z + cos(b.giro) * .30, quien: b);
    final a = b.giro + (alAzar(2) == 0 ? 1.9 : -1.9);
    final (x, z) = _enSuPiso(b, b.x + sin(a) * lejos, b.z + cos(a) * lejos, .25);
    _avisa(QueObjeto.suelta, o, n: o.usos, x: x, z: z, alto: b.alto);
  }

  /// Lo que [b] tiene al alcance de la mano (null: nada). Primero la caja médica, después las armas y
  /// por último las cajas: con una caja al lado, antes no se podía agarrar lo que estaba junto a ella.
  Objeto? alcanzable(Boxeador b) {
    final m = objetos;
    if (m == null) return null;
    Objeto? mejor;
    var d = 9.0;
    int orden(Objeto o) => o.arma == Arma.botiquin ? 0 : (o.caja ? 2 : 1);
    for (final o in m.enPiso) {
      final k = sqrt(pow(o.x - b.x, 2) + pow(o.z - b.z, 2)) / (o.caja ? _alcanceCaja : _alcanceArma);
      // Con algo en la mano, solo la caja médica: esa no se lleva.
      if (b.lleva != null && o.arma != Arma.botiquin) continue;
      if (b.manco && !o.caja && o.arma != Arma.botiquin) continue;
      if (!mismoPiso(b, o)) continue;
      if (k > 1 || o.t <= .35 || m.tapada(o) || !veObjeto(b, o)) continue;
      if (mejor == null || orden(o) < orden(mejor) || (orden(o) == orden(mejor) && k < d)) {
        mejor = o;
        d = k;
      }
    }
    return mejor;
  }

  bool puedeAgarrar(Boxeador b) => objetos != null && peleando && b.puedeActuar && b.golpe == null && !b.conCaja && !b.pidiendo && !sujeto(b) && alcanzable(b) != null;

  /// La caja médica: devuelve [puntosBotiquin] entre la cabeza y el cuerpo, primero a lo más golpeado, y
  /// cierra las cortadas. También cura la lesión.
  void _curar(Boxeador b) {
    lesionar(b, Lesion.ninguna);
    var queda = puntosBotiquin;
    double da(double tiene) {
      final x = min(queda, 100 - tiene);
      queda -= x;
      return x;
    }

    if (b.cabeza <= b.cuerpo) {
      b._curaCabeza += da(b.cabeza);
      b._curaCuerpo += da(b.cuerpo);
    } else {
      b._curaCuerpo += da(b.cuerpo);
      b._curaCabeza += da(b.cabeza);
    }
    b
      ..cerradas = b.heridas
      .._sangra.fillRange(0, 2, 0);
  }

  /// Se agacha a agarrar lo que tenga más cerca.
  bool agarrar(Boxeador b) {
    if (!puedeAgarrar(b)) return false;
    final o = alcanzable(b)!;
    b
      ..accion = Accion.recoge
      ..tAccion = 0
      ..enCola = null
      ..vx = 0
      ..vz = 0
      .._pide = o.id
      .._esperaPide = 1.2;
    if (!_reparte) _avisa(QueObjeto.pide, o);
    return true;
  }

  /// Lanza lo que lleva. Las cadenas no se lanzan: se sueltan.
  bool lanzarObjeto(Boxeador b) {
    final o = b.lleva;
    if (o == null || !peleando || !b.puedeActuar || b.golpe != null || sujeto(b)) return false;
    if (o.arma == Arma.cadenas) {
      _soltar(b, lejos: .45);
      return true;
    }
    return lanzar(b, Golpe.lanza);
  }

  void _recoge(Boxeador b) {
    if (_reparte && b._pide >= 0 && b.tAccion >= _tomaEn) {
      final o = objetos?.por(b._pide);
      b._pide = -1;
      if (o != null && o.sitio == Sitio.piso) _avisa(QueObjeto.toma, o, n: b.puesto);
    }
    if (b.tAccion >= durRecoge) b.accion = Accion.libre;
  }

  /// Un golpe limpio: lo que estuviera agarrando se queda en el piso. Lo que ya lleva en la mano solo se
  /// lo tumba un volado (o una caída, ver [derribar]).
  void _estorba(Boxeador d, Golpe g) {
    if (d.accion == Accion.recoge) {
      d
        ..accion = Accion.libre
        .._pide = -1;
    }
    final o = d.lleva;
    // Las cadenas van amarradas.
    if (o != null && g.volado && o.arma != Arma.cadenas) _soltar(d);
  }

  /// El golpe que sale de verdad según lo que lleve en la mano (null: no puede). El arma va en la
  /// derecha: lo demás se tira con la izquierda.
  Golpe? _conLoQueLleva(Boxeador b, Golpe g) {
    final o = b.lleva;
    if (o != null && o.caja) return g.letal ? null : Golpe.lanza;
    final a = o?.arma;
    // La granada se lanza con cualquier golpe de mano; las patadas (y el Letal, con la otra) salen igual.
    if (a == Arma.granada && !g.patada && !g.letal) return Golpe.lanza;
    if (a == null || a == Arma.cadenas) {
      return switch (g) {
        Golpe.corte || Golpe.batazo => Golpe.jab,
        Golpe.tajo || Golpe.mazazo => Golpe.recto,
        Golpe.lanza => null,
        _ => g,
      };
    }
    return switch (g) {
      Golpe.jab || Golpe.corte || Golpe.batazo => a.dosManos ? Golpe.batazo : Golpe.corte,
      Golpe.recto || Golpe.overhead || Golpe.tajo || Golpe.mazazo => a.dosManos ? Golpe.mazazo : Golpe.tajo,
      Golpe.ganchoDer || Golpe.upper => Golpe.ganchoIzq,
      Golpe.voladoDer => Golpe.voladoIzq,
      Golpe.letalDer => Golpe.letalIzq,
      _ => g,
    };
  }

  /// Con qué le pega [a] si tira [g] (null: con el puño o el pie). Las cadenas no hacen más fuerte un
  /// volado: ya es el golpe más duro.
  Arma? armaDe(Boxeador a, Golpe g) {
    final lleva = a.armaRed ?? a.lleva?.arma;
    if (g.conArma) return lleva ?? a.ultimaArma;
    return lleva == Arma.cadenas && !g.patada && !g.volado && g != Golpe.lanza ? Arma.cadenas : null;
  }

  /// Tocó al otro: al arma le queda un golpe menos.
  void _gastar(Boxeador a, Golpe g) {
    final o = a.lleva;
    if (o == null || o.caja || !_manda(a) || armaDe(a, g) != o.arma) return;
    if (--o.usos <= 0) _rompe(o, a.x + sin(a.giro) * .55, a.z + cos(a.giro) * .55, quien: a);
  }

  /// Lo que lleva sale volando hacia donde está el otro ahora.
  void _despegar(Boxeador a, Boxeador d) {
    final o = a.lleva;
    if (o == null) return;
    a.lleva = null;
    o
      ..sitio = Sitio.vuela
      ..t = 0;
    if (casa) return _despegarEnCasa(a, d, o);
    final x = a.x + sin(a.giro) * .45, z = a.z + cos(a.giro) * .45;
    final lejos = sqrt(pow(d.x - x, 2) + pow(d.z - z, 2));
    vuelos.add(Vuelo(a, o, a.serie, x, z, d.x, d.z, (lejos / _vuelo).clamp(.06, .60), a: d)
      ..alto0 = a.alto
      ..alto1 = d.alto);
  }

  void _volar(double dt) {
    for (final v in [...vuelos]) {
      v.t += dt;
      if (v.t < v.dura) continue;
      vuelos.remove(v);
      _aterriza(v);
    }
  }

  /// Llega: si el otro no se quitó, no la esquivó ni la tapó, le da. De todos modos se rompe.
  void _aterriza(Vuelo<Boxeador> v) {
    final a = v.de, d = v.a ?? _otro(a), mio = identical(a, yo);
    if (v.o.arma == Arma.granada) {
      if (fase == Fase.descanso) {
        v.o.sitio = Sitio.roto;
        return;
      }
      // No hace daño: le rebota al que la recibe, o sigue rodando un poco, y queda encendida.
      final toca = sqrt(pow(d.x - v.x1, 2) + pow(d.z - v.z1, 2)) <= _anchoVuelo && (!casa || (d.alto - v.alto1).abs() < .9);
      final l = max(.01, sqrt(pow(v.x1 - v.x0, 2) + pow(v.z1 - v.z0, 2))), k = (toca ? -.28 : .35) / l;
      final (x, z) = casa ? _hastaDondeQuepa(v.x1, v.z1, v.x1 + (v.x1 - v.x0) * k, v.z1 + (v.z1 - v.z0) * k, v.alto1) : _enSuPiso(d, v.x1 + (v.x1 - v.x0) * k, v.z1 + (v.z1 - v.z0) * k, .1);
      // Quien la lanzó dice dónde quedó; en los otros teléfonos se ve caer ya, y después se corrige.
      _manda(a) ? _avisa(QueObjeto.ceba, v.o, x: x, z: z, alto: v.alto1) : _enciende(v.o, x, _zConPiso(z, v.alto1));
      return;
    }
    final corrido = sqrt(pow(d.x - v.x1, 2) + pow(d.z - v.z1, 2));
    final r = !d.enPie || fase != Fase.pelea || corrido > _anchoVuelo || (casa && (d.alto - v.alto1).abs() > .9)
        ? Resultado.falla
        : d.evita(Golpe.lanza, false) || d.intocable > 0
        ? Resultado.esquivado
        : d.accion == Accion.bloqueo
        ? Resultado.bloqueado
        : Resultado.limpio;
    if (mio && remoto) {
      // Lo decide el otro teléfono: aquí se ve lo que parece.
      _mostrados[v.serie] = r;
      _mostrados.remove(v.serie - 12);
      if (r != Resultado.falla) _mostrar(d, Golpe.lanza, false, r, danoCaja, de: a);
      if (r == Resultado.limpio) _prever(d, v.serie, false, _cuanto(a, d, Golpe.lanza, false, r, 1, lanzado: v.o));
    } else if (!remoto || identical(d, yo)) {
      final dano = _aplicar(a, d, Golpe.lanza, false, r, 1, lanzado: v.o);
      if (r != Resultado.falla) _mostrar(d, Golpe.lanza, false, r, dano, de: a);
      if (remoto) resultadosPorMandar.add((serie: v.serie, golpe: Golpe.lanza, cuerpo: false, resultado: r, dano: dano, de: a.puesto));
    }
    if (_manda(a)) {
      // Si pasó de largo, cae un poco más allá.
      final sigue = r == Resultado.falla || r == Resultado.esquivado ? .45 : 0.0, l = max(.01, sqrt(pow(v.x1 - v.x0, 2) + pow(v.z1 - v.z0, 2)));
      if (casa) {
        final (x, z) = _hastaDondeQuepa(v.x1, v.z1, v.x1 + (v.x1 - v.x0) / l * sigue, v.z1 + (v.z1 - v.z0) / l * sigue, v.alto1);
        return _rompe(v.o, x, z, alto: v.alto1);
      }
      _rompe(v.o, v.x1 + (v.x1 - v.x0) / l * sigue, v.z1 + (v.z1 - v.z0) / l * sigue, quien: d);
    }
  }

  /// Un objeto puede cortar, en la cabeza o en el estómago. En cada sitio sangra una sola a la vez: una
  /// de metal encima de una de madera la empeora.
  void _cortar(Boxeador d, bool cuerpo, Arma con) {
    if (_azar.nextDouble() >= chanceCorte(con)) return;
    final k = cuerpo ? 1 : 0, cada = cadaSangre(con);
    if (d._sangra[k] > 0 && d._cadaSangre[k] <= cada) return;
    d._sangra[k] = duraSangre;
    d._cadaSangre[k] = d._gotea[k] = cada;
    final cual = cuerpo ? heridaVientre : (d.heridas & heridaFrente == 0 ? heridaFrente : heridaOjo);
    // La marca es la misma de los puños, pero esta sangra a su manera.
    if (d.heridas & cual == 0) d.cerradas |= cual;
    d.heridas |= cual;
    sucesos.add(Suceso('herida', aMi: identical(d, yo), numero: cual, quien: d));
  }

  /// Desgasta, pero por sí solo no tumba a nadie.
  void _sangrar(Boxeador b, double dt) {
    for (var k = 0; k < 2; k++) {
      if (b._sangra[k] <= 0) continue;
      b._sangra[k] -= dt;
      b._gotea[k] -= dt;
      if (b._gotea[k] > 1e-6) continue;
      b._gotea[k] += b._cadaSangre[k];
      if (k == 0) {
        if (b.cabeza > 1) b.cabeza = max(1, b.cabeza - puntosSangre);
      } else if (b.cuerpo > 1) {
        b.cuerpo = max(1, b.cuerpo - puntosSangre);
      }
    }
  }

  /// Las cajas no se atraviesan.
  void _rodear(Boxeador b) {
    final m = objetos;
    if (m == null || !b.enPie || (b.alto > .5 && !_conPisos) || b.accion == Accion.muro || b.trepado || CombateFabrica._enCamino(b) || !_manda(b)) return;
    for (final o in m.enPiso) {
      if (!o.caja || o.nivel > 0 || o.t < .3 || !mismoPiso(b, o)) continue;
      final dx = b.x - o.x, dz = b.z - o.z, d = sqrt(dx * dx + dz * dz);
      if (d >= radioCaja) continue;
      // Un poco hacia el centro: que nadie se quede atrapado contra el borde.
      final (cx, cz) = casa ? (0.0, 0.0) : arriba(b) ? (o.x - xPlataforma, o.z - zCadenas) : (o.x, o.z);
      final l = max(.01, sqrt(cx * cx + cz * cz));
      final ax = (d < .01 ? 0 : dx / d) - cx / l * .35, az = (d < .01 ? 0 : dz / d) - cz / l * .35;
      final k = min(radioCaja - d, .05) / max(.01, sqrt(ax * ax + az * az));
      b
        ..x += ax * k
        ..z += az * k;
      _dentro(b);
    }
  }

  /// La campana: quien carga una caja la deja en su sitio, y en cada descanso aparece otra.
  void _campanaObjetos(Fase f, int a) {
    final m = objetos;
    if (m == null) return;
    if (f == Fase.descanso) {
      // La que estaba por explotar se apaga: en la esquina no le hace daño a nadie.
      for (final o in m.lista.where((o) => o.sitio == Sitio.viva)) {
        o.sitio = Sitio.roto;
      }
    }
    for (final b in todos) {
      if (!_manda(b)) continue;
      b._pide = -1;
      if (b.accion == Accion.recoge) b.accion = Accion.libre;
      final o = b.lleva;
      if (f == Fase.descanso && o != null && o.caja) _avisa(QueObjeto.suelta, o, n: usosArma, x: o.casaX, z: o.casaZ, alto: o.casaY);
      if (f == Fase.pelea) {
        // En la esquina les cerraron las heridas: se siguen viendo, pero ya no sangran.
        b.cerradas = b.heridas;
        b._sangra.fillRange(0, 2, 0);
      }
    }
    if (f == Fase.descanso && _reparte && a < asaltos) {
      // Las que hagan falta para volver a tener cajasPorRound; al menos cajasPorDescanso, o una si
      // ya hay muchas: siempre sale alguna nueva (sin pasar de cajasALaVez). Solo donde no haya ya
      // otra: los sitios se repiten.
      final salen = max(m.cajas < cajasPorRound + 2 ? cajasPorDescanso : 1, cajasPorRound - m.cajas).clamp(0, max(0, cajasALaVez - m.cajas));
      var puestas = 0;
      for (final nueva in m.lista.where((o) => o.caja && o.sitio == Sitio.guardado)) {
        if (puestas >= salen) break;
        // Las del piso que ya tapó el agua no salen más.
        if (faltaInundar < 60 && alturaDe(nueva) == 0) continue;
        final ocupado = m.lista.any((k) => k.caja && k.sitio != Sitio.guardado && k.sitio != Sitio.roto && k.casaX == nueva.casaX && k.casaZ == nueva.casaZ && k.nivel == nueva.nivel);
        if (ocupado) continue;
        _avisa(QueObjeto.aparece, nueva);
        puestas++;
      }
    }
  }
}
