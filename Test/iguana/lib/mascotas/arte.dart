/// Dibuja cualquier mascota, con lo que la rodea y con su poder. Es lo único que necesitan saber las pantallas.
library;

import 'dart:math';
import 'dart:ui';

import 'arte_drago.dart';
import 'arte_exodia.dart';
import 'mascotas.dart';
import 'pincel.dart';

/// Lo que ocupa [m] quieta, con el suelo en y = 0 y mirando a la derecha.
Rect cajaMascota(Mascota m) => switch (m.id) {
  'drago' => cajaDrago.shift(const Offset(0, _vueloDrago)),
  _ => cajaExodia,
};

/// Los segundos que tarda en lanzar su poder.
double duraPoder(Mascota m) => m.id == 'drago' ? 1.5 : 1.7;

/// Lo alto que vuela Drago sobre el suelo.
const _vueloDrago = -16.0;

/// [m] con el suelo en (0,0), mirando a la derecha. [t] son los segundos que lleva en pantalla (respira,
/// parpadea, vuela) y [accion] baja de 1 a 0 mientras lanza su poder. Con [lanza] en false hace el gesto
/// pero no sale nada; [alcance] es lo lejos que está el rival y [fuerza] agranda lo que lanza.
void dibujarMascota(Canvas c, Mascota m, double t, {double accion = 0, bool lanza = true, double alcance = 190, double fuerza = 1}) {
  final p = Pincel(c);
  switch (m.id) {
    case 'drago':
      final flota = sin(t * 1.7) * 4;
      _sombra(c, -8, 40 - flota);
      c.save();
      c.translate(0, _vueloDrago + flota);
      dibujarAuraDrago(c, t, fuerza: 1 + accion * .8);
      dibujarDrago(p, aleteo: t * 2.4 % 1, accion: accion, t: t);
      dibujarAlientoDrago(c, t, accion > 0 ? 1 - accion : (t % 3.2) / 1.1, fuerte: accion);
      // La bocanada sale disparada hacia el rival.
      final k = accion > 0 ? (1 - accion - .3) / .7 : 0.0;
      if (k > 0 && lanza) {
        c.translate(bocaDrago.dx + 14 + k * (alcance - bocaDrago.dx - 14), bocaDrago.dy + k * 14);
        c.scale(fuerza);
        dibujarGasDrago(c, t);
      }
      c.restore();
    default:
      final k = accion > 0 ? 1 - accion : 0.0;
      _sombra(c, 0, 66);
      dibujarAuraExodia(p, t, frente: false, fuerza: 1 + accion);
      dibujarExodia(p, accion: accion, t: t);
      dibujarAuraExodia(p, t, frente: true, fuerza: 1 + accion);
      if (lanza) dibujarTemblorExodia(p, t, (k - .5) / .5, alcance: alcance, fuerza: fuerza);
  }
}

void _sombra(Canvas c, double x, double ancho) =>
    c.drawOval(Rect.fromCenter(center: Offset(x, 1), width: ancho * 2, height: ancho * .28), Paint()..color = const Color(0x66000000));
