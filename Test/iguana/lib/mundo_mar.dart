part of 'mundo.dart';

/// Reglas del mundo 6: los castillos de Margarita con sus cañones, la entrada al mar,
/// el buceo, las sardinas que embisten, las medusas eléctricas y Serena la Sirena.
extension MarMundo on Mundo {
  /// Cañones, enemigos del fondo del mar y mangos bajo el agua.
  void _crearMar() {
    for (final c in nivel.canones) {
      // La cureña es sólida: se puede usar de escalón, pero no se atraviesa.
      plataformas.add(Plataforma('canon', c.x - 38 * escCanon, c.y - 58 * escCanon, 76 * escCanon, solida: true));
    }
    for (final (mx, my) in nivel.medusas) {
      iguanas.add(Iguana(Tipo.medusa, mx, my)..reloj = 1 + rnd.nextDouble() * 2);
    }
    for (final (k, (cx, cy)) in nivel.cardumenes.indexed) {
      for (var o = 0; o < 4; o++) {
        iguanas.add(
          Iguana(Tipo.sardina, cx + (o % 2) * 60 - 30, cy + (o ~/ 2) * 44 - 22)
            ..orden = o
            ..reloj = 1.6 + k % 2 * .7 + o * .15,
        );
      }
    }
    // Mangos bajo el agua: en ondas suaves, nunca encima de un pez atrapado ni de una medusa.
    for (var mx = nivel.fondoMar + 300; mx < this.inicioJefe - 150; mx += 170 + rnd.nextDouble() * 190) {
      var my = -260 + sin(mx / 700) * 150 + sin(mx / 230) * 30;
      for (final (k, p) in postes.indexed) {
        if ((mx - p.x).abs() < 140 && (my - nivel.pecesY[k]).abs() < 120) my += my < nivel.pecesY[k] ? -110 : 110;
      }
      for (final (ex, ey) in nivel.medusas) {
        if ((mx - ex).abs() < 120 && (my - ey).abs() < 130) my = ey > -280 ? ey - 160 : ey + 140;
      }
      mangos.add(Mango(mx, my.clamp(techoMar + 40, pisoMar - 50)));
    }
  }

  /// Los cañones de los castillos: miran al jugador y, cada tanto, encienden la mecha y disparan.
  void _canones(double dt) {
    final activo = muerto < 0 && !gano && zambullida < 0;
    for (final c in canones) {
      c.fuego += dt;
      final dx = x - c.c.x;
      // Solo dispara si el jugador está al frente, cerca y más o menos a su altura.
      final frente = dx * c.c.dir > 60 && dx.abs() < alcanceCanon && (y - c.c.y).abs() < 230;
      if (!frente && !c.mecha) {
        c.reloj = max(c.reloj, mechaCanon + .4);
        continue;
      }
      final antes = c.mecha;
      c.reloj -= dt;
      if (!antes && c.mecha && activo) sonar('mecha');
      if (c.reloj > 0) continue;
      c
        ..reloj = cadaCanon + c.c.desfase * .5
        ..fuego = 0;
      if (!activo) continue;
      final bx = c.c.x + c.c.dir * 58 * escCanon, by = c.c.y - 34 * escCanon;
      proyectiles.add(Proyectil(TipoProy.bala, bx, by, c.c.dir * veloBala, 0));
      sonar('canonazo');
      // Humareda del disparo: sale con fuerza por la boca y se queda flotando.
      for (var k = 0; k < 22; k++) {
        particulas.add(Particula(bx, by + (rnd.nextDouble() - .5) * 24, c.c.dir * (60 + rnd.nextDouble() * 260), -110 - rnd.nextDouble() * 120, .7 + rnd.nextDouble() * .7, 0xccd8d4cc, 12 + rnd.nextDouble() * 16));
      }
      _chispas(bx, by, 12, 0xffffc860, 420);
      if (dx.abs() < 900) temblor = max(temblor, .22);
    }
  }

  /// La bala del cañón: se rompe contra los muros sólidos y no dura para siempre.
  bool _balaChoca(Proyectil p) {
    final muro = plataformas.any((q) => q.solida && q.tipo != 'canon' && p.x > q.x && p.x < q.x + q.w && p.y > q.y && p.y < q.y + 62);
    if (!muro && p.t < 2.6 && p.x > 0) return false;
    p.muerto = true;
    _chispas(p.x, p.y, 16, 0xff8a8278, 280);
    return true;
  }

  /// Bandera de la muralla: guarda el punto de partida.
  void _banderas() {
    for (final (k, b) in nivel.banderas.indexed) {
      if (x < b || x > b + 200 || !suelo || !_avisado.add('bandera$k')) continue;
      if (puntoX >= b) continue;
      puntoX = b;
      puntoY = y;
      sonar('poste');
      _chispas(b, y - 150, 16, 0xffffd85a, 260);
      _avisar('¡Bandera alcanzada!');
    }
  }

  /// Entra caminando entre las olas, se hunde y aparece buceando en el fondo del mar.
  void _zambullir(double dt) {
    zambullida += dt;
    fase += dt * 7;
    invul = 1;
    if (zambullida < 1.1) {
      x += 150 * dt;
      // Baja poco a poco: el agua le llega a la cintura, luego al cuello.
      y = min(120.0, zambullida * zambullida * 60);
      if (rnd.nextDouble() < .3) _chispas(x, -6, 2, 0xffe0f4ff, 120);
    } else if (!buceo) {
      buceo = true;
      x = puntoX = sueloX = nivel.fondoMar;
      y = puntoY = -280;
      vx = vy = 0;
      suelo = false;
      sonar('zambullida');
    }
    if (zambullida > 1.9) {
      zambullida = -1;
      _avisar('¡A bucear! Libera a los peces atrapados en el plástico');
      avisoT = 4.5;
    }
  }

  /// Bajo el agua: se nada en todas las direcciones; el botón de saltar da una brazada hacia arriba.
  void _nadar(double dt) {
    final e = entrada;
    _escudo(dt);
    final quiere = (e.der ? 1 : 0) - (e.izq ? 1 : 0);
    final sube = (e.abajo ? 1 : 0) - (e.arriba ? 1 : 0);
    if (quiere != 0) dir = quiere;
    var ang = 0.0;
    if (e.angulo != null) {
      final a = e.angulo!;
      if (cos(a).abs() > .12) dir = cos(a) < 0 ? -1 : 1;
      ang = atan2(sin(a), cos(a).abs()).clamp(-1.3, 1.3);
    } else if (sube != 0) {
      ang = sube * (quiere != 0 ? pi / 5 : pi / 3);
    }
    // Sin tocar nada se hunde despacito.
    final metaY = sube != 0 ? sube * veloBucea : 40.0;
    vx += (quiere * veloNado - vx).clamp(-900 * dt, 900 * dt);
    vy += (metaY - vy).clamp(-900 * dt, 900 * dt);
    final pulso = e.saltoPulsado || (e.salto && !_saltoAntes);
    e.saltoPulsado = false;
    if (pulso) {
      vy = min(vy, -330);
      sonar('burbujas');
      _chispas(x - dir * 20, y - 10, 4, 0xaae0f8ff, 80);
    }
    _saltoAntes = e.salto;
    fase += (vx.abs() + vy.abs() * .5 + 60) * dt * .02;
    x = (x + vx * dt).clamp(enJefe ? this.inicioJefe + 40 : nivel.fondoMar - 200, this.finArena - 40);
    y += vy * dt;
    if (y < techoMar) {
      y = techoMar;
      vy = max(0, vy);
    }
    if (y > pisoMar) {
      y = pisoMar;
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
    _hechizo(dt);

    for (final m in mangos) {
      if (m.tomado) continue;
      final iman = mejoras.contains('iman') ? 55 : 0;
      if ((m.x - x).abs() > 64 + iman || (m.y - (y - altoNado / 2)).abs() > 56 + iman) continue;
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
    // Peces atrapados: quedarse junto a ellos un momento rompe el plástico.
    for (final (k, p) in postes.indexed) {
      if (p.listo || enJefe) continue;
      final cerca = (p.x - x).abs() < 110 && ((y - altoNado / 2) - yPoste(p)).abs() < 90;
      if ((p.x - x).abs() < 700 && _avisado.add('pez')) _avisar('¡Un pez atrapado! Acércate para liberarlo');
      if (cerca) {
        p.progreso += dt;
        if (rnd.nextDouble() < .35) _chispas(p.x, yPoste(p), 2, 0xffc8f4ff, 140);
        if (p.progreso >= 1) _cumplir(p);
      } else {
        p.progreso = max(0, p.progreso - dt * .3);
      }
      if (x > p.x + 600 && _avisado.add('falta$k')) _avisar('¡Te faltó un pez! Está atrás');
    }
    if (!enJefe && x > this.inicioJefe) {
      enJefe = true;
      puntoX = this.inicioJefe + nivel.puntoJefe.$1;
      puntoY = nivel.puntoJefe.$2;
      temblor = .8;
      sonar('canto');
      _avisar('¡${nivel.jefe}!');
    }
  }

  /// El canto de la sirena, con furia, arrastra al buzo hacia ella.
  void _hechizo(double dt) {
    final j = jefe;
    if (j == null || !enJefe || j.estado != 'hechizo' || !j.viva || muerto >= 0 || escudo) return;
    final dx = j.x - x;
    x += dx.sign * min(dx.abs(), 120 * dt);
  }

  void _corrientazo() {
    if (invul > 0 || escudo || muerto >= 0) return;
    sonar('corrientazo');
    _chispas(x, y - 30, 18, 0xffb8f0ff, 320);
    if (_avisado.add('medusa')) _avisar('¡Corrientazo! No toques las medusas');
  }

  /// Las notas del canto siguen al buzo un rato, girando poco a poco.
  void _persigue(Proyectil p, double dt) {
    final v = sqrt(p.vx * p.vx + p.vy * p.vy);
    final actual = atan2(p.vy, p.vx), meta = atan2(y - altoNado / 2 - p.y, x - p.x);
    var giro = meta - actual;
    while (giro > pi) {
      giro -= 2 * pi;
    }
    while (giro < -pi) {
      giro += 2 * pi;
    }
    final a = actual + giro.clamp(-1.6 * dt, 1.6 * dt);
    p
      ..vx = cos(a) * v
      ..vy = sin(a) * v;
  }

  /// Sardina del cardumen: nada en su sitio; luego avisa (tiembla) y embiste en línea recta.
  void _sardinaMar(Iguana i, double dt, double dx, bool activo) {
    switch (i.estado) {
      case 'avisa':
        i.x += sin(i.t * 60) * 1.2;
        if (i.reloj <= 0) {
          final a = atan2(i.metaY - i.y, i.metaX - i.x);
          i
            ..estado = 'carga'
            ..reloj = 1.1
            ..vx = cos(a) * 520
            ..vy = sin(a) * 520;
        }
      case 'carga':
        i
          ..x += i.vx * dt
          ..y = (i.y + i.vy * dt).clamp(techoMar + 20, pisoMar - 10)
          ..dir = i.vx >= 0 ? 1 : -1;
        if (i.reloj <= 0) {
          // Las que llamó la sirena se van; las del cardumen vuelven a su sitio.
          i
            ..estado = i.alta ? 'huye' : 'vuelve'
            ..reloj = 2.2;
        }
      case 'huye':
        i
          ..x += i.dir * 380 * dt
          ..y += (i.y0 - i.y) * dt;
        if (i.reloj <= 0) i.caida = 1.7;
      case 'vuelve':
        _vuela(i, i.x0 + (i.orden % 2) * 60 - 30, i.y0, 150, dt);
        i.dir = i.vx >= 0 ? 1 : -1;
        if (i.reloj <= 0) {
          i
            ..estado = 'espera'
            ..reloj = 1.8 + rnd.nextDouble();
        }
      default:
        // Nadan juntas en un óvalo, cerca de su sitio.
        final o = i.orden * 1.6;
        _vuela(i, i.x0 + sin(i.t * .9 + o) * 70, i.y0 + cos(i.t * 1.3 + o) * 26, 110, dt);
        i.dir = dx.abs() < 500 ? (dx > 0 ? 1 : -1) : (i.vx >= 0 ? 1 : -1);
        if (activo && i.reloj <= 0 && dx.abs() < 520 && dx.abs() > 90) {
          sonar('burbujas');
          i
            ..estado = 'avisa'
            ..reloj = .6
            ..metaX = x
            ..metaY = y - altoNado / 2;
        }
    }
  }

  /// Medusa eléctrica: sube y baja despacio; cada tanto se carga (parpadea) y suelta una descarga.
  void _medusa(Iguana i, double dt, double dx, bool activo) {
    // Va y viene de lado, despacio: hay que calcular cuándo pasar.
    final xa = i.x;
    i.x = i.x0 + sin(i.t * .55 + i.x0) * 130;
    i.dir = i.x >= xa ? 1 : -1;
    i.y = i.y0 + sin(i.t * 1.1 + i.x0) * 40;
    i.boca = 0;
    switch (i.estado) {
      case 'carga':
        i.boca = 1 - (i.reloj / .9).clamp(0.0, 1.0);
        if (rnd.nextDouble() < .4) _chispas(i.x + (rnd.nextDouble() - .5) * 60, i.y - 50 + (rnd.nextDouble() - .5) * 50, 1, 0xffb8f0ff, 80);
        if (i.reloj <= 0) {
          i
            ..estado = 'descarga'
            ..reloj = .35;
          if (dx.abs() < 600) sonar('corrientazo');
          _chispas(i.x, i.y - 48, 22, 0xffb8f0ff, 380);
          // La descarga alcanza alrededor.
          final cy = i.y - 48, d = sqrt(dx * dx + pow(y - alto / 2 - cy, 2));
          if (activo && d < 150) {
            _corrientazo();
            _danar(1);
          }
        }
      case 'descarga':
        i.boca = 1;
        if (i.reloj <= 0) {
          i
            ..estado = 'espera'
            ..reloj = 2.4 + rnd.nextDouble() * 1.2;
        }
      default:
        if (activo && i.reloj <= 0 && dx.abs() < 650) {
          i
            ..estado = 'carga'
            ..reloj = .9;
        }
    }
  }

  /// Boca de la sirena: de ahí sale el canto.
  (double, double) _bocaSirena(Iguana i) => (i.x + i.dir * 96, i.y - 84);

  /// Serena la Sirena: nada frente al buzo y cada ataque se anuncia.
  ///   canto    -> abre la boca y suelta notas que persiguen un rato: esquivarlas o reventarlas
  ///   grito    -> se encoge y lanza ondas de sonido grandes: subir o bajar
  ///   embiste  -> marca con una línea roja hacia dónde se lanza y embiste: apartarse;
  ///               después queda mareada (doble daño)
  ///   cardumen -> llama a las sardinas, que embisten desde los lados
  ///   hechizo  -> con furia, canta y arrastra al buzo hacia ella: alejarse nadando o cubrirse
  void _sirena(Iguana i, double dt, double dx, bool activo) {
    final furia = i.vida < nivel.vidaFuria;
    final medio = (this.inicioJefe + this.finArena) / 2;
    i.boca = 0;
    switch (i.estado) {
      case 'espera':
        i.dir = dx > 0 ? 1 : -1;
        final lado = i.x > x ? 1.0 : -1.0;
        _vuela(i, (x + lado * 420).clamp(this.inicioJefe + 170, this.finArena - 170), (y - 30 + sin(i.t * 1.2) * 80).clamp(-440.0, -120.0), 230, dt);
        if (i.reloj <= 0 && activo) {
          final op = ['canto', 'grito', 'embiste', 'canto', 'cardumen', if (furia) 'hechizo']..remove(i.ultimo);
          i.ultimo = i.estado = op[rnd.nextInt(op.length)];
          i.segunda = false;
          i.orden = 0;
          i.reloj = switch (i.estado) {
            'embiste' => 1.3,
            'grito' => 1.0,
            'hechizo' => 2.2,
            'cardumen' => .9,
            _ => .9,
          };
          sonar('canto');
        }
      case 'canto':
        i.dir = dx > 0 ? 1 : -1;
        i.boca = 1 - (i.reloj / .9).clamp(0.0, 1.0);
        _vuela(i, i.x, i.y, 60, dt);
        if (i.reloj <= 0) {
          sonar('canto');
          final (bx, by) = _bocaSirena(i);
          final base = atan2(y - altoNado / 2 - by, x - bx);
          for (var k = -2; k <= 2; k++) {
            final a = base + k * .32;
            proyectiles.add(Proyectil(TipoProy.nota, bx, by, cos(a) * 230, sin(a) * 230));
          }
          if (furia && !i.segunda) {
            i
              ..segunda = true
              ..reloj = .9;
          } else {
            _descansa(i, 1.8);
          }
        }
      case 'grito':
        i.dir = dx > 0 ? 1 : -1;
        i.boca = 1;
        _vuela(i, i.x, i.y, 40, dt);
        if (i.reloj <= 0) {
          sonar('grito');
          final (bx, by) = _bocaSirena(i);
          // Cada onda sale a la altura donde está el buzo en ese momento y cruza todo el fondo.
          final ty = (y - altoNado / 2).clamp(-480.0, -60.0);
          proyectiles.add(Proyectil(TipoProy.sonido, bx, by + (ty - by) * .85, i.dir * (furia ? 420.0 : 370.0), 0));
          temblor = max(temblor, .12);
          i.orden++;
          if (i.orden < (furia ? 3 : 2)) {
            i.reloj = .55;
          } else {
            _descansa(i, 1.9);
          }
        }
      case 'embiste':
        i.dir = dx > 0 ? 1 : -1;
        if (i.reloj > .5) {
          _vuela(i, i.x, i.y, 120, dt);
          i
            ..metaX = x
            ..metaY = y - altoNado / 2 + 50;
        } else {
          _vuela(i, i.x, i.y, 20, dt);
        }
        if (i.reloj <= 0) {
          final a = atan2(i.metaY - i.y, i.metaX - i.x);
          i
            ..estado = 'nada'
            ..vx = cos(a) * 700
            ..vy = sin(a) * 700
            ..reloj = 1.4;
          sonar('grito');
        }
      case 'nada':
        i
          ..x += i.vx * dt
          ..y += i.vy * dt
          ..dir = i.vx >= 0 ? 1 : -1;
        if (i.y > pisoMar - 10 || i.y < techoMar + 120 || i.x < this.inicioJefe + 100 || i.x > this.finArena - 100 || i.reloj <= 0) {
          i
            ..estado = 'mareada'
            ..reloj = furia ? 1.8 : 2.2
            ..vx = 0
            ..vy = 0;
          temblor = .3;
          sonar('golpe');
          _chispas(i.x, i.y - 60, 18, 0xffe0f4ff, 240);
        }
      case 'cardumen':
        i.boca = 1;
        _vuela(i, i.x, i.y, 40, dt);
        if (i.reloj <= 0) {
          sonar('burbujas');
          // Dos sardinas de cada lado, que embisten enseguida.
          for (var k = 0; k < 4; k++) {
            final lado = k < 2 ? -1 : 1;
            final sx = (x + lado * 560).clamp(this.inicioJefe + 30, this.finArena - 30), sy = (y - altoNado / 2 + (k.isEven ? -70 : 70)).clamp(techoMar + 30, pisoMar - 20);
            _nuevas.add(
              Iguana(Tipo.sardina, sx, sy)
                ..orden = k
                ..alta = true
                ..estado = 'avisa'
                ..reloj = .7 + k % 2 * .3
                ..metaX = x
                ..metaY = y - altoNado / 2,
            );
          }
          _descansa(i, 2.2);
        }
      case 'hechizo':
        // Canta con los brazos abiertos: el buzo es arrastrado hacia ella.
        i.dir = dx > 0 ? 1 : -1;
        i.boca = .5 + .5 * sin(i.t * 10);
        _vuela(i, medio, -280, 150, dt);
        if (rnd.nextDouble() < .25) {
          final (bx, by) = _bocaSirena(i);
          _chispas(bx, by, 1, 0xffffb0e0, 120);
        }
        if (i.reloj <= 0) _descansa(i, 1.6);
      case 'mareada':
        _vuela(i, i.x, i.y + 10, 30, dt);
        if (i.reloj <= 0) _descansa(i, 1.0);
    }
    i
      ..x = i.x.clamp(this.inicioJefe + 90, this.finArena - 90)
      ..y = i.y.clamp(techoMar + 60, pisoMar);
  }
}
