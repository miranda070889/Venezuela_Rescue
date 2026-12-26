part of '../combate.dart';

/// Lo que un teléfono les avisa a los demás (el número viaja en línea). Con sus tres datos:
/// - caida: a quién tumbaron, quién (su puesto + 1; 0: nadie);
/// - robo: quién se quedó con las gemas, de quién eran, cuántas (lo dice quien lleva la partida);
/// - guarda: quién quiere guardar; guardo: quién guardó, cuántas (ídem);
/// - especial: a quién, si lo mata;
/// - tranca y fuerza: qué puerta;
/// - voto: quién, a quién (+1; 0: a nadie), en qué round;
/// - frase: quién, cuál, de quién habla (+1);
/// - veredicto: en qué round, a quién sacaron (+1; 0: a nadie), cuántos votos (ídem);
/// - fin: cómo terminó (+1) (ídem).
enum QueAviso { caida, robo, guarda, guardo, especial, tranca, fuerza, voto, frase, veredicto, fin }

typedef AvisoImpostor = ({QueAviso que, int a, int b, int c});

enum SitioGema { piso, cofre, bolso }

class Gema {
  Gema(this.id, this.color, this.x, this.z, this.piso) : y = alturaDePiso(x, z, piso);
  final int id;
  final ColorGema color;
  double x, y, z;
  int piso;
  SitioGema sitio = SitioGema.piso;

  /// En el bolso de quién (su puesto).
  int dueno = -1;

  void enElBolso(int p) {
    sitio = SitioGema.bolso;
    dueno = p;
  }

  void enElPiso(double x, double z, int piso) {
    sitio = SitioGema.piso;
    dueno = -1;
    this
      ..x = x
      ..z = z
      ..piso = piso
      ..y = alturaDePiso(x, z, piso);
  }
}

/// Dónde está el cofre: en el garage de la casa gris, metido debajo de la escalera (se entra por detrás de la baranda, así
/// que desde la calle no se ve quién guarda). Y lo que ocupa.
const cofreX = 3.12, cofreZ = 8.95, _radioCofre = .62;

/// La partida del Impostor, sobre las reglas de la calle y en La Casa. Todos se pueden pegar y matar como siempre; lo de
/// más está aquí. Quien lleva el reloj reparte las gemas, cuenta los votos y dice quién ganó; lo de cada peleador lo
/// sigue decidiendo su teléfono.
class CombateImpostor extends Combate {
  CombateImpostor({required super.mio, required List<Peleador> rivales, required this.semillaPartida, super.puesto, super.remoto, super.miHabilidad, List<Habilidad?> habilidades = const [], List<Atuendo> ropas = const []})
    : assert(rivales.length + 1 >= minJugadores && rivales.length < maxJugadores),
      super(
        suyo: rivales.first,
        mas: rivales.sublist(1),
        suHabilidad: habilidades.firstOrNull,
        masHabilidades: habilidades.skip(1).toList(),
        semilla: remoto ? null : semillaPartida,
        correr: true,
        casa: true,
        objetos: Objetos(semillaPartida),
      ) {
    final n = todos.length, azar = Random(semillaPartida + 3), sitios = repartirGemas(gemasPara(n), semillaPartida);
    final colores = [for (var i = 0; i < sitios.length; i++) ColorGema.values[i % ColorGema.values.length]]..shuffle(azar);
    gemas = [for (final (i, (x, z, piso)) in sitios.indexed) Gema(i, colores[i], x, z, piso)];
    impostor = todos[impostorDe(n, semillaPartida)];
    misiones = misionesDe(yo.puesto, semillaPartida, colores);
    if (ropas.length == n) _pistas = pistasDe(ropas, impostor.puesto, yo.puesto, semillaPartida);
  }

  final int semillaPartida;
  late final List<Gema> gemas;
  late final Boxeador impostor;
  bool get soyImpostor => identical(yo, impostor);

  /// Lo que hay que mandar, y si hay que mandar ya cómo está todo (ver [foto]).
  final avisosPorMandar = <AvisoImpostor>[];
  bool cambio = false;

  /// Cómo terminó.
  FinImpostor? fin;

  /// Los que ya no juegan (sus puestos), a quiénes sacaron votando, y de quiénes lo sabe este jugador: de una muerte solo
  /// se entera el que la ve, o todos al terminar el round.
  final muertos = <int>{}, expulsados = <int>{}, sabidos = <int>{};
  double _reloj2 = 0;

  /// En qué round murió cada uno: el cuerpo se queda ahí hasta que se acaba la votación.
  final _murio = <int, int>{};
  bool seDibuja(Boxeador b) => !b.fuera || (!b.desconectado && !expulsados.contains(b.puesto) && _murio[b.puesto] == asalto);

  @override
  bool get trio => true;

  /// Aquí hay que recorrer toda la urbanización: se corre más y cansa menos.
  @override
  double get rapidezCorrer => rapidezImpostor;
  @override
  double get gastoCorrer => gastoImpostor;

  /// Siempre se puede pegar, abrir y agarrar, aunque quede uno solo de pie.
  @override
  bool get peleando => fase == Fase.pelea;

  @override
  void paso(double dt) {
    _reloj2 += dt;
    super.paso(dt);
    _especiales(dt);
    _trancas(dt);
    if (fase != Fase.fin && _reparte) _juez(dt);
    if (fase == Fase.pelea) _misMisiones(dt);
    for (final b in todos) {
      if (b.fuera && !sabidos.contains(b.puesto) && (identical(b, yo) || yo.fuera || (Combate._entre(yo, b) < 12 && seVen(yo, b)))) sabidos.add(b.puesto);
    }
  }

  // --- El reloj -------------------------------------------------------------------------------

  /// Votando: todavía no se cuentan los votos.
  bool get votando => fase == Fase.descanso && restante > segundosVeredicto;

  @override
  void _reloj(double dt) {
    if (fase == Fase.fin) return;
    restante = max(0, restante - dt);
    if (restante > 0 || !anfitrion) return;
    switch (fase) {
      case Fase.presentacion:
        cambiarFase(Fase.pelea, 1, segundosAsalto);
      case Fase.pelea:
        cambiarFase(Fase.descanso, asalto, segundosVoto + segundosVeredicto);
      case Fase.descanso:
        asalto >= rondas ? _acabar(FinImpostor.tiempo) : cambiarFase(Fase.pelea, asalto + 1, segundosAsalto);
      case Fase.fin:
    }
  }

  @override
  void cambiarFase(Fase f, int a, double r) {
    final nueva = f != fase || a != asalto;
    if (nueva && fase != Fase.fin && f == Fase.descanso) {
      if (yo.enPie && !yo.fuera && !_meTumbaron) _avanza(TipoMision.invicto);
      votos.clear();
      charla.clear();
      veredicto = null;
      sabidos.addAll(muertos);
    }
    if (nueva && f == Fase.pelea) {
      _meTumbaron = false;
      _visto.clear();
    }
    super.cambiarFase(f, a, r);
  }

  /// El que tumban se queda ahí diez segundos, y entonces se para (si le alcanzó) o no se para más.
  @override
  void _enLona(Boxeador b) {
    final n = min(10, b.tAccion.floor());
    if (n > b.conteo) {
      b.conteo = n;
      sucesos.add(Suceso('conteo', numero: n, aMi: identical(b, yo), quien: b));
    }
    if (b.resucita && b.tAccion > 1.1) return _pararse(b);
    if (b.tAccion < segundosEnPiso) return;
    b.sePara && b.levanta >= 1 ? _pararse(b) : b.accion = Accion.ko;
  }

  // --- Quién tumbó a quién, y las gemas -------------------------------------------------------

  /// El último que le pegó a cada uno, y cuándo.
  final _pego = <int, (int, double)>{};
  bool _meTumbaron = false;

  @override
  double _aplicar(Boxeador a, Boxeador d, Golpe g, bool cuerpo, Resultado r, double potencia, {Objeto? lanzado}) {
    if (r == Resultado.limpio) _pego[d.puesto] = (a.puesto, _reloj2);
    return super._aplicar(a, d, g, cuerpo, r, potencia, lanzado: lanzado);
  }

  @override
  void derribar(Boxeador d, {bool conConteo = false}) {
    super.derribar(d, conConteo: conConteo);
    if (identical(d, yo)) _meTumbaron = true;
    final p = _pego[d.puesto];
    _avisar(QueAviso.caida, d.puesto, p != null && _reloj2 - p.$2 < 4 ? p.$1 + 1 : 0);
  }

  List<Gema> bolsoDe(Boxeador b) => [for (final g in gemas) if (g.sitio == SitioGema.bolso && g.dueno == b.puesto) g];
  bool llevaGemas(Boxeador b) => gemas.any((g) => g.sitio == SitioGema.bolso && g.dueno == b.puesto);
  int get enElCofre => gemas.where((g) => g.sitio == SitioGema.cofre).length;

  bool cercaDelCofre(Boxeador b, [double margen = 0]) => b.alto < 1 && sqrt(pow(b.x - cofreX, 2) + pow(b.z - cofreZ, 2)) < 1.45 + margen && libreCasa(V3(b.x, b.alto + .9, b.z), V3(cofreX, b.alto + .75, cofreZ + .3));
  bool puedeGuardar(Boxeador b) => peleando && b.puedeActuar && !b.fuera && cercaDelCofre(b) && llevaGemas(b);
  bool guardar(Boxeador b) {
    if (!puedeGuardar(b)) return false;
    _reparte ? _guarda(b) : _avisar(QueAviso.guarda, b.puesto);
    return true;
  }

  void _guarda(Boxeador b) {
    final n = bolsoDe(b).length;
    if (n > 0 && cercaDelCofre(b, 1.2)) _avisar(QueAviso.guardo, b.puesto, n);
  }

  /// Las de [d] pasan a quien lo tumbó; sin nadie, se le caen ahí mismo.
  void _quitar(Boxeador d, Boxeador? por) {
    final l = bolsoDe(d);
    if (l.isEmpty) return;
    if (por != null && !por.fuera && !identical(por, d)) return _avisar(QueAviso.robo, por.puesto, d.puesto, l.length);
    for (final (k, g) in l.indexed) {
      final a = d.giro + k * 2.4;
      final (x, z) = _hastaDondeQuepa(d.x, d.z, d.x + sin(a) * .7, d.z + cos(a) * .7, d.alto);
      g.enElPiso(x, z, pisoDeCasa(d.alto));
    }
    cambio = true;
  }

  /// Cuánto lleva en el piso (o fuera) alguien con gemas en el bolso: si se perdió el aviso de quién lo tumbó, se le caen.
  final _sinDueno = <int, double>{};

  /// Lo que decide quien lleva la partida.
  void _juez(double dt) {
    if (fase == Fase.pelea) {
      for (final b in todos) {
        if (b.fuera || !b.enPie) {
          if (!llevaGemas(b)) {
            _sinDueno.remove(b.puesto);
          } else if ((_sinDueno[b.puesto] = (_sinDueno[b.puesto] ?? 0) + dt) > 1.8) {
            _quitar(b, null);
          }
          continue;
        }
        _sinDueno.remove(b.puesto);
        for (final g in gemas) {
          if (g.sitio != SitioGema.piso || (g.y - b.alto).abs() > .9 || pow(g.x - b.x, 2) + pow(g.z - b.z, 2) > .6) continue;
          if (!libreCasa(V3(b.x, b.alto + .9, b.z), V3(g.x, g.y + .4, g.z), cerradas: cerradas)) continue;
          _toma(g, b.puesto);
          cambio = true;
        }
      }
    }
    if (fase == Fase.descanso && veredicto == null) {
      final faltan = todos.where((b) => !b.fuera && !b.desconectado && !votos.containsKey(b.puesto));
      if (votando && faltan.isEmpty) {
        restante = segundosVeredicto;
      } else if (!votando) {
        final (quien, n) = contarVotos(votos.values);
        _avisar(QueAviso.veredicto, asalto, quien + 1, n);
        cambio = true;
      }
    }
    if (fase == Fase.pelea || (fase == Fase.descanso && restante < 2)) {
      if (_como() case final f?) _acabar(f);
    }
  }

  FinImpostor? _como() {
    if (impostor.fuera) return expulsados.contains(impostor.puesto) ? FinImpostor.expulsado : (impostor.desconectado && !muertos.contains(impostor.puesto) ? FinImpostor.abandono : FinImpostor.muerto);
    if (todos.every((b) => b.fuera || identical(b, impostor))) return FinImpostor.todos;
    if (enElCofre == gemas.length) return FinImpostor.cofre;
    if (bolsoDe(impostor).length >= gemasDelImpostor(gemas.length)) return FinImpostor.gemas;
    return null;
  }

  void _acabar(FinImpostor f) {
    if (fase == Fase.fin) return;
    _avisar(QueAviso.fin, f.index + 1);
  }

  void _alFin(FinImpostor f) {
    if (fase == Fase.fin) return;
    fin = f;
    cambio = true;
    for (final b in todos) {
      b.lugar = identical(b, impostor) == f.impostor ? 1 : 2;
    }
    terminar(soyImpostor == f.impostor ? Final.gana : Final.pierde, f.texto);
  }

  /// Una gema llega al bolso de [p].
  void _toma(Gema g, int p) {
    g.enElBolso(p);
    if (p != yo.puesto) return;
    sucesos.add(Suceso('gema', numero: g.color.index, aMi: true));
    _porColor();
  }

  void _porColor() {
    for (final m in misiones) {
      if (m.color case final k? when !m.lista) {
        m.lleva = max(m.lleva, bolsoDe(yo).where((g) => g.color == k).length.toDouble());
        if (m.lista) _premio();
      }
    }
  }

  @override
  void _finales() {
    if (fase == Fase.fin) return;
    for (final b in todos) {
      if (!b.fuera && (b.accion == Accion.ko || b.desconectado)) eliminar(b);
    }
  }

  @override
  void eliminar(Boxeador b) {
    if (b.fuera) return;
    if (!b.desconectado) muertos.add(b.puesto);
    _murio[b.puesto] = asalto;
    if (_reparte && b.desconectado) _quitar(b, null);
    super.eliminar(b);
  }

  /// Se le trancó la red y volvió: si ya estaba muerto, sigue muerto.
  @override
  void regresar(Boxeador b) {
    if (muertos.contains(b.puesto)) {
      b.desconectado = false;
      return pasarReloj();
    }
    super.regresar(b);
  }

  /// Aquí no hay jueces.
  @override
  void decidir() {}

  // --- El ataque especial ---------------------------------------------------------------------

  /// Cuánto falta para poder usarlo, y en qué round mató con él.
  double faltaEspecial = 0;
  int _matoEn = 0;
  bool get yaMato => _matoEn == asalto;
  double get faltaGracia => fase == Fase.pelea ? max(0, graciaEspecial - (segundosAsalto - restante)) : graciaEspecial;
  final _enCamino = <(double, Boxeador, Boxeador, bool)>[];

  /// A quién alcanzaría ahora [b].
  Boxeador? victimaDe(Boxeador b) {
    if (!identical(b, impostor) || b.fuera || !peleando || !b.puedeActuar || b.manco || b.golpe != null || b.conCaja || sujeto(b)) return null;
    final l = [for (final o in todos) if (!identical(o, b) && o.enPie && !o.fuera && Combate._entre(b, o) < alcanceEspecial && (o.alto - b.alto).abs() < .5 && sinEstorbo(b, o)) o];
    return l.isEmpty ? null : l.reduce((p, q) => Combate._entre(b, p) <= Combate._entre(b, q) ? p : q);
  }

  bool puedeEspecial(Boxeador b) => faltaEspecial <= 0 && !yaMato && faltaGracia <= 0 && victimaDe(b) != null;

  bool especial(Boxeador b) {
    if (!puedeEspecial(b)) return false;
    final v = victimaDe(b)!, mata = _azar.nextDouble() < chanceEspecial;
    faltaEspecial = esperaEspecial;
    if (mata) _matoEn = asalto;
    _avisar(QueAviso.especial, v.puesto, mata ? 1 : 0);
    return true;
  }

  /// Se ve como un volado: el que mire de lejos no sabe cuál fue.
  void _sale(Boxeador v, bool mata) {
    final b = impostor, g = b.suVolado;
    if (!b.enPie || b.fuera) return;
    b
      ..accion = Accion.libre
      ..golpe = g
      ..tGolpe = 0
      ..alCuerpo = false
      ..resuelto = true
      ..enCola = null
      ..sinGolpear = 0
      ..objetivo = v
      ..blanco = v;
    sucesos.add(Suceso('lanza', aMi: identical(v, yo), golpe: g, quien: v, de: b));
    _enCamino.add((g.impacto / max(.3, b.ritmo), b, v, mata));
  }

  void _especiales(double dt) {
    faltaEspecial = max(0, faltaEspecial - dt);
    for (var i = _enCamino.length - 1; i >= 0; i--) {
      final (t, b, v, mata) = _enCamino[i];
      if (t > dt) {
        _enCamino[i] = (t - dt, b, v, mata);
        continue;
      }
      _enCamino.removeAt(i);
      if (fase != Fase.pelea || !v.enPie || v.fuera) continue;
      _mostrar(v, b.suVolado, false, mata ? Resultado.limpio : Resultado.esquivado, mata ? 6 : 0, de: b);
      if (identical(b, yo)) sucesos.add(Suceso(mata ? 'mato' : 'fallo', aMi: true));
      if (identical(v, yo) && !mata) sucesos.add(const Suceso('salvado', aMi: true));
      // Lo decide el teléfono del que lo recibe, como cualquier golpe.
      if (mata && (!remoto || identical(v, yo))) {
        _pego[v.puesto] = (b.puesto, _reloj2);
        noquear(v);
      }
    }
  }

  // --- Las puertas trancadas ------------------------------------------------------------------

  /// La que está trancada y cuánto le queda; cuánto falta para trancar otra, y los toques que lleva este jugador.
  int? puertaTranca;
  double faltaTranca = 0, _otraTranca = 0;
  final toques = <int, int>{};

  @override
  bool trancada(int i) => puertaTranca == i;

  bool puedeTrancar(Boxeador b) => identical(b, impostor) && puertaTranca == null && _otraTranca <= 0 && _paraTrancar(b) != null;
  int? _paraTrancar(Boxeador b) {
    final i = puertaCerca(b);
    return i == null || (!puertaCerrada(i) && puertaTrancada(i)) ? null : i;
  }

  bool trancar(Boxeador b) {
    if (!puedeTrancar(b)) return false;
    _avisar(QueAviso.tranca, _paraTrancar(b)!);
    return true;
  }

  /// Un empujón a la puerta trancada: con [toquesPuerta] se abre. El impostor la abre de una vez.
  bool forzar(Boxeador b) {
    final i = puertaCerca(b);
    if (i == null || !trancada(i)) return false;
    toques[b.puesto] = (toques[b.puesto] ?? 0) + 1;
    if (identical(b, impostor) || toques[b.puesto]! >= toquesPuerta) _avisar(QueAviso.fuerza, i);
    return true;
  }

  /// Como [moverPuerta], y cuenta para la misión.
  bool puerta(Boxeador b) {
    final i = puertaCerca(b);
    if (!moverPuerta(b)) return false;
    if (identical(b, yo) && puertaCerrada(i!)) _avanza(TipoMision.puertas);
    return true;
  }

  void _trancas(double dt) {
    _otraTranca = max(0, _otraTranca - dt);
    if (puertaTranca == null || (faltaTranca -= dt) > 0) return;
    puertaTranca = null;
    toques.clear();
  }

  // --- La votación ----------------------------------------------------------------------------

  /// A quién votó cada uno (su puesto; -1: a nadie), lo que se ha dicho (quién, qué, de quién), y a quién sacaron.
  final votos = <int, int>{};
  final charla = <(int, int, int)>[];
  ({int quien, int votos})? veredicto;
  int _juzgado = 0;

  /// El más votado (-1: nadie, si hay empate o ganó no sacar a nadie), y con cuántos.
  static (int, int) contarVotos(Iterable<int> votos) {
    final n = <int, int>{};
    for (final v in votos) {
      n[v] = (n[v] ?? 0) + 1;
    }
    if (n.isEmpty) return (-1, 0);
    final mas = n.values.reduce(max), l = [for (final e in n.entries) if (e.value == mas) e.key];
    return l.length > 1 || l.first < 0 ? (-1, mas) : (l.first, mas);
  }

  bool puedeVotar(Boxeador b) => votando && !b.fuera && !votos.containsKey(b.puesto);

  void votar(Boxeador b, Boxeador? a) {
    if (puedeVotar(b) && !(a?.fuera ?? false)) _avisar(QueAviso.voto, b.puesto, (a?.puesto ?? -1) + 1, asalto);
  }

  double _callado = 0;

  void decir(Boxeador b, int frase, [Boxeador? de]) {
    if (fase != Fase.descanso || b.fuera || (fraseConNombre(frase) && de == null)) return;
    // Que nadie llene la pantalla.
    if (identical(b, yo)) {
      if (_reloj2 < _callado) return;
      _callado = _reloj2 + 1.2;
    }
    _avisar(QueAviso.frase, b.puesto, frase, (de?.puesto ?? -1) + 1);
  }

  void _juzgar(int ronda, int quien, int n) {
    if (ronda <= _juzgado) return;
    _juzgado = ronda;
    if (ronda == asalto) veredicto = (quien: quien, votos: n);
    sucesos.add(Suceso('veredicto', numero: quien, aMi: true));
    if (quien < 0 || quien >= todos.length) return;
    final b = todos[quien];
    if (_reparte) _quitar(b, null);
    expulsados.add(quien);
    sabidos.add(quien);
    muertos.add(quien);
    eliminar(b);
  }

  // --- Las misiones ---------------------------------------------------------------------------

  /// Las de este jugador. Las del impostor son para disimular: no dan pistas.
  late final List<Mision> misiones;
  List<String> _pistas = const [];

  /// Las que ya se ganó.
  final pistas = <String>[];
  final _visto = <int>{};

  void _avanza(TipoMision t, [double cuanto = 1]) {
    for (final m in misiones) {
      if (m.tipo != t || m.lista) continue;
      m.lleva = min(m.meta.toDouble(), m.lleva + cuanto);
      if (m.lista) _premio();
    }
  }

  void _premio() {
    final si = !soyImpostor && pistas.length < _pistas.length;
    if (si) pistas.add(_pistas[pistas.length]);
    sucesos.add(Suceso('mision', aMi: true, numero: si ? 1 : 0));
  }

  void _misMisiones(double dt) {
    if (yo.fuera) return;
    if (escondido(yo)) _avanza(TipoMision.closet, dt);
    final sitio = yo.alto > 5 && yo.x > cxIzqF && yo.x < cxDerF && yo.z > czAlero ? 1 : yo.alto > 1 ? 0 : yo.x > cxPuerta && yo.x < cxMed0 && yo.z > czDentro && yo.z < czGarage ? 2 : yo.x > -.6 && yo.x < dxDer && yo.z > dzNicho && yo.z < dzCocina ? 3 : 0;
    if (sitio > 0 && _visto.add(sitio)) {
      for (final m in misiones) {
        if (m.tipo == TipoMision.visita && !m.lista) {
          m.lleva = _visto.length.toDouble();
          if (m.lista) _premio();
        }
      }
    }
  }

  // --- La red ---------------------------------------------------------------------------------

  /// Pasa aquí, y se les dice a los demás.
  void _avisar(QueAviso que, [int a = 0, int b = 0, int c = 0]) {
    if (remoto) avisosPorMandar.add((que: que, a: a, b: b, c: c));
    aviso((que: que, a: a, b: b, c: c), yo);
  }

  /// También la llama la red. [de]: quién lo dice.
  void aviso(AvisoImpostor q, Boxeador de) {
    Boxeador? quien(int n) => n >= 0 && n < todos.length ? todos[n] : null;
    final (:que, :a, :b, :c) = q;
    final suyo = !remoto || identical(quien(a), de), manda = !remoto || identical(todos.where((k) => !k.desconectado).firstOrNull, de);
    switch (que) {
      case QueAviso.caida when suyo:
        final d = quien(a), por = quien(b - 1);
        if (d == null) return;
        if (identical(por, yo) && !identical(d, yo)) _avanza(TipoMision.noquea);
        if (_reparte) _quitar(d, por);
      case QueAviso.robo when manda:
        final gana = quien(a), pierde = quien(b);
        if (gana == null || pierde == null) return;
        for (final g in bolsoDe(pierde)) {
          g.enElBolso(gana.puesto);
        }
        cambio = true;
        if (identical(gana, yo)) {
          sucesos.add(Suceso('robo', numero: c, aMi: true));
          _avanza(TipoMision.roba);
          _porColor();
        }
        if (identical(pierde, yo)) sucesos.add(Suceso('robado', numero: c, aMi: true));
      case QueAviso.guarda when suyo:
        if (_reparte) _guarda(de);
      case QueAviso.guardo when manda:
        final k = quien(a);
        if (k == null) return;
        for (final g in bolsoDe(k)) {
          g
            ..sitio = SitioGema.cofre
            ..dueno = -1;
        }
        cambio = true;
        if (identical(k, yo)) _avanza(TipoMision.guarda, b.toDouble());
        sucesos.add(Suceso('guardo', numero: b, aMi: identical(k, yo), quien: k));
      case QueAviso.especial when !remoto || identical(de, impostor):
        if (quien(a) case final v?) _sale(v, b == 1);
      case QueAviso.tranca when (!remoto || identical(de, impostor)) && a >= 0 && a < puertasCasa.length:
        _ponerPuerta(a, false);
        _quietas = 0;
        puertaTranca = a;
        faltaTranca = segundosTranca;
        _otraTranca = segundosTranca + esperaTranca;
        toques.clear();
        cambio = true;
        if (identical(de, yo) && soyImpostor) sucesos.add(const Suceso('tranca', aMi: true));
      case QueAviso.fuerza when a == puertaTranca:
        puertaTranca = null;
        toques.clear();
        _ponerPuerta(a, true, quien: de);
        cambio = true;
      case QueAviso.voto when suyo && fase == Fase.descanso && c == asalto:
        if (quien(a) case final k? when !k.fuera) votos.putIfAbsent(a, () => b - 1);
      case QueAviso.frase when suyo && b >= 0 && b < frases.length:
        charla.add((a, b, c - 1));
        if (charla.length > 30) charla.removeAt(0);
      case QueAviso.veredicto when manda:
        _juzgar(a, b - 1, c);
      case QueAviso.fin when manda:
        if (a > 0 && a <= FinImpostor.values.length) _alFin(FinImpostor.values[a - 1]);
      case _:
    }
  }

  static const _cabecera = 5;

  /// Cómo está todo, para que los demás lo corrijan si algo no les llegó.
  List<int> foto() => [
    fin == null ? 0 : fin!.index + 1, _juzgado, (veredicto?.quien ?? -1) + 1, (puertaTranca ?? -1) + 1, (max(0, faltaTranca) * 10).round(), //
    for (final g in gemas)
      ...switch (g.sitio) {
        SitioGema.piso => [0, (g.x * 100).round(), (g.z * 100).round(), g.piso],
        SitioGema.cofre => [1],
        SitioGema.bolso => [2 + g.dueno],
      },
  ];

  void leerFoto(List<int> l) {
    if (l.length < _cabecera || fase == Fase.fin) return;
    var k = _cabecera;
    for (final g in gemas) {
      if (k >= l.length) break;
      final v = l[k++];
      if (v == 0) {
        if (k + 3 > l.length) break;
        final x = l[k] / 100, z = l[k + 1] / 100, piso = l[k + 2].clamp(0, 2);
        k += 3;
        if (g.sitio != SitioGema.piso || (g.x - x).abs() > .02 || (g.z - z).abs() > .02 || g.piso != piso) g.enElPiso(x, z, piso);
      } else if (v == 1) {
        g
          ..sitio = SitioGema.cofre
          ..dueno = -1;
      } else if (g.sitio != SitioGema.bolso || g.dueno != v - 2) {
        _toma(g, (v - 2).clamp(0, todos.length - 1));
      }
    }
    final t = l[3] - 1;
    if (t < 0) {
      // Recién trancada por este teléfono: puede que todavía no lo sepa.
      if (puertaTranca != null && faltaTranca < segundosTranca - 3) puertaTranca = null;
    } else if (t < puertasCasa.length && _quietas > 1) {
      if (puertaTranca != t) _ponerPuerta(t, false);
      puertaTranca = t;
      faltaTranca = l[4] / 10;
    }
    if (l[1] > _juzgado && l[1] == asalto) _juzgar(l[1], l[2] - 1, 0);
    if (l[0] > 0 && l[0] <= FinImpostor.values.length) _alFin(FinImpostor.values[l[0] - 1]);
  }

  /// Uno se cansa más si nadie lo ve: nadie se mete dentro del cofre.
  @override
  void _cuerpo(Boxeador b, double dt) {
    super._cuerpo(b, dt);
    if (b.alto > 1 || b.fuera || (remoto && !identical(b, yo))) return;
    final dx = b.x - cofreX, dz = b.z - cofreZ, d = sqrt(dx * dx + dz * dz);
    if (d >= _radioCofre) return;
    b
      ..x = cofreX + (d < .01 ? -_radioCofre : dx / d * _radioCofre)
      ..z = cofreZ + (d < .01 ? 0 : dz / d * _radioCofre);
    _dentroCasa(b);
  }
}

/// Las máquinas del Impostor, para practicar: buscan gemas, las guardan, se defienden y votan. La que es impostor, además,
/// caza al que encuentre solo.
class MaquinaImpostor {
  MaquinaImpostor(this.c, this.b) : _pelea = Maquina(c, quien: b, nivel: .5), _anda = _Buscadora(c, b);
  final CombateImpostor c;
  final Boxeador b;
  final Maquina _pelea;
  final _Buscadora _anda;

  /// Cuánto le dura la rabia, y cuánto sospecha de cada uno.
  double _rabia = 0;
  final _sospecha = <int, double>{};
  double _vota = 0;
  int _ronda = 0;
  V3? _meta;
  double _insiste = 0, _quieta = 0;
  V3 _antes = V3.cero;
  Boxeador? _yaVi;

  bool get _mala => identical(b, c.impostor);

  void paso(double dt) {
    if (b.fuera || c.fase == Fase.fin) return;
    if (c.fase == Fase.descanso) return _votar(dt);
    if (!b.enPie || c.fase != Fase.pelea) return _pelea.paso(dt);
    _mirar();
    if (b.tSacudida < dt * 1.5) {
      final p = c._pego[b.puesto];
      if (p != null) _sospecha[p.$1] = (_sospecha[p.$1] ?? 0) + .15;
      _rabia = max(_rabia, 7);
    }
    _rabia -= dt;
    final o = c.blancoDe(b), cerca = o.enPie && !o.fuera && c.seVen(b, o) ? Combate._entre(b, o) : 99.0;
    if (cerca < 5 && _rabia <= 0 && c.azar() < dt * (_mala ? .22 : (c.llevaGemas(o) && !c.llevaGemas(b) ? .06 : .012))) _rabia = 9;
    if (_mala && cerca < alcanceEspecial && c.azar() < dt * .8 && c.especial(b)) return;
    if (_mala && c.azar() < dt * .06) c.trancar(b);
    if (_rabia > 0 && cerca < 9) return _pelea.paso(dt);
    _hacer(dt);
  }

  /// Si vio el ataque especial, ya sabe quién es.
  void _mirar() {
    for (final (_, a, v, _) in c._enCamino) {
      if (identical(v, _yaVi) || _mala) continue;
      if (identical(v, b) || (Combate._entre(b, v) < 9 && c.seVen(b, v))) _sospecha[a.puesto] = (_sospecha[a.puesto] ?? 0) + (identical(v, b) ? 3 : .8);
      _yaVi = v;
    }
  }

  void _votar(double dt) {
    c.mover(b, 0, 0);
    if (_ronda != c.asalto) {
      _ronda = c.asalto;
      _vota = 2 + 9 * c.azar();
      _yaVi = null;
    }
    if ((_vota -= dt) > 0 || !c.puedeVotar(b)) return;
    final l = [for (final o in c.todos) if (!identical(o, b) && !o.fuera) o];
    if (l.isEmpty) return;
    double nota(Boxeador o) => (_sospecha[o.puesto] ?? 0) + .5 * c.azar();
    final notas = {for (final o in l) o: nota(o)}, peor = l.reduce((p, q) => notas[p]! >= notas[q]! ? p : q), si = notas[peor]! > .42;
    c.decir(b, si ? ((_sospecha[peor.puesto] ?? 0) > 2 ? 1 : 0) : (c.azar() < .5 ? 5 : 7), si ? peor : null);
    c.votar(b, si ? peor : null);
  }

  /// Va por una gema que vea, al cofre si ya lleva, o a explorar.
  void _hacer(double dt) {
    if (b.accion == Accion.muro) return;
    c.bloquear(b, false);
    if (!_mala && c.guardar(b)) _meta = null;
    if (c.puertaCerca(b) case final i? when c.trancada(i) && c.azar() < dt * 4) c.forzar(b);
    final p = _Buscadora._pies(b);
    _insiste -= dt;
    _quieta = (p - _antes).largo > .5 ? 0 : _quieta + dt;
    if (_quieta == 0) _antes = p;
    final ve = [for (final g in c.gemas) if (g.sitio == SitioGema.piso && (V3(g.x, g.y, g.z) - p).largo < 14 && libreCasa(V3(p.x, p.y + 1.5, p.z), V3(g.x, g.y + .4, g.z), rejas: false, cerradas: c.cerradas)) V3(g.x, g.y, g.z)];
    ve.sort((q, r) => (q - p).largo.compareTo((r - p).largo));
    if (_meta == null || _insiste <= 0 || _quieta > 1.8 || (_meta! - p).largo < .5 || (ve.isNotEmpty && (ve.first - _meta!).largo > .3 && _quieta < 1.8 && _insiste < 40)) {
      final n = c.bolsoDe(b).length;
      final V3 a;
      if (ve.isNotEmpty && _quieta < 1.8) {
        a = ve.first;
      } else if (!_mala && n > 0 && (n > 1 || c.azar() < .4) && _quieta < 1.8) {
        a = const V3(3.05, cyGarage, 9.85);
      } else {
        a = sitiosCasa[c.alAzar(sitiosCasa.length)];
      }
      _quieta = 0;
      _meta = a;
      _insiste = 45;
      _anda._irA(a);
    }
    b.quiereCorrer = b.energia > (b.corriendo ? 30 : 60);
    _anda._andar(p);
  }
}
