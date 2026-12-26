part of 'combate.dart';

/// Hasta qué distancia dos que se ven se ponen en guardia, uno frente al otro, y a cuál lo dejan (m).
/// Dentro de la casa todo queda más cerca: ahí es menos.
const _seEncaran = 3.3, _seSueltan = 4.2, _seEncaranDentro = 2.5, _seSueltanDentro = 3.1;

/// Lo que hay que caminar alejándose del otro para darle la espalda y salir de ahí (s).
const _paraIrse = .30;

/// Lo que tarda en treparse a la placa (s), lo alto que puede ser el muro y a qué distancia se agarra de él.
const durMuro = 1.05, _altoMuro = 1.95, _cercaMuro = .78;

/// Lo más que ve una máquina (m).
const _veMaquina = 11.0;

/// La Casa: se camina por toda ella (ver casa_mapa.dart). Cada quien va por su lado y se encuentra con los otros
/// donde sea; nadie dice dónde está nadie. Solo en ese escenario.
extension CombateCasa on Combate {
  /// Hay pisos a distinta altura: lo que importa es la diferencia entre uno y otro.
  bool get _conPisos => fabrica || casa;

  static V3 _pecho(Boxeador b) => V3(b.x, b.alto + (b.enPie ? 1.25 : .45), b.z);

  /// [a] puede ver a [b]: no hay una pared en medio. Los barrotes no tapan.
  bool seVen(Boxeador a, Boxeador b) => !casa || libreCasa(_pecho(a), _pecho(b), rejas: false, cerradas: cerradas);

  /// Nada estorba entre los dos: se pueden pegar.
  bool sinEstorbo(Boxeador a, Boxeador b) => !casa || libreCasa(_pecho(a), _pecho(b), cerradas: cerradas);

  /// Está en guardia frente a otro. En los demás escenarios, siempre.
  bool enGuardia(Boxeador b) => !casa || b._encara;

  /// Lo que pasó, pasó cerca de este jugador y a la vista. En La Casa lo de lejos ni se oye ni sacude la cámara: diría
  /// dónde están los demás.
  bool cercaDeMi(Suceso s) {
    if (!casa || s.aMi || identical(s.de, yo) || identical(s.quien, yo)) return true;
    if (s.tipo == 'puerta') return cercaDePuerta(s.numero);
    final l = [?s.quien, ?s.de];
    return (l.isEmpty ? [rival] : l).any((b) => Combate._entre(yo, b) < 9 && seVen(yo, b));
  }

  void _verSiEncara(Boxeador b, double dt) {
    final o = blancoDe(b), d = Combate._entre(b, o), v = sqrt(b.vx * b.vx + b.vz * b.vz), hacia = b.vx * (o.x - b.x) + b.vz * (o.z - b.z);
    // Corriendo para otro lado, le da la espalda. Y caminando también, si insiste: así se puede salir de un cuarto o
    // pasar de largo aunque haya alguien encima. Al pegar, taparse o volver hacia él, se encara de nuevo.
    final huye = b.corriendo && hacia < .2 * d;
    if (b.golpe != null || b.accion != Accion.libre || b._esMaquina || !peleando) {
      b
        .._seAleja = 0
        .._deEspalda = false;
    } else if (v > .5 && hacia < -.45 * v * d) {
      b._seAleja += dt;
      if (b._seAleja > _paraIrse) b._deEspalda = true;
    } else {
      b._seAleja = 0;
      if (v < .3 || hacia > .25 * v * d) b._deEspalda = false;
    }
    final dentro = b.alto < 1.6 && dentroDeCasa(V3(b.x, 1, b.z));
    b._encara = !huye && !b._deEspalda && !o.fuera && d < (b._encara ? (dentro ? _seSueltanDentro : _seSueltan) : (dentro ? _seEncaranDentro : _seEncaran)) && (o.alto - b.alto).abs() < 1.5 && sinEstorbo(b, o);
  }

  /// Hacia dónde mira: al otro si están en guardia; si no, hacia donde camina.
  double _rumboCasa(Boxeador b) {
    if (b.accion == Accion.muro) return 0;
    if (b._encara) {
      final o = blancoDe(b);
      return atan2(o.x - b.x, o.z - b.z);
    }
    return b.vx * b.vx + b.vz * b.vz > .04 ? atan2(b.vx, b.vz) : b.giro;
  }

  /// Camina hacia ([dx], [dz]) en los ejes de la casa (de largo, 1 a lo sumo).
  void moverHacia(Boxeador b, double dx, double dz) {
    final s = sin(b.giro), c = cos(b.giro);
    mover(b, s * dx + c * dz, c * dx - s * dz);
  }

  /// Dónde empieza cada quien la pelea.
  void _aSuSalida(Boxeador b) {
    final p = salidas[b.puesto % salidas.length];
    b
      ..x = p.x
      ..z = p.z
      ..alto = p.y
      ..giro = p.z > czTurq1 ? pi : (p.z < 0 ? 0 : pi / 2)
      .._bajando = 0
      .._encara = false
      ..arrastreX = 0
      ..arrastreZ = 0
      ..vx = 0
      ..vz = 0;
  }

  void _dentroCasa(Boxeador b) {
    final (x, z) = fueraDeParedes(b.x, b.z, b.alto, radioCuerpo, cerradas);
    b
      ..x = x
      ..z = z;
  }

  void _porLaCasa(Boxeador b, double dt) {
    if (b.accion == Accion.muro) return _porElMuro(b, dt);
    // A pasos cortos: que un empujón no lo pase al otro lado de una pared.
    final dx = (b.vx + b.arrastreX) * dt, dz = (b.vz + b.arrastreZ) * dt, n = max(1, (sqrt(dx * dx + dz * dz) / .12).ceil());
    for (var i = 0; i < n; i++) {
      b
        ..x += dx / n
        ..z += dz / n;
      _dentroCasa(b);
    }
    b
      ..arrastreX = b.arrastreX * exp(-_freno * dt)
      ..arrastreZ = b.arrastreZ * exp(-_freno * dt);
    final suelo = sueloCasa(b.x, b.z, b.alto), falta = suelo - b.alto;
    if (falta >= 0) {
      // Sube el escalón, sin brincar.
      b
        ..alto += min(falta, 3.4 * dt)
        .._bajando = 0;
    } else if (falta > -pasoAlto && b._bajando == 0) {
      b.alto += max(falta, -3.4 * dt);
    } else {
      b
        .._bajando += 9.8 * dt
        ..alto = max(suelo, b.alto - b._bajando * dt);
      // Al bajarse de la placa se va despegando del borde, para no rozarlo con la espalda.
      if (b.x < cxMed0 && b.z < czAlero && b.z > czAlero - radioCuerpo - .02 && b.alto > cyPatio1) b.z -= 1.7 * dt;
      _dentroCasa(b);
      if (b.alto <= suelo) {
        if (b._bajando > 3) sucesos.add(Suceso('aterriza', aMi: identical(b, yo), quien: b));
        b._bajando = 0;
      }
    }
  }

  // --- El muro de la placa --------------------------------------------------------------------

  bool puedeMuro(Boxeador b) =>
      casa && peleando && b.puedeActuar && b.golpe == null && !b.conCaja && !b.pidiendo && !sujeto(b) && b.z > czAlero - radioCuerpo - _cercaMuro && b.z < czAlero && b.x > cxTrepa0 && b.x < cxTrepa1 && b.alto > cyAlto && b.alto < cyPlaca - pasoAlto && cyPlaca - b.alto <= _altoMuro;

  bool treparMuro(Boxeador b) {
    if (!puedeMuro(b)) return false;
    b
      ..accion = Accion.muro
      ..tAccion = 0
      ..enCola = null
      ..corriendo = false
      ..vx = 0
      ..vz = 0
      ..arrastreX = 0
      ..arrastreZ = 0
      .._bajando = 0
      .._desdeMuro = V3(b.x, b.alto, b.z);
    return true;
  }

  /// Se agarra del borde, sube y pasa por encima.
  void _porElMuro(Boxeador b, double dt) {
    final o = b._desdeMuro, t = (b.tAccion / durMuro).clamp(0.0, 1.0), x0 = b.x, z0 = b.z;
    b
      ..x = o.x.clamp(cxTrepa0 + .30, cxTrepa1 - .30) * suave(0, .3, t) + o.x * (1 - suave(0, .3, t))
      ..z = o.z + (czAlero - radioCuerpo - .02 - o.z) * suave(0, .25, t) + (2 * radioCuerpo + .12) * suave(.55, 1, t)
      ..alto = o.y + (cyPlaca - o.y) * suave(.18, .72, t)
      ..vx = (b.x - x0) / dt
      ..vz = (b.z - z0) / dt;
    if (t < 1) return;
    b
      ..accion = Accion.libre
      ..tAccion = 0
      ..alto = cyPlaca
      ..vx = 0
      ..vz = 0;
  }

  // --- Los objetos ----------------------------------------------------------------------------

  /// Por la red (y en los avisos) la z lleva también el piso: así las mismas listas de números sirven para todos
  /// los escenarios.
  static const _porPiso = 1000.0;
  double _zConPiso(double z, double alto) => casa ? z + _porPiso * pisoDeCasa(alto) : z;

  /// Pone [o] en ([x], [z]) tal como viene en un aviso.
  void _poner(Objeto o, double x, double z) {
    if (!casa) {
      o
        ..x = x
        ..z = z;
      return;
    }
    final piso = ((z + _porPiso / 2) / _porPiso).floor().clamp(0, 2);
    o
      ..x = x
      ..z = z - _porPiso * piso
      ..y = alturaDePiso(x, z - _porPiso * piso, piso);
  }

  /// Hasta dónde llega algo que sale de ([x0], [z0]) hacia ([x], [z]) sin pasar las paredes. [alto]: el piso.
  (double, double) _hastaDondeQuepa(double x0, double z0, double x, double z, double alto, [double margen = .22]) {
    final a = V3(x0, alto + .45, z0), dx = x - x0, dz = z - z0, l = sqrt(dx * dx + dz * dz);
    if (l < .001) return fueraDeParedes(x0, z0, alto, margen, cerradas);
    final cabe = min(l, max(0.0, hastaPared(a, V3(x + dx / l * margen, alto + .45, z + dz / l * margen), cerradas: cerradas) - margen));
    return fueraDeParedes(x0 + dx / l * cabe, z0 + dz / l * cabe, alto, margen, cerradas);
  }

  /// Lo que se lanza llega hasta el otro o hasta la primera pared; sin nadie enfrente, cae unos metros adelante.
  void _despegarEnCasa(Boxeador a, Boxeador d, Objeto o) {
    final (tx, tz) = a._encara ? (d.x, d.z) : (a.x + sin(a.giro) * 4.5, a.z + cos(a.giro) * 4.5);
    final x = a.x, z = a.z, dx = tx - x, dz = tz - z, l = max(.01, sqrt(dx * dx + dz * dz));
    final llega = min(l, max(.05, hastaPared(V3(x, a.alto + 1.3, z), V3(tx, a.alto + 1.3, tz), cerradas: cerradas) - .20)), x1 = x + dx / l * llega, z1 = z + dz / l * llega;
    vuelos.add(Vuelo(a, o, a.serie, x + dx / l * min(.45, llega), z + dz / l * min(.45, llega), x1, z1, (llega / _vuelo).clamp(.06, .60), a: d)
      ..alto0 = a.alto
      ..alto1 = sueloCasa(x1, z1, a.alto + .6));
  }

  /// Lo que sale de una caja rota, alrededor de ella.
  (double, double) _riegaCasa(Objeto caja, int k) {
    final a = caja.giro * 3 + k * 2.4, d = .55 + .22 * ((caja.id * 7 + k * 5) % 3);
    return _hastaDondeQuepa(caja.x, caja.z, caja.x + sin(a) * d, caja.z + cos(a) * d, caja.y);
  }

  /// Puede ir derecho hasta [o].
  bool caminoA(Boxeador b, Objeto o) => veObjeto(b, o) && caminoCasa(V3(b.x, b.alto, b.z), V3(o.x, o.y, o.z));

  /// [b] tiene [o] a la vista, sin pared en medio.
  bool veObjeto(Boxeador b, Objeto o) => !casa || libreCasa(V3(b.x, b.alto + 1.0, b.z), V3(o.x, o.y + .3, o.z), cerradas: cerradas);

  // --- Las puertas ----------------------------------------------------------------------------

  bool puertaCerrada(int i) => cerradas & 1 << i != 0;

  /// La puerta que [b] tiene al alcance, por cualquiera de los dos lados (null: ninguna).
  int? puertaCerca(Boxeador b) {
    if (!casa || b.alto > 1.0 || !b.puedeActuar || b.golpe != null || b.pidiendo || sujeto(b) || !peleando) return null;
    // Si alcanza dos, la que tenga más cerca. Del otro lado de una pared, ninguna.
    int? mejor;
    var cerca = 9.0;
    for (final (i, p) in puertasCasa.indexed) {
      final dx = max(0.0, max(p.x0 - b.x, b.x - p.x1)), dz = max(0.0, max(p.z0 - b.z, b.z - p.z1));
      final (fondo, lado) = p.aLoAncho ? (dz, dx) : (dx, dz);
      if (fondo > .97 || lado > .45) continue;
      final d = fondo + lado;
      if (d < cerca && (i < 3 || libreCasa(V3(b.x, b.alto + 1.1, b.z), V3(p.cx, b.alto + 1.1, p.cz), cerradas: cerradas & ~(1 << i)))) {
        cerca = d;
        mejor = i;
      }
    }
    return mejor;
  }

  /// Alguien (o una caja) está parado en el hueco: así no se puede cerrar.
  bool puertaTrancada(int i) {
    final p = puertasCasa[i];
    bool toca(double x, double z, double y, double r) => y < 1.6 && x > p.x0 - r && x < p.x1 + r && z > p.z0 - r && z < p.z1 + r;
    return todos.any((b) => toca(b.x, b.z, b.alto, radioCuerpo - .04)) || (objetos?.enPiso.any((o) => o.caja && toca(o.x, o.z, o.y, .2)) ?? false);
  }

  /// Abre o cierra la que tenga al lado, y se les avisa a los otros teléfonos.
  bool moverPuerta(Boxeador b) {
    final i = puertaCerca(b);
    if (i == null || trancada(i) || (!puertaCerrada(i) && puertaTrancada(i))) return false;
    final abre = puertaCerrada(i);
    if (remoto) objetosPorMandar.add((que: QueObjeto.puerta, id: i, n: abre ? 1 : 0, x: 0, z: 0));
    _ponerPuerta(i, abre, quien: b);
    return true;
  }

  void _ponerPuerta(int i, bool abierta, {Boxeador? quien}) {
    if (!casa || i < 0 || i >= puertasCasa.length || puertaCerrada(i) != abierta) return;
    cerradas ^= 1 << i;
    _quietas = 0;
    // Quien la oye es quien está cerca (ver [cercaDePuerta]).
    sucesos.add(Suceso('puerta', numero: i, aMi: identical(quien, yo)));
  }

  /// Se oye desde donde está este jugador.
  bool cercaDePuerta(int i) => yo.alto < 1.6 && sqrt(pow(yo.x - puertasCasa[i].cx, 2) + pow(yo.z - puertasCasa[i].cz, 2)) < 5;

  /// Metido en el closet con las puertas cerradas: nadie sabe que está ahí.
  bool escondido(Boxeador b) => casa && puertaCerrada(puertaCloset) && enElCloset(b.x, b.z, b.alto);

  /// Lo que dice quien lleva el reloj: si hace rato que aquí nadie las toca y no coinciden, vale lo suyo.
  void puertasDeRed(int suyas) {
    if (_quietas < 3) return;
    for (var i = 0; i < puertasCasa.length; i++) {
      if ((suyas ^ cerradas) & 1 << i != 0) _ponerPuerta(i, suyas & 1 << i == 0);
    }
  }
}

/// La máquina en La Casa: busca por todos lados, y cuando ve a alguien va por él.
class _Buscadora {
  _Buscadora(this.c, this.b);
  final Combate c;
  final Boxeador b;

  /// A dónde va, los sitios que le faltan para llegar, y cuánto falta para volver a pensarlo.
  V3? _meta;
  List<int> _ruta = const [];
  double _piensa = 0;

  /// Dónde vio al otro por última vez, y hace cuánto que no avanza.
  V3? _visto;
  double _atascada = 0;
  V3 _antes = V3.cero;

  static V3 _pies(Boxeador b) => V3(b.x, b.alto, b.z);

  /// Lo ve si está cerca o por delante: a la espalda no tiene ojos.
  bool _loVe(Boxeador o) {
    final dx = o.x - b.x, dz = o.z - b.z, d = sqrt(dx * dx + dz * dz);
    return d < _veMaquina && (d < 3 || sin(b.giro) * dx + cos(b.giro) * dz > -.1 * d) && c.seVen(b, o);
  }

  /// Da un paso en la búsqueda. false: tiene al otro enfrente, que pelee.
  bool paso(double dt, Boxeador otro) {
    if (b.accion == Accion.muro) return true;
    if (b._encara) {
      _visto = _pies(otro);
      _ruta = const [];
      _meta = null;
      return false;
    }
    c.bloquear(b, false);
    // De los que ve, el que tenga más cerca (que puede no ser el que mira).
    if (otro.enPie && _loVe(otro)) {
      _visto = _pies(otro);
      if (_meta == null || (_meta! - _visto!).largo > 1.2) _irA(_visto!);
    }
    final p = _pies(b);
    _piensa -= dt;
    _atascada = (p - _antes).largo > .5 ? 0 : _atascada + dt;
    if (_atascada == 0) _antes = p;
    if (_meta == null || _piensa <= 0 || _atascada > 1.6 || (_meta! - p).largo < .7) {
      if (_atascada > 1.6 || (_visto != null && (_visto! - p).largo < 1.2)) _visto = null;
      _atascada = 0;
      _irA(_visto ?? sitiosCasa[c.alAzar(sitiosCasa.length)]);
    }
    b.quiereCorrer = c.correr && _visto != null && b.energia > (b.corriendo ? 45 : 65);
    _andar(p);
    return true;
  }

  void _irA(V3 m) {
    _meta = m;
    _ruta = rutaCasa(_pies(b), m);
    _piensa = 9;
  }

  void _andar(V3 p) {
    final m = _meta!;
    if (caminoCasa(p, m)) {
      _ruta = const [];
    } else {
      // Se salta los sitios intermedios a los que ya puede ir derecho.
      while (_ruta.length > 1 && caminoCasa(p, sitiosCasa[_ruta[1]])) {
        _ruta = _ruta.sublist(1);
      }
      if (_ruta.length > 1 && _ruta[0] == sitioTrepa && _ruta[1] == sitioPlaca && p.z > czAlero - 1.4 && (p.x - sitiosCasa[sitioTrepa].x).abs() < .7) {
        if (c.treparMuro(b)) {
          _ruta = _ruta.sublist(1);
          return;
        }
        return c.moverHacia(b, 0, 1);
      }
      // De la placa se baja caminando.
      if (_ruta.length > 1 && _ruta[0] == sitioPlaca && _ruta[1] == sitioTrepa && (sitiosCasa[sitioPlaca] - p).largo < .8) _ruta = _ruta.sublist(1);
      if (_ruta.length > 1 && (sitiosCasa[_ruta[0]] - p).largo < .35) _ruta = _ruta.sublist(1);
    }
    final a = _ruta.isEmpty ? m : sitiosCasa[_ruta.first], dx = a.x - p.x, dz = a.z - p.z, l = max(.01, sqrt(dx * dx + dz * dz)), v = min(1.0, l * 4);
    // Una puerta cerrada en el camino: la abre.
    final i = c.puertaCerca(b);
    if (i != null && c.puertaCerrada(i) && hojasCasa[i].corta(V3(p.x, p.y + 1, p.z), V3(a.x, p.y + 1, a.z), .12) != null) c.moverPuerta(b);
    c.moverHacia(b, dx / l * v, dz / l * v);
  }
}
