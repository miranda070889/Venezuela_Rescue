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
import 'fondo_arena.dart';
import 'modalidad.dart';
import 'peleadores.dart';
import 'pintor_boxeo.dart';
import 'registro.dart';
import 'sonido_boxeo.dart';
import 'version.dart';
import 'vibracion.dart';

const _oro = Color(0xffffc43a), _fondo = Color(0xff0b0d14), _panel = Color(0xcc10141f), _rojo = Color(0xffd2262b), _azul = Color(0xff2a62d8), _fucsia = Color(0xffd92a7c), _verde = Color(0xff16a457);

/// El filo de la ficha del peleador y sus barras: un turquesa que resalta la piel y los guantes.
const _vivo = Color(0xff2ec9bd);

/// Sobre el fondo de la arena todo va en paneles de color casi sólidos: si no, el público tapa las letras.
const _barra = Color(0xe6151c30), _paneles = [Color(0xf0263452), Color(0xf0121a2d)];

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

/// Dónde se pelea en la calle: el ring es solo del boxeo.
const _lugaresCalle = [Escenario.calle, Escenario.vistaHermosa, Escenario.placa, Escenario.jaula, Escenario.vacio, Escenario.fabrica, Escenario.casa];

enum _Etapa { escoger, buscando, cargando, pelea }

class PantallaBoxeo extends StatefulWidget {
  const PantallaBoxeo({super.key, required this.modalidad, this.conexion, this.sonido = true, this.alSalir, this.retratos});

  /// Boxeo puro o pelea callejera: decide las reglas y lo que se puede escoger.
  final Modalidad modalidad;

  /// Para pelear en línea (null: solo práctica).
  final ConexionBoxeo? conexion;
  final bool sonido;

  /// Qué hacer al salir (por defecto, volver a la pantalla anterior).
  final VoidCallback? alSalir;

  /// Los boxeadores de escoger, si ya están armados: esta pantalla se queda con ellos.
  final List<PintorBoxeo>? retratos;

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

  /// La ropa y la habilidad escogidas para cada boxeador. Al entrar a pelear se guardan en el
  /// teléfono (ver Registro.fichas), y la próxima vez aparecen puestas.
  ///
  /// La ropa va aparte en cada modalidad; la habilidad solo existe en la callejera.
  static final _ropas = {
    for (final m in Modalidad.values) m: [for (var i = 0; i < peleadores.length; i++) m.valeTodo ? _ropaDeFabrica(i).deCalle : _ropaDeFabrica(i)],
  };
  List<Atuendo> get _ropa => _ropas[widget.modalidad]!;
  static final _habilidad = [for (final _ in peleadores) Habilidad.recuperacion];
  static Atuendo _ropaDeFabrica(int i) => peleadores[i].id == 'dariana' ? const Atuendo(3, 0, diseno: 1) : peleadores[i].mujer ? Atuendo(shorts.indexWhere((s) => s.dibujo == Dibujo.ribete), 2, diseno: 5) : Atuendo(2 + i % 3, i % guantes.length);

  /// A quiénes ya se les cambió algo desde que se abrió la app: lo guardado no se lo quita.
  static final _tocados = <(Modalidad, int)>{};

  /// Como si se acabara de abrir la app.
  @visibleForTesting
  static void olvidar() {
    _tocados.clear();
    for (var i = 0; i < peleadores.length; i++) {
      for (final l in _ropas.values) {
        l[i] = _ropaDeFabrica(i);
      }
      _habilidad[i] = Habilidad.recuperacion;
    }
  }

  late Atuendo _miRopa, _suRopa;

  /// En la pelea de tres, el segundo rival: su ropa, su nombre y su récord.
  Atuendo _terceraRopa = const Atuendo(2, 2);
  String _nombreTercero = '', _apodoTercero = '';
  Marca? _marcaTercero;

  /// Dónde se pelea en la calle: también se recuerda. El boxeo siempre es en el ring.
  static Escenario _escenario = _lugaresCalle.first;

  Escenario get _miLugar => widget.modalidad.valeTodo ? _escenario : Escenario.estadio;
  Habilidad? get _miHabilidad => widget.modalidad.valeTodo ? _habilidad[_cual] : null;

  /// Dónde es la pelea de ahora: en línea puede ser el que puso el rival.
  Escenario _lugar = Escenario.estadio;
  @visibleForTesting
  Escenario get lugar => _lugar;
  String? _error;

  /// Los boxeadores de la pantalla de escoger, de dos en dos (vacía: cargando).
  /// Los boxeadores de la pantalla de escoger, de dos en dos; los que aún no se armaron, null (su
  /// tarjeta muestra el círculo girando).
  List<PintorBoxeo?> _retratos = [];
  static int get _pares => (peleadores.length + 1) ~/ 2;
  PintorBoxeo? _retrato(int i) => i ~/ 2 < _retratos.length ? _retratos[i ~/ 2] : null;
  bool _cargandoRetratos = false;
  PintorBoxeo? _pintor;
  Combate? _c;
  /// En la práctica, las máquinas (una por rival).
  List<Maquina> _maquinas = const [];
  Enlace? _enlace;
  String _nombreRival = '', _apodoRival = '';

  /// Lo que se está buscando es una pelea de tres, y cuántos hay ya en la sala (0: no se sabe).
  bool _buscandoTrio = false;

  /// Hay alguien esperando con otra versión del juego (-1: más vieja; 1: más nueva; 0: nadie).
  int _otraVersion = 0;
  int _enSala = 0;

  /// Salió de la aplicación mientras buscaba: deja la sala (que nadie se encuentre con quien no está
  /// mirando) y al volver busca otra vez, sin tocar nada.
  bool _buscaAlVolver = false;

  /// El apodo y las peleas de quien usa este teléfono, y las del rival (null: la máquina).
  final _registro = Registro();
  Marca? _marcaRival;

  /// La que se muestra antes de pelear, y si esta pelea ya se anotó.
  Marca _miMarca = const Marca();
  bool _anotada = false;

  Offset _palanca = Offset.zero;
  bool _sinAire = false;
  bool _bloquea = false, _sombra = false, _corre = false, _enBorde = false, _pausa = false, _ganchoIzq = true;

  /// A dónde van los golpes: al cuerpo, o a la cabeza. Lo dicen los dos botones de encima de la
  /// palanca; la palanca solo mueve.
  final _alCuerpo = ValueNotifier<bool>(false);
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
    _sonido.musica(widget.modalidad.name);
    unawaited(_sonido.cargar());
    unawaited(
      _registro.cargar().then((_) {
        if (mounted) setState(_ponerFichas);
      }),
    );
    final listos = widget.retratos;
    if (listos != null) _ponerRetratos(listos);
    unawaited(_cargarRetratos());
    _ticker.start();
  }

  /// Arma la pareja [par] de boxeadores de la pantalla de escoger.
  static Future<PintorBoxeo> _armarPar(Modalidad m, int par) {
    final ropa = _ropas[m]!, i = par * 2, j = min(i + 1, peleadores.length - 1);
    return PintorBoxeo.crear(peleadores[i], peleadores[j], miRopa: ropa[i], suRopa: ropa[j], soloRetrato: true);
  }

  /// La entrada pide antes de abrir la pantalla solo la primera pareja (la del que se ve primero):
  /// las demás se arman ya con la pantalla abierta (ver [_cargarRetratos]).
  static Future<List<PintorBoxeo>> prepararRetratos(Modalidad m) async => [await _armarPar(m, 0)];

  /// Arma las parejas que falten, una por una, empezando por la del boxeador que se está viendo.
  Future<void> _cargarRetratos() async {
    if (_cargandoRetratos) return;
    _cargandoRetratos = true;
    try {
      while (mounted && _etapa != _Etapa.cargando && _etapa != _Etapa.pelea) {
        if (_retratos.length != _pares) _retratos = List<PintorBoxeo?>.generate(_pares, (k) => _retrato(k * 2));
        final faltan = [for (var k = 0; k < _pares; k++) if (_retratos[k] == null) k];
        if (faltan.isEmpty) break;
        final par = faltan.contains(_cual ~/ 2) ? _cual ~/ 2 : faltan.first;
        final p = await _armarPar(widget.modalidad, par);
        // En la pelea no hacen falta: se vuelven a cargar al regresar.
        if (!mounted || _etapa == _Etapa.cargando || _etapa == _Etapa.pelea || _retratos.length != _pares || _retratos[par] != null) {
          p.soltar();
          break;
        }
        setState(() => _ponerPar(par, p));
      }
    } catch (e) {
      debugPrint('Boxeo, retratos: $e');
    } finally {
      _cargandoRetratos = false;
    }
  }

  void _ponerRetratos(List<PintorBoxeo> l) {
    _retratos = List<PintorBoxeo?>.filled(_pares, null);
    for (final (k, p) in l.indexed) {
      _ponerPar(k, p);
    }
  }

  void _ponerPar(int par, PintorBoxeo p) {
    _retratos[par] = p;
    for (var i = par * 2; i < min(par * 2 + 2, peleadores.length); i++) {
      unawaited(p.vestir(i % 2, _ropa[i]));
    }
    _enfocar();
    _acercar();
  }

  void _soltarRetratos() {
    _cerca = false;
    for (final p in _retratos) {
      p?.soltar();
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
    _alCuerpo.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _seFue = DateTime.now();
      _sonido
        ..ambiente(false)
        ..musica(null);
      if (_etapa == _Etapa.pelea && _enlace == null) setState(() => _pausa = true);
      if (_etapa == _Etapa.buscando && widget.conexion != null) {
        _buscaAlVolver = true;
        unawaited(widget.conexion!.cancelar().catchError((Object e) => debugPrint('Boxeo: $e')));
      }
    } else if (state == AppLifecycleState.resumed) {
      final t = _seFue;
      _seFue = null;
      if (_buscaAlVolver && _etapa == _Etapa.buscando) unawaited(_enLinea(jugadores: _buscandoTrio ? 3 : 2));
      _buscaAlVolver = false;
      if (_etapa == _Etapa.pelea) _sonido.ambiente(true);
      if (_etapa == _Etapa.escoger || _etapa == _Etapa.buscando) _sonido.musica(widget.modalidad.name);
      if (t != null && _enlace != null && DateTime.now().difference(t).inSeconds >= 9) {
        _c?.terminar(Final.pierde, 'Saliste de la pelea');
      }
    }
  }

  /// El que está en pantalla es el escogido.
  void _escoger(int i) {
    setState(() {
      _cerca = _vistiendo = false;
      _cual = i;
    });
    _enfocar();
    _acercar();
  }

  /// Tocar la ficha acerca el rostro, y otra vez, lo aleja.
  void _tocarFicha() {
    setState(() {
      _cerca = !_cerca;
      _vistiendo = false;
    });
    _enfocar();
    _acercar();
  }

  void _acercar() {
    for (final (k, p) in _retratos.indexed) {
      if (p == null) continue;
      unawaited(p.acercar(_cerca && k == _cual ~/ 2 ? _cual % 2 : null).catchError((Object e) => debugPrint('Boxeo: $e')));
    }
  }

  void _ponerFichas() {
    for (final (i, p) in peleadores.indexed) {
      // La primera vez en el ring, sale con lo que ya tenía puesto.
      final partes = (_registro.fichas[_clave(p)] ?? _registro.fichas[p.id])?.split('|');
      if (partes == null || _tocados.contains((widget.modalidad, i))) continue;
      final a = Atuendo.leer(partes.first, _ropa[i]);
      _ropa[i] = _permitido(a);
      if (widget.modalidad.valeTodo) _habilidad[i] = Habilidad.leer(partes.last) ?? _habilidad[i];
      if (_retrato(i) case final r?) unawaited(r.vestir(i % 2, _ropa[i]));
    }
  }

  String _clave(Peleador p) => widget.modalidad.valeTodo ? p.id : 'ring_${p.id}';

  /// En el boxeo solo se sube con guantes de boxeo y sin cabezal, también el rival. Y en la calle no hay
  /// guantes de boxeo.
  Atuendo _permitido(Atuendo a) => widget.modalidad.valeTodo ? a.deCalle : a.deBoxeo;

  void _guardarFicha() => unawaited(_registro.guardarFicha(_clave(peleadores[_cual]), '${_ropa[_cual].codigo}|${_miHabilidad?.name ?? ''}'));

  // Se guarda con cada cambio: así sigue puesto aunque se salga sin pelear.
  void _escogerHabilidad(Habilidad h) {
    setState(() {
      _tocados.add((widget.modalidad, _cual));
      _habilidad[_cual] = h;
    });
    _guardarFicha();
  }

  void _vestir(Atuendo a) {
    setState(() {
      _tocados.add((widget.modalidad, _cual));
      _ropa[_cual] = a;
      _vistiendo = true;
      if (_retrato(_cual) case final r?) unawaited(r.vestir(_cual % 2, a));
    });
    _guardarFicha();
    _enfocar();
  }

  /// El grupo del ropero que se está viendo, y si ya se tocó: mientras se le cambia algo, el
  /// boxeador se muestra por donde lo lleva.
  late int _grupo = widget.modalidad.valeTodo ? _gruposCalle.first : _gruposBoxeo.first;
  bool _vistiendo = false;

  void _verGrupo(int g) {
    setState(() {
      _grupo = g;
      _vistiendo = true;
    });
    _enfocar();
  }

  void _enfocar() {
    final a = _ropa[_cual];
    final e = !_vistiendo
        ? Enfoque.busto
        : switch (_grupo) {
            0 || 3 || _grupoMono => Enfoque.cuerpo,
            1 || _grupoPoder || _grupoLugar || _grupoCamisa => Enfoque.busto,
            _grupoCabezal => Enfoque.cabeza,
            2 => switch (a.donde) {
              Lugar.brazoIzq => Enfoque.brazoIzq,
              Lugar.brazoDer => Enfoque.brazoDer,
              Lugar.espalda => Enfoque.espalda,
              Lugar.pecho => Enfoque.busto,
              Lugar.piernaIzq => Enfoque.piernaIzq,
              Lugar.piernaDer => Enfoque.piernaDer,
            },
            _ => Enfoque.piernas,
          };
    for (var i = 0; i < peleadores.length; i++) {
      _retrato(i)?.enfocar(i % 2, i == _cual ? e : Enfoque.busto);
    }
  }

  // --- Escoger y buscar ---------------------------------------------------------------------

  /// En Street Fight, la práctica pregunta contra cuántas máquinas.
  Future<void> _escogerPractica() async {
    final dos = await showDialog<bool>(
      context: context,
      barrierColor: _velo,
      builder: (x) => _Ventana(
        titulo: 'Practicar',
        texto: '¿Contra cuántas máquinas?',
        opciones: [
          _Opcion(key: const Key('practica_1v1'), texto: '1 vs 1', detalle: 'Contra una máquina', icono: Icons.person, color: _azul, alTocar: () => Navigator.pop(x, false)),
          _Opcion(key: const Key('practica_1v2'), texto: '1 vs 2', detalle: 'Todos contra todos', icono: Icons.groups, color: _fucsia, alTocar: () => Navigator.pop(x, true)),
        ],
      ),
    );
    if (dos == null || !mounted) return;
    await _practicar(trio: dos);
  }

  Future<void> _practicar({bool trio = false}) async {
    final otros = [
      for (final p in peleadores)
        if (p != peleadores[_cual]) p,
    ]..shuffle();
    final suyo = otros[0];
    _nombreRival = 'Máquina';
    _apodoRival = '';
    _marcaRival = null;
    _nombreTercero = 'Máquina 2';
    _apodoTercero = '';
    _marcaTercero = null;
    final azar = Random();
    if (trio) {
      _nombreRival = 'Máquina 1';
      final l = Atuendo.variosDistintos([_ropa[_cual], _permitido(Atuendo.alAzar(azar)), _permitido(Atuendo.alAzar(azar))], azar.nextInt(1000));
      _miRopa = l[0];
      _suRopa = l[1];
      _terceraRopa = l[2];
    } else {
      final (a, b) = Atuendo.distintos(_ropa[_cual], _permitido(Atuendo.alAzar(azar)), azar.nextInt(1000));
      _miRopa = a;
      _suRopa = b;
    }
    _guardarFicha();
    final valeTodo = widget.modalidad.valeTodo;
    Habilidad? cualquiera() => valeTodo ? Habilidad.values[azar.nextInt(Habilidad.values.length)] : null;
    final c = Combate(
      jaula: _miLugar == Escenario.jaula, vacio: _miLugar == Escenario.vacio, fabrica: _miLugar == Escenario.fabrica, casa: _miLugar == Escenario.casa,
      mio: peleadores[_cual],
      suyo: suyo,
      semilla: DateTime.now().millisecondsSinceEpoch,
      miHabilidad: _miHabilidad,
      suHabilidad: cualquiera(),
      combos: valeTodo,
      rafagas: valeTodo,
      patadas: valeTodo,
      correr: valeTodo,
      objetos: valeTodo ? Objetos(azar.nextInt(1 << 30)) : null,
      mas: [if (trio) otros[1]],
      masHabilidades: [if (trio) cualquiera()],
    );
    await _empezar(c, null, _miLugar);
  }

  /// [jugadores]: 2, la de uno contra uno; 3, todos contra todos.
  Future<void> _enLinea({int jugadores = 2}) async {
    final red = widget.conexion!;
    setState(() {
      _etapa = _Etapa.buscando;
      _buscandoTrio = jugadores == 3;
      _enSala = _otraVersion = 0;
      _error = null;
    });
    try {
      final e = await red.buscar(
        modalidad: widget.modalidad,
        peleador: peleadores[_cual].id,
        atuendo: _ropa[_cual].codigo,
        apodo: _registro.apodo,
        escenario: _miLugar.name,
        habilidad: _miHabilidad?.name ?? '',
        marca: _registro.marca,
        jugadores: jugadores,
        alContar: (n) {
          if (mounted && _etapa == _Etapa.buscando && n != _enSala) setState(() => _enSala = n);
        },
        alOtraVersion: (n) {
          if (mounted && _etapa == _Etapa.buscando) setState(() => _otraVersion = n);
        },
      );
      if (e == null) return;
      if (!mounted || _etapa != _Etapa.buscando) return unawaited(e.canal.salir());
      _guardarFicha();
      if (e.otros.length == 2) return await _empezarTrio(e);
      // El nombre que mande no se muestra: una versión vieja envía el del perfil del juego anterior.
      _nombreRival = 'Rival';
      _apodoRival = e.apodo;
      _marcaRival = e.marca;
      final valeTodo = widget.modalidad.valeTodo;
      // Se pelea donde diga el primero que entró a la sala (una versión vieja puede decir el estadio).
      final lugar = e.anfitrion || !valeTodo ? _miLugar : _lugarDe(e);
      final c = Combate(jaula: lugar == Escenario.jaula, vacio: lugar == Escenario.vacio, fabrica: lugar == Escenario.fabrica, casa: lugar == Escenario.casa, mio: peleadores[_cual], suyo: peleadorDe(e.peleador), anfitrion: e.anfitrion, remoto: true, miHabilidad: _miHabilidad, suHabilidad: valeTodo ? Habilidad.leer(e.habilidad) : null, combos: valeTodo, rafagas: valeTodo, patadas: valeTodo, correr: valeTodo, objetos: valeTodo ? Objetos(e.semilla) : null);
      // Los dos teléfonos hacen la misma cuenta: el anfitrión conserva sus guantes.
      final suya = _permitido(Atuendo.leer(e.atuendo, const Atuendo(1, 1)));
      if (e.anfitrion) {
        final (a, b) = Atuendo.distintos(_ropa[_cual], suya, e.semilla);
        _miRopa = a;
        _suRopa = b;
      } else {
        final (a, b) = Atuendo.distintos(suya, _ropa[_cual], e.semilla);
        _suRopa = a;
        _miRopa = b;
      }
      await _empezar(c, Enlace(c, e.canal), lugar);
    } catch (e) {
      debugPrint('Boxeo: $e');
      if (!mounted || _etapa != _Etapa.buscando) return;
      setState(() {
        _etapa = _Etapa.escoger;
        _error = 'No se pudo conectar. Revisa tu internet e intenta otra vez.';
      });
    }
  }

  /// La pelea de tres en línea: todos los teléfonos hacen las mismas cuentas, en el orden de los puestos.
  Future<void> _empezarTrio(Encuentro e) async {
    final (u, v) = (e.otros[0], e.otros[1]);
    _nombreRival = 'Rival 1';
    _apodoRival = u.apodo;
    _marcaRival = u.marca;
    _nombreTercero = 'Rival 2';
    _apodoTercero = v.apodo;
    _marcaTercero = v.marca;
    final ropas = List.filled(3, _ropa[_cual]);
    for (final o in e.otros) {
      ropas[o.puesto] = _permitido(Atuendo.leer(o.atuendo, Atuendo(o.puesto, o.puesto)));
    }
    final l = Atuendo.variosDistintos(ropas, e.semilla);
    _miRopa = l[e.puesto];
    _suRopa = l[u.puesto];
    _terceraRopa = l[v.puesto];
    // Se pelea donde diga el primero que entró a la sala.
    final lugar = e.puesto == 0 ? _miLugar : _lugarDe(e);
    final c = Combate(
      jaula: lugar == Escenario.jaula, vacio: lugar == Escenario.vacio, fabrica: lugar == Escenario.fabrica, casa: lugar == Escenario.casa,
      mio: peleadores[_cual],
      suyo: peleadorDe(u.peleador),
      mas: [peleadorDe(v.peleador)],
      puesto: e.puesto,
      remoto: true,
      miHabilidad: _miHabilidad,
      suHabilidad: Habilidad.leer(u.habilidad),
      masHabilidades: [Habilidad.leer(v.habilidad)],
      correr: true,
      objetos: Objetos(e.semilla),
    );
    await _empezar(c, Enlace(c, e.canal), lugar);
  }

  Escenario _lugarDe(Encuentro e) {
    final suyo = Escenario.values.asNameMap()[e.escenario];
    return _lugaresCalle.contains(suyo) ? suyo! : _lugaresCalle.first;
  }

  Future<void> _cancelar() async {
    _buscaAlVolver = false;
    setState(() => _etapa = _Etapa.escoger);
    try {
      await widget.conexion!.cancelar();
    } catch (e) {
      debugPrint('Boxeo: $e');
    }
  }

  Future<void> _empezar(Combate c, Enlace? enlace, Escenario lugar) async {
    _soltarPelea();
    _sinAire = _anotada = false;
    _miMarca = _registro.marca;
    _c = c;
    _enlace = enlace;
    _lugar = lugar;
    _maquinas = enlace == null ? [for (final b in c.otros) Maquina(c, quien: b)] : const [];
    setState(() => _etapa = _Etapa.cargando);
    _sonido.musica(null);
    // Antes de abrir la pelea, para no tener las dos cosas en memoria.
    _soltarRetratos();
    final p = await PintorBoxeo.crear(c.yo.p, c.rival.p, miRopa: _miRopa, suRopa: _suRopa, escenario: lugar, otro: c.trio ? c.otros[1].p : null, suRopa2: _terceraRopa);
    if (!mounted || !identical(_c, c)) {
      p.soltar();
      return;
    }
    _pintor = p;
    _palanca = Offset.zero;
    _bloquea = _sombra = _corre = _pausa = _alCuerpo.value = false;
    _resto = _tFin = 0;
    _avisosAgua = 0;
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
    _maquinas = const [];
    _c = null;
    _sonido.ambiente(false);
  }

  void _volverAEscoger() {
    _soltarPelea();
    setState(() => _etapa = _Etapa.escoger);
    _sonido.musica(widget.modalidad.name);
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
      barrierColor: _velo,
      builder: (x) => _Ventana(
        titulo: '¿Dejar la pelea?',
        texto: _enlace == null ? 'La práctica termina aquí.' : (c.trio ? 'Quedas fuera y pierdes la pelea.' : 'Tu rival gana la pelea.'),
        opciones: [
          _Opcion(texto: 'Seguir peleando', icono: Icons.sports_mma, color: _verde, alTocar: () => Navigator.pop(x, false)),
          _Opcion(texto: 'Dejarla', icono: Icons.logout, color: _rojo, alTocar: () => Navigator.pop(x, true)),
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
        p?.pasarRetratos(dt);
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
      for (final m in _maquinas) {
        m.paso(1 / 60);
      }
      // Nadie arranca hasta que los dos tengan la pelea cargada.
      if (_enlace != null && !_enlace!.listo && c.fase == Fase.presentacion) c.restante = segundosPresentacion;
      c.paso(1 / 60);
      _enlace?.cuadro(1 / 60);
    }
    for (final s in c.sucesos) {
      final cerca = c.cercaDeMi(s);
      if (cerca) p.suceso(s);
      if (cerca || _seAnuncia.contains(s.tipo)) _alSuceso(s, c);
    }
    c.sucesos.clear();
    p.cuadro(c, dt);
    _avisoT = max(0, _avisoT - dt);
    _sonido.pasar(dt);
    // Avisa una vez cada vez que se queda sin aire.
    // Se le acaba el piso: que se entere aunque esté mirando al rival.
    if (c.yo.tambalea > .15 && !_enBorde && c.peleando) {
      vibrar(90, .8);
      _di('¡CUIDADO CON EL BORDE!', .9);
    }
    _enBorde = c.yo.tambalea > .15;
    if (c.fabrica) _avisarAgua(c);
    if (c.yo.cansado && !_sinAire && c.peleando && c.yo.agotado <= 0) _di('¡Sin aire! Aléjate y respira', 1.4);
    _sinAire = c.yo.cansado || (_sinAire && c.yo.energia < 40);
    if (c.fase == Fase.fin) {
      _tFin += dt;
      _anotar(c.resultado);
    }
    _cuadro.value++;
    if (_cuadro.value % 3 == 0) _tablero.value++;
  }

  /// Los avisos del agua ya dados en esta pelea.
  int _avisosAgua = 0;
  void _avisarAgua(Combate c) {
    if (!c.peleando || !c.yo.enPie) return;
    final falta = c.faltaInundar, n = falta <= 12 ? 4 : (falta <= 30 ? 3 : (falta <= 60 ? 2 : (c.agua >= aguaAhogar ? 1 : 0)));
    if (n <= _avisosAgua || falta <= 0) return;
    _avisosAgua = n;
    if (n >= 2) _sonido.suena('alarma');
    if (c.arriba(c.yo)) return;
    if (n >= 3) vibrar(200, .8);
    _di(switch (n) {
      1 => 'El agua ya llega a la rodilla\nCon el rival mareado: AHOGAR',
      2 => '¡El agua va a tapar este piso!\nBusca la escalera',
      3 => '¡SUBE YA!\nQuedan 30 segundos',
      _ => '¡SUBE O TE AHOGAS!',
    }, 1.8);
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
    final deLado = !(_pintor?.conOjos ?? false);
    final cubre = _bloquea || _teclas.contains(LogicalKeyboardKey.space);
    bool? abajo;
    if (cubre) {
      // Bloqueando, arriba y abajo no caminan: escogen qué se tapa, la cabeza o el cuerpo.
      if (p.dy.abs() > .40 && p.dy.abs() >= p.dx.abs()) abajo = p.dy > 0;
      p = Offset(p.dx, 0);
    }
    // El mismo botón (y la misma tecla): en el boxeo esquiva, en la calle corre.
    final tecla = _teclas.contains(LogicalKeyboardKey.keyO);
    c.yo
      ..quiereSombra = !c.correr && (_sombra || tecla)
      ..quiereCorrer = c.correr && !c.enLoAlto(c.yo) && (_corre || tecla)
      ..quiereClinch = c.enLoAlto(c.yo) && (_corre || tecla);
    // Guindado en la malla: la palanca es la malla misma, vista desde adentro.
    if (c.yo.trepado) return c.mover(c.yo, -p.dy, p.dx);
    if (c.casa) {
      // La palanca va con la cámara: hacia arriba, hacia donde se está mirando.
      final g = _rumboPalanca(c, p);
      c
        ..moverHacia(c.yo, cos(g) * p.dx - sin(g) * p.dy, -sin(g) * p.dx - cos(g) * p.dy)
        ..bloquear(c.yo, cubre, abajo: abajo);
      return;
    }
    // En las cadenas la cámara no gira: a la derecha, la plataforma; a la izquierda, de vuelta.
    if (c.yo.accion == Accion.cadena) return c.mover(c.yo, p.dx, 0);
    c
      ..mover(c.yo, deLado ? p.dx : -p.dy, deLado ? p.dy : p.dx)
      ..bloquear(c.yo, cubre, abajo: abajo);
  }

  /// Hacia dónde queda "arriba" en la palanca. Peleando, la cámara se pone de lado y va girando con los dos: si la palanca
  /// girara igual, al que se quiere ir lo devolvería a la pelea. Mientras la tenga apretada, casi no cambia.
  double? _arribaEs;
  double _rumboPalanca(Combate c, Offset p) {
    final g = _pintor?.giroCamara ?? 0, antes = _arribaEs;
    if (p.distance < .15) {
      _arribaEs = null;
      return g;
    }
    if (antes == null || (_pintor?.conOjos ?? false)) return _arribaEs = g;
    return _arribaEs = antes + atan2(sin(g - antes), cos(g - antes)) * (1 - exp(-(c.enGuardia(c.yo) ? 1.2 : 12) / 60));
  }

  void _di(String s, double t) {
    _aviso = s;
    _avisoT = t;
  }

  /// Cómo se nombra a [b] en los avisos de la pelea de tres.
  String _nombre(Combate c, Boxeador? b) {
    if (b == null) return 'Tu rival';
    if (identical(b, c.yo)) return 'Tú';
    final (apodo, nombre) = identical(b, c.rival) ? (_apodoRival, _nombreRival) : (_apodoTercero, _nombreTercero);
    return apodo.isNotEmpty ? apodo : (nombre.startsWith('Máquina') || nombre.startsWith('Rival') ? b.p.nombre : nombre);
  }

  /// Lo que se anuncia aunque haya pasado lejos.
  static const _seAnuncia = {'asalto', 'campana', 'cae', 'conteo', 'sube', 'fin', 'fuera', 'lesion', 'cura'};

  void _alSuceso(Suceso s, Combate c) {
    // En la de tres, lo que pasa entre los otros dos se oye, pero no se anuncia como si fuera de uno.
    final ajeno = c.trio && !s.aMi && s.de != null && !identical(s.de, c.yo);
    switch (s.tipo) {
      case 'lanza':
        if (s.golpe != Golpe.jab) _sonido.suena('aire');
        if (s.golpe!.volado && !s.golpe!.letal && !ajeno) _di('¡${s.golpe!.nombre.toUpperCase()}!', .8);
      case 'combo' when ajeno:
        _sonido.suena('aire');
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
        if (s.arma case final arma? when s.resultado != Resultado.esquivado) _sonido.suena(arma.metal ? 'metal' : 'madera');
        final duro = s.resultado == Resultado.limpio && s.fuerza >= golpeFuerte;
        // El teléfono solo vibra con lo que recibe este jugador.
        if (s.aMi && s.resultado == Resultado.limpio) vibrar((55 + 130 * s.fuerza).round(), .45 + .45 * s.fuerza);
        if (s.aMi && s.resultado == Resultado.bloqueado) vibrar(25, .25);
        _sonido.animar(s.resultado == Resultado.limpio ? .10 + .22 * s.fuerza : .03);
        if (s.resultado == Resultado.esquivado && s.aMi) _di('¡Esquivado! Contragolpea', .7);
        // El bloqueo tapa una sola parte: que se entienda por qué dolió.
        if (s.aMi && s.resultado == Resultado.limpio && c.yo.accion == Accion.bloqueo) _di(s.cuerpo ? '¡Al cuerpo!\nBloquea con la palanca hacia abajo' : '¡A la cabeza!\nBloquea con la palanca hacia arriba', 1.1);
        if (duro && (s.fuerza > 1.05 || s.golpe!.volado)) _sonido.suena('ovacion');
      case 'asalto':
        _sonido.suena('campana');
        _di(c.casa ? 'ASALTO ${s.numero}\n${c.trio ? '¡Búscalos por la casa!' : '¡Búscalo por la casa!'}' : 'ASALTO ${s.numero}\n¡Pelea!', c.casa ? 2.2 : 1.6);
      case 'campana':
        _sonido.suena('campana');
        _di('Fin del asalto ${s.numero}', 2);
      case 'cae':
        _sonido
          ..suena('caida')
          ..suena('ovacion')
          ..animar(1);
        final ko = (s.quien ?? (s.aMi ? c.yo : c.rival)).accion == Accion.ko;
        _di(ko ? '¡NOCAUT!' : (s.aMi ? '¡Te tumbaron!' : (c.trio ? '¡${_nombre(c, s.quien)} a la lona!' : '¡A la lona!')), ko ? 2.4 : 1.3);
      case 'herida':
        _sonido.animar(.4);
        final donde = s.numero == heridaVientre ? 'el estómago' : (s.numero == heridaFrente ? 'la frente' : 'la ceja'), que = s.numero == heridaVientre ? 'cort' : 'abri';
        _di(s.aMi ? '¡Te ${que}eron $donde!' : (c.trio ? '¡${_nombre(c, s.quien)} sangra!' : '¡Le ${que}ste $donde!'), 1.3);
      case 'toma':
        final o = s.objeto!;
        if (s.aMi && !c.yo.manco) _di(o.caja ? '¡Lánzala!' : (o.arma == Arma.cadenas ? '¡Cadenas en los puños!' : (o.arma == Arma.granada ? '¡GRANADA!\nLánzala y aléjate' : '¡${o.arma == Arma.mandarria ? 'SÚPER MANDARRIA' : o.arma!.nombre}!\nJab: rápido · Recto: fuerte')), 1.3);
      case 'lesion':
        _sonido
          ..suena('caida')
          ..animar(.5);
        final brazo = s.numero == Lesion.brazo.index;
        if (s.aMi) vibrar(260, .9);
        _di(s.aMi ? (brazo ? '¡BRAZO LESIONADO!\nSolo puedes patear' : '¡PIERNA LESIONADA!\nSolo puedes usar los puños') : '¡${_nombre(c, s.quien)} se lesionó ${brazo ? 'un brazo' : 'una pierna'}!', 2.2);
      case 'cura':
        _sonido.suena('campana');
        _di(s.aMi ? '¡Caja médica!\n+${puntosBotiquin.round()} de vida${s.numero == 1 ? ' y lesión curada' : ''}' : (c.trio ? '¡${_nombre(c, s.quien)} se curó!' : '¡Tu rival se curó!'), 1.5);
      case 'ceba':
        _sonido.suena('metal');
        if (c.amenaza(c.yo, .2) != null) _di('¡GRANADA!\n¡Aléjate!', 1.2);
      case 'explota':
        _sonido
          ..suena('explosion')
          ..animar(1);
        vibrar(160, .5);
      case 'onda':
        _sonido
          ..suena('caida')
          ..suena('ovacion');
        if (s.aMi) vibrar(420, 1);
        _di(s.aMi ? '¡Te alcanzó la explosión!' : '¡La explosión tumbó a ${_nombre(c, s.quien)}!', 1.3);
      case 'puerta':
        _sonido.suena('madera');
      case 'aterriza':
        _sonido.suena('caida');
      case 'trepa':
        _sonido.suena('malla');
        if (s.aMi) _di('¡A la malla!\nMuévete con la palanca · Un golpe: saltarle encima', 1.8);
      case 'escala' || 'salta':
        _sonido.suena(s.tipo == 'salta' ? 'aire' : 'malla');
      case 'rellano':
        if (s.aMi) _di('¡A las cadenas!\nSALTA cuando la otra cadena se acerque', 2);
      case 'cadena':
        _sonido.suena('malla');
        if (s.aMi) vibrar(35, .4);
      case 'llega':
        _sonido.suena('caida');
        if (s.aMi && s.numero == 4) _di('¡PISO 2!\nSi te tumban de aquí, mueres', 1.8);
      case 'chapuzon':
        _sonido.suena('agua');
      case 'zafa':
        _sonido.suena('agua');
        if (s.aMi || !c.trio) _di(s.aMi ? '¡Te zafaste!' : '¡Se te zafó!', 1);
      case 'ahogado':
        _sonido
          ..suena('agua')
          ..suena('ovacion')
          ..animar(1);
        if (s.aMi) vibrar(600, 1);
        _di(s.aMi ? '¡TE AHOGASTE!' : '¡${_nombre(c, s.quien).toUpperCase()} SE AHOGÓ!', 2.2);
      case 'resbala' when c.fabrica:
        _sonido.suena('malla');
        _di(s.aMi ? (c.yo.energia < 1 ? '¡Sin fuerzas!\nTe soltaste' : '¡Te caíste!') : '¡${_nombre(c, s.quien)} se cayó!', 1.3);
      case 'vacio' when c.fabrica:
        _sonido
          ..suena('vacio')
          ..suena('ovacion')
          ..animar(1);
        if (s.aMi) vibrar(600, 1);
        _di(s.aMi ? '¡TE TUMBARON DEL PISO 2!' : '¡${_nombre(c, s.quien).toUpperCase()} CAYÓ DEL PISO 2!', 2.2);
      case 'resbala':
        _sonido.suena('malla');
        _di(s.aMi ? (c.yo.energia < 1 ? '¡Sin fuerzas!\nTe caes de la malla' : '¡Te tumbaron de la malla!') : '¡${_nombre(c, s.quien)} se cae de la malla!', 1.4);
      case 'azota':
        _sonido
          ..suena('caida')
          ..suena('ovacion')
          ..animar(.9);
        if (s.aMi) vibrar(300, 1);
      case 'vacio':
        _sonido
          ..suena('vacio')
          ..suena('ovacion')
          ..animar(1);
        if (s.aMi) vibrar(600, 1);
        _di(s.aMi ? '¡TE CAÍSTE!' : '¡${_nombre(c, s.quien).toUpperCase()} AL VACÍO!', 2.2);
      case 'rompe':
        final o = s.objeto!;
        _sonido.suena(o.arma?.metal ?? false ? 'metal' : (o.caja ? 'rompe' : 'madera'));
        if (o.caja) _sonido.animar(.25);
      case 'agotado':
        final quien = s.quien ?? c.rival;
        _di(s.aMi ? '¡Agotad${c.yo.p.mujer ? 'a' : 'o'}!\nSi atacas, abrazas' : '¡${c.trio ? _nombre(c, quien) : 'Tu rival'} está agotad${quien.p.mujer ? 'a' : 'o'}!', 1.8);
      case 'agarra':
        _sonido.suena(s.de?.accion == Accion.ahoga ? 'agua' : 'bloqueo');
        if (s.de?.accion == Accion.ahoga) {
          if (s.aMi) vibrar(300, 1);
          if (!ajeno) _di(s.aMi ? '¡TE AHOGA!' : '¡AL AGUA!', 1.2);
          break;
        }
        if (s.de?.accion == Accion.clinch) {
          if (s.aMi) vibrar(120, .7);
          if (!ajeno) _di(s.aMi ? '¡TE AGARRÓ!\nMantén EMPUJA · Gira con la palanca' : '¡CLINCH!\nMantén EMPUJA para sacarlo', 1.5);
          break;
        }
        _di(s.aMi ? '¡Te abrazó!' : '¡Abrazo!', 1);
      case 'habilidad':
        final h = s.habilidad;
        if (h == null) break;
        _sonido
          ..suena('ovacion')
          ..animar(.5);
        _di(s.aMi ? '¡${h.nombre.toUpperCase()}!' : '${h.nombre} ${c.trio ? 'de ${_nombre(c, s.quien)}' : 'del rival'}', 1.5);
      case 'fuera':
        _sonido
          ..suena('ovacion')
          ..animar(.8);
        _di(s.aMi ? 'Quedaste fuera\n${s.numero}.º lugar' : '¡${_nombre(c, s.quien)} queda fuera!', 2.2);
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
    if ((g.patada ? c.yo.cojo : c.yo.manco) && !c.yo.trepado) return _diLesion(c);
    c.lanzar(c.yo, g, cuerpo: _alCuerpo.value);
  }

  /// Tocó un botón que la lesión apagó.
  void _diLesion(Combate c) {
    if (c.peleando) _di(c.yo.manco ? 'Brazo lesionado: usa las patadas\nLa caja médica lo cura' : 'Pierna lesionada: usa los puños\nLa caja médica la cura', 1.3);
  }

  void _volado() {
    final c = _c;
    if (c == null || _pausa) return;
    if (c.yo.manco) return _diLesion(c);
    if (c.yo.volados > 0 && !c.yo.puedeVolado) return; // El botón está apagado.
    if (c.yo.volados <= 0 && !c.yo.sinFuerza) return _di(c.asalto < asaltos ? 'Sin volados: te dan otro en el próximo asalto' : '¡Ya usaste todos tus volados!', 1.2);
    c.lanzar(c.yo, c.yo.suVolado);
  }

  void _usarHabilidad() {
    final c = _c;
    if (c == null || _pausa || c.usarHabilidad(c.yo) || !c.yo.habilidadLista || c.fase != Fase.pelea) return;
    // Todavía no es el momento: que se entienda cuándo sirve.
    if (c.yo.habilidad == Habilidad.recuperacion) _di('Recuperación: úsala con la vida en rojo', 1.2);
    if (c.yo.habilidad == Habilidad.resurreccion) _di('Resurrección: úsala si te tumban', 1.2);
  }

  /// En La Fábrica, lo que toca ahora: ahogar, saltar a la cadena que sigue o subir la escalera (null: nada).
  ({String texto, IconData icono, Color color, bool Function() hace})? _enFabrica(Combate c) {
    if (!c.yo.enPie) return null;
    final yo = c.yo;
    // En La Casa, junto al murito de la placa.
    if (c.casa) {
      if (c.puedeMuro(yo)) return (texto: 'TREPAR', icono: Icons.file_upload, color: const Color(0xffc77a08), hace: () => c.treparMuro(yo));
      final i = c.puertaCerca(yo);
      if (i == null || (!c.puertaCerrada(i) && c.puertaTrancada(i))) return null;
      final cerrada = c.puertaCerrada(i);
      return (texto: cerrada ? 'ABRIR' : 'CERRAR', icono: cerrada ? Icons.meeting_room : Icons.door_front_door, color: const Color(0xff8a5428), hace: () => c.moverPuerta(yo));
    }
    if (!c.fabrica) return null;
    if (c.puedeAhogar(yo)) return (texto: 'AHOGAR', icono: Icons.water, color: const Color(0xff0f6fd0), hace: () => c.ahogar(yo));
    if (c.puedeSubir(yo)) return (texto: 'SUBIR', icono: Icons.stairs, color: const Color(0xffc77a08), hace: () => c.subir(yo));
    if (yo.accion == Accion.cadena || yo.accion == Accion.salta || c.puedeSaltar(yo)) {
      return (texto: 'SALTAR', icono: Icons.file_upload, color: const Color(0xffc77a08), hace: () => c.saltarCadena(yo));
    }
    return null;
  }

  void _hacerEnFabrica() {
    final c = _c;
    if (c == null || _pausa) return;
    if (_enFabrica(c)?.hace() ?? false) return;
    if (c.fabrica && c.puedeSaltar(c.yo) && c.cadenaOcupada(c.yo)) _di('Esa cadena está ocupada', .8);
  }

  /// Agarra lo que tenga cerca; si ya lleva algo, lo lanza.
  void _objeto() {
    final c = _c;
    if (c == null || _pausa) return;
    if (c.yo.trepado) {
      c.soltarse(c.yo);
      return;
    }
    if (c.trepar(c.yo) || c.bajar(c.yo)) return;
    // Con algo en la mano solo se puede agarrar la caja médica; si no hay una cerca, se lanza.
    c.puedeAgarrar(c.yo) ? c.agarrar(c.yo) : c.lanzarObjeto(c.yo);
  }

  /// Sale la mano contraria a la del golpe de antes: así se encadena mejor.
  void _gancho() {
    final antes = _c?.yo.golpe;
    if (antes != null) _ganchoIzq = !antes.izquierda;
    _golpe(_ganchoIzq ? Golpe.ganchoIzq : Golpe.ganchoDer);
    _ganchoIzq = !_ganchoIzq;
  }

  /// En El Vacío: agarra al otro; ya agarrados, sostenido empuja.
  void _clinch() {
    final c = _c;
    if (c == null || _pausa || c.clinchar(c.yo) || !c.peleando || c.enClinchCon(c.yo) != null) return;
    if (c.yo.manco) return _diLesion(c);
    if (c.yo.energia < energiaClinch || c.yo.agotado > 0) _di('Sin aire para el clinch', .9);
  }

  /// Para dónde se esquiva: según la palanca; sin tocarla, se agacha.
  void _esquiva() {
    final c = _c;
    if (c == null || _pausa) return;
    final ojos = _pintor?.conOjos ?? false;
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
    final calle = widget.modalidad.valeTodo;
    if (k == LogicalKeyboardKey.keyI) _golpe(calle ? Golpe.frontal : Golpe.upper);
    if (k == LogicalKeyboardKey.keyH) _golpe(calle ? Golpe.circular : Golpe.overhead);
    if (k == LogicalKeyboardKey.keyY && calle) _golpe(Golpe.salto);
    if (k == LogicalKeyboardKey.keyP) _volado();
    if (k == LogicalKeyboardKey.keyE) _objeto();
    if (k == LogicalKeyboardKey.keyF) _hacerEnFabrica();
    if (k == LogicalKeyboardKey.keyG) _usarHabilidad();
    if (k == LogicalKeyboardKey.keyO && (_c?.enLoAlto(_c!.yo) ?? false)) _clinch();
    if (k == LogicalKeyboardKey.keyO && !calle) {
      final x = (_teclas.contains(LogicalKeyboardKey.keyD) ? 1.0 : 0.0) - (_teclas.contains(LogicalKeyboardKey.keyA) ? 1.0 : 0.0);
      final y = (_teclas.contains(LogicalKeyboardKey.keyS) ? 1.0 : 0.0) - (_teclas.contains(LogicalKeyboardKey.keyW) ? 1.0 : 0.0);
      final antes = _palanca;
      _palanca = Offset(x, y);
      _esquiva();
      _palanca = antes;
    }
    if (k == LogicalKeyboardKey.keyU) _alCuerpo.value = !_alCuerpo.value;
    if (k == LogicalKeyboardKey.keyC) setState(() => _pintor?.cambiarVista());
    if (k == LogicalKeyboardKey.space && (_c?.yo.accion == Accion.caido || _c?.yo.accion == Accion.ahogado)) _c!.empujon(_c!.yo);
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
    final buscando = _etapa == _Etapa.buscando, enLinea = widget.conexion?.disponible ?? false, valeTodo = widget.modalidad.valeTodo;
    return FondoArena(
      modalidad: widget.modalidad,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          child: Column(
            children: [
              SizedBox(
                height: 40,
                child: Row(
                  children: [
                    Expanded(
                      flex: 44,
                      child: Container(
                        height: double.infinity,
                        padding: const EdgeInsets.only(left: 12, right: 4),
                        decoration: BoxDecoration(color: _barra, borderRadius: BorderRadius.circular(14)),
                        child: Row(
                          children: [
                            // Si es lo primero de la app, no hay a dónde volver.
                            if (widget.alSalir != null || Navigator.of(context).canPop())
                              IconButton(
                                tooltip: 'Volver',
                                onPressed: buscando ? null : _salir,
                                icon: const Icon(Icons.arrow_back, color: Colors.white),
                              ),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  valeTodo ? 'ESCOGE TU PELEADOR' : 'ESCOGE TU BOXEADOR',
                                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: _oro, letterSpacing: 1),
                                ),
                              ),
                            ),
                            if (valeTodo)
                              TextButton.icon(
                                key: const Key('boxeo_combos'),
                                onPressed: () => showDialog<void>(context: context, builder: (_) => const _DialogoCombos()),
                                style: TextButton.styleFrom(foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 8)),
                                icon: const Icon(Icons.bolt, size: 20),
                                label: const Text('Combos', style: TextStyle(fontWeight: FontWeight.w900)),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 56,
                      child: _Selector(grupos: valeTodo ? _gruposCalle : _gruposBoxeo, grupo: _grupo, alCambiar: buscando ? null : _verGrupo),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      flex: 44,
                      child: _Carrusel(
                        cual: _cual,
                        alCambiar: buscando ? null : _escoger,
                        ficha: (i) => _Ficha(
                          key: Key('boxeador_${peleadores[i].id}'),
                          p: peleadores[i],
                          escogido: i == _cual,
                          retratos: _retrato(i),
                          n: i % 2,
                          cuadro: _cuadro,
                          cerca: _cerca && i == _cual,
                          alTocar: buscando ? null : _tocarFicha,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 56,
                      child: Container(
                        height: double.infinity,
                        padding: const EdgeInsets.fromLTRB(10, 8, 6, 0),
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _paneles),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: _Ropero(
                          ropa: _ropa[_cual],
                          valeTodo: valeTodo,
                          habilidad: _habilidad[_cual],
                          alHabilidad: buscando ? null : _escogerHabilidad,
                          lugar: _escenario,
                          alLugar: buscando ? null : (e) => setState(() => _escenario = e),
                          nombre: peleadores[_cual].nombre,
                          mujer: peleadores[_cual].mujer,
                          grupo: _grupo,
                          alCambiar: buscando ? null : _vestir,
                          alPasar: buscando ? null : (d) => _verGrupo(_vecino(valeTodo ? _gruposCalle : _gruposBoxeo, _grupo, d)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(color: _rojo, borderRadius: BorderRadius.circular(14)),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              if (buscando)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(color: _barra, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3, color: _oro)),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          _otraVersion != 0
                              ? 'Hay alguien esperando con otra versión del juego. ${_otraVersion < 0 ? 'Tiene que actualizar la suya' : 'Actualiza la tuya'} (aquí: v$versionApp)'
                              : !_buscandoTrio
                              ? 'Esperando a que otro jugador entre a pelear… (v$versionApp)'
                              : (_enSala >= 2 ? 'En la sala: 2 de 3. Falta un jugador…' : 'En la sala: 1 de 3. Esperando a otros dos jugadores…'),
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
                  ),
                )
              else
                Row(
                  children: [
                    // El apodo debajo del boxeador, y las dos maneras de pelear debajo de los ítems.
                    Expanded(
                      flex: 44,
                      child: Align(alignment: Alignment.centerLeft, child: _MiRegistro(_registro, alTocar: _editarApodo)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 56,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // En Street Fight: practicar (contra una o dos máquinas), 1 vs 1 y 1 vs 2 en línea.
                          if (valeTodo) ...[
                            Flexible(
                              child: _BotonAncho(key: const Key('boxeo_practicar'), texto: 'Practicar', icono: Icons.smart_toy, color: _fucsia, alTocar: _escogerPractica),
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: _BotonAncho(key: const Key('boxeo_linea'), texto: enLinea ? '1 vs 1' : 'Sin conexión', icono: enLinea ? Icons.sports_mma : Icons.wifi_off, color: _verde, alTocar: enLinea ? _enLinea : null),
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: _BotonAncho(key: const Key('boxeo_trio'), texto: enLinea ? '1 vs 2' : 'Sin conexión', icono: enLinea ? Icons.groups : Icons.wifi_off, color: _azul, alTocar: enLinea ? () => _enLinea(jugadores: 3) : null),
                            ),
                          ] else ...[
                            Flexible(
                              child: _BotonAncho(key: const Key('boxeo_practicar'), texto: 'Vs com', icono: Icons.smart_toy, color: _fucsia, alTocar: _practicar),
                            ),
                            const SizedBox(width: 16),
                            Flexible(
                              child: _BotonAncho(key: const Key('boxeo_linea'), texto: enLinea ? 'PVP' : 'Sin conexión', icono: enLinea ? Icons.sports_mma : Icons.wifi_off, color: _verde, alTocar: enLinea ? _enLinea : null),
                            ),
                          ],
                        ],
                      ),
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
          Text('${c.yo.p.nombre}  vs  ${c.rival.p.nombre}${c.trio ? '  vs  ${c.otros[1].p.nombre}' : ''}', textAlign: TextAlign.center, style: _letraGrande.copyWith(fontSize: 34)),
          const SizedBox(height: 8),
          Text(
            _apodoRival.isEmpty ? 'Tu rival está listo' : 'Tu rival: $_apodoRival',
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
              height: 152 * u,
              child: _Palanca(u: u, alMover: (o) => _palanca = o),
            ),
            // Alrededor de la palanca, a dónde van los golpes: a la cabeza o al cuerpo.
            Positioned(
              left: 0,
              bottom: 0,
              child: ListenableBuilder(
                listenable: _tablero,
                builder: (_, botones) => Opacity(opacity: _presentando(c) ? 0 : 1, child: botones),
                child: _Apunta(u: u, alCuerpo: _alCuerpo),
              ),
            ),
            // Encima de la palanca, la cámara y la habilidad.
            Positioned(
              left: 14 * u,
              bottom: 210 * u,
              child: SafeArea(
                top: false,
                child: ListenableBuilder(
                  listenable: _tablero,
                  builder: (_, botones) => Opacity(opacity: _presentando(c) ? 0 : 1, child: botones),
                  child: Row(
                    children: [
                      _BotonChico(llave: 'camara', icono: Icons.videocam, ayuda: 'Cambiar la cámara', u: u, lado: 46, alTocar: () => setState(() => _pintor?.cambiarVista())),
                      SizedBox(width: 34 * u),
                      ListenableBuilder(listenable: _tablero, builder: (_, _) => _BotonHabilidad(c, u: u, alTocar: _usarHabilidad)),
                    ],
                  ),
                ),
              ),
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
            // Entre la palanca y los golpes, grande: lo que toca hacer en La Fábrica o en La Casa.
            if (c.fabrica || c.casa)
              Positioned(
                right: 316 * u,
                bottom: 26 * u,
                child: SafeArea(
                  child: ListenableBuilder(
                    listenable: _cuadro,
                    builder: (_, _) => switch (_presentando(c) ? null : _enFabrica(c)) {
                      final a? => _BotonGolpe(key: const Key('fabrica'), texto: a.texto, icono: a.icono, r: 50 * u, color: a.color, alTocar: _hacerEnFabrica),
                      _ => const SizedBox(),
                    },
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
    // Tres grupos en arco, siguiendo el dedo pulgar. De derecha a izquierda: las patadas (en el boxeo,
    // el uppercut y el overhead), los puños y la defensa; y arriba de todo, el volado. Los puños, el
    // volado y la defensa están en el mismo sitio en las dos modalidades.
    final calle = widget.modalidad.valeTodo;
    const rojo = Color(0xffd2262b), morado = Color(0xff8f3fb0), naranja = Color(0xffc25a12);
    // [x], [y]: el centro, desde la esquina de abajo a la derecha.
    Widget en(double x, double y, double r, Widget hijo) => Positioned(right: (x - r) * u, bottom: (y - r) * u, child: hijo);
    const pie = Icons.sports_martial_arts, gris = Color(0xff555b66);
    // Con el brazo o la pierna lastimada, sus golpes se apagan.
    Widget puesto(double x, double y, String llave, String texto, Color color, VoidCallback f, [IconData? icono]) => en(
      x,
      y,
      35,
      ListenableBuilder(
        listenable: _tablero,
        builder: (_, _) {
          final no = (icono == pie ? _c?.yo.cojo : _c?.yo.manco) ?? false;
          return Opacity(opacity: no ? .45 : 1, child: b(llave, texto, 35, no ? gris : color, f, icono: icono));
        },
      ),
    );
    return SizedBox(
      width: 292 * u,
      height: 322 * u,
      child: Stack(
        children: [
          puesto(120, 35, 'golpe_jab', 'JAB', rojo, () => _golpe(Golpe.jab)),
          puesto(124, 113, 'golpe_recto', 'RECTO', rojo, () => _golpe(Golpe.recto)),
          puesto(138, 190, 'golpe_gancho', 'GANCHO', rojo, _gancho),
          if (calle) ...[
            puesto(36, 52, 'golpe_frontal', 'FRONTAL', morado, () => _golpe(Golpe.frontal), pie),
            puesto(40, 130, 'golpe_circular', 'CIRCULAR', morado, () => _golpe(Golpe.circular), pie),
            puesto(54, 207, 'golpe_salto', 'SALTO', morado, () => _golpe(Golpe.salto), pie),
          ] else ...[
            puesto(36, 52, 'golpe_upper', 'UPPER', naranja, () => _golpe(Golpe.upper)),
            puesto(40, 130, 'golpe_overhead', 'OVERHEAD', naranja, () => _golpe(Golpe.overhead)),
          ],
          // Un solo botón para los objetos, que aparece cuando sirve: agarrar, y después lanzar.
          if (calle)
            en(
              40,
              284,
              35,
              ListenableBuilder(
                listenable: _tablero,
                builder: (_, _) {
                  final c = _c, o = c?.yo.lleva;
                  if (c == null || !c.yo.enPie) return const SizedBox();
                  // En la jaula, pegado a la malla y sin nada que agarrar: trepar; y arriba, soltarse.
                  if (c.yo.trepado) return b('objeto', 'BAJAR', 35, const Color(0xff9a6a2c), _objeto, icono: Icons.keyboard_double_arrow_down);
                  if (c.puedeTrepar(c.yo)) return b('objeto', 'TREPAR', 35, const Color(0xff2b7bd0), _objeto, icono: Icons.keyboard_double_arrow_up);
                  if (c.puedeBajar(c.yo)) return b('objeto', 'BAJAR', 35, const Color(0xff9a6a2c), _objeto, icono: Icons.keyboard_double_arrow_down);
                  if (o == null && !c.puedeAgarrar(c.yo)) return const SizedBox();
                  final arma = o?.arma;
                  // La caja médica al alcance: se agarra aunque lleve un arma.
                  if (c.puedeAgarrar(c.yo) && c.alcanzable(c.yo)?.arma == Arma.botiquin) return b('objeto', 'CURAR', 35, const Color(0xffd32f2f), _objeto, icono: Icons.medical_services);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      b('objeto', o == null ? (c.yo.manco ? 'ROMPER' : 'AGARRAR') : (arma == Arma.cadenas ? 'SOLTAR' : 'LANZAR'), 35, o == null ? const Color(0xff1f9c8f) : const Color(0xff9a6a2c), _objeto, icono: o == null ? Icons.back_hand : (arma == null ? Icons.inventory_2 : (arma == Arma.granada ? Icons.local_fire_department : Icons.gavel))),
                      // Cuántos golpes le quedan al arma.
                      if (arma != null && arma != Arma.granada)
                        Positioned(
                          right: 0,
                          top: 0,
                          child: IgnorePointer(
                            child: Container(
                              width: 22 * u,
                              height: 22 * u,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(color: _oro, shape: BoxShape.circle),
                              child: Text('${o!.usos}', key: const Key('usos'), style: TextStyle(color: Colors.black, fontSize: 13 * u, height: 1, fontWeight: FontWeight.w900)),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          // El golpe especial, con los que quedan.
          en(
            112,
            268,
            35,
            ListenableBuilder(
              listenable: _tablero,
              builder: (_, _) {
                final n = _c?.yo.volados ?? 0, si = _c?.yo.puedeVolado ?? false;
                return Opacity(opacity: si ? 1 : .45, child: b('golpe_volado', 'VOLADO ×$n', 35, si ? const Color(0xffe0a010) : const Color(0xff555b66), _volado, icono: Icons.bolt));
              },
            ),
          ),
          Positioned(
            left: 34 * u,
            bottom: 2 * u,
            child: ListenableBuilder(
              listenable: _tablero,
              builder: (_, _) {
                // Mientras bloquea dice qué está tapando.
                final yo = _c?.yo, tapa = yo?.accion == Accion.bloqueo, baja = yo?.guardiaBaja ?? false;
                return _BotonGolpe(
                  key: const Key('bloqueo'),
                  texto: !tapa ? 'BLOQUEO' : (baja ? 'CUERPO' : 'CABEZA'),
                  icono: !tapa ? Icons.shield : (baja ? Icons.arrow_downward : Icons.arrow_upward),
                  r: 35 * u,
                  color: _azul,
                  alTocar: () => _bloquea = true,
                  alSoltar: () => _bloquea = false,
                );
              },
            ),
          ),
          Positioned(
            left: 24 * u,
            bottom: 82 * u,
            child: ListenableBuilder(
              listenable: _tablero,
              // Sostenido corre (en la calle) o hace sombras (en el boxeo): mientras tanto se enciende.
              builder: (_, _) => (_c?.enLoAlto(_c!.yo) ?? false) ? _BotonGolpe(
                key: const Key('clinch'),
                texto: _c!.yo.enClinch ? 'EMPUJA' : 'CLINCH',
                icono: _c!.yo.enClinch ? Icons.keyboard_double_arrow_right : Icons.sports_kabaddi,
                r: 33 * u,
                color: _c!.yo.manco && !_c!.yo.enClinch ? gris : _c!.yo.empuja ? const Color(0xff2fd6a2) : (_c!.yo.enClinch ? const Color(0xffe0700f) : const Color(0xff178a6a)),
                alTocar: () {
                  _corre = true;
                  _clinch();
                },
                alSoltar: () => _corre = false,
              ) : calle ? _BotonGolpe(
                key: const Key('correr'),
                texto: 'CORRER',
                icono: Icons.directions_run,
                r: 33 * u,
                color: (_c?.yo.cojo ?? false) ? gris : (_c?.yo.corriendo ?? false) ? const Color(0xff2fd6a2) : const Color(0xff178a6a),
                alTocar: () {
                  _corre = true;
                  if (_c?.yo.cojo ?? false) return _di('Pierna lesionada: no puedes correr', 1.1);
                  if (_palanca == Offset.zero && (_c?.peleando ?? false)) _di('Corre hacia donde muevas la palanca', 1.2);
                },
                alSoltar: () => _corre = false,
              ) : _BotonGolpe(
                key: const Key('esquiva'),
                texto: 'ESQUIVA',
                icono: Icons.directions_run,
                r: 33 * u,
                color: (_c?.yo.sombra ?? false) ? const Color(0xff2fd6a2) : const Color(0xff178a6a),
                alTocar: () {
                  _sombra = true;
                  _esquiva();
                },
                alSoltar: () => _sombra = false,
              ),
            ),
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
              Expanded(child: _Barras(c.yo, 'Tú', u, color: _colorDe(c, c.yo))),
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
                      if (c.fabrica)
                        FittedBox(
                          child: Text(
                            c.inundado ? 'Abajo: inundado' : 'Se inunda en ${c.faltaInundar.ceil() ~/ 60}:${(c.faltaInundar.ceil() % 60).toString().padLeft(2, '0')}',
                            key: const Key('boxeo_agua'),
                            style: TextStyle(color: c.faltaInundar < 30 ? const Color(0xffff5a4a) : const Color(0xff7fdcf0), fontSize: 9.5 * u, fontWeight: FontWeight.w800),
                          ),
                        ),
                      // En línea: cuánto tarda en llegar lo de los rivales. Así se sabe si es la red.
                      if (_enlace?.retraso case final ms?)
                        Text(
                          'Red $ms ms',
                          key: const Key('boxeo_red'),
                          style: TextStyle(color: ms < 200 ? const Color(0xff7fd97a) : (ms < 450 ? const Color(0xffffb52e) : const Color(0xffff5a4a)), fontSize: 8.5 * u, fontWeight: FontWeight.w700),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: c.trio
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final (b, n, a) in [(c.rival, _nombreRival, _apodoRival), (c.otros[1], _nombreTercero, _apodoTercero)])
                            Opacity(opacity: b.fuera ? .45 : 1, child: _Barras(b, b.fuera ? 'Fuera' : (a.isEmpty ? n : a), u, color: _colorDe(c, b), derecha: true, corta: true)),
                        ],
                      )
                    : _Barras(c.rival, _apodoRival.isEmpty ? _nombreRival : _apodoRival, u, color: _colorDe(c, c.rival), derecha: true),
              ),
              SizedBox(width: 6 * u),
              _BotonChico(llave: 'dejar', icono: Icons.close, ayuda: 'Dejar la pelea', u: u, alTocar: () => unawaited(_preguntarSalida())),
            ],
          ),
        ),
      ),
    );
  }

  /// El color de cada uno: en la de dos, rojo el anfitrión y azul el otro; en la de tres, por puesto.
  static Color _colorDe(Combate c, Boxeador b) => c.trio ? const [_rojo, _azul, _verde][b.puesto % 3] : ((identical(b, c.yo) == c.anfitrion) ? _rojo : _azul);

  Widget _verEncima(Combate c, double u) {
    if (c.fase == Fase.fin && _tFin > (c.motivo == 'Nocaut' ? 2.6 : 1.4)) return _verFinal(c, u);
    if (c.yo.accion == Accion.caido && c.fase != Fase.fin && !c.yo.fuera && !c.yo.cayendo) {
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
                if (c.puedeHabilidad(c.yo) || c.yo.resucita) ...[
                  SizedBox(height: 14 * u),
                  GestureDetector(
                    key: const Key('resucitar'),
                    onTapDown: (_) => _usarHabilidad(),
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 26 * u, vertical: 12 * u),
                      decoration: BoxDecoration(
                        color: c.yo.resucita ? const Color(0xff555b66) : _colorHabilidad(Habilidad.resurreccion),
                        borderRadius: BorderRadius.circular(30 * u),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Text('RESURRECCIÓN', style: TextStyle(color: Colors.white, fontSize: 20 * u, fontWeight: FontWeight.w900, letterSpacing: 1)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }
    if (c.yo.accion == Accion.ahogado && c.peleando) {
      return GestureDetector(
        key: const Key('zafate'),
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => c.empujon(c.yo),
        child: ColoredBox(
          color: const Color(0x55064a66),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('¡TE AHOGA!', style: _letraGrande.copyWith(fontSize: 44 * u)),
                Text('Toca rápido para zafarte', style: _letraGrande.copyWith(fontSize: 26 * u)),
                SizedBox(height: 10 * u),
                SizedBox(width: 240 * u, child: _Barra(c.yo.forcejeo.clamp(0, 1), const Color(0xff4fc8f0), 14 * u)),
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
      texto = espera ? 'Esperando a ${_apodoRival.isEmpty ? 'tu rival' : _apodoRival}…' : '$s';
    } else if (!c.blancoDe(c.yo).enPie && c.blancoDe(c.yo).conteo > 0 && !c.blancoDe(c.yo).fuera && c.fase == Fase.pelea && !c.yo.fuera) {
      texto = '${c.blancoDe(c.yo).conteo}';
    } else if (_avisoT > 0) {
      texto = _aviso;
    } else if (c.yo.fuera && c.fase != Fase.fin) {
      texto = 'Quedaste fuera · ${c.yo.lugar}.º lugar\nMirando la pelea';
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
    Widget lado(Peleador p, String quien, String apodo, Marca? m, Habilidad? h, Color color, Key llave) => Container(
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
          if (h != null)
            FittedBox(
              child: Text(
                'Poder: ${h.nombre}',
                style: TextStyle(color: Color.lerp(_colorHabilidad(h), Colors.white, .45), fontSize: 14 * u, fontWeight: FontWeight.w900),
              ),
            ),
          SizedBox(height: 5 * u),
          if (m != null || _enlace != null)
            FittedBox(
              child: Text(
                'Récord: ${m ?? 'no disponible'}',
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
              lado(c.yo.p, 'Tú', _registro.apodo, _miMarca, c.yo.habilidad, _colorDe(c, c.yo), const Key('presenta_yo')),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12 * u),
                child: Text('VS', style: _letraGrande.copyWith(fontSize: 34 * u, color: _oro)),
              ),
              lado(c.rival.p, _nombreRival, _apodoRival, _marcaRival, c.rival.habilidad, _colorDe(c, c.rival), const Key('presenta_rival')),
              if (c.trio) ...[
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12 * u),
                  child: Text('VS', style: _letraGrande.copyWith(fontSize: 34 * u, color: _oro)),
                ),
                lado(c.otros[1].p, _nombreTercero, _apodoTercero, _marcaTercero, c.otros[1].habilidad, _colorDe(c, c.otros[1]), const Key('presenta_tercero')),
              ],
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
    final primero = c.trio ? c.todos.where((b) => b.lugar == 1).firstOrNull : null;
    final ganador = switch (c.resultado) {
      Final.gana => conApodo(c.yo.p.nombre, _registro.apodo),
      Final.pierde when c.trio => primero == null ? '' : conApodo(primero.p.nombre, identical(primero, c.rival) ? _apodoRival : _apodoTercero),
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
                Text(c.trio ? 'Tus golpes: ${cuenta(c.yo)}    Quedaste en ${c.yo.lugar > 0 ? c.yo.lugar : 1}.º lugar' : 'Tus golpes: ${cuenta(c.yo)}    Tumbaste ${c.rival.caidas}', style: const TextStyle(color: Colors.white70, fontSize: 15)),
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

/// Un boxeador a la vez: se pasa con el dedo o con las flechas, y después del último viene el primero.
class _Carrusel extends StatefulWidget {
  const _Carrusel({required this.cual, required this.alCambiar, required this.ficha});
  final int cual;

  /// null: no se puede cambiar (está buscando rival).
  final ValueChanged<int>? alCambiar;
  final Widget Function(int i) ficha;
  @override
  State<_Carrusel> createState() => _CarruselState();
}

class _CarruselState extends State<_Carrusel> {
  static final _n = peleadores.length;
  // Empieza lejos del principio: da la vuelta para los dos lados.
  late final _paginas = PageController(initialPage: _n * 1000 + widget.cual);

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  void _pasa(int d) => unawaited(_paginas.animateToPage(_paginas.page!.round() + d, duration: const Duration(milliseconds: 260), curve: Curves.easeOut));

  Widget _flecha(String llave, IconData icono, String que, int d) => IconButton(
    key: Key(llave),
    tooltip: que,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 40, height: 72),
    onPressed: widget.alCambiar == null ? null : () => _pasa(d),
    icon: DecoratedBox(
      decoration: const BoxDecoration(color: _barra, shape: BoxShape.circle),
      child: Icon(icono, color: widget.alCambiar == null ? Colors.white24 : _oro, size: 36),
    ),
  );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _flecha('boxeador_antes', Icons.chevron_left, 'El anterior', -1),
      Expanded(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                key: const Key('boxeadores'),
                controller: _paginas,
                physics: widget.alCambiar == null ? const NeverScrollableScrollPhysics() : null,
                onPageChanged: (i) => widget.alCambiar?.call(i % _n),
                itemBuilder: (_, i) => widget.ficha(i % _n),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _n; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: i == widget.cual ? 20 : 7,
                    height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(color: i == widget.cual ? _vivo : Colors.white, borderRadius: BorderRadius.circular(4)),
                  ),
              ],
            ),
          ],
        ),
      ),
      _flecha('boxeador_despues', Icons.chevron_right, 'El siguiente', 1),
    ],
  );
}

/// Dónde se pelea, con la foto de cada lugar. Caben dos y se asoma el siguiente: los demás se ven pasando el
/// dedo o con las flechas, que solo salen hacia donde queda algo por ver.
class _Lugares extends StatefulWidget {
  const _Lugares(this.puesto, {required this.alEscoger});
  final Escenario puesto;
  final ValueChanged<Escenario>? alEscoger;
  @override
  State<_Lugares> createState() => _LugaresState();
}

class _LugaresState extends State<_Lugares> {
  static const _entre = 8.0;
  ScrollController? _rollo;
  double _ancho = 0;

  @override
  void dispose() {
    _rollo?.dispose();
    super.dispose();
  }

  /// Hasta dónde rodar para que [e] se vea completo, con un pedazo del vecino.
  double _hasta(Escenario e, double ventana) {
    final n = _lugaresCalle.length, todo = n * _ancho + (n - 1) * _entre;
    return (_lugaresCalle.indexOf(e) * (_ancho + _entre) - (ventana - _ancho) / 2).clamp(0.0, max(0.0, todo - ventana));
  }

  void _rueda(double a) => unawaited(_rollo!.animateTo(a.clamp(0.0, _rollo!.position.maxScrollExtent), duration: const Duration(milliseconds: 260), curve: Curves.easeOut));

  Widget _lugar(Escenario e) {
    final si = e == widget.puesto;
    return Semantics(
      button: true,
      selected: si,
      label: 'Pelear en: ${e.nombre}',
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('lugar_${e.name}'),
        onTap: widget.alEscoger == null
            ? null
            : () {
                widget.alEscoger!(e);
                _rueda(_hasta(e, _rollo!.position.viewportDimension));
              },
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: const Color(0xff202840)),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: si ? _oro : const Color(0x55ffffff), width: si ? 3 : 1),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset('assets/boxeo/sitio_${e.name}.webp', fit: BoxFit.cover),
              if (!si) const ColoredBox(color: Color(0x66080a12)),
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  color: const Color(0xaa080a12),
                  padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(e.nombre, style: TextStyle(color: si ? _oro : Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
              if (si)
                const Align(
                  alignment: Alignment.topRight,
                  child: Padding(padding: EdgeInsets.all(7), child: Icon(Icons.check_circle, color: _oro, size: 24)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _flecha(bool derecha) => Align(
    alignment: derecha ? Alignment.centerRight : Alignment.centerLeft,
    child: AnimatedBuilder(
      animation: _rollo!,
      builder: (_, hijo) {
        final p = _rollo!.hasClients && _rollo!.position.hasContentDimensions ? _rollo!.position : null;
        final queda = p == null ? derecha : (derecha ? p.maxScrollExtent - p.pixels : p.pixels) > 4;
        return IgnorePointer(ignoring: !queda, child: AnimatedOpacity(opacity: queda ? 1 : 0, duration: const Duration(milliseconds: 140), child: hijo));
      },
      child: IconButton(
        key: Key(derecha ? 'lugares_despues' : 'lugares_antes'),
        tooltip: derecha ? 'Más lugares' : 'Los lugares de antes',
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 44, height: 72),
        onPressed: () => _rueda(_rollo!.offset + (derecha ? 1 : -1) * (_ancho + _entre)),
        icon: DecoratedBox(
          decoration: const BoxDecoration(color: Color(0xdd080a12), shape: BoxShape.circle),
          child: Icon(derecha ? Icons.chevron_right : Icons.chevron_left, color: _oro, size: 36),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: LayoutBuilder(
          builder: (_, caja) {
            _ancho = (caja.maxWidth - 2 * _entre) / 2.22;
            _rollo ??= ScrollController(initialScrollOffset: _hasta(widget.puesto, caja.maxWidth));
            return Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SingleChildScrollView(
                    key: const Key('lugares'),
                    controller: _rollo,
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final e in _lugaresCalle) ...[
                          if (e != _lugaresCalle.first) const SizedBox(width: _entre),
                          SizedBox(width: _ancho, height: caja.maxHeight, child: _lugar(e)),
                        ],
                      ],
                    ),
                  ),
                ),
                _flecha(false),
                _flecha(true),
              ],
            );
          },
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: FittedBox(
          child: Row(
            children: [
              for (final e in _lugaresCalle)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: e == widget.puesto ? 18 : 7,
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(color: e == widget.puesto ? _oro : Colors.white54, borderRadius: BorderRadius.circular(4)),
                ),
              const SizedBox(width: 8),
              const Text('Desliza para ver más · En línea se pelea donde diga el primero que entre', style: TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        ),
      ),
    ],
  );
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
          SizedBox(width: 74, child: _Barra(v, _vivo, 7)),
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
            // Oscuro, con una luz detrás del peleador.
            gradient: const RadialGradient(center: Alignment(-.5, -.1), radius: 1.0, colors: [Color(0xff3d5673), Color(0xff1a2740), Color(0xff0b1120)], stops: [0, .55, 1]),
            border: Border.all(color: escogido ? _vivo : Colors.white, width: escogido ? 3 : 1.5),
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
                    padding: EdgeInsets.only(right: ((t.maxWidth * .50).clamp(84, 180) + 8) * (1 - zoom)),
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
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              p.nombre,
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, shadows: [Shadow(blurRadius: 6), Shadow(blurRadius: 3)]),
                            ),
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
                    width: (t.maxWidth * .50).clamp(84, 180),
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

/// Lo que se le puede cambiar al boxeador, por grupos.
const _grupos = ['Short', 'Guantes', 'Tatuaje', 'Vendas', 'Zapatos', 'Medias', 'Poder', 'Cabezal', 'Lugar', 'Mono', 'Camisa'];
const _grupoPoder = 6, _grupoCabezal = 7, _grupoLugar = 8, _grupoMono = 9, _grupoCamisa = 10;
const _iconosGrupo = [Icons.checkroom, Icons.sports_mma, Icons.brush, Icons.healing, Icons.directions_run, Icons.straighten, Icons.bolt, Icons.sports_motorsports, Icons.place, Icons.accessibility_new, Icons.dry_cleaning];

/// En qué orden se ven. En la calle, primero el lugar; el cabezal, junto a los guantes.
const _gruposCalle = [_grupoLugar, _grupoPoder, 0, _grupoMono, _grupoCamisa, 1, _grupoCabezal, 2, 3, 4, 5], _gruposBoxeo = [0, 1, 2, 3, 4, 5];

/// El grupo que queda [d] puestos después de [g]; al final vuelve al principio.
int _vecino(List<int> grupos, int g, int d) => grupos[(grupos.indexOf(g) + d) % grupos.length];

/// Qué se está escogiendo: el botón o las flechas pasan a lo siguiente, y a los lados se lee lo que
/// viene.
class _Selector extends StatelessWidget {
  const _Selector({required this.grupos, required this.grupo, required this.alCambiar});
  final List<int> grupos;
  final int grupo;

  /// null: no se puede cambiar (está buscando rival).
  final ValueChanged<int>? alCambiar;

  Widget _lado(int d) {
    final g = _vecino(grupos, grupo, d), antes = d < 0;
    final flecha = Icon(antes ? Icons.chevron_left : Icons.chevron_right, color: alCambiar == null ? Colors.white24 : _oro, size: 34);
    final nombre = Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(_grupos[g], style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
      ),
    );
    return Expanded(
      flex: 3,
      child: Semantics(
        button: true,
        label: '${antes ? 'Anterior' : 'Siguiente'}: ${_grupos[g]}',
        excludeSemantics: true,
        child: GestureDetector(
          key: Key(antes ? 'ropero_antes' : 'ropero_despues'),
          behavior: HitTestBehavior.opaque,
          onTap: alCambiar == null ? null : () => alCambiar!(g),
          child: SizedBox.expand(
            child: Row(mainAxisAlignment: antes ? MainAxisAlignment.start : MainAxisAlignment.end, children: antes ? [flecha, nombre] : [nombre, flecha]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: _barra, borderRadius: BorderRadius.circular(14)),
    child: Row(
      children: [
        _lado(-1),
        Expanded(
          flex: 4,
          child: Semantics(
            button: true,
            label: 'Escogiendo: ${_grupos[grupo]}',
            excludeSemantics: true,
            child: GestureDetector(
              key: Key('ropero_$grupo'),
              onTap: alCambiar == null ? null : () => alCambiar!(_vecino(grupos, grupo, 1)),
              child: Container(
                height: 38,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: _oro, borderRadius: BorderRadius.circular(12)),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      Icon(_iconosGrupo[grupo], color: const Color(0xff1a1408), size: 20),
                      const SizedBox(width: 6),
                      Text(
                        _grupos[grupo].toUpperCase(),
                        style: const TextStyle(color: Color(0xff1a1408), fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        _lado(1),
      ],
    ),
  );
}

Color _colorHabilidad(Habilidad h) => switch (h) {
  Habilidad.recuperacion => const Color(0xff2f9e44),
  Habilidad.resurreccion => const Color(0xff2a7fd8),
  Habilidad.letal => const Color(0xffc2184b),
  Habilidad.energizer => const Color(0xffd08a0a),
};

IconData _iconoHabilidad(Habilidad h) => switch (h) {
  Habilidad.recuperacion => Icons.healing,
  Habilidad.resurreccion => Icons.keyboard_double_arrow_up,
  Habilidad.letal => Icons.dangerous,
  Habilidad.energizer => Icons.battery_charging_full,
};

/// Lo que hay para escoger en el grupo de ahora (ver [_Selector]).
class _Ropero extends StatefulWidget {
  const _Ropero({required this.valeTodo, required this.ropa, required this.nombre, required this.mujer, required this.grupo, required this.alCambiar, required this.alPasar, required this.habilidad, required this.alHabilidad, required this.lugar, required this.alLugar});
  /// También lo que no es boxeo: los otros guantes, el cabezal y el poder.
  final bool valeTodo;

  /// Con camiseta, los tatuajes solo se ven en las piernas.
  final bool mujer;
  final Habilidad habilidad;
  final ValueChanged<Habilidad>? alHabilidad;
  final Atuendo ropa;
  final String nombre;
  final int grupo;
  final ValueChanged<Atuendo>? alCambiar;

  /// Pasar el dedo de lado también cambia de grupo (1: el siguiente; -1: el de antes).
  final ValueChanged<int>? alPasar;
  final Escenario lugar;
  final ValueChanged<Escenario>? alLugar;

  @override
  State<_Ropero> createState() => _RoperoState();
}

class _RoperoState extends State<_Ropero> {
  Atuendo get ropa => widget.ropa;
  ValueChanged<Atuendo>? get alCambiar => widget.alCambiar;

  /// Los dibujos de cada fila en pequeño, pintados una sola vez: la pantalla se mueve todo el
  /// tiempo y volver a pintarlos en cada cuadro gasta demasiado. Con cada uno, de qué depende.
  final _tiras = <String, ui.Image>{}, _de = <String, String>{};

  /// La tira [cual], con [n] dibujos. Si cambió [de] (de lo que depende), se pinta otra vez.
  ui.Image? _tira(String cual, String de, int n, void Function(Canvas c, int i) pinta) {
    if (_de[cual] != de) {
      _de[cual] = de;
      unawaited(_pintarTira(cual, de, n, pinta));
    }
    return _tiras[cual];
  }

  Future<void> _pintarTira(String cual, String de, int n, void Function(Canvas c, int i) pinta) async {
    final rec = ui.PictureRecorder(), c = Canvas(rec);
    for (var i = 0; i < n; i++) {
      c
        ..save()
        ..translate(i * _lado, 0)
        ..clipRect(const Rect.fromLTWH(0, 0, _lado, _lado));
      pinta(c, i);
      c.restore();
    }
    final pic = rec.endRecording(), im = await pic.toImage(_lado.toInt() * n, _lado.toInt());
    pic.dispose();
    if (!mounted || _de[cual] != de) return im.dispose();
    final antes = _tiras[cual];
    setState(() => _tiras[cual] = im);
    antes?.dispose();
  }

  @override
  void dispose() {
    for (final t in _tiras.values) {
      t.dispose();
    }
    super.dispose();
  }

  Widget _opcion(Key k, String que, bool puesta, Atuendo a, Widget dibujo, {double? ancho = 49}) => Tooltip(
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
          width: ancho,
          height: 49,
          margin: const EdgeInsets.only(right: 6),
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: const Color(0x30ffffff),
            border: Border.all(color: puesta ? _oro : const Color(0x44ffffff), width: puesta ? 3 : 1),
          ),
          child: dibujo,
        ),
      ),
    ),
  );

  /// Una opción que se lee: los lugares y las vendas.
  Widget _escrita(Key k, String que, bool puesta, Atuendo a) => _opcion(
    k,
    que,
    puesta,
    a,
    ancho: null,
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Center(
        widthFactor: 1,
        child: Text(
          que,
          style: TextStyle(color: puesta ? _oro : Colors.white, fontSize: 13, fontWeight: FontWeight.w800),
        ),
      ),
    ),
  );

  /// Una habilidad, con lo que hace: se pelea con una sola.
  /// Lo que mide el panel de ancho: las cuatro habilidades van de dos en dos, para que quepan todas.
  double _ancho = 400;

  Widget _poder(Habilidad h) {
    final puesta = h == widget.habilidad;
    return Semantics(
      button: true,
      selected: puesta,
      label: '${h.nombre}: ${h.ayuda}',
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('poder_${h.name}'),
        onTap: widget.alHabilidad == null ? null : () => widget.alHabilidad!(h),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: ((_ancho - 12) / 2).floorToDouble().clamp(120.0, 260.0),
          height: 96,
          margin: const EdgeInsets.only(right: 6),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: _colorHabilidad(h).withValues(alpha: puesta ? .55 : .18),
            border: Border.all(color: puesta ? _oro : const Color(0x44ffffff), width: puesta ? 3 : 1),
          ),
          child: Row(
            children: [
              Icon(_iconoHabilidad(h), color: Colors.white, size: 28),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(h.nombre, maxLines: 1, style: TextStyle(color: puesta ? _oro : Colors.white, fontSize: 15, height: 1.2, fontWeight: FontWeight.w900)),
                    ),
                    Flexible(child: Text(h.ayuda, maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 11, height: 1.15, fontWeight: FontWeight.w600))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _color(int color) => color == 0
      ? const Icon(Icons.block, color: Colors.white54, size: 30)
      : DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(center: const Alignment(-.35, -.4), colors: [Color.lerp(Color(color), Colors.white, .45)!, Color(color), Color.lerp(Color(color), Colors.black, .35)!], stops: const [0, .45, 1]),
          ),
        );

  static const _raya = Padding(
    padding: EdgeInsets.only(right: 8, left: 2),
    child: SizedBox(width: 2, height: 30, child: ColoredBox(color: Color(0x44ffffff))),
  );

  List<Widget> _opciones() {
    Widget de(String cual, String depende, int n, int i, void Function(Canvas, int) pinta) => CustomPaint(painter: _PintaTira(_tira(cual, depende, n, pinta), i));
    switch (widget.grupo) {
      case 0:
        final nombre = widget.nombre;
        return [
          for (final (i, s) in shorts.indexed)
            _opcion(Key('short_$i'), s.nombre, i == ropa.pantalon, ropa.con(pantalon: i), de('short', nombre, shorts.length, i, (c, k) => _pintarShortito(c, const Size(_lado, _lado), shorts[k], nombre))),
        ];
      case 1:
        return [
          for (final t in TipoGuante.values)
            if (widget.valeTodo && t != TipoGuante.boxeo) _opcion(Key('tipoguante_${t.index}'), t == TipoGuante.ninguno ? t.nombre : 'Guantes: ${t.nombre.toLowerCase()}', t == ropa.tipo, ropa.con(tipoGuante: t.index), de('tipoguante', '${ropa.guante}.${ropa.diseno}', TipoGuante.values.length, t.index, (c, k) => _pintarGuantecito(c, ropa.con(tipoGuante: k)))),
          // A puño limpio no hay color que escoger.
          if (widget.valeTodo && ropa.tipo != TipoGuante.ninguno) _raya,
          for (final (i, g) in guantes.indexed)
            if (ropa.tipo != TipoGuante.ninguno) _opcion(Key('guante_$i'), 'Guantes ${g.nombre.toLowerCase()}', i == ropa.guante, ropa.con(guante: i), _color(g.color)),
          // La cuerda y las vendas no llevan diseño.
          if (ropa.tipo.conDiseno) _raya,
          for (final (i, d) in disenosGuante.indexed)
            if (ropa.tipo.conDiseno)
              _opcion(Key('diseno_$i'), 'Guantes: ${d.$1.toLowerCase()}', i == ropa.diseno, ropa.con(diseno: i), de('guante', '${ropa.guante}.${ropa.tipoGuante}', disenosGuante.length, i, (c, k) => _pintarGuantecito(c, ropa.con(diseno: k)))),
        ];
      case 2:
        final lugar = widget.mujer ? deMujer(ropa).lugar : ropa.lugar;
        return [
          for (final (i, t) in tatuajes.indexed) _opcion(Key('tatuaje_$i'), t, i == ropa.tatuaje, ropa.con(tatuaje: i), de('tatuaje', '', tatuajes.length, i, _pintarTatuajito)),
          _raya,
          for (final l in Lugar.values)
            if (!widget.mujer || l.index >= Lugar.piernaIzq.index) _escrita(Key('lugar_${l.index}'), l.nombre, l.index == lugar, ropa.con(lugar: l.index)),
        ];
      case 3:
        return [
          _escrita(const Key('venda_0'), 'Sin vendas', ropa.vendas == 0, ropa.con(vendas: 0)),
          for (final (cual, nombre) in vendas) _escrita(Key('venda_$cual'), nombre, ropa.venda(cual), ropa.con(vendas: ropa.vendas ^ cual)),
        ];
      case 4:
        return [
          for (final (i, m) in modelosZapato.indexed)
            _opcion(Key('zapato_$i'), m, i == ropa.zapato, ropa.con(zapato: i), de('zapato', '${ropa.colorZapato}.${ropa.medias}', modelosZapato.length, i, (c, k) => _pintarZapatito(c, ropa.con(zapato: k)))),
          _raya,
          for (final (i, k) in coloresZapato.indexed) _opcion(Key('colorzapato_$i'), 'Zapatos ${k.nombre.toLowerCase()}', i == ropa.colorZapato, ropa.con(colorZapato: i), _color(k.color)),
        ];
      case _grupoCabezal:
        return [
          for (final (i, q) in cabezales.indexed)
            _opcion(Key('cabezal_$i'), q, i == ropa.cabezal, ropa.con(cabezal: i), de('cabezal', '${ropa.colorCabezal}', cabezales.length, i, (c, k) => _pintarCabezalito(c, ropa.con(cabezal: k)))),
          if (ropa.cabezal > 0) _raya,
          for (final (i, g) in guantes.indexed)
            if (ropa.cabezal > 0) _opcion(Key('colorcabezal_$i'), 'Cabezal: ${g.nombre.toLowerCase()}', i == ropa.colorCabezal, ropa.con(colorCabezal: i), _color(g.color)),
        ];
      case _grupoPoder:
        return [for (final h in Habilidad.values) _poder(h)];
      case _grupoMono:
        final nombre = widget.nombre;
        return [
          for (final (i, m) in monos.indexed)
            _opcion(
              Key('mono_$i'),
              m.nombre,
              i == ropa.mono,
              ropa.con(mono: i),
              // El primero es quedarse con el short que tenga puesto.
              i == 0
                  ? de('short', nombre, shorts.length, ropa.pantalon, (c, k) => _pintarShortito(c, const Size(_lado, _lado), shorts[k], nombre))
                  : de('mono', '', monos.length, i, (c, k) => _pintarMonito(c, const Size(_lado, _lado), monos[k])),
            ),
        ];
      case _grupoCamisa:
        return [
          for (final (i, k) in camisas.indexed)
            _opcion(Key('camisa_$i'), k.nombre, i == ropa.camisa, ropa.con(camisa: i), i == 0 ? _color(0) : de('camisa', '', camisas.length, i, (c, j) => _pintarCamisita(c, const Size(_lado, _lado), camisas[j]))),
        ];
      default:
        return [
          for (final (i, k) in coloresMedias.indexed) _opcion(Key('media_$i'), k.color == 0 ? k.nombre : 'Medias ${k.nombre.toLowerCase()}', i == ropa.medias, ropa.con(medias: i), _color(k.color)),
        ];
    }
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onHorizontalDragEnd: (d) {
      final v = d.primaryVelocity ?? 0;
      if (v.abs() > 200) widget.alPasar?.call(v < 0 ? 1 : -1);
    },
    child: widget.grupo == _grupoLugar
        ? Padding(
            padding: const EdgeInsets.only(right: 4),
            child: _Lugares(widget.lugar, alEscoger: widget.alLugar),
          )
        : SingleChildScrollView(
            key: ValueKey('opciones_${widget.grupo}'),
            padding: const EdgeInsets.only(bottom: 6),
            child: LayoutBuilder(
              builder: (_, t) {
                _ancho = t.maxWidth;
                return SizedBox(
                  width: double.infinity,
                  child: Wrap(runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: _opciones()),
                );
              },
            ),
          ),
  );
}

const _lado = 96.0;

/// Un guante en pequeño, visto por el dorso, con los nudillos arriba.
void _pintarGuantecito(Canvas canvas, Atuendo a) {
  final dedos = a.tipo != TipoGuante.boxeo;
  if (dedos) {
    // Los dedos al aire y el pulgar.
    final piel = Paint()..color = const Color(0xffd9a27c);
    for (var i = 0; i < 4; i++) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(17.0 + i * 16, i == 0 || i == 3 ? 10 : 4, 14, 34), const Radius.circular(7)), piel);
    }
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(76, 40, 14, 30), const Radius.circular(7)), piel);
  }
  final forma = dedos
      ? (Path()
          ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 24, 68, 46), const Radius.circular(11)))
          ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 66, 52, 28), const Radius.circular(5))))
      : Path()
    ..addRRect(RRect.fromRectAndCorners(const Rect.fromLTWH(14, 4, 68, 66), topLeft: const Radius.circular(34), topRight: const Radius.circular(34), bottomLeft: const Radius.circular(12), bottomRight: const Radius.circular(12)))
    ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 68, 52, 26), const Radius.circular(5)));
  canvas
    ..save()
    ..clipPath(forma)
    // Del dibujo, la mitad del dorso, al revés: ahí la punta va abajo.
    ..translate(14, 94)
    ..scale(68 / (ladoGuante / 2), -90 / ladoGuante);
  // A puño limpio: la mano, del color de los dedos.
  a.tipo == TipoGuante.ninguno ? canvas.drawPaint(Paint()..color = const Color(0xffc98f6a)) : pintarGuante(canvas, a);
  canvas.restore();
}

/// Un cabezal en pequeño, de frente.
void _pintarCabezalito(Canvas canvas, Atuendo a) {
  if (a.cabezal == 0) return _pintarTatuajito(canvas, 0);
  final base = Color(a.colorDelCabezal), borde = Paint()
    ..color = contraste(base).withValues(alpha: .55)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;
  // La cara asoma por la abertura, más chica mientras más cubre.
  final (x, abajo) = const [(0.0, 0.0), (25.0, 88.0), (31.0, 82.0), (31.0, 70.0), (31.0, 70.0)][a.cabezal];
  final cara = Path()
    ..moveTo(25, 36)
    ..lineTo(71, 36)
    ..lineTo(_lado - x, 60)
    ..quadraticBezierTo(_lado - x - 2, abajo, 48, abajo)
    ..quadraticBezierTo(x + 2, abajo, x, 60)
    ..close();
  final casco = RRect.fromRectAndCorners(const Rect.fromLTWH(12, 6, 72, 84), topLeft: const Radius.circular(34), topRight: const Radius.circular(34), bottomLeft: const Radius.circular(26), bottomRight: const Radius.circular(26));
  canvas
    ..drawRRect(casco, Paint()..color = base)
    ..save()
    ..clipRRect(casco)
    ..save()
    ..translate(14, 10)
    ..scale(68 / anchoCabezal, 26 / 64)
    ..clipRect(const Rect.fromLTWH(0, 0, anchoCabezal, 64));
  pintarCabezal(canvas, a);
  canvas.restore();
  if (a.cabezal == 4) {
    final fuego = Paint()..color = fuegoCabezal(a);
    for (final l in const [-1.0, 1.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(48 + l * 36, 40)
          ..quadraticBezierTo(48 + l * 18, 60, 48 + l * 30, 84)
          ..quadraticBezierTo(48 + l * 30, 62, 48 + l * 36, 40),
        fuego,
      );
    }
  }
  canvas
    ..drawPath(cara, Paint()..color = const Color(0xffd9a27c))
    ..drawPath(cara, borde)
    ..restore()
    ..drawRRect(casco, borde);
}

void _pintarTatuajito(Canvas canvas, int i) {
  if (i == 0) {
    final p = Paint()
      ..color = Colors.white54
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7;
    canvas
      ..drawCircle(const Offset(_lado / 2, _lado / 2), 30, p)
      ..drawLine(const Offset(27, 69), const Offset(69, 27), p);
    return;
  }
  canvas
    ..save()
    ..translate(_lado / 2, _lado / 2)
    ..scale(42);
  pintarTatuaje(canvas, i, color: const Color(0xfff2efe6), fuerza: 1);
  canvas.restore();
}

/// Un zapato en pequeño, de lado, con su media.
void _pintarZapatito(Canvas canvas, Atuendo a) {
  final bota = Color(a.colorBota), adorno = contraste(bota), cana = const [16.0, 16.0, 38.0, 56.0][a.zapato], media = a.colorMedia;
  Paint p(Color k) => Paint()..color = k;
  if (media != null) canvas.drawRect(Rect.fromLTRB(21, cana - 14, 47, cana + 2), p(Color(media)));
  canvas
    ..drawPath(
      Path()
        ..moveTo(18, cana)
        ..lineTo(50, cana)
        ..lineTo(52, 56)
        ..quadraticBezierTo(84, 60, 88, 76)
        ..lineTo(88, 82)
        ..lineTo(16, 82)
        ..close(),
      p(bota),
    )
    ..drawRect(const Rect.fromLTRB(16, 82, 88, 88), p(const Color(0xffe6e1d6)))
    ..drawRect(Rect.fromLTRB(18, cana, 50, cana + 4), p(Color.lerp(bota, adorno, .55)!));
  final raya = Paint()
    ..color = adorno
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round;
  for (var y = cana + 10; y < 62; y += 8) {
    canvas.drawLine(Offset(40, y), Offset(50, y + 3), raya);
  }
  if (a.zapato == 1) {
    for (var i = 0; i < 3; i++) {
      canvas.drawLine(Offset(24 + i * 7, cana + 14), Offset(20 + i * 7, 74), raya..strokeWidth = 4);
    }
  }
  if (a.zapato == 1 || a.zapato == 3) canvas.drawRect(const Rect.fromLTRB(76, 70, 88, 82), p(adorno));
}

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

/// El mono, de frente: la faja y las dos piernas hasta abajo.
void _pintarMonito(Canvas canvas, Size size, Mono m) {
  final w = size.width, h = size.height;
  final forma = Path()
    ..moveTo(w * .22, 0)
    ..lineTo(w * .78, 0)
    ..lineTo(w * .84, h)
    ..lineTo(w * .56, h)
    ..lineTo(w * .5, h * .34)
    ..lineTo(w * .44, h)
    ..lineTo(w * .16, h)
    ..close();
  void pedazo(Rect de, Rect a) {
    canvas
      ..save()
      ..clipRect(a)
      ..translate(a.left, a.top)
      ..scale(a.width / de.width, a.height / de.height)
      ..translate(-de.left, -de.top);
    pintarMono(canvas, m);
    canvas.restore();
  }

  canvas
    ..save()
    ..clipPath(forma);
  pedazo(Rect.fromLTWH(zonaPiernaD.left + 40, zonaPiernaD.top, 200, 320), Rect.fromLTWH(0, h * .14, w / 2, h * .86));
  pedazo(Rect.fromLTWH(zonaPiernaI.left + 272, zonaPiernaI.top, 200, 320), Rect.fromLTWH(w / 2, h * .14, w / 2, h * .86));
  pedazo(const Rect.fromLTWH(380, 0, 264, 72), Rect.fromLTWH(0, 0, w, h * .15));
  canvas.restore();
}

/// La camisa, de frente: la guardacamisa sin mangas, la chaqueta con ellas.
void _pintarCamisita(Canvas canvas, Size size, Camisa k) {
  final w = size.width, h = size.height, chaqueta = k.corte == Corte.chaqueta, base = Color(k.base), detalle = Color(k.detalle);
  final forma = chaqueta
      ? (Path()
          ..moveTo(w * .36, h * .04)
          ..lineTo(w * .64, h * .04)
          ..lineTo(w * .90, h * .14)
          ..lineTo(w, h * .80)
          ..lineTo(w * .85, h * .83)
          ..lineTo(w * .78, h * .38)
          ..lineTo(w * .78, h)
          ..lineTo(w * .22, h)
          ..lineTo(w * .22, h * .38)
          ..lineTo(w * .15, h * .83)
          ..lineTo(0, h * .80)
          ..lineTo(w * .10, h * .14)
          ..close())
      : (Path()
          ..moveTo(w * .30, h * .02)
          ..lineTo(w * .40, h * .02)
          ..quadraticBezierTo(w * .5, h * .30, w * .60, h * .02)
          ..lineTo(w * .70, h * .02)
          ..quadraticBezierTo(w * .70, h * .36, w * .82, h * .42)
          ..lineTo(w * .82, h)
          ..lineTo(w * .18, h)
          ..lineTo(w * .18, h * .42)
          ..quadraticBezierTo(w * .30, h * .36, w * .30, h * .02)
          ..close());
  canvas
    ..save()
    ..clipPath(forma)
    ..drawRect(Offset.zero & size, Paint()..color = base);
  if (k.dibujo == Dibujo.camuflaje) camuflaje(canvas, Offset.zero & size, k.manchas, Random(29), e: .22);
  if (chaqueta) {
    if (k.dibujo == Dibujo.franjas) {
      for (final x in const [.05, .95]) {
        canvas.drawLine(Offset(w * (x < .5 ? .12 : .88), h * .16), Offset(w * (x < .5 ? .06 : .94), h * .80), Paint()
          ..color = detalle
          ..strokeWidth = 3);
      }
    }
    canvas.drawLine(Offset(w * .5, h * .06), Offset(w * .5, h), Paint()
      ..color = k.dibujo == Dibujo.ribete ? detalle : Color.lerp(base, detalle, .7)!
      ..strokeWidth = 2.5);
    canvas.drawRect(Rect.fromLTWH(w * .22, h * .90, w * .56, h * .10), Paint()..color = Color.lerp(base, const Color(0xff000000), .25)!);
  } else {
    for (var x = 1.0; x < w; x += 3) {
      canvas.drawRect(Rect.fromLTWH(x, 0, .8, h), Paint()..color = const Color(0x16000000));
    }
  }
  canvas
    ..restore()
    ..drawPath(forma, Paint()
      ..color = chaqueta ? const Color(0x55000000) : detalle
      ..style = PaintingStyle.stroke
      ..strokeWidth = chaqueta ? 1.5 : 2.5);
}

/// Uno de los dibujos de una tira.
class _PintaTira extends CustomPainter {
  const _PintaTira(this.tira, this.i);
  final ui.Image? tira;
  final int i;
  @override
  void paint(Canvas canvas, Size size) {
    final t = tira;
    if (t != null) canvas.drawImageRect(t, Rect.fromLTWH(i * _lado, 0, _lado, _lado), Offset.zero & size, Paint()..filterQuality = FilterQuality.medium);
  }

  @override
  bool shouldRepaint(_PintaTira o) => o.tira != tira || o.i != i;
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
  const _Barras(this.b, this.quien, this.u, {required this.color, this.derecha = false, this.corta = false});

  /// Sin la energía, más baja: en la de tres van dos, una debajo de la otra.
  final bool corta;
  final Boxeador b;
  final String quien;
  final double u;
  final Color color;
  final bool derecha;
  @override
  Widget build(BuildContext context) {
    // Se redondea hacia arriba: 0 % es que no le queda nada.
    Widget cifra(double v) => SizedBox(
      width: 36 * u,
      child: Text(
        '${v.clamp(0, 100).ceil()} %',
        maxLines: 1,
        softWrap: false,
        textAlign: derecha ? TextAlign.left : TextAlign.right,
        style: TextStyle(color: Colors.white, fontSize: 11 * u, height: 1.1, fontWeight: FontWeight.w900, fontFeatures: const [FontFeature.tabularFigures()], shadows: const [Shadow(blurRadius: 4)]),
      ),
    );
    Widget fila(String t, double v, Color k, double alto, {double tope = 100, bool numero = false, bool sangra = false}) {
      final letra = SizedBox(
        width: 44 * u,
        child: Text(
          t,
          textAlign: derecha ? TextAlign.right : TextAlign.left,
          // Mientras sangra por ahí, en rojo.
          style: TextStyle(color: sangra ? const Color(0xffff5a4a) : Colors.white, fontSize: 9.5 * u, fontWeight: FontWeight.w700, shadows: const [Shadow(blurRadius: 4)]),
        ),
      );
      final barra = Expanded(
        child: _Barra(v / 100, k, alto * u, derecha: !derecha, tope: tope / 100),
      );
      return Padding(
        padding: EdgeInsets.only(top: 2.5 * u),
        child: Row(
          children: [
            if (!derecha) letra,
            if (derecha && numero) cifra(v),
            if (derecha && sangra) Icon(Icons.water_drop, color: const Color(0xffff3b30), size: 10 * u),
            barra,
            if (!derecha && sangra) Icon(Icons.water_drop, color: const Color(0xffff3b30), size: 10 * u),
            if (!derecha && numero) cifra(v),
            if (derecha) letra,
          ],
        ),
      );
    }

    // La de un rival en línea va adelantada con lo que este jugador le acaba de pegar (ver cabezaVista).
    final cabeza = b.cabezaVista, cuerpo = b.cuerpoVisto;
    final vida = cabeza > vidaVerde ? const Color(0xff5fd35a) : (cabeza > vidaRoja ? const Color(0xffffb52e) : const Color(0xffff4a3a));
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
              b.agotado > 0 ? (b.p.mujer ? 'Agotada' : 'Agotado') : 'Fuerza ${(b.poder * 100).round()} %',
              textDirection: TextDirection.ltr,
              style: TextStyle(color: b.poder > .7 ? Colors.white : const Color(0xffff9a5a), fontSize: 11 * u, fontWeight: FontWeight.w900, shadows: const [Shadow(blurRadius: 4)]),
            ),
            if (b.lesion != Lesion.ninguna) ...[
              SizedBox(width: 6 * u),
              Container(
                key: Key('lesion_${b.puesto}'),
                padding: EdgeInsets.symmetric(horizontal: 5 * u, vertical: 1.5 * u),
                decoration: BoxDecoration(color: const Color(0xffc62828), borderRadius: BorderRadius.circular(5 * u)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  textDirection: TextDirection.ltr,
                  children: [
                    Icon(Icons.personal_injury, color: Colors.white, size: 12 * u),
                    SizedBox(width: 2 * u),
                    Text(b.manco ? 'Brazo' : 'Pierna', style: TextStyle(color: Colors.white, fontSize: 10 * u, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            ],
          ],
        ),
        fila('Cabeza', cabeza, vida, 9, numero: true, sangra: b.sangraCabeza),
        fila('Cuerpo', cuerpo, cuerpo > vidaRoja ? const Color(0xff48b0e8) : const Color(0xffff4a3a), 9, numero: true, sangra: b.sangraCuerpo),
        if (!corta) fila('Energía', b.energia, b.cansado ? const Color(0xffff6a3a) : _oro, 6.5, tope: b.fondo),
      ],
    );
  }
}

class _BotonChico extends StatelessWidget {
  const _BotonChico({required this.llave, required this.icono, required this.ayuda, required this.u, required this.alTocar, this.lado = 36});
  final String llave, ayuda;
  final IconData icono;
  final double u, lado;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: ayuda,
    child: GestureDetector(
      key: Key(llave),
      behavior: HitTestBehavior.opaque,
      onTap: alTocar,
      child: Container(
        width: lado * u,
        height: lado * u,
        decoration: const BoxDecoration(color: _panel, shape: BoxShape.circle),
        child: Icon(icono, color: Colors.white, size: lado * .58 * u),
      ),
    ),
  );
}

/// La habilidad de la pelea: se enciende cuando se puede usar, y al gastarla desaparece.
class _BotonHabilidad extends StatelessWidget {
  const _BotonHabilidad(this.c, {required this.u, required this.alTocar});
  final Combate c;
  final double u;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) {
    final h = c.yo.habilidad;
    // En la lona, Resurrección tiene su botón grande.
    if (h == null || !c.yo.habilidadLista || !c.yo.enPie) return SizedBox(height: 46 * u);
    return Opacity(
      opacity: c.puedeHabilidad(c.yo) ? 1 : .42,
      child: _BotonGolpe(key: const Key('habilidad'), texto: h.nombre.toUpperCase(), icono: _iconoHabilidad(h), r: 31 * u, color: _colorHabilidad(h), alTocar: alTocar),
    );
  }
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
      backgroundColor: _barra,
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

/// Lo que oscurece el juego detrás de una ventana: apenas, para que se siga viendo.
const _velo = Color(0x33000000);

const _sombraLetra = [Shadow(blurRadius: 4, color: Color(0xe6000000), offset: Offset(0, 1))];

/// Una pregunta sobre el juego: vidrio azul con el filo turquesa de las fichas, y las opciones lado a lado.
class _Ventana extends StatelessWidget {
  const _Ventana({required this.titulo, required this.texto, required this.opciones});
  final String titulo, texto;
  final List<Widget> opciones;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    elevation: 0,
    insetPadding: const EdgeInsets.all(16),
    child: Container(
      constraints: const BoxConstraints(maxWidth: 500),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x99263f73), Color(0xa60d1730)]),
        border: Border.all(color: _vivo, width: 2.5),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              child: Text(titulo, style: const TextStyle(color: _oro, fontSize: 28, fontWeight: FontWeight.w900, height: 1.2, shadows: _sombraLetra)),
            ),
            const SizedBox(height: 2),
            Text(texto, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700, shadows: _sombraLetra)),
            const SizedBox(height: 16),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, o) in opciones.indexed) ...[if (i > 0) const SizedBox(width: 14), Expanded(child: o)],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Una opción de la ventana: un botón de color con su icono y, si hace falta, una línea que la explica.
class _Opcion extends StatelessWidget {
  const _Opcion({super.key, required this.texto, this.detalle, required this.icono, required this.color, required this.alTocar});
  final String texto;
  final String? detalle;
  final IconData icono;
  final Color color;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(color, Colors.white, .16)!, Color.lerp(color, Colors.black, .12)!]),
          border: Border.all(color: Color.lerp(color, Colors.white, .45)!, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icono, color: Colors.white, size: detalle == null ? 26 : 38, shadows: _sombraLetra),
                const SizedBox(height: 3),
                FittedBox(
                  child: Text(texto, style: TextStyle(color: Colors.white, fontSize: detalle == null ? 19 : 25, fontWeight: FontWeight.w900, height: 1.2, shadows: _sombraLetra)),
                ),
                if (detalle != null)
                  FittedBox(
                    child: Text(detalle!, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700, shadows: _sombraLetra)),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _BotonAncho extends StatelessWidget {
  const _BotonAncho({super.key, required this.texto, required this.icono, required this.color, required this.alTocar});
  final String texto;
  final IconData icono;
  final Color color;
  final VoidCallback? alTocar;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    // Color profundo con un filo claro: se distingue sin chillar.
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      gradient: alTocar == null ? null : LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(color, Colors.white, .16)!, Color.lerp(color, Colors.black, .12)!]),
      border: Border.all(color: alTocar == null ? Colors.white24 : Color.lerp(color, Colors.white, .45)!, width: 1.5),
      boxShadow: alTocar == null ? null : const [BoxShadow(color: Color(0x88000000), blurRadius: 8, offset: Offset(0, 3))],
    ),
    child: FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        shadowColor: Colors.transparent,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xff3a4152),
        disabledForegroundColor: Colors.white70,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        textStyle: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: .5, shadows: const [Shadow(blurRadius: 3, color: Color(0x99000000), offset: Offset(0, 1))]),
      ),
      onPressed: alTocar,
      icon: Icon(icono, size: 26, shadows: const [Shadow(blurRadius: 3, color: Color(0x99000000))]),
      label: FittedBox(fit: BoxFit.scaleDown, child: Text(texto, maxLines: 1)),
    ),
  );
}

/// La lista de combinaciones, con los botones que hay que tocar.
class _DialogoCombos extends StatelessWidget {
  const _DialogoCombos();

  static String _boton(Golpe g) => switch (g) {
    Golpe.jab => 'JAB',
    Golpe.recto => 'RECTO',
    Golpe.frontal => 'FRONTAL',
    Golpe.circular => 'CIRCULAR',
    Golpe.salto => 'SALTO',
    _ => 'GANCHO',
  };

  static Widget _pastilla(String s, Color color) => Container(
    margin: const EdgeInsets.only(right: 4),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
    child: Text(s, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
  );

  /// Con el color de cada botón, para encontrarlos rápido.
  static Widget _fila(Combo c) => SizedBox(
    height: 27,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          SizedBox(width: 104, child: Text(c.nombre, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900))),
          for (final g in c.golpes) _pastilla(_boton(g), g.patada ? const Color(0xffa04ad0) : const Color(0xffe0303a)),
          if (c.alCuerpo) const Text('al cuerpo', style: TextStyle(color: _oro, fontSize: 12, fontWeight: FontWeight.w900)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: const Color(0xff151c30),
    insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.white, width: 2)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 10, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('COMBOS', style: TextStyle(color: _oro, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 1)),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  child: const Text('Cerrar', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
            const Text('Tócalos seguidos. Si alguno de los primeros hace contacto, el último pega mucho más fuerte.', style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
            for (final patea in const [false, true]) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 2),
                child: Text(patea ? 'PUÑOS Y PATADAS' : 'SOLO PUÑOS', style: const TextStyle(color: _oro, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1)),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final lado in const [0, 1])
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final (i, c) in Combo.values.where((c) => c.conPatadas == patea).indexed)
                            if (i % 2 == lado) _fila(c),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Responde en el instante en que se toca (no al soltar), y varios a la vez.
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
    _dedo = null;
    // El botón pudo quitarse con el dedo encima (el de la habilidad, al usarla): el aviso llega igual.
    if (mounted) setState(() {});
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    widget.texto,
                    style: TextStyle(color: Colors.white, fontSize: r * (widget.icono == null ? .38 : .28), fontWeight: FontWeight.w900, shadows: const [Shadow(blurRadius: 4)]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// La palanca aparece donde se apoya el dedo.
/// Los dos botones que dicen a dónde van los golpes: el encendido es el que vale.
/// A dónde van los golpes: dos arcos alrededor de la palanca, en la diagonal de arriba a la izquierda, con un
/// buen espacio para no tocarlos sin querer al mover la palanca. Solo con su dibujo: el busto con la cabeza o el torso
/// marcado. El escogido se ve dorado y transparente.
class _Apunta extends StatelessWidget {
  const _Apunta({required this.u, required this.alCuerpo});
  final double u;
  final ValueNotifier<bool> alCuerpo;

  /// Dónde queda el centro de la palanca quieta (ver _PalancaState), desde abajo a la izquierda.
  static Offset centro(double u) => Offset(54 * u * 2.2, 54 * u * 1.45);

  /// Los arcos: cabeza arriba, cuerpo más a la izquierda (ángulos con y hacia abajo). A la derecha no: hacia
  /// allá está casi siempre el rival, y se tocaban sin querer al mover la palanca.
  static const arcos = [(-2.11, -1.44), (-2.87, -2.20)];
  static double adentro(double u) => 54 * u + 30 * u;
  static double grosor(double u) => 36 * u;

  /// Lo que ocupa todo: el centro de la palanca, en el sistema del cuadro.
  static Size tamano(double u) {
    final c = centro(u), fuera = adentro(u) + grosor(u) + 8 * u;
    return Size(c.dx + fuera, c.dy + fuera);
  }

  @override
  Widget build(BuildContext context) {
    final t = tamano(u), c0 = centro(u), c = Offset(c0.dx, t.height - c0.dy), medio = adentro(u) + grosor(u) / 2;
    return SizedBox.fromSize(
      size: t,
      child: ValueListenableBuilder(
        valueListenable: alCuerpo,
        builder: (_, abajo, _) => Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.deferToChild,
                onTapDown: (d) {
                  final cual = _PintaApunta.cual(d.localPosition, c, u);
                  if (cual != null) alCuerpo.value = cual == 1;
                },
                child: CustomPaint(painter: _PintaApunta(c, u, abajo ? 1 : 0)),
              ),
            ),
            // Lo que se toca en las pruebas y lo que lee el lector de pantalla: el centro de cada arco.
            for (final (i, (a0, a1)) in arcos.indexed)
              Positioned(
                left: c.dx + cos((a0 + a1) / 2) * medio - grosor(u) / 2,
                top: c.dy + sin((a0 + a1) / 2) * medio - grosor(u) / 2,
                width: grosor(u),
                height: grosor(u),
                child: Semantics(
                  button: true,
                  selected: abajo == (i == 1),
                  label: i == 1 ? 'Golpes al cuerpo' : 'Golpes a la cabeza',
                  child: GestureDetector(
                    key: Key(i == 1 ? 'al_cuerpo' : 'a_cabeza'),
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) => alCuerpo.value = i == 1,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PintaApunta extends CustomPainter {
  const _PintaApunta(this.c, this.u, this.escogido);
  final Offset c;
  final double u;
  final int escogido;

  /// Qué arco queda en [p] (0: la cabeza; 1: el cuerpo), con un poco de margen; null: ninguno.
  static int? cual(Offset p, Offset c, double u) {
    final d = p - c, r = d.distance, a = d.direction, de = _Apunta.adentro(u);
    if (r < de - 2 * u || r > de + _Apunta.grosor(u) + 8 * u) return null;
    for (final (i, (a0, a1)) in _Apunta.arcos.indexed) {
      if (a >= a0 - .06 && a <= a1 + .06) return i;
    }
    return null;
  }

  @override
  bool? hitTest(Offset position) => cual(position, c, u) != null;

  @override
  void paint(Canvas canvas, Size size) {
    const oro = Color(0xffffd23a);
    final g = _Apunta.grosor(u), medio = _Apunta.adentro(u) + g / 2, caja = Rect.fromCircle(center: c, radius: medio);
    for (final (i, (a0, a1)) in _Apunta.arcos.indexed) {
      final si = i == escogido, borde = (si ? 2.2 : 1.5) * u.clamp(.8, 1.2);
      // El borde y, encima, el relleno transparente (en su capa, para que no se sumen).
      canvas
        ..saveLayer(Rect.fromCircle(center: c, radius: medio + g), Paint())
        ..drawArc(caja, a0, a1 - a0, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = g
          ..color = si ? oro : const Color(0x80ffffff))
        // El relleno, un poco más corto: así el borde también cierra las puntas.
        ..drawArc(caja, a0 + borde / medio, a1 - a0 - 2 * borde / medio, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = g - 2 * borde
          ..blendMode = BlendMode.src
          ..color = si ? const Color(0x47ffd23a) : const Color(0x40000000))
        ..restore();
      final m = (a0 + a1) / 2;
      _busto(canvas, c + Offset(cos(m), sin(m)) * medio, g * .40, cuerpo: i == 1, color: si ? const Color(0xfffff3c4) : const Color(0xd9ffffff));
    }
  }

  /// El busto: cabeza, cuello y hombros, con [cuerpo] o la cabeza rellenos y lo otro en línea.
  void _busto(Canvas canvas, Offset o, double s, {required bool cuerpo, required Color color}) {
    final lleno = Paint()..color = color, linea = Paint()
      ..color = color.withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * .14;
    final cabeza = Rect.fromCenter(center: o + Offset(0, -s * .52), width: s * .74, height: s * .86);
    final torso = Path()
      ..moveTo(o.dx - s * .18, o.dy - s * .08)
      ..lineTo(o.dx + s * .18, o.dy - s * .08)
      ..quadraticBezierTo(o.dx + s * .95, o.dy + s * .02, o.dx + s * .98, o.dy + s * .62)
      ..lineTo(o.dx + s * .98, o.dy + s * .95)
      ..lineTo(o.dx - s * .98, o.dy + s * .95)
      ..lineTo(o.dx - s * .98, o.dy + s * .62)
      ..quadraticBezierTo(o.dx - s * .95, o.dy + s * .02, o.dx - s * .18, o.dy - s * .08)
      ..close();
    canvas
      ..drawOval(cabeza, cuerpo ? linea : lleno)
      ..drawPath(torso, cuerpo ? lleno : linea);
  }

  @override
  bool shouldRepaint(_PintaApunta o) => o.escogido != escogido || o.u != u || o.c != c;
}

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
    _dedo = null;
    _v = Offset.zero;
    if (mounted) setState(() {});
    widget.alMover(Offset.zero);
  }

  @override
  Widget build(BuildContext context) {
    final r = 54 * widget.u;
    return LayoutBuilder(
      builder: (_, t) {
        final o = _dedo == null ? Offset(r * 2.2, t.maxHeight - r * 1.45) : _centro;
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
            if (e.pointer != _dedo || !mounted) return;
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
