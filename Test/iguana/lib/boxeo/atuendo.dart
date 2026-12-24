/// Lo que se pone el boxeador: short, guantes (color y diseño), tatuaje, vendas, zapatos y medias.
/// Para agregar algo basta sumarlo al final de su lista (el número es lo que viaja en línea).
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

/// El dibujo del guante, sobre su color.
enum Adorno { liso, franja, dosTonos, llamas, rayo, estrella, tricolor, tigre, lunares, camuflaje }

const disenosGuante = [
  ('Lisos', Adorno.liso),
  ('Con franja', Adorno.franja),
  ('Dos tonos', Adorno.dosTonos),
  ('Llamas', Adorno.llamas),
  ('Rayo', Adorno.rayo),
  ('Estrella', Adorno.estrella),
  ('Venezuela', Adorno.tricolor),
  ('Tigre', Adorno.tigre),
  ('Lunares', Adorno.lunares),
  ('Camuflaje', Adorno.camuflaje),
];

/// De qué pelea son los guantes. Es solo el aspecto: todos pegan igual.
enum TipoGuante {
  boxeo('De boxeo', true),
  kickboxing('De kickboxing', true),
  cuerda('Muay thai: cuerda', false),
  vendas('Muay thai: vendas', false),

  /// A puño limpio: la mano, sin nada. Solo en la pelea callejera. Va al final: por la red viaja el número.
  ninguno('Sin guantes', false);

  const TipoGuante(this.nombre, this.conDiseno);
  final String nombre;

  /// Si se le ve el diseño (la cuerda y las vendas solo llevan color).
  final bool conDiseno;
}

/// Los protectores de la cabeza (el primero: ninguno). Solo adornan: no quitan daño ni heridas.
const cabezales = ['Sin cabezal', 'Cabezal abierto', 'Cabezal con pómulos', 'Cabezal con mentonera', 'Cabezal tribal'];

/// Las figuras de los tatuajes (la primera: ninguno).
const tatuajes = ['Sin tatuaje', 'Dragón', 'Tigre', 'Águila', 'Serpiente', 'Escorpión', 'Tribal', 'Sol', 'Olas'];

/// Dónde va el tatuaje.
enum Lugar {
  brazoIzq('Brazo izq.'),
  brazoDer('Brazo der.'),
  espalda('Espalda'),
  pecho('Pecho'),
  piernaIzq('Pierna izq.'),
  piernaDer('Pierna der.');

  const Lugar(this.nombre);
  final String nombre;
}

/// Las vendas: cada una se pone o se quita aparte (se suman).
const vendaBrazoI = 1, vendaBrazoD = 2, vendaPiernaI = 4, vendaPiernaD = 8;
const vendas = [(vendaBrazoI, 'Puño izq.'), (vendaBrazoD, 'Puño der.'), (vendaPiernaI, 'Pierna izq.'), (vendaPiernaD, 'Pierna der.')];

const modelosZapato = ['Botas altas', 'Botas con franjas', 'Botas medias', 'Zapatillas'];
const coloresZapato = [
  ColorGuante('Blancos', 0xffeeebe4),
  ColorGuante('Negros', 0xff24262d),
  ColorGuante('Rojos', 0xffc0252a),
  ColorGuante('Azules', 0xff2152bd),
  ColorGuante('Dorados', 0xffd6a426),
  ColorGuante('Verdes', 0xff1c8a48),
  ColorGuante('Morados', 0xff6631ac),
  ColorGuante('Naranjas', 0xffe66a1e),
];

/// El color 0 es «sin medias».
const coloresMedias = [
  ColorGuante('Blancas', 0xfff1efe9),
  ColorGuante('Negras', 0xff22242a),
  ColorGuante('Rojas', 0xffc3272c),
  ColorGuante('Azules', 0xff2456c4),
  ColorGuante('Amarillas', 0xffecc22a),
  ColorGuante('Verdes', 0xff1f9150),
  ColorGuante('Rosadas', 0xffe2559a),
  ColorGuante('Sin medias', 0),
];

enum Dibujo { liso, franjas, nombre, tricolor, llamas, camuflaje, rayos, estrellas, cuadros, degradado, rombos, diagonal, puntas, olas, tigre, lunares, ribete }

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
  Short('Rombos negro y oro', Dibujo.rombos, 0xff18191e, 0xffe3b02c, 0xffe3b02c),
  Short('Diagonal roja', Dibujo.diagonal, 0xfff1efea, 0xffc01f24, 0xff1b1c21),
  Short('Puntas turquesa', Dibujo.puntas, 0xff0f1c2e, 0xff19b6bd, 0xff19b6bd),
  Short('Olas', Dibujo.olas, 0xff1554b0, 0xffeaf3fb, 0xff0c2f6b),
  Short('Tigre', Dibujo.tigre, 0xffe8861c, 0xff18140f, 0xff18140f),
  Short('Lunares', Dibujo.lunares, 0xffc41f6e, 0xfff6f2ea, 0xfff6f2ea),
  Short('Rayos rojos', Dibujo.rayos, 0xff141519, 0xffe2262b, 0xffe2262b),
  Short('Llamas azules', Dibujo.llamas, 0xff0c1020, 0xff2a8cf0, 0xff16409c),
  Short('Estrellas doradas', Dibujo.estrellas, 0xff6a1420, 0xffe8b830, 0xffe8b830),
  Short('Negro liso', Dibujo.liso, 0xff17181c, 0xffd9dce2, 0xffb3191d),
  Short('Franjas doradas', Dibujo.franjas, 0xff16171b, 0xffe3b02c, 0xffe3b02c),
  Short('Blanco y rosado', Dibujo.ribete, 0xfff3f1ef, 0xffe2559a, 0xfff6f4f2),
  Short('Azul marino', Dibujo.ribete, 0xff222c4e, 0xff6f82b8, 0xff1b2442),
];

// --- Ropa de la calle -------------------------------------------------------------------------

/// Cómo es lo que lleva arriba: nada (el torso desnudo, como en el ring), una guardacamisa (los
/// brazos al aire) o una chaqueta (con mangas hasta la muñeca).
enum Corte { nada, guardacamisa, chaqueta }

/// Una camisa de la calle. [manchas]: los colores del camuflaje, encima de [base].
class Camisa {
  const Camisa(this.nombre, this.corte, this.dibujo, this.base, this.detalle, {this.manchas = const []});
  final String nombre;
  final Corte corte;
  final Dibujo dibujo;
  final int base, detalle;
  final List<int> manchas;
}

/// Solo en la calle (ver [Atuendo.deBoxeo]). La primera es no llevar nada.
const camisas = [
  Camisa('Sin camisa', Corte.nada, Dibujo.liso, 0, 0),
  Camisa('Guardacamisa verde oliva', Corte.guardacamisa, Dibujo.liso, 0xff4f5a32, 0xff3c4526),
  Camisa('Guardacamisa camuflaje', Corte.guardacamisa, Dibujo.camuflaje, 0xff5d6540, 0xff3c4526, manchas: [0xff2f3523, 0xff8a8a5c, 0xff4a3f2a]),
  Camisa('Guardacamisa desierto', Corte.guardacamisa, Dibujo.camuflaje, 0xffc8b48a, 0xffa08a60, manchas: [0xff9c8055, 0xff7a6242, 0xffe2d3ad]),
  Camisa('Guardacamisa negra', Corte.guardacamisa, Dibujo.liso, 0xff1c1d22, 0xff34363d),
  Camisa('Guardacamisa blanca', Corte.guardacamisa, Dibujo.liso, 0xffefeeea, 0xffd3d2cc),
  Camisa('Chaqueta de cuero', Corte.chaqueta, Dibujo.liso, 0xff1d1b1b, 0xffb9bcc2),
  Camisa('Chaqueta de jean', Corte.chaqueta, Dibujo.ribete, 0xff3b5784, 0xffd2a24c),
  Camisa('Chaqueta deportiva roja', Corte.chaqueta, Dibujo.franjas, 0xffa81c22, 0xfff1efea),
  Camisa('Chaqueta deportiva negra', Corte.chaqueta, Dibujo.franjas, 0xff17181c, 0xffe3b02c),
  Camisa('Chaqueta camuflaje', Corte.chaqueta, Dibujo.camuflaje, 0xff5d6540, 0xff2c3220, manchas: [0xff2f3523, 0xff8a8a5c, 0xff4a3f2a]),
  Camisa('Chaqueta camuflaje urbano', Corte.chaqueta, Dibujo.camuflaje, 0xff8b8e93, 0xff2a2c30, manchas: [0xff3b3d42, 0xffc9cbcf, 0xff5f6268]),
];

/// Un mono (pantalón largo) de la calle: va de la faja al zapato. [Short.detalle]: las franjas o
/// las costuras; [Short.faja]: la faja. Solo en la calle. El primero es no llevarlo (el short).
class Mono {
  const Mono(this.nombre, this.dibujo, this.base, this.detalle, this.faja, {this.manchas = const []});
  final String nombre;
  final Dibujo dibujo;
  final int base, detalle, faja;
  final List<int> manchas;
}

const monos = [
  Mono('Sin mono: con el short', Dibujo.liso, 0, 0, 0),
  Mono('Mono camuflaje', Dibujo.camuflaje, 0xff5d6540, 0xff3c4526, 0xff23271b, manchas: [0xff2f3523, 0xff8a8a5c, 0xff4a3f2a]),
  Mono('Mono camuflaje urbano', Dibujo.camuflaje, 0xff8b8e93, 0xff4a4c51, 0xff26272a, manchas: [0xff3b3d42, 0xffc9cbcf, 0xff5f6268]),
  Mono('Mono camuflaje desierto', Dibujo.camuflaje, 0xffc8b48a, 0xff9c8055, 0xff6b5a3c, manchas: [0xff9c8055, 0xff7a6242, 0xffe2d3ad]),
  Mono('Mono camuflaje nocturno', Dibujo.camuflaje, 0xff262a33, 0xff40475a, 0xff111317, manchas: [0xff3b4150, 0xff111317, 0xff56607a]),
  Mono('Mono negro de franjas', Dibujo.franjas, 0xff17181c, 0xfff3efe6, 0xff17181c),
  Mono('Mono rojo de franjas', Dibujo.franjas, 0xffa81c22, 0xfff3efe6, 0xff1b1c21),
  Mono('Mono azul de franjas', Dibujo.franjas, 0xff1d3a7a, 0xfff3efe6, 0xff14295a),
  Mono('Mono cargo verde oliva', Dibujo.liso, 0xff4f5a32, 0xff3a4224, 0xff2b3119),
  Mono('Mono cargo gris', Dibujo.liso, 0xff6f7278, 0xff505359, 0xff3a3c40),
  Mono('Mono de jean', Dibujo.ribete, 0xff35507e, 0xffd2a24c, 0xff2a4068),
];

class Atuendo {
  const Atuendo(this.pantalon, this.guante, {this.diseno = 0, this.tatuaje = 0, this.lugar = 0, this.vendas = 0, this.zapato = 0, this.colorZapato = 0, this.medias = 0, this.tipoGuante = 0, this.cabezal = 0, this.colorCabezal = 2, this.camisa = 0, this.mono = 0});

  /// Puestos en [shorts], [guantes], [disenosGuante], [tatuajes], [Lugar], [modelosZapato],
  /// [coloresZapato] y [coloresMedias]. [vendas]: cuáles lleva, sumadas.
  ///
  /// [tipoGuante] y [cabezal]: puestos en [TipoGuante] y [cabezales]. [colorCabezal]: en [guantes].
  final int pantalon, guante, diseno, tatuaje, lugar, vendas, zapato, colorZapato, medias, tipoGuante, cabezal, colorCabezal;

  /// Puestos en [camisas] y [monos]: solo en la calle (0: nada encima; el short).
  final int camisa, mono;

  Short get corto => shorts[pantalon];
  Camisa get prenda => camisas[camisa];

  /// null: lleva el short.
  Mono? get largo => mono == 0 ? null : monos[mono];

  /// La camisa tapa el pecho y la espalda; la chaqueta, también los brazos; el mono, las piernas.
  bool get tapaTorso => prenda.corte != Corte.nada;
  bool get tapaBrazos => prenda.corte == Corte.chaqueta;
  bool get tapaPiernas => mono > 0;
  int get colorGuante => guantes[guante].color;
  TipoGuante get tipo => TipoGuante.values[tipoGuante];
  int get colorDelCabezal => guantes[colorCabezal].color;
  Adorno get adorno => disenosGuante[diseno].$2;
  Lugar get donde => Lugar.values[lugar];
  bool tatuado(Lugar l) => tatuaje > 0 && donde == l;
  bool venda(int cual) => vendas & cual != 0;
  int get colorBota => coloresZapato[colorZapato].color;

  /// null: sin medias.
  int? get colorMedia => coloresMedias[medias].color == 0 ? null : coloresMedias[medias].color;

  Atuendo con({int? pantalon, int? guante, int? diseno, int? tatuaje, int? lugar, int? vendas, int? zapato, int? colorZapato, int? medias, int? tipoGuante, int? cabezal, int? colorCabezal, int? camisa, int? mono}) => Atuendo(
    pantalon ?? this.pantalon,
    guante ?? this.guante,
    diseno: diseno ?? this.diseno,
    tatuaje: tatuaje ?? this.tatuaje,
    lugar: lugar ?? this.lugar,
    vendas: vendas ?? this.vendas,
    zapato: zapato ?? this.zapato,
    colorZapato: colorZapato ?? this.colorZapato,
    medias: medias ?? this.medias,
    tipoGuante: tipoGuante ?? this.tipoGuante,
    cabezal: cabezal ?? this.cabezal,
    colorCabezal: colorCabezal ?? this.colorCabezal,
    camisa: camisa ?? this.camisa,
    mono: mono ?? this.mono,
  );

  /// Lo mismo, pero como se sube uno al ring: con guantes de boxeo, sin cabezal y sin la ropa de la
  /// calle.
  Atuendo get deBoxeo => con(tipoGuante: 0, cabezal: 0, camisa: 0, mono: 0);

  /// Lo mismo, pero para la calle: allí no hay guantes de boxeo (quien los traía, con los de kickboxing).
  Atuendo get deCalle => tipo == TipoGuante.boxeo ? con(tipoGuante: TipoGuante.kickboxing.index) : this;

  /// Para la pelea: de lado, la cámara solo le ve un costado a cada uno. El tatuaje y las vendas del
  /// otro costado se pasan al que se ve ([izquierda]: el izquierdo), para que no queden escondidos.
  Atuendo deLado(bool izquierda) {
    Lugar pasa(Lugar l) => switch (l) {
      Lugar.brazoIzq || Lugar.brazoDer => izquierda ? Lugar.brazoIzq : Lugar.brazoDer,
      Lugar.piernaIzq || Lugar.piernaDer => izquierda ? Lugar.piernaIzq : Lugar.piernaDer,
      _ => l,
    };
    var v = vendas;
    for (final (i, d) in const [(vendaBrazoI, vendaBrazoD), (vendaPiernaI, vendaPiernaD)]) {
      if (v & (i | d) == (izquierda ? d : i)) v ^= i | d;
    }
    return con(lugar: pasa(donde).index, vendas: v);
  }

  List<int> get _todo => [pantalon, guante, diseno, tatuaje, lugar, vendas, zapato, colorZapato, medias, tipoGuante, cabezal, colorCabezal, camisa, mono];

  /// Como viaja en línea.
  String get codigo => _todo.join('.');

  /// Lo que no venga o venga mal se queda como en [si]. Las versiones de antes solo mandaban el
  /// short y los guantes.
  static Atuendo leer(String s, Atuendo si) {
    final l = s.split('.').map(int.tryParse).toList();
    if (l.length != 2 && l.length < 9) return si;
    int v(int i, int tope, int falta) {
      final x = i < l.length ? l[i] ?? -1 : -1;
      return x >= 0 && x < tope ? x : falta;
    }

    return Atuendo(
      v(0, shorts.length, si.pantalon),
      v(1, guantes.length, si.guante),
      diseno: v(2, disenosGuante.length, si.diseno),
      tatuaje: v(3, tatuajes.length, si.tatuaje),
      lugar: v(4, Lugar.values.length, si.lugar),
      vendas: v(5, 16, si.vendas),
      zapato: v(6, modelosZapato.length, si.zapato),
      colorZapato: v(7, coloresZapato.length, si.colorZapato),
      medias: v(8, coloresMedias.length, si.medias),
      tipoGuante: v(9, TipoGuante.values.length, si.tipoGuante),
      cabezal: v(10, cabezales.length, si.cabezal),
      colorCabezal: v(11, guantes.length, si.colorCabezal),
      camisa: v(12, camisas.length, si.camisa),
      mono: v(13, monos.length, si.mono),
    );
  }

  static Atuendo alAzar(Random r) => Atuendo(
    r.nextInt(shorts.length),
    r.nextInt(guantes.length),
    diseno: r.nextBool() ? 0 : r.nextInt(disenosGuante.length),
    tatuaje: r.nextInt(3) == 0 ? 1 + r.nextInt(tatuajes.length - 1) : 0,
    lugar: r.nextInt(Lugar.values.length),
    vendas: r.nextInt(3) == 0 ? const [3, 3, 12, 15, 1, 2][r.nextInt(6)] : 0,
    zapato: r.nextInt(modelosZapato.length),
    colorZapato: r.nextInt(coloresZapato.length),
    medias: r.nextInt(coloresMedias.length),
    tipoGuante: r.nextInt(3) == 0 ? 1 + r.nextInt(TipoGuante.values.length - 1) : 0,
    cabezal: r.nextInt(4) == 0 ? 1 + r.nextInt(cabezales.length - 1) : 0,
    colorCabezal: r.nextInt(guantes.length),
  );

  /// Nunca los mismos guantes: si coinciden, los del invitado cambian a otro color al azar. Con la
  /// misma [semilla] los dos teléfonos llegan al mismo color.
  /// Como [distintos], para la pelea de tres: [ropas] en el orden de los puestos (todos los teléfonos
  /// hacen la misma cuenta). Cada uno conserva sus guantes si nadie antes los lleva.
  static List<Atuendo> variosDistintos(List<Atuendo> ropas, int semilla) {
    final usados = <int>{}, r = <Atuendo>[];
    for (final (i, a) in ropas.indexed) {
      var g = a.guante;
      for (var k = 0; usados.contains(g) && k < guantes.length; k++) {
        g = (a.guante + 1 + (semilla.abs() + i + k) % (guantes.length - 1)) % guantes.length;
      }
      usados.add(g);
      r.add(g == a.guante ? a : a.con(guante: g));
    }
    return r;
  }

  static (Atuendo anfitrion, Atuendo invitado) distintos(Atuendo anfitrion, Atuendo invitado, int semilla) {
    if (anfitrion.guante != invitado.guante) return (anfitrion, invitado);
    final otro = (anfitrion.guante + 1 + semilla.abs() % (guantes.length - 1)) % guantes.length;
    return (anfitrion, invitado.con(guante: otro));
  }

  @override
  bool operator ==(Object other) {
    if (other is! Atuendo) return false;
    final a = _todo, b = other._todo;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_todo);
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
void pintarShort(Canvas c, Short s, String nombre, {String lema = '', bool ajustado = false}) {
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
          for (final (alto, k, n) in [(210.0, faja, 9), (160.0, detalle, 11), (100.0, s.detalle == 0xfff07a14 ? const Color(0xffffd23a) : Color.lerp(detalle, const Color(0xffffffff), .55)!, 13)]) {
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
      case Dibujo.rombos:
        const a = 46.0, h = 62.0;
        for (var f = -1; f < z.height / h + 1; f++) {
          for (var i = -1; i < z.width / a + 1; i++) {
            final o = Offset(z.left + i * a + (f.isOdd ? a / 2 : 0), z.top + f * h / 2 + 10);
            final r = Path()
              ..moveTo(o.dx, o.dy - h / 2)
              ..lineTo(o.dx + a / 2, o.dy)
              ..lineTo(o.dx, o.dy + h / 2)
              ..lineTo(o.dx - a / 2, o.dy)
              ..close();
            if ((i + f) % 3 == 0) c.drawPath(r, p(detalle));
            c.drawPath(
              r,
              p(detalle.withValues(alpha: .55))
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2.5,
            );
          }
        }
        if (pierna) c.drawRect(Rect.fromLTWH(z.left, z.bottom - 16, z.width, 16), p(detalle));
      case Dibujo.diagonal:
        if (pierna) {
          Path banda(double x, double ancho) => Path()
            ..moveTo(afuera + hacia * x, z.top)
            ..lineTo(afuera + hacia * (x + ancho), z.top)
            ..lineTo(afuera + hacia * (x + ancho) - hacia * 230, z.bottom)
            ..lineTo(afuera + hacia * x - hacia * 230, z.bottom)
            ..close();
          c
            ..drawPath(banda(40, 96), p(detalle))
            ..drawPath(banda(150, 18), p(faja))
            ..drawPath(banda(8, 18), p(faja));
        } else {
          c.drawRect(Rect.fromLTWH(z.left, z.bottom - 20, z.width, 20), p(detalle));
        }
      case Dibujo.puntas:
        if (pierna) {
          for (final (alto, k, n) in [(170.0, detalle.withValues(alpha: .45), 7), (110.0, detalle, 7)]) {
            final w = z.width / n, t = Path()..moveTo(z.left, z.bottom);
            for (var i = 0; i < n; i++) {
              t
                ..lineTo(z.left + (i + .5) * w, z.bottom - alto)
                ..lineTo(z.left + (i + 1) * w, z.bottom);
            }
            c.drawPath(t..close(), p(k));
          }
        }
      case Dibujo.olas:
        for (final (y, k) in [(.30, detalle.withValues(alpha: .35)), (.55, detalle.withValues(alpha: .65)), (.80, detalle)]) {
          final o = Path()..moveTo(z.left, z.bottom);
          for (var x = 0.0; x <= z.width; x += 8) {
            o.lineTo(z.left + x, z.top + z.height * y + 20 * sin(x / z.width * 6 * pi + y * 9) + 9 * sin(x / z.width * 14 * pi));
          }
          c.drawPath(
            o
              ..lineTo(z.right, z.bottom)
              ..close(),
            p(k),
          );
        }
      case Dibujo.tigre:
        _rayasTigre(c, z, detalle, azar, pierna ? 40 : 34);
        if (pierna) c.drawRect(Rect.fromLTWH(z.left, z.bottom - 14, z.width, 14), p(faja));
      case Dibujo.ribete:
        // Liso, con el ruedo y la costura de los lados de color.
        if (pierna) {
          c
            ..drawRect(Rect.fromCenter(center: Offset(afuera, z.center.dy), width: 9, height: z.height), p(detalle))
            ..drawRect(Rect.fromLTWH(z.left, z.bottom - 24, z.width, 24), p(detalle));
        } else {
          for (final x in const [.25, .75]) {
            c.drawRect(Rect.fromCenter(center: Offset(z.width * x, z.center.dy), width: 9, height: z.height), p(detalle));
          }
        }
      case Dibujo.lunares:
        for (var f = 0; f < z.height / 46 + 1; f++) {
          for (var i = 0; i < z.width / 54 + 1; i++) {
            c.drawCircle(z.topLeft + Offset(i * 54 + (f.isOdd ? 27 : 0), 22 + f * 46), 12, p(detalle));
          }
        }
    }
    // Pliegues de la tela.
    // Pegado al cuerpo casi no hace.
    for (var i = 0; i < (ajustado ? 0 : 16); i++) {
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
  final ribete = s.dibujo == Dibujo.ribete, rotulo = ribete ? (lema.isEmpty ? nombre : lema).toUpperCase() : (s.dibujo == Dibujo.nombre ? nombre.toUpperCase() : 'VENEZUELA');
  for (final x in const [0.0, 512.0, 1024.0]) {
    _escribe(c, rotulo, Offset(x, 36), 44, ribete ? 330 : 250, ribete ? detalle : letra);
  }
  c.restore();
}

// --- El mono y la camisa ------------------------------------------------------------------------

/// Manchas de camuflaje de los colores [k] en [z]. [e]: el tamaño (1: el de la tela del short).
void camuflaje(Canvas c, Rect z, List<int> k, Random azar, {double e = 1}) {
  final n = (z.width * z.height / (12600 * e * e)).ceil();
  for (final color in k) {
    for (var i = 0; i < n; i++) {
      final o = Offset(z.left + azar.nextDouble() * z.width, z.top + azar.nextDouble() * z.height), m = Path();
      for (var j = 0; j < 4; j++) {
        m.addOval(Rect.fromCenter(center: o + Offset((azar.nextDouble() * 60 - 30) * e, (azar.nextDouble() * 34 - 17) * e), width: (34 + azar.nextDouble() * 46) * e, height: (18 + azar.nextDouble() * 28) * e));
      }
      c.drawPath(m, Paint()..color = Color(color));
    }
  }
}

/// Costura pespunteada, vertical, en [x] (de [y0] a [y1]).
void pespunte(Canvas c, double x, double y0, double y1, Color k, {double e = 1}) {
  for (var y = y0; y < y1; y += 11 * e) {
    c.drawRect(Rect.fromLTWH(x - 1.3 * e, y, 2.6 * e, 6 * e), Paint()..color = k);
  }
}

/// La tela del mono en [z], ya pintada de su color: el camuflaje y, en cada costado de [afueras],
/// las franjas o la costura. [e]: la escala (1 en el dibujo del short; en el de la pierna, la mitad).
void _telaMono(Canvas c, Mono m, Rect z, List<double> afueras, Random azar, {double e = 1}) {
  final detalle = Color(m.detalle);
  if (m.dibujo == Dibujo.camuflaje) camuflaje(c, z, m.manchas, azar, e: e);
  if (m.dibujo == Dibujo.ribete) {
    // El jean: el tejido en diagonal.
    for (var x = z.left - z.height; x < z.right; x += 7 * e) {
      c.drawLine(Offset(x, z.bottom), Offset(x + z.height, z.top), Paint()
        ..color = const Color(0x16ffffff)
        ..strokeWidth = 1.6 * e);
    }
  }
  for (final x in afueras) {
    switch (m.dibujo) {
      case Dibujo.franjas:
        for (final d in const [-17.0, 0.0, 17.0]) {
          c.drawRect(Rect.fromCenter(center: Offset(x + d * e, z.center.dy), width: 10 * e, height: z.height + 2), Paint()..color = detalle);
        }
      case Dibujo.ribete:
        pespunte(c, x - 5 * e, z.top, z.bottom, detalle, e: e);
        pespunte(c, x + 5 * e, z.top, z.bottom, detalle, e: e);
      default:
        c.drawRect(Rect.fromCenter(center: Offset(x, z.center.dy), width: 3 * e, height: z.height + 2), Paint()..color = detalle);
    }
  }
}

/// Pliegues verticales de tela floja en [z].
void _plieguesLargos(Canvas c, Rect z, Random azar, int cuantos, {double e = 1}) {
  for (var i = 0; i < cuantos; i++) {
    final x = z.left + (i + azar.nextDouble()) / cuantos * z.width, oscuro = i.isEven;
    final pliegue = Path()
      ..moveTo(x, z.top - 10)
      ..quadraticBezierTo(x + 14 * e * sin(i * 1.7), z.center.dy, x + 18 * e * sin(i * 2.3), z.bottom + 10);
    for (final ancho in const [24.0, 17.0, 11.0, 5.0]) {
      c.drawPath(
        pliegue,
        Paint()
          ..color = (oscuro ? const Color(0xff000000) : const Color(0xffffffff)).withValues(alpha: oscuro ? .06 : .04)
          ..style = PaintingStyle.stroke
          ..strokeWidth = ancho * e,
      );
    }
  }
}

/// El mono en el dibujo del short: la faja con su cordón, la cadera y el principio de las piernas
/// (lo demás va en el dibujo de cada pierna, ver [pintarPierna]).
void pintarMono(Canvas c, Mono m) {
  final base = Color(m.base), azar = Random(9);
  Paint p(Color k) => Paint()..color = k;
  c
    ..save()
    ..clipRect(const Rect.fromLTWH(0, 0, anchoShort, altoShort))
    ..drawRect(const Rect.fromLTWH(0, 0, anchoShort, altoShort), p(base));
  for (final z in const [zonaCadera, zonaPiernaD, zonaPiernaI]) {
    final pierna = z != zonaCadera, afuera = z == zonaPiernaD ? z.left + z.width * .25 : z.right - z.width * .25;
    c
      ..save()
      ..clipRect(z);
    _telaMono(c, m, z, pierna ? [afuera] : [z.left + z.width * .25, z.left + z.width * .75], azar);
    if (pierna && m.dibujo == Dibujo.liso) {
      // El bolsillo grande del cargo, en el muslo.
      final b = Rect.fromLTWH(afuera - 62, z.top + 110, 124, 150), tapa = Color.lerp(base, const Color(0xff000000), .18)!;
      c
        ..drawRect(b, p(Color.lerp(base, const Color(0xff000000), .08)!))
        ..drawRect(b, Paint()
          ..color = Color(m.detalle)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4)
        ..drawRect(Rect.fromLTWH(b.left - 4, b.top - 6, b.width + 8, 40), p(tapa))
        ..drawCircle(Offset(b.center.dx, b.top + 22), 6, p(Color(m.detalle)));
    }
    _plieguesLargos(c, z, azar, 16);
    c.restore();
  }
  // La faja elástica con su cordón al frente.
  final faja = Color(m.faja), claro = contraste(faja);
  c.drawRect(zonaFaja, p(faja));
  for (final y in const [5.0, 66.0]) {
    c.drawRect(Rect.fromLTWH(0, y, anchoShort, 2.5), p(claro.withValues(alpha: .30)));
  }
  final cordon = Paint()
    ..color = claro.withValues(alpha: .9)
    ..strokeWidth = 6
    ..strokeCap = StrokeCap.round;
  for (final d in const [-1.0, 1.0]) {
    c
      ..drawCircle(Offset(anchoShort / 2 + d * 16, 40), 6, p(const Color(0x66000000)))
      ..drawLine(Offset(anchoShort / 2 + d * 16, 40), Offset(anchoShort / 2 + d * 26, 150), cordon);
  }
  c.restore();
}

/// Rayas de tigre: cuñas que entran de los dos costados de [z], cada [paso] puntos.
void _rayasTigre(Canvas c, Rect z, Color k, Random azar, double paso) {
  for (var i = 0; i * paso < z.height + paso; i++) {
    for (final lado in const [-1.0, 1.0]) {
      final y = z.top + i * paso + (lado > 0 ? paso * .5 : 0) + azar.nextDouble() * paso * .2;
      final x0 = z.center.dx + lado * z.width * (.5 - .16 * azar.nextDouble()), largo = z.width * (.26 + .20 * azar.nextDouble()), g = paso * (.30 + .14 * azar.nextDouble());
      final punta = Offset(x0 - lado * largo, y + paso * (.25 + .3 * azar.nextDouble()));
      c.drawPath(
        Path()
          ..moveTo(x0 + lado * z.width * .2, y - g / 2)
          ..quadraticBezierTo(x0 - lado * largo * .5, y - g * .9, punta.dx, punta.dy)
          ..quadraticBezierTo(x0 - lado * largo * .4, y + g * .9, x0 + lado * z.width * .2, y + g * .8)
          ..close(),
        Paint()..color = k,
      );
    }
  }
}

/// El color que se lee encima de [base]: claro sobre lo oscuro y al revés.
Color contraste(Color base) => base.computeLuminance() > .42 ? const Color(0xff1b1c21) : const Color(0xfff4f1e8);

// --- Guantes --------------------------------------------------------------------------------

/// El dibujo de un guante: a lo ancho da la vuelta (el dorso a un cuarto; la otra mitad es su
/// espejo, así no hay costura) y a lo alto va de la muñequera a la punta.
const ladoGuante = 256.0;
double yGuante(double z) => 3 + (z + .135) / .216 * (ladoGuante - 6);

/// El color de la cuerda: el escogido, un poco gastado.
Color tonoCuerda(Atuendo a) => Color.lerp(Color(a.colorGuante), const Color(0xffe6dcc2), .24)!;

/// La cuerda enrollada: vueltas apretadas, con su trenzado, y unas cuantas cruzadas encima.
void _pintarCuerda(Canvas c, Atuendo a) {
  final base = tonoCuerda(a), oscuro = Color.lerp(base, const Color(0xff000000), .52)!, claro = Color.lerp(base, const Color(0xffffffff), .38)!;
  const l = ladoGuante;
  Paint raya(Color k, double g) => Paint()
    ..color = k
    ..strokeWidth = g;
  c.drawRect(const Rect.fromLTWH(0, 0, l, l), Paint()..color = base);
  void vuelta(Offset p, Offset q, double g) {
    c
      ..drawLine(p + Offset(0, g * .55), q + Offset(0, g * .55), raya(oscuro, g * .34))
      ..drawLine(p - Offset(0, g * .14), q - Offset(0, g * .14), raya(claro.withValues(alpha: .55), g * .30));
    // El torcido de los hilos.
    final n = ((q - p).distance / 6).floor();
    for (var i = 0; i < n; i++) {
      final o = Offset.lerp(p, q, (i + .5) / n)!;
      c.drawLine(o + Offset(-1.6, g * .36), o + Offset(1.6, -g * .36), raya(oscuro.withValues(alpha: .42), 1));
    }
  }

  for (var y = 4.0; y < l + 8; y += 8) {
    vuelta(Offset(0, y), Offset(l, y), 8);
  }
  // Las que cruzan el dorso hacia los nudillos: gruesas, con su borde.
  for (final (x0, y0, x1, y1) in const [(16.0, 92.0, 50.0, 232.0), (112.0, 92.0, 78.0, 232.0), (34.0, 84.0, 98.0, 168.0), (94.0, 84.0, 30.0, 168.0), (20.0, 10.0, 108.0, 60.0)]) {
    final p = Offset(x0, y0), q = Offset(x1, y1);
    c
      ..drawLine(p, q, raya(oscuro, 11))
      ..drawLine(p, q, raya(base, 8))
      ..drawLine(p - const Offset(1.4, 0), q - const Offset(1.4, 0), raya(claro, 2.4));
  }
}

/// La venda de tela: vueltas anchas montadas en diagonal y la cinta que la cierra en la muñeca.
void _pintarTela(Canvas c, Atuendo a) {
  final base = Color(a.colorGuante), claro = Color.lerp(base, const Color(0xffffffff), .16)!, oscuro = Color.lerp(base, const Color(0xff000000), .38)!;
  const l = ladoGuante;
  c.drawRect(const Rect.fromLTWH(0, 0, l, l), Paint()..color = claro);
  for (var i = -3; i < 14; i++) {
    final y = i * 27.0, baja = i.isEven ? 26.0 : -26.0;
    // Cada vuelta da sombra sobre la de abajo; en el borde del dibujo las dos mitades coinciden.
    for (final (g, k) in const [(9.0, .07), (5.0, .12), (1.8, .50)]) {
      c.drawPath(
        Path()
          ..moveTo(0, y)
          ..lineTo(l / 2, y + baja)
          ..lineTo(l, y),
        Paint()
          ..color = oscuro.withValues(alpha: k)
          ..style = PaintingStyle.stroke
          ..strokeWidth = g,
      );
    }
  }
  // El tejido.
  final hilo = Paint()..color = oscuro.withValues(alpha: .09);
  for (var y = 1.0; y < l; y += 4) {
    c.drawRect(Rect.fromLTWH(0, y, l, 1.2), hilo);
  }
  final cinta = Rect.fromLTRB(0, yGuante(-.104), l, yGuante(-.078)), letra = contraste(base);
  c
    ..drawRect(cinta, Paint()..color = Color.lerp(base, letra, .86)!)
    ..drawRect(Rect.fromLTWH(0, cinta.top, l, 1.6), Paint()..color = oscuro)
    ..drawRect(Rect.fromLTWH(0, cinta.bottom - 1.6, l, 1.6), Paint()..color = oscuro);
  _rotuloGuante(c, cinta.center.dy, 20, 92, base);
}

/// El letrero del dorso: con los nudillos arriba se lee derecho.
void _rotuloGuante(Canvas c, double y, double tam, double ancho, Color k) {
  c
    ..save()
    ..translate(ladoGuante / 4, y)
    ..scale(-1, -1);
  _escribe(c, 'TOTAL', Offset.zero, tam, ancho, k);
  c.restore();
}

void pintarGuante(Canvas c, Atuendo a) {
  if (!a.tipo.conDiseno) {
    c
      ..save()
      ..clipRect(const Rect.fromLTWH(0, 0, ladoGuante, ladoGuante));
    a.tipo == TipoGuante.cuerda ? _pintarCuerda(c, a) : _pintarTela(c, a);
    c.restore();
    return;
  }
  final base = Color(a.colorGuante), detalle = contraste(base);
  Paint p(Color k) => Paint()..color = k;
  c
    ..save()
    ..clipRect(const Rect.fromLTWH(0, 0, ladoGuante, ladoGuante))
    ..drawRect(const Rect.fromLTWH(0, 0, ladoGuante, ladoGuante), p(base));
  const w = ladoGuante / 2, cx = w / 2;
  final y0 = yGuante(-.070), nudillos = yGuante(.004), fin = ladoGuante;
  for (final espejo in const [false, true]) {
    c.save();
    if (espejo) {
      c
        ..translate(ladoGuante, 0)
        ..scale(-1, 1);
    }
    c.clipRect(Rect.fromLTRB(0, y0, w, fin));
    final azar = Random(11);
    switch (a.adorno) {
      case Adorno.liso:
        break;
      case Adorno.franja:
        c
          ..drawRect(Rect.fromLTRB(cx - 17, y0, cx + 17, fin), p(detalle))
          ..drawRect(Rect.fromLTRB(cx - 27, y0, cx - 23, fin), p(detalle))
          ..drawRect(Rect.fromLTRB(cx + 23, y0, cx + 27, fin), p(detalle));
      case Adorno.dosTonos:
        c
          ..drawRect(Rect.fromLTRB(0, nudillos, w, fin), p(detalle))
          ..drawRect(Rect.fromLTRB(0, nudillos - 12, w, nudillos - 7), p(detalle));
      case Adorno.llamas:
        final rojizo = a.guante == 0 || a.guante == 8 || a.guante == 3;
        for (final (alto, k, n) in [(150.0, rojizo ? const Color(0xff1b1c21) : const Color(0xffc3201f), 4), (112.0, const Color(0xfff07a14), 5), (70.0, const Color(0xffffd83a), 6)]) {
          final l = Path()..moveTo(0, y0);
          final q = w / n;
          for (var i = 0; i < n; i++) {
            final x = i * q, h = alto * (.62 + .38 * sin(i * 2.4 + n));
            l
              ..cubicTo(x + q * .05, y0 + h * .45, x + q * .70, y0 + h * .55, x + q * .38, y0 + h)
              ..cubicTo(x + q * 1.05, y0 + h * .70, x + q * .75, y0 + h * .30, x + q, y0 + alto * .20);
          }
          c.drawPath(
            l
              ..lineTo(w, y0)
              ..close(),
            p(k),
          );
        }
      case Adorno.rayo:
        final amarillo = a.guante == 3 ? const Color(0xff1b1c21) : const Color(0xffffd92e);
        final r = Path()
          ..moveTo(cx + 6, y0 + 8)
          ..lineTo(cx - 26, y0 + 92)
          ..lineTo(cx - 4, y0 + 84)
          ..lineTo(cx - 18, y0 + 160)
          ..lineTo(cx + 28, y0 + 62)
          ..lineTo(cx + 6, y0 + 70)
          ..lineTo(cx + 30, y0 + 8)
          ..close();
        c
          ..drawPath(
            r,
            p(contraste(amarillo))
              ..style = PaintingStyle.stroke
              ..strokeWidth = 7
              ..strokeJoin = StrokeJoin.round,
          )
          ..drawPath(r, p(amarillo));
      case Adorno.estrella:
        c
          ..drawPath(_estrella(Offset(cx, y0 + 78), 44), p(detalle))
          ..drawPath(_estrella(Offset(cx, y0 + 78), 20), p(base));
      case Adorno.tricolor:
        final t = (fin - y0) / 3;
        c
          // Con el puño en alto, el amarillo queda arriba: va en los nudillos.
          ..drawRect(Rect.fromLTWH(0, y0, w, t), p(const Color(0xffc81f2c)))
          ..drawRect(Rect.fromLTWH(0, y0 + t, w, t), p(const Color(0xff1d3f9b)))
          ..drawRect(Rect.fromLTWH(0, y0 + t * 2, w, t), p(const Color(0xfff2c314)));
        for (var i = 0; i < 8; i++) {
          final g = (i + .5) / 8 * pi;
          c.drawPath(_estrella(Offset(cx + cos(g) * 40, y0 + t * 1.08 + sin(g) * 34), 6.5, g + pi / 2), p(const Color(0xffffffff)));
        }
      case Adorno.tigre:
        _rayasTigre(c, Rect.fromLTRB(0, y0, w, fin), detalle, azar, 30);
      case Adorno.lunares:
        for (var f = 0; f < 8; f++) {
          for (var i = 0; i < 5; i++) {
            c.drawCircle(Offset(i * 32 + (f.isOdd ? 16 : 0), y0 + 14 + f * 26), 8, p(detalle));
          }
        }
      case Adorno.camuflaje:
        for (final k in [Color.lerp(base, const Color(0xff000000), .45)!, Color.lerp(base, const Color(0xffffffff), .30)!, Color.lerp(base, const Color(0xff2a3320), .70)!]) {
          for (var i = 0; i < 9; i++) {
            final o = Offset(azar.nextDouble() * w, y0 + azar.nextDouble() * (fin - y0)), m = Path();
            for (var j = 0; j < 3; j++) {
              m.addOval(Rect.fromCenter(center: o + Offset(azar.nextDouble() * 30 - 15, azar.nextDouble() * 20 - 10), width: 18 + azar.nextDouble() * 26, height: 12 + azar.nextDouble() * 16));
            }
            c.drawPath(m, p(k));
          }
        }
    }
    c.restore();
  }
  if (a.tipo == TipoGuante.kickboxing) {
    // Muñequera negra con su tira de color, malla en la palma y el letrero en el dorso.
    const negro = Color(0xff1a1b20);
    final fondo = base.computeLuminance() < .03 ? const Color(0xff3a3c44) : negro, tira = Rect.fromLTRB(0, yGuante(-.118), ladoGuante, yGuante(-.084));
    c.drawRect(Rect.fromLTRB(w + 14, y0, ladoGuante - 14, fin), p(fondo));
    for (var y = y0 + 4; y < fin; y += 8) {
      for (var x = w + 18; x < ladoGuante - 16; x += 8) {
        c.drawCircle(Offset(x + (((y - y0) ~/ 8).isOdd ? 4 : 0), y), 1.7, p(const Color(0x66a8acb8)));
      }
    }
    c
      ..drawRect(Rect.fromLTRB(0, 0, ladoGuante, y0), p(fondo))
      ..drawRect(tira, p(base));
    _rotuloGuante(c, tira.center.dy, 22, 84, detalle);
    if (a.adorno == Adorno.liso) _rotuloGuante(c, yGuante(-.012), 34, 100, detalle);
    c.restore();
    return;
  }
  // La muñequera, blanca con su cinta.
  c
    ..drawRect(Rect.fromLTRB(0, 0, ladoGuante, y0), p(const Color(0xfff2f0e8)))
    ..drawRect(Rect.fromLTRB(0, yGuante(-.116), ladoGuante, yGuante(-.086)), p(a.adorno == Adorno.tricolor ? const Color(0xff1d3f9b) : base))
    ..restore();
}

// --- Cabezales ------------------------------------------------------------------------------

/// El dibujo del cabezal: arriba la banda de la frente (64 de alto) y abajo el costado (de adelante
/// hacia atrás y de la sien a la quijada), igual para los dos lados.
const anchoCabezal = 128.0, altoCabezal = 256.0;

/// El segundo color del cabezal tribal.
Color fuegoCabezal(Atuendo a) => a.colorCabezal == 0 ? const Color(0xff17181c) : const Color(0xffd0232a);

void pintarCabezal(Canvas c, Atuendo a) {
  final base = Color(a.colorDelCabezal), detalle = contraste(base), oscuro = Color.lerp(base, const Color(0xff000000), .45)!;
  final tribal = a.cabezal == 4, fuego = fuegoCabezal(a);
  Paint costura() => Paint()
    ..color = oscuro
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;
  c
    ..save()
    ..clipRect(const Rect.fromLTWH(0, 0, anchoCabezal, altoCabezal))
    ..drawRect(const Rect.fromLTWH(0, 0, anchoCabezal, altoCabezal), Paint()..color = base);
  if (tribal) {
    for (final (x0, y0, x1, y1, g) in const [(4.0, 58.0, 44.0, 8.0, .30), (2.0, 34.0, 34.0, 6.0, -.26), (124.0, 58.0, 84.0, 8.0, -.30), (126.0, 34.0, 94.0, 6.0, .26)]) {
      c.drawPath(_hoja(Offset(x0, y0), Offset(x1, y1), g), Paint()..color = fuego);
    }
    for (final (x0, y0, x1, y1, g) in const [(118.0, 72.0, 20.0, 104.0, .30), (122.0, 100.0, 12.0, 134.0, -.28), (116.0, 182.0, 22.0, 128.0, .30), (96.0, 188.0, 40.0, 146.0, -.30), (70.0, 70.0, 30.0, 92.0, .34)]) {
      c.drawPath(_hoja(Offset(x0, y0), Offset(x1, y1), g), Paint()..color = fuego);
    }
  }
  // La banda es casi el doble de ancha de lo que cabe en el dibujo: las letras van apretadas.
  c
    ..save()
    ..translate(anchoCabezal / 2, 32)
    ..scale(.56, 1);
  _escribe(c, 'TOTAL', Offset.zero, 34, 130, detalle);
  c
    ..restore()
    ..drawRect(const Rect.fromLTWH(9, 11, 110, 42), costura());
  // El hueco de la oreja, con su aro.
  final oreja = Rect.fromCenter(center: const Offset(76, 116), width: 34, height: 40);
  c
    ..drawOval(oreja.inflate(6), Paint()..color = oscuro)
    ..drawOval(oreja.inflate(3.5), Paint()..color = tribal ? fuego : Color.lerp(base, const Color(0xffffffff), .14)!)
    ..drawOval(oreja, Paint()..color = const Color(0xff0b0b0e))
    ..drawRect(const Rect.fromLTWH(10, 72, 108, 110), costura())
    ..restore();
}

// --- Vendas ---------------------------------------------------------------------------------

/// Una venda enrollada que llena [z]: las vueltas se montan una sobre otra.
void pintarVenda(Canvas c, Rect z, {double paso = 17}) {
  c
    ..save()
    ..clipRect(z)
    ..drawRect(z, Paint()..color = const Color(0xffebe6d9));
  final raya = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.butt;
  for (var y = z.top - z.width * .16; y < z.bottom + paso; y += paso) {
    final a = Offset(z.left, y + z.width * .16), b = Offset(z.right, y);
    c
      ..drawLine(a, b, raya..color = const Color(0x55766a52)..strokeWidth = 2.2)
      ..drawLine(a + const Offset(0, 2.6), b + const Offset(0, 2.6), raya..color = const Color(0x40ffffff)..strokeWidth = 2);
  }
  c
    ..drawRect(Rect.fromLTWH(z.left, z.top, z.width, 2.5), Paint()..color = const Color(0x66766a52))
    ..drawRect(Rect.fromLTWH(z.left, z.bottom - 2.5, z.width, 2.5), Paint()..color = const Color(0x66766a52))
    ..restore();
}

// --- Piernas, medias y zapatos ---------------------------------------------------------------

/// El dibujo de una pierna, del ruedo del short al tobillo: a lo ancho da la vuelta (al frente a un
/// cuarto, el costado de afuera al medio y atrás a tres cuartos) y a lo alto va con el avance de la
/// pierna (1: la rodilla; 2: el tobillo).
const anchoPierna = 256.0, altoPierna = 512.0;
double yPierna(double t) => 3 + (t - .30) / 1.72 * (altoPierna - 6);

/// Dónde empieza la caña de cada modelo de zapato y hasta dónde sube su media.
const _cana = [1.545, 1.545, 1.76, 1.92], _media = [1.40, 1.40, 1.50, 1.62];

/// La tinta de los tatuajes.
const tinta = Color(0xff16222b);

/// El vello de una pierna, pelo por pelo: más junto en la canilla y la pantorrilla, ralo en el muslo y por
/// dentro, y casi nada en la rodilla.
void _velloPierna(Canvas c, double cuanto, int semilla) {
  final azar = Random(67 + semilla), cuantos = (9600 * cuanto).round();
  // Una sombra muy suave debajo, y los pelos por tandas de más claro a más oscuro.
  final tandas = [for (var i = 0; i < 6; i++) Path()], sombra = Path();
  for (var i = 0, n = 0; i < 60000 && n < cuantos; i++) {
    final u = azar.nextDouble(), t = .42 + azar.nextDouble() * 1.50;
    final alto = t < 1 ? .52 : min(1.0, .52 + (t - 1) * 3);
    final rodilla = 1 - .85 * exp(-pow((t - 1.0) / .09, 2) - pow((u - .25) / .13, 2));
    final adentro = .30 + .70 * min(1.0, min(u, 1 - u) / .16);
    if (azar.nextDouble() > alto * rodilla * adentro) continue;
    n++;
    // Caen hacia abajo y un poco hacia atrás, cada uno a su manera.
    final giro = pi / 2 + (u < .25 ? .35 : -.35) + (azar.nextDouble() - .5) * .8, fino = t < 1 ? .72 : 1.0, largo = (5 + azar.nextDouble() * 5) * fino;
    final o = Offset(u * anchoPierna, yPierna(t)), d = Offset(cos(giro), sin(giro)) * largo, curva = Offset(-d.dy, d.dx) * (azar.nextDouble() - .5) * .6;
    // En el muslo, más claros.
    tandas[t < 1 ? azar.nextInt(3) : 3 + azar.nextInt(3)]
      ..moveTo(o.dx, o.dy)
      ..quadraticBezierTo(o.dx + d.dx * .5 + curva.dx, o.dy + d.dy * .5 + curva.dy, o.dx + d.dx, o.dy + d.dy);
    if (t > 1.05 && n.isEven) sombra.addOval(Rect.fromCenter(center: o + d * .5, width: 7, height: 12));
  }
  c.drawPath(
    sombra,
    Paint()
      ..color = const Color(0x142a1a14)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
  );
  for (final (i, k) in tandas.indexed) {
    c.drawPath(
      k,
      Paint()
        ..color = const Color(0xff241712).withValues(alpha: const [.10, .14, .18, .20, .27, .34][i])
        ..style = PaintingStyle.stroke
        ..strokeWidth = .55 + .05 * i
        ..strokeCap = StrokeCap.round,
    );
  }
}

/// [piel]: el color de la pierna. [lleva]: la figura del tatuaje, si va en esta pierna (0: no). [vello]:
/// cuánto tiene (0..1); con [semilla], que no salgan iguales las dos.
void pintarPierna(Canvas c, Atuendo a, Color piel, {required bool venda, int lleva = 0, double vello = 0, int semilla = 0}) {
  const w = anchoPierna, todo = Rect.fromLTWH(0, 0, anchoPierna, altoPierna);
  Paint p(Color k) => Paint()..color = k;
  c
    ..save()
    ..clipRect(todo)
    ..drawRect(todo, p(piel));
  // La rodilla y la canilla, apenas marcadas.
  final rodilla = Offset(w * .25, yPierna(1.0));
  c
    ..drawOval(Rect.fromCenter(center: rodilla, width: 92, height: 70), Paint()..shader = Gradient.radial(rodilla, 46, const [Color(0x22803c28), Color(0x00803c28)]))
    ..drawRect(Rect.fromLTRB(w * .25 - 26, yPierna(1.12), w * .25 + 26, yPierna(1.6)), Paint()..shader = Gradient.linear(Offset(w * .25 - 26, 0), Offset(w * .25 + 26, 0), const [Color(0x00ffffff), Color(0x16ffffff), Color(0x00ffffff)], const [0, .5, 1]));
  // Con el mono no se ven ni el tatuaje, ni la venda, ni las medias.
  final mono = a.largo;
  if (vello > 0 && mono == null) _velloPierna(c, vello, semilla);
  if (lleva > 0 && mono == null) {
    c
      ..save()
      ..translate(w * .54, yPierna(1.30))
      ..scale(44, 50);
    pintarTatuaje(c, lleva);
    c.restore();
  }
  if (venda && mono == null) pintarVenda(c, Rect.fromLTRB(0, yPierna(.80), w, yPierna(1.20)), paso: 15);

  final cana = yPierna(_cana[a.zapato]), bota = Color(a.colorBota), adorno = contraste(bota), media = mono == null ? a.colorMedia : null;
  if (media != null) {
    final k = Color(media), y = yPierna(_media[a.zapato]), raya = contraste(k).withValues(alpha: .80);
    c.drawRect(Rect.fromLTRB(0, y, w, cana), p(k));
    // El tejido y dos rayas arriba.
    for (var x = 4.0; x < w; x += 8) {
      c.drawRect(Rect.fromLTRB(x, y, x + 1.6, cana), p(const Color(0x1a000000)));
    }
    c
      ..drawRect(Rect.fromLTRB(0, y + 6, w, y + 10), p(raya))
      ..drawRect(Rect.fromLTRB(0, y + 14, w, y + 18), p(raya))
      ..drawRect(Rect.fromLTRB(0, y, w, y + 2), p(const Color(0x33000000)));
  }
  c
    ..drawRect(Rect.fromLTRB(0, cana, w, altoPierna), p(bota))
    ..drawRect(Rect.fromLTRB(0, cana, w, cana + 7), p(Color.lerp(bota, adorno, .55)!));
  if (a.zapato == 1) {
    // Tres franjas en el costado de afuera.
    for (var i = 0; i < 3; i++) {
      final x = w * .5 - 34 + i * 26;
      c.drawPath(
        Path()
          ..moveTo(x + 22, cana + 16)
          ..lineTo(x + 36, cana + 16)
          ..lineTo(x + 8, altoPierna)
          ..lineTo(x - 6, altoPierna)
          ..close(),
        p(adorno),
      );
    }
  }
  // La lengüeta y los cordones, al frente.
  final x = w * .25, cordon = Paint()
    ..color = adorno
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round;
  c.drawRect(Rect.fromLTRB(x - 13, cana + 7, x + 13, altoPierna), p(Color.lerp(bota, const Color(0xff000000), .16)!));
  for (var y = cana + 16; y < altoPierna - 4; y += 15) {
    c
      ..drawLine(Offset(x - 15, y), Offset(x + 15, y + 9), cordon)
      ..drawLine(Offset(x + 15, y), Offset(x - 15, y + 9), cordon);
  }
  if (mono != null) {
    // El mono baja hasta el zapato y le monta un poco encima, con el ruedo arrugado.
    final z = Rect.fromLTRB(0, 0, w, cana + 9), azar = Random(21);
    c
      ..save()
      ..clipRect(z)
      ..drawRect(z, p(Color(mono.base)));
    _telaMono(c, mono, z, [w * .5], azar, e: .5);
    _plieguesLargos(c, z, azar, 9, e: .5);
    for (var i = 0; i < 5; i++) {
      // Lo que se arruga sobre el zapato.
      final y = cana - 34 + i * 8.0;
      c.drawLine(Offset(0, y), Offset(w, y + 4 * sin(i * 2.1)), Paint()
        ..color = const Color(0x1c000000)
        ..strokeWidth = 3);
    }
    c
      ..drawRect(Rect.fromLTRB(0, cana + 3, w, cana + 9), p(Color.lerp(Color(mono.base), const Color(0xff000000), .30)!))
      ..restore();
  }
  c.restore();
}

// --- Tatuajes ---------------------------------------------------------------------------------

/// Una cinta que sigue [eje], con el ancho que diga [ancho] (0: donde empieza; 1: donde acaba).
Path _cinta(List<Offset> eje, double Function(double s) ancho) {
  final uno = <Offset>[], otro = <Offset>[];
  for (var i = 0; i < eje.length; i++) {
    final d = eje[min(i + 1, eje.length - 1)] - eje[max(i - 1, 0)], l = max(d.distance, 1e-6), n = Offset(-d.dy / l, d.dx / l) * (ancho(i / (eje.length - 1)) / 2);
    uno.add(eje[i] + n);
    otro.add(eje[i] - n);
  }
  return Path()..addPolygon([...uno, ...otro.reversed], true);
}

/// Una hoja curva y afilada de [a] a [b] (el tribal está hecho de estas).
Path _hoja(Offset a, Offset b, double panza) {
  final d = b - a, n = Offset(-d.dy, d.dx), m = a + d * .5;
  final c1 = m + n * panza, c2 = m + n * panza * .38;
  return Path()
    ..moveTo(a.dx, a.dy)
    ..quadraticBezierTo(c1.dx, c1.dy, b.dx, b.dy)
    ..quadraticBezierTo(c2.dx, c2.dy, a.dx, a.dy)
    ..close();
}

/// La figura [cual] de [tatuajes], en un cuadro de -1 a 1 (el que llama la pone y la escala).
void pintarTatuaje(Canvas c, int cual, {Color color = tinta, double fuerza = .88}) {
  if (cual <= 0) return;
  final p = Paint()..color = color, borra = Paint()..blendMode = BlendMode.clear;
  Paint linea(double ancho, [Paint? de]) => Paint()
    ..color = color
    ..blendMode = de?.blendMode ?? BlendMode.srcOver
    ..style = PaintingStyle.stroke
    ..strokeWidth = ancho
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  // En su propia capa: lo que se borra deja ver la piel, no un hueco.
  c.saveLayer(const Rect.fromLTRB(-1.4, -1.4, 1.4, 1.4), Paint()..color = Color.fromRGBO(0, 0, 0, fuerza));
  void espejo(void Function() f) {
    f();
    c
      ..save()
      ..scale(-1, 1);
    f();
    c.restore();
  }

  switch (cual) {
    case 1: // Dragón: el cuerpo en S, con crestas, cuernos y garras.
      final eje = [for (var i = 0; i <= 48; i++) Offset(.50 * sin(i / 48 * 6.2 + 1.0) * (1 - .18 * i / 48) - .06, -.44 + 1.36 * i / 48)];
      double grueso(double s) => .030 + .30 * pow(1 - s, .85);
      Offset normal(int i) {
        final d = eje[min(i + 1, 48)] - eje[max(i - 1, 0)];
        return Offset(-d.dy, d.dx) / d.distance;
      }

      c.drawPath(_cinta(eje, grueso), p);
      // Crestas en el lomo.
      for (var i = 2; i < 47; i += 3) {
        final n = normal(i), d = Offset(n.dy, -n.dx), g = grueso(i / 48) / 2, o = eje[i] + n * (g - .01), alto = .05 + g * .75;
        c.drawPath(Path()..addPolygon([o - d * .07, o + n * alto - d * .02, o + d * .07], true), p);
      }
      // La panza, en claro.
      c.drawPath(_cinta([for (var i = 3; i <= 42; i++) eje[i] - normal(i) * (grueso(i / 48) * .22)], (s) => .022), borra);
      // Garras.
      for (final (i, lado) in const [(12, -1.0), (27, 1.0)]) {
        final o = eje[i] - normal(i) * (grueso(i / 48) * .3);
        for (final k in const [-1.0, 0.0, 1.0]) {
          c.drawPath(_hoja(o, o + Offset(lado * (.30 + .04 * k), .20 + k * .11), .22 * lado), p);
        }
      }
      // La cabeza: el hocico abierto, el ojo, los cuernos y el bigote.
      c
        ..save()
        ..translate(eje.first.dx, eje.first.dy + .03)
        ..rotate(-2.20)
        ..scale(1.55);
      c
        ..drawPath(
          Path()..addPolygon(const [Offset(-.08, .13), Offset(.14, .16), Offset(.30, .11), Offset(.46, .10), Offset(.55, .04), Offset(.44, -.005), Offset(.20, -.01), Offset(.40, -.07), Offset(.38, -.13), Offset(.12, -.15), Offset(-.08, -.13)], true),
          p,
        )
        ..drawCircle(const Offset(.21, .085), .032, borra)
        ..drawPath(_hoja(const Offset(.00, .13), const Offset(-.36, .30), -.22), p)
        ..drawPath(_hoja(const Offset(.10, .15), const Offset(-.20, .42), -.20), p)
        ..drawPath(
          Path()
            ..moveTo(.50, .07)
            ..quadraticBezierTo(.74, .20, .62, .40),
          linea(.028),
        )
        ..drawPath(_hoja(const Offset(.50, .0), const Offset(.84, -.12), .30), p)
        ..restore();
    case 2: // Tigre: la cara de frente.
      espejo(() {
        c
          // Orejas y contorno.
          ..drawPath(
            Path()
              ..moveTo(.30, -.58)
              ..quadraticBezierTo(.52, -.98, .70, -.62)
              ..quadraticBezierTo(.66, -.40, .52, -.44)
              ..close(),
            p,
          )
          ..drawPath(
            Path()
              ..moveTo(0, -.66)
              ..cubicTo(.40, -.68, .72, -.46, .76, -.10)
              ..cubicTo(.80, .20, .58, .44, .40, .58)
              ..cubicTo(.26, .70, .12, .80, 0, .82),
            linea(.055),
          )
          // Ojo, y la raya que lo sigue.
          ..drawPath(
            Path()
              ..moveTo(.14, -.10)
              ..quadraticBezierTo(.30, -.26, .50, -.20)
              ..quadraticBezierTo(.34, -.04, .14, -.10)
              ..close(),
            p,
          )
          ..drawCircle(const Offset(.31, -.145), .035, borra)
          ..drawPath(_hoja(const Offset(.50, -.22), const Offset(.70, -.34), .25), p)
          // Rayas de la frente y del cachete.
          ..drawPath(_hoja(const Offset(.10, -.62), const Offset(.14, -.30), .16), p)
          ..drawPath(_hoja(const Offset(.30, -.60), const Offset(.26, -.36), -.20), p)
          ..drawPath(_hoja(const Offset(.78, -.02), const Offset(.46, .04), .22), p)
          ..drawPath(_hoja(const Offset(.74, .20), const Offset(.44, .20), .22), p)
          ..drawPath(_hoja(const Offset(.62, .40), const Offset(.38, .34), .22), p)
          // El hocico, la boca y el colmillo.
          ..drawPath(
            Path()
              ..moveTo(0, .16)
              ..lineTo(.13, .16)
              ..quadraticBezierTo(.10, .30, 0, .34)
              ..close(),
            p,
          )
          ..drawPath(
            Path()
              ..moveTo(0, .34)
              ..lineTo(0, .44)
              ..quadraticBezierTo(.14, .56, .30, .44),
            linea(.035),
          )
          ..drawPath(
            Path()
              ..moveTo(.10, .50)
              ..lineTo(.15, .68)
              ..lineTo(.21, .49)
              ..close(),
            p,
          )
          ..drawPath(
            Path()
              ..moveTo(.06, -.02)
              ..quadraticBezierTo(.02, .08, .0, .16),
            linea(.03),
          );
        for (final (x, y) in const [(.20, .30), (.30, .26), (.26, .36)]) {
          c.drawCircle(Offset(x, y), .018, p);
        }
      });
      c.drawPath(_hoja(const Offset(0, -.66), const Offset(0, -.34), .10), p);
      c.drawPath(_hoja(const Offset(0, -.66), const Offset(0, -.34), -.10), p);
    case 3: // Águila con las alas abiertas.
      espejo(() {
        c.drawPath(
          Path()..addPolygon(const [
            Offset(.04, -.20), Offset(.30, -.50), Offset(.60, -.70), Offset(1.0, -.62), Offset(.93, -.40), Offset(.80, -.44), Offset(.78, -.20), Offset(.66, -.26), //
            Offset(.62, -.02), Offset(.50, -.10), Offset(.44, .14), Offset(.32, .04), Offset(.24, .26), Offset(.12, .14), Offset(.04, .30),
          ], true),
          p,
        );
        for (final (a, b) in const [(Offset(.34, -.44), Offset(.86, -.42)), (Offset(.30, -.36), Offset(.72, -.24)), (Offset(.24, -.28), Offset(.56, -.06)), (Offset(.18, -.20), Offset(.38, .10))]) {
          c.drawLine(a, b, linea(.022, borra));
        }
        // Cola y garras.
        c
          ..drawPath(Path()..addPolygon(const [Offset(0, .26), Offset(.12, .34), Offset(.26, .84), Offset(.13, .76), Offset(.09, .90), Offset(0, .80)], true), p)
          ..drawLine(const Offset(.08, .40), const Offset(.14, .74), linea(.02, borra))
          ..drawPath(_hoja(const Offset(.10, .30), const Offset(.30, .50), -.35), p);
      });
      c
        ..drawOval(Rect.fromCenter(center: const Offset(0, .05), width: .26, height: .56), p)
        // La cabeza, de perfil.
        ..drawCircle(const Offset(0, -.34), .13, p)
        ..drawPath(Path()..addPolygon(const [Offset(.08, -.42), Offset(.30, -.34), Offset(.24, -.24), Offset(.20, -.30), Offset(.08, -.26)], true), p)
        ..drawCircle(const Offset(.04, -.37), .028, borra);
    case 4: // Serpiente enroscada.
      final eje = [
        for (var i = 0; i <= 72; i++)
          () {
            final s = i / 72, g = 5.3 * pi * s + 1.2, r = .10 + .66 * s;
            return Offset(r * cos(g), r * sin(g) * .92 + .04);
          }(),
      ];
      c.drawPath(_cinta(eje, (s) => .03 + .15 * sin(pi * min(1.0, s * 1.08)) * (.55 + .45 * s)), p);
      for (var i = 16; i < 68; i += 5) {
        final o = eje[i], g = .028 + .022 * i / 72;
        c.drawPath(Path()..addPolygon([o + Offset(0, -g), o + Offset(g, 0), o + Offset(0, g), o + Offset(-g, 0)], true), borra);
      }
      final d = eje.last - eje[70], g = atan2(d.dy, d.dx);
      c
        ..save()
        ..translate(eje.last.dx, eje.last.dy)
        ..rotate(g)
        ..drawPath(Path()..addPolygon(const [Offset(-.06, -.07), Offset(.08, -.12), Offset(.24, -.05), Offset(.30, 0), Offset(.24, .05), Offset(.08, .12), Offset(-.06, .07)], true), p)
        ..drawCircle(const Offset(.12, -.05), .022, borra)
        ..drawCircle(const Offset(.12, .05), .022, borra)
        ..drawLine(const Offset(.30, 0), const Offset(.40, 0), linea(.022))
        ..drawLine(const Offset(.40, 0), const Offset(.48, -.06), linea(.018))
        ..drawLine(const Offset(.40, 0), const Offset(.48, .06), linea(.018))
        ..restore();
    case 5: // Escorpión.
      for (final (i, (y, w, h)) in const [(-.30, .30, .22), (-.14, .36, .22), (.02, .34, .20), (.17, .30, .19), (.31, .25, .18), (.44, .20, .17)].indexed) {
        c.drawOval(Rect.fromCenter(center: Offset(0, y), width: w, height: h), p);
        if (i > 0) c.drawLine(Offset(-w * .36, y - h * .46), Offset(w * .36, y - h * .46), linea(.014, borra));
      }
      espejo(() {
        // El brazo con su tenaza, y cuatro patas.
        c
          ..drawPath(
            Path()
              ..moveTo(.10, -.30)
              ..quadraticBezierTo(.50, -.30, .50, -.56),
            linea(.07),
          )
          ..drawPath(_hoja(const Offset(.50, -.52), const Offset(.34, -.96), -.42), p)
          ..drawPath(_hoja(const Offset(.50, -.52), const Offset(.62, -.92), .30), p);
        for (var i = 0; i < 4; i++) {
          final y = -.12 + i * .14;
          c.drawPath(
            Path()
              ..moveTo(.12, y)
              ..lineTo(.42 + i * .02, y - .06 + i * .05)
              ..lineTo(.62 - i * .03, y + .16 + i * .06),
            linea(.036),
          );
        }
      });
      // La cola da la vuelta y termina en el aguijón.
      const cola = [Offset(.0, .58), Offset(.10, .72), Offset(.28, .80), Offset(.48, .74), Offset(.60, .56), Offset(.58, .36)];
      for (final (i, o) in cola.indexed) {
        c.drawCircle(o, .085 - i * .007, p);
      }
      c.drawPath(_hoja(const Offset(.60, .34), const Offset(.36, .10), -.40), p);
    case 6: // Tribal: hojas curvas en espejo.
      espejo(() {
        c
          ..drawPath(_hoja(const Offset(0, .92), const Offset(0, -.95), .07), p)
          ..drawPath(_hoja(const Offset(.07, .28), const Offset(.90, -.56), .36), p)
          ..drawPath(_hoja(const Offset(.09, -.06), const Offset(.50, -.92), .30), p)
          ..drawPath(_hoja(const Offset(.10, .48), const Offset(.82, .12), .30), p)
          ..drawPath(_hoja(const Offset(.07, .66), const Offset(.58, .86), -.30), p)
          ..drawPath(_hoja(const Offset(.62, -.20), const Offset(.98, .08), -.40), p);
      });
      c.drawCircle(const Offset(0, .10), .05, borra);
    case 7: // Sol.
      for (var i = 0; i < 16; i++) {
        final a = i * pi / 8, largo = i.isEven ? .96 : .70, g = i.isEven ? .13 : .10;
        c.drawPath(
          Path()
            ..moveTo(cos(a - g) * .44, sin(a - g) * .44)
            ..lineTo(cos(a) * largo, sin(a) * largo)
            ..lineTo(cos(a + g) * .44, sin(a + g) * .44)
            ..close(),
          p,
        );
      }
      c
        ..drawCircle(Offset.zero, .37, p)
        ..drawCircle(Offset.zero, .27, linea(.035, borra))
        ..drawPath(
          Path()..addPolygon([for (var i = 0; i <= 40; i++) Offset(cos(i * .32) * (.02 + i * .0046), sin(i * .32) * (.02 + i * .0046))], false),
          linea(.035, borra),
        );
    default: // Olas: tres crestas que se enroscan.
      for (var k = 0; k < 3; k++) {
        final y0 = -.50 + k * .52, x0 = .30 - k * .10;
        final eje = [
          for (var i = 0; i <= 20; i++) Offset(-.98 + (x0 + .98 - .30) * i / 20, y0 + .34 - .40 * pow(i / 20, 2.2)),
          for (var i = 1; i <= 34; i++)
            () {
              final g = -pi * .5 + i / 34 * 2.4 * pi, r = .30 * (1 - .78 * i / 34);
              return Offset(x0 - .30 + .30 + r * cos(g) - .0, y0 + .24 + r * sin(g) - .0);
            }(),
        ];
        c.drawPath(_cinta(eje, (s) => .16 * (1 - .82 * s) + .01), p);
        for (final (dx, dy, r) in const [(.36, -.26, .035), (.48, -.14, .028), (.56, .0, .022)]) {
          c.drawCircle(Offset(x0 + dx, y0 + dy), r, p);
        }
      }
  }
  c.restore();
}

// --- Heridas ------------------------------------------------------------------------------------

/// Las dos heridas de la cara, una al lado de la otra (la de la frente y la del ojo), en 192 x 256:
/// arriba el corte y de ahí un hilo de sangre con su gota. Poca: es un juego entre amigos.
void pintarSangre(Canvas c) {
  const roja = Color(0xeaa01212), oscura = Color(0xf45a080a), brillo = Color(0x66ff8a7a);
  for (final (k, hilos) in const [
    [(48.0, 228.0, 13.0), (62.0, 150.0, 8.5), (35.0, 104.0, 7.0), (71.0, 66.0, 5.0)],
    [(50.0, 234.0, 13.5), (36.0, 160.0, 8.5), (63.0, 112.0, 7.0), (27.0, 64.0, 4.5)],
  ].indexed) {
    c
      ..save()
      ..translate(k * 96, 0);
    for (final (x, largo, g) in hilos) {
      final eje = [for (var i = 0; i <= 24; i++) Offset(x + 3.5 * sin(i * .42 + x), 24 + (largo - 24) * i / 24)];
      c
        ..drawPath(_cinta(eje, (s) => g * (1 - .45 * s)), Paint()..color = roja)
        ..drawCircle(eje.last, g * .62, Paint()..color = roja)
        ..drawLine(eje[6] + Offset(-g * .18, 0), eje[14] + Offset(-g * .15, 0), Paint()
          ..color = brillo
          ..strokeWidth = 1.4);
    }
    // La piel rojiza alrededor y el corte.
    final o = const Offset(49, 24);
    c
      ..drawOval(Rect.fromCenter(center: o, width: 76, height: 34), Paint()..shader = Gradient.radial(o, 38, const [Color(0x88a02018), Color(0x00a02018)]))
      ..drawPath(_hoja(Offset(22, k == 0 ? 18 : 28), Offset(76, k == 0 ? 27 : 20), .16), Paint()..color = roja)
      ..drawPath(_hoja(Offset(25, k == 0 ? 19 : 28), Offset(73, k == 0 ? 27 : 21), .08), Paint()..color = oscura)
      ..restore();
  }
}

/// Debajo de la camiseta un tatuaje no se ve: el de ella va en una pierna.
Atuendo deMujer(Atuendo a) => a.lugar >= Lugar.piernaIzq.index ? a : a.con(lugar: (a.donde == Lugar.brazoDer ? Lugar.piernaDer : Lugar.piernaIzq).index);
