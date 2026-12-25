part of 'combate.dart';

/// La jaula, de ocho lados iguales (m, del centro a cada lado): hasta dónde se camina, por dónde va el cuerpo
/// de quien trepa y dónde está la malla.
const ladoJaula = 2.95, _cuelga = 2.94, mallaJaula = 3.28;

/// Lo alto de la malla, y hasta dónde suben los pies: ahí las manos ya van por el tubo de arriba.
const altoMalla = 3.5, topeMalla = 1.70;

/// Guindado se cansa: cuánta energía gasta por segundo quieto (moviéndose, [_apura] veces más) y cuánta hace
/// falta para subirse. Con todo el aire aguanta unos 33 segundos quieto y 25 moviéndose; con la mitad, la mitad.
const gastoMalla = 3.0, _apura = 1.3, energiaTrepar = 20.0;

/// Lo que duele caerse: sin fuerzas, desde donde esté; y si lo tumban de un golpe (además del golpe).
const danoCaida = 15.0, danoTumbado = 5.0;

/// Hasta qué altura de los pies alcanzan a quien está guindado los puños, las patadas y las armas. Lo que se
/// lanza llega siempre.
const altoPunos = .60, altoPatadas = .90;

/// A qué velocidad sube y se mueve de lado (m/s).
const _sube = 1.15, _deLado = 1.05;

/// Trepar la malla de la jaula para escapar. Solo en ese escenario.
extension CombateMalla on Combate {
  /// El punto más cercano a ([x], [z]) donde se puede estar, [margen] m antes del borde.
  (double, double) adentro(double x, double z, [double margen = 0]) {
    if (casa) return (x.clamp(cxCalle0, cxCalle1), z.clamp(czCalle0, czFin));
    if (fabrica && margen < 0) return (x.clamp(-4.2, 7.5), z.clamp(-2.8, 5.5));
    if (fabrica && x > 2.7) {
      final l = medioPlataforma - margen;
      return (x.clamp(xPlataforma - l, xPlataforma + l), z.clamp(zCadenas - l, zCadenas + l));
    }
    if (vacio) {
      // Al de otro teléfono ([margen] negativo) se le cree aunque ya vaya por fuera.
      final r = margen < 0 ? radioVacio + 3.5 : radioPie - margen, d = sqrt(x * x + z * z);
      return d <= r ? (x, z) : (x * r / d, z * r / d);
    }
    final l = (jaula ? ladoJaula : medioRing) - margen;
    var a = x.clamp(-l, l).toDouble(), b = z.clamp(-l, l).toDouble();
    final sobra = a.abs() + b.abs() - l * sqrt2;
    if (jaula && sobra > 0) {
      a -= a.sign * sobra / 2;
      b -= b.sign * sobra / 2;
    }
    return (a, b);
  }

  void _dentro(Boxeador b) {
    if (casa) return _dentroCasa(b);
    if (vacio) return _pisar(b, 0, radioVacio - .03);
    if (fabrica) return _dentroFabrica(b);
    final (x, z) = adentro(b.x, b.z);
    b
      ..x = x
      ..z = z;
  }

  /// Hacia dónde queda el lado de la malla que le toca a ([x], [z]).
  double paredDe(double x, double z) => (atan2(x, z) / (pi / 4)).roundToDouble() * pi / 4;

  /// Qué tan lejos del centro está, contando hacia ese lado.
  double _haciaLaMalla(double x, double z) {
    final a = paredDe(x, z);
    return x * sin(a) + z * cos(a);
  }

  /// Pegado a la malla, con las manos vacías y sin nada que agarrar cerca.
  bool puedeTrepar(Boxeador b) =>
      jaula && peleando && b.puedeActuar && !b.manco && b.golpe == null && b.lleva == null && !b.pidiendo && b.agotado <= 0 && b.energia >= energiaTrepar && b.alto <= 0 && !sujeto(b) && _haciaLaMalla(b.x, b.z) > ladoJaula - .25 && alcanzable(b) == null;

  bool trepar(Boxeador b) {
    if (!puedeTrepar(b)) return false;
    b
      ..accion = Accion.trepado
      ..tAccion = 0
      ..enCola = null
      ..corriendo = false
      ..trepaX = 0
      ..trepaY = 0
      ..arrastreX = 0
      ..arrastreZ = 0;
    sucesos.add(Suceso('trepa', aMi: identical(b, yo), quien: b));
    return true;
  }

  void _porLaMalla(Boxeador b, double dt) {
    final a = paredDe(b.x, b.z), x0 = b.x, z0 = b.z;
    // Arranca de un impulso, y después sube con la palanca.
    final y = b.tAccion < .45 ? 1.0 : b.trepaY, lado = b.trepaX * _deLado * dt;
    b.alto = (b.alto + y * _sube * dt).clamp(0.0, topeMalla);
    var x = b.x + cos(a) * lado, z = b.z - sin(a) * lado;
    // Pegado a la malla: en las esquinas pasa solo al lado siguiente.
    final k = _cuelga / max(.5, _haciaLaMalla(x, z));
    final cerca = min(1.0, dt * 12);
    x += (x * k - x) * cerca;
    z += (z * k - z) * cerca;
    b
      ..x = x
      ..z = z
      ..vx = (x - x0) / dt
      ..vz = (z - z0) / dt;
    if (!peleando) return;
    final mueve = b.trepaX.abs() > .2 || (b.trepaY > .2 && b.alto < topeMalla) || b.trepaY < -.2;
    b.energia = max(0, b.energia - gastoMalla * (mueve ? _apura : 1) * dt / b.p.aguante);
    if (b.energia <= 0) {
      caerDeMalla(b, danoCaida);
    } else if (b.alto <= 0 && b.trepaY < -.2 && b.tAccion > .5) {
      soltarse(b);
    }
  }

  /// Se suelta él mismo y cae parado: no le pasa nada.
  bool soltarse(Boxeador b) {
    if (!b.trepado) return false;
    final a = paredDe(b.x, b.z);
    b
      ..accion = Accion.libre
      ..tAccion = 0
      ..vx = 0
      ..vz = 0
      ..arrastreX = -sin(a) * .25 * _freno
      ..arrastreZ = -cos(a) * .25 * _freno;
    return true;
  }

  /// Se le van las manos: cae de espaldas, y al llegar al piso le duele [dano].
  void caerDeMalla(Boxeador b, double dano) {
    final a = paredDe(b.x, b.z);
    b
      ..accion = Accion.tumbado
      ..tAccion = 0
      ..porMalla = true
      .._dolera = dano
      ..golpe = null
      ..enCola = null
      ..mareo = 0
      ..vx = 0
      ..vz = 0
      ..giro = a
      ..arrastreX = -sin(a) * .55 * _freno
      ..arrastreZ = -cos(a) * .55 * _freno;
    // Desde muy abajo también cae: que llegue al piso siempre pase.
    if (b.alto < .02) b.alto = .02;
    sucesos.add(Suceso('resbala', aMi: identical(b, yo), quien: b));
  }

  /// Lo que no está agarrado de la malla se cae. En todos los teléfonos igual.
  void _bajar(Boxeador b, double dt) {
    // En La Casa la altura va con el piso (ver _porLaCasa), y la de los demás la dice su teléfono.
    if (casa) return;
    // En La Fábrica, la altura de los demás la dice su teléfono (ver Enlace): si no, uno que ya estaba en la
    // plataforma pero aquí se dibujaba llegando, se caía en esta pantalla y no volvía a subir. Aquí solo cae el
    // que se soltó de una cadena.
    final ajeno = fabrica && !_manda(b) && !(b.accion == Accion.tumbado && b.porMalla);
    if (b.trepado || b.alto <= 0 || ajeno || _sostenido(b)) {
      if (fabrica) b._bajando = 0;
      return;
    }
    b
      .._bajando += 9.8 * dt
      ..alto = max(0, b.alto - b._bajando * dt);
    if (b.alto > 0) return;
    b._bajando = 0;
    // Si cayó encima del otro, se separan poco a poco.
    _despega = max(_despega, .4);
    if (b.accion != Accion.tumbado || !b.porMalla) return;
    final duele = b._dolera;
    b._dolera = 0;
    sucesos.add(Suceso('azota', aMi: identical(b, yo), quien: b));
    if (agua > .15) sucesos.add(Suceso('chapuzon', aMi: identical(b, yo), quien: b));
    if (duele <= 0 || !_manda(b) || fase != Fase.pelea) return;
    // Cae de espaldas: lo siente el cuerpo.
    b
      ..cuerpo = max(0, b.cuerpo - duele)
      ..recibido += duele;
    if (b.cuerpo <= 0) derribar(b, conConteo: true);
  }

  /// Se levanta de la caída con un poco de aire: que no quede además agotado.
  void _pararDeMalla(Boxeador b) {
    b
      ..porMalla = false
      ..energia = max(b.energia, min(22, b.fondo));
  }

  /// Hasta dónde llega [g] de [a] a quien está guindado.
  bool alcanzaAlto(Boxeador a, Boxeador d, Golpe g) => sinEstorbo(a, d) && (_conPisos ? (d.alto - a.alto).abs() : d.alto) <= (g.patada ? altoPatadas : altoPunos + (g.conArma ? armaDe(a, g)?.largo ?? 0 : 0));

  /// Desde la malla, cualquier golpe es lo mismo: se lanza sobre el otro con una patada en salto, más fuerte
  /// mientras más arriba estaba.
  bool _saltarEncima(Boxeador b) {
    final d = blancoDe(b), lejos = Combate._entre(b, d);
    if (!peleando || !patadas || b.tAccion < .5 || b.energia < 14 || d.alto > altoPatadas) return false;
    final alto = b.alto;
    b
      ..accion = Accion.libre
      ..tAccion = 0
      ..vx = 0
      ..vz = 0
      ..giro = atan2(d.x - b.x, d.z - b.z);
    if (!lanzar(b, Golpe.salto)) return true;
    // Cae un poco antes que él, si está a menos de dos metros y medio.
    final salta = (lejos - .78).clamp(0.0, 1.75) * _freno;
    b
      // De un salto hacia abajo: así la patada llega a la altura del otro.
      .._bajando = 1.8
      ..potencia *= 1 + .35 * alto / topeMalla
      ..arrastreX = sin(b.giro) * salta
      ..arrastreZ = cos(b.giro) * salta;
    if (golpesPorMandar.lastOrNull case final g? when identical(b, yo) && g.serie == b.serie) {
      golpesPorMandar.last = (serie: g.serie, golpe: g.golpe, cuerpo: g.cuerpo, potencia: b.potencia, blanco: g.blanco, arma: g.arma);
    }
    return true;
  }
}
