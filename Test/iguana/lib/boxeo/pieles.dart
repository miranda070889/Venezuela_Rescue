/// La imagen con la piel y la ropa de los dos boxeadores (el atlas). Las pieles vienen ya pintadas
/// en assets/boxeo/ (ver herramientas/hornear_boxeo_test.dart): pintarlas en el teléfono gastaba
/// tanta memoria que Android cerraba el juego. Aquí solo se juntan y se pinta lo que lleva puesto
/// cada uno: short, guantes, medias, zapatos, vendas y tatuajes.
library;

import 'dart:async';
import 'dart:math' show min;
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
  Pieles._(this.escala, {bool tres = false}) : ancho = (anchoAtlas * escala).round(), alto = ((tres ? altoAtlasTres : altoAtlas) * escala).round();

  /// Píxeles por punto: 1 en la pelea, la mitad en las fichas.
  final double escala;
  final int ancho, alto;
  late final _px = Uint8List(ancho * alto * 4);

  static const altoPiel = altoCara * 2;

  /// Con tres boxeadores el atlas es más alto (ver [altoAtlasTres]): [escala] tiene que dejarlo dentro
  /// de lo que aguanta cualquier teléfono (4096 píxeles).
  static Future<Pieles> armar(List<CuerpoBoxeador> dos, {double escala = 1}) async {
    final p = Pieles._(escala, tres: dos.any((b) => b.n >= 2));
    // Lo que no lleva dibujo lee de aquí: blanco.
    p._px.fillRange(0, (16 * escala).round() * p.ancho * 4, 255);
    for (final b in dos) {
      final im = await abrirImagen('piel_${b.p.id}', ancho: p.ancho);
      p._poner((await im.toByteData())!.buffer.asUint8List(), Offset(0, origenTorso(b.n).dy), im.width, im.height);
      im.dispose();
      // La piel sin nada encima: de aquí se parte cada vez que cambia de tatuaje o de venda.
      p._limpia[b.n] = (p._leer(origenTorso(b.n), _lado), p._leer(origenBrazo(b.n), _lado), p._espalda(b));
      await p.vestir(b);
    }
    return p;
  }

  static const _lado = Size(ladoTorso, ladoTorso);

  /// Por boxeador: su torso, su brazo y su pedazo de espalda, sin tatuajes ni vendas.
  final _limpia = <int, (Uint8List, Uint8List, Uint8List)>{};

  int _e(double v) => (v * escala).round();

  /// Copia [de] ([w] x [h] píxeles) en [o] (puntos del atlas).
  void _poner(Uint8List de, Offset o, int w, int h) {
    final x = _e(o.dx), y = _e(o.dy);
    for (var f = 0; f < h && y + f < alto; f++) {
      final a = ((y + f) * ancho + x) * 4;
      _px.setRange(a, a + w * 4, de, f * w * 4);
    }
  }

  Uint8List _leer(Offset o, Size t) {
    final x = _e(o.dx), y = _e(o.dy), w = _e(t.width), h = _e(t.height), a = Uint8List(w * h * 4);
    for (var f = 0; f < h; f++) {
      final de = ((y + f) * ancho + x) * 4;
      a.setRange(f * w * 4, (f + 1) * w * 4, _px, de);
    }
    return a;
  }

  /// La piel del torso que queda debajo del pedazo de espalda, punto por punto.
  Uint8List _espalda(CuerpoBoxeador b) {
    final w = _e(anchoEspalda), h = _e(altoEspalda), a = Uint8List(w * h * 4);
    // El borde del pedazo es el del dibujo: los vértices leen tres puntos más adentro.
    final mx = 3 * escala, my = 3 * escala;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final q = b.pielDeEspalda(((x + .5 - mx) / (w - 2 * mx)).clamp(0.0, 1.0), ((y + .5 - my) / (h - 2 * my)).clamp(0.0, 1.0));
        final fx = q.dx * escala - .5, fy = q.dy * escala - .5, x0 = fx.floor(), y0 = fy.floor(), u = fx - x0, v = fy - y0;
        final i = (y0 * ancho + x0) * 4, j = (y * w + x) * 4;
        for (var k = 0; k < 4; k++) {
          a[j + k] = ((_px[i + k] * (1 - u) + _px[i + 4 + k] * u) * (1 - v) + (_px[i + ancho * 4 + k] * (1 - u) + _px[i + ancho * 4 + 4 + k] * u) * v).round();
        }
      }
    }
    return a;
  }

  /// Pinta con [f] un pedazo de [t] puntos y lo pone en [o]. Con [encima], lo que quede
  /// transparente deja ver lo que había.
  Future<void> _pintar(Offset o, Size t, void Function(Canvas) f, {bool encima = false}) async {
    final rec = PictureRecorder(), c = Canvas(rec)..scale(escala);
    f(c);
    final pic = rec.endRecording(), w = _e(t.width), h = _e(t.height);
    final im = await pic.toImage(w, h);
    pic.dispose();
    final de = (await im.toByteData())!.buffer.asUint8List();
    im.dispose();
    if (!encima) return _poner(de, o, w, h);
    final x = _e(o.dx), y = _e(o.dy);
    for (var fila = 0; fila < h; fila++) {
      var a = ((y + fila) * ancho + x) * 4, d = fila * w * 4;
      for (var k = 0; k < w; k++, a += 4, d += 4) {
        final alfa = de[d + 3];
        if (alfa == 0) continue;
        // Los colores ya vienen multiplicados por su transparencia.
        for (var e = 0; e < 3; e++) {
          _px[a + e] = de[d + e] + _px[a + e] * (255 - alfa) ~/ 255;
        }
      }
    }
  }

  /// Pinta todo lo que lleva puesto [b]: el short, los guantes, las piernas con sus medias y sus
  /// zapatos, y sobre la piel, los tatuajes y las vendas.
  Future<void> vestir(CuerpoBoxeador b) async {
    final n = b.n, a = b.atuendo;
    final (torso, brazo, espalda) = _limpia[n]!;
    final lado = _e(ladoTorso);
    _poner(torso, origenTorso(n), lado, lado);
    _poner(brazo, origenBrazo(n), lado, lado);
    _poner(brazo, origenBrazoI(n), lado, lado);
    _poner(espalda, origenEspalda(n), _e(anchoEspalda), _e(altoEspalda));
    final mono = a.largo;
    await _pintar(origenShort(n), const Size(anchoShort, altoShort), (c) => mono != null ? pintarMono(c, mono) : pintarShort(c, a.corto, b.p.nombre, lema: b.p.lema, ajustado: b.p.mujer));
    // La ropa de la calle: con ella la malla va en blanco (ver CuerpoBoxeador.vestir), así que la
    // piel que queda a la vista toma aquí su color.
    if (a.tapaTorso) {
      b.p.mujer ? await _pintar(origenTorso(n), _lado, b.pintarPielTorso, encima: true) : _multiplicar(origenTorso(n), _lado, b.pielTono);
      await _pintar(origenTorso(n), _lado, b.pintarCamisa, encima: true);
    } else if (b.p.mujer) {
      await _pintar(origenTorso(n), _lado, b.pintarCamiseta, encima: true);
    }
    for (final o in [origenBrazo(n), origenBrazoI(n)]) {
      if (a.tapaBrazos) {
        b.p.mujer ? await _pintar(o, _lado, b.pintarPielBrazo) : _multiplicar(o, _lado, b.pielTono);
        await _pintar(o, _lado, b.pintarMangaCamisa, encima: true);
      } else if (b.p.mujer) {
        // Con la guardacamisa, los brazos al aire.
        await _pintar(o, _lado, a.tapaTorso ? b.pintarPielBrazo : b.pintarManga);
      }
    }
    await _pintar(origenGuante(n), const Size(ladoGuante, ladoGuante), (c) => pintarGuante(c, a));
    // También sin cabezal: al ponérselo, la malla cambia antes de que se pinte lo nuevo.
    await _pintar(origenCabezal(n), const Size(anchoCabezal, altoCabezal), (c) => pintarCabezal(c, a));
    for (final l in const [0, 1]) {
      final lugar = l == 0 ? Lugar.piernaIzq : Lugar.piernaDer;
      await _pintar(origenPierna(n, l), const Size(anchoPierna, altoPierna), (c) => pintarPierna(c, a, b.colorPiel, venda: a.venda(l == 0 ? vendaPiernaI : vendaPiernaD), lleva: a.tatuado(lugar) ? a.tatuaje : 0, vello: b.p.velloPiernas, semilla: l));
      if (!b.adornaBrazo(l)) continue;
      final o = l == 0 ? origenBrazoI(n) : origenBrazo(n);
      if (b.degradeVenda(l) case (final v0, final v1)) _degrade(o, v0, v1, b.pielTono);
      await _pintar(o, _lado, (c) => b.pintarAdornoBrazo(c, l), encima: true);
    }
    if (b.adornaTorso) await _pintar(origenTorso(n), _lado, b.pintarAdornoTorso, encima: true);
    await _pintar(origenSangre(n), const Size(anchoEspalda, altoEspalda), pintarSangre);
    if (b.tatuajeEspalda) await _pintar(origenEspalda(n), const Size(anchoEspalda, altoEspalda), b.pintarAdornoEspalda, encima: true);
  }

  /// Multiplica el pedazo [t] en [o] por el color [k]: la piel del dibujo, que es gris, queda con
  /// su color, como cuando lo pone la malla.
  void _multiplicar(Offset o, Size t, (double, double, double) k) {
    final x = _e(o.dx), y = _e(o.dy), w = _e(t.width), h = _e(t.height), s = [k.$1, k.$2, k.$3];
    for (var f = 0; f < h; f++) {
      var a = ((y + f) * ancho + x) * 4;
      for (var i = 0; i < w; i++, a += 4) {
        for (var e = 0; e < 3; e++) {
          _px[a + e] = min(255, (_px[a + e] * s[e]).round());
        }
      }
    }
  }

  /// Entre la última fila de piel y la primera de la venda, la malla va del color de la piel al
  /// blanco: el dibujo se oscurece a la inversa para que ahí siga viéndose piel.
  void _degrade(Offset o, double v0, double v1, (double, double, double) piel) {
    final x = _e(o.dx), y = _e(o.dy), w = _e(ladoTorso), y0 = _e(v0 * ladoTorso), y1 = _e(v1 * ladoTorso);
    final s = [piel.$1, piel.$2, piel.$3];
    for (var f = y0; f < y1; f++) {
      final t = (f + .5 - y0) / (y1 - y0);
      for (var e = 0; e < 3; e++) {
        final k = s[e] / (s[e] + (1 - s[e]) * t);
        var a = ((y + f) * ancho + x) * 4 + e;
        for (var i = 0; i < w; i++, a += 4) {
          _px[a] = (_px[a] * k).round();
        }
      }
    }
  }

  Future<Image> imagen() {
    final c = Completer<Image>();
    decodeImageFromPixels(_px, ancho, alto, PixelFormat.rgba8888, c.complete);
    return c.future;
  }
}
