import 'dart:async';
import 'dart:math';

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'arte_atuendo.dart' show coloresElemento;
import 'catalogo.dart';
import 'mundo.dart';
import 'pantalla_menu.dart';
import 'pantalla_perfil.dart';
import 'pantalla_tienda.dart';
import 'pintor.dart';
import 'progreso.dart';
import 'sonido.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]));
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
  runApp(const Aplicacion());
}

class JuegoIguanas extends FlameGame with KeyboardEvents {
  Mundo mundo = Mundo();
  Nivel nivel = nivel1;
  final pintor = Pintor();
  final sonido = Sonido();
  final progreso = Progreso();

  /// Carga del escudo para el botón táctil (negativo = está activo).
  final escudo = ValueNotifier<double>(1);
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
    overlays.add('menu');
    // La primera vez: crear el personaje (chamo o chama, y su nombre).
    if (!progreso.conPerfil) overlays.add('perfil');
  }

  void empezar([Nivel? n]) {
    nivel = n ?? nivel;
    mundo = Mundo(
      mejoras: {...progreso.compras},
      nivel: nivel,
      poder: poderDe(progreso.puesto[Ranura.poder]),
      mangosPrevios: progreso.mangos,
    );
    pintor.atuendo = vestir(progreso.puesto, nina: progreso.nina);
    unawaited(pintor.prepararNivel(nivel));
    _cobrados = _mangosCobrados = 0;
    _premiado = false;
    _fin = false;
    jugando = true;
    foco.requestFocus();
    sonido.musica(null);
    sonido.musica(nivel.musica);
    overlays
      ..clear()
      ..add('controles');
  }

  void alternarMusica() {
    sonido.alternarMusica();
    progreso.guardarMusica(!sonido.sinMusica);
    if (jugando) foco.requestFocus();
  }

  /// Pantallas que se abren encima de otra: 'mundos' y 'tienda'.
  void abrir(String pantalla) => overlays.add(pantalla);
  void cerrar(String pantalla) {
    overlays.remove(pantalla);
    foco.requestFocus();
  }

  bool get _enMenus => ['menu', 'mundos', 'tienda', 'perfil'].any(overlays.isActive);

  void irAlMenu() {
    jugando = false;
    sonido.musica(null);
    overlays
      ..clear()
      ..add('menu');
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
    if (!jugando || !pintor.listo) return;
    // El jugador y la cámara se mueven: el ángulo se recalcula en cada cuadro.
    if (_ratonIzq) mundo.entrada.angulo = pintor.anguloHacia(_puntero, Size(size.x, size.y), mundo);
    mundo.actualizar(dt);
    if (mundo.bombillos > _cobrados) {
      progreso.sumar(mundo.bombillos - _cobrados);
      _cobrados = mundo.bombillos;
    }
    if (mundo.cuentaMangos > _mangosCobrados) {
      progreso.sumarMangos(mundo.cuentaMangos - _mangosCobrados);
      _mangosCobrados = mundo.cuentaMangos;
    }
    if (mundo.gano && !_premiado) {
      // Apenas gana queda guardado, aunque salga antes de ver el resumen.
      _premiado = true;
      progreso.superar(nivel.numero, mundo.xp);
      estrellas = mundo.estrellas;
      recordNuevo = progreso.registrar(nivel.numero, estrellas, mundo.tiempo);
    }
    escudo.value = mundo.escudo ? -mundo.cargaEscudo : mundo.cargaEscudo;
    mundo.sonidos
      ..forEach(sonido.efecto)
      ..clear();
    final pista = mundo.pista;
    sonido
      ..musica(pista)
      ..fuerza(pista == 'bulla' ? mundo.bulla : 1);
    if (!_fin && (mundo.perdio || (mundo.gano && mundo.ganoT > 4))) {
      _fin = true;
      sonido.musica(null);
      jugando = false;
      overlays
        ..clear()
        ..add('fin');
    }
    _dt = dt;
  }

  double _dt = 0;

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (_enMenus) return; // Los menús tapan todo.
    pintor.pintar(canvas, Size(size.x, size.y), mundo, jugando ? _dt : 1 / 60);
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
    for (final p in ['perfil', 'tienda', 'mundos']) {
      if (!overlays.isActive(p)) continue;
      if (abajo && event.logicalKey == LogicalKeyboardKey.escape && (p != 'perfil' || progreso.conPerfil)) cerrar(p);
      return KeyEventResult.ignored; // Estas pantallas usan el teclado normal.
    }
    if (abajo && event.logicalKey == LogicalKeyboardKey.escape) pausar();
    if (abajo && event.logicalKey == LogicalKeyboardKey.enter && overlays.isActive('menu')) abrir('mundos');
    if (abajo && event.logicalKey == LogicalKeyboardKey.enter && overlays.isActive('fin')) empezar();
    if (abajo && event.logicalKey == LogicalKeyboardKey.keyM) alternarMusica();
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
            'mundos': (_, j) => PantallaMundos(j),
            'tienda': (_, j) => PantallaTienda(j),
            'perfil': (_, j) => PantallaPerfil(j),
            'controles': (_, j) => _Controles(j),
            'pausa': (_, j) => StatefulBuilder(
              builder: (_, pinta) => _Cartel(
                titulo: 'Pausa',
                texto: j.mundo.vuelo ? ayudaVuelo : j.mundo.buceo ? ayudaMar : j.mundo.inundado ? '$ayuda\n$ayudaInundacion' : ayuda,
                boton: 'Seguir',
                accion: j.pausar,
                extra: Wrap(
                  alignment: WrapAlignment.center,
                  children: [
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

String get ayudaMar => _esMovil
    ? 'Palanca izquierda: nadar hacia cualquier lado.   Flecha: una brazada fuerte hacia arriba.\n'
          'Poder: dispara.   Escudo: un toque te cubre 3 segundos.\n'
          'Quédate junto a cada pez atrapado para liberarlo. Cuidado con las sardinas que embisten y con las medusas: dan corrientazo.'
    : 'Nadar: ← → ↑ ↓     Brazada hacia arriba: espacio     Disparar: X     Escudo: C\n'
          'Quédate junto a cada pez atrapado para liberarlo.\n'
          'Cuidado con las sardinas que embisten y con las medusas: dan corrientazo.';

class _Fin extends StatelessWidget {
  const _Fin(this.j);
  final JuegoIguanas j;
  @override
  Widget build(BuildContext context) {
    final m = j.mundo, n = m.nivel;
    final sigue = m.gano ? niveles.where((o) => o.numero == n.numero + 1).firstOrNull : null;
    return _Cartel(
      arriba: m.gano ? Estrellas(j.estrellas, tam: 56, nota: j.recordNuevo ? '¡Nuevo récord!' : null) : null,
      titulo: m.gano
          ? n.exito
          : m.inundada
          ? '¡Se inundó la ciudad!'
          : 'Se acabaron las vidas',
      texto:
          '${m.gano ? 'Tiempo: ${reloj(m.tiempo)}   ·   ' : ''}Mangos: ${m.cuentaMangos}   ·   '
          '${n.objetivos}: ${m.reparados} de ${m.postes.length}\n'
          '${m.gano ? 'Mangos del nivel: ${m.cuentaMangos} de ${m.mangosNivel}\n' : ''}'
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
                Clipboard.setData(ClipboardData(text: '¡${n.reto} en ${reloj(m.tiempo)}! ¿Puedes hacerlo más rápido? ${n.vuelo ? '✈️🔥' : n.margarita ? '🐠🧜‍♀️' : n.cueva ? '🦇' : n.sismo ? '🚲' : '🦎'}⚡'));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reto copiado: pégalo en WhatsApp')));
              },
              child: const Text('Copiar reto para WhatsApp'),
            ),
        ],
      ),
    );
  }
}

class _Cartel extends StatelessWidget {
  const _Cartel({required this.titulo, required this.boton, required this.accion, this.texto, this.extra, this.arriba});
  final String titulo, boton;
  final Widget? arriba;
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

  Widget _b(IconData i, void Function(bool) f, double r, Color k) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (_) {
      HapticFeedback.lightImpact();
      f(true);
    },
    onPointerUp: (_) => f(false),
    onPointerCancel: (_) => f(false),
    child: Padding(
      padding: const EdgeInsets.all(7), // el borde también responde al dedo
      child: _Circulo(
        r: r,
        color: k,
        child: Icon(i, size: r, color: Colors.white),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          if (_esMovil) ...[
            Positioned(left: 0, bottom: 0, top: 90, width: MediaQuery.sizeOf(context).width * .42, child: _Palanca(j)),
            Positioned(right: 6, bottom: 4, child: _b(j.mundo.vuelo ? Icons.water_drop : Icons.arrow_upward, (v) => j.mundo.entrada.salto = v, 48, const Color(0x553fa860))),
            Positioned(right: 124, bottom: 4, child: _Rayo(j)),
            Positioned(right: 18, bottom: 124, child: _BotonEscudo(j)),
          ],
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

/// Un toque activa el escudo; el aro muestra cuánto falta para volver a usarlo.
class _BotonEscudo extends StatelessWidget {
  const _BotonEscudo(this.j);
  final JuegoIguanas j;
  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (_) {
      HapticFeedback.lightImpact();
      j.mundo.entrada.escudo = true;
    },
    child: Padding(
      padding: const EdgeInsets.all(7),
      child: ValueListenableBuilder(
        valueListenable: j.escudo,
        builder: (_, v, _) => Stack(
          alignment: Alignment.center,
          children: [
            _Circulo(
              r: 34,
              color: v < 0
                  ? const Color(0xaa58c8ff)
                  : v < 1
                  ? const Color(0x66303848)
                  : const Color(0x773a86d8),
              child: Icon(Icons.shield, size: 34, color: v < 0 || v >= 1 ? Colors.white : Colors.white38),
            ),
            if (v < 1)
              SizedBox(
                width: 64,
                height: 64,
                child: CircularProgressIndicator(value: v.abs(), strokeWidth: 5, color: v < 0 ? Colors.white : const Color(0xff58c8ff)),
              ),
          ],
        ),
      ),
    ),
  );
}

class _Circulo extends StatelessWidget {
  const _Circulo({required this.r, required this.color, this.child});
  final double r;
  final Color color;
  final Widget? child;
  @override
  Widget build(BuildContext context) => Container(
    width: r * 2,
    height: r * 2,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color,
      border: Border.all(color: const Color(0x99ffffff), width: 2),
    ),
    child: child,
  );
}

/// Palanca flotante: aparece donde se pone el dedo.
class _Palanca extends StatefulWidget {
  const _Palanca(this.j);
  final JuegoIguanas j;
  @override
  State<_Palanca> createState() => _PalancaState();
}

class _PalancaState extends State<_Palanca> {
  static const _radio = 58.0;
  int? _dedo;
  Offset _base = Offset.zero, _d = Offset.zero;

  void _aplicar() {
    final d = _d / _radio, vuelo = widget.j.mundo.vuelo || widget.j.mundo.buceo || widget.j.mundo.nada;
    widget.j.mundo.entrada
      ..izq = d.dx < -.28
      ..der = d.dx > .28
      // En la avioneta subir y bajar se usa todo el tiempo: responde antes.
      ..arriba = d.dy < (vuelo ? -.3 : -.5)
      ..abajo = d.dy > (vuelo ? .3 : .55);
  }

  void _soltar(PointerEvent e) {
    if (e.pointer != _dedo) return;
    setState(() {
      _dedo = null;
      _d = Offset.zero;
    });
    _aplicar();
  }

  @override
  void dispose() {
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
          if (_dedo != null) return;
          setState(() {
            _dedo = e.pointer;
            _base = e.localPosition;
            _d = Offset.zero;
          });
        },
        onPointerMove: (e) {
          if (e.pointer != _dedo) return;
          setState(() {
            _d = e.localPosition - _base;
            if (_d.distance > _radio) _d = _d / _d.distance * _radio;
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
    if (e.pointer != _dedo) return;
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
      if (_dedo != null) return;
      setState(() {
        _dedo = e.pointer;
        _ini = e.localPosition;
      });
      widget.j.mundo.entrada.luz = true;
    },
    onPointerMove: (e) {
      if (e.pointer != _dedo) return;
      final d = e.localPosition - _ini;
      if (d.distance < 16) return;
      setState(() => _ang = atan2(d.dy, d.dx));
      widget.j.mundo.entrada.angulo = _ang;
    },
    onPointerUp: _soltar,
    onPointerCancel: _soltar,
    child: Padding(
      padding: const EdgeInsets.all(7),
      child: _Circulo(
        r: 46,
        color: coloresElemento[_elemento]!.$2.withValues(alpha: _dedo == null ? .35 : .6),
        child: Transform.rotate(
          // El ícono apunta hacia arriba; se gira hacia donde va el disparo.
          angle: _ang == null ? 0 : _ang! + pi / 2,
          child: Icon(_ang == null ? const [Icons.bolt, Icons.local_fire_department, Icons.water_drop, Icons.landscape][_elemento.index] : Icons.navigation, size: 44, color: Colors.white),
        ),
      ),
    ),
  );
}
