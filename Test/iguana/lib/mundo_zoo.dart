part of 'mundo.dart';

/// Zoológico (mundo 8): segundos que el animal dormido flota en su burbuja antes de llegar a
/// su jaula (los primeros [duraSueno] se queda donde cayó dormido).
const duraViaje = 2.0, duraSueno = .8;

/// Ramas de los árboles donde se paran los monos y el mandril (respecto al tronco).
const ramaDerX = 90.0, yRamaDer = -222.0, ramaIzqX = -104.0, yRamaIzq = -210.0;

/// Nombre de cada animal en singular y plural, y cómo se dice su jaula.
const animalesZoo = {
  'iguana': ('iguana', 'iguanas', 'las iguanas'),
  'mono': ('mono', 'monos', 'los monos'),
  'guacamaya': ('guacamaya', 'guacamayas', 'las guacamayas'),
  'tortuga': ('tortuga', 'tortugas', 'las tortugas'),
  'serpiente': ('serpiente', 'serpientes', 'las serpientes'),
  'caiman': ('caimán', 'caimanes', 'los caimanes'),
  'tigre': ('tigre', 'tigres', 'los tigres'),
  'leon': ('león', 'leones', 'los leones'),
  'mandril': ('mandril', 'mandriles', 'el mandril'),
};

/// Lo que hace cada animal del zoológico. Ninguno se derrota: se duerme y vuelve a su jaula.
/// Los que atacan (el tigre que salta, el caimán que sale del agua, la guacamaya en picada)
/// lo hacen de a dos como mucho: los demás esperan su turno.
extension MundoZoo on Mundo {
  void _crearZoo() {
    Iguana ig(Tipo t, double x, double y, String e) {
      final i = Iguana(t, x, y)..especie = e;
      iguanas.add(i);
      return i;
    }

    for (final (k, (x, y)) in nivel.guacamayas.indexed) {
      ig(Tipo.guacamaya, x, y, 'guacamaya')
        ..estado = 'vuela'
        ..reloj = 2 + k * .7
        ..t = k * 1.3;
    }
    for (final x in nivel.tortugas) {
      ig(Tipo.tortuga, x, 0, 'tortuga').dir = 1;
    }
    for (final x in nivel.caimanes) {
      ig(Tipo.caiman, x, 18, 'caiman')
        ..estado = 'nada'
        ..reloj = 1.5;
    }
    for (final x in nivel.tigres) {
      ig(Tipo.felino, x, 0, 'tigre').estado = 'ronda';
    }
    for (final x in nivel.leones) {
      ig(Tipo.felino, x, 0, 'leon').estado = 'ronda';
    }
    // Cada animal vuelve a la jaula de su especie más cercana. Los del tramo que termina en
    // su propia jaula son los que se escaparon de ella: hay que dormirlos para cerrarla.
    for (final i in iguanas) {
      if (i.tipo == Tipo.jefe) continue;
      if (i.especie.isEmpty) {
        i.especie = switch (i.tipo) {
          Tipo.mono => 'mono',
          Tipo.serpiente => 'serpiente',
          _ => 'iguana',
        };
      }
      final tramo = postes.indexWhere((p) => p.x >= i.x - 100);
      if (tramo >= 0 && nivel.jaulas[tramo] == i.especie) {
        i
          ..poste = tramo
          ..residente = true;
        continue;
      }
      var mejor = 1e9;
      for (final (k, p) in postes.indexed) {
        if (nivel.jaulas[k] == i.especie && (p.x - i.x).abs() < mejor) {
          mejor = (p.x - i.x).abs();
          i.poste = k;
        }
      }
    }
    // El mandril espera en la rama del último árbol de su arena.
    final t = arboles.where((a) => a > this.inicioJefe).lastOrNull ?? this.finArena - 440;
    jefe!
      ..especie = 'mandril'
      ..x = t + ramaDerX
      ..y = yRamaDer
      ..altoJefe = 130
      ..largoJefe = 110
      ..estado = 'espera'
      ..reloj = 1.5;
  }

  /// Animales sueltos de este tramo que todavía no se han dormido.
  int _sueltos(int k) => iguanas.where((i) => i.poste == k && i.viva && i.residente).length;

  String _faltanEnJaula(int k) {
    final n = _sueltos(k);
    final (uno, varios, _) = animalesZoo[nivel.jaulas[k]]!;
    return n == 1 ? '¡Falta 1 $uno por dormir para cerrar la jaula!' : '¡Faltan $n $varios por dormir para cerrar la jaula!';
  }

  /// La burbuja del animal dormido llega a su jaula.
  void _llevarDormido(Iguana i) {
    if (i.guardado || i.caida < duraViaje - .05) return;
    i.guardado = true;
    if (i.poste >= 0) postes[i.poste].dormidos.add(i.especie);
  }

  /// Un disparo lo dejó dormido: ni cae ni sale volando, se queda en su burbuja.
  void _dormir(Iguana i) {
    sonar('dormir');
    i
      ..vx = 0
      ..vy = 0;
    if (i.tipo == Tipo.jefe) {
      gano = true;
      temblor = .6;
      proyectiles.clear();
      sonar('victoria');
      for (final p in postes) {
        p.listo = true;
      }
      _chispas(i.x, i.y - 80, 80, 0xffd8f0ff, 600);
      return;
    }
    _chispas(i.x, i.y - i.alto * .5, 14, 0xffbfe8ff, 200);
    if (i.residente && _sueltos(i.poste) == 0 && !postes[i.poste].listo) {
      _avisar('¡Todos dormidos! Ahora cierra la jaula de ${animalesZoo[nivel.jaulas[i.poste]]!.$3}');
    }
  }

  /// La tortuga metida en su concha no siente el disparo. Al mandril, cada golpe lo espanta.
  bool _resiste(Iguana i) {
    if (i.tipo == Tipo.tortuga) {
      if (i.estado == 'concha') {
        sonar('bloqueo');
        _chispas(i.x, i.y - 30, 8, 0xffd8f0a0, 160);
        return true;
      }
      i
        ..estado = 'concha'
        ..reloj = 1.1;
    }
    if (i.tipo == Tipo.jefe) i.segunda = true;
    return false;
  }

  /// Los que solo quitan medio corazón: la tortuga, la guacamaya y el mandril.
  bool _leve(Iguana i) => i.tipo == Tipo.tortuga || i.tipo == Tipo.guacamaya || i.tipo == Tipo.jefe;

  /// ¿Hace daño al tocarlo ahora? Fuera del zoológico, siempre.
  bool _muerdeZoo(Iguana i) {
    if (!zoo && !medanos) return true;
    return switch (i.tipo) {
      Tipo.guacamaya => i.estado == 'pica',
      Tipo.caiman => i.estado == 'muerde' || i.estado == 'tierra' || i.estado == 'vuelve',
      Tipo.tortuga => i.estado != 'concha',
      Tipo.jefe => !zoo || i.estado == 'corre',
      _ => true,
    };
  }

  bool _atacando(Iguana o) => switch (o.tipo) {
    Tipo.felino => o.estado == 'agazapa' || o.estado == 'salta',
    Tipo.caiman => o.estado == 'burbujea' || o.estado == 'muerde' || o.estado == 'tierra',
    Tipo.guacamaya => o.estado == 'grazna' || o.estado == 'pica',
    _ => false,
  };

  /// Atacan de a dos como mucho: si ya hay dos atacando, [yo] espera su turno.
  bool _turnoZoo(Iguana yo) => iguanas.where((o) => !identical(o, yo) && o.viva && _atacando(o)).length < 2;

  /// Un punto de llegada que no caiga en una laguna: si cae, se queda en la orilla de acá.
  double _sinHueco(double desde, double meta) {
    final h = huecoEn(meta) ?? huecoEn(meta + 50) ?? huecoEn(meta - 50);
    if (h == null) return meta;
    return desde < h.a ? h.a - 70 : h.b + 70;
  }

  /// Tigre o león: ronda despacio; si el jugador se acerca, se agazapa (ruge) y salta hacia él.
  /// Después de caer jadea un rato: es el momento de dormirlo.
  void _felino(Iguana i, double dt, double dx, bool activo) {
    final leon = i.especie == 'leon';
    i.boca = 0;
    switch (i.estado) {
      case 'agazapa':
        i
          ..dir = dx > 0 ? 1 : -1
          ..boca = .5;
        if (i.reloj <= 0) {
          const t = .58, g = 2000.0;
          final tope = min(i.x0 + 620, this.inicioJefe - 250);
          var meta = (x + (rnd.nextDouble() - .5) * 80).clamp(min(i.x0 - 620, tope), tope).toDouble();
          meta = _sinHueco(i.x, meta);
          i
            ..vx = ((meta - i.x) / t).clamp(-680.0, 680.0)
            ..vy = -g * t / 2
            ..estado = 'salta';
          sonar('ruge');
        }
      case 'salta':
        i
          ..boca = 1
          ..vy += 2000 * dt
          ..x += i.vx * dt
          ..y += i.vy * dt;
        if (i.vy > 0 && i.y >= 0) {
          i
            ..y = 0
            ..vx = 0
            ..vy = 0
            ..estado = 'jadea'
            ..reloj = 1.25;
          temblor = max(temblor, .12);
          _chispas(i.x, -6, 8, 0xffc8b090, 180);
        }
      case 'jadea':
        i.boca = .4 + .3 * sin(i.t * 10);
        if (i.reloj <= 0) {
          i
            ..estado = 'ronda'
            ..reloj = .8 + rnd.nextDouble() * .9;
        }
      default:
        if ((i.x - i.x0).abs() > 220 && (i.x - i.x0) * i.dir > 0) i.dir = -i.dir;
        final nx = i.x + i.dir * (leon ? 115 : 135) * dt;
        if (huecoEn(nx + i.dir * 90) != null || plataformas.any((p) => p.solida && nx + i.dir * 70 > p.x && nx + i.dir * 70 < p.x + p.w)) {
          i.dir = -i.dir;
        } else {
          i.x = nx;
        }
        if (activo && i.reloj <= 0 && dx.abs() < 620 && dx.abs() > 70 && y > -150 && _turnoZoo(i)) {
          i
            ..estado = 'agazapa'
            ..reloj = .6
            ..dir = dx > 0 ? 1 : -1;
          sonar('ruge');
        }
    }
  }

  /// Caimán de la laguna: nada con los ojos afuera. Si el jugador se para en la orilla, burbujea
  /// (aviso), sale de un brinco y se arrastra un rato por la grama mordiendo; luego vuelve al agua.
  /// Al que va cruzando por los troncos lo deja tranquilo.
  void _caiman(Iguana i, double dt, double dx, bool activo) {
    final h = huecos.where((h) => i.x0 > h.a && i.x0 < h.b).firstOrNull;
    if (h == null) return;
    void alAgua() {
      i
        ..y = 18
        ..vx = 0
        ..vy = 0
        ..estado = 'nada'
        ..reloj = 1.5 + rnd.nextDouble() * .8;
      _chispas(i.x, 0, 16, 0xffc8ecff, 240);
      sonar('agua');
    }

    switch (i.estado) {
      case 'burbujea':
        i
          ..dir = dx > 0 ? 1 : -1
          ..y = 18;
        final borde = i.dir > 0 ? h.b - 60 : h.a + 60;
        i.x += (borde - i.x).clamp(-260 * dt, 260 * dt);
        if (i.reloj <= 0) {
          i
            ..estado = 'muerde'
            ..vy = -780
            ..vx = i.dir * 300.0;
          sonar('agua');
          _chispas(i.x, 0, 20, 0xffc8ecff, 280);
        }
      case 'muerde':
        i
          ..boca = 1
          ..vy += 2000 * dt
          ..x += i.vx * dt
          ..y += i.vy * dt;
        if (i.vy > 0) {
          final agua = huecoEn(i.x) != null;
          if (agua && i.y >= 18) {
            alAgua();
          } else if (!agua && i.y >= 0) {
            i
              ..y = 0
              ..vx = 0
              ..vy = 0
              ..estado = 'tierra'
              ..reloj = 3.0;
          }
        }
      case 'tierra':
        i
          ..boca = .5 + .5 * sin(i.t * 12)
          ..y = 0;
        if (dx.abs() > 50) i.dir = dx > 0 ? 1 : -1;
        final nx = i.x + i.dir * 175 * dt, lejos = nx < h.a ? h.a - nx : nx - h.b;
        if (lejos > 0 && lejos < 420 && huecoEn(nx + i.dir * 80) == null) i.x = nx;
        if (i.reloj <= 0) i.estado = 'vuelve';
      case 'vuelve':
        i
          ..boca = 0
          ..y = 0
          ..dir = (h.a + h.b) / 2 > i.x ? 1 : -1
          ..x += i.dir * 180 * dt;
        if (i.x > h.a + 40 && i.x < h.b - 40) alAgua();
      default:
        i.y = 18;
        if (i.x > h.b - 70) i.dir = -1;
        if (i.x < h.a + 70) i.dir = 1;
        i.x += i.dir * 50 * dt;
        final orilla = suelo && huecoEn(x) == null && muerto < 0;
        if (activo && i.reloj <= 0 && orilla && dx.abs() < 540 && _turnoZoo(i)) {
          i
            ..estado = 'burbujea'
            ..reloj = .7;
          sonar('burbujas');
        }
    }
  }

  /// Guacamaya: vuela alto ida y vuelta; a ratos grazna (aviso) y se lanza en picada.
  void _guacamaya(Iguana i, double dt, double dx, bool activo) {
    switch (i.estado) {
      case 'grazna':
        i.dir = dx > 0 ? 1 : -1;
        _vuela(i, i.x, i.y, 60, dt);
        if (i.reloj <= 0) {
          i
            ..estado = 'pica'
            ..reloj = 1.1
            ..metaX = x + i.dir * 40
            ..metaY = y - 60;
        }
      case 'pica':
        i.dir = i.metaX > i.x ? 1 : -1;
        _vuela(i, i.metaX, i.metaY, 540, dt);
        if (i.reloj <= 0 || (i.metaX - i.x).abs() + (i.metaY - i.y).abs() < 40) {
          i
            ..estado = 'sube'
            ..reloj = 1.3;
        }
      case 'sube':
        _vuela(i, i.x + i.dir * 150, i.y0, 260, dt);
        if (i.reloj <= 0) {
          i
            ..estado = 'vuela'
            ..reloj = 1.4 + rnd.nextDouble() * 1.2;
        }
      default:
        _vuela(i, i.x0 + sin(i.t * .8) * 240, i.y0 + sin(i.t * 2.2) * 30, 200, dt);
        i.dir = i.vx >= 0 ? 1 : -1;
        if (activo && i.reloj <= 0 && dx.abs() < 620 && _turnoZoo(i)) {
          i
            ..estado = 'grazna'
            ..reloj = .55;
          sonar('graznido');
        }
    }
  }

  /// Tortuga: camina despacito por la orilla. Si le pegan, se mete en la concha un momento.
  void _tortuga(Iguana i, double dt, double dx, bool activo) {
    if (i.estado == 'concha') {
      if (i.reloj <= 0) i.estado = 'camina';
      return;
    }
    if ((i.x - i.x0).abs() > 170 && (i.x - i.x0) * i.dir > 0) i.dir = -i.dir;
    final nx = i.x + i.dir * 45 * dt;
    if (huecoEn(nx + i.dir * 60) != null || plataformas.any((p) => p.solida && nx + i.dir * 50 > p.x && nx + i.dir * 50 < p.x + p.w)) {
      i.dir = -i.dir;
    } else {
      i.x = nx;
    }
  }

  /// Ramas de los árboles de la arena: donde se trepa el mandril.
  List<Offset2> get _ramas => [
    for (final t in arboles.where((a) => a > this.inicioJefe)) ...[(t + ramaIzqX, yRamaIzq), (t + ramaDerX, yRamaDer)],
  ];

  /// El Mandril Escurridizo: casi no ataca y hace poco daño, pero no se deja dormir.
  ///   espera -> sentado en una rama; si ve venir un disparo, casi siempre brinca a otro árbol
  ///   lanza  -> tira cambures (medio corazón)
  ///   corre  -> baja y cruza la arena corriendo (salta los disparos); tocarlo quita medio corazón
  ///   tras varios brincos baja cansado al piso (mareada): ahí no esquiva y recibe doble.
  void _mandril(Iguana i, double dt, double dx, bool activo) {
    final furia = i.vida < vidaFuriaJefe;
    i.esquiva -= dt;
    final golpeado = i.segunda;
    i.segunda = false;

    void brincar((double, double) meta, String luego) {
      const g = 2000.0;
      final t = furia ? .6 : .72;
      i
        ..metaX = meta.$1
        ..metaY = meta.$2
        ..vx = (meta.$1 - i.x) / t
        ..vy = (meta.$2 - i.y) / t - g * t / 2
        ..estado = 'brinca'
        ..luego = luego
        ..reloj = t
        ..dir = meta.$1 >= i.x ? 1 : -1;
      sonar('chillido');
      // Al sacudir los árboles caen ramas encima del jugador.
      if (activo && muerto < 0) _tirarRamas(furia);
    }

    (double, double) otraRama() {
      final rs = _ramas.where((r) => (r.$1 - i.x).abs() > 60).toList()..sort((a, b) => (b.$1 - x).abs().compareTo((a.$1 - x).abs()));
      if (rs.isEmpty) return (i.x, yRamaDer);
      return rs[rnd.nextInt(min(3, rs.length))];
    }

    bool amenaza() => proyectiles.any(
      (p) => p.tipo == TipoProy.luz && p.poder != null && !p.muerto && (p.x - i.x).abs() < 440 && p.vx * (i.x - p.x) > 0 && (p.y - (i.y - i.alto * .5)).abs() < 170,
    );

    switch (i.estado) {
      case 'brinca':
        i
          ..boca = 1
          ..vy += 2000 * dt
          ..x += i.vx * dt
          ..y += i.vy * dt;
        if (i.reloj <= 0) {
          i
            ..x = i.metaX
            ..y = i.metaY
            ..vx = 0
            ..vy = 0;
          if (i.luego == 'mareada') {
            i
              ..estado = 'mareada'
              ..reloj = furia ? 1.6 : 2.1
              ..orden = 0;
            sonar('piedra');
            _chispas(i.x, -6, 12, 0xffc8b090, 200);
          } else if (i.luego == 'corre') {
            i
              ..estado = 'corre'
              ..reloj = 1.7
              ..dir = dx > 0 ? 1 : -1;
          } else {
            i
              ..orden += 1
              ..estado = 'espera'
              ..reloj = (furia ? .8 : 1.2) + rnd.nextDouble() * .8;
          }
        }
      case 'mareada':
        // Cansado en el piso, jadeando.
        i.boca = .3 + .3 * sin(i.t * 8);
        if (i.reloj <= 0) brincar(otraRama(), 'espera');
      case 'corre':
        i.boca = .6;
        i.x += i.dir * (furia ? 430 : 350) * dt;
        if (i.y < 0 || i.vy < 0) {
          i
            ..vy += 2000 * dt
            ..y += i.vy * dt;
          if (i.y >= 0) {
            i
              ..y = 0
              ..vy = 0;
          }
        } else if (activo && amenaza() && i.esquiva <= 0) {
          // Salta el disparo.
          i
            ..vy = -760
            ..esquiva = .3;
        }
        if (i.reloj <= 0 || i.x < this.inicioJefe + 140 || i.x > this.finArena - 120) {
          final r = _ramas..sort((a, b) => (a.$1 - i.x).abs().compareTo((b.$1 - i.x).abs()));
          brincar(r.first, 'espera');
        }
      case 'lanza':
        i
          ..boca = 1
          ..dir = dx > 0 ? 1 : -1;
        if (i.reloj <= 0) {
          sonar('lanza');
          _fruta(i.x + i.dir * 30, i.y - 90, x + (rnd.nextDouble() - .5) * 120);
          if (furia) _fruta(i.x + i.dir * 30, i.y - 90, x + (rnd.nextBool() ? 230 : -230));
          i
            ..estado = 'espera'
            ..reloj = (furia ? 1.0 : 1.5) + rnd.nextDouble() * .6;
        }
      default:
        i.dir = dx > 0 ? 1 : -1;
        i.boca = sin(i.t * 3) > .7 ? .6 : 0;
        // Ve venir el disparo (o acaba de recibir uno) y brinca a otro árbol.
        if (activo && (golpeado || amenaza()) && i.esquiva <= 0) {
          i.esquiva = .32;
          if (rnd.nextDouble() < (golpeado ? .8 : furia ? .92 : .88)) {
            brincar(otraRama(), 'espera');
            return;
          }
        }
        if (i.reloj <= 0 && activo) {
          if (i.orden >= (furia ? 6 : 5)) {
            // Tantos brincos lo cansan: baja al piso.
            brincar(((i.x + (rnd.nextDouble() - .5) * 160).clamp(this.inicioJefe + 160, this.finArena - 140), 0), 'mareada');
            return;
          }
          final op = ['lanza', 'salta', 'corre', 'lanza']..remove(i.ultimo);
          i.ultimo = op[rnd.nextInt(op.length)];
          switch (i.ultimo) {
            case 'salta':
              brincar(otraRama(), 'espera');
            case 'corre':
              brincar(((i.x + i.dir * 120).clamp(this.inicioJefe + 160, this.finArena - 140), 0), 'corre');
            default:
              i
                ..estado = 'lanza'
                ..reloj = .55;
          }
        }
    }
    i.x = i.x.clamp(this.inicioJefe + 100, this.finArena - 80);
  }

  /// Ramas que se caen cuando el mandril brinca: una justo donde va el jugador y otras a los
  /// lados. Primero se marca la sombra (un momento para apartarse) y luego caen.
  void _tirarRamas(bool furia) {
    final donde = x + vx * .45;
    final lados = furia ? const [0.0, -260.0, 250.0] : (rnd.nextBool() ? const [0.0, -240.0] : const [0.0, 230.0]);
    for (final (k, d) in lados.indexed) {
      final px = (donde + d + (rnd.nextDouble() - .5) * 50).clamp(this.inicioJefe + 60, this.finArena - 60);
      proyectiles.add(Proyectil(TipoProy.rama, px, -610, 0, 0, espera: .6 + k * .18)..vivo = rnd.nextDouble() * 6);
    }
  }

  /// Un cambur que cae en arco hacia [destino], a la altura del jugador.
  void _fruta(double px, double py, double destino) {
    const t = 1.0, g = 1100.0;
    proyectiles.add(Proyectil(TipoProy.fruta, px, py, (destino - px) / t, (y - 40 - py) / t - g * t / 2));
  }
}

typedef Offset2 = (double, double);
