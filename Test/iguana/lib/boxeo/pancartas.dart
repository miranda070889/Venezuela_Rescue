/// Los letreros que levanta el público: unos para cada uno de los dos que pelean.
library;

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'motor3d.dart';
import 'peleadores.dart';

class Pancartas {
  Pancartas._(this._im, this.frases) : _pincel = Paint()..shader = ImageShader(_im, TileMode.clamp, TileMode.clamp, _igual, filterQuality: FilterQuality.medium);
  static final _igual = Float64List.fromList(const [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);

  final Image _im;
  final Paint _pincel;

  /// Primero las de uno y después las del otro, intercaladas.
  final List<String> frases;

  static const _ancho = 384.0, _alto = 96.0;

  /// Cuántas hay alrededor del ring: unas dos o tres a la vista.
  static const cuantas = 10;

  static List<String> de(Peleador a, Peleador b) {
    final l = <String>[];
    for (var i = 0; i < max(a.porras.length, b.porras.length); i++) {
      for (final p in [a, b]) {
        if (i < p.porras.length && !l.contains(p.porras[i])) l.add(p.porras[i]);
      }
    }
    return l;
  }

  /// Una imagen pequeña (menos de 1 MB) que se pinta una sola vez, al cargar la pelea.
  static Future<Pancartas> crear(Peleador a, Peleador b) async {
    const papeles = [Color(0xffd8d3c4), Color(0xffd9b548), Color(0xffc9d4dc), Color(0xffd8b9a8)], tintas = [Color(0xff9c1c20), Color(0xff16306e), Color(0xff17181c), Color(0xff14563a)];
    final frases = de(a, b), rec = PictureRecorder(), c = Canvas(rec);
    for (final (i, f) in frases.indexed) {
      c
        ..save()
        ..translate(0, i * _alto);
      final hoja = RRect.fromRectAndRadius(const Rect.fromLTWH(8, 6, _ancho - 16, 74), const Radius.circular(4));
      c
        ..drawRRect(hoja, Paint()..color = papeles[i % papeles.length])
        ..drawRRect(
          hoja.deflate(5),
          Paint()
            ..color = tintas[i % tintas.length]
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
      final p =
          (ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, maxLines: 1))
                ..pushStyle(TextStyle(fontFamily: 'Segoe UI', fontSize: 46, fontWeight: FontWeight.w900, color: tintas[i % tintas.length]))
                ..addText(f))
              .build()
            ..layout(const ParagraphConstraints(width: 900));
      final e = min(1.0, (_ancho - 48) / p.maxIntrinsicWidth);
      c
        ..save()
        ..translate(_ancho / 2, 43)
        ..scale(e)
        ..drawParagraph(p, Offset(-450, -p.height / 2))
        ..restore();
      p.dispose();
      // Las manos de quien la levanta.
      for (final x in const [62.0, _ancho - 62]) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 9, 70, 18, 24), const Radius.circular(7)), Paint()..color = const Color(0xff7d583f));
      }
      c.restore();
    }
    final pic = rec.endRecording(), im = await pic.toImage(_ancho.toInt(), (_alto * frases.length).toInt());
    pic.dispose();
    return Pancartas._(im, frases);
  }

  /// Sobre el público y detrás de todo lo demás. [t]: segundos, para que se muevan un poco.
  void pintar(Canvas c, Camara cam, double t) {
    const r = 8.3, ancho = 1.75, alto = ancho * _alto / _ancho, partes = 3;
    final xy = <double>[], uv = <double>[], idx = <int>[];
    for (var i = 0; i < cuantas; i++) {
      final a = (i + .35 * sin(i * 2.4)) / cuantas * 2 * pi, y = 1.72 + .42 * sin(i * 1.9) + .05 * sin(t * 3.1 + i * 1.7), ladeo = .05 * sin(t * 2.3 + i * 2.9);
      final fila = (i % frases.length) * _alto, n = xy.length ~/ 2;
      final puntos = <double>[], textura = <double>[];
      for (var k = 0; k <= partes; k++) {
        final s = k / partes - .5, b = a + s * ancho / r;
        for (final h in const [0.0, 1.0]) {
          final p = cam.ver(V3(sin(b) * r, y + (h - .5) * alto + s * ancho * ladeo, cos(b) * r));
          if (p == null || p.$3 < .8) break;
          puntos.addAll([p.$1, p.$2]);
          textura.addAll([1 + (k / partes) * (_ancho - 2), fila + 1 + (1 - h) * (_alto - 2)]);
        }
      }
      if (puntos.length != (partes + 1) * 4) continue;
      xy.addAll(puntos);
      uv.addAll(textura);
      for (var k = 0; k < partes; k++) {
        final o = n + k * 2;
        idx.addAll([o, o + 1, o + 2, o + 2, o + 1, o + 3]);
      }
    }
    if (idx.isEmpty) return;
    final v = Vertices.raw(VertexMode.triangles, Float32List.fromList(xy), textureCoordinates: Float32List.fromList(uv), indices: Uint16List.fromList(idx));
    c.drawVertices(v, BlendMode.src, _pincel);
    v.dispose();
  }

  void soltar() => _im.dispose();
}
