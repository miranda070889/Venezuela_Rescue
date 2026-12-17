import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_rostro.dart' show ejeX, centroY, cabezaTapada;
import 'peinados_datos.dart';

/// El pelo de los héroes. Cada peinado son miles de hebras modeladas en 3D con
/// tool/peinados.py (con sus mechones, ondas, rizos, pelitos sueltos, sombra propia y el brillo
/// del pelo), vistas con el mismo ángulo de la cara y guardadas como imágenes sin color: aquí se
/// tiñen con el color de pelo elegido y se ponen en su sitio.
///
/// Cada peinado va en capas: 'atras' (detrás del cuerpo: melenas y trenzas), 'lejos' (lo del
/// otro lado, detrás de la cara), 'arriba' (sobre la cara) y 'cola' (la cola de caballo). Con
/// algo en la cabeza que la tape se usa la versión '_t', sin el pelo que queda dentro del casco.

final _img = <String, Image>{};

/// Carga las capas que falten (la llama cargarCascos). Si alguna falla, sale sin ella.
Future<void> cargarPeinados() => Future.wait([
  for (final n in datosPeinados.keys)
    if (!_img.containsKey(n)) _leer(n),
]);

Future<void> _leer(String n) async {
  try {
    final b = await rootBundle.load('assets/peinados/$n.webp');
    final codec = await instantiateImageCodec(b.buffer.asUint8List(b.offsetInBytes, b.lengthInBytes));
    final im = (await codec.getNextFrame()).image;
    codec.dispose();
    if (_img.containsKey(n)) {
      im.dispose();
    } else {
      _img[n] = im;
    }
  } catch (e) {
    debugPrint('Peinado $n: $e');
  }
}

/// El color del pelo sobre la imagen: rojo = luz difusa (hasta 1,6 veces el color), verde =
/// brillo blanco, azul = brillo teñido con el color aclarado. Encima, la luz del día o de la
/// noche, como [Pincel.tono].
ColorFilter _tinte(Pincel p, int pelo) {
  final k = Color(pelo | 0xff000000), l = p.l, b = (1 - l * .6) * 255;
  double m(double noche, double dia) => noche + (dia - noche) * l;
  final luz = [m(.30, 1), m(.36, .90), m(.56, .78)], base = [b * .02, b * .03, b * .07];
  final col = [k.r, k.g, k.b];
  return ColorFilter.matrix(<double>[
    for (var i = 0; i < 3; i++) ...[luz[i] * col[i] * 1.6, luz[i] * .9, luz[i] * min(1.0, col[i] * 1.15 + .3), 0, base[i]],
    0, 0, 0, 1, 0,
  ]);
}

/// Un punto del peinado (ver datosAnclas) en el dibujo del héroe.
Offset? _ancla(String n) {
  final a = datosAnclas[n];
  return a == null ? null : Offset(ejeX + a.$1, centroY - a.$2);
}

/// Dibuja una capa; con [mece] se inclina desde [ancla] (el pelo que cuelga se va hacia atrás
/// al correr). Devuelve si había algo que dibujar.
bool _capa(Pincel p, Atuendo a, String capa, {double mece = 0, Offset? ancla}) {
  final n = '${a.peinado}_$capa${cabezaTapada(a) ? '_t' : ''}';
  final d = datosPeinados[n], im = _img[n];
  if (d == null || im == null) return false;
  final c = p.c;
  final (x, y, w, h) = d;
  if (ancla != null && mece != 0) {
    c
      ..save()
      ..translate(ancla.dx, ancla.dy)
      ..skew(mece, 0)
      ..translate(-ancla.dx, -ancla.dy);
  }
  c.drawImageRect(
    im,
    Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
    Rect.fromLTWH(ejeX + x, centroY - y, w, h),
    Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = _tinte(p, a.pelo),
  );
  if (ancla != null && mece != 0) c.restore();
  return true;
}

/// Dónde queda [o] después de inclinar desde [ancla].
Offset _inclinado(Offset o, Offset ancla, double mece) => Offset(o.dx + (o.dy - ancla.dy) * mece, o.dy);

/// Cuánto se va hacia atrás lo que cuelga: con el viento al correr, y un vaivén suave.
double _mece(double correr, double t, [double f = 1]) => (-.2 * correr - sin(t * 7) * .045 * correr - sin(t * 2.3) * .012) * f;

/// Lo que va detrás del cuerpo: la melena larga y la trenza.
void dibujarPeinadoAtras(Pincel p, Atuendo a, {required double correr, required double t}) {
  final nuca = _ancla('${a.peinado}_nuca');
  final mece = _mece(correr, t);
  if (!_capa(p, a, 'atras', mece: mece, ancla: nuca)) return;
  final lazo = _ancla('${a.peinado}_lazo');
  if (a.peinado == 'trenza' && lazo != null && nuca != null) {
    final o = _inclinado(lazo, nuca, mece);
    p.bola(o.dx, o.dy, 3.2, 2.6, 0xe0408a);
  }
}

/// El pelo del otro lado que asoma detrás de la cara (va antes que ella).
void dibujarPeinadoLejos(Pincel p, Atuendo a) => _capa(p, a, 'lejos');

/// La coronilla, el flequillo y los mechones que caen sobre la cara (debajo del sombrero, si
/// lleva). La cola de caballo va aquí, por encima de la mochila: así se ve caer entera.
void dibujarPeinadoArriba(Pincel p, Atuendo a, double t, {double correr = 0}) {
  final lazo = _ancla('${a.peinado}_lazo');
  if (a.peinado == 'cola') _capa(p, a, 'cola', mece: _mece(correr, t, 1.3), ancla: lazo);
  _capa(p, a, 'arriba');
  if (a.peinado == 'cola' && lazo != null && !cabezaTapada(a)) {
    p.bola(lazo.dx, lazo.dy, 3.6, 4.4, 0xe0408a);
    p.c.drawArc(
      Rect.fromCenter(center: lazo, width: 5, height: 6),
      -1.2,
      2.4,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0x66ffffff),
    );
  }
}
