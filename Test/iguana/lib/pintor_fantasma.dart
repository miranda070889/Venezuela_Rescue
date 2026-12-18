part of 'pintor.dart';

/// El tinte celeste de la silueta.
const _tinteFantasma = Color(0xd05cc8ff);

/// El fantasma del récord y el rival del duelo. Sus poses se preparan una sola vez como
/// imágenes (las del fantasma ya teñidas): en cada cuadro solo se pega una y el nombre.
extension PintorFantasma on Pintor {
  Image _silueta(String n, Rect b, void Function(Canvas) f) => _siluetas[n] ??= Pintor._crearSprite(b, 1, (c) {
    c.saveLayer(b, Paint()..colorFilter = const ColorFilter.mode(_tinteFantasma, BlendMode.srcATop));
    f(c);
    c.restore();
  });

  void _fantasma(Mundo m) {
    final g = fantasma;
    if (g == null || _anotar != null || m.gano || m.entrando >= 0) return;
    final p = g.en(m.tiempo);
    if (p == null || p.oculto || p.x < camX - 200 || p.x > camX + _w + 200) return;
    final f = _figura(p, _ropaFantasma!, _silueta);
    if (f == null) return;
    // En el mundo 10 el piso baja con la montaña.
    final dy = m.huida != null ? _d(p.x) : 0.0;
    _c.save();
    _c.translate(p.x, p.y + dy + 2 + f.centro);
    if (p.izq) _c.scale(-1, 1);
    _pegar(f.im, f.b, Paint()..color = const Color(0xa6ffffff));
    _c.restore();
    texto(_c, g.nombre, Offset(p.x, p.y + dy - f.altoNombre), 18, al: TextAlign.center, ancho: 300, color: const Color(0xdda8ecff));
  }

  /// El rival del duelo en línea, con sus colores de verdad, su escudo y su nombre; y con él su
  /// mascota, su superpoder, la bolsa que carga y su camión.
  /// Sus poses también son imágenes preparadas una sola vez.
  void _rival(Mundo m) {
    final d = duelo;
    if (d == null || _anotar != null) return;
    final p = d.poseRival();
    if (p == null) return;
    if (m.basurero) _basuraRival(m, d);
    if (p.x < camX - 300 || p.x > camX + _w + 300) return;
    // En el mundo 10 el piso baja con la montaña.
    final dy = m.huida != null ? _d(p.x) : 0.0;
    if (p.oculto) {
      // Su Fénix lo está levantando: se ve la llamarada.
      if (!d.renaceRival) return;
      _c.save();
      _c.translate(p.x, p.y + dy - altoDePie / 2);
      dibujarRenacer(_c, _t, .6);
      _c.restore();
      _mascotaRival(m, d, p, dy);
      return;
    }
    final pet = d.mascotaRival;
    final f = _figura(p, _ropaRival!, (n, b, fn) => _rivales[n] ??= Pintor._crearSprite(b, 1, fn), mascota: pet);
    if (f == null) return;
    final cy = p.y + dy + f.centro - (p.modo == Modo.nado ? 0 : altoDePie / 2), sp = d.superRival;
    if (sp != null) _superRival(p, cy, sp);
    final pisa = p.modo == Modo.pie || p.modo == Modo.bici;
    if (pisa && p.suelo && p.y > -260 && m.huida == null) _sombra(p.x, 62, (1 + p.y / 260).clamp(0, 1));
    // Las que vuelan junto a la avioneta o la moto van delante; las demás, detrás de él.
    final encima = p.modo == Modo.avion || p.modo == Modo.moto;
    if (!encima) _mascotaRival(m, d, p, dy);
    _c.save();
    _c.translate(p.x, p.y + dy + 2 + f.centro);
    if (p.izq) _c.scale(-1, 1);
    // La misma luz que tiene el jugador en ese punto.
    final k = max(.72, m.luzEn(p.x)), pinta = Paint();
    if (k <= .99) pinta.colorFilter = ColorFilter.mode(Color.from(alpha: 1, red: k, green: k, blue: k), BlendMode.modulate);
    if (sp?.id == 'invisible') pinta.color = const Color(0x66ffffff);
    _pegar(f.im, f.b, pinta);
    _c.restore();
    if (encima) _mascotaRival(m, d, p, dy);
    final bolsa = d.bolsaRival;
    if (m.basurero && bolsa != null) {
      _bolsaSF(p.x - (p.izq ? -4 : 4), p.y - (p.agachado ? 96 : 136) + sin(_t * 9) * (p.vx.abs() > 40 ? 2 : 0), bolsa, p.izq ? .12 : -.12);
    }
    final o = Offset(p.x + 2, p.y + dy + 2 - altoDePie / 2 - 8);
    if (d.escudoRival) _burbuja(o, (altoDePie + 66) / 2, const Color(0xff58c8ff), 1);
    if (d.burbujaRival) _burbuja(o, (altoDePie + 66) / 2 + 8, const Color(0xff4cff7a), 1);
    texto(_c, d.rival.nombre, Offset(p.x, p.y + dy - f.altoNombre), 18, al: TextAlign.center, ancho: 300, color: const Color(0xffffb347));
    if (sp != null) texto(_c, sp.nombre, Offset(p.x, p.y + dy - f.altoNombre - 20), 14, al: TextAlign.center, ancho: 300, color: Color(sp.color));
  }

  /// Lo que se ve del superpoder del rival: su aura y lo propio de cada uno.
  void _superRival(Pose p, double cy, Superpoder sp) {
    final k = Color(sp.color), pulso = .5 + .5 * sin(_t * 8);
    _brillo(p.x, cy, 110 + 16 * pulso, k.withValues(alpha: .35));
    switch (sp.id) {
      case 'iman':
        for (var i = 0; i < 3; i++) {
          final u = (_t * .9 + i / 3) % 1;
          _c.drawCircle(Offset(p.x, cy), 260 * (1 - u) + 30, Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5 * (1 - u) + 1
            ..color = k.withValues(alpha: .55 * u));
        }
      case 'regenera':
        for (var i = 0; i < 4; i++) {
          final u = (_t * .7 + i / 4) % 1;
          dibujarCorazon(_c, Offset(p.x + sin(i * 2.1 + _t * 2) * 50, cy + 40 - u * 140), 9, alfa: (1 - u) * .9);
        }
      case 'salto':
        for (final d in [-14.0, 14.0]) {
          _brillo(p.x + d, cy + altoDePie / 2, 22 + 6 * pulso, k.withValues(alpha: .55));
        }
      case 'tormenta':
        // Uno nuevo cada décima; cada cual sale siempre igual mientras dura.
        const cada = .1;
        final n = (_t / cada).floor();
        _dibujarRelampagos([
          for (var i = n; i > n - 4; i--)
            if (_t - i * cada < Relampago.dura)
              () {
                final r = Random(i);
                return Relampago(p.x - 700 + r.nextDouble() * 1400, cy + altoDePie / 2, r.nextDouble() * 2 - 1)..t = _t - i * cada;
              }(),
        ]);
    }
  }

  /// La mascota del rival lo sigue igual que la propia: un poco atrás y con suavidad.
  void _mascotaRival(Mundo m, Duelo d, Pose p, double dy) {
    final id = d.mascotaRival;
    if (id == null) return;
    final avion = p.modo == Modo.avion, moto = p.modo == Modo.moto, agua = p.modo == Modo.nado, vuela = mascotaVuela(id);
    if (!vuela && (avion || moto)) return; // Va sentada: ya está en su imagen.
    final dir = p.izq ? -1 : 1;
    final (dx, alza) = switch (id) {
      'kody' => (28.0, altoDePie + (avion ? 10.0 : moto ? 60.0 : 52.0)),
      'drago' => (74.0, avion ? 30.0 : moto ? 70.0 : altoDePie - 6),
      'fenix' => d.renaceRival ? (0.0, -34.0) : (avion ? 112.0 : moto ? 118.0 : 100.0, avion ? 4.0 : moto ? 34.0 : agua ? 0.0 : 26.0),
      _ => (p.modo == Modo.bici ? 118.0 : 82.0, 0.0),
    };
    final tx = p.x - dir * dx, ty = p.y - alza + (vuela ? sin(_t * 2.6) * 6 : 0);
    final dt = (_t - _petRivalT).clamp(0.0, .1), antes = _petRivalX;
    _petRivalT = _t;
    if ((tx - _petRivalX).abs() > 700 || (ty - _petRivalY).abs() > 700) {
      _petRivalX = tx;
      _petRivalY = ty;
    } else {
      _petRivalX += (tx - _petRivalX) * min(1, dt * 6);
      _petRivalY += (ty - _petRivalY) * min(1, dt * (vuela ? 6 : 10));
      _petRivalFase += (_petRivalX - antes).abs() * .012;
      if (dt > 0) _petRivalV += ((_petRivalX - antes) / dt - _petRivalV) * min(1, dt * 12);
    }
    _c.save();
    _c.translate(0, dy);
    final luz = m.luzEn(_petRivalX);
    if (vuela) {
      _volador(id, _petRivalX, _petRivalY, dir, d.graciaRival, luz);
    } else {
      final mira = _petRivalV.abs() > 40 ? (_petRivalV > 0 ? 1 : -1) : dir;
      _corredora(id, _petRivalX, _petRivalY, mira, agua ? _t * 1.6 : _petRivalFase, agua ? .8 : (_petRivalV.abs() / 300).clamp(0.0, 1.0), d.graciaRival, luz, agua: agua);
    }
    _c.restore();
  }

  /// Deja listas las poses del rival al cargar la misión: hechas la primera vez que aparece,
  /// cada una es un tirón en plena partida.
  void _precalentarRival(Nivel nivel) {
    final ropa = _ropaRival;
    ropa?.aseo = nivel.basurero;
    _ropaFantasma?.aseo = nivel.basurero;
    if (ropa == null) return;
    if (nivel.ruta != null) {
      for (var q = 0; q < 4; q++) {
        _malibuRival(q, ropa);
      }
      return;
    }
    if (nivel.ciudad != null) {
      _precalentarPatrullaRival(ropa);
      return;
    }
    final modo = modoDe(Mundo(nivel: nivel));
    void hacer(Modo modo, double x, {double vx = 0, double vy = 0, bool suelo = true, bool agachado = false}) => _figura(
      (x: x, y: 0, vx: vx, vy: vy, izq: false, suelo: suelo, agachado: agachado, oculto: false, modo: modo),
      ropa,
      (n, b, fn) => _rivales[n] ??= Pintor._crearSprite(b, 1, fn),
    );
    for (var q = 0; q < 8; q++) {
      hacer(modo, (q + .5) * 140 / 8, vx: 200);
    }
    if (modo != Modo.pie) return;
    hacer(modo, 0);
    hacer(modo, 0, agachado: true);
    hacer(modo, 0, suelo: false, vy: -300);
    hacer(modo, 0, suelo: false, vy: 300);
  }

  /// La imagen de una pose (a pie, en bici, nadando, en avioneta o en moto), hecha con [hacer].
  ({Image im, Rect b, double centro, double altoNombre})? _figura(Pose p, Atuendo ropa, Image Function(String, Rect, void Function(Canvas)) hacer, {String? mascota}) {
    // La que no vuela va sentada en la avioneta o en la moto.
    final sentada = mascota == null || mascotaVuela(mascota) ? null : mascota;
    // Cuadro de la carrera o del pedaleo (8 en total), según lo que ha avanzado.
    var q = (p.x.abs() / 140 % 1 * 8).floor();
    final Rect b;
    final Image im;
    var centro = 0.0, altoNombre = 168.0;
    void heroe(Canvas c, {double correr = 0, bool suelo = true, double vy = 0, double agache = 0, double fase = 0, double apunta = 0, double? pedal, void Function()? montura}) =>
        dibujarHeroe(Pincel(c, 1), fase: fase, correr: correr, suelo: suelo, vy: vy, apunta: apunta, t: 0, agache: agache, atuendo: ropa, pedal: pedal, montura: montura);
    switch (p.modo) {
      case Modo.pie:
        final pose = !p.suelo
            ? (p.vy < 0 ? 'salta' : 'cae')
            : p.agachado
            ? 'agacha'
            : p.vx.abs() > 40
            ? 'corre$q'
            : 'quieto';
        b = const Rect.fromLTRB(-90, -190, 90, 20);
        im = hacer(pose, b, (c) {
          switch (pose) {
            case 'salta' || 'cae':
              heroe(c, suelo: false, vy: pose == 'salta' ? -500 : 500);
            case 'agacha':
              heroe(c, agache: 1);
            case 'quieto':
              heroe(c);
            default:
              heroe(c, correr: 1, fase: q / 8 * 2 * pi);
          }
        });
      case Modo.bici:
        final pedal = q / 8 * 2 * pi;
        b = const Rect.fromLTRB(-120, -240, 120, 30);
        altoNombre = 205;
        im = hacer('bici$q', b, (c) {
          c.translate(0, -altoSillin);
          heroe(c, pedal: pedal, fase: pedal, montura: () => dibujarBici(Pincel(c, 1), rueda: pedal, pedal: pedal, carga: 0));
        });
      case Modo.nado:
        q = (_t * 8).floor() % 8;
        b = const Rect.fromLTRB(-150, -110, 150, 110);
        centro = -altoNado / 2;
        altoNombre = 80;
        im = hacer('nada$q', b, (c) {
          c.rotate(1.35);
          c.translate(0, 62);
          heroe(c, correr: .7, fase: q / 8 * 2 * pi, apunta: -1.35);
        });
      case Modo.avion:
        b = const Rect.fromLTRB(-160, -180, 160, 60);
        altoNombre = 140;
        im = hacer('avion${sentada ?? ''}', b, (c) => dibujarAvion(
          Pincel(c, 1),
          t: 0,
          pasajero: sentada == null
              ? null
              : () {
                  c.save();
                  c.translate(-56, sentada == 'tsunami' ? -34 : -40);
                  c.scale(.62);
                  dibujarMascota(sentada, Pincel(c, 1), t: 0);
                  c.restore();
                },
          piloto: () {
            c.save();
            c.translate(-15.7, -8.6);
            c.scale(.62);
            heroe(c, apunta: .3);
            c.restore();
          },
        ));
      case Modo.camion:
        return null; // Lo dibuja pintor_carrera.dart.
      case Modo.patrulla:
        return null; // Lo dibuja pintor_persecucion.dart.
      case Modo.vagon:
        // En el carrito de la mina (mundo 12), de pie adentro.
        q = (p.x / 60).floor() % 8;
        b = const Rect.fromLTRB(-90, -220, 90, 20);
        altoNombre = 196;
        im = hacer('vagon$q', b, (c) {
          c.translate(0, -24);
          heroe(c, apunta: .1);
          c.translate(0, 24);
          dibujarCarrito(Pincel(c, 1), rueda: q / 8 * 2 * pi);
        });
      case Modo.moto:
        b = const Rect.fromLTRB(-130, -200, 150, 30);
        altoNombre = 180;
        im = hacer('moto${sentada ?? ''}', b, (c) {
          dibujarMoto(Pincel(c, 1), t: 0);
          c.translate(3, -8);
          heroe(
            c,
            pedal: .6,
            montura: sentada == null
                ? null
                : () {
                    c.save();
                    c.translate(-60, -46);
                    c.scale(.55);
                    dibujarMascota(sentada, Pincel(c, 1), t: 0);
                    c.restore();
                  },
          );
        });
    }
    return (im: im, b: b, centro: centro, altoNombre: altoNombre);
  }
}
