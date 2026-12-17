part of 'mundo.dart';

/// Las minas del sur de Bolívar (mundo 12).
///
/// Las colinas suben el piso de las reglas (ver [Mundo.pisoEn]): el jugador, las ratas, los
/// mangos y los árboles van sobre ellas. Los pozos de agua dorada se bucean como los canales
/// de los médanos, pero cada uno es su propio canal: se entra, se baja hasta el fondo por la
/// pepita (el objetivo) y se sale de un brinco. En la mina se va en carrito, siempre adelante.

/// Velocidad del carrito en la mina, y lo que brinca.
const veloVagon = 440.0, saltoVagon = 930.0;

/// Las grúas de la carretera: alto (lo que hay que saltar), largo, velocidad y cada cuánto
/// sale una. Encima de la grúa se rebota.
const altoGrua = 150.0, largoGrua = 340.0, veloGrua = 225.0, cadaGrua = 3.8;

/// Cuánto más grande se dibuja la grúa que su dibujo base (104 de alto).
const escalaGrua = altoGrua / 104;

/// Altura de la rama donde espera la rata del árbol, sobre el piso.
const yRamaRata = -232.0;

/// Los hermanos Ratazo: hasta dónde trepan por las paredes de la arena y qué tan rápido corren.
const trepaRatazo = 320.0, veloRatazo = 520.0, veloRatazoFuria = 650.0;

/// Una grúa que baja por la carretera hacia el jugador.
class Grua {
  Grua(this.x);
  double x, t = 0;

  /// Ya le pegó al jugador (no vuelve a pegarle).
  bool pego = false;
}

extension MundoMinas on Mundo {
  /// Altura de las colinas en [wx] (hacia arriba es positivo): una loma suave por colina.
  double alturaColina(double wx) {
    for (final (a, b, h) in nivel.colinas) {
      if (wx > a && wx < b) return h * (1 - cos(2 * pi * (wx - a) / (b - a))) / 2;
    }
    return 0;
  }

  /// Ya pasó la bocamina y todavía no sale por el otro lado.
  bool get enMina {
    final m = nivel.mina;
    return m != null && x >= m.$1 && x < m.$2;
  }

  /// Va montado en el carrito.
  bool get enVagon => minas && muerto < 0 && enMina && !gano;

  /// Las paredes de roca de la arena de los Ratazos (por donde trepan): caben en la pantalla.
  double get paredIzqMina => this.inicioJefe + 40;
  double get paredDerMina => this.finArena - 50;

  /// ¿Está [wx] dentro de la mina?
  bool dentroMina(double wx) {
    final m = nivel.mina;
    return m != null && wx >= m.$1 && wx < m.$2;
  }

  void _crearMinas() {
    Iguana ig(Tipo t, double x, double y, String e) {
      final i = Iguana(t, x, y)..especie = e;
      iguanas.add(i);
      return i;
    }

    // Lo que se creó sobre el piso plano sube con las colinas: mangos y monos.
    for (final g in mangos) {
      if (!dentroMina(g.x)) g.y += pisoEn(g.x);
    }
    for (final i in iguanas) {
      if (i.tipo == Tipo.mono) i.y += pisoEn(i.x);
    }
    for (final (k, x) in nivel.ratas.indexed) {
      ig(Tipo.piso, x, pisoEn(x), 'rata')
        ..estado = 'patrulla'
        ..reloj = .4 + k % 3 * .5;
    }
    for (final (k, x) in nivel.ratasArbol.indexed) {
      ig(Tipo.arbol, x + 70, pisoEn(x) + yRamaRata, 'rataArbol').reloj = 1 + k * .4;
    }
    for (final (k, x) in nivel.ratasMina.indexed) {
      ig(Tipo.piso, x, 0, 'rataMina')
        ..estado = 'patrulla'
        ..reloj = k % 2 * .4;
    }
    for (final (k, (x, y)) in nivel.guacamayas.indexed) {
      ig(Tipo.guacamaya, x, y + pisoEn(x), '')
        ..estado = 'vuela'
        ..reloj = 2 + k * .7
        ..t = k * 1.3;
    }
    // Mangos dentro del agua de los pozos.
    for (final c in nivel.canales) {
      for (var mx = c.a + 70; mx < c.b - 50; mx += 85) {
        mangos.add(Mango(mx, 110 + sin(mx * .02) * 50));
      }
    }
    // Los hermanos Ratazo: uno espera en el piso y el otro, colgado arriba de la pared.
    final j = jefe!
      ..especie = 'ratota'
      ..altoJefe = 150
      ..largoJefe = 210
      ..x = this.finArena - 330
      ..estado = 'espera'
      ..reloj = 1.2;
    iguanas.add(
      Iguana(Tipo.jefe, paredDerMina, -trepaRatazo)
        ..especie = 'ratota'
        ..altoJefe = 150
        ..largoJefe = 210
        ..vida = j.vida
        ..estado = 'acecha'
        ..reloj = 2.6
        ..orden = 1,
    );
  }

  /// Los hermanos Ratazo vuelven a su lugar cuando el jugador revive.
  void _revivirMinas() {
    gruas.clear();
    var k = 0;
    for (final i in iguanas) {
      if (i.tipo != Tipo.jefe || !i.viva) continue;
      i
        ..x = k == 0 ? this.finArena - 330 : paredDerMina
        ..y = k == 0 ? 0 : -trepaRatazo
        ..vx = 0
        ..vy = 0
        ..estado = k == 0 ? 'espera' : 'acecha'
        ..reloj = 1.5 + k * 1.2;
      k++;
    }
  }

  /// Lo de cada paso: las grúas, los avisos y el polvo de las ruedas del carrito.
  void _minas(double dt) {
    _gruasMina(dt);
    if (muerto >= 0 || gano) return;
    // En la arena no se pasa de las paredes de roca.
    if (enJefe) x = x.clamp(paredIzqMina + 34, paredDerMina - 34);
    final m = nivel.mina!;
    if (!enMina && (m.$1 - x).abs() < 600 && _avisado.add('bocamina')) _avisar('¡La bocamina! Adentro te espera un carrito');
    if (x >= m.$2 && _avisado.add('salida')) {
      puntoX = m.$2 + 160;
      puntoY = pisoEn(puntoX);
      _avisar('¡Saliste de la mina!');
    }
    for (final (k, c) in nivel.canales.indexed) {
      if ((x - c.a).abs() < 260 && !postes[k].listo && _avisado.add('pozo$k')) {
        _avisar(k == 0 ? '¡Un pozo de oro! Lánzate y bucea hasta el fondo' : '¡Otro pozo dorado! Saca la pepita del fondo');
      }
      if (!postes[k].listo && x > c.b + 420 && !enJefe && _avisado.add('falta$k')) _avisar('¡Te faltó una pepita! Está en el pozo de atrás');
    }
  }

  /// Bajo el agua del pozo: tocar la pepita del fondo la rescata.
  void _pepitas() {
    for (final p in postes) {
      if (p.listo || (p.x - x).abs() > 80 || y < fondoCanal - 70) continue;
      _cumplir(p);
      _chispas(p.x, fondoCanal - 20, 30, 0xffffd84a, 360);
    }
  }

  /// En la mina, montado en el carrito: siempre avanza. Se brinca (el carrito brinca con uno)
  /// sobre el riel roto y los derrumbes, y se dispara hacia adelante.
  void _vagon(double dt) {
    final e = entrada, a = nivel.mina!.$1;
    if (_avisado.add('mina')) {
      _avisar('¡A la mina! Brinca el riel roto y los derrumbes');
      puntoX = a + 60;
      puntoY = 0;
      sonar('tierra');
    }
    nada = false;
    agachado = false;
    agache = 0;
    dir = 1;
    _escudo(dt);
    vx += (veloVagon - vx).clamp(-900 * dt, 900 * dt);
    var ang = 0.0;
    if (e.angulo != null) {
      final an = e.angulo!;
      ang = atan2(sin(an), max(.25, cos(an)));
    } else if (e.arriba) {
      ang = -pi / 4;
    }
    final pulso = e.saltoPulsado || (e.salto && !_saltoAntes);
    e.saltoPulsado = false;
    _coyote = suelo ? .12 : _coyote - dt;
    _buffer = pulso ? .2 : _buffer - dt;
    if (_buffer > 0 && _coyote > 0) {
      vy = -saltoVagon * (superSalto ? fuerzaSuperSalto : 1.0);
      suelo = false;
      _buffer = _coyote = 0;
      sonar('salto');
      _chispas(x, -4, 10, 0xffffc060, 220);
    }
    _saltoAntes = e.salto;
    vy = min(vy + (vy.abs() < 130 && e.salto ? 1500 : (vy > 0 ? 2600 : 2250)) * dt, 1100);
    final yAntes = y;
    x += vx * dt;
    y += vy * dt;
    suelo = false;
    if (huecoEn(x) == null && y >= 0 && yAntes <= 24) {
      y = 0;
      vy = 0;
      suelo = true;
      sueloX = x;
    }
    if (y > 330) {
      _morir();
      return;
    }
    // Chispas de las ruedas contra el riel.
    if (suelo && rnd.nextDouble() < dt * 9) _chispas(x - 20 + rnd.nextDouble() * 40, -2, 2, 0xffffd070, 160);
    // Los derrumbes sobre el riel: hay que brincarlos.
    for (final r in nivel.rocasMina) {
      if ((x - r).abs() < 48 && y > -78 && invul <= 0) {
        temblor = .35;
        sonar('piedra');
        _chispas(r, -40, 18, 0xff9a8070, 300);
        _danar(1);
        vx = veloVagon * .35;
        if (muerto >= 0) return;
      }
    }
    fase += dt * 8;
    invul -= dt;
    recarga -= dt;
    apunta += (ang - apunta) * min(1, dt * 24);
    _disparos(ang, dt);
    _tomarMangos();
  }

  /// Las grúas de la carretera: salen de lejos por delante y vienen de frente. Hay que
  /// saltarlas; quien cae encima rebota.
  void _gruasMina(double dt) {
    gruaT -= dt;
    final zona = nivel.gruas.where((z) => x > z.$1 - 250 && x < z.$2 - 300).firstOrNull;
    if (zona != null && !enJefe && gruaT <= 0 && muerto < 0) {
      // Nace fuera de la pantalla, siempre dentro de su carretera.
      final gx = x + 1150;
      if (gx < zona.$2 + 200) {
        gruas.add(Grua(gx));
        gruaT = cadaGrua + rnd.nextDouble() * 1.6;
        if (_avisado.add('grua')) _avisar('¡Grúas en la vía! Sáltalas por encima');
      }
    }
    for (final g in gruas) {
      g
        ..t += dt
        ..x -= veloGrua * dt;
    }
    gruas.removeWhere((g) => g.x < x - 1500 || g.x < (nivel.gruas.where((z) => g.x > z.$1 - 600).lastOrNull?.$1 ?? 0) - 500);
    if (muerto >= 0 || gano) return;
    for (final g in gruas) {
      final d = x - g.x;
      if (d.abs() > largoGrua / 2 + 14) continue;
      if (vy > 0 && y <= -altoGrua + 26) {
        // Cayó encima: rebota.
        y = -altoGrua;
        vy = -880;
        sonar('salto');
        _chispas(x, y, 10, 0xffffd060, 220);
      } else if (y > -altoGrua + 10 && invul <= 0 && !g.pego) {
        g.pego = true;
        temblor = .4;
        sonar('golpe');
        _chispas(x, y - 50, 16, 0xffffc040, 300);
        _danar(1);
        vy = -560;
        vx = -420;
      }
    }
  }

  /// Un disparo de rata: sale del cañón del fusil hacia el pecho del jugador.
  void _tiro(Iguana i, {double escala = 1, double desvio = 0}) {
    final px = i.x + i.dir * 58 * escala, py = i.y - 60 * escala;
    final a = atan2(y - (enVagon ? 78 : 62) - py, x - px) + desvio;
    proyectiles.add(Proyectil(TipoProy.tiro, px, py, cos(a) * 640, sin(a) * 640));
    i.boca = 1;
    sonar('canon');
  }

  /// La bala de una rata se apaga al tocar la tierra o la pared de la mina.
  bool _tiroChoca(Proyectil p) {
    if (p.t < 2.2 && p.y < pisoEn(p.x) - 2 && (!dentroMina(p.x) || p.y > -330)) return false;
    p.muerto = true;
    _chispas(p.x, p.y, 6, 0xffd8a060, 160);
    return true;
  }

  /// Las ratas armadas. Las del árbol disparan ráfagas desde la rama. Las del piso patrullan;
  /// al ver al jugador se plantan, apuntan, disparan una ráfaga y, si está cerca, se le lanzan
  /// encima (a veces de un brinco). Nunca se caen a los pozos ni salen de su zona.
  void _rataMinera(Iguana i, double dt, double dx, bool activo) {
    final cerca = dx.abs();
    i.boca = max(0, i.boca - dt * 5);
    if (i.especie == 'rataArbol') {
      i.dir = dx > 0 ? 1 : -1;
      if (activo && i.reloj <= 0 && cerca < 700 && cerca > 40) {
        i.orden++;
        _tiro(i, desvio: (rnd.nextDouble() - .5) * .08);
        i.reloj = i.orden % 3 != 0 ? .18 : 1.2 + rnd.nextDouble() * .5;
      }
      return;
    }
    final mina = i.especie == 'rataMina';
    // En el aire (brincando o cayendo).
    final piso = pisoEn(i.x);
    if (i.vy != 0 || i.y < piso - 1) {
      i.vy += 2300 * dt;
      i.x += i.vx * dt;
      i.y += i.vy * dt;
      final p2 = pisoEn(i.x);
      if (i.y >= p2 && huecoEn(i.x) == null) {
        i
          ..y = p2
          ..vy = 0
          ..vx = 0;
      }
      if (i.y > 300) i.caida = 0;
      return;
    }
    void mover(double v) {
      final nx = i.x + i.dir * v * dt;
      // No se mete en los pozos, ni sale de la mina (o entra a ella), ni pasa a la arena.
      final borde = nx + i.dir * 40;
      if (huecoEn(borde) != null || dentroMina(borde) != mina || borde > this.inicioJefe - 100) {
        i.dir = -i.dir;
        return;
      }
      i
        ..x = nx
        ..y = pisoEn(nx);
    }

    switch (i.estado) {
      case 'apunta':
        i.dir = dx > 0 ? 1 : -1;
        if (i.reloj <= 0) {
          i
            ..estado = 'dispara'
            ..orden = mina ? 3 : 4 + rnd.nextInt(2)
            ..reloj = 0;
        }
      case 'dispara':
        i.dir = dx > 0 ? 1 : -1;
        if (i.reloj <= 0) {
          _tiro(i, desvio: (rnd.nextDouble() - .5) * .06);
          i
            ..orden -= 1
            ..reloj = .14;
          if (i.orden <= 0) {
            final carga = cerca < 480 || mina;
            i
              ..estado = carga ? 'carga' : 'pausa'
              ..reloj = carga ? 1.1 : .6 + rnd.nextDouble() * .4;
          }
        }
      case 'carga':
        i.dir = dx > 0 ? 1 : -1;
        mover(mina ? 230 : 300);
        // Se lanza de un brinco cuando ya está encima.
        if (cerca < 260 && cerca > 60 && i.vy == 0 && rnd.nextDouble() < dt * 3) {
          i
            ..vy = -680
            ..vx = i.dir * 320;
          sonar('chillido');
        }
        if (i.reloj <= 0) {
          i
            ..estado = 'pausa'
            ..reloj = .35;
        }
      case 'pausa':
        i.dir = dx > 0 ? 1 : -1;
        if (i.reloj <= 0) i.estado = 'patrulla';
      default:
        // Patrulla: va y viene cerca de donde empezó.
        if ((i.x - i.x0).abs() > 170 && (i.x - i.x0) * i.dir > 0) i.dir = -i.dir;
        mover(85);
        if (activo && i.reloj <= 0 && cerca < (mina ? 950 : 820) && (y - i.y).abs() < 420) {
          i
            ..estado = 'apunta'
            ..reloj = mina ? .3 : .32;
          sonar('chillido');
        }
    }
  }

  /// Los hermanos Ratazo: dos ratas gigantes que se turnan para atacar.
  ///   espera -> recién llega
  ///   corre  -> atraviesa la arena; si llega a la pared, trepa
  ///   trepa  -> sube por la pared (la orilla de la pantalla)
  ///   acecha -> agarrada arriba de la pared, mira al jugador
  ///   clava  -> se lanza desde la pared hacia el jugador
  ///   salta  -> brinco alto desde el piso hacia el jugador
  ///   dispara-> ráfaga con el fusil
  ///   mareada-> recién cae de un brinco: no hace daño y recibe el doble
  void _ratazo(Iguana i, double dt, double dx, bool activo) {
    final furia = i.vida < vidaFuriaJefe;
    final a = paredIzqMina, b = paredDerMina;
    final otro = iguanas.where((o) => o.tipo == Tipo.jefe && o != i && o.viva).firstOrNull;
    final arribaOtro = otro != null && const {'trepa', 'acecha', 'clava'}.contains(otro.estado);
    final v = furia ? veloRatazoFuria : veloRatazo;
    i.boca = max(0, i.boca - dt * 4);

    void decidir() {
      final r = rnd.nextDouble();
      i.dir = dx > 0 ? 1 : -1;
      if (r < .38) {
        // Brinco hacia el jugador.
        final t = .85;
        i
          ..estado = 'salta'
          ..vx = (dx / t).clamp(-760.0, 760.0)
          ..vy = -1050;
        sonar('chillido');
      } else if (r < .7 || arribaOtro) {
        i
          ..estado = 'dispara'
          ..orden = furia ? 5 : 3
          ..reloj = .35;
      } else {
        // Corre hacia la pared de más lejos, pasando por encima del jugador.
        i
          ..estado = 'corre'
          ..dir = i.x < (a + b) / 2 ? 1 : -1
          ..reloj = 9;
        sonar('ruge');
      }
    }

    void volar(double g) {
      i
        ..vy += g * dt
        ..x = (i.x + i.vx * dt).clamp(a + 30, b - 30)
        ..y += i.vy * dt;
      if (i.y >= 0 && i.vy > 0) {
        i
          ..y = 0
          ..vy = 0
          ..vx = 0
          ..estado = 'mareada'
          ..reloj = furia ? .7 : .95;
        temblor = max(temblor, .35);
        sonar('piedra');
        _chispas(i.x, -6, 22, 0xffd8a060, 320);
      }
    }

    switch (i.estado) {
      case 'corre':
        i.x += i.dir * v * dt;
        i.y = 0;
        if (rnd.nextDouble() < dt * 6) _chispas(i.x - i.dir * 60, -4, 2, 0xffd8a060, 140);
        if (i.x <= a + 40 || i.x >= b - 40) {
          i.x = i.x.clamp(a + 40, b - 40);
          if (arribaOtro) {
            decidir();
          } else {
            i
              ..x = i.x < (a + b) / 2 ? a : b
              ..estado = 'trepa';
          }
        }
      case 'trepa':
        i.y -= (furia ? 470 : 380) * dt;
        if (i.y <= -trepaRatazo) {
          i
            ..y = -trepaRatazo
            ..estado = 'acecha'
            ..reloj = furia ? .35 : .65;
        }
      case 'acecha':
        i.dir = dx > 0 ? 1 : -1;
        if (activo && i.reloj <= 0) {
          // Se lanza hacia donde está el jugador.
          const t = .8, g = 1800.0;
          i
            ..estado = 'clava'
            ..x = i.x.clamp(a + 30, b - 30)
            ..vx = (x - i.x) / t
            ..vy = (y - 30 - i.y) / t - g * t / 2;
          sonar('chillido');
        }
      case 'clava':
        volar(1800);
      case 'salta':
        volar(2300);
      case 'dispara':
        i.dir = dx > 0 ? 1 : -1;
        if (i.reloj <= 0) {
          _tiro(i, escala: 1.6, desvio: (rnd.nextDouble() - .5) * (furia ? .22 : .1));
          i
            ..orden -= 1
            ..reloj = .17;
          if (i.orden <= 0) {
            i
              ..estado = 'corre'
              ..dir = dx > 0 ? 1 : -1
              ..reloj = 9;
          }
        }
      case 'mareada':
        if (i.reloj <= 0) decidir();
      default:
        i.dir = dx > 0 ? 1 : -1;
        if (activo && i.reloj <= 0) decidir();
    }
    if (i.estado == 'corre' && !arribaOtro && (x - i.x) * i.dir < -260 && rnd.nextDouble() < dt * .6) decidir();
  }
}
