/// El manejo, los choques y el daño. Física de arcade a 60 pasos por segundo, sin nada del dibujo.
///
/// Los choques entre autos: cada teléfono empuja solo a SU auto hasta que ya no toca a los demás (tal como los ve), y le
/// cambia la velocidad según el golpe. Como los dos teléfonos hacen lo mismo, no hay que avisarse nada y nunca se
/// atraviesan en ninguna pantalla, aunque la red esté lenta.
library;

import 'dart:math';

import 'pista.dart';
import 'reglas.dart';

class Mandos {
  double giro = 0;
  bool acelera = false, frena = false, mano = false, turbo = false;
}

/// Las partes que se dañan.
enum Parte { frente, atras, izquierda, derecha }

/// Lo que acaba de pasar, para los efectos y el sonido.
enum Suceso { golpe, roce, vidrio, agua, lodo, cae, suelto, repuesto, turbo }

class Auto {
  Auto(this.id, this.pista);
  final int id;
  final Pista pista;
  double x = 0, y = 0, z = 0, rumbo = 0, vx = 0, vy = 0, vz = 0;

  /// Dónde va del camino.
  double s = 0, d = 0;

  /// El volante de verdad (sigue al mando poco a poco), y cómo se mueve la carrocería.
  double volante = 0, cabeceo = 0, ladeo = 0, sube = 0, vSube = 0, ruedas = 0, suciedad = 0;
  double ax = 0, ay = 0;
  bool enAire = false, frenando = false, acelerando = false;
  Superficie sup = Superficie.tierra;

  /// De 0 a 3 en cada parte: siempre se ve lo mismo con el mismo grado.
  final dano = [0, 0, 0, 0];
  double fantasma = 0, _quieto = 0;

  /// Lo que queda del turbo, y lo que falta para poder usarlo otra vez.
  double turbo = 0, recarga = 0;

  /// Hasta dónde llegó por el camino (para no poder devolverse ni saltarse tramos).
  double avance = 0;

  double get rapidez => sqrt(vx * vx + vz * vz);
  double get haciaAdelante => vx * sin(rumbo) - vz * cos(rumbo);
  double get deLado => vx * cos(rumbo) + vz * sin(rumbo);
  double get derrape => rapidez < 4 ? 0 : (deLado.abs() / 7).clamp(0.0, 1.0);
  double get topeVelocidad => velocidadMaxima * (dano[0] >= 3 ? 1 - castigoFrente : 1);

  final sucesos = <(Suceso, double)>[];

  void ponerEn(double ss, double dd) {
    s = ss;
    d = dd;
    final (px, py, pz) = pista.lugar(s, d);
    x = px;
    y = py;
    z = pz;
    rumbo = pista.en(pista.rumbo, s);
    vx = vy = vz = volante = cabeceo = ladeo = sube = vSube = _quieto = 0;
    enAire = false;
  }

  /// Un auto nuevo, en su carril de la salida: los cuatro lado a lado, en la misma raya.
  void aLaParrilla(int carril) {
    dano.fillRange(0, 4, 0);
    suciedad = 0;
    fantasma = turbo = recarga = 0;
    ponerEn(Pista.salida, (carril - 1.5) * 2.8);
    avance = s;
  }

  /// Vuelve al centro del camino.
  void reponer() {
    ponerEn(avance.clamp(Pista.salida, pista.largo - 10), 0);
    fantasma = 1.8;
    sucesos.add((Suceso.repuesto, 1));
  }

  void golpe(double fuerza, double nx, double nz, {bool auto = false}) {
    // [n] apunta desde lo golpeado hacia el auto.
    final f = -(nx * sin(rumbo) - nz * cos(rumbo)), l = -(nx * cos(rumbo) + nz * sin(rumbo));
    final p = f.abs() > .55 ? (f > 0 ? Parte.frente : Parte.atras) : (l > 0 ? Parte.derecha : Parte.izquierda);
    if (fuerza < 1.2) {
      sucesos.add((Suceso.roce, fuerza));
      return;
    }
    sucesos.add((Suceso.golpe, fuerza));
    var g = 0;
    for (final u in gradosDeGolpe) {
      if (fuerza >= u) g++;
    }
    if (g == 0) return;
    // Un golpe fuerte da su grado de una vez; varios medianos se van sumando de uno en uno, sin pasar del 2.
    final antes = dano[p.index];
    dano[p.index] = max(antes, g > antes ? g : (fuerza > gradosDeGolpe[1] ? min(3, antes + 1) : antes));
    if (dano[p.index] > antes && dano[p.index] >= 2) sucesos.add((Suceso.vidrio, fuerza));
  }

  void paso(Mandos m, {bool suelto = true}) {
    const dt = pasoFisica;
    fantasma = max(0, fantasma - dt);
    final quiere = suelto ? m.giro : 0.0;
    // Entra rápido pero no de golpe, y al soltar se endereza enseguida.
    volante += (quiere - volante) * min(1, dt * (quiere == 0 ? 13 : quiere.sign != volante.sign ? 22 : 16));
    if (suelto && m.turbo && turbo <= 0 && recarga <= 0) {
      turbo = turboDura;
      recarga = turboDura + turboEspera;
      sucesos.add((Suceso.turbo, 1));
    }
    turbo = max(0, turbo - dt);
    recarga = max(0, recarga - dt);
    final antes = sup;
    _ubicar(s);
    sup = pista.superficie(s, d);
    if (sup != antes && !enAire && rapidez > 6) {
      if (sup == Superficie.vado || sup == Superficie.charco) sucesos.add((Suceso.agua, rapidez));
      if (sup == Superficie.lodo) sucesos.add((Suceso.lodo, rapidez));
    }
    final mojado = pista.en(pista.lluvia, s);
    final agarre = sup.agarre * (1 - .10 * mojado) * (enAire ? 0 : 1);
    var f = haciaAdelante, l = deLado;
    final i = pista.muestra(s), pend = (pista.y[min(pista.n - 1, i + 2)] - pista.y[max(0, i - 2)]) / (4 * paso2);
    // Cuesta abajo corre un poco más.
    final tope = topeVelocidad * sup.tope * (1 + (-pend * .4).clamp(0.0, .08)) + (turbo > 0 ? turboSuma : 0);
    acelerando = suelto && m.acelera;
    frenando = !suelto || m.frena;
    var a = 0.0;
    if (!suelto) {
      a = 0;
      f = l = 0;
    } else if (!enAire) {
      if (m.acelera && !m.frena) a = f < tope ? aceleracion * (turbo > 0 ? 1.5 : 1) * (.55 + .45 * agarre) * (1 - pow(max(0, f) / tope, 3)) : 0;
      if (m.frena) a = f > .5 ? -frenado * (.45 + .55 * agarre) : (f > -reversaMaxima ? -6 : 0);
      if (!m.acelera && !m.frena) a = -f.sign * min(f.abs() / dt, 2.2);
      if (f > tope) a -= (f - tope) * 1.6;
      if (m.mano) a -= f.sign * min(f.abs() / dt, 6.0);
      // La cuesta empuja o frena.
      a -= (pend * 5.5).clamp(-2.4, 2.4) * cos(rumbo - pista.rumbo[i]);
      f += a * dt;
      // Girar: a poca velocidad manda el volante; a mucha, el agarre. Pide más de lo que hay: así derrapa.
      final v = f.abs(), lateral = agarreDeLado * (.35 + .65 * agarre);
      final pide = min(v / 5.0, lateral * (m.mano ? 2.5 : m.frena ? 1.95 : 1.8) / max(v, 1)) * volante * f.sign;
      rumbo += pide * dt;
      // Al girar el auto la velocidad queda atravesada, y se corrige con el agarre: mientras más de lado, más fuerte.
      final nf = f * cos(pide * dt) + l * sin(pide * dt);
      l = l * cos(pide * dt) - f * sin(pide * dt);
      f = nf;
      final quita = min(l.abs(), lateral * (m.mano ? .60 : 1) * dt * (quiere == 0 ? .8 + l.abs() / 7 : .36 + l.abs() / 9.0)), antesV = sqrt(f * f + l * l);
      l -= l.sign * quita;
      // El derrape se come poca velocidad: casi toda la que se corrige sigue hacia adelante, sin pasar de la que traía.
      if (m.acelera && f > 5) f += (antesV - sqrt(f * f + l * l)) * .85;
      // Nunca se atraviesa tanto como para perder el control.
      final mucho = max(2.5, f.abs() * (m.mano ? .75 : .42));
      if (l.abs() > mucho) l = l.sign * mucho;
    }
    vx = f * sin(rumbo) + l * cos(rumbo);
    vz = -f * cos(rumbo) + l * sin(rumbo);
    x += vx * dt;
    z += vz * dt;
    _orillas();
    _obstaculos();
    _vertical(dt);
    ruedas = (ruedas + haciaAdelante * dt / .33) % (2 * pi);
    // La carrocería se hunde, se inclina y rebota.
    ax += (a - ax) * min(1, dt * 8);
    ay += (-volante * min(rapidez, 25) * .5 - ay) * min(1, dt * 7);
    cabeceo += (ax * .0085 - cabeceo) * min(1, dt * 9);
    ladeo += (ay * .0085 - ladeo) * min(1, dt * 9);
    vSube += (-sube * 140 - vSube * 11) * dt;
    sube = (sube + vSube * dt).clamp(-.16, .14);
    if (rapidez > 8) {
      if (sup == Superficie.lodo) suciedad = min(1, suciedad + dt * .5);
      if (sup == Superficie.tierra || sup == Superficie.arena || (sup == Superficie.fuera && pista.bioma[i] != Bioma.nieve.index)) suciedad = min(.65, max(suciedad, min(.65, suciedad + dt * .012)));
      if (sup == Superficie.vado) suciedad = max(0, suciedad - dt * .8);
    }
    if (s > avance && s < avance + 60) avance = s;
    // Atascado, al revés del todo o fuera del camino: vuelve solo.
    _quieto = suelto && m.acelera && rapidez < 1.2 ? _quieto + dt : 0;
    if (_quieto > 2.5 || (s - avance).abs() > 90) reponer();
  }

  static const paso2 = 2.0, agarreDeLado = 21.5;

  void _ubicar(double cerca) {
    final (a, b) = pista.ubicar(x, z, cerca);
    s = a;
    d = b;
  }

  void _vertical(double dt) {
    final suelo = pista.altura(s, d);
    final i = pista.muestra(s), pend = (pista.y[min(pista.n - 1, i + 1)] - pista.y[max(0, i - 1)]) / (2 * paso2);
    final sigue = pend * haciaAdelante;
    if (enAire) {
      vy -= 15 * dt;
      y += vy * dt;
      if (y <= suelo) {
        final cae = -vy;
        enAire = false;
        y = suelo;
        vSube -= min(cae * .32, 2.6);
        if (cae > 3) sucesos.add((Suceso.cae, cae));
        // Cae siguiendo el suelo, no quieto: si no, en cualquier bajada volvía a «despegar» enseguida y quedaba colgado
        // en el aire, sin hacer caso al volante.
        vy = sigue;
      }
      return;
    }
    // Si el suelo se va para abajo más rápido de lo que cae, salta.
    if (vy - 15 * dt > sigue + .55 && rapidez > 14) {
      enAire = true;
      y += vy * dt;
      vy -= 15 * dt;
    } else {
      y = suelo;
      vy = sigue;
    }
  }

  /// Rebota contra algo quieto con la normal [nx],[nz], y mete el auto [entra] metros para afuera.
  void _rebota(double nx, double nz, double entra, double rebote, double roce) {
    x += nx * entra;
    z += nz * entra;
    final v = vx * nx + vz * nz;
    if (v >= 0) return;
    golpe(-v, nx, nz);
    vx -= (1 + rebote) * v * nx;
    vz -= (1 + rebote) * v * nz;
    final k = max(0, 1 - roce * -v / max(8, rapidez));
    vx *= k;
    vz *= k;
  }

  void _orillas() {
    final (ns, nd) = pista.ubicar(x, z, s);
    final r = pista.en(pista.rumbo, ns), a = (rumbo - r);
    // Lo que ocupa a lo ancho según cómo va atravesado.
    final medio = medioAncho * cos(a).abs() + medioLargo * sin(a).abs() * .8;
    final der = pista.en(pista.bordeD, ns) - medio, izq = -pista.en(pista.bordeI, ns) + medio;
    final entra = nd > der ? nd - der : (nd < izq ? izq - nd : 0.0);
    if (entra <= 0) return;
    final l = nd > der ? -1.0 : 1.0, nx = cos(r) * l, nz = sin(r) * l;
    final v = -(vx * nx + vz * nz);
    _rebota(nx, nz, entra, .22, .5);
    // La valla endereza el auto a lo largo del camino.
    if (v > .3 && rapidez > 3) {
      var g = (r - rumbo + pi) % (2 * pi) - pi;
      if (g.abs() < 1.3) rumbo += g * min(.10, .015 + v * .008);
    }
    _ubicar(ns);
  }

  /// Los conos que ya tumbó este auto (cada teléfono tumba los suyos).
  final tumbados = <int>{};
  final salenVolando = <(Obstaculo, double, double)>[];

  void _obstaculos() {
    if (enAire && y > pista.altura(s, d) + 1.2) return;
    final t = s ~/ (pasosTrozo * paso2);
    for (var k = max(0, t - 1); k <= t + 1; k++) {
      for (final o in pista.obstaculos(k)) {
        final dx = x - o.x, dz = z - o.z;
        if (dx * dx + dz * dz > 12 || tumbados.contains(o.id)) continue;
        // El punto de la caja del auto más cercano al obstáculo.
        final sr = sin(rumbo), cr = cos(rumbo);
        final pf = (-dx * sr + dz * cr).clamp(-medioLargo, medioLargo), pl = (-dx * cr - dz * sr).clamp(-medioAncho, medioAncho);
        final qx = x + sr * pf + cr * pl - o.x, qz = z - cr * pf + sr * pl - o.z, q = sqrt(qx * qx + qz * qz);
        if (q >= o.radio) continue;
        if (o.tipo == TipoObstaculo.cono || o.tipo == TipoObstaculo.llantas) {
          if (rapidez < 2) continue;
          tumbados.add(o.id);
          salenVolando.add((o, vx, vz));
          sucesos.add((Suceso.suelto, rapidez));
          final k = o.tipo == TipoObstaculo.cono ? .99 : .9;
          vx *= k;
          vz *= k;
          continue;
        }
        final largo = sqrt(dx * dx + dz * dz), nx = q > .05 ? qx / q : dx / max(largo, .01), nz = q > .05 ? qz / q : dz / max(largo, .01);
        _rebota(nx, nz, o.radio - q, .3, .35);
      }
    }
  }

  static const alturaAuto = 1.3, alturaLibre = 3.6;

  /// Contra otro auto, tal como se ve en este teléfono. [parte]: qué parte de la separación pone este (1: toda).
  /// Devuelve la fuerza del golpe (0: no se tocan).
  double chocar(Auto o, {double parte = 1}) {
    final alto = (y - o.y).abs();
    if (fantasma > 0 || o.fantasma > 0 || alto > alturaLibre) return 0;
    final t = separacion(this, o);
    if (t == null) return 0;
    final (nx, nz, entra) = t;
    if (alto > alturaAuto) {
      // Va por encima del otro: se aparta en el aire, para no caerle encima.
      final k = pow((alturaLibre - alto) / (alturaLibre - alturaAuto), 2) * .35 * parte;
      x += nx * entra * k;
      z += nz * entra * k;
      return 0;
    }
    x += nx * entra * parte;
    z += nz * entra * parte;
    final v = (vx - o.vx) * nx + (vz - o.vz) * nz;
    if (v >= 0) return .01;
    // Pesan lo mismo: cada uno se lleva la mitad del golpe, con algo de rebote.
    final j = -v * (1 + .25) / 2;
    vx += nx * j;
    vz += nz * j;
    // Un toque en la cola lo hace girar un poco.
    final f = -(nx * sin(rumbo) - nz * cos(rumbo)), l = -(nx * cos(rumbo) + nz * sin(rumbo));
    rumbo += (l * (f < .2 ? 1 : -.4) * min(-v, 12) * .006).clamp(-.07, .07);
    golpe(-v * .62, nx, nz, auto: true);
    return -v;
  }

  /// Hacia dónde y cuánto hay que correr a [a] para que no toque a [b] (dos cajas giradas), o null si no se tocan.
  static (double, double, double)? separacion(Auto a, Auto b) {
    final dx = a.x - b.x, dz = a.z - b.z;
    if (dx * dx + dz * dz > 22) return null;
    final sa = sin(a.rumbo), ca = cos(a.rumbo), sb = sin(b.rumbo), cb = cos(b.rumbo);
    double? menos;
    var nx = 0.0, nz = 0.0;
    for (final (ex, ez) in [(sa, -ca), (ca, sa), (sb, -cb), (cb, sb)]) {
      final ra = medioLargo * (sa * ex - ca * ez).abs() + medioAncho * (ca * ex + sa * ez).abs();
      final rb = medioLargo * (sb * ex - cb * ez).abs() + medioAncho * (cb * ex + sb * ez).abs();
      final p = dx * ex + dz * ez, e = ra + rb - p.abs();
      if (e <= 0) return null;
      if (menos == null || e < menos) {
        menos = e;
        final g = p < 0 ? -1.0 : 1.0;
        nx = ex * g;
        nz = ez * g;
      }
    }
    return (nx, nz, menos!);
  }
}

/// Quien maneja un auto sin persona. [maña]: de 0 a 1, qué tan bien lo hace.
class Chofer {
  Chofer(this.auto, this.mana, int semilla) : _azar = Random(semilla);
  final Auto auto;
  final double mana;
  final Random _azar;
  final mandos = Mandos();
  double _carril = 0, _cambia = 0, _atras = 0, _trabado = 0, _sinAvanzar = 0, _iba = 0;

  void pensar(List<Auto> todos) {
    final p = auto.pista, v = auto.rapidez;
    _cambia -= pasoFisica;
    if (_cambia < 0) {
      _cambia = 2 + _azar.nextDouble() * 3;
      _carril = (_azar.nextDouble() - .5) * 5;
    }
    var carril = _carril;
    // Se abre para pasar al que va adelante.
    for (final o in todos) {
      if (identical(o, auto)) continue;
      final ds = o.s - auto.s;
      if (ds > 0 && ds < 16 && (o.d - auto.d).abs() < 2.4) carril = o.d > 0 ? o.d - 3.2 : o.d + 3.2;
    }
    for (var k = 0; k < 2; k++) {
      for (final o in p.obstaculos(auto.s ~/ (pasosTrozo * 2.0) + k)) {
        if (o.tipo == TipoObstaculo.cono) continue;
        final (os, od) = p.ubicar(o.x, o.z, auto.s + 20);
        if (os > auto.s && os < auto.s + 30 && (od - carril).abs() < 2.4) carril = od > 0 ? od - 3 : od + 3;
      }
    }
    final mira = 7 + v * .42, adelante = min(p.largo, auto.s + mira), w = p.en(p.ancho, adelante) - 1.2;
    final (tx, _, tz) = p.lugar(adelante, carril.clamp(-w, w));
    var a = atan2(tx - auto.x, -(tz - auto.z)) - auto.rumbo;
    a = (a + pi) % (2 * pi) - pi;
    mandos.giro = (a * 3.2).clamp(-1.0, 1.0);
    // La curva más cerrada de las que vienen dice a qué velocidad ir.
    var puede = 99.0;
    for (var ds = 4.0; ds < 8 + v * 2.4; ds += 6) {
      final i = p.muestra(auto.s + ds), c = p.curva[i].abs();
      final agarre = p.superficie(auto.s + ds, 0).agarre;
      final vc = sqrt((10 + 4.5 * mana) * (.35 + .65 * agarre) / max(c, .0015));
      puede = min(puede, sqrt(vc * vc + 2 * 8.5 * ds));
    }
    mandos
      ..acelera = v < puede
      ..frena = v > puede + 1.5
      ..mano = false
      ..turbo = mana > .4 && auto.s > 200 && puede > velocidadMaxima && v > 38;
    if (auto.turbo <= 0 && v > velocidadMaxima * (.86 + .12 * mana)) mandos.acelera = false;
    // Enredado con otro o en una orilla: vuelve al camino, como lo haría una persona con su botón.
    _sinAvanzar = auto.avance > _iba + 6 || auto.avance < _iba ? 0 : _sinAvanzar + pasoFisica;
    if (_sinAvanzar == 0) _iba = auto.avance;
    if (_sinAvanzar > 6 && mandos.acelera) {
      _sinAvanzar = 0;
      auto.reponer();
    }
    // Trabado contra algo: un poco de reversa.
    _trabado = v < 1.5 ? _trabado + pasoFisica : 0;
    if (_trabado > 1.2) {
      _atras = 1;
      _trabado = 0;
    }
    if (_atras > 0) {
      _atras -= pasoFisica;
      mandos
        ..acelera = false
        ..frena = true
        ..giro = -mandos.giro;
    }
  }
}
