import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'arte_base.dart';
import 'arte_personajes.dart';
import 'main.dart';
import 'mundo.dart';
import 'paisaje.dart';
import 'pantalla_perfil.dart';
import 'pintor.dart' show reloj;

const dorado = Color(0xffffc030), crema = Color(0xffffe08a);

/// Fondo azul noche del logo.
const fondoLogo = BoxDecoration(
  gradient: RadialGradient(radius: 1.1, colors: [Color(0xff22394a), Color(0xff172a35), Color(0xff0c191f)], stops: [0, .55, 1]),
);

final estiloDorado = FilledButton.styleFrom(
  backgroundColor: dorado,
  foregroundColor: const Color(0xff2a1800),
  disabledBackgroundColor: const Color(0xff3a4650),
  disabledForegroundColor: Colors.white60,
  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
);

class _PintaMango extends CustomPainter {
  const _PintaMango();
  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.width / 62);
    dibujarMango(Pincel(canvas, 1), 0, false);
  }

  @override
  bool shouldRepaint(_PintaMango oldDelegate) => false;
}

class IconoMango extends StatelessWidget {
  const IconoMango([this.tam = 24, Key? key]) : super(key: key);
  final double tam;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(tam), painter: const _PintaMango());
}

class _Ficha extends StatelessWidget {
  const _Ficha({required this.icono, required this.texto});
  final Widget icono;
  final String texto;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0x99060d12),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0x55ffe08a)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icono,
        const SizedBox(width: 7),
        Text(
          texto,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white),
        ),
      ],
    ),
  );
}

/// Tres estrellas: las ganadas en amarillo y las que faltan en gris.
class Estrellas extends StatelessWidget {
  const Estrellas(this.n, {super.key, this.tam = 24, this.nota});
  final int n;
  final double tam;
  final String? nota;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var k = 0; k < 3; k++)
            Icon(
              Icons.star_rounded,
              size: tam * (k == 1 ? 1.2 : 1),
              color: k < n ? const Color(0xffffd23a) : const Color(0x66ffffff),
              shadows: k < n ? const [Shadow(color: Color(0xffff9020), blurRadius: 12)] : const [Shadow(blurRadius: 4)],
            ),
        ],
      ),
      if (nota != null)
        Text(
          nota!,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: crema),
        ),
    ],
  );
}

/// Sin sesión: el botón [grande] "Entrar con Google" de abajo. Con sesión: "Conectado",
/// pequeño, junto a la ficha del perfil. No aparece si no hay nube.
class FichaGoogle extends StatefulWidget {
  const FichaGoogle(this.j, {super.key, this.grande = false});
  final JuegoIguanas j;
  final bool grande;
  @override
  State<FichaGoogle> createState() => _FichaGoogleState();
}

class _FichaGoogleState extends State<FichaGoogle> {
  late final _sesion = widget.j.nube.sesion;
  bool _entrando = false;

  Future<void> _tocar() async {
    final nube = widget.j.nube;
    if (nube.conSesion) {
      final salir = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Sesión iniciada'),
          content: Text(nube.correo ?? ''),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Cerrar sesión')),
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Listo')),
          ],
        ),
      );
      if (salir ?? false) await nube.salir();
      return;
    }
    setState(() => _entrando = true);
    final error = await nube.entrar();
    if (!mounted) return;
    setState(() => _entrando = false);
    if (error != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.j.nube.lista) return const SizedBox();
    return StreamBuilder(
      stream: _sesion,
      builder: (_, _) {
        final dentro = widget.j.nube.conSesion;
        if (dentro == widget.grande) return const SizedBox();
        if (widget.grande) {
          // Como los demás botones del menú: con volumen, late y le pasa el destello.
          return Boton3D(
            key: const Key('google'),
            imagen: Container(
              width: 30,
              height: 30,
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Color(0x55000000), blurRadius: 3, offset: Offset(0, 2))],
              ),
              child: const CustomPaint(painter: _LogoGoogle()),
            ),
            texto: _entrando ? 'Entrando…' : 'Entrar con Google',
            tinta: tintaGoogle,
            ancho: 246,
            alto: 50,
            tamTexto: 19,
            fase: .15,
            alPulsar: _entrando ? null : _tocar,
          );
        }
        return Padding(
          padding: const EdgeInsets.only(left: 8),
          child: FilledButton.icon(
            key: const Key('google'),
            style: FilledButton.styleFrom(backgroundColor: const Color(0x99060d12), foregroundColor: Colors.white, side: const BorderSide(color: Color(0x55ffe08a))),
            onPressed: _tocar,
            icon: const Icon(Icons.cloud_done, size: 20, color: Color(0xff7ad860)),
            label: const Text('Conectado'),
          ),
        );
      },
    );
  }
}

/// La "G" de cuatro colores de Google (trazada sobre una caja de 48 x 48).
class _LogoGoogle extends CustomPainter {
  const _LogoGoogle();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48);
    void trazo(Path p, int color) => canvas.drawPath(p..close(), Paint()..color = Color(color));
    trazo(
      Path()
        ..moveTo(24, 9.5)
        ..cubicTo(27.54, 9.5, 30.71, 10.72, 33.21, 13.1)
        ..lineTo(40.06, 6.25)
        ..cubicTo(35.9, 2.38, 30.47, 0, 24, 0)
        ..cubicTo(14.62, 0, 6.51, 5.38, 2.56, 13.22)
        ..lineTo(10.54, 19.41)
        ..cubicTo(12.43, 13.72, 17.74, 9.5, 24, 9.5),
      0xffea4335,
    );
    trazo(
      Path()
        ..moveTo(46.98, 24.55)
        ..cubicTo(46.98, 22.98, 46.83, 21.46, 46.6, 20)
        ..lineTo(24, 20)
        ..lineTo(24, 29.02)
        ..lineTo(36.94, 29.02)
        ..cubicTo(36.36, 31.98, 34.68, 34.5, 32.16, 36.2)
        ..lineTo(39.89, 42.2)
        ..cubicTo(44.4, 38.02, 46.98, 31.84, 46.98, 24.55),
      0xff4285f4,
    );
    trazo(
      Path()
        ..moveTo(10.53, 28.59)
        ..cubicTo(10.05, 27.14, 9.77, 25.6, 9.77, 24)
        ..cubicTo(9.77, 22.4, 10.04, 20.86, 10.53, 19.41)
        ..lineTo(2.55, 13.22)
        ..cubicTo(0.92, 16.46, 0, 20.12, 0, 24)
        ..cubicTo(0, 27.88, 0.92, 31.54, 2.56, 34.78)
        ..lineTo(10.53, 28.59),
      0xfffbbc05,
    );
    trazo(
      Path()
        ..moveTo(24, 48)
        ..cubicTo(30.48, 48, 35.93, 45.87, 39.89, 42.19)
        ..lineTo(32.16, 36.19)
        ..cubicTo(30.01, 37.64, 27.24, 38.49, 24, 38.49)
        ..cubicTo(17.74, 38.49, 12.43, 34.27, 10.53, 28.58)
        ..lineTo(2.55, 34.77)
        ..cubicTo(6.51, 42.62, 14.62, 48, 24, 48),
      0xff34a853,
    );
  }

  @override
  bool shouldRepaint(_LogoGoogle oldDelegate) => false;
}

/// Mangos, XP y créditos que tiene el jugador para gastar.
class Acumulado extends StatelessWidget {
  const Acumulado(this.j, {super.key});
  final JuegoIguanas j;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: j.progreso,
    builder: (_, _) => Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        _Ficha(icono: const IconoMango(24), texto: '${j.progreso.mangos}'),
        _Ficha(
          icono: const Icon(Icons.star_rounded, color: dorado, size: 24),
          texto: '${j.progreso.xp} XP',
        ),
        _Ficha(
          icono: const Icon(Icons.monetization_on, color: dorado, size: 24),
          texto: '${j.progreso.bombillos} ${j.progreso.bombillos == 1 ? 'crédito' : 'créditos'}',
        ),
      ],
    ),
  );
}

/// Colores de los botones 3D: cara clara, cara oscura y canto.
typedef Tinta = (Color, Color, Color);
const tintaNaranja = (Color(0xffffd54a), Color(0xffff8a00), Color(0xffb84a00));
const tintaVerde = (Color(0xff9cff6a), Color(0xff1fbf4c), Color(0xff0a7a2c));
const tintaAzul = (Color(0xff7ad8ff), Color(0xff2a8cff), Color(0xff1048b0));
const tintaTurquesa = (Color(0xff8ffff0), Color(0xff12b8b0), Color(0xff0a6e74));
const tintaGoogle = (Color(0xff8ab8ff), Color(0xff4285f4), Color(0xff1a4fb0));
const tintaGris = (Color(0xff9aa6b2), Color(0xff5e6a78), Color(0xff38424e));

/// Botón grueso y redondeado, con canto, brillo y volumen: se hunde al tocarlo, late suave y
/// cada tanto le pasa un destello. Sin [texto] es un botón redondo solo con el ícono.
class Boton3D extends StatefulWidget {
  const Boton3D({super.key, this.icono, this.imagen, this.texto = '', required this.alPulsar, this.tinta = tintaNaranja, this.ancho, this.alto = 62, this.fase = 0, this.tamTexto = 24, this.tooltip});
  final IconData? icono;

  /// En lugar del ícono (por ejemplo, el logo de Google).
  final Widget? imagen;
  final String texto;
  final VoidCallback? alPulsar;
  final Tinta tinta;
  final double? ancho;
  final double alto, fase, tamTexto;
  final String? tooltip;

  @override
  State<Boton3D> createState() => _Boton3DState();
}

class _Boton3DState extends State<Boton3D> with SingleTickerProviderStateMixin {
  late final _latido = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))..repeat();
  bool _abajo = false;

  @override
  void dispose() {
    _latido.dispose();
    super.dispose();
  }

  void _hundir(bool v) {
    if (widget.alPulsar == null || v == _abajo) return;
    setState(() => _abajo = v);
  }

  @override
  Widget build(BuildContext context) {
    final activo = widget.alPulsar != null;
    final (claro, medio, canto) = activo ? widget.tinta : tintaGris;
    final h = widget.alto, prof = h * .11, redondo = widget.texto.isEmpty;
    final radio = BorderRadius.circular(h / 2);
    final cara = Container(
      height: h,
      width: redondo ? h : null,
      decoration: BoxDecoration(
        borderRadius: radio,
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [claro, medio], stops: const [.05, .9]),
        border: Border.all(color: Colors.white.withValues(alpha: .75), width: 2.4),
      ),
      child: Stack(
        children: [
          // Brillo de arriba: le da el volumen.
          Positioned(
            left: h * .22,
            right: h * .22,
            top: h * .08,
            height: h * .3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(h),
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white.withValues(alpha: .75), Colors.white.withValues(alpha: .05)]),
              ),
            ),
          ),
          // Destello que cruza de vez en cuando.
          if (activo)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: radio,
                child: AnimatedBuilder(
                  animation: _latido,
                  builder: (_, _) {
                    final u = ((_latido.value + widget.fase) % 1) * 3.2 - 1.1;
                    if (u < -1 || u > 1) return const SizedBox();
                    return Align(
                      alignment: Alignment(u, 0),
                      child: Transform.rotate(
                        angle: .4,
                        child: Container(
                          width: h * .45,
                          height: h * 2,
                          decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: .55), Colors.white.withValues(alpha: 0)])),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: redondo ? 0 : h * .28),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    widget.imagen ??
                        Icon(
                          widget.icono,
                          size: h * .5,
                          color: Colors.white,
                          shadows: [Shadow(color: canto, offset: const Offset(0, 2.5), blurRadius: 1)],
                        ),
                    if (!redondo) ...[
                      SizedBox(width: h * .16),
                      Text(
                        widget.texto,
                        style: TextStyle(
                          fontSize: widget.tamTexto,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: .5,
                          shadows: [
                            Shadow(color: canto, offset: const Offset(0, 2.5), blurRadius: 1),
                            Shadow(color: canto.withValues(alpha: .6), blurRadius: 6),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
    final boton = SizedBox(
      width: redondo ? h : widget.ancho,
      height: h + prof,
      child: Stack(
        children: [
          // Canto (la parte de abajo que da el grosor) y su sombra.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: h,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: canto,
                borderRadius: radio,
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .35), blurRadius: 10, offset: const Offset(0, 5))],
              ),
            ),
          ),
          AnimatedPositioned(duration: const Duration(milliseconds: 70), left: 0, right: 0, top: _abajo ? prof * .8 : 0, height: h, child: cara),
        ],
      ),
    );
    final latiendo = AnimatedBuilder(
      animation: _latido,
      builder: (_, hijo) {
        final u = (_latido.value + widget.fase) % 1;
        return Transform.scale(scale: _abajo || !activo ? .97 : 1 + .03 * sin(u * 2 * pi), child: hijo);
      },
      child: boton,
    );
    final tocable = Semantics(
      button: true,
      enabled: activo,
      label: widget.texto.isEmpty ? widget.tooltip : widget.texto,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _hundir(true),
        onTapCancel: () => _hundir(false),
        onTapUp: (_) => _hundir(false),
        onTap: activo
            ? () {
                HapticFeedback.lightImpact();
                widget.alPulsar!();
              }
            : null,
        child: latiendo,
      ),
    );
    return widget.tooltip == null ? tocable : Tooltip(message: widget.tooltip!, child: tocable);
  }
}

/// ¿Alguna otra pantalla tapa a esta? Entonces su paisaje se queda quieto (no gasta batería).
bool _tapada(JuegoIguanas j, String yo) {
  const orden = ['menu', 'mundos', 'tienda', 'perfil', 'conciencia'];
  final i = orden.indexOf(yo);
  return orden.skip(i + 1).any(j.overlays.isActive) || j.jugando;
}

/// Pantalla principal: el paisaje vivo, el logo y las puertas: misiones y tienda.
class PantallaMenu extends StatefulWidget {
  const PantallaMenu(this.j, {super.key});
  final JuegoIguanas j;

  @override
  State<PantallaMenu> createState() => _PantallaMenuState();
}

class _PantallaMenuState extends State<PantallaMenu> with SingleTickerProviderStateMixin {
  late final _flota = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  JuegoIguanas get j => widget.j;

  /// Dónde quedó el botón "Cómo jugar": el de Google se pone a su misma altura y tamaño.
  final _claveAyuda = GlobalKey(), _claveMenu = GlobalKey();
  final _filaAyuda = ValueNotifier<Rect?>(null);

  void _medirAyuda() {
    if (!mounted) return;
    final a = _claveAyuda.currentContext?.findRenderObject() as RenderBox?, m = _claveMenu.currentContext?.findRenderObject() as RenderBox?;
    if (a == null || m == null || !a.hasSize || !a.attached) return;
    final r = Rect.fromPoints(a.localToGlobal(Offset.zero, ancestor: m), a.localToGlobal(a.size.bottomRight(Offset.zero), ancestor: m));
    if (_filaAyuda.value == null || (r.top - _filaAyuda.value!.top).abs() > .5 || (r.height - _filaAyuda.value!.height).abs() > .5) _filaAyuda.value = r;
  }

  @override
  void dispose() {
    _filaAyuda.dispose();
    _flota.dispose();
    super.dispose();
  }

  void _ayudar(BuildContext context) => showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Cómo jugar'),
      content: SingleChildScrollView(
        child: Text('$ayuda\n\nEn la inundación (Misión 3):\n$ayudaInundacion\n\nEn la avioneta (Misión 5):\n$ayudaVuelo\n\nBajo el agua (Misión 6):\n$ayudaMar', style: const TextStyle(height: 1.5)),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(c);
            j.verIntro();
          },
          child: const Text('Ver la introducción'),
        ),
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Listo')),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final quieto = _tapada(j, 'menu');
    if (quieto && _flota.isAnimating) _flota.stop();
    if (!quieto && !_flota.isAnimating) _flota.repeat();
    return Material(
      type: MaterialType.transparency,
      child: LayoutBuilder(
        builder: (_, t) {
          final ancho = t.maxWidth > t.maxHeight * 1.15;
          return Stack(
            fit: StackFit.expand,
            children: [
              Paisaje(animar: !quieto),
              SafeArea(child: _contenido(context, ancho)),
            ],
          );
        },
      ),
    );
  }

  Widget _contenido(BuildContext context, bool ancho) {
    // El nombre del juego flota suave sobre el paisaje.
    final logo = AnimatedBuilder(
      animation: _flota,
      builder: (_, hijo) {
        final u = _flota.value * 2 * pi;
        return Transform.translate(
          offset: Offset(0, sin(u) * 6),
          child: Transform.rotate(angle: sin(u + 1) * .012, child: hijo),
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Image.asset('assets/menu/nombre.webp', fit: BoxFit.contain, filterQuality: FilterQuality.medium, semanticLabel: 'Venezuela Rescue'),
      ),
    );
    final botones = FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [FichaPerfil(j), FichaGoogle(j)],
          ),
          const SizedBox(height: 10),
          Acumulado(j),
          const SizedBox(height: 14),
          Boton3D(icono: Icons.public, texto: 'Misiones', ancho: 270, alto: 66, tamTexto: 27, alPulsar: () => j.abrir('mundos')),
          const SizedBox(height: 12),
          Boton3D(icono: Icons.storefront, texto: 'Tienda', ancho: 270, alto: 66, tamTexto: 27, tinta: tintaVerde, fase: .33, alPulsar: () => j.abrir('tienda')),
          const SizedBox(height: 12),
          Boton3D(icono: Icons.people, texto: 'Duelo en línea', ancho: 270, alto: 56, tamTexto: 23, tinta: tintaTurquesa, fase: .15, alPulsar: () => j.abrir('salas')),
          const SizedBox(height: 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Boton3D(key: _claveAyuda, icono: Icons.help_outline, texto: 'Cómo jugar', ancho: 196, alto: 50, tamTexto: 19, tinta: tintaAzul, fase: .66, alPulsar: () => _ayudar(context)),
              const SizedBox(width: 12),
              StatefulBuilder(
                builder: (_, pinta) =>
                    Boton3D(icono: j.sonido.sinMusica ? Icons.music_off : Icons.music_note, tooltip: 'Música', alto: 50, tinta: tintaTurquesa, fase: .5, alPulsar: () => pinta(j.alternarMusica)),
              ),
            ],
          ),
        ],
      ),
    );
    return ancho
        ? LayoutBuilder(
            builder: (_, t) {
              final anchoNombre = t.maxWidth * .46;
              WidgetsBinding.instance.addPostFrameCallback((_) => _medirAyuda());
              return Stack(
                key: _claveMenu,
                children: [
                  // Solo el nombre, arriba en el cielo: el resto del paisaje queda a la vista.
                  Positioned(
                    top: t.maxHeight * .04,
                    left: t.maxWidth * .31 - anchoNombre / 2,
                    width: anchoNombre,
                    height: t.maxHeight * .36,
                    child: logo,
                  ),
                  Row(
                    children: [
                      const Spacer(flex: 6),
                      Expanded(
                        flex: 4,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Center(child: botones),
                        ),
                      ),
                    ],
                  ),
                  // A la altura de "Cómo jugar" y del mismo tamaño (el menú se encoge en pantallas chicas).
                  ValueListenableBuilder(
                    valueListenable: _filaAyuda,
                    builder: (_, r, _) => r == null
                        ? const SizedBox()
                        : Positioned(
                            left: 16,
                            top: r.top,
                            height: r.height,
                            child: FittedBox(child: FichaGoogle(j, grande: true)),
                          ),
                  ),
                ],
              );
            },
          )
        : Column(
            children: [
              Expanded(flex: 4, child: Center(child: logo)),
              Expanded(
                flex: 5,
                child: Padding(padding: const EdgeInsets.all(12), child: botones),
              ),
              FichaGoogle(j, grande: true),
            ],
          );
  }
}

/// Barra de arriba de las pantallas: volver, título y lo acumulado.
class Encabezado extends StatelessWidget {
  const Encabezado(this.j, this.titulo, this.pantalla, {super.key, this.extra});
  final JuegoIguanas j;
  final String titulo, pantalla;
  final Widget? extra;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
    child: Row(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 2, 4, 2),
          child: Boton3D(icono: Icons.arrow_back, tooltip: 'Volver', alto: 42, tinta: tintaAzul, alPulsar: () => j.cerrar(pantalla)),
        ),
        const SizedBox(width: 6),
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: Color(0xffffe36a),
            shadows: [
              Shadow(color: Color(0xffb84a00), offset: Offset(0, 3)),
              Shadow(color: Color(0x99000000), blurRadius: 10),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Row(children: [?extra, const SizedBox(width: 8), Acumulado(j)]),
          ),
        ),
      ],
    ),
  );
}

/// Escoger la misión: una cuadrícula de 4 columnas con todas las misiones y, al lado
/// (o debajo, con el teléfono parado), la descripción de la escogida.
class PantallaMundos extends StatefulWidget {
  const PantallaMundos(this.j, {super.key});
  final JuegoIguanas j;
  @override
  State<PantallaMundos> createState() => _PantallaMundosState();
}

class _PantallaMundosState extends State<PantallaMundos> {
  Nivel _sel = niveles.first;

  /// Una misión en la cuadrícula: su imagen, el número y el récord.
  Widget _tarjeta(Nivel n) {
    final p = widget.j.progreso, abierto = p.abierto(n.numero), sel = n == _sel, record = p.records[n.numero];
    return GestureDetector(
      onTap: () => setState(() => _sel = n),
      child: Container(
        clipBehavior: Clip.antiAlias,
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sel ? const Color(0xffffd23a) : Colors.white70, width: sel ? 4 : 2),
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: sel ? const [BoxShadow(color: Color(0xccffb020), blurRadius: 18, spreadRadius: 1)] : const [BoxShadow(color: Color(0x66001a40), blurRadius: 8, offset: Offset(0, 4))],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/menu/mundo${n.numero}.webp', fit: BoxFit.cover),
            if (!abierto) const ColoredBox(color: Color(0xb0081018)),
            if (!abierto)
              const Align(
                alignment: Alignment(0, -.3),
                child: FractionallySizedBox(
                  heightFactor: .32,
                  child: FittedBox(child: Icon(Icons.lock, color: Colors.white)),
                ),
              ),
            if (p.superados.contains(n.numero)) const Positioned(top: 4, right: 4, child: Icon(Icons.check_circle, color: Color(0xff7ad860), size: 22)),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(6, 14, 6, 5),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xb0000000), Color(0xe0000000)], stops: [0, .35, 1]),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Misión ${n.numero}',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: sel ? crema : Colors.white),
                      ),
                      if (record != null) ...[const SizedBox(width: 6), Estrellas(record.estrellas, tam: 16)],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// La misión escogida: nombre, récord, descripción y el botón para empezar.
  Widget _detalle(Nivel n) {
    final p = widget.j.progreso, abierto = p.abierto(n.numero), record = p.records[n.numero];
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xd8123a78), Color(0xe00a1c40)]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white70, width: 2),
        boxShadow: const [BoxShadow(color: Color(0x66001a40), blurRadius: 12, offset: Offset(0, 5))],
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Misión ${n.numero}',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white70),
          ),
          Text(
            n.nombre,
            style: const TextStyle(fontSize: 19, height: 1.15, fontWeight: FontWeight.w900, color: crema),
          ),
          const SizedBox(height: 4),
          if (record != null)
            Row(
              children: [
                Estrellas(record.estrellas, tam: 20),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Récord: ${reloj(record.tiempo)}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: crema),
                  ),
                ),
              ],
            )
          else
            Text(abierto ? 'Aún sin estrellas' : 'Bloqueada', style: const TextStyle(fontSize: 13, color: Colors.white60)),
          const SizedBox(height: 6),
          Expanded(
            child: SingleChildScrollView(child: Text(n.mision, style: const TextStyle(fontSize: 13.5, height: 1.3))),
          ),
          const SizedBox(height: 8),
          Boton3D(
            icono: abierto ? Icons.play_arrow : Icons.lock,
            texto: abierto ? 'Aceptar misión' : 'Completa la Misión ${n.numero - 1}',
            alto: 46,
            tamTexto: 17,
            tinta: tintaVerde,
            alPulsar: abierto ? () => widget.j.empezar(n) : null,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final j = widget.j;
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Paisaje(animar: !_tapada(j, 'mundos'), velo: .22),
          SafeArea(
            child: ListenableBuilder(
              listenable: j.progreso,
              builder: (_, _) => Column(
                children: [
                  Encabezado(j, 'Misiones', 'mundos'),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (_, c) {
                        const margen = 12.0, sep = 10.0;
                        final acostado = c.maxWidth > c.maxHeight;
                        // El panel de la descripción es angosto: la cuadrícula se lleva casi todo.
                        final panel = acostado ? (c.maxWidth * .27).clamp(210.0, 330.0) : 0.0;
                        final cols = acostado || c.maxWidth >= 560 ? 4 : 2;
                        final grilla = GridView.builder(
                          padding: EdgeInsets.fromLTRB(margen, 2, acostado ? sep : margen, margen),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            childAspectRatio: 1.6, // Igual que las imágenes de las misiones.
                            crossAxisSpacing: sep,
                            mainAxisSpacing: sep,
                          ),
                          itemCount: niveles.length,
                          itemBuilder: (_, i) => _tarjeta(niveles[i]),
                        );
                        if (acostado) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: grilla),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(0, 2, margen, margen),
                                child: SizedBox(width: panel, child: _detalle(_sel)),
                              ),
                            ],
                          );
                        }
                        return Column(
                          children: [
                            Expanded(child: grilla),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(margen, 0, margen, margen),
                              child: SizedBox(height: min(260, c.maxHeight * .36), child: _detalle(_sel)),
                            ),
                          ],
                        );
                      },
                    ),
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
