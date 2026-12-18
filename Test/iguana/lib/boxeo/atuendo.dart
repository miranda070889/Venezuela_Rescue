/// Lo que se pone el boxeador: shorts y guantes. Para agregar uno basta sumarlo a la lista (al
/// final, que el número es lo que viaja en línea).
library;

import 'dart:math';
import 'dart:ui';

class ColorGuante {
  const ColorGuante(this.nombre, this.color);
  final String nombre;
  final int color;
}

const guantes = [
  ColorGuante('Rojos', 0xffc41f22),
  ColorGuante('Azules', 0xff1f55c8),
  ColorGuante('Negros', 0xff26272c),
  ColorGuante('Dorados', 0xffd9a11e),
  ColorGuante('Verdes', 0xff178a45),
  ColorGuante('Blancos', 0xffeceae4),
  ColorGuante('Rosados', 0xffe0468c),
  ColorGuante('Morados', 0xff6a2fb5),
  ColorGuante('Naranjas', 0xffe8641a),
  ColorGuante('Turquesa', 0xff18a6ad),
];

enum Dibujo { liso, franjas, nombre, tricolor, llamas, camuflaje, rayos, estrellas, cuadros, degradado }

class Short {
  const Short(this.nombre, this.dibujo, this.base, this.detalle, this.faja);
  final String nombre;
  final Dibujo dibujo;
  final int base, detalle, faja;
}

const shorts = [
  Short('Clásico rojo', Dibujo.franjas, 0xffb3191d, 0xfff3efe6, 0xfff3efe6),
  Short('Clásico azul', Dibujo.franjas, 0xff1d4fc0, 0xfff3efe6, 0xfff3efe6),
  Short('Tu nombre, negro y oro', Dibujo.nombre, 0xff1b1c21, 0xffe3b02c, 0xffe3b02c),
  Short('Tu nombre, blanco y rojo', Dibujo.nombre, 0xfff0eeea, 0xffc01f24, 0xffc01f24),
  Short('Tu nombre, azul y plata', Dibujo.nombre, 0xff14337e, 0xffdfe5ee, 0xff0e2358),
  Short('Venezuela', Dibujo.tricolor, 0xfff2c314, 0xffffffff, 0xff1d3f9b),
  Short('Llamas', Dibujo.llamas, 0xff17171b, 0xfff07a14, 0xffb3191d),
  Short('Camuflaje', Dibujo.camuflaje, 0xff5d6540, 0xff2f3523, 0xff23271b),
  Short('Rayos', Dibujo.rayos, 0xff3a1f86, 0xffffd92e, 0xffffd92e),
  Short('Estrellas', Dibujo.estrellas, 0xff101d47, 0xfff3efe6, 0xffb3191d),
  Short('Cuadros', Dibujo.cuadros, 0xffefeeea, 0xff1b1c21, 0xff1b1c21),
  Short('Atardecer', Dibujo.degradado, 0xffe0468c, 0xfff08a1c, 0xff4b1f7a),
  Short('Verde liso', Dibujo.liso, 0xff147a3d, 0xffe3b02c, 0xff0d5229),
];

class Atuendo {
  const Atuendo(this.pantalon, this.guante);

  /// Puestos en [shorts] y en [guantes].
  final int pantalon, guante;

  Short get corto => shorts[pantalon];
  int get colorGuante => guantes[guante].color;

  Atuendo con({int? pantalon, int? guante}) => Atuendo(pantalon ?? this.pantalon, guante ?? this.guante);

  /// Como viaja en línea.
  String get codigo => '$pantalon.$guante';
  static Atuendo leer(String s, Atuendo si) {
    final l = s.split('.').map(int.tryParse).toList();
    if (l.length != 2) return si;
    final p = l[0] ?? -1, g = l[1] ?? -1;
    return Atuendo(p >= 0 && p < shorts.length ? p : si.pantalon, g >= 0 && g < guantes.length ? g : si.guante);
  }

  static Atuendo alAzar(Random r) => Atuendo(r.nextInt(shorts.length), r.nextInt(guantes.length));

  /// Nunca los mismos guantes: si coinciden, los del invitado cambian a otro color al azar. Con la
  /// misma [semilla] los dos teléfonos llegan al mismo color.
  static (Atuendo anfitrion, Atuendo invitado) distintos(Atuendo anfitrion, Atuendo invitado, int semilla) {
    if (anfitrion.guante != invitado.guante) return (anfitrion, invitado);
    final otro = (anfitrion.guante + 1 + semilla.abs() % (guantes.length - 1)) % guantes.length;
    return (anfitrion, invitado.con(guante: otro));
  }

  @override
  bool operator ==(Object other) => other is Atuendo && other.pantalon == pantalon && other.guante == guante;
  @override
  int get hashCode => pantalon * 100 + guante;
}

/// Medidas del dibujo del short: la faja arriba, la tela de la cadera y las dos piernas (la derecha
/// del boxeador y la izquierda), cada una dando la vuelta completa con el frente en el centro.
const anchoShort = 1024.0, altoShort = 512.0;
const zonaFaja = Rect.fromLTWH(0, 0, 1024, 72), zonaCadera = Rect.fromLTWH(0, 72, 1024, 120);
const zonaPiernaD = Rect.fromLTWH(0, 192, 512, 320), zonaPiernaI = Rect.fromLTWH(512, 192, 512, 320);

Paragraph _letras(String s, double tam, Color color, {double espacio = 2, Color? borde}) {
  final estilo = TextStyle(
    fontFamily: 'Segoe UI',
    fontSize: tam,
    fontWeight: FontWeight.w900,
    fontStyle: FontStyle.italic,
    letterSpacing: espacio,
    foreground: borde == null
        ? (Paint()..color = color)
        : (Paint()
            ..color = borde
            ..style = PaintingStyle.stroke
            ..strokeWidth = tam * .16
            ..strokeJoin = StrokeJoin.round),
  );
  final b = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, fontSize: tam, maxLines: 1))
    ..pushStyle(estilo)
    ..addText(s);
  return b.build()..layout(const ParagraphConstraints(width: 1200));
}

/// Escribe [s] centrado en [o], de [ancho] como mucho.
void _escribe(Canvas c, String s, Offset o, double tam, double ancho, Color color, {Color? borde, double giro = 0}) {
  for (final b in [?borde, null]) {
    final p = _letras(s, tam, color, borde: b);
    final e = min(1.0, ancho / p.maxIntrinsicWidth);
    c
      ..save()
      ..translate(o.dx, o.dy)
      ..rotate(giro)
      ..scale(e)
      ..drawParagraph(p, Offset(-600, -p.height / 2))
      ..restore();
    p.dispose();
  }
}

Path _estrella(Offset o, double r, [double giro = 0]) {
  final p = Path();
  for (var i = 0; i < 10; i++) {
    final a = giro - pi / 2 + i * pi / 5, q = o + Offset(cos(a), sin(a)) * (i.isEven ? r : r * .42);
    i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
  }
  return p..close();
}

/// Pinta el short completo en su pedazo del atlas. [nombre]: el del boxeador.
void pintarShort(Canvas c, Short s, String nombre) {
  final base = Color(s.base), detalle = Color(s.detalle), faja = Color(s.faja), azar = Random(5);
  Paint p(Color k) => Paint()..color = k;
  c
    ..save()
    ..clipRect(const Rect.fromLTWH(0, 0, anchoShort, altoShort))
    ..drawRect(const Rect.fromLTWH(0, 0, anchoShort, altoShort), p(base));

  for (final z in const [zonaCadera, zonaPiernaD, zonaPiernaI]) {
    final pierna = z != zonaCadera;
    // El costado de afuera de cada pierna queda a un cuarto del borde.
    final afuera = z == zonaPiernaD ? z.left + z.width * .25 : z.right - z.width * .25, hacia = z == zonaPiernaD ? -1.0 : 1.0;
    c
      ..save()
      ..clipRect(z);
    switch (s.dibujo) {
      case Dibujo.liso:
        if (pierna) c.drawRect(Rect.fromLTWH(z.left, z.bottom - 22, z.width, 12), p(detalle));
      case Dibujo.franjas || Dibujo.nombre:
        if (pierna) {
          c
            ..drawRect(Rect.fromCenter(center: Offset(afuera, z.center.dy), width: 66, height: z.height), p(detalle))
            ..drawRect(Rect.fromCenter(center: Offset(afuera - 50, z.center.dy), width: 8, height: z.height), p(detalle))
            ..drawRect(Rect.fromCenter(center: Offset(afuera + 50, z.center.dy), width: 8, height: z.height), p(detalle))
            ..drawRect(Rect.fromLTWH(z.left, z.bottom - 20, z.width, 12), p(detalle));
        } else {
          for (final x in const [.25, .75]) {
            c.drawRect(Rect.fromCenter(center: Offset(z.width * x, z.center.dy), width: 76, height: z.height), p(detalle));
          }
        }
      case Dibujo.tricolor:
        if (pierna) {
          final t = z.height / 3;
          c
            ..drawRect(Rect.fromLTWH(z.left, z.top + t, z.width, t), p(const Color(0xff1d3f9b)))
            ..drawRect(Rect.fromLTWH(z.left, z.top + t * 2, z.width, t), p(const Color(0xffc81f2c)));
          // Las ocho estrellas en arco, al frente de cada pierna.
          for (var i = 0; i < 8; i++) {
            final a = pi + (i + .5) / 8 * pi;
            c.drawPath(_estrella(Offset(z.center.dx + cos(a) * 92, z.top + t * 1.92 + sin(a) * 70), 14, a + pi / 2), p(detalle));
          }
        }
      case Dibujo.llamas:
        if (pierna) {
          for (final (alto, k, n) in [(210.0, const Color(0xffb3191d), 9), (160.0, const Color(0xfff07a14), 11), (100.0, const Color(0xffffd23a), 13)]) {
            final l = Path()..moveTo(z.left, z.bottom);
            final w = z.width / n;
            for (var i = 0; i < n; i++) {
              final x = z.left + i * w, h = alto * (.62 + .38 * sin(i * 2.4 + n));
              l
                ..cubicTo(x + w * .05, z.bottom - h * .45, x + w * .70, z.bottom - h * .55, x + w * .38, z.bottom - h)
                ..cubicTo(x + w * 1.05, z.bottom - h * .70, x + w * .75, z.bottom - h * .30, x + w, z.bottom - alto * .22);
            }
            c.drawPath(
              l
                ..lineTo(z.right, z.bottom)
                ..lineTo(z.left, z.bottom)
                ..close(),
              p(k),
            );
          }
        }
      case Dibujo.camuflaje:
        for (final k in [detalle, const Color(0xff8a8a5c), const Color(0xff4a3f2a)]) {
          for (var i = 0; i < (pierna ? 13 : 9); i++) {
            final o = Offset(z.left + azar.nextDouble() * z.width, z.top + azar.nextDouble() * z.height), m = Path();
            for (var j = 0; j < 4; j++) {
              m.addOval(Rect.fromCenter(center: o + Offset(azar.nextDouble() * 60 - 30, azar.nextDouble() * 34 - 17), width: 34 + azar.nextDouble() * 46, height: 18 + azar.nextDouble() * 28));
            }
            c.drawPath(m, p(k));
          }
        }
      case Dibujo.rayos:
        if (pierna) {
          final r = Path()
            ..moveTo(afuera + hacia * 10, z.top + 8)
            ..lineTo(afuera - hacia * 74, z.top + 178)
            ..lineTo(afuera - hacia * 16, z.top + 164)
            ..lineTo(afuera - hacia * 52, z.top + 306)
            ..lineTo(afuera + hacia * 66, z.top + 122)
            ..lineTo(afuera + hacia * 10, z.top + 134)
            ..lineTo(afuera + hacia * 70, z.top + 8)
            ..close();
          c
            ..drawPath(
              r,
              p(const Color(0xffffffff))
                ..style = PaintingStyle.stroke
                ..strokeWidth = 9
                ..strokeJoin = StrokeJoin.round,
            )
            ..drawPath(r, p(detalle))
            ..drawRect(Rect.fromLTWH(z.left, z.bottom - 14, z.width, 14), p(detalle));
        }
      case Dibujo.estrellas:
        for (var f = 0; f < z.height / 44; f++) {
          for (var i = 0; i < z.width / 52 + 1; i++) {
            c.drawPath(_estrella(z.topLeft + Offset(i * 52 + (f.isOdd ? 26 : 0), 20 + f * 44), 11, f * .4), p(detalle.withValues(alpha: .92)));
          }
        }
        if (pierna) c.drawRect(Rect.fromLTWH(z.left, z.bottom - 18, z.width, 18), p(faja));
      case Dibujo.cuadros:
        const l = 32.0;
        for (var y = 0; y < z.height / l; y++) {
          for (var x = y.isEven ? 0 : 1; x < z.width / l; x += 2) {
            c.drawRect(Rect.fromLTWH(z.left + x * l, z.top + y * l, l, l), p(detalle));
          }
        }
      case Dibujo.degradado:
        c.drawRect(z, Paint()..shader = Gradient.linear(const Offset(0, 100), const Offset(0, 500), [faja, base, detalle], const [0, .5, 1]));
        if (pierna) c.drawCircle(Offset(z.center.dx, z.top + 190), 44, p(const Color(0xffffe08a)));
    }
    // Pliegues de la tela.
    for (var i = 0; i < 16; i++) {
      final x = z.left + (i + azar.nextDouble()) / 16 * z.width, oscuro = i.isEven;
      final pliegue = Path()
        ..moveTo(x, z.top - 10)
        ..quadraticBezierTo(x + 14 * sin(i * 1.7), z.center.dy, x + 18 * sin(i * 2.3), z.bottom + 10);
      // Borde suave con trazos uno dentro de otro: desenfocar de verdad gasta mucha memoria.
      for (final ancho in const [24.0, 17.0, 11.0, 5.0]) {
        c.drawPath(
          pliegue,
          Paint()
            ..color = (oscuro ? const Color(0xff000000) : const Color(0xffffffff)).withValues(alpha: oscuro ? .052 : .034)
            ..style = PaintingStyle.stroke
            ..strokeWidth = ancho,
        );
      }
    }
    c.restore();
  }
  if (s.dibujo == Dibujo.nombre) {
    // En cada pierna, al frente y en diagonal.
    for (final (z, g) in const [(zonaPiernaD, -.16), (zonaPiernaI, .16)]) {
      _escribe(c, nombre.toUpperCase(), Offset(z.center.dx, z.top + 205), 54, 176, detalle, borde: Color(s.base == 0xfff0eeea ? 0xffffffff : 0xff000000), giro: g);
    }
  }

  // La faja elástica con su costura y el nombre del boxeador al frente y atrás.
  c.drawRect(zonaFaja, p(faja));
  final claro = faja.computeLuminance() > .30, letra = claro ? const Color(0xff16171b) : const Color(0xfff6f4ee);
  for (final y in const [5.0, 66.0]) {
    c.drawRect(Rect.fromLTWH(0, y, 1024, 2.5), p(letra.withValues(alpha: .35)));
  }
  final rotulo = s.dibujo == Dibujo.nombre ? nombre.toUpperCase() : 'VENEZUELA';
  for (final x in const [0.0, 512.0, 1024.0]) {
    _escribe(c, rotulo, Offset(x, 36), 44, 250, letra);
  }
  c.restore();
}
