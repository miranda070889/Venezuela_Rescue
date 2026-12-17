part of 'mundo.dart';

/// Médanos de Coro (mundo 11): las carreteras que cruzan el desierto. Cada [cadaCarro]
/// segundos pasa un rústico hacia el frente: se ven venir sus faros [avisoCarro] segundos
/// antes y cruza la línea del jugador durante [cruzaCarro] segundos. [anchoVia]: ancho de la
/// carretera en el piso.
const cadaCarro = 3.6, avisoCarro = 1.5, cruzaCarro = .38, anchoVia = 230.0;

/// Lo que tarda en florecer la duna alrededor de un letrero recién clavado.
const duraFlorecer = 2.6;

/// Los canales bajo la arena: dónde termina la costra de arena (el techo), el fondo, y hasta
/// dónde se hunde el cuerpo flotando en la boca de un pozo.
const techoCanal = 30.0, fondoCanal = 236.0, floteCanal = 56.0;

/// El escorpión: cuánto aguanta que le apunten antes de esconderse (normal y con furia).
const reflejoEscorpion = .34, reflejoFuria = .24;

extension MundoMedanos on Mundo {
  /// 0 = atardecer, 1 = noche cerrada con luna llena. Cae poco a poco entre los dos puntos del
  /// nivel, según por dónde va el jugador.
  double get noche {
    final (a, b) = nivel.anochecer;
    final u = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return u * u * (3 - 2 * u);
  }

  /// Fase del carro de la carretera [k] (0 a [cadaCarro]); todos los jugadores la ven igual.
  double faseCarro(int k) => (tiempo + k * 1.37) % cadaCarro;

  /// De 0 a 1 mientras el rústico cruza la carretera [k]; negativo = todavía no llega.
  double cruceCarro(int k) => (faseCarro(k) - avisoCarro) / cruzaCarro;

  /// ¿Cuánto falta para que florezca el letrero [p]? De 0 (recién clavado) a 1 (todo florecido).
  double florece(Poste p) => p.listo ? (p.apagado / duraFlorecer).clamp(0.0, 1.0) : 0;

  void _crearMedanos() {
    Iguana ig(Tipo t, double x, double y, String e) {
      final i = Iguana(t, x, y)..especie = e;
      iguanas.add(i);
      return i;
    }

    for (final (k, (x, y)) in nivel.guacamayas.indexed) {
      ig(Tipo.guacamaya, x, y, 'cardenal')
        ..estado = 'vuela'
        ..reloj = 2 + k * .7
        ..t = k * 1.3;
    }
    for (final x in nivel.caimanes) {
      ig(Tipo.caiman, x, 18, 'lagarto')
        ..estado = 'nada'
        ..reloj = 1.5
        ..vida = 2;
    }
    for (final (k, x) in nivel.culebras.indexed) {
      ig(Tipo.serpiente, x, 0, 'arena')
        ..estado = 'oculto'
        ..reloj = .5 + k % 3 * .4;
    }
    // Mangos dentro del agua de los canales, como en el mar de Margarita.
    for (final c in nivel.canales) {
      for (var mx = c.a + 160; mx < c.b - 120; mx += 130) {
        mangos.add(Mango(mx, 120 + sin(mx * .009) * 60));
      }
    }
    jefe!
      ..especie = 'escorpion'
      ..altoJefe = 74
      ..largoJefe = 150
      ..estado = 'oculto'
      ..reloj = 1.4;
  }

  /// El canal de agua que pasa por debajo de [wx], si hay.
  Hueco? canalEn(double wx) {
    for (final c in nivel.canales) {
      if (wx > c.a && wx < c.b) return c;
    }
    return null;
  }

  /// Está nadando en un canal bajo la arena.
  bool get enPozo => (medanos || minas) && muerto < 0 && y > 14 && canalEn(x) != null;

  /// Nadando por el canal: se mueve hacia los lados, sube y baja; en la boca de un pozo, con el
  /// salto, brinca afuera. Bajo la costra de arena no se puede subir más.
  void _pozo(double dt) {
    final e = entrada, c = canalEn(x)!;
    if (!nada) {
      sonar('agua');
      _chispas(x, 10, 16, 0xffc8f4ff, 260);
      if (_avisado.add('pozo')) _avisar(minas ? '¡Al pozo dorado! Bucea hasta el fondo por la pepita' : '¡Bajo el agua! Nada hasta otro pozo y salta para salir');
    }
    nada = true;
    agachado = false;
    agache = 0;
    suelo = false;
    _escudo(dt);
    final quiere = (e.der ? 1 : 0) - (e.izq ? 1 : 0);
    if (quiere != 0) dir = quiere;
    var ang = 0.0;
    if (e.angulo != null) {
      final a = e.angulo!;
      if (cos(a).abs() > .12) dir = cos(a) < 0 ? -1 : 1;
      ang = atan2(sin(a), cos(a).abs());
    }
    vx += (quiere * veloNado * .9 - vx).clamp(-900 * dt, 900 * dt);
    final pulso = e.saltoPulsado || (e.salto && !_saltoAntes);
    e.saltoPulsado = false;
    _saltoAntes = e.salto;
    final boca = huecoEn(x);
    final bajoBoca = boca != null && x > boca.a + 16 && x < boca.b - 16;
    if (bajoBoca && y < floteCanal + 26 && pulso) {
      // Sale del pozo de un brinco.
      vy = -1000;
      sonar('salto');
      _chispas(x, 10, 14, 0xffc8f4ff, 240);
    } else if (vy > -600) {
      final sube = (e.abajo ? 1 : 0) - (e.arriba || e.salto ? 1 : 0);
      vy += ((sube != 0 ? sube * veloBucea : -50.0) - vy).clamp(-900 * dt, 900 * dt);
    } else {
      vy += 2250 * dt;
    }
    x = (x + vx * dt).clamp(c.a + 20, c.b - 20);
    y += vy * dt;
    if (vy > -600) {
      final techo = bajoBoca ? floteCanal : techoCanal + altoNado;
      if (y < techo) {
        y = techo;
        vy = max(0, vy);
      }
    }
    if (y > fondoCanal) {
      y = fondoCanal;
      vy = min(0, vy);
    }
    fase += dt * 6;
    invul -= dt;
    recarga -= dt;
    apunta += (ang - apunta) * min(1, dt * 24);
    _disparos(ang, dt);
    _tomarMangos();
    if (minas) _pepitas();
  }

  /// Bajo la arena: ni se le puede pegar ni hace daño.
  bool _bajoArena(Iguana i) => medanos && (i.estado == 'oculto' || i.estado == 'hunde' || (i.especie == 'arena' && i.estado == 'avisa'));

  /// Las carreteras: el rústico que cruza arrolla al que esté en el asfalto sin saltar.
  void _carreteras() {
    for (final (k, v) in nivel.vias.indexed) {
      final d = (x - v).abs();
      if (d < 700 && !enJefe && _avisado.add('via')) _avisar('¡Una carretera! Cruza cuando no vengan rústicos');
      final u = cruceCarro(k);
      if (u < 0 || u > 1 || d > anchoVia / 2 + 10 || y < -70) continue;
      if (invul <= 0 && muerto < 0) {
        sonar('golpe');
        _chispas(x, y - 50, 14, 0xffffe0a0, 300);
        _danar(1);
      }
    }
  }

  /// Avisos de lo que va cambiando: cae la noche, la hondonada oscura, las salinas.
  void _avisosMedanos() {
    if (noche > .5 && _avisado.add('noche')) _avisar('¡Cae la noche! Solo te alumbra la luna llena');
    final z = zonaMedanos(x);
    if (z == 'hondonada' && _avisado.add('hondonada')) _avisar('La hondonada oscura… ¡cuidado con los murciélagos!');
    if (z == 'salinas' && _avisado.add('salinas')) _avisar('¡Las salinas rosadas! No te caigas al agua');
    if (z == 'peces' && _avisado.add('peces')) _avisar('¡Los peces de mosaico! Brinca de lomo en lomo');
  }

  /// El paisaje en [wx] ('dunas', 'peces', 'hondonada', 'salinas').
  String zonaMedanos(double wx) {
    for (final (b, z) in nivel.zonas) {
      if (wx < b) return z;
    }
    return 'dunas';
  }

  /// Serpiente de la arena: espera enterrada; cuando el jugador se acerca, la arena tiembla un
  /// instante, sale de golpe a morder y se vuelve a enterrar. Se pasa saltándola.
  void _culebra(Iguana i, double dt, double dx, bool activo) {
    i.boca = 0;
    switch (i.estado) {
      case 'avisa':
        if (rnd.nextDouble() < .4) _chispas(i.x + (rnd.nextDouble() - .5) * 40, -4, 1, 0xffe8b070, 120);
        if (i.reloj <= 0) {
          i
            ..estado = 'ataca'
            ..reloj = 1.15
            ..dir = dx > 0 ? 1 : -1;
          _chispas(i.x, -6, 14, 0xffe8b070, 260);
        }
      case 'ataca':
        i.boca = i.reloj > .3 ? 1 : .3;
        // Se estira hacia el jugador, sin alejarse de su agujero.
        final meta = i.x0 + (dx.sign * min(dx.abs(), 70));
        i.x += (meta - i.x).clamp(-260 * dt, 260 * dt);
        if (i.reloj <= 0) {
          i
            ..estado = 'hunde'
            ..reloj = .4;
        }
      case 'hunde':
        i.x += (i.x0 - i.x).clamp(-200 * dt, 200 * dt);
        if (i.reloj <= 0) {
          i
            ..estado = 'oculto'
            ..reloj = 1.4 + rnd.nextDouble() * .8;
        }
      default:
        if (activo && i.reloj <= 0 && dx.abs() < 240 && y > -160) {
          i
            ..estado = 'avisa'
            ..reloj = .42;
          sonar('siseo');
        }
    }
  }

  /// ¿El jugador [x], [y] le está apuntando al escorpión? (mira hacia él con el arma en su línea).
  bool _apuntado(Iguana i) {
    final dx = i.x - x;
    if (dx * dir <= 0 || dx.abs() > 950) return false;
    final a = atan2(i.y - 30 - (y - 72), dx.abs());
    return (a - apunta).abs() < .2;
  }

  /// El Escorpión Fantasma: pequeño, rapidísimo y muy escurridizo. Pasa casi todo el tiempo
  /// bajo la arena y sale donde menos se espera (nada avisa por dónde). Si le apuntan un
  /// momento, o le llega un disparo, se vuelve a esconder. Ataca embistiendo o escupiendo
  /// veneno, y después de atacar se esconde.
  ///   oculto -> bajo la arena (no se le puede pegar)
  ///   asoma  -> sale de golpe
  ///   espera -> mira al jugador, se mueve de lado a lado
  ///   carga  -> embiste: no esquiva, es el momento de pegarle
  ///   escupe -> levanta la cola y lanza veneno
  ///   hunde  -> se entierra otra vez
  void _escorpion(Iguana i, double dt, double dx, bool activo) {
    final furia = i.vida < vidaFuriaJefe;
    final golpeado = i.segunda;
    i.segunda = false;
    i.esquiva -= dt;
    final a = this.inicioJefe + 120, b = this.finArena - 100;

    void hundir() {
      i
        ..estado = 'hunde'
        ..reloj = .28
        ..orden = 0;
      _chispas(i.x, -6, 16, 0xffe8b070, 260);
      sonar('tierra');
    }

    bool amenaza() => proyectiles.any((p) {
      if (p.tipo != TipoProy.luz || p.poder == null || p.muerto || p.vx * (i.x - p.x) <= 0) return false;
      final llega = (i.x - p.x).abs() / max(1.0, p.vx.abs());
      return llega < .16 && (p.y - (i.y - 30)).abs() < 120;
    });

    switch (i.estado) {
      case 'asoma':
        i.boca = .5;
        if (i.reloj <= 0) {
          i
            ..estado = 'espera'
            ..reloj = (furia ? .7 : 1.0) + rnd.nextDouble() * .5
            ..orden = 0;
        }
      case 'carga':
        i
          ..boca = 1
          ..x += i.dir * (furia ? 760 : 620) * dt;
        if (i.reloj <= 0 || i.x < a || i.x > b) hundir();
      case 'escupe':
        i
          ..boca = 1
          ..dir = dx > 0 ? 1 : -1;
        if (i.reloj <= 0) {
          sonar('lanza');
          _veneno(i.x + i.dir * 20, i.y - 70, x);
          if (furia) _veneno(i.x + i.dir * 20, i.y - 70, x + (rnd.nextBool() ? 200 : -200));
          hundir();
        }
      case 'hunde':
        i.boca = 0;
        if (i.reloj <= 0) {
          i
            ..estado = 'oculto'
            ..reloj = (furia ? .5 : .75) + rnd.nextDouble() * (furia ? .8 : 1.1);
        }
      case 'espera':
        i.dir = dx > 0 ? 1 : -1;
        i.boca = sin(i.t * 9) > .6 ? .5 : 0;
        // Se escabulle de lado a lado.
        i.x += sin(i.t * 7) * 90 * dt;
        // Le apuntan: aguanta un instante y se esconde. Le pegan o le llega un disparo: casi siempre se esconde.
        if (activo && _apuntado(i)) {
          i.metaY += dt;
        } else {
          i.metaY = max(0, i.metaY - dt * 2);
        }
        if (activo && (golpeado || i.metaY > (furia ? reflejoFuria : reflejoEscorpion) || (i.esquiva <= 0 && amenaza()))) {
          i.esquiva = .25;
          if (golpeado || i.metaY > 0 || rnd.nextDouble() < (furia ? .75 : .6)) {
            i.metaY = 0;
            hundir();
            return;
          }
        }
        if (i.reloj <= 0 && activo) {
          if (dx.abs() < 560) {
            i
              ..estado = 'carga'
              ..reloj = (dx.abs() + 160) / (furia ? 760 : 620)
              ..dir = dx > 0 ? 1 : -1;
            sonar('chillido');
          } else {
            i
              ..estado = 'escupe'
              ..reloj = .4;
          }
        }
      default:
        // Bajo la arena: va de un lado a otro sin que se vea.
        i.boca = 0;
        if (i.reloj <= 0 && activo) {
          // Casi siempre sale cerca del jugador (delante o detrás); a veces en cualquier parte.
          final cerca = rnd.nextDouble() < (furia ? .8 : .65);
          final lado = rnd.nextBool() ? 1 : -1, d = 150 + rnd.nextDouble() * 230;
          var nx = cerca ? x + lado * d : a + rnd.nextDouble() * (b - a);
          if (nx < a || nx > b) nx = x - lado * d;
          i
            ..x = nx.clamp(a, b)
            ..estado = 'asoma'
            ..reloj = .3
            ..metaY = 0
            ..dir = x > i.x ? 1 : -1;
          _chispas(i.x, -8, 22, 0xffe8b070, 320);
          sonar('tierra');
        }
    }
    i.x = i.x.clamp(a, b);
  }

  /// Una gota de veneno que cae en arco hacia [destino], a la altura del jugador.
  void _veneno(double px, double py, double destino) {
    const t = .85, g = 1100.0;
    proyectiles.add(Proyectil(TipoProy.veneno, px, py, (destino - px) / t, (y - 40 - py) / t - g * t / 2));
  }
}
