part of 'mundo.dart';

/// Reglas del mundo 5: la avioneta, el agua contra los incendios, los obstáculos del cielo,
/// los zamuros (más tranquilos que en la costa) y el Águila Arpía.
extension VueloMundo on Mundo {
  /// Rueda por la pista de Maiquetía, toma velocidad y sube sola. Mientras tanto no se maneja.
  void _despegar(double dt) {
    despegue += dt;
    fase += dt;
    vx = min(veloCrucero + 60, vx + 280 * dt);
    x += vx * dt;
    if (despegue > 1.3) {
      vy = -190 * min(1, (despegue - 1.3) / .5);
      y += vy * dt;
    }
    suelo = y >= 0;
    if (y <= -200) {
      despegue = -1;
      vy = 0;
      _avisar('¡A apagar los incendios! Suelta agua encima del fuego');
      avisoT = 4.5;
    }
  }

  void _volar(double dt) {
    final e = entrada;
    _escudo(dt);
    final quiere = (e.der ? 1 : 0) - (e.izq ? 1 : 0);
    final sube = (e.abajo ? 1 : 0) - (e.arriba ? 1 : 0);
    // Hacia dónde mira: hacia donde va. Sin tocar nada sigue de frente, salvo en la pelea.
    final sobre = quiere < 0 && !enJefe ? _frenoIncendio : null;
    if (sobre != null) {
      dir = 1; // Frenando sobre el fuego no da la vuelta.
    } else if (quiere != 0) {
      dir = quiere;
    } else if (!enJefe) {
      dir = 1;
    }
    var ang = 0.0; // 0 = al frente.
    if (e.angulo != null) {
      final a = e.angulo!;
      // En la pelea, si se apunta hacia atrás, da la vuelta.
      if (enJefe && quiere == 0 && cos(a) * dir < -.3) dir = -dir;
      ang = atan2(sin(a), cos(a) * dir).clamp(-1.2, 1.2);
    }
    // Frenando encima de un incendio se queda quieta en el aire, para soltar toda el agua; en
    // cualquier otra parte frena y retrocede (si se pasó, vuelve hasta el fuego y ahí se detiene).
    final meta = quiere > 0 ? veloAvion : sobre ?? (quiere < 0 ? -veloReversa : (enJefe ? 0.0 : veloCrucero));
    final cambio = sobre != null || (quiere < 0 && vx > 0 && !enJefe) ? frenaAvion : aceleraAvion;
    vx += (meta - vx).clamp(-cambio * dt, cambio * dt);
    vy += (sube * veloSube - vy).clamp(-1500 * dt, 1500 * dt);
    fase += dt;
    x = (x + vx * dt).clamp(enJefe ? this.inicioJefe + 40 : 60.0, enJefe ? this.finArena - 60 : this.finArena);
    y += vy * dt;
    if (y < techoVuelo) {
      y = techoVuelo;
      vy = max(0, vy);
    }
    if (y > pisoVuelo) {
      y = pisoVuelo;
      vy = min(0, vy);
    }
    suelo = false;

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
    // El botón de saltar suelta el agua (solo encima de un incendio).
    aguaEspera -= dt;
    if ((e.salto || e.saltoPulsado) && aguaEspera <= 0) _soltarAgua();
    e.saltoPulsado = false;

    // Obstáculos: chocar quita un corazón y empuja hacia afuera.
    for (final o in nivel.obstaculos) {
      if (x + largoAvion * .8 < o.x + 12 || x - largoAvion * .8 > o.x + o.w - 12) continue;
      if (y - altoAvion > o.abajo - 10 || y < o.arriba + 10) continue;
      _choque(o);
    }
    // Las llamas queman si se vuela muy bajo por encima.
    for (final p in postes) {
      if (p.listo || (p.x - x).abs() > anchoIncendio / 2 - 30 + largoAvion * .6) continue;
      final tope = -altoLlamas * (1 - p.progreso * .45);
      if (y > tope + 12) {
        if (invul <= 0 && _avisado.add('llamas')) _avisar('¡Muy cerca de las llamas! Vuela más alto');
        _danar(.5);
      }
    }

    for (final m in mangos) {
      if (m.tomado) continue;
      final iman = mejoras.contains('iman') ? 55 : 0;
      if ((m.x - x).abs() > largoAvion + iman || m.y > y + 10 + iman || m.y < y - altoAvion - 26 - iman) continue;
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
    if (!enJefe) {
      for (final (k, p) in postes.indexed) {
        if (p.listo) continue;
        if ((p.x - x).abs() < 900 && _avisado.add('fuego')) _avisar('¡Incendio! Pasa por encima y suelta el agua');
        if (x > p.x + 600 && _avisado.add('falta$k')) _avisar('¡Te faltó un incendio! Está atrás');
      }
    }
    if (!enJefe && x > this.inicioJefe) {
      enJefe = true;
      puntoX = this.inicioJefe + nivel.puntoJefe.$1;
      puntoY = nivel.puntoJefe.$2;
      temblor = .8;
      sonar('aguila');
      _avisar('¡${nivel.jefe}!');
    }
  }

  void _choque(Obstaculo o) {
    if (invul > 0 || escudo) return;
    _danar(1);
    if (invul <= 0 || muerto >= 0) return;
    // Lo aparta del obstáculo: hacia el hueco más cercano.
    vy = y - altoAvion / 2 < (o.arriba + o.abajo) / 2 ? -380 : 380;
    vx = x < o.x + o.w / 2 ? -260 : 260;
    sonar('golpe');
    _avisar(switch (o.tipo) {
      'nube' => '¡Esquiva las nubes de tormenta!',
      'seco' => '¡Esquiva los árboles secos!',
      _ => '¡Cuidado con las rocas!',
    });
  }

  /// Desde dónde sale el agua: la llave del tanque, en la panza.
  (double, double) get _llave => (x - dir * 30, y - 8);

  /// Dónde caería el agua si se soltara ahora, y en cuánto tiempo.
  (double, double) get caeAgua {
    final (x0, y0) = _llave;
    const vy0 = 120.0;
    final dy = max(8.0, -copaIncendio - y0);
    final t = (-vy0 + sqrt(vy0 * vy0 + 2 * gravedadAgua * dy)) / gravedadAgua;
    return (x0 + vx * .55 * t, t);
  }

  /// El incendio sobre el que caería el agua; null = no hay fuego debajo.
  Poste? get incendioDebajo {
    final (xc, _) = caeAgua;
    return postes.where((p) => !p.listo && (xc - p.x).abs() < anchoIncendio / 2 + 40).firstOrNull;
  }

  /// A qué velocidad queda la avioneta si frena aquí: quieta encima de un incendio, despacio
  /// hacia adelante si le falta poco para llegar; null = no hay ninguno cerca.
  double? get _frenoIncendio {
    for (final p in postes) {
      if (p.listo) continue;
      final d = x - 30 - p.x; // La llave del agua, mirando al frente.
      if (d.abs() < anchoIncendio / 2 - 10) return 0;
      if (d < 0 && d > -anchoIncendio / 2 - 170) return 150;
    }
    return null;
  }

  void _soltarAgua() {
    final f = incendioDebajo;
    if (f == null) {
      if (avisoT < 0 && postes.any((p) => !p.listo && (p.x - x).abs() < 800)) _avisar('¡Suelta el agua justo encima del fuego!');
      return;
    }
    // Se corrige un poco para que caiga dentro del incendio, nunca afuera.
    final (x0, y0) = _llave;
    final (xc, t) = caeAgua;
    final destino = xc.clamp(f.x - anchoIncendio / 2 + 40, f.x + anchoIncendio / 2 - 40);
    proyectiles.add(Proyectil(TipoProy.agua, x0, y0, (destino - x0) / t, 120));
    aguaEspera = esperaAgua;
    sonar('soltar');
  }

  /// El agua que cae: apaga el incendio que toca; si no toca ninguno, salpica en el suelo.
  void _aguaCae(Proyectil p) {
    final f = postes.where((q) => !q.listo && (p.x - q.x).abs() < anchoIncendio / 2 && p.y > -copaIncendio).firstOrNull;
    if (f != null) {
      p.muerto = true;
      _chispas(p.x, -copaIncendio + 10, 30, 0xffc8ecff, 300);
      _chispas(p.x, -copaIncendio - 30, 10, 0xddf0f0f0, 140);
      sonar('vapor');
      f.progreso = min(1, f.progreso + 1 / aguaPorIncendio + .001);
      if (f.progreso >= 1) _cumplir(f);
    } else if (p.y > -8 || p.t > 4) {
      p.muerto = true;
      _chispas(p.x, -8, 10, 0xffc8ecff, 200);
    }
  }

  /// Mangos en ondas por el cielo, que enseñan a subir y bajar; nunca dentro de un obstáculo ni en las llamas.
  void _mangosVuelo() {
    for (var mx = 1500.0; mx < this.inicioJefe - 200; mx += 130 + rnd.nextDouble() * 170) {
      var my = -270 + sin(mx / 900) * 150 + sin(mx / 260) * 30;
      for (final o in nivel.obstaculos) {
        if (mx < o.x - 70 || mx > o.x + o.w + 70 || my < o.arriba - 60 || my > o.abajo + 60) continue;
        // Por el hueco: encima de lo que sale del suelo, debajo de lo que baja del cielo.
        final arriba = o.arriba - techoVuelo, abajo = -o.abajo;
        my = o.abajo < 0 && abajo > arriba ? o.abajo + 95 : o.arriba - 75;
      }
      for (final p in postes) {
        if ((mx - p.x).abs() < anchoIncendio / 2 + 70) my = min(my, -270);
      }
      mangos.add(Mango(mx, my.clamp(-480.0, -110.0)));
    }
  }

  /// Zamuros en el cielo: planean cerca de su sitio y, de vez en cuando, le tiran un ladrillo a la
  /// avioneta o se lanzan en picada. Mucho más calmados que en la costa, y nunca los dos a la vez.
  void _zamuroVuelo(Iguana i, double dt, double dx, bool activo) {
    final otro = i.par?.viva ?? false ? i.par : null;
    switch (i.estado) {
      case 'avisa':
        i.dir = dx > 0 ? 1 : -1;
        _vuela(i, i.x, i.y, 40, dt);
        if (i.reloj <= 0) {
          i
            ..estado = 'pica'
            ..reloj = 1.4
            ..metaX = x + vx * .4
            ..metaY = y - altoAvion / 2;
        }
      case 'pica':
        i.dir = i.metaX > i.x ? 1 : -1;
        _vuela(i, i.metaX, i.metaY, 340, dt);
        if (i.reloj <= 0 || (i.metaX - i.x).abs() + (i.metaY - i.y).abs() < 45) {
          i
            ..estado = 'sube'
            ..reloj = 1.6;
        }
      case 'sube':
        _vuela(i, i.x + i.dir * 120, i.y0, 220, dt);
        if (i.reloj <= 0) {
          i
            ..estado = 'espera'
            ..reloj = 2.6;
        }
      default:
        // Planea en círculos amplios, cerca de su sitio.
        _vuela(i, i.x0 + sin(i.t * .6 + i.x0) * 240, i.y0 + sin(i.t * 1.5) * 34, 150, dt);
        i.dir = dx.abs() < 650 ? (dx > 0 ? 1 : -1) : (i.vx >= 0 ? 1 : -1);
        final libre = otro == null || (otro.estado == 'espera' && otro.reloj > .8);
        if (activo && i.reloj <= 0 && libre && dx.abs() < 620) {
          sonar('graznido');
          if (otro != null) otro.reloj = max(otro.reloj, 1.8);
          if (i.alta || rnd.nextDouble() < .6) {
            // Apunta más o menos: no siempre atina.
            _arrojar(i.x, i.y + 22, x + vx * .8 + (rnd.nextDouble() - .5) * 260);
            i.reloj = 4.4 + rnd.nextDouble() * 2;
          } else {
            i
              ..estado = 'avisa'
              ..reloj = .8;
          }
        }
    }
  }

  /// El Águila Arpía: vuela frente a la avioneta y cada ataque se anuncia.
  ///   fuego   -> se le enciende el pico y escupe tres bolas de fuego: pasar entre ellas o cubrirse
  ///   tornado -> aletea fuerte (las alas se ponen blancas) y lanza un remolino a tu altura: subir o bajar
  ///   picada  -> sube, marca con una línea roja hacia dónde se lanza y cae de golpe: apartarse;
  ///              después queda aturdida (doble daño)
  ///   lluvia  -> con furia, se va arriba y deja caer plumas de fuego donde marcan los avisos
  void _aguila(Iguana i, double dt, double dx, bool activo) {
    final furia = i.vida < vidaFuriaJefe;
    final medio = (this.inicioJefe + this.finArena) / 2;
    i.boca = 0;
    switch (i.estado) {
      case 'espera':
        i.dir = dx > 0 ? 1 : -1;
        // Se queda de su lado, frente a la avioneta, subiendo y bajando.
        final lado = i.x > x ? 1.0 : -1.0;
        _vuela(i, (x + lado * 430).clamp(this.inicioJefe + 170, this.finArena - 170), (y - 10 + sin(i.t * 1.3) * 70).clamp(-320.0, -140.0), 240, dt);
        if (i.reloj <= 0 && activo) {
          final op = ['fuego', 'tornado', 'picada', 'fuego', if (furia) 'lluvia']..remove(i.ultimo);
          i.ultimo = i.estado = op[rnd.nextInt(op.length)];
          i.segunda = false;
          i.reloj = switch (i.estado) {
            'picada' => 1.3,
            'tornado' => 1.1,
            'lluvia' => 1.2,
            _ => .9,
          };
          sonar('aguila');
        }
      case 'fuego':
        i.dir = dx > 0 ? 1 : -1;
        i.boca = 1 - (i.reloj / .9).clamp(0.0, 1.0);
        _vuela(i, i.x, i.y, 60, dt);
        if (i.reloj <= 0) {
          sonar('llamarada');
          final bx = i.x + i.dir * 106, by = i.y - 177;
          for (var k = -1; k <= 1; k++) {
            final a = atan2(y - altoAvion / 2 - by, x - bx) + k * .27;
            proyectiles.add(Proyectil(TipoProy.llama, bx, by, cos(a) * 320, sin(a) * 320));
          }
          if (furia && !i.segunda) {
            i
              ..segunda = true
              ..reloj = .8;
          } else {
            _descansa(i, 1.6);
          }
        }
      case 'tornado':
        i.dir = dx > 0 ? 1 : -1;
        _vuela(i, i.x, i.y, 50, dt);
        if (i.reloj <= 0) {
          sonar('tornado');
          final ty = (y - altoAvion / 2).clamp(-420.0, -110.0);
          proyectiles.add(Proyectil(TipoProy.tornado, i.x + i.dir * 120, ty, i.dir * (furia ? 260.0 : 220.0), 0));
          // Con furia lanza otro, a donde se haya movido la avioneta.
          if (furia && !i.segunda) {
            i
              ..segunda = true
              ..reloj = 1.0;
          } else {
            _descansa(i, 1.8);
          }
        }
      case 'picada':
        i.dir = dx > 0 ? 1 : -1;
        if (i.reloj > .5) {
          // Sube y apunta.
          _vuela(i, i.x, -330, 280, dt);
          i
            ..metaX = x
            ..metaY = y - altoAvion / 2 + 60;
        } else {
          // Se queda quieta un instante: es el aviso.
          _vuela(i, i.x, i.y, 30, dt);
        }
        if (i.reloj <= 0) {
          final a = atan2(i.metaY - i.y, i.metaX - i.x);
          i
            ..estado = 'cae'
            ..vx = cos(a) * 780
            ..vy = sin(a) * 780
            ..reloj = 1.5;
          sonar('aguila');
        }
      case 'cae':
        i
          ..x += i.vx * dt
          ..y += i.vy * dt
          ..dir = i.vx >= 0 ? 1 : -1;
        if (i.y > -70 || i.x < this.inicioJefe + 100 || i.x > this.finArena - 100 || i.reloj <= 0) {
          // Se pasa de largo y queda aturdida: es el momento de pegarle.
          i
            ..estado = 'mareada'
            ..reloj = furia ? 1.7 : 2.1
            ..vx = 0
            ..vy = 0;
          temblor = .3;
          sonar('piedra');
          _chispas(i.x, i.y - 60, 16, 0xffd8d0c0, 260);
        }
      case 'lluvia':
        _vuela(i, medio, -330, 320, dt);
        if (i.reloj <= 0) {
          sonar('llamarada');
          final d = (rnd.nextDouble() - .5) * 80;
          for (var k = 0; k < 4; k++) {
            final px = (x + (k - 1.5) * 250 + d).clamp(this.inicioJefe + 40, this.finArena - 40);
            proyectiles.add(Proyectil(TipoProy.llama, px, -640, 0, 330, espera: .6 + k * .2));
          }
          _descansa(i, 2.0);
        }
      case 'mareada':
        _vuela(i, i.x, i.y - 20, 40, dt);
        if (i.reloj <= 0) _descansa(i, 1.0);
    }
    i
      ..x = i.x.clamp(this.inicioJefe + 90, this.finArena - 90)
      ..y = i.y.clamp(-340.0, -60.0);
  }
}
