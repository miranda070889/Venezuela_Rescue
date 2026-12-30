// La huella de cada pista: si cambia sin querer, dos teléfonos verían caminos distintos.
// flutter test herramientas/huella_pistas_test.dart  (escribe build/rally/huellas.txt)
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/mallas.dart';
import 'package:iguana/rally/mundo.dart';
import 'package:iguana/rally/pista.dart';

int _fnv(Iterable<int> l, [int h = 0x811c9dc5]) {
  for (final b in l) {
    h = (h ^ b) * 0x01000193 & 0xffffffff;
  }
  return h;
}

void main() => test('huellas', () {
  final o = StringBuffer();
  for (final e in etapas) {
    final p = Pista(e), m = Mundo(p);
    var h = _fnv([for (final v in [p.x, p.y, p.z, p.rumbo, p.ancho, p.bordeI, p.bordeD, p.altoI, p.altoD, p.lluvia, p.niebla, p.curva, p.peralte]) ...v.buffer.asUint8List()]);
    h = _fnv([...p.sup, ...p.bioma, ...p.valla, ...p.publico, ...p.bolsa], h);
    for (var t = 0; t < p.trozos; t++) {
      h = _fnv(Float64List.fromList([for (final q in p.obstaculos(t)) ...[q.x, q.y, q.z, q.radio, q.tipo.index.toDouble()]]).buffer.asUint8List(), h);
    }
    final notas = _fnv(p.notas.map((n) => '${n.s} ${n.texto}').join('|').codeUnits);
    var d = 0x811c9dc5;
    for (var t = 0; t < p.trozos + p.trozosCalle * p.cruces.length; t += t < p.trozos ? 3 : 1) {
      d = _fnv(m.armar(t, 0).mensaje.skip((12 + Cosa.values.length) * 4), d); // Sin la cabecera: cambia si se agrega una figura.
    }
    o.writeln('${e.nombre}: $h $notas $d');
  }
  Directory('build/rally').createSync(recursive: true);
  File('build/rally/huellas.txt').writeAsStringSync('$o');
}, timeout: const Timeout(Duration(minutes: 3)));
