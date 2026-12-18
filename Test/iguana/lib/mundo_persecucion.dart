part of 'mundo.dart';

/// Mundo 14: la persecución por Barquisimeto. Tres ratas motorizadas (roja, verde y negra) robaron una
/// moto y un teléfono; el jugador los persigue en la patrulla por un laberinto de calles. A cada
/// uno hay que chocarlo [chocesParaCaer] veces. La ciudad está en ciudad.dart y el dibujo en
/// pintor_persecucion.dart.
///
/// Aquí [Mundo.x] y [Mundo.y] son dónde va la patrulla en el plano (la y es la Z del plano), y
/// [Mundo.vx], su velocidad. Todo lo que rueda es un [Movil]: va por una cuadra, de lado a lado, y
/// en los cruces dobla por una curva. Para doblar basta ir hacia ese lado al llegar a la esquina.

/// Velocidad de la patrulla: normal, con turbo y la que lleva al doblar.
const veloPatrulla = 5200.0, veloTurboPatrulla = 7600.0, veloEsquina = 4300.0;

/// Choques que aguanta cada motorizado.
const chocesParaCaer = 3;

/// Medio ancho de la moto, para los choques.
const medioMoto = 130.0;

/// Segundos de la escena del robo: hasta cuándo se quedan los ladrones, cuándo se prende la sirena
/// y cuándo arranca la patrulla.
const huyenRobo = 1.9, sirenaRobo = 2.6, duraRobo = 3.4;

/// Los motorizados que pasan de esta distancia se pierden de vista: el radar solo dice dónde
/// estaban, y se actualiza cada [cadaRadar] segundos.
const vistaRadar = 26000.0, cadaRadar = 4.0;

/// Hasta dónde llega el poder de la patrulla, y cuántos segundos frena al que le pega.
const alcancePatrulla = 13000.0, frenaPoder = 1.7;

/// Mangos que hacen falta para las tres estrellas (en la ciudad hay muchos más).
const mangosPersecucion = 45;

/// Duelo: un miguelito viaja como un disparo con este número.
const tiroMiguelito = 200;

/// Cómo es cada motorizado: su color, qué tanto corre (derecho y en las esquinas), qué tanto
/// esquiva, los segundos que escapa a toda velocidad después de un choque y cuántos aguanta sin
/// cansarse cuando lo tienen cerca.
class Ladron {
  const Ladron(this.nombre, this.color, this.velo, this.esquina, this.agilidad, this.escape, this.aguante);
  final String nombre;
  final int color;
  final double velo, esquina, agilidad, escape, aguante;
}

const ladrones = [
  Ladron('roja', 0xe02c24, 4500, 3500, .25, .9, 5),
  Ladron('verde', 0x22a648, 5100, 4300, .9, 1.4, 6),
  Ladron('negra', 0x24242c, 6000, 4100, .5, 2.2, 8),
];

/// Algo que rueda por las calles: va del cruce (i, j) hacia el rumbo [d] y ya recorrió [s]. En la
/// esquina dobla por una curva de (_ax, _az) a (_bx, _bz).
class Movil {
  Movil(this.i, this.j, this.d, this.s, this.lado);
  int i, j, d;
  double s, lado, velo = 0;

  /// El giro: cuánto lleva (0 a 1; negativo = va derecho), hacia dónde sale y la curva.
  double giro = -1;
  int sale = 0;
  double _ladoFin = 0, _largoCurva = 1;
  double _ax = 0, _az = 0, _cx = 0, _cz = 0, _bx = 0, _bz = 0;

  /// El lado por el que va a salir de la curva.
  double get ladoSalida => _ladoFin;

  /// La media vuelta: segundos que lleva (negativo = no) y hacia qué lado.
  double vuelta = -1, _rumbo0 = 0;
  int ladoVuelta = 1;

  /// Ya decidió qué hacer en el cruce que viene.
  bool decidido = false;

  /// Dónde está en el plano y hacia dónde mira (0 = norte, en radianes).
  double x = 0, z = 0, rumbo = 0;

  static const duraVuelta = .75;
  static double senRumbo(int d) => const [0.0, 1.0, 0.0, -1.0][d];
  static double cosRumbo(int d) => const [1.0, 0.0, -1.0, 0.0][d];
  static double _suave(double u) => u * u * (3 - 2 * u);

  void ubicar(Ciudad c) {
    if (giro >= 0) {
      final u = giro.clamp(0.0, 1.0), q = 1 - u;
      x = _ax * q * q + 2 * _cx * u * q + _bx * u * u;
      z = _az * q * q + 2 * _cz * u * q + _bz * u * u;
      rumbo = atan2((_cx - _ax) * q + (_bx - _cx) * u, (_cz - _az) * q + (_bz - _cz) * u);
      return;
    }
    final f = senRumbo(d), g = cosRumbo(d);
    x = c.xs[i] + f * s + g * lado;
    z = c.zs[j] + g * s - f * lado;
    rumbo = vuelta >= 0 ? _rumbo0 + ladoVuelta * pi * _suave((vuelta / duraVuelta).clamp(0.0, 1.0)) : d * pi / 2;
  }

  /// Empieza a doblar hacia [nuevo] en el cruce que tiene delante, si todavía alcanza.
  bool doblar(Ciudad c, int nuevo, double ladoFinal) {
    final a = i + Ciudad.pasoI[d], b = j + Ciudad.pasoJ[d], derecha = nuevo == (d + 1) % 4;
    final falta = c.largo(i, j, d) - s, medio = c.medio(a, b, nuevo) - 320;
    final l = ladoFinal.clamp(-medio, medio);
    if (falta - (derecha ? l : -l) < 250) return false;
    final r = c.radio(a, b), nx = c.xs[a], nz = c.zs[b];
    final f = senRumbo(d), g = cosRumbo(d), f2 = senRumbo(nuevo), g2 = cosRumbo(nuevo);
    _ax = nx - f * falta + g * lado;
    _az = nz - g * falta - f * lado;
    _bx = nx + f2 * r + g2 * l;
    _bz = nz + g2 * r - f2 * l;
    // Donde se cortan las dos líneas: así la curva entra y sale derecha.
    _cx = nx + g * lado + g2 * l;
    _cz = nz - f * lado - f2 * l;
    double entre(double x1, double z1, double x2, double z2) => sqrt((x2 - x1) * (x2 - x1) + (z2 - z1) * (z2 - z1));
    _largoCurva = max(400, (2 * entre(_ax, _az, _bx, _bz) + entre(_ax, _az, _cx, _cz) + entre(_cx, _cz, _bx, _bz)) / 3);
    _ladoFin = l;
    sale = nuevo;
    giro = 0;
    return true;
  }

  /// Avanza [paso]. [cruzar] decide al llegar a cada esquina (puede llamar a [doblar]).
  void andar(Ciudad c, double paso, void Function(double falta) cruzar) {
    if (giro >= 0) {
      giro += paso / _largoCurva;
      if (giro >= 1) {
        i += Ciudad.pasoI[d];
        j += Ciudad.pasoJ[d];
        d = sale;
        s = c.radio(i, j) + (giro - 1) * _largoCurva;
        lado = _ladoFin;
        giro = -1;
        decidido = false;
      }
    } else {
      s += paso;
      final l = c.largo(i, j, d), a = i + Ciudad.pasoI[d], b = j + Ciudad.pasoJ[d], falta = l - s;
      if (falta < c.radio(a, b)) cruzar(falta);
      if (giro < 0 && vuelta < 0 && s >= l) {
        // Pasa derecho a la cuadra que sigue.
        s -= l;
        i = a;
        j = b;
        decidido = false;
      }
    }
    ubicar(c);
  }

  /// Da media vuelta ahí mismo.
  void voltear() {
    if (giro >= 0 || vuelta >= 0) return;
    vuelta = 0;
    _rumbo0 = d * pi / 2;
    // Gira hacia el lado en que está: del otro hay más espacio (la cámara pasa por ahí).
    ladoVuelta = lado > 0 ? 1 : -1;
  }

  void seguirVuelta(Ciudad c, double dt) {
    vuelta += dt;
    if (vuelta >= duraVuelta) {
      s = c.largo(i, j, d) - s;
      i += Ciudad.pasoI[d];
      j += Ciudad.pasoJ[d];
      d = (d + 2) % 4;
      lado = -lado;
      vuelta = -1;
      decidido = false;
    }
    ubicar(c);
  }

  /// Se pone en la calle más cercana a (px, pz), mirando más o menos hacia [r].
  void enganchar(Ciudad c, double px, double pz, double r) {
    var mejor = double.infinity;
    for (var a = 0; a < c.columnas; a++) {
      for (var b = 0; b < c.filas; b++) {
        for (var k = 0; k < 4; k++) {
          if (!c.calle(a, b, k)) continue;
          final f = senRumbo(k), g = cosRumbo(k), dx = px - c.xs[a], dz = pz - c.zs[b];
          final va = dx * f + dz * g, q = va.clamp(0.0, c.largo(a, b, k) - 1), l = dx * g - dz * f;
          final lejos = (va - q) * (va - q) + l * l + (1 - cos(r - k * pi / 2)) * 4e6;
          if (lejos >= mejor) continue;
          mejor = lejos;
          final m = c.medio(a, b, k) - 320;
          i = a;
          j = b;
          d = k;
          s = q;
          lado = l.clamp(-m, m);
        }
      }
    }
    giro = vuelta = -1;
    decidido = false;
    ubicar(c);
  }
}

/// Un motorizado.
class Motorizado extends Movil {
  Motorizado(this.n, super.i, super.j, super.d, super.s, super.lado) : base = lado;
  final int n;
  Ladron get tipo => ladrones[n];
  int vida = chocesParaCaer;

  /// robo (la escena del principio), corre o preso (ya cayó).
  String estado = 'robo';

  /// Segundos: desde que cayó, tambaleándose, escapando a toda velocidad, frenado por el poder,
  /// con la patrulla cerca (se cansa) y cansado.
  double cae = 0, tambalea = 0, escapa = 0, frenado = 0, cerca = 0, cansado = 0;

  /// Por qué lado de la calle prefiere ir, y cuándo lo cambia.
  double base, cambia = 1;

  /// Cuándo fue el último choque de este jugador (en línea, para saber de quién es).
  double tocada = -99;
  double t = 0, tira = 5;

  /// La última vez que el radar lo vio.
  double vistoX = 0, vistoZ = 0;
  bool aLaVista = true;

  /// Todavía va con los otros, disparado por la avenida: se separan en [Ciudad.separan].
  bool juntos = true;
  bool get libre => estado != 'preso';
}

/// Carro o autobús del tráfico.
class Vecino extends Movil {
  Vecino(this.tipo, this.color, super.i, super.j, super.d, super.s, super.lado, this.crucero);

  /// 0 carro, 1 autobús.
  final int tipo, color;

  /// Su velocidad normal.
  final double crucero;
  double get medio => tipo == 1 ? medioBus : medioCarro;
  double get largo => tipo == 1 ? largoBus : largoCarro;

  /// Segundos desde que lo chocaron (negativo = anda bien), y hacia dónde sale girando.
  double choca = -1;
  int gira = 1;
}

/// Los miguelitos que tira el motorizado negro.
class Miguelito {
  Miguelito(this.x, this.z);
  final double x, z;
  double t = 0;
  bool pisado = false;
}

class TiroPatrulla {
  TiroPatrulla(this.x, this.z, this.h, this.rumbo, this.blanco, this.poder);
  double x, z, rumbo, t = 0;
  final double h;
  final Motorizado? blanco;
  final Poder poder;
  bool fin = false;
}

class Persecucion {
  Persecucion(this.ciudad, Random rnd) : yo = Movil(ciudad.salida.$1, ciudad.salida.$2, ciudad.salida.$3, 3200, 500) {
    yo.ubicar(ciudad);
    final (i, j, d) = ciudad.salida;
    for (var n = 0; n < ladrones.length; n++) {
      final m = Motorizado(n, i, j, d, 6900 + n * 520, const [-450.0, 120.0, 620.0][n])..ubicar(ciudad);
      m
        ..vistoX = m.x
        ..vistoZ = m.z;
      motos.add(m);
    }
    for (final (i, j, d, u, l) in ciudad.huecos) {
      final h = Movil(i, j, d, ciudad.largo(i, j, d) * u, l)..ubicar(ciudad);
      huecos.add((h.x, h.z));
    }
    // El tráfico, repartido por toda la ciudad (no al frente de la salida).
    const colores = [0xf4f4f0, 0x2a4a8a, 0xc82a2a, 0x8a8e96, 0x2a8a5a, 0xf2c030];
    for (var i = 0; i < ciudad.columnas; i++) {
      for (var j = 0; j < ciudad.filas; j++) {
        for (var d = 0; d < 4; d++) {
          if (!ciudad.calle(i, j, d) || rnd.nextDouble() > .42) continue;
          if (j == ciudad.salida.$2 && i <= ciudad.salida.$1 + 1) continue;
          final tipo = rnd.nextDouble() < .16 ? 1 : 0;
          final v = Vecino(tipo, colores[rnd.nextInt(colores.length)], i, j, d, ciudad.largo(i, j, d) * (.25 + rnd.nextDouble() * .5), ladoVecino(ciudad, i, j, d), 1900 + rnd.nextDouble() * 900);
          vecinos.add(
            v
              ..velo = v.crucero
              ..ubicar(ciudad),
          );
        }
      }
    }
  }
  final Ciudad ciudad;
  final Movil yo;
  final motos = <Motorizado>[];
  final vecinos = <Vecino>[];
  final huecos = <(double, double)>[];
  final miguelitos = <Miguelito>[];
  final tiros = <TiroPatrulla>[];

  /// Por dónde va el tráfico: por su derecha.
  static double ladoVecino(Ciudad c, int i, int j, int d) => c.medio(i, j, d) * .42;

  /// Segundos desde el último golpe (para sacudir la patrulla), y cuánto se inclina al girar.
  double golpe = 0, inclina = 0;

  /// Segundos con un caucho espichado (va más lento), y hasta que se pueda pisar otro hueco.
  double espichado = 0, _salvo = 0;
  bool botonAntes = false, enBorde = false;
  double _frenado = 0, _sirenaT = 0;

  /// La sirena está prendida.
  bool sirena = false;

  /// El motorizado al que va a ir el próximo disparo, y el más cercano.
  Motorizado? apuntado, cerca;

  /// El cruce que viene: cuánto falta, qué salidas tiene (izquierda, derecho, derecha) y por cuál
  /// se llega más rápido al motorizado más cercano.
  double faltaCruce = 1e9;
  List<bool> salidas = const [false, false, false];
  int sugiere = 1;
  final avisados = <String>{};

  /// Los que faltan por atrapar.
  int get libres => motos.where((m) => m.libre).length;

  static double distancia(Movil a, Movil b) => sqrt((a.x - b.x) * (a.x - b.x) + (a.z - b.z) * (a.z - b.z));
}

extension PersecucionMundo on Mundo {
  void _crearPersecucion() {
    final k = persecucion!, c = k.ciudad;
    for (final (i, j, d, l, n) in c.mangos) {
      for (var q = 0; q < n; q++) {
        final m = Movil(i, j, d, c.largo(i, j, d) / 2 + (q - (n - 1) / 2) * 700, l)..ubicar(c);
        mangos.add(Mango(m.x, m.z));
      }
    }
    for (final (i, j, d, l) in c.dorados) {
      final m = Movil(i, j, d, c.largo(i, j, d) * .25, l)..ubicar(c);
      mangos.add(Mango(m.x, m.z, dorado: true));
    }
    x = puntoX = k.yo.x;
    y = puntoY = k.yo.z;
  }

  void _perseguir(double dt) {
    final k = persecucion!;
    k.golpe = max(0, k.golpe - dt);
    k.espichado = max(0, k.espichado - dt);
    k._salvo = max(0, k._salvo - dt);
    fase += dt;
    if (muerto >= 0) {
      // Se detiene echando humo. Si lleva al Fénix, [_renacer] lo levanta.
      vx = 0;
      if (!resucitando && (muerto += dt) > 1.5) _revivir();
    } else {
      _escudo(dt);
      invul -= dt;
      recarga -= dt;
      _manejar(k, dt);
    }
    _sonarSirena(k, dt);
    _trafico(k, dt);
    for (final m in k.motos) {
      _relojesMoto(m, dt);
      if (!enemigosRemotos) _motorizado(k, m, dt);
    }
    if (muerto < 0 && !gano) _chocarMotos(k);
    for (final g in k.miguelitos) {
      g.t += dt;
    }
    k.miguelitos.removeWhere((g) => g.pisado || g.t > 25);
    _radar(k, dt);
    _dispararPatrulla(k, dt);
  }

  // ------------------------------------------------------------ La patrulla

  void _manejar(Persecucion k, double dt) {
    final c = k.ciudad, yo = k.yo, e = entrada;
    final pulso = e.saltoPulsado || (e.salto && !k.botonAntes);
    k.botonAntes = e.salto;
    e.saltoPulsado = false;
    if (tiempo < duraRobo) {
      vx = 0;
      return;
    }
    final quiere = (e.der ? 1 : 0) - (e.izq ? 1 : 0);
    k.inclina += (quiere - k.inclina) * min(1.0, dt * 8);
    if (yo.vuelta >= 0) {
      vx = max(0, vx - frenaCamion * dt);
      yo.seguirVuelta(c, dt);
    } else {
      final frena = e.abajo && !gano, turbo = e.arriba || e.turbo;
      var meta = gano
          ? 0.0
          : turbo
          ? veloTurboPatrulla
          : veloPatrulla;
      if (yo.giro >= 0) meta = min(meta, veloEsquina);
      if (k.espichado > 0) meta = min(meta, 2800);
      if (frena) {
        vx = max(0, vx - 11000 * dt);
      } else {
        vx += (meta - vx).clamp(-(yo.giro >= 0 ? 14000 : 6000) * dt, (turbo ? 4600 : 3400) * dt);
      }
      // Detenido y con la palanca hacia abajo un momento: media vuelta. El botón la da de una vez.
      k._frenado = frena && vx < 60 ? k._frenado + dt : 0;
      if ((pulso || k._frenado > .35) && !gano && yo.giro < 0) {
        k._frenado = -1e9; // Para dar otra hay que soltar el freno.
        yo.voltear();
        sonar('frenazo');
      }
      if (yo.giro < 0 && yo.vuelta < 0) _deLado(k, quiere, dt);
      if (yo.vuelta < 0) yo.andar(c, vx * dt, (falta) => _esquina(k, quiere, falta));
    }
    x = yo.x;
    y = yo.z;
    _guia(k);
    _mangosPatrulla(k);
    _baches(k);
  }

  void _deLado(Persecucion k, int quiere, double dt) {
    final yo = k.yo, medio = k.ciudad.medio(yo.i, yo.j, yo.d) - 330;
    yo.lado += quiere * giroCamion * dt * (.35 + .65 * min(1.0, vx / veloPatrulla));
    if (yo.lado.abs() > medio) {
      yo.lado = yo.lado.sign * medio;
      if (!k.enBorde && vx > 2500) {
        k.enBorde = true;
        sonar('golpe');
        temblor = max(temblor, .1);
      }
      // Rozando el brocal pierde velocidad.
      vx = max(0, vx - vx * .5 * dt);
    } else if (yo.lado.abs() < medio - 80) {
      k.enBorde = false;
    }
  }

  /// En la esquina: dobla si va hacia ese lado; si la calle se acaba, dobla a juro.
  void _esquina(Persecucion k, int quiere, double falta) {
    if (falta <= 0) return;
    final c = k.ciudad, yo = k.yo, a = yo.i + Ciudad.pasoI[yo.d], b = yo.j + Ciudad.pasoJ[yo.d];
    final sigue = c.calle(a, b, yo.d), medio = c.medio(yo.i, yo.j, yo.d);
    int hacia(int q) => (yo.d + (q > 0 ? 1 : 3)) % 4;
    bool hay(int q) => c.calle(a, b, hacia(q));
    void dobla(int q) {
      // Sale por su lado de la calle nueva.
      if (yo.doblar(c, hacia(q), c.medio(a, b, hacia(q)) * .25) && vx > 3500) sonar('frenazo');
    }

    // Con calle al frente hay que ir por ese lado: así, apuntarle a una moto no lo hace doblar.
    if (quiere != 0 && hay(quiere) && (!sigue || yo.lado * quiere > medio * .22)) return dobla(quiere);
    // No hay calle al frente: en el último momento dobla hacia donde va la flecha.
    if (sigue || falta > medio * .55 + 450) return;
    final flecha = k.sugiere - 1;
    dobla(flecha != 0 && hay(flecha) ? flecha : hay(1) ? 1 : -1);
  }

  /// Qué salidas tiene el cruce que viene y cuál lleva al motorizado más cercano.
  void _guia(Persecucion k) {
    final c = k.ciudad, yo = k.yo;
    Motorizado? cerca;
    for (final m in k.motos) {
      if (m.libre && (cerca == null || Persecucion.distancia(yo, m) < Persecucion.distancia(yo, cerca))) cerca = m;
    }
    k.cerca = cerca;
    if (yo.giro >= 0 || yo.vuelta >= 0) {
      k.faltaCruce = 1e9;
      return;
    }
    final a = yo.i + Ciudad.pasoI[yo.d], b = yo.j + Ciudad.pasoJ[yo.d];
    k
      ..faltaCruce = c.largo(yo.i, yo.j, yo.d) - yo.s
      ..salidas = [c.calle(a, b, (yo.d + 3) % 4), c.calle(a, b, yo.d), c.calle(a, b, (yo.d + 1) % 4)];
    k.sugiere = k.salidas[1]
        ? 1
        : k.salidas[2]
        ? 2
        : 0;
    if (cerca == null) return;
    final p = cerca.i + Ciudad.pasoI[cerca.d], q = cerca.j + Ciudad.pasoJ[cerca.d], n = c.cuadrasA(p, q);
    var mejor = 1e9;
    for (final o in const [1, 2, 0]) {
      if (!k.salidas[o]) continue;
      final d = (yo.d + 3 + o) % 4;
      // Si va justo por esa cuadra, es esa; si no, la que lo acerca al cruce adonde va.
      final ahi = (cerca.i == a && cerca.j == b && cerca.d == d) || (p == a && q == b && cerca.d == (d + 2) % 4);
      final costo = ahi ? -1.0 : n[a + Ciudad.pasoI[d]][b + Ciudad.pasoJ[d]].toDouble();
      if (costo < mejor) {
        mejor = costo;
        k.sugiere = o;
      }
    }
  }

  /// Dónde queda (px, pz) visto desde la patrulla: cuánto adelante de su cola y cuánto a la derecha.
  (double, double) _desdePatrulla(double px, double pz) {
    final r = persecucion!.yo.rumbo, f = sin(r), g = cos(r), dx = px - x, dz = pz - y;
    return (dx * f + dz * g, dx * g - dz * f);
  }

  void _mangosPatrulla(Persecucion k) {
    final iman = mejoras.contains('iman') ? 160 : 0;
    for (final (n, m) in mangos.indexed) {
      if (m.tomado || (m.x - x).abs() > 1800 || (m.y - y).abs() > 1800) continue;
      final (da, dl) = _desdePatrulla(m.x, m.y);
      if (da < -100 || da > 1000 || dl.abs() > 420 + iman) continue;
      m.tomado = true;
      if (enLinea) reclamos.add('m$n');
      sonar(m.dorado ? 'vida' : 'mango');
      if (m.dorado) {
        _avisar(_sumarVida() ? '¡Mango dorado! +1 vida' : '¡Ya tienes $maxVidas vidas!');
      } else if (++cuentaMangos % mangosPorVida == 0 && _sumarVida()) {
        sonar('vida');
        _avisar('¡$mangosPorVida mangos! +1 vida');
      }
    }
  }

  void _baches(Persecucion k) {
    if (k._salvo > 0 || vx < 600) return;
    for (final (hx, hz) in k.huecos) {
      if ((hx - x).abs() > 1500 || (hz - y).abs() > 1500) continue;
      final (da, dl) = _desdePatrulla(hx, hz);
      if (da < 0 || da > 950 || (dl.abs() - ladoRueda).abs() > 130 + anchoRueda) continue;
      k
        ..golpe = .4
        .._salvo = 1;
      sonar('golpe');
      temblor = max(temblor, .25);
      // Solo frena: aquí lo importante es manejar.
      vx *= .7;
      if (k.avisados.add('hueco')) _avisar('¡Cuidado con los huecos!');
      return;
    }
    for (final g in k.miguelitos) {
      final (da, dl) = _desdePatrulla(g.x, g.z);
      if (da < 0 || da > 1000 || dl.abs() > medioCamion + 60) continue;
      g.pisado = true;
      k
        ..golpe = .4
        ..espichado = 1.6
        .._salvo = 1;
      sonar('roto');
      _danar(.5);
      _avisar('¡Miguelitos! Esquívalos');
      return;
    }
  }

  void _sonarSirena(Persecucion k, double dt) {
    if (!k.sirena && tiempo >= sirenaRobo && !gano) {
      k.sirena = true;
      _avisar('¡Atrápalas! Choca 3 veces a cada rata');
      avisoT = 3.5;
    }
    if (gano) k.sirena = false;
    if (!k.sirena || muerto >= 0 || (k._sirenaT -= dt) > 0) return;
    k._sirenaT = 4.2;
    sonar('sirena');
  }

  /// Al revivir: en la misma calle, detenido.
  void _revivirPatrulla() {
    final k = persecucion!;
    vx = 0;
    k
      ..golpe = 0
      ..espichado = 0
      .._salvo = 2;
    x = puntoX = k.yo.x;
    y = puntoY = k.yo.z;
  }

  // ------------------------------------------------------------ Los motorizados

  void _relojesMoto(Motorizado m, double dt) {
    m.t += dt;
    m.tambalea = max(0, m.tambalea - dt);
    m.escapa = max(0, m.escapa - dt);
    m.frenado = max(0, m.frenado - dt);
    m.cansado = max(0, m.cansado - dt);
    if (m.libre) return;
    m.cae += dt;
    // En línea, si los dos la chocan casi a la vez puede caer sin que nadie la reclame: se la
    // queda el que la acaba de chocar; si no fue ninguno, cuenta como presa y ya.
    final mia = tiempo - m.tocada < 6;
    if (enLinea && !gano && !postes[m.n].listo && m.cae > (mia ? .8 : 2.5)) {
      mia ? _capturado(m.n) : postes[m.n].listo = true;
      _todosPresos();
    }
  }

  /// El que lo persigue más de cerca, este jugador o el rival del duelo: (x, z, distancia).
  (double, double, double) _perseguidor(Motorizado m) {
    double a(double px, double pz) => sqrt((m.x - px) * (m.x - px) + (m.z - pz) * (m.z - pz));
    final d = a(x, y), r = rival;
    if (r != null && (muerto >= 0 || a(r.x, r.y) < d)) return (r.x, r.y, a(r.x, r.y));
    return (x, y, d);
  }

  void _motorizado(Persecucion k, Motorizado m, double dt) {
    final c = k.ciudad, l = m.tipo;
    if (!m.libre) {
      // Resbala un poco y se queda ahí.
      m.velo = max(0, m.velo - 5200 * dt);
      if (m.velo > 0 && m.vuelta < 0) m.andar(c, m.velo * dt, (_) => _elegir(k, m));
      return;
    }
    if (m.estado == 'robo') {
      if (tiempo < huyenRobo + m.n * .18) return;
      m.estado = 'corre';
      if (m.n == 0) sonar('moto');
    }
    final (px, pz, dist) = _perseguidor(m);
    // Con la patrulla encima se van cansando: después de un rato bajan la velocidad.
    if (dist < 9000) {
      m.cerca += dt;
      if (m.cerca > l.aguante) {
        m
          ..cerca = 0
          ..cansado = 4.5;
      }
    } else {
      m.cerca = max(0, m.cerca - dt * .5);
    }
    // Al principio salen disparados; si nadie los persigue, se confían y van despacio.
    final salida = m.juntos;
    var meta = m.tambalea > 0
        ? 2600.0
        : salida
        ? 6700.0 + m.n * 300
        : m.escapa > 0
        ? l.velo * 1.28
        : m.cansado > 0
        ? l.velo * .72
        : dist > vistaRadar
        ? 2300.0
        : dist > 13000
        ? 3400.0
        : l.velo;
    if (m.frenado > 0) meta *= .5;
    if (m.giro >= 0) meta = min(meta, l.esquina * (salida ? 1.3 : 1));
    if (gano) meta = 0;
    m.velo += (meta - m.velo).clamp(-9000 * dt, 5200 * dt);
    if (m.vuelta >= 0) {
      m.velo = 900;
      m.seguirVuelta(c, dt);
      return;
    }
    if (m.giro < 0) {
      _carrilMoto(k, m, dt);
      // Si le salen de frente, da la vuelta.
      final f = Movil.senRumbo(m.d), g = Movil.cosRumbo(m.d), da = (px - m.x) * f + (pz - m.z) * g;
      final lugar = m.s > 3000 && c.largo(m.i, m.j, m.d) - m.s > 4500;
      if (!salida && lugar && m.tambalea <= 0 && dist < 5200 && dist > 1500 && da > dist * .9 && rnd.nextDouble() < dt * (1 + l.agilidad * 3)) {
        m.voltear();
        return;
      }
    }
    m.andar(c, m.velo * dt, (_) => _elegir(k, m));
    // El negro tira miguelitos cuando lo llevan cerca.
    if (m.n == 2 && m.giro < 0 && dist < 7000 && dist > 1800 && (m.tira -= dt) <= 0) {
      m.tira = 6 + rnd.nextDouble() * 4;
      k.miguelitos.add(Miguelito(m.x, m.z));
      sonar('lanza');
      if (enLinea) tiros.add([m.x.round(), m.z.round(), 0, 0, tiroMiguelito]);
    }
  }

  /// De lado a lado: cambia de carril cada tanto (el verde, a cada rato) y esquiva los carros.
  void _carrilMoto(Persecucion k, Motorizado m, double dt) {
    final l = m.tipo, medio = k.ciudad.medio(m.i, m.j, m.d) - 260;
    if ((m.cambia -= dt) <= 0) {
      m
        ..cambia = (2.6 - l.agilidad * 1.9) * (.6 + rnd.nextDouble())
        ..base = (rnd.nextDouble() - .5) * 2 * (medio - 190) * (.45 + l.agilidad * .5);
    }
    var lado = m.base;
    final f = Movil.senRumbo(m.d), g = Movil.cosRumbo(m.d);
    for (final v in k.vecinos) {
      if (v.choca >= 0 || (v.x - m.x).abs() > 4000 || (v.z - m.z).abs() > 4000) continue;
      final dx = v.x - m.x, dz = v.z - m.z, da = dx * f + dz * g, dl = m.lado + dx * g - dz * f;
      if (da < -v.largo || da > 3800 || (dl - lado).abs() > v.medio + 260) continue;
      lado = dl + (dl > 0 ? -1 : 1) * (v.medio + 330);
    }
    final rapidez = (900 + l.agilidad * 1100) * dt;
    m.lado += (lado.clamp(-medio, medio) - m.lado).clamp(-rapidez, rapidez);
  }

  /// Por dónde sigue un motorizado en la esquina: casi siempre, lejos de quien lo persigue.
  void _elegir(Persecucion k, Motorizado m) {
    if (m.decidido) return;
    m.decidido = true;
    final c = k.ciudad, a = m.i + Ciudad.pasoI[m.d], b = m.j + Ciudad.pasoJ[m.d];
    final (px, pz, _) = _perseguidor(m);
    final separa = m.juntos && (a, b) == c.separan, derecho = m.juntos && !separa && c.calle(a, b, m.d);
    if (!derecho) m.juntos = false;
    if (separa) m.escapa = 2;
    var mejor = double.negativeInfinity, va = -1;
    for (final o in const [0, 1, 3]) {
      final d = (m.d + o) % 4;
      if (!c.calle(a, b, d)) continue;
      final dx = c.xs[a + Ciudad.pasoI[d]] - px, dz = c.zs[b + Ciudad.pasoJ[d]] - pz;
      var v = sqrt(dx * dx + dz * dz) + rnd.nextDouble() * (9000 + 16000 * m.tipo.agilidad);
      if (o != 0) v += 5000 * m.tipo.agilidad;
      // No se amontonan: cada uno busca su calle.
      for (final otro in k.motos) {
        if (otro != m && otro.libre && otro.i == a && otro.j == b && otro.d == d) v -= 16000;
      }
      // Salen juntos por la avenida hasta donde se separa cada uno por su lado.
      if (derecho ? o == 0 : separa && o == const [1, 3, 0][m.n]) v += 1e6;
      if (v > mejor) {
        mejor = v;
        va = d;
      }
    }
    if (va != m.d && va >= 0) m.doblar(c, va, (rnd.nextDouble() - .5) * 2 * (c.medio(a, b, va) - 500));
    if (m.giro < 0 && !c.calle(a, b, m.d)) m.voltear(); // Nunca se sale de la calle.
  }

  void _chocarMotos(Persecucion k) {
    if (tiempo < duraRobo) return;
    for (final m in k.motos) {
      if (!m.libre || m.estado == 'robo') continue;
      final (da, dl) = _desdePatrulla(m.x, m.z);
      if (da < 250 || da > largoCamion + 120 || dl.abs() > medioCamion + medioMoto) continue;
      if (m.tambalea > 0 || m.escapa > 0) {
        // Recién golpeado: solo lo empuja.
        vx = min(vx, max(m.velo, 1500));
        continue;
      }
      if (vx < 900) continue;
      _golpearMoto(k, m, mio: true);
      vx *= .72;
      k.golpe = .35;
    }
  }

  void _golpearMoto(Persecucion k, Motorizado m, {required bool mio}) {
    m
      ..vida -= 1
      ..tambalea = .55
      ..escapa = .55 + m.tipo.escape
      ..cerca = 0
      ..cansado = 0
      ..velo = max(m.velo, vx * .95);
    if (mio) {
      m.tocada = tiempo;
      corazones = min(corazones + .5, maxCorazones.toDouble());
      temblor = max(temblor, .3);
      sonar('golpe');
      sonar('roto');
      if (enemigosRemotos) golpes.add((m.n, 1));
    }
    if (m.vida > 0) {
      if (mio) _avisar(m.vida == 1 ? '¡Uno más y cae la rata ${m.tipo.nombre}!' : '¡Le diste a la rata ${m.tipo.nombre}! Faltan ${m.vida}');
      return;
    }
    _apresar(m);
    if (!mio) return;
    if (!postes[m.n].listo) _capturado(m.n);
    _todosPresos();
  }

  void _apresar(Motorizado m) {
    if (!m.libre) return;
    m
      ..vida = 0
      ..estado = 'preso'
      ..cae = 0;
  }

  /// Lo atrapó este jugador: objetivo cumplido.
  void _capturado(int n) {
    postes[n].listo = true;
    if (enLinea) reclamos.add('c$n');
    corazones = maxCorazones;
    reparados++;
    final todos = listos == postes.length;
    bombillos += todos ? 5 : 1;
    sonar('jaula');
    sonar('libre');
    _avisar(todos ? nivel.avisoTodos : '¡Rata ${ladrones[n].nombre} capturada! +1 crédito');
  }

  void _todosPresos() {
    if (gano || listos < postes.length) return;
    gano = true;
    sonar('victoria');
    _avisar(nivel.exito);
    avisoT = 4;
  }

  /// Duelo: el rival atrapó al motorizado [n].
  void _presoDelRival(int n) {
    postes[n].listo = true;
    _apresar(persecucion!.motos[n]);
    _todosPresos();
  }

  /// Duelo, el anfitrión: el rival chocó (fuerza 1) o frenó con su poder (0) a un motorizado.
  void _golpeRivalMoto(int n, int fuerza) {
    final k = persecucion!;
    if (n < 0 || n >= k.motos.length || !k.motos[n].libre) return;
    fuerza > 0 ? _golpearMoto(k, k.motos[n], mio: false) : k.motos[n].frenado = frenaPoder;
  }

  /// Duelo, el invitado: dónde está cada motorizado según el anfitrión.
  void motoRemota(int n, double mx, double mz, double rumbo, double velo, int vida, String estado) {
    final k = persecucion!;
    if (n < 0 || n >= k.motos.length) return;
    final m = k.motos[n]
      ..enganchar(k.ciudad, mx, mz, rumbo)
      ..x = mx
      ..z = mz
      ..rumbo = rumbo
      ..velo = velo;
    if (!m.libre) return;
    if (estado == 'preso') return _apresar(m);
    m.estado = estado;
    // La vida solo baja: los choques de aquí ya se descontaron antes de que el anfitrión los cuente.
    if (vida < m.vida && vida > 0) {
      m
        ..vida = vida
        ..tambalea = .55
        ..escapa = .55 + m.tipo.escape;
    }
  }

  void _radar(Persecucion k, double dt) {
    final pulso = (tiempo / cadaRadar).floor() != ((tiempo - dt) / cadaRadar).floor();
    for (final m in k.motos) {
      m.aLaVista = !m.libre || Persecucion.distancia(k.yo, m) < vistaRadar;
      if (!m.aLaVista && !pulso) continue;
      m
        ..vistoX = m.x
        ..vistoZ = m.z;
    }
  }

  // ------------------------------------------------------------ El tráfico

  void _trafico(Persecucion k, double dt) {
    for (final v in k.vecinos) {
      if (v.choca >= 0) {
        _vecinoChocado(k, v, dt);
        continue;
      }
      final c = k.ciudad, f = Movil.senRumbo(v.d), g = Movil.cosRumbo(v.d);
      var meta = v.crucero, lado = Persecucion.ladoVecino(c, v.i, v.j, v.d);
      // Con la sirena cerca se orillan y dejan pasar.
      if (k.sirena && v.giro < 0) {
        final dx = x - v.x, dz = y - v.z, da = dx * f + dz * g, dl = dx * g - dz * f;
        if (da.abs() < 7500 && dl.abs() < 2600) {
          lado = c.medio(v.i, v.j, v.d) - v.medio - 120;
          meta *= .6;
        }
      }
      // No se montan encima del que va adelante.
      for (final o in k.vecinos) {
        if (o == v || o.d != v.d || (o.x - v.x).abs() > 3500 || (o.z - v.z).abs() > 3500) continue;
        final dx = o.x - v.x, dz = o.z - v.z, da = dx * f + dz * g;
        if (da > 0 && da < v.largo + 1400 && (dx * g - dz * f).abs() < 500) meta = min(meta, o.velo * .8);
      }
      if (v.giro >= 0) meta = min(meta, 1700);
      v.velo += (meta - v.velo).clamp(-4000 * dt, 1800 * dt);
      if (v.giro < 0) v.lado += (lado - v.lado).clamp(-900 * dt, 900 * dt);
      v.andar(c, v.velo * dt, (_) {
        if (v.decidido) return;
        v.decidido = true;
        final a = v.i + Ciudad.pasoI[v.d], b = v.j + Ciudad.pasoJ[v.d];
        final ops = [for (final o in const [0, 0, 1, 3]) if (c.calle(a, b, (v.d + o) % 4)) (v.d + o) % 4];
        final va = ops[rnd.nextInt(ops.length)];
        if (va != v.d) v.doblar(c, va, Persecucion.ladoVecino(c, a, b, va));
      });
      if (muerto < 0 && !gano && tiempo > duraRobo) _chocarVecino(k, v);
    }
  }

  /// Sale resbalando, y al rato (lejos de la patrulla) vuelve a circular.
  void _vecinoChocado(Persecucion k, Vecino v, double dt) {
    v.choca += dt;
    v
      ..x += sin(v.rumbo) * v.velo * dt
      ..z += cos(v.rumbo) * v.velo * dt
      ..velo = max(0, v.velo - 3500 * dt);
    if (v.choca < 2.2 || Persecucion.distancia(k.yo, v) < 12000) return;
    v
      ..choca = -1
      ..velo = v.crucero
      ..enganchar(k.ciudad, v.x, v.z, v.rumbo)
      ..lado = Persecucion.ladoVecino(k.ciudad, v.i, v.j, v.d);
    // Si quedó metido en la esquina ya no le daría para doblar, y podría no haber calle derecho.
    final c = k.ciudad;
    v.s = min(v.s, c.largo(v.i, v.j, v.d) - c.radio(v.i + Ciudad.pasoI[v.d], v.j + Ciudad.pasoJ[v.d]));
    v.ubicar(c);
  }

  void _chocarVecino(Persecucion k, Vecino v) {
    if ((v.x - x).abs() > 2900 || (v.z - y).abs() > 2900) return;
    // Su centro, visto desde la patrulla. Atravesado ocupa más de lado a lado.
    final (da, dl) = _desdePatrulla(v.x + sin(v.rumbo) * v.largo / 2, v.z + cos(v.rumbo) * v.largo / 2);
    final cruza = sin(v.rumbo - k.yo.rumbo).abs();
    final ancho = v.medio + (v.largo / 2 - v.medio) * cruza, fondo = v.largo / 2 + (v.medio - v.largo / 2) * cruza;
    if (da + fondo < 60 || da - fondo > largoCamion - 60 || dl.abs() > medioCamion + ancho - 30) return;
    final deFrente = cos(v.rumbo - k.yo.rumbo) < -.5;
    final fuerza = deFrente ? vx + v.velo : vx - v.velo * (1 - cruza);
    if (fuerza < 700) {
      vx = min(vx, v.velo * .8);
      return;
    }
    if (v.tipo == 1) {
      // El autobús ni se mueve: rebota la patrulla.
      vx = 0;
      if (k.yo.giro < 0 && k.yo.vuelta < 0) {
        final medio = k.ciudad.medio(k.yo.i, k.yo.j, k.yo.d) - 330;
        k.yo
          ..s = max(0, k.yo.s - 260)
          ..lado = (k.yo.lado + (dl > 0 ? -1 : 1) * 260).clamp(-medio, medio);
      }
    } else {
      v
        ..choca = 0
        ..gira = dl >= 0 ? 1 : -1
        ..velo = deFrente ? 0 : vx * .7;
      vx *= deFrente ? .35 : .6;
    }
    sonar('golpe');
    temblor = max(temblor, .4);
    k.golpe = .5;
    // Un roce no hace daño: solo los choques de verdad.
    if (deFrente || fuerza > 2600) _danar(.5);
    if (k.avisados.add('carro')) _avisar('¡Cuidado con los carros!');
  }

  // ------------------------------------------------------------ El poder

  /// El motorizado al que se le puede apuntar: el más cercano de los que van adelante.
  Motorizado? _blancoMoto(double alcance) {
    Motorizado? mejor;
    var d = alcance;
    for (final m in persecucion!.motos) {
      if (!m.libre || m.estado == 'robo') continue;
      final (da, dl) = _desdePatrulla(m.x, m.z);
      if (da < 600 || dl.abs() > 900 + da * .3 || da > d) continue;
      d = da;
      mejor = m;
    }
    return mejor;
  }

  /// Sale un disparo por delante de la patrulla. El rival del duelo también lo ve.
  void _tiroPatrulla(Persecucion k, Poder p, double alto, double separa, Motorizado? blanco) {
    final r = k.yo.rumbo;
    for (var j = 0; j < p.lineas; j++) {
      final l = (j - (p.lineas - 1) / 2) * separa;
      k.tiros.add(TiroPatrulla(x + sin(r) * 1200 + cos(r) * l, y + cos(r) * 1200 - sin(r) * l, alto, r, blanco, p));
    }
    if (enLinea) tiros.add([x.round(), y.round(), (sin(r) * 1000).round(), (cos(r) * 1000).round(), poderesEnRed.indexOf(p)]);
  }

  void _dispararPatrulla(Persecucion k, double dt) {
    final puede = muerto < 0 && !gano && tiempo > duraRobo;
    k.apuntado = puede ? _blancoMoto(alcancePatrulla) : null;
    if (entrada.luz && recarga <= 0 && puede) {
      recarga = poder.espera * (mejoras.contains('rayo') ? .73 : 1);
      _rafaga = poder.rafaga;
      _rafagaT = 0;
    }
    if (_rafaga > 0 && (_rafagaT -= dt) <= 0) {
      _rafaga--;
      _rafagaT = .09;
      fogonazo = .12;
      sonar(const ['luz', 'fuego', 'chorro', 'tierra'][poder.elemento.index]);
      _tiroPatrulla(k, poder, 170, 90, k.apuntado);
    }
    // Michu y Drago, montados en la tolva, también ayudan: frenan al que va adelante.
    if ((mascota == 'michu' || mascota == 'drago') && petEspera <= 0 && puede) {
      final michu = mascota == 'michu', b = _blancoMoto(michu ? 8000 : 9000);
      if (b != null) {
        _tiroPatrulla(k, michu ? zarpazo : gasDrago, 420, 160, b);
        petEspera = michu ? cadaZarpazo : cadaDrago;
        petAccion = 1;
        sonar(michu ? 'lanza' : 'fuego');
      }
    }
    for (final s in k.tiros) {
      s.t += dt;
      final b = s.blanco, paso = veloDisparoCamion * dt;
      if (b != null && b.libre) {
        final dx = b.x - s.x, dz = b.z - s.z, d = sqrt(dx * dx + dz * dz);
        if (d <= paso + 200) {
          s.fin = true;
          b.frenado = max(b.frenado, s.poder == gasDrago ? 2.6 : frenaPoder);
          sonar('chispa');
          if (enemigosRemotos) golpes.add((b.n, 0)); // Fuerza 0: solo lo frena.
          if (k.avisados.add('poder')) _avisar('¡La frenaste! Ahora chócala');
          continue;
        }
        s
          ..rumbo = atan2(dx, dz)
          ..x += dx / d * paso
          ..z += dz / d * paso;
      } else {
        s
          ..x += sin(s.rumbo) * paso
          ..z += cos(s.rumbo) * paso;
      }
      if (s.t > duraDisparoCamion) s.fin = true;
    }
    k.tiros.removeWhere((s) => s.fin);
  }

  /// Duelo: un disparo del rival (solo se ve), o un miguelito del motorizado negro.
  void _tiroAjenoCiudad(List<int> d) {
    final k = persecucion!;
    if (d[4] == tiroMiguelito) {
      k.miguelitos.add(Miguelito(d[0].toDouble(), d[1].toDouble()));
      return;
    }
    final p = poderesEnRed[d[4].clamp(0, poderesEnRed.length - 1)], r = atan2(d[2], d[3]);
    for (var j = 0; j < p.lineas; j++) {
      final l = (j - (p.lineas - 1) / 2) * 110;
      k.tiros.add(TiroPatrulla(d[0] + sin(r) * 1200 + cos(r) * l, d[1] + cos(r) * 1200 - sin(r) * l, 200, r, null, p));
    }
  }
}
