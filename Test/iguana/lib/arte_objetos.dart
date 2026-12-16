import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'dart:ui';

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_cascos.dart' show filtroLuz;
import 'objetos_datos.dart';

/// Lo que el héroe lleva en el cuerpo y se ve en 3D: zapatos, guantes, bolsos, alas, espadas y
/// el pergamino. Son modelos hechos con tool/objetos.py (con su luz y sus sombras, mirados con
/// el mismo giro del cuerpo) y guardados como imágenes: aquí se cargan y se ponen en su sitio.
/// Si una imagen falta (o no ha cargado), el que llama dibuja la versión plana de siempre.

final _img = <String, Image>{};
var _cargados = false;

/// Carga las imágenes que falten (la llama cargarCascos).
Future<void> cargarObjetos() async {
  if (_cargados) return;
  await Future.wait([
    for (final n in datosObjetos.keys)
      if (!_img.containsKey(n)) _leer(n),
  ]);
  _cargados = true;
}

Future<void> _leer(String n) async {
  try {
    final b = await rootBundle.load('assets/objetos/$n.webp');
    final codec = await instantiateImageCodec(b.buffer.asUint8List(b.offsetInBytes, b.lengthInBytes));
    final im = (await codec.getNextFrame()).image;
    codec.dispose();
    if (_img.containsKey(n)) {
      im.dispose();
    } else {
      _img[n] = im;
    }
  } catch (e) {
    debugPrint('Objeto $n: $e');
  }
}

String _hex(int k) => (k & 0xffffff).toRadixString(16).padLeft(6, '0');

/// Dibuja el objeto [n] con su origen en [en], girado [giro] (radianes). [f] lo oscurece (el
/// lado de atrás del cuerpo) y [alfa] lo transparenta. Con [propia] es luz propia: no se
/// apaga de noche; con [neutro], de día no se entibia (lo blanco). Devuelve false si no está
/// cargado.
bool dibujarObjeto(Pincel p, String? n,
    {Offset en = Offset.zero, double giro = 0, double escala = 1, double f = 1, double alfa = 1, BlendMode modo = BlendMode.srcOver, bool propia = false, bool neutro = false}) {
  final im = _img[n], d = datosObjetos[n];
  if (im == null || d == null) return false;
  final (x, y, w, h) = d;
  final c = p.c;
  final mueve = en != Offset.zero || giro != 0 || escala != 1;
  if (mueve) {
    c
      ..save()
      ..translate(en.dx, en.dy)
      ..rotate(giro)
      ..scale(escala);
  }
  c.drawImageRect(
    im,
    Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
    Rect.fromLTWH(x, -y, w, h),
    Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = propia ? null : filtroLuz(p, f, neutro)
      ..blendMode = modo
      ..color = Color.fromRGBO(0, 0, 0, alfa),
  );
  if (mueve) c.restore();
  return true;
}

/// Hay imagen para [n].
bool hayObjeto(String? n) => _img.containsKey(n);

// ---------------------------------------------------------------- Nombres

/// Botas: con correas y hebillas cuando van con el pantalón del explorador (o el de parches),
/// y con la luz en la suela si además son de la exploradora.
String nombreZapato(Atuendo a) {
  if (a.bota) {
    final correas = a.corte == 'explorador' || a.corte == 'parches';
    return '${correas ? (a.botaLuz ? 'botaluz' : 'botacorrea') : 'bota'}_${_hex(a.zapato)}';
  }
  return '${a.baleta ? 'baleta' : 'tenis'}_${_hex(a.zapato)}';
}

String? nombreGuante(Atuendo a) => a.guante == null ? null : 'guante_${_hex(a.guante!)}';

/// El bolso, la cartera o lo que lleve en la espalda. Las alas de cristal ('alas') son el
/// tanque: las alas van dibujadas aparte.
String? nombreBolso(Atuendo a) => switch (a.bolso) {
  'alas' => 'tanque_0',
  'tecno' || 'morral' || 'cohete' || 'tejido' || 'cartera' || 'dorada' || 'corazon' => '${a.bolso}_${_hex(a.bolsoCol)}',
  'espadas' || 'pergamino' => '${a.bolso}_0',
  _ => null,
};

/// Cuadros del aleteo de las alas de ángel.
const cuadrosAngel = 16;

String cuadroAngel(int i) => 'angel_${(i % cuadrosAngel).toString().padLeft(2, '0')}';

/// Las imágenes que usa este atuendo (para la prueba que arma la lista de tool/objetos.py).
Set<String> objetosDe(Atuendo a) => {
  nombreZapato(a),
  ?nombreGuante(a),
  ?nombreBolso(a),
  if (a.bolso == 'pergamino') 'pergamino_1',
  if (a.bolso == 'angel') for (var i = 0; i < cuadrosAngel; i++) cuadroAngel(i),
  if (a.arma == 'guante') 'guantelete_0',
};
