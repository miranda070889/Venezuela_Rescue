part of 'combate.dart';

/// La Fábrica: dos pisos. Abajo, el piso de siempre, que se va llenando de agua; arriba, una plataforma
/// cuadrada más pequeña. De uno al otro: una escalera, un rellano y tres cadenas que se mecen.
const pisoAlto = 2.6;

/// El pie de la escalera, y por dónde sube (m).
const pieEscalera = (-2.65, -1.9);
const xEscalera = -3.3, _z0Escalera = -1.7, _z1Escalera = 1.5;

/// El rellano, donde termina la escalera: tiene baranda, de ahí nadie se cae.
const xRellano = -3.35, zCadenas = 2.2, medioRellano = .6;

/// La plataforma: su centro, hasta dónde llega el piso, y hasta dónde se camina (m, del centro a cada lado).
const xPlataforma = 4.35, medioPlataforma = 1.60, _pieArriba = 1.42, _finArriba = 1.62;

/// Las cadenas, de la más cercana al rellano a la más cercana a la plataforma; cuánto se mecen (m) y cada
/// cuánto van y vuelven (s).
const xCadenas = [-1.4, 0.0, 1.4];
const mecida = .26, _vaiven = 2.8;

/// Lo que se le perdona a quien salta: con las dos puntas así de separadas de más (m) todavía llega. Es buen
/// momento poco más de la mitad del tiempo.
const _perdona = .06;
const durSalto = .5, gastoCadena = 3.0;

/// Lo que duele caerse de las cadenas, y de la escalera.
const danoCadena = 20.0, danoEscalera = 5.0;

/// El agua sube [pasoAgua] m cada [cadaAgua] segundos de pelea y no vuelve a bajar. Con [aguaAhogar] ya se
/// puede sumergir a otro; en el segundo [segundoMortal] tapa a cualquiera.
const pasoAgua = .07, cadaAgua = 10.0, aguaAhogar = .40, topeAgua = 2.0, segundoMortal = 192.0;

/// Ahogar: cuánto lo tiene debajo del agua (s), cuánto le quita en total, desde dónde lo agarra, cuánto
/// queda el botón después del mareo o del combo, y cuánto se espera para otro.
const durAhogo = 4.0, danoAhogo = 30.0, _alcanceAhogo = 1.25, _alcanceVentaja = 1.65, _ventajaAhogo = 1.5, _entreAhogos = 14.0;
const _distanciaAhogo = .92;

/// Al que llega a la plataforma no lo pueden tumbar apenas aterriza (s).
const proteccionArriba = 1.5;

extension CombateFabrica on Combate {
  // --- El agua ------------------------------------------------------------------------------

  /// Cuántos segundos de pelea van en total: con el mismo reloj, el agua va igual en todos los teléfonos.
  double get tiempoPelea => switch (fase) {
    Fase.presentacion => 0,
    Fase.descanso => asalto * segundosAsalto,
    _ => (asalto - 1) * segundosAsalto + (segundosAsalto - restante).clamp(0.0, segundosAsalto),
  };

  /// Hasta dónde llega el agua (m).
  double get agua {
    if (!fabrica) return 0;
    final n = tiempoPelea / cadaAgua, k = n.floor(), f = ((n - k) / .2).clamp(0.0, 1.0);
    final sube = k < 1 ? 0.0 : pasoAgua * (k - 1 + f * f * (3 - 2 * f));
    // Cuando ya tapa, termina de llenarse de golpe.
    return min(topeAgua, sube + .30 * max(0, tiempoPelea - segundoMortal));
  }

  /// Lo que falta para que el agua tape el piso de abajo (s).
  double get faltaInundar => fabrica ? segundoMortal - tiempoPelea : double.infinity;
  bool get inundado => faltaInundar <= 0;

  // --- Dónde está cada uno --------------------------------------------------------------------

  static bool _enCamino(Boxeador b) => b.accion == Accion.escala || b.accion == Accion.cadena || b.accion == Accion.salta;

  /// Está en la plataforma de arriba.
  bool arriba(Boxeador b) => fabrica && !_enCamino(b) && b.accion != Accion.vacio && b.alto > pisoAlto - .05 && b.x > 2.5;
  bool enRellano(Boxeador b) => fabrica && !_enCamino(b) && b.accion != Accion.vacio && b.alto > pisoAlto - .05 && b.x < -2.6;
  bool abajo(Boxeador b) => fabrica && !_enCamino(b) && b.alto < .05;

  /// Pelea donde el que se sale se cae: el disco del vacío, o la plataforma.
  bool enLoAlto(Boxeador b) => vacio || arriba(b);

  /// Algo lo sostiene donde está: no se cae.
  bool _sostenido(Boxeador b) => _enCamino(b) || arriba(b) || enRellano(b);

  /// A qué altura está el piso donde quedó un objeto.
  double alturaDe(Objeto o) => casa ? o.y : fabrica && o.x > 2.7 ? pisoAlto : 0;
  bool mismoPiso(Boxeador b, Objeto o) => !_conPisos || (alturaDe(o) - b.alto).abs() < .6;

  /// El punto más cercano a ([x], [z]) en el mismo piso donde está [b].
  (double, double) _enSuPiso(Boxeador b, double x, double z, [double margen = 0]) {
    if (casa) return _hastaDondeQuepa(b.x, b.z, x, z, b.alto);
    if (!fabrica) return adentro(x, z, margen);
    return arriba(b) ? adentro(max(x, xPlataforma - medioPlataforma), z, margen) : adentro(min(x, medioRing), z, margen);
  }

  void _dentroFabrica(Boxeador b) {
    if (arriba(b)) return _pisarHasta(b, _finArriba - .03);
    if (enRellano(b)) {
      b
        ..x = b.x.clamp(xRellano - medioRellano + .2, xRellano + medioRellano - .1)
        ..z = b.z.clamp(zCadenas - medioRellano + .1, zCadenas + medioRellano - .1);
    } else if (abajo(b)) {
      final (x, z) = adentro(min(b.x, medioRing), b.z);
      b
        ..x = x
        ..z = z;
    }
  }

  /// En el descanso cada uno se queda en el piso donde estaba.
  void _aSuSitio(Boxeador b) {
    final alto = b.alto > pisoAlto - .3, der = b.x > 0;
    b.arrastreX = b.arrastreZ = b._bajando = 0;
    if (!alto) {
      b.alto = 0;
      return _aSuEsquina(b, trio ? 1.8 : 1.5);
    }
    b.alto = pisoAlto;
    if (!der) {
      b
        ..x = xRellano
        ..z = zCadenas + (b.puesto - .5) * .4;
      return;
    }
    final a = trio ? pi + 2 * pi * b.puesto / 3 : (b.puesto == 0 ? pi : 0.0);
    b
      ..x = xPlataforma + .85 * cos(a)
      ..z = zCadenas + .85 * sin(a);
  }

  // --- La escalera ----------------------------------------------------------------------------

  bool _suelto(Boxeador b) => fabrica && peleando && b.puedeActuar && b.golpe == null && !b.conCaja && !b.pidiendo && !sujeto(b);

  bool puedeSubir(Boxeador b) => _suelto(b) && abajo(b) && pow(b.x - pieEscalera.$1, 2) + pow(b.z - pieEscalera.$2, 2) < .75;
  bool puedeBajar(Boxeador b) => _suelto(b) && enRellano(b) && faltaInundar > 6;

  bool subir(Boxeador b) => puedeSubir(b) && _porEscalera(b, true);
  bool bajar(Boxeador b) => puedeBajar(b) && _porEscalera(b, false);

  bool _porEscalera(Boxeador b, bool sube) {
    const pie = V(-2.65, 0, -1.9), a = V(xEscalera, 0, _z0Escalera), c = V(xEscalera, pisoAlto, _z1Escalera), d = V(xRellano, pisoAlto, zCadenas);
    b
      ..accion = Accion.escala
      ..tAccion = 0
      ..enCola = null
      ..corriendo = false
      ..arrastreX = 0
      ..arrastreZ = 0
      ..rumbo = sube ? 1 : -1
      .._ruta = [V(b.x, b.alto, b.z), if (sube) ...const [pie, a, c, d] else ...const [c, a, pie]]
      .._andado = 0;
    sucesos.add(Suceso('escala', aMi: identical(b, yo), quien: b, numero: sube ? 1 : 0));
    return true;
  }

  // --- Las cadenas ----------------------------------------------------------------------------

  /// Dónde está ahora la punta de la cadena [i] (1 a 3); 0 es la orilla del rellano, y 4, la de la plataforma.
  double puntaCadena(int i) => switch (i) {
    <= 0 => xRellano + medioRellano,
    >= 4 => xPlataforma - medioPlataforma,
    _ => xCadenas[i - 1] + mecida * sin(relojCadenas * 2 * pi / _vaiven + i * 2.4),
  };

  static double _quieta(int i) => i <= 0 ? xRellano + medioRellano : (i >= 4 ? xPlataforma - medioPlataforma : xCadenas[i - 1]);

  /// En cuál de los cinco sitios está [b] (el de otro teléfono, según por dónde va).
  int sitioDe(Boxeador b) {
    if (enRellano(b)) return 0;
    if (arriba(b)) return 4;
    if (!remoto || identical(b, yo)) return b.nodo;
    return b.x < -.7 ? 1 : (b.x > .7 ? 3 : 2);
  }

  /// A cuál va si salta ahora.
  int destinoDe(Boxeador b) {
    final i = sitioDe(b);
    return i == 0 ? 1 : (i == 4 ? 3 : i + (b.rumbo < 0 ? -1 : 1));
  }

  /// Las dos puntas están cerca: si salta ahora, llega.
  bool buenMomento(int i, int j) => (puntaCadena(j) - puntaCadena(i)).abs() <= (_quieta(j) - _quieta(i)).abs() + _perdona;

  Boxeador? _enCadena(int j, Boxeador b) => todos.where((o) => !identical(o, b) && o.accion == Accion.cadena && sitioDe(o) == j).firstOrNull;
  bool cadenaOcupada(Boxeador b) => _enCadena(destinoDe(b), b) != null;

  bool puedeSaltar(Boxeador b) {
    if (!fabrica || !peleando) return false;
    if (b.accion == Accion.cadena) return b.tAccion > .2;
    return _suelto(b) && (enRellano(b) || (arriba(b) && b.x < xPlataforma - .55));
  }

  /// Salta a la que sigue. A destiempo no la alcanza, y se cae.
  bool saltarCadena(Boxeador b) {
    if (!puedeSaltar(b) || cadenaOcupada(b)) return false;
    final i = sitioDe(b), j = destinoDe(b);
    b
      ..accion = Accion.salta
      ..tAccion = 0
      ..enCola = null
      ..corriendo = false
      ..nodo = j
      ..rumbo = j > i ? 1 : -1
      .._llega = buenMomento(i, j)
      .._desde = V(b.x, b.alto, b.z)
      ..arrastreX = 0
      ..arrastreZ = 0
      ..energia = max(1, b.energia - 2);
    sucesos.add(Suceso('salta', aMi: identical(b, yo), quien: b));
    return true;
  }

  /// No llegó, se le fueron las manos o lo tumbaron: cae al piso de abajo.
  void caerDeCadena(Boxeador b, double dano) {
    b
      ..accion = Accion.tumbado
      ..tAccion = 0
      ..porMalla = true
      .._dolera = dano
      ..golpe = null
      ..enCola = null
      ..agarro = false
      ..mareo = 0
      ..vx = 0
      ..vz = 0
      ..arrastreX = 0
      ..arrastreZ = 0
      .._bajando = 0
      ..alto = b.alto.clamp(.02, pisoAlto - .06);
    sucesos.add(Suceso('resbala', aMi: identical(b, yo), quien: b));
  }

  /// Un paso de quien decide este teléfono.
  void _porLaFabrica(Boxeador b, double dt) {
    if (arriba(b)) return _enLoAlto(b, dt);
    final x0 = b.x, z0 = b.z, venia = _enCamino(b);
    switch (b.accion) {
      case Accion.escala:
        b._andado += 2.1 * dt;
        var queda = b._andado;
        var k = 0;
        final r = b._ruta;
        while (k < r.length - 1 && queda > (r[k + 1] - r[k]).largo) {
          queda -= (r[k + 1] - r[k]).largo;
          k++;
        }
        if (k >= r.length - 1) {
          b
            ..x = r.last.x
            ..z = r.last.z
            ..alto = r.last.y
            ..accion = Accion.libre
            ..tAccion = 0;
          if (b.rumbo > 0) sucesos.add(Suceso('rellano', aMi: identical(b, yo), quien: b));
        } else {
          final p = r[k] + (r[k + 1] - r[k]) * (queda / max(.001, (r[k + 1] - r[k]).largo));
          b
            ..x = p.x
            ..z = p.z
            ..alto = p.y;
        }
      case Accion.salta:
        final k = (b.tAccion / durSalto).clamp(0.0, 1.0), j = b.nodo;
        final x1 = j == 0 ? xRellano + .35 : (j == 4 ? xPlataforma - medioPlataforma + .32 : puntaCadena(j));
        b
          ..x = b._desde.x + (x1 - b._desde.x) * k
          ..z = b._desde.z + (zCadenas - b._desde.z) * min(1, k * 1.6)
          ..alto = pisoAlto + .38 * sin(k * pi);
        if (!b._llega && k > .62) {
          caerDeCadena(b, danoCadena);
        } else if (k >= 1) {
          final cae = _enCadena(j, b) != null;
          b
            ..alto = pisoAlto
            ..tAccion = 0
            ..accion = j == 0 || j == 4 ? Accion.libre : Accion.cadena;
          if (cae) return caerDeCadena(b, danoCadena); // Otro la agarró primero.
          if (j == 4) b.intocable = proteccionArriba;
          sucesos.add(Suceso(j == 0 || j == 4 ? 'llega' : 'cadena', aMi: identical(b, yo), quien: b, numero: j));
        }
      case Accion.cadena:
        b
          ..x = puntaCadena(b.nodo)
          ..z = zCadenas
          ..alto = pisoAlto;
        if (peleando) b.energia = max(0, b.energia - gastoCadena * dt / b.p.aguante);
        if (b.energia <= 0) caerDeCadena(b, danoCadena);
      case Accion.ahoga || Accion.ahogado:
        break;
      default:
        b
          ..x += (b.vx + b.arrastreX) * dt
          ..z += (b.vz + b.arrastreZ) * dt
          ..arrastreX = b.arrastreX * exp(-_freno * dt)
          ..arrastreZ = b.arrastreZ * exp(-_freno * dt);
        if (b.alto > .05 && !_sostenido(b)) {
          // Cayendo: hacia adentro, que no quede contra la escalera.
          final l = medioRing - .1, k = min(1.0, dt * 6);
          b
            ..x += (b.x.clamp(-l, l) - b.x) * k
            ..z += (b.z.clamp(-l, l) - b.z) * k;
        }
        _dentroFabrica(b);
    }
    if (_enCamino(b)) {
      b
        ..vx = (b.x - x0) / dt
        ..vz = (b.z - z0) / dt;
    } else if (venia) {
      b
        ..vx = 0
        ..vz = 0;
    }
  }

  // --- Ahogar ---------------------------------------------------------------------------------

  bool puedeAhogar(Boxeador b) {
    if (!_suelto(b) || !abajo(b) || agua < aguaAhogar || b.manco || b._esperaAhogo > 0 || b.sinFuerza) return false;
    final d = blancoDe(b);
    return abajo(d) && d.enPie && d.intocable <= 0 && d.accion != Accion.ahogado && d.accion != Accion.ahoga && Combate._entre(b, d) <= (b.ventaja > 0 ? _alcanceVentaja : _alcanceAhogo) && (b.ventaja > 0 || d.accion == Accion.aturdido);
  }

  /// Agarra al otro por la cabeza y lo mete debajo del agua.
  bool ahogar(Boxeador b) {
    if (!puedeAhogar(b)) return false;
    final d = blancoDe(b);
    b
      ..accion = Accion.ahoga
      ..tAccion = 0
      ..agarro = true
      ..enCola = null
      ..corriendo = false
      ..ventaja = 0
      ..vx = 0
      ..vz = 0
      .._loTiene = false;
    sucesos.add(Suceso('agarra', aMi: identical(d, yo), quien: d, de: b));
    return true;
  }

  Boxeador? ahogadoPor(Boxeador b) => todos.where((o) => !identical(o, b) && o.accion == Accion.ahoga && o.agarro && identical(blancoDe(o), b)).firstOrNull;

  void _sueltaAhogo(Boxeador b) => b
    ..accion = Accion.libre
    ..tAccion = 0
    ..agarro = false
    .._esperaAhogo = _entreAhogos;

  void _ahogos(Boxeador b, double dt) {
    b._esperaAhogo = max(0, b._esperaAhogo - dt);
    // Mientras sale el golpe que cerró el combo no corre: el botón dura completo desde que se puede usar.
    if (b.golpe == null || b.serie != b._cierra) b.ventaja = max(0, b.ventaja - dt);
    final d = blancoDe(b);
    if (d.accion == Accion.aturdido && abajo(d) && Combate._entre(b, d) < 2) b.ventaja = max(b.ventaja, 1.5);
    if (b.accion == Accion.ahoga) {
      if (d.accion == Accion.ahogado) b._loTiene = true;
      // Se acabó, se zafó, o nunca lo llegó a agarrar.
      if (b.tAccion >= durAhogo || !d.enPie || fase != Fase.pelea || (b._loTiene && d.accion != Accion.ahogado) || (!b._loTiene && b.tAccion > .9)) _sueltaAhogo(b);
    }
    final o = ahogadoPor(b);
    if (b.accion != Accion.ahogado) {
      if (o == null || !b.enPie || !abajo(b) || b.intocable > 0 || fase != Fase.pelea || Combate._entre(b, o) > 1.9) return;
      b
        ..accion = Accion.ahogado
        ..tAccion = 0
        ..golpe = null
        ..enCola = null
        ..corriendo = false
        ..agarro = false
        ..mareo = 0
        .._pide = -1
        ..forcejeo = 0
        ..vx = 0
        ..vz = 0
        ..arrastreX = 0
        ..arrastreZ = 0
        .._tragado = 0;
    }
    if (o == null || b.forcejeo >= 1) {
      final solo = b.forcejeo >= 1;
      b
        ..accion = Accion.libre
        ..tAccion = 0
        ..intocable = 1.1
        ..arrastreX = -sin(b.giro) * .30 * _freno
        ..arrastreZ = -cos(b.giro) * .30 * _freno;
      if (solo) sucesos.add(Suceso('zafa', aMi: identical(b, yo), quien: b));
      return;
    }
    // Queda delante de quien lo tiene.
    final l = max(.05, Combate._entre(b, o)), k = min(1.0, dt * 9);
    b
      ..x += (o.x + (b.x - o.x) / l * _distanciaAhogo - b.x) * k
      ..z += (o.z + (b.z - o.z) / l * _distanciaAhogo - b.z) * k;
    _dentroFabrica(b);
    if (!peleando) return;
    final traga = min(danoAhogo - b._tragado, danoAhogo / durAhogo * dt);
    b
      ..forcejeo = max(0, b.forcejeo - .08 * dt)
      .._tragado += traga
      ..cabeza = max(0, b.cabeza - traga)
      ..recibido += traga;
    if (b.cabeza <= 0) derribar(b, conConteo: true);
  }

  /// El agua tapó el piso de abajo: quien siga ahí, se ahoga.
  void _inunda() {
    if (!inundado || fase != Fase.pelea) return;
    for (final o in objetos?.lista ?? const <Objeto>[]) {
      if ((o.sitio == Sitio.piso || o.sitio == Sitio.viva) && alturaDe(o) == 0) o.sitio = Sitio.roto;
    }
    for (final b in todos) {
      if (!_manda(b) || b.accion == Accion.ko || b.fuera || _sostenido(b) || b.accion == Accion.vacio || b.alto > .3) continue;
      if (b.lleva?.arma != Arma.cadenas) _soltar(b);
      b
        ..accion = Accion.ko
        ..tAccion = 0
        ..golpe = null
        ..enCola = null
        ..agarro = false
        ..resucita = false
        ..vx = 0
        ..vz = 0
        ..cabeza = 0
        ..conteo = 10
        ..muerte = 'Se ahogó';
      sucesos.add(Suceso('ahogado', aMi: identical(b, yo), quien: b));
    }
  }
}

/// Un punto (las reglas no dependen del motor de dibujo).
class V {
  const V(this.x, this.y, this.z);
  final double x, y, z;
  V operator +(V o) => V(x + o.x, y + o.y, z + o.z);
  V operator -(V o) => V(x - o.x, y - o.y, z - o.z);
  V operator *(double k) => V(x * k, y * k, z * k);
  double get largo => sqrt(x * x + y * y + z * z);
}
