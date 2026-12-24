part of 'combate.dart';

/// El Vacío: un disco de piedra flotando sobre la ciudad. Hasta dónde se llega caminando, y dónde se acaba
/// el piso (m, del centro). Entre los dos está la orilla: ahí solo se llega empujado, y se tambalea.
const radioPie = 2.96, radioVacio = 3.18;

/// Cuánto dura la caída antes de que se acabe la pelea (s): que se vea.
const durCaida = 2.3;

/// El clinch: lo más que dura agarrado, cuánto se espera para otro (y si no lo agarró), cuánta energía
/// cuesta lanzarse y cuánta por segundo empujando.
const durClinch = 10.0, entreClinch = 3.0, clinchFallado = 1.2, energiaClinch = 12.0, gastoClinch = 2.5;
/// Al que derriban: cuándo ya va a medio caer, y cuándo terminó de caer (s).
const _vaDeEspaldas = .26, _desploma = .6;
/// Cuánto se quedan agarrados si ninguno de los dos empuja (s).
const sueltaClinch = 2.0;
const _lanzaClinch = .45, _corridaClinch = 1.8, _costoClinch = 4.0;

/// A qué velocidad se lleva al otro (m/s): si los dos empujan, por la diferencia de fuerzas; si el otro no se
/// defiende, por la fuerza de uno solo. Quien agarró entra con un poco de impulso.
const _pujaClinch = 2.2, _llevaClinch = .36, _impulsoClinch = .025;

/// Con el borde a la espalda se pisa mal: cuánta fuerza pierde ahí, y cuánto de su vuelta con la palanca.
const _pisaMal = .035, _malaVuelta = .62;

/// Pelear en lo alto: quien se sale, se cae y pierde. En ese escenario no se corre: se agarra al otro.
extension CombateVacio on Combate {
  /// Hasta dónde se camina y dónde se acaba el piso: en el disco, o en la plataforma de La Fábrica.
  double get _pie => fabrica ? _pieArriba : radioPie;
  double get _fin => fabrica ? _finArriba : radioVacio;

  /// Qué tan lejos del centro del piso alto está un punto: la plataforma es cuadrada.
  double _norma(double x, double z) => fabrica ? max((x - xPlataforma).abs(), (z - zCadenas).abs()) : sqrt(x * x + z * z);
  double lejosDelCentro(Boxeador b) => _norma(b.x, b.z);

  /// Qué tan cerca está de caerse (0: por donde se camina; 1: a punto).
  double alBorde(Boxeador b) => !enLoAlto(b) || !b.enPie ? 0 : ((lejosDelCentro(b) - _pie) / (_fin - _pie)).clamp(0.0, 1.0);

  /// Quién tiene agarrado a [b] en un clinch.
  Boxeador? agarradoPor(Boxeador b) => todos.where((o) => !identical(o, b) && o.agarra && o.accion == Accion.clinch && identical(blancoDe(o), b)).firstOrNull;

  /// Con quién está [b] en el clinch, lo haya agarrado él o no.
  Boxeador? enClinchCon(Boxeador b) => b.accion == Accion.clinch && b.agarro ? blancoDe(b) : agarradoPor(b);

  bool puedeClinch(Boxeador b) => enLoAlto(b) && peleando && b.puedeActuar && !b.manco && b.golpe == null && b._esperaClinch <= 0 && b.agotado <= 0 && b.energia >= energiaClinch && !b.conCaja && !sujeto(b);

  /// Se lanza a agarrar al otro. Si ya están agarrados, el mismo botón empuja (ver [Boxeador.quiereClinch]).
  bool clinchar(Boxeador b) {
    if (!puedeClinch(b)) return false;
    b
      ..accion = Accion.clinch
      ..tAccion = 0
      ..agarro = false
      ..enCola = null
      .._flojo = 0
      ..energia = max(1, b.energia - _costoClinch);
    return true;
  }

  void _soltarClinch(Boxeador b, double espera, {double paso = 0}) {
    // Un paso atrás, si tiene piso.
    if (lejosDelCentro(b) > _pie - .4) paso = 0;
    b
      ..accion = Accion.libre
      ..tAccion = 0
      ..agarro = false
      .._esperaClinch = espera
      ..arrastreX = -sin(b.giro) * paso * _freno
      ..arrastreZ = -cos(b.giro) * paso * _freno;
  }

  /// Lo que decide quien agarra: alcanzarlo, y cuándo se acaba.
  void _clinch(Boxeador b, double dt) {
    final o = _otro(b), lejos = distanciaDe(b);
    if (!o.enPie || fase != Fase.pelea || (o.alto - b.alto).abs() > .3) return _soltarClinch(b, .4);
    if (!b.agarro) {
      // Se agarraron los dos a la vez, o el otro ganó de mano: ya están en el clinch.
      if (o.agarra && identical(blancoDe(o), b)) return _soltarClinch(b, 0);
      if (lejos > _distanciaAbrazo) {
        final v = min(_corridaClinch, (lejos - _distanciaAbrazo) / dt), x0 = b.x, z0 = b.z;
        b
          ..x += sin(b.giro) * v * dt
          ..z += cos(b.giro) * v * dt;
        _pisar(b, x0, z0);
      }
      if (lejos <= .66 && o.intocable <= 0 && enClinchCon(o) == null) {
        b
          ..agarro = true
          ..tAccion = 0
          .._flojo = 0;
        sucesos.add(Suceso('agarra', aMi: identical(o, yo), quien: o, de: b));
      } else if (b.tAccion >= _lanzaClinch) {
        _soltarClinch(b, clinchFallado);
      }
      return;
    }
    if (o.agarra && identical(blancoDe(o), b) && b.puesto > o.puesto) return _soltarClinch(b, 0);
    b._flojo = b.empuja || o.empuja ? 0 : b._flojo + dt;
    if (b.tAccion >= durClinch || b._flojo > sueltaClinch || lejos > 1.2) _soltarClinch(b, entreClinch, paso: .20);
  }

  /// Con cuánta fuerza empuja: la energía y la vida que le quedan pesan un poco. El tamaño no cuenta.
  double fuerzaClinch(Boxeador b) => b.empuja ? .62 + .23 * b.energia / 100 + .15 * (b.cabeza + b.cuerpo) / 200 : 0;

  /// Los dos agarrados: empujan, y con la palanca giran uno alrededor del otro. [b] es a quien se mueve aquí.
  void _forcejeo(Boxeador b, Boxeador o, double dt) {
    final soyQuien = b.accion == Accion.clinch && b.agarro, g = soyQuien ? b : o, p = soyQuien ? o : b;
    b.empuja = b.quiereClinch && b.energia > 1;
    if (b.empuja) b.energia = max(0, b.energia - gastoClinch * dt / b.p.aguante);
    final fg = fuerzaClinch(g), fp = fuerzaClinch(p);
    // Hacia dónde va [p]: positivo, lo llevan de espaldas.
    // Quien está más afuera que el otro, y cuánto le pesa el borde.
    double apuro(Boxeador k, Boxeador otro) => lejosDelCentro(k) <= lejosDelCentro(otro) ? 0 : ((lejosDelCentro(k) - (fabrica ? .85 : 1.8)) / (fabrica ? .35 : .7)).clamp(0.0, 1.0);
    final ag = apuro(g, p), ap = apuro(p, g);
    final v = g.empuja && p.empuja ? (_pujaClinch * (fg - fp + _impulsoClinch + _pisaMal * (ap - ag))).clamp(-.60, .60) : _llevaClinch * (fg - fp);
    var dx = p.x - g.x, dz = p.z - g.z;
    final d = max(.05, sqrt(dx * dx + dz * dz));
    dx /= d;
    dz /= d;
    double giro(Boxeador k, double apuro) => k.clinchLado * (.55 + .45 * k.energia / 100) * (1 - _malaVuelta * apuro);
    // Al que está al borde, el otro le frena parte de la vuelta girando en contra; pero no lo salva por pasarse.
    var gg = giro(g, ag), gp = giro(p, ap);
    if (gg * gp < 0) {
      if (ap > 0) gg = -gp.sign * min(gg.abs(), gp.abs() * .5);
      if (ag > 0) gp = -gg.sign * min(gp.abs(), gg.abs() * .5);
    }
    final w = 1.0 * (gg + gp) * _distanciaAbrazo / 2, s = soyQuien ? 1.0 : -1.0;
    // Quien agarró no se despega del otro.
    final pega = soyQuien ? ((d - _distanciaAbrazo) * 6).clamp(-1.5, 1.5) : 0.0;
    b
      ..vx = dx * (v + pega) + dz * w * s
      ..vz = dz * (v + pega) - dx * w * s
      ..x += b.vx * dt
      ..z += b.vz * dt;
  }

  /// Caminando nadie se cae: los pasos llegan hasta la orilla. [x0], [z0]: donde estaba.
  void _pisar(Boxeador b, double x0, double z0) {
    _pisarHasta(b, max(_pie, _norma(x0, z0)));
  }

  void _pisarHasta(Boxeador b, double tope) {
    final l = lejosDelCentro(b);
    if (l <= tope) return;
    if (fabrica) {
      b
        ..x = b.x.clamp(xPlataforma - tope, xPlataforma + tope)
        ..z = b.z.clamp(zCadenas - tope, zCadenas + tope);
      return;
    }
    b
      ..x *= tope / l
      ..z *= tope / l;
  }

  /// Un paso en lo alto: camina, lo arrastran los golpes, y si quedó en la orilla vuelve a entrar poco a poco.
  void _enLoAlto(Boxeador b, double dt) {
    final x0 = b.x, z0 = b.z, o = enClinchCon(b);
    if (o != null) {
      _forcejeo(b, o, dt);
    } else {
      b
        ..empuja = false
        ..x += b.vx * dt
        ..z += b.vz * dt;
      _pisar(b, x0, z0);
    }
    b
      ..x += b.arrastreX * dt
      ..z += b.arrastreZ * dt
      ..arrastreX = b.arrastreX * exp(-_freno * dt)
      ..arrastreZ = b.arrastreZ * exp(-_freno * dt);
    if (fabrica && !b.enPie && b.tAccion > _vaDeEspaldas && !_sinPiso(b)) {
      // Cayó de espaldas, pero en la plataforma: se acomoda para que no le quede medio cuerpo afuera.
      final k = b.p.estatura * .75, x = b.x - sin(b.giro) * k - xPlataforma, z = b.z - cos(b.giro) * k - zCadenas, t = _finArriba;
      b
        ..x += (x.clamp(-t, t) - x).clamp(-dt * 1.5, dt * 1.5)
        ..z += (z.clamp(-t, t) - z).clamp(-dt * 1.5, dt * 1.5);
    }
    final l = lejosDelCentro(b);
    if (fase != Fase.pelea) return _pisarHasta(b, _pie);
    if (l > _fin || (!b.enPie && b.tAccion > _vaDeEspaldas && _sinPiso(b))) return caerAlVacio(b);
    if (l > _pie && o == null && b.enPie && b.arrastreX.abs() + b.arrastreZ.abs() < .5) {
      // Solo, apenas se endereza: para salvarse tiene que caminar hacia adentro.
      _pisarHasta(b, max(_pie, l - .06 * dt));
    }
  }

  /// Tendido con el cuerpo afuera: los pies pisan, pero cae de espaldas y de la cadera para arriba ya no hay piso.
  bool _sinPiso(Boxeador b) {
    // En la plataforma, que es pequeña, se le perdona un poco más.
    final k = b.p.estatura * (fabrica ? .34 : .52);
    return _norma(b.x - sin(b.giro) * k, b.z - cos(b.giro) * k) > _fin;
  }

  /// Noqueado, pero todavía desplomándose: hasta que toca la lona (o el vacío) no se acaba la pelea.
  bool porCaer(Boxeador b) => vacio && b.accion == Accion.ko && b.alto >= 0 && b.tAccion < _desploma;

  /// Se acabó el piso: se va, y con él la pelea. Ni Resurrección lo salva.
  void caerAlVacio(Boxeador b) {
    if (b.accion == Accion.vacio || (b.accion == Accion.ko && !porCaer(b))) return;
    if (b.lleva?.arma != Arma.cadenas) _soltar(b);
    var ax = b.x, az = b.z;
    if (fabrica) {
      // Derecho hacia afuera por el lado por donde se salió.
      ax -= xPlataforma;
      az -= zCadenas;
      ax.abs() > az.abs() ? az = 0 : ax = 0;
      b
        ..alto = pisoAlto
        ..muerte = 'Cayó del segundo piso';
    }
    final l = max(.01, sqrt(ax * ax + az * az));
    b
      ..accion = Accion.vacio
      ..tAccion = 0
      ..golpe = null
      ..enCola = null
      ..agarro = false
      ..empuja = false
      ..corriendo = false
      ..resucita = false
      .._pide = -1
      ..mareo = 0
      ..vx = 0
      ..vz = 0
      .._bajando = 0
      // Hacia afuera: que no roce el borde.
      ..arrastreX = ax / l * 1.1
      ..arrastreZ = az / l * 1.1;
    sucesos.add(Suceso('vacio', aMi: identical(b, yo), quien: b));
  }

  /// Cayendo: en todos los teléfonos igual. Al rato ya no se levanta nadie.
  void _cayendo(Boxeador b, double dt) {
    if (fabrica) {
      if (b.alto > 0) {
        final antes = b.alto;
        b._bajando += 9.8 * dt;
        b
          ..alto = max(0, b.alto - b._bajando * dt)
          ..x += b.arrastreX * dt
          ..z += b.arrastreZ * dt;
        if (antes > agua && b.alto <= agua) sucesos.add(Suceso('chapuzon', aMi: identical(b, yo), quien: b));
      }
      if (b.tAccion >= durCaida * .75 && _manda(b)) {
        b
          ..accion = Accion.ko
          ..conteo = 10;
      }
      return;
    }
    if (b.alto > -90) {
      b._bajando += 9.8 * dt;
      b.alto -= b._bajando * dt;
      if (b.alto > -14 && _manda(b)) {
        b
          ..x += b.arrastreX * dt
          ..z += b.arrastreZ * dt;
      }
    }
    if (b.accion == Accion.vacio && b.tAccion >= durCaida && _manda(b)) {
      b
        ..accion = Accion.ko
        ..conteo = 10;
    }
  }

  /// En lo alto todos los golpes empujan, también los puños. Tapados, mucho menos. En metros.
  static double _empujon(Golpe g, bool lanzado) => switch (g) {
    _ when lanzado => .26,
    Golpe.jab => .05,
    Golpe.recto || Golpe.ganchoIzq || Golpe.ganchoDer => .10,
    Golpe.upper || Golpe.overhead => .15,
    Golpe.frontal => .27,
    Golpe.circular => .18,
    Golpe.salto => .30,
    Golpe.voladoDer || Golpe.voladoIzq || Golpe.letalDer || Golpe.letalIzq => .40,
    Golpe.corte || Golpe.batazo => .17,
    Golpe.tajo || Golpe.mazazo => .24,
    Golpe.lanza => .26,
  };

  /// [d] recibe un golpe de [a]: lo saca de su sitio, y si estaba agarrado, lo suelta.
  void _empujar(Boxeador a, Boxeador d, Golpe g, Resultado r, bool lanzado) {
    final e = _empujon(g, lanzado) * (r == Resultado.limpio ? 1 : .35) * _freno;
    if (r == Resultado.limpio && d.accion == Accion.clinch) _soltarClinch(d, clinchFallado);
    d
      ..arrastreX = sin(a.giro) * e
      ..arrastreZ = cos(a.giro) * e;
  }
}
