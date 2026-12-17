import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'dart:ui';

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_objetos.dart' show cargarObjetos;
import 'arte_peinados.dart' show cargarPeinados;
import 'arte_rostro.dart' show ejeX, centroY;
import 'cascos_datos.dart';

/// Los cascos, gorras, sombreros y adornos de la cabeza. Son modelos 3D hechos con
/// tool/cascos.py (con su luz, sus sombras y la sombra que dan en la cara), girados con el
/// mismo ángulo del rostro y guardados como imágenes: aquí solo se cargan y se ponen en su sitio.

final _img = <String, Image>{};

/// Cambia cuando los cascos terminan de cargar, para volver a pintar al personaje.
final cascosListos = ValueNotifier(false);

/// Sin casco: el pelo lo pone el peinado (arte_peinados.dart).
const _sinCasco = {'', 'pelo', 'melena', 'monos'};

/// Nombre del modelo de lo que lleva en la cabeza, o null si no lleva nada.
String? nombreCasco(Atuendo a) => _sinCasco.contains(a.cabeza) ? null : '${a.cabeza}_${_hex(a.cabezaCol)}_${_hex(a.cabezaCol2)}';

String _hex(int k) => (k & 0xffffff).toRadixString(16).padLeft(6, '0');

/// Carga los cascos que falten. Se puede llamar las veces que sea: lo ya cargado no se repite,
/// y una carga que se quedó a medias (por ejemplo, en el reloj falso de una prueba) no
/// bloquea a la siguiente. Si alguno falla, el personaje sale sin él.
/// Carga también los objetos del cuerpo (arte_objetos.dart) y los peinados (arte_peinados.dart).
Future<void> cargarCascos() async {
  if (cascosListos.value) return;
  await Future.wait([
    for (final n in datosCascos.keys)
      if (!_img.containsKey(n)) _leer(n),
    cargarObjetos(),
    cargarPeinados(),
  ]);
  cascosListos.value = true;
}

Future<void> _leer(String n) async {
  try {
    final b = await rootBundle.load('assets/cascos/$n.webp');
    final codec = await instantiateImageCodec(b.buffer.asUint8List(b.offsetInBytes, b.lengthInBytes));
    final im = (await codec.getNextFrame()).image;
    codec.dispose();
    // Otra carga llegó primero.
    if (_img.containsKey(n)) {
      im.dispose();
    } else {
      _img[n] = im;
    }
  } catch (e) {
    debugPrint('Casco $n: $e');
  }
}

/// La misma luz que [Pincel.tono], para una imagen entera: de noche se tiñe de azul.
/// [f] la oscurece (lo que queda del otro lado del cuerpo, en sombra). [neutro]: de día no
/// la entibia (para lo blanco, como las plumas).
ColorFilter filtroLuz(Pincel p, [double f = 1, bool neutro = false]) {
  final l = p.l, b = (1 - l * .6) * 255;
  double m(double noche, double dia) => (noche + ((neutro ? 1 : dia) - noche) * l) * f;
  return ColorFilter.matrix(<double>[
    m(.30, 1), 0, 0, 0, b * .02, //
    0, m(.36, .90), 0, 0, b * .03,
    0, 0, m(.56, .78), 0, b * .07,
    0, 0, 0, 1, 0,
  ]);
}

/// Lo que lleva en la cabeza, sobre el rostro y el peinado.
void dibujarSombrero(Pincel p, Atuendo a, double t) {
  var n = nombreCasco(a);
  if (n == null) return;
  // Un color sin modelo propio: el primero de ese tipo.
  if (!datosCascos.containsKey(n)) n = datosCascos.keys.where((k) => k.startsWith('${a.cabeza}_')).firstOrNull;
  final im = _img[n];
  if (n == null || im == null) return;
  final (x, y, w, h) = datosCascos[n]!;
  p.c.drawImageRect(
    im,
    Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
    Rect.fromLTWH(ejeX + x, centroY - y, w, h),
    Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = filtroLuz(p),
  );
  if (a.cabeza == 'aviador') {
    // La luz de la orejera late.
    final late = .75 + .25 * sin(t * 5);
    p.resplandor(luzAviador.$1 + ejeX, centroY - luzAviador.$2, 11 * late, const Color(0xff5ff0ff).withValues(alpha: .42));
  }
}
