/// El puente con el dibujante nativo (MotorRally.kt): qué se manda y en qué orden.
library;

import 'dart:async';
import 'dart:io' show Directory;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'autos.dart';
import 'mallas.dart';
import 'mundo.dart';

/// Los tamaños de lo que se manda en cada cuadro: los mismos de MotorRally.kt.
const cabCuadro = 44, porAuto = 32, porParticula = 10, porSuelta = 8, maxParticulas = 900, maxSueltas = 48, trozosALaVez = 18;
const _enParticulas = cabCuadro + 5 * porAuto, _enSueltas = _enParticulas + maxParticulas * porParticula;

class Cuadro {
  final f = Float32List(_enSueltas + maxSueltas * porSuelta);
  int _p = 0, _s = 0;
  int get particulas => _p;

  void vaciar() => _p = _s = 0;

  void auto(int k, List<double> v) => f.setAll(cabCuadro + k * porAuto, v);

  /// [clase]: 0 polvo o humo, .1 la nube espesa que queda en el camino, 1 gota o piedrita, 2 chispa, 3 rayo de luz, 4 fuego, 6 huella en el suelo (ahí [r] es la
  /// cuesta y [g] lo oscura o clara que es).
  void particula(double x, double y, double z, double tam, double r, double g, double b, double a, double clase, double giro) {
    if (_p >= maxParticulas) return;
    final i = _enParticulas + _p++ * porParticula;
    f[i] = x;
    f[i + 1] = y;
    f[i + 2] = z;
    f[i + 3] = tam;
    f[i + 4] = r;
    f[i + 5] = g;
    f[i + 6] = b;
    f[i + 7] = a;
    f[i + 8] = clase;
    f[i + 9] = giro;
  }

  void suelta(Cosa c, double x, double y, double z, double giro, double escala, double cabeceo, double tono) {
    if (_s >= maxSueltas) return;
    final i = _enSueltas + _s++ * porSuelta;
    f[i] = x;
    f[i + 1] = y;
    f[i + 2] = z;
    f[i + 3] = giro;
    // Negativa: volteada, para el otro lado.
    f[i + 4] = escala;
    f[i + 5] = escala.abs();
    f[i + 6] = cabeceo;
    f[i + 7] = c.index * 10 + tono;
  }

  void cerrar() {
    f[32] = _p.toDouble();
    f[33] = _s.toDouble();
  }
}

Uint8List _junta(List<int> cabeza, List<Uint8List> resto) {
  final b = BytesBuilder(copy: false)..add(Int32List.fromList(cabeza).buffer.asUint8List());
  resto.forEach(b.add);
  return b.toBytes();
}

Uint8List _bytes(TypedData t) => t.buffer.asUint8List(t.offsetInBytes, t.lengthInBytes);

/// Las mallas y los índices: siempre lo mismo.
List<Uint8List> mensajesDeMallas() {
  Uint8List m(int k, MallaRally x) => _junta([2, k, x.vertices.length ~/ 32, x.indices.length], [x.vertices, _bytes(x.indices)]);
  final i = indicesTrozo();
  return [_junta([4, i.length], [_bytes(i)]), for (final c in Cosa.values) m(c.index, cosa(c)), m(Cosa.values.length, carroceria()), m(Cosa.values.length + 1, rueda()), m(Cosa.values.length + 2, carroceriaEspecial()), for (final x in Modelo.values) m(Cosa.values.length + 3 + x.index, carroceriaDe(x))];
}

Uint8List mensajeDeImagen(int cual, int an, int al, Uint8List rgba) => _junta([3, cual, an, al], [rgba]);
final mensajeOlvidar = _junta([5], const []);

/// La placa de atrás, con el apodo. [negra]: sin marco ni color, con las letras grises en relieve.
Future<Uint8List> mensajeDePlaca(int auto, String apodo, int color, {String? letra, bool negra = false}) async {
  const an = 256.0, al = 73.0;
  final g = ui.PictureRecorder(), c = ui.Canvas(g);
  c.drawRect(const ui.Rect.fromLTWH(0, 0, an, al), ui.Paint()..color = const ui.Color(0xff0b0c10));
  c.drawRRect(ui.RRect.fromRectAndRadius(const ui.Rect.fromLTWH(4, 4, an - 8, al - 8), const ui.Radius.circular(9)), ui.Paint()..color = ui.Color(negra ? 0xff15161a : 0xfff4f1e6));
  if (!negra) {
    c.drawRect(const ui.Rect.fromLTWH(12, 10, 9, al - 20), ui.Paint()..color = ui.Color(color));
    c.drawRect(const ui.Rect.fromLTWH(an - 21, 10, 9, al - 20), ui.Paint()..color = ui.Color(color));
  }
  final t = apodo.toUpperCase();
  void letras(int tinta, double dx, double dy) {
    final b = ui.ParagraphBuilder(ui.ParagraphStyle(textAlign: ui.TextAlign.center, maxLines: 1, fontSize: 265 / t.length.clamp(6, 16), fontWeight: ui.FontWeight.w900))
      ..pushStyle(ui.TextStyle(fontFamily: letra, color: ui.Color(tinta), fontWeight: ui.FontWeight.w900))
      ..addText(t);
    final p = b.build()..layout(const ui.ParagraphConstraints(width: an - 44));
    c.drawParagraph(p, ui.Offset(22 + dx, (al - p.height) / 2 + dy));
  }

  if (negra) {
    // El relieve: la sombra abajo a la derecha, el filo claro arriba a la izquierda, y encima la letra.
    letras(0xff000000, 3, 3.5);
    letras(0xff4a4d54, 1.5, 1.8);
    letras(0xffd2d5da, -1.5, -1.6);
    letras(0xff8b8f97, 0, 0);
  } else {
    letras(0xff111318, 0, 0);
  }
  final im = await g.endRecording().toImage(an.toInt(), al.toInt());
  final d = (await im.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  im.dispose();
  // El quinto auto es el fantasma: su placa y su pintura van de últimas (ver MotorRally.kt).
  return mensajeDeImagen(auto > 3 ? 10 : 2 + auto, an.toInt(), al.toInt(), d.buffer.asUint8List());
}

/// La pintura del auto [auto], si es uno de los que tienen nombre.
Future<Uint8List> mensajeDePintura(int auto, Modelo m) => mensajeDeRecurso(auto > 3 ? 11 : 6 + auto, m.pintura);

/// Las texturas, abiertas a su tamaño.
Future<Uint8List> mensajeDeRecurso(int cual, String ruta) async {
  final d = await rootBundle.load(ruta);
  final c = await ui.instantiateImageCodec(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes)), im = (await c.getNextFrame()).image;
  final p = (await im.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!;
  final m = mensajeDeImagen(cual, im.width, im.height, p.buffer.asUint8List());
  im.dispose();
  c.dispose();
  return m;
}

/// Donde se dibuja y suena: el teléfono, o nada (en las pruebas).
abstract class Motor {
  /// [light]: lo mínimo, si así se escogió en el menú. [ultra]: además, el auto con una pintura más simple.
  Future<int?> abrir(int an, int al, {bool liviano = false, bool light = false, bool ultra = false});

  /// Si es un teléfono sencillo, que ya está dibujando con el modo liviano; y para pasarse a él en plena carrera.
  Future<bool> basico() async => false;
  void alivia() {}
  void poner(Uint8List mensaje);
  void cuadro(Cuadro c);

  /// Cambia el tamaño de lo que se dibuja (menos puntos: más rápido).
  void tamano(int an, int al);

  /// Un sonido suelto, y los que no paran ([ritmo]: qué tan agudo).
  void suena(String cual, double fuerza);
  /// Van todos juntos, en un solo envío: [sonidos] trae el nombre, la fuerza y el ritmo de cada uno.
  void siguen(List<(String, double, double)> sonidos);

  /// La voz del copiloto (la del teléfono): calla lo que estuviera diciendo.
  void dice(String frase) {}

  /// Cuadros dibujados en el último segundo, y ms que cuesta cada uno.
  Future<(double, double)> medir();
  Future<void> cerrar();
}

class MotorNativo implements Motor {
  static const _ordenes = MethodChannel('rally/ordenes');
  static const _datos = BasicMessageChannel<ByteData?>('rally/datos', BinaryCodec());
  static const _cuadros = BasicMessageChannel<ByteData?>('rally/cuadros', BinaryCodec());

  @override
  Future<int?> abrir(int an, int al, {bool liviano = false, bool light = false, bool ultra = false}) => _ordenes.invokeMethod<int>('abrir', {'an': an, 'al': al, 'liviano': liviano, 'light': light, 'ultra': ultra});
  @override
  Future<bool> basico() async => await _ordenes.invokeMethod<bool>('basico') ?? false;
  @override
  void alivia() => unawaited(_ordenes.invokeMethod<void>('alivia'));
  @override
  void poner(Uint8List m) => unawaited(_datos.send(m.buffer.asByteData(m.offsetInBytes, m.lengthInBytes)));
  @override
  void tamano(int an, int al) => unawaited(_ordenes.invokeMethod<void>('tamano', {'an': an, 'al': al}));
  @override
  void cuadro(Cuadro c) => unawaited(_cuadros.send(c.f.buffer.asByteData()));
  @override
  void suena(String cual, double fuerza) => unawaited(_ordenes.invokeMethod<void>('suena', {'cual': cual, 'fuerza': fuerza.clamp(0.0, 1.0)}));
  @override
  void siguen(List<(String, double, double)> sonidos) => unawaited(_ordenes.invokeMethod<void>('siguen', [for (final (cual, fuerza, ritmo) in sonidos) ...[cual, fuerza.clamp(0.0, 1.0), ritmo.clamp(.5, 2.0)]]));
  @override
  void dice(String frase) => unawaited(_ordenes.invokeMethod<void>('dice', {'frase': frase}));
  @override
  Future<(double, double)> medir() async {
    final m = await _ordenes.invokeListMethod<double>('medir') ?? const [0.0, 0.0];
    return (m[0], m[1]);
  }

  @override
  Future<void> cerrar() => _ordenes.invokeMethod<void>('cerrar');
}

/// La carpeta de este juego en el teléfono, donde quedan los récords. Null: no hay.
Future<Directory?> carpetaDelJuego() async {
  final d = await const MethodChannel('rally/ordenes').invokeMethod<String>('carpeta');
  return d == null ? null : Directory(d);
}
