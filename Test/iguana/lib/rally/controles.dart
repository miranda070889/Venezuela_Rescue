/// Las tres maneras de girar: los dos botones, el volante bajo el dedo y el teléfono inclinado. Acelerar, frenar y
/// lo demás son iguales en las tres.
library;

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum Control {
  botones('Botones', 'Izquierda y derecha, como siempre', Icons.swap_horiz),
  volante('Volante', 'Apoya el dedo en cualquier parte de la izquierda y deslízalo', Icons.trip_origin),
  inclinar('Inclinar el teléfono', 'El teléfono entero es el volante', Icons.screen_rotation);

  const Control(this.nombre, this.como, this.icono);
  final String nombre, como;
  final IconData icono;
}

/// Lo que el dedo se corre para girar todo, y lo que puede temblar sin girar nada (puntos de pantalla).
const recorridoVolante = 70.0, quietoVolante = 6.0;

/// Con cuántos grados de inclinación se gira todo, y cuántos se perdonan para ir derecho.
const gradosATope = 25.0, gradosQuietos = 3.0;

/// De lo que se movió (dedo o grados) a lo que gira: de -1 a 1, con una zona quieta en el medio.
double giroDe(double v, double quieto, double tope) => v.sign * ((v.abs() - quieto) / (tope - quieto)).clamp(0.0, 1.0);

const _sensor = EventChannel('rally/inclinacion');

/// Los grados que está girado el teléfono (positivo: a la derecha). Lo manda PuenteRally.kt.
Stream<double> inclinacionDelTelefono() => _sensor.receiveBroadcastStream().map((x) => (x as num).toDouble());

/// Escoger con qué girar. Devuelve null si se cierra sin escoger.
Future<Control?> escogerControl(BuildContext context, Control va) => showDialog<Control>(
  context: context,
  builder: (x) => SimpleDialog(
    title: const Text('¿Con qué quieres girar?'),
    children: [
      for (final c in Control.values)
        ListTile(
          key: Key('control_${c.name}'),
          selected: c == va,
          selectedColor: const Color(0xffff8a1e),
          contentPadding: const EdgeInsets.symmetric(horizontal: 24),
          leading: Icon(c.icono),
          title: Text(c.nombre, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(c.como),
          trailing: c == va ? const Icon(Icons.check) : null,
          onTap: () => Navigator.pop(x, c),
        ),
    ],
  ),
);

/// Un botón visto desde la física: lo que se pisa cuenta al menos tres pasos, aunque se suelte antes del próximo cuadro.
class Pisada {
  static const _minimo = 3;
  bool _va = false;
  int _debe = 0;

  void pon(bool si) {
    if (si && !_va) _debe = _minimo;
    _va = si;
  }

  /// Si el dedo sigue ahí.
  bool get pisado => _va;

  /// Si está pisado en este paso.
  bool paso() {
    if (_debe > 0) {
      _debe--;
      return true;
    }
    return _va;
  }
}

/// Los dos botones de girar, con una sola zona para el dedo. Se puede deslizar de uno al otro sin levantarlo, entre los dos
/// no hay hueco muerto, y con dos dedos manda el último: pasar de un lado al otro nunca deja el auto derecho.
/// Sirve todo el espacio que se le dé, no solo el dibujo: corriendo nadie mira dónde cae el pulgar.
class BotonesGiro extends StatefulWidget {
  const BotonesGiro({super.key, required this.gira, required this.dibujo, this.orilla = EdgeInsets.zero});

  /// Lo que hay entre los botones y la orilla de la pantalla (a la izquierda y abajo).
  final EdgeInsets orilla;

  /// -1 a la izquierda, 1 a la derecha, 0 suelto.
  final ValueChanged<int> gira;
  final Widget Function(int v) dibujo;

  /// El tamaño de cada botón y lo que los separa.
  static const lado = 104.0, hueco = 12.0;
  @override
  State<BotonesGiro> createState() => _BotonesGiroState();
}

class _BotonesGiroState extends State<BotonesGiro> {
  /// Lo que hay que pasarse del medio para cambiar de lado: que un dedo apoyado en el borde no tiemble entre los dos.
  double get _medio => widget.orilla.left + BotonesGiro.lado + BotonesGiro.hueco / 2;
  static const _firme = 10.0;

  /// Hasta cuánto por encima de los botones un segundo dedo todavía manda.
  static const _cerca = 60.0;

  /// Cada dedo y su lado, del primero que se apoyó al último.
  final _dedos = <int, int>{};
  int _v = 0;

  void _manda() {
    final v = _dedos.isEmpty ? 0 : _dedos.values.last;
    if (v == _v || !mounted) return;
    setState(() => _v = v);
    widget.gira(v);
  }

  void _baja(PointerDownEvent e) {
    final v = e.localPosition.dx < _medio ? -1 : 1;
    _dedos.remove(e.pointer);
    // Con el pulgar ya girando, un roce lejos de los botones (la palma, otro dedo) no le quita el mando.
    final lejos = (context.size?.height ?? 0) - widget.orilla.bottom - BotonesGiro.lado - e.localPosition.dy > _cerca;
    if (lejos && _dedos.isNotEmpty) {
      final antes = {..._dedos};
      _dedos
        ..clear()
        ..[e.pointer] = v
        ..addAll(antes);
    } else {
      _dedos[e.pointer] = v;
    }
    _manda();
  }

  void _mueve(PointerMoveEvent e) {
    final va = _dedos[e.pointer], x = e.localPosition.dx - _medio;
    if (va == null || x * va > -_firme) return;
    // El que se desliza es el que manda.
    _dedos
      ..remove(e.pointer)
      ..[e.pointer] = -va;
    _manda();
  }

  void _suelta(PointerEvent e) {
    if (e is PointerCancelEvent) debugPrint('Rally: el teléfono le quitó el dedo al botón de girar');
    _dedos.remove(e.pointer);
    _manda();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: _baja,
    onPointerMove: _mueve,
    onPointerUp: _suelta,
    onPointerCancel: _suelta,
    child: Align(alignment: Alignment.bottomLeft, child: Padding(padding: widget.orilla, child: widget.dibujo(_v))),
  );
}

/// El volante de tocar, como la palanca del boxeo: aparece donde se apoya el dedo y lo sigue hasta que se levanta,
/// aunque se salga de su zona. Deslizar un poco gira un poco.
class Volante extends StatefulWidget {
  const Volante({super.key, required this.gira});
  final ValueChanged<double> gira;
  @override
  State<Volante> createState() => _VolanteState();
}

class _VolanteState extends State<Volante> {
  static const _radio = 66.0;
  int? _dedo;
  Offset _centro = Offset.zero;
  double _v = 0;

  void _pon(double v) {
    setState(() => _v = v);
    widget.gira(v);
  }

  void _suelta(PointerEvent e) {
    if (e.pointer != _dedo || !mounted) return;
    _dedo = null;
    _pon(0);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, t) {
      // El dibujo no se sale de su zona (encima de los pedales estorbaría), aunque el dedo sí.
      final o = _dedo == null ? Offset(_radio + 14, t.maxHeight - _radio - 6) : Offset(_centro.dx.clamp(_radio, max(_radio, t.maxWidth - _radio)), _centro.dy.clamp(_radio, max(_radio, t.maxHeight - _radio)));
      return Semantics(
        label: 'Volante',
        child: Listener(
          key: const Key('volante'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) {
            if (_dedo != null) return;
            _dedo = e.pointer;
            _centro = e.localPosition;
            _pon(0);
          },
          onPointerMove: (e) {
            if (e.pointer != _dedo || !mounted) return;
            var d = e.localPosition.dx - _centro.dx;
            // Pasado del tope, el centro se va con el dedo: para girar al otro lado no hay que devolver todo el camino.
            if (d.abs() > recorridoVolante) {
              d = d.sign * recorridoVolante;
              _centro = Offset(e.localPosition.dx - d, _centro.dy);
            }
            _pon(giroDe(d, quietoVolante, recorridoVolante));
          },
          onPointerUp: _suelta,
          onPointerCancel: _suelta,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(left: o.dx - _radio, top: o.dy - _radio, child: DibujoVolante(_v, _radio * 2, pisado: _dedo != null)),
            ],
          ),
        ),
      );
    },
  );
}

/// El volante dibujado, girado según [giro].
class DibujoVolante extends StatelessWidget {
  const DibujoVolante(this.giro, this.lado, {super.key, this.pisado = false});
  final double giro, lado;
  final bool pisado;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Transform.rotate(angle: giro * pi * .5, child: CustomPaint(size: Size.square(lado), painter: _PintaVolante(pisado))),
  );
}

class _PintaVolante extends CustomPainter {
  const _PintaVolante(this.pisado);
  final bool pisado;

  @override
  void paint(Canvas k, Size s) {
    final c = s.center(Offset.zero), r = s.width / 2 - 8, a = pisado ? .85 : .6;
    final aro = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .22;
    k
      ..drawCircle(c, r, aro..color = const Color(0xff101620).withValues(alpha: a * .8))
      ..drawCircle(c, r + r * .11, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: a));
    // Los tres rayos y la marca de arriba, para ver cuánto está girado.
    for (final g in const [0.0, pi, pi / 2]) {
      k.drawLine(c, c + Offset.fromDirection(g, r * .9), Paint()
        ..color = Colors.white.withValues(alpha: a * .75)
        ..strokeWidth = r * .13
        ..strokeCap = StrokeCap.round);
    }
    k
      ..drawCircle(c, r * .2, Paint()..color = const Color(0xffff8a1e).withValues(alpha: a))
      ..drawArc(Rect.fromCircle(center: c, radius: r), -pi / 2 - .16, .32, false, aro..color = const Color(0xffff8a1e).withValues(alpha: a));
  }

  @override
  bool shouldRepaint(_PintaVolante o) => o.pisado != pisado;
}
