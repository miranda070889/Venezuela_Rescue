/// Las calles de La Casa: los dibujos de sus paredes, y cómo se vuelve cada [Retazo] algo que se puede dibujar. Lo que hay
/// en cada calle, en casa_barrio.dart. Los frisos son casi blancos: el color lo pone cada casa.
part of 'calle.dart';

final _zonasBarrio = [
  Zona('bRepello', 3.2, 3.2, 60),
  Zona('bViejo', 3.2, 3.2, 64),
  Zona('bBloque', 3.2, 3.2, 72),
  Zona('bLadrillo', 2.2, 1.6, 100),
  Zona('bPiedra', 3.0, 2.4, 72),
  Zona('bGrama', 4, 4, 48),
  Zona('bTierra', 3, 3, 48),
  Zona('bRojaLoza', 1.5, 1.5, 72),
  Zona('bVentana', 1.1, 1.1, 110),
  Zona('bCuadros', 1.6, .9, 90),
  Zona('bPuerta', .95, 2.1, 100),
  Zona('bPuertaReja', .95, 2.1, 100),
  Zona('bPortonB', 3.2, 2.4, 70),
  Zona('bCorrugado', 2.4, 2.4, 60),
  Zona('bReja', 2.0, 2.4, 80),
  Zona('bRizos', 2.0, 2.4, 96),
  Zona('bCelosia', 1.8, 1.8, 84),
  Zona('bListones', 1.8, 1.55, 72),
  Zona('bBalaustre', .22, .84, 120),
  Zona('bFlor', 3.2, 1.4, 84),
  Zona('bMural', 3.9, 1.32, 72),
  Zona('bRueda', 1.24, 1.24, 110),
  Zona('bTejaCanto', 2.0, .16, 100),
  Zona('bMataRoja', 1.5, 1.25, 84),
  Zona('bPapaya', 1.35, 1.5, 84),
  Zona('bMorada', 1.4, .9, 76),
  Zona('bPlanta', 1.0, .95, 90),
  Zona('bPalma', 5.4, 7.6, 32),
  Zona('bBanco', 1.5, .7, 90),
  Zona('bMalla', 3.5, 1.9, 60),
  Zona('bTanque', 1.4, 1.1, 64),
];

/// Corta un retazo en pedazos del tamaño de su dibujo, volteado uno sí y uno no para que no se noten las uniones.
Iterable<_Trozo> _cortar(Retazo r) sync* {
  final z = _zona(r.q);
  final (w, h) = r.cuadro ?? (z.ancho, z.alto);
  final p = [
    for (final q in r.p) Float64List.fromList([q.x, q.y, q.z, (q - r.o).punto(r.der) / w, (q - r.o).punto(r.arr) / h]),
  ];
  double borde(int i, double Function(double, double) f) => p.map((q) => q[i]).reduce(f);
  const e = 1e-4;
  for (var i = (borde(3, min) + e).floor(); i < borde(3, max) - e; i++) {
    for (var j = (borde(4, min) + e).floor(); j < borde(4, max) - e; j++) {
      var c = p;
      for (final f in <double Function(Float64List)>[(q) => q[3] - i, (q) => i + 1 - q[3], (q) => q[4] - j, (q) => j + 1 - q[4]]) {
        c = Calle._corta(c, f);
      }
      if (c.length < 3) continue;
      final o = r.o + r.der * (i * w) + r.arr * (j * h), a = i.isOdd ? 1.0 : 0.0, b = j.isOdd ? 1.0 : 0.0;
      final k = _Cara(r.q, o, o + r.der * w, o + r.arr * h, luz: r.luz, siempre: r.siempre, tinte: r.tinte, lejos: r.lejos, u0: a, u1: 1 - a, v0: b, v1: 1 - b);
      yield _Trozo([
        for (final q in c) Float64List.fromList([q[0], q[1], q[2], k.uA + (k.uB - k.uA) * (q[3] - i), k.vA + (k.vD - k.vA) * (q[4] - j)]),
      ], k);
    }
  }
}
