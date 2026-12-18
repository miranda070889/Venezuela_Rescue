part of 'mundo.dart';

/// San Fernando de Apure, desbordada de basura (mundo 13).
///
/// El camión del aseo cruza toda la ciudad a velocidad fija, por el canal de atrás: no atropella
/// ni choca, y se le puede brincar por encima (o ir parado en su techo). En cada punto hay bolsas
/// ([Nivel.bolsas]): se cargan con el botón y se lanzan a la tolva. La que no cae adentro queda
/// en la calle: hay que cargarla y lanzarla otra vez. Se puede caminar con la bolsa al hombro para
/// alcanzar el camión. Al final de la ciudad el camión espera junto al basurero.

/// Velocidad del camión, y su techo (donde se para el jugador).
const veloAseo = 175.0, techoAseo = -172.0;

/// Partes del camión, desde su centro: la tolva (atrás) y el techo.
const tolvaIzq = -228.0, tolvaDer = -112.0, yTolva = -112.0, techoIzq = -110.0, techoDer = 222.0;

/// Cuánto cae por segundo una bolsa en el aire, y hasta dónde se alcanza para cargarla.
const gravedadBolsa = 1500.0, alcanceBolsa = 78.0;

/// Cada cuánto va un poste de la calle (de ellos cuelgan las guayas) y a qué altura.
const cadaPosteAseo = 620.0, yGuayaAseo = -330.0;

/// Frente a un punto que falta por limpiar, el camión va a la mitad durante [duraLento] segundos:
/// da chance de lanzar todas las bolsas. Empieza cuando la tolva llega al punto.
const duraLento = 5.0, antesLento = 230.0;

/// Duelo: si el camión del rival va a más de esto del propio, se dibuja aparte.
const separaCamiones = 130.0;

class CamionAseo {
  CamionAseo(this.x);
  double x, v = veloAseo;

  /// Segundos que le quedan yendo despacio.
  double lento = 0;

  /// De 1 a 0: la tolva está tragando una bolsa.
  double traga = 0;
}

/// Duelo: una bolsa lanzada viaja como un disparo con este número más su forma.
const tiroBolsa = 100;

enum DondeBolsa { piso, mano, aire, dentro }

class Bolsa {
  Bolsa(this.punto, this.x, this.forma) : x0 = x;
  final int punto, forma;
  final double x0;
  double x, y = 0, vx = 0, vy = 0, giro = 0;
  DondeBolsa donde = DondeBolsa.piso;
}

extension MundoBasurero on Mundo {
  /// Altura de la guaya de la calle en [wx]: cuelga entre poste y poste.
  double alturaGuaya(double wx) {
    final u = wx / cadaPosteAseo % 1;
    return yGuayaAseo + 4 * u * (1 - u) * 44;
  }

  Bolsa? get bolsaEnMano => bolsas.where((b) => b.donde == DondeBolsa.mano).firstOrNull;

  /// Dónde espera el camión al final: junto a la entrada del basurero.
  double get finCamion => nivel.inicioJefe - 330;

  /// La bolsa que se puede cargar desde donde está el jugador.
  Bolsa? get bolsaCerca {
    Bolsa? mejor;
    for (final b in bolsas) {
      if (b.donde != DondeBolsa.piso || (b.x - x).abs() > alcanceBolsa || b.y > y + 90 || b.y < y - 130) continue;
      if (mejor == null || (b.x - x).abs() < (mejor.x - x).abs()) mejor = b;
    }
    return mejor;
  }

  /// Para el botón: 0 = nada que hacer, 1 = hay una bolsa a mano, 2 = lleva una para lanzar.
  int get accionBolsa => !basurero || muerto >= 0 || gano ? 0 : bolsaEnMano != null ? 2 : bolsaCerca != null ? 1 : 0;

  /// Bolsas de este punto que ya están en el camión.
  int bolsasDentro(int punto) => bolsas.where((b) => b.punto == punto && b.donde == DondeBolsa.dentro).length;

  void _crearBasurero() {
    for (final (k, n) in nivel.bolsas.indexed) {
      for (var i = 0; i < n; i++) {
        bolsas.add(Bolsa(k, postes[k].x + (i - (n - 1) / 2) * 54, (k * 3 + i) % 4));
      }
    }
    // Ratones también encima de los contenedores y los toldos: bajan al ver al jugador.
    for (final p in plataformas) {
      if (p.tipo == 'basurero' || p.tipo == 'toldo') iguanas.add(Iguana(Tipo.raton, p.x + p.w / 2, p.y));
    }
    for (final (k, gx) in nivel.iguanasGuaya.indexed) {
      iguanas.add(
        Iguana(Tipo.cable, gx, alturaGuaya(gx))
          ..especie = 'guaya'
          ..estado = 'camina'
          ..reloj = 1 + k % 3 * .6,
      );
    }
    jefe!
      ..altoJefe = 180
      ..largoJefe = 280
      ..y = -300;
  }

  /// Con qué fuerza sale la bolsa: de frente va lejos; apuntando arriba, alto y cerca; con abajo,
  /// un toquecito (para cuando se está junto a la tolva).
  (double, double) get _impulso {
    final e = entrada;
    final (vx0, vy0) = e.arriba ? (230.0, -900.0) : e.abajo ? (110.0, -540.0) : (400.0, -760.0);
    return (dir * vx0 + vx * .5, vy0);
  }

  /// De dónde sale la bolsa al lanzarla.
  (double, double) get _salidaBolsa => (x + dir * 16, y - 118);

  /// ¿Entra en la tolva la bolsa que fue de ([xa], [ya]) a ([xb], [yb]) con el camión en [cx]?
  /// Por arriba, o por la boca de atrás.
  static bool _entra(double xa, double ya, double xb, double yb, double cx) =>
      (ya <= yTolva && yb >= yTolva && xb > cx + tolvaIzq && xb < cx + tolvaDer) || (xa <= cx + tolvaIzq && xb > cx + tolvaIzq && yb > yTolva && yb < -34);

  /// Dónde estará el camión dentro de [dt] segundos, y cuánto le queda de ir despacio.
  (double, double) _avanzaCamion(double cx, double lento, double dt) {
    final nx = min(cx + (lento > 0 ? veloAseo / 2 : veloAseo) * dt, finCamion);
    for (final p in postes) {
      if (!p.listo && cx < p.x + antesLento && nx >= p.x + antesLento) return (nx, duraLento);
    }
    return (nx, max(0, lento - dt));
  }

  /// Por dónde iría la bolsa si se lanza ahora (para dibujar los puntos) y si caería adentro.
  ({List<(double, double)> puntos, bool cae}) trayectoria() {
    final puntos = <(double, double)>[];
    var (bx, by) = _salidaBolsa;
    var (bvx, bvy) = _impulso;
    var cx = camion.x, lento = camion.lento;
    const dt = 1 / 60;
    for (var k = 0; k < 130; k++) {
      final ax = bx, ay = by;
      bvy += gravedadBolsa * dt;
      bx += bvx * dt;
      by += bvy * dt;
      (cx, lento) = _avanzaCamion(cx, lento, dt);
      if (_entra(ax, ay, bx, by, cx)) return (puntos: puntos, cae: true);
      if (_chocaTecho(ay, bx, by, cx) || by > 0) break;
      if (k % 4 == 3) puntos.add((bx, by));
    }
    return (puntos: puntos, cae: false);
  }

  static bool _chocaTecho(double ya, double xb, double yb, double cx) => ya <= techoAseo && yb >= techoAseo && xb > cx + tolvaDer && xb < cx + techoDer;

  void _basurero(double dt) {
    final c = camion;
    if (!gano) {
      final (nx, lento) = _avanzaCamion(c.x, c.lento, dt);
      c
        ..v = nx >= finCamion ? 0 : lento > 0 ? veloAseo / 2 : veloAseo
        ..x = nx
        ..lento = lento;
    }
    c.traga = max(0, c.traga - dt * 1.1);
    _volarBolsas(dt);
    _volarAjenas(dt);
    final toca = entrada.agarra;
    entrada.agarra = false;
    if (muerto >= 0 || gano) return;
    if (toca) _usarBolsa();
    final j = jefe;
    if (enJefe && j != null && j.viva && j.estado == 'aletea') {
      // El ventarrón de sus alas empuja hacia atrás.
      x = (x + (x < j.x ? -1 : 1) * 190 * dt).clamp(this.inicioJefe - 60, this.finArena);
      if (rnd.nextDouble() < dt * 30) particulas.add(Particula(j.x, -20 - rnd.nextDouble() * 160, (x < j.x ? -1 : 1) * 700, -20, .7, 0xffd8cdb0, 3));
    }
    _avisosBasurero();
  }

  /// El botón: carga la bolsa que tiene cerca, o lanza la que lleva.
  void _usarBolsa() {
    final b = bolsaEnMano;
    if (b == null) {
      final n = bolsaCerca;
      if (n == null) return;
      n.donde = DondeBolsa.mano;
      sonar('bolsa');
      _chispas(n.x, n.y - 20, 6, 0xffb8b0a0, 120);
      if (_avisado.add('cargada')) _avisar('Puntos verdes: ¡lánzala!');
      return;
    }
    final (bx, by) = _salidaBolsa;
    final (bvx, bvy) = _impulso;
    b
      ..donde = DondeBolsa.aire
      ..x = bx
      ..y = by
      ..vx = bvx
      ..vy = bvy;
    if (enLinea) tiros.add([bx.round(), by.round(), bvx.round(), bvy.round(), tiroBolsa + b.forma]);
    sonar('lanza');
  }

  void _volarBolsas(double dt) {
    final c = camion;
    for (final b in bolsas) {
      if (b.donde == DondeBolsa.mano) {
        b
          ..x = x
          ..y = y;
      }
      // Las de este punto ya las botó el rival del duelo.
      if (postes[b.punto].listo && b.donde != DondeBolsa.dentro) {
        _chispas(b.x, b.y - 20, 8, 0xff9ad8ff, 160);
        b.donde = DondeBolsa.dentro;
        continue;
      }
      if (b.donde != DondeBolsa.aire) continue;
      final ax = b.x, ay = b.y;
      b
        ..vy += gravedadBolsa * dt
        ..x += b.vx * dt
        ..y += b.vy * dt
        ..giro += b.vx * dt * .012;
      if (_entra(ax, ay, b.x, b.y, c.x)) {
        _botar(b);
        continue;
      }
      if (_chocaTecho(ay, b.x, b.y, c.x)) {
        // Rebota en el techo y rueda hacia atrás.
        b
          ..y = techoAseo
          ..vy = -b.vy.abs() * .35
          ..vx = c.v - 170;
        sonar('bolsa');
        continue;
      }
      var piso = 0.0;
      for (final p in plataformas) {
        if (p.solida && b.x > p.x && b.x < p.x + p.w && ay <= p.y + 1) piso = min(piso, p.y);
      }
      if (b.y < piso) continue;
      _caerBolsa(b, b.x, piso);
      if (!enJefe) _avisar('¡Cayó afuera! Lánzala otra vez');
    }
  }

  /// La bolsa que lanzó el rival: se ve volar hasta su camión (o caer a la calle). No cuenta aquí.
  void _bolsaAjena(List<int> d, double atraso) {
    if (!basurero) return;
    bolsasRival.add(
      Bolsa(0, d[0].toDouble(), (d[4] - tiroBolsa).clamp(0, 3))
        ..donde = DondeBolsa.aire
        ..y = d[1].toDouble()
        ..vx = d[2].toDouble()
        ..vy = d[3].toDouble(),
    );
    for (var t = atraso; t > 0; t -= 1 / 60) {
      _volarAjenas(min(t, 1 / 60));
    }
  }

  void _volarAjenas(double dt) {
    final cx = camionRival ?? camion.x;
    bolsasRival.removeWhere((b) {
      final ax = b.x, ay = b.y;
      b
        ..vy += gravedadBolsa * dt
        ..x += b.vx * dt
        ..y += b.vy * dt
        ..giro += b.vx * dt * .012;
      if (_entra(ax, ay, b.x, b.y, cx)) {
        // Si los dos camiones van juntos, se ve tragar al de aquí.
        if ((cx - camion.x).abs() < separaCamiones) camion.traga = 1;
        if ((b.x - x).abs() < 1100) sonar('compacta');
        _chispas(b.x, yTolva, 18, 0xff9af06a, 300);
        return true;
      }
      if (_chocaTecho(ay, b.x, b.y, cx)) {
        b
          ..y = techoAseo
          ..vy = -b.vy.abs() * .35
          ..vx = -20;
      }
      if (b.y < 0) return false;
      if ((b.x - x).abs() < 1100) sonar('bolsa');
      _chispas(b.x, -8, 8, 0xffa89c88, 150);
      return true;
    });
  }

  /// La bolsa queda en la calle: nunca dentro de un hueco ni en la arena del jefe.
  void _caerBolsa(Bolsa b, double bx, double by) {
    final h = huecoEn(bx);
    if (h != null) {
      bx = h.a - 60;
      by = 0;
    }
    b
      ..donde = DondeBolsa.piso
      ..x = bx.clamp(80.0, nivel.inicioJefe - 200)
      ..y = by
      ..vx = 0
      ..vy = 0
      ..giro = 0;
    sonar('bolsa');
    _chispas(b.x, by - 8, 8, 0xffa89c88, 150);
  }

  void _botar(Bolsa b) {
    b.donde = DondeBolsa.dentro;
    camion.traga = 1;
    sonar('compacta');
    _chispas(camion.x - 170, yTolva, 18, 0xff9af06a, 300);
    final p = postes[b.punto], total = nivel.bolsas[b.punto], van = bolsasDentro(b.punto);
    p.progreso = van / total;
    if (van >= total) {
      _cumplir(p);
    } else {
      _avisar('¡Adentro! Falta${total - van == 1 ? '' : 'n'} ${total - van}');
    }
  }

  /// Al morir suelta la bolsa donde estaba.
  void _soltarBolsa() {
    final b = bolsaEnMano;
    if (b != null) _caerBolsa(b, x, 0);
  }

  /// Al revivir, el camión viene otra vez detrás del jugador (si ya había pasado).
  void _revivirBasurero() {
    if (enJefe) return;
    camion
      ..x = min(camion.x, puntoX - 300)
      ..lento = 0;
  }

  /// El techo del camión: el jugador cae encima y va montado.
  bool _pisaCamion(double yAntes) {
    final d = x - camion.x;
    if (vy < 0 || d < techoIzq - 12 || d > techoDer + 12 || yAntes > techoAseo + 1 || y < techoAseo) return false;
    y = techoAseo;
    vy = 0;
    return true;
  }

  void _avisosBasurero() {
    if (enJefe) return;
    if (bolsaCerca != null && bolsaEnMano == null && _avisado.add('bolsa')) _avisar('¡Toca el botón de la bolsa!');
    if (enTecho && _avisado.add('techo')) _avisar('¡Vas montado en el camión!');
    for (final (k, p) in postes.indexed) {
      if (!p.listo && camion.x > p.x + 750 && x < p.x + 500 && _avisado.add('tarde$k')) _avisar('¡Se va el camión! ¡Alcánzalo!');
      if (!p.listo && bolsaEnMano == null && x > p.x + 700 && _avisado.add('falta$k')) _avisar('¡Quedaron bolsas atrás!');
    }
    if (x > finCamion - 700 && listos < postes.length && _avisado.add('espera')) _avisar('El camión espera: trae lo que falta');
  }

  /// Iguana de las guayas: camina por el cable; al ver al jugador le tira basura o se le lanza
  /// encima, y entonces sigue por la calle.
  void _iguanaGuaya(Iguana i, double dt, double dx, bool activo) {
    final cerca = dx.abs();
    switch (i.estado) {
      case 'avisa':
        i
          ..dir = dx > 0 ? 1 : -1
          ..boca = 1;
        if (i.reloj > 0) return;
        if (i.segunda) {
          i
            ..estado = 'salta'
            ..vx = (dx / .75).clamp(-420.0, 420.0)
            ..vy = -180;
        } else {
          const t = 1.1, g = 1100.0;
          proyectiles.add(Proyectil(TipoProy.piedra, i.x, i.y - 30, dx / t, (-40 - (i.y - 30)) / t - g * t / 2));
          sonar('lanza');
          i
            ..estado = 'camina'
            ..reloj = 2.4 + rnd.nextDouble();
        }
      case 'salta':
        i
          ..vy += 1300 * dt
          ..x += i.vx * dt
          ..y += i.vy * dt;
        if (i.y >= 0) {
          if (huecoEn(i.x) != null) {
            i.caida = 0;
            return;
          }
          i
            ..y = 0
            ..vx = 0
            ..vy = 0
            ..estado = 'corre';
        }
      case 'corre':
        _piso(i, dt, dx);
      default:
        i.boca = 0;
        if ((i.x - i.x0).abs() > 230 && (i.x - i.x0) * i.dir > 0) i.dir = -i.dir;
        i
          ..x += i.dir * 95 * dt
          ..y = alturaGuaya(i.x);
        if (activo && i.reloj <= 0 && cerca < 480) {
          i
            ..estado = 'avisa'
            ..segunda = cerca < 300 && rnd.nextDouble() < .5
            ..reloj = .5;
          sonar('iguana');
        }
    }
  }

  /// El Zamurote: cada ataque se anuncia y tiene su forma de esquivarlo.
  ///   picada  -> sube, marca la sombra y cae: apartarse; queda mareado (doble daño)
  ///   embiste -> cruza la arena volando bajito: agacharse
  ///   lanza   -> tira tres bolsas de basura: moverse entre las sombras
  ///   lluvia  -> revuelve la basura y llueven bolsas
  ///   aletea  -> un ventarrón que empuja y trae bolas de basura rodando: saltarlas
  ///   llama   -> llama a una pareja de zamuros
  void _zamurote(Iguana i, double dt, double dx, bool activo) {
    final furia = i.vida < vidaFuriaJefe;
    final a = this.inicioJefe + 130, b = this.finArena - 130;
    i.boca = 0;
    switch (i.estado) {
      case 'espera':
        i.dir = dx > 0 ? 1 : -1;
        _vuela(i, x - i.dir * 330, -150 - 70 * sin(i.t * 1.4), 210, dt);
        if (i.reloj > 0 || !activo) return _encerrar(i, a, b);
        final solo = !iguanas.any((o) => o.tipo == Tipo.zamuro && o.viva && o.x > this.inicioJefe - 200);
        final op = ['picada', 'picada', 'embiste', 'lanza', 'lluvia', 'aletea', if (solo) 'llama']..removeWhere((o) => o == i.ultimo);
        i
          ..ultimo = op[rnd.nextInt(op.length)]
          ..estado = i.ultimo
          ..segunda = false
          ..reloj = const {'picada': 1.35, 'embiste': 1.2, 'aletea': 1.7}[i.ultimo] ?? .85;
        // Para embestir se va a la orilla de más lejos.
        if (i.estado == 'embiste') {
          i.metaX = x < (a + b) / 2 ? b : a;
          if (_avisado.add('agacha')) _avisar('¡Agáchate cuando pase volando bajito!');
        }
        sonar('graznido');
        sonar('ruge');
      case 'picada':
        _vuela(i, i.reloj > .5 ? x : i.x, -400, 520, dt);
        if (i.reloj <= 0) {
          i
            ..estado = 'cae'
            ..vx = 0
            ..vy = 420;
        }
      case 'cae':
        i
          ..boca = 1
          ..vy += 2400 * dt
          ..y += i.vy * dt;
        if (i.y >= 0) {
          i
            ..y = 0
            ..vy = 0
            ..estado = 'mareada'
            ..reloj = furia ? 1.7 : 2.2;
          temblor = .45;
          sonar('piedra');
          _chispas(i.x, -10, 30, 0xff8a7a58, 420);
          if (furia) {
            for (final s in [-1, 1]) {
              proyectiles.add(Proyectil(TipoProy.onda, i.x + s * 130, -16, s * 310, 0));
            }
          }
        }
      case 'mareada':
        if (i.reloj <= 0) _descansa(i, 1.2);
      case 'embiste':
        if (i.reloj > 0) {
          // Se acomoda en la orilla, a ras del piso.
          _vuela(i, i.metaX, -92, 620, dt);
          i.dir = i.metaX > (a + b) / 2 ? -1 : 1;
        } else {
          i
            ..boca = 1
            ..y = -92
            ..x += i.dir * (furia ? 760 : 640) * dt;
          if (i.dir > 0 ? i.x >= b : i.x <= a) {
            if (furia && !i.segunda) {
              i
                ..segunda = true
                ..metaX = i.dir > 0 ? b : a
                ..reloj = .6;
            } else {
              _descansa(i, 1.5);
            }
          }
        }
      case 'lanza':
        i
          ..dir = dx > 0 ? 1 : -1
          ..boca = 1;
        _vuela(i, i.x, -260, 200, dt);
        if (i.reloj <= 0) {
          sonar('lanza');
          const t = 1.05, g = 900.0;
          final py = i.y - 30;
          for (var k = -1; k <= (furia ? 2 : 1); k++) {
            proyectiles.add(Proyectil(TipoProy.ladrillo, i.x, py, (x + k * 190 - i.x) / t, (-40 - py) / t - g * t / 2));
          }
          _descansa(i, 1.5);
        }
      case 'lluvia':
        i.boca = 1;
        _vuela(i, (a + b) / 2, -330, 420, dt);
        temblor = max(temblor, .12);
        if (i.reloj <= 0) {
          sonar('graznido');
          for (var k = 0; k < (furia ? 8 : 6); k++) {
            // Una siempre va hacia el jugador; las demás, sueltas por la arena.
            final bx = k == 2 ? x : a + rnd.nextDouble() * (b - a);
            proyectiles.add(Proyectil(TipoProy.ladrillo, bx, -760, 0, 60, espera: .15 + k * .28));
          }
          _descansa(i, 2.6);
        }
      case 'aletea':
        i
          ..dir = dx > 0 ? 1 : -1
          ..boca = .6;
        _vuela(i, dx > 0 ? a : b, -120, 520, dt);
        if (!i.segunda && i.reloj < .7) {
          i.segunda = true;
          sonar('lanza');
          proyectiles.add(Proyectil(TipoProy.rodante, i.x + i.dir * 150, -34, i.dir * (furia ? 420 : 350), 0));
        }
        if (i.reloj <= 0) _descansa(i, 1.4);
      case 'llama':
        i.boca = 1;
        _vuela(i, i.x, -300, 200, dt);
        if (i.reloj <= 0) {
          sonar('graznido');
          final alto = Iguana(Tipo.zamuro, (x - 340).clamp(a, b), -360)
            ..alta = true
            ..reloj = 1.4;
          final bajo = Iguana(Tipo.zamuro, (x + 340).clamp(a, b), -240)
            ..reloj = 2.4
            ..par = alto;
          alto.par = bajo;
          _nuevas.addAll([alto, bajo]);
          _descansa(i, 2.2);
        }
    }
    _encerrar(i, a, b);
  }

  void _encerrar(Iguana i, double a, double b) {
    i
      ..x = i.x.clamp(a, b)
      ..y = min(0, i.y);
  }
}
