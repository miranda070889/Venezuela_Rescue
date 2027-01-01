/// El fantasma: todo lo que hizo un auto en una pista, diez veces por segundo, para volver a verlo. Se anota en memoria
/// mientras se corre (catorce números por vez) y se guarda después de la meta.
library;

import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:math';
import 'dart:typed_data';

import 'fisica.dart';
import 'pista.dart';
import 'reglas.dart';

/// Cada cuántos pasos de la física se anota, y lo que ocupa cada anotación.
const _cada = 6, _ancho = 14;

/// Lo que va anotando mientras se corre. Lo de cada vez: lo que avanzó en x, y, z (cm), el rumbo (milésimas), el volante,
/// las señales (freno 1, aire 2, turbo 4, motor en rojo 8, explotado 16, y de 32 en adelante el caucho reventado más uno), el daño, lo sucio; y en cuántos de los seis pasos apretó gas, freno, izquierda y
/// derecha: con eso se puede estudiar cómo maneja.
class Grabador {
  final _d = ByteData(((topeEtapa + 5) * 60).ceil() ~/ _cada * _ancho);
  int _pasos = 0, _n = 0, _x = 0, _y = 0, _z = 0, _gas = 0, _freno = 0, _izq = 0, _der = 0;

  /// Después de cada paso de la carrera, desde la salida.
  void paso(Auto a, Mandos m) {
    if (m.acelera) _gas++;
    if (m.frena) _freno++;
    if (m.giro < -.2) _izq++;
    if (m.giro > .2) _der++;
    if (_pasos++ % _cada == 0) _anota(a);
  }

  void _anota(Auto a) {
    final o = _n * _ancho;
    if (o + _ancho > _d.lengthInBytes) return;
    int corre(double v, int de) => ((v * 100).round() - de).clamp(-32767, 32767);
    final dx = corre(a.x, _n == 0 ? 0 : _x), dy = corre(a.y, _n == 0 ? 0 : _y), dz = corre(a.z, _n == 0 ? 0 : _z);
    _x += dx;
    _y += dy;
    _z += dz;
    _d
      ..setInt16(o, dx)
      ..setInt16(o + 2, dy)
      ..setInt16(o + 4, dz)
      ..setInt16(o + 6, (((a.rumbo + pi) % (2 * pi) - pi) * 1000).round())
      ..setInt8(o + 8, (a.volante * 100).round().clamp(-127, 127))
      ..setUint8(o + 9, (a.frenando ? 1 : 0) | (a.enAire ? 2 : 0) | (a.turbo > 0 ? 4 : 0) | (a.enRojo ? 8 : 0) | (a.fundido ? 16 : 0) | (a.reventado + 1) << 5)
      ..setUint8(o + 10, a.dano[0] | a.dano[1] << 2 | a.dano[2] << 4 | a.dano[3] << 6)
      ..setUint8(o + 11, (a.suciedad * 100).round().clamp(0, 255))
      ..setUint8(o + 12, _gas | _freno << 4)
      ..setUint8(o + 13, _izq | _der << 4);
    _gas = _freno = _izq = _der = 0;
    _n++;
  }

  /// Lo que va hasta ahora, a su velocidad de verdad: para la repetición.
  Fantasma cinta() => Fantasma('', Color4.values.first, max(1, (_pasos * 1000 / 60).round()), max(1, _pasos), Uint8List.sublistView(_d, 0, _n * _ancho));

  /// Lo guardado hasta la meta, con el tiempo que hizo [ms]. [mas]: lo demás que convenga saber de quien lo hizo.
  Fantasma cierra(int ms, Auto a, {required String nombre, required Color4 color, Map<String, Object?> mas = const {}}) {
    _anota(a);
    return Fantasma(nombre, color, ms, _pasos, Uint8List.sublistView(_d, 0, _n * _ancho), mas);
  }
}

class Fantasma {
  Fantasma(this.nombre, this.color, this.ms, this.pasos, Uint8List datos, [this.mas = const {}]) : _d = Uint8List.fromList(datos) {
    final b = ByteData.sublistView(_d);
    var x = 0, y = 0, z = 0;
    _n = _d.length ~/ _ancho;
    _px = Float64List(_n);
    _py = Float64List(_n);
    _pz = Float64List(_n);
    for (var k = 0; k < _n; k++) {
      _px[k] = (x += b.getInt16(k * _ancho)) / 100;
      _py[k] = (y += b.getInt16(k * _ancho + 2)) / 100;
      _pz[k] = (z += b.getInt16(k * _ancho + 4)) / 100;
    }
  }
  final String nombre;
  final Color4 color;

  /// El tiempo que hizo, y en cuántos pasos de la física.
  final int ms, pasos;
  final Map<String, Object?> mas;
  final Uint8List _d;
  late final int _n;
  late final Float64List _px, _py, _pz;

  Map<String, Object?> aMapa() => {...mas, 't': ms, 'pasos': pasos, 'nombre': nombre, 'auto': color.name, 'datos': base64Encode(gzip.encode(_d))};

  /// Null si no es un fantasma, o si viene dañado.
  static Fantasma? deMapa(Object? v) {
    if (v is! Map) return null;
    try {
      final t = v['t'], n = v['pasos'], d = Uint8List.fromList(gzip.decode(base64Decode(v['datos'] as String)));
      if (t is! int || t < tiempoImposible || n is! int || n < 1 || d.length < _ancho * 20 || d.length % _ancho != 0) return null;
      final nombre = '${v['nombre'] ?? ''}'.trim();
      return Fantasma(nombre.isEmpty ? 'Piloto' : nombre, Color4.values.where((c) => c.name == v['auto']).firstOrNull ?? Color4.values.first, t, n, d, {for (final MapEntry(:key, :value) in v.entries) if (!const {'t', 'pasos', 'nombre', 'auto', 'datos'}.contains(key)) '$key': value});
    } catch (_) {
      return null;
    }
  }

  /// Lo apretado en la anotación [k], de 0 a 1: gas, freno, izquierda, derecha.
  (double, double, double, double) apretado(int k) => ((_d[k * _ancho + 12] & 15) / _cada, (_d[k * _ancho + 12] >> 4) / _cada, (_d[k * _ancho + 13] & 15) / _cada, (_d[k * _ancho + 13] >> 4) / _cada);
  int get anotaciones => _n;

  /// Pone a [a] donde iba a los [segundos] de la salida. False: ya había llegado a la meta.
  bool pon(Auto a, double segundos) {
    // Repartido según su tiempo: así pasa la meta justo cuando la pasó, aunque su teléfono se hubiera trabado.
    final q = segundos * 1000 / ms * pasos / _cada, hasta = (pasos - 1) / _cada;
    // La última anotación es la de la meta, y no cae justo en el múltiplo de seis.
    double cuando(int k) => k == _n - 1 ? hasta : min(k.toDouble(), hasta);
    final i = q.floor().clamp(0, _n - 2), t0 = cuando(i), t1 = max(t0 + .01, cuando(i + 1)), f = ((q - t0) / (t1 - t0)).clamp(0.0, 1.0);
    // Una curva suave por los puntos, para que no ande a pedacitos rectos; si apareció en otra parte (lo repusieron), de golpe.
    final salto = (_px[i + 1] - _px[i]).abs() + (_pz[i + 1] - _pz[i]).abs() > 12;
    double curva(Float64List p) {
      if (salto) return f < .5 ? p[i] : p[i + 1];
      final a = p[max(0, i - 1)], b = p[i], c = p[i + 1], d = p[min(_n - 1, i + 2)];
      if (i == 0 || i > _n - 4 || (b - a).abs() > 12 || (d - c).abs() > 12) return b + (c - b) * f;
      return b + .5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)));
    }

    final b = ByteData.sublistView(_d), o = i * _ancho, r0 = b.getInt16(o + 6) / 1000, r1 = b.getInt16(o + _ancho + 6) / 1000, x = a.x, z = a.z;
    final va = (r1 - r0 + pi) % (2 * pi) - pi, senas = b.getUint8(o + 9), dano = b.getUint8(o + 10), dt = (t1 - t0) * _cada * pasoFisica;
    a
      ..x = curva(_px)
      ..y = curva(_py)
      ..z = curva(_pz)
      ..rumbo = r0 + va * (salto ? 0 : f)
      ..vx = salto ? 0 : (_px[i + 1] - _px[i]) / dt
      ..vz = salto ? 0 : (_pz[i + 1] - _pz[i]) / dt
      ..volante = b.getInt8(o + 8) / 100
      ..frenando = senas & 1 != 0
      ..enAire = senas & 2 != 0
      ..turbo = senas & 4 != 0 ? 1 : 0
      ..calor = senas & 16 != 0 ? 1 : senas & 8 != 0 ? calorRojo : calorSale
      ..vive = senas & 16 != 0 ? 0 : 1
      ..reventado = (senas >> 5) - 1
      ..suciedad = b.getUint8(o + 11) / 100;
    for (var k = 0; k < 4; k++) {
      a.dano[k] = dano >> (k * 2) & 3;
    }
    final anduvo = (a.x - x) * sin(a.rumbo) - (a.z - z) * cos(a.rumbo);
    if (anduvo.abs() < 6) a.ruedas = (a.ruedas + anduvo / .33) % (2 * pi);
    a.vy = salto ? 0 : (_py[i + 1] - _py[i]) / dt;
    // Lo repusieron lejos, o entró por otra calle: se busca desde donde venía.
    a.ubicarse(a.s);
    a.avance = max(a.avance, a.s);
    a.sup = a.pista.superficie(a.ds, a.dd);
    a.ladeo += (-a.volante * min(a.rapidez, 25) * .5 * .0085 - a.ladeo) * .1;
    return q < hasta;
  }

  /// Con qué nombre se guarda el de cada pista: cambia si la pista ya no es la misma, o si el auto se maneja distinto.
  /// Con cada clima hay uno aparte (el habitual conserva el nombre de siempre): no se compara lloviendo con seco. Los de a
  /// ratos empiezan de cero en la 1.14: ahora llueve en otros sitios.
  static String clave(Etapa e, [Tiempo t = Tiempo.propio]) => 'v${versionRecords}_${e.semilla}${t == Tiempo.propio ? '' : '_${t.name}${t == Tiempo.ratos ? '2' : ''}'}';
}
