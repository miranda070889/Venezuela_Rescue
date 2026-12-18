/// La imagen con la piel y la ropa de los dos boxeadores (el atlas). Las pieles vienen ya pintadas
/// en assets/boxeo/ (ver herramientas/hornear_boxeo_test.dart): pintarlas en el teléfono gastaba
/// tanta memoria que Android cerraba el juego. Aquí solo se juntan y se pintan los shorts.
library;

import 'dart:async';
import 'dart:ui';

import 'package:flutter/services.dart';

import 'atuendo.dart';
import 'cuerpo.dart';
import 'rostro.dart' show altoCara;

/// Abre una imagen de assets/boxeo/ (de [ancho] píxeles, si se pide).
Future<Image> abrirImagen(String nombre, {int? ancho}) async {
  final datos = await rootBundle.load('assets/boxeo/$nombre.webp');
  final codec = await instantiateImageCodec(Uint8List.sublistView(datos), targetWidth: ancho);
  final im = (await codec.getNextFrame()).image;
  codec.dispose();
  return im;
}

class Pieles {
  Pieles._(this.escala) : ancho = (anchoAtlas * escala).round(), alto = (altoAtlas * escala).round();

  /// Píxeles por punto: 1 en la pelea, la mitad en las fichas.
  final double escala;
  final int ancho, alto;
  late final _px = Uint8List(ancho * alto * 4);

  static const altoPiel = altoCara * 2;

  static Future<Pieles> armar(List<CuerpoBoxeador> dos, {double escala = 1}) async {
    final p = Pieles._(escala);
    // Lo que no lleva dibujo lee de aquí: blanco.
    p._px.fillRange(0, (16 * escala).round() * p.ancho * 4, 255);
    for (final b in dos) {
      p._copiar(await abrirImagen('piel_${b.p.id}', ancho: p.ancho), Offset(0, 16 + b.n * altoPiel));
      await p.corto(b);
    }
    return p;
  }

  final _listo = <Future<void>>[];

  void _copiar(Image im, Offset o) => _listo.add(() async {
    final w = im.width, h = im.height;
    final de = (await im.toByteData())!.buffer.asUint8List();
    im.dispose();
    final x = (o.dx * escala).round(), y = (o.dy * escala).round();
    for (var f = 0; f < h && y + f < alto; f++) {
      final a = ((y + f) * ancho + x) * 4;
      _px.setRange(a, a + w * 4, de, f * w * 4);
    }
  }());

  /// Pinta el short que lleva [b].
  Future<void> corto(CuerpoBoxeador b) async {
    final rec = PictureRecorder(), c = Canvas(rec)..scale(escala);
    pintarShort(c, b.atuendo.corto, b.p.nombre);
    final pic = rec.endRecording();
    final im = await pic.toImage((anchoShort * escala).round(), (altoShort * escala).round());
    pic.dispose();
    _copiar(im, origenShort(b.n));
  }

  Future<Image> imagen() async {
    await Future.wait(_listo);
    _listo.clear();
    final c = Completer<Image>();
    decodeImageFromPixels(_px, ancho, alto, PixelFormat.rgba8888, c.complete);
    return c.future;
  }
}
