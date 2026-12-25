/// La cabeza de cada boxeador: la forma (esculpida con números) y su piel (dibujada con código).
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'motor3d.dart';
import 'peleadores.dart';

/// Expresiones: cada una es una cara distinta en el atlas.
enum Gesto { normal, parpadeo, esfuerzo, dolor, cansado, ido }

/// Lo que se mueve de la cara, encima del dibujo: la boca que abre, el gesto de dolor, la hinchazón
/// de cada pómulo (D: su derecha) y de la boca, y la mejilla que se hunde con un guantazo.
enum Mueca { boca, dolor, hinchaD, hinchaI, hinchaBoca, hundeD, hundeI }

/// Tamaño de cada cara en el atlas.
const anchoCara = 640.0, altoCara = 512.0;

/// Cuántos píxeles de verdad lleva cada punto del atlas.
const nitidez = 1.0;

/// Por cuánto se multiplica el color de la ficha en el cuerpo, y cómo queda ya con el dibujo del
/// torso encima. El cuello de la cabeza se pinta de ese mismo color para que no haya costura.
const pielCuerpo = (.960, .966, .965);
const _pielCuello = (.960 * .941, .966 * .916, .965 * .904);

/// Un molde: la piel de la cabeza punto por punto, sacada de un modelo 3D (ver herramientas/molde_rostro.py).
/// Las columnas van de nuca a nuca, más juntas al frente; las filas, cada 2 mm.
const colsMolde = 97, filasMolde = 118;
double anguloMolde(double t) => t.sign * pi * (.42 * t.abs() + .58 * pow(t.abs(), 2.1));
double alturaMolde(int fila) => FormaCabeza.corte + .002 * fila;

/// De ángulo (0: la nariz; ±π: la nuca) a lo ancho de la textura: el frente ocupa más.
double uDe(double a) {
  final t = (a.abs() / pi).clamp(0.0, 1.0);
  return .5 + a.sign * .5 * (1 - pow(1 - t, 1.9));
}

class FormaCabeza {
  FormaCabeza(this.r, {bool ficha = false}) : nuca = ficha ? max(r.nuca, r.nucaFicha) : r.nuca, craneo = ficha ? r.craneoFicha : 0;
  final Rostro r;

  /// Ver [Rostro.nuca] y [Rostro.craneoFicha].
  final double nuca, craneo;

  static const abajo = -.175, arriba = .1165;

  late final _w = [
    (-.175, .0555 - .0080 * r.femenino), (-.140, .0520 - .0080 * r.femenino), (-.124, .0485 - .0078 * r.femenino),
    (-.110, .0440 + .0050 * r.quijada + .0030 * r.mejillas - .0078 * r.femenino),
    (-.092, .0510 + .0055 * r.quijada + .0050 * r.mejillas - .0014 * r.demacrado - .0088 * r.femenino),
    (-.067, .0595 + .0040 * r.quijada + .0070 * r.mejillas - .0026 * r.demacrado - .0058 * r.femenino),
    (-.035, .0670 + .0060 * r.mejillas - .0022 * r.femenino),
    (.0, .0725), (.035, .0745), (.065, .0725), (.088, .0625), (.104, .0440), (.1130, .0230), (.1165, .0005),
  ];
  late final _f = [
    (-.175, .048 - .005 * r.femenino), (-.140, .046 - .004 * r.femenino), (-.124, .050 - .003 * r.femenino), (-.112, .066), (-.102, .0790), (-.088, .0825), (-.065, .0845), //
    (-.035, .0860), (.0, .0855), (.030, .0880), (.060, .0840), (.084, .0690), (.102, .0470), (.1130, .0240), (.1165, .0005),
  ];
  late final _b = [
    (-.175, .064 - .014 * r.femenino), (-.120, .062 - .011 * r.femenino), (-.090, .066 - .007 * r.femenino), (-.060, .076 - .002 * r.femenino), (-.030, .087), (.0, .0945), (.035, .0985), //
    (.065, .0940), (.088, .0790), (.104, .0560), (.1130, .0290), (.1165, .0005),
  ];

  /// Cuánto sobresale de la cara la nariz según [Rostro.perfil], de la boca al entrecejo.
  static const _lomo = [
    (-.0575, .0), (-.0535, .0022), (-.0500, .0100), (-.0465, .0172), (-.0430, .0204), (-.0400, .0216), (-.0370, .0217), //
    (-.0335, .0207), (-.0290, .0187), (-.0170, .0139), (-.0060, .0088), (.0020, .0050), (.0110, .0014), (.0190, .0),
  ];

  static const _perfilada = [
    (-.0560, .0), (-.0520, .0026), (-.0485, .0105), (-.0450, .0180), (-.0420, .0218), (-.0390, .0238), (-.0365, .0240), //
    (-.0335, .0228), (-.0290, .0206), (-.0170, .0166), (-.0060, .0114), (.0020, .0066), (.0110, .0020), (.0190, .0),
  ];

  /// Punta gruesa y redonda, con la base casi plana: medida de perfil.
  static const _gruesa = [
    (-.0510, .0), (-.0475, .0020), (-.0448, .0070), (-.0434, .0165), (-.0415, .0217), (-.0385, .0234), (-.0350, .0238), (-.0320, .0237), //
    (-.0280, .0234), (-.0210, .0200), (-.0140, .0150), (-.0080, .0120), (-.0015, .0085), (.0055, .0040), (.0110, .0018), (.0170, .0),
  ];

  /// Cuánto más baja el labio de abajo, si es grueso (m).
  late final double _grueso = .0085 * (r.labios - 1).clamp(-.2, .5);

  static double _mas(List<(double, double)> t, double yy) => t.isEmpty ? 1 : 1 + curva(t, yy);

  double w(double y) => curva(_w, y / r.alto) * _mas(r.masAncho, y / r.alto) * r.ancho;
  double _delante(double yy) => curva(_f, yy) * _mas(r.masFrente, yy);
  double _detras(double yy) => curva(_b, yy) * _mas(r.masAtras, yy);

  /// Cuánto se corre el rasgo que en la cara media está en (x, y).
  V3 _ajuste(double x, double y) {
    var dx = .0, dy = .0, dz = .0;
    final mx = x / r.ancho * 1000, my = y / r.alto * 1000;
    for (final (ax, ay, px, py, pz) in r.ajustes) {
      final d = ((mx - ax) * (mx - ax) + (my - ay) * (my - ay)) / 242; // Alcanza unos 11 mm.
      if (d > 9) continue;
      final k = exp(-d) / 1000;
      dx += px * k;
      dy += py * k;
      dz += pz * k;
    }
    return V3(dx, dy, dz);
  }

  /// Dónde empieza el pelo, según el ángulo.
  double lineaPelo(double a) {
    final g = a.abs() * 180 / pi;
    if (r.contorno.isNotEmpty) return (curva(r.contorno, g) + (g < 60 ? .0005 * sin(a * 41 + 1) + .0004 * sin(a * 97) : 0)) * r.alto;
    if (r.cola) return (curva([(0.0, r.linea + .0010), (3.0, r.linea - .0010), (9.0, r.linea - .0030), (18.0, r.linea - .0070), (28.0, r.linea - .0130), (40.0, r.linea - .0220), (50.0, r.linea - .0330), (59.0, .0340), (67.0, .0225), (74.0, .0145), (80.0, .0108), (87.0, .0115), (96.0, .0160), (112.0, -.0040), (128.0, -.0420), (145.0, -.0600), (180.0, -.0660)], g) + (g < 80 ? .0007 * sin(a * 41 + 1) + .0005 * sin(a * 97) : 0)) * r.alto;
    if (r.trenza) {
      // Recogido: despeja la sien y la nuca.
      return curva([(0.0, r.linea + .0030), (14.0, r.linea + .0010), (28.0, r.linea - .0070), (42.0, .0520), (54.0, .0390), (62.0, .0170), (69.0, -.0030), (75.0, -.0200), (80.0, -.0060), (85.0, .0130), (96.0, .0220), (112.0, .0040), (128.0, -.0400), (145.0, -.0580), (180.0, -.0620)], g) * r.alto + (g < 60 ? .0006 * sin(a * 41 + 1) + .0004 * sin(a * 97) : 0);
    }
    final frente = r.fino ? [(0.0, r.linea), (16.0, r.linea + .0004), (30.0, r.linea - .0016), (44.0, r.linea - .0085)] : [(0.0, r.linea), (28.0, r.linea + .001), (44.0, r.linea - .006)];
    return curva([...frente, (56.0, .036), (64.0, .010), (72.0, -.018), (77.0, -.020), (82.0, .014), (96.0, .026), (112.0, .010), (128.0, -.050), (145.0, -.070), (180.0, -.074)], g) *
            r.alto +
        .0065 * r.entradas * campana(g - 38, 9) +
        (r.fino && g < 60 ? .0007 * sin(a * 41 + 1) + .0005 * sin(a * 97) : 0);
  }

  /// Pelo con ondas y el borde medido en fotos: lados rebajados y la raya limpia.
  bool get _ondulado => r.contorno.isNotEmpty && r.ondas > 0;

  double pelo(double a, double y) => _ondulado ? suave(-.0005, .0065, y - lineaPelo(a)) : suave(-.003, .005, y - lineaPelo(a));

  /// Lo que sobresale o se hunde la cara en (x, y), hacia el frente.
  double relieve(double x, double y) {
    final ax = x.abs() / r.ancho, yy = y / r.alto;
    final nl = r.narizLargo, na = r.narizAncho;
    final punta = -.037 * nl;
    var z = 0.0;
    // Nariz: el puente, la punta y las alas.
    final largo = suave(.016, punta + .004, yy) * suave(punta - .012, punta - .003, yy);
    final t = ((.016 - yy) / (.016 - punta)).clamp(0.0, 1.0);
    if (r.perfil == Nariz.comun) {
      z += largo * (.0055 + .0115 * t) * campana(ax, (.0062 + .0040 * t) * na);
      z += .0045 * campana(ax, .0085 * na) * campana(yy - punta, .0065);
      z += .0030 * r.narizBola * campana(ax, .0098) * campana(yy - punta - .002, .0085);
    } else {
      // El perfil trazado punto por punto, y ancho: más en la punta que en el puente.
      final fina = r.perfil == Nariz.perfilada;
      final gruesa = r.perfil == Nariz.gruesa;
      z += r.narizSale * curva(gruesa ? _gruesa : fina ? _perfilada : _lomo, yy) * (gruesa ? exp(-.5 * pow(ax / ((.0066 + .0046 * t * t) * na), 2.7)) : campana(ax, (fina ? .0056 + .0030 * t : .0064 + .0034 * t) * na));
      // El labio de arriba adelante, con su canal en el medio.
      z += .0018 * campana(ax, .016) * campana(yy + .0600, .0055) - .0012 * campana(ax, .0028) * campana(yy + .0555, .0040);
    }
    if (r.fino) {
      // La punta se funde con las alas, sin escalones.
      z += .0034 * campana(ax, .0120 * na) * campana(yy - punta + .001, .0080);
      z += .0074 * campana(ax - .0124 * na, .0050) * campana(yy - punta + .0025, .0058);
    } else {
      z += .0085 * campana(ax - .0128 * na, .0052) * campana(yy - punta + .002, .0062);
    }
    // Cuencas, párpados y cejas.
    z -= (.0065 + .0040 * r.cuenca) * campana(ax - .0310, .0130) * campana(yy - .002, .0100);
    z -= .0045 * campana(ax - .0150, .0060) * campana(yy - .004, .0090);
    z += .0050 * campana(ax - .0320, .0095) * campana(yy + .0005, .0062);
    z += (r.fino ? .0038 : .0048) * (1 - .7 * r.femenino) * campana(ax - .0280, .0190) * campana(yy - .0220, r.fino ? .0100 : .0065);
    // Pómulos y mejillas.
    z += (.0055 - .002 * r.mejillas) * campana(ax - .0450, .0130) * campana(yy + .0230, .0105);
    z += .0085 * r.mejillas * campana(ax - .0400, .0170) * campana(yy + .0480, .0180);
    z -= .0050 * (1 - r.mejillas) * campana(ax - .0430, .0120) * campana(yy + .0560, .0130);
    z += r.demacrado * (.0022 * campana(ax - .0450, .0110) * campana(yy + .0200, .0080) - .0034 * campana(ax - .0420, .0110) * campana(yy + .0540, .0140));
    // Boca: el labio de arriba, la unión y el de abajo.
    final b = campana(ax, .0165 * r.bocaAncha);
    z += .0050 * campana(ax, .022) * campana(yy + .0660, .0150);
    z += .0036 * r.labios * r.labioArriba * b * campana(yy + .0610, .0034);
    z += .0042 * r.labios * b * campana(yy + .0712 + .5 * _grueso, .0040 + .4 * _grueso);
    z -= .0024 * b * campana(yy + .0660, .0022);
    z -= .0034 * campana(ax, .016) * campana(yy + .0815 + _grueso, .0050);
    // Mentón y quijada.
    z += (.0060 + .0060 * r.menton) * campana(ax, .0135 + .005 * r.quijada) * campana(yy + .0985, .0095);
    return z;
  }

  late final Int16List? _molde = r.molde.isEmpty ? null : base64Decode(r.molde).buffer.asInt16List();

  /// La piel del molde en (a, y), entre los cuatro puntos que la rodean.
  V3 _delMolde(Int16List m, double a, double yy) {
    // El ángulo no se despeja directo: se busca.
    var bajo = 0.0, alto = 1.0;
    for (var i = 0; i < 18; i++) {
      final t = (bajo + alto) / 2;
      anguloMolde(t) < a.abs() ? bajo = t : alto = t;
    }
    final u = ((bajo * (a < 0 ? -1 : 1) + 1) / 2 * (colsMolde - 1)).clamp(0.0, colsMolde - 1.0), v = ((yy - corte) / .002).clamp(0.0, filasMolde - 1.0);
    final i = min(u.floor(), colsMolde - 2), j = min(v.floor(), filasMolde - 2), p = u - i, q = v - j;
    V3 en(int i, int j) {
      final k = (j * colsMolde + i) * 3;
      return V3(m[k].toDouble(), m[k + 1].toDouble(), m[k + 2].toDouble());
    }

    return (en(i, j) * ((1 - p) * (1 - q)) + en(i + 1, j) * (p * (1 - q)) + en(i, j + 1) * ((1 - p) * q) + en(i + 1, j + 1) * (p * q)) * 1e-5;
  }

  V3 punto(double a, double y, {bool conPelo = true, bool conMolde = true}) {
    final yy = y / r.alto, s = sin(a), c = cos(a);
    final ww = w(y);
    final x = ww * s;
    double z;
    if (c >= 0) {
      z = _delante(yy) * c * (1 + .20 * (1 - c));
      z += relieve(x, y) * suave(.05, .45, c);
    } else {
      z = _detras(yy) * c;
    }
    var p = V3(x, y + r.coronilla * suave(.030, .1165, yy), z);
    if (c > .05 && r.ajustes.isNotEmpty) p = p + _ajuste(x, y) * suave(.05, .45, c);
    final molde = conMolde ? _molde : null;
    if (molde != null && yy >= corte) {
      p = _delMolde(molde, a, yy);
      if (r.frente > 0 && c > 0) p = p + V3(0, r.frente * .25 * campana(yy - .072, .020) * c, r.frente * campana(yy - .054, .026) * suave(0, .7, c));
      if (r.cachetes > 0 && c > 0) {
        // Redondos: lo más lleno, al lado de la nariz y debajo del pómulo; de ahí baja lleno hasta la quijada.
        final l = p.x.abs(), k = r.cachetes * (campana(l - .043, .0165) * campana(yy + .034, .0185) + .62 * campana(l - .052, .017) * campana(yy + .062, .020)) * suave(-.05, .30, c);
        p = p + V3(s.sign * .50, -.06, .86) * k;
      }
      if (r.arcos > 0 && c > 0) {
        // El arco de encima de la ceja: un lomo que sube hacia afuera, con un hundido leve arriba y la cuenca abajo.
        final l = p.x.abs(), lomo = .0215 + .0045 * suave(.012, .034, l) - .004 * suave(.040, .058, l), h = yy - lomo;
        final largo = (.45 + .55 * suave(.0, .016, l)) * suave(.066, .046, l);
        p = p + V3(s.sign * .22, 0, .97) * (r.arcos * largo * suave(.0, .3, c) * (campana(h, .0062) - .30 * campana(h - .0165, .0070) - .42 * campana(h + .0125, .0045)));
      }
      if (nuca > 0) {
        // Atrás el cráneo es redondo: sobresale a la altura de la oreja, se mete en la nuca y de ahí sale el cuello.
        const alto = .020, bajo = -.100;
        final k = suave(.10, -.60, c), sale = 1 + craneo * suave(.112, .045, yy);
        if (k > 0) {
          final q = yy < alto ? _delMolde(molde, a, alto) : p, t = ((alto - yy) / (alto - bajo)).clamp(0.0, 1.0), e = .3 * t + .7 * t * t * (3 - 2 * t);
          final x = q.x * (1 + (sale - 1) * .5), z = q.z * sale;
          p = V3(p.x + (x + (nuca * .82 * s - x) * e - p.x) * k, p.y, p.z + (z + (nuca * c - z) * e - p.z) * k);
        }
      }
      z = p.z;
    }
    if (conPelo && r.peloAlto > 0) {
      final h = pelo(a, y);
      if (h > 0) {
        // Más volumen arriba y adelante; a los lados, rebajado.
        final tope = suave(.030, .085, yy);
        final olas = r.ondas * (_ondulado ? .55 : 1) * (.0055 * sin(a * 7 + yy * 90) + .0042 * sin(a * 13 - yy * 60 + 1.3) + .003 * sin(a * 23 + 2));
        // En la coronilla todo se junta en un punto: sin olas ni empuje a los lados.
        final junta = (ww / (.05 * r.ancho)).clamp(0.0, 1.0);
        final copete = r.copete * suave(-.030, .055, z) * campana(x, _ondulado ? .040 : .034) * (1 + (_ondulado ? .06 : .18) * sin(a * 9 + 1)) * (_ondulado ? 1 - .55 * suave(.098, .1165, yy) : 1);
        final e = h * (.0025 + copete * tope + (r.peloAlto + olas * junta) * tope * (1 - .25 * junta * suave(.2, -.6, c)));
        final d = V3(s * (r.copete > 0 ? .30 : .75) * junta, .25 + tope, c * .85 * junta).unidad;
        // Medido en fotos: la coronilla queda redonda, sin pico.
        p = p + d * (r.contorno.isEmpty ? e : e * (.60 + .40 * junta));
      }
    }
    return p;
  }

  /// La cabeza lisa, sin rasgos ni pelo: sobre ella se arman los cabezales.
  V3 casco(double a, double y) {
    final yy = y / r.alto, c = cos(a);
    if (r.cascoJusto) {
      // A la medida de su cabeza: de la frente para arriba, la misma piel.
      final q = punto(a, y, conPelo: false), k = suave(.0, .030, yy);
      return V3.mezcla(V3(w(y) * (1 - .11 * suave(-.030, -.078, yy)) * sin(a), y + r.coronilla * suave(.030, .1165, yy), c >= 0 ? _delante(yy) * c * (1 + .20 * (1 - c)) : _detras(yy) * c), q, k);
    }
    return V3(w(y) * sin(a), y + r.coronilla * suave(.030, .1165, yy), c >= 0 ? _delante(yy) * c * (1 + .20 * (1 - c)) : _detras(yy) * c);
  }

  /// Aplasta [p] (pelo u oreja) contra la cabeza si el cabezal lo tapa.
  V3 bajoCabezal(V3 p) {
    const margen = .0060;
    final yy = p.y / r.alto;
    if (yy < -.080 || yy > .083) return p;
    final y = p.y - r.coronilla * suave(.030, .1165, yy), q = y / r.alto, ww = w(y) + margen, zz = (p.z >= 0 ? _delante(q) : _detras(q)) + margen;
    final a = atan2(p.x / ww, p.z / zz).abs();
    if (yy < .034 && (a < 1.12 || a > 2.12)) return p;
    final c = cos(a), z2 = c > 0 ? zz * (1 + .20 * (1 - c)) : zz, d = sqrt(p.x * p.x / (ww * ww) + p.z * p.z / (z2 * z2));
    return d <= 1 ? p : V3(p.x / d, p.y, p.z / d);
  }

  V3 normal(double a, double y, {bool conPelo = true}) {
    const e = .0026;
    final y0 = max(abajo * r.alto, y - e), y1 = min(arriba * r.alto * .9995, y + e);
    final du = punto(a + .02, y, conPelo: conPelo) - punto(a - .02, y, conPelo: conPelo);
    final dv = punto(a, y1, conPelo: conPelo) - punto(a, y0, conPelo: conPelo);
    var n = dv.cruz(du);
    if (n.largo < 1e-12) return const V3(0, 1, 0);
    n = n.unidad;
    final fuera = punto(a, y) - V3(0, min(y, .05), 0);
    return n.punto(fuera) < 0 ? n * -1 : n;
  }

  // --- Gestos que mueven la piel ------------------------------------------------------------

  /// Cuánto se mueve la piel del punto [p] (ángulo [a], alto [y]) con el gesto [k]. [bajo]: del
  /// lado del labio de abajo.
  V3 mueca(Mueca k, double a, double y, V3 p, bool bajo) {
    final yy = y / r.alto, x = p.x / r.ancho, ax = x.abs(), s = x.sign;
    // La quijada gira desde la oreja: poco a poco, para que la piel del cuello no se pliegue.
    final frente = suave(-.10, k == Mueca.boca ? .80 : .30, cos(a));
    if (frente <= 0) return V3.cero;
    V3 fuera(double h) => V3(x * 6, .1, 1).unidad * (h * frente);
    switch (k) {
      case Mueca.boca:
        // La quijada gira sobre su bisagra, junto a la oreja.
        final g = suave(-.040, -.090, yy), t = ax / (.0240 * r.bocaAncha);
        final m = t < 1 ? sqrt(1 - t * t) : 0.0;
        final w = (g + ((bajo ? 1 : 0) - g) * m) * frente;
        if (w < 1e-4) return V3.cero;
        const giro = .30;
        final ry = p.y + .022 * r.alto, rz = p.z - .005;
        return V3(-x * .10 * m, ry * cos(giro) - rz * sin(giro) - ry, ry * sin(giro) + rz * cos(giro) - rz) * w;
      case Mueca.dolor:
        // Aprieta: las comisuras se abren y bajan, los pómulos suben.
        final c = campana(ax - .0245, .0095) * campana(yy + .066, .0095), u = campana(ax - .040, .014) * campana(yy + .029, .011);
        final ceja = campana(ax - .013, .010) * campana(yy - .020, .007);
        return V3(s * .0052 * c - s * .0025 * ceja, -.0028 * c + .0042 * u - .0034 * ceja, .0030 * u + .0022 * ceja) * frente;
      case Mueca.hinchaD || Mueca.hinchaI:
        final l = k == Mueca.hinchaD ? x : -x;
        return fuera(.0085 * campana(l - .041, .0135) * campana(yy + .0185, .0115) + .0048 * campana(l - .032, .0120) * campana(yy - .0075, .0060));
      case Mueca.hinchaBoca:
        return fuera(.0048 * campana(x - .009, .0100) * campana(yy + .067, .0070) + .0016 * campana(x, .009) * campana(yy + .034, .009));
      case Mueca.hundeD || Mueca.hundeI:
        // El guante empuja la mejilla y arrastra la boca y la nariz hacia el otro lado.
        final l = k == Mueca.hundeD ? 1.0 : -1.0, q = x * l;
        final m = campana(q - .034, .024) * campana(yy + .050, .022);
        final b = campana(ax, .026) * campana(yy + .060, .016), n = campana(ax, .014) * campana(yy + .032, .012);
        return V3(-l * (.0120 * m + .0095 * b + .0050 * n), .0020 * m, -.0065 * m + .0030 * b) * frente;
    }
  }

  /// Desde el vértice [desde], lo último que se agregó se mueve con la piel de (a, y).
  void acompana(ConstructorMalla m, int desde, double a, double y, double escala) {
    final p = punto(a, y);
    for (final g in Mueca.values) {
      final d = mueca(g, a, y, p, y < -.066 * r.alto); // El bigote va con el labio de arriba.
      if (d.largo < 2e-5) continue;
      for (var i = desde; i < m.cuantos; i++) {
        m.moldea(g.index, i, d * escala, V3.cero);
      }
    }
  }

  /// Dónde queda marcada la piel con ese golpe.
  double _moreton(Mueca k, double x, double yy) {
    final l = k == Mueca.hinchaD ? x : -x;
    return switch (k) {
      Mueca.hinchaD || Mueca.hinchaI => (campana(l - .042, .0130) * campana(yy + .0170, .0105) + .75 * campana(l - .034, .0150) * campana(yy - .0080, .0060) + .45 * campana(l - .050, .0080) * campana(yy, .012)).clamp(0.0, 1.0),
      Mueca.hinchaBoca => (.60 * campana(x - .010, .0120) * campana(yy + .067, .0075) + .50 * campana(x, .0110) * campana(yy + .034, .0100)).clamp(0.0, 1.0),
      _ => 0,
    };
  }

  V3 _normalCon(Mueca k, double a, double y, bool bajo) {
    const e = .0026;
    V3 q(double a, double y) {
      final p = punto(a, y);
      return p + mueca(k, a, y, p, bajo);
    }

    final y0 = max(corte * r.alto, y - e), y1 = min(arriba * r.alto * .9995, y + e);
    final n = (q(a, y1) - q(a, y0)).cruz(q(a + .02, y) - q(a - .02, y));
    if (n.largo < 1e-12) return normal(a, y);
    final u = n.unidad;
    return u.punto(normal(a, y)) < 0 ? u * -1 : u;
  }

  /// Donde termina la cabeza y sigue el cuello.
  static const corte = -.118;

  /// Hacia dónde mira la piel en la unión: a los lados y atrás, afuera (igual que el cuello); bajo
  /// el mentón, hacia abajo.
  V3 normalUnion(double a) => V3.mezcla(V3(sin(a), 0, cos(a)), normal(a, corte * r.alto), suave(.45, .95, cos(a))).unidad;

  /// El borde de abajo de la cabeza, para que el cuello nazca justo ahí.
  V3 base(double a) => punto(a, corte * r.alto);

  /// La cabeza completa (con orejas), colgada de [marco]. [origen]: dónde está su cara en el atlas.
  void armar(ConstructorMalla m, int marco, Offset origen, Tono piel, {double escala = 1, int? oreja}) {
    // Con molde hay más forma que mostrar.
    final cols = _molde != null ? 72 : 50;
    // La fila de la unión de los labios va dos veces: así la boca se abre.
    const abajoF = [-.118, -.1135, -.109, -.103, -.097, -.090, -.083, -.077, -.0735, -.0705, -.0680, -.066];
    const arribaF = [
      -.066, -.0640, -.0615, -.0585, -.055, -.051, -.0465, -.043, -.040, -.037, -.0335, -.029, //
      -.023, -.017, -.011, -.006, -.002, .002, .006, .011, .016, .021, .027, .035, .046, .056, .064, .073, .083, .093, .102, .109, .114, .1165,
    ];
    // Con molde, más filas en la nariz y los ojos.
    final arribaM = _molde == null ? arribaF : [...arribaF.takeWhile((f) => f < -.055), for (var f = -.055; f < .0145; f += .0022) f, ...arribaF.skipWhile((f) => f < .015)];
    for (final (filas, bajo) in [(abajoF, true), (arribaM, false)]) {
      final desde = m.cuantos;
      for (final f in filas) {
        final y = f * r.alto;
        for (var k = 0; k <= cols; k++) {
          final t = k / cols * 2 - 1;
          // Más columnas al frente, que es donde están los detalles.
          final a = t.sign * pi * (.42 * t.abs() + .58 * pow(t.abs(), 2.1));
          final uv = origen + Offset(uDe(a) * anchoCara, vDe(y) * altoCara), p = punto(a, y), n = V3.mezcla(normal(a, y), normalUnion(a), suave(-.098 + .030 * suave(.6, -.1, cos(a)), corte, f)).unidad;
          final i = m.vertice(p * escala, n, marco: marco, uv: uv, brillo: pelo(a, y) > .5 ? .06 : .26);
          if (cos(a) < -.1 || f > .045) continue;
          for (final g in Mueca.values) {
            final d = mueca(g, a, y, p, bajo);
            if (d.largo < 2e-5) continue;
            m.moldea(g.index, i, d * escala, _normalCon(g, a, y, bajo) - n, _moreton(g, p.x / r.ancho, f));
          }
        }
      }
      m.rejilla(desde, filas.length, cols + 1);
    }
    _boca(m, marco, escala);
    _orejas(m, oreja ?? marco, piel, escala);
    _mechas(m, marco, escala);
  }

  /// Lo de adentro: el hueco oscuro, la lengua y el protector bucal. Cerrada no se ve. Va pegado a
  /// los labios: más hondo, de medio lado se vería el estadio a través de la boca.
  void _boca(ConstructorMalla m, int marco, double escala) {
    final ba = .0245 * r.bocaAncha * r.ancho;
    void tira(List<(double, double, Tono)> filas, double hondo, double ancho, double brillo) {
      const cols = 12;
      final desde = m.cuantos;
      for (final (f, w, color) in filas) {
        for (var k = 0; k <= cols; k++) {
          final x = (k / cols * 2 - 1) * ba * ancho, y = f * r.alto, a = asin((x / this.w(y)).clamp(-1.0, 1.0));
          final q = punto(a, y), j = _ajuste(x, y), p = V3(x + j.x, y + j.y, q.z - hondo - .012 * suave(-.076, -.090, f)); // Bajo el labio, más hondo: no asoma por la piel.
          final i = m.vertice(p * escala, V3(x * 12, .1, 1).unidad, marco: marco, color: color, brillo: brillo);
          // Todo lo que mueve los labios mueve también lo de adentro.
          for (final g in Mueca.values) {
            final d = g == Mueca.boca ? mueca(g, 0, -.075 * r.alto, p, true) * w : mueca(g, a, y, q, w > .5);
            if (d.largo > 2e-5) m.moldea(g.index, i, d * escala, V3.cero);
          }
        }
      }
      m.rejilla(desde, filas.length, cols + 1);
    }

    // Con los labios gruesos, un poco más adentro: no asoma por las comisuras.
    final hondo = r.labios > 1.2 ? .0016 : .0;
    tira(const [(-.104, .9, (.10, .02, .02)), (-.088, .9, (.36, .12, .12)), (-.074, .8, (.46, .17, .16)), (-.064, .3, (.14, .03, .03)), (-.052, 0, (.06, .01, .01))], .0052 + hondo, 1.20 - 60 * hondo, 0);
    const guarda = (.90, .92, .95);
    tira(const [(-.0800, 1, (.70, .71, .74)), (-.0755, 1, guarda), (-.0712, 1, guarda)], .0040 + hondo, .84, .4);
    tira(const [(-.0655, 0, guarda), (-.0620, 0, guarda), (-.0580, 0, (.62, .63, .66))], .0036 + hondo, .92, .5);
  }

  /// Orejas: una lámina fina que nace adelante y se separa hacia atrás, con el borde enrollado, el
  /// pliegue de adentro, la concha hundida, el trago y el lóbulo. Cada quien tiene la suya.
  void _orejas(ConstructorMalla m, int marco, Tono piel, double escala) {
    // De la concha al filo (0..1) y, por detrás, del filo a la cabeza (1..2).
    final filas = _molde != null ? const [.002, .12, .22, .31, .39, .47, .54, .61, .68, .74, .80, .86, .91, .96, 1.0, 1.06, 1.3, 2.0] : const [.002, .18, .32, .43, .53, .62, .71, .79, .87, .94, 1.0, 1.08, 1.4, 2.0];
    final cols = _molde != null ? 44 : 30;
    final o = r.oreja, lob = o.lobulo;
    final contorno = [
      (0.0, .40), (35.0, .55), (62.0, .82), (90.0, .99 + o.punta * .4), (118.0, 1.01 + o.punta), (150.0, .88 + o.punta * .6), (180.0, .72), (212.0, .65), (238.0, .70), //
      (258.0, .84 * lob), (275.0, .94 * lob), (295.0, .80 * lob + .10 * o.pegado), (322.0, .50 + .18 * o.pegado), (360.0, .40),
    ];
    const enrolla = [(0.0, .2), (25.0, .9), (60.0, 1.0), (190.0, 1.0), (225.0, .55), (250.0, .1), (270.0, .0), (345.0, .0), (360.0, .2)];
    const pliega = [(0.0, .0), (55.0, .0), (85.0, .55), (130.0, .9), (200.0, 1.0), (240.0, .8), (262.0, .2), (285.0, .0), (360.0, .0)];
    for (final l in const [-1.0, 1.0]) {
      final centro = V3(l * (w(0) - .0060), (-.010 - o.baja) * r.alto, -.004 - o.atras);
      V3 punto(double s, double a) {
        if (_molde case final m?) {
          // La del modelo 3D: los mismos anillos, uno por uno.
          final t = s >= 2 ? filas.length - 1 : filas.indexWhere((x) => x > s) - 1, i = t.clamp(0, filas.length - 2), p = ((s - filas[i]) / (filas[i + 1] - filas[i])).clamp(0.0, 1.0), v = (a / (2 * pi) * cols) % cols, j = v.floor() % cols, q = v - v.floor();
          V3 en(int i, int j) {
            final k = (colsMolde * filasMolde + ((l < 0 ? 0 : filas.length) + i) * cols + j % cols) * 3;
            return V3(m[k] * 1e-5, m[k + 1] * 1e-5, m[k + 2] * 1e-5);
          }

          return V3.mezcla(V3.mezcla(en(i, j), en(i, j + 1), q), V3.mezcla(en(i + 1, j), en(i + 1, j + 1), q), p);
        }
        final g = (a * 180 / pi) % 360, detras = max(0.0, s - 1), q = min(1.0, s) - .5 * detras;
        final radio = curva(contorno, g) * o.alto * q, y = sin(a) * radio, z = cos(a) * radio * o.ancho;
        final lejos = max(0.0, .40 * o.alto * o.ancho - z), enr = curva(enrolla, g) * o.borde;
        var x = .0034 + o.abre * lejos;
        if (s <= 1) {
          x += .0026 * enr * campana(q - .95, .060) - .0012 * enr * campana(q - .80, .060);
          x += .0024 * curva(pliega, g) * campana(q - .62, .085) - .0062 * campana(q - .16, .24);
          x += (_ondulado ? .0014 : .0036) * campana(q - .84, .15) * campana(g > 180 ? g - 360 : g, 17) + .0020 * campana(q - .56, .11) * campana(g - 264, 15);
        } else {
          x += .0026 * enr * campana(.05, .060) - .0030 * suave(0, .10, detras) - .0130 * suave(.35, 1, detras);
        }
        final p = centro + V3(l * x, y, z - y * o.inclina);
        if (s > 1) return p;
        // Nunca por dentro de la cabeza: ahí se vería la piel a pedazos.
        final hondo = (p.z > 0 ? _delante : _detras)(p.y / r.alto), c = (p.z / hondo).clamp(-1.0, 1.0);
        return V3(l * max(p.x * l, w(p.y) * sqrt(1 - c * c) + .0007), p.y, p.z);
      }

      final desde = m.cuantos;
      for (final s in filas) {
        for (var k = 0; k < cols; k++) {
          final a = k / cols * 2 * pi, g = a * 180 / pi;
          final da = punto(s, a + .06) - punto(s, a - .06), ds = punto(min(2, s + .035), a) - punto(max(.005, s - .035), a);
          final n = da.cruz(ds).unidad * l;
          final enr = curva(enrolla, g), baja = suave(235, 262, g) * (1 - suave(300, 330, g));
          final hondo = s > 1 ? 1.06 : 1 - (_molde != null ? .16 : .46) * campana(s - .14, .20) - .24 * enr * campana(s - .79, .060) + .05 * enr * campana(s - .95, .06);
          // Más rosada en el borde y en el lóbulo, donde la luz la atraviesa.
          // Con molde, el hueco del oído va oscuro y el resto al tono de la cara, que está pintada más honda.
          final luz = _molde != null ? .88 - .30 * campana(s - .10, .26) * (s > 1 ? 0 : 1) : 1.0;
          final rosa = _molde != null ? .02 + .02 * (s > .85 ? enr : 0) : .05 + .05 * (s > .85 ? enr : 0) + .05 * baja + (s < .4 ? .04 : 0);
          m.vertice(punto(s, a) * escala, n, marco: marco, brillo: .20, color: (min(1, piel.$1 * hondo * 1.02 * luz), piel.$2 * (1 - rosa) * hondo * luz, piel.$3 * (1 - rosa * 1.1) * hondo * luz));
        }
      }
      m.rejilla(desde, filas.length, cols, cierra: true, alReves: l < 0);
    }
  }

  /// El cabello, mecha por mecha, sobre el casco pintado.
  void _mechas(ConstructorMalla m, int marco, double escala) {
    final azar = Random(11), base = tono(r.pelo), largo = r.ondas > 0;
    _chiva(m, marco, escala);
    _pelitos(m, marco, escala);
    _perilla(m, marco, escala);
    if (r.trenza) return _recogido(m, marco, escala);
    if (!largo) return _pelusa(m, marco, escala);
    if (r.liso) return _lacio(m, marco, escala);
    if (r.mechones) _mechones(m, marco, escala);
    final n = r.mechones ? 560 : (r.fino ? 1500 : 700);
    var puestas = 0;
    for (var i = 0; i < n * 12 && puestas < n; i++) {
      // Al azar sobre la bóveda, parejo por superficie.
      final a = (azar.nextDouble() * 2 - 1) * pi, y = (.008 + .108 * azar.nextDouble()) * r.alto, yy = y / r.alto;
      if (azar.nextDouble() > w(y) / (.076 * r.ancho)) continue;
      if (pelo(a, y) < .75) continue;
      final arriba = suave(.040, .075, yy);
      if (arriba < .15 && azar.nextDouble() < .55) continue; // A los lados va rebajado.
      if (r.mechones && arriba > .7) continue; // Ahí van los mechones.
      final medido = r.contorno.isNotEmpty;
      if (medido && arriba < .40) continue; // Al ras: con lo pintado basta.
      // Junto a la raya de la frente, corto y parado: que el borde se lea limpio.
      final raya = medido ? 1 - suave(.003, .020, y - lineaPelo(a)) : 0.0;
      puestas++;
      final p = punto(a, y), nn = normal(a, y), f = (.65 + azar.nextDouble() * .75) * (medido ? 1 - .6 * suave(.100, .113, yy) : 1);
      final claro = azar.nextDouble() < .16 ? 1.7 : .8 + azar.nextDouble() * .6;
      final raiz = (base.$1 * .55, base.$2 * .55, base.$3 * .55);
      final punta = (min(1.0, (base.$1 + .035) * claro), min(1.0, (base.$2 + .026) * claro), min(1.0, (base.$3 + .020) * claro));
      // Peinado hacia arriba y hacia un lado, con ondas: cada mecha sigue a sus vecinas.
      final ola = sin(p.x * 95 + 1.2) + .8 * sin(p.z * 80 + p.x * 40), delante = suave(.02, .075, p.z);
      final peina = V3(.35 + .55 * ola, .25 + .55 * delante, .55 * delante - .75 * (1 - delante) + .35 * cos(p.x * 70));
      var d = peina - nn * peina.punto(nn);
      d = (d.unidad + nn * (.06 + .20 * arriba + .30 * delante * arriba) * (medido ? .45 : 1)).unidad;
      // El copete: adelante y en el medio, parado y un poco echado hacia el frente.
      final copa = r.copete > 0 ? suave(.0, .060, p.z) * campana(p.x, .036) * arriba : 0.0;
      if (copa > 0) d = (d * (1 - .75 * copa) + (medido ? V3(.75 * ola, .55, .30) : V3(.25 * ola, 1, .45)) * (.75 * copa)).unidad;
      if (arriba < .5) d = (d * arriba + (V3(0, -1, -.25) - nn * V3(0, -1, -.25).punto(nn)).unidad * (1 - arriba) + nn * .12).unidad;
      if (raya > 0) d = (d * (1 - .8 * raya) + (V3(.8 * ola, 1, .10) + nn * .12) * (.8 * raya)).unidad;
      final cae = (V3(.5 * sin(p.z * 120 + azar.nextDouble()), -.45, .25 * cos(p.x * 130)) - nn * .25) * (1 - .8 * raya);
      m.mecha((p - nn * .003) * escala, d, cae, nn, (.009 + .012 * arriba + .005 * copa) * f * (medido ? .58 - .22 * raya : 1) * (r.fino ? .86 : 1), (.0026 + .0016 * azar.nextDouble() * arriba) * (r.fino ? .46 : 1), marco: marco, raiz: raiz, punta: punta);
    }
  }

  /// Pelo recogido: las hebras van pegadas a la cabeza, de la frente al nudo de atrás, y a cada lado
  /// de la cara cae un mechón suelto. La trenza va aparte, con sus propios marcos (ver cuerpo.dart).
  /// Donde se junta la cola: arriba y atrás, para que se vea que todo el pelo sube hasta ahí.
  late final V3 nudoCola = punto(pi, .030 * r.alto) + const V3(0, 0, -.006);

  void _recogido(ConstructorMalla m, int marco, double escala) {
    final azar = Random(83), base = tono(r.pelo), nudo = r.cola ? nudoCola + V3(0, 0, .004) : V3(0, -.012 * r.alto, -.094);
    Tono tinte(double k) => (min(1.0, base.$1 * k), min(1.0, base.$2 * k), min(1.0, base.$3 * k));
    if (r.cola) _hebras(m, marco, escala, tinte);
    // El moño donde se junta todo. En la cola no hay moño: apenas donde se juntan las hebras.
    final bola = r.cola ? .55 : 1.0;
    m.superficie(
      7,
      12,
      (u, v) {
        final a = u * 2 * pi, t = v * pi;
        return (nudo + V3(cos(a) * sin(t) * .023, sin(a) * sin(t) * .022, cos(t) * .015) * bola) * escala;
      },
      marco: marco,
      centro: nudo * escala,
      brillo: .16,
      color: (u, v, _) => tinte(.80 + .22 * sin(u * 40 + v * 5)),
    );
    if (r.cola) return; // Todo el pelo va recogido atrás: nada suelto por la cara.
    // Los mechones: cintas que bajan de la frente, por fuera del pómulo, hasta la quijada.
    for (final l in const [-1.0, 1.0]) {
      for (var k = 0; k < 7; k++) {
        const filas = 18;
        final f = k / 6 - .5, largo = .168 + .022 * azar.nextDouble() - .030 * f.abs(), luz = 1.0 + .55 * azar.nextDouble(), ancho = .0010 + .0005 * azar.nextDouble(), onda = azar.nextDouble() * 6;
        V3 en(double t) {
          final y = (r.linea + .010 - .006 * f.abs() - largo * t) * r.alto;
          // Nace en la raya del pelo, rodea la sien y el pómulo, y vuelve un poco hacia la boca.
          final a = l * (.34 + .05 * f + .70 * suave(-.12, .52, t) - .16 * suave(.58, 1, t) + .06 * f * sin(t * 3.1) + .008 * sin(t * 8 + onda));
          final yy = max(y, -.092 * r.alto), q = punto(a, yy, conPelo: true), n = normal(a, yy, conPelo: false);
          return q + V3(n.x, 0, n.z) * (-.0016 + .0070 * suave(0, .12, t) * (1 - .8 * suave(.6, 1, t)) + .0020 * sin(t * pi) + .0016 * (.25 - f * f)) + V3(0, y - yy, 0);
        }

        final desde = m.cuantos;
        for (var j = 0; j < filas; j++) {
          final t = j / (filas - 1), q = en(t), d = (en(min(1, t + .03)) - en(max(0, t - .03))).unidad, n = V3(l * .50, .25, .83).unidad, lado = d.cruz(n).unidad;
          final w2 = ancho * (t < .6 ? 1 : 1 - (t - .6) * 2.2);
          for (final e in const [-1.0, 1.0]) {
            m.vertice((q + lado * (w2 * e)) * escala, (n + lado * (.4 * e)).unidad, marco: marco, color: tinte(luz * (.80 + .35 * t)), brillo: .12);
          }
        }
        m
          ..rejilla(desde, filas, 2)
          ..rejilla(desde, filas, 2, alReves: true);
      }
    }
  }

  /// Las hebras del pelo recogido en cola: cintas finas que nacen en la raya del medio, caen a cada lado de la
  /// frente con su volumen, pasan por encima de la oreja y se juntan atrás. Otras bajan de la coronilla y otras
  /// suben de la nuca. Unas más claras que otras, y las de encima, sueltas: que se vea pelo, no un casco.
  void _hebras(ConstructorMalla m, int marco, double escala, Tono Function(double) tinte) {
    final azar = Random(29);
    const filas = 15, atras = pi - .030, frente = 84, coronilla = 54, nuca = 26, sueltas = 16;
    for (final l in const [-1.0, 1.0]) {
      for (var i = 0; i < frente + coronilla + nuca + sueltas; i++) {
        final suelta = i >= frente + coronilla + nuca, deNuca = !suelta && i >= frente + coronilla, deArriba = !suelta && !deNuca && i >= frente;
        final k = suelta ? azar.nextDouble() * .75 : (deNuca ? (i - frente - coronilla) / (nuca - 1) : (deArriba ? (i - frente) / (coronilla - 1) : i / (frente - 1)));
        final nace = r.linea + .0015 + (.1135 - r.linea) * pow(k, .85), ola = azar.nextDouble() * 6;
        final ancho = suelta ? .0007 : .0011 + .0008 * azar.nextDouble(), luz = azar.nextDouble() < .16 ? 1.7 + .6 * azar.nextDouble() : .80 + .55 * azar.nextDouble();
        final alza = (suelta ? .0050 : .0016) + .0022 * azar.nextDouble(), fin = .030 + .016 * (azar.nextDouble() - .5) + .010 * (deNuca ? -1 : k), corre = .035 * (azar.nextDouble() - .5);
        // Por dónde va: ángulo y altura en la cabeza.
        (double, double) va(double t) {
          if (deNuca) {
            final a0 = 1.95 + (atras - 1.95) * k, a = a0 + (atras - a0) * suave(.1, 1, t), y0 = lineaPelo(a0) / r.alto + .001;
            return (a, y0 + (fin - y0) * pow(t, .8));
          }
          if (deArriba) {
            final a0 = .80 + (atras - .80) * k, a = a0 + (atras - a0) * suave(.15, 1, t);
            return (a, .1140 + (fin - .1140) * pow(t, 1.35) + .0010 * sin(t * 9 + ola) * sin(pi * t));
          }
          final a = .012 + (atras - .012) * (.62 * t + .38 * t * t), cae = suave(0, .86, t);
          // Sigue la raya del pelo, sin taparle la cara ni la oreja.
          final y = nace + (fin - nace) * pow(cae, .70 + 2.0 * k) + .0012 * sin(t * 9 + ola) - (.022 - .010 * k) * campana(a - 1.75, .60);
          return (a, max(y, lineaPelo(a) / r.alto + .0004 + .010 * k * sin(t * pi)));
        }

        V3 en(double t) {
          final (a, y) = va(t);
          final yy = min(y, .1150) * r.alto, volumen = deNuca ? .0045 : .0048;
          // El volumen: se levanta al salir de la raya y vuelve a pegarse atrás.
          return punto(l * a, yy) + normal(l * a, yy) * (.0004 + (alza + volumen * sin(pi * pow(t, .55))) * suave(0, .07, t) * (1 - suave(.80, 1, t)));
        }

        final desde = m.cuantos;
        for (var j = 0; j < filas; j++) {
          // Cada una con sus cortes corridos: si caen todos juntos se ve un escalón.
          final t = (j / (filas - 1) + corre * sin(pi * j / (filas - 1))).clamp(0.0, 1.0), q = en(t), d = (en(min(1, t + .025)) - en(max(0, t - .025))).unidad;
          final (a, y) = va(t);
          final nn = normal(l * a, min(y, .1140) * r.alto), lado = d.cruz(nn).unidad;
          final w2 = ancho * (.55 + .45 * suave(0, .15, t)) * (1 - .55 * suave(.75, 1, t));
          // El brillo cruza el pelo en una franja, como en un pelo lacio.
          final franja = 1 + .55 * campana(t - .26 - .05 * sin(ola), .10);
          for (final e in const [-1.0, 1.0]) {
            m.vertice((q + lado * (w2 * e)) * escala, (nn + lado * (.55 * e)).unidad, marco: marco, color: tinte(luz * franja * (.78 + .22 * suave(0, .12, t))), brillo: .16);
          }
        }
        m
          ..rejilla(desde, filas, 2)
          ..rejilla(desde, filas, 2, alReves: true);
      }
    }
  }

  /// Pelo en mechones: las hebras de cada uno nacen separadas y se juntan en la punta, peinadas
  /// hacia el frente y a un lado, con el flequillo levantado.
  void _mechones(ConstructorMalla m, int marco, double escala) {
    final azar = Random(71), base = tono(r.pelo);
    var puestos = 0;
    for (var i = 0; i < 4000 && puestos < 170; i++) {
      final a = (azar.nextDouble() * 2 - 1) * pi, y = (.046 + .070 * azar.nextDouble()) * r.alto;
      if (azar.nextDouble() > w(y) / (.076 * r.ancho) || pelo(a, y) < .75) continue;
      puestos++;
      final p = punto(a, y), nn = normal(a, y), delante = suave(.010, .065, p.z), arriba = suave(.040, .075, y / r.alto);
      final rumbo = V3(-.50 + .85 * (azar.nextDouble() - .5) - .3 * delante, .10 + .75 * delante, .80 - .25 * delante + .5 * (azar.nextDouble() - .5));
      final d = ((rumbo - nn * rumbo.punto(nn)).unidad + nn * (.10 + .26 * delante + .16 * azar.nextDouble())).unidad;
      final largo = (.0200 + .0100 * arriba + .0050 * delante) * (.80 + .50 * azar.nextDouble());
      final junta = p + d * largo, lado = d.cruz(nn).unidad, luz = .85 + .75 * azar.nextDouble();
      for (var k = 0; k < 7; k++) {
        final u = (azar.nextDouble() * 2 - 1) * .0052, v = (azar.nextDouble() * 2 - 1) * .0050;
        final raizP = p + lado * u + (d - nn * d.punto(nn)).unidad * v - nn * (.0030 + u.abs() * .25);
        final va = junta + lado * (u * .22) + nn * ((azar.nextDouble() - .5) * .0022) - raizP;
        final claro = luz * (azar.nextDouble() < .22 ? 1.7 : .65 + .6 * azar.nextDouble());
        m.mecha(raizP * escala, va.unidad, V3(-.30, -.30, .10) - nn * .25, nn, va.largo * (.88 + .24 * azar.nextDouble()), .0010 + .0007 * azar.nextDouble(), marco: marco, raiz: (base.$1 * .50, base.$2 * .50, base.$3 * .50), punta: (min(1.0, (base.$1 + .030) * claro), min(1.0, (base.$2 + .024) * claro), min(1.0, (base.$3 + .018) * claro)));
      }
    }
  }

  /// Rapado: los pelitos parados que se ven contra la luz en el borde de la cabeza.
  void _pelusa(ConstructorMalla m, int marco, double escala) {
    final azar = Random(67), base = tono(r.pelo);
    var puestos = 0;
    for (var i = 0; i < 9000 && puestos < 520; i++) {
      final a = (azar.nextDouble() * 2 - 1) * pi, y = (.0 + .114 * azar.nextDouble()) * r.alto;
      if (azar.nextDouble() > w(y) / (.076 * r.ancho) || pelo(a, y) < .9) continue;
      puestos++;
      final p = punto(a, y), n = normal(a, y), rumbo = V3((azar.nextDouble() - .5) * .9, -.35, .9), claro = 1.2 + 1.5 * azar.nextDouble();
      final d = ((rumbo - n * rumbo.punto(n)).unidad * .55 + n * (.55 + .35 * azar.nextDouble())).unidad;
      m.mecha((p - n * .0006) * escala, d, V3.cero, n, .0016 + .0010 * azar.nextDouble(), .00055 + .0003 * azar.nextDouble(), marco: marco, raiz: base, punta: (base.$1 * claro, base.$2 * claro, base.$3 * claro));
    }
  }

  /// Pelo lacio, hebra por hebra: sale de la coronilla hacia adelante y de lado, y las puntas caen
  /// sobre la frente en mechones desiguales.
  void _lacio(ConstructorMalla m, int marco, double escala) {
    final azar = Random(23), base = tono(r.pelo);
    const n = 1250;
    var puestas = 0;
    for (var i = 0; i < n * 12 && puestas < n; i++) {
      final a = (azar.nextDouble() * 2 - 1) * pi, y = (.004 + .112 * azar.nextDouble()) * r.alto, yy = y / r.alto;
      if (azar.nextDouble() > w(y) / (.076 * r.ancho) || pelo(a, y) < .6) continue;
      final arriba = suave(.036, .070, yy), delante = suave(.015, .065, punto(a, y).z);
      if (arriba < .15 && azar.nextDouble() < .25) continue;
      puestas++;
      final p = punto(a, y), nn = normal(a, y);
      // Las vecinas van juntas: cada mechón tiene su rumbo y su largo.
      final mechon = sin(p.x * 150 + 2.1) + .7 * sin(p.x * 310 + p.z * 60), suelta = (azar.nextDouble() - .5) * .34;
      final rumbo = V3(.55 + .55 * delante + .24 * mechon + suelta, .10 - .62 * delante, .9 - .30 * delante);
      var d = (rumbo - nn * rumbo.punto(nn)).unidad;
      final abajo = V3(0, -1, -.18), lados = (abajo - nn * abajo.punto(nn)).unidad;
      d = (d * arriba + lados * (1 - arriba) + nn * (.05 + .24 * arriba + .20 * azar.nextDouble() * arriba)).unidad;
      final largo = (.0095 + .0190 * arriba + .0050 * delante * arriba) * (.80 + .18 * mechon.abs() + .30 * azar.nextDouble());
      final claro = azar.nextDouble() < .14 ? 2.0 : .8 + azar.nextDouble() * .8;
      final raiz = (base.$1 * .55, base.$2 * .55, base.$3 * .55);
      final punta = ((base.$1 + .030) * claro, (base.$2 + .024) * claro, (base.$3 + .020) * claro);
      m.mecha((p - nn * .002) * escala, d, V3(.10 * mechon, -.35, .10) - nn * (.18 + .25 * arriba), nn, largo, .0011 + .0009 * azar.nextDouble(), marco: marco, raiz: raiz, punta: punta);
    }
  }

  /// Cuánta barba hay en (x, y): el mentón, el filo de la quijada, el bigote y la mosca.
  double _barba(double x, double y) {
    final ax = x.abs();
    if (r.fino) {
      // Cerrada: baja de la patilla por el filo de la quijada, tupida en el mentón; el bigote se
      // abre en el medio y cae a los lados de la boca; en las mejillas, rala.
      final filo = curva(const [(.0, -.1090), (.018, -.1075), (.032, -.1030), (.044, -.0965), (.051, -.0860), (.058, -.0660), (.063, -.0440), (.067, -.0200)], ax);
      final d = y - filo, borde = (d > 0 ? campana(d, .0092 + .0022 * campana(ax, .020)) : campana(d, .0046)) * (1 - .62 * suave(.046, .060, ax));
      // Saliendo: más rala mientras más sube por la mejilla, con claros, hasta la patilla.
      final tope = curva(const [(.026, -.0800), (.034, -.0640), (.044, -.0510), (.054, -.0340), (.060, -.0150), (.067, .0)], ax), claros = .68 + .32 * sin(ax * 900 + y * 420) * sin(y * 760 - ax * 310);
      final mejilla = d > 0 ? suave(.026, .038, ax) * (1 - suave(tope - .010, tope + .006, y)) * (.03 + .24 * campana(d, .013)) * claros * (1 - .35 * suave(-.030, -.012, y)) : 0.0;
      final arco = -.0532 - .16 * max(0, ax - .012), bigote = .58 * campana(y - arco, .0036) * suave(.0020, .0085, ax) * (1 - suave(.026, .034, ax));
      final cae = .30 * campana(ax - .0315, .0036) * suave(-.082, -.076, y) * suave(-.052, -.058, y);
      final mosca = .80 * campana(ax, .0090) * campana(y + .0820 + _grueso, .0019) + .35 * campana(ax, .0030) * campana(y + .0870 + _grueso, .0035);
      // Hacia el cuello y la oreja se va perdiendo, sin un corte.
      final pierde = 1 - suave(.86, .975, ax * r.ancho / w(y * r.alto)) * suave(-.030, -.050, y);
      return max(max(borde, mejilla) * pierde, max(bigote, max(cae, mosca))).clamp(0.0, 1.0);
    }
    final menton = campana(ax, .022) * campana(y + .1015, .0085);
    final filo = suave(.016, .030, ax) * campana(y - curva(const [(.0, -.106), (.030, -.099), (.048, -.080), (.058, -.052), (.066, -.030)], ax), .0070) * (1 - .75 * suave(.040, .060, ax));
    final bigote = .50 * campana(y - (-.0545 - .05 * max(0, ax - .012)), .0030) * suave(.003, .010, ax) * (1 - suave(.024, .033, ax));
    final baja = .55 * campana(ax - .031, .0040) * campana(y + .076, .0130);
    final mosca = .60 * campana(ax, .0050) * campana(y + .0835, .0035);
    return max(max(menton, filo), max(bigote, max(baja, mosca))).clamp(0.0, 1.0);
  }

  /// Dónde crece la barba de unos días: bigote, mentón y quijada, y rala en la mejilla baja.
  double _rastrojo(double x, double y) {
    final ax = x.abs();
    if (ax < .027 && y > -.0790 - _grueso && y < -.0565) return 0; // Los labios.
    final sube = curva(const [(.0, -.0790), (.026, -.0760), (.034, -.0620), (.046, -.0500), (.058, -.0300), (.066, -.0150)], ax);
    final quijada = (1 - suave(sube - .006, sube + .006, y)) * (.42 + .40 * campana(ax, .022));
    final bigote = .85 * campana(y - (-.0525 - .10 * max(0, ax - .012)), .0036) * suave(.0010, .0050, ax) * (1 - suave(.026, .034, ax));
    return (max(quijada, bigote) * r.rastrojo).clamp(0.0, 1.0);
  }

  void _pelitos(ConstructorMalla m, int marco, double escala) {
    if (r.rastrojo <= 0) return;
    final azar = Random(29), base = tono(r.pelo);
    var puestos = 0;
    for (var i = 0; i < 6000 && puestos < 340 * r.rastrojo; i++) {
      final x = (azar.nextDouble() * 2 - 1) * .062, y = -.030 - azar.nextDouble() * .085;
      if (azar.nextDouble() > _rastrojo(x, y)) continue;
      final yy = y * r.alto, sx = x * r.ancho / w(yy);
      if (sx.abs() > .97) continue;
      puestos++;
      final a = asin(sx), p = punto(a, yy), n = normal(a, yy), cae = V3(x * 7 + (azar.nextDouble() - .5) * .9, -1, .2);
      final d = ((cae - n * cae.punto(n)).unidad + n * (.25 + .30 * azar.nextDouble())).unidad, claro = 1.4 + azar.nextDouble() * 1.6;
      final desde = m.cuantos;
      m.mecha((p - n * .0005) * escala, d, const V3(0, -.2, 0), n, .0019 + .0016 * azar.nextDouble(), .0005 + .0002 * azar.nextDouble(), marco: marco, raiz: base, punta: (base.$1 * claro, base.$2 * claro, base.$3 * claro));
      acompana(m, desde, a, yy, escala);
    }
  }

  /// Los pelos de la barba que se salen del mentón.
  void _chiva(ConstructorMalla m, int marco, double escala) {
    final azar = Random(4), base = tono(r.pelo);
    if (r.chiva < .5) return; // Rala: con lo pintado basta.
    if (r.fino) {
      // Vellos cortos y finos, cada uno con su rumbo, por toda la barba.
      var puestos = 0;
      for (var i = 0; i < 16000 && puestos < 900; i++) {
        final x = (azar.nextDouble() * 2 - 1) * .065, y = -.010 - azar.nextDouble() * .104;
        if (x.abs() < .027 && y > -.0790 - _grueso && y < -.0565) continue; // Los labios.
        if (y > -.0860 + .25 * max(0, x.abs() - .030)) continue; // El bigote y la mejilla, tan cortos, van solo pintados.
        if (azar.nextDouble() > pow(_barba(x, y), 1.7)) continue;
        final yy = y * r.alto, sx = x * r.ancho / w(yy);
        if (sx.abs() > .97) continue;
        puestos++;
        final a = asin(sx), p = punto(a, yy), n = normal(a, yy), cae = V3(x * 7 + (azar.nextDouble() - .5) * .7, -1, .2);
        final d = ((cae - n * cae.punto(n)).unidad + n * (.22 + .30 * azar.nextDouble())).unidad, claro = 1.3 + azar.nextDouble() * 1.3;
        final desde = m.cuantos;
        m.mecha((p - n * .0006) * escala, d, const V3(0, -.2, 0), n, .0030 + .0034 * azar.nextDouble() * campana(x, .03), .0005 + .0002 * azar.nextDouble(), marco: marco, raiz: (base.$1 * 1.3, base.$2 * 1.3, base.$3 * 1.3), punta: (base.$1 * claro, base.$2 * claro, base.$3 * claro));
        acompana(m, desde, a, yy, escala);
      }
      return;
    }
    for (var i = 0; i < 1800 * r.chiva; i++) {
      final x = (azar.nextDouble() * 2 - 1) * .042, y = -.092 - azar.nextDouble() * .022;
      if (azar.nextDouble() > _barba(x, y) * .34) continue;
      final yy = y * r.alto, a = asin((x * r.ancho / w(yy)).clamp(-.98, .98));
      final p = punto(a, yy), n = normal(a, yy);
      final d = (V3(x * 8, -1, .25) - n * V3(x * 8, -1, .25).punto(n)).unidad + n * .35;
      final desde = m.cuantos;
      m.mecha((p - n * .0006) * escala, d.unidad, const V3(0, -.3, 0), n, .0052 + .0030 * azar.nextDouble(), .0012, marco: marco, raiz: base, punta: (base.$1 * 1.7, base.$2 * 1.6, base.$3 * 1.5));
      acompana(m, desde, a, yy, escala);
    }
  }

  /// Cuánta barbita hay en (x, y): una franja en el borde del mentón, más rala hacia arriba.
  double _borde(double x, double y) {
    final ax = x.abs(), d = y - curva(const [(.0, -.1060), (.014, -.1045), (.026, -.0985), (.036, -.0900), (.044, -.0810)], ax);
    return (d > 0 ? campana(d, .0026) : campana(d, .0034)) * (.62 + .38 * suave(.006, .020, ax)) * (1 - suave(.029, .038, ax)) * r.perilla;
  }

  /// Los vellos de la barbita, uno por uno.
  void _perilla(ConstructorMalla m, int marco, double escala) {
    if (r.perilla <= 0) return;
    final azar = Random(17), base = tono(r.pelo);
    var puestos = 0;
    for (var i = 0; i < 6000 && puestos < 190; i++) {
      final x = (azar.nextDouble() * 2 - 1) * .042, y = -.082 - azar.nextDouble() * .030;
      if (azar.nextDouble() > pow(_borde(x, y), 1.4)) continue;
      puestos++;
      final yy = y * r.alto, a = asin((x * r.ancho / w(yy)).clamp(-.98, .98));
      final p = punto(a, yy), n = normal(a, yy), cae = V3(x * 9 + (azar.nextDouble() - .5) * .5, -1, .2);
      final d = ((cae - n * cae.punto(n)).unidad + n * (.28 + .25 * azar.nextDouble())).unidad;
      final claro = 1.6 + azar.nextDouble() * 1.4;
      final desde = m.cuantos;
      m.mecha((p - n * .0006) * escala, d, const V3(0, -.2, 0), n, .0022 + .0016 * azar.nextDouble(), .0005 + .0003 * azar.nextDouble(), marco: marco, raiz: base, punta: (base.$1 * claro, base.$2 * claro, base.$3 * claro));
      acompana(m, desde, a, yy, escala);
    }
  }

  double vDe(double y) => .004 + .992 * (1 - (y / r.alto - abajo) / (arriba - abajo));

  // --- La piel ------------------------------------------------------------------------------

  Offset _p(double x, double y) {
    final yy = y * r.alto;
    final a = asin((x * r.ancho / w(yy)).clamp(-1.0, 1.0));
    return Offset(uDe(a) * anchoCara, vDe(yy) * altoCara);
  }

  Path _linea(List<(double, double)> p, {double lado = 1, bool cierra = false}) {
    final q = [for (final (x, y) in p) _p(x * lado, y)];
    final s = Path()..moveTo(q.first.dx, q.first.dy);
    final n = q.length;
    for (var i = 0; i < (cierra ? n : n - 1); i++) {
      final a = q[cierra ? (i - 1 + n) % n : max(0, i - 1)], b = q[i % n], c = q[(i + 1) % n], d = q[cierra ? (i + 2) % n : min(n - 1, i + 2)];
      s.cubicTo(b.dx + (c.dx - a.dx) / 6, b.dy + (c.dy - a.dy) / 6, c.dx - (d.dx - b.dx) / 6, c.dy - (d.dy - b.dy) / 6, c.dx, c.dy);
    }
    if (cierra) s.close();
    return s;
  }

  void _mancha(Canvas c, double x, double y, double rx, double ry, Color color, double borroso) {
    final p = _p(x, y), q = _p(x + (x > 0 ? -rx : rx), y), s = _p(x, y + ry);
    c.drawOval(
      Rect.fromCenter(center: p, width: (q.dx - p.dx).abs() * 2, height: (s.dy - p.dy).abs() * 2),
      Paint()
        ..color = color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, borroso),
    );
  }

  /// Cejas con su arco, que se afinan y caen hacia la sien. Cada pelo sigue su rumbo: parados al
  /// comienzo, acostados al final.
  void _cejas(Canvas c, Color tinta, double frunce, Paint Function(Color, double, [double]) pluma) {
    for (final l in const [-1.0, 1.0]) {
      final azar = Random(41), corte = r.cejaCorte && l < 0;
      double alto(double t) => curva(_molde != null ? (r.femenino > 0 ? const [(0.0, .0158), (.30, .0186), (.62, .0212), (.82, .0204), (1.0, .0172)] : const [(0.0, .0160), (.30, .0177), (.62, .0190), (.82, .0189), (1.0, .0174)]) : r.cejaCurva > .3 ? [(0.0, .0158), (.30, .0182), (.62, .0200 + .0016 * r.cejaCurva), (.82, .0190), (1.0, .0158)] : r.cejaCurva < 0 ? const [(0.0, .0140), (.30, .0166), (.62, .0188), (.82, .0194), (1.0, .0184)] : r.cejaCurva <= 0 ? const [(0.0, .0160), (.30, .0180), (.62, .0188), (.82, .0184), (1.0, .0170)] : const [(0.0, .0160), (.30, .0176), (.62, .0184), (.82, .0174), (1.0, .0148)], t) - r.cejaBaja - frunce * (1 - t);
      double grosor(double t) => curva([(0.0, .0024), (.12, .0038), (.40, .0039), (.68, .0029), (1.0, r.cejaCurva < 0 ? .0021 : r.cejaCurva <= 0 ? .0019 : .0010)], t) * r.cejaGruesa;
      double largo(double t) => .0118 + .0385 * t;
      // La rayita de la ceja izquierda: una línea inclinada sin pelo, y de ahí a la sien, rala.
      double tupida(double t, double h) => corte ? (1 - campana(t - .64 - .07 * h, .048)) * (t > .66 ? (_molde != null ? .80 : .50) : 1) : 1;
      for (final (t0, t1) in corte ? const [(0.0, .54), (.76, 1.0)] : const [(0.0, 1.0)]) {
        double t(int i) => t0 + (t1 - t0) * i / 10;
        c.drawPath(
          _linea([for (var i = 0; i <= 10; i++) (largo(t(i)), alto(t(i)) + grosor(t(i)) * .7), for (var i = 10; i >= 0; i--) (largo(t(i)), alto(t(i)) - grosor(t(i)) * .7)], lado: l, cierra: true),
          Paint()
            ..color = tinta.withValues(alpha: .30 * r.cejaTinta * (t0 > 0 ? .6 : 1))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
      }
      for (var i = 0; i < 620; i++) {
        final t = pow(azar.nextDouble(), 1.10).toDouble(), h = azar.nextDouble() * 2 - 1, y = alto(t) + h * grosor(t), x = largo(t);
        if (azar.nextDouble() > tupida(t, h)) continue;
        // De abajo suben y de arriba bajan: se juntan en el lomo.
        final sube = t < .18 ? (r.cejaCurva < 0 ? .9 : 1.6) : .75 - 1.35 * t - .55 * h, l2 = (.0026 + .0022 * azar.nextDouble()) * (corte && (t - .56).abs() < .09 ? .4 : 1);
        final n = sqrt(1 + sube * sube), borde = 1 - .50 * h.abs();
        final a = _p(l * x, y), b = _p(l * (x + l2 / n), y + l2 * sube / n);
        c.drawLine(a, b, pluma(tinta.withValues(alpha: (.20 + .42 * azar.nextDouble()) * borde * r.cejaTinta * (t < .10 ? (r.cejaCurva < 0 ? .32 : .50) : 1 - (r.cejaCurva <= 0 ? .62 : .30) * suave(.6, 1, t))), .65 + .4 * azar.nextDouble()));
      }
    }
  }

  static Color _oscuro(Color c, double f, [double rojo = 1]) => Color.from(alpha: 1, red: min(1, c.r * f * rojo), green: c.g * f, blue: c.b * f);

  void pintar(Canvas c, Color piel, Gesto g) {
    final azar = Random(7);
    const zona = Rect.fromLTWH(0, 0, anchoCara, altoCara);
    c
      ..save()
      ..clipRect(zona)
      ..drawRect(zona, Paint()..color = piel);
    final sombra = _oscuro(piel, .52, 1.12), honda = _oscuro(piel, .34, 1.2), rojo = _oscuro(piel, .86, 1.14);
    Color con(Color k, double a) => k.withValues(alpha: a);
    Paint pluma(Color k, double ancho, [double borroso = 0]) => Paint()
      ..color = k
      ..style = PaintingStyle.stroke
      ..strokeWidth = ancho
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = borroso > 0 ? MaskFilter.blur(BlurStyle.normal, borroso) : null;

    // Tonos grandes: frente clara, mejillas rosadas, quijada y cuello más oscuros.
    _mancha(c, 0, .045, .040, .018, con(_oscuro(piel, 1.10), .5), 22);
    for (final l in const [-1.0, 1.0]) {
      _mancha(c, l * .040, -.034, .020, .016, con(rojo, .50), 16);
      _mancha(c, l * .044, -.020, .012, .006, con(_oscuro(piel, 1.12), .45), 8);
      // El hueco de la mejilla, en las caras delgadas.
      _mancha(c, l * .050, -.056, .010, .016, con(sombra, .30 * (1 - r.mejillas)), 12);
      if (r.demacrado > 0) {
        _mancha(c, l * .0480, -.0530, .0085, .0170, con(sombra, .15 * r.demacrado), 11);
        _mancha(c, l * .0400, -.0640, .0050, .0110, con(sombra, .13 * r.demacrado), 8);
        _mancha(c, l * .0610, .0240, .0060, .0120, con(sombra, .22 * r.demacrado), 9);
      }
      // Cuencas de los ojos.
      _mancha(c, l * .031, .0075, .016, .0065, con(sombra, (.42 - .14 * r.femenino) * r.cuenca), 6);
      _mancha(c, l * .0165, .0035, .004, .007, con(sombra, (.48 - .20 * r.femenino) * r.cuenca), 5);
      _mancha(c, l * .031, -.0105, .012, .0035, con(sombra, .26), 5);
    }
    c.drawRect(Rect.fromLTRB(0, _p(0, -.112).dy, anchoCara, altoCara), Paint()..shader = Gradient.linear(Offset(0, _p(0, -.106).dy), Offset(0, _p(0, -.128).dy), [con(sombra, 0), con(sombra, .24)]));

    // La piel de verdad no es pareja: manchas suaves, más roja en la nariz, los pómulos y el mentón.
    for (var i = 0; i < 150; i++) {
      final o = Offset(60 + azar.nextDouble() * (anchoCara - 120), 130 + azar.nextDouble() * (altoCara - 150));
      c.drawCircle(
        o,
        5 + azar.nextDouble() * 16,
        Paint()
          ..color = con(azar.nextBool() ? _oscuro(piel, .86, 1.10) : _oscuro(piel, 1.10), .07 + .09 * azar.nextDouble())
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    _mancha(c, 0, -.034, .012, .009, con(rojo, .42), 7);
    _mancha(c, 0, -.099, .014, .008, con(rojo, .25), 8);
    _mancha(c, 0, -.1005, .008, .004, con(_oscuro(piel, 1.14), .38), 6);
    for (final l in const [-1.0, 1.0]) {
      // Brillo en el pómulo y en el arco de la ceja; sombra en la sien y bajo el pómulo.
      _mancha(c, l * .041, -.0165, .009, .0035, con(_oscuro(piel, 1.22), .42), 5);
      _mancha(c, l * .030, .0275, .012, .003, con(_oscuro(piel, 1.16), .34), 5);
      _mancha(c, l * .062, .030, .007, .016, con(sombra, .24), 12);
      _mancha(c, l * .057, -.040, .012, .008, con(sombra, .10 + .16 * (1 - r.mejillas).clamp(0, 1)), 11);
      // El borde de la quijada.
      c.drawPath(_linea([(.064, -.052), (.052, -.088), (.030, -.108), (.006, -.113)], lado: l), pluma(con(sombra, .30 - .16 * r.femenino), 9, 7));
      if (r.cachetes > 0) {
        // El cachete redondo: luz en lo más lleno y sombra suave donde da la vuelta.
        _mancha(c, l * .0430, -.0290, .0125, .0080, con(_oscuro(piel, 1.20), .42), 9);
        _mancha(c, l * .0500, -.0600, .0150, .0045, con(sombra, .24), 9);
        _mancha(c, l * .0640, -.0400, .0040, .0150, con(sombra, .20), 9);
        _mancha(c, l * .0270, -.0440, .0028, .0080, con(sombra, .22), 5);
      }
      if (r.arcos > 0) {
        // El arco de la ceja recibe luz por encima; arriba y en la cuenca, sombra.
        _mancha(c, l * .0310, .0275, .0140, .0032, con(_oscuro(piel, 1.22), .44), 5);
        _mancha(c, l * .0300, .0405, .0150, .0028, con(sombra, .17), 7);
        _mancha(c, l * .0300, .0112, .0130, .0024, con(sombra, .30), 4);
      }
      // Rubor.
      if (r.femenino > 0) _mancha(c, l * .0450, -.0285, .0150, .0085, con(const Color(0xffd8604f), .26 * r.femenino), 13);
    }

    // Del filo de la quijada para abajo, y en la nuca, la piel toma el tono exacto del cuerpo.
    final cuello = Color.from(alpha: 1, red: min(1, piel.r * _pielCuello.$1), green: min(1, piel.g * _pielCuello.$2), blue: min(1, piel.b * _pielCuello.$3));
    const franjas = 160;
    for (var i = 0; i < franjas; i++) {
      final a = (1 - pow(1 - (2 * ((i + .5) / franjas) - 1).abs(), 1 / 1.9)) * pi, k = suave(.75, 1.55, a);
      final y0 = vDe((-.1075 + .0475 * k) * r.alto) * altoCara, y1 = vDe((-.1165 + .0085 * k) * r.alto) * altoCara;
      c.drawRect(Rect.fromLTRB(i * anchoCara / franjas, y0, (i + 1) * anchoCara / franjas, altoCara), Paint()
        ..isAntiAlias = false
        ..shader = Gradient.linear(Offset(0, y0), Offset(0, y1), [con(cuello, 0), con(cuello, 1)]));
    }

    if (r.arrugas > 0) {
      // La edad: frente, entrecejo, patas de gallo, ojeras y el surco al lado de la boca.
      final e = r.arrugas;
      for (var k = 0; k < 3; k++) {
        final y = .034 + k * .0088, w = .030 - k * .003;
        c.drawPath(_linea([(-w, y - .0016), (-w * .5, y + .0004), (-w * .1, y - .0004), (w * .4, y + .0006), (w, y - .0014)]), pluma(con(sombra, .34 * e), 1.8, 1.2));
        c.drawPath(_linea([(-w, y - .0034), (0, y - .0020), (w, y - .0032)]), pluma(con(_oscuro(piel, 1.14), .30 * e), 2.2, 1.6));
      }
      for (final l in const [-1.0, 1.0]) {
        c.drawPath(_linea([(.0048, .011), (.0058, .0165), (.0052, .0225)], lado: l), pluma(con(honda, .34 * e), 2, 1.2));
        for (var k = 0; k < 3; k++) {
          c.drawPath(_linea([(.0480, .0012 - k * .0016), (.0530, .0034 - k * .0040), (.0565, .0046 - k * .0056)], lado: l), pluma(con(honda, .30 * e), 1.4, .9));
        }
        _mancha(c, l * .0300, -.0105, .0120, .0036, con(const Color(0xff6a4048), .36 * e), 4);
        c
          ..drawPath(_linea([(.0185, -.0080), (.0265, -.0138), (.0360, -.0136), (.0430, -.0092)], lado: l), pluma(con(honda, .34 * e), 1.9, 1.3))
          ..drawPath(_linea([(.0215, -.0420), (.0295, -.0520), (.0330, -.0650), (.0325, -.0730)], lado: l), pluma(con(honda, .36 * e), 2.4, 1.7));
      }
    }

    // Barba: una sombra en la quijada, el bigote y el mentón, con puntitos.
    if (r.barba > 0) {
      final zonaBarba = Path()
        ..addPath(
          _linea([(-.0655, -.030), (-.058, -.066), (-.034, -.080), (-.026, -.056), (-.010, -.0515), (.010, -.0515), (.026, -.056), (.034, -.080), (.058, -.066), (.0655, -.030), (.0665, -.085), (.050, -.104), (.020, -.116), (-.020, -.116), (-.050, -.104), (-.0665, -.085)], cierra: true),
          Offset.zero,
        );
      c.drawPath(
        zonaBarba,
        Paint()
          ..color = const Color(0xff2a2220).withValues(alpha: .26 * r.barba)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
      final punto = Paint();
      for (var i = 0; i < 2600 * r.barba; i++) {
        final x = (azar.nextDouble() * 2 - 1) * .062, y = -.050 - azar.nextDouble() * .066;
        if (x.abs() * r.ancho > w(y * r.alto) * .95) continue;
        final boca = x.abs() < .026 && y > -.0785 && y < -.0565;
        if (boca || (y > -.070 && x.abs() < .046 && x.abs() > .026)) continue;
        // Más cerrada en el mentón.
        if (azar.nextDouble() > .45 + .55 * campana(x, .018)) continue;
        punto.color = const Color(0xff1c1513).withValues(alpha: .16 + .34 * azar.nextDouble() * r.barba);
        final p = _p(x, y);
        c.drawLine(p, p + Offset(azar.nextDouble() - .5, 2.2), punto..strokeWidth = 1);
      }
    }

    // La barba cerrada, pelo por pelo.
    if (r.chiva > 0 && r.fino) {
      final az = Random(53);
      for (var y = -.006; y > -.1165; y -= .0026) {
        for (var x = -.066; x <= .066; x += .0030) {
          if (x.abs() * r.ancho > w(y * r.alto) * .985) continue;
          final k = _barba(x, y);
          if (k > .06) _mancha(c, x, y, .0026, .0022, con(const Color(0xff1e1614), .62 * k * (.35 + .65 * k)), 2.6);
        }
      }
      for (var i = 0; i < 46000; i++) {
        final x = (az.nextDouble() * 2 - 1) * .067, y = -.006 - az.nextDouble() * .112;
        if (x.abs() * r.ancho > w(y * r.alto) * .985) continue;
        if (az.nextDouble() > _barba(x, y) * .85) continue;
        // El bigote se peina hacia afuera; la mejilla, hacia abajo y adelante.
        final p = _p(x, y), giro = y > -.066 && x.abs() < .030 ? pi / 2 - x.sign * .75 : pi / 2 + x * 5, s = (az.nextDouble() - .5) * .9;
        c.drawLine(p, p + Offset(cos(giro + s), sin(giro + s)) * (2.4 + 4.6 * az.nextDouble()), pluma(con(Color.lerp(Color(r.pelo), const Color(0xff4c3a30), az.nextDouble() * (y > -.066 && x.abs() < .036 ? .9 : .5))!, y > -.066 && x.abs() < .036 ? .50 : .72), .62));
      }
    } else if (r.chiva > 0) {
      for (var i = 0; i < 16000; i++) {
        final x = (azar.nextDouble() * 2 - 1) * .064, y = -.046 - azar.nextDouble() * .072;
        if (x.abs() * r.ancho > w(y * r.alto) * .95) continue;
        if (azar.nextDouble() > _barba(x, y) * (.30 + .70 * r.chiva) * min(1, r.chiva * 1.4)) continue;
        final p = _p(x, y), g = pi / 2 + x * 9 + (azar.nextDouble() - .5) * .9, largoP = 2.2 + 2.6 * azar.nextDouble();
        c.drawLine(p, p + Offset(cos(g) * -x.sign.abs(), sin(g)) * largoP, pluma(con(Color.lerp(Color(r.pelo), const Color(0xff4a382e), azar.nextDouble() * .6)!, .42), .75));
      }
    }

    if (r.rastrojo > 0) {
      // Con su propio azar, para no cambiar a los demás.
      final az = Random(59);
      for (var i = 0; i < 24000; i++) {
        final x = (az.nextDouble() * 2 - 1) * .066, y = -.016 - az.nextDouble() * .102;
        if (x.abs() * r.ancho > w(y * r.alto) * .985 || az.nextDouble() > _rastrojo(x, y) * .40) continue;
        final p = _p(x, y), g = pi / 2 + x * 6 + (az.nextDouble() - .5) * 1.1;
        c.drawLine(p, p + Offset(cos(g), sin(g)) * (1.8 + 2.4 * az.nextDouble()), pluma(con(Color.lerp(Color(r.pelo), const Color(0xff5a483e), az.nextDouble() * .7)!, .48), .6));
      }
    }

    if (r.perilla > 0) {
      // La barbita: la sombra de la piel y los vellos. Con su propio azar, para no cambiar a los demás.
      final az = Random(31);
      c.drawPath(_linea([(-.034, -.092), (-.025, -.0990), (-.013, -.1045), (0, -.1060), (.013, -.1045), (.025, -.0990), (.034, -.092)]), pluma(con(const Color(0xff2a2220), .26 * r.perilla), 11, 6));
      for (var i = 0; i < 26000; i++) {
        final x = (az.nextDouble() * 2 - 1) * .044, y = -.074 - az.nextDouble() * .042;
        if (az.nextDouble() > _borde(x, y) * .46) continue;
        final p = _p(x, y), giro = pi / 2 - x * 14 + (az.nextDouble() - .5) * .7;
        c.drawLine(p, p + Offset(cos(giro), sin(giro)) * (2.6 + 3.6 * az.nextDouble()), pluma(con(Color.lerp(Color(r.pelo), const Color(0xff4c3a30), az.nextDouble() * .7)!, .58), .62));
      }
      // El bigote afeitado: apenas un tono más frío.
      for (final l in const [-1.0, 1.0]) {
        _mancha(c, l * .0135, -.0530, .0100, .0032, con(const Color(0xff4b4038), .13), 5);
      }
      for (var i = 0; i < 260; i++) {
        final x = (az.nextDouble() * 2 - 1) * .027, y = -.0475 - az.nextDouble() * .0105 - x.abs() * .12;
        if (x.abs() < .002) continue;
        final p = _p(x, y);
        c.drawLine(p, p + Offset(x * 22, 1.8), pluma(con(const Color(0xff2a1e18), .10), .7));
      }
    }

    // Nariz. Con molde, la forma ya hace casi toda la sombra.
    final punta = -.037 * r.narizLargo, na = r.narizAncho, sn = _molde != null ? .35 : 1.0;
    for (final l in const [-1.0, 1.0]) {
      c
        ..drawPath(_linea([(.0085 * na, .012), (.0090 * na, -.008), (.0125 * na, punta + .006)], lado: l), pluma(con(sombra, (.34 - .16 * r.femenino) * sn), 8, 5))
        ..drawPath(_linea([(.0135 * na, punta + .006), (.0185 * na, punta + .001), (.0182 * na, punta - .005), (.0140 * na, punta - .0075)], lado: l), pluma(con(honda, .36 * sn), 2.4, 1.8))
        ..drawPath(_linea([(.0040 * na, punta - .0072), (.0085 * na, punta - .0052), (.0125 * na, punta - .0070), (.0082 * na, punta - .0088)], lado: l, cierra: true), Paint()
          ..color = con(_oscuro(piel, r.fino ? .22 : .16, 1.3), _molde != null ? .50 : r.perfil == Nariz.gruesa ? .62 : r.fino ? .80 : .92)
          ..maskFilter = r.fino ? const MaskFilter.blur(BlurStyle.normal, .9) : null);
    }
    c
      ..drawPath(_linea([(0, .010), (0, -.012), (0, punta + .006)]), pluma(con(_oscuro(piel, 1.16), .40), 7, 4.5))
      ..drawPath(_linea([(-.010 * na, punta - .0092), (0, punta - .0105), (.010 * na, punta - .0092)]), pluma(con(sombra, r.perfil == Nariz.gruesa ? .18 : .42), 4, 2.8));
    _mancha(c, 0, punta + .002, .006, .004, con(_oscuro(piel, 1.22), .42), 3.5);
    // Por debajo, la luz que rebota: si no, la base de la nariz es una sola sombra.
    if (r.perfil == Nariz.gruesa) _mancha(c, 0, punta - .0082, .0060 * na, .0034, con(_oscuro(piel, 1.30), .85), 2.6);
    if (r.fino) {
      // La bola de la punta, el brillo de las alas y el pliegue que las separa de la mejilla.
      _mancha(c, 0, punta - .0030, .0085, .0032, con(rojo, .55), 4);
      _mancha(c, 0, punta + .0020, .0070 * na, .0046, con(_oscuro(piel, 1.18), .45), 3.5);
      _mancha(c, .0018, punta + .0030, .0026, .0020, con(_oscuro(piel, 1.36), .55), 1.8);
      for (final l in const [-1.0, 1.0]) {
        _mancha(c, l * .0142 * na, punta + .0004, .0024, .0026, con(_oscuro(piel, 1.20), .42), 2);
        c
          ..drawPath(_linea([(.0078 * na, punta + .0062), (.0098 * na, punta + .0010), (.0090 * na, punta - .0040)], lado: l), pluma(con(sombra, .34 * sn), 3, 2))
          ..drawPath(_linea([(.0150 * na, punta + .0068), (.0192 * na, punta + .0018), (.0190 * na, punta - .0045)], lado: l), pluma(con(honda, .34 * sn), 3, 2));
      }
    }

    // Ojos.
    final oa = .0150 * r.ojoAncho, cansada = g == Gesto.cansado || g == Gesto.ido, aprieta = switch (g) {
      Gesto.esfuerzo => .80,
      Gesto.dolor => .48,
      Gesto.ido => .66,
      Gesto.cansado => .80,
      _ => 1.0,
    };
    final arribaO = .0064 * r.ojoAlto * aprieta, abajoO = .0046 * r.ojoAlto * aprieta;
    for (final l in const [-1.0, 1.0]) {
      const cx = .0315;
      final cae = r.ojoCae;
      // El borde de cada párpado, de la nariz (t = -1) a la sien (1): el de arriba hace su arco más
      // cerca de la nariz y el de abajo, más cerca de la sien.
      double pa(double t) => -.0012 * (1 - t) * .5 - cae * (1 + t) * .5 + arribaO * pow(1 - pow((t + .12).abs() / (t < -.12 ? .88 : 1.12), 2.3), .80).toDouble();
      double pb(double t) => -.0012 * (1 - t) * .5 - cae * (1 + t) * .5 - abajoO * pow(1 - pow((t - .12).abs() / (t < .12 ? 1.12 : .88), 2.2), .85).toDouble();
      List<(double, double)> borde(double Function(double) f, double sube, [double pasa = 0]) => [for (var i = 0; i <= 10; i++) (cx + oa * (i / 5 - 1) * (1 + pasa), f(i / 5 - 1) + sube)];
      if (g == Gesto.dolor) {
        // Entrecierra los ojos, con arrugas al lado y debajo.
        for (var k = 0; k < 3; k++) {
          c.drawPath(_linea([(cx + oa * .95, .001 - k * .0006), (cx + oa * 1.35, .0050 - k * .0046)], lado: l), pluma(con(honda, .5), 1.8, 1));
        }
        c.drawPath(_linea([(cx - oa, -.0055), (cx, -.0085), (cx + oa, -.0048)], lado: l), pluma(con(honda, .42), 2.4, 1.5));
      }
      if (g == Gesto.parpadeo) {
        const baja = -.0030;
        _mancha(c, l * cx, .001, oa * .8, .004, con(_oscuro(piel, .94, 1.04), .9), 3);
        c
          ..drawPath(_linea([(cx - oa, -.0010), (cx - oa * .3, baja - .0008), (cx + oa * .4, baja - .0006), (cx + oa, .0002 - cae)], lado: l), pluma(con(const Color(0xff1d1210), .85), 2.2, .7))
          ..drawPath(_linea([(cx - oa * .9, .0050), (cx, .0072), (cx + oa * .9, .0048)], lado: l), pluma(con(honda, .45), 2, 1.2));
        for (var k = 0; k < 18; k++) {
          final t = k / 17 * 2 - 1, x = cx + oa * t, y = baja * (1 - t * t) - .0004;
          c.drawLine(_p(l * x, y), _p(l * (x + .0010 * (t + .2)), y - .0016), pluma(const Color(0x88140c0a), .8));
        }
        continue;
      }
      // La bolsa del párpado de arriba y la de abajo: la piel que rodea una bola.
      c
        ..drawPath(_linea(borde(pa, .0024), lado: l), pluma(con(_oscuro(piel, .90, 1.05), .70), 5, 2.2))
        ..drawPath(_linea(borde(pb, -.0018), lado: l), pluma(con(_oscuro(piel, 1.12), .42), 3, 1.6))
        ..drawPath(_linea([(cx - oa * .85, -abajoO - .0030), (cx, -abajoO - .0052), (cx + oa * .85, -abajoO - .0034)], lado: l), pluma(con(sombra, .30 + .25 * r.ojeras), 2.6, 1.9));
      final ojo = _linea([...borde(pa, 0), ...borde(pb, 0).reversed.skip(1).take(9)], lado: l, cierra: true);
      c
        ..save()
        ..clipPath(ojo)
        // El blanco del ojo no es blanco: es una bola en sombra, rosada en las esquinas.
        ..drawPath(ojo, Paint()..shader = Gradient.linear(_p(l * (cx - oa), 0), _p(l * (cx + oa), 0), _molde != null ? const [Color(0xff775c52), Color(0xffa3968e), Color(0xffa69a92), Color(0xff685048)] : r.contorno.isEmpty ? const [Color(0xffa98a7e), Color(0xffd9cec6), Color(0xffddd3cb), Color(0xff9c8277)] : const [Color(0xff8a6c60), Color(0xffb5a8a0), Color(0xffb9aca4), Color(0xff785e54)], const [0, .28, .72, 1]));
      final iris = _p(l * (cx - .0004), g == Gesto.ido ? .0034 : (cansada ? -.0002 : .0007)), ry = _p(0, 0).dy - _p(0, .0060 * r.irisGrande).dy, rx = (_p(cx + .0060 * r.irisGrande, 0).dx - _p(cx, 0).dx).abs();
      Rect bola(double k, [Offset d = Offset.zero]) => Rect.fromCenter(center: iris + d, width: rx * 2 * k, height: ry * 2 * k);
      final claro = Color.lerp(Color(r.iris), const Color(0xff9a6238), r.irisClaro)!;
      c
        ..drawOval(bola(1.04), Paint()
          ..color = const Color(0xd9120a07)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .9))
        ..drawOval(bola(.93), Paint()..shader = Gradient.radial(iris + Offset(0, ry * .45), ry * 1.35, [claro, Color.lerp(claro, Color(r.iris), .65)!, Color(r.iris)], const [0, .55, 1]));
      // Las fibras del iris, de la pupila al borde.
      final hebras = Random(61);
      for (var k = 0; k < 44; k++) {
        final a = k / 44 * 2 * pi + hebras.nextDouble() * .1, d = Offset(cos(a) * rx, sin(a) * ry);
        c.drawLine(iris + d * .44, iris + d * (.70 + .18 * hebras.nextDouble()), pluma(con(hebras.nextBool() ? claro : const Color(0xff0c0604), .20 + .22 * hebras.nextDouble()), .6));
      }
      c
        ..drawOval(bola(.42), Paint()
          ..color = const Color(0xff050302)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .5))
        // La sombra del párpado sobre el ojo.
        ..drawPath(_linea(borde(pa, -.0004), lado: l), pluma(const Color(0x8c0e0705), 4.6, 2.0))
        ..drawOval(Rect.fromCenter(center: iris + Offset(rx * .10, ry * .52), width: rx * .95, height: ry * .34), Paint()
          ..color = const Color(0x3ce0a878)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2))
        // El reflejo: una ventana de luz, y otro chiquito enfrente.
        ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: iris + Offset(-rx * .26, -ry * .30), width: rx * .26, height: ry * .36), const Radius.circular(1)), Paint()
          ..color = const Color(0xeaffffff)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .35))
        ..drawCircle(iris + Offset(rx * .36, ry * .30), .6, Paint()..color = const Color(0x70ffffff));
      // Venitas, el lagrimal y el borde húmedo de abajo.
      for (var k = 0; k < (cansada || g == Gesto.dolor ? 14 : 5); k++) {
        final s0 = hebras.nextBool() ? 1.0 : -1.0, y = (hebras.nextDouble() - .5) * .0050;
        c.drawPath(_linea([(cx + s0 * oa * .95, y * .4), (cx + s0 * oa * .75, y * .7), (cx + s0 * oa * .52, y)], lado: l), pluma(const Color(0x55a83a30), .5));
      }
      _mancha(c, l * (cx - oa * .93), -.0012, .0017, .0014, const Color(0xffc07c70), .8);
      c
        ..drawPath(_linea(borde(pb, .0003), lado: l), pluma(const Color(0x8ce8c4b6), 1.3, .5))
        ..restore();
      // El filo del párpado: fino en el lagrimal y más grueso hacia afuera, como lo marcan las
      // pestañas; no un contorno de muñeco.
      final filo = borde(pa, .0001, .02);
      for (var i = 0; i < filo.length - 1; i++) {
        c.drawLine(_p(l * filo[i].$1, filo[i].$2), _p(l * filo[i + 1].$1, filo[i + 1].$2), pluma(con(const Color(0xff1c100c), .62 + .025 * i), .9 + .11 * i, .45));
      }
      c
        ..drawPath(_linea(borde(pb, -.0002), lado: l), pluma(con(honda, .34), 1.0, .6))
        // El pliegue del párpado, y la luz en el hueso de la ceja.
        ..drawPath(_linea([for (final (x, y) in borde(pa, 0, .06)) (x, y + .0020 + .0010 * r.parpado * (1 - pow((x - cx) / oa, 2)))], lado: l), pluma(con(honda, .50), 1.3, .7))
        ..drawPath(_linea([(cx - oa * .3, arribaO + .0060), (cx + oa * .3, arribaO + .0064), (cx + oa * .95, arribaO * .6 + .0054 - cae)], lado: l), pluma(con(_oscuro(piel, 1.16), .34), 4, 2.2));
      if (r.femenino > 0) {
        // El delineado, con su colita hacia la sien, y pestañas largas.
        final f = r.femenino, fin = filo.last;
        for (var i = 2; i < filo.length - 1; i++) {
          c.drawLine(_p(l * filo[i].$1, filo[i].$2 + .0002), _p(l * filo[i + 1].$1, filo[i + 1].$2 + .0002), pluma(con(const Color(0xff140b0a), .70 * f), .8 + .20 * i, .4));
        }
        c.drawPath(_linea([(fin.$1 - .0012, fin.$2 + .0004), (fin.$1 + .0012, fin.$2 + .0013), (fin.$1 + .0030, fin.$2 + .0028)], lado: l), pluma(con(const Color(0xff140b0a), .62 * f), 1.6, .5));
        for (var k = 0; k < 20; k++) {
          final t = -.55 + 1.53 * k / 19, x = cx + oa * t, y = pa(t.clamp(-1.0, 1.0)), sale = .0022 + .0012 * suave(-.2, .9, t);
          c.drawPath(_linea([(x, y), (x + .0006 * (t + .3), y + sale * .6), (x + .0018 * (t + .3), y + sale)], lado: l), pluma(con(const Color(0xff120a08), .62 * f), .8));
        }
        _mancha(c, l * cx, arribaO + .0032, oa * .85, .0022, con(const Color(0xff9a5a48), .24 * f), 3);
      }
      // Pestañas, una por una.
      for (var k = 0; k < 26; k++) {
        final t = -.86 + 1.84 * k / 25, x = cx + oa * t, y = pa(t.clamp(-1.0, 1.0)), sale = .0009 + .0008 * hebras.nextDouble() + .0005 * t;
        c.drawLine(_p(l * x, y), _p(l * (x + .0011 * (t + .15)), y + sale), pluma(const Color(0x8c140b08), .6));
        if (k.isEven) {
          final z = pb(t.clamp(-1.0, 1.0));
          c.drawLine(_p(l * x, z), _p(l * (x + .0007 * t), z - .0009), pluma(const Color(0x40140b08), .5));
        }
      }
    }

    // Cejas, pelo por pelo. Al hacer fuerza bajan hacia la nariz.
    final frunce = switch (g) {
      Gesto.esfuerzo => .0048,
      Gesto.dolor => .0040,
      // Sin aire, las cejas suben por el centro.
      Gesto.cansado || Gesto.ido => -.0040,
      _ => .0008,
    };
    final tinta = Color.lerp(Color(r.pelo), const Color(0xff2a1a12), .3)!;
    if (r.fino) _cejas(c, Color.lerp(Color.lerp(tinta, const Color(0xff4a352a), r.cejaGruesa > 1.3 ? .15 : .35)!, const Color(0xff7a5a44), r.cejaClara)!, frunce, pluma);
    for (final l in r.fino ? const <double>[] : const [-1.0, 1.0]) {
      double alto(double t) => .0155 - r.cejaBaja + .0050 * sin(t * pi * .62 + .25) * (1 + r.cejaCurva) + .0010 * t - frunce * (1 - t);
      double grosor(double t) => .0034 * r.cejaGruesa * (t < .12 ? .7 + t * 2.5 : 1 - .72 * pow((t - .12) / .88, 1.5));
      final rellena = [for (var i = 0; i <= 10; i++) (.0135 + .0375 * i / 10, alto(i / 10) + grosor(i / 10)), for (var i = 10; i >= 0; i--) (.0135 + .0375 * i / 10, alto(i / 10) - grosor(i / 10))];
      c.drawPath(
        _linea(rellena, lado: l, cierra: true),
        Paint()
          ..color = con(tinta, .30 + .34 * min(1, r.cejaGruesa))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8),
      );
      for (var i = 0; i < 190 * r.cejaGruesa; i++) {
        final t = azar.nextDouble(), y = alto(t) + (azar.nextDouble() * 2 - 1) * grosor(t), x = .0135 + .0375 * t;
        c.drawLine(_p(l * x, y), _p(l * (x + .0030), y + .0022 * (1 - 1.4 * t)), pluma(con(tinta, .45 + .4 * azar.nextDouble()), 1.1));
      }
    }
    if (g == Gesto.esfuerzo || g == Gesto.dolor) {
      for (final l in const [-1.0, 1.0]) {
        c.drawPath(_linea([(.0052, .010), (.0062, .017), (.0050, .025)], lado: l), pluma(con(honda, .55), 2.4, 1.3));
      }
      for (var k = 0; k < 2; k++) {
        c.drawPath(_linea([(-.034, .037 + k * .011), (-.012, .0395 + k * .011), (.012, .0395 + k * .011), (.034, .037 + k * .011)]), pluma(con(honda, .26), 2.2, 1.5));
      }
    }

    // Boca.
    final ba = .0245 * r.bocaAncha, gl = r.labios;
    final labio = r.labio != null ? Color(r.labio!) : Color.lerp(Color.lerp(_oscuro(piel, .80, 1.06), const Color(0xffa8525a), .48)!, const Color(0xffc8606a), .55 * r.femenino)!;
    // La boca se abre moviendo la malla (Mueca.boca), no en el dibujo.
    final arco = r.fino ? 1.0 : 0.0; // El arco de cupido.
    double la(double y) => -.0660 + (y + .0660) * r.labioArriba;
    // Medido: lo rosado se afina antes de llegar a la esquina.
    final filo = r.labio != null ? .0011 : 0.0;
    final arribaL = _linea([
      (-ba, -.0662), (-ba * .5, la(-.0608 + .0008 * gl - filo)), (-ba * (.16 + .05 * arco), la(-.0585 + .0008 * gl + .0005 * arco)), (0, la(-.0596 + .0006 * gl - .0007 * arco)), (ba * (.16 + .05 * arco), la(-.0585 + .0008 * gl + .0005 * arco)), (ba * .5, la(-.0608 + .0008 * gl - filo)), (ba, -.0662), //
      (ba * .45, -.0662), (0, -.0660), (-ba * .45, -.0662),
    ], cierra: true);
    final abajoL = _linea([
      (-ba * .96, -.0666), (-ba * .45, -.0668), (0, -.0668), (ba * .45, -.0668), (ba * .96, -.0666), //
      (ba * .56, -.0742 - .85 * _grueso + filo), (0, -.0762 - _grueso), (-ba * .56, -.0742 - .85 * _grueso + filo),
    ], cierra: true);
    c
      ..drawPath(
        arribaL,
        Paint()
          ..color = con(_oscuro(labio, .88), .88)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
      )
      ..drawPath(
        abajoL,
        Paint()
          ..color = con(labio, .85)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4),
      )
      ..drawPath(_linea([(-ba * .4, -.0712 - .4 * _grueso), (0, -.0718 - .4 * _grueso), (ba * .4, -.0712 - .4 * _grueso)]), pluma(con(_oscuro(labio, 1.30), .50), 4, 2.4))
      ..drawPath(_linea([(-ba * .55, -.0800 - _grueso), (0, -.0818 - _grueso), (ba * .55, -.0800 - _grueso)]), pluma(con(sombra, .50), 6, 3.4));
    c.drawPath(_linea([(-ba * 1.04, -.0654), (-ba * .5, -.0664), (0, -.0657), (ba * .5, -.0664), (ba * 1.04, -.0654)]), pluma(const Color(0xc43a1a16), 1.5, .7));
    for (final l in const [-1.0, 1.0]) {
      _mancha(c, l * (ba + .0015), -.0662, .0025, .003, con(sombra, .6), 2.2);
      // El surco de la nariz a la boca.
      c.drawPath(_linea([(.0205, punta + .001), (.0285, -.051), (.0325, -.064)], lado: l), pluma(con(sombra, g == Gesto.normal || g == Gesto.parpadeo ? (.26 + .14 * r.mejillas) * (1 - .6 * r.femenino) * r.surco : .7), 3.4, 2.4));
    }
    if (r.surco > 1) {
      // Más marcada con los años: del borde de la nariz hacia abajo y al lado de la boca.
      final k = min(1.0, r.surco - 1);
      for (final l in const [-1.0, 1.0]) {
        c
          ..drawPath(_linea([(.0195, punta + .002), (.0262, -.0465), (.0312, -.0575), (.0322, -.0660)], lado: l), pluma(con(sombra, .46 * k), 2.6, 1.6))
          ..drawPath(_linea([(.0225, punta + .002), (.0292, -.0465), (.0342, -.0575)], lado: l), pluma(con(_oscuro(piel, 1.18), .34 * k), 3.4, 2.4))
          ..drawPath(_linea([(ba + .0022, -.0672), (ba + .0050, -.0725), (ba + .0052, -.0790)], lado: l), pluma(con(sombra, .44 * k), 2.4, 1.6));
      }
    }
    _mancha(c, 0, -.054, .0025, .005, con(sombra, .28), 2);
    if (r.fino) {
      // El canal bajo la nariz, el filo claro del labio, sus rayitas y el brillo.
      for (final l in const [-1.0, 1.0]) {
        c.drawPath(_linea([(.0034, -.0470), (.0040, -.0530), (.0052, -.0572)], lado: l), pluma(con(_oscuro(piel, 1.18), r.labio != null ? .28 : .50), 2.6, 1.4));
      }
      c.drawPath(_linea([(-ba * .6, la(-.0594)), (-ba * .21, la(-.0563)), (0, la(-.0583)), (ba * .21, la(-.0563)), (ba * .6, la(-.0594))]), pluma(con(_oscuro(piel, 1.20), r.labio != null ? .20 : .55), 1.8, 1));
      final az = Random(37);
      for (var i = 0; i < 90; i++) {
        final t = az.nextDouble() * 2 - 1, x = ba * .86 * t, bajo = az.nextBool(), h = (1 - t * t * .8) * (.5 + .5 * az.nextDouble());
        final y0 = bajo ? -.0676 : -.0652;
        c.drawLine(_p(x, y0), _p(x * 1.03, bajo ? y0 - (.0068 + _grueso) * h : y0 + .0050 * h * r.labioArriba), pluma(con(az.nextDouble() < .65 ? _oscuro(labio, .66) : _oscuro(labio, 1.25), .26), .9, .4));
      }
      for (final l in const [-1.0, 1.0]) {
        _mancha(c, l * ba * .26, -.0708 - .3 * _grueso, ba * .16, .0012, con(const Color(0xffffe2d8), .34), 1.6);
      }
    }

    if (cansada || g == Gesto.dolor) {
      // Congestionado, con ojeras y bañado en sudor.
      for (final l in const [-1.0, 1.0]) {
        _mancha(c, l * .040, -.032, .022, .017, con(_oscuro(piel, .80, 1.24), .42), 14);
        if (cansada) _mancha(c, l * .030, -.0120, .011, .0035, con(const Color(0xff5a3038), .34), 4);
      }
      _mancha(c, 0, .040, .036, .014, con(_oscuro(piel, .84, 1.20), .30), 16);
      for (var i = 0; i < 95; i++) {
        final x = (azar.nextDouble() * 2 - 1) * .058, y = -.100 + azar.nextDouble() * .155;
        if ((x.abs() - .0315).abs() < .018 && (y - .001).abs() < .009) continue;
        final o = _p(x, y), t = 1.0 + azar.nextDouble() * 1.7, cae = azar.nextDouble() < .22 ? 6 + azar.nextDouble() * 14 : t * 1.3;
        c
          ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(o.dx - t * .6, o.dy - cae + 1, t * 1.5, cae + t), Radius.circular(t)), Paint()..color = con(honda, .22))
          ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(o.dx - t * .5, o.dy - cae, t, cae + t * .6), Radius.circular(t)), Paint()..color = const Color(0x55fff6ea))
          ..drawCircle(o + Offset(-t * .1, 0), t * .42, Paint()..color = const Color(0xb8ffffff));
      }
    }

    for (final (x, y) in r.lunares) {
      _mancha(c, x, y, .0014, .0012, con(const Color(0xff3a2118), .90), .7);
    }

    // Poros y pecas mínimas: quita lo plástico.
    final poro = Paint();
    for (var i = 0; i < 9000; i++) {
      poro.color = azar.nextBool() ? const Color(0x14301008) : const Color(0x12ffffff);
      c.drawCircle(Offset(azar.nextDouble() * anchoCara, azar.nextDouble() * altoCara), .35 + azar.nextDouble() * .65, poro);
    }

    // Pelo.
    final color = Color(r.pelo);
    // En la cola sigue de largo por los bordes: el difuminado dejaba atrás una franja sin pelo.
    final sobra = r.cola ? 40.0 : 0.0;
    final casco = Path()..moveTo(-sobra, -sobra);
    for (var i = 0; i <= 120; i++) {
      final a = (i / 60 - 1) * pi;
      casco.lineTo(i == 0 ? -sobra : i == 120 ? anchoCara + sobra : uDe(a) * anchoCara, vDe(lineaPelo(a) + (_ondulado ? -.0008 : .0012)) * altoCara);
    }
    casco
      ..lineTo(anchoCara + sobra, -sobra)
      ..close();
    // Rebajado: a los lados y en la nuca se transparenta la piel; arriba va lleno. Parejo todo
    // alrededor, para que atrás no haya costura.
    final lleno = r.trenza ? const [.97, .95, .90] : _ondulado ? const [.96, .62, .24] : r.liso ? const [.97, .92, .70] : (r.ondas > 0 ? const [.95, .80, .50] : const [.84, .76, .52]);
    c
      ..drawPath(
        casco,
        Paint()
          ..shader = Gradient.linear(Offset(0, vDe(.066 * r.alto) * altoCara), Offset(0, vDe(-.060 * r.alto) * altoCara), [for (final k in lleno) con(color, k)], const [0, .42, 1])
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, _ondulado ? 4.2 : 2.6),
      )
      ..save()
      ..clipRect(zona);
    if (r.contorno.isNotEmpty) {
      // Atrás casi no caben hebras: el tono del pelo va parejo hasta la nuca, sin una franja clara.
      c
        ..save()
        ..clipPath(_ondulado ? (Path()..addRect(zona)) : casco)
        ..saveLayer(zona, Paint())
        ..drawRect(zona, Paint()..shader = Gradient.linear(Offset.zero, const Offset(anchoCara, 0), [for (final k in r.ondas > 0 ? const [.84, .62, .0, .0, .62, .84] : const [.80, .72, .0, .0, .72, .80]) con(color, k)], const [0, .07, .20, .80, .93, 1]));
      if (_ondulado) {
        // Con degradado: hacia la nuca se aclara, y el borde se pierde en la piel.
        final borde = Path()..moveTo(-40, -40);
        for (var i = -8; i <= 128; i++) {
          final a = (i / 60 - 1) * pi, g = a > pi ? a - 2 * pi : a < -pi ? a + 2 * pi : a;
          borde.lineTo(i / 120 * anchoCara, vDe(lineaPelo(g) + .0045) * altoCara);
        }
        borde
          ..lineTo(anchoCara + 40, -40)
          ..close();
        c
          ..drawRect(zona, Paint()
            ..blendMode = BlendMode.dstIn
            ..shader = Gradient.linear(Offset(0, vDe(.030 * r.alto) * altoCara), Offset(0, vDe(-.070 * r.alto) * altoCara), const [Color(0xffffffff), Color(0x40ffffff)]))
          ..saveLayer(zona, Paint()..blendMode = BlendMode.dstIn)
          ..drawPath(borde, Paint()
            ..color = const Color(0xffffffff)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6))
          ..restore();
      }
      c
        ..restore()
        ..restore();
    }
    // Hebra por hebra, finas y casi paralelas: salen de la coronilla hacia adelante y, a los lados,
    // caen hacia la oreja. Con los bordes desiguales en la frente.
    for (var i = 0; i < 34000; i++) {
      final a = (azar.nextDouble() * 2 - 1) * pi, y0 = lineaPelo(a) - (_ondulado ? .0008 : .0022) * azar.nextDouble();
      final y = y0 + pow(azar.nextDouble(), 1.15) * (arriba * r.alto - y0), k = suave(1.55, 2.5, a.abs());
      if (azar.nextDouble() < k * .75) continue; // Atrás hay poca textura para lo que abarca.
      final p = Offset(uDe(a) * anchoCara, vDe(y) * altoCara), alto = suave(.03, .08, y / r.alto), arribaP = alto * r.ondas;
      final claro = azar.nextDouble(), brilla = claro > .74;
      final tono = Color.lerp(color, brilla ? (r.trenza && !r.cola ? const Color(0xffc07a48) : const Color(0xff5f5b60)) : (r.trenza && !r.cola ? const Color(0xff2a130a) : const Color(0xff030202)), brilla ? (r.cola ? .55 : .30) + .35 * azar.nextDouble() : claro)!;
      // Recogido: a los lados las hebras van acostadas, hacia la nuca.
      final acuesta = r.trenza ? (.50 * suave(0, .12, a.abs()) + .80 * suave(.25, 1.25, a.abs())) * a.sign : 0.0;
      final giro = acuesta + pi / 2 + a.sign * -.25 * (1 - alto) + sin(a * 9 + y * 140) * .9 * arribaP + (azar.nextDouble() - .5) * .45;
      final largo = (r.trenza ? 11.0 : r.ondas > 0 ? 5.0 : 3.4) + 2.4 * azar.nextDouble() + 9 * arribaP, aprieta = pow((1 - a.abs() / pi) / .55, .9).clamp(.10, 1.0).toDouble();
      c
        ..save()
        ..translate(p.dx, p.dy)
        ..scale(aprieta, 1)
        ..drawLine(Offset.zero, Offset(cos(giro), sin(giro)) * (r.liso ? largo : -largo), pluma(con(tono, (brilla ? .34 : .46) * (1 - .6 * k)), .6 + .35 * arribaP))
        ..restore();
    }
    if (_ondulado) {
      // Las ondas: mechones cortos y curvos, con luz en el lomo y sombra debajo.
      final az = Random(83);
      for (var i = 0; i < 900; i++) {
        final a = (az.nextDouble() * 2 - 1) * 1.5, y0 = lineaPelo(a) + .0030, y = y0 + az.nextDouble() * (.100 * r.alto - y0);
        if (y < .050 || y < y0) continue;
        final p = Offset(uDe(a) * anchoCara, vDe(y) * altoCara), giro = -pi / 2 + 1.1 * sin(a * 11 + y * 170) + (az.nextDouble() - .5) * .6, l = 7 + 9 * az.nextDouble(), q = (az.nextBool() ? 1 : -1) * l * .42;
        final d = Offset(cos(giro), sin(giro)), n = Offset(-d.dy, d.dx), k = suave(y0, y0 + .010, y);
        Path onda(Offset o) => Path()
          ..moveTo(p.dx + o.dx, p.dy + o.dy)
          ..quadraticBezierTo(p.dx + o.dx + d.dx * l * .5 + n.dx * q, p.dy + o.dy + d.dy * l * .5 + n.dy * q, p.dx + o.dx + d.dx * l, p.dy + o.dy + d.dy * l);
        c
          ..drawPath(onda(n * 1.4), pluma(con(const Color(0xff020202), .50 * k), 1.8, .7))
          ..drawPath(onda(Offset.zero), pluma(con(const Color(0xff6a6468), (.10 + .20 * az.nextDouble()) * k), .9, .4));
      }
    }
    if (r.trenza) {
      // La raya, en el medio.
      for (final (ancho, k) in const [(5.0, .30), (2.2, .75)]) {
        c.drawPath(_linea([(0, r.linea * r.alto - .003), (.0006, .085 * r.alto), (0, arriba * r.alto)]), pluma(con(ancho > 3 ? (r.cola ? const Color(0xff080606) : const Color(0xff2a130a)) : _oscuro(piel, .86), k), ancho, .8));
      }
    }
    c
      ..restore()
      ..restore();
  }
}
