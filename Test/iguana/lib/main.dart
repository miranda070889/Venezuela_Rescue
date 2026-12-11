import 'dart:async';
import 'dart:math';

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'mundo.dart';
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
  int _cobrados = 0;
  bool jugando = false, _fin = false;

  @override
  Future<void> onLoad() async {
    await pintor.cargar();
    await progreso.cargar();
    sonido.ponerMusica(progreso.musica);
    unawaited(sonido.cargar());
    overlays.add('menu');
  }

  void empezar([Nivel? n]) {
    nivel = n ?? nivel;
    mundo = Mundo(mejoras: {...progreso.compras}, nivel: nivel);
    _cobrados = 0;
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

  void abrirTaller(bool v) {
    v ? overlays.add('taller') : overlays.remove('taller');
    if (!v) foco.requestFocus();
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
    if (!jugando) return;
    // El jugador y la cámara se mueven: el ángulo se recalcula en cada cuadro.
    if (_ratonIzq) mundo.entrada.angulo = pintor.anguloHacia(_puntero, Size(size.x, size.y), mundo);
    mundo.actualizar(dt);
    if (mundo.bombillos > _cobrados) {
      progreso.sumar(mundo.bombillos - _cobrados);
      _cobrados = mundo.bombillos;
    }
    escudo.value = mundo.escudo ? -mundo.cargaEscudo : mundo.cargaEscudo;
    mundo.sonidos
      ..forEach(sonido.efecto)
      ..clear();
    sonido.musica(
      mundo.gano
          ? null
          : mundo.enJefe
          ? nivel.musicaJefe
          : nivel.musica,
    );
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
    pintor.pintar(canvas, Size(size.x, size.y), mundo, jugando ? _dt : 1 / 60, hud: !overlays.isActive('menu'));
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
    if (overlays.isActive('taller')) {
      if (abajo && event.logicalKey == LogicalKeyboardKey.escape) abrirTaller(false);
      return KeyEventResult.ignored; // El taller usa el teclado normal.
    }
    if (abajo && event.logicalKey == LogicalKeyboardKey.escape) pausar();
    if (abajo && event.logicalKey == LogicalKeyboardKey.enter && (overlays.isActive('menu') || overlays.isActive('fin'))) empezar();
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
    title: '¡Se fue la luz!',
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
            'menu': (_, j) => _Menu(j),
            'controles': (_, j) => _Controles(j),
            'pausa': (_, j) => StatefulBuilder(
              builder: (_, pinta) => _Cartel(
                titulo: 'Pausa',
                texto: _ayuda,
                boton: 'Seguir',
                accion: j.pausar,
                extra: Wrap(
                  alignment: WrapAlignment.center,
                  children: [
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
            'taller': (_, j) => _Taller(j),
          },
        ),
      ),
    ),
  );
}

bool get _esMovil => defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

String get _ayuda => _esMovil
    ? 'Palanca izquierda: caminar, apuntar arriba y agacharse.\n'
          'Rayo: tócalo para lanzarlo, o arrástralo hacia donde quieras apuntar.\n'
          'Escudo: un toque te cubre por completo 3 segundos; luego espera 7.\n'
          '$mangosPorVida mangos = 1 vida. Cada poste reparado = 1 bombillo para el taller.'
    : 'Caminar: ← →     Agacharse: ↓     Saltar: espacio     Rayo: X     Escudo: C (cubre 3 s)\n'
          'Apuntar: mantén ↑ (o ↑ con → en diagonal; ↓ en el aire). Con el ratón: clic dispara al puntero.\n'
          'Pausa: Esc     Música: M     $mangosPorVida mangos = 1 vida     1 poste = 1 bombillo para el taller';

class _Menu extends StatelessWidget {
  const _Menu(this.j);
  final JuegoIguanas j;
  @override
  Widget build(BuildContext context) => _Cartel(
    titulo: '¡SE FUE LA LUZ!',
    grande: true,
    texto: 'Mundo 1: las iguanas dejaron a Maturín sin luz. Mundo 2: llueve sin parar y hay que abrir los desagües.\n\n$_ayuda',
    boton: 'Mundo 1 · El apagón',
    accion: () => j.empezar(nivel1),
    boton2: 'Mundo 2 · La inundación',
    accion2: () => j.empezar(nivel2),
    extra: _botonTaller(j),
  );
}

class _Fin extends StatelessWidget {
  const _Fin(this.j);
  final JuegoIguanas j;
  @override
  Widget build(BuildContext context) {
    final m = j.mundo, agua = m.inundado;
    return _Cartel(
      titulo: m.gano
          ? (agua ? '¡Ciudad a salvo!' : '¡Volvió la luz!')
          : m.inundada
          ? '¡Se inundó la ciudad!'
          : 'Se acabaron las vidas',
      texto:
          '${m.gano ? 'Tiempo: ${reloj(m.tiempo)}   ·   ' : ''}Mangos: ${m.cuentaMangos}   ·   '
          '${agua ? 'Desagües abiertos' : 'Postes reparados'}: ${m.reparados} de ${m.postes.length}\n'
          'Ganaste ${m.bombillos} bombillos 💡',
      boton: m.gano && !agua ? 'Ir al Mundo 2' : 'Jugar otra vez',
      accion: m.gano && !agua ? () => j.empezar(nivel2) : j.empezar,
      extra: Wrap(
        alignment: WrapAlignment.center,
        children: [
          _botonTaller(j),
          if (m.gano)
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: '¡Le devolví la luz a la ciudad en ${reloj(m.tiempo)}! ¿Puedes hacerlo más rápido? 🦎⚡'));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reto copiado: pégalo en WhatsApp')));
              },
              child: const Text('Copiar reto para WhatsApp'),
            ),
        ],
      ),
    );
  }
}

Widget _botonTaller(JuegoIguanas j) => ListenableBuilder(
  listenable: j.progreso,
  builder: (_, _) => TextButton.icon(
    onPressed: () => j.abrirTaller(true),
    icon: const Icon(Icons.lightbulb, color: Color(0xffffe08a)),
    label: Text('Taller: ${j.progreso.bombillos} bombillos'),
  ),
);

/// Donde se gastan los bombillos ganados al reparar postes.
class _Taller extends StatelessWidget {
  const _Taller(this.j);
  final JuegoIguanas j;
  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xff080c20),
    child: SafeArea(
      child: ListenableBuilder(
        listenable: j.progreso,
        builder: (_, _) {
          final p = j.progreso;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      IconButton(tooltip: 'Volver', onPressed: () => j.abrirTaller(false), icon: const Icon(Icons.arrow_back)),
                      const Text(
                        'El taller',
                        style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: Color(0xffffe08a)),
                      ),
                      const Spacer(),
                      const Icon(Icons.lightbulb, color: Color(0xffffe08a)),
                      Text(' ${p.bombillos}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('Cada poste que reparas te da 1 bombillo, y repararlos todos, 4 más. Lo que compras es para siempre.'),
                  ),
                  for (final m in mejoras)
                    ListTile(
                      leading: Icon(m.icono, size: 32, color: const Color(0xff58c8ff)),
                      title: Text(m.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(m.detalle),
                      trailing: p.compras.contains(m.id)
                          ? const Icon(Icons.check_circle, color: Color(0xff7ad860))
                          : FilledButton.icon(
                              onPressed: p.bombillos < m.precio ? null : () => p.comprar(m),
                              icon: const Icon(Icons.lightbulb, size: 18),
                              label: Text('${m.precio}'),
                            ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _Cartel extends StatelessWidget {
  const _Cartel({required this.titulo, required this.boton, required this.accion, this.texto, this.extra, this.grande = false, this.boton2, this.accion2});
  final String titulo, boton;
  final String? texto;
  final VoidCallback accion;
  final Widget? extra;
  final String? boton2;
  final VoidCallback? accion2;
  final bool grande;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0x77060a1c),
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: grande ? 68 : 44,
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
                if (boton2 != null)
                FilledButton(
                  onPressed: accion2,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xffffc030),
                    foregroundColor: const Color(0xff2a1800),
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
                    textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                  child: Text(boton2!),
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
            Positioned(right: 6, bottom: 4, child: _b(Icons.arrow_upward, (v) => j.mundo.entrada.salto = v, 48, const Color(0x553fa860))),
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
    final d = _d / _radio;
    widget.j.mundo.entrada
      ..izq = d.dx < -.28
      ..der = d.dx > .28
      ..arriba = d.dy < -.5
      ..abajo = d.dy > .55;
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

/// Rayo: tocar lo lanza; arrastrar apunta en cualquier dirección.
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
        color: _dedo == null ? const Color(0x55e0a020) : const Color(0x99ffc030),
        child: Transform.rotate(
          // El ícono apunta hacia arriba; se gira hacia donde va el disparo.
          angle: _ang == null ? 0 : _ang! + pi / 2,
          child: Icon(_ang == null ? Icons.bolt : Icons.navigation, size: 44, color: Colors.white),
        ),
      ),
    ),
  );
}
