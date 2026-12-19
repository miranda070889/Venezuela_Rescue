/// Las pantallas del boxeo: escoger boxeador, buscar rival, pelear y el resultado.
library;

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'atuendo.dart';
import 'combate.dart';
import 'conexion.dart';
import 'peleadores.dart';
import 'pintor_boxeo.dart';
import 'registro.dart';
import 'sonido_boxeo.dart';
import 'vibracion.dart';

const _oro = Color(0xffffc43a), _fondo = Color(0xff0b0d14), _panel = Color(0xcc10141f), _rojo = Color(0xffd2262b), _azul = Color(0xff2a62d8);

const _letraGrande = TextStyle(
  fontSize: 46,
  fontWeight: FontWeight.w900,
  color: Colors.white,
  height: 1.05,
  shadows: [
    Shadow(color: Color(0xcc000000), blurRadius: 14),
    Shadow(color: Color(0xff7a0c0c), offset: Offset(0, 3)),
  ],
);

enum _Etapa { escoger, buscando, cargando, pelea }

class PantallaBoxeo extends StatefulWidget {
  const PantallaBoxeo({super.key, this.conexion, this.sonido = true, this.alSalir});

  /// Para pelear en línea (null: solo práctica).
  final ConexionBoxeo? conexion;
  final bool sonido;

  /// Qué hacer al salir (por defecto, volver a la pantalla anterior).
  final VoidCallback? alSalir;

  @override
  State<PantallaBoxeo> createState() => PantallaBoxeoState();
}

class PantallaBoxeoState extends State<PantallaBoxeo> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker = createTicker(_latido);
  late final _sonido = SonidoBoxeo(activo: widget.sonido);
  final _cuadro = ValueNotifier<int>(0), _tablero = ValueNotifier<int>(0);
  final _foco = FocusNode();

  _Etapa _etapa = _Etapa.escoger;
  int _cual = 0;

  /// Se le está viendo la cara de cerca al escogido.
  bool _cerca = false;

  /// La ropa escogida para cada boxeador: se recuerda mientras la app siga abierta.
  static final _ropa = [for (var i = 0; i < peleadores.length; i++) Atuendo(2 + i % 3, i % guantes.length)];
  late Atuendo _miRopa, _suRopa;
  String? _error;

  /// Los boxeadores de la pantalla de escoger, de dos en dos (vacía: cargando).
  List<PintorBoxeo> _retratos = [];
  bool _cargandoRetratos = false;
  PintorBoxeo? _pintor;
  Combate? _c;
  Maquina? _maquina;
  Enlace? _enlace;
  String _nombreRival = '', _apodoRival = '';

  /// El apodo y las peleas de quien usa este teléfono, y las del rival (null: la máquina).
  final _registro = Registro();
  Marca? _marcaRival;

  /// La que se muestra antes de pelear, y si esta pelea ya se anotó.
  Marca _miMarca = const Marca();
  bool _anotada = false;

  Offset _palanca = Offset.zero;
  bool _sinAire = false;
  bool _bloquea = false, _alCuerpo = false, _pausa = false, _ganchoIzq = true;
  final _teclas = <LogicalKeyboardKey>{};
  Duration _antes = Duration.zero;
  double _resto = 0, _avisoT = 0, _tFin = 0;
  String _aviso = '';
  DateTime? _seFue;

  @visibleForTesting
  Combate? get combate => _c;
  @visibleForTesting
  (Atuendo, Atuendo) get ropas => (_miRopa, _suRopa);
  @visibleForTesting
  Registro get registro => _registro;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_sonido.cargar());
    unawaited(
      _registro.cargar().then((_) {
        if (mounted) setState(() {});
      }),
    );
    unawaited(_cargarRetratos());
    _ticker.start();
  }

  Future<void> _cargarRetratos() async {
    if (_cargandoRetratos || _retratos.isNotEmpty) return;
    _cargandoRetratos = true;
    final l = <PintorBoxeo>[];
    for (var i = 0; i < peleadores.length; i += 2) {
      final j = min(i + 1, peleadores.length - 1);
      l.add(await PintorBoxeo.crear(peleadores[i], peleadores[j], miRopa: _ropa[i], suRopa: _ropa[j], soloRetrato: true));
    }
    _cargandoRetratos = false;
    // En la pelea no hacen falta: se vuelven a cargar al regresar.
    if (!mounted || _etapa == _Etapa.cargando || _etapa == _Etapa.pelea) {
      for (final p in l) {
        p.soltar();
      }
      return;
    }
    for (var i = 0; i < peleadores.length; i++) {
      unawaited(l[i ~/ 2].vestir(i % 2, _ropa[i]));
    }
    setState(() => _retratos = l);
    _acercar();
  }

  void _soltarRetratos() {
    _cerca = false;
    for (final p in _retratos) {
      p.soltar();
    }
    _retratos = [];
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _soltarPelea();
    _soltarRetratos();
    unawaited(widget.conexion?.cancelar().catchError((Object e) => debugPrint('Boxeo: $e')));
    _sonido.cerrar();
    _foco.dispose();
    _cuadro.dispose();
    _tablero.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _seFue = DateTime.now();
      _sonido.ambiente(false);
      if (_etapa == _Etapa.pelea && _enlace == null) setState(() => _pausa = true);
    } else if (state == AppLifecycleState.resumed) {
      final t = _seFue;
      _seFue = null;
      if (_etapa == _Etapa.pelea) _sonido.ambiente(true);
      if (t != null && _enlace != null && DateTime.now().difference(t).inSeconds >= 9) {
        _c?.terminar(Final.pierde, 'Saliste de la pelea');
      }
    }
  }

  /// Tocar una ficha la escoge; tocar la escogida acerca su rostro, y otra vez, lo aleja.
  void _tocarFicha(int i) {
    setState(() {
      _cerca = i == _cual && !_cerca;
      _cual = i;
    });
    _acercar();
  }

  void _acercar() {
    for (final (k, p) in _retratos.indexed) {
      unawaited(p.acercar(_cerca && k == _cual ~/ 2 ? _cual % 2 : null).catchError((Object e) => debugPrint('Boxeo: $e')));
    }
  }

  void _vestir(Atuendo a) => setState(() {
    _ropa[_cual] = a;
    if (_retratos.isNotEmpty) unawaited(_retratos[_cual ~/ 2].vestir(_cual % 2, a));
  });

  // --- Escoger y buscar ---------------------------------------------------------------------

  Future<void> _practicar() async {
    final otros = [
      for (final p in peleadores)
        if (p != peleadores[_cual]) p,
    ];
    final suyo = otros[Random().nextInt(otros.length)];
    _nombreRival = 'Máquina';
    _apodoRival = '';
    _marcaRival = null;
    final azar = Random();
    final (a, b) = Atuendo.distintos(_ropa[_cual], Atuendo.alAzar(azar), azar.nextInt(1000));
    _miRopa = a;
    _suRopa = b;
    await _empezar(Combate(mio: peleadores[_cual], suyo: suyo, semilla: DateTime.now().millisecondsSinceEpoch), null);
  }

  Future<void> _enLinea() async {
    final red = widget.conexion!;
    setState(() {
      _etapa = _Etapa.buscando;
      _error = null;
    });
    try {
      final e = await red.buscar(peleador: peleadores[_cual].id, atuendo: _ropa[_cual].codigo, apodo: _registro.apodo, marca: _registro.marca);
      if (e == null) return;
      if (!mounted || _etapa != _Etapa.buscando) return unawaited(e.canal.salir());
      _nombreRival = e.nombre.isEmpty ? 'Rival' : e.nombre;
      _apodoRival = e.apodo;
      _marcaRival = e.marca;
      final c = Combate(mio: peleadores[_cual], suyo: peleadorDe(e.peleador), anfitrion: e.anfitrion, remoto: true);
      // Los dos teléfonos hacen la misma cuenta: el anfitrión conserva sus guantes.
      final suya = Atuendo.leer(e.atuendo, const Atuendo(1, 1));
      if (e.anfitrion) {
        final (a, b) = Atuendo.distintos(_ropa[_cual], suya, e.semilla);
        _miRopa = a;
        _suRopa = b;
      } else {
        final (a, b) = Atuendo.distintos(suya, _ropa[_cual], e.semilla);
        _suRopa = a;
        _miRopa = b;
      }
      await _empezar(c, Enlace(c, e.canal));
    } catch (e) {
      debugPrint('Boxeo: $e');
      if (!mounted || _etapa != _Etapa.buscando) return;
      setState(() {
        _etapa = _Etapa.escoger;
        _error = 'No se pudo conectar. Revisa tu internet e intenta otra vez.';
      });
    }
  }

  Future<void> _cancelar() async {
    setState(() => _etapa = _Etapa.escoger);
    try {
      await widget.conexion!.cancelar();
    } catch (e) {
      debugPrint('Boxeo: $e');
    }
  }

  Future<void> _empezar(Combate c, Enlace? enlace) async {
    _soltarPelea();
    _sinAire = _anotada = false;
    _miMarca = _registro.marca;
    _c = c;
    _enlace = enlace;
    _maquina = enlace == null ? Maquina(c) : null;
    setState(() => _etapa = _Etapa.cargando);
    // Antes de abrir la pelea, para no tener las dos cosas en memoria.
    _soltarRetratos();
    final p = await PintorBoxeo.crear(c.yo.p, c.rival.p, miRopa: _miRopa, suRopa: _suRopa);
    if (!mounted || !identical(_c, c)) {
      p.soltar();
      return;
    }
    _pintor = p;
    _palanca = Offset.zero;
    _bloquea = _alCuerpo = _pausa = false;
    _resto = _tFin = 0;
    _aviso = '';
    _avisoT = 0;
    setState(() => _etapa = _Etapa.pelea);
    _sonido.ambiente(true);
    _foco.requestFocus();
  }

  void _soltarPelea() {
    final e = _enlace;
    if (e != null) unawaited(e.cerrar().catchError((Object x) => debugPrint('Boxeo: $x')));
    _pintor?.soltar();
    _pintor = null;
    _enlace = null;
    _maquina = null;
    _c = null;
    _sonido.ambiente(false);
  }

  void _volverAEscoger() {
    _soltarPelea();
    setState(() => _etapa = _Etapa.escoger);
    unawaited(_cargarRetratos());
  }

  void _salir() => widget.alSalir != null ? widget.alSalir!() : Navigator.of(context).maybePop();

  /// Anota la pelea en este teléfono, una sola vez. El empate no cuenta, ni la pelea en línea a la
  /// que el rival nunca llegó.
  void _anotar(Final f) {
    if (_anotada || f == Final.empate || f == Final.ninguno) return;
    _anotada = true;
    if (_enlace != null && !_enlace!.listo) return;
    unawaited(_registro.anotar(gano: f == Final.gana));
  }

  Future<void> _editarApodo() async {
    final t = await showDialog<String>(context: context, builder: (_) => _DialogoApodo(_registro.apodo));
    if (t == null) return;
    await _registro.ponerApodo(t);
    if (mounted) setState(() {});
  }

  Future<void> _preguntarSalida() async {
    final c = _c;
    if (_etapa != _Etapa.pelea || c == null || c.fase == Fase.fin) return _volverAEscoger();
    if (_enlace == null) setState(() => _pausa = true);
    final si = await showDialog<bool>(
      context: context,
      builder: (x) => AlertDialog(
        title: const Text('¿Dejar la pelea?'),
        content: Text(_enlace == null ? 'La práctica termina aquí.' : 'Tu rival gana la pelea.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(x, false), child: const Text('Seguir peleando')),
          FilledButton(onPressed: () => Navigator.pop(x, true), child: const Text('Dejarla')),
        ],
      ),
    );
    if (!mounted) return;
    if (si ?? false) {
      // Dejar una pelea en línea es perderla; dejar la práctica no cuenta.
      if (c.fase != Fase.fin && _enlace != null) _anotar(Final.pierde);
      return _volverAEscoger();
    }
    setState(() => _pausa = false);
    _foco.requestFocus();
  }

  // --- El latido ----------------------------------------------------------------------------

  void _latido(Duration t) {
    final dt = ((t - _antes).inMicroseconds / 1e6).clamp(0.0, .1);
    _antes = t;
    if (_etapa == _Etapa.escoger || _etapa == _Etapa.buscando) {
      for (final p in _retratos) {
        p.pasarRetratos(dt);
      }
      _cuadro.value++;
      return;
    }
    final c = _c, p = _pintor;
    if (_etapa != _Etapa.pelea || c == null || p == null || _pausa) return;
    _resto += dt;
    var n = 0;
    while (_resto >= 1 / 60 && n++ < 6) {
      _resto -= 1 / 60;
      _ordenes(c);
      _maquina?.paso(1 / 60);
      // Nadie arranca hasta que los dos tengan la pelea cargada.
      if (_enlace != null && !_enlace!.listo && c.fase == Fase.presentacion) c.restante = segundosPresentacion;
      c.paso(1 / 60);
      _enlace?.cuadro(1 / 60);
    }
    for (final s in c.sucesos) {
      p.suceso(s);
      _alSuceso(s, c);
    }
    c.sucesos.clear();
    p.cuadro(c, dt);
    _avisoT = max(0, _avisoT - dt);
    _sonido.pasar(dt);
    // Avisa una vez cada vez que se queda sin aire.
    if (c.yo.cansado && !_sinAire && c.peleando && c.yo.agotado <= 0) _di('¡Sin aire! Aléjate y respira', 1.4);
    _sinAire = c.yo.cansado || (_sinAire && c.yo.energia < 40);
    if (c.fase == Fase.fin) {
      _tFin += dt;
      _anotar(c.resultado);
    }
    _cuadro.value++;
    if (_cuadro.value % 3 == 0) _tablero.value++;
  }

  void _ordenes(Combate c) {
    var p = _palanca;
    bool k(LogicalKeyboardKey a, LogicalKeyboardKey b) => _teclas.contains(a) || _teclas.contains(b);
    if (_teclas.isNotEmpty) {
      final x = (k(LogicalKeyboardKey.keyD, LogicalKeyboardKey.arrowRight) ? 1.0 : 0.0) - (k(LogicalKeyboardKey.keyA, LogicalKeyboardKey.arrowLeft) ? 1.0 : 0.0);
      final y = (k(LogicalKeyboardKey.keyS, LogicalKeyboardKey.arrowDown) ? 1.0 : 0.0) - (k(LogicalKeyboardKey.keyW, LogicalKeyboardKey.arrowUp) ? 1.0 : 0.0);
      if (x != 0 || y != 0) p = Offset(x, y);
    }
    // De lado: hacia la derecha está el rival y hacia arriba, el fondo. Con los ojos: hacia
    // arriba es adelante.
    final deLado = _pintor?.vista != Vista.ojos;
    c
      ..mover(c.yo, deLado ? p.dx : -p.dy, deLado ? p.dy : p.dx)
      ..bloquear(c.yo, _bloquea || _teclas.contains(LogicalKeyboardKey.space));
  }

  void _di(String s, double t) {
    _aviso = s;
    _avisoT = t;
  }

  void _alSuceso(Suceso s, Combate c) {
    switch (s.tipo) {
      case 'lanza':
        if (s.golpe != Golpe.jab) _sonido.suena('aire');
        if (s.golpe!.volado) _di('¡${s.golpe!.nombre.toUpperCase()}!', .8);
      case 'combo':
        _sonido
          ..suena('aire')
          ..animar(.35);
        _di(s.aMi ? '${s.combo!.nombre} del rival' : '¡${s.combo!.nombre.toUpperCase()}!\nCombo de ${s.combo!.golpes.length} golpes', 1.1);
      case 'impacto':
        _sonido.suena(switch (s.resultado) {
          Resultado.esquivado => 'aire',
          Resultado.bloqueado => 'bloqueo',
          _ => s.fuerza >= golpeFuerte || s.golpe!.volado ? 'potente' : (s.cuerpo ? 'cuerpo' : (s.golpe == Golpe.jab ? 'jab' : 'fuerte')),
        });
        final duro = s.resultado == Resultado.limpio && s.fuerza >= golpeFuerte;
        // El teléfono solo vibra con lo que recibe este jugador.
        if (s.aMi && s.resultado == Resultado.limpio) vibrar((55 + 130 * s.fuerza).round(), .45 + .45 * s.fuerza);
        if (s.aMi && s.resultado == Resultado.bloqueado) vibrar(25, .25);
        _sonido.animar(s.resultado == Resultado.limpio ? .10 + .22 * s.fuerza : .03);
        if (s.resultado == Resultado.esquivado && s.aMi) _di('¡Esquivado! Contragolpea', .7);
        // El bloqueo cuida la cara: que se entienda por qué dolió.
        if (s.aMi && s.cuerpo && s.resultado == Resultado.limpio && c.yo.accion == Accion.bloqueo) _di('¡Al cuerpo! Ese no lo tapa el bloqueo', 1);
        if (duro && (s.fuerza > 1.05 || s.golpe!.volado)) _sonido.suena('ovacion');
      case 'asalto':
        _sonido.suena('campana');
        _di('ASALTO ${s.numero}\n¡Pelea!', 1.6);
      case 'campana':
        _sonido.suena('campana');
        _di('Fin del asalto ${s.numero}', 2);
      case 'cae':
        _sonido
          ..suena('caida')
          ..suena('ovacion')
          ..animar(1);
        final ko = (s.aMi ? c.yo : c.rival).accion == Accion.ko;
        _di(ko ? '¡NOCAUT!' : (s.aMi ? '¡Te tumbaron!' : '¡A la lona!'), ko ? 2.4 : 1.3);
      case 'agotado':
        _di(s.aMi ? '¡Agotado!\nSi atacas, abrazas' : '¡Tu rival está agotado!', 1.8);
      case 'agarra':
        _sonido.suena('bloqueo');
        _di(s.aMi ? '¡Te abrazó!' : '¡Abrazo!', 1);
      case 'conteo':
        _sonido.suena('conteo');
      case 'sube':
        _di(s.aMi ? '¡De pie!' : 'Se levantó', 1);
      case 'fin':
        _sonido
          ..suena('campana')
          ..suena('ovacion')
          ..animar(1);
    }
  }

  // --- Botones ------------------------------------------------------------------------------

  void _golpe(Golpe g) {
    final c = _c;
    if (c == null || _pausa) return;
    c.lanzar(c.yo, g, cuerpo: _alCuerpo);
  }

  void _volado() {
    final c = _c;
    if (c == null || _pausa) return;
    if (c.yo.volados > 0 && !c.yo.puedeVolado) return; // El botón está apagado.
    if (c.yo.volados <= 0 && !c.yo.sinFuerza) return _di(c.asalto < asaltos ? 'Sin volados: te dan otro en el próximo asalto' : '¡Ya usaste todos tus volados!', 1.2);
    c.lanzar(c.yo, c.yo.suVolado);
  }

  /// Sale la mano contraria a la del golpe de antes: así se encadena mejor.
  void _gancho() {
    final antes = _c?.yo.golpe;
    if (antes != null) _ganchoIzq = !antes.izquierda;
    _golpe(_ganchoIzq ? Golpe.ganchoIzq : Golpe.ganchoDer);
    _ganchoIzq = !_ganchoIzq;
  }

  /// Para dónde se esquiva: según la palanca; sin tocarla, se agacha.
  void _esquiva() {
    final c = _c;
    if (c == null || _pausa) return;
    final ojos = _pintor?.vista == Vista.ojos;
    final adelante = ojos ? -_palanca.dy : _palanca.dx, lado = ojos ? _palanca.dx : _palanca.dy;
    c.esquivar(
      c.yo,
      adelante < -.35 && adelante.abs() >= lado.abs()
          ? Esquiva.atras
          : lado.abs() > .35
          ? (lado > 0 ? Esquiva.derecha : Esquiva.izquierda)
          : Esquiva.abajo,
    );
  }

  KeyEventResult _tecla(FocusNode _, KeyEvent e) {
    if (_etapa != _Etapa.pelea) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (e is KeyUpEvent) {
      _teclas.remove(k);
      return KeyEventResult.handled;
    }
    if (e is! KeyDownEvent) return KeyEventResult.handled;
    _teclas.add(k);
    if (k == LogicalKeyboardKey.keyJ) _golpe(Golpe.jab);
    if (k == LogicalKeyboardKey.keyK) _golpe(Golpe.recto);
    if (k == LogicalKeyboardKey.keyL) _gancho();
    if (k == LogicalKeyboardKey.keyI) _golpe(Golpe.upper);
    if (k == LogicalKeyboardKey.keyH) _golpe(Golpe.overhead);
    if (k == LogicalKeyboardKey.keyP) _volado();
    if (k == LogicalKeyboardKey.keyO) {
      final x = (_teclas.contains(LogicalKeyboardKey.keyD) ? 1.0 : 0.0) - (_teclas.contains(LogicalKeyboardKey.keyA) ? 1.0 : 0.0);
      final y = (_teclas.contains(LogicalKeyboardKey.keyS) ? 1.0 : 0.0) - (_teclas.contains(LogicalKeyboardKey.keyW) ? 1.0 : 0.0);
      final antes = _palanca;
      _palanca = Offset(x, y);
      _esquiva();
      _palanca = antes;
    }
    if (k == LogicalKeyboardKey.keyU) setState(() => _alCuerpo = !_alCuerpo);
    if (k == LogicalKeyboardKey.keyC) setState(() => _pintor?.cambiarVista());
    if (k == LogicalKeyboardKey.space && _c?.yo.accion == Accion.caido) _c!.empujon(_c!.yo);
    if (k == LogicalKeyboardKey.escape) unawaited(_preguntarSalida());
    return KeyEventResult.handled;
  }

  // --- Lo que se ve -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _etapa == _Etapa.escoger,
    onPopInvokedWithResult: (ya, _) {
      if (ya) return;
      if (_etapa == _Etapa.buscando) {
        unawaited(_cancelar());
      } else {
        unawaited(_preguntarSalida());
      }
    },
    child: Focus(
      focusNode: _foco,
      autofocus: true,
      onKeyEvent: _tecla,
      child: Material(
        color: _fondo,
        child: switch (_etapa) {
          _Etapa.escoger || _Etapa.buscando => _verEscoger(),
          _Etapa.cargando => _verCargando(),
          _Etapa.pelea => _verPelea(),
        },
      ),
    ),
  );

  Widget _verEscoger() {
    final buscando = _etapa == _Etapa.buscando, enLinea = widget.conexion?.disponible ?? false;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(center: Alignment(0, -.3), radius: 1.2, colors: [Color(0xff2a3350), Color(0xff12172a), Color(0xff07080e)]),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Volver',
                    onPressed: buscando ? null : _salir,
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  const Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'ESCOGE TU BOXEADOR',
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: _oro, letterSpacing: 1.5),
                      ),
                    ),
                  ),
                  TextButton.icon(
                    key: const Key('boxeo_combos'),
                    onPressed: () => showDialog<void>(context: context, builder: (_) => const _DialogoCombos()),
                    style: TextButton.styleFrom(foregroundColor: _oro),
                    icon: const Icon(Icons.bolt),
                    label: const Text('Combos', style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                  IconButton(
                    tooltip: 'Créditos de los sonidos',
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (x) => AlertDialog(
                        title: const Text('Créditos de los sonidos'),
                        content: const SingleChildScrollView(
                          child: Text(
                            'Golpes: «Punch Flesh», «Punch Gut» y «Punch Damage», de Gravity Sound, y «Punch», de Bob Smaude. Licencia CC BY 4.0 (creativecommons.org/licenses/by/4.0). Se recortaron, filtraron y mezclaron.\n\n'
                            'Campana: IOII-IOIO-IIOI (CC0). Público: starlite, stephan y thore (dominio público).\n\nTodo viene de Wikimedia Commons.',
                          ),
                        ),
                        actions: [TextButton(onPressed: () => Navigator.pop(x), child: const Text('Cerrar'))],
                      ),
                    ),
                    icon: const Icon(Icons.info_outline, color: Colors.white54),
                  ),
                ],
              ),
              Expanded(
                child: Row(
                  children: [
                    for (var i = 0; i < peleadores.length; i++)
                      Expanded(
                        child: _Ficha(
                          key: Key('boxeador_${peleadores[i].id}'),
                          p: peleadores[i],
                          escogido: i == _cual,
                          retratos: _retratos.isEmpty ? null : _retratos[i ~/ 2],
                          n: i % 2,
                          cuadro: _cuadro,
                          cerca: _cerca && i == _cual,
                          alTocar: buscando ? null : () => _tocarFicha(i),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              _Ropero(ropa: _ropa[_cual], nombre: peleadores[_cual].nombre, alCambiar: buscando ? null : _vestir),
              const SizedBox(height: 6),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Color(0xffff9a8a), fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              if (buscando)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3, color: _oro)),
                    const SizedBox(width: 12),
                    const Flexible(
                      child: Text(
                        'Esperando a que otro jugador entre a pelear…',
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 14),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                      onPressed: _cancelar,
                      child: const Text('Cancelar'),
                    ),
                  ],
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(child: _MiRegistro(_registro, alTocar: _editarApodo)),
                    const SizedBox(width: 14),
                    Flexible(
                      child: _BotonAncho(key: const Key('boxeo_practicar'), texto: 'Practicar', icono: Icons.smart_toy, color: _azul, alTocar: _practicar),
                    ),
                    const SizedBox(width: 14),
                    Flexible(
                      child: _BotonAncho(key: const Key('boxeo_linea'), texto: enLinea ? 'Pelear en línea' : 'Sin conexión', icono: Icons.wifi, color: _rojo, alTocar: enLinea ? _enLinea : null),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _verCargando() {
    final c = _c!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${c.yo.p.nombre}  vs  ${c.rival.p.nombre}', textAlign: TextAlign.center, style: _letraGrande.copyWith(fontSize: 34)),
          const SizedBox(height: 8),
          Text(
            'Tu rival: $_nombreRival',
            style: const TextStyle(color: _oro, fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 18),
          const CircularProgressIndicator(color: _oro),
        ],
      ),
    );
  }

  Widget _verPelea() {
    final c = _c!, p = _pintor!;
    return LayoutBuilder(
      builder: (_, t) {
        // Todo se mide según el alto: igual de cómodo en un teléfono o una tableta.
        final u = (t.maxHeight / 400).clamp(.7, 1.6);
        return Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: CustomPaint(painter: _PintaPelea(p, c, _cuadro), isComplex: true, willChange: true)),
            ListenableBuilder(listenable: _tablero, builder: (_, _) => _verTablero(c, u)),
            Positioned(
              left: 0,
              bottom: 0,
              width: t.maxWidth * .42,
              height: t.maxHeight * .72,
              child: _Palanca(u: u, alMover: (o) => _palanca = o),
            ),
            Positioned(
              right: 14 * u,
              bottom: 10 * u,
              child: SafeArea(
                child: ListenableBuilder(
                  listenable: _tablero,
                  // Mientras se presentan, los botones no hacen nada: le dejan el lugar a las fichas.
                  builder: (_, botones) => Opacity(opacity: _presentando(c) ? 0 : 1, child: botones),
                  child: _verBotones(u),
                ),
              ),
            ),
            ListenableBuilder(listenable: _tablero, builder: (_, _) => _verEncima(c, u)),
          ],
        );
      },
    );
  }

  Widget _verBotones(double u) {
    Widget b(String llave, String texto, double r, Color color, VoidCallback f, {IconData? icono}) => _BotonGolpe(key: Key(llave), texto: texto, icono: icono, r: r * u, color: color, alTocar: f);
    // Los golpes a la derecha; la defensa, hacia el centro.
    return SizedBox(
      width: 292 * u,
      height: 272 * u,
      child: Stack(
        children: [
          Positioned(right: 82 * u, bottom: 0, child: b('golpe_jab', 'JAB', 38, const Color(0xffd2262b), () => _golpe(Golpe.jab))),
          Positioned(right: 0, bottom: 26 * u, child: b('golpe_recto', 'RECTO', 38, const Color(0xffd2262b), () => _golpe(Golpe.recto))),
          Positioned(right: 88 * u, bottom: 84 * u, child: b('golpe_gancho', 'GANCHO', 38, const Color(0xffc25a12), _gancho)),
          Positioned(right: 6 * u, bottom: 112 * u, child: b('golpe_upper', 'UPPER', 38, const Color(0xffc25a12), () => _golpe(Golpe.upper))),
          Positioned(right: 0, bottom: 194 * u, child: b('golpe_overhead', 'OVERHEAD', 36, const Color(0xff8f3fb0), () => _golpe(Golpe.overhead), icono: Icons.gavel)),
          // El golpe especial, con los que quedan.
          Positioned(
            right: 84 * u,
            bottom: 186 * u,
            child: ListenableBuilder(
              listenable: _tablero,
              builder: (_, _) {
                final n = _c?.yo.volados ?? 0, si = _c?.yo.puedeVolado ?? false;
                return Opacity(opacity: si ? 1 : .45, child: b('golpe_volado', 'VOLADO ×$n', 36, si ? const Color(0xffe0a010) : const Color(0xff555b66), _volado, icono: Icons.bolt));
              },
            ),
          ),
          Positioned(
            left: 34 * u,
            bottom: 2 * u,
            child: _BotonGolpe(key: const Key('bloqueo'), texto: 'BLOQUEO', icono: Icons.shield, r: 35 * u, color: _azul, alTocar: () => _bloquea = true, alSoltar: () => _bloquea = false),
          ),
          Positioned(
            left: 24 * u,
            bottom: 82 * u,
            child: b('esquiva', 'ESQUIVA', 33, const Color(0xff178a6a), _esquiva, icono: Icons.directions_run),
          ),
          Positioned(
            left: 60 * u,
            bottom: 168 * u,
            child: _Interruptor(key: const Key('al_cuerpo'), si: _alCuerpo, u: u, alTocar: () => setState(() => _alCuerpo = !_alCuerpo)),
          ),
        ],
      ),
    );
  }

  Widget _verTablero(Combate c, double u) {
    final s = c.restante.ceil();
    final reloj = c.fase == Fase.pelea ? '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}' : (c.fase == Fase.descanso ? 'Descanso' : '—');
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.fromLTRB(10 * u, 6 * u, 10 * u, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _Barras(c.yo, 'Tú', u, color: c.anfitrion ? _rojo : _azul)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 8 * u),
                child: Container(
                  width: 92 * u,
                  padding: EdgeInsets.symmetric(vertical: 4 * u),
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(8 * u),
                    border: Border.all(color: const Color(0x55ffc43a)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        child: Text(
                          reloj,
                          style: TextStyle(color: Colors.white, fontSize: 20 * u, fontWeight: FontWeight.w900, fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                      ),
                      Text(
                        'Asalto ${c.asalto} de $asaltos',
                        style: TextStyle(color: _oro, fontSize: 10 * u, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(child: _Barras(c.rival, _nombreRival, u, color: c.anfitrion ? _azul : _rojo, derecha: true)),
              SizedBox(width: 6 * u),
              _BotonChico(llave: 'camara', icono: Icons.videocam, ayuda: 'Cambiar la cámara', u: u, alTocar: () => setState(() => _pintor?.cambiarVista())),
              SizedBox(width: 4 * u),
              _BotonChico(llave: 'dejar', icono: Icons.close, ayuda: 'Dejar la pelea', u: u, alTocar: () => unawaited(_preguntarSalida())),
            ],
          ),
        ),
      ),
    );
  }

  Widget _verEncima(Combate c, double u) {
    if (c.fase == Fase.fin && _tFin > (c.motivo == 'Nocaut' ? 2.6 : 1.4)) return _verFinal(c, u);
    if (c.yo.accion == Accion.caido && c.fase != Fase.fin) {
      return GestureDetector(
        key: const Key('levantate'),
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => c.empujon(c.yo),
        child: ColoredBox(
          color: const Color(0x66000000),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${max(1, c.yo.conteo)}', style: _letraGrande.copyWith(fontSize: 92 * u)),
                Text('¡LEVÁNTATE! Toca rápido', style: _letraGrande.copyWith(fontSize: 26 * u)),
                SizedBox(height: 10 * u),
                SizedBox(width: 240 * u, child: _Barra(c.yo.levanta, _oro, 14 * u)),
              ],
            ),
          ),
        ),
      );
    }
    var texto = '';
    if (c.fase == Fase.presentacion) {
      final s = c.restante.ceil();
      final espera = _enlace != null && !_enlace!.listo;
      if (_presentando(c)) return _verPresentacion(c, u);
      texto = espera ? 'Esperando a $_nombreRival…' : '$s';
    } else if (!c.rival.enPie && c.rival.conteo > 0 && c.fase == Fase.pelea) {
      texto = '${c.rival.conteo}';
    } else if (_avisoT > 0) {
      texto = _aviso;
    } else if (_enlace?.esperando ?? false) {
      texto = 'Conexión lenta…';
    } else if (c.fase == Fase.descanso) {
      texto = 'Asalto ${c.asalto + 1} en ${c.restante.ceil()}';
    }
    if (texto.isEmpty) return const SizedBox();
    return IgnorePointer(
      child: Align(
        alignment: const Alignment(0, -.42),
        child: Text(
          texto,
          textAlign: TextAlign.center,
          style: _letraGrande.copyWith(fontSize: (texto.length < 3 ? 72 : 30) * u),
        ),
      ),
    );
  }

  bool _presentando(Combate c) => c.fase == Fase.presentacion && c.restante > 3 && (_enlace?.listo ?? true);

  /// Antes de la campana: quién pelea, su apodo y las peleas que lleva cada jugador.
  Widget _verPresentacion(Combate c, double u) {
    Widget lado(Peleador p, String quien, String apodo, Marca? m, Color color, Key llave) => Container(
      key: llave,
      width: 218 * u,
      padding: EdgeInsets.symmetric(horizontal: 12 * u, vertical: 9 * u),
      decoration: BoxDecoration(
        color: const Color(0xd910141f),
        borderRadius: BorderRadius.circular(14 * u),
        border: Border.all(color: color, width: 2.5 * u),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            quien,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.white70, fontSize: 12 * u, fontWeight: FontWeight.w700),
          ),
          FittedBox(
            child: Text(p.nombre, style: _letraGrande.copyWith(fontSize: 28 * u)),
          ),
          if (apodo.isNotEmpty)
            FittedBox(
              child: Text(
                '"$apodo"',
                style: TextStyle(color: _oro, fontSize: 18 * u, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic),
              ),
            ),
          SizedBox(height: 5 * u),
          if (m != null)
            FittedBox(
              child: Text(
                '$m',
                style: TextStyle(color: Colors.white, fontSize: 14 * u, fontWeight: FontWeight.w800),
              ),
            ),
        ],
      ),
    );
    return IgnorePointer(
      child: Align(
        alignment: const Alignment(0, .92),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              lado(c.yo.p, 'Tú', _registro.apodo, _miMarca, c.anfitrion ? _rojo : _azul, const Key('presenta_yo')),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12 * u),
                child: Text('VS', style: _letraGrande.copyWith(fontSize: 34 * u, color: _oro)),
              ),
              lado(c.rival.p, _nombreRival, _apodoRival, _marcaRival, c.anfitrion ? _azul : _rojo, const Key('presenta_rival')),
            ],
          ),
        ),
      ),
    );
  }

  Widget _verFinal(Combate c, double u) {
    final (titulo, color) = switch (c.resultado) {
      Final.gana => ('¡GANASTE!', _oro),
      Final.pierde => ('PERDISTE', const Color(0xffff8a7a)),
      _ => ('EMPATE', Colors.white),
    };
    final ganador = switch (c.resultado) {
      Final.gana => conApodo(c.yo.p.nombre, _registro.apodo),
      Final.pierde => conApodo(c.rival.p.nombre, _apodoRival),
      _ => '',
    };
    String cuenta(Boxeador b) => '${b.conectados} de ${b.lanzados}';
    return ColoredBox(
      color: const Color(0x88000000),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 18),
            decoration: BoxDecoration(
              color: const Color(0xee10141f),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: color, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(titulo, style: _letraGrande.copyWith(color: color, fontSize: 42)),
                if (ganador.isNotEmpty)
                  Text(
                    'Ganó $ganador',
                    key: const Key('ganador'),
                    style: const TextStyle(color: _oro, fontSize: 24, fontWeight: FontWeight.w900),
                  ),
                Text(
                  c.motivo,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Text('Tus golpes: ${cuenta(c.yo)}    Tumbaste ${c.rival.caidas}', style: const TextStyle(color: Colors.white70, fontSize: 15)),
                Text('Tu récord: ${_registro.marca}', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                _BotonAncho(key: const Key('boxeo_otra'), texto: 'Otra pelea', icono: Icons.replay, color: _rojo, alTocar: _volverAEscoger),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PintaPelea extends CustomPainter {
  _PintaPelea(this.p, this.c, Listenable cuadro) : super(repaint: cuadro);
  final PintorBoxeo p;
  final Combate c;
  @override
  void paint(Canvas canvas, Size size) => p.pintar(canvas, size, c);
  @override
  bool shouldRepaint(_PintaPelea o) => true;
}

class _PintaRetrato extends CustomPainter {
  _PintaRetrato(this.p, this.n, this.zoom, Listenable cuadro) : super(repaint: cuadro);
  final PintorBoxeo p;
  final int n;
  final double zoom;
  @override
  void paint(Canvas canvas, Size size) => p.retrato(canvas, size, n, zoom);
  @override
  bool shouldRepaint(_PintaRetrato o) => true;
}

class _Ficha extends StatelessWidget {
  const _Ficha({super.key, required this.p, required this.escogido, required this.retratos, required this.n, required this.cuadro, required this.alTocar, this.cerca = false});
  final Peleador p;
  final bool escogido, cerca;
  final PintorBoxeo? retratos;
  final int n;
  final Listenable cuadro;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    Widget dato(String t, double v) => Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        children: [
          SizedBox(
            width: 74,
            child: Text(
              t,
              style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          SizedBox(width: 74, child: _Barra(v, _oro, 7)),
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: escogido,
      child: GestureDetector(
        onTap: alTocar,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: escogido ? const Color(0x55394a7a) : const Color(0x33202840),
            border: Border.all(color: escogido ? _oro : const Color(0x33ffffff), width: escogido ? 3 : 1.5),
          ),
          child: LayoutBuilder(
            builder: (_, t) => TweenAnimationBuilder<double>(
              tween: Tween(end: cerca ? 1 : 0),
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeInOut,
              builder: (_, zoom, datos) => Stack(
                fit: StackFit.expand,
                children: [
                  // De cerca, el rostro ocupa toda la ficha.
                  Padding(
                    padding: EdgeInsets.only(right: ((t.maxWidth * .54).clamp(84, 124) + 8) * (1 - zoom)),
                    child: retratos == null ? const Center(child: CircularProgressIndicator(color: _oro)) : CustomPaint(painter: _PintaRetrato(retratos!, n, zoom, cuadro), size: Size.infinite),
                  ),
                  if (zoom < 1) Opacity(opacity: (1 - zoom * 2).clamp(0, 1), child: datos),
                  if (zoom > .5)
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Opacity(
                        opacity: (zoom * 2 - 1).clamp(0, 1),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            p.nombre,
                            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, shadows: [Shadow(blurRadius: 6), Shadow(blurRadius: 3)]),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              child: Row(
              children: [
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 6, 8, 6),
                  child: SizedBox(
                    // Con cuatro fichas, lo escrito cede para que se vea el boxeador.
                    width: (t.maxWidth * .54).clamp(84, 124),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: 150,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                p.nombre,
                                maxLines: 1,
                                style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900, height: 1.1),
                              ),
                            ),
                            Text(
                              '${p.edad} años · ${p.estatura.toStringAsFixed(2).replaceAll('.', ',')} m',
                              style: const TextStyle(color: _oro, fontSize: 14, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(p.estilo, style: const TextStyle(color: Colors.white, fontSize: 13)),
                            const SizedBox(height: 4),
                            dato('Fuerza', (p.fuerza - .7) / .5),
                            dato('Rapidez', (p.velocidad - .7) / .5),
                            dato('Alcance', (p.alcance - .85) / .30),
                            dato('Aguante', (p.aguante - .7) / .5),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Para escoger el short y el color de los guantes.
class _Ropero extends StatefulWidget {
  const _Ropero({required this.ropa, required this.nombre, required this.alCambiar});
  final Atuendo ropa;
  final String nombre;
  final ValueChanged<Atuendo>? alCambiar;

  @override
  State<_Ropero> createState() => _RoperoState();
}

class _RoperoState extends State<_Ropero> {
  Atuendo get ropa => widget.ropa;
  ValueChanged<Atuendo>? get alCambiar => widget.alCambiar;

  /// Todos los shorts en pequeño, pintados una sola vez: la pantalla se mueve todo el tiempo y
  /// volver a pintarlos en cada cuadro gasta demasiado.
  ui.Image? _tira;

  @override
  void initState() {
    super.initState();
    unawaited(_pintarTira());
  }

  @override
  void didUpdateWidget(_Ropero o) {
    super.didUpdateWidget(o);
    if (o.nombre != widget.nombre) unawaited(_pintarTira());
  }

  Future<void> _pintarTira() async {
    final nombre = widget.nombre, rec = ui.PictureRecorder(), c = Canvas(rec);
    for (final s in shorts) {
      _pintarShortito(c, const Size(_lado, _lado), s, nombre);
      c.translate(_lado, 0);
    }
    final pic = rec.endRecording(), im = await pic.toImage(_lado.toInt() * shorts.length, _lado.toInt());
    pic.dispose();
    if (!mounted || nombre != widget.nombre) return im.dispose();
    final antes = _tira;
    setState(() => _tira = im);
    antes?.dispose();
  }

  @override
  void dispose() {
    _tira?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget opcion(Key k, String que, bool puesta, Atuendo a, Widget dibujo) => Tooltip(
      message: que,
      child: Semantics(
        button: true,
        selected: puesta,
        label: que,
        child: GestureDetector(
          key: k,
          onTap: alCambiar == null ? null : () => alCambiar!(a),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: 44,
            height: 44,
            margin: const EdgeInsets.only(right: 6),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: const Color(0x33202840),
              border: Border.all(color: puesta ? _oro : const Color(0x44ffffff), width: puesta ? 3 : 1),
            ),
            child: dibujo,
          ),
        ),
      ),
    );
    Widget fila(String titulo, List<Widget> l) => Expanded(
      child: Row(
        children: [
          Text(
            titulo,
            style: const TextStyle(color: _oro, fontSize: 13, fontWeight: FontWeight.w900),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: l),
            ),
          ),
        ],
      ),
    );
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          fila('SHORT', [
            for (final (i, s) in shorts.indexed)
              opcion(Key('short_$i'), s.nombre, i == ropa.pantalon, ropa.con(pantalon: i), CustomPaint(painter: _PintaShort(_tira, i))),
          ]),
          const SizedBox(width: 12),
          fila('GUANTES', [
            for (final (i, g) in guantes.indexed)
              opcion(
                Key('guante_$i'),
                'Guantes ${g.nombre.toLowerCase()}',
                i == ropa.guante,
                ropa.con(guante: i),
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(center: const Alignment(-.35, -.4), colors: [Color.lerp(Color(g.color), Colors.white, .45)!, Color(g.color), Color.lerp(Color(g.color), Colors.black, .35)!], stops: const [0, .45, 1]),
                  ),
                ),
              ),
          ]),
        ],
      ),
    );
  }
}

const _lado = 96.0;

/// Un short en pequeño: la faja y las dos piernas vistas de frente.
void _pintarShortito(Canvas canvas, Size size, Short s, String nombre) {
  final w = size.width, h = size.height;
  final forma = Path()
    ..moveTo(w * .12, 0)
    ..lineTo(w * .88, 0)
    ..lineTo(w, h)
    ..lineTo(w * .55, h)
    ..lineTo(w * .5, h * .55)
    ..lineTo(w * .45, h)
    ..lineTo(0, h)
    ..close();
  void pedazo(Rect de, Rect a) {
    canvas
      ..save()
      ..clipRect(a)
      ..translate(a.left, a.top)
      ..scale(a.width / de.width, a.height / de.height)
      ..translate(-de.left, -de.top);
    pintarShort(canvas, s, nombre);
    canvas.restore();
  }

  canvas
    ..save()
    ..clipPath(forma);
  pedazo(Rect.fromLTWH(zonaPiernaD.left + 96, zonaPiernaD.top, 290, 320), Rect.fromLTWH(0, h * .20, w / 2, h * .8));
  pedazo(Rect.fromLTWH(zonaPiernaI.left + 126, zonaPiernaI.top, 290, 320), Rect.fromLTWH(w / 2, h * .20, w / 2, h * .8));
  pedazo(const Rect.fromLTWH(380, 0, 264, 72), Rect.fromLTWH(0, 0, w, h * .22));
  canvas.restore();
}

class _PintaShort extends CustomPainter {
  const _PintaShort(this.tira, this.i);
  final ui.Image? tira;
  final int i;
  @override
  void paint(Canvas canvas, Size size) {
    final t = tira;
    if (t != null) canvas.drawImageRect(t, Rect.fromLTWH(i * _lado, 0, _lado, _lado), Offset.zero & size, Paint()..filterQuality = FilterQuality.medium);
  }

  @override
  bool shouldRepaint(_PintaShort o) => o.tira != tira || o.i != i;
}

class _Barra extends StatelessWidget {
  const _Barra(this.v, this.color, this.alto, {this.derecha = false, this.tope = 1});
  final double v, alto;
  final Color color;
  final bool derecha;

  /// Hasta dónde puede volver a llenarse: lo demás se ve apagado.
  final double tope;
  @override
  Widget build(BuildContext context) => Container(
    height: alto,
    alignment: derecha ? Alignment.centerRight : Alignment.centerLeft,
    decoration: BoxDecoration(
      color: const Color(0xaa000000),
      borderRadius: BorderRadius.circular(alto / 2),
      border: Border.all(color: const Color(0x44ffffff)),
    ),
    foregroundDecoration: tope >= .995
        ? null
        : BoxDecoration(
            borderRadius: BorderRadius.circular(alto / 2),
            gradient: LinearGradient(
              begin: derecha ? Alignment.centerRight : Alignment.centerLeft,
              end: derecha ? Alignment.centerLeft : Alignment.centerRight,
              stops: [tope, tope],
              colors: const [Color(0x00000000), Color(0x996a1c1c)],
            ),
          ),
    child: FractionallySizedBox(
      widthFactor: v.clamp(0.0, 1.0),
      heightFactor: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(alto / 2)),
      ),
    ),
  );
}

/// El nombre y lo que le queda a cada uno: cabeza, cuerpo y energía.
class _Barras extends StatelessWidget {
  const _Barras(this.b, this.quien, this.u, {required this.color, this.derecha = false});
  final Boxeador b;
  final String quien;
  final double u;
  final Color color;
  final bool derecha;
  @override
  Widget build(BuildContext context) {
    Widget fila(String t, double v, Color k, double alto, [double tope = 100]) {
      final letra = SizedBox(
        width: 44 * u,
        child: Text(
          t,
          textAlign: derecha ? TextAlign.right : TextAlign.left,
          style: TextStyle(color: Colors.white, fontSize: 9.5 * u, fontWeight: FontWeight.w700, shadows: const [Shadow(blurRadius: 4)]),
        ),
      );
      final barra = Expanded(
        child: _Barra(v / 100, k, alto * u, derecha: !derecha, tope: tope / 100),
      );
      return Padding(
        padding: EdgeInsets.only(top: 2.5 * u),
        child: Row(children: derecha ? [barra, letra] : [letra, barra]),
      );
    }

    final vida = b.cabeza > 50 ? const Color(0xff5fd35a) : (b.cabeza > 25 ? const Color(0xffffb52e) : const Color(0xffff4a3a));
    return Column(
      crossAxisAlignment: derecha ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: derecha ? MainAxisAlignment.end : MainAxisAlignment.start,
          textDirection: derecha ? TextDirection.rtl : TextDirection.ltr,
          children: [
            Flexible(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 7 * u, vertical: 1.5 * u),
                decoration: BoxDecoration(color: color.withValues(alpha: .85), borderRadius: BorderRadius.circular(5 * u)),
                child: Text(
                  '${b.p.nombre} · $quien',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: 12 * u, fontWeight: FontWeight.w900),
                ),
              ),
            ),
            SizedBox(width: 7 * u),
            Text(
              b.agotado > 0 ? 'Agotado' : 'Fuerza ${(b.poder * 100).round()} %',
              textDirection: TextDirection.ltr,
              style: TextStyle(color: b.poder > .7 ? Colors.white : const Color(0xffff9a5a), fontSize: 11 * u, fontWeight: FontWeight.w900, shadows: const [Shadow(blurRadius: 4)]),
            ),
          ],
        ),
        fila('Cabeza', b.cabeza, vida, 9),
        fila('Cuerpo', b.cuerpo, const Color(0xff48b0e8), 6.5),
        fila('Energía', b.energia, b.cansado ? const Color(0xffff6a3a) : _oro, 6.5, b.fondo),
      ],
    );
  }
}

class _BotonChico extends StatelessWidget {
  const _BotonChico({required this.llave, required this.icono, required this.ayuda, required this.u, required this.alTocar});
  final String llave, ayuda;
  final IconData icono;
  final double u;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: ayuda,
    child: GestureDetector(
      key: Key(llave),
      behavior: HitTestBehavior.opaque,
      onTap: alTocar,
      child: Container(
        width: 36 * u,
        height: 36 * u,
        decoration: const BoxDecoration(color: _panel, shape: BoxShape.circle),
        child: Icon(icono, color: Colors.white, size: 20 * u),
      ),
    ),
  );
}

/// El apodo y el récord de quien usa este teléfono; al tocarlo se cambia el apodo.
class _MiRegistro extends StatelessWidget {
  const _MiRegistro(this.r, {required this.alTocar});
  final Registro r;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    key: const Key('apodo'),
    style: OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      side: const BorderSide(color: _oro, width: 1.5),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
    ),
    onPressed: alTocar,
    icon: const Icon(Icons.edit, color: _oro, size: 20),
    label: FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            r.apodo.isEmpty ? 'Ponte un apodo' : '"${r.apodo}"',
            style: const TextStyle(color: _oro, fontSize: 16, fontWeight: FontWeight.w900),
          ),
          Text('Récord: ${r.marca}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    ),
  );
}

class _DialogoApodo extends StatefulWidget {
  const _DialogoApodo(this.antes);
  final String antes;
  @override
  State<_DialogoApodo> createState() => _DialogoApodoState();
}

class _DialogoApodoState extends State<_DialogoApodo> {
  late final _texto = TextEditingController(text: widget.antes);

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _listo() => Navigator.pop(context, _texto.text);

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Tu apodo'),
    content: TextField(
      key: const Key('apodo_texto'),
      controller: _texto,
      autofocus: true,
      maxLength: largoApodo,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _listo(),
      decoration: const InputDecoration(hintText: 'Manos de acero', helperText: 'Sale junto al nombre de tu boxeador'),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      FilledButton(key: const Key('apodo_listo'), onPressed: _listo, child: const Text('Guardar')),
    ],
  );
}

class _BotonAncho extends StatelessWidget {
  const _BotonAncho({super.key, required this.texto, required this.icono, required this.color, required this.alTocar});
  final String texto;
  final IconData icono;
  final Color color;
  final VoidCallback? alTocar;
  @override
  Widget build(BuildContext context) => FilledButton.icon(
    style: FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: Colors.white,
      disabledBackgroundColor: const Color(0xff39404e),
      disabledForegroundColor: Colors.white60,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
    ),
    onPressed: alTocar,
    icon: Icon(icono),
    label: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis),
  );
}

/// Responde en el instante en que se toca (no al soltar), y varios a la vez.
/// La lista de combinaciones, con los botones que hay que tocar.
class _DialogoCombos extends StatelessWidget {
  const _DialogoCombos();

  static String _boton(Golpe g) => switch (g) {
    Golpe.jab => 'JAB',
    Golpe.recto => 'RECTO',
    Golpe.upper => 'UPPER',
    Golpe.overhead => 'OVERHEAD',
    _ => 'GANCHO',
  };

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Combos'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Tócalos seguidos. Si alguno de los primeros hace contacto, el último pega mucho más fuerte.'),
          for (final c in Combo.values)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '${c.nombre}: ', style: const TextStyle(fontWeight: FontWeight.w900)),
                    TextSpan(text: '${c.golpes.map(_boton).join(' → ')}${c.alCuerpo ? ' (todo AL CUERPO)' : ''}'),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar'))],
  );
}

class _BotonGolpe extends StatefulWidget {
  const _BotonGolpe({super.key, required this.texto, required this.r, required this.color, required this.alTocar, this.alSoltar, this.icono});
  final String texto;
  final double r;
  final Color color;
  final VoidCallback alTocar;
  final VoidCallback? alSoltar;
  final IconData? icono;
  @override
  State<_BotonGolpe> createState() => _BotonGolpeState();
}

class _BotonGolpeState extends State<_BotonGolpe> {
  int? _dedo;

  void _suelta(PointerEvent e) {
    if (e.pointer != _dedo) return;
    setState(() => _dedo = null);
    widget.alSoltar?.call();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.r, abajo = _dedo != null;
    final k = widget.color;
    return Semantics(
      button: true,
      label: widget.texto,
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) {
          if (_dedo != null) return;
          setState(() => _dedo = e.pointer);
          widget.alTocar();
        },
        onPointerUp: _suelta,
        onPointerCancel: _suelta,
        child: Container(
          width: r * 2,
          height: r * 2,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(center: const Alignment(-.3, -.4), colors: [Color.lerp(k, Colors.white, abajo ? .55 : .28)!.withValues(alpha: .82), k.withValues(alpha: .68)]),
            border: Border.all(color: Colors.white.withValues(alpha: abajo ? .95 : .45), width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icono != null) Icon(widget.icono, color: Colors.white, size: r * .66),
              Text(
                widget.texto,
                style: TextStyle(color: Colors.white, fontSize: r * (widget.icono == null ? .38 : .28), fontWeight: FontWeight.w900, shadows: const [Shadow(blurRadius: 4)]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A dónde van los golpes: a la cabeza o al cuerpo.
class _Interruptor extends StatelessWidget {
  const _Interruptor({super.key, required this.si, required this.u, required this.alTocar});
  final bool si;
  final double u;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) {
    Widget mitad(String t, bool v) => Container(
      alignment: Alignment.center,
      width: 62 * u,
      height: 32 * u,
      decoration: BoxDecoration(color: v ? _oro : Colors.transparent, borderRadius: BorderRadius.circular(16 * u)),
      child: Text(
        t,
        style: TextStyle(color: v ? const Color(0xff2a1a00) : Colors.white, fontSize: 12 * u, fontWeight: FontWeight.w900),
      ),
    );
    return Semantics(
      button: true,
      label: si ? 'Golpes al cuerpo' : 'Golpes a la cabeza',
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => alTocar(),
        child: DecoratedBox(
          decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(16 * u)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [mitad('Cabeza', !si), mitad('Cuerpo', si)]),
        ),
      ),
    );
  }
}

/// La palanca aparece donde se apoya el dedo.
class _Palanca extends StatefulWidget {
  const _Palanca({required this.u, required this.alMover});
  final double u;
  final ValueChanged<Offset> alMover;
  @override
  State<_Palanca> createState() => _PalancaState();
}

class _PalancaState extends State<_Palanca> {
  int? _dedo;
  Offset _centro = Offset.zero, _v = Offset.zero;

  void _suelta(PointerEvent e) {
    if (e.pointer != _dedo) return;
    setState(() {
      _dedo = null;
      _v = Offset.zero;
    });
    widget.alMover(Offset.zero);
  }

  @override
  Widget build(BuildContext context) {
    final r = 54 * widget.u;
    return LayoutBuilder(
      builder: (_, t) {
        final o = _dedo == null ? Offset(r * 1.75, t.maxHeight - r * 1.45) : _centro;
        return Listener(
          key: const Key('palanca'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) {
            if (_dedo != null) return;
            setState(() {
              _dedo = e.pointer;
              _centro = e.localPosition;
            });
          },
          onPointerMove: (e) {
            if (e.pointer != _dedo) return;
            var d = (e.localPosition - _centro) / r;
            if (d.distance > 1) d = d / d.distance;
            setState(() => _v = d);
            widget.alMover(d.distance < .16 ? Offset.zero : d);
          },
          onPointerUp: _suelta,
          onPointerCancel: _suelta,
          child: Stack(
            children: [
              Positioned(
                left: o.dx - r,
                top: o.dy - r,
                child: Container(
                  width: r * 2,
                  height: r * 2,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x44000000),
                    border: Border.all(color: const Color(0x66ffffff), width: 2),
                  ),
                ),
              ),
              Positioned(
                left: o.dx + _v.dx * r * .7 - r * .42,
                top: o.dy + _v.dy * r * .7 - r * .42,
                child: Container(
                  width: r * .84,
                  height: r * .84,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xaaffffff)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
