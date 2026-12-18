import 'dart:async';
import 'dart:math';

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'arte_atuendo.dart' show coloresElemento;
import 'arte_base.dart' show Pincel;
import 'arte_basurero.dart' show dibujarBolsa;
import 'arte_cascos.dart' show cargarCascos;
import 'catalogo.dart';
import 'duelo.dart';
import 'fantasma.dart';
import 'icono_asfaltar.dart';
import 'mundo.dart';
import 'nube.dart';
import 'pantalla_menu.dart';
import 'pantalla_perfil.dart';
import 'pantalla_campana.dart';
import 'pantalla_conciencia.dart';
import 'pantalla_salas.dart';
import 'pantalla_tienda.dart';
import 'pintor.dart';
import 'progreso.dart';
import 'sonido.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await iniciarNube();
  unawaited(SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]));
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
  runApp(const Aplicacion());
}

/// Medidor de rendimiento en pantalla (cuadros por segundo, el peor cuadro y la memoria de
/// sprites). Se activa al compilar:  flutter run --profile --dart-define=MEDIR=true
const medir = bool.fromEnvironment('MEDIR');

/// Música del menú, las misiones y la tienda.
const musicaMenu = 'menu';

/// Qué pasó con la partida que acaba de superar el récord de la misión.
enum Publicacion { nada, subiendo, publicado, sinSesion, fallo }

class JuegoIguanas extends FlameGame with KeyboardEvents {
  Mundo mundo = Mundo();
  Nivel nivel = nivel1;
  final pintor = Pintor();
  final sonido = Sonido();
  final progreso = Progreso();
  Nube nube = Nube();

  /// Duelo en línea: la red (Firebase o, en las pruebas, en memoria) y el duelo en curso.
  Red red = RedFirebase();
  Duelo? duelo;
  bool _xpDueloCobrada = false;

  /// La campaña en línea en la que está este jugador (su código), y la del duelo en curso con
  /// si ya se anotaron sus puntos allá.
  String? campana;

  /// Las misiones de campaña que ya empezó este jugador (su sala): no se vuelven a empezar
  /// mientras sus puntos llegan a la campaña.
  final campanaJugadas = <String>{};

  String? _campanaDuelo;

  /// La ronda de la campaña que se está jugando.
  int _rondaCampana = 0;
  int get rondaCampana => _rondaCampana;

  /// El código de la campaña del duelo en curso (null: es PVP).
  String? get campanaDuelo => _campanaDuelo;
  bool _campanaAnotada = false;

  /// La partida que se está grabando, por si resulta ser el nuevo récord.
  Grabacion grabacion = Grabacion();
  final publicacion = ValueNotifier(Publicacion.nada);
  Fantasma? _porPublicar;
  String? _avisoRecord;

  /// Carga del escudo para el botón táctil (negativo = está activo).
  final escudo = ValueNotifier<double>(1);

  /// Estado del superpoder para su botón (ver [Mundo.cargaSuper]).
  final superCarga = ValueNotifier<double>(1);

  /// El botón de la bolsa (mundo 13): 0 nada, 1 hay una para cargar, 2 lleva una para lanzar.
  final bolsa = ValueNotifier<int>(0);
  final foco = FocusNode();
  int _cobrados = 0, _mangosCobrados = 0;
  bool _premiado = false;
  bool jugando = false, _fin = false;

  /// Estrellas ganadas al completar el nivel, y si fueron un récord nuevo.
  int estrellas = 0;
  bool recordNuevo = false;

  @override
  Future<void> onLoad() async {
    await progreso.cargar();
    sonido.ponerMusica(progreso.musica);
    unawaited(sonido.cargar());
    // El menú ya muestra al personaje: se vuelve a pintar cuando lleguen los cascos.
    unawaited(cargarCascos());
    // Aventura en la selva mientras se escoge qué hacer.
    sonido.musica(musicaMenu);
    overlays.add('menu');
    // La primera vez: crear el personaje (chamo o chama, y su nombre).
    if (!progreso.conPerfil) overlays.add('perfil');
    // Antes que nada, de qué trata el juego (salvo que pidiera no verlo más).
    if (!progreso.sinIntro) verIntro();
  }

  void empezar([Nivel? n]) {
    _dejarDuelo();
    nivel = n ?? nivel;
    _crearMundo();
    _buscarRecord();
    _arrancar();
  }

  /// Contra otro jugador en línea: la misma misión para los dos, sin récord ni fantasma.
  /// [campana]: el código, si el duelo es una ronda ([ronda]) de una campaña; ahí empieza con
  /// las [vidas] con que terminó la ronda anterior.
  void empezarDuelo(Nivel n, {required String sala, required Jugador yo, required Jugador rival, String? campana, int ronda = 0, int? vidas}) {
    _dejarDuelo();
    _campanaDuelo = campana;
    _rondaCampana = ronda;
    _campanaAnotada = false;
    nivel = n;
    _crearMundo();
    mundo.enLinea = true;
    if (campana != null && vidas != null) mundo.vidas = vidas.clamp(1, maxVidas);
    final d = duelo = Duelo(partida: red.partida(sala, rival.uid), yo: yo, rival: rival, hora: () => red.hora);
    _salio = false;
    salida.value = 'Cargando la misión…';
    _xpDueloCobrada = false;
    d.addListener(_avisosDuelo);
    // Desde el primer cuadro: el invitado ya no mueve a los enemigos por su cuenta.
    d.cuadro(mundo, 0);
    grabacion = Grabacion();
    pintor
      ..ponerFantasma(null)
      ..ponerRival(d);
    publicacion.value = Publicacion.nada;
    _porPublicar = null;
    _avisoRecord = '¡Duelo contra ${rival.nombre}! Gana quien sume más XP';
    _arrancar();
  }

  /// La salida del duelo: lo que se lee en grande mientras se espera al rival y la cuenta
  /// (null: ya se juega). Nadie se mueve hasta que los dos terminaron de cargar.
  final salida = ValueNotifier<String?>(null);
  bool _salio = true;

  /// true: todavía no arranca.
  bool _esperarSalida(Duelo d, double dt) {
    if (_salio) return false;
    if (pintor.listo) d.preparado();
    final f = d.falta;
    if (f == null || f > 0) {
      salida.value = !pintor.listo ? 'Cargando la misión…' : f == null ? 'Esperando a ${d.rival.nombre}…' : '${f.ceil()}';
      d.cuadro(mundo, dt);
      return true;
    }
    _salio = true;
    salida.value = null;
    // Lo que tocó mientras esperaba no cuenta.
    mundo.entrada
      ..saltoPulsado = false
      ..escudo = false
      ..superpoder = false;
    return false;
  }

  EstadoRival _rivalAntes = EstadoRival.jugando;
  void _avisosDuelo() {
    final d = duelo;
    if (d == null) return;
    if (_fin && d.decidido) _cobrarDuelo();
    if (d.estadoRival == _rivalAntes) return;
    _rivalAntes = d.estadoRival;
    if (!jugando || mundo.gano || mundo.perdio) return;
    mundo
      ..aviso = switch (d.estadoRival) {
        EstadoRival.seFue => '${d.rival.nombre} salió del duelo',
        EstadoRival.perdio => enCampana ? '${d.rival.nombre} se quedó sin vidas: ¡ganaste la campaña!' : '${d.rival.nombre} se quedó sin vidas',
        EstadoRival.gano => '${d.rival.nombre} terminó la misión',
        EstadoRival.jugando => '',
      }
      ..avisoT = 3;
  }

  /// La XP del duelo se suma una sola vez, al terminar la partida (no al abandonarla).
  void _cobrarDuelo() {
    final d = duelo;
    if (d == null || _xpDueloCobrada) return;
    _xpDueloCobrada = true;
    progreso.sumarXp(d.misPuntos);
    _anotarCampana();
  }

  /// En la campaña: los puntos de esta misión, una sola vez (al terminar o al salir).
  void _anotarCampana() {
    final d = duelo, c = _campanaDuelo;
    if (d == null || c == null || _campanaAnotada) return;
    _campanaAnotada = true;
    // Las vidas pasan a la próxima ronda: si se quedó sin ninguna, pierde la campaña.
    final vidas = mundo.perdio ? 0 : mundo.vidas;
    unawaited(red.anotarCampana(c, d.yo.uid, _rondaCampana, nivel.numero, d.misPuntos, vidas).catchError((Object e) => debugPrint('Campaña: $e')));
  }

  void _dejarDuelo() {
    final d = duelo;
    if (d == null) return;
    if (_fin) _cobrarDuelo();
    _anotarCampana();
    _campanaDuelo = null;
    d.removeListener(_avisosDuelo);
    unawaited(d.cerrar());
    duelo = null;
    _rivalAntes = EstadoRival.jugando;
    _salio = true;
    salida.value = null;
    pintor.ponerRival(null);
  }

  void _crearMundo() {
    mundo = Mundo(
      mejoras: {...progreso.compras},
      nivel: nivel,
      poder: poderDe(progreso.puesto[Ranura.poder]),
      mangosPrevios: progreso.mangos,
      mascota: progreso.mascota.isEmpty ? null : progreso.mascota,
      superpoder: progreso.superpoder.isEmpty ? null : progreso.superpoder,
    );
    pintor.atuendo = vestir(progreso.puesto, nina: progreso.nina);
    unawaited(pintor.prepararNivel(nivel));
  }

  void _arrancar() {
    _cobrados = _mangosCobrados = 0;
    _premiado = false;
    _fin = false;
    jugando = true;
    foco.requestFocus();
    sonido.callarEfectos();
    sonido.musica(nivel.musica);
    overlays
      ..clear()
      ..add('controles');
  }

  /// Pide el récord de la misión sin detener nada: el fantasma aparece cuando llega.
  void _buscarRecord() {
    grabacion = Grabacion();
    pintor.ponerFantasma(null);
    publicacion.value = Publicacion.nada;
    _porPublicar = null;
    _avisoRecord = null;
    final partida = mundo;
    unawaited(
      nube.leerRecord(nivel.numero).then((f) {
        if (f == null || !identical(partida, mundo)) return;
        pintor.ponerFantasma(f);
        _avisoRecord = 'Récord de ${f.nombre}: ${'★' * f.estrellas} en ${reloj(f.tiempo)}';
      }),
    );
  }

  /// Al ganar: si supera al récord, se publica (o se ofrece entrar con Google).
  void _revisarRecord() {
    if (!nube.lista || !grabacion.completa || !progreso.conPerfil) return;
    if (!superaRecord(estrellas, mundo.tiempo, pintor.fantasma)) return;
    _porPublicar = Fantasma(
      nombre: progreso.nombre,
      sexo: progreso.sexo,
      puesto: [...progreso.puesto.values],
      estrellas: estrellas,
      tiempo: mundo.tiempo,
      datos: grabacion.comprimir(),
    );
    unawaited(publicar());
  }

  Future<void> publicar() async {
    final f = _porPublicar, mision = nivel.numero;
    if (f == null) return;
    if (!nube.conSesion) {
      publicacion.value = Publicacion.sinSesion;
      return;
    }
    publicacion.value = Publicacion.subiendo;
    Publicacion fin;
    try {
      fin = await nube.publicarRecord(mision, f) ? Publicacion.publicado : Publicacion.nada;
    } catch (e) {
      debugPrint('Récord: $e');
      fin = Publicacion.fallo;
    }
    // Ya empezó otra partida: este resultado no es de ella.
    if (identical(f, _porPublicar)) publicacion.value = fin;
  }

  void alternarMusica() {
    sonido.alternarMusica();
    progreso.guardarMusica(!sonido.sinMusica);
    if (jugando) foco.requestFocus();
  }

  /// Pantallas que se abren encima de otra: 'mundos' y 'tienda'.
  void abrir(String pantalla) => overlays.add(pantalla);

  /// La introducción (de qué trata Venezuela Rescue), con su música: al abrir el juego, o
  /// desde "Cómo jugar".
  void verIntro() {
    sonido.musica(musicaConciencia);
    overlays.add('conciencia');
  }

  /// Fin de la introducción (saltada o terminada): al menú, con su música. Con [noMostrar]
  /// ya no sale al abrir el juego.
  void cerrarIntro({bool noMostrar = false}) {
    if (noMostrar && !progreso.sinIntro) progreso.guardarSinIntro(true);
    sonido.musica(musicaMenu);
    cerrar('conciencia');
  }

  void cerrar(String pantalla) {
    overlays.remove(pantalla);
    foco.requestFocus();
  }

  bool get _enMenus => ['menu', 'conciencia', 'mundos', 'tienda', 'perfil', 'salas'].any(overlays.isActive);

  /// El duelo en curso es una misión de la campaña.
  bool get enCampana => _campanaDuelo != null;

  void irAlMenu() {
    _dejarDuelo();
    jugando = false;
    sonido.callarEfectos();
    sonido.musica(musicaMenu);
    overlays
      ..clear()
      ..add('menu');
  }

  /// Desde la pausa: la misma misión otra vez, desde el principio (no en línea).
  void reiniciar() {
    if (duelo != null) return;
    sonido.pausa(false);
    empezar();
  }

  void pausar() {
    if (!jugando && !overlays.isActive('pausa')) return;
    jugando = !jugando;
    jugando ? overlays.remove('pausa') : overlays.add('pausa');
    if (jugando) foco.requestFocus();
    sonido.pausa(!jugando);
  }

  @override
  void update(double dt) {
    super.update(dt);
    // También en los menús: si la música se calló sola, vuelve.
    sonido.vigilar();
    final d = duelo;
    // También en pausa: el rival no tiene por qué esperar.
    if (d != null && (jugando || overlays.isActive('pausa')) && _esperarSalida(d, dt)) return;
    if (!jugando || !pintor.listo) return;
    // El jugador y la cámara se mueven: el ángulo se recalcula en cada cuadro.
    if (_ratonIzq) mundo.entrada.angulo = pintor.anguloHacia(_puntero, Size(size.x, size.y), mundo);
    _cuidar(() => mundo.actualizar(dt));
    if (d != null) {
      _cuidar(() => d.cuadro(mundo, dt));
    } else if (!mundo.gano) {
      grabacion.tomar(mundo);
    }
    // Se anuncia cuando no esté tapando otro aviso.
    if (_avisoRecord != null && mundo.avisoT <= 0) {
      mundo
        ..aviso = _avisoRecord!
        ..avisoT = 3.5;
      _avisoRecord = null;
    }
    if (mundo.bombillos > _cobrados) {
      progreso.sumar(mundo.bombillos - _cobrados);
      _cobrados = mundo.bombillos;
    }
    if (mundo.cuentaMangos > _mangosCobrados) {
      progreso.sumarMangos(mundo.cuentaMangos - _mangosCobrados);
      _mangosCobrados = mundo.cuentaMangos;
    }
    if (mundo.gano && !_premiado && d != null) {
      // En el duelo no cuentan el récord ni las estrellas: solo la XP del duelo.
      _premiado = true;
      estrellas = 0;
      recordNuevo = false;
      d.terminar(gano: true);
    } else if (mundo.gano && !_premiado) {
      // Apenas gana queda guardado, aunque salga antes de ver el resumen.
      _premiado = true;
      progreso.superar(nivel.numero, mundo.xp);
      estrellas = mundo.estrellas;
      recordNuevo = progreso.registrar(nivel.numero, estrellas, mundo.tiempo);
      grabacion.tomar(mundo);
      _revisarRecord();
    }
    escudo.value = mundo.escudo ? -mundo.cargaEscudo : mundo.cargaEscudo;
    if (mundo.superpoder != null) superCarga.value = mundo.cargaSuper;
    if (mundo.basurero) bolsa.value = mundo.accionBolsa;
    mundo.sonidos
      ..forEach(sonido.efecto)
      ..clear();
    final pista = mundo.pista;
    sonido
      ..musica(pista)
      ..fuerza(pista == 'bulla' ? mundo.bulla : 1);
    // En la huida se espera a que el cóndor se pierda entre las nubes.
    if (!_fin && (mundo.perdio || (mundo.gano && mundo.ganoT > (mundo.huida != null ? 6 : 4)))) {
      _fin = true;
      sonido.callarEfectos();
      sonido.musica(null);
      jugando = false;
      if (d != null) {
        d.terminar(gano: mundo.gano);
        if (d.decidido) _cobrarDuelo();
      }
      overlays
        ..clear()
        ..add(d != null ? 'finDuelo' : 'fin');
    }
    _dt = dt;
  }

  double _dt = 0;

  /// Un error en un cuadro no puede dejar el juego congelado: si sale de [update], el reloj del
  /// juego no vuelve a correr y la pantalla queda pegada. Se anota (una vez) y se sigue.
  void _cuidar(void Function() f) {
    try {
      f();
    } catch (e, pila) {
      if ('$e' == _ultimoError) return;
      _ultimoError = '$e';
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: pila, library: 'Venezuela Rescue'));
    }
  }

  String? _ultimoError;

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (_enMenus) return; // Los menús tapan todo.
    pintor.pintar(canvas, Size(size.x, size.y), mundo, jugando ? _dt : 1 / 60);
    if (medir) _medidor(canvas);
  }

  // Medidor: se reinicia cada segundo.
  final _relojMedidor = Stopwatch()..start();
  int _cuadrosMedidor = 0, _creadosAntes = 0;
  double _peor = 0, _ultimoMs = 0;
  String _textoMedidor = '';

  void _medidor(Canvas c) {
    _cuadrosMedidor++;
    final ms = _relojMedidor.elapsedMicroseconds / 1000;
    _peor = max(_peor, ms - _ultimoMs);
    _ultimoMs = ms;
    if (ms >= 1000) {
      _textoMedidor = '${(_cuadrosMedidor * 1000 / ms).toStringAsFixed(0)} fps · peor ${_peor.toStringAsFixed(0)} ms · '
          'sprites ${pintor.sprites} (${(pintor.memoriaSprites / (1 << 20)).toStringAsFixed(0)} MB, +${pintor.creados - _creadosAntes}) · '
          'lugares ${(pintor.memoria / (1 << 20)).toStringAsFixed(0)} MB · part ${mundo.particulas.length}';
      _creadosAntes = pintor.creados;
      _cuadrosMedidor = 0;
      _peor = _ultimoMs = 0;
      _relojMedidor.reset();
    }
    final tp = TextPainter(
      text: TextSpan(text: _textoMedidor, style: const TextStyle(color: Color(0xff7dff7d), fontSize: 13, backgroundColor: Color(0xaa000000))),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(8, size.y - 22));
    tp.dispose();
  }

  // Ratón (computadora): izquierdo dispara hacia el puntero, derecho es el escudo.
  bool _ratonIzq = false, _ratonDer = false;
  void raton(PointerEvent ev) {
    if (ev.kind != PointerDeviceKind.mouse) return;
    final antesIzq = _ratonIzq;
    _ratonIzq = ev.down && ev.buttons & kPrimaryMouseButton != 0;
    _ratonDer = ev.down && ev.buttons & kSecondaryMouseButton != 0;
    final e = mundo.entrada..escudo = _ratonDer;
    if (_ratonIzq || antesIzq) e.luz = _ratonIzq;
    _puntero = ev.localPosition;
    if (!_ratonIzq) e.angulo = null;
  }

  Offset _puntero = Offset.zero;

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    bool k(List<LogicalKeyboardKey> l) => l.any(keysPressed.contains);
    final abajo = event is KeyDownEvent;
    if (overlays.isActive('conciencia')) {
      if (abajo && event.logicalKey == LogicalKeyboardKey.escape) cerrarIntro();
      return KeyEventResult.ignored;
    }
    for (final p in ['perfil', 'tienda', 'mundos', 'salas']) {
      if (!overlays.isActive(p)) continue;
      if (abajo && event.logicalKey == LogicalKeyboardKey.escape && (p != 'perfil' || progreso.conPerfil)) cerrar(p);
      return KeyEventResult.ignored; // Estas pantallas usan el teclado normal.
    }
    if (abajo && event.logicalKey == LogicalKeyboardKey.escape) pausar();
    if (abajo && event.logicalKey == LogicalKeyboardKey.enter && overlays.isActive('menu')) abrir('mundos');
    if (abajo && event.logicalKey == LogicalKeyboardKey.enter && overlays.isActive('fin')) empezar();
    if (abajo && event.logicalKey == LogicalKeyboardKey.keyM) alternarMusica();
    // V: el superpoder.
    if (abajo && event.logicalKey == LogicalKeyboardKey.keyV) mundo.entrada.superpoder = true;
    // E: cargar o lanzar la bolsa (mundo 13).
    if (abajo && event.logicalKey == LogicalKeyboardKey.keyE) mundo.entrada.agarra = true;
    mundo.entrada
      ..izq = k([LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.keyA])
      ..der = k([LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.keyD])
      ..arriba = k([LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.keyW])
      ..abajo = k([LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.keyS])
      ..salto = k([LogicalKeyboardKey.space, LogicalKeyboardKey.keyZ])
      ..escudo = k([LogicalKeyboardKey.keyC, LogicalKeyboardKey.shiftLeft, LogicalKeyboardKey.shiftRight]) || _ratonDer
      ..luz = _ratonIzq || k([LogicalKeyboardKey.keyX, LogicalKeyboardKey.keyJ, LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.controlRight]);
    return KeyEventResult.handled;
  }
}

class Aplicacion extends StatefulWidget {
  const Aplicacion({super.key});
  @override
  State<Aplicacion> createState() => _AplicacionState();
}

class _AplicacionState extends State<Aplicacion> {
  final juego = JuegoIguanas();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Venezuela Rescue',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(),
    home: Scaffold(
      backgroundColor: Colors.black,
      body: Listener(
        onPointerDown: juego.raton,
        onPointerMove: juego.raton,
        onPointerUp: juego.raton,
        onPointerCancel: juego.raton,
        child: GameWidget<JuegoIguanas>(
          game: juego,
          focusNode: juego.foco,
          loadingBuilder: (_) => const Center(child: Text('Dibujando la ciudad…', style: TextStyle(fontSize: 24))),
          overlayBuilderMap: {
            'menu': (_, j) => PantallaMenu(j),
            'conciencia': (_, j) => PantallaConciencia(j),
            'mundos': (_, j) => PantallaMundos(j),
            'salas': (_, j) => PantallaSalas(j),
            'finDuelo': (_, j) => _FinDuelo(j),
            'tienda': (_, j) => PantallaTienda(j),
            'perfil': (_, j) => PantallaPerfil(j),
            'controles': (_, j) => _Controles(j),
            'pausa': (_, j) => StatefulBuilder(
              builder: (_, pinta) => _Cartel(
                titulo: 'Pausa',
                texto: j.mundo.persecucion != null ? ayudaPersecucion : j.mundo.carrera != null ? ayudaCarrera : j.mundo.vuelo ? ayudaVuelo : j.mundo.lago ? ayudaLago : j.mundo.buceo ? ayudaMar : j.mundo.inundado ? '$ayuda\n$ayudaInundacion' : j.mundo.basurero ? ayudaBasurero : ayuda,
                boton: 'Seguir',
                accion: j.pausar,
                extra: Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    // En línea no se puede reiniciar: el rival sigue jugando.
                    if (j.duelo == null) TextButton.icon(onPressed: j.reiniciar, icon: const Icon(Icons.restart_alt), label: const Text('Reiniciar misión')),
                    TextButton.icon(onPressed: j.irAlMenu, icon: const Icon(Icons.home), label: const Text('Salir al menú')),
                    TextButton.icon(
                      onPressed: () => pinta(j.alternarMusica),
                      icon: Icon(j.sonido.sinMusica ? Icons.music_off : Icons.music_note),
                      label: Text(j.sonido.sinMusica ? 'Activar música' : 'Quitar música'),
                    ),
                    TextButton.icon(
                      onPressed: () => pinta(j.sonido.alternar),
                      icon: Icon(j.sonido.silencio ? Icons.volume_off : Icons.volume_up),
                      label: Text(j.sonido.silencio ? 'Activar todo el sonido' : 'Silenciar todo'),
                    ),
                  ],
                ),
              ),
            ),
            'fin': (_, j) => _Fin(j),
          },
        ),
      ),
    ),
  );
}

bool get _esMovil => defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

String get ayuda => _esMovil
    ? 'Palanca izquierda: caminar, apuntar arriba y agacharse.\n'
          'Poder: tócalo para lanzarlo, o arrástralo hacia donde quieras apuntar.\n'
          'Escudo: un toque te cubre por completo 3 segundos; luego espera 7.\n'
          '$mangosPorVida mangos = 1 vida (hasta $maxVidas). También son tu dinero para la tienda.'
    : 'Caminar: ← →     Agacharse: ↓     Saltar: espacio     Poder: X     Escudo: C (cubre 3 s)\n'
          'Apuntar: mantén ↑ (o ↑ con → en diagonal; ↓ en el aire). Con el ratón: clic dispara al puntero.\n'
          'Pausa: Esc     Música: M     $mangosPorVida mangos = 1 vida (hasta $maxVidas) y sirven para comprar en la tienda';

/// Cómo se juega el Mundo 5, que es todo en avioneta.
String get ayudaVuelo => _esMovil
    ? 'Palanca izquierda: subir, bajar, acelerar o frenar la avioneta.\n'
          'Gota: suelta el agua (solo cae si hay un incendio debajo: mira el aro verde).\n'
          'Poder: dispara la avioneta.   Escudo: un toque te cubre 3 segundos.\n'
          'Esquiva las rocas, las nubes de tormenta y los árboles secos. Las guacamayas son amigas.'
    : 'Subir y bajar: ↑ ↓     Acelerar y frenar: → ←     Soltar agua: espacio     Disparar: X     Escudo: C\n'
          'El agua solo cae si tienes un incendio debajo (aro verde). Tres descargas lo apagan.\n'
          'Esquiva rocas, nubes de tormenta y árboles secos. Las guacamayas son amigas: no las ataques.';

/// En la inundación el agua no ahoga.
const ayudaInundacion = 'El agua no te hace daño: con poca caminas por la calle y con mucha nadas y disparas dentro de ella. '
    'En la superficie, salta para salir. Solo pierdes si la ciudad se inunda por completo.';

/// Cómo se juega el Mundo 7, en moto de agua por el lago.
String get ayudaLago => _esMovil
    ? 'La moto avanza sola. Palanca: → turbo, ← frenar o retroceder, ↑ apuntar arriba.\n'
          'Flecha: saltar. Las rampas te hacen volar sobre las murallas.   Poder: dispara.   Escudo: un toque te cubre 3 segundos.\n'
          'Pasa por encima de cada mancha de petróleo: la moto la absorbe. Debajo de casas, plataformas y del arco no saltes. '
          'En el Catatumbo apártate del aro brillante: ahí cae el rayo.'
    : 'Turbo: →     Frenar o retroceder: ←     Saltar: espacio     Disparar: X     Escudo: C\n'
          'Pasa por encima de cada mancha de petróleo: la moto la absorbe. Usa las rampas para saltar las murallas.\n'
          'Debajo de casas, plataformas y del arco no saltes. En el Catatumbo apártate del aro brillante: ahí cae el rayo.';

/// Cómo se juega el Mundo 9, manejando el Malibú por Carúpano.
String get ayudaCarrera => _esMovil
    ? 'Palanca: ← → mueve el carro, ↑ turbo, ↓ frenar.   Botón del cohete: turbo. Botón del camión: asfaltar.\n'
          'Al pasar al lado del camión de asfalto, entre las rayas de cada zona, toca el botón del camión: la calle se asfalta sola, sin detenerte.\n'
          'Poder: dispara al animal marcado con la mira roja (zamuros y monos).   Escudo: un toque te cubre 3 segundos.\n'
          'Un deportivo te reta: ¡adelántalo con el turbo! Esquiva huecos, autobuses, carros de frente y las 15 rocas del derrumbe.'
    : 'Mover el carro: ← →     Turbo: ↑     Frenar: ↓     Asfaltar: espacio     Poder: X     Escudo: C\n'
          'Al pasar al lado del camión de asfalto, entre las rayas de cada zona, pulsa espacio: la calle se asfalta sola, sin detenerte.\n'
          'El poder va al animal de la mira roja. Un deportivo te reta: ¡adelántalo! Esquiva huecos, autobuses, carros de frente y las 15 rocas.';

/// Cómo se juega el Mundo 14, persiguiendo a las ratas en la patrulla.
String get ayudaPersecucion => _esMovil
    ? 'La patrulla avanza sola. Palanca: ← → la mueve, ↑ turbo, ↓ frenar.   Botón del cohete: turbo.\n'
          'Para cruzar en una esquina, pégate a ese lado con la palanca al llegar. La flecha verde dice por dónde van las ratas.\n'
          'Botón de la vuelta en U: media vuelta.   Poder: frena a la rata de la mira roja.   Escudo: un toque te cubre 3 segundos.\n'
          'Choca tres veces a cada rata. El radar muestra dónde anda cada una.'
    : 'Mover la patrulla: ← →     Turbo: ↑     Frenar: ↓     Media vuelta: espacio     Poder: X     Escudo: C\n'
          'Para cruzar en una esquina, mantén ← o → al llegar. La flecha verde dice por dónde van las ratas.\n'
          'El poder frena a la rata de la mira roja. Choca tres veces a cada una; el radar muestra dónde andan.';

String get ayudaMar => _esMovil
    ? 'Palanca izquierda: nadar hacia cualquier lado.   Flecha: una brazada fuerte hacia arriba.\n'
          'Poder: dispara.   Escudo: un toque te cubre 3 segundos.\n'
          'Quédate junto a cada pez atrapado para liberarlo. Cuidado con las sardinas que embisten y con las medusas: dan corrientazo.'
    : 'Nadar: ← → ↑ ↓     Brazada hacia arriba: espacio     Disparar: X     Escudo: C\n'
          'Quédate junto a cada pez atrapado para liberarlo.\n'
          'Cuidado con las sardinas que embisten y con las medusas: dan corrientazo.';

/// Cómo se juega el Mundo 13, botando la basura en el camión del aseo.
String get ayudaBasurero => _esMovil
    ? 'Botón de la bolsa: junto a una bolsa la carga; tócalo otra vez para lanzarla a la tolva del camión.\n'
          'Puntos verdes: cae adentro. Palanca arriba: tiro alto. Abajo: tiro corto. Si cae afuera, cárgala y lánzala otra vez.\n'
          'Puedes caminar con la bolsa para alcanzar el camión, saltarle por encima o montarte en su techo.\n'
          'Poder: dispara.   Escudo: un toque te cubre 3 segundos.'
    : 'Cargar y lanzar la bolsa: E     Caminar: ← →     Saltar: espacio     Poder: X     Escudo: C     Pausa: Esc\n'
          'Puntos verdes: cae en la tolva. Con ↑ el tiro es alto; con ↓, corto. Si cae afuera, cárgala y lánzala otra vez.\n'
          'Puedes caminar con la bolsa para alcanzar el camión, saltarle por encima o montarte en su techo.';

class _Fin extends StatelessWidget {
  const _Fin(this.j);
  final JuegoIguanas j;
  @override
  Widget build(BuildContext context) {
    final m = j.mundo, n = m.nivel;
    final sigue = m.gano ? niveles.where((o) => o.numero == n.numero + 1).firstOrNull : null;
    return _Cartel(
      arriba: m.gano
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Estrellas(j.estrellas, tam: 56, nota: j.recordNuevo ? '¡Nuevo récord!' : null),
                _RecordMision(j),
              ],
            )
          : null,
      titulo: m.gano
          ? n.exito
          : m.inundada
          ? '¡Se inundó la ciudad!'
          : 'Se acabaron las vidas',
      texto:
          '${m.gano ? 'Tiempo: ${reloj(m.tiempo)}   ·   ' : ''}Mangos: ${m.cuentaMangos}   ·   '
          '${n.objetivos}: ${m.reparados} de ${m.postes.length}\n'
          '${!m.gano ? '' : m.persecucion == null ? 'Mangos del nivel: ${m.cuentaMangos} de ${m.mangosNivel}\n' : m.cuentaMangos < m.mangosNivel ? 'Para las 3 estrellas te faltaron ${m.mangosNivel - m.cuentaMangos} mangos (la meta es ${m.mangosNivel})\n' : '¡Meta de ${m.mangosNivel} mangos cumplida!\n'}'
          '${m.gano && !m.ganaXp ? 'Ganaste 0 XP: cumple al menos $minObjetivos objetivos para ganar XP\n' : ''}'
          '${m.ganaXp ? 'Ganaste ${m.xp} XP: misión $xpMundo + objetivos ${m.xpObjetivos} + tiempo ${m.xpTiempo}\n' : ''}'
          'Ganaste ${m.bombillos} ${m.bombillos == 1 ? 'crédito' : 'créditos'} 🪙',
      boton: sigue != null ? 'Ir a la Misión ${sigue.numero}' : 'Jugar otra vez',
      accion: sigue != null ? () => j.empezar(sigue) : j.empezar,
      extra: Wrap(
        alignment: WrapAlignment.center,
        children: [
          TextButton.icon(onPressed: () => j.abrir('tienda'), icon: const Icon(Icons.storefront), label: const Text('Tienda')),
          TextButton.icon(onPressed: j.irAlMenu, icon: const Icon(Icons.home), label: const Text('Menú principal')),
          if (m.gano)
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: '¡${n.reto} en ${reloj(m.tiempo)}! ¿Puedes hacerlo más rápido? ${n.ciudad != null ? '🚓🐀' : n.ruta != null ? '🚚🕳️' : n.vuelo ? '✈️🔥' : n.lago ? '🌊🦈' : n.margarita ? '🐠🧜‍♀️' : n.cueva ? '🦇' : n.sismo ? '🚲' : n.basurero ? '🚛🗑️' : '🦎'}⚡'));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reto copiado: pégalo en WhatsApp')));
              },
              child: const Text('Copiar reto para WhatsApp'),
            ),
        ],
      ),
    );
  }
}

/// El final del duelo: los puntos de los dos y quién ganó (o a quién se espera todavía).
class _FinDuelo extends StatelessWidget {
  const _FinDuelo(this.j);
  final JuegoIguanas j;

  @override
  Widget build(BuildContext context) {
    final d = j.duelo;
    if (d == null) return const SizedBox();
    return ListenableBuilder(
      listenable: d,
      builder: (_, _) {
        final yo = d.misPuntos, el = d.puntosRival, nombre = d.rival.nombre;
        // En la campaña, el que se queda sin vidas la pierde.
        final sinVidas = j.enCampana && (j.mundo.perdio || d.estadoRival == EstadoRival.perdio);
        final estado = switch (d.estadoRival) {
          EstadoRival.jugando => '$nombre sigue jugando…',
          EstadoRival.gano => '$nombre terminó la misión',
          EstadoRival.perdio => '$nombre se quedó sin vidas',
          EstadoRival.seFue => '$nombre salió del duelo',
        };
        return _Cartel(
          arriba: Text(
            j.mundo.gano ? '¡Misión cumplida!' : 'Te quedaste sin vidas',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xffa8ecff)),
          ),
          titulo: sinVidas
              ? (j.mundo.perdio ? 'Ganó $nombre la campaña' : '¡Ganaste la campaña!')
              : !d.decidido
              ? 'Esperando a $nombre'
              : yo > el
              ? '¡Ganaste el duelo!'
              : yo < el
              ? 'Ganó $nombre'
              : '¡Empate!',
          texto: j.enCampana
              ? 'Esta misión:   Tú $yo XP   ·   $nombre $el XP\n$estado'
              : 'Tú: $yo XP   ·   $nombre: $el XP\n$estado\n'
              '${j.nivel.objetivos.split(' ').first} $xpDueloObjetivo · enemigo $xpDueloEnemigo · mango $xpDueloMango · dorado $xpDueloDorado · jefe $xpDueloJefe\n'
              'Mangos: ${j.mundo.cuentaMangos}   ·   Ganaste ${j.mundo.bombillos} ${j.mundo.bombillos == 1 ? 'crédito' : 'créditos'} 🪙',
          medio: j.enCampana ? ResumenFinCampana(j, d) : null,
          boton: !j.enCampana
              ? 'Buscar otro rival'
              : sinVidas
              ? 'Ver la campaña'
              : 'Elegir la próxima misión',
          accion: () {
            j.irAlMenu();
            j.abrir('salas');
          },
          extra: TextButton.icon(onPressed: j.irAlMenu, icon: const Icon(Icons.home), label: const Text('Menú principal')),
        );
      },
    );
  }
}

/// Antes de arrancar el duelo: a quién se espera, y la cuenta 3, 2, 1 (la misma en los dos).
class _Salida extends StatelessWidget {
  const _Salida(this.texto);
  final ValueNotifier<String?> texto;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: texto,
    builder: (_, t, _) => t == null
        ? const SizedBox()
        : Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 10),
              decoration: BoxDecoration(color: const Color(0xb0081430), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xffffd23a), width: 2)),
              child: Text(t, style: TextStyle(fontSize: t.length < 3 ? 64 : 24, height: 1.1, fontWeight: FontWeight.w900, color: const Color(0xffffe08a))),
            ),
          ),
  );
}

/// En el duelo: cuántos puntos lleva cada uno.
class _Marcador extends StatelessWidget {
  const _Marcador(this.d);
  final Duelo d;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: d,
    builder: (_, _) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: const Color(0x99000000), borderRadius: BorderRadius.circular(14)),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: 'Tú ${d.misPuntos}', style: const TextStyle(color: Color(0xffffe08a))),
            const TextSpan(text: '  ·  '),
            TextSpan(text: '${d.rival.nombre} ${d.puntosRival}', style: const TextStyle(color: Color(0xffffb347))),
            if (d.estadoRival == EstadoRival.seFue) const TextSpan(text: ' (salió)'),
          ],
        ),
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
      ),
    ),
  );
}

/// En el resumen: si la partida superó el récord que ven todos los jugadores.
class _RecordMision extends StatelessWidget {
  const _RecordMision(this.j);
  final JuegoIguanas j;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: j.publicacion,
    builder: (context, estado, _) {
      Widget linea(String t) => Text(
        t,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xffa8ecff)),
      );
      return switch (estado) {
        Publicacion.nada => const SizedBox(),
        Publicacion.subiendo => linea('Publicando tu récord…'),
        Publicacion.publicado => linea('🏆 ¡Récord de la misión! Ahora todos compiten contra tu fantasma'),
        Publicacion.sinSesion => TextButton.icon(
          onPressed: () async {
            final error = await j.nube.entrar();
            if (error != null && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
            }
            await j.publicar();
          },
          icon: const Icon(Icons.emoji_events),
          label: const Text('Superaste el récord: entra con Google para publicarlo'),
        ),
        Publicacion.fallo => TextButton.icon(onPressed: j.publicar, icon: const Icon(Icons.refresh), label: const Text('No se pudo publicar tu récord. Reintentar')),
      };
    },
  );
}

class _Cartel extends StatelessWidget {
  const _Cartel({required this.titulo, required this.boton, required this.accion, this.texto, this.extra, this.arriba, this.medio});
  final String titulo, boton;

  /// [medio]: debajo del texto, antes de los botones.
  final Widget? arriba, medio;
  final String? texto;
  final VoidCallback accion;
  final Widget? extra;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0x77060a1c),
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ?arriba,
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.w900,
                color: const Color(0xffffe08a),
                shadows: const [
                  Shadow(color: Color(0xffff9020), blurRadius: 30),
                  Shadow(color: Colors.black, offset: Offset(3, 4)),
                ],
              ),
            ),
            if (texto != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  texto!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, height: 1.4, shadows: [Shadow(blurRadius: 8)]),
                ),
              ),
            ?medio,
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 14,
              children: [
                FilledButton(
                  onPressed: accion,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xffffc030),
                    foregroundColor: const Color(0xff2a1800),
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
                    textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                  child: Text(boton),
                ),
                ?extra,
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Controles táctiles: palanca a la izquierda, botones a la derecha.
class _Controles extends StatelessWidget {
  const _Controles(this.j);
  final JuegoIguanas j;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          if (_esMovil) ...[
            Positioned(left: 0, bottom: 0, top: 90, width: MediaQuery.sizeOf(context).width * .42, child: _Palanca(j)),
            // Algo despegada del borde: el pulgar descansa más arriba que la orilla de la pantalla.
            Positioned(right: 6, bottom: 14, child: _Cruz(j)),
          ],
          if (j.duelo != null) Positioned(top: 50, left: 0, right: 0, child: Center(child: _Marcador(j.duelo!))),
          if (j.duelo != null) Positioned.fill(child: IgnorePointer(child: _Salida(j.salida))),
          Align(
            alignment: Alignment.topCenter,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(onPressed: j.pausar, icon: const Icon(Icons.pause, size: 30)),
                StatefulBuilder(
                  builder: (_, pinta) => IconButton(
                    onPressed: () => pinta(j.alternarMusica),
                    icon: Icon(j.sonido.sinMusica ? Icons.music_off : Icons.music_note, size: 28),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Los botones de la derecha, en cruz como un control de videojuegos, todos del mismo tamaño:
/// arriba saltar (el turbo en el camión), abajo el poder, a la derecha el escudo y a la
/// izquierda el de asfaltar (la media vuelta en la patrulla, o la bolsa de basura en el mundo 13).
class _Cruz extends StatelessWidget {
  const _Cruz(this.j);
  final JuegoIguanas j;

  /// Radio de cada botón, y cuánto se separan del centro de la cruz.
  static const r = 37.0, dx = 76.0, dy = 50.0;
  static const celda = r * 2 + 8, alto = r * 2 + Boton3D.canto + 8;

  /// Margen de más que responde al dedo encima del botón de arriba (saltar): al apurarse se
  /// suele tocar un poco por encima del botón, y ese toque no se pierde.
  static const sobra = 30.0, sobraLado = 10.0;
  static const _margenArriba = EdgeInsets.fromLTRB(4 + sobraLado, 4 + sobra, 4 + sobraLado, 4);

  @override
  Widget build(BuildContext context) {
    final camion = j.mundo.alVolante, patrulla = j.mundo.persecucion != null, e = j.mundo.entrada, basura = j.mundo.basurero;
    // Con el botón de la bolsa, el superpoder se corre un puesto más a la izquierda.
    final corre = basura && j.mundo.superpoder != null ? dx : 0.0;
    Widget en(double x, double y, Widget b) => Positioned(left: corre + dx + x * dx, top: sobra + dy + y * dy, child: b);
    return SizedBox(
      width: corre + dx * 2 + celda,
      height: sobra + dy * 2 + alto,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // El de arriba ocupa también el margen de encima y un poco a los lados.
          Positioned(
            left: corre + dx - sobraLado,
            top: 0,
            child: camion
                ? _BotonMantener(const Icon(Icons.rocket_launch, size: r * 1.15), const Color(0xffff8a1a), (v) => e.turbo = v, margen: _margenArriba)
                : _BotonSalto(j.mundo.vuelo ? Icons.water_drop : Icons.arrow_upward, j, margen: _margenArriba),
          ),
          // El camión de asfalto: asfalta al pasar por la zona (no frena; fuera de la zona no hace nada).
          // En la patrulla, la media vuelta.
          if (camion) en(-1, 0, _BotonMantener(patrulla ? const Icon(Icons.u_turn_left, size: r * 1.25) : const IconoAsfaltar(tam: r * 1.5), const Color(0xff2fd16a), (v) => e.salto = v)),
          // El superpoder, si lleva uno (en el camión no hay).
          if (basura) en(-1, 0, BotonBolsa(j.bolsa, () => e.agarra = true, r: r)),
          if (!camion && j.mundo.superpoder != null) en(basura ? -2 : -1, 0, BotonSuper(j.superCarga, j.mundo.superpoder!, () => e.superpoder = true, r: r)),
          en(1, 0, BotonEscudo(j.escudo, () => e.escudo = true, r: r)),
          en(0, 1, _Rayo(j)),
        ],
      ),
    );
  }
}

/// Botón que actúa mientras se mantiene pulsado (el turbo y el de asfaltar del carro).
class _BotonMantener extends StatefulWidget {
  const _BotonMantener(this.dibujo, this.color, this.poner, {this.margen = const EdgeInsets.all(4)});
  final Widget dibujo;

  /// Lo que responde al dedo alrededor del botón.
  final EdgeInsets margen;
  final Color color;
  final void Function(bool) poner;
  @override
  State<_BotonMantener> createState() => _BotonMantenerState();
}

class _BotonMantenerState extends State<_BotonMantener> {
  int? _dedo;

  void _soltar(PointerEvent e) {
    if (e.pointer != _dedo) return;
    widget.poner(false);
    if (mounted) setState(() => _dedo = null);
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (e) {
      if (_dedo != null || !mounted) return;
      HapticFeedback.lightImpact();
      widget.poner(true);
      setState(() => _dedo = e.pointer);
    },
    onPointerUp: _soltar,
    onPointerCancel: _soltar,
    child: Padding(
      padding: widget.margen,
      child: Boton3D(r: _Cruz.r, color: widget.color, pulsado: _dedo != null, child: widget.dibujo),
    ),
  );
}

/// Botón de saltar (o soltar agua en la avioneta): verde, con volumen, se hunde al tocarlo.
/// Se puede tocar o deslizar hacia arriba: deslizarlo siempre da el salto más alto.
class _BotonSalto extends StatefulWidget {
  const _BotonSalto(this.icono, this.j, {this.margen = const EdgeInsets.all(4)});
  final IconData icono;

  /// Lo que responde al dedo alrededor del botón (el borde también cuenta).
  final EdgeInsets margen;
  final JuegoIguanas j;
  @override
  State<_BotonSalto> createState() => _BotonSaltoState();
}

class _BotonSaltoState extends State<_BotonSalto> {
  int? _dedo;
  Offset _ini = Offset.zero;
  double _sube = 0;

  void _soltar(PointerEvent e) {
    if (e.pointer != _dedo) return;
    widget.j.mundo.entrada.salto = false;
    if (mounted) {
      setState(() {
        _dedo = null;
        _sube = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (e) {
      if (_dedo != null || !mounted) return;
      HapticFeedback.lightImpact();
      widget.j.mundo.entrada
        ..saltoLargo = false
        ..salto = true;
      setState(() {
        _dedo = e.pointer;
        _ini = e.localPosition;
      });
    },
    onPointerMove: (e) {
      if (e.pointer != _dedo || !mounted) return;
      final dy = e.localPosition.dy - _ini.dy;
      // Deslizar hacia arriba: salto completo, y el botón sube con el dedo.
      if (dy < -14) widget.j.mundo.entrada.saltoLargo = true;
      setState(() => _sube = (-dy).clamp(0.0, 26.0));
    },
    onPointerUp: _soltar,
    onPointerCancel: _soltar,
    child: Padding(
      padding: widget.margen,
      child: Transform.translate(
        offset: Offset(0, -_sube),
        child: Boton3D(r: _Cruz.r, color: const Color(0xff2fd16a), pulsado: _dedo != null, child: Icon(widget.icono, size: _Cruz.r)),
      ),
    ),
  );
}

/// El botón de la bolsa de basura (mundo 13): apagado si no hay nada que hacer, amarillo si hay
/// una bolsa a mano y verde cuando la lleva y la puede lanzar.
class BotonBolsa extends StatelessWidget {
  const BotonBolsa(this.estado, this.alTocar, {super.key, this.r = 36});
  final ValueListenable<int> estado;
  final VoidCallback alTocar;
  final double r;

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (_) {
      HapticFeedback.lightImpact();
      alTocar();
    },
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: ValueListenableBuilder(
        valueListenable: estado,
        builder: (_, v, _) => Boton3D(
          r: r,
          color: const [Color(0xff8a94a8), Color(0xffffb81f), Color(0xff3ad45a)][v],
          child: CustomPaint(size: Size.square(r * 1.3), painter: PintaBolsa(lanza: v == 2)),
        ),
      ),
    ),
  );
}

/// La bolsa del botón, con una flecha hacia arriba cuando toca lanzarla.
class PintaBolsa extends CustomPainter {
  const PintaBolsa({this.lanza = false});
  final bool lanza;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 72)
      ..translate(lanza ? 28 : 36, lanza ? 68 : 64);
    if (!lanza) canvas.scale(1.08);
    dibujarBolsa(Pincel(canvas, 1), 0);
    canvas.restore();
    if (!lanza) return;
    final u = size.width / 72;
    canvas.drawPath(
      Path()..addPolygon([for (final (x, y) in const [(58.0, 2.0), (72.0, 20.0), (63.0, 20.0), (63.0, 42.0), (53.0, 42.0), (53.0, 20.0), (44.0, 20.0)]) Offset(x * u, y * u)], true),
      Paint()..color = const Color(0xffffffff),
    );
  }

  @override
  bool shouldRepaint(PintaBolsa o) => o.lanza != lanza;
}

/// Un toque activa el escudo; el aro muestra cuánto falta para volver a usarlo.
class BotonEscudo extends StatelessWidget {
  const BotonEscudo(this.carga, this.alTocar, {super.key, this.r = 36});
  final double r;

  /// 1 = listo; de 0 a 1 = recargando; negativo = cubriendo.
  final ValueListenable<double> carga;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (_) {
      HapticFeedback.lightImpact();
      alTocar();
    },
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: ValueListenableBuilder(
        valueListenable: carga,
        builder: (_, v, _) => Stack(
          alignment: Alignment.topCenter,
          children: [
            Boton3D(
              r: r,
              // Brilla mientras cubre; gris mientras se recarga.
              color: v < 0 ? const Color(0xff6fe0ff) : const Color(0xff2a8cff),
              apagado: v >= 0 && v < 1,
              pulsado: v < 0,
              child: Icon(Icons.shield, size: r),
            ),
            if (v < 1)
              // Un margen negativo aquí rompía la pantalla (recuadro rojo y luego todo en rojo).
              Transform.translate(
                offset: Offset(0, (v < 0 ? Boton3D.canto - 2 : 0) - 3),
                child: SizedBox(
                  width: r * 2 + 6,
                  height: r * 2 + 6,
                  child: CircularProgressIndicator(value: v.abs(), strokeWidth: 6, color: v < 0 ? Colors.white : const Color(0xff7fd8ff)),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Botón del superpoder: con su ícono y color. Se usa una vez por partida: después queda gris.
/// Mientras dura el efecto brilla y el aro muestra lo que le queda.
class BotonSuper extends StatelessWidget {
  const BotonSuper(this.carga, this.sp, this.alTocar, {super.key, this.r = 36});
  final double r;

  /// 1 = listo; 0 = ya se usó; de 0 a 1 = no se puede aquí; negativo = activo.
  final ValueListenable<double> carga;
  final Superpoder sp;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (_) {
      HapticFeedback.lightImpact();
      alTocar();
    },
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: ValueListenableBuilder(
        valueListenable: carga,
        builder: (_, v, _) => Stack(
          alignment: Alignment.topCenter,
          children: [
            Boton3D(
              r: r,
              color: Color(sp.color),
              apagado: v >= 0 && v < 1,
              pulsado: v < 0,
              child: Icon(iconoSuper(sp.id), size: r, color: v == 0 ? Colors.white38 : null),
            ),
            // No se puede usar aquí (por ejemplo, la tormenta contra un jefe): un candado.
            if (v > 0 && v < 1)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle),
                  child: Icon(Icons.lock, size: r * .45, color: Colors.white),
                ),
              ),
            if (v < 0)
              Transform.translate(
                offset: const Offset(0, Boton3D.canto - 5),
                child: SizedBox(
                  width: r * 2 + 6,
                  height: r * 2 + 6,
                  child: CircularProgressIndicator(value: -v, strokeWidth: 6, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Ícono de cada superpoder.
IconData iconoSuper(String id) => switch (id) {
  'invisible' => Icons.visibility_off,
  'tormenta' => Icons.thunderstorm,
  'iman' => Icons.auto_awesome,
  'regenera' => Icons.favorite,
  _ => Icons.keyboard_double_arrow_up,
};

/// Botón redondo con volumen: cara con brillo de caramelo, canto más oscuro debajo y sombra.
/// Al pulsarlo la cara baja hasta el canto, como un botón de verdad.
class Boton3D extends StatelessWidget {
  const Boton3D({super.key, required this.r, required this.color, required this.child, this.pulsado = false, this.apagado = false});
  final double r;
  final Color color;
  final Widget child;
  final bool pulsado, apagado;

  /// Alto del canto: lo que baja la cara al pulsarlo.
  static const canto = 7.0;

  static Color _mezcla(Color a, Color b, double f) => Color.lerp(a, b, f)!;

  @override
  Widget build(BuildContext context) {
    // Recargando: se ve gris y apagado, pero igual con volumen.
    final k = apagado ? _mezcla(color, const Color(0xff4a5468), .75) : color;
    final luz = _mezcla(k, Colors.white, .55), sombra = _mezcla(k, Colors.black, .45), borde = _mezcla(k, Colors.black, .62);
    final baja = pulsado ? canto - 2 : 0.0;
    return SizedBox(
      width: r * 2,
      height: r * 2 + canto,
      child: Stack(
        children: [
          // El canto (el cuerpo del botón) y su sombra en el suelo.
          Positioned(
            top: canto,
            child: Container(
              width: r * 2,
              height: r * 2,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: borde,
                boxShadow: [BoxShadow(color: const Color(0x88000000), blurRadius: pulsado ? 4 : 10, offset: Offset(0, pulsado ? 2 : 5))],
              ),
            ),
          ),
          // La cara.
          Positioned(
            top: baja,
            child: Container(
              width: r * 2,
              height: r * 2,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(center: const Alignment(-.3, -.45), radius: .95, colors: [luz, k, sombra], stops: const [0, .55, 1]),
                border: Border.all(color: _mezcla(luz, Colors.white, .5).withValues(alpha: .9), width: 2.5),
                boxShadow: [if (pulsado && !apagado) BoxShadow(color: k.withValues(alpha: .7), blurRadius: 18, spreadRadius: 2)],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Brillo de vidrio arriba.
                  Positioned(
                    top: r * .1,
                    child: Container(
                      width: r * 1.2,
                      height: r * .62,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.all(Radius.elliptical(r * .6, r * .31)),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.white.withValues(alpha: apagado ? .25 : .6), Colors.white.withValues(alpha: 0)],
                        ),
                      ),
                    ),
                  ),
                  IconTheme(
                    data: IconThemeData(
                      color: apagado ? Colors.white54 : Colors.white,
                      shadows: [Shadow(color: borde, offset: const Offset(0, 2.5), blurRadius: 2), const Shadow(color: Color(0x66000000), blurRadius: 6)],
                    ),
                    child: child,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Circulo extends StatelessWidget {
  const _Circulo({required this.r, required this.color});
  final double r;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: r * 2,
    height: r * 2,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color,
      border: Border.all(color: const Color(0x99ffffff), width: 2),
    ),
  );
}

/// Palanca flotante: aparece donde se pone el dedo y lo sigue si se aleja.
class _Palanca extends StatefulWidget {
  const _Palanca(this.j);
  final JuegoIguanas j;
  @override
  State<_Palanca> createState() => _PalancaState();
}

class _PalancaState extends State<_Palanca> with SingleTickerProviderStateMixin {
  static const _radio = 58.0;
  int? _dedo;
  Offset _base = Offset.zero, _d = Offset.zero;

  // Mientras el dedo está puesto, la dirección se vuelve a poner en cada cuadro: con el dedo
  // quieto no llegan movimientos, y si algo la borró entretanto (una tecla, como las de
  // volumen, o una partida nueva con su propia entrada) el héroe seguía parado.
  late final _cuadros = createTicker((_) => _aplicar());

  void _aplicar() {
    final d = _d / _radio, vuelo = widget.j.mundo.vuelo || widget.j.mundo.buceo || widget.j.mundo.nada;
    widget.j.mundo.entrada
      ..izq = d.dx < -.28
      ..der = d.dx > .28
      // En la avioneta subir y bajar se usa todo el tiempo: responde antes.
      ..arriba = d.dy < (vuelo ? -.3 : -.5)
      ..abajo = d.dy > (vuelo ? .3 : .55);
  }

  // Los controles se quitan al perder, pausar o salir, a veces con el dedo todavía encima: al
  // soltarlo llega el aviso a un control que ya no está. Antes eso era un setState sobre un
  // control desechado, y en la compilación de depuración el depurador detenía el juego.
  void _soltar(PointerEvent e) {
    if (e.pointer != _dedo || !mounted) return;
    _cuadros.stop();
    setState(() {
      _dedo = null;
      _d = Offset.zero;
    });
    _aplicar();
  }

  @override
  void dispose() {
    _cuadros.dispose();
    _d = Offset.zero;
    _aplicar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, c) {
      final base = _dedo == null ? Offset(96, c.maxHeight - 88) : _base;
      return Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) {
          if (_dedo != null || !mounted) return;
          setState(() {
            _dedo = e.pointer;
            _base = e.localPosition;
            _d = Offset.zero;
          });
          if (!_cuadros.isActive) _cuadros.start();
        },
        onPointerMove: (e) {
          if (e.pointer != _dedo || !mounted) return;
          setState(() {
            _d = e.localPosition - _base;
            // Si el dedo se va más lejos que el borde, la base lo sigue: así, al devolverse un
            // poquito, el cambio de dirección responde enseguida.
            if (_d.distance > _radio) {
              _base = e.localPosition - _d / _d.distance * _radio;
              _d = e.localPosition - _base;
            }
          });
          _aplicar();
        },
        onPointerUp: _soltar,
        onPointerCancel: _soltar,
        child: Stack(
          children: [
            Positioned(
              left: base.dx - _radio,
              top: base.dy - _radio,
              child: const _Circulo(r: _radio, color: Color(0x33ffffff)),
            ),
            Positioned(
              left: base.dx + _d.dx - 28,
              top: base.dy + _d.dy - 28,
              child: const _Circulo(r: 28, color: Color(0x88ffffff)),
            ),
          ],
        ),
      );
    },
  );
}

/// Poder: tocar lo lanza; arrastrar apunta en cualquier dirección.
class _Rayo extends StatefulWidget {
  const _Rayo(this.j);
  final JuegoIguanas j;
  @override
  State<_Rayo> createState() => _RayoState();
}

class _RayoState extends State<_Rayo> {
  int? _dedo;
  Offset _ini = Offset.zero;
  double? _ang;

  void _soltar(PointerEvent e) {
    if (e.pointer != _dedo || !mounted) return;
    setState(() {
      _dedo = null;
      _ang = null;
    });
    widget.j.mundo.entrada
      ..luz = false
      ..angulo = null;
  }

  Elemento get _elemento => widget.j.mundo.poder.elemento;

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (e) {
      if (_dedo != null || !mounted) return;
      setState(() {
        _dedo = e.pointer;
        _ini = e.localPosition;
      });
      widget.j.mundo.entrada.luz = true;
    },
    onPointerMove: (e) {
      if (e.pointer != _dedo || !mounted) return;
      final d = e.localPosition - _ini;
      if (d.distance < 16) return;
      setState(() => _ang = atan2(d.dy, d.dx));
      widget.j.mundo.entrada.angulo = _ang;
    },
    onPointerUp: _soltar,
    onPointerCancel: _soltar,
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: Boton3D(
        r: _Cruz.r,
        // El color del poder que lleva puesto (rayo, fuego, agua o tierra).
        color: coloresElemento[_elemento]!.$2,
        pulsado: _dedo != null,
        child: Transform.rotate(
          // El ícono apunta hacia arriba; se gira hacia donde va el disparo.
          angle: _ang == null ? 0 : _ang! + pi / 2,
          child: Icon(_ang == null ? const [Icons.bolt, Icons.local_fire_department, Icons.water_drop, Icons.landscape][_elemento.index] : Icons.navigation, size: _Cruz.r * 1.05),
        ),
      ),
    ),
  );
}
