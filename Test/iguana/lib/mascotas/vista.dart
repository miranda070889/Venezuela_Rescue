/// Una mascota viva en un recuadro: respira, parpadea, vuela y, cuando se le pide, lanza su poder.
library;

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'arte.dart';
import 'mascotas.dart';

/// Avisa a una [VistaMascota] de que lance su poder.
class Disparador extends ChangeNotifier {
  void lanzar() => notifyListeners();
}

class VistaMascota extends StatefulWidget {
  const VistaMascota({super.key, required this.mascota, this.disparador, this.espejo = false, this.centro = .5, this.suelo = .9, this.llena = .8});
  final Mascota mascota;
  final Disparador? disparador;

  /// Mirando a la izquierda.
  final bool espejo;

  /// Dónde queda su centro (parte del ancho) y el suelo (parte del alto), y cuánto del recuadro llena.
  final double centro, suelo, llena;

  @override
  State<VistaMascota> createState() => _VistaMascotaState();
}

class _VistaMascotaState extends State<VistaMascota> with SingleTickerProviderStateMixin {
  final _t = ValueNotifier(.4);
  late final Ticker _reloj = createTicker((d) => _t.value = .4 + d.inMicroseconds / 1e6);
  double _inicio = -100;

  void _lanzar() {
    _inicio = _t.value;
    // Con las animaciones apagadas se ve un momento del poder, quieto.
    if (!_reloj.isActive) _t.value += duraPoder(widget.mascota) * .6;
  }

  @override
  void initState() {
    super.initState();
    widget.disparador?.addListener(_lanzar);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final quieto = MediaQuery.disableAnimationsOf(context);
    if (quieto && _reloj.isActive) _reloj.stop();
    if (!quieto && !_reloj.isActive) _reloj.start();
  }

  @override
  void didUpdateWidget(VistaMascota v) {
    super.didUpdateWidget(v);
    if (v.disparador != widget.disparador) {
      v.disparador?.removeListener(_lanzar);
      widget.disparador?.addListener(_lanzar);
    }
    if (v.mascota != widget.mascota) _inicio = -100;
  }

  @override
  void dispose() {
    widget.disparador?.removeListener(_lanzar);
    _reloj.dispose();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ClipRect(
      child: CustomPaint(size: Size.infinite, painter: _Pintor(widget, _t, () => _inicio)),
    ),
  );
}

class _Pintor extends CustomPainter {
  _Pintor(this.v, this.t, this.inicio) : super(repaint: t);
  final VistaMascota v;
  final ValueNotifier<double> t;
  final double Function() inicio;

  @override
  void paint(Canvas c, Size s) {
    final caja = cajaMascota(v.mascota);
    final esc = min(s.width * v.llena / caja.width, s.height * v.llena / caja.height);
    final pasado = (t.value - inicio()) / duraPoder(v.mascota);
    c.translate(s.width * v.centro - caja.center.dx * esc * (v.espejo ? -1 : 1), s.height * v.suelo);
    c.scale(v.espejo ? -esc : esc, esc);
    dibujarMascota(c, v.mascota, t.value, accion: pasado >= 0 && pasado < 1 ? 1 - pasado : 0);
  }

  @override
  bool shouldRepaint(_Pintor o) => o.v.mascota != v.mascota || o.v.espejo != v.espejo;
}

/// La portada de Pet Battle en la pantalla de inicio: las mascotas frente a frente.
class PortadaMascotas extends StatelessWidget {
  const PortadaMascotas({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: RadialGradient(center: Alignment(0, -.45), radius: 1.1, colors: [Color(0xff5a3aa8), Color(0xff2a1a58), Color(0xff0e0a22)], stops: [0, .5, 1]),
    ),
    child: FractionallySizedBox(
      alignment: Alignment.topCenter,
      heightFactor: .70,
      // Se pisan un poco, para que quepan grandes.
      child: Stack(
        fit: StackFit.expand,
        children: [
          FractionallySizedBox(alignment: Alignment.centerRight, widthFactor: .6, child: VistaMascota(mascota: mascotas[1], espejo: true, llena: .95, suelo: .93)),
          FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: .62, child: VistaMascota(mascota: mascotas[0], llena: .95, suelo: .97)),
        ],
      ),
    ),
  );
}
