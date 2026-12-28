/// De la carrera al dibujo: la cámara, los autos, el polvo y qué trozos de pista hacen falta.
library;

import 'dart:math';

import 'fisica.dart';
import 'mallas.dart';
import 'motor.dart';
import 'mundo.dart';
import 'pista.dart';
import 'reglas.dart';

class _Particula {
  double x = 0, y = 0, z = 0, vx = 0, vy = 0, vz = 0, tam = 0, crece = 0, vida = 0, total = 1, r = 0, g = 0, b = 0, a = 0, clase = 0, giro = 0, cae = 0;
}

class _Suelta {
  _Suelta(this.cosa, this.x, this.y, this.z, this.vx, this.vy, this.vz, this.giro);
  final Cosa cosa;
  double x, y, z, vx, vy, vz, giro, cabeceo = 0, vida = 2.2;
}

/// Lo del auto que se ve en este cuadro, entre dos pasos de la física.
class _Vista {
  double x = 0, y = 0, z = 0, rumbo = 0;
}

class Escena {
  Escena(this.pista, this.motor, this.autos, this.colores, {this.yo = 0}) : mundo = Mundo(pista);
  final Pista pista;
  final Mundo mundo;
  final Motor motor;
  final List<Auto> autos;
  final List<int> colores;
  final int yo;
  final cuadro = Cuadro();

  /// De 0 (la más liviana) a 2.
  int calidad = 2;
  double hora = 0;
  final _puestos = List.filled(trozosALaVez, -1);
  final _rayos = <int, List<P3>>{};
  final _polvo = List.generate(maxParticulas - 80, (_) => _Particula());
  int _turno = 0;
  final _sueltas = <_Suelta>[];
  final _azar = Random(3);
  late final _antes = [for (final _ in autos) _Vista()], _vista = [for (final _ in autos) _Vista()];
  double _giroCam = 0, _rapCam = 0, _tiembla = 0, _altoCam = 0, _moja = 0, _abre = 0, _bajada = 0;
  bool _nueva = true;

  double get distancia => const [260.0, 340.0, 430.0][calidad];

  /// Arma los trozos que faltan cerca de [s]: hasta [cuantos] por cuadro, el más cercano primero.
  void prepararPista(double s, {int cuantos = 1}) {
    const m = pasosTrozo * paso;
    final aqui = s ~/ m, desde = max(0, aqui - 1), hasta = min(pista.trozos - 1, aqui + (distancia / m).ceil() + 1);
    for (var t = desde; t <= hasta && cuantos > 0; t++) {
      if (_puestos.contains(t)) continue;
      // El lugar del que ya pasó (o de uno que quedó lejos).
      var k = _puestos.indexWhere((x) => x < 0);
      if (k < 0) k = _puestos.indexWhere((x) => x < desde || x > hasta);
      if (k < 0) return;
      _rayos.remove(_puestos[k]);
      final z = mundo.armar(t, k);
      _puestos[k] = t;
      _rayos[t] = z.rayos;
      motor.poner(z.mensaje);
      cuantos--;
    }
  }

  void olvidar() {
    _puestos.fillRange(0, _puestos.length, -1);
    _rayos.clear();
    motor.poner(mensajeOlvidar);
    _nueva = true;
  }

  /// Antes de cada paso de la física: de dónde venía cada auto.
  void recordar() {
    for (final (i, a) in autos.indexed) {
      _antes[i]
        ..x = a.x
        ..y = a.y
        ..z = a.z
        ..rumbo = a.rumbo;
    }
  }

  _Particula _otra() => _polvo[_turno = (_turno + 1) % _polvo.length];

  void sopla(double x, double y, double z, double vx, double vy, double vz, double tam, double crece, double vida, int color, double a, {double clase = 0, double cae = 0}) {
    _otra()
      ..x = x
      ..y = y
      ..z = z
      ..vx = vx
      ..vy = vy
      ..vz = vz
      ..tam = tam
      ..crece = crece
      ..vida = vida
      ..total = vida
      ..r = (color >> 16 & 255) / 255
      ..g = (color >> 8 & 255) / 255
      ..b = (color & 255) / 255
      ..a = a
      ..clase = clase
      ..cae = cae
      ..giro = _azar.nextDouble() * 6.28;
  }

  double _r(double k) => (_azar.nextDouble() - .5) * 2 * k;

  /// Lo que pasó con un auto en este paso: chispas, agua, vidrios y el temblor de la cámara.
  void suceso(Auto a, Suceso que, double fuerza) {
    final mio = a.id == yo, n = calidad + 1;
    void lanza(int cuantas, int color, double tam, double vel, double clase, {double cae = 9, double vida = .7, double alto = .5, double adelante = 0}) {
      for (var k = 0; k < cuantas; k++) {
        sopla(a.x + sin(a.rumbo) * adelante + _r(.8), a.y + alto + _r(.3), a.z - cos(a.rumbo) * adelante + _r(.8), a.vx * .55 + _r(vel), _azar.nextDouble() * vel, a.vz * .55 + _r(vel), tam * (.6 + _azar.nextDouble() * .8), 0, vida * (.6 + _azar.nextDouble() * .7), color, 1, clase: clase, cae: cae);
      }
    }

    switch (que) {
      case Suceso.golpe:
        lanza(min(16, 2 + fuerza.round()) * n ~/ 3, 0xffc060, .10, 6, 2);
        if (fuerza > 6) lanza(5 * n, 0x2a2a2c, .05, 5, 1);
        if (fuerza > 8) {
          for (var k = 0; k < 3 * n; k++) {
            sopla(a.x + _r(1), a.y + .5, a.z + _r(1), a.vx * .4 + _r(2), 1, a.vz * .4 + _r(2), .5, 2.4, .9, 0x9c8a74, .5);
          }
        }
        if (mio) _tiembla = max(_tiembla, min(1, fuerza / 16));
      case Suceso.roce:
        if (a.rapidez > 9) lanza(1, 0xffc060, .08, 3, 2, vida: .3);
      case Suceso.vidrio:
        lanza(9 * n, 0xcfe4ea, .035, 4, 1, alto: 1.0, adelante: 1);
      case Suceso.agua || Suceso.lodo:
        final agua = que == Suceso.agua;
        for (var k = 0; k < 12 * n; k++) {
          final l = k.isEven ? 1.0 : -1.0, v = fuerza * .13;
          sopla(a.x + cos(a.rumbo) * l + _r(.3), a.y + .2, a.z + sin(a.rumbo) * l + _r(.3), a.vx * .6 + cos(a.rumbo) * l * (1 + _azar.nextDouble() * v), 1.5 + _azar.nextDouble() * v, a.vz * .6 + sin(a.rumbo) * l * (1 + _azar.nextDouble() * v), agua ? .30 : .07, agua ? 1.6 : 0, .8, agua ? 0xdfeaec : 0x3a2817, agua ? .45 : 1, clase: agua ? 0 : 1, cae: agua ? 6 : 10);
        }
        if (mio) {
          _tiembla = max(_tiembla, .16);
          _moja = 1;
        }
      case Suceso.cae:
        for (var k = 0; k < 6 * n; k++) {
          sopla(a.x + _r(1), a.y + .1, a.z + _r(1.6), a.vx * .5 + _r(3), .6, a.vz * .5 + _r(3), .5, 2.2, .8, _colorPolvo(a), .45);
        }
        if (mio) _tiembla = max(_tiembla, min(.45, fuerza / 14));
      case Suceso.turbo:
        if (mio) _tiembla = max(_tiembla, .34);
      case Suceso.suelto || Suceso.repuesto:
        break;
    }
  }

  static int _colorPolvo(Auto a) => a.sup == Superficie.asfalto ? 0xb9b9bb : switch (Bioma.values[a.pista.bioma[a.pista.muestra(a.s)]]) { Bioma.desierto || Bioma.playa => 0xd9ad72, Bioma.montana => 0xaaa093, Bioma.nieve => 0xe9eff7, _ => 0x9a7a5a };

  final _debe = [0.0, 0.0, 0.0, 0.0];

  void _polvareda(Auto a, _Vista v, double dt) {
    final rap = a.rapidez;
    if (a.enAire || rap < 5) return;
    final mojado = pista.en(pista.lluvia, a.s), agua = a.sup == Superficie.vado || a.sup == Superficie.charco;
    final seco = a.sup == Superficie.asfalto ? (a.derrape > .35 ? a.derrape : 0) : (.35 + a.derrape * 1.1 + (a.frenando ? .3 : 0)) * (1 - mojado * .75);
    _debe[a.id] += dt * (agua ? 34 : 24 * seco * min(1, rap / 22)) * (calidad + 1) / 3 * (a.id == yo ? 1 : .8);
    while (_debe[a.id] > 1) {
      _debe[a.id]--;
      final l = _azar.nextBool() ? .78 : -.78, bx = v.x - sin(v.rumbo) * 1.4 + cos(v.rumbo) * l, bz = v.z + cos(v.rumbo) * 1.4 + sin(v.rumbo) * l;
      if (agua) {
        sopla(bx, v.y + .15, bz, a.vx * .55 + _r(2), 1.2 + _azar.nextDouble() * rap * .10, a.vz * .55 + _r(2), .25, 1.7, .6, 0xdfeaec, .34, cae: 5);
      } else {
        sopla(bx, v.y + .18, bz, a.vx * .30 + _r(.8), .5 + _azar.nextDouble() * .9, a.vz * .30 + _r(.8), .35, 1.9 + a.derrape, .9 + _azar.nextDouble() * .7, _colorPolvo(a), (.20 + .18 * min(1, seco)).toDouble());
        if (a.sup != Superficie.asfalto && a.sup != Superficie.nieve && _azar.nextDouble() < .35) sopla(bx, v.y + .1, bz, a.vx * .25 + _r(2.4), 1.5 + _azar.nextDouble() * 2.4, a.vz * .25 + _r(2.4), .035 + _azar.nextDouble() * .04, 0, .7, mojado > .4 ? 0x3a2a1c : 0x6d543c, 1, clase: 1, cae: 9);
      }
    }
    // Con el frente destruido sale humo del capó.
    if (a.dano[0] >= 3 && _azar.nextDouble() < dt * 16) sopla(v.x + sin(v.rumbo) * 1.3 + _r(.3), v.y + .95, v.z - cos(v.rumbo) * 1.3 + _r(.3), a.vx * .72, 1.3, a.vz * .72, .22, 1.1, .9, 0x8c8c90, .32);
  }

  final _llama = [0.0, 0.0, 0.0, 0.0];

  /// El turbo: las bolas de fuego y las chispas que van dejando los dos escapes (el chorro se pone en [pintar]).
  void _fuego(Auto a, _Vista v, double dt) {
    if (a.turbo <= 0) return;
    final sr = sin(v.rumbo), cr = cos(v.rumbo);
    _llama[a.id] += dt * (a.id == yo ? 120 : 55) * (calidad + 2) / 4;
    while (_llama[a.id] >= 1) {
      _llama[a.id]--;
      final l = _azar.nextBool() ? -.44 : .44, x = v.x - sr * 2.4 + cr * l, z = v.z + cr * 2.4 + sr * l;
      final color = const [0xffc23a, 0xff7a14, 0xff3c08, 0x4a90ff][_azar.nextInt(4)];
      sopla(x, v.y + .31, z, a.vx * .93 + _r(.8), .3 + _r(.8), a.vz * .93 + _r(.8), .24 + _azar.nextDouble() * .24, -.8, .12 + _azar.nextDouble() * .18, color, .85, clase: 4);
      if (_azar.nextDouble() < .22) sopla(x, v.y + .3, z, a.vx * .82 + _r(2.6), 1 + _azar.nextDouble() * 1.8, a.vz * .82 + _r(2.6), .09, 0, .4, 0xffc060, 1, clase: 2, cae: 7);
    }
  }

  /// Un cuadro. [entre]: qué parte del próximo paso de la física ya pasó; [dt]: desde el cuadro anterior.
  void pintar(double entre, double dt, {bool desdeAdelante = false, double giroVista = 0}) {
    hora += dt;
    final c = cuadro..vaciar();
    for (final (i, a) in autos.indexed) {
      final p = _antes[i], v = _vista[i];
      final salto = (a.x - p.x).abs() + (a.z - p.z).abs() > 6, f = salto ? 1.0 : entre;
      v
        ..x = p.x + (a.x - p.x) * f
        ..y = p.y + (a.y - p.y) * f
        ..z = p.z + (a.z - p.z) * f
        ..rumbo = p.rumbo + (a.rumbo - p.rumbo) * f;
      _polvareda(a, v, dt);
      _fuego(a, v, dt);
      while (a.salenVolando.isNotEmpty) {
        final (o, vx, vz) = a.salenVolando.removeLast();
        _sueltas.add(_Suelta(o.tipo == TipoObstaculo.cono ? Cosa.cono : Cosa.llantas, o.x, o.y, o.z, vx * .9 + _r(3), 4 + _azar.nextDouble() * 3, vz * .9 + _r(3), o.giro));
      }
    }
    final yoA = autos[yo], v = _vista[yo], rap = min(1.12, yoA.rapidez / velocidadMaxima);
    if (_nueva) {
      _giroCam = v.rumbo;
      _altoCam = v.y;
      _rapCam = rap;
      _bajada = 0;
      _nueva = false;
    }
    // --- La cámara: baja, detrás, y se queda un poco atrás en las curvas. ---
    // Mira más hacia donde va que hacia donde apunta: así el derrape se ve.
    final desliza = yoA.rapidez > 6 ? atan2(yoA.deLado, max(3, yoA.haciaAdelante)).clamp(-.7, .7) * .65 : 0.0;
    var g = (v.rumbo + desliza - _giroCam + pi) % (2 * pi) - pi;
    _giroCam += g * min(1, dt * 5.6);
    _rapCam += (rap - _rapCam) * min(1, dt * 3);
    _altoCam += (v.y - _altoCam) * min(1, dt * 14);
    _tiembla = max(0, _tiembla - dt * 2.4);
    // En bajada el suelo de atrás queda más alto que el auto: la cámara sube con él, para que el auto no tape el camino.
    final baja = desdeAdelante ? 0.0 : ((pista.altura(yoA.s, yoA.d) - pista.altura(yoA.s + 14, yoA.d)) / 14).clamp(0.0, .4);
    _bajada += (baja - _bajada) * min(1, dt * 4);
    _abre += ((yoA.turbo > 0 ? 1 : 0) - _abre) * min(1, dt * 3);
    final tr = _tiembla * _tiembla * .5 + rap * rap * (yoA.sup == Superficie.asfalto ? .004 : .012) * (yoA.enAire ? 0 : 1);
    // Con la velocidad el campo de visión se abre y la cámara se acerca: el auto no se achica y el suelo pasa más
    // rápido. Con el turbo se queda un pelo atrás, como si el auto saliera disparado.
    final gc = _giroCam + giroVista + (desdeAdelante ? pi : 0), atras = 5.6 - _rapCam * .9 + _abre * .25;
    var cx = v.x - sin(gc) * atras + _r(tr), cz = v.z + cos(gc) * atras + _r(tr);
    // Que no se meta en la pared ni bajo el suelo.
    final (cs, cd) = pista.ubicar(cx, cz, yoA.s);
    final dd = cd.clamp(.5 - pista.en(pista.bordeI, cs), pista.en(pista.bordeD, cs) - .5);
    if (dd != cd) {
      final r = pista.en(pista.rumbo, cs);
      cx += cos(r) * (dd - cd);
      cz += sin(r) * (dd - cd);
    }
    final cy = max(_altoCam + 2.15 - _rapCam * .12 + _bajada * 7.5, pista.altura(cs, dd) + 1.25) + _r(tr);
    final f = c.f, am = Ambiente.en(pista, yoA.s), ll = pista.en(pista.lluvia, yoA.s).clamp(0.0, 1.0);
    final cab = [cx, cy, cz, v.x + sin(gc) * 6, _altoCam + 1.02 - _bajada * 5, v.z - cos(gc) * 6, (52 + 27 * _rapCam + 8 * _abre) * pi / 180, -yoA.volante * .022 * _rapCam, hora % 600];
    f.setAll(0, cab);
    final sol = Taller.unidad((.62, pista.bioma[pista.muestra(yoA.s)] == Bioma.desierto.index ? .42 : .50, -.60));
    f
      ..[9] = sol.$1
      ..[10] = sol.$2
      ..[11] = sol.$3;
    for (var k = 0; k < 12; k++) {
      f[12 + k] = am[k];
    }
    f[24] = am[12];
    f[25] = am[13];
    f[26] = am[14];
    f[27] = am[15];
    f[28] = ll;
    f[29] = rap;
    // Bajo techo ni llueve ni nieva.
    final techo = pista.en(pista.techo, cs);
    var nieva = 0.0;
    for (var k = -4; k <= 4; k++) {
      if (pista.bioma[pista.muestra(yoA.s + k * 18)] == Bioma.nieve.index) nieva += 1 / 9;
    }
    _moja = max(0, _moja - dt * .35);
    f[30] = nieva * (1 - techo);
    f[36] = pista.en(pista.niebla, yoA.s).clamp(0.0, 1.0);
    f[37] = ll * (1 - techo);
    // Las gotas de la pantalla (menos con nieve), y cuánto se nota el turbo.
    f[40] = _abre;
    f[38] += (max(max(f[37], nieva * .3), _moja * .7) - f[38]) * min(1, dt * 1.5);
    f[31] = autos.length.toDouble();
    f[34] = yo.toDouble();
    f[39] = pista.etapa.noche ? 1 : 0;
    f[35] = distancia;

    for (final (i, a) in autos.indexed) {
      final v = _vista[i], sr = sin(v.rumbo), cr = cos(v.rumbo);
      // El suelo de adelante, de atrás y de los lados inclina el auto.
      final q = pista.muestra(a.s), av = pista.altura(a.s + 1.6, a.d) - pista.altura(max(0, a.s - 1.6), a.d), al = -pista.peralte[q];
      final giroRel = v.rumbo - pista.rumbo[q], cab = (a.enAire ? atan2(a.vy, max(8, a.rapidez)) * .5 : av / 3.2 * cos(giroRel)) + a.cabeceo, lad = (a.enAire ? 0 : al * cos(giroRel)) + a.ladeo * -1;
      final fr = Taller.unidad((sr, cab, -cr)), de0 = (cr, lad, sr);
      final up = Taller.unidad(Taller.cruz(de0, fr)), de = Taller.cruz(fr, up);
      final alto = v.y + a.sube, col = colores[i], bajo = pista.techo[q], osc = bajo > 0 ? -bajo : (pista.bioma[q] == Bioma.bosque.index ? .72 : 1.0);
      final claro = col == Color4.amarillo.valor || col == Color4.verde.valor, especial = col == Color4.blanco.valor;
      c.auto(i, [
        de.$1, de.$2, de.$3, up.$1, up.$2, up.$3, -fr.$1, -fr.$2, -fr.$3, v.x, alto, v.z, //
        (col >> 16 & 255) / 255, (col >> 8 & 255) / 255, (col & 255) / 255, a.volante * .42 * (1 - rap * .55), a.ruedas, a.frenando ? 1 : 0,
        a.dano[0].toDouble(), a.dano[1].toDouble(), a.dano[2].toDouble(), a.dano[3].toDouble(), a.sube.clamp(-.08, .08), i.toDouble(), a.suciedad, osc, a.enAire ? 0 : 1, pista.etapa.noche || ll > .3 || bajo > 0 || f[36] > .2 || pista.bioma[q] == Bioma.montana.index || pista.bioma[q] == Bioma.nieve.index ? 1 : .35, //
        // Sin franja (-1): así sabe el dibujante que es la edición especial.
        a.enAire ? pista.altura(a.s, a.d) : v.y, especial ? -1 : (claro ? .92 : .98), claro ? .92 : .74, claro ? .90 : .04,
      ]);
    }

    // --- Obstáculos de la pista y lo que salió volando. ---
    final t = yoA.s ~/ (pasosTrozo * paso);
    for (final s in _sueltas) {
      s
        ..vy -= 14 * dt
        ..x += s.vx * dt
        ..y += s.vy * dt
        ..z += s.vz * dt
        ..giro += 7 * dt
        ..cabeceo += dt * 3
        ..vida -= dt;
      c.suelta(s.cosa, s.x, s.y, s.z, s.giro, 1, sin(s.cabeceo * 3), 1);
    }
    _sueltas.removeWhere((s) => s.vida < 0 || _sueltas.length > 8);
    for (var k = max(0, t - 1); k <= t + 6; k++) {
      for (final o in pista.obstaculos(k)) {
        if (yoA.tumbados.contains(o.id)) continue;
        c.suelta(switch (o.tipo) { TipoObstaculo.roca => Cosa.roca, TipoObstaculo.tronco => Cosa.tronco, TipoObstaculo.cono => Cosa.cono, _ => Cosa.llantas }, o.x, o.y - .05, o.z, o.giro, o.escala, 0, switch (Bioma.values[pista.bioma[pista.muestra(k * 48.0)]]) { Bioma.desierto => 1.35, Bioma.nieve => Mundo.nevado + 1, _ => 1 });
      }
    }

    // --- Partículas y rayos de luz. ---
    final os = 1 - .72 * techo;
    for (final q in _polvo) {
      if (q.vida <= 0) continue;
      q.vida -= dt;
      final fr = max(0.0, 1 - dt * (q.clase == 0 ? 1.6 : .3));
      q
        ..vx *= fr
        ..vz *= fr
        ..vy -= q.cae * dt
        ..x += q.vx * dt
        ..y += q.vy * dt
        ..z += q.vz * dt
        ..tam += q.crece * dt;
      final k = (q.vida / q.total).clamp(0.0, 1.0);
      final o = q.clase < 2 ? os : 1.0;
      c.particula(q.x, q.y, q.z, max(.01, q.tam), q.r * o, q.g * o, q.b * o, q.a * (q.clase == 0 ? min(1, (1 - k) * 8) * k : min(1, k * 3)), q.clase, q.giro);
    }
    if (pista.etapa.noche) {
      // De noche se ven brillar las luces de todos.
      for (final (i, a) in autos.indexed) {
        final v = _vista[i], sr = sin(v.rumbo), cr = cos(v.rumbo), y = v.y + .66;
        for (final l in const [-.62, .62]) {
          if (a.dano[0] < 2 || (a.dano[0] < 3 && l < 0)) c.particula(v.x + sr * 2.2 + cr * l, y, v.z - cr * 2.2 + sr * l, .55, 1, .93, .78, .75, 4, 0);
          if (a.dano[1] < 2 || (a.dano[1] < 3 && l < 0)) c.particula(v.x - sr * 2.2 + cr * l, y + .1, v.z + cr * 2.2 + sr * l, a.frenando ? .48 : .30, 1, .05, .03, a.frenando ? .8 : .45, 4, 0);
        }
      }
    }
    // El resplandor de las luces: al frenar y con el turbo.
    for (final (i, a) in autos.indexed) {
      if (!a.frenando && a.turbo <= 0) continue;
      final v = _vista[i], sr = sin(v.rumbo), cr = cos(v.rumbo);
      if (a.frenando && !pista.etapa.noche) {
        for (final l in const [-.62, .62]) {
          if (a.dano[1] < 2 || (a.dano[1] < 3 && l < 0)) c.particula(v.x - sr * 2.2 + cr * l, v.y + .76, v.z + cr * 2.2 + sr * l, .46, 1, .07, .04, .55, 4, 0);
        }
      }
      if (a.turbo <= 0) continue;
      // La llamarada de cada escape, su brillo, y el resplandor que envuelve la cola.
      final k = min(1.0, a.turbo * 2), late = .82 + _azar.nextDouble() * .36;
      for (final l in const [-.44, .44]) {
        final x = v.x - sr * 2.17 + cr * l, z = v.z + cr * 2.17 + sr * l;
        c.particula(x, v.y + .31, z, 1.65 * k * late, 1, 1, 1, .95, 5, v.rumbo);
        c.particula(x, v.y + .31, z, .48 * late, 1, .58, .14, .85 * k, 4, 0);
      }
      c.particula(v.x - sr * 2.5, v.y + .62, v.z + cr * 2.5, 1.35 * late, 1, .40, .07, .30 * k, 4, 0);
    }
    final luz = am[16] * (1 - ll) * (pista.etapa.noche ? 0 : 1);
    if (luz > .05 && calidad > 0) {
      for (var k = t; k <= t + 4; k++) {
        for (final (x, y, z) in _rayos[k] ?? const <P3>[]) {
          c.particula(x, y, z, 1.9, 1, 1, 1, .075 * luz, 3, 0);
        }
      }
    }
    c.cerrar();
    motor.cuadro(c);
  }
}
