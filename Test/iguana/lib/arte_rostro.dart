import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_peinados.dart';
import 'arte_personajes.dart';

/// El rostro del héroe, a tres cuartos: la cabeza va girada hacia donde camina el cuerpo (a la
/// derecha), con el mismo ángulo que los cascos modelados en tool/cascos.py. Ojos, cejas, nariz,
/// boca, cachetes y oreja; todo se escoge en la tienda (sección Rostro). El pelo está en
/// arte_peinados.dart (modelado hebra por hebra con tool/peinados.py).
///
/// El eje de la cabeza pasa por x = [ejeX]; del mentón (y = -87.6) a la coronilla (y = -149.5).

/// Peinados de cada uno.
const peinadosNino = ['explorador', 'corto', 'copete', 'rizos', 'largo'];
const peinadosNina = ['cola', 'melena', 'trenza', 'bob', 'monos', 'lacio', 'ondas', 'rizado'];

/// Las melenas largas hasta la cintura (de la niña).
const peinadosLargos = {'lacio', 'ondas', 'rizado'};

/// Colores para el pelo y para los ojos: la misma paleta para los dos.
const coloresRostro = <(String, String, int)>[
  ('castano', 'Castaño', 0x8e4a26),
  ('negro', 'Negro', 0x2e2a2e),
  ('rubio', 'Rubio', 0xe0ae4a),
  ('rojo', 'Pelirrojo', 0xc23a36),
  ('azul', 'Azul', 0x3a7ed6),
  ('verde', 'Verde', 0x3f9a4a),
  ('morado', 'Morado', 0x8a5ac8),
  ('rosado', 'Rosado', 0xe0609a),
];

/// Eje de la cabeza (por ahí pasa la vuelta) y altura del centro del cráneo: ahí se apoyan los cascos.
const ejeX = 8.0, centroY = -124.0;

const _piel = 0xfcd4b6, _sombraPiel = 0xc07656;

Paint _trazo(Color k, double g) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = k;

/// La cabeza lleva algo que tapa la coronilla (casco, gorra, sombrero...).
bool cabezaTapada(Atuendo a) => !const {'', 'pelo', 'cinta', 'melena', 'gafas', 'monos', 'lazo', 'cintillo', 'corona', 'flor'}.contains(a.cabeza);

// ---------------------------------------------------------------- La cara

/// Contorno de la cara a tres cuartos: frente, apenas la cuenca del ojo de allá, el cachete
/// lleno, el mentón corto y redondito (de niño) y la mandíbula suave que sube hasta la oreja.
final contornoCara = Path()
  ..moveTo(8, -141)
  ..cubicTo(20, -142, 27.6, -135, 27.9, -123)
  ..cubicTo(28, -119, 27.1, -117, 27.1, -114.2)
  ..cubicTo(27.1, -111.2, 29.2, -108.4, 29.1, -103.8)
  ..cubicTo(29, -98.8, 26.8, -94.8, 23.8, -92.2)
  ..cubicTo(21, -89.8, 18, -88.8, 15.2, -88.9)
  ..cubicTo(8.4, -89.2, 1.4, -93.4, -3.2, -99.6)
  ..cubicTo(-7.4, -105, -9.8, -112, -10, -122)
  ..cubicTo(-10, -134, -3, -141, 8, -141)
  ..close();

/// La cara completa (sin el pelo): cuello, oreja, cara, ojos, cejas, nariz, boca y cachetes.
void dibujarRostro(Pincel p, Atuendo a, double t) {
  final c = p.c;
  final sombra = p.tono(_sombraPiel);
  // El pelo del otro lado asoma por detrás de la cara.
  dibujarPeinadoLejos(p, a);
  // Cuello, con la sombra de la barbilla.
  miembro(p, const Offset(5, -98), const Offset(6, -85), 7, 7, 0xeab094);
  c.drawOval(Rect.fromCenter(center: const Offset(9, -90.6), width: 15, height: 6), Paint()..color = const Color(0x48a05030));
  final cara = contornoCara;
  c.drawPath(cara, Paint()..shader = Gradient.radial(const Offset(17, -115), 31, [p.tono(_piel, 1.1), p.tono(_piel, 1.02), p.tono(0xefb090)], const [0, .6, 1]));
  c.save();
  c.clipPath(cara);
  // El cachete y la sien de este lado se van hacia atrás: se oscurecen hacia la oreja.
  c.drawRect(
    const Rect.fromLTRB(-12, -142, 7, -86),
    Paint()..shader = Gradient.linear(const Offset(-10, 0), const Offset(6, 0), const [Color(0x42b05a36), Color(0x00b05a36)]),
  );
  // Sombra bajo la mandíbula, siguiendo su línea, y un filo de luz en el pómulo de allá.
  c.drawPath(
    Path()
      ..moveTo(-5, -101)
      ..cubicTo(1, -93.6, 9, -89, 16, -89),
    _trazo(const Color(0x30a05030), 5),
  );
  // Luz en el cachete redondo: la cara se ve rellenita.
  c.drawOval(
    Rect.fromCenter(center: const Offset(23.4, -103.6), width: 11, height: 9),
    Paint()..shader = Gradient.radial(const Offset(23.4, -104.6), 6, const [Color(0x30fff4ea), Color(0x00fff4ea)]),
  );
  // Cuenca de los ojos: da volumen a la ceja y a la nariz.
  c.drawOval(
    Rect.fromCenter(center: const Offset(16.4, -114), width: 8, height: 12),
    Paint()..shader = Gradient.radial(const Offset(16.4, -114), 5.4, const [Color(0x26b05a36), Color(0x00b05a36)]),
  );
  c.restore();
  c.drawPath(cara, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2
    ..color = sombra.withValues(alpha: .75));
  // La oreja de este lado, de frente a nosotros.
  _oreja(p, const Offset(-5.4, -109.4), -1);

  final enojo = a.boca == 'molesto';
  final (w, h, _) = _medidaOjo(a.ojos);
  // Cachetes y pecas: el de allá se ve más angosto.
  for (final (s, o, f) in const [(-1.0, Offset(6.2, -101.4), 1.0), (1.0, Offset(24.2, -101.8), .66)]) {
    c.save();
    c.translate(o.dx, o.dy);
    c.scale(f, 1);
    c.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 10.4, height: 6.4),
      Paint()..shader = Gradient.radial(Offset.zero, 5.4, const [Color(0x60ff6a5a), Color(0x00ff6a5a)]),
    );
    for (final (dx, dy) in const [(-1.8, -.6), (0.4, .4), (2.4, -.8)]) {
      c.drawCircle(Offset(dx * s, dy - 1.4), .55, Paint()..color = const Color(0x70b0643e));
    }
    c.restore();
  }
  // Ojos y cejas: el de allá, más angosto y apenas más arriba.
  for (final (s, o, f) in const [(-1.0, Offset(9.8, -110.6), .96), (1.0, Offset(22.1, -111.5), .70)]) {
    _ojo(p, a, o, s, t, f);
    _ceja(p, a, Offset(o.dx + s * .4, o.dy - h * .5 - (a.nina ? 4.8 : 3.4)), s * f, w, enojo);
  }
  _nariz(p, a, const Offset(19.2, -103.4));
  // La boca va en la curva de la cara: se acorta hacia el lado de allá.
  c.save();
  c.translate(18, -96.4);
  c.transform(Float64List.fromList([.84, -.05, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]));
  _boca(p, a, Offset.zero);
  c.restore();
}

void _oreja(Pincel p, Offset o, double s) {
  final c = p.c;
  final f = Path()
    ..moveTo(o.dx, o.dy - 6)
    ..cubicTo(o.dx + s * 5.4, o.dy - 7.4, o.dx + s * 6.4, o.dy + 1, o.dx + s * 3.6, o.dy + 5.2)
    ..cubicTo(o.dx + s * 2.4, o.dy + 7, o.dx, o.dy + 6.4, o.dx - s * .6, o.dy + 4)
    ..close();
  c.drawPath(f, Paint()..color = p.tono(0xf2bc9c));
  c.drawPath(f, _trazo(p.tono(_sombraPiel).withValues(alpha: .7), 1));
  c.drawPath(
    Path()
      ..moveTo(o.dx + s * 1, o.dy - 3.4)
      ..quadraticBezierTo(o.dx + s * 4.2, o.dy - 3, o.dx + s * 2.6, o.dy + 2.6),
    _trazo(p.tono(0xd08a6a).withValues(alpha: .8), 1.1),
  );
}

/// Ancho, alto y cuánto sube la esquina de afuera de cada tipo de ojo.
(double, double, double) _medidaOjo(String tipo) => switch (tipo) {
  'grandes' => (11.2, 12.0, .2),
  'pequenos' => (8.2, 6.8, .3),
  'almendra' => (10.8, 7.2, 1.8),
  _ => (9.8, 9.2, .5),
};

/// Un ojo: [s] = -1 el de la izquierda, 1 el de la derecha (la esquina de afuera hacia ese lado).
/// [f] es lo que se angosta por el giro de la cabeza.
void _ojo(Pincel p, Atuendo a, Offset o, double s, double t, double f) {
  final c = p.c;
  final (w, h, alza) = _medidaOjo(a.ojos);
  final tinta = p.tono(0x2a1812), iris = a.ojoColor;
  final izq = -w / 2, der = w / 2;
  c.save();
  c.translate(o.dx, o.dy);
  c.scale(s * f, 1);
  if (t % 3.6 > 3.48) {
    // Parpadeo: una curva suave.
    c.drawPath(
      Path()
        ..moveTo(izq, .6)
        ..quadraticBezierTo(0, 2.6, der + .8, -alza),
      _trazo(tinta, 1.8),
    );
    c.restore();
    return;
  }
  // La niña: ojo almendrado que sube hacia afuera. El niño: párpado de arriba más recto y
  // tendido, ojo más redondo abajo (mirada decidida de héroe de manga).
  final nina = a.nina;
  final ojo = nina
      ? (Path()
          ..moveTo(izq, .6)
          ..cubicTo(izq + w * .18, -h * .62, der - w * .26, -h * .7 - alza, der, -h * .14 - alza)
          ..cubicTo(der - w * .12, h * .46, izq + w * .26, h * .5, izq, .6)
          ..close())
      : (Path()
          ..moveTo(izq, -h * .02)
          ..cubicTo(izq + w * .1, -h * .5, der - w * .3, -h * .56 - alza * .4, der, -h * .4 - alza * .4)
          ..cubicTo(der + w * .02, h * .2, der - w * .2, h * .56, -w * .04, h * .56)
          ..cubicTo(izq + w * .2, h * .56, izq - w * .02, h * .3, izq, -h * .02)
          ..close());
  c.drawPath(ojo, Paint()..shader = Gradient.linear(Offset(0, -h / 2), Offset(0, h / 2), const [Color(0xffe4dcdc), Color(0xffffffff)], const [0, .5]));
  c.save();
  c.clipPath(ojo);
  // El iris mira un poquito hacia adelante (a la derecha del mundo).
  final r = min(h * .5, w * .37) * (nina ? 1 : 1.08), io = Offset(1.1 * s, h * (nina ? .06 : .1));
  c.drawCircle(io, r, Paint()..shader = Gradient.radial(io + Offset(0, r * .4), r * 1.2, [p.tono(aclarar(iris, .55), 1.05), p.tono(iris), p.tono(Pincelito.oscuro(iris, .45))], const [0, .55, 1]));
  c.drawCircle(io, r - .35, _trazo(p.tono(Pincelito.oscuro(iris, .35)), .8));
  c.drawCircle(io + const Offset(0, .2), r * .48, Paint()..color = const Color(0xff120a06));
  // Sombra del párpado.
  c.drawRect(
    Rect.fromLTRB(izq - 1, -h, der + 1, -h * .08),
    Paint()..shader = Gradient.linear(Offset(0, -h * .7), Offset(0, -h * .08), const [Color(0x50301810), Color(0x00301810)]),
  );
  c.restore();
  if (nina) {
    // Línea de pestañas: fina en el lagrimal, más gruesa afuera, con una colita.
    c.drawPath(
      Path()
        ..moveTo(izq - .3, 1)
        ..cubicTo(izq + w * .16, -h * .72, der - w * .26, -h * .8 - alza, der + 1.8, -h * .3 - alza - .8)
        ..lineTo(der + .1, -h * .1 - alza)
        ..cubicTo(der - w * .26, -h * .6 - alza, izq + w * .2, -h * .5, izq + .5, 1.3)
        ..close(),
      Paint()..color = tinta,
    );
    // Párpado de abajo, apenas.
    c.drawPath(
      Path()
        ..moveTo(izq + w * .3, h * .44)
        ..quadraticBezierTo(der - w * .3, h * .5, der - .6, h * .08),
      _trazo(p.tono(_sombraPiel).withValues(alpha: .45), .8),
    );
  } else {
    // Párpado de arriba grueso y parejo, sin colita, que baja un poquito en la esquina.
    c.drawPath(
      Path()
        ..moveTo(izq - .4, h * .04)
        ..cubicTo(izq + w * .1, -h * .58, der - w * .3, -h * .64 - alza * .4, der + .7, -h * .44 - alza * .4)
        ..lineTo(der + .2, -h * .16 - alza * .3)
        ..cubicTo(der - w * .3, -h * .42 - alza * .4, izq + w * .14, -h * .36, izq + .4, h * .12)
        ..close(),
      Paint()..color = tinta,
    );
    // Pliegue del párpado, encima: le da peso a la mirada.
    c.drawPath(
      Path()
        ..moveTo(izq + w * .2, -h * .74)
        ..quadraticBezierTo(der - w * .3, -h * .86 - alza * .4, der - w * .02, -h * .62 - alza * .4),
      _trazo(p.tono(_sombraPiel).withValues(alpha: .55), .7),
    );
    // Párpado de abajo: marcado afuera, como en los mangas.
    c.drawPath(
      Path()
        ..moveTo(-w * .05, h * .58)
        ..quadraticBezierTo(der - w * .14, h * .52, der + .2, h * .02),
      _trazo(tinta.withValues(alpha: .6), .8),
    );
  }
  if (nina) {
    // Pestañas largas en la esquina de afuera.
    for (final (x0, y0, x1, y1) in [(der - .4, -h * .36 - alza, der + 2.6, -h * .62 - alza - 1.6), (der - 1.8, -h * .5 - alza, der + .4, -h * .86 - alza - 2.2)]) {
      c.drawPath(
        Path()
          ..moveTo(x0, y0)
          ..quadraticBezierTo((x0 + x1) / 2 + .8, y0 - .4, x1, y1),
        _trazo(tinta, 1.1),
      );
    }
  }
  c.restore();
  // Brillos (la luz viene siempre de arriba a la izquierda).
  final ib = o + Offset(1.1 * f, h * (a.nina ? .06 : .1)), rb = min(h * .5, w * .37) * (a.nina ? 1 : 1.08);
  c.drawCircle(ib + Offset(-rb * .3 * f, -rb * .38), rb * .3 * (.4 + .6 * f), Paint()..color = const Color(0xffffffff));
  c.drawCircle(ib + Offset(rb * .34 * f, rb * .34), rb * .13, Paint()..color = const Color(0xd8ffffff));
}

void _ceja(Pincel p, Atuendo a, Offset o, double s, double w, bool enojo) {
  final c = p.c;
  final k = p.tono(Pincelito.oscuro(a.pelo, .55));
  final ancho = w * .58 + 1;
  c.save();
  c.translate(o.dx, o.dy);
  c.scale(s, 1);
  // Molesto: la punta de adentro baja.
  final dentro = enojo ? 2.6 : 0.0, fuera = enojo ? -.8 : .6;
  if (a.nina) {
    // Fina, alta y arqueada.
    const g = 1.2;
    c.drawPath(
      Path()
        ..moveTo(-ancho, dentro + .4)
        ..quadraticBezierTo(-ancho * .15, -3.4 + dentro * .4, ancho + .4, fuera + .4)
        ..quadraticBezierTo(-ancho * .15, -3.4 + dentro * .4 + g, -ancho, dentro + .4 + g * .9)
        ..close(),
      Paint()..color = k,
    );
  } else {
    // Gruesa y recta, más ancha adentro, con la punta de afuera en ángulo y afilada.
    final y0 = dentro * .9;
    final f = Path()
      ..moveTo(-ancho - .4, y0 + 1.6)
      ..lineTo(-ancho - .2, y0 - .9)
      ..quadraticBezierTo(-ancho * .2, -2.2 + dentro * .3, ancho * .45, -2.4 + dentro * .1)
      ..lineTo(ancho + 1.6, fuera - .6)
      ..quadraticBezierTo(ancho * .4, -.6 + dentro * .1, -ancho * .3, .8 + dentro * .4)
      ..close();
    c.drawPath(f, Paint()..color = k);
    // Pelitos: unos trazos claros en la ceja le dan textura.
    for (final x in [-.5, 0.0, .5]) {
      c.drawLine(Offset(ancho * x - .6, -.2 + dentro * .3 * (1 - x)), Offset(ancho * x + .8, -1.6 + dentro * .2 * (1 - x)), _trazo(const Color(0x30ffffff), .5));
    }
  }
  c.restore();
}

/// La nariz a tres cuartos: el puente baja del entrecejo y la punta asoma hacia adelante.
void _nariz(Pincel p, Atuendo a, Offset n) {
  final c = p.c, sombra = p.tono(_sombraPiel);
  // Lado de la nariz que queda en sombra.
  final (punta, alza) = switch (a.nariz) {
    'recta' => (3.1, .2),
    'respingada' => (2.9, 1.5),
    _ => (2.5, .7),
  };
  n += const Offset(0, .6);
  final perfil = Path()
    ..moveTo(n.dx - 1.2, n.dy - 7.4)
    ..cubicTo(n.dx - .2, n.dy - 4.8, n.dx + punta * .7, n.dy - 3.4 - alza * .6, n.dx + punta, n.dy - 1.4 - alza)
    ..cubicTo(n.dx + punta + .7, n.dy - .2 - alza * .7, n.dx + punta * .6, n.dy + 1.1 - alza * .2, n.dx + .4, n.dy + 1)
    ..quadraticBezierTo(n.dx - 1.6, n.dy + 1.2, n.dx - 2.4, n.dy - .2);
  c.drawPath(
    Path.from(perfil)..close(),
    Paint()..shader = Gradient.linear(Offset(n.dx - 2, 0), Offset(n.dx + punta, 0), [p.tono(_piel, 1.12), p.tono(0xf4bc9c)]),
  );
  c.drawOval(
    Rect.fromCenter(center: n + const Offset(.8, 2), width: 7, height: 2.8),
    Paint()..shader = Gradient.radial(n + const Offset(.8, 2), 3.2, const [Color(0x38b05a36), Color(0x00b05a36)]),
  );
  if (a.nariz == 'recta') {
    c.drawPath(
      Path()
        ..moveTo(n.dx - 1.2, n.dy - 7.4)
        ..quadraticBezierTo(n.dx + 1.4, n.dy - 4.6, n.dx + punta, n.dy - 1.4 - alza),
      _trazo(sombra.withValues(alpha: .55), 1),
    );
  }
  c.drawPath(
    Path()
      ..moveTo(n.dx + punta * .72, n.dy - 3 - alza)
      ..quadraticBezierTo(n.dx + punta + 1.2, n.dy - .6 - alza, n.dx + punta * .6, n.dy + .6 - alza * .2)
      ..quadraticBezierTo(n.dx - .6, n.dy + 1.5, n.dx - 2.2, n.dy - .2),
    _trazo(sombra.withValues(alpha: .85), 1.1),
  );
  c.drawCircle(n + Offset(punta * .45, -2 - alza * .5), .8, Paint()..color = const Color(0x99ffffff));
}

void _boca(Pincel p, Atuendo a, Offset m) {
  final c = p.c;
  final linea = p.tono(a.nina ? 0x9a3042 : 0x7a2c24);
  Path abierta(double ancho, double arriba, double abajo) => Path()
    ..moveTo(m.dx - ancho, m.dy - arriba)
    ..quadraticBezierTo(m.dx, m.dy + .8 - arriba * .4, m.dx + ancho, m.dy - arriba)
    ..cubicTo(m.dx + ancho * .7, m.dy + abajo, m.dx - ancho * .7, m.dy + abajo, m.dx - ancho, m.dy - arriba)
    ..close();
  void rellenar(Path boca, double ancho, double abajo) {
    c.drawPath(boca, Paint()..color = p.tono(0x6e1e26));
    c.save();
    c.clipPath(boca);
    c.drawRect(Rect.fromLTRB(m.dx - ancho - 1, m.dy - 4, m.dx + ancho + 1, m.dy + 1.3), Paint()..color = p.tono(0xffffff, 1.1));
    c.drawOval(Rect.fromCenter(center: Offset(m.dx, m.dy + abajo - .4), width: ancho * 1.3, height: abajo * .7), Paint()..color = p.tono(0xe8687a));
    c.restore();
    c.drawPath(boca, _trazo(linea, .9));
  }

  switch (a.boca) {
    case 'cerrada':
      c.drawPath(
        Path()
          ..moveTo(m.dx - 4.4, m.dy - 1.2)
          ..quadraticBezierTo(m.dx, m.dy + 2.2, m.dx + 4.4, m.dy - 1.2),
        _trazo(linea, 1.4),
      );
      // Labio de abajo, apenas una sombra.
      c.drawPath(
        Path()
          ..moveTo(m.dx - 1.8, m.dy + 2.6)
          ..quadraticBezierTo(m.dx, m.dy + 3.4, m.dx + 1.8, m.dy + 2.6),
        _trazo(p.tono(_sombraPiel).withValues(alpha: .5), 1),
      );
    case 'riendo':
      final b = abierta(5.6, 1.4, 6.4);
      rellenar(b, 5.6, 6.4);
    case 'molesto':
      c.drawPath(
        Path()
          ..moveTo(m.dx - 3.6, m.dy + 1.2)
          ..quadraticBezierTo(m.dx, m.dy - 1.6, m.dx + 3.6, m.dy + 1.2),
        _trazo(linea, 1.5),
      );
    default:
      final b = abierta(4.4, .8, 4.4);
      rellenar(b, 4.4, 4.4);
  }
}
