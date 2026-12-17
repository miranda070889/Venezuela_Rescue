import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_personajes.dart';

/// El rostro del héroe y su peinado, a tres cuartos: la cabeza va girada hacia donde camina el
/// cuerpo (a la derecha), con el mismo ángulo que los cascos modelados en tool/cascos.py. Ojos,
/// cejas, nariz, boca, cachetes, oreja y el pelo; todo se escoge en la tienda (sección Rostro).
///
/// El eje de la cabeza pasa por x = [ejeX]; del mentón (y = -87.6) a la coronilla (y = -149.5).
/// Lo que está pegado al cráneo (flequillos, rizos) se dibuja de frente, centrado en [cx], y
/// [_gira] lo pasa a tres cuartos.
///
/// Se dibuja en tres capas: [dibujarPeinadoAtras] (detrás del cuerpo: colas, trenzas y
/// melenas), [dibujarRostro] (la cara) y [dibujarPeinadoArriba] (coronilla, mechones y
/// flequillo, debajo de lo que lleve en la cabeza).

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

/// Centro de los dibujos hechos de frente, antes de girarlos.
const cx = 11.0;

/// Eje de la cabeza (por ahí pasa la vuelta) y altura del centro del cráneo: ahí se apoyan los cascos.
const ejeX = 8.0, centroY = -124.0;

/// Cuánto va girada la cabeza hacia adelante: 36°, igual que en tool/render3d.py.
const _cosG = .809, _senG = .588;

/// Pasa un punto de frente a tres cuartos: [dx] es la distancia al centro de la cara y [z] lo
/// que sobresale hacia el frente (si falta, la redondez del cráneo).
Offset _punto(double dx, double y, [double? z]) {
  const r = 20.6;
  final f = z ?? sqrt(max(0, r * r - dx * dx)) * .94;
  // Lo más lejano queda apenas más arriba: la cabeza se ve un poquito desde arriba.
  return Offset(ejeX + dx * _cosG + f * _senG, y + (f * _cosG - dx * _senG - 13) * .10);
}

final _giradas = <String, Path>{};

/// Una figura de frente, girada a tres cuartos. [id] la guarda para no recalcularla.
Path _gira(String id, Path Function() frontal, {double? z}) => _giradas[id] ??= () {
  final sal = Path();
  for (final m in frontal().computeMetrics()) {
    final n = max(8, (m.length / 1.6).ceil());
    for (var i = 0; i < n; i++) {
      final o = m.getTangentForOffset(m.length * i / n)!.position, g = _punto(o.dx - cx, o.dy, z);
      i == 0 ? sal.moveTo(g.dx, g.dy) : sal.lineTo(g.dx, g.dy);
    }
    sal.close();
  }
  return sal;
}();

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
  // El mechón del otro lado asoma por detrás de la cara.
  _mechonLejano(p, a);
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

// ---------------------------------------------------------------- El pelo

/// Un mechón: degradé del pelo (claro arriba, oscuro abajo), los bordes que se oscurecen hacia
/// adentro (así se ve redondo, con volumen) y un borde fino.
void _mechon(Pincel p, Path f, int pelo, {double borde = 1.1}) {
  final b = f.getBounds();
  p.c.drawPath(f, Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, [p.tono(aclarar(pelo, .28), 1.06), p.tono(pelo), p.tono(Pincelito.oscuro(pelo, .7))], const [0, .45, 1]));
  _volumen(p, f, pelo);
  p.c.drawPath(f, _trazo(p.tono(Pincelito.oscuro(pelo, .42)).withValues(alpha: .8), borde));
}

/// Oscurece el borde por dentro de [f]: la sombra de la redondez.
void _volumen(Pincel p, Path f, int pelo, [double g = 1]) {
  p.c
    ..save()
    ..clipPath(f);
  p.c.drawPath(f, _trazo(p.tono(Pincelito.oscuro(pelo, .5)).withValues(alpha: .28), 6 * g));
  p.c.drawPath(f, _trazo(p.tono(Pincelito.oscuro(pelo, .45)).withValues(alpha: .3), 2.4 * g));
  p.c.restore();
}

// ---------------------------------------------------------------- Mechones en punta

/// Un mechón en punta, al estilo de los mangas: nace en (x, y) con [ancho], sale en el ángulo
/// [ang] (0 = a la derecha, -π/2 = hacia arriba, π/2 = hacia abajo) y se curva [curva]
/// radianes hasta la punta (positivo: hacia adelante si sube, hacia atrás si baja).
typedef Pua = (double x, double y, double ang, double largo, double ancho, double curva);

/// La luz viene de arriba a la izquierda.
const _haciaLuz = Offset(-.55, -.83);

/// Forma de la púa y, para sombrearla, su eje y sus dos orillas (la de la luz primero).
/// [atado]: nace angosto, recogido (la cola de caballo en su lazo).
(Path, List<Offset>, List<Offset>, List<Offset>) _formaPua(Pua q, {bool atado = false}) {
  final (x, y, ang, largo, ancho, curva) = q;
  const n = 10;
  final eje = <Offset>[Offset(x, y)];
  for (var i = 0; i < n; i++) {
    final a = ang + curva * (i + .5) / n;
    eje.add(eje.last + Offset(cos(a), sin(a)) * (largo / n));
  }
  final izq = <Offset>[], der = <Offset>[];
  for (var i = 0; i <= n; i++) {
    final u = i / n, a = ang + curva * u, nn = Offset(-sin(a), cos(a));
    // Se ensancha un poco antes de afinarse hasta la punta.
    final w = ancho / 2 * pow(1 - u, .8) * (1 + .28 * sin(u * pi)) * (atado && u < .3 ? .4 + 2 * u : 1);
    izq.add(eje[i] + nn * w);
    der.add(eje[i] - nn * w);
  }
  final f = Path()..moveTo(izq[0].dx, izq[0].dy);
  void suave(List<Offset> q) {
    for (var i = 1; i < q.length - 1; i++) {
      final m = (q[i] + q[i + 1]) / 2;
      f.quadraticBezierTo(q[i].dx, q[i].dy, m.dx, m.dy);
    }
    f.lineTo(q.last.dx, q.last.dy);
  }

  suave(izq);
  suave(der.reversed.toList());
  f.close();
  final mitad = Offset(-sin(ang + curva / 2), cos(ang + curva / 2));
  final luzIzq = mitad.dx * _haciaLuz.dx + mitad.dy * _haciaLuz.dy > 0;
  return (f, eje, luzIzq ? izq : der, luzIzq ? der : izq);
}

/// Dibuja las púas en orden: la sombra de la mitad sin luz, el brillo a lo largo del lado de
/// la luz y el borde. [luz] < 1 las oscurece (las de atrás quedan en sombra).
void _puas(Pincel p, int k, List<Pua> lista, {double luz = 1, bool atado = false}) {
  final c = p.c;
  for (final q in lista) {
    final (f, eje, claro, oscuro) = _formaPua(q, atado: atado);
    c.drawPath(
      f,
      Paint()..shader = Gradient.linear(eje.first, eje.last, [p.tono(Pincelito.oscuro(k, .55), luz), p.tono(k, luz * 1.02), p.tono(aclarar(k, .16), luz * 1.04)], const [0, .42, 1]),
    );
    // La mitad del lado sin luz, en sombra (corte limpio, como en el anime).
    final s = Path()..moveTo(eje.first.dx, eje.first.dy);
    for (var i = 1; i < eje.length; i++) {
      final m = Offset.lerp(eje[i], claro[i], .12)!;
      s.lineTo(m.dx, m.dy);
    }
    for (final o in oscuro.reversed) {
      s.lineTo(o.dx, o.dy);
    }
    s.close();
    c.drawPath(s, Paint()..color = p.tono(Pincelito.oscuro(k, .55), luz).withValues(alpha: .55));
    // El brillo: una franja fina y clara que corre por el lado de la luz.
    final b = Path();
    final n = eje.length - 1, hasta = (n * .78).round();
    for (var i = 1; i <= hasta; i++) {
      final o = Offset.lerp(eje[i], claro[i], .3)!;
      i == 1 ? b.moveTo(o.dx, o.dy) : b.lineTo(o.dx, o.dy);
    }
    for (var i = hasta; i >= 1; i--) {
      final o = Offset.lerp(eje[i], claro[i], .3 + .38 * sin(i / hasta * pi))!;
      b.lineTo(o.dx, o.dy);
    }
    c.drawPath(b, Paint()..color = p.tono(aclarar(k, .6), luz).withValues(alpha: .5));
    c.drawPath(f, _trazo(p.tono(Pincelito.oscuro(k, .38)).withValues(alpha: .85), .85));
  }
}

/// La sombra que dejan sobre la frente los mechones que caen sobre ella.
void _sombraEnFrente(Pincel p, List<Pua> lista) {
  final c = p.c;
  c
    ..save()
    ..clipPath(contornoCara)
    ..translate(1.4, 2.6);
  final sombra = Paint()..color = const Color(0x3c8a3a1e);
  for (final q in lista) {
    c.drawPath(_formaPua(q).$1, sombra);
  }
  c.restore();
}

/// Hebras suaves dentro de un mechón.
void _hebra(Pincel p, int pelo, Offset a, Offset ctrl, Offset b, {bool luz = false}) => p.c.drawPath(
  Path()
    ..moveTo(a.dx, a.dy)
    ..quadraticBezierTo(ctrl.dx, ctrl.dy, b.dx, b.dy),
  _trazo(luz ? const Color(0x50ffffff) : p.tono(Pincelito.oscuro(pelo, .6)).withValues(alpha: .5), luz ? 2 : 1),
);

/// Lo que va detrás del cuerpo: la cola, la trenza o la melena larga.
void dibujarPeinadoAtras(Pincel p, Atuendo a, {required double correr, required double t}) {
  final k = a.pelo, v = .3 + .7 * correr, onda = sin(t * 7) * 3 * v;
  switch (a.peinado) {
    case 'trenza':
      // Trenza de eslabones que cae por la espalda.
      final ini = const Offset(-13, -128), fin = Offset(-22 - 10 * v, -70 + onda);
      for (var i = 0; i < 7; i++) {
        final u = i / 6, o = Offset.lerp(ini, fin, u)! + Offset(sin(u * pi) * -6, 0);
        p.c.save();
        p.c.translate(o.dx, o.dy);
        p.c.rotate(i.isEven ? -.5 : .5);
        _mechon(p, Path()..addOval(Rect.fromCenter(center: Offset.zero, width: 11 - u * 3, height: 9 - u * 1.5)), k);
        p.c.restore();
      }
      p.bola(fin.dx, fin.dy + 5, 3.4, 2.6, 0xe0408a);
      _mechon(
        p,
        Path()
          ..moveTo(fin.dx - 3, fin.dy + 6)
          ..quadraticBezierTo(fin.dx - 5, fin.dy + 14, fin.dx, fin.dy + 17)
          ..quadraticBezierTo(fin.dx + 5, fin.dy + 14, fin.dx + 3, fin.dy + 6)
          ..close(),
        k,
      );
    case 'melena':
      final f = Path()
        ..moveTo(-6, -148)
        ..cubicTo(-26, -146, -31, -122, -29 - 6 * v, -98 + onda)
        ..cubicTo(-29 - 10 * v, -82 + onda, -22 - 12 * v, -70 + onda, -10 - 8 * v, -68 + onda)
        ..cubicTo(4, -67, 18, -72, 27, -80)
        ..cubicTo(32, -94, 32, -124, 26, -142)
        ..close();
      _mechon(p, f, k);
      for (final d in [0.0, 8.0, 16.0]) {
        _hebra(p, k, Offset(-14 + d, -138), Offset(-26 + d * .4, -112), Offset(-20 + d * .6 - 10 * v, -74 + onda));
      }
    case 'bob':
      _mechon(
        p,
        Path()
          ..moveTo(-4, -147)
          ..cubicTo(-22, -146, -22, -116, -18, -97)
          ..quadraticBezierTo(-6, -92, 6, -96)
          ..lineTo(6, -130)
          ..close(),
        k,
      );
    case 'largo':
      _puas(p, k, _melenaPuas(v, onda), luz: .85);
    case 'lacio' || 'ondas' || 'rizado':
      _melenaLarga(p, k, a.peinado, v: v, t: t);
  }
}

// ---------------------------------------------------------------- Melenas largas

/// Las ondas de cada melena: amplitud y largo de la onda (lacio: casi nada).
(double, double) _ondas(String estilo) => switch (estilo) {
  'ondas' => (2.8, 17.0),
  'rizado' => (3.4, 9.0),
  _ => (.4, 30.0),
};

/// Melena larga que cae por la espalda hasta la cintura: una capa de abajo más oscura, la
/// melena con su degradé y sombra hacia la nuca, mechones finos claros y oscuros, el brillo
/// que la recorre y unas puntas sueltas. Ondea con el viento al correr ([v]).
void _melenaLarga(Pincel p, int k, String estilo, {required double v, required double t}) {
  final c = p.c;
  final (amp, lam) = _ondas(estilo);
  final rizado = estilo == 'rizado';
  const arriba = -128.0;
  final abajo = rizado ? -64.0 : -56.0, vuelo = rizado ? 9.0 : estilo == 'ondas' ? 6.0 : 3.0;
  // Hacia atrás con el viento, y una onda que baja por el pelo.
  Offset viento(double u, double y) => Offset(-(8 * v) * pow(u, 1.5) - sin(t * 6.5 - u * 4) * 2.2 * v * u, 0);
  double u(double y) => ((arriba - y) / (arriba - abajo)).clamp(0.0, 1.0);
  double onda(double y, double fase) => amp * (.35 + .65 * u(y)) * sin((y - arriba) / lam * 2 * pi + fase);
  // Bordes: el de afuera (nuca y espalda) y el de adentro (detrás del cuello, lo tapa el cuerpo).
  Offset fuera(double y) => Offset(-30 - vuelo * u(y) + onda(y, 0), y) + viento(u(y), y);
  Offset dentro(double y) => Offset(6 + vuelo * .3 * u(y) + onda(y, .8) * .6, y) + viento(u(y), y);
  Offset entre(double f, double y, [double fase = 0]) {
    final a = fuera(y), b = dentro(y);
    return Offset.lerp(a, b, f)! + Offset(onda(y, f * 3 + fase) * .5, 0);
  }

  final f = Path()..moveTo(-3, -150);
  f.cubicTo(-18, -150, -28, -142, fuera(arriba).dx, arriba);
  for (var y = arriba; y >= abajo; y -= 3) {
    final o = fuera(y);
    f.lineTo(o.dx, o.dy);
  }
  // Las puntas: en V las lacias, redondas las onduladas, en bucles los rizos.
  final n = rizado ? 7 : 6;
  for (var i = 0; i <= n; i++) {
    final g = i / n, o = Offset.lerp(fuera(abajo), dentro(abajo), g)!;
    final largo = switch (estilo) { 'lacio' => 7 * sin(g * pi) + (i.isOdd ? 3.5 : 0), 'ondas' => 4 * sin(g * pi) + (i.isOdd ? 4 : 0), _ => 3 + (i.isOdd ? 4.5 : 0) };
    f.lineTo(o.dx, o.dy + largo);
  }
  for (var y = abajo; y <= -110; y += 3) {
    final o = dentro(y);
    f.lineTo(o.dx, o.dy);
  }
  f
    ..cubicTo(10, -134, 10, -146, -3, -150)
    ..close();

  // Capa de abajo, más oscura: da fondo y grosor.
  c.save();
  c.translate(4, 3);
  c.drawPath(f, Paint()..color = p.tono(Pincelito.oscuro(k, .5)));
  c.restore();
  final b = f.getBounds();
  c.drawPath(f, Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, [p.tono(aclarar(k, .25), 1.05), p.tono(k), p.tono(Pincelito.oscuro(k, .78))], const [0, .4, 1]));
  c.save();
  c.clipPath(f);
  // Redondez: sombra hacia la nuca (adentro) y luz en el borde de afuera.
  c.drawRect(b, Paint()..shader = Gradient.linear(Offset(b.left, 0), Offset(b.right, 0), [const Color(0x00000000), const Color(0x00000000), const Color(0x55000000)], const [0, .55, 1]));
  // Mechones: oscuros finos y claros más anchos, siguiendo las ondas.
  for (var i = 0; i < 15; i++) {
    final g = .04 + i / 15 * .9, fase = i * 1.7;
    final h = Path();
    for (var y = -146.0; y <= abajo + 6; y += 4) {
      final o = y < arriba ? Offset.lerp(const Offset(-3, -150), entre(g, arriba, fase), (y + 150) / (150 + arriba))! : entre(g, y, fase);
      y == -146 ? h.moveTo(o.dx, o.dy) : h.lineTo(o.dx, o.dy);
    }
    final claro = i % 3 == 1;
    c.drawPath(h, _trazo(claro ? Color.fromRGBO(255, 255, 255, .16) : p.tono(Pincelito.oscuro(k, .55)).withValues(alpha: .42), claro ? 2.2 : .9));
  }
  // El brillo que recorre la melena, como una cinta de luz.
  for (final (g, y0, y1, ancho) in [(.28, -122.0, -96.0, 3.4), (.36, -88.0, -74.0, 2.4)]) {
    final h = Path();
    for (var y = y0; y <= y1; y += 2) {
      final o = entre(g, y);
      y == y0 ? h.moveTo(o.dx, o.dy) : h.lineTo(o.dx, o.dy);
    }
    c.drawPath(h, _trazo(const Color(0x40ffffff), ancho)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2));
  }
  if (rizado) {
    // Rizos: bucles pequeños por toda la melena.
    for (var i = 0; i < 26; i++) {
      final g = .08 + (i * .37) % .8, y = arriba + 6 + (i * 13.7) % (abajo - arriba - 8);
      final o = entre(g, y.clamp(arriba, abajo));
      c.drawArc(Rect.fromCircle(center: o, radius: 2.6), i * 1.3, 3.6, false, _trazo(p.tono(Pincelito.oscuro(k, .55)).withValues(alpha: .55), 1));
      c.drawArc(Rect.fromCircle(center: o + const Offset(-.6, -.6), radius: 1.8), i * 1.3 + 3.4, 2, false, _trazo(const Color(0x30ffffff), 1.2));
    }
  }
  c.restore();
  c.drawPath(f, _trazo(p.tono(Pincelito.oscuro(k, .42)).withValues(alpha: .8), 1.1));
  if (rizado) {
    // Tirabuzones que cuelgan por fuera.
    for (final (g, l) in const [(.1, 16.0), (.45, 13.0), (.8, 15.0)]) {
      _tirabuzon(p, k, entre(g, abajo + 4), l, t + g * 3, v);
    }
  }
  // Pelitos sueltos en las puntas.
  for (final (g, l) in const [(.15, 7.0), (.5, 5.0), (.75, 6.0)]) {
    final o = entre(g, abajo + 2);
    c.drawPath(
      Path()
        ..moveTo(o.dx, o.dy)
        ..quadraticBezierTo(o.dx - 2 - 3 * v, o.dy + l * .6, o.dx - 1 - 6 * v + sin(t * 5 + g * 9) * 1.5, o.dy + l),
      _trazo(p.tono(Pincelito.oscuro(k, .8)).withValues(alpha: .7), .8),
    );
  }
}

/// Un tirabuzón: bucles que se enroscan hacia abajo.
void _tirabuzon(Pincel p, int k, Offset o, double largo, double t, double v) {
  final n = (largo / 3.4).round();
  for (var i = 0; i < n; i++) {
    final u = i / n, q = o + Offset(sin(i * 1.9) * 1.6 - u * u * 4 * v + sin(t * 6) * u * 1.2, i * 3.4);
    final r = 3.4 - u * 1.4;
    p.c.drawOval(Rect.fromCenter(center: q, width: r * 2.2, height: r * 1.5), Paint()..shader = Gradient.radial(q + Offset(-r * .4, -r * .4), r * 1.6, [p.tono(aclarar(k, .3)), p.tono(k), p.tono(Pincelito.oscuro(k, .6))], const [0, .5, 1]));
    p.c.drawArc(Rect.fromCenter(center: q, width: r * 2.2, height: r * 1.5), .3, 2.6, false, _trazo(p.tono(Pincelito.oscuro(k, .45)).withValues(alpha: .8), .9));
  }
}

/// El mechón largo de este lado: nace en la sien, tapa la oreja y cae por delante del hombro
/// hasta el pecho, con sus ondas.
void _mechonLargo(Pincel p, int k, String estilo, double t) {
  final (amp, lam) = _ondas(estilo);
  const y0 = -131.0, largo = 52.0;
  Offset borde(double u, double lado) {
    final y = y0 + u * largo, ancho = (7.6 - 3.4 * u * u) * (u < .08 ? u / .08 * .6 + .4 : 1);
    final x = -2.6 + 4.5 * u * u + amp * .8 * u * sin(u * largo / lam * 2 * pi + lado * .5) + sin(t * 2.2) * .5 * u;
    return Offset(x + lado * ancho * .5, y);
  }

  final f = Path()..moveTo(7.6, -135.4);
  f.quadraticBezierTo(2, -136, borde(0, -1).dx, y0);
  for (var i = 1; i <= 20; i++) {
    final o = borde(i / 20, -1);
    f.lineTo(o.dx, o.dy);
  }
  final pt = borde(1, 0) + Offset(0, estilo == 'lacio' ? 4 : 3);
  f.lineTo(pt.dx, pt.dy);
  for (var i = 20; i >= 0; i--) {
    final o = borde(i / 20, 1);
    f.lineTo(o.dx, o.dy);
  }
  f
    ..quadraticBezierTo(4, -133, 7.6, -135.4)
    ..close();
  _mechon(p, f, k);
  for (final (lado, luz) in const [(-.4, false), (0.0, true), (.45, false)]) {
    final h = Path();
    for (var i = 0; i <= 18; i++) {
      final o = Offset.lerp(borde(i / 18, -1), borde(i / 18, 1), .5 + lado * .8)!;
      i == 0 ? h.moveTo(o.dx, o.dy) : h.lineTo(o.dx, o.dy);
    }
    p.c.drawPath(h, _trazo(luz ? const Color(0x3cffffff) : p.tono(Pincelito.oscuro(k, .55)).withValues(alpha: .5), luz ? 1.8 : .9));
  }
  if (estilo == 'rizado') _tirabuzon(p, k, borde(1, 0) + const Offset(0, 1), 9, t, 0);
}


/// Peinados del niño hechos de mechones en punta, al estilo de los mangas: los de atrás (en
/// sombra, detrás de la coronilla), los de arriba (sobre ella) y el flequillo (sobre la
/// frente, con su sombra). Con algo en la cabeza solo asoman la nuca y el flequillo.
const _peinadosPuas = <String, (List<Pua>, List<Pua>, List<Pua>)>{
  // Puntas disparadas hacia atrás y hacia arriba, como si siempre hubiera viento.
  'explorador': (
    [(-12, -136, -2.75, 21, 13, -.35), (-15, -123, 3.0, 20, 12, .2), (-13, -111, 2.6, 15, 10, .3), (-4, -146, -2.3, 23, 14, -.35), (8, -150, -1.9, 22, 14, -.45), (19, -148, -1.45, 17, 12, -.7)],
    [(24, -144, -.95, 15, 12, -.55)],
    [(9, -143, 1.85, 16, 10, -.15), (15, -144, 1.45, 21, 12, -.3), (21, -141, 1.2, 20, 11, -.35), (26, -137, .95, 15, 9, -.35)],
  ),
  // Corto y parado: puntas chiquitas por toda la cabeza.
  'corto': (
    [(-13, -130, -2.7, 12, 11, -.3), (-15, -118, 2.95, 10, 10, .2), (-6, -144, -2.25, 13, 12, -.3), (4, -150, -1.85, 13, 12, -.35), (13, -150, -1.5, 12, 11, -.4)],
    [(19, -147, -1.15, 13, 11, -.35), (25, -141, -.8, 12, 10, -.3)],
    [(21, -139, 1.1, 9, 8, -.25), (26, -135, .85, 8, 7, -.25)],
  ),
  // Copete: una ola alta que sube y se riza hacia adelante.
  'copete': (
    [(-13, -128, -2.9, 12, 10, -.2), (-6, -142, -2.4, 13, 11, -.3), (-14, -116, 2.8, 10, 8, .2)],
    [(2, -149, -2.1, 28, 16, 1.5), (10, -149, -1.95, 36, 19, 1.75), (18, -146, -1.75, 36, 18, 1.85), (25, -140, -1.5, 28, 14, 1.8)],
    [(27, -135, 1.35, 13, 6, .3)],
  ),
  // Melena en punta: la de atrás cae hasta los hombros (ver dibujarPeinadoAtras).
  'largo': (
    [(-12, -136, -2.75, 16, 12, -.35), (-4, -146, -2.3, 18, 13, -.35)],
    [(8, -150, -1.85, 18, 13, -.45), (18, -148, -1.4, 16, 12, -.6)],
    [(8, -143, 1.85, 22, 10, -.1), (14, -144, 1.5, 25, 12, -.2), (20, -142, 1.25, 23, 11, -.25), (25.5, -138, 1.0, 17, 9, -.3)],
  ),
};

/// Con algo en la cabeza: puntas de la nuca que asoman por detrás.
const _puasNuca = <Pua>[(-12, -122, 2.75, 12, 10, .3), (-11, -112, 2.4, 10, 8, .3)];

/// El flequillo de la niña: mechones en punta, suaves, que caen hacia la cara.
const _flequilloNina = <Pua>[(7, -142, 2.0, 18, 12, -.25), (15, -145, 1.55, 25, 16, -.35), (23, -142, 1.2, 21, 13, -.35)];

/// La melena en punta del niño (largo), detrás de la espalda: se mece al correr.
List<Pua> _melenaPuas(double v, double onda) {
  final m = -.1 * v + onda * .012;
  return [
    (-4, -146, 2.75 + m, 36, 14, -.35),
    (-8, -142, 2.55 + m, 44, 16, -.25),
    (-12, -134, 2.35 + m, 42, 15, -.2),
    (-14, -124, 2.15 + m, 34, 13, -.15),
  ];
}

/// La cola de caballo de la niña: tres mechones grandes que suben, caen y terminan en punta.
List<Pua> _colaPuas(double v, double onda) {
  // Al correr se va más hacia atrás (se curva menos) y se mece.
  final m = 1 - .35 * v, b = onda * .012;
  return [
    (-12, -141, -3.0 - b, 42, 15, -1.35 * m),
    (-10, -144, -2.85 - b, 58, 19, -1.75 * m),
    (-11, -142, -2.95 - b, 50, 16, -1.6 * m),
  ];
}

/// La coronilla, los mechones de los lados y el flequillo (debajo del sombrero, si lleva). La
/// cola de caballo va aquí también, por encima de la mochila: así se ve caer entera.
void dibujarPeinadoArriba(Pincel p, Atuendo a, double t, {double correr = 0}) {
  final k = a.pelo, tapada = cabezaTapada(a);
  final peinado = a.peinado;
  if (peinado == 'cola') {
    // Con gorra o casco, la cola sale por debajo.
    p.c
      ..save()
      ..translate(0, tapada ? 17 : 0);
    final v = .3 + .7 * correr;
    _puas(p, k, _colaPuas(v, sin(t * 7) * 3 * v), atado: true);
    p.c.restore();
  }
  final puas = a.nina ? null : _peinadosPuas[peinado];
  if (puas != null) {
    final (atras, arriba, fleco) = puas;
    if (tapada) {
      _nuca(p, k);
      _puas(p, k, _puasNuca, luz: .86);
    } else {
      _puas(p, k, atras, luz: .8);
      _coronilla(p, k);
      _puas(p, k, arriba);
    }
    if (peinado == 'largo') {
      _lado(p, k, 27, 6.4);
    } else {
      _mechon(p, _patilla, k);
    }
    _sombraEnFrente(p, fleco);
    _puas(p, k, fleco);
    return;
  }
  if (!tapada && peinado == 'monos') _mono(p, k, const Offset(21, -149.5), 7.6);
  tapada ? _nuca(p, k) : _coronilla(p, k);
  // El mechón de este lado, delante de la oreja.
  switch (peinado) {
    case 'cola' || 'trenza':
      _lado(p, k, 22, 5.2);
    case 'melena':
      _lado(p, k, 37, 7.4);
    case 'bob':
      _ladoBob(p, k);
    case 'largo':
      _lado(p, k, 27, 6.4);
    case 'lacio' || 'ondas' || 'rizado':
      _mechonLargo(p, k, peinado, t);
    case 'monos':
      _lado(p, k, 16, 4.2);
    default:
      // Patilla corta.
      _mechon(p, _patilla, k);
  }
  if (!tapada && peinado == 'monos') _mono(p, k, const Offset(-5, -147), 9.4);
  switch (peinado) {
    case 'corto':
      if (!tapada) _flequilloCorto(p, k);
    case 'copete':
      tapada ? _flequilloBarrido(p, k) : _copete(p, k);
    case 'rizos':
      _rizos(p, k, tapada);
    case 'largo' || 'melena' || 'ondas':
      _flequilloRaya(p, k);
    case 'bob' || 'lacio':
      _flequilloRecto(p, k);
    default:
      if (a.nina) {
        _sombraEnFrente(p, _flequilloNina);
        _puas(p, k, _flequilloNina);
      } else {
        _flequilloBarrido(p, k);
      }
  }
  if (!tapada && peinado == 'cola') {
    // El lazo de la cola, atrás arriba.
    p.bola(-12.6, -138, 4.4, 5.2, 0xe0408a);
    p.c.drawArc(Rect.fromCenter(center: const Offset(-12.6, -138), width: 6, height: 7), -1.2, 2.4, false, _trazo(const Color(0x66ffffff), 1.2));
  }
  if (!tapada && peinado == 'trenza') p.bola(-13, -130, 3.6, 3.2, 0xe0408a);
}

final _patilla = Path()
  ..moveTo(5.6, -131)
  ..cubicTo(-2, -130, -6.4, -124, -5.4, -118)
  ..quadraticBezierTo(-4.6, -113, -2.6, -109)
  ..quadraticBezierTo(0, -116, 3, -124)
  ..close();

/// El pelo sobre el cráneo: de la frente a la nuca, con la oreja afuera.
final _formaCoronilla = Path()
  ..moveTo(28.6, -120)
  ..cubicTo(31, -136, 24, -150, 8, -150)
  ..cubicTo(-7, -150, -16.4, -140, -16.4, -125)
  ..cubicTo(-16.4, -113, -13, -105, -8.4, -100.4)
  ..cubicTo(-6.6, -102, -6, -103.4, -6, -105)
  ..cubicTo(-10, -108, -10.4, -116, -6.4, -117)
  ..cubicTo(-3.6, -117.4, -2, -115, -1.4, -113)
  ..cubicTo(.6, -119, 1.6, -124, 4, -128)
  ..quadraticBezierTo(19, -134, 28.6, -120)
  ..close();

void _coronilla(Pincel p, int k) {
  final f = _formaCoronilla;
  p.c.drawPath(f, Paint()..shader = Gradient.radial(const Offset(3, -144), 40, [p.tono(aclarar(k, .3), 1.05), p.tono(k), p.tono(Pincelito.oscuro(k, .6))], const [0, .5, 1]));
  p.c.drawPath(f, _trazo(p.tono(Pincelito.oscuro(k, .42)).withValues(alpha: .8), 1.1));
  // Hebras que siguen la redondez del cráneo, y el brillo de arriba.
  _hebra(p, k, const Offset(6, -146), const Offset(-9, -140), const Offset(-11.6, -118));
  _hebra(p, k, const Offset(9, -143), const Offset(-4, -137), const Offset(-6.6, -121));
  _hebra(p, k, const Offset(3, -148), const Offset(-13, -143), const Offset(-14.4, -124));
  // El anillo de luz del pelo brillante: una franja que sigue la curva del cráneo, cortada por
  // los mechones, y la redondez hacia los bordes.
  p.c
    ..save()
    ..clipPath(f);
  final anillo = Path()
    ..moveTo(-15, -127)
    ..quadraticBezierTo(-3, -148, 24, -139);
  p.c.drawPath(anillo, _trazo(p.tono(aclarar(k, .55)).withValues(alpha: .5), 3.6));
  p.c.drawPath(anillo, _trazo(const Color(0x48ffffff), 1.2));
  for (final x in [-8.0, 0.0, 9.0]) {
    p.c.drawLine(Offset(x, -150), Offset(x - 5, -128), _trazo(p.tono(Pincelito.oscuro(k, .6)).withValues(alpha: .35), 1.1));
  }
  _volumen(p, f, k);
  p.c.restore();
}

/// Con casco o gorra: solo se ve el pelo de la nuca, detrás de la oreja.
final _formaNuca = Path()
  ..moveTo(-14.6, -133)
  ..cubicTo(-16.4, -114, -12.6, -105, -8.4, -100.4)
  ..cubicTo(-6.6, -102, -6, -103.4, -6, -105)
  ..cubicTo(-10, -108, -10.4, -116, -6.4, -117)
  ..quadraticBezierTo(-4, -122, -4, -133)
  ..close();

void _nuca(Pincel p, int k) {
  _mechon(p, _formaNuca, k);
  _hebra(p, k, const Offset(-12, -128), const Offset(-13, -114), const Offset(-9, -104));
}

/// El mechón del otro lado: solo asoma su borde detrás de la cara.
void _mechonLejano(Pincel p, Atuendo a) {
  final (largo, ancho) = switch (a.peinado) {
    'cola' || 'trenza' => (20.0, 3.2),
    'melena' => (36.0, 6.0),
    'bob' => (31.0, 5.6),
    'largo' => (26.0, 4.4),
    'monos' => (15.0, 2.6),
    'lacio' || 'ondas' || 'rizado' => (40.0, 6.4),
    _ => (0.0, 0.0),
  };
  if (largo == 0) return;
  _mechon(
    p,
    Path()
      ..moveTo(22, -130)
      ..cubicTo(28 + ancho, -128, 28 + ancho, -128 + largo * .6, 25 + ancho * .7, -128 + largo)
      ..quadraticBezierTo(23, -128 + largo * .8, 21, -122)
      ..close(),
    Pincelito.oscuro(a.pelo, .86),
  );
}

/// Mechón que enmarca la cara de este lado y tapa parte de la oreja.
void _lado(Pincel p, int k, double largo, double ancho) {
  const x = -3.8, y = -129.0;
  // Nace arriba, en la raya, y cae siguiendo la sien.
  final f = Path()
    ..moveTo(7.6, -135.4)
    ..cubicTo(x + ancho * .9, y + 2, x + ancho * .6, y + largo * .6, x - ancho * .1, y + largo)
    ..cubicTo(x - ancho * 1.4, y + largo * .8, x - ancho * 1.7, y + largo * .2, x - ancho * .5, y - 2)
    ..quadraticBezierTo(0, -134.6, 7.6, -135.4)
    ..close();
  _mechon(p, f, k);
  _hebra(p, k, Offset(x + ancho * .2, y + 2), Offset(x - ancho * .9, y + largo * .5), Offset(x - ancho * .3, y + largo * .9));
}

/// Melenita corta, parejita a la altura del mentón: tapa la oreja y la nuca.
final _formaBob = Path()
  ..moveTo(6, -134.6)
  ..cubicTo(-.4, -124, 1.4, -106, -.6, -94.6)
  ..quadraticBezierTo(-8, -91.4, -15.4, -94.6)
  ..cubicTo(-18.6, -104, -18.4, -121, -14, -130)
  ..quadraticBezierTo(-6, -136, 6, -134.6)
  ..close();

void _ladoBob(Pincel p, int k) {
  _mechon(p, _formaBob, k);
  _hebra(p, k, const Offset(-3, -128), const Offset(-6, -112), const Offset(-4.6, -95.6));
  _hebra(p, k, const Offset(-8, -130), const Offset(-12.4, -114), const Offset(-10.4, -95));
  _hebra(p, k, const Offset(-6, -130), const Offset(-9, -120), const Offset(-8.4, -106), luz: true);
}

/// Una hebra sobre el cráneo: se da de frente y se gira con la cabeza.
void _hebraG(Pincel p, int pelo, Offset a, Offset ctrl, Offset b, {bool luz = false, double? z}) =>
    _hebra(p, pelo, _punto(a.dx - cx, a.dy, z), _punto(ctrl.dx - cx, ctrl.dy, z), _punto(b.dx - cx, b.dy, z), luz: luz);

/// Flequillo barrido hacia adelante en mechones redondeados.
void _flequilloBarrido(Pincel p, int k) {
  final f = _gira('barrido', () => Path()
    ..moveTo(cx - 16, -129)
    ..cubicTo(cx - 9, -142, cx + 12, -144, cx + 19.4, -128)
    ..quadraticBezierTo(cx + 19.6, -121, cx + 17.2, -116.6)
    ..quadraticBezierTo(cx + 13.6, -122.4, cx + 9.6, -123.4)
    ..quadraticBezierTo(cx + 7.4, -119.6, cx + 3.6, -118.4)
    ..quadraticBezierTo(cx + 1, -124, cx - 3, -125.4)
    ..quadraticBezierTo(cx - 6.4, -122.8, cx - 9, -122.4)
    ..quadraticBezierTo(cx - 11.6, -126.4, cx - 16, -129)
    ..close());
  _mechon(p, f, k);
  _hebraG(p, k, const Offset(cx - 6, -137), const Offset(cx + 4, -134), const Offset(cx + 15.4, -121));
  _hebraG(p, k, const Offset(cx - 10, -133), const Offset(cx - 2, -131), const Offset(cx + 4, -121));
  _hebraG(p, k, const Offset(cx - 8, -136), const Offset(cx, -138.4), const Offset(cx + 8, -136), luz: true);
}

/// Flequillo recto, en ondas suaves.
void _flequilloRecto(Pincel p, int k) {
  final f = _gira('recto', () {
    final f = Path()..moveTo(cx - 19, -125);
    f.cubicTo(cx - 14, -142, cx + 14, -142, cx + 19, -125);
    for (var i = 4; i > 0; i--) {
      final x0 = cx - 19 + i * 9.5, x1 = x0 - 9.5;
      f.quadraticBezierTo((x0 + x1) / 2, -119.4, x1, -122.6);
    }
    return f..close();
  });
  _mechon(p, f, k);
  for (final x in [-8.0, 0.0, 8.0]) {
    _hebraG(p, k, Offset(cx + x, -137), Offset(cx + x + 1, -130), Offset(cx + x + 1.4, -123));
  }
  _hebraG(p, k, const Offset(cx - 9, -133), const Offset(cx, -135.6), const Offset(cx + 8, -133), luz: true);
}

/// Raya en el medio: dos cortinas que se abren hacia los lados.
void _flequilloRaya(Pincel p, int k) {
  for (final s in [-1.0, 1.0]) {
    final f = _gira('raya$s', () => Path()
      ..moveTo(cx + s * .6, -137)
      ..cubicTo(cx + s * 10, -138, cx + s * 18, -132, cx + s * 19.2, -118)
      ..quadraticBezierTo(cx + s * 17.4, -114.8, cx + s * 16, -117)
      ..cubicTo(cx + s * 13, -125, cx + s * 7, -130, cx + s * .6, -133.4)
      ..close());
    _mechon(p, f, k);
    _hebraG(p, k, Offset(cx + s * 3, -135), Offset(cx + s * 12, -132), Offset(cx + s * 17, -120));
  }
}

/// Pelo cortico: un flequillito parado en puntas.
void _flequilloCorto(Pincel p, int k) {
  _mechon(
    p,
    _gira('corto', () => Path()
      ..moveTo(cx - 15, -129)
      ..cubicTo(cx - 12, -139, cx + 10, -143, cx + 18, -129)
      ..quadraticBezierTo(cx + 13, -131.6, cx + 9, -126.6)
      ..quadraticBezierTo(cx + 5, -130.4, cx, -127)
      ..quadraticBezierTo(cx - 6, -131.4, cx - 15, -129)
      ..close()),
    k,
  );
}

/// Copete alto que sube y se curva hacia adelante.
void _copete(Pincel p, int k) {
  final f = _gira('copete', z: 15, () => Path()
    ..moveTo(cx - 17, -128.6)
    ..cubicTo(cx - 19, -147, cx - 4, -162, cx + 12, -160)
    ..cubicTo(cx + 24, -158, cx + 28, -146, cx + 22, -138)
    ..quadraticBezierTo(cx + 21, -144, cx + 14, -146)
    ..cubicTo(cx + 18, -138, cx + 16, -131, cx + 10, -128.6)
    ..quadraticBezierTo(cx - 2, -133, cx - 17, -128.6)
    ..close());
  _mechon(p, f, k);
  _hebraG(p, k, const Offset(cx - 9, -140), const Offset(cx - 2, -156), const Offset(cx + 16, -153), z: 15);
  _hebraG(p, k, const Offset(cx - 4, -137), const Offset(cx + 4, -150), const Offset(cx + 17, -145), z: 15);
  _hebraG(p, k, const Offset(cx - 8, -148), const Offset(cx, -157), const Offset(cx + 12, -157), luz: true, z: 15);
}

/// Rizos: bolitas redondas por toda la coronilla y sobre la frente.
void _rizos(Pincel p, int k, bool tapada) {
  final bolas = <(double, double, double)>[
    if (!tapada) ...const [
      (-13.0, -104.0, 4.6), (-15.6, -113.0, 5.6), (-16.6, -124.0, 6.2), (-13.4, -135.0, 6.6), (-6.0, -144.0, 6.8), //
      (4.0, -149.6, 7.0), (15.0, -149.4, 6.8), (24.0, -143.6, 6.2), (-5.0, -133.0, 6.6), (5.0, -139.6, 6.8), (-8.0, -122.0, 5.6),
      (15.0, -140.0, 6.6),
    ],
    (28.4, -127.0, 4.4), (24.4, -131.4, 5.2), (17.4, -130.6, 5.6), (9.0, -129.6, 5.8), (1.0, -127.6, 5.6),
  ];
  for (final (x, y, r) in bolas) {
    final o = Offset(x, y);
    // Sombra que deja cada rizo sobre los de atrás.
    p.c.drawCircle(o + Offset(r * .18, r * .22), r * 1.04, Paint()..color = p.tono(Pincelito.oscuro(k, .4)).withValues(alpha: .6));
    p.c.drawCircle(o, r, Paint()..shader = Gradient.radial(o + Offset(-r * .35, -r * .4), r * 1.3, [p.tono(aclarar(k, .35), 1.05), p.tono(k), p.tono(Pincelito.oscuro(k, .55))], const [0, .5, 1]));
    p.c.drawCircle(o, r, _trazo(p.tono(Pincelito.oscuro(k, .42)).withValues(alpha: .8), 1));
    // El bucle: una espiral que se enrosca hacia adentro.
    final e = Path()..moveTo(o.dx + r * .78, o.dy);
    for (var i = 1; i <= 14; i++) {
      final a = i * .5, rr = r * (.78 - i * .045);
      e.lineTo(o.dx + cos(a) * rr, o.dy + sin(a) * rr);
    }
    p.c.drawPath(e, _trazo(p.tono(Pincelito.oscuro(k, .55)).withValues(alpha: .65), .9));
    p.c.drawArc(Rect.fromCircle(center: o, radius: r * .72), 3.5, 1.5, false, _trazo(p.tono(aclarar(k, .6)).withValues(alpha: .55), 1.4));
  }
}

/// Un moño arriba de la coronilla.
void _mono(Pincel p, int k, Offset o, double r) {
  p.c.drawCircle(o, r, Paint()..shader = Gradient.radial(o + const Offset(-3, -3.4), r * 1.3, [p.tono(aclarar(k, .35), 1.05), p.tono(k), p.tono(Pincelito.oscuro(k, .62))], const [0, .5, 1]));
  p.c.drawCircle(o, r, _trazo(p.tono(Pincelito.oscuro(k, .42)).withValues(alpha: .8), 1.1));
  // Las vueltas del pelo enrollado y su brillo.
  for (final (f, a0, l) in const [(.82, -.6, 3.4), (.56, 1.2, 3.8), (.3, 3.0, 3.2)]) {
    p.c.drawArc(Rect.fromCircle(center: o, radius: r * f), a0, l, false, _trazo(p.tono(Pincelito.oscuro(k, .55)).withValues(alpha: .6), 1));
  }
  p.c.drawArc(Rect.fromCircle(center: o, radius: r * .7), 3.5, 1.4, false, _trazo(p.tono(aclarar(k, .6)).withValues(alpha: .6), 1.8));
  p.c.drawCircle(o + Offset(-r * .4, -r * .45), r * .16, Paint()..color = const Color(0x55ffffff));
}
