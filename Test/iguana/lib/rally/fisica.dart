/// El manejo, los choques y el daño. A 60 pasos por segundo, sin nada del dibujo.
///
/// El auto tiene dos ejes. Cada uno agarra según el piso, el peso que lleva encima y cuánto resbala: por eso frenar carga
/// las de adelante y suelta la cola, el freno de mano la suelta del todo, y en una cresta casi no se agarra nada. Los
/// números están en manejo.dart.
///
/// Los choques entre autos: cada teléfono empuja solo a SU auto hasta que ya no toca a los demás (tal como los ve), y le
/// cambia la velocidad según el golpe. Como los dos teléfonos hacen lo mismo, no hay que avisarse nada y nunca se
/// atraviesan en ninguna pantalla, aunque la red esté lenta.
library;

import 'dart:math';

import 'ciudad.dart';
import 'manejo.dart';
import 'pista.dart';
import 'reglas.dart';

class Mandos {
  double giro = 0;
  bool acelera = false, frena = false, mano = false, turbo = false;
}

/// Las partes que se dañan.
enum Parte { frente, atras, izquierda, derecha }

/// Lo que acaba de pasar, para los efectos y el sonido.
enum Suceso { golpe, roce, vidrio, agua, lodo, cae, suelto, repuesto, turbo, cambio, escape, revienta, explota }

class Auto {
  Auto(this.id, this.pista);
  final int id;
  final Pista pista;
  double x = 0, y = 0, z = 0, rumbo = 0, vx = 0, vy = 0, vz = 0;

  /// Dónde va del camino.
  double s = 0, d = 0;

  /// En cuál de las otras calles anda (-1: en el camino), y dónde va de ella. [ds] y [dd] sirven para las dos: son [s] y
  /// [d] en el camino, y en la calle lo que entiende [Pista.altura].
  int calle = -1;
  double _cs = 0, _cd = 0;
  double get ds => calle < 0 ? s : _cs;
  double get dd => calle < 0 ? d : _cd;

  /// Va por un callejón de la ciudad que vuelve al camino más adelante: es tan válido como el camino, y el juego no dice nada.
  bool get enAtajo => calle >= 0 && pista.cruces[calle].atajo;

  /// Va por donde no es, alejándose del camino.
  bool get perdido {
    if (calle < 0 || enAtajo) return false;
    final t = pista.dentroDe(calle, _cs);
    return t > pista.cruces[calle].cierre * paso2 + 5 && cos(rumbo - pista.en(pista.rumbo, _cs)) > -.35;
  }

  /// Después de saber [s] y [d]: si está en el camino o en una calle abierta. Cerca de donde se separan pertenece a la
  /// que tiene más debajo.
  void situar() {
    if (!pista.abiertas) return;
    if (pista.ciudad case final c?) return _situarCiudad(c);
    final b = calle >= 0 ? calle + 1 : pista.bolsa[pista.muestra(s)];
    if (b == 0) return;
    final q = pista.cruces[b - 1];
    final (t, u) = pista.enCalle(b - 1, x, z);
    final suya = Cruce.medio - u.abs(), via = pista.en(pista.ancho, s) - d.abs();
    if (calle < 0) {
      if (t > (q.cierre - 3) * paso2 && suya > -1 && suya > via + .5) calle = b - 1;
    } else if (t < (q.cierre - 4) * paso2 || via > 0 && via > suya + .5) {
      calle = -1;
    }
    if (calle >= 0) {
      _cs = pista.enLaCalle(calle, t);
      _cd = u;
    }
  }

  /// En la ciudad las calles son las que son: la que tiene debajo. En un callejón va avanzando desde donde lo tomó hasta donde
  /// sale; en una calle tapada se queda donde la tomó.
  void _situarCiudad(Ciudad c) {
    calle = c.calleEn(x, z) ?? calle;
    if (calle < 0) return;
    final q = pista.cruces[calle];
    final (t, u) = pista.enCalle(calle, x, z);
    _cs = pista.enLaCalle(calle, t);
    _cd = u;
    s = _enElCamino(q, t);
    d = 0;
  }

  static double _enElCamino(Cruce q, double t) => (q.atajo ? q.i + (q.vuelve - q.i) * (t / (q.ultima * paso2)).clamp(0.0, 1.0) : q.i) * paso2;

  /// El volante de verdad (sigue al mando poco a poco), y cómo se mueve la carrocería.
  double volante = 0, cabeceo = 0, ladeo = 0, sube = 0, vSube = 0, ruedas = 0, suciedad = 0;
  double ax = 0, ay = 0;

  /// Cuánto gira la carrocería (rad/s), el peso que lleva encima (1: el suyo) y la caja de cambios.
  double gira = 0, carga = 1, vueltas = 0, _cambiando = 0;
  int marcha = 0;
  bool _conGas = false;
  bool enAire = false, frenando = false, acelerando = false;
  Superficie sup = Superficie.tierra;

  /// De 0 a 3 en cada parte: siempre se ve lo mismo con el mismo grado.
  final dano = [0, 0, 0, 0];
  double fantasma = 0, _quieto = 0;

  /// Si en este paso tocó la valla (solo para el informe).
  bool enValla = false;

  /// Va sobre adoquines: el auto vibra.
  bool get rugoso => sup == Superficie.asfalto && pista.ciudad != null && pista.adoquin[pista.indice(ds)] > 0;

  /// Los cauchos con que corre esta etapa.
  Neumatico neumatico = Neumatico.seco;

  /// Lo gastados que van (0 a 1): los de lluvia y los intermedios, por lo seco.
  double desgaste = 0;

  /// Cuántos segundos lleva forzando un caucho ya gastado, y cuál reventó (-1 ninguno; 0 y 1 los de adelante, 2 y 3 los de atrás; los
  /// pares, del lado izquierdo).
  double forzado = 0;
  int reventado = -1;

  /// El motor: su temperatura (1: explota), cuánto calienta esta etapa, y lo que le queda de vida después de explotar (1: entero).
  double calor = calorSale, calienta = 1, vive = 1;
  bool get enRojo => calor >= calorRojo;
  bool get fundido => vive < 1;

  /// Explotó y ya se quedó parado: no va a llegar. [_parado]: hace cuánto.
  bool get retirado => _parado > 2;
  double _parado = 0;

  /// Lo que lo jala el auto de adelante (0 a 1, ver [Carrera]).
  double rebufo = 0;

  /// Lo que queda del turbo, y lo que falta para poder usarlo otra vez.
  double turbo = 0, recarga = 0;

  /// Cuánto dura la espera que va corriendo: la de la salida o la de después de usarlo.
  double esperaTurbo = turboEspera;

  /// Hasta dónde llegó por el camino (para no poder devolverse ni saltarse tramos).
  double avance = 0;

  double get rapidez => sqrt(vx * vx + vz * vz);
  double get haciaAdelante => vx * sin(rumbo) - vz * cos(rumbo);
  double get deLado => vx * cos(rumbo) + vz * sin(rumbo);
  double get derrape => rapidez < 4 ? 0 : (deLado.abs() / 7).clamp(0.0, 1.0);

  /// Lo que le queda de motor y de velocidad máxima según lo golpeado que va (1: sano).
  double get fuerza => 1 - min(castigoTope, castigoDano[dano[0]] + castigoDano[dano[1]] + castigoDano[dano[2]] + castigoDano[dano[3]]);
  /// Lo que se acomoda solo hacia la carretera, a los [hace] segundos de soltar los botones (ver manejo.dart). Nada si va
  /// despacio, por el aire, por otra calle, cruzado en el camino o derrapando: ahí manda solo quien maneja. [lado]: para dónde
  /// giraba; en contra de eso no hace nada.
  double acomoda(double hace, double lado) {
    if (hace >= HandlingConfig.ayudaDura || calle >= 0 || enAire || rapidez < 10 || haciaAdelante <= 0) return 0;
    final va = (pista.en(pista.rumbo, min(pista.largo, s + 4 + rapidez * .30)) - rumbo + pi) % (2 * pi) - pi;
    if (va.abs() > .6) return 0;
    final pide = (va * 3 - gira * .25).clamp(-HandlingConfig.ayudaBotones, HandlingConfig.ayudaBotones);
    return pide * lado < 0 ? 0 : pide * ((.7 - derrape) / .4).clamp(0.0, 1.0) * min(1, 2 - 2 * hace / HandlingConfig.ayudaDura);
  }

  double get topeVelocidad => reventado >= 0 ? min(neumatico.topeReventado, velocidadMaxima * vive) : velocidadMaxima * fuerza * vive;

  /// El de otro teléfono avisa que se quedó: no hay que esperarlo.
  set retirado(bool si) => _parado = si ? 9 : 0;

  final sucesos = <(Suceso, double)>[];

  void ponerEn(double ss, double dd) {
    s = ss;
    d = dd;
    calle = -1;
    final (px, py, pz) = pista.lugar(s, d);
    x = px;
    y = py;
    z = pz;
    rumbo = pista.en(pista.rumbo, s);
    vx = vy = vz = volante = cabeceo = ladeo = sube = vSube = _quieto = gira = ax = ay = _cambiando = vueltas = 0;
    marcha = 0;
    carga = 1;
    enAire = false;
  }

  /// Un auto nuevo, en su carril de la salida: los cuatro lado a lado, en la misma raya.
  void aLaParrilla(int carril) {
    dano.fillRange(0, 4, 0);
    _recien = 0;
    suciedad = 0;
    fantasma = turbo = desgaste = forzado = rebufo = _parado = 0;
    recarga = esperaTurbo = turboAlSalir;
    reventado = -1;
    calor = calorSale;
    vive = 1;
    ponerEn(Pista.salida, (carril - 1.5) * 2.8);
    avance = s;
  }

  /// Vuelve al centro del camino.
  void reponer() {
    if (enAtajo) {
      // En el mismo callejón: no pierde lo que llevaba.
      final va = _cs, c = calle;
      ponerEn(avance.clamp(Pista.salida, pista.largo - 10), 0);
      calle = c;
      _cs = va;
      _cd = 0;
      x = pista.en(pista.x, va);
      z = pista.en(pista.z, va);
      y = pista.altura(va, 0);
      rumbo = pista.en(pista.rumbo, va);
    } else {
      final va = avance.clamp(Pista.salida, pista.largo - 10);
      ponerEn(va, pista.ciudad?.centro(va) ?? 0);
    }
    fantasma = 1.8;
    sucesos.add((Suceso.repuesto, 1));
  }

  /// Lo que falta para que otro golpe cuente como un choque nuevo (s).
  double _recien = 0;

  void golpe(double fuerza, double nx, double nz, {bool auto = false}) {
    // [n] apunta desde lo golpeado hacia el auto.
    final f = -(nx * sin(rumbo) - nz * cos(rumbo)), l = -(nx * cos(rumbo) + nz * sin(rumbo));
    final p = f.abs() > .55 ? (f > 0 ? Parte.frente : Parte.atras) : (l > 0 ? Parte.derecha : Parte.izquierda);
    if (fuerza < 1.2) {
      sucesos.add((Suceso.roce, fuerza));
      return;
    }
    sucesos.add((Suceso.golpe, fuerza));
    if (fuerza < golpeLeve) return;
    // Rojo de una vez solo a gran velocidad. Lo demás se va sumando: aguanta uno o dos choques directos antes. Los
    // rebotes de un mismo choque cuentan una sola vez.
    final antes = dano[p.index], suma = fuerza >= golpeMediano && _recien <= 0 ? min(3, antes + 1) : antes;
    dano[p.index] = max(suma, fuerza >= golpeBrutal ? 3 : (fuerza >= golpeFuerte ? 2 : 1));
    if (fuerza >= golpeMediano) _recien = .6;
    if (dano[p.index] > antes && dano[p.index] >= 2) sucesos.add((Suceso.vidrio, fuerza));
  }

  /// Lo que agarra una llanta de lado según su ángulo: sube hasta [pico], y de ahí se va soltando.
  static double _llanta(double angulo, double pico) {
    final q = angulo.abs() / pico;
    final v = q < 1 ? q * (2 - q) * (1 + .12 * q * (1 - q)) : max(HandlingConfig.agarreResbalando, 1 - (q - 1) * .07);
    return angulo < 0 ? v : -v;
  }

  /// Lo que se suma o se quita al motor según las vueltas: empuja más a tres cuartos.
  static double _torque(double vueltas) => 1 - .50 * (vueltas - .72) * (vueltas - .72);

  void paso(Mandos m, {bool suelto = true}) {
    const dt = pasoFisica;
    fantasma = max(0, fantasma - dt);
    final quiere = suelto ? m.giro : 0.0;
    volante += (quiere - volante) * min(1, dt * (quiere == 0 ? HandlingConfig.vuelve : quiere.sign != volante.sign ? HandlingConfig.cambia : HandlingConfig.entra));
    if (suelto && m.turbo && turbo <= 0 && recarga <= 0 && !fundido) {
      turbo = turboDura;
      recarga = turboDura + turboEspera;
      esperaTurbo = turboEspera;
      sucesos.add((Suceso.turbo, 1));
    }
    turbo = max(0, turbo - dt);
    // En la cuenta no corre: los segundos sin turbo son desde la salida.
    if (suelto) recarga = max(0, recarga - dt);
    _recien = max(0, _recien - dt);
    final antes = sup;
    _ubicar(s);
    sup = pista.superficie(ds, dd);
    if (sup != antes && !enAire && rapidez > 6) {
      if (sup == Superficie.vado || sup == Superficie.charco) sucesos.add((Suceso.agua, rapidez));
      if (sup == Superficie.lodo) sucesos.add((Suceso.lodo, rapidez));
      // La cuneta se siente: la rueda cae en la zanja.
      if (sup == Superficie.fuera) vSube -= min(1.1, rapidez * .035);
    }
    final i = pista.indice(ds), pend = (pista.y[pista.vecina(i, 2)] - pista.y[pista.vecina(i, -2)]) / (4 * paso2);
    acelerando = suelto && m.acelera;
    if (suelto) calentar(m);
    frenando = !suelto || m.frena;
    if (!suelto) {
      vx = vz = gira = ax = ay = 0;
    } else if (!enAire) {
      _rueda(m, i, pend);
    } else if (y - pista.altura(ds, dd) < HandlingConfig.vueloRasante) {
      // Despegó apenas (una rampa a la salida de una curva): las llantas todavía rozan, y la dirección responde.
      _rueda(m, i, pend);
    } else {
      // En el aire no hay de dónde agarrarse: sigue casi como iba, pero el volante todavía lo acomoda un poco.
      gira += (volante * HandlingConfig.giraEnElAire - gira) * min(1, dt * 2.4);
      final g = gira * dt, tuerce = g * .45, c = cos(tuerce), e = sin(tuerce), v = vx;
      rumbo += g;
      vx = v * c - vz * e;
      vz = v * e + vz * c;
      ax += (0 - ax) * dt * 6;
      ay += (0 - ay) * dt * 6;
    }
    x += vx * dt;
    z += vz * dt;
    enValla = false;
    _orillas();
    _obstaculos();
    _vertical(dt);
    ruedas = (ruedas + haciaAdelante * dt / .33) % (2 * pi);
    // La carrocería se hunde al frenar, se levanta al acelerar y se inclina hacia afuera.
    cabeceo += (ax * .0078 - cabeceo) * min(1, dt * 8);
    ladeo += (-ay * .0072 - ladeo) * min(1, dt * 8);
    // La suspensión: firme, con poco rebote. El piso suelto la hace trabajar.
    if (!enAire && rapidez > 5 && rugoso) vSube += sin(s * 3.7 + id) * sin(s * 1.31) * min(rapidez, 30) * .035 * dt * 10;
    if (!enAire && rapidez > 5 && sup != Superficie.asfalto) vSube += sin(s * 2.1 + id) * sin(s * .83) * min(rapidez, 30) * (sup == Superficie.fuera ? .20 : .07) * dt * 10;
    vSube += (-(sube + (carga - 1) * .06) * 150 - vSube * 15) * dt;
    sube = (sube + vSube * dt).clamp(-.16, .14);
    if (rapidez > 8) {
      if (sup == Superficie.lodo) suciedad = min(1, suciedad + dt * .5);
      if (sup != Superficie.asfalto && sup != Superficie.nieve && sup != Superficie.lodo && sup != Superficie.vado && sup != Superficie.charco && !(sup == Superficie.fuera && pista.bioma[i] == Bioma.nieve.index)) suciedad = max(suciedad, min(.65, suciedad + dt * .012));
      if (sup == Superficie.vado) suciedad = max(0, suciedad - dt * .8);
    }
    if ((calle < 0 || enAtajo) && s > avance && s < avance + 60) avance = s;
    // Atascado, al revés del todo o fuera del camino: vuelve solo.
    _quieto = suelto && m.acelera && rapidez < 1.2 && !fundido ? _quieto + dt : 0;
    if (_quieto > 2.5 || calle < 0 && (s - avance).abs() > 90) reponer();
  }

  /// La temperatura del motor: sube con el gas a fondo y la velocidad, y baja aflojando.
  void calentar(Mandos m) {
    const dt = pasoFisica;
    final gas = m.acelera && !m.frena, v = rapidez;
    if (fundido) {
      vive = max(0, vive - dt / motorMuere);
      turbo = 0;
      _parado = v < .6 && vive <= 0 ? _parado + dt : 0;
      return;
    }
    if (gas) calor += (calorSube * max(0, v - calorDesde) * 3.6 / 50 + (turbo > 0 ? calorTurbo : 0)) * calienta * dt;
    calor = max(calorSale * .8, calor - ((gas ? calorBaja : calorSuelto) + (v < calorFresco ? calorLento : 0)) * dt);
    if (calor < 1) return;
    calor = 1;
    vive = .999;
    sucesos.add((Suceso.explota, 1));
  }

  /// Con las ruedas en el suelo: motor, frenos, aire, cuesta y las llantas de cada eje.
  void _rueda(Mandos m, int i, double pend) {
    const dt = pasoFisica;
    var f = haciaAdelante, l = deLado;
    final v0 = rapidez, giro0 = rumbo - pista.rumbo[i], mojado = pista.en(pista.lluvia, ds) * (1 - pista.en(pista.techo, ds));
    // El peso: en una cresta el auto se aligera, en una hondonada se aplasta, y el alerón lo pega al piso.
    final p2 = pista.y[pista.vecina(i, 3)] - 2 * pista.y[i] + pista.y[pista.vecina(i, -3)], salta = v0 * v0 * p2 / 36;
    carga += ((1 + salta / 15).clamp(HandlingConfig.pesoCresta, HandlingConfig.pesoHondonada) - carga) * min(1, dt * 14);
    final agarre = HandlingConfig.agarre * pista.etapa.agarre * sup.agarre * neumatico.en(sup, mojado, desgaste) * (1 - (sup == Superficie.asfalto ? .22 : .10) * mojado) * (carga + HandlingConfig.apoyo * v0 * v0 * .35);
    // Ya gastado y a fondo por lo seco, uno de los cuatro revienta. El agua lo enfría.
    final gasta = v0 > 6 ? neumatico.gasta(sup, mojado) : 0.0;
    desgaste = min(1, desgaste + gasta * dt);
    forzado = desgaste >= 1 && gasta > 0 && v0 > neumatico.revientaDesde ? forzado + dt : max(0, forzado - dt);
    if (forzado >= revientaEn && reventado < 0) {
      reventado = (s * 7.3).floor() % 4;
      turbo = 0;
      sucesos.add((Suceso.revienta, 1));
    }
    final abs = m.frena && !m.mano && f > 1;
    final corre = (ax * HandlingConfig.pesoQueCorre).clamp(-HandlingConfig.pesoTope, HandlingConfig.pesoTope) * (abs ? HandlingConfig.absPeso : ax > 0 && !m.mano ? 1 - HandlingConfig.narizConGas * min(1, volante.abs()) : 1);
    // Con los cauchos que no son, la cola se suelta antes, y va buscando de lado a lado según por dónde pisa. Con los buenos, nada.
    final falla = neumatico.falla(sup, mojado, desgaste);
    final na = agarre * (.5 - corre), nb = agarre * (.5 + corre) * HandlingConfig.ventajaAtras * (1 - HandlingConfig.fallaCola * falla);

    // --- La caja: cada marcha hasta su tope, con un corte cortico al cambiar. ---
    final v = max(0.0, f);
    if (_cambiando > 0) {
      _cambiando -= dt;
    } else if (marcha < HandlingConfig.marchas.length - 1 && v > HandlingConfig.marchas[marcha] * .97) {
      marcha++;
      sucesos.add((Suceso.cambio, vueltas));
      _cambiando = HandlingConfig.cambio;
    } else if (marcha > 0 && v < HandlingConfig.marchas[marcha - 1] * .80) {
      marcha--;
    }
    final gira0 = (v / HandlingConfig.marchas[marcha]).clamp(0.0, 1.05);
    vueltas += (gira0 - vueltas) * min(1, dt * 12);

    // --- Lo que empuja y lo que frena (m/s²). ---
    var motor = 0.0, freno = 0.0;
    // Al soltar el gas arriba de vueltas, el escape petardea.
    final gas = m.acelera && !m.frena;
    if (_conGas && !gas && vueltas > .60 && v > 9) sucesos.add((Suceso.escape, vueltas));
    _conGas = gas;
    if (gas) {
      motor = min(HandlingConfig.empuje, HandlingConfig.potencia / max(v, 1)) * _torque(gira0) * (_cambiando > 0 ? .35 : 1);
      if (turbo > 0) motor = min(HandlingConfig.empuje * 1.15, motor + 5.2);
      motor += rebufo * rebufoEmpuja;
      motor *= fuerza * vive;
      if (reventado >= 0) motor *= ((topeVelocidad - f) / 1.5).clamp(0.0, 1.0);
    }
    if (m.frena) {
      // Atravesado del todo casi no va hacia adelante, pero sigue resbalando: eso es frenar, no echar para atrás.
      if (f > .5 || f > -.5 && l.abs() > 1.5) {
        freno = HandlingConfig.freno;
      } else {
        motor = f > -reversaMaxima ? -6 * vive : 0;
      }
    }
    // Una llanta no puede más de lo que agarra: en la tierra patina, y con ABS no se tranca.
    var ma = motor * HandlingConfig.traccionAdelante, mb = motor - ma;
    ma = ma.clamp(-na * .92, na * .92);
    mb = mb.clamp(-nb * .92, nb * .92);
    final fa = min(freno * HandlingConfig.frenoAdelante, na * .94), fb = m.mano ? min(HandlingConfig.manoFrena, nb * .9) : min(freno * (1 - HandlingConfig.frenoAdelante), nb * .90);
    final muerde = freno == 0 ? 1.0 : (sup.agarre < .6 ? HandlingConfig.muerdeResbaloso : HandlingConfig.muerde);

    // --- Las llantas, de lado. ---
    final beta = v0 > 3 ? atan2(l, max(f.abs(), .5)) : 0.0;
    final abre = HandlingConfig.volanteTope / (1 + v0 / HandlingConfig.volanteMitad);
    // Al derrapar las ruedas de adelante miran solas hacia donde va el auto.
    // Y con el volante suelto se endereza solo, también en la nieve y con el gas a fondo.
    final libre = m.mano ? 0.0 : (1 - volante.abs() / HandlingConfig.volanteSuelto).clamp(0.0, 1.0);
    final corrige = m.mano ? HandlingConfig.contravolanteMano : HandlingConfig.contravolante;
    final contra = beta * (corrige + (HandlingConfig.contravolanteSuelto - corrige) * libre);
    var delta = (volante * abre + contra).clamp(-.75, .75);
    final base = max(f.abs(), 3.0), sentido = f < -.5 ? -1.0 : 1.0;
    final viene = atan2(l + HandlingConfig.ejeA * gira, base);
    if (!m.mano && sentido > 0 && v0 > 8) {
      final sobra = (delta - viene) * volante.sign - sup.resbala * HandlingConfig.ruedaTope;
      if (sobra > 0) delta -= volante.sign * min(sobra, volante.abs() * abre);
    }
    final al = viene - delta * sentido, be = atan2(l - HandlingConfig.ejeB * gira, base);
    // Lo que ya se gasta frenando o empujando no queda para doblar.
    final suelta = HandlingConfig.sueltaDespacio + (HandlingConfig.sueltaConGas - HandlingConfig.sueltaDespacio) * ((v0 - HandlingConfig.despacio) / (HandlingConfig.yaRapido - HandlingConfig.despacio)).clamp(0.0, 1.0) * (m.mano ? 1 : 1 - (1 - HandlingConfig.gasDoblando) * min(1, volante.abs()));
    double queda(double usa, double hay) {
      final q = (usa.abs() / max(hay, .1)).clamp(0.0, 1.0);
      return sqrt(1 - q * q * (abs ? HandlingConfig.absSuelta : suelta) * (1 - HandlingConfig.agarreSuelto * libre));
    }

    final deprisa = m.mano ? 0.0 : ((v0 - HandlingConfig.rapidoDesde) / (HandlingConfig.rapidoHasta - HandlingConfig.rapidoDesde)).clamp(0.0, 1.0), pega = m.mano ? 1.0 : 1 + HandlingConfig.agarreDoblar + HandlingConfig.agarreRapido * deprisa;
    final ya = pega * na * _llanta(al, sup.resbala) * queda(ma - fa, na), yb = pega * nb * _llanta(be, sup.resbala) * (m.mano ? HandlingConfig.manoLateral : queda(mb - fb, nb));

    // --- Todo junto. ---
    final cose = cos(delta), sene = sin(delta) * sentido;
    // De la fuerza que dobla, una parte tira hacia atrás: doblar cuesta velocidad. No toda, para que se pueda sostener.
    var a = ma * cose + mb - ya.abs() * sene.abs() * .55;
    final sg = f.abs() < .05 ? 0.0 : f.sign;
    // Las llantas frenan en contra de hacia donde va el auto: atravesado, una parte es de lado. Si no, seguía de largo.
    final pisa = freno > 0 ? (fa + (m.mano ? 0 : fb)) * muerde : fa, va = sqrt(f * f + l * l), deLargo = freno > 0 && va > .1 ? f.abs() / va : 1.0, deCostado = freno > 0 && va > .1 ? l.abs() / va : 0.0;
    var quieta = pisa * deLargo + (m.mano || freno == 0 ? fb : 0) + sup.resiste * (v0 > 12 ? 1 : v0 / 12);
    if (!m.acelera && !m.frena) quieta += HandlingConfig.retiene;
    // Golpeado corta el aire peor: con el motor que le queda llega justo a su velocidad máxima.
    quieta += HandlingConfig.aire * f * f / (fuerza * fuerza);
    // Pasado el tope del auto el motor ya no da más.
    final roto = reventado >= 0 || fundido, tope = topeVelocidad * (roto ? 1 : 1 + (-pend * .4).clamp(0.0, .06)) + (roto ? 0 : (turbo > 0 ? turboSuma : 0) + rebufo * rebufoSuma);
    if (f > tope) quieta += roto ? min(frenaReventado * (reventado >= 0 ? 1 : .4), (f - tope) * 3) : (f - tope) * 5;
    // Con el motor muerto no rueda cuesta abajo para siempre.
    if (fundido) quieta += 3.2 * (1 - vive);
    a -= (pend * HandlingConfig.cuesta).clamp(-HandlingConfig.cuestaTope, HandlingConfig.cuestaTope) * cos(giro0);
    final f0 = f;
    f += a * dt;
    // Lo que frena nunca devuelve.
    f = f.abs() <= quieta * dt && motor == 0 ? 0 : f - sg * min(quieta * dt, f.abs());
    // El peralte tira hacia adentro de la curva.
    final lado = ya * cose + yb + (v0 > 3 ? 9.8 * pista.peralte[i] * cos(giro0) : 0);
    l += lado * dt;
    l -= l.sign * min(l.abs(), pisa * deCostado * dt);
    gira += (HandlingConfig.ejeA * ya * cose - HandlingConfig.ejeB * yb) / HandlingConfig.inercia * dt;
    if (falla > 0 && v0 > 9 && f > 0) {
      final pisa = sin(ds * .115) * .6 + sin(ds * .047 + 1.3) * .5 + sin(ds * .23 + .4) * .25;
      gira += HandlingConfig.fallaColea * falla * pisa * min(1, (v0 - 9) / 14) * (m.frena || m.acelera ? 1 : .6) * dt;
    }
    if (reventado >= 0 && v0 > 2 && f > 0) {
      // El lado sin goma arrastra: el auto se va para allá, y da tumbos con cada vuelta de la rueda.
      gira += (reventado.isEven ? -1 : 1) * HandlingConfig.jalaReventado * min(1, v0 / 12) * (1 + .5 * sin(ruedas)) * dt;
      vSube += sin(ruedas) * min(v0, 14) * .030 * dt * 10;
    }
    gira *= 1 - dt * HandlingConfig.calma * (m.mano ? .4 : 1);
    if (!m.mano && volante * gira < 0) gira *= 1 - dt * HandlingConfig.cambiaDeLado * volante.abs();
    // Con el botón apretado la cola se pasaba de ángulo y se devolvía, y por un momento el auto seguía derecho.
    if (!m.mano && v0 > 5 && volante * lado > 0 && f > 0) {
      final camino = lado.abs() / v0, va = gira * lado.sign, parte = min(1.0, volante.abs());
      if (va > camino) {
        gira -= (va - camino) * lado.sign * min(1, dt * HandlingConfig.sigueCurva * parte * max(.15, 1 - falla * 3));
      } else if (va < camino * HandlingConfig.giroMinimo) {
        gira += (camino * HandlingConfig.giroMinimo - va) * lado.sign * min(1, dt * 14 * parte);
      }
    }
    // Mientras más atravesado, menos se deja atravesar más: derrapa fuerte, pero no da trompos.
    if (f > 0 && gira * beta < 0) {
      var seguro = m.mano
          ? HandlingConfig.anguloMano
          : !abs
          ? HandlingConfig.anguloSeguro + (HandlingConfig.anguloRapido - HandlingConfig.anguloSeguro) * deprisa
          : sup.agarre < .6
          ? HandlingConfig.absAnguloResbaloso
          : HandlingConfig.absAngulo;
      seguro = min(HandlingConfig.anguloMano, seguro + falla * 2);
      // Se le quita solo lo que gira de más que el camino que lleva: llevándolo a cero, con el botón apretado el auto se
      // quedaba clavado y seguía derecho.
      final sigue = m.mano || lado * gira <= 0 ? 0.0 : gira.sign * min(gira.abs(), lado.abs() / max(v0, 5));
      gira -= (gira - sigue) * (1 - ((seguro - beta.abs()) / (seguro * .45)).clamp(0.0, 1.0)) * min(1, dt * 26);
    }
    // Muy despacio manda el volante, sin resbalar.
    if (v0 < 5) {
      final q = 1 - v0 / 5;
      gira += (f * tan(delta) / (HandlingConfig.ejeA + HandlingConfig.ejeB) - gira) * min(1, q * dt * 14);
      l -= l * min(1, q * dt * 12);
    }
    gira = gira.clamp(-2.9, 2.9);
    // La velocidad se queda apuntando a donde iba, y el auto gira debajo.
    final g = gira * dt, nf = f * cos(g) + l * sin(g), nl = l * cos(g) - f * sin(g);
    rumbo += g;
    vx = nf * sin(rumbo) + nl * cos(rumbo);
    vz = -nf * cos(rumbo) + nl * sin(rumbo);
    ax += ((f - f0) / dt - ax) * min(1, dt * 9);
    ay += (lado - ay) * min(1, dt * 9);
  }

  static const paso2 = 2.0;

  /// Un auto que no se maneja aquí (el de otro teléfono, el fantasma): dónde está del camino, buscando desde [cerca].
  void ubicarse(double cerca) {
    if (pista.ciudad != null) return _ubicar(cerca);
    final (a, b) = pista.ubicar(x, z, cerca);
    s = a;
    d = b;
    situar();
  }

  void _ubicar(double cerca) {
    // Desde otra calle se busca siempre cerca del cruce: que no se vaya a otra parte del camino.
    final desde = calle < 0 ? cerca : (pista.cruces[calle].i + min(pista.dentroDe(calle, _cs) / paso2, 24)) * paso2;
    if (pista.ciudad case final c? when calle >= 0) {
      // Al salir de un callejón se busca en la punta que tiene más cerca.
      if ((c.calleEn(x, z) ?? calle) >= 0) return situar();
      final q = pista.cruces[calle];
      final (e, f) = pista.ubicar(x, z, (q.atajo && pista.dentroDe(calle, _cs) > q.ultima * paso2 / 2 ? q.vuelve : q.i) * paso2);
      s = e;
      d = f;
      calle = -1;
      return;
    }
    final (a, b) = pista.ubicar(x, z, desde);
    s = a;
    d = b;
    situar();
  }

  void _vertical(double dt) {
    final suelo = pista.altura(ds, dd);
    final i = pista.indice(ds), pend = (pista.y[pista.vecina(i, 1)] - pista.y[pista.vecina(i, -1)]) / (2 * paso2);
    final sigue = pend * haciaAdelante;
    if (enAire) {
      // Donde no hay un salto de verdad no se queda flotando: cae rápido.
      vy -= (pista.cresta[i] > 0 ? 15 : 24) * dt;
      y += vy * dt;
      if (y <= suelo) {
        final cae = -vy;
        enAire = false;
        y = suelo;
        vSube -= min(cae * .32, 2.6);
        if (cae > 3) sucesos.add((Suceso.cae, cae));
        // Caer de lado o muy duro cuesta un poco de velocidad.
        if (cae > 5) {
          final k = 1 - min(.10, (cae - 5) * .012);
          vx *= k;
          vz *= k;
        }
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
  /// [tope]: lo más que puede perder de velocidad en un golpe.
  void _rebota(double nx, double nz, double entra, double rebote, double roce, {double blando = 1, double tope = 1}) {
    x += nx * entra;
    z += nz * entra;
    final v = vx * nx + vz * nz;
    if (v >= 0) return;
    // El golpe le quita el giro que lo mete más. El de salirse no: si no, quedaba pegado a la valla con el botón apretado.
    if (gira * (nx * cos(rumbo) + nz * sin(rumbo)) <= 0) gira *= .7;
    golpe(-v * blando, nx, nz);
    vx -= (1 + rebote) * v * nx;
    vz -= (1 + rebote) * v * nz;
    final k = 1 - min(tope, roce * -v / max(8, rapidez));
    vx *= k;
    vz *= k;
  }

  /// Rozar una valla frena. Despacio no, para que siempre se pueda salir de ella.
  void _raspa() {
    enValla = true;
    final v = rapidez;
    if (v < 8) return;
    final k = 1 - min(v - 8, HandlingConfig.vallaRaspa * pasoFisica) / v;
    vx *= k;
    vz *= k;
  }

  /// Las orillas de otra calle, y las vallas donde se acaba.
  void _orillasCalle() {
    final q = pista.cruces[calle];
    final (t, u) = pista.enCalle(calle, x, z);
    final e = pista.enLaCalle(calle, t), r = pista.en(pista.rumbo, e), a = rumbo - r;
    final medio = medioAncho * cos(a).abs() + medioLargo * sin(a).abs() * .8;
    // Antes de que se separen, por dentro no hay orilla: ahí está el camino.
    final junta = t < q.cierre * paso2;
    final der = junta && q.lado < 0 ? 1e9 : pista.en(pista.bordeD, e) - medio, izq = junta && q.lado > 0 ? -1e9 : medio - pista.en(pista.bordeI, e);
    final entra = u > der ? u - der : (u < izq ? izq - u : 0.0);
    if (entra > 0) {
      final l = u > der ? -1.0 : 1.0;
      _rebota(cos(r) * l, sin(r) * l, entra, .22, HandlingConfig.vallaRoce, tope: HandlingConfig.vallaTope);
      _raspa();
    }
    final pasa = t + medioLargo * cos(a).abs() + medioAncho * sin(a).abs() - q.fin * paso2 + .4;
    if (pasa > 0) _rebota(-sin(r), cos(r), pasa, .15, .35, blando: .5);
    if (entra > 0 || pasa > 0) _ubicar(s);
  }

  /// Las paredes de la ciudad: la que toque cada punta del auto, y las esquinas de las casas que se le metan de costado.
  void _muros(Ciudad c) {
    var toca = false;
    for (var vez = 0; vez < 4; vez++) {
      final sr = sin(rumbo), cr = cos(rumbo), cerca = c.cerca(x, z);
      var mas = 0.0, nx = 0.0, nz = 0.0;
      Muro? cual;
      for (final (f, l) in const [(medioLargo, medioAncho), (medioLargo, -medioAncho), (-medioLargo, medioAncho), (-medioLargo, -medioAncho)]) {
        final px = x + sr * f + cr * l, pz = z - cr * f + sr * l;
        // La punta está metida en la casa por todas sus paredes: cuenta la que cruzó, la más cercana.
        var menos = 2.0;
        Muro? de;
        for (final m in cerca) {
          final p = -((px - m.ax) * m.nx + (pz - m.az) * m.nz);
          if (p <= 0 || p >= menos || (x - m.ax) * m.nx + (z - m.az) * m.nz <= 0) continue;
          final u = ((px - m.ax) * (m.bx - m.ax) + (pz - m.az) * (m.bz - m.az)) / m.largo;
          if (u < -m.antes || u > m.largo + m.despues) continue;
          menos = p;
          de = m;
        }
        if (de != null && menos > mas) {
          mas = menos;
          nx = de.nx;
          nz = de.nz;
          cual = de;
        }
      }
      if (cual == null) {
        for (final m in cerca) {
          for (final (ex, ez) in [(m.ax, m.az), (m.bx, m.bz)]) {
            final dx = ex - x, dz = ez - z, f = dx * sr - dz * cr, l = dx * cr + dz * sr, a = medioLargo - f.abs(), b = medioAncho - l.abs();
            if (a < .02 || b < .02 || min(a, b) <= mas) continue;
            mas = min(a, b);
            final k = b < a ? (l > 0 ? -1.0 : 1.0) : (f > 0 ? -1.0 : 1.0);
            nx = b < a ? cr * k : sr * k;
            nz = b < a ? sr * k : -cr * k;
          }
        }
      }
      if (mas <= 1e-6) break;
      toca = true;
      final v = -(vx * nx + vz * nz);
      _rebota(nx, nz, mas + 1e-4, .22, HandlingConfig.vallaRoce, tope: HandlingConfig.vallaTope);
      // Rozando, la pared lo endereza; de frente, no.
      if (cual != null && v > .3 && rapidez > 3) {
        final r = atan2(-nz, -nx) + pi; // A lo largo de la pared: la normal, girada.
        var g = (r - rumbo) % pi;
        if (g > pi / 2) g -= pi;
        if (g.abs() < .7) rumbo += g * min(.10, .015 + v * .008);
      }
    }
    if (!toca) return;
    _raspa();
    _ubicar(s);
  }

  void _orillas() {
    if (pista.ciudad case final c?) return _muros(c);
    if (calle >= 0) return _orillasCalle();
    final (ns, nd) = pista.ubicar(x, z, s);
    final r = pista.en(pista.rumbo, ns), a = (rumbo - r);
    // Lo que ocupa a lo ancho según cómo va atravesado.
    final medio = medioAncho * cos(a).abs() + medioLargo * sin(a).abs() * .8;
    final der = pista.en(pista.bordeD, ns) - medio, izq = -pista.en(pista.bordeI, ns) + medio;
    final entra = nd > der ? nd - der : (nd < izq ? izq - nd : 0.0);
    if (entra <= 0) return;
    final l = nd > der ? -1.0 : 1.0, nx = cos(r) * l, nz = sin(r) * l;
    final v = -(vx * nx + vz * nz);
    _rebota(nx, nz, entra, .22, HandlingConfig.vallaRoce, tope: HandlingConfig.vallaTope);
    _raspa();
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
    if (enAire && y > pista.altura(ds, dd) + 1.2) return;
    final t = s ~/ (pasosTrozo * paso2);
    for (var k = max(0, t - 1); k <= t + 1; k++) {
      for (final o in pista.obstaculos(k)) {
        final dx = x - o.x, dz = z - o.z;
        if (dx * dx + dz * dz > 14 || tumbados.contains(o.id)) continue;
        // El punto de la caja del auto más cercano al obstáculo.
        final sr = sin(rumbo), cr = cos(rumbo);
        final pf = (-dx * sr + dz * cr).clamp(-medioLargo, medioLargo), pl = (-dx * cr - dz * sr).clamp(-medioAncho, medioAncho);
        final qx = x + sr * pf + cr * pl - o.x, qz = z - cr * pf + sr * pl - o.z, q = sqrt(qx * qx + qz * qz);
        if (q >= o.radio) continue;
        if (o.tipo.cede) {
          if (rapidez < 2) continue;
          tumbados.add(o.id);
          salenVolando.add((o, vx, vz));
          sucesos.add((Suceso.suelto, rapidez));
          // Una paca se lleva por delante, pero cuesta velocidad y abolla.
          if (o.tipo == TipoObstaculo.paca) golpe(rapidez * .20, q > .05 ? qx / q : -sr, q > .05 ? qz / q : cr);
          final k = switch (o.tipo) { TipoObstaculo.cono => .99, TipoObstaculo.llantas => .9, _ => .74 };
          vx *= k;
          vz *= k;
          continue;
        }
        final largo = sqrt(dx * dx + dz * dz), nx = q > .05 ? qx / q : dx / max(largo, .01), nz = q > .05 ? qz / q : dz / max(largo, .01);
        // Las vallas de tela de una calle cerrada paran el auto, pero son blandas: el golpe es la mitad.
        final tela = o.tipo == TipoObstaculo.cierre, arbol = o.tipo == TipoObstaculo.arbol;
        // Un árbol no devuelve casi nada: el auto se queda ahí, y hay que salir en reversa.
        _rebota(nx, nz, o.radio - q, tela ? .15 : arbol ? .08 : .3, arbol ? .55 : .35, blando: tela ? .5 : 1);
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

/// Quien maneja un auto sin persona. [propia]: qué tan bien lo hace (0 flojo, 1 bueno, 2 casi al límite).
class Chofer {
  Chofer(this.auto, this.propia, int semilla) : _azar = Random(semilla);
  final Auto auto;
  final double propia;

  /// Cuántos metros le lleva la persona (negativo: va detrás). Si se queda atrás arriesga más, y si va muy adelante afloja:
  /// la carrera sigue peleada, con el mismo auto y la misma física que todos.
  double leLleva = 0;
  double get mana => (propia + (leLleva / 150).clamp(-1.4, 1.0) * .8).clamp(0.0, max(2.0, propia));
  final Random _azar;
  final mandos = Mandos();
  double _carril = 0, _cambia = 0, _atras = 0, _trabado = 0, _sinAvanzar = 0, _iba = 0;

  double _despacio = 0;

  /// Por dónde pasar cuando hay algo en el camino: el hueco más cercano de la primera fila que viene.
  double _esquiva(double carril, double v) {
    final p = auto.pista, hasta = auto.s + 16 + v * 1.1;
    double? fila;
    for (var k = 0; k < 2; k++) {
      for (final o in p.obstaculos(auto.s ~/ (pasosTrozo * 2.0) + k)) {
        if (o.tipo == TipoObstaculo.cono || o.s < auto.s - 1 || o.s > hasta || auto.tumbados.contains(o.id)) continue;
        if (o.d.abs() - o.radio > p.ancho[p.muestra(o.s)] + .2 && o.tipo != TipoObstaculo.poste) continue;
        if (fila == null || o.s < fila) fila = o.s;
      }
    }
    _despacio = max(0, _despacio - pasoFisica);
    if (fila == null) return carril;
    final f = fila, w = p.ancho[p.muestra(f)] - .9;
    bool libre(double d) {
      for (var k = 0; k < 2; k++) {
        for (final o in p.obstaculos(auto.s ~/ (pasosTrozo * 2.0) + k)) {
          if (o.tipo != TipoObstaculo.cono && (o.s - f).abs() < 5 && (o.d - d).abs() < o.radio + 1.25 && !auto.tumbados.contains(o.id)) return false;
        }
      }
      return true;
    }

    for (var q = 0.0; q < 2 * w; q += .3) {
      for (final d in [carril + q, carril - q]) {
        if (d.abs() <= w && libre(d)) {
          if ((d - auto.d).abs() > 1.6 && f - auto.s < 30) _despacio = .2;
          return d;
        }
      }
    }
    return 0;
  }

  double _perdido = 0;
  bool _refresca = false;

  /// Por dónde pasar en la ciudad: sin tocar lo que sobresale, y alrededor de la fuente por el lado que ya va.
  double _porLaCiudad(Ciudad c, double s, double carril) {
    if (c.rotonda(s) case (final r, final q)) return ((auto.d.abs() > 1.5 && c.rotonda(auto.s) != null ? auto.d : _carril) < 0 ? -1 : 1) * r.desvio(q);
    final (izq, der) = c.libre;
    var a = 24.0, b = 24.0;
    for (var k = -1; k <= 2; k++) {
      final i = auto.pista.muestra(s) + k;
      if (i < 0 || i >= c.n) continue;
      a = min(a, izq[i]);
      b = min(b, der[i]);
    }
    a = 1.35 - a;
    b -= 1.35;
    return a > b ? (a + b) / 2 : (carril * .4).clamp(a, b);
  }

  void pensar(List<Auto> todos) {
    // Lo empujaron a una calle que no es: vuelve al camino.
    _perdido = auto.calle < 0 ? 0 : _perdido + pasoFisica;
    if (_perdido > 2) auto.reponer();
    final p = auto.pista, v = auto.rapidez;
    _cambia -= pasoFisica;
    if (_cambia < 0) {
      _cambia = 2 + _azar.nextDouble() * 3;
      _carril = (_azar.nextDouble() - .5) * 3.6;
    }
    var carril = _carril;
    // Se abre para pasar al que va adelante.
    for (final o in todos) {
      if (identical(o, auto)) continue;
      final ds = o.s - auto.s;
      if (ds > 0 && ds < 16 && (o.d - auto.d).abs() < 2.4) carril = o.d > 0 ? o.d - 3.0 : o.d + 3.0;
    }
    carril = _esquiva(carril, v);
    final urbe = p.ciudad, mira = urbe == null ? 5.5 + v * .40 : 4.2 + v * .28, adelante = min(p.largo, auto.s + mira), w = p.en(p.ancho, adelante) - 1.1;
    final (tx, _, tz) = p.lugar(adelante, urbe == null ? carril.clamp(-w, w) : _porLaCiudad(urbe, adelante, carril));
    var a = atan2(tx - auto.x, -(tz - auto.z)) - auto.rumbo;
    a = (a + pi) % (2 * pi) - pi;
    // Pide el giro que hace falta y descuenta el que ya lleva, para no pasarse.
    mandos.giro = (a * 3.4 - (auto.gira - 2 * v * sin(a) / mira) * .22).clamp(-1.0, 1.0);
    // La curva más cerrada de las que vienen dice a qué velocidad ir.
    var puede = _despacio > 0 ? 17.0 : 99.0;
    for (var ds = 3.0; ds < 8 + v * 2.6; ds += 4) {
      final i = p.muestra(auto.s + ds), c = p.curva[i].abs() * (urbe == null ? 1 : .8);
      final sup = p.superficie(auto.s + ds, 0), piso = HandlingConfig.agarre * p.etapa.agarre * sup.agarre * auto.neumatico.en(sup, p.lluvia[i], auto.desgaste) * (1 - .16 * p.lluvia[i]);
      final vc = sqrt(piso * (.56 + .20 * mana) / max(c, .0015));
      puede = min(puede, sqrt(vc * vc + 2 * piso * .62 * max(0, ds - 4)));
      // Por el puente angosto se pasa despacio y por el centro.
      if (urbe != null) {
        if (urbe.rotonda(auto.s + ds) case (final r, _)) puede = min(puede, sqrt(piso * (.50 + .20 * mana) * r.vuelta * .8 + 2 * piso * .5 * max(0, ds - 4)));
        continue;
      }
      if (p.ancho[i] < 2.4) puede = min(puede, sqrt(15 * 15 + 2 * piso * .5 * max(0, ds - 6)));
    }
    mandos
      ..acelera = v < puede
      ..frena = v > puede + 1.2
      ..mano = false
      ..turbo = mana > .4 && auto.s > 200 && puede > 38 && v > 22;
    if (auto.turbo <= 0 && v > velocidadMaxima * (.86 + .12 * mana)) mandos.acelera = false;
    // También cuidan el motor y los cauchos gastados; los más arriesgados, menos.
    _refresca = auto.calor > .90 + .03 * mana || _refresca && auto.calor > .78;
    if (_refresca && v > calorFresco - 1 || auto.desgaste >= 1 && auto.reventado < 0 && v > auto.neumatico.revientaDesde * (.88 + .09 * mana)) mandos.acelera = mandos.turbo = false;
    // Enredado con otro o en una orilla: vuelve al camino, como lo haría una persona con su botón.
    _sinAvanzar = auto.avance > _iba + 6 || auto.avance < _iba ? 0 : _sinAvanzar + pasoFisica;
    if (_sinAvanzar == 0) _iba = auto.avance;
    if (_sinAvanzar > 6 && mandos.acelera && !auto.fundido) {
      _sinAvanzar = 0;
      auto.reponer();
    }
    // Trabado contra algo: un poco de reversa.
    _trabado = v < 1.5 && !auto.fundido ? _trabado + pasoFisica : 0;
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
