part of '../pantalla_boxeo.dart';

/// El Impostor: se escoge peleador como en Street Fight (con su misma ropa), se arma la sala y se juega en La Casa.
class PantallaImpostor extends PantallaBoxeo {
  const PantallaImpostor({super.key, this.red, super.sonido, super.alSalir, super.retratos}) : super(modalidad: Modalidad.calle);

  /// Para jugar en línea (null: solo práctica).
  final ConexionImpostor? red;

  @override
  State<PantallaBoxeo> createState() => PantallaImpostorState();
}

class PantallaImpostorState extends PantallaBoxeoState {
  ConexionImpostor? get _red => (widget as PantallaImpostor).red;
  SalaImpostor? _sala;

  /// La última en la que se jugó: para volver con el mismo grupo.
  String? _codigo;
  List<MaquinaImpostor> _bots = const [];

  /// En línea, cuando la sala se completó con máquinas: quien reparte los mensajes, y las que lleva este teléfono.
  Cruce? _cruce;
  List<TelefonoMaquina> _maquinasEnLinea = const [];
  bool _turno = false;

  /// Cómo se llama cada uno, por su puesto.
  List<String> _nombres = const [];

  /// Se está viendo la tarjeta del papel, a quién se tiene marcado para votar, y a quién mira el que ya no juega.
  bool _verPapel = false, _estabaFuera = false, _yaEmpezo = false;
  int? _marcado;
  int _rondaVista = 0;
  Boxeador? _miro;
  String _nota = '';
  double _notaT = 0;

  CombateImpostor? get _k => switch (_c) {
    final CombateImpostor k => k,
    _ => null,
  };
  @visibleForTesting
  SalaImpostor? get sala => _sala;

  // --- Escoger y la sala ----------------------------------------------------------------------

  /// Siempre es en La Casa: no hay lugar que escoger.
  @override
  List<int> get _grupos => const [_grupoPoder, 0, _grupoMono, _grupoCamisa, 1, _grupoCabezal, 2, 3, 4, 5];

  @override
  List<Widget> _botonesDeJugar() {
    final hay = _red?.disponible ?? false;
    return [
      Flexible(child: _BotonAncho(key: const Key('impostor_practicar'), texto: 'Practicar', icono: Icons.smart_toy, color: _fucsia, alTocar: practicar)),
      const SizedBox(width: 10),
      Flexible(child: _BotonAncho(key: const Key('impostor_buscar'), texto: hay ? 'Buscar sala' : 'Sin conexión', icono: hay ? Icons.public : Icons.wifi_off, color: _verde, alTocar: hay ? () => _entrarA((r, f) => r.cualquiera(f)) : null)),
      const SizedBox(width: 10),
      Flexible(child: _BotonAncho(key: const Key('impostor_codigo'), texto: hay ? 'Con código' : 'Sin conexión', icono: hay ? Icons.vpn_key : Icons.wifi_off, color: _azul, alTocar: hay ? _conCodigo : null)),
    ];
  }

  Future<void> _conCodigo() async {
    final t = await showDialog<String>(context: context, barrierColor: _velo, builder: (_) => const _DialogoCodigo());
    if (t == null || !mounted) return;
    await _entrarA((r, f) => t.isEmpty ? r.crear(f) : r.entrar(t, f));
  }

  Future<void> _entrarA(Future<SalaImpostor> Function(ConexionImpostor r, MiFicha f) como) async {
    if (_etapa != _Etapa.escoger) return;
    setState(() {
      _etapa = _Etapa.buscando;
      _error = null;
    });
    _guardarFicha();
    try {
      final s = await como(_red!, (peleador: peleadores[_cual].id, atuendo: _ropa[_cual].codigo, apodo: _registro.apodo, habilidad: _miHabilidad?.name ?? ''));
      if (!mounted || _etapa != _Etapa.buscando || _sala != null) return unawaited(s.salir());
      setState(() => _sala = s);
      final p = await s.empieza;
      if (!mounted || !identical(_sala, s)) return unawaited(p?.canal.salir());
      _sala = null;
      if (p == null) {
        return setState(() {
          _etapa = _Etapa.escoger;
          _error = 'La sala se cerró o la partida empezó sin ti. Entra otra vez.';
        });
      }
      _codigo = s.codigo;
      await _empezarEnLinea(p);
    } catch (e) {
      debugPrint('Impostor: $e');
      if (!mounted) return;
      setState(() {
        _sala = null;
        _etapa = _Etapa.escoger;
        _error = e is NoSePudo ? e.porque : 'No se pudo conectar. Revisa tu internet e intenta otra vez.';
      });
    }
  }

  @override
  Future<void> _cancelar() async {
    final s = _sala;
    setState(() {
      _sala = null;
      _etapa = _Etapa.escoger;
    });
    await s?.salir();
  }

  Future<void> _empezarSala({bool completa = false}) async {
    try {
      if (!await _sala!.empezar(completa: completa) && mounted) ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text('No se pudo empezar: revisa que sigan todos')));
    } catch (e) {
      debugPrint('Impostor: $e');
    }
  }

  @override
  Widget _verEscoger() => _etapa == _Etapa.buscando ? _verSala() : super._verEscoger();

  Widget _verSala() {
    final s = _sala;
    return FondoArena(
      modalidad: Modalidad.calle,
      child: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 760),
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _paneles), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white, width: 2)),
            child: s == null
                ? const SizedBox(height: 120, child: Center(child: CircularProgressIndicator(color: _oro)))
                : ValueListenableBuilder(
                    valueListenable: s.gente,
                    builder: (_, gente, _) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(s.abierta ? 'Sala abierta' : 'Sala con código', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                        Text(s.codigo, key: const Key('sala_codigo'), style: const TextStyle(color: _oro, fontSize: 38, height: 1.1, fontWeight: FontWeight.w900, letterSpacing: 8)),
                        Text('${gente.length} de $maxJugadores jugadores · desde $minConMaquinas se puede completar con la máquina', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 10),
                        Flexible(
                          child: SingleChildScrollView(
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                for (var i = 0; i < maxJugadores; i++) _enPuesto(i, i < gente.length ? gente[i] : null),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(child: _BotonAncho(key: const Key('sala_salir'), texto: 'Salir', icono: Icons.logout, color: _rojo, alTocar: () => unawaited(_cancelar()))),
                            const SizedBox(width: 12),
                            if (s.mando && gente.length < maxJugadores) ...[
                              Flexible(
                                flex: 2,
                                child: _BotonAncho(key: const Key('sala_completar'), texto: 'Completar con ${maxJugadores - gente.length} ${maxJugadores - gente.length == 1 ? 'máquina' : 'máquinas'}', icono: Icons.smart_toy, color: _fucsia, alTocar: gente.length < minConMaquinas ? null : () => unawaited(_empezarSala(completa: true))),
                              ),
                              const SizedBox(width: 12),
                            ],
                            Flexible(
                              flex: 2,
                              child: s.mando
                                  ? _BotonAncho(key: const Key('sala_empezar'), texto: gente.length < minJugadores ? 'Faltan ${minJugadores - gente.length}' : 'Empezar con ${gente.length}', icono: Icons.play_arrow, color: _verde, alTocar: gente.length < minJugadores ? null : () => unawaited(_empezarSala()))
                                  : Text('Empieza cuando ${gente.isEmpty ? 'el anfitrión' : _comoSeLlama(gente.first.apodo, gente.first.peleador)} quiera', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  static String _comoSeLlama(String apodo, String peleador) => apodo.isEmpty ? peleadorDe(peleador).nombre : apodo;

  Widget _enPuesto(int i, EnSala? e) => Container(
    width: 220,
    height: 42,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    alignment: Alignment.centerLeft,
    decoration: BoxDecoration(color: e == null ? const Color(0x33000000) : const Color(0xff202c48), borderRadius: BorderRadius.circular(12), border: Border.all(color: e == null ? Colors.white24 : coloresBolso[i], width: 2)),
    child: Text(e == null ? 'Libre' : '${_comoSeLlama(e.apodo, e.peleador)}${e.soyYo ? ' (tú)' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: e == null ? Colors.white54 : Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
  );

  // --- Empezar --------------------------------------------------------------------------------

  /// Dos con el mismo nombre se numeran.
  static List<String> _distintos(List<String> l) => [
    for (final (i, n) in l.indexed) l.where((o) => o == n).length == 1 ? n : '$n ${l.sublist(0, i + 1).where((o) => o == n).length}',
  ];

  /// Contra las máquinas. [semilla]: para las pruebas.
  @visibleForTesting
  Future<void> practicar({int? semilla}) async {
    final azar = Random(semilla), s = semilla ?? azar.nextInt(1 << 30);
    final otros = [for (final p in peleadores) if (p != peleadores[_cual]) p]..shuffle(azar);
    final ropas = Atuendo.variosDistintos([_ropa[_cual], for (final _ in otros) _permitido(Atuendo.alAzar(azar))], azar.nextInt(1000));
    Habilidad cualquiera() => Habilidad.values[azar.nextInt(Habilidad.values.length)];
    _guardarFicha();
    final k = CombateImpostor(mio: peleadores[_cual], rivales: otros, semillaPartida: s, miHabilidad: _miHabilidad, habilidades: [for (final _ in otros) cualquiera()], ropas: ropas);
    await _arrancar(k, null, ropas, [_registro.apodo.isEmpty ? peleadores[_cual].nombre : _registro.apodo, for (final p in otros) p.nombre]);
  }

  Future<void> _empezarEnLinea(PartidaImpostor p) async {
    final personas = p.otros.length + 1, n = personas + p.maquinas, ropas = List.filled(n, _ropa[_cual]), nombres = List.filled(n, _registro.apodo.isEmpty ? peleadores[_cual].nombre : _registro.apodo);
    for (final o in p.otros) {
      ropas[o.puesto] = _permitido(Atuendo.leer(o.atuendo, Atuendo(o.puesto % 3, o.puesto % 3)));
      nombres[o.puesto] = _comoSeLlama(o.apodo, o.peleador);
    }
    final quien = List.filled(n, peleadores[_cual]), poder = List<Habilidad?>.filled(n, _miHabilidad);
    for (final o in p.otros) {
      quien[o.puesto] = peleadorDe(o.peleador);
      poder[o.puesto] = Habilidad.leer(o.habilidad);
    }
    // Las máquinas, iguales en todos los teléfonos: primero los peleadores que nadie escogió.
    final azar = Random(p.semilla + 71), libres = [for (final q in peleadores) if (!quien.take(personas).contains(q)) q]..shuffle(azar), todos = [...peleadores]..shuffle(azar);
    for (var i = personas; i < n; i++) {
      quien[i] = libres.isEmpty ? todos[i % todos.length] : libres.removeAt(0);
      poder[i] = Habilidad.values[azar.nextInt(Habilidad.values.length)];
      ropas[i] = _permitido(Atuendo.alAzar(azar));
      nombres[i] = 'Bot ${quien[i].nombre}';
    }
    final l = Atuendo.variosDistintos(ropas, p.semilla);
    CombateImpostor de(int yo) => CombateImpostor(mio: quien[yo], rivales: [for (var i = 0; i < n; i++) if (i != yo) quien[i]], semillaPartida: p.semilla, puesto: yo, remoto: true, miHabilidad: poder[yo], habilidades: [for (var i = 0; i < n; i++) if (i != yo) poder[i]], ropas: l);
    final k = de(p.puesto);
    if (p.maquinas == 0) return _arrancar(k, EnlaceImpostor(k, p.canal), l, nombres);
    final maquinas = [for (var i = personas; i < n; i++) i], cruce = Cruce(p.canal, maquinas: maquinas, lleva: 0, yo: p.puesto);
    await _arrancar(k, EnlaceImpostor(k, cruce.mio), l, nombres, cruce: cruce, maquinas: [if (p.puesto == 0) for (final i in maquinas) TelefonoMaquina(de(i), cruce.canalDe(i))]);
  }

  /// [ropas] y [nombres]: por puesto.
  Future<void> _arrancar(CombateImpostor k, EnlaceImpostor? enlace, List<Atuendo> ropas, List<String> nombres, {Cruce? cruce, List<TelefonoMaquina> maquinas = const []}) async {
    _soltarPelea();
    _cruce = cruce;
    _maquinasEnLinea = maquinas;
    _sinAire = _verPapel = _estabaFuera = _yaEmpezo = false;
    _anotada = true; // Estas partidas no cuentan en el récord de peleas.
    _c = k;
    _enlace = enlace;
    _lugar = Escenario.casa;
    _nombres = PantallaImpostorState._distintos(nombres);
    _bots = enlace == null ? [for (final b in k.otros) MaquinaImpostor(k, b)] : const [];
    _marcado = _miro = null;
    _rondaVista = 0;
    _nota = '';
    _notaT = 0;
    setState(() => _etapa = _Etapa.cargando);
    _sonido.musica(null);
    _soltarRetratos();
    final p = await PintorImpostor.crear([for (final b in [k.yo, ...k.otros]) (b.p, ropas[b.puesto])], _nombres);
    if (!mounted || !identical(_c, k)) return p.soltar();
    _pintor = p;
    _palanca = Offset.zero;
    _bloquea = _sombra = _corre = _pausa = _alCuerpo.value = false;
    _resto = _tFin = _avisoT = 0;
    _aviso = '';
    setState(() => _etapa = _Etapa.pelea);
    _sonido.ambiente(true);
    _foco.requestFocus();
  }

  @override
  void _soltarPelea() {
    super._soltarPelea();
    _cruce = null;
    _maquinasEnLinea = const [];
  }

  @override
  void _anotar(Final f) {}

  @override
  void dispose() {
    unawaited(_sala?.salir());
    super.dispose();
  }

  /// Copiar el código y mandárselo a alguien es salirse un momento de la aplicación: la sala lo aguanta.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _sala?.latir();
      final t = _seFue;
      if (t != null && _enlace != null && _etapa == _Etapa.pelea && _c?.fase != Fase.fin && DateTime.now().difference(t).inSeconds >= 9) {
        _seFue = null;
        _volverAEscoger();
        setState(() => _error = 'Saliste de la aplicación y la partida siguió sin ti');
      }
    }
    super.didChangeAppLifecycleState(state);
  }

  // --- El latido ------------------------------------------------------------------------------

  @override
  void _ordenes(Combate c) {
    final k = _k!;
    // Con todos listos empieza a contar: hay más que leer que en las otras peleas.
    if (!_yaEmpezo && (_enlace?.listo ?? true)) {
      _yaEmpezo = true;
      if (k.fase == Fase.presentacion) k.restante = segundosPapel;
    }
    if (k.yo.fuera || k.fase == Fase.descanso) {
      c.mover(c.yo, 0, 0);
    } else {
      super._ordenes(c);
    }
    for (final m in _bots) {
      m.paso(1 / 60);
    }
    // Las de en línea, la mitad en cada paso: cada una es una partida completa.
    _turno = !_turno;
    for (final (i, m) in _maquinasEnLinea.indexed) {
      if (i.isEven == _turno) m.paso(1 / 30);
    }
    _cruce?.pasar(1 / 60);
    _notaT = max(0, _notaT - 1 / 60);
    if (_rondaVista != k.asalto) {
      _rondaVista = k.asalto;
      _marcado = null;
    }
    if (k.yo.fuera && k.fase != Fase.fin) {
      final l = _losQueSiguen(k);
      if (_miro == null || (_miro!.fuera && !k.seDibuja(_miro!)) || (_miro!.fuera && k.fase == Fase.pelea && _miro!.tAccion > 4)) _miro = l.firstOrNull;
      // Primero ve su propia caída.
      final ya = k.fase != Fase.pelea || k.expulsados.contains(k.yo.puesto) || k.yo.tAccion > 3.5;
      (_pintor as PintorImpostor).mirar = ya ? _miro : null;
      if (ya && !_estabaFuera) setState(() => _estabaFuera = true);
    }
  }

  List<Boxeador> _losQueSiguen(CombateImpostor k) => [for (final b in k.todos) if (!b.fuera) b];

  void _mirarOtro(int d) {
    final l = _losQueSiguen(_k!);
    if (l.isEmpty) return;
    final i = _miro == null ? -1 : l.indexOf(_miro!);
    setState(() => _miro = l[(i + d) % l.length]);
  }

  @override
  String _nombre(Combate c, Boxeador? b) => b == null ? 'Alguien' : (identical(b, c.yo) ? 'Tú' : _nombres[b.puesto]);

  /// Con las barras ya va el nombre del peleador: aquí, el apodo o, si no tiene, su bolso.
  String _enBarra(Boxeador b) => _nombres[b.puesto].startsWith(b.p.nombre) ? 'bolso ${nombresBolso[b.puesto]}' : _nombres[b.puesto];

  /// Un aviso pequeño, que no llama la atención de quien esté al lado: lo que solo le importa al que lo lee.
  void _anota(String s) {
    _nota = s;
    _notaT = 3.5;
  }

  static String _gemas(int n) => '$n ${n == 1 ? 'gema' : 'gemas'}';

  @override
  void _alSuceso(Suceso s, Combate c) {
    final k = _k!, yo = k.yo;
    // Lo que pasa lejos no se cuenta: se descubre, o se sabe al votar.
    if (!s.aMi && const {'cae', 'conteo', 'sube', 'fuera', 'lesion', 'cura', 'vacio'}.contains(s.tipo) && !k.cercaDeMi(s)) return;
    switch (s.tipo) {
      case 'asalto':
        _sonido.suena('campana');
        _di('ROUND ${s.numero} DE $rondas', 1.8);
      case 'campana':
        _sonido.suena('campana');
      case 'gema':
        _sonido.suena('campana');
        vibrar(35, .3);
        final g = ColorGema.values[s.numero];
        _di('¡Gema ${g.nombre}!', .9);
      case 'robo':
        _sonido.suena('ovacion');
        _di('¡Ganaste ${_gemas(s.numero)}!', 2);
      case 'robado':
        vibrar(220, .8);
        _di('Perdiste ${_gemas(s.numero)}\nPara recuperarlas, túmbalo', 2.4);
      case 'guardo':
        _sonido.suena('metal');
        // Sin decir quién: sería descartarlo como impostor.
        _di(s.aMi ? '¡Guardaste ${_gemas(s.numero)}!' : (s.numero == 1 ? 'Guardaron una gema en el cofre' : 'Guardaron ${s.numero} gemas en el cofre'), 1.6);
      case 'mision':
        _sonido.suena('campana');
        _anota(s.numero == 1 ? 'Misión cumplida. Pista: ${k.pistas.last}' : 'Misión cumplida');
        _notaT = 6;
      case 'mato':
        _anota('Lo lograste. Aléjate antes de que te vean.');
      case 'fallo':
        _anota('Falló. En un minuto puedes intentarlo otra vez.');
      case 'salvado':
        _di('¡Te salvaste de un golpe mortal!', 1.6);
      case 'tranca':
        _anota('Puerta trancada por un minuto');
      case 'fuera' when s.aMi:
        if (!k.expulsados.contains(yo.puesto)) _di('Te mataron', 2.4);
      case 'fuera':
        if (!k.expulsados.contains(s.quien?.puesto)) _di(s.quien!.desconectado ? '${_nombre(k, s.quien)} se fue de la partida' : 'Mataron a ${_nombre(k, s.quien)}', 2);
      case 'veredicto':
        _sonido.suena('campana');
      default:
        super._alSuceso(s, c);
    }
  }

  // --- Los botones ----------------------------------------------------------------------------

  @override
  ({String texto, IconData icono, Color color, bool Function() hace})? _enFabrica(Combate c) {
    final k = _k!, yo = k.yo;
    if (!yo.enPie || yo.fuera) return null;
    if (k.puedeGuardar(yo)) return (texto: 'GUARDAR', icono: Icons.savings, color: const Color(0xffa87510), hace: () => k.guardar(yo));
    if (k.puertaCerca(yo) case final i? when k.trancada(i) && !k.puedeMuro(yo)) {
      final n = toquesPuerta - (k.toques[yo.puesto] ?? 0);
      return (texto: k.soyImpostor ? 'ABRIR' : 'FORZAR $n', icono: Icons.lock, color: const Color(0xff8a5428), hace: () => k.forzar(yo));
    }
    final a = super._enFabrica(c);
    // Abrir y cerrar cuentan para la misión.
    return a == null || k.puedeMuro(yo) ? a : (texto: a.texto, icono: a.icono, color: a.color, hace: () => k.puerta(yo));
  }

  @override
  Widget _verPelea() {
    final k = _k!, p = _pintor!;
    if (!_estabaFuera) {
      return LayoutBuilder(
        builder: (_, t) {
          final u = (t.maxHeight / 400).clamp(.7, 1.6);
          return Stack(
            fit: StackFit.expand,
            children: [
              super._verPelea(),
              Positioned(
                left: 0,
                right: 0,
                bottom: 122 * u,
                child: Align(
                  alignment: const Alignment(.18, 1),
                  child: ListenableBuilder(listenable: _tablero, builder: (_, _) => k.soyImpostor && k.fase == Fase.pelea && k.yo.enPie ? _misBotones(k, u) : const SizedBox()),
                ),
              ),
            ],
          );
        },
      );
    }
    return LayoutBuilder(
      builder: (_, t) {
        final u = (t.maxHeight / 400).clamp(.7, 1.6);
        return Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: CustomPaint(painter: _PintaPelea(p, k, _cuadro), isComplex: true, willChange: true)),
            ListenableBuilder(listenable: _tablero, builder: (_, _) => _verTablero(k, u)),
            Align(
              alignment: const Alignment(0, .94),
              child: ListenableBuilder(
                listenable: _tablero,
                builder: (_, _) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _BotonChico(llave: 'mira_antes', icono: Icons.chevron_left, ayuda: 'El anterior', u: u, lado: 46, alTocar: () => _mirarOtro(-1)),
                    Container(
                      margin: EdgeInsets.symmetric(horizontal: 8 * u),
                      padding: EdgeInsets.symmetric(horizontal: 14 * u, vertical: 6 * u),
                      decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(12 * u)),
                      child: Text(_miro == null ? 'Ya no juegas' : 'Ya no juegas · Viendo a ${_nombre(k, _miro)}', key: const Key('mirando'), style: TextStyle(color: Colors.white, fontSize: 14 * u, fontWeight: FontWeight.w800)),
                    ),
                    _BotonChico(llave: 'mira_despues', icono: Icons.chevron_right, ayuda: 'El siguiente', u: u, lado: 46, alTocar: () => _mirarOtro(1)),
                  ],
                ),
              ),
            ),
            ListenableBuilder(listenable: _tablero, builder: (_, _) => _verEncima(k, u)),
          ],
        );
      },
    );
  }

  /// Los del impostor, discretos: la tranca y el golpe. (El de ver el papel lo tienen todos, arriba a la derecha.)
  Widget _misBotones(CombateImpostor k, double u) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
        _BotonDiscreto(
          llave: 'tranca',
          icono: Icons.lock,
          u: u,
          listo: k.puedeTrancar(k.yo),
          alTocar: () {
            if (!k.trancar(k.yo)) _anota(k.puertaTranca != null ? 'Ya hay una puerta trancada' : 'Párate junto a una puerta');
          },
        ),
        SizedBox(width: 8 * u),
        _BotonDiscreto(
          llave: 'especial',
          icono: Icons.front_hand,
          u: u,
          listo: k.puedeEspecial(k.yo),
          falta: k.yaMato ? null : max(k.faltaEspecial, k.faltaGracia).ceil(),
          alTocar: () {
            if (k.especial(k.yo)) return;
            _anota(k.yaMato ? 'Ya lo usaste con éxito en este round' : (max(k.faltaEspecial, k.faltaGracia) > 0 ? 'Todavía no: faltan ${max(k.faltaEspecial, k.faltaGracia).ceil()} s' : 'Acércate a alguien'));
          },
        ),
    ],
  );

  // --- Lo que se ve encima --------------------------------------------------------------------

  @override
  Widget _verTablero(Combate c, double u) {
    if (c.fase == Fase.descanso) return const SizedBox();
    final k = _k!, yo = k.yo, s = k.restante.ceil(), quien = _estabaFuera ? _miro : null, r = _estabaFuera ? null : k.blancoDe(yo);
    final cerca = r != null && !r.fuera && k.enGuardia(yo) && k.seVen(yo, r);
    final mias = k.bolsoDe(quien ?? yo);
    TextStyle letra(double t, [Color color = Colors.white]) => TextStyle(color: color, fontSize: t * u, fontWeight: FontWeight.w800, height: 1.2, shadows: const [Shadow(blurRadius: 4), Shadow(blurRadius: 2)]);
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.fromLTRB(10 * u, 6 * u, 10 * u, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Barras(quien ?? yo, quien == null ? 'Tú' : _enBarra(quien), u, color: coloresBolso[(quien ?? yo).puesto]),
                    if (!_estabaFuera) ...[
                      SizedBox(height: 4 * u),
                      Row(
                        key: const Key('mis_gemas'),
                        children: [
                          Text(mias.isEmpty ? 'Bolso vacío' : 'Bolso ', style: letra(11)),
                          for (final g in mias) Icon(Icons.diamond, size: 15 * u, color: g.color.color, shadows: const [Shadow(blurRadius: 3)]),
                        ],
                      ),
                      if (k.fase == Fase.pelea)
                        for (final m in k.misiones)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(m.lista ? Icons.check_circle : Icons.radio_button_unchecked, size: 11 * u, color: m.lista ? const Color(0xff7fd97a) : Colors.white, shadows: const [Shadow(blurRadius: 3)]),
                              SizedBox(width: 4 * u),
                              Flexible(child: Text('${m.texto}${m.meta > 1 && !m.lista ? ' (${m.lleva.floor()}/${m.meta})' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: letra(10, m.lista ? Colors.white70 : Colors.white))),
                            ],
                          ),
                    ],
                  ],
                ),
              ),
              Container(
                width: 104 * u,
                margin: EdgeInsets.symmetric(horizontal: 8 * u),
                padding: EdgeInsets.symmetric(vertical: 4 * u, horizontal: 4 * u),
                decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(8 * u), border: Border.all(color: const Color(0x55ffc43a))),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(k.fase == Fase.pelea ? '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}' : '—', style: TextStyle(color: Colors.white, fontSize: 20 * u, height: 1.15, fontWeight: FontWeight.w900, fontFeatures: const [FontFeature.tabularFigures()])),
                    Text('Round ${k.asalto} de $rondas', style: TextStyle(color: _oro, fontSize: 10 * u, fontWeight: FontWeight.w700)),
                    FittedBox(
                      child: Row(
                        key: const Key('en_el_cofre'),
                        children: [
                          Icon(Icons.savings, size: 12 * u, color: _oro),
                          Text(' Cofre ${k.enElCofre} de ${k.gemas.length}', style: TextStyle(color: Colors.white, fontSize: 11 * u, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                    if (_enlace?.retraso case final ms?) Text('Red $ms ms', style: TextStyle(color: ms < 200 ? const Color(0xff7fd97a) : (ms < 450 ? const Color(0xffffb52e) : const Color(0xffff5a4a)), fontSize: 8.5 * u, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (cerca) _Barras(r, _enBarra(r), u, color: coloresBolso[r.puesto], derecha: true),
                    if (_notaT > 0)
                      Container(
                        margin: EdgeInsets.only(top: 4 * u),
                        padding: EdgeInsets.symmetric(horizontal: 8 * u, vertical: 4 * u),
                        decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(8 * u)),
                        child: Text(_nota, key: const Key('nota'), textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontSize: 11 * u, fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ),
              SizedBox(width: 6 * u),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _BotonChico(llave: 'dejar', icono: Icons.close, ayuda: 'Dejar la partida', u: u, alTocar: () => unawaited(_preguntarSalida())),
                  if (k.fase == Fase.pelea && yo.enPie && !yo.fuera) ...[
                    SizedBox(height: 6 * u),
                    _BotonChico(llave: 'papel', icono: Icons.assignment_ind, ayuda: 'Ver mi misión', u: u, alTocar: () => setState(() => _verPapel = true)),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  bool _presentando(Combate c) => c.fase == Fase.presentacion && c.restante > 3 && _yaEmpezo;

  @override
  Widget _verEncima(Combate c, double u) {
    final k = _k!;
    if (k.fase == Fase.fin) return _tFin > 1.6 ? _verFinal(k, u) : const SizedBox();
    if (k.fase == Fase.descanso) return k.votando ? _verVotacion(k, u) : _verVeredicto(k, u);
    if (_verPapel && k.fase == Fase.pelea && k.yo.enPie) {
      return GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => setState(() => _verPapel = false), child: _verPresentacion(k, u));
    }
    if (k.fase == Fase.presentacion && !(_enlace?.listo ?? true)) {
      return Center(child: Text('Esperando a los demás…', style: _letraGrande.copyWith(fontSize: 28 * u)));
    }
    if (k.yo.fuera) {
      if (_avisoT <= 0) return const SizedBox();
      return IgnorePointer(child: Align(alignment: const Alignment(0, -.42), child: Text(_aviso, textAlign: TextAlign.center, style: _letraGrande.copyWith(fontSize: 30 * u))));
    }
    final encima = super._verEncima(k, u);
    // Ya le alcanza para pararse: que sepa que solo le falta esperar.
    if (k.yo.accion != Accion.caido || k.yo.levanta < 1 || !k.yo.sePara) return encima;
    return Stack(
      fit: StackFit.expand,
      children: [
        encima,
        IgnorePointer(child: Align(alignment: const Alignment(0, .82), child: Text('Ya está: te paras en ${max(1, (segundosEnPiso - k.yo.tAccion).ceil())} s', style: TextStyle(color: Colors.white, fontSize: 18 * u, fontWeight: FontWeight.w800, shadows: const [Shadow(blurRadius: 6)])))),
      ],
    );
  }

  /// El papel de cada uno. La tarjeta es la misma para todos, del mismo color y casi con el mismo largo: de reojo no se sabe
  /// a quién le tocó.
  @override
  Widget _verPresentacion(Combate c, double u) {
    final k = _k!, yo = k.soyImpostor, mitad = gemasDelImpostor(k.gemas.length);
    final lineas = yo
        ? [
            'Para ganar: mata sin que te descubran, o lleva $mitad gemas en tu bolso.',
            'También ganas si pasan los $rondas rounds y no te sacan.',
            'La mano es tu golpe mortal: funciona casi la mitad de las veces, una vez por minuto. El candado tranca una puerta.',
          ]
        : [
            'Para ganar: guarden las ${k.gemas.length} gemas en el cofre, o descubran al impostor.',
            'El cofre está en el garage de la casa gris, debajo de la escalera. El que te tumba se lleva tus gemas.',
            'Cada misión que cumplas te da una pista del impostor. Al final de cada round se vota.',
          ];
    return Center(
      child: Container(
        key: const Key('mi_papel'),
        width: 430 * u,
        padding: EdgeInsets.symmetric(horizontal: 18 * u, vertical: 12 * u),
        decoration: BoxDecoration(color: const Color(0xe610141f), borderRadius: BorderRadius.circular(14 * u), border: Border.all(color: Colors.white38)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(yo ? 'Eres el impostor' : 'Eres un vecino', style: TextStyle(color: Colors.white, fontSize: 17 * u, fontWeight: FontWeight.w800)),
            for (final l in lineas)
              Padding(
                padding: EdgeInsets.only(top: 5 * u),
                child: Text(l, style: TextStyle(color: Colors.white, fontSize: 13 * u, height: 1.25, fontWeight: FontWeight.w500)),
              ),
            for (final p in k.pistas)
              Padding(
                padding: EdgeInsets.only(top: 5 * u),
                child: Text('Pista: $p', style: TextStyle(color: _oro, fontSize: 13 * u, fontWeight: FontWeight.w700)),
              ),
            if (_verPapel) Padding(padding: EdgeInsets.only(top: 6 * u), child: Text('Toca para cerrar', style: TextStyle(color: Colors.white60, fontSize: 11 * u))),
          ],
        ),
      ),
    );
  }

  Widget _verVotacion(CombateImpostor k, double u) {
    final puedo = k.puedeVotar(k.yo), marcado = _marcado == null ? null : k.todos[_marcado!];
    Widget ficha(Boxeador b) {
      final yo = identical(b, k.yo), si = _marcado == b.puesto, voto = k.votos.containsKey(b.puesto);
      final que = b.fuera ? (k.expulsados.contains(b.puesto) ? 'Lo sacaron' : (b.desconectado ? 'Se fue' : 'Murió')) : (voto ? 'Ya votó' : 'Pensando…');
      return GestureDetector(
        key: Key('voto_${b.puesto}'),
        behavior: HitTestBehavior.opaque,
        onTap: b.fuera || yo || k.yo.fuera ? null : () => setState(() => _marcado = si ? null : b.puesto),
        child: Opacity(
          opacity: b.fuera ? .5 : 1,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 8 * u, vertical: 5 * u),
            decoration: BoxDecoration(color: si ? const Color(0xff33466f) : const Color(0xff1a2338), borderRadius: BorderRadius.circular(10 * u), border: Border.all(color: si ? _oro : const Color(0x44ffffff), width: si ? 2.5 : 1)),
            child: Row(
              children: [
                Container(width: 14 * u, height: 18 * u, decoration: BoxDecoration(color: coloresBolso[b.puesto], borderRadius: BorderRadius.circular(4 * u))),
                SizedBox(width: 7 * u),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${_nombres[b.puesto]}${yo ? ' (tú)' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white, fontSize: 13 * u, fontWeight: FontWeight.w800)),
                      Text(que, style: TextStyle(color: Colors.white70, fontSize: 10.5 * u, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    String dicho((int, int, int) f) => '${_nombres[f.$1]}: ${frases[f.$2].replaceAll('{x}', f.$3 >= 0 && f.$3 < _nombres.length ? _nombres[f.$3] : 'alguien')}';
    final faltan = (k.restante - segundosVeredicto).ceil();
    return ColoredBox(
      color: const Color(0xd9080b14),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14 * u, vertical: 8 * u),
          child: Column(
            children: [
              Text('¿Quién es el impostor?   $faltan', key: const Key('votacion'), style: TextStyle(color: Colors.white, fontSize: 20 * u, fontWeight: FontWeight.w900)),
              SizedBox(height: 6 * u),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 50,
                      child: Column(
                        children: [
                          for (var i = 0; i < k.todos.length; i += 2)
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(bottom: 6 * u),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(child: ficha(k.todos[i])),
                                    SizedBox(width: 6 * u),
                                    Expanded(child: i + 1 < k.todos.length ? ficha(k.todos[i + 1]) : const SizedBox()),
                                  ],
                                ),
                              ),
                            ),
                          for (final p in k.pistas)
                            Align(alignment: Alignment.centerLeft, child: Text('Pista: $p', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: _oro, fontSize: 11.5 * u, fontWeight: FontWeight.w700))),
                        ],
                      ),
                    ),
                    SizedBox(width: 12 * u),
                    Expanded(
                      flex: 50,
                      child: Column(
                        children: [
                          Expanded(
                            child: Container(
                              key: const Key('charla'),
                              width: double.infinity,
                              padding: EdgeInsets.all(8 * u),
                              decoration: BoxDecoration(color: const Color(0xff121a2d), borderRadius: BorderRadius.circular(10 * u)),
                              child: ListView(
                                reverse: true,
                                padding: EdgeInsets.zero,
                                children: [
                                  for (final f in k.charla.reversed) Text(dicho(f), style: TextStyle(color: Color.lerp(coloresBolso[f.$1], Colors.white, .55), fontSize: 12.5 * u, height: 1.35, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: 6 * u),
                          if (!k.yo.fuera)
                            Wrap(
                              spacing: 5 * u,
                              runSpacing: 5 * u,
                              children: [
                                for (final (i, f) in frases.indexed)
                                  GestureDetector(
                                    key: Key('frase_$i'),
                                    onTap: () => fraseConNombre(i) && marcado == null ? _anota('Toca primero a un jugador') : k.decir(k.yo, i, marcado),
                                    child: Opacity(
                                      opacity: fraseConNombre(i) && marcado == null ? .5 : 1,
                                      child: Container(
                                        padding: EdgeInsets.symmetric(horizontal: 9 * u, vertical: 6 * u),
                                        decoration: BoxDecoration(color: const Color(0xff263452), borderRadius: BorderRadius.circular(14 * u)),
                                        child: Text(f.replaceAll('{x}', marcado == null ? '…' : _nombres[marcado.puesto]), style: TextStyle(color: Colors.white, fontSize: 11.5 * u, fontWeight: FontWeight.w700)),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 6 * u),
              if (puedo)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(child: _BotonAncho(key: const Key('votar'), texto: marcado == null ? 'Toca a quién sacar' : 'Votar por ${_nombres[marcado.puesto]}', icono: Icons.how_to_vote, color: _verde, alTocar: marcado == null || marcado.fuera ? null : () => k.votar(k.yo, marcado))),
                    SizedBox(width: 12 * u),
                    Flexible(child: _BotonAncho(key: const Key('votar_nadie'), texto: 'No sacar a nadie', icono: Icons.do_not_disturb_alt, color: _azul, alTocar: () => k.votar(k.yo, null))),
                  ],
                )
              else
                Text(k.yo.fuera ? 'Ya no juegas: no puedes votar' : 'Ya votaste', style: TextStyle(color: Colors.white, fontSize: 15 * u, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _verVeredicto(CombateImpostor k, double u) {
    final v = k.veredicto;
    if (v == null) return const ColoredBox(color: Color(0xd9080b14));
    final b = v.quien < 0 ? null : k.todos[v.quien], era = identical(b, k.impostor);
    return ColoredBox(
      color: const Color(0xd9080b14),
      child: Center(
        child: Column(
          key: const Key('veredicto'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(b == null ? 'No sale nadie' : 'Sacaron a ${_nombres[b.puesto]}', textAlign: TextAlign.center, style: _letraGrande.copyWith(fontSize: 34 * u)),
            SizedBox(height: 6 * u),
            Text(b == null ? 'Hubo empate o la mayoría no quiso sacar a nadie' : (era ? 'Era el impostor' : 'No era el impostor'), textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 20 * u, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  @override
  Widget _verFinal(Combate c, double u) {
    final k = _k!, gane = k.resultado == Final.gana, f = k.fin, codigo = _enlace == null ? null : _codigo;
    return ColoredBox(
      color: const Color(0x99000000),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 620),
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 18),
            decoration: BoxDecoration(color: const Color(0xee10141f), borderRadius: BorderRadius.circular(18), border: Border.all(color: gane ? _oro : Colors.white54, width: 2)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(gane ? '¡GANASTE!' : 'PERDISTE', style: _letraGrande.copyWith(color: gane ? _oro : const Color(0xffff8a7a), fontSize: 42)),
                Text(f == null ? 'Saliste de la partida' : (f.impostor ? 'Ganó el impostor' : 'Ganaron los vecinos'), key: const Key('ganador'), style: const TextStyle(color: _oro, fontSize: 24, fontWeight: FontWeight.w900)),
                if (f != null) Text(f.texto, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text('El impostor era ${_nombres[k.impostor.puesto]}${k.soyImpostor ? ' (tú)' : ''}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (codigo != null) ...[
                      _BotonAncho(
                        key: const Key('misma_sala'),
                        texto: 'Volver a la sala',
                        icono: Icons.groups,
                        color: _verde,
                        alTocar: () {
                          _volverAEscoger();
                          unawaited(_entrarA((r, f) => r.entrar(codigo, f, vuelve: true)));
                        },
                      ),
                      const SizedBox(width: 12),
                    ],
                    _BotonAncho(key: const Key('boxeo_otra'), texto: codigo == null ? 'Otra partida' : 'Salir', icono: codigo == null ? Icons.replay : Icons.logout, color: _rojo, alTocar: _volverAEscoger),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget _verCargando() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('EL IMPOSTOR', style: _letraGrande.copyWith(fontSize: 34)),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Text(_nombres.join('  ·  '), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 18),
        const CircularProgressIndicator(color: _oro),
      ],
    ),
  );
}

/// Un botón redondo y oscuro, igual al de la cámara. Con [falta], los segundos que le quedan.
class _BotonDiscreto extends StatelessWidget {
  const _BotonDiscreto({required this.llave, required this.icono, required this.u, required this.listo, required this.alTocar, this.falta});
  final String llave;
  final IconData icono;
  final double u;
  final bool listo;
  final int? falta;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) => GestureDetector(
    key: Key(llave),
    behavior: HitTestBehavior.opaque,
    onTap: alTocar,
    child: Container(
      width: 48 * u,
      height: 48 * u,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: _panel, shape: BoxShape.circle, border: Border.all(color: listo ? Colors.white70 : Colors.transparent, width: 1.5)),
      child: (falta ?? 0) > 0
          ? Text('$falta', style: TextStyle(color: Colors.white54, fontSize: 17 * u, fontWeight: FontWeight.w800))
          : Icon(icono, color: listo ? Colors.white : Colors.white38, size: 25 * u),
    ),
  );
}

/// Abrir una sala con código, o entrar a la de alguien. Devuelve el código (vacío: abrir una).
class _DialogoCodigo extends StatefulWidget {
  const _DialogoCodigo();
  @override
  State<_DialogoCodigo> createState() => _DialogoCodigoState();
}

class _DialogoCodigoState extends State<_DialogoCodigo> {
  final _texto = TextEditingController();
  String get _va => limpiarCodigo(_texto.text);

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: _Ventana(
      titulo: 'Sala con código',
      texto: 'Abre una, o escribe el código de tus amigos',
      opciones: [
        _Opcion(key: const Key('sala_crear'), texto: 'Abrir una sala', detalle: 'Te da un código de $largoCodigo letras', icono: Icons.add, color: _verde, alTocar: () => Navigator.pop(context, '')),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: Colors.transparent,
              child: TextField(
                key: const Key('sala_texto'),
                controller: _texto,
                maxLength: largoCodigo,
                textAlign: TextAlign.center,
                textCapitalization: TextCapitalization.characters,
                autocorrect: false,
                enableSuggestions: false,
                style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 6),
                decoration: const InputDecoration(isDense: true, hintText: 'CÓDIGO', counterText: '', hintStyle: TextStyle(color: Colors.white54), enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white54)), focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: _oro))),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _va.length == largoCodigo ? Navigator.pop(context, _va) : null,
              ),
            ),
            const SizedBox(height: 10),
            _BotonAncho(key: const Key('sala_entrar'), texto: 'Entrar', icono: Icons.login, color: _azul, alTocar: _va.length == largoCodigo ? () => Navigator.pop(context, _va) : null),
          ],
        ),
      ],
    ),
  );
}
