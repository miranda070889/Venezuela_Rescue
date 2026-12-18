import 'dart:math';
import 'dart:ui';

import 'arte_armas.dart';
import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_basurero.dart' show dibujarGuanteLatex, dibujarTapabocas;
import 'arte_cascos.dart';
import 'arte_bici.dart' show pedalEn;
import 'arte_explorador.dart';
import 'arte_nina.dart';
import 'arte_objetos.dart';
import 'objetos_datos.dart' show luzBota;
import 'arte_peinados.dart';
import 'arte_rostro.dart';

/// Miembro redondeado (brazo, pierna): no es un tubo recto sino que se ensancha un poco
/// cerca del comienzo (muslo, pantorrilla, antebrazo) y se afina hacia la punta.
void miembro(Pincel p, Offset a, Offset b, double ra, double rb, int col) {
  final d = b - a;
  if (d.distance < .1) return;
  var n = Offset(-d.dy, d.dx) / d.distance;
  if (n.dy > 0 || (n.dy == 0 && n.dx > 0)) n = -n;
  final m = (a + b) / 2, g = max(ra, rb);
  final pt = Paint()
    ..shader = Gradient.linear(m + n * g * 1.1, m - n * g * 1.1,
        [p.tono(col, 1.3), p.tono(col, 1.02), p.tono(col, .52)], [0, .42, 1]);
  // Con un poquito de volumen a un tercio del largo; en las piezas cortas casi nada.
  final bulto = d.distance > ra * 2.2 ? 1.1 : 1.0;
  p.c.drawPath(
    Path()
      ..moveTo((a + n * ra).dx, (a + n * ra).dy)
      ..cubicTo((a + d * .3 + n * ra * bulto).dx, (a + d * .3 + n * ra * bulto).dy, (b - d * .3 + n * rb * 1.02).dx, (b - d * .3 + n * rb * 1.02).dy, (b + n * rb).dx, (b + n * rb).dy)
      ..lineTo((b - n * rb).dx, (b - n * rb).dy)
      ..cubicTo((b - d * .3 - n * rb * 1.02).dx, (b - d * .3 - n * rb * 1.02).dy, (a + d * .3 - n * ra * bulto).dx, (a + d * .3 - n * ra * bulto).dy, (a - n * ra).dx, (a - n * ra).dy)
      ..close(),
    pt,
  );
  p.c.drawCircle(a, ra, pt);
  p.c.drawCircle(b, rb, pt);
}

Offset _pol(Offset o, double ang, double l) => o + Offset(sin(ang), cos(ang)) * l;

/// El explorador (o la exploradora), vestido según [atuendo]. Pies en (0,0), mira a la derecha,
/// mide unos 142 px (sin contar lo que lleve en la cabeza).
/// La cabeza se encoge alrededor del cuello: así no se ve tan grande al lado del cuerpo.
const escalaCabeza = .86, cuello = Offset(6, -90);

void dibujarHeroe(Pincel p,
    {required double fase, required double correr, required bool suelo, required double vy, required double apunta, required double t, double fogonazo = 0, double agache = 0, Atuendo? atuendo, double? pedal, void Function()? montura, bool buceo = false}) {
  // En bicicleta agacharse es inclinarse sobre el manubrio.
  final inclina = pedal == null ? 0.0 : agache;
  if (pedal != null) agache = 0;
  const piel = 0xfcd4b6;
  final a = atuendo ?? Atuendo();
  final c = p.c;
  // La cabeza va un poco más pequeña que antes: se encoge alrededor del cuello.
  void cabeza(void Function() dibujar) {
    c
      ..save()
      ..translate(cuello.dx, cuello.dy)
      ..scale(escalaCabeza)
      ..translate(-cuello.dx, -cuello.dy);
    dibujar();
    c.restore();
  }

  c.save();
  final rebote = suelo ? -(sin(fase * 2)).abs() * 5 * correr + sin(t * 2.4) * 1.2 * (1 - correr) : 0.0;
  c.scale(1 + .06 * agache, 1 - .18 * agache);
  c.translate(0, rebote * (1 - agache) + 34 * agache);
  if (correr > .2 && suelo && agache < .3) c.rotate(.09 * correr);

  void pierna(double f, double tono) {
    double muslo, rod;
    if (!suelo) {
      muslo = tono < 1 ? -.5 : .75;
      rod = vy < 0 ? (tono < 1 ? -.9 : -1.15) : (tono < 1 ? -.35 : -.6);
    } else {
      // Quieto, las rodillas quedan apenas dobladas: se ve más natural que con las piernas tiesas.
      muslo = sin(f) * .95 * correr + (tono < 1 ? -.02 : .18) * (1 - correr);
      rod = -(max(0, sin(f + 2.1)) * 1.5 + .12) * correr - .2 * (1 - correr);
    }
    final ag = sin(f) * .35 * correr;
    muslo += ((tono < 1 ? -1.0 : 1.35) + ag - muslo) * agache;
    rod += ((tono < 1 ? -.5 : -2.4) - ag - rod) * agache;
    final cad = Offset(tono < 1 ? -3 : 3, -50);
    if (pedal != null) {
      // La pierna sigue al pedal.
      final d = pedalEn(pedal + (tono < 1 ? pi : 0)) - cad, l = d.distance.clamp(20.0, 43.5);
      muslo = atan2(d.dx, d.dy) + acos(((23 * 23 + l * l - 21 * 21) / (2 * 23 * l)).clamp(-1.0, 1.0));
      final r = Offset(sin(muslo), cos(muslo)) * 23, e = d / d.distance * l - r;
      rod = atan2(e.dx, e.dy) - muslo;
    }
    final ro = _pol(cad, muslo, 23), pie = _pol(ro, muslo + rod, 21);
    int sombra(int k) => tono < 1 ? Pincelito.oscuro(k, .72) : k;
    final col = sombra(a.pantalon), d = (pie - ro) / 21, u = (ro - cad) / 23;
    miembro(p, cad, ro, 10, 8, col);
    miembro(p, ro, pie, 8, 7, a.corte == 'corto' ? sombra(0xf4c8a8) : col);
    switch (a.corte) {
      case 'explorador':
        // Bolsillo del muslo, franja mostaza y rodillera.
        miembro(p, cad + u * 8, cad + u * 15, 7, 6.6, sombra(Pincelito.oscuro(a.pantalon, .8)));
        p.linea(cad + u * 8 + const Offset(-2, 0), cad + u * 8 + const Offset(5, 0), 1.2, p.tono(sombra(0xdca23a)));
        if (!a.bota || buceo) break;
        dibujarRodillera(p, ro, sombra);
      case 'parches':
        dibujarParches(p, cad, ro, pie, sombra);
      case 'jean': // Ruedo doblado.
        miembro(p, ro + d * 14, ro + d * 16, 8.4, 8.4, tono < 1 ? 0x4a6aa8 : 0x7ea2e0);
      case 'corto':
        miembro(p, ro - u * 2, ro, 9.5, 9.5, sombra(Pincelito.oscuro(a.pantalon, .85)));
      case 'raya':
        for (final k in [-2.4, 2.4]) {
          final n = Offset(k, 0);
          p.linea(cad + n, ro + n, 1.8, p.tono(sombra(0xffffff)));
          p.linea(ro + n, pie + n, 1.8, p.tono(sombra(0xffffff)));
        }
      case 'reflectivo':
        miembro(p, ro + d * 4, ro + d * 8, 8.4, 8.2, sombra(0xd8e020));
        miembro(p, ro + d * 5, ro + d * 7, 8.6, 8.4, sombra(0xf0f2f4));
      case 'camo':
        for (final (k, q) in [(0, cad + u * 7), (1, cad + u * 16), (2, ro + d * 5), (3, ro + d * 13)]) {
          c.drawOval(Rect.fromCenter(center: q + Offset(k.isEven ? 3 : -3, 0), width: 9, height: 6), Paint()..color = p.tono(sombra(k.isEven ? 0x2c3818 : 0x98a060)));
        }
      case 'armadura':
        miembro(p, ro + d * 5, ro + d * 14, 8.6, 8, sombra(a.adorno));
        p.bola(ro.dx + 2, ro.dy, 8.5, 8, sombra(a.adorno));
    }
    final an = muslo + rod;
    Offset q(double x, double y) => pie + Offset(cos(an) * x + sin(an) * y, -sin(an) * x + cos(an) * y);
    // El zapato (o la bota con su caña) modelado en 3D, girado con la pierna.
    if (!buceo && dibujarObjeto(p, nombreZapato(a), en: pie, giro: -an, f: tono < 1 ? .72 : 1)) {
      if (a.bota && a.botaLuz && (a.corte == 'explorador' || a.corte == 'parches')) {
        final o = q(luzBota.$1, -luzBota.$2);
        p.resplandor(o.dx, o.dy, 11, const Color(0x5a5ff0ff));
      }
      return;
    }
    if (a.bota && !buceo) {
      miembro(p, ro + d * 9, pie, 9.2, 8.6, sombra(a.zapato));
      // Doblez de arriba.
      miembro(p, ro + d * 8.5, ro + d * 11, 9.8, 9.6, sombra(Pincelito.oscuro(a.zapato, .78)));
      if (a.corte == 'explorador' || a.corte == 'parches') dibujarBota(p, a, q, ro, pie, sombra);
    }
    if (buceo) {
      // Chapaleta: zapatilla de goma y una aleta larga que se dobla al patalear.
      final dobla = sin(fase * 2 + (tono < 1 ? pi : 0)) * 3;
      p.poli([q(0, -5), q(22, -4), q(44, -3 + dobla), q(48, 5 + dobla), q(44, 12 + dobla), q(20, 10), q(-4, 9)], sombra(0x1798c8));
      for (final y in [-1.0, 4.0]) {
        p.linea(q(10, y), q(42, y + dobla), 1.4, p.tono(sombra(0x0a5a80)));
      }
      miembro(p, q(-4, 1), q(12, 3), 9, 8, sombra(0x22303c));
      p.poli([q(40, -3 + dobla), q(48, 5 + dobla), q(44, 12 + dobla), q(42, 4 + dobla)], sombra(0xf2d040));
      return;
    }
    if (a.baleta && !a.bota) {
      dibujarBaleta(p, q, sombra(a.zapato));
      return;
    }
    // Zapato deportivo, con punta y suela blancas; las botas las llevan oscuras.
    miembro(p, q(-2, 1), q(11, 3), 8, 6.5, sombra(a.zapato));
    p.bola(q(15, 4).dx, q(15, 4).dy, 5, 5, a.bota ? sombra(a.zapato) : 0xf4f2ee);
    miembro(p, q(-6, 8.5), q(16, 8.5), 2.6, 2.6, a.bota ? Pincelito.oscuro(a.zapato, .45) : 0xf8f6f0);
    if (a.bota) return;
    p.linea(q(3, -3), q(8, -1), 1.8, p.tono(0xffffff));
  }

  void tronco() {
    if (inclina <= 0) return;
    c
      ..translate(0, -50)
      ..rotate(.55 * inclina)
      ..translate(0, 50);
  }

  c.save();
  tronco();
  // La cola, la trenza o la melena van detrás de la mochila y la bufanda.
  cabeza(() => dibujarPeinadoAtras(p, a, correr: correr, t: t));
  dibujarEspalda(p, a, correr: correr, t: t);

  // Brazo de atrás.
  final br = -sin(fase) * .8 * correr + (suelo ? .1 : -1.1);
  const hombro = Offset(-5, -84);
  final codoA = pedal == null ? _pol(hombro, -br, 16) : const Offset(6, -70), manoA = pedal == null ? _pol(codoA, -br + .7, 14) : const Offset(19, -66);
  final manga = a.tela, gorda = a.mangaAncha ? 3.0 : 0.0, funda = a.mangaLarga ? 1.2 : 0.0;
  miembro(p, hombro, codoA, 7 + gorda, 6 + gorda, Pincelito.oscuro(manga, .7));
  // La chama lleva manga corta abombada.
  if (a.nina && !a.mangaLarga) p.bola(hombro.dx, hombro.dy + 3, 7.6, 7, Pincelito.oscuro(manga, .7));
  miembro(p, codoA, manoA, 5 + funda + gorda, 4.6 + funda + gorda, a.mangaLarga ? Pincelito.oscuro(manga, .7) : 0xeab89a);
  dibujarPunos(p, a, codoA, manoA, 4.6 + funda + gorda);
  final giroA = atan2(manoA.dy - codoA.dy, manoA.dx - codoA.dx);
  if (a.aseo) {
    dibujarGuanteLatex(p, manoA, 6, 6, giroA, .8);
  } else {
    dibujarMano(p, manoA, 6, 6, 0xeab89a, a.guante == null ? null : Pincelito.oscuro(a.guante!, .8), modelo: nombreGuante(a), giro: giroA, sombra: .8);
  }

  c.restore();
  pierna(fase + pi, .7);
  montura?.call();
  pierna(fase, 1);
  tronco();

  dibujarFalda(p, a, fase: fase, correr: correr, agache: agache);
  dibujarTorso(p, a);
  // Con vestido o blusa, la falda va por encima: la blusa queda metida en la falda.
  if (faldaEncima(a)) dibujarFaldaNina(p, a, fase: fase, correr: correr, agache: agache);
  dibujarEspaldaEncima(p, a, correr: correr, t: t);
  dibujarCorreas(p, a);
  dibujarCollar(p, a);
  // Nudo de la bufanda.
  if (a.bufanda != null) miembro(p, const Offset(-7, -90), const Offset(14, -89), 6, 5.5, a.bufanda!);

  // La cabeza: cara, peinado y lo que lleve puesto encima.
  cabeza(() {
    dibujarRostro(p, a, t);
    if (a.aseo) dibujarTapabocas(p);
    dibujarPeinadoArriba(p, a, t, correr: correr);
    dibujarSombrero(p, a, t);
    if (buceo) dibujarCareta(p);
  });

  // Brazo con el arma de los poderes.
  c.save();
  const h2 = Offset(4, -84);
  c.translate(h2.dx, h2.dy);
  c.rotate(apunta - fogonazo * .8);
  final guante = a.arma == 'guante';
  // El guante magnético va en la mano: el arma se dibuja antes que el puño.
  if (guante) dibujarArma(p, a.arma, a.elemento, t, fogonazo: fogonazo, mano: const Offset(31, 18));
  miembro(p, Offset.zero, const Offset(16, 12), 7.5 + gorda, 6.8 + gorda, manga);
  if (a.nina && !a.mangaLarga) p.bola(6, 5, 7.6, 7, manga);
  if (a.torso == 'explorador') miembro(p, const Offset(3, 2.2), const Offset(7, 5), 8 + gorda, 7.6 + gorda, a.adorno);
  miembro(p, const Offset(16, 12), const Offset(30, 15), 5 + funda + gorda, 4.8 + funda + gorda, a.mangaLarga ? manga : piel);
  if (!guante) dibujarPunos(p, a, const Offset(16, 12), const Offset(30, 15), 4.8 + funda + gorda);
  if (a.hombrera != null) {
    for (final (x, y) in const [(9.0, 8.0), (4.0, 3.0), (-1.0, -2.0)]) {
      p.bola(x, y, 11, 9, a.hombrera!);
    }
  }
  if (guante) {
    dibujarArma(p, a.arma, a.elemento, t, fogonazo: fogonazo, mano: const Offset(31, 18), encima: true);
  } else {
    dibujarArma(p, a.arma, a.elemento, t, fogonazo: fogonazo, mano: const Offset(31, 18));
    if (a.aseo) {
      dibujarGuanteLatex(p, const Offset(31, 18), 5.8, 5.4, .21, 1);
    } else {
      dibujarMano(p, const Offset(31, 18), 5.5, 5, piel, a.guante, modelo: nombreGuante(a), giro: .21);
    }
  }
  c.restore();
  c.restore();
}

class PielIguana {
  const PielIguana(this.cuerpo, this.cabeza, this.puas, this.raya, this.panza);
  final int cuerpo, cabeza, puas, raya, panza;
}

const pielVerde = PielIguana(0x5c9c34, 0x6cae40, 0xf08a28, 0x2f5c24, 0xbcd27a);
const pielNaranja = PielIguana(0xb87a2c, 0xc98a38, 0x9a3a1c, 0x6a4018, 0xe8cc8c);
const pielVolcan = PielIguana(0x55565e, 0x2f93a8, 0x2a2a32, 0x303038, 0x94948c);

/// Iguana mirando a la derecha; patas en y = 0.
void dibujarIguana(Pincel p, PielIguana k,
    {required double t, double paso = 0, double boca = 0, double golpe = 0, bool mareada = false, bool planea = false, bool furia = false, bool dormida = false}) {
  final c = p.c;
  const n = 30;
  Offset centro(double s) {
    final sube = Curva.suave((s / .58).clamp(0, 1));
    return Offset(-128 + s * 186, -(9 + 25 * sube + (s > .72 ? (s - .72) * 34 : 0)) + sin(t * 5.5 - s * 7) * 9 * (1 - s) * (1 - s));
  }

  double radio(double s) => s < .52
      ? 2 + 12 * pow(s / .52, 1.3).toDouble()
      : s < .75
          ? 14 + 8.5 * Curva.suave((s - .52) / .23)
          : 22.5 - 9 * Curva.suave((s - .75) / .25);

  void pata(Offset cad, double f, bool lejos, bool tras) {
    final col = lejos ? Pincelito.oscuro(k.cuerpo, .6) : k.cuerpo;
    final mov = planea ? 0.0 : paso;
    final pie = planea
        ? cad + Offset(tras ? -22 : 24, 12)
        : Offset(cad.dx + (tras ? 4 : 8) + cos(f) * 15 * mov, -5 - max(0, sin(f)) * 11 * mov);
    final rod = Offset.lerp(cad, pie, .5)! + Offset(tras ? 11 : -11, -5);
    miembro(p, cad, rod, tras ? 13 : 10, 7, col);
    miembro(p, rod, pie, 7, 5, col);
    for (var i = -1; i <= 1; i++) {
      final d = pie + Offset(12.0 - i.abs() * 2, 3 + i * 2.0);
      miembro(p, pie, d, 3.6, 2.2, col);
      p.linea(d, d + const Offset(5, 2), 1.8, p.tono(0x2c2620));
    }
  }

  final f = t * 11;
  pata(const Offset(-14, -30), f + pi, true, true);
  pata(const Offset(38, -32), f, true, false);

  // Púas (detrás del lomo).
  for (var i = 0; i < 26; i++) {
    final s = .2 + i * .031, o = centro(s), r = radio(s);
    final alto = (furia ? 1.4 : 1) * (5 + 15 * sin(pi * ((s - .15) / .95).clamp(0, 1)));
    p.poli([
      Offset(o.dx - 4, o.dy - r + 3),
      Offset(o.dx - 7 - alto * .45, o.dy - r - alto),
      Offset(o.dx + 5, o.dy - r + 3),
    ], k.puas, vert: true, a: 1.35, z: .7);
  }

  // Cuerpo y cola.
  final arriba = <Offset>[], abajo = <Offset>[];
  for (var i = 0; i <= n; i++) {
    final s = i / n, o = centro(s), r = radio(s);
    arriba.add(Offset(o.dx, o.dy - r));
    abajo.add(Offset(o.dx, o.dy + r));
  }
  final cuerpo = Path()..addPolygon([...arriba, ...abajo.reversed], true);
  c.drawPath(
    cuerpo,
    Paint()
      ..shader = Gradient.linear(const Offset(0, -64), const Offset(0, -6), [
        p.tono(k.cuerpo, 1.6),
        p.tono(k.cuerpo, 1.05),
        p.tono(k.cuerpo, .62),
        p.tono(k.panza, .72),
      ], [0, .32, .68, 1]),
  );
  c.save();
  c.clipPath(cuerpo);
  // Rayas de la cola y manchas del lomo.
  for (var i = 0; i < 9; i++) {
    final s = .04 + i * .065, o = centro(s);
    c.drawRect(Rect.fromCenter(center: o, width: 6, height: 60), Paint()..color = p.tono(k.raya).withValues(alpha: .75));
  }
  for (var i = 0; i < 4; i++) {
    c.drawPath(
      Path()
        ..moveTo(-12.0 + i * 16, -66)
        ..quadraticBezierTo(-4.0 + i * 16, -45, -14.0 + i * 16, -28)
        ..quadraticBezierTo(-12.0 + i * 16, -46, -18.0 + i * 16, -66),
      Paint()..color = p.tono(k.raya).withValues(alpha: .5),
    );
  }
  // Escamas.
  final esc = Paint()
    ..style = PaintingStyle.stroke
    ..color = const Color(0x2a000000);
  for (var y = -62.0; y < -4; y += 6) {
    for (var x = -66.0 + (y ~/ 6).isEven.hashCode % 2 * 4; x < 62; x += 8) {
      c.drawArc(Rect.fromLTWH(x, y, 8, 7), .3, 2.4, false, esc);
    }
  }
  c.restore();
  // Filo de luz en el lomo.
  c.drawPath(
    Path()..addPolygon(arriba.map((o) => o + const Offset(0, 1)).toList(), false),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = p.tono(k.cabeza, 1.9).withValues(alpha: .6),
  );

  pata(const Offset(-20, -28), f, false, true);
  pata(const Offset(32, -30), f + pi, false, false);

  // Cabeza.
  c.save();
  c.translate(58, -46);
  c.rotate(sin(t * 5.5) * .05 - boca * .22 + (mareada ? .35 : 0));
  // Papada.
  final pap = Path()
    ..moveTo(-12, 4)
    ..quadraticBezierTo(0, 40, 10, 30)
    ..quadraticBezierTo(18, 18, 18, 8)
    ..close();
  p.camino(pap, k.cabeza, vert: true, a: 1, z: .55);
  // Mandíbula.
  c.save();
  c.translate(-4, 3);
  c.rotate(boca * .5);
  if (boca > .05) {
    c.drawPath(Path()..addPolygon(const [Offset(0, 0), Offset(40, -2), Offset(40 * .98, -14), Offset(6, -12)], true), Paint()..color = const Color(0xff6a1420));
  }
  p.camino(
    Path()
      ..moveTo(-8, 0)
      ..lineTo(42, 1)
      ..quadraticBezierTo(43, 8, 30, 10)
      ..quadraticBezierTo(8, 15, -10, 8)
      ..close(),
    k.cabeza, vert: true, a: .95, z: .5,
  );
  if (boca > .05) {
    for (var i = 0; i < 5; i++) {
      p.poli([Offset(14.0 + i * 6, 1), Offset(16.5 + i * 6, -6), Offset(19.0 + i * 6, 1)], 0xfff4dc);
    }
  }
  c.restore();
  // Cráneo.
  final cr = Path()
    ..moveTo(-18, 4)
    ..quadraticBezierTo(-20, -20, 0, -22)
    ..quadraticBezierTo(18, -24, 30, -13)
    ..quadraticBezierTo(44, -9, 43, 0)
    ..quadraticBezierTo(42, 4, 34, 4)
    ..close();
  c.drawPath(
    cr,
    Paint()
      ..shader = Gradient.radial(const Offset(4, -20), 46,
          [p.tono(k.cabeza, 1.65), p.tono(k.cabeza, 1.05), p.tono(k.cabeza, .5)], [0, .45, 1]),
  );
  if (boca > .05) {
    for (var i = 0; i < 5; i++) {
      p.poli([Offset(12.0 + i * 6, 3), Offset(14.5 + i * 6, 10), Offset(17.0 + i * 6, 3)], 0xfff4dc);
    }
  }
  p.linea(const Offset(2, 4), const Offset(40, 3), 1.4, const Color(0x88000000));
  for (var i = 0; i < 9; i++) {
    c.drawCircle(Offset(6.0 + i * 3.8, -1 + (i % 2) * 1.5), 1.3, Paint()..color = const Color(0x30000000));
  }
  c.drawOval(const Rect.fromLTWH(36, -8, 3.5, 2.5), Paint()..color = const Color(0xaa000000));
  p.bola(-9, 0, 7.5, 7.5, k.panza);
  // Ojo.
  p.bola(10, -12, 8, 7.5, Pincelito.oscuro(k.cabeza, .75));
  final ojo = furia ? const Color(0xffff5a20) : const Color(0xffffc81e);
  c.drawCircle(const Offset(11, -12), 5.8, Paint()..shader = Gradient.radial(const Offset(11, -12), 6, [const Color(0xfffff6a0), ojo]));
  if (dormida) {
    // Párpado cerrado.
    p.bola(10, -12, 8, 7.5, Pincelito.oscuro(k.cabeza, .9));
    c.drawArc(const Rect.fromLTWH(4, -15, 13, 8), .2, pi - .4, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = const Color(0xff201008));
  } else if (mareada) {
    p.linea(const Offset(7, -16), const Offset(15, -8), 2, const Color(0xff201008));
    p.linea(const Offset(15, -16), const Offset(7, -8), 2, const Color(0xff201008));
  } else {
    c.drawOval(const Rect.fromLTWH(10, -17, 3.4, 10), Paint()..color = const Color(0xff140c06));
    c.drawCircle(const Offset(10, -14.5), 1.3, Paint()..color = const Color(0xffffffff));
    miembro(p, const Offset(2, -18), const Offset(19, -15), 2.6, 2.2, k.cabeza);
  }
  if (furia) p.resplandor(11, -12, 16, const Color(0x88ff6a20));
  c.restore();

  if (mareada) {
    for (var i = 0; i < 3; i++) {
      final a = t * 5 + i * 2.1;
      p.resplandor(62 + cos(a) * 26, -84 + sin(a) * 7, 8, const Color(0xfffff0a0));
    }
  }
  if (golpe > 0) p.resplandor(10, -36, 95, const Color(0xaafff6d0));
}

abstract final class Curva {
  static double suave(double v) => v * v * (3 - 2 * v);
}

abstract final class Pincelito {
  static int oscuro(int h, double f) =>
      (((h >> 16) & 255) * f).round() << 16 | (((h >> 8) & 255) * f).round() << 8 | ((h & 255) * f).round();
}

void dibujarPiedra(Pincel p, double r, double giro) {
  p.c.save();
  p.c.rotate(giro);
  final o = <Offset>[];
  for (var i = 0; i < 9; i++) {
    final a = i * 2 * pi / 9;
    o.add(Offset(cos(a), sin(a)) * r * (1 + .13 * sin(i * 2.7)));
  }
  p.c.drawPath(
    Path()..addPolygon(o, true),
    Paint()
      ..shader = Gradient.radial(Offset(-r * .4, -r * .4), r * 1.8,
          [p.tono(0xc4b8a8, 1.2), p.tono(0x8c8278), p.tono(0x4a4440, .8)], [0, .5, 1]),
  );
  p.linea(Offset(-r * .3, -r * .5), Offset(r * .1, r * .1), 1.6, const Color(0x55000000));
  p.linea(Offset(r * .1, r * .1), Offset(r * .5, r * .2), 1.6, const Color(0x55000000));
  p.bola(-r * .3, r * .4, r * .16, r * .12, 0x6a6058);
  p.c.restore();
}

void dibujarMango(Pincel p, double t, bool dorado) {
  final f = dorado ? 1.4 : 1.0;
  final c = p.c;
  c.save();
  p.resplandor(0, 0, 36 * f, Color(dorado ? 0x99ffd84a : 0x33ffc050));
  c.rotate(.5);
  c.scale(f);
  // Forma de mango: hombro ancho arriba y piquito curvo abajo.
  final cuerpo = Path()
    ..moveTo(-1, -19)
    ..cubicTo(11, -22, 17, -9, 13, 4)
    ..cubicTo(10, 13, 1, 21, -8, 23)
    ..cubicTo(-12, 24, -11, 20, -11, 18)
    ..cubicTo(-16, 8, -16, -15, -1, -19)
    ..close();
  c.drawPath(
    cuerpo,
    Paint()
      ..shader = Gradient.linear(const Offset(14, -16), const Offset(-12, 20), dorado
          ? const [Color(0xfffff6b0), Color(0xffffd030), Color(0xffd08a10)]
          : const [Color(0xffd8322c), Color(0xfff6a52a), Color(0xff9cbc38)], const [0, .5, 1]),
  );
  c.save();
  c.clipPath(cuerpo);
  // Sombra del borde, pecas y brillo.
  c.drawPath(
    cuerpo,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = const Color(0x2a401000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );
  for (final o in const [Offset(4, 2), Offset(-4, 9), Offset(7, -6), Offset(0, 14), Offset(-7, 0), Offset(3, 9), Offset(-2, -4)]) {
    c.drawCircle(o, .9, Paint()..color = const Color(0x66fff0b0));
  }
  c.drawOval(const Rect.fromLTWH(-9, -13, 6, 14), Paint()..color = const Color(0x66ffffff));
  c.restore();
  // Tallo y hoja larga.
  p.linea(const Offset(-1, -18), const Offset(-2, -25), 2.6, const Color(0xff5a3a1c));
  c.drawPath(
    Path()
      ..moveTo(-2, -23)
      ..quadraticBezierTo(10, -36, 27, -28)
      ..quadraticBezierTo(13, -20, -2, -23),
    Paint()..shader = Gradient.linear(const Offset(0, -32), const Offset(16, -20), const [Color(0xff8ed058), Color(0xff2f7a30)]),
  );
  p.linea(const Offset(0, -24), const Offset(22, -28), 1, const Color(0x88d8f0a0));
  c.restore();
}

/// Careta de buceo con su tubo de respirar (el snorkel), sobre la cara del héroe.
void dibujarCareta(Pincel p) {
  final c = p.c;
  // Correa que rodea la cabeza.
  p.linea(const Offset(-15, -117), const Offset(5, -113), 5, p.tono(0x202a34));
  // Tubo: sale de la boca, pasa junto a la oreja y sube por encima de la cabeza.
  final tubo = Path()
    ..moveTo(18, -97)
    ..quadraticBezierTo(2, -92, -8, -100)
    ..quadraticBezierTo(-16, -112, -14, -150);
  c.drawPath(tubo, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 6.5
    ..strokeCap = StrokeCap.round
    ..color = p.tono(0xe8641c));
  c.drawPath(tubo, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round
    ..color = p.tono(0xffa868));
  p.caja(-19, -158, 10, 10, 0x2a3440, rad: 3);
  p.bola(18, -97, 4.6, 4.2, 0x2a3440);
  // Marco de goma y vidrio con reflejo.
  final marco = RRect.fromRectAndRadius(const Rect.fromLTRB(3, -125, 34, -100), const Radius.circular(8));
  c.drawRRect(marco, Paint()..color = p.tono(0x1f2e3c));
  final vidrio = marco.deflate(3.2);
  c.drawRRect(
    vidrio,
    Paint()..shader = Gradient.linear(vidrio.outerRect.topLeft, vidrio.outerRect.bottomRight, const [Color(0x99d8f4ff), Color(0x4458b8e0), Color(0x88a8e8ff)], const [0, .55, 1]),
  );
  p.linea(const Offset(8, -119), const Offset(14, -122), 2.2, const Color(0xccffffff));
  p.linea(const Offset(26, -106), const Offset(30, -108), 1.6, const Color(0x88ffffff));
  // La nariz queda dentro del faldón de la careta.
  p.bola(31, -103, 4.6, 4, 0x1f2e3c);
}
