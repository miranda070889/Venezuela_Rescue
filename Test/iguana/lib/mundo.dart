import 'dart:math';

import 'niveles.dart';
import 'poderes.dart';

export 'niveles.dart';
export 'poderes.dart';

/// Reglas del juego, sin nada gráfico. Suelo en y = 0; hacia arriba es negativo.
const vidaJefe = 60, vidaFuria = 28;

/// Altura del jugador de pie y agachado.
const altoDePie = 108.0, altoAgachado = 70.0;

/// Escudo: segundos que cubre y segundos que tarda en volver a estar listo.
const duraEscudo = 3.0, esperaEscudo = 7.0;

/// Escalones de luz de la jefa: segundos que aguantan y segundos que tardan en volver.
const duraEscalon = 2.0, vuelveEscalon = 5.0;

/// Mundo inundado: nivel mínimo del agua, cuánto sube por segundo, con cuánta se pierde,
/// cuánto baja al abrir un desagüe y cuánto sube el mínimo con cada uno (el agua siempre gana terreno).
const aguaMin = 22.0, aguaSube = 3.2, aguaMax = 240.0, aguaBaja = 95.0, aguaPiso = 8.0;

/// Profundidad a la que el jugador se ahoga, y nivel del agua en la pelea con el bagre.
const hondo = 58.0, aguaJefe = 118.0;

/// Cada cuántos mangos se gana una vida, con cuántas se empieza y hasta cuántas se llega.
const mangosPorVida = 20, vidasInicio = 3, maxVidas = 5;

/// XP al completar un mundo: por terminarlo, por cada objetivo, por cumplirlos todos
/// y por cada segundo que sobre de Nivel.tiempoMeta.
const xpMundo = 100, xpObjetivo = 20, xpTodos = 100, xpSegundo = 1;

class Entrada {
  bool izq = false, der = false, salto = false, luz = false;
  bool arriba = false, abajo = false, escudo = false;

  /// Dirección exacta de la linterna (dedo o ratón); null = la deciden las flechas.
  double? angulo;
}

enum Tipo { piso, cable, arbol, planea, jefe, sardina }

enum TipoProy { luz, chispa, piedra, rodante, roca, lanzada, onda, gota, ola }

class Poste {
  Poste(this.x);
  final double x;
  double progreso = 0, luz = 0;
  bool listo = false;
}

/// Grieta que abre la jefa al pisotear: primero avisa, luego se abre y al rato se cierra.
class Grieta {
  Grieta(this.x);
  static const aviso = 1.1, dura = 2.6, ancho = 116.0;
  final double x;
  double t = 0;
  double get a => x - ancho / 2;
  double get b => x + ancho / 2;
  bool get abierta => t >= aviso && t < aviso + dura;
}

class Mango {
  Mango(this.x, this.y, {this.dorado = false});
  final double x, y;
  final bool dorado;
  bool tomado = false;
}

class Iguana {
  Iguana(this.tipo, this.x, this.y, {this.poste = -1})
    : x0 = x,
      vida = tipo == Tipo.jefe ? vidaJefe : tipo == Tipo.sardina ? 1 : 2;
  final Tipo tipo;
  final double x0;
  final int poste;
  double x, y, vx = 0, vy = 0, t = 0, reloj = 1.2, golpe = 0, boca = 0;
  int dir = -1, vida;
  bool bajo = false, alta = false, segunda = false;
  String ultimo = '';

  /// Segundos desde que fue derrotada (para la caída); negativo = viva.
  double caida = -1;
  String estado = 'espera';
  bool get viva => caida < 0;
  double altoJefe = 200;
  double get largo => tipo == Tipo.jefe ? 330 : tipo == Tipo.sardina ? 76 : 120;
  double get alto => tipo == Tipo.jefe ? altoJefe : tipo == Tipo.sardina ? 30 : 62;
}

class Proyectil {
  Proyectil(this.tipo, this.x, this.y, this.vx, this.vy, {this.espera = 0, this.poder});
  TipoProy tipo;

  /// El poder que lo lanzó; null si es de los enemigos.
  final Poder? poder;

  /// Segundos de aviso antes de caer.
  double espera;

  /// Devuelta con el escudo: ahora golpea a las iguanas.
  bool mia = false;
  double x, y, vx, vy, t = 0;
  bool muerto = false;
  double get radio => switch (tipo) {
    TipoProy.luz => 16,
    TipoProy.chispa => 12,
    TipoProy.piedra => 22,
    TipoProy.rodante => 34,
    TipoProy.roca => 46,
    TipoProy.lanzada => 30,
    TipoProy.onda => 20,
    TipoProy.gota => 14,
    TipoProy.ola => 30,
  };
}

class Particula {
  Particula(this.x, this.y, this.vx, this.vy, this.vida, this.color, this.r)
    : total = vida;
  double x, y, vx, vy, vida;
  final double total, r;
  final int color;
}

class Mundo {
  /// [mejoras]: lo comprado con los bombillos. [mangosPrevios]: los acumulados antes de entrar
  /// (solo se muestran: no cuentan para ganar vidas).
  Mundo({this.mejoras = const {}, this.nivel = nivel1, Poder? poder, this.mangosPrevios = 0}) : poder = poder ?? poderes.first {
    corazones = maxCorazones;
    x = puntoX = sueloX = nivel.inicio.$1;
    y = puntoY = nivel.inicio.$2;
    if (inundado) agua = aguaMin;
    _crear();
    if (inundado) {
      _avisar('¡Abre los desagües antes de que se inunde!');
      avisoT = 4.5;
    }
  }
  final Nivel nivel;
  final Set<String> mejoras;
  final Poder poder;
  final int mangosPrevios;
  double get maxCorazones => mejoras.contains('corazon') ? 4 : 3;
  double get _duraEscudo => duraEscudo + (mejoras.contains('escudo') ? 1 : 0);
  final rnd = Random(4);
  final entrada = Entrada();
  late final postes = [for (final x in nivel.postes) Poste(x)];
  List<Hueco> get huecos => nivel.huecos;
  List<Plataforma> get plataformas => nivel.plataformas;
  List<Escalon> get escalones => nivel.escalones;
  List<double> get arboles => nivel.arboles;
  List<double> get apamates => nivel.apamates;
  List<double> get datileras => nivel.datileras;
  double get inicioJefe => nivel.inicioJefe;
  double get finArena => nivel.finArena;

  /// Por escalón: -1 = listo; si no, segundos desde que el jugador lo pisó.
  late final escalonT = [for (final _ in escalones) -1.0];
  bool hayEscalon(int k) => enJefe && escalonT[k] < duraEscalon;

  final grietas = <Grieta>[];
  Grieta? grietaEn(double x) => grietas.where((g) => g.abierta && x > g.a && x < g.b).firstOrNull;

  // Inundación (mundo 2).
  bool get inundado => nivel.inundado;

  /// Altura del agua sobre la calle, y lo que falta por bajar tras abrir un desagüe.
  double agua = 0, _drena = 0;
  bool inundada = false;

  /// Con cada desagüe abierto el agua ya no baja tanto como antes.
  double get pisoAgua => aguaMin + listos * aguaPiso;

  /// Segundos que faltan para que la ciudad se inunde por completo.
  double get cuenta => max(0, (aguaMax - agua) / aguaSube);
  double yDe(Plataforma p) => p.flota ? -agua - 10 : p.y;
  Plataforma? _sobre;
  final _nuevas = <Iguana>[];

  final mangos = <Mango>[];
  final iguanas = <Iguana>[];
  final proyectiles = <Proyectil>[];
  final particulas = <Particula>[];

  // Héroe
  double x = 200, y = 0, vx = 0, vy = 0;
  int dir = 1, vidas = vidasInicio, cuentaMangos = 0;
  double corazones = 3;

  /// Postes reparados a mano y bombillos ganados en esta partida.
  int reparados = 0, bombillos = 0;
  bool suelo = true, enJefe = false;
  bool agachado = false;

  /// Segundos de escudo que quedan y segundos para poder usarlo otra vez.
  double escudoT = 0, escudoEspera = 0, agache = 0;
  bool get escudo => escudoT > 0;

  /// 1 = listo o recién activado, 0 = acaba de gastarse.
  double get cargaEscudo => escudo ? escudoT / _duraEscudo : 1 - escudoEspera / esperaEscudo;

  /// Sonidos pendientes: el juego los reproduce y vacía la lista.
  final sonidos = <String>[];
  double get alto => agachado ? altoAgachado : altoDePie;
  double invul = 0, recarga = 0, tiempo = 0, fase = 0, apunta = 0;
  double muerto = -1, temblor = 0, fogonazo = 0;
  double _coyote = 0, _buffer = 0, _bloqT = 0;
  final _avisado = <String>{};
  bool _saltoAntes = false;
  double puntoX = 200, puntoY = 0, sueloX = 200;
  String aviso = '';
  double avisoT = 0;
  bool perdio = false, gano = false;
  double ganoT = 0;

  /// Puntos de experiencia ganados: más objetivos y menos tiempo, más XP.
  int get xpTiempo => gano ? max(0, nivel.tiempoMeta - tiempo).floor() * xpSegundo : 0;
  int get xpObjetivos => gano ? reparados * xpObjetivo + (reparados == postes.length ? xpTodos : 0) : 0;
  int get xp => gano ? xpMundo + xpObjetivos + xpTiempo : 0;

  /// Suma una vida si no se ha llegado al tope.
  bool _sumarVida() {
    if (vidas >= maxVidas) return false;
    vidas++;
    return true;
  }

  // Ráfaga en curso: disparos que faltan y segundos para el próximo.
  int _rafaga = 0;
  double _rafagaT = 0;

  int get listos => postes.where((p) => p.listo).length;
  Iguana? get jefe => iguanas.where((i) => i.tipo == Tipo.jefe).firstOrNull;

  void _crear() {
    // Mangos sueltos: unos a mano, otros altos, otros colgando de los árboles.
    // Con la ciudad inundada van todos altos, para que el agua no los tape.
    final alturas = inundado
        ? const [-190.0, -255.0, -215.0, -285.0, -200.0, -240.0]
        : const [-58.0, -205.0, -110.0, -255.0, -70.0, -160.0, -235.0, -95.0];
    var k = 0;
    for (var mx = 350.0; mx < inicioJefe - 150; mx += 150 + rnd.nextDouble() * 210) {
      var my = alturas[k++ % alturas.length] + (rnd.nextDouble() - .5) * 30;
      if (huecos.any((h) => mx > h.a - 30 && mx < h.b + 30)) my = min(my, -140);
      for (final p in plataformas) {
        // Nunca dentro de un obstáculo ni de una tarima.
        if (mx > p.x - 45 && mx < p.x + p.w + 45) my = min(my, p.y - 70 - rnd.nextDouble() * 60);
      }
      mangos.add(Mango(mx, my));
    }
    for (final (i, x) in arboles.indexed) {
      mangos.add(Mango(x + (i.isEven ? -95 : 110), -225));
    }
    for (final p in nivel.dorados) {
      mangos.add(Mango(p.$1, p.$2, dorado: true));
    }
    void ig(Tipo t, double x, [double y = 0, int poste = -1]) =>
        iguanas.add(Iguana(t, x, y, poste: poste));
    if (nivel.guayas) {
      for (var k = 0; k < postes.length; k++) {
        final p = postes[k].x;
        ig(Tipo.cable, p + 200, alturaCable(p + 200), k);
        if (nivel.dobles.contains(k)) ig(Tipo.cable, p - 260, alturaCable(p - 260), k);
      }
    }
    for (final x in nivel.enPiso) {
      ig(Tipo.piso, x);
    }
    for (final x in nivel.enArbol) {
      ig(Tipo.arbol, x + 10, -232);
    }
    for (final x in nivel.planeadoras) {
      ig(Tipo.planea, x, -240);
    }
    for (final x in nivel.sardinas) {
      // De dos en dos, separadas y a destiempo.
      ig(Tipo.sardina, x - 130, -agua + 34);
      ig(Tipo.sardina, x + 130, -agua + 34);
      iguanas.last.reloj += 1;
    }
    ig(Tipo.jefe, finArena - 350);
    jefe!.vida = nivel.vidaJefe;
    if (inundado) {
      jefe!
        ..altoJefe = 130
        ..y = -aguaJefe + 60;
    }
  }

  /// Altura de la guaya (cuelga entre poste y poste).
  double alturaCable(double x) {
    final ps = [-640.0, ...nivel.postes, nivel.postes.last + 1400, nivel.postes.last + 2800];
    for (var i = 0; i < ps.length - 1; i++) {
      if (x <= ps[i + 1]) {
        final u = (x - ps[i]) / (ps[i + 1] - ps[i]);
        return -395 + 4 * u * (1 - u) * 70;
      }
    }
    return -395;
  }

  double luzEn(double wx) {
    if (inundado) return 1; // En el mundo 2 no hay apagón.
    var l = 0.0;
    for (final p in postes) {
      final d = (wx - p.x).abs();
      l = max(l, p.luz * (1 - ((d - 560) / 300).clamp(0.0, 1.0)));
    }
    return gano ? max(l, (ganoT / 2).clamp(0.0, 1.0)) : l;
  }

  Hueco? huecoEn(double x) {
    for (final h in huecos) {
      if (x > h.a && x < h.b) return h;
    }
    return null;
  }

  void sonar(String s) => sonidos.length < 30 ? sonidos.add(s) : null;

  void _avisar(String s) {
    aviso = s;
    avisoT = 2.6;
  }

  void _chispas(double px, double py, int n, int color, [double f = 260]) {
    for (var i = 0; i < n; i++) {
      final a = rnd.nextDouble() * 2 * pi, v = f * (.3 + rnd.nextDouble());
      particulas.add(Particula(px, py, cos(a) * v, sin(a) * v - 60, .3 + rnd.nextDouble() * .5, color, 2 + rnd.nextDouble() * 3));
    }
  }

  void actualizar(double dtReal) {
    // Pasos cortos para que nada atraviese nada si baja el rendimiento.
    var queda = min(dtReal, .1);
    while (queda > 0) {
      final dt = min(queda, 1 / 60);
      _paso(dt);
      queda -= dt;
    }
  }

  void _paso(double dt) {
    if (perdio) return;
    if (gano) {
      ganoT += dt;
    } else {
      tiempo += dt;
    }
    avisoT -= dt;
    temblor = max(0, temblor - dt);
    fogonazo = max(0, fogonazo - dt);
    for (var g = 0; g < escalonT.length; g++) {
      if (escalonT[g] < 0) continue;
      escalonT[g] += dt;
      if (escalonT[g] > duraEscalon + vuelveEscalon) escalonT[g] = -1;
    }
    for (final g in grietas) {
      g.t += dt;
    }
    grietas.removeWhere((g) => g.t > Grieta.aviso + Grieta.dura);
    if (inundado) _marea(dt);
    for (final p in postes) {
      if (p.listo) p.luz = min(1, p.luz + dt * .9);
    }
    for (final p in particulas) {
      p
        ..vida -= dt
        ..vy += 500 * dt
        ..x += p.vx * dt
        ..y += p.vy * dt;
    }
    particulas.removeWhere((p) => p.vida <= 0);
    if (muerto >= 0) {
      muerto += dt;
      vy += 1800 * dt;
      y += vy * dt;
      if (muerto > 1.5) _revivir();
    } else {
      _heroe(dt);
    }
    for (final i in iguanas) {
      _iguana(i, dt);
    }
    iguanas.addAll(_nuevas);
    _nuevas.clear();
    iguanas.removeWhere((i) => i.tipo != Tipo.jefe && i.caida > 1.6);
    _proyectiles(dt);
  }

  /// ¿Hay una barrera colgante justo encima?
  Plataforma? _barraEncima() {
    for (final p in plataformas) {
      if (p.tipo == 'barra' && x > p.x - 18 && x < p.x + p.w + 18 && y > barraArriba + 6) return p;
    }
    return null;
  }

  void _escudo(double dt) {
    _bloqT -= dt;
    if (escudo) {
      escudoT = max(0, escudoT - dt);
      if (!escudo) {
        escudoEspera = esperaEscudo;
        sonar('roto');
      }
    } else {
      escudoEspera = max(0, escudoEspera - dt);
      if (entrada.escudo && escudoEspera <= 0) {
        escudoT = _duraEscudo;
        sonar('escudo');
      }
    }
    // Se activa con un toque: no hace falta dejarlo presionado.
    entrada.escudo = false;
  }

  /// 0 = no cubre, 1 = bloqueado, 2 = devuelto (activado justo a tiempo).
  int _bloquea() {
    if (!escudo) return 0;
    if (_bloqT <= 0) {
      _bloqT = .4;
      sonar('bloqueo');
      _chispas(x, y - 60, 14, 0xff9fe4ff, 300);
    }
    return _duraEscudo - escudoT < .22 ? 2 : 1;
  }

  void _heroe(double dt) {
    final e = entrada;
    final quiere = (e.der ? 1 : 0) - (e.izq ? 1 : 0);
    _escudo(dt);
    if (quiere != 0) dir = quiere;
    var ang = 0.0; // 0 = al frente, negativo = hacia arriba.
    if (e.angulo != null) {
      final a = e.angulo!;
      if (cos(a).abs() > .12) dir = cos(a) < 0 ? -1 : 1;
      ang = atan2(sin(a), cos(a).abs());
    } else if (e.arriba) {
      ang = quiere != 0 ? -pi / 4 : -pi / 2;
    } else if (e.abajo && !suelo) {
      ang = quiere != 0 ? pi / 4 : pi / 2;
    } else if (e.abajo && y < -30) {
      ang = pi / 5;
    }

    final encima = _barraEncima();
    agachado = encima != null || (suelo && e.abajo);
    agache += ((agachado ? 1 : 0) - agache) * min(1, dt * 18);
    // Con el agua por las rodillas se camina más lento.
    final vado = inundado && y + agua > 14 ? .72 : 1.0;
    final meta = quiere * (agachado ? 180.0 : 345.0) * vado;
    final ac = (suelo ? 3600 : 2800) * dt;
    vx += (meta - vx).clamp(-ac, ac);
    fase += vx.abs() * dt * .031;

    _coyote = suelo ? .13 : _coyote - dt;
    _buffer = e.salto && !_saltoAntes ? .17 : _buffer - dt;
    if (_buffer > 0 && _coyote > 0 && encima == null) {
      final via = plataformas.any((p) => !p.solida && p.tipo != 'tabla' && y == yDe(p) && x > p.x - 16 && x < p.x + p.w + 16);
      if (e.abajo && suelo && via) {
        // Abajo + salto: bajarse de la tarima.
        y += 8;
        vy = 80;
      } else {
        vy = -960;
        sonar('salto');
        _chispas(x, y, 5, 0x66cfc4b0, 90);
      }
      _buffer = _coyote = 0;
    }
    // Soltar el botón corta el salto.
    if (!e.salto && _saltoAntes && vy < -400) vy = -400;
    _saltoAntes = e.salto;

    // Flota un poquito arriba y cae más rápido: da más control.
    final g = vy.abs() < 130 && e.salto ? 1500 : (vy > 0 ? 2600 : 2250);
    vy = min(vy + g * dt, 1100);
    // Lo que flota sube y baja con el agua, y el jugador con ello.
    if (suelo && (_sobre?.flota ?? false)) y = yDe(_sobre!);
    final yAntes = y;
    x += vx * dt;
    x = x.clamp(enJefe ? inicioJefe - 60 : 40, finArena);
    // Cajas y barreras: chocan de lado.
    for (final p in plataformas) {
      final barra = p.tipo == 'barra';
      if (!p.solida && !barra) continue;
      final abajo = barra ? barraAbajo : p.y + 62;
      if (x > p.x - 18 && x < p.x + p.w + 18 && y > p.y + 6 && y - (barra ? alto : 100) < abajo) {
        x = x < p.x + p.w / 2 ? p.x - 18 : p.x + p.w + 18;
        vx = 0;
      }
    }
    y += vy * dt;
    if (encima != null && y - altoAgachado < barraAbajo) {
      y = barraAbajo + altoAgachado;
      vy = max(0, vy);
    }
    suelo = false;
    _sobre = null;
    for (final p in plataformas) {
      final py = yDe(p);
      if (vy >= 0 && x > p.x - 16 && x < p.x + p.w + 16 && yAntes <= py + 1 && y >= py) {
        y = py;
        vy = 0;
        suelo = true;
        _sobre = p;
      }
    }
    for (final (k, p) in escalones.indexed) {
      if (hayEscalon(k) && vy >= 0 && x > p.x - 16 && x < p.x + p.w + 16 && yAntes <= p.y + 1 && y >= p.y) {
        y = p.y;
        vy = 0;
        suelo = true;
        // A los dos segundos de pisarlo se desvanece: no sirve para quedarse.
        if (escalonT[k] < 0) escalonT[k] = 0;
      }
    }
    if (huecoEn(x) == null && grietaEn(x) == null && y >= 0 && yAntes <= 24) {
      y = 0;
      vy = 0;
      suelo = true;
      sueloX = x;
    } else if (y > 24) {
      // Dentro del hueco: no atraviesa las paredes.
      for (final h in huecos) {
        if (x > h.a - 40 && x < h.b + 40) x = x.clamp(h.a + 18, h.b - 18);
      }
      for (final g in grietas) {
        if (g.abierta && x > g.a - 40 && x < g.b + 40) x = x.clamp(g.a + 18, g.b - 18);
      }
    }
    if (inundado && !gano) {
      if (yAntes + agua <= 0 && y + agua > 0 && vy > 250) {
        _salpicar(x, 8);
        sonar('agua');
      }
      // Con el agua más arriba de la cintura, se ahoga.
      if (y + agua > hondo) {
        _salpicar(x, 26);
        sonar('agua');
        _morir();
        return;
      }
    }
    if (y > 330) {
      _morir();
      return;
    }

    invul -= dt;
    recarga -= dt;
    apunta += (ang - apunta) * min(1, dt * 24);
    if (e.luz && recarga <= 0) {
      recarga = poder.espera * (mejoras.contains('rayo') ? .73 : 1);
      _rafaga = poder.rafaga;
      _rafagaT = 0;
    }
    if (_rafaga > 0 && (_rafagaT -= dt) <= 0) {
      _rafaga--;
      _rafagaT = .09;
      _disparar(ang);
    }
    for (final p in plataformas) {
      if (p.tipo == 'barra' && (p.x - x).abs() < 190 && _avisado.add('barra')) _avisar('¡Agáchate para pasar!');
    }

    for (final m in mangos) {
      if (m.tomado) continue;
      final iman = mejoras.contains('iman') ? 55 : 0;
      if ((m.x - x).abs() > 42 + iman || m.y > y + 10 + iman || m.y < y - alto - 22 - iman) continue;
      m.tomado = true;
      sonar(m.dorado ? 'vida' : 'mango');
      _chispas(m.x, m.y, 8, 0xffffc93c);
      if (m.dorado) {
        _avisar(_sumarVida() ? '¡Mango dorado! +1 vida' : '¡Ya tienes $maxVidas vidas!');
      } else if (++cuentaMangos % mangosPorVida == 0 && _sumarVida()) {
        sonar('vida');
        _avisar('¡$mangosPorVida mangos! +1 vida');
      }
    }
    for (var k = 0; k < postes.length; k++) {
      final p = postes[k];
      if (p.listo || (p.x - x).abs() > 70) continue;
      if (inundado && (y - yValvula).abs() > 3) continue; // Hay que subirse a la tarima.
      if (iguanas.any((i) => i.poste == k && i.viva)) {
        if (avisoT < 0) _avisar('¡Primero espanta a la iguana de la guaya!');
      } else if (suelo) {
        p.progreso += dt;
        if (rnd.nextDouble() < .3) _chispas(p.x, -90, 2, 0xff8fe3ff, 160);
        if (p.progreso >= 1) {
          p.listo = true;
          puntoX = p.x;
          puntoY = inundado ? yValvula : 0;
          sonar('poste');
          if (inundado) {
            _drena += aguaBaja;
            sonar('desague');
          }
          corazones = maxCorazones;
          reparados++;
          final todos = listos == postes.length;
          bombillos += todos ? 5 : 1; // El último trae 4 de premio.
          temblor = .15;
          _chispas(p.x, -330, 40, 0xffffe08a, 420);
          _avisar(
            inundado
                ? (todos ? '¡Todos los desagües abiertos! +5 bombillos' : '¡Desagüe abierto! +1 bombillo')
                : (todos ? '¡Todo encendido! +5 bombillos' : '¡Volvió la luz! +1 bombillo'),
          );
        }
      }
    }
    if (!enJefe && x > inicioJefe) {
      enJefe = true;
      puntoX = inicioJefe + nivel.puntoJefe.$1;
      puntoY = nivel.puntoJefe.$2;
      temblor = .8;
      sonar('ruge');
      _avisar('¡${nivel.jefe}!');
    }
  }

  /// Un disparo del poder: una o más líneas paralelas hacia donde se apunta.
  void _disparar(double ang) {
    fogonazo = .1;
    sonar(const ['luz', 'fuego', 'chorro', 'tierra'][poder.elemento.index]);
    final ux = dir * cos(ang), uy = sin(ang), v = poder.velocidad;
    final mano = y - (agachado ? 44 : 72);
    for (var k = 0; k < poder.lineas; k++) {
      final lado = (k - (poder.lineas - 1) / 2) * 44;
      proyectiles.add(Proyectil(TipoProy.luz, x + ux * 46 - uy * lado, mano + uy * 46 + ux * lado, ux * v, uy * v, poder: poder));
    }
  }

  void _danar([double cuanto = 1]) {
    if (invul > 0 || muerto >= 0 || gano || _bloquea() > 0) return;
    sonar('dano');
    corazones -= cuanto;
    invul = 1.4;
    temblor = .25;
    if (corazones <= 0) {
      corazones = 0;
      _morir();
    } else {
      vy = -420;
      vx = -dir * 300;
    }
  }

  void _morir() {
    if (muerto >= 0 || gano) return;
    muerto = 0;
    _rafaga = 0;
    escudoT = 0;
    agachado = false;
    sonar('muerte');
    vy = -720;
    vx = 0;
    vidas--;
    temblor = .3;
  }

  void _revivir() {
    muerto = -1;
    if (vidas <= 0) {
      perdio = true;
      return;
    }
    x = puntoX;
    y = puntoY;
    vy = vx = 0;
    if (inundado && !enJefe) {
      // Al revivir el agua da un respiro.
      agua = max(pisoAgua, min(agua - 60, 120));
      _drena = 0;
    }
    corazones = maxCorazones;
    invul = 2;
    escudoEspera = 0;
    grietas.clear();
    escalonT.fillRange(0, escalonT.length, -1);
    proyectiles.clear();
    final j = jefe;
    if (enJefe && j != null) {
      j
        ..x = finArena - 350
        ..y = 0
        ..vx = 0
        ..vy = 0
        ..estado = 'espera'
        ..reloj = 1.5;
    }
  }

  void _iguana(Iguana i, double dt) {
    i.t += dt;
    i.golpe -= dt;
    if (!i.viva) {
      i.caida += dt;
      if (i.tipo != Tipo.jefe) {
        i.vy += 1500 * dt;
        i.y += i.vy * dt;
        i.x += i.vx * dt;
      } else if (inundado) {
        // El bagre queda flotando panza arriba.
        i.y += (-agua + 96 - i.y).clamp(-300 * dt, 300 * dt);
      } else {
        i.y = min(0, i.y + 900 * dt);
      }
      return;
    }
    final dx = x - i.x, cerca = dx.abs();
    if (cerca > 1500) return;
    i.reloj -= dt;
    final activo = muerto < 0 && !gano;
    switch (i.tipo) {
      case Tipo.piso:
        _piso(i, dt, dx);
      case Tipo.cable:
        i.dir = i.x > postes[i.poste].x ? -1 : 1;
        i.boca = .5 + .5 * sin(i.t * 9);
        if (rnd.nextDouble() < .12) _chispas(i.x + i.dir * 62, i.y - 14, 2, 0xffa8ecff, 170);
        if (activo && i.reloj <= 0 && cerca < 560) {
          i.reloj = 3.1;
          sonar('chispa');
          _lanzar(TipoProy.chispa, i.x + i.dir * 60, i.y - 20, 250);
        }
      case Tipo.arbol:
        i.dir = dx > 0 ? 1 : -1;
        i.boca = i.reloj < .4 ? 1 : 0;
        if (activo && i.reloj <= 0 && cerca < 600 && cerca > 60) {
          i.reloj = 2.7;
          // Tiro en parábola hacia donde está el jugador.
          const t = 1.15, g = 1100.0;
          final destino = -40 - (i.y - 40);
          proyectiles.add(Proyectil(TipoProy.piedra, i.x, i.y - 40, dx / t, destino / t - g * t / 2));
        }
      case Tipo.planea:
        i.dir = dx > 0 ? 1 : -1;
        if (i.bajo) {
          _piso(i, dt, dx);
        } else if (i.estado == 'vuela') {
          i.y += 170 * dt;
          i.x += i.dir * 210 * dt;
          if (i.y >= 0) {
            i.y = 0;
            i.bajo = true;
          }
        } else if (activo && cerca < 430) {
          i.estado = 'vuela';
        }
      case Tipo.sardina:
        _sardina(i, dt, dx, activo);
      case Tipo.jefe:
        if (enJefe) inundado ? _bagre(i, dt, dx, activo) : _jefe(i, dt, dx, activo);
    }
    if (!activo) return;
    // Los peces solo hacen daño cuando saltan fuera del agua.
    if (i.tipo == Tipo.sardina && i.estado != 'salta') return;
    if (i.tipo == Tipo.jefe && inundado && i.estado != 'aire') return;
    if ((i.x - x).abs() < i.largo * .40 + 12 && y > i.y - i.alto && y - alto < i.y) {
      _danar(i.tipo == Tipo.sardina ? maxCorazones / 2 : 1);
    }
  }

  void _piso(Iguana i, double dt, double dx) {
    final embiste = dx.abs() < 330 && y > -90;
    if (embiste) {
      i.dir = dx > 0 ? 1 : -1;
    } else if ((i.x - i.x0).abs() > 150 && (i.x - i.x0) * i.dir > 0) {
      i.dir = -i.dir;
    }
    final nx = i.x + i.dir * (embiste ? 165 : 75) * dt;
    final choca = plataformas.any((p) => p.solida && nx + i.dir * 60 > p.x && nx + i.dir * 60 < p.x + p.w);
    if (choca || huecoEn(nx + i.dir * 70) != null) {
      if (!embiste) i.dir = -i.dir;
    } else {
      i.x = nx;
    }
    i.boca = embiste ? .5 + .5 * sin(i.t * 10) : 0;
  }

  void _lanzar(TipoProy t, double px, double py, double v) {
    final a = atan2(y - 60 - py, x - px);
    proyectiles.add(Proyectil(t, px, py, cos(a) * v, sin(a) * v));
  }

  /// La Iguanota: cada ataque se anuncia y tiene su forma de esquivarlo.
  ///   roca    -> sombra roja en el piso: moverse
  ///   lanza   -> piedra alta: agacharse; piedra baja: saltar
  ///   salto   -> correr por debajo y saltar la onda
  ///   pisoteo -> se abren grietas: apartarse antes o saltarlas
  ///   embiste -> subir a los escalones y saltarla, o cubrirse; si choca queda mareada (doble daño)
  void _jefe(Iguana i, double dt, double dx, bool activo) {
    final furia = i.vida < vidaFuria;
    final frente = i.x + i.dir * 150;
    i.boca = 0;
    switch (i.estado) {
      case 'espera':
        i.dir = dx > 0 ? 1 : -1;
        i.x += i.dir * 55 * dt;
        if (i.reloj <= 0 && activo) {
          // Si el jugador se queda arriba de los escalones, usa ataques que llegan hasta allá.
          final op = y < -150 ? ['roca', 'salto', 'escupe'] : ['roca', 'lanza', 'salto', 'embiste', 'escupe', 'rueda', 'pisoteo'];
          op.remove(i.ultimo);
          i.ultimo = i.estado = op[rnd.nextInt(op.length)];
          i.alta = rnd.nextBool();
          i.segunda = false;
          i.reloj = i.estado == 'embiste' ? .8 : .85;
          if (i.estado != 'lanza') sonar('ruge');
        }
      case 'roca':
        i.boca = 1;
        temblor = max(temblor, .1);
        if (i.reloj <= 0) {
          // Una roca grande donde está el jugador; con furia, otra a un lado.
          proyectiles.add(Proyectil(TipoProy.roca, x, -780, 0, 0, espera: .5));
          if (furia) proyectiles.add(Proyectil(TipoProy.roca, x + (rnd.nextBool() ? 320 : -320), -780, 0, 0, espera: 1.0));
          _descansa(i, 2.0);
        }
      case 'pisoteo':
        i.boca = .6;
        if (i.reloj <= 0) {
          temblor = .5;
          sonar('piedra');
          _chispas(frente - i.dir * 40, -8, 24, 0xff9a8f80);
          double dentro(double v) => v.clamp(inicioJefe + 120, finArena - 100);
          grietas.add(Grieta(dentro(x)));
          if (furia) grietas.add(Grieta(dentro(x + (x < (inicioJefe + finArena) / 2 ? 290 : -290))));
          _descansa(i, 1.9);
        }
      case 'lanza':
        i.boca = 1;
        i.dir = dx > 0 ? 1 : -1;
        if (i.reloj <= 0) {
          sonar('lanza');
          proyectiles.add(Proyectil(TipoProy.lanzada, frente, i.alta ? -118 : -30, i.dir * 430, 0));
          if (furia && !i.segunda) {
            i.segunda = true;
            i.alta = !i.alta;
            i.reloj = .95;
          } else {
            _descansa(i, 1.4);
          }
        }
      case 'escupe':
        i.boca = 1;
        if (i.reloj <= 0) {
          sonar('chispa');
          for (var k = -1; k <= 1; k++) {
            final a = atan2(y - 60 - (i.y - 170), x - i.x) + k * .24;
            proyectiles.add(Proyectil(TipoProy.chispa, frente, i.y - 170, cos(a) * 340, sin(a) * 340));
          }
          _descansa(i, 1.4);
        }
      case 'rueda':
        i.boca = i.reloj < .5 ? 1 : 0;
        if (i.reloj <= 0) {
          sonar('lanza');
          proyectiles.add(Proyectil(TipoProy.rodante, i.x + i.dir * 170, -34, i.dir * 300, 0));
          _descansa(i, 1.6);
        }
      case 'salto':
        // Se agacha para avisar.
        i.dir = dx > 0 ? 1 : -1;
        if (i.reloj <= 0) {
          i.estado = 'aire';
          i.vy = -1100;
          i.vx = (x.clamp(inicioJefe + 150, finArena - 150) - i.x).clamp(-650.0, 650.0);
        }
      case 'aire':
        i.boca = 1;
        i.vy += 2100 * dt;
        i.x += i.vx * dt;
        i.y += i.vy * dt;
        if (i.y >= 0) {
          i.y = i.vy = i.vx = 0;
          temblor = .45;
          sonar('piedra');
          for (final s in [-1, 1]) {
            proyectiles.add(Proyectil(TipoProy.onda, i.x + s * 130, -16, s * 360, 0));
          }
          _descansa(i, 1.5);
        }
      case 'embiste':
        // Primero avisa (se agacha) y después sale corriendo.
        if (i.reloj > 0) {
          i.dir = dx > 0 ? 1 : -1;
          i.boca = .6;
        } else {
          i.boca = 1;
          i.x += i.dir * (furia ? 560 : 470) * dt;
          if (i.x < inicioJefe + 130 || i.x > finArena - 130) {
            i.x = i.x.clamp(inicioJefe + 130, finArena - 130);
            temblor = .4;
            sonar('piedra');
            i.estado = 'mareada';
            i.reloj = 1.9;
          }
        }
      case 'mareada':
        if (i.reloj <= 0) _descansa(i, 1);
    }
    i.x = i.x.clamp(inicioJefe + 120, finArena - 120);
  }

  void _salpicar(double px, int n) => _chispas(px, -agua, n, 0xffc8ecff, 230);

  void _burbuja(double px) =>
      particulas.add(Particula(px + (rnd.nextDouble() - .5) * 120, -agua + 4, 0, -150, .35, 0xccd8f4ff, 3 + rnd.nextDouble() * 3));

  /// El agua sube sin parar; cada desagüe la baja, pero cada vez menos.
  void _marea(double dt) {
    if (gano) {
      agua = max(aguaMin, agua - 45 * dt);
      return;
    }
    if (enJefe) {
      agua += (aguaJefe - agua).clamp(-40 * dt, 14 * dt);
      _drena = 0;
      return;
    }
    if (muerto < 0) agua += aguaSube * dt;
    if (_drena > 0 && agua > pisoAgua) {
      final d = min(_drena, 60 * dt);
      _drena -= d;
      agua -= d;
    } else {
      _drena = 0;
    }
    if (cuenta < 30 && _avisado.add('cuenta$listos')) _avisar('¡Apúrate! Abre el próximo desagüe');
    if (agua >= aguaMax) {
      perdio = inundada = true;
      sonar('muerte');
    }
  }

  /// Sardina: nada a ras del agua y salta hacia el jugador. Solo hace daño en el aire.
  void _sardina(Iguana i, double dt, double dx, bool activo) {
    final nado = -agua + 34;
    switch (i.estado) {
      case 'salta':
        i.vy += 1300 * dt;
        i.x += i.vx * dt;
        i.y += i.vy * dt;
        if (i.vy > 0 && i.y >= nado) {
          i.y = nado;
          i.estado = 'espera';
          i.reloj = 2.2 + rnd.nextDouble() * 1.6;
          _salpicar(i.x, 8);
          sonar('agua');
          if (i.bajo) i.caida = 5; // Las que llama el bagre se van.
        }
      case 'avisa':
        // Burbujea un momento antes de saltar.
        i.dir = dx > 0 ? 1 : -1;
        i.y = nado;
        if (i.reloj <= 0) {
          const t = .55, g = 1300.0;
          i.vx = (dx / t).clamp(-430.0, 430.0);
          final sube = (y - 55 - i.y).clamp(-330.0, -90.0);
          i.vy = sube / t - g * t / 2;
          i.estado = 'salta';
          _salpicar(i.x, 8);
          sonar('agua');
        }
      default:
        if ((i.x - i.x0).abs() > 160 && (i.x - i.x0) * i.dir > 0) i.dir = -i.dir;
        i.x += i.dir * 70 * dt;
        i.y = nado;
        if (activo && i.reloj <= 0 && dx.abs() < 430) {
          i.estado = 'avisa';
          i.reloj = .6;
        }
    }
  }

  /// El Bagre: nada medio sumergido y cada ataque se anuncia.
  ///   salto    -> burbujas donde va a salir: apartarse
  ///   escupe   -> saca la cabeza y lanza tres chorros: saltar o cubrirse
  ///   ola      -> coletazo que manda una ola: saltarla
  ///   cardumen -> llama sardinas que saltan
  void _bagre(Iguana i, double dt, double dx, bool activo) {
    final furia = i.vida < nivel.vidaFuria;
    final nado = -agua + 60;
    void hacia(double meta, double v) => i.y += (meta - i.y).clamp(-v * dt, v * dt);
    i.boca = 0;
    switch (i.estado) {
      case 'espera':
        i.dir = dx > 0 ? 1 : -1;
        if (dx.abs() > 240) i.x += i.dir * 80 * dt;
        hacia(nado, 260);
        if (i.reloj <= 0 && activo) {
          final op = ['salto', 'escupe', 'ola', 'cardumen']..remove(i.ultimo);
          i.ultimo = i.estado = op[rnd.nextInt(op.length)];
          i.segunda = false;
          i.reloj = i.estado == 'salto' ? 1.3 : .9;
          sonar('ruge');
        }
      case 'salto':
        // Se hunde, persigue por debajo y deja de moverse un instante antes de salir.
        hacia(min(40, nado + 150), 500);
        if (i.reloj > .6) i.x += (x - i.x).clamp(-380 * dt, 380 * dt);
        if (rnd.nextDouble() < .6) _burbuja(i.x);
        if (i.reloj <= 0) {
          i.estado = 'aire';
          i.vy = -1250;
          temblor = .2;
          sonar('agua');
          _salpicar(i.x, 30);
        }
      case 'aire':
        i.boca = 1;
        i.vy += 2100 * dt;
        i.y += i.vy * dt;
        if (i.vy > 0 && i.y >= nado) {
          i.y = nado;
          temblor = .4;
          sonar('piedra');
          _salpicar(i.x, 40);
          if (furia) {
            // Al caer levanta olas a los dos lados.
            for (final s in [-1, 1]) {
              proyectiles.add(Proyectil(TipoProy.ola, i.x + s * 150, -agua, s * 300, 0));
            }
          }
          _descansa(i, 1.5);
        }
      case 'escupe':
        i.dir = dx > 0 ? 1 : -1;
        i.boca = 1;
        hacia(nado - 90, 300);
        if (i.reloj <= 0) {
          sonar('lanza');
          final bx = i.x + i.dir * 140, by = i.y - 70;
          for (var k = -1; k <= 1; k++) {
            final a = atan2(y - 60 - by, x - bx) + k * .22;
            proyectiles.add(Proyectil(TipoProy.gota, bx, by, cos(a) * 380, sin(a) * 380));
          }
          if (furia && !i.segunda) {
            i.segunda = true;
            i.reloj = .7;
          } else {
            _descansa(i, 1.4);
          }
        }
      case 'ola':
        i.dir = dx > 0 ? 1 : -1;
        i.boca = .5;
        hacia(nado - 30, 200);
        if (i.reloj <= 0) {
          sonar('lanza');
          _salpicar(i.x + i.dir * 150, 20);
          proyectiles.add(Proyectil(TipoProy.ola, i.x + i.dir * 150, -agua, i.dir * (furia ? 400.0 : 330.0), 0));
          _descansa(i, 1.6);
        }
      case 'cardumen':
        i.boca = 1;
        hacia(nado - 40, 200);
        if (i.reloj <= 0) {
          for (var k = 0; k < (furia ? 3 : 2); k++) {
            _nuevas.add(
              Iguana(Tipo.sardina, (x + (k - 1) * 260).clamp(inicioJefe + 40, finArena - 40), -agua + 34)
                ..bajo = true
                ..estado = 'avisa'
                ..reloj = .6 + k * .45,
            );
          }
          _descansa(i, 1.8);
        }
    }
    i.x = i.x.clamp(inicioJefe + 150, finArena - 150);
  }

  void _descansa(Iguana i, double s) {
    i.estado = 'espera';
    i.reloj = i.vida < nivel.vidaFuria ? s * .8 : s;
  }

  bool _alcanza(Proyectil p, Iguana i) =>
      i.viva && (i.tipo != Tipo.jefe || enJefe) && (p.x - i.x).abs() < i.largo * .5 + 14 && p.y > i.y - i.alto - 16 && p.y < i.y + 16;

  void _proyectiles(double dt) {
    for (final p in proyectiles.toList()) {
      p.t += dt;
      if (p.espera > 0) {
        p.espera -= dt;
        continue;
      }
      if (p.tipo == TipoProy.piedra) p.vy += 1100 * dt;
      if (p.tipo == TipoProy.roca) p.vy += 1500 * dt;
      if (p.tipo == TipoProy.ola) p.y = -agua;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      if (p.t > (p.poder == null ? 7 : p.poder!.alcance / p.poder!.velocidad)) {
        p.muerto = true;
        // Se apaga donde termina su alcance.
        if (p.poder != null) _chispas(p.x, p.y, 7, const [0xffffd850, 0xffff8030, 0xff70c8ff, 0xffb08858][p.poder!.elemento.index], 130);
      }
      if (p.tipo == TipoProy.luz || p.mia) {
        for (final i in iguanas) {
          if (!_alcanza(p, i)) continue;
          p.muerto = true;
          _golpear(i, p.vx, p.mia ? 4 : p.poder?.fuerza ?? 1);
          break;
        }
        continue;
      }
      final cae = p.tipo == TipoProy.piedra || p.tipo == TipoProy.roca;
      if (cae && p.y > -p.radio - agua && huecoEn(p.x) == null) {
        p.muerto = true;
        _chispas(p.x, -8 - agua, p.tipo == TipoProy.roca ? 26 : 10, inundado ? 0xffc8ecff : 0xff9a8f80);
        if (p.tipo == TipoProy.roca) {
          temblor = max(temblor, .25);
          sonar('piedra');
        }
      }
      if (p.tipo == TipoProy.chispa && p.y > 0) p.muerto = true;
      if (p.tipo == TipoProy.gota && p.y > -agua) p.muerto = true;
      final rasante = p.tipo == TipoProy.rodante || p.tipo == TipoProy.lanzada || p.tipo == TipoProy.onda || p.tipo == TipoProy.ola;
      if (rasante && (p.x < inicioJefe - 120 || p.x > finArena + 120)) p.muerto = true;
      // La ola es alta: alcanza a quien no la salte.
      final toca = p.tipo == TipoProy.ola
          ? (p.x - x).abs() < 34 && y > -agua - 92
          : (p.x - x).abs() < p.radio + 15 && p.y > y - alto - p.radio && p.y < y + p.radio * .5;
      if (!toca || muerto >= 0 || invul > 0 || gano) continue;
      final b = _bloquea();
      if (b == 2 && p.tipo != TipoProy.onda && p.tipo != TipoProy.rodante && p.tipo != TipoProy.roca && p.tipo != TipoProy.ola) {
        p
          ..mia = true
          ..tipo = p.tipo == TipoProy.piedra ? TipoProy.lanzada : p.tipo
          ..vx = -p.vx * 1.5
          ..vy = -p.vy.abs() * .3
          ..t = 0;
        _avisar('¡Devuelta!');
        continue;
      }
      p.muerto = true;
      if (b > 0) continue;
      // Una piedra quita media vida (dos matan); lo demás, un corazón.
      const piedras = [TipoProy.piedra, TipoProy.roca, TipoProy.rodante];
      _danar(piedras.contains(p.tipo) ? maxCorazones / 2 : 1);
    }
    proyectiles.removeWhere((p) => p.muerto);
  }

  void _golpear(Iguana i, double vxLuz, [int fuerza = 1]) {
    if (!i.viva) return;
    i.vida -= i.tipo == Tipo.jefe && i.estado == 'mareada' ? 2 * fuerza : fuerza;
    sonar('golpe');
    i.golpe = .16;
    _chispas(i.x, i.y - i.alto * .6, 8, 0xfffff3b0);
    if (i.vida > 0) return;
    i.caida = 0;
    sonar(i.tipo == Tipo.jefe ? 'victoria' : 'iguana');
    if (i.tipo == Tipo.jefe) {
      gano = true;
      temblor = 1;
      proyectiles.clear();
      for (final p in postes) {
        p.listo = true;
      }
      _chispas(i.x, -120, 80, 0xffffe08a, 600);
    } else {
      i.vy = -520;
      i.vx = vxLuz.sign * 140;
    }
  }
}
