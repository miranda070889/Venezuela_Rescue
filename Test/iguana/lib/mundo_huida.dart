part of 'mundo.dart';

/// Mundo 10: la huida del cóndor, del Pico Bolívar a la Laguna Negra. Se corre solo y sin
/// poder frenar: se salta y se agacha para pasar los obstáculos y por los aros. El cóndor vuela
/// un poco más lento que el jugador, así que corriendo limpio se queda atrás; cada tropiezo lo
/// deja acercarse y, si alcanza al jugador, lo ataca. En las guayas del teleférico se baja
/// colgado y se salta de una guaya a la otra.
///
/// Todo va en el "espacio plano" de montana.dart: el piso está en y = 0 y la montaña solo se ve
/// en el dibujo (pintor_huida.dart), que baja cada cosa según [Huida.desnivel].

/// Velocidades: corriendo, después de un tropiezo, colgado de la guaya, y cuánto menos de
/// subida (por el páramo).
const veloHuida = 640.0, veloTropiezo = 230.0, veloGuaya = 800.0, subidaHuida = .88;

/// Segundos que dura el tropiezo (corre más lento) y el salto de una guaya a otra.
const duraTropiezo = .7, duraCambioGuaya = .3;

/// El cóndor: cuánto más lento vuela que el jugador (en la primera parte y en la segunda bajada,
/// donde se acerca más), cuánto más rápido en sus arremetidas y lo que duran, la distancia a la
/// que ataca, hasta dónde se queda atrás y a qué distancia vuelve después de atacar.
const alcanceCondor = 130.0, lejosCondor = 1100.0, visibleCondor = 470.0;
const cierraAcecho = 190.0, cierraAtaque = 430.0, abreCondor = 260.0;

/// Lo que dura la escena del principio (la foto al nido) y cuándo pasa cada cosa.
const duraIntro = 4.2, fotoIntro = 1.7, flashIntro = 2.15, condorSale = 2.4;

/// Un obstáculo del camino: ocupa de [x] a [x] + [w] y, de alto, de [arriba] a [abajo]
/// (los colgantes, como las ramas, no llegan al piso: se pasan agachado).
class Estorbo {
  Estorbo(this.tipo, this.x, this.w, this.arriba, [this.abajo = 0]);
  final String tipo;
  final double x, w, arriba, abajo;
  bool golpeado = false;
  bool get colgante => abajo < 0;
}

class Huida {
  Huida(this.montana, Random rnd) {
    _perfil();
    _repartir(Random(montana.semilla));
  }
  final Montana montana;

  /// Obstáculos y grietas, en orden.
  final estorbos = <Estorbo>[];
  final brechas = <Hueco>[];

  // --- La montaña ----------------------------------------------------------------------------

  static const _paso = 40.0, _desde = -3000.0;
  late final List<double> _alto;

  void _perfil() {
    final n = ((montana.largo + 8000 - _desde) / _paso).ceil();
    // Pendiente de cada punto, con una ondulación larga en los tramos de tierra.
    final crudo = List<double>.generate(n, (k) {
      final x = _desde + k * _paso, t = montana.tramo(x);
      final onda = switch (t) {
        Tramo.nevada || Tramo.bajada || Tramo.pueblo || Tramo.paramo => .07 * sin(x / 1900),
        _ => 0.0,
      };
      return x < 0 ? 0.0 : pendiente(t) + onda;
    });
    // Suavizada, para que no haya quiebres al cambiar de tramo.
    const v = 14;
    final suave = List<double>.generate(n, (k) {
      var s = 0.0;
      for (var j = k - v; j <= k + v; j++) {
        s += crudo[j.clamp(0, n - 1)];
      }
      return s / (2 * v + 1);
    });
    _alto = List<double>.filled(n, 0);
    for (var k = 1; k < n; k++) {
      _alto[k] = _alto[k - 1] + suave[k - 1] * _paso;
    }
  }

  /// Cuánto ha bajado la montaña en [x] (positivo = más abajo). Solo se usa para dibujar.
  double desnivel(double x) {
    final f = (x - _desde) / _paso, k = f.floor().clamp(0, _alto.length - 2);
    final u = (f - k).clamp(0.0, 1.0);
    return _alto[k] + (_alto[k + 1] - _alto[k]) * u;
  }

  /// Inclinación del piso en [x] (positiva = baja).
  double inclinacion(double x) => (desnivel(x + 60) - desnivel(x - 60)) / 120;

  Tramo tramo(double x) => montana.tramo(x);

  /// Donde se agarra la guaya y donde se suelta.
  double get guayaA => montana.fin(Tramo.estacion);
  double get guayaB => montana.fin(Tramo.guayas);
  bool enGuayas(double x) => x >= guayaA && x < guayaB;

  /// Qué tan cerrada está la niebla (0 a 1) y cuánta nieve cae.
  double niebla(double x) => switch (tramo(x)) {
    Tramo.cumbre => .6,
    Tramo.nevada || Tramo.estacion => .8,
    Tramo.guayas => .9,
    Tramo.llegada => .6,
    Tramo.pueblo => .5,
    Tramo.paramo => .4,
    Tramo.bajada => .5,
    Tramo.laguna => .38,
  };
  double nieve(double x) => switch (tramo(x)) {
    Tramo.cumbre || Tramo.nevada || Tramo.estacion => 1,
    Tramo.guayas => .85,
    Tramo.llegada || Tramo.pueblo => .55,
    Tramo.paramo => .7,
    Tramo.bajada => .6,
    Tramo.laguna => .4,
  };

  // --- Lo que pasa ---------------------------------------------------------------------------

  /// Segundos de la escena del principio; cuando llega a [duraIntro], empieza la huida.
  double intro = 0;
  bool get corriendo => intro >= duraIntro;

  /// El destello de la cámara (de 1 a 0).
  double flash = 0;

  /// Segundos que le quedan al tropiezo.
  double tropiezo = 0;

  /// Colgado de la guaya: cuál (0 arriba, 1 abajo), de cuál viene y cuánto lleva el salto
  /// de una a otra (1 = ya llegó).
  bool colgado = false;
  int guaya = 1, guayaAntes = 1;
  double cambio = 1;

  /// Altura del jugador (los pies) colgado ahora.
  double get yColgado {
    final a = yGuaya[guayaAntes] + cuelga, b = yGuaya[guaya] + cuelga, u = cambio.clamp(0.0, 1.0);
    return a + (b - a) * u - sin(u * pi) * 70;
  }

  /// Apunta hacia atrás (al cóndor).
  bool atras = false;

  /// El cóndor: a qué distancia va detrás del jugador, la arremetida en curso y cuánto falta para
  /// la próxima, el ataque (de 1 a 0) y cuánto falta para que pueda atacar otra vez, y el último
  /// golpe que recibió.
  double condorD = lejosCondor, arremete = 0, ataque = 0, esperaAtaque = 0, golpeCondor = 0;

  /// En qué anda el cóndor: 0 acecha (se ve detrás), 1 se aleja (se pierde de vista) y 2 se lanza
  /// a atacar; y los segundos que le quedan a esa etapa.
  int cFase = 0;
  double cT = 9;

  /// Dónde está el cóndor en el espacio plano (lo calcula cada cuadro).
  double condorX = -1e9, condorY = -400;

  /// Se lanzó a la laguna: segundos desde el salto y si ya está bajo el agua.
  double final_ = -1;
  bool sumergido = false;

  /// Aros que se pasó sin cruzar por adentro, el próximo aro y avisos ya dados.
  final fallados = <int>{};
  int aroSig = 0;
  final avisos = <String>{};

  // --- El camino -------------------------------------------------------------------------------

  void _repartir(Random r) {
    final aros = montana.aros;
    bool cercaAro(double a, double b) => aros.any((o) => b > o.$1 - 650 && a < o.$1 + 700);
    for (final t in [Tramo.nevada, Tramo.pueblo, Tramo.paramo, Tramo.bajada, Tramo.laguna]) {
      final a = montana.inicio(t) + 700;
      final b = t == Tramo.laguna ? montana.orilla - 1600 : montana.fin(t) - 600;
      var x = a;
      while (true) {
        x += 500 + r.nextDouble() * 300;
        if (x > b) break;
        final u = r.nextDouble();
        final (String tipo, double w, double arriba, double abajo) = switch (t) {
          Tramo.nevada =>
            u < .34
                ? ('roca', 90, -64, 0)
                : u < .5
                ? ('pena', 140, -92, 0)
                : u < .64
                ? ('tronco', 170, -50, 0)
                : u < .86
                ? ('grieta', 180 + r.nextDouble() * 60, 0, 0)
                : ('cornisa', 190, -180, -92),
          Tramo.pueblo =>
            u < .25
                ? ('carreta', 150, -78, 0)
                : u < .45
                ? ('matera', 70, -64, 0)
                : u < .65
                ? ('banco', 150, -56, 0)
                : u < .82
                ? ('rama', 180, -178, -92)
                : ('cerca', 60, -84, 0),
          Tramo.paramo =>
            u < .35
                ? ('frailejon', 70, -110, 0)
                : u < .55
                ? ('roca', 90, -64, 0)
                : u < .7
                ? ('tronco', 170, -50, 0)
                : u < .85
                ? ('pena', 140, -92, 0)
                : ('rama', 180, -178, -92),
          _ =>
            u < .28
                ? ('roca', 90, -64, 0)
                : u < .48
                ? ('rama', 180, -178, -92)
                : u < .64
                ? ('tronco', 170, -50, 0)
                : u < .8
                ? ('grieta', 170 + r.nextDouble() * 60, 0, 0)
                : ('pena', 140, -92, 0),
        };
        if (cercaAro(x, x + w)) continue;
        if (tipo == 'grieta') {
          brechas.add(Hueco(x, x + w));
        } else {
          estorbos.add(Estorbo(tipo, x, w, arriba, abajo));
        }
        x += w;
      }
    }
  }

  /// El próximo obstáculo (o grieta) que empieza después de [x].
  Estorbo? estorboDesde(double x) => estorbos.where((o) => o.x + o.w > x).firstOrNull;
  Hueco? brechaDesde(double x) => brechas.where((h) => h.b > x).firstOrNull;
  Hueco? brechaEn(double x) => brechas.where((h) => x > h.a && x < h.b).firstOrNull;
}

extension HuidaMundo on Mundo {
  void _crearHuida() {
    final k = huida!, r = Random(k.montana.semilla + 1);
    dir = -1;
    // Mangos: en arco sobre algunos obstáculos y en fila en el piso entre otros.
    for (final (n, o) in k.estorbos.indexed) {
      if (o.colgante) {
        if (n % 3 == 0) {
          for (var j = 0; j < 3; j++) {
            mangos.add(Mango(o.x + 20 + j * 70, -40));
          }
        }
      } else if (n % 3 == 0) {
        for (var j = 0; j < 3; j++) {
          mangos.add(Mango(o.x + o.w / 2 + (j - 1) * 150, j == 1 ? -230 : -175));
        }
      } else if (n % 4 == 1) {
        final sig = n + 1 < k.estorbos.length ? k.estorbos[n + 1].x : o.x + 900;
        final hueco = sig - (o.x + o.w);
        if (hueco > 650 && k.brechas.every((h) => h.b < o.x + o.w || h.a > sig)) {
          for (var j = 0; j < 4; j++) {
            mangos.add(Mango(o.x + o.w + 180 + j * 70, -58));
          }
        }
      }
    }
    for (final h in k.brechas.where((h) => h.a.round() % 2 == 0)) {
      mangos.add(Mango((h.a + h.b) / 2, -200));
    }
    // Colgado: filas de mangos en la guaya que está libre.
    final zamuros = <(double, int)>[];
    var zx = k.guayaA + 1100;
    var ultima = 1;
    while (zx < k.guayaB - 900) {
      // Cambia de guaya casi siempre, y siempre con espacio para saltar a la otra.
      final g = r.nextDouble() < .7 ? 1 - ultima : ultima;
      zamuros.add((zx, g));
      ultima = g;
      zx += 850 + r.nextDouble() * 450;
    }
    for (final (x, g) in zamuros) {
      final i = Iguana(Tipo.zamuro, x, yGuaya[g], poste: g)
        ..estado = 'posado'
        ..vida = 1
        ..dir = -1
        ..t = x % 7;
      iguanas.add(i);
      for (var j = 0; j < 3; j++) {
        mangos.add(Mango(x - 330 + j * 70, yGuaya[1 - g] + cuelga - 70));
      }
    }
    for (final x in k.montana.monos) {
      iguanas.add(Iguana(Tipo.mono, x + 88, -220));
    }
    // Mangos dorados: en lo alto de unos saltos y en la guaya de arriba.
    for (final x in [17500.0, 44400.0, 86000.0, 117500.0]) {
      final colg = k.enGuayas(x);
      mangos.add(Mango(x, colg ? yGuaya[0] + cuelga - 70 : -300, dorado: true));
    }
    mangos.removeWhere((g) => k.brechas.any((h) => g.x > h.a - 40 && g.x < h.b + 40) && g.y > -150);
    mangos.sort((a, b) => a.x.compareTo(b.x));
  }

  // --- Cada cuadro -------------------------------------------------------------------------------

  void _correr(double dt) {
    final k = huida!;
    k.flash = max(0, k.flash - dt * 2.5);
    k.golpeCondor = max(0, k.golpeCondor - dt);
    if (!k.corriendo) return _introHuida(dt);
    if (k.final_ >= 0) return _finalHuida(dt);
    final e = entrada;
    _escudo(dt);
    invul -= dt;
    recarga -= dt;
    k.tropiezo = max(0, k.tropiezo - dt);
    dir = 1;

    // A dónde apunta: hacia adelante, hacia arriba o (con el dedo) hacia atrás, al cóndor.
    var ang = 0.0;
    k.atras = false;
    if (e.angulo != null) {
      final a = e.angulo!;
      k.atras = cos(a) < -.12;
      ang = atan2(sin(a), cos(a).abs());
    } else if (e.arriba && !k.colgado) {
      ang = -pi / 4;
    }

    final subida = k.tramo(x) == Tramo.paramo;
    final nominal = k.colgado ? veloGuaya : veloHuida * (subida ? subidaHuida : 1);
    // Con el super salto avanza más rápido por el aire: llega más lejos.
    final meta = k.tropiezo > 0 ? veloTropiezo : nominal * (superSalto && !suelo && !k.colgado ? fuerzaSuperSalto : 1.0);
    vx += (meta - vx).clamp(-2600 * dt, 1500 * dt);
    fase += vx * dt * .031;
    final xAntes = x;
    k.colgado ? _colgado(dt) : _carrera(dt);
    if (muerto >= 0) return;

    apunta += (ang - apunta) * min(1, dt * 24);
    _disparos(ang, dt);
    _tomarMangos();
    _aros(xAntes);
    _condor(dt, nominal);

    // Las guayas: se agarra al llegar al borde de la estación y se suelta en la de abajo.
    if (!k.colgado && xAntes < k.guayaA && x >= k.guayaA) {
      k
        ..colgado = true
        ..guaya = 1
        ..guayaAntes = 1
        ..cambio = 1;
      y = k.yColgado;
      vy = 0;
      suelo = false;
      agachado = false;
      sonar('soltar');
      _avisar('¡A la guaya! Arriba y abajo para saltar de una a otra');
    }
    if (k.colgado && x >= k.guayaB) {
      k.colgado = false;
      y = -40;
      vy = 0;
      sonar('salto');
    }
    if (x >= k.montana.orilla - 150 && k.final_ < 0) {
      // ¡A la laguna!
      k.final_ = 0;
      vy = -980;
      vx = 560;
      suelo = false;
      agachado = false;
      _rafaga = 0;
      sonar('salto');
    }
  }

  /// Corriendo por la montaña: salta, se agacha y tropieza.
  void _carrera(double dt) {
    final k = huida!, e = entrada;
    final colg = k.estorbos.where((o) => o.colgante && o.x - x < 260 && o.x + o.w > x - 30).firstOrNull;
    if (colg != null && k.avisos.add('agacha')) _avisar('¡Agáchate para pasar por debajo!');
    agachado = suelo && e.abajo;
    agache += ((agachado ? 1 : 0) - agache) * min(1, dt * 20);

    final pulso = e.saltoPulsado || (e.salto && !_saltoAntes);
    e.saltoPulsado = false;
    _coyote = suelo ? .12 : _coyote - dt;
    _buffer = pulso ? .18 : _buffer - dt;
    _saltoT += dt;
    if (_buffer > 0 && _coyote > 0) {
      vy = -1000 * (superSalto ? fuerzaSuperSalto : 1.0);
      _saltoT = 0;
      _cortar = false;
      _buffer = _coyote = 0;
      suelo = false;
      agachado = false;
      sonar('salto');
      _chispas(x, y, 5, 0x88f0f4ff, 90);
    }
    if (!e.salto && _saltoAntes && !e.saltoLargo) _cortar = true;
    if (vy >= 0 || e.saltoLargo) _cortar = false;
    if (_cortar && _saltoT >= .17) {
      _cortar = false;
      final corte = -560 * (superSalto ? fuerzaSuperSalto : 1.0);
      if (vy < corte) vy = corte;
    }
    _saltoAntes = e.salto;
    final g = vy.abs() < 130 && e.salto ? 1500 : (vy > 0 ? 2600 : 2250);
    vy = min(vy + g * dt, 1200);
    x += vx * dt;
    y += vy * dt;

    // El piso, salvo en las grietas: el que cae adentro tropieza y sale del otro lado.
    final h = k.brechaEn(x);
    if (h == null && y >= 0) {
      if (!suelo && vy > 300) _chispas(x, 0, 6, 0xaaf0f4ff, 120);
      y = 0;
      vy = 0;
      suelo = true;
    } else if (h != null && y >= -2) {
      suelo = false;
      if (y > 110) {
        _tropezar();
        _chispas(h.b, -10, 16, 0xeef0f4ff, 260);
        x = h.b + 40;
        y = 0;
        vy = 0;
        suelo = true;
      }
    }
    final prox = h == null ? k.brechaDesde(x) : null;
    if (prox != null && prox.a - x < 320 && k.avisos.add('grieta')) _avisar('¡Una grieta! Salta');

    // Los obstáculos: tropieza una sola vez con cada uno.
    for (final o in k.estorbos) {
      if (o.x > x + 40) break;
      if (o.golpeado || o.x + o.w < x - 40) continue;
      final borde = o.colgante ? 0 : 22;
      if (x > o.x - borde && x < o.x + o.w + borde && y > o.arriba + 4 && y - alto < o.abajo) {
        o.golpeado = true;
        _chispas(x + 30, y - 40, 12, o.tipo == 'roca' || o.tipo == 'pena' || o.tipo == 'cornisa' ? 0xffd8dce4 : 0xffb08a5a, 220);
        sonar('golpe');
        _tropezar();
        if (!o.colgante && muerto < 0) vy = min(vy, -320);
      }
    }
  }

  /// Colgado de la guaya: arriba y abajo (o el salto) cambian de guaya.
  void _colgado(double dt) {
    final k = huida!, e = entrada;
    final pulso = e.saltoPulsado || (e.salto && !_saltoAntes);
    e.saltoPulsado = false;
    _saltoAntes = e.salto;
    final arriba = e.arriba && !_arribaAntes, abajo = e.abajo && !_abajoAntes;
    _arribaAntes = e.arriba;
    _abajoAntes = e.abajo;
    if (k.cambio >= 1) {
      final nueva = (arriba || (pulso && k.guaya == 1)) ? 0 : (abajo || (pulso && k.guaya == 0)) ? 1 : k.guaya;
      if (nueva != k.guaya) {
        k
          ..guayaAntes = k.guaya
          ..guaya = nueva
          ..cambio = 0;
        sonar('salto');
      }
    }
    k.cambio = min(1, k.cambio + dt / duraCambioGuaya);
    agachado = false;
    agache = 0;
    suelo = false;
    x += vx * dt;
    y = k.yColgado;
    vy = 0;
    // Un zamuro posado en la misma guaya: choca con él (a mitad del salto ya está en la otra).
    final mia = k.cambio < .5 ? k.guayaAntes : k.guaya;
    for (final i in iguanas) {
      if (i.tipo != Tipo.zamuro || i.estado != 'posado' || !i.viva || i.poste != mia) continue;
      if ((i.x - x).abs() < 55) {
        i
          ..vida = 0
          ..caida = 0
          ..vy = -380
          ..vx = 260;
        _chispas(i.x, i.y - 30, 14, 0xff2a2a30, 220);
        sonar('graznido');
        _tropezar();
      } else if (i.x - x > 0 && i.x - x < 520 && k.avisos.add('zamuro')) {
        _avisar('¡Un zamuro en la guaya! Salta a la otra');
      }
    }
  }

  /// Un tropiezo: quita un corazón, frena un momento y el cóndor se acerca.
  void _tropezar([double cuanto = 1]) {
    _danar(cuanto);
    huida!.tropiezo = duraTropiezo;
  }

  /// Los aros: al cruzar uno se ve si pasó por adentro. Cuenta como punto de control igual.
  void _aros(double xAntes) {
    final k = huida!, aros = k.montana.aros;
    while (k.aroSig < aros.length && aros[k.aroSig].$1 <= x) {
      final n = k.aroSig++;
      final (ax, alto) = aros[n];
      if (ax < xAntes) continue;
      final centro = y - this.alto / 2;
      if ((centro - altoAro[alto]).abs() < radioAro && !postes[n].listo) {
        _cumplir(postes[n]);
      } else {
        k.fallados.add(n);
        puntoX = ax;
        puntoY = 0;
        sonar('roto');
        _avisar(alto == 0 ? '¡Se te pasó el aro! Pásalo corriendo' : alto == 1 ? '¡Se te pasó el aro! Salta para cruzarlo' : '¡Se te pasó! Ese aro va con un salto largo');
      }
    }
  }

  /// El cóndor: acecha detrás (se ve a medias), se aleja y se pierde de vista, y de pronto se
  /// lanza a atacar; cada tropiezo del jugador lo deja acercarse. Cuando alcanza al jugador lo
  /// ataca (un corazón) y se retira.
  void _condor(double dt, double nominal) {
    final k = huida!;
    final segunda = k.tramo(x) == Tramo.bajada || k.tramo(x) == Tramo.laguna;
    k.cT -= dt;
    if (k.cT <= 0) {
      switch (k.cFase) {
        case 0:
          k.cFase = 1;
          k.cT = 3.5 + rnd.nextDouble() * 1.5;
        case 1:
          if (k.colgado || k.enGuayas(x + 1500)) {
            // En las guayas el cóndor solo acecha: ahí no hay aros que devuelvan corazones.
            k.cFase = 0;
            k.cT = 3;
            break;
          }
          k.cFase = 2;
          k.cT = 3.4;
          sonar('aguila');
          _avisar('¡Cuidado, el cóndor se lanza!');
        default:
          k.cFase = 0;
          k.cT = (segunda ? 8.5 : 12.5) + rnd.nextDouble() * 2.5; // Un ataque cada ~20 s (~16 s en la segunda bajada).
      }
    }
    k.arremete = k.cFase == 2 ? 1 : 0;
    k.ataque = max(0, k.ataque - dt * 1.6);
    k.esperaAtaque = max(0, k.esperaAtaque - dt);
    final meta = switch (k.cFase) { 0 => visibleCondor + sin(tiempo * 1.3) * 70, 1 => lejosCondor, _ => 40.0 };
    final dd = meta - k.condorD;
    final tope = k.cFase == 2 ? cierraAtaque : cierraAcecho;
    // Si el jugador tropieza (va más lento de lo normal) el cóndor gana terreno.
    k.condorD = (k.condorD + dd.clamp(-tope * dt, abreCondor * dt) + (vx - nominal) * dt).clamp(0.0, lejosCondor);
    if (k.condorD < alcanceCondor && k.esperaAtaque <= 0 && invul <= 0 && muerto < 0) {
      k.ataque = 1;
      k.esperaAtaque = 2.5;
      sonar('aguila');
      _avisar('¡El cóndor te alcanzó!');
      _danar(1);
      k.tropiezo = 0; // Sigue corriendo por donde iba: el ataque no lo frena.
      k.cFase = 0; // Se retira un poco y sigue acechando, a la vista.
      k.cT = (segunda ? 8 : 12) + rnd.nextDouble() * 2.5;
    }
    _ubicarCondor();
    // Un disparo le pega: no se le puede vencer, pero retrocede.
    for (final p in proyectiles) {
      if (p.muerto || p.poder == null || p.ajeno) continue;
      if ((p.x - k.condorX).abs() < 190 && (p.y - k.condorY).abs() < 100) {
        p.muerto = true;
        k.condorD = min(lejosCondor, k.condorD + 120);
        k.golpeCondor = .3;
        _chispas(p.x, p.y, 10, 0xfffff3b0);
        sonar('golpe');
      }
    }
  }

  /// Dónde se ve el cóndor: detrás y arriba del jugador; al atacar, baja en picada.
  void _ubicarCondor() {
    final k = huida!;
    final bajo = k.colgado ? k.yColgado - 330 : -330.0;
    final u = k.ataque;
    // Más cerca, más abajo: al lanzarse baja casi hasta el jugador.
    final cerca = ((visibleCondor - k.condorD) / (visibleCondor - 60)).clamp(0.0, 1.0);
    k.condorX = x - k.condorD - 60 + u * 40;
    k.condorY = bajo + sin(tiempo * 2.1) * 34 + (y - 80 - bajo) * max(cerca * .85, sin(u * pi));
  }

  // --- El principio y el final ---------------------------------------------------------------------

  /// La foto al nido: camina hacia él, saca la cámara, destello, y sale el cóndor furioso.
  void _introHuida(double dt) {
    final k = huida!, antes = k.intro;
    k.intro += dt;
    invul = 1;
    dir = -1;
    final nido = k.montana.nido;
    if (k.intro < fotoIntro && x > nido + 150) {
      vx = -170;
      x = max(nido + 150, x + vx * dt);
      fase += 170 * dt * .031;
    } else {
      vx = 0;
    }
    if (antes < flashIntro && k.intro >= flashIntro) {
      k.flash = 1;
      sonar('luz');
      _avisar('¡Click!');
    }
    if (antes < condorSale && k.intro >= condorSale) {
      sonar('aguila');
      temblor = .6;
      _avisar('¡El gran cóndor está furioso! ¡Corre montaña abajo!');
      avisoT = 3.5;
    }
    // El cóndor sale de detrás del nido y se eleva.
    final u = ((k.intro - condorSale) / (duraIntro - condorSale)).clamp(0.0, 1.0);
    k.condorX = nido - 60 + u * 60;
    k.condorY = 260 - u * 640 + sin(tiempo * 2.1) * 20 * u;
    if (k.intro >= duraIntro) {
      dir = 1;
      vx = veloHuida * .5;
      k.condorD = x - k.condorX;
      invul = 0;
    }
  }

  /// Se lanza a la laguna y se hunde; el cóndor lo pierde de vista y se va entre las nubes.
  void _finalHuida(double dt) {
    final k = huida!;
    k.final_ += dt;
    dir = 1;
    if (!k.sumergido) {
      vy = min(vy + 2000 * dt, 1300);
      x += vx * dt;
      y += vy * dt;
      fase += dt * 6;
      if (x > k.montana.orilla && y >= 0) {
        k.sumergido = true;
        y = 40;
        vx = vy = 0;
        sonar('zambullida');
        for (var j = 0; j < 4; j++) {
          _chispas(x, -4, 14, 0xddd8f0ff, 420);
        }
        gano = true;
        _avisar(nivel.exito);
        avisoT = 4;
      }
    } else if (rnd.nextDouble() < .15) {
      particulas.add(Particula(x + (rnd.nextDouble() - .5) * 60, -2, 0, -60, .5, 0xccd8f4ff, 4));
    }
    // El cóndor llega hasta la orilla, da vueltas buscando y se va volando hacia las nubes.
    final t = gano ? ganoT : 0.0;
    final ox = k.montana.orilla;
    if (t < 2.8) {
      k.condorX += ((ox + 200) - k.condorX) * min(1, dt * 1.8);
      k.condorY += ((-300 + sin(tiempo * 3) * 30) - k.condorY) * min(1, dt * 2);
    } else {
      k.condorX += 260 * dt;
      k.condorY -= 330 * dt * min(1, (t - 2.8) * 1.5);
    }
  }

  void _revivirHuida() {
    final k = huida!;
    if (k.final_ >= 0) return;
    x = max(puntoX, nivel.inicio.$1);
    y = 0;
    vy = 0;
    vx = veloHuida * .6;
    dir = 1;
    suelo = true;
    k
      ..colgado = false
      ..tropiezo = 0
      ..condorD = lejosCondor
      ..arremete = 0
      ..ataque = 0
      ..esperaAtaque = 3
      ..cFase = 1
      ..cT = 3;
    // Lo que queda por delante se vuelve a poner.
    for (final o in k.estorbos) {
      if (o.x > x) o.golpeado = false;
    }
    k.aroSig = k.montana.aros.indexWhere((a) => a.$1 > x);
    if (k.aroSig < 0) k.aroSig = k.montana.aros.length;
  }
}
