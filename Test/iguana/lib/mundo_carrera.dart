part of 'mundo.dart';

/// Mundo 9: Carúpano manejando un Malibú, visto desde atrás. En cada zona de asfaltado espera
/// estacionado el camión de asfalto: al frenar allí, el camión riega la calle. La mascota corre al
/// lado del carro. Aquí [Mundo.x] es lo que ha avanzado el carro por la carretera (su cola),
/// [Mundo.y] dónde va de lado a lado (0 = el centro, negativo = a la izquierda) y [Mundo.vx] su
/// velocidad. El trazado está en ruta.dart y el dibujo en pintor_carrera.dart. (Por historia, las
/// constantes del vehículo del jugador se siguen llamando "camión".)

/// Velocidades del carro: normal, con turbo (palanca hacia arriba), en el derrumbe y al llegar.
const veloCamion = 5000.0, veloTurboCamion = 7800.0, veloDerrumbe = 2300.0, veloLlegada = 3200.0;

/// Lo que gana o pierde de velocidad por segundo al acelerar y al frenar.
const aceleraCamion = 2400.0, frenaCamion = 15000.0;

/// Rapidez de lado a lado, y qué tanto empujan las curvas hacia afuera.
const giroCamion = 2900.0, empujeCurva = .13;

/// Medio ancho del carro para los choques (un poco menos que el dibujo: perdona los roces), su
/// largo de la cola a la trompa, y hasta dónde puede ir de lado (el brocal o la baranda).
const medioCamion = 230.0, largoCamion = 1100.0, ladoMax = medioVia - 300;

/// Las ruedas van a esta distancia del centro: un hueco que pase justo entre ellas no hace nada.
const ladoRueda = 185.0, anchoRueda = 55.0;

/// El jugador maneja: a qué altura va su cabeza, cuánto lo separa de la cola del carro y de qué
/// lado va (el puesto del chofer, a la izquierda). Por esa ventana saca el brazo para lanzar el
/// poder: [ladoBrazo] es la mano, afuera del carro.
const altoCabeza = 300.0, zConductor = 560.0, ladoConductor = -95.0, ladoBrazo = -300.0;

/// La mascota corre al lado del carro, a la altura de la rueda de atrás: lo que la separa del
/// costado del carro y de su cola. Si tiene que cambiarse de lado, pasa por detrás.
const holguraMascota = 200.0, zMascota = 200.0, atrasMascota = -480.0;

/// El camión de asfalto estacionado en cada zona, con media rueda sobre la acera derecha: su
/// centro de lado a lado, medio ancho y largo (para los choques), y dónde queda su cola (antes
/// de la marca de la zona: el carro se detiene a su lado).
const ladoAsfaltadora = medioVia - 40, medioAsfaltadora = 300.0, largoAsfaltadora = 1100.0, colaAsfaltadora = 1200.0;

/// Autobuses: medio ancho y largo. Carros que vienen de frente: medio ancho y largo.
const medioBus = 290.0, largoBus = 1700.0, medioCarro = 210.0, largoCarro = 900.0;

/// Los carros de frente: por qué carril vienen y a qué velocidad.
const carrilContrario = -380.0, veloCarro = 2600.0;

/// Dónde quedan los carros estacionados: con las ruedas junto al brocal.
const ladoEstacionado = medioVia - 200;

/// Segundos que tarda en asfaltar. Zona donde hay que detenerse: desde cuánto antes de la marca
/// hasta cuánto después. Y la velocidad por debajo de la cual el camión cuenta como detenido.
const duraAsfalto = 3.0, antesParada = 2400.0, despuesParada = 300.0, veloParado = 90.0;

/// Desde dónde empieza el asfalto nuevo de cada zona (antes de la marca: se ve bajo el camión).
const atrasAsfalto = 3000.0;

/// Disparos desde el camión: su velocidad y cuánto duran.
const veloDisparoCamion = 12000.0, duraDisparoCamion = 1.2;

/// Rocas del derrumbe: radio para los choques (el dibujo es más grande) y desde dónde bajan.
const radioRoca = 300.0, lejosRoca = 13500.0;

/// Zamuros: a qué distancia delante del camión rondan antes de lanzarse, y cuánto rondan.
const rondaZamuro = 2300.0, acechaZamuro = 1.9;

enum Plaga { zamuro, mono, serpiente }

/// Hueco de la calle. Los de una zona de asfaltado desaparecen al asfaltarla.
class Hoyo {
  Hoyo(this.z, this.lado, this.r, this.parada);
  final double z, lado, r;
  final int parada;
  bool pisado = false, tapado = false;
}

class Autobus {
  Autobus(this.b) : z = b.tramo * largoTramo;
  final Bus b;
  double z;

  /// Los que manejan arrancan cuando el camión se acerca (así siempre se los encuentra).
  bool activo = false;
}

/// Carro que viene de frente por el carril contrario.
class Carro {
  Carro(this.z0, this.lado0, this.color, this.velo) : z = z0, lado = lado0;
  final double z0, lado0, velo;
  final int color;
  double z, lado, t = 0, giro = 0;

  /// espera (todavía lejos), viene, choca (sale dando vueltas) o fuera.
  String estado = 'espera';

  /// Estacionado junto al brocal: no se mueve, pero también hay que esquivarlo.
  bool get parado => velo == 0;
}

/// Zamuro, mono o serpiente. [h] es la altura sobre la calle.
class Animal {
  Animal(this.plaga, this.z, this.lado, this.h, {this.dir = 1}) : z0 = z, lado0 = lado, h0 = h;
  final Plaga plaga;
  final double z0, lado0, h0;
  double z, lado, h, t = 0, reloj = .5, lanza = 0;
  int dir, vida = 1;

  /// Los zamuros: dónde rondan delante del camión.
  double ronda = rondaZamuro;

  /// espera, llega, acecha, pica, huye, cruza, cae o fuera.
  String estado = 'espera';
  bool get vivo => estado != 'cae' && estado != 'fuera';
}

/// Piedra que lanza un mono: vuela de (z0, l0, h0) a (z1, l1, h1) en [dura] segundos.
class Piedra {
  Piedra(this.z0, this.l0, this.h0, this.z1, this.l1, this.h1, this.dura);
  final double z0, l0, h0, z1, l1, h1, dura;
  double t = 0;
  double get u => (t / dura).clamp(0.0, 1.0);
  double get z => z0 + (z1 - z0) * u;
  double get lado => l0 + (l1 - l0) * u;
  double get h => h0 + (h1 - h0) * u + sin(u * pi) * 700;
}

class Roca {
  Roca(this.i, this.z, this.lado, this.velo, this.zigzag, this.apunta) : base = lado;
  final int i;
  final double velo, zigzag, base;
  final bool apunta;
  double z, lado, t = 0, giro = 0;
  bool contada = false;

  /// Segundos desde que se partió contra el camión; negativo = entera.
  double rota = -1;
}

class Disparo {
  Disparo(this.z, this.lado, this.h, this.blanco, this.poder);
  double z, lado, h, t = 0;
  final Animal? blanco;
  final Poder poder;
  bool fin = false;
}

/// Todo lo que pasa en la carretera.
class Carrera {
  Carrera(this.ruta, Random rnd) {
    _trazar();
    _poblar(rnd);
  }
  final Ruta ruta;
  int get n => ruta.tramos;

  /// Por tramo: qué tanto dobla (2 suave, 5 peligrosa), la altura de la calle al empezar el tramo
  /// y el rumbo acumulado (para mover el paisaje del fondo en las curvas).
  late final curva = List<double>.filled(n, 0), altura = List<double>.filled(n + 1, 0), rumbo = List<double>.filled(n + 1, 0);

  final hoyos = <Hoyo>[];
  final buses = <Autobus>[];
  final carros = <Carro>[];
  final animales = <Animal>[];
  final piedras = <Piedra>[];
  final rocas = <Roca>[];
  final disparos = <Disparo>[];

  /// La mascota corriendo al lado del carro: dónde va (z, lado) y cuánto ha corrido (para el
  /// paso de sus patas).
  double petZ = -1e9, petLado = 0, petPaso = 0; // -1e9: aún no ha aparecido a su lado.

  /// Dónde queda la cola del camión de asfalto de cada zona.
  double zAsfaltadora(int i) => zParada(i) - colaAsfaltadora;

  /// Por zona de asfaltado: cuánto lleva el asfalto nuevo, desde [inicioFresco].
  late final fresco = List<double>.filled(ruta.paradas.length, 0);

  /// La zona que se está asfaltando (-1 = ninguna) y segundos que lleva.
  int asfaltando = -1;
  double asfaltoT = 0;

  /// Próxima bandada de zamuros.
  int zamuroSig = 0;

  /// El derrumbe: ya empezó, segundos que lleva, la próxima roca, cuáles ya pasaron y cuántas.
  bool enRocas = false;
  double rocasT = 0;
  int rocaSig = 0, rocasPasadas = 0;
  late final rocaHecha = List<bool>.filled(ruta.rocas.length, false);

  /// Segundos desde el último golpe del camión (para sacudirlo), hacia dónde gira (-1 a 1) y
  /// si está pegado al brocal o a la baranda.
  double golpe = 0, giro = 0;
  bool enBorde = false;

  /// Segundos desde que un zamuro (o una piedra) le dio al chofer (se agacha), y a quién apunta el poder.
  double picado = 0;
  Animal? apuntado;

  /// Zonas de asfaltado que se pasó sin frenar, y avisos ya dados.
  final pasadas = <int>{};
  final avisados = <String>{};

  double zParada(int i) => ruta.paradas[i] * largoTramo;
  double inicioFresco(int i) => zParada(i) - atrasAsfalto;
  double finDanado(int i) => (ruta.paradas[i] + ruta.largoDanado) * largoTramo;

  int _tramo(double z) => (z / largoTramo).floor().clamp(0, n - 1);
  double curvaEn(double z) => curva[_tramo(z)];
  Zona zonaEn(double z) => ruta.zona(_tramo(z));

  /// En la montaña hay baranda: chocarla hace daño.
  bool montanaEn(double z) => switch (zonaEn(z)) {
    Zona.monte || Zona.derrumbe => true,
    _ => false,
  };

  double alturaEn(double z) {
    final u = z / largoTramo, i = u.floor().clamp(0, n - 1), f = (u - i).clamp(0.0, 1.0);
    return altura[i] + (altura[i + 1] - altura[i]) * f;
  }

  double rumboEn(double z) {
    final u = z / largoTramo, i = u.floor().clamp(0, n - 1), f = (u - i).clamp(0.0, 1.0);
    return rumbo[i] + (rumbo[i + 1] - rumbo[i]) * f;
  }

  /// La calle ya está asfaltada aquí (asfalto nuevo, sin huecos).
  bool asfaltadoEn(double z) {
    for (var i = 0; i < fresco.length; i++) {
      final a = inicioFresco(i);
      if (z >= a && z < finDanado(i)) return z < a + fresco[i];
    }
    return false;
  }

  /// La calle está destruida aquí (y todavía no se asfaltó).
  bool danadoEn(double z) {
    for (var i = 0; i < fresco.length; i++) {
      if (z >= zParada(i) + despuesParada && z < finDanado(i)) return !asfaltadoEn(z);
    }
    return false;
  }

  static double _suave(double u) => u * u * (3 - 2 * u);

  void _trazar() {
    for (final c in ruta.curvas) {
      for (var k = 0; k < c.largo; k++) {
        final t = c.desde + k;
        if (t >= n) break;
        // Entra y sale de la curva poco a poco.
        final u = k / c.largo, entra = min(1.0, min(u, 1 - u) * 4);
        curva[t] += c.dobla * entra;
        altura[t + 1] += c.sube * (_suave((k + 1) / c.largo) - _suave(k / c.largo));
      }
    }
    for (var t = 0; t < n; t++) {
      altura[t + 1] += altura[t];
      rumbo[t + 1] = rumbo[t] + curva[t];
    }
  }

  void _poblar(Random rnd) {
    final r = ruta;
    bool cercaBus(int t, double lado) => r.buses.any((b) => b.velo == 0 && (b.tramo - t).abs() < 12 && (b.lado - lado).abs() < 560);
    bool enParada(int t) => r.paradas.any((p) => t > p - 16 && t < p + r.largoDanado + 4);
    // Huecos sueltos por la vía: de vez en cuando, y siempre con espacio para pasar.
    for (var t = 70; t < r.inicioRocas - 20;) {
      final monte = r.zona(t).index >= Zona.salida.index;
      if (!enParada(t)) {
        var lado = (rnd.nextDouble() - .5) * 1800;
        if (cercaBus(t, lado)) lado = -lado;
        if (!cercaBus(t, lado)) hoyos.add(Hoyo(t * largoTramo + rnd.nextDouble() * 100, lado, 130 + rnd.nextDouble() * 70, -1));
        // A veces dos seguidos: hay que zigzaguear.
        if (rnd.nextDouble() < .25) {
          final otro = (lado > 0 ? -1 : 1) * (300 + rnd.nextDouble() * 500);
          if (!cercaBus(t + 4, otro)) hoyos.add(Hoyo((t + 4) * largoTramo, otro, 130 + rnd.nextDouble() * 50, -1));
        }
      }
      t += (monte ? 34 : 40) + rnd.nextInt(monte ? 26 : 30);
    }
    // Las calles destruidas: huecos por todos lados, pero siempre queda por dónde pasar.
    const carriles = [-850.0, -300.0, 300.0, 850.0];
    for (final (i, p) in r.paradas.indexed) {
      var ultimo = 0;
      for (var t = p + 4; t < p + r.largoDanado - 1; t += 4 + rnd.nextInt(3)) {
        var a = rnd.nextInt(4);
        if (a == ultimo) a = (a + 1 + rnd.nextInt(3)) % 4;
        ultimo = a;
        hoyos.add(Hoyo(t * largoTramo, carriles[a] + (rnd.nextDouble() - .5) * 100, 150 + rnd.nextDouble() * 70, i));
        if (rnd.nextDouble() < .35) {
          final b = (a + 2) % 4;
          hoyos.add(Hoyo(t * largoTramo + 60, carriles[b] + (rnd.nextDouble() - .5) * 80, 130 + rnd.nextDouble() * 60, i));
        }
      }
    }
    hoyos.sort((a, b) => a.z.compareTo(b.z));
    buses.addAll(r.buses.map(Autobus.new));
    // Carros de frente: por el carril contrario, nunca encima de una zona de asfaltado.
    const colores = [0xf4f4f0, 0x2a4a8a, 0xc82a2a, 0x8a8e96, 0x2a8a5a, 0xf2c030];
    for (var t = 130; t < r.inicioRocas - 60;) {
      if (!enParada(t) && !enParada(t - 60)) {
        final monte = r.zona(t).index >= Zona.salida.index;
        final lado = monte && rnd.nextBool() ? -820.0 : carrilContrario + (rnd.nextDouble() - .5) * 80;
        // Uno de cada tres viene a toda velocidad.
        final rapido = rnd.nextDouble() < .34;
        carros.add(Carro(t * largoTramo, lado, colores[rnd.nextInt(colores.length)], veloCarro * (rapido ? 1.75 + rnd.nextDouble() * .35 : .85 + rnd.nextDouble() * .3)));
      }
      t += 90 + rnd.nextInt(60);
    }
    // Carros estacionados en la ciudad, pegados al brocal (no dentro de las casas), lejos de las
    // zonas de asfaltado, las bocacalles y los autobuses estacionados.
    for (var t = 11; t < r.inicioRocas; t += 23) {
      final z = r.zona(t);
      if (z != Zona.colonial && z != Zona.comercial && z != Zona.barrio) continue;
      if (enParada(t) || enParada(t - 30) || [for (var d = -3; d <= 4; d++) t + d].any(r.cruce)) continue;
      final l = (t % 46 < 23 ? -1.0 : 1.0);
      if (r.buses.any((b) => b.velo == 0 && (b.tramo - t).abs() < 10)) continue;
      final c = Carro(t * largoTramo, l * ladoEstacionado, colores[rnd.nextInt(colores.length)], 0);
      carros.add(c);
      // Ningún hueco escondido debajo del carro.
      hoyos.removeWhere((h) => (h.z - c.z0).abs() < largoCarro && (h.lado - c.lado0).abs() < medioCarro + h.r);
    }
    carros.sort((a, b) => a.z0.compareTo(b.z0));
    for (final (t, lado) in r.monos) {
      animales.add(Animal(Plaga.mono, t * largoTramo, lado.sign * (medioVia + anchoAcera + 420), 1150));
    }
    for (final (k, t) in r.serpientes.indexed) {
      final d = k.isEven ? 1 : -1;
      animales.add(Animal(Plaga.serpiente, t * largoTramo, -d * (medioVia + 350), 0, dir: d));
    }
  }
}

extension CarreraMundo on Mundo {
  void _crearCarrera() {
    final r = nivel.ruta!;
    y = 350;
    for (final (t, lado, cuantos) in r.filasMango) {
      for (var k = 0; k < cuantos; k++) {
        mangos.add(Mango((t + k * 3) * largoTramo, lado));
      }
    }
    for (final (t, lado) in r.dorados) {
      mangos.add(Mango(t * largoTramo, lado, dorado: true));
    }
  }

  void _conducir(double dt) {
    final k = carrera!, e = entrada, r = k.ruta;
    _escudo(dt);
    invul -= dt;
    recarga -= dt;
    fase += dt;
    k.golpe = max(0, k.golpe - dt);
    k.picado = max(0, k.picado - dt);

    // Velocidad: avanza solo; frena con el botón o la palanca hacia abajo.
    final frena = (e.abajo || e.salto) && !gano;
    final meta = k.asfaltando >= 0
        ? 0.0
        : gano
        ? veloLlegada
        : k.enRocas
        ? veloDerrumbe
        : e.arriba || e.turbo
        ? veloTurboCamion
        : veloCamion;
    if (frena || k.asfaltando >= 0) {
      vx = max(0, vx - frenaCamion * dt);
      // Dentro de una zona de asfaltado el freno lo deja quieto de una vez.
      if (vx < 1800 && postes.any((p) => !p.listo && x > p.x - antesParada && x < p.x + despuesParada)) vx = 0;
    } else {
      // Con turbo arranca con más fuerza.
      vx += (meta - vx).clamp(-frenaCamion * .4 * dt, aceleraCamion * (meta == veloTurboCamion ? 1.6 : 1) * dt);
    }

    // De lado a lado (también despacio: así nunca se queda encerrado detrás de un autobús).
    // Las curvas lo empujan hacia afuera.
    final pct = (vx / veloCamion).clamp(0.0, 1.3);
    final quiere = k.asfaltando >= 0 ? 0 : (e.der ? 1 : 0) - (e.izq ? 1 : 0);
    y += quiere * giroCamion * dt * (.45 + .55 * min(1.0, pct));
    y -= k.curvaEn(x) * pct * pct * empujeCurva * medioVia * 2 * dt;
    k.giro += (quiere - k.giro) * min(1.0, dt * 8);
    if (y.abs() > ladoMax) {
      final s = y.sign;
      y = s * ladoMax;
      if (!k.enBorde) {
        k.enBorde = true;
        sonar('golpe');
        temblor = max(temblor, .15);
        if (k.montanaEn(x)) {
          // La baranda de la montaña: golpea, frena y rebota.
          vx *= .7;
          k.golpe = .4;
          y -= s * 120;
          _danar(.5);
          if (k.avisados.add('baranda')) _avisar('¡Cuidado con la baranda! Frena en las curvas');
        }
      }
      // Rozando el brocal pierde velocidad.
      vx = max(0, vx - vx * 1.4 * dt);
    } else if (y.abs() < ladoMax - 60) {
      k.enBorde = false;
    }
    x = min(x + vx * dt, (k.n - 40) * largoTramo);

    _asfaltar(k, dt);
    _mangosCamion();
    _hoyosCamion(k);
    _busesCamion(k, dt);
    _asfaltadoras(k);
    _carros(k, dt);
    _animales(k, dt);
    _piedras(k, dt);
    _derrumbe(k, dt);
    _dispararCamion(k, dt);
    _mascotaCorre(k, dt);

    // Avisos del camino.
    if (k.zonaEn(x) == Zona.salida && k.avisados.add('subida')) _avisar('¡A subir la montaña! Frena antes de las curvas');
    if (r.serpientes.isNotEmpty && x > r.serpientes.first * largoTramo - 16000 && k.avisados.add('serpiente')) _avisar('¡Serpientes cruzando! Esquívalas');
  }

  void _asfaltar(Carrera k, double dt) {
    if (k.asfaltando >= 0) {
      final i = k.asfaltando;
      k.asfaltoT += dt;
      vx = 0;
      k.fresco[i] = k.asfaltoT / duraAsfalto * (k.finDanado(i) - k.inicioFresco(i));
      if ((k.asfaltoT / .45).floor() != ((k.asfaltoT - dt) / .45).floor()) sonar('chorro');
      if (k.asfaltoT >= duraAsfalto) {
        k.asfaltando = -1;
        k.fresco[i] = k.finDanado(i) - k.inicioFresco(i);
        for (final h in k.hoyos) {
          if (h.parada == i) h.tapado = true;
        }
        _cumplir(postes[i]);
      }
      return;
    }
    if (muerto >= 0 || gano) return;
    for (var i = 0; i < postes.length; i++) {
      final p = postes[i];
      if (p.listo) continue;
      if (x > p.x - antesParada && x < p.x + despuesParada && vx < veloParado) {
        k.asfaltando = i;
        k.asfaltoT = 0;
        sonar('chorro');
        _avisar('¡Asfaltando! Aguanta ${duraAsfalto.round()} segundos');
        return;
      }
      if (x >= p.x + despuesParada && x < p.x + despuesParada + 4000 && k.pasadas.add(i)) {
        _avisar('¡Te pasaste la zona de asfaltado!');
      } else if (x > p.x - 16000 && x < p.x - antesParada && k.avisados.add('parada$i')) {
        _avisar('¡Zona de asfaltado adelante! Frena entre los conos');
      }
    }
  }

  void _mangosCamion() {
    final iman = mejoras.contains('iman') ? 160 : 0;
    for (final m in mangos) {
      if (m.tomado || m.x < x || m.x > x + 800 || (m.y - y).abs() > 400 + iman) continue;
      m.tomado = true;
      sonar(m.dorado ? 'vida' : 'mango');
      if (m.dorado) {
        _avisar(_sumarVida() ? '¡Mango dorado! +1 vida' : '¡Ya tienes $maxVidas vidas!');
      } else if (++cuentaMangos % mangosPorVida == 0 && _sumarVida()) {
        sonar('vida');
        _avisar('¡$mangosPorVida mangos! +1 vida');
      }
    }
  }

  void _hoyosCamion(Carrera k) {
    if (muerto >= 0) return;
    for (final h in k.hoyos) {
      if (h.z > x + 950) break;
      if (h.z < x || h.pisado || h.tapado) continue;
      final pisa = (h.lado - (y - ladoRueda)).abs() < h.r + anchoRueda || (h.lado - (y + ladoRueda)).abs() < h.r + anchoRueda;
      if (!pisa) continue;
      h.pisado = true;
      sonar('golpe');
      temblor = max(temblor, .3);
      k.golpe = .5;
      vx *= .7;
      _danar(.5);
      if (k.avisados.add('hueco')) _avisar('¡Esquiva los huecos!');
    }
  }

  void _busesCamion(Carrera k, double dt) {
    for (final b in k.buses) {
      if (!b.activo && b.b.velo > 0 && b.z - x < 18000) b.activo = true;
      if (b.activo) b.z += b.b.velo * dt;
      if (muerto >= 0) continue;
      final dz = b.z - x;
      if (dz > largoCamion || dz < -largoBus || (b.b.lado - y).abs() > medioCamion + medioBus) continue;
      if (dz > largoCamion - 300) {
        // Lo chocó por detrás: rebota un poco hacia atrás (y puede girar para salir de ahí).
        final fuerte = vx - b.b.velo > 900;
        x = b.z - largoCamion - 60;
        vx = min(vx, b.b.velo * .8);
        if (fuerte) {
          sonar('golpe');
          temblor = max(temblor, .35);
          k.golpe = .5;
          _danar(1);
          if (k.avisados.add('bus')) _avisar('¡Esquiva los autobuses!');
        }
      } else {
        // Lo rozó de lado: lo aparta.
        y = b.b.lado - (b.b.lado - y).sign * (medioCamion + medioBus + 2);
        sonar('golpe');
        k.golpe = .3;
        _danar(.5);
      }
    }
  }

  void _carros(Carrera k, double dt) {
    for (final c in k.carros) {
      switch (c.estado) {
        case 'espera':
          if (c.z - x < 42000 && c.z > x) {
            c.estado = 'viene';
            if (c.velo > veloCarro * 1.5) {
              sonar('corneta');
              if (k.avisados.add('rapido')) _avisar('¡Un carro viene a toda velocidad!');
            }
          }
          continue;
        case 'fuera':
          continue;
        case 'choca':
          c.t += dt;
          c
            ..z += (vx * .5 - c.velo * .2) * dt
            ..lado += c.giro.sign * 900 * dt
            ..giro += c.giro.sign * 7 * dt;
          if (c.t > 1.6) c.estado = 'fuera';
          continue;
      }
      c.t += dt;
      c.z -= c.velo * dt;
      // Si el camión se para en su carril, el carro se aparta (toca la corneta).
      final dz = c.z - x;
      if (!c.parado && vx < 900 && dz > 0 && dz < 6000 && (c.lado - y).abs() < medioCamion + medioCarro + 40) {
        final hacia = y > c.lado ? -1.0 : 1.0;
        c.lado = (c.lado + hacia * 1400 * dt).clamp(-ladoMax, ladoMax);
      }
      if (c.z < x - 4000) {
        c.estado = 'fuera';
        continue;
      }
      if (muerto >= 0 || dz > largoCamion || dz < -largoCarro || (c.lado - y).abs() > medioCamion + medioCarro) continue;
      if (dz > largoCamion - 400) {
        // De frente: el choque más feo.
        c
          ..estado = 'choca'
          ..t = 0
          ..giro = c.lado < y ? -1 : 1;
        vx *= .35;
        sonar('golpe');
        temblor = max(temblor, .45);
        k.golpe = .6;
        _danar(1);
        if (k.avisados.add('carro')) _avisar('¡Cuidado con los carros que vienen de frente!');
      } else {
        // Un roce de lado: lo aparta.
        y = c.lado - (c.lado - y).sign * (medioCamion + medioCarro + 2);
        c.lado += (c.lado - y).sign * 120;
        sonar('golpe');
        k.golpe = .3;
        _danar(.5);
      }
    }
  }

  void _animales(Carrera k, double dt) {
    final r = k.ruta;
    // Las bandadas de zamuros salen cuando el camión se acerca.
    while (k.zamuroSig < r.zamuros.length && x >= r.zamuros[k.zamuroSig] * largoTramo - 12000) {
      if (x < r.zamuros[k.zamuroSig] * largoTramo - 4000 && !gano) {
        for (var j = 0; j < 2; j++) {
          k.animales.add(
            Animal(Plaga.zamuro, x + 9000 + j * 1500, (j == 0 ? -1 : 1) * (350 + rnd.nextDouble() * 300), 1400 + j * 200)
              ..estado = 'llega'
              ..ronda = rondaZamuro + j * 700
              ..reloj = acechaZamuro + j * 1.1
              ..t = j * 1.3,
          );
        }
        sonar('graznido');
        if (k.avisados.add('zamuro')) _avisar('¡Zamuros! Dispárales con tu poder antes de que piquen');
      }
      k.zamuroSig++;
    }
    for (final a in k.animales) {
      a.t += dt;
      a.lanza = max(0, a.lanza - dt * 2.5);
      switch (a.plaga) {
        case Plaga.zamuro:
          _zamuro(k, a, dt);
        case Plaga.mono:
          _mono(k, a, dt);
        case Plaga.serpiente:
          _serpiente(k, a, dt);
      }
    }
    k.animales.removeWhere((a) => a.estado == 'fuera' && a.plaga == Plaga.zamuro);
  }

  void _zamuro(Carrera k, Animal a, double dt) {
    switch (a.estado) {
      case 'llega' || 'acecha':
        // Se acerca y ronda delante del camión, a la vista, dando vueltas; luego se lanza.
        final meta = x + a.ronda;
        a.z += vx * dt + (meta - a.z) * min(1.0, dt * 1.6);
        final ladoMeta = y + sin(a.t * 1.7 + a.ronda) * 520;
        a.lado += (ladoMeta - a.lado) * min(1.0, dt * 2);
        final hMeta = 1000 + sin(a.t * 2.6) * 120;
        a.h += (hMeta - a.h) * min(1.0, dt * 2);
        if (a.estado == 'llega' && (a.z - meta).abs() < 500) a.estado = 'acecha';
        if (a.estado == 'acecha' && muerto < 0 && !gano) {
          a.reloj -= dt;
          if (a.reloj <= 0) {
            a
              ..estado = 'pica'
              ..reloj = 0;
            sonar('graznido');
          }
        }
      case 'pica':
        // En picada hacia la cabeza del chofer.
        final tz = x + zConductor, tl = y + ladoConductor, th = altoCabeza;
        final dz = tz - a.z, dl = tl - a.lado, dh = th - a.h, d = sqrt(dz * dz + dl * dl + dh * dh), paso = 3000 * dt;
        a.z += vx * dt;
        if (d <= paso + 120) {
          if (muerto < 0) {
            _danar(.5);
            k.picado = .6;
          }
          a
            ..estado = 'huye'
            ..reloj = 0
            ..dir = rnd.nextBool() ? 1 : -1;
        } else {
          a
            ..z += dz / d * paso
            ..lado += dl / d * paso
            ..h += dh / d * paso;
        }
      case 'huye':
        a.reloj += dt;
        a
          ..z += (vx + 1500) * dt
          ..lado += a.dir * 1500 * dt
          ..h += 1300 * dt;
        if (a.reloj > 1.6) a.estado = 'fuera';
      case 'cae':
        a.reloj += dt;
        a.z += vx * .6 * dt;
        a.h -= (600 + a.reloj * 2600) * dt;
        if (a.h < 0) a.estado = 'fuera';
    }
  }

  void _mono(Carrera k, Animal a, double dt) {
    if (a.estado == 'cae') {
      a.reloj += dt;
      a.h -= (400 + a.reloj * 2400) * dt;
      if (a.h < 0) a.estado = 'fuera';
      return;
    }
    if (a.estado != 'espera' || muerto >= 0 || gano) return;
    final dz = a.z - x;
    if (dz > 11000 || dz < 1800) return;
    if (k.avisados.add('mono')) _avisar('¡Monos tirando piedras! Atácalos con tu poder');
    a.reloj -= dt;
    if (a.reloj > 0) return;
    a
      ..reloj = 1.5
      ..lanza = 1;
    // Apunta adonde estará el carro si sigue igual: frenar o moverse la esquiva.
    const vuela = .9;
    k.piedras.add(Piedra(a.z, a.lado * .8, a.h + 200, x + vx * vuela + zConductor, y, altoCabeza, vuela));
    sonar('chillido');
  }

  void _serpiente(Carrera k, Animal a, double dt) {
    if (a.estado == 'espera') {
      // Empieza a cruzar cuando el camión está a poco más de dos segundos.
      if (a.z > x && (a.z - x) / max(vx, 1500) < 2.4) {
        a.estado = 'cruza';
        sonar('siseo');
      }
      return;
    }
    if (a.estado != 'cruza') return;
    a.lado += a.dir * 680 * dt;
    if (a.lado.abs() > medioVia + 400) a.estado = 'fuera';
    if (muerto >= 0 || a.z > x + 950 || a.z < x || (a.lado - y).abs() > medioCamion + 60) return;
    // La serpiente muerde una llanta y se va.
    a.estado = 'fuera';
    sonar('siseo');
    k.golpe = .3;
    _danar(.5);
  }

  void _piedras(Carrera k, double dt) {
    for (final p in k.piedras) {
      p.t += dt;
      if (p.t < p.dura) continue;
      if (muerto < 0 && (p.z1 - (x + zConductor)).abs() < 700 && (p.l1 - y).abs() < 330) {
        sonar('piedra');
        k.picado = .5;
        _danar(.5);
      }
    }
    k.piedras.removeWhere((p) => p.t >= p.dura);
  }

  void _derrumbe(Carrera k, double dt) {
    final r = k.ruta, total = r.rocas.length;
    if (!k.enRocas) {
      if (gano || x < r.inicioRocas * largoTramo) return;
      k
        ..enRocas = true
        ..rocasT = 0;
      puntoX = x;
      puntoY = 0;
      temblor = .8;
      sonar('derrumbe');
      _avisar('¡Derrumbe! Esquiva $total rocas');
      avisoT = 3.5;
    }
    if (gano) {
      k.rocas.removeWhere((o) => o.z < x - 3000);
      return;
    }
    if (muerto < 0) k.rocasT += dt;
    while (k.rocaSig < total && k.rocasT >= r.rocas[k.rocaSig].t) {
      final o = r.rocas[k.rocaSig];
      if (!k.rocaHecha[k.rocaSig]) {
        k.rocas.add(Roca(k.rocaSig, x + lejosRoca, (o.lado ?? y).clamp(-ladoMax, ladoMax), o.velo, o.zigzag, o.lado == null));
        sonar('retumbo');
      }
      k.rocaSig++;
    }
    for (final o in k.rocas) {
      o.t += dt;
      if (o.rota >= 0) {
        o.rota += dt;
        o.z += vx * dt * .6;
        continue;
      }
      o.z -= o.velo * dt;
      o.giro += o.velo * dt / 330;
      if (o.apunta && o.z - x > 4200) o.lado += (y - o.lado).clamp(-480 * dt, 480 * dt);
      if (o.zigzag > 0) o.lado = o.base + sin(o.t * 2.4) * o.zigzag;
      o.lado = o.lado.clamp(-ladoMax - 30, ladoMax + 30);
      if (muerto < 0 && o.z - x < largoCamion && o.z - x > -150 && (o.lado - y).abs() < radioRoca + medioCamion - 30) {
        o.rota = 0;
        vx *= .4;
        temblor = .5;
        k.golpe = .6;
        sonar('golpe');
        _danar(1);
      }
      if (!o.contada && (o.rota >= 0 || o.z < x - 300)) {
        o.contada = true;
        k.rocaHecha[o.i] = true;
        k.rocasPasadas++;
      }
    }
    k.rocas.removeWhere((o) => o.z < x - 3500 || o.rota > 1.2);
    if (k.rocasPasadas >= total && muerto < 0) {
      gano = true;
      sonar('victoria');
      _avisar(nivel.exito);
      avisoT = 4;
    }
  }

  /// El animal más cercano que se puede atacar: zamuros en el aire y monos en los árboles.
  /// Primero el zamuro que ya viene en picada.
  Animal? _blanco(Carrera k) {
    Animal? mejor;
    var d = 1e9;
    for (final a in k.animales) {
      if (!a.vivo || a.plaga == Plaga.serpiente) continue;
      if (a.plaga == Plaga.zamuro && a.estado == 'huye') continue;
      final dz = a.z - x;
      if (dz < -200 || dz > 12000) continue;
      if (a.plaga == Plaga.mono && dz < 400) continue;
      final v = a.estado == 'pica' ? dz - 20000 : dz;
      if (v < d) {
        d = v;
        mejor = a;
      }
    }
    return mejor;
  }

  void _dispararCamion(Carrera k, double dt) {
    k.apuntado = muerto < 0 ? _blanco(k) : null;
    if (entrada.luz && recarga <= 0 && muerto < 0) {
      recarga = poder.espera * (mejoras.contains('rayo') ? .73 : 1);
      _rafaga = poder.rafaga;
      _rafagaT = 0;
    }
    if (_rafaga > 0 && (_rafagaT -= dt) <= 0) {
      _rafaga--;
      _rafagaT = .09;
      fogonazo = .12;
      sonar(const ['luz', 'fuego', 'chorro', 'tierra'][poder.elemento.index]);
      final b = k.apuntado;
      // Sale de la mano del chofer, que saca el brazo por la ventana.
      for (var j = 0; j < poder.lineas; j++) {
        k.disparos.add(Disparo(x + zConductor, y + ladoBrazo + (j - (poder.lineas - 1) / 2) * 60, altoCabeza + 120, b, poder));
      }
    }
    // Michu también ataca, desde donde va corriendo.
    if (mascota == 'michu' && petEspera <= 0 && muerto < 0 && !gano) {
      final b = k.apuntado;
      if (b != null && b.z - x < 9000) {
        k.disparos.add(Disparo(k.petZ, k.petLado, 120, b, zarpazo));
        petEspera = cadaZarpazo;
        petAccion = 1;
        sonar('lanza');
      }
    }
    for (final s in k.disparos) {
      s.t += dt;
      final b = s.blanco;
      if (b != null && b.vivo) {
        final dz = b.z - s.z, dl = b.lado - s.lado, dh = b.h + (b.plaga == Plaga.mono ? 60 : 0) - s.h;
        final d = sqrt(dz * dz + dl * dl + dh * dh), paso = veloDisparoCamion * dt;
        if (d <= paso + 260) {
          s.fin = true;
          b.vida -= s.poder.fuerza;
          sonar('golpe');
          if (b.vida <= 0) {
            b
              ..estado = 'cae'
              ..reloj = 0;
          }
          continue;
        }
        s
          ..z += dz / d * paso + vx * dt
          ..lado += dl / d * paso
          ..h += dh / d * paso;
      } else {
        // Sin blanco sale hacia adelante y un poco hacia arriba.
        s
          ..z += (veloDisparoCamion + vx) * dt
          ..h += 500 * dt;
      }
      if (s.t > duraDisparoCamion) s.fin = true;
    }
    k.disparos.removeWhere((s) => s.fin);
  }

  /// El camión de asfalto estacionado en cada zona: también hay que esquivarlo.
  void _asfaltadoras(Carrera k) {
    if (muerto >= 0) return;
    for (var i = 0; i < k.fresco.length; i++) {
      final dz = k.zAsfaltadora(i) - x;
      if (dz > largoCamion || dz < -largoAsfaltadora || (ladoAsfaltadora - y).abs() > medioCamion + medioAsfaltadora) continue;
      if (dz > largoCamion - 300) {
        // Por detrás: queda pegado (y puede girar para salir).
        final fuerte = vx > 900;
        x = k.zAsfaltadora(i) - largoCamion - 60;
        vx = 0;
        if (fuerte) {
          sonar('golpe');
          temblor = max(temblor, .35);
          k.golpe = .5;
          _danar(1);
          if (k.avisados.add('asfaltadora')) _avisar('¡Frena al lado del camión, no detrás!');
        }
      } else {
        // Lo rozó de lado: lo aparta.
        y = ladoAsfaltadora - medioCamion - medioAsfaltadora - 2;
        sonar('golpe');
        k.golpe = .3;
        _danar(.5);
      }
    }
  }

  /// ¿Hay algo estacionado (autobús, carro o el camión de asfalto) en (z, lado)? Con [r] de holgura.
  bool _estorbo(Carrera k, double z, double lado, double r) {
    for (final b in k.buses) {
      if (b.b.velo == 0 && z > b.z - r && z < b.z + largoBus + r && (b.b.lado - lado).abs() < medioBus + r) return true;
    }
    for (final c in k.carros) {
      if (c.parado && c.estado != 'fuera' && z > c.z - r && z < c.z + largoCarro + r && (c.lado - lado).abs() < medioCarro + r) return true;
    }
    for (var i = 0; i < k.fresco.length; i++) {
      final a = k.zAsfaltadora(i);
      if (z > a - r && z < a + largoAsfaltadora + r && (ladoAsfaltadora - lado).abs() < medioAsfaltadora + r) return true;
    }
    return false;
  }

  /// La mascota corre al lado del carro, un poco atrás. Prefiere el lado derecho; si allí hay algo
  /// estacionado o se acaba la acera, se pasa al otro lado por detrás del carro (nunca por debajo).
  /// Si el carro se le echa encima, ella se aparta: nunca la pisa.
  void _mascotaCorre(Carrera k, double dt) {
    if (mascota == null) return;
    final aparte = medioCamion + holguraMascota, borde = medioVia + anchoAcera - 70;
    if ((k.petZ - x).abs() > 4000) {
      // Al empezar o al revivir: aparece a su lado.
      k
        ..petZ = x + zMascota
        ..petLado = y + (y + aparte < borde ? aparte : -aparte);
    }
    final lado = k.petLado >= y ? 1.0 : -1.0;
    bool sirve(double s) => (y + s * aparte).abs() < borde && !_estorbo(k, x + zMascota, y + s * aparte, 120);
    // Se queda de su lado mientras pueda; si no, prueba el otro.
    final quiere = sirve(lado) ? lado : (sirve(-lado) ? -lado : lado);
    final cruza = quiere != lado;
    // Para cruzar, primero se queda atrás del carro; ya atrás, se pasa al otro lado.
    final atras = k.petZ < x + atrasMascota * .6;
    final metaZ = cruza && !atras ? x + atrasMascota : x + zMascota;
    k.petZ += vx * dt + (metaZ - k.petZ) * min(1.0, dt * (cruza ? 6 : 3));
    final metaLado = cruza && !atras ? y + lado * aparte : y + quiere * aparte;
    k.petLado += (metaLado - k.petLado).clamp(-2600 * dt, 2600 * dt);
    // El carro nunca la pisa: si está a su lado y el carro se le acerca, se aparta con él.
    if (k.petZ > x - 150 && k.petZ < x + largoCamion + 100 && (k.petLado - y).abs() < aparte) {
      k.petLado = y + (k.petLado >= y ? 1 : -1) * aparte;
    }
    k.petLado = k.petLado.clamp(-borde, borde);
    k.petPaso += max(vx, 0) * dt / 260;
  }

  /// Un carril sin autobuses cerca para revivir (primero el derecho, que es el de uno).
  double _ladoLibre(Carrera k) {
    for (final l in const [350.0, 900.0, -350.0, -900.0, 0.0]) {
      final ocupado =
          k.buses.any((b) => b.z > x - largoBus - 200 && b.z < x + 9000 && (b.b.lado - l).abs() < medioCamion + medioBus + 40) ||
          k.carros.any((c) => c.parado && c.z0 > x - largoCarro - 200 && c.z0 < x + 9000 && (c.lado0 - l).abs() < medioCamion + medioCarro + 40) ||
          [for (var i = 0; i < k.fresco.length; i++) k.zAsfaltadora(i)].any((a) => a > x - largoAsfaltadora - 200 && a < x + 9000 && (ladoAsfaltadora - l).abs() < medioCamion + medioAsfaltadora + 40);
      if (!ocupado) return l;
    }
    return 0;
  }

  /// Al revivir: en la última calle asfaltada (o al empezar el derrumbe), con el camino listo otra vez.
  void _revivirCamion() {
    final k = carrera!;
    vx = 0;
    k
      ..asfaltando = -1
      ..golpe = 0
      ..picado = 0
      ..enBorde = false;
    k.piedras.clear();
    k.disparos.clear();
    k.animales.removeWhere((a) => a.plaga == Plaga.zamuro);
    for (final a in k.animales) {
      if (a.z <= x) continue;
      a
        ..z = a.z0
        ..lado = a.lado0
        ..h = a.h0
        ..estado = 'espera'
        ..vida = 1
        ..reloj = .5;
    }
    for (final h in k.hoyos) {
      if (h.z > x) h.pisado = false;
    }
    for (final b in k.buses) {
      final z0 = b.b.tramo * largoTramo;
      if (z0 > x) {
        b
          ..z = z0
          ..activo = false;
      } else if (b.activo && (b.z - x).abs() < largoBus + largoCamion + 4000) {
        b.z = x + 9000;
      }
    }
    for (final c in k.carros) {
      if (c.z0 > x + (c.parado ? -4000 : 6000)) {
        c
          ..z = c.z0
          ..lado = c.lado0
          ..t = 0
          ..giro = 0
          ..estado = 'espera';
      } else {
        c.estado = 'fuera';
      }
    }
    y = _ladoLibre(k);
    final r = k.ruta;
    k.zamuroSig = r.zamuros.indexWhere((t) => t * largoTramo - 12000 > x);
    if (k.zamuroSig < 0) k.zamuroSig = r.zamuros.length;
    if (k.enRocas) {
      k.rocas.clear();
      final sig = k.rocaHecha.indexOf(false);
      if (sig >= 0) {
        k
          ..rocaSig = sig
          ..rocasT = r.rocas[sig].t - 1.8;
      }
    }
  }
}
