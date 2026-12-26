import 'motor3d.dart';

/// Lo más alto que se sube de un paso (m).
const pasoAlto = .36;

/// Una caja que no se atraviesa. [reja]: se ve a través de ella (barrotes); [nada]: ni se ve ni tapa, solo es el
/// final del camino.
class Macizo {
  const Macizo(this.x0, this.x1, this.y0, this.y1, this.z0, this.z1, {this.reja = false, this.nada = false, this.ojo = false, this.hueco = false, this.paso = pasoAlto});
  final double x0, x1, y0, y1, z0, z1;
  /// Es puro aire, pero la cámara tampoco pasa: por encima de la media pared se saldría de la casa y miraría la pelea
  /// con el muro por delante.
  final bool ojo;

  final bool reja, nada;

  /// No se pasa, pero tampoco está dibujada maciza: se ve lo que hay detrás (ver [CasaDibujada]).
  final bool hueco;

  /// Lo más alto que puede quedar por encima de los pies sin que estorbe: a una cama se sube de un paso.
  final double paso;

  /// En qué parte del camino de [a] a [b] (0..1) se choca con ella (null: no la toca). [gordo]: lo que se infla.
  double? corta(V3 a, V3 b, [double gordo = 0]) {
    var t0 = 0.0, t1 = 1.0;
    for (final (p, d, m, n) in [(a.x, b.x - a.x, x0 - gordo, x1 + gordo), (a.y, b.y - a.y, y0 - gordo, y1 + gordo), (a.z, b.z - a.z, z0 - gordo, z1 + gordo)]) {
      if (d.abs() < 1e-9) {
        if (p <= m || p >= n) return null;
        continue;
      }
      var u = (m - p) / d, v = (n - p) / d;
      if (u > v) (u, v) = (v, u);
      if (u > t0) t0 = u;
      if (v < t1) t1 = v;
      if (t0 >= t1) return null;
    }
    return t0;
  }
}
