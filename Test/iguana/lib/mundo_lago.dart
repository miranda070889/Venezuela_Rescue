part of 'mundo.dart';

/// Reglas del mundo 7: el Lago de Maracaibo en moto de agua. La moto siempre avanza; se salta
/// con el botón y en las rampas. Las manchas de petróleo se limpian frenando encima de ellas.
/// Hay tiburones que saltan y escupen petróleo, medusas, relámpagos en el Catatumbo, cañones en
/// el castillo de San Carlos y, al final, Barrilón, el tiburón petrolero.
extension LagoMundo on Mundo {
  /// Qué tanto se está dentro de la zona del Catatumbo (0 a 1), para los relámpagos y el cielo.
  double tormentaEn(double wx) {
    final z = nivel.catatumbo;
    if (z == null) return 0;
    return (min(wx - z.$1, z.$2 - wx) / 700 + .5).clamp(0.0, 1.0);
  }

  void _crearLago() {
    // Una base de piedra bajo cada cañón que está en el agua: hay que saltarla.
    for (final c in nivel.canones) {
      if (c.y < -100) continue; // Ese va sobre el castillo.
      obstaculosLago.add(Obstaculo('baluarte', c.x - 66, 132, c.y, 0));
    }
    for (final (mx, my) in nivel.medusas) {
      iguanas.add(Iguana(Tipo.medusa, mx, my)..reloj = 1 + rnd.nextDouble() * 2);
    }
    for (final (k, tx) in nivel.tiburones.indexed) {
      iguanas.add(Iguana(Tipo.tiburon, tx, 0)..reloj = 1.5 + k % 3 * .6);
    }
    // Mangos: una fila a ras del agua que enseña el camino, y arcos sobre cada rampa.
    for (var mx = 600.0; mx < this.inicioJefe - 200; mx += 170 + rnd.nextDouble() * 150) {
      if (nivel.rampas.any((r) => mx > r - 260 && mx < r + 700)) continue;
      if (postes.any((p) => (p.x - mx).abs() < anchoMancha / 2 + 40)) continue;
      var my = -70.0 + (rnd.nextDouble() < .3 ? -110 : 0);
      for (final o in obstaculosLago) {
        if (mx < o.x - 60 || mx > o.x + o.w + 60) continue;
        // Encima de lo bajo (se salta), o por debajo de lo alto (se pasa por abajo).
        my = o.abajo >= 0 ? o.arriba - 70 : min(my, -70);
      }
      mangos.add(Mango(mx, my));
    }
    for (final r in nivel.rampas) {
      for (var k = 1; k <= 5; k++) {
        final dx = k * 120.0, t = dx / veloMoto;
        mangos.add(Mango(r + dx, -46 - saltoRampa * t + gravedadMoto * t * t / 2 - 60));
      }
    }
    jefe!
      ..altoJefe = 240
      ..largoJefe = 260
      ..y = hondoJefe;
  }

  /// La moto de agua: avanza sola; → acelera, ← frena (y retrocede), el botón salta.
  /// Sobre una mancha va despacio sola hasta absorberla (saltar por encima no la limpia).
  void _moto(double dt) {
    final e = entrada;
    _escudo(dt);
    final quiere = (e.der ? 1 : 0) - (e.izq ? 1 : 0);
    // Solo en la pelea se da la vuelta: en el recorrido siempre mira hacia adelante.
    if (enJefe && quiere != 0) dir = quiere;
    if (!enJefe) dir = 1;
    var ang = 0.0;
    if (e.angulo != null) {
      final a = e.angulo!;
      if (enJefe && quiere == 0 && cos(a) * dir < -.3) dir = -dir;
      ang = atan2(sin(a), cos(a) * dir).clamp(-1.2, .5);
    } else if (e.arriba) {
      ang = -.6;
    }
    // Encima de una mancha la moto va despacio sola mientras absorbe el crudo.
    final absorbe = !enJefe && suelo && postes.any((p) => !p.listo && (p.x - x).abs() < anchoMancha / 2);
    final meta = enJefe
        ? quiere * veloMoto
        : absorbe
        ? (quiere > 0 ? veloAbsorbe + 15 : quiere < 0 ? 0.0 : veloAbsorbe)
        : quiere > 0
        ? veloTurbo
        : quiere < 0
        ? -veloAtrasMoto
        : veloMoto;
    // Al caer en el crudo frena de golpe, como si se pegara.
    final freno = absorbe ? 2000 : 900;
    vx += (meta - vx).clamp(-freno * dt, freno * dt);
    if (vueloRampa) vx = vx.clamp(veloMoto, veloVueloRampa);
    final antes = x;
    x = (x + vx * dt).clamp(enJefe ? this.inicioJefe + 60 : 120.0, enJefe ? this.finArena - 60 : this.finArena);
    fase += dt * (2 + vx.abs() / 120);

    // Rampas: fáciles. La moto sube sola (también si cae encima desde un salto) y al pasar la
    // punta sale volando bien alto. En el vuelo la velocidad queda fija, así siempre pasa sobre
    // la muralla y cae en agua libre, vaya con turbo o despacio.
    bool sobreRampa(double r) => x > r - largoRampa && x <= r;
    for (final r in nivel.rampas) {
      final h = -altoRampa * (x - r + largoRampa) / largoRampa;
      if (sobreRampa(r) && (suelo || vy >= 0 && y >= h - 40)) {
        y = h;
        vy = 0;
        suelo = true;
      }
      if (antes <= r && x > r && vx > 0 && (suelo || vy >= 0 && y > -140)) {
        y = -altoRampa;
        vy = -saltoRampa;
        suelo = false;
        vueloRampa = true;
        vx = vx.clamp(veloMoto, veloVueloRampa);
        sonar('salto');
        _chispas(x, -10, 12, 0xddf0fff0, 260);
        if (_avisado.add('rampa')) _avisar('¡Rampa! Vuela sobre los obstáculos');
      }
    }
    final enRampa = nivel.rampas.any(sobreRampa);
    if (suelo && !enRampa) y = 0;
    final pulso = e.saltoPulsado || (e.salto && !_saltoAntes);
    e.saltoPulsado = false;
    _buffer = pulso ? .15 : _buffer - dt;
    // En la rampa no hace falta saltar: ella lanza la moto.
    if (_buffer > 0 && suelo && !enRampa) {
      _buffer = 0;
      vy = -saltoMoto;
      suelo = false;
      sonar('salto');
      _chispas(x - 20, -6, 8, 0xddf0fff0, 200);
    }
    _saltoAntes = e.salto;
    if (!suelo) {
      vy += gravedadMoto * dt;
      y += vy * dt;
      if (y >= 0) {
        // Cae al agua: salpica más mientras más alto venía.
        if (vy > 500) {
          sonar('agua');
          _chispas(x, -4, (vy / 80).round().clamp(6, 18), 0xddf0fff0, 200 + vy * .2);
        }
        y = 0;
        vy = 0;
        suelo = true;
        vueloRampa = false;
      }
    }

    // Obstáculos: chocar quita un corazón y empuja hacia atrás.
    for (final o in obstaculosLago) {
      if (x + largoMoto * .7 < o.x + 10 || x - largoMoto * .7 > o.x + o.w - 10) continue;
      if (y < o.arriba + 8 || y - alto > o.abajo - 8) continue;
      _choqueLago(o);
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

    for (final m in mangos) {
      if (m.tomado) continue;
      final iman = mejoras.contains('iman') ? 55 : 0;
      if ((m.x - x).abs() > largoMoto + iman || (m.y - (y - alto / 2)).abs() > alto / 2 + 30 + iman) continue;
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
    _banderas();
    // Manchas de petróleo: la moto absorbe el crudo mientras va por encima, sobre el agua.
    if (!enJefe) {
      for (final (k, p) in postes.indexed) {
        if (p.listo) continue;
        final encima = (p.x - x).abs() < anchoMancha / 2 && suelo;
        if ((p.x - x).abs() < 1000 && _avisado.add('mancha')) _avisar('¡Petróleo! Pasa por encima: la moto lo absorbe');
        if (encima) {
          p.progreso += dt / limpiaMancha;
          if (rnd.nextDouble() < .5) {
            // El crudo sube por la manguera de la moto.
            particulas.add(Particula(x + (rnd.nextDouble() - .5) * 160, 6, (x - 30 - p.x) * .2, -60 - rnd.nextDouble() * 80, .5, 0xff1a1410, 3 + rnd.nextDouble() * 3));
          }
          if (p.progreso >= 1) _cumplir(p);
        }
        if (x > p.x + 700 && _avisado.add('falta$k')) _avisar('¡Te faltó una mancha! Regresa con ←');
      }
    }
    _relampagos(dt);
    if (!enJefe && x > this.inicioJefe) {
      enJefe = true;
      puntoX = this.inicioJefe + nivel.puntoJefe.$1;
      puntoY = 0;
      temblor = .8;
      sonar('ruge');
      _avisar('¡${nivel.jefe}!');
    }
  }

  void _choqueLago(Obstaculo o) {
    if (invul > 0 || escudo || burbuja > 0) return;
    _danar(1);
    if (invul <= 0 || muerto >= 0) return;
    vx = -260;
    // Lo de arriba (pisos de los palafitos, el arco) lo empuja hacia el agua.
    vy = o.abajo < -60 ? max(vy, 300) : -480;
    suelo = false;
    sonar('golpe');
    _avisar(switch (o.tipo) {
      'casa' || 'plataforma' => '¡Debajo de las casas no saltes!',
      'arco' => '¡Por el arco se pasa sin saltar!',
      'muro' || 'tanque' => '¡Usa la rampa para saltar por encima!',
      _ => '¡Salta los obstáculos!',
    });
  }

  /// Catatumbo: relámpagos y truenos de fondo todo el rato y, cada pocos segundos, uno que cae
  /// sobre la moto (o muy cerca). Antes, un aro en el agua avisa dónde.
  void _relampagos(double dt) {
    final f = tormentaEn(x);
    if (f > 0) {
      rayoFondoT += dt;
      if (rayoFondoT >= rayoFondoCada) {
        rayoFondoT = 0;
        rayoFondoCada = .8 + rnd.nextDouble() * .9;
        rayoFondo++;
        if (f > .5) sonar('retumbo');
      }
    }
    if (f < .9 || enJefe || muerto >= 0 || gano) return;
    rayoT -= dt;
    if (rayoT > 0) return;
    rayoT = 2.3 + rnd.nextDouble() * 1.3;
    // Casi siempre apunta adonde va a estar la moto; a veces cae un poco al lado.
    final donde = x + vx * avisoRayo;
    final px = rnd.nextDouble() < .65 ? donde + (rnd.nextDouble() - .5) * 60 : donde + (rnd.nextBool() ? 1 : -1) * (160 + rnd.nextDouble() * 200);
    // Cada jugador tiene sus relámpagos: en el duelo no se le mandan al rival.
    proyectiles.add(Proyectil(TipoProy.rayo, px, 0, 0, 0, espera: avisoRayo)..enviado = true);
    if (_avisado.add('rayo')) _avisar('¡Relámpagos! Apártate del aro brillante');
  }

  /// Tiburón: nada bajo el agua y solo se ve la aleta (con un disparo basta). Se acerca a la
  /// moto, se asoma de golpe con la boca abierta y muerde; si la moto está lejos le escupe petróleo.
  void _tiburon(Iguana i, double dt, double dx, bool activo) {
    i.y = 0;
    switch (i.estado) {
      case 'acecha':
        // La aleta corre hacia donde va a pasar la moto.
        i.dir = i.metaX > i.x ? 1 : -1;
        i.x += i.dir * min(600 * dt, (i.metaX - i.x).abs());
        if (rnd.nextDouble() < .4) _chispas(i.x - i.dir * 30, -2, 1, 0xccf0fff0, 90);
        if (i.reloj <= 0) {
          i
            ..estado = 'asoma'
            ..reloj = duraAsoma
            ..segunda = false;
          sonar('zambullida');
          _chispas(i.x, -4, 16, 0xddf0fff0, 300);
        }
      case 'asoma':
        i.dir = x > i.x ? 1 : -1;
        final u = 1 - i.reloj / duraAsoma;
        i.boca = sin(u * pi);
        if (!i.segunda && u > .45 && activo && (x - i.x).abs() > 170) {
          i.segunda = true;
          final a = atan2(y - alto / 2 - (-90), x - i.x);
          proyectiles.add(Proyectil(TipoProy.aceite, i.x + i.dir * 60, -90, cos(a) * 430, sin(a) * 430 - 120));
          sonar('lanza');
        }
        if (i.reloj <= 0) {
          i
            ..estado = 'espera'
            ..boca = 0
            ..reloj = 3 + rnd.nextDouble() * 1.4;
          _chispas(i.x, -4, 12, 0xddf0fff0, 240);
          sonar('agua');
        }
      default:
        // Patrulla cerca de su sitio.
        final xa = i.x;
        i.x += ((i.x0 + sin(i.t * .45 + i.x0) * 220) - i.x) * min(1, dt * 2);
        i.dir = i.x >= xa ? 1 : -1;
        if (activo && i.reloj <= 0 && dx > -200 && dx < 700) {
          i
            ..estado = 'acecha'
            ..reloj = .8
            ..metaX = x + vx * 1.1;
          if (_avisado.add('tiburon')) _avisar('¡Tiburón! Dispárale a la aleta o salta cuando se asome');
        }
    }
  }

  /// Barrilón, el tiburón petrolero. Solo saca medio cuerpo: lo demás queda bajo el agua sucia.
  ///   barriles  -> saca la cola y lanza barriles de petróleo en arco: esquivarlos o reventarlos
  ///   ola       -> golpea el agua con la cola y manda una ola: saltarla
  ///   emboscada -> se hunde, un aro marca dónde va a salir y sale de golpe: apartarse;
  ///                después queda aturdido (doble daño)
  ///   lluvia    -> con furia, lanza muchos barriles hacia arriba que caen donde marcan los avisos
  void _tiburonJefe(Iguana i, double dt, double dx, bool activo) {
    final furia = i.vida < vidaFuriaJefe;
    final lado = i.x > x ? 1.0 : -1.0;
    void subir(double v) => i.y = max(0, i.y - v * dt);
    void flotar(double v) => i.y += (sin(i.t * 2) * 8 - i.y).clamp(-v * dt, v * dt);
    i.boca = 0;
    switch (i.estado) {
      case 'espera':
        i.dir = dx > 0 ? 1 : -1;
        flotar(260);
        final mx = (x + lado * 520).clamp(this.inicioJefe + 220, this.finArena - 160);
        i.x += (mx - i.x).clamp(-160 * dt, 160 * dt);
        if (i.reloj <= 0 && activo) {
          final op = ['barriles', 'ola', 'emboscada', 'barriles', if (furia) 'lluvia']..remove(i.ultimo);
          i.ultimo = i.estado = op[rnd.nextInt(op.length)];
          i.segunda = false;
          i.orden = 0;
          i.reloj = switch (i.estado) {
            'emboscada' => .6,
            'ola' => 1.0,
            'lluvia' => 1.1,
            _ => .9,
          };
          sonar('ruge');
        }
      case 'barriles':
        // La cola sale del agua detrás de él y de ahí salen los barriles.
        i.dir = dx > 0 ? 1 : -1;
        flotar(200);
        i.boca = .4;
        if (i.reloj <= 0) {
          final n = furia ? 3 : 2;
          for (var k = 0; k < n; k++) {
            final destino = x + vx * .6 + (k - (n - 1) / 2) * 190 + (rnd.nextDouble() - .5) * 60;
            _barril(i.x - i.dir * 190, -200, destino, 1.05 + k * .12);
          }
          sonar('canon');
          if (furia && !i.segunda) {
            i
              ..segunda = true
              ..reloj = .9;
          } else {
            _descansa(i, 1.8);
          }
        }
      case 'ola':
        i.dir = dx > 0 ? 1 : -1;
        flotar(200);
        if (i.reloj <= 0) {
          sonar('desague');
          temblor = max(temblor, .25);
          proyectiles.add(Proyectil(TipoProy.ola, i.x + i.dir * 160, 0, i.dir * (furia ? 330.0 : 270.0), 0));
          _chispas(i.x - i.dir * 180, -10, 22, 0xddf0fff0, 340);
          if (furia && i.orden++ == 0) {
            i.reloj = .9;
          } else {
            _descansa(i, 1.6);
          }
        }
      case 'emboscada':
        // Se hunde y busca la moto por debajo.
        i.y = min(hondoJefe, i.y + 600 * dt);
        if (i.reloj <= 0) {
          i
            ..estado = 'acecha'
            ..reloj = furia ? .95 : 1.25
            ..metaX = x;
        }
      case 'acecha':
        i.y = hondoJefe;
        // Sigue a la moto hasta poco antes de salir: después ya no cambia.
        if (i.reloj > .4) i.metaX += (x - i.metaX).clamp(-500 * dt, 500 * dt);
        i.x = i.metaX.clamp(this.inicioJefe + 120, this.finArena - 120);
        if (rnd.nextDouble() < .5) _chispas(i.x + (rnd.nextDouble() - .5) * 200, -2, 1, 0xccf0fff0, 120);
        if (i.reloj <= 0) {
          i
            ..estado = 'sube'
            ..reloj = .5
            ..dir = dx > 0 ? 1 : -1;
          sonar('zambullida');
          temblor = .4;
          _chispas(i.x, -10, 30, 0xddf0fff0, 420);
        }
      case 'sube':
        subir(1400);
        i.boca = 1;
        // El mordisco al salir lo revisa _morder con el jugador de este teléfono.
        if (i.reloj <= 0) {
          i
            ..estado = 'mareada'
            ..reloj = furia ? 1.8 : 2.3;
          sonar('ruge');
        }
      case 'lluvia':
        i.boca = 1;
        flotar(200);
        if (i.reloj <= 0) {
          sonar('canon');
          final d = (rnd.nextDouble() - .5) * 120;
          for (var k = 0; k < 4; k++) {
            final px = (x + (k - 1.5) * 230 + d).clamp(this.inicioJefe + 60, this.finArena - 60);
            proyectiles.add(Proyectil(TipoProy.barril, px, -720, 0, 300, espera: .7 + k * .22));
          }
          _descansa(i, 2.0);
        }
      case 'mareada':
        subir(400);
        i.boca = .2;
        if (i.reloj <= 0) _descansa(i, 1.0);
    }
    i.x = i.x.clamp(this.inicioJefe + 120, this.finArena - 120);
  }

  /// Barril de petróleo lanzado en arco: cae en [destino] tras [t] segundos.
  void _barril(double bx, double by, double destino, double t) {
    const g = 900.0;
    proyectiles.add(Proyectil(TipoProy.barril, bx, by, (destino - bx) / t, (0 - by) / t - g * t / 2));
  }
}
