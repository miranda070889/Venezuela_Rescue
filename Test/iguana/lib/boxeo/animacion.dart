/// De cómo está un boxeador en la pelea a cómo se ve su cuerpo: guardia, golpes, esquivas,
/// sacudidas, pasos y caídas.
library;

import 'dart:math';

import 'combate.dart';
import 'cuerpo.dart';
import 'motor3d.dart';
import 'rostro.dart';

/// Cuánto ha salido el golpe: negativo al tomar impulso, 1 al llegar, y de vuelta a 0.
double salida(Golpe g, double t) {
  final i = g.impacto;
  if (t <= 0) return 0;
  if (g.patada) {
    // Toma impulso (para saltar, más), sube la rodilla y suelta la pierna.
    final c = i * (g == Golpe.salto ? .38 : .30);
    if (t < c) return -(g == Golpe.salto ? .9 : .7) * sin(t / c * pi);
    if (t < i) return pow((t - c) / (i - c), 1.55).toDouble();
    if (t < i + .07) return 1;
    return 1 - suave(i + .07, g.total, t);
  }
  if (g.volado || g == Golpe.overhead) {
    // Carga todo el cuerpo atrás, se ve venir, y suelta de golpe; después la mano sigue de largo.
    if (t < i * .62) return -sin(pow(t / (i * .62), .8) * pi * .5) * .95;
    if (t < i) return -.95 + 1.95 * pow((t - i * .62) / (i * .38), 1.6).toDouble();
    if (t < i + .10) return 1;
    return 1 - suave(i + .10, g.total, t);
  }
  // Carga corta y después sale como un látigo: lo más rápido es justo antes de llegar.
  if (t < i * .40) return -.30 * sin(t / (i * .40) * pi);
  if (t < i) return pow((t - i * .40) / (i * .60), 1.9).toDouble();
  if (t < i + .055) return 1;
  return 1 - suave(i + .055, g.total, t);
}

/// La mano en el camino de la guardia al blanco, y hacia dónde va el codo (el puño sigue al antebrazo).
({V3 mano, V3 codo}) caminoMano(Golpe g, double e, double t, V3 guardia, V3 blanco) {
  final lado = g.izquierda ? -1.0 : 1.0;
  final codoG = V3(lado * .5, -1, -.1);
  if (e < 0) {
    // Impulso: la mano retrocede un poco (en el uppercut y los ganchos, hacia abajo y afuera).
    final atras = g == Golpe.overhead ? V3(lado * .16, .36, -.40) : g.volado ? V3(lado * .26, .04, -.40) : g == Golpe.upper ? const V3(.02, -.34, -.02) : (g.gancho ? V3(lado * .20, -.10, -.06) : const V3(0, .01, -.16));
    return (mano: guardia + atras * -e, codo: g == Golpe.overhead ? V3.mezcla(codoG, V3(lado, .35, -.5), -e) : g.volado ? V3.mezcla(codoG, V3(lado, -.1, -.6), -e) : codoG);
  }
  final vuelve = t > g.impacto + .055;
  V3 control, codo;
  switch (g) {
    // Las patadas van aparte, con [caminoPie]: aquí no llegan.
    case Golpe.jab || Golpe.recto || Golpe.frontal || Golpe.circular || Golpe.salto:
      control = V3.mezcla(guardia, blanco, .5);
      codo = V3(lado * .75, -.8, -.1);
    case Golpe.ganchoIzq || Golpe.ganchoDer:
      control = V3(lado * .62, blanco.y + .02, blanco.z * .70);
      codo = V3(lado * 1.0, .10, -.3);
    case Golpe.upper:
      control = V3(lado * .14, blanco.y - .60, blanco.z * .72);
      codo = V3(lado * .35, -1, -.3);
    case Golpe.voladoDer || Golpe.voladoIzq || Golpe.letalDer || Golpe.letalIzq:
      // Un arco por arriba y por fuera que baja sobre la cara.
      control = V3(lado * .58, blanco.y + .30, blanco.z * .45);
      codo = V3(lado * 1.0, .55, -.4);
    case Golpe.overhead:
      // Pasa por encima de la cabeza y cae casi vertical.
      control = V3(lado * .20, blanco.y + .52, blanco.z * .52);
      codo = V3(lado * .70, .80, -.35);
  }
  if (vuelve && g == Golpe.overhead) {
    // El martillazo sigue hacia abajo antes de volver.
    control = V3(-lado * .10, blanco.y - .50, blanco.z * .70);
  } else if (vuelve && g.volado) {
    // Pasa de largo, cruzado hacia abajo, antes de volver a la guardia.
    control = V3(-lado * .34, blanco.y - .42, blanco.z * .62);
  } else if (vuelve) {
    control = V3.mezcla(V3.mezcla(guardia, blanco, .5), control, .35);
  }
  final a = V3.mezcla(guardia, control, e), b = V3.mezcla(control, blanco, e);
  final f = vuelve ? suave(.1, .9, e) : suave(0, .45, e);
  return (mano: V3.mezcla(a, b, e), codo: V3.mezcla(codoG, codo, f));
}

/// El pie en el camino del piso al blanco (m, en los ejes del boxeador), y hacia dónde va la rodilla.
({V3 pie, V3 rodilla}) caminoPie(Golpe g, double e, double t, V3 piso, V3 blanco) {
  final k = max(0.0, e), vuelve = t > g.impacto + .07;
  final V3 rodilla, recoge, control;
  if (g == Golpe.circular) {
    // Sale abierta, con la rodilla por delante y el talón recogido, y barre hacia adentro como un
    // bate; al volver, se recoge por debajo.
    rodilla = V3.mezcla(const V3(.55, .8, .5), const V3(-.90, .55, .05), suave(.30, .95, k));
    recoge = V3(.52, blanco.y * .62, -.02);
    control = V3(.66, blanco.y * .98, blanco.z * .62);
  } else {
    // De frente: primero la rodilla al pecho y después el empujón con la planta.
    rodilla = V3(piso.x, 1, .45);
    recoge = V3(piso.x * .7, max(blanco.y * .74, piso.y + .50), .16);
    control = V3(piso.x * .4, max(blanco.y * .98, piso.y + .60), blanco.z * .45);
  }
  if (!vuelve) {
    if (k < .36) return (pie: V3.mezcla(piso, recoge, k / .36), rodilla: rodilla);
    final u = (k - .36) / .64;
    return (pie: V3.mezcla(V3.mezcla(recoge, control, u), V3.mezcla(control, blanco, u), u), rodilla: rodilla);
  }
  final baja = g == Golpe.circular ? V3(.26, blanco.y * .45, blanco.z * .50) : recoge;
  final a = V3.mezcla(piso, baja, k), b = V3.mezcla(baja, blanco, k);
  return (pie: V3.mezcla(a, b, k), rodilla: rodilla);
}

/// Cuánto gira el cuerpo con el golpe (positivo: el lado izquierdo adelante); [e]: ver [salida].
double giroDe(Golpe g, double e) {
  final k = max(0.0, e);
  switch (g) {
    case Golpe.jab:
      return .62 * e;
    case Golpe.recto:
      return -1.62 * e;
    case Golpe.ganchoIzq:
      return e < 0 ? -1.9 * e : .35 * (1 - k) - 1.45 * k;
    case Golpe.ganchoDer:
      return -1.80 * e;
    case Golpe.upper:
      return -1.40 * e;
    // La cadera manda: en la circular da la vuelta completa hasta quedar de lado.
    case Golpe.frontal:
      return .55 * e;
    case Golpe.circular:
      return e < 0 ? -.75 * e : -2.25 * e;
    case Golpe.salto:
      return e < 0 ? -.6 * e : -1.35 * e;
    case Golpe.overhead:
      return e < 0 ? -.75 * e : -1.60 * k;
    case Golpe.voladoDer || Golpe.voladoIzq || Golpe.letalDer || Golpe.letalIzq:
      final l = g.izquierda ? 1.0 : -1.0;
      return e < 0 ? l * (g.izquierda ? 1.75 : .80) * e : l * (g.izquierda ? .75 : 1.70) * k;
  }
}

/// Lo que va pasando de cuadro a cuadro en un cuerpo (los pasos, la guardia que sube y baja).
class Animador {
  Animador(this.cuerpo);
  final CuerpoBoxeador cuerpo;
  final q = Postura();
  double _t = Random().nextDouble() * 9, _paso = 0, _anda = 0, _cubre = 0, _abajo = 0, _cae = 0, _celebra = 0, _busca = 0, _abraza = 0, _sujeto = 0, _vx = 0, _vz = 0;
  double _parpadeo = 2, _boca = 0, _dolor = 0;
  bool _rendido = false;

  /// En primera persona, cuánto antes se detiene la patada del rival (m): si no, la bota tapa la pantalla.
  double corta = 0;

  /// La trenza: dónde va la punta, con qué velocidad, y cómo estaba el cuerpo un instante antes.
  double _tx = 0, _tz = 0, _tvx = 0, _tvz = 0, _bx = 0, _bz = 0;

  /// Cuánto sube la guardia al bloquear (0..1).
  double get cubre => _cubre;

  /// Cuánto baja esa guardia a tapar el cuerpo (0..1).
  double get abajo => _abajo;
  double get cae => _cae;
  double get tiempo => _t;

  /// [otro]: el rival, al que apunta. [festeja]: ganó.
  void cuadro(Boxeador b, Boxeador otro, double dt, {bool festeja = false}) {
    final s = cuerpo.s;
    _t += dt;
    _parpadeo -= dt;
    if (_parpadeo < -.12) _parpadeo = 1.6 + (_t * 7.3 % 1) * 3;
    double hacia(double a, double m, double v) => a + (m - a) * (1 - exp(-v * dt));
    _cubre = hacia(_cubre, b.accion == Accion.bloqueo ? 1 : 0, 18);
    _abajo = hacia(_abajo, b.accion == Accion.bloqueo && b.guardiaBaja ? 1 : 0, 18);
    if (b.enPie && _cae < .02) _cae = 0;
    _cae = b.enPie ? hacia(_cae, 0, 3.2) : min(1, _cae + dt * (1.1 + 2.6 * _cae));
    _celebra = hacia(_celebra, festeja ? 1 : 0, 4);

    final agarrado = otro.agarra && !b.agarra && b.enPie;
    _busca = hacia(_busca, b.accion == Accion.abrazo ? 1 : 0, 11);
    _abraza = hacia(_abraza, b.agarra ? 1 : 0, 12);
    _sujeto = hacia(_sujeto, agarrado ? 1 : 0, 12);

    // Velocidad en sus propios ejes.
    final sg = sin(b.giro), cg = cos(b.giro);
    _vx = hacia(_vx, b.vx * cg - b.vz * sg, 12);
    _vz = hacia(_vz, b.vx * sg + b.vz * cg, 12);
    final v = sqrt(_vx * _vx + _vz * _vz);
    _anda = hacia(_anda, v > .12 ? 1 : 0, 10);
    _paso += dt * (3.6 + v * 4.4);

    final bote = sin(_t * 5.2) * .5 + .5, respira = sin(_t * 2.6);
    final cansado = 1 - b.energia / 100, jadeo = suave(.5, .95, cansado) * sin(_t * 7.5);
    var agacha = .055 + .018 * bote + .02 * cansado, corre = .020 * sin(_t * 2.6), frente = .17 + .07 * cansado + .035 * jadeo, lado = .035 * sin(_t * 2.6 + .4);
    var cintura = .32 + .05 * sin(_t * 2.6 + .9);
    var torsion = .58 + .05 * sin(_t * 2.6), cabezaBaja = .12 + b.p.joroba * .25, cabezaGiro = 0.0, cabezaLado = 0.0;
    // Sin aire se le caen las manos y respira con todo el pecho.
    final baja = (.11 * cansado * cansado + .018 * jadeo) * (1 - _cubre);

    // Guardia (en metros reales) y guardia cerrada.
    V3 g3(double x, double y, double z) => V3(x * s, y * s, z * s);
    cabezaBaja += .10 * suave(.55, 1, cansado);
    final bob = (bote - .5) * .02 + respira * .006;
    var gi = V3.mezcla(g3(-.105, 1.405 - baja + bob, .40), V3.mezcla(g3(-.070, 1.475, .285), g3(-.085, 1.130, .285), _abajo), _cubre);
    var gd = V3.mezcla(g3(.115, 1.395 - baja + bob, .285), V3.mezcla(g3(.078, 1.475, .275), g3(.090, 1.105, .265), _abajo), _cubre);
    var ci = const V3(-.5, -1, -.1), cd = const V3(.5, -1, -.1);
    cabezaBaja += (.16 - .08 * _abajo) * _cubre;
    agacha += (.02 + .04 * _abajo) * _cubre;
    frente += .10 * _abajo;

    // Golpeado o sin aire se le ve en la cara, y respira por la boca.
    final agotado = suave(.45, .90, max(cansado, 1 - b.cabeza / 70));
    var gesto = _parpadeo < 0 ? Gesto.parpadeo : (_rendido ? Gesto.cansado : Gesto.normal);
    _rendido = agotado > (_rendido ? .30 : .45);
    var boca = .05 + .04 * respira + agotado * (.36 + .30 * sin(_t * 7.5)), dolor = .18 * agotado, hundeD = 0.0, hundeI = 0.0;

    // Golpe.
    final g = b.golpe;
    var zancada = 0.0;
    V3? blancoPie;

    // Los dos brazos mientras patea: cuánto van con el pecho, la mano y el codo (ver [Postura.sueltaI]).
    (double, V3, V3, double, V3, V3)? brazos;
    var empuja = 0.0, abreCadera = 0.0, echa = 0.0, retro = 0.0, pasoAtras = 0.0;
    if (g != null && g.patada) {
      final e = salida(g, b.tGolpe), k = max(0.0, e), salta = g == Golpe.salto;
      final dx = otro.x - b.x, dz = otro.z - b.z, dist = sqrt(dx * dx + dz * dz);
      final antes = agacha, carga = max(0.0, -e);
      // Después del impacto la pierna sigue: el cuerpo termina de girar.
      final sigue = campana(b.tGolpe - g.impacto - .07, .05);
      agacha += salta ? .24 * carga - (b.alCuerpo ? .20 : .32) * k : .11 * carga - (b.alCuerpo ? .02 : .07) * k;
      // La cadera se mete hacia el rival y el tronco se echa para el otro lado: de ahí sale la fuerza.
      empuja = (g == Golpe.frontal ? .11 : (salta ? .09 : .09)) * k - .05 * carga;
      abreCadera = (g == Golpe.circular ? .055 : .035) * k;
      // Lo que no dé la pierna, lo pone el paso (o se echa atrás, si está encima).
      final cadera = (.92 - agacha) * s, pierna = .85 * s, delante = (empuja + abreCadera) * s;
      final alto = min(b.alCuerpo ? otro.p.estomago + (g.deLado ? .07 : 0) : otro.p.ojos - .10, cadera + pierna * .78);
      final lejos = dist - (g.deLado ? .13 : .17) - corta, llega = sqrt(max(.04, pierna * pierna - (alto - cadera) * (alto - cadera)));
      zancada = (lejos - llega - delante).clamp(-.34, .38) * k - .05 * carga;
      blancoPie = V3(g.deLado ? .11 - .16 * sigue : 0, alto, lejos - zancada);
      final ec = salida(g, b.tGolpe + g.impacto * .15);
      torsion += giroDe(g, e) * (g.deLado ? .82 : (salta ? 1 : .15)) - (g.deLado ? .30 * sigue : 0);
      cintura += giroDe(g, ec) - (g.deLado ? .25 * sigue : 0);
      final antesF = frente, antesL = lado;
      const guardaI = V3(.12, .08, .29), guardaD = V3(-.12, .08, .29), abajoI = V3(-.5, -1, .1), abajoD = V3(.5, -1, .1);
      final suelta = suave(0, .85, k);
      switch (g) {
        case Golpe.circular:
          // Se inclina lejos del rival; el brazo de esa pierna baja como un remo y el otro tapa la cara.
          echa = .56 * k;
          frente += .16 * carga - .08 * k;
          lado += .12 * carga - .10 * k;
          cabezaLado += .12 * k;
          cabezaBaja += .06 * k;
          brazos = (suelta, guardaI, abajoI, suelta, const V3(.24, -.51, -.10), const V3(.5, -.1, -1));
        case Golpe.salto:
          // Se agacha con los brazos abajo, y sube tirando de ellos.
          echa = .30 * k;
          frente += .30 * carga - .08 * k;
          cabezaBaja += .14 * k;
          brazos = e < 0
              ? (.75 * carga, const V3(-.16, -.50, -.10), const V3(-.5, -.1, -1), .75 * carga, const V3(.16, -.50, -.10), const V3(.5, -.1, -1))
              : (suelta, const V3(.06, .06, .36), abajoI, suelta, const V3(.26, -.49, -.12), const V3(.5, -.1, -1));
        default:
          echa = .46 * k;
          frente += .14 * carga - .08 * k;
          cabezaBaja += .26 * k;
          brazos = (suelta, const V3(-.20, -.47, .16), const V3(-.7, -.1, -.8), suelta, guardaD, abajoD);
      }
      // Los brazos van con el pecho, para donde se incline.
      final m = V3((sin(lado) - sin(antesL)) * .5 * s, (-(agacha - antes) * .85 - .5 * (1 - cos(echa))) * s, (sin(frente - echa) - sin(antesF)) * .5 * s + empuja * s);
      gi = gi + m;
      gd = gd + m;
      if (e.abs() > .12) {
        gesto = Gesto.esfuerzo;
        boca = .06 + .36 * k;
        dolor = .35 * k;
      }
    } else if (g != null) {
      final e = salida(g, b.tGolpe), k = max(0.0, e);
      final dx = otro.x - b.x, dz = otro.z - b.z;
      if (g.volado || g == Golpe.overhead) zancada = .15 * k - .07 * max(0, -e);
      // El de brazos cortos da un pasito para llegar.
      if (g == Golpe.jab || g == Golpe.recto) zancada = (sqrt(dx * dx + dz * dz) - b.p.estatura * .58).clamp(0.0, .12) * k;
      final dist = sqrt(dx * dx + dz * dz) - zancada;
      final alto = b.alCuerpo ? otro.p.estomago : otro.p.ojos - (g == Golpe.upper ? .11 : .05);
      final sube = (alto - b.p.ojos) * .5;
      final lejos = min(dist - (g == Golpe.upper ? .05 : .13) - (b.alCuerpo ? 0 : otro.p.joroba * .36), b.p.alcance * 1.02);
      final blanco = V3(g.gancho ? (g.izquierda ? -.03 : .03) : 0, alto, lejos);
      // El golpe nace en el piso: la cadera gira primero, los hombros la siguen como un látigo y la
      // mano sale de última. El peso pasa de una pierna a la otra.
      torsion += giroDe(g, e);
      final ec = salida(g, b.tGolpe + g.impacto * .20), kc = max(0.0, ec), giro = giroDe(g, ec), mano = g.izquierda ? -1.0 : 1.0;
      cintura += .80 * giro;
      corre += mano * (ec < 0 ? .10 * -ec : -.055 * kc) * (g == Golpe.jab ? .4 : 1);
      switch (g) {
        case Golpe.jab:
          frente += .21 * k;
        case Golpe.recto:
          frente += .30 * k + .10 * min(0, e);
          lado -= .10 * k;
        case Golpe.ganchoIzq:
          frente += .13 * k;
          lado += .17 * k + .16 * min(0, e);
          agacha += .05 * e.abs();
        case Golpe.ganchoDer:
          frente += .15 * k;
          lado -= .15 * k + .16 * min(0, e);
          agacha += .05 * e.abs();
        case Golpe.upper:
          agacha += e < 0 ? .5 * -e : -.085 * k;
          frente += e < 0 ? .45 * -e : -.06 * k;
          lado -= .40 * min(0, e) - .10 * k;
        case Golpe.overhead:
          // Se estira hacia atrás con la mano en alto y se dobla por la cintura al caer.
          agacha += e < 0 ? .05 * e : .12 * k;
          frente += e < 0 ? .26 * e : .52 * k;
          lado += e < 0 ? -.16 * e : -.24 * k;
          cabezaBaja += .16 * k;
        case Golpe.voladoDer || Golpe.voladoIzq || Golpe.letalDer || Golpe.letalIzq:
          // Se enrosca sobre la pierna de atrás y descarga todo el peso.
          final l = g.izquierda ? 1.0 : -1.0;
          agacha += e < 0 ? .13 * -e : .04 * k;
          frente += e < 0 ? .12 * e : .36 * k;
          lado += l * (e < 0 ? .16 * e : .20 * k);
          cabezaBaja += .12 * k;
        case Golpe.frontal || Golpe.circular || Golpe.salto:
      }
      if (b.alCuerpo) {
        agacha += .13 * e.abs();
        frente += .14 * e.abs();
      }
      frente = (frente - sube * .25 * k).clamp(-.1, .6);
      final m = caminoMano(g, e, b.tGolpe, g.izquierda ? gi : gd, blanco);
      if (g.izquierda) {
        gi = m.mano;
        ci = m.codo;
      } else {
        gd = m.mano;
        cd = m.codo;
      }
      if (e.abs() > .12) {
        // Aprieta los dientes y bota el aire al pegar.
        gesto = Gesto.esfuerzo;
        boca = .06 + (g.volado || g == Golpe.overhead ? .42 : .22) * k;
        dolor = .35 * k;
      }
    }

    // Esquiva.
    if (b.accion == Accion.esquiva) {
      final k = sin((b.tAccion / durEsquiva).clamp(0.0, 1.0) * pi);
      final kk = pow(k, .7).toDouble();
      switch (b.esquiva) {
        case Esquiva.izquierda || Esquiva.derecha:
          final l = b.esquiva == Esquiva.izquierda ? -1 : 1;
          corre += l * .20 * kk;
          lado += l * .42 * kk;
          agacha += .11 * kk;
          frente += .10 * kk;
        case Esquiva.abajo:
          agacha += .33 * kk;
          frente += .28 * kk;
          cabezaBaja -= .10 * kk;
        case Esquiva.atras:
          frente -= .40 * kk;
          cabezaBaja += .14 * kk;
      }
      final m = V3(corre * s * .9 + sin(lado) * .5 * s, -agacha * .85 * s + .05, sin(frente - .17) * .55 * s);
      gi = gi + m;
      gd = gd + m;
    } else if (g == null) {
      gi = gi + V3(corre, 0, 0);
      gd = gd + V3(corre, 0, 0);
    }

    // Sacudida de un golpe recibido.
    final dura = .45 + .30 * b.fuerzaSacudida + (b.golpeSacudida.volado ? .30 : (b.golpeSacudida.patada ? .22 : 0));
    if (b.tSacudida < dura) {
      final t = b.tSacudida / dura;
      final k = (t < .07 ? t / .07 : pow(1 - (t - .07) / .93, 1.7).toDouble()) * b.fuerzaSacudida * 1.18;
      final h = b.golpeSacudida, l = h.izquierda ? 1.0 : -1.0;
      if (h.patada) {
        // Lo mueve entero: el cuerpo sale hacia atrás y da un paso para no caerse.
        retro = (h == Golpe.circular ? .14 : .20) * k;
        pasoAtras = sin(min(1, t / .55) * pi) * min(1, b.fuerzaSacudida);
        final abre = .55 * k;
        gi = gi + g3(-.10, -.16, .02) * abre;
        gd = gd + g3(.12, -.18, .02) * abre;
        if (b.sacudidaCuerpo && h.deLado) {
          // Se dobla sobre el costado golpeado.
          lado -= l * .34 * k;
          frente += .26 * k;
          torsion += l * .34 * k;
          cintura += l * .22 * k;
          agacha += .07 * k;
          cabezaBaja += .20 * k;
        } else if (b.sacudidaCuerpo) {
          // Se cierra como una navaja, con la cadera atrás.
          frente += .56 * k;
          agacha += .09 * k;
          cabezaBaja += .26 * k;
        } else if (h.deLado) {
          cabezaGiro += l * .95 * k;
          cabezaLado += l * .38 * k;
          lado += l * .30 * k;
          frente -= .16 * k;
          torsion += l * .42 * k;
          cintura += l * .20 * k;
        } else {
          cabezaBaja -= .62 * k;
          frente -= .46 * k;
          agacha += .04 * k;
        }
      } else if (b.sacudidaCuerpo) {
        frente += .34 * k;
        agacha += .08 * k;
        cabezaBaja += .22 * k;
      } else if (h == Golpe.upper) {
        cabezaBaja -= .72 * k;
        frente -= .26 * k;
        agacha -= .03 * k;
      } else if (h.volado) {
        // La cabeza sale volando y el cuerpo se va detrás.
        cabezaGiro += l * .95 * k;
        cabezaBaja -= .40 * k;
        cabezaLado += l * .34 * k;
        frente -= .34 * k;
        lado += l * .22 * k;
        torsion += l * .40 * k;
        cintura += l * .18 * k;
        agacha += .05 * k;
      } else if (h.deLado) {
        cabezaGiro += l * .85 * k;
        cabezaLado += l * .30 * k;
        lado += l * .16 * k;
        torsion += l * .30 * k;
        cintura += l * .12 * k;
      } else {
        cabezaBaja -= .42 * k;
        cabezaGiro += l * .18 * k;
        frente -= .20 * k;
      }
      final duro = b.fuerzaSacudida.clamp(0.0, 1.0);
      if (k > .22) gesto = Gesto.dolor;
      dolor = max(dolor, 1.1 * k);
      // Al cuerpo se le va el aire de golpe; a la cara, la boca se afloja con el impacto.
      boca = max(boca, b.sacudidaCuerpo ? 1.05 * pow(k, .6) : (h == Golpe.upper ? .25 : .62) * k);
      if (!b.sacudidaCuerpo) {
        final p = campana(b.tSacudida - .045, .045) * (.35 + .75 * duro) * (h.deLado ? 1 : .55);
        h.izquierda ? hundeD = p : hundeI = p;
      }
    } else if (b.tSacudida < dura + .9 * b.fuerzaSacudida && b.fuerzaSacudida > .55 && g == null) {
      // Un golpe duro sigue doliendo un rato.
      final k = 1 - (b.tSacudida - dura) / (.9 * b.fuerzaSacudida);
      dolor = max(dolor, .6 * k);
      boca = max(boca, (b.sacudidaCuerpo ? .60 : .30) * k);
      if (gesto != Gesto.parpadeo) gesto = Gesto.cansado;
    }

    // Aturdido: se tambalea con las manos caídas.
    if (b.accion == Accion.aturdido) {
      final k = sin((b.tAccion / durAturdido).clamp(0.0, 1.0) * pi);
      lado += .20 * sin(_t * 5) * k;
      frente += .12 * sin(_t * 3.7) * k;
      agacha += .08 * k;
      cabezaLado += .25 * sin(_t * 4.1) * k;
      gi = gi + g3(-.05, -.26, -.05) * k;
      gd = gd + g3(.07, -.30, -.02) * k;
      if (gesto != Gesto.dolor) gesto = _parpadeo < 0 ? Gesto.parpadeo : Gesto.ido;
      boca = max(boca, .55 * k + .10 * sin(_t * 5));
    }

    // El abrazo: abre los brazos, se echa encima y los cierra por detrás del otro, con la cabeza en
    // su hombro. El abrazado queda con los brazos atrapados, forcejeando.
    if (_busca > .01) {
      final dx = otro.x - b.x, dz = otro.z - b.z, lejos = min(sqrt(dx * dx + dz * dz) + .10, b.p.alcance * .80), alto = otro.p.ojos - .34;
      V3 mano(double l) => V3.mezcla(V3(l * .36 * s, b.p.ojos - .26, .42 * s), V3(l * .13, alto - l * .06, lejos), _abraza);
      gi = V3.mezcla(gi, mano(-1), _busca);
      gd = V3.mezcla(gd, mano(1), _busca);
      ci = V3.mezcla(ci, const V3(-1, -.25, -.1), _busca);
      cd = V3.mezcla(cd, const V3(1, -.25, -.1), _busca);
      torsion *= 1 - _busca;
      cintura *= 1 - _busca;
      frente += .10 * _busca;
      corre += .07 * _abraza;
      lado += .10 * _abraza;
      cabezaLado += .26 * _abraza;
      cabezaBaja += .12 * _abraza;
      if (gesto != Gesto.parpadeo) gesto = Gesto.cansado;
    }
    if (_sujeto > .01) {
      final k = _sujeto, forcejea = .035 * sin(_t * 9);
      gi = V3.mezcla(gi, g3(-.33, 1.12 + forcejea, .16), k);
      gd = V3.mezcla(gd, g3(.33, 1.12 - forcejea, .16), k);
      ci = V3.mezcla(ci, const V3(-1, -.3, -.6), k);
      cd = V3.mezcla(cd, const V3(1, -.3, -.6), k);
      torsion = torsion * (1 - k) + forcejea * 2;
      frente -= .06 * k;
      corre += .07 * k;
      lado += .08 * k;
      cabezaLado += .18 * k;
      if (gesto != Gesto.parpadeo) gesto = Gesto.esfuerzo;
    }

    // El que ganó levanta los brazos.
    if (_celebra > .01) {
      final k = _celebra, ola = .05 * sin(_t * 6);
      gi = V3.mezcla(gi, g3(-.34, 1.98 + ola, .06), k);
      gd = V3.mezcla(gd, g3(.34, 1.98 - ola, .06), k);
      ci = V3.mezcla(ci, const V3(-1, -.1, -.2), k);
      cd = V3.mezcla(cd, const V3(1, -.1, -.2), k);
      torsion *= 1 - k;
      cintura *= 1 - k;
      frente *= 1 - k;
    }

    // En la lona.
    if (_cae > 0) {
      final k = suave(0, .8, _cae);
      gi = V3.mezcla(gi, g3(-.62, 1.10, .10), k);
      gd = V3.mezcla(gd, g3(.58, 1.02, .12), k);
      ci = V3.mezcla(ci, const V3(-.3, -.4, -1), k);
      cd = V3.mezcla(cd, const V3(.3, -.4, -1), k);
      torsion *= 1 - k;
      cintura *= 1 - k;
      frente *= 1 - k;
      agacha = agacha * (1 - k) + .05 * k;
      cabezaGiro += .35 * k;
      if (_cae > .25) gesto = Gesto.dolor;
      boca = max(boca, (.55 + .12 * sin(_t * 4)) * k);
      if (_cae > .25 && (b.accion == Accion.ko || b.levanta < .5)) gesto = k > .9 ? Gesto.parpadeo : Gesto.ido;
    }

    _boca = hacia(_boca, boca, 26);
    _dolor = hacia(_dolor, dolor, 22);
    // La hinchazón aparece cuando ya lleva bastante castigo en el mismo sitio.
    final w = q.muecas;
    w[Mueca.boca.index] = _boca.clamp(0.0, 1.1);
    w[Mueca.dolor.index] = _dolor.clamp(0.0, 1.0);
    for (final (i, m) in const [(0, Mueca.hinchaD), (1, Mueca.hinchaI), (2, Mueca.hinchaBoca)]) {
      w[m.index] = suave(.12, 1, b.marcas[i]);
    }
    w[Mueca.hundeD.index] = hundeD;
    w[Mueca.hundeI.index] = hundeI;
    for (var i = 0; i < 3; i++) {
      w[Mueca.values.length + i] = suave(.10, 1, b.marcas[3 + i]);
    }

    // Pies: un paso corto cada vez, sin cruzarse.
    final amp = (.075 + .028 * v) * _anda * (1 - _cae);
    final nx = v > .01 ? _vx / v : 0.0, nz = v > .01 ? _vz / v : 0.0;
    final p1 = sin(_paso), p2 = sin(_paso + pi);
    q
      ..pieI = V3(-.12 + nx * amp * p1, .055 * _anda * max(0, cos(_paso)), .20 + nz * amp * p1)
      ..pieD = V3(.15 + nx * amp * p2, .055 * _anda * max(0, cos(_paso + pi)), -.20 + nz * amp * p2)
      ..taconD = .22 + .12 * bote;
    if (g != null && !g.patada && !g.izquierda) q.taconD += .45 * max(0, salida(g, b.tGolpe));

    q
      ..pata = 0
      ..taconI = 0
      ..empuja = empuja
      ..abreCadera = abreCadera
      ..echa = echa
      ..sueltaI = brazos?.$1 ?? 0
      ..sueltaD = brazos?.$4 ?? 0;
    if (brazos case final v?) {
      q
        ..brazoI = v.$2
        ..poloI = v.$3
        ..brazoD = v.$5
        ..poloD = v.$6;
    }
    if (pasoAtras > 0) {
      // El pie de atrás busca apoyo y el de adelante se arrastra.
      q
        ..pieD = q.pieD + V3(.02, .08, -.15) * pasoAtras
        ..pieI = q.pieI + V3(0, .02, .09) * pasoAtras;
    }
    if (g != null && blancoPie != null && _cae < .01) {
      final e = salida(g, b.tGolpe), k = max(0.0, e), izq = g.izquierda;
      final p0 = izq ? q.pieI : q.pieD, tacon = izq ? 0.0 : q.taconD;
      final r = caminoPie(g, e, b.tGolpe, V3(p0.x, p0.y + .088 + tacon * .06, p0.z) * s, blancoPie);
      final pie = V3(r.pie.x / s, r.pie.y / s - .088 - tacon * .06, r.pie.z / s);
      q
        ..pata = suave(0, .30, k)
        ..pataIzq = izq
        ..rodilla = r.rodilla
        ..punta = g.deLado ? 1.05 * suave(.2, .9, k) : .10
        // El de apoyo pivotea para abrir la cadera.
        ..pivote = (g.deLado ? -1.95 : (izq ? .35 : -.35)) * k;
      if (izq) {
        q.pieI = pie;
      } else {
        q.pieD = pie;
        // La de adelante: en el salto se recoge; si no, se empina sobre la punta, debajo de la cadera.
        final salta = g == Golpe.salto;
        q
          ..pieI = V3(-.12 + (salta ? 0 : .07) * k, q.pieI.y * (1 - q.pata) + (salta ? .38 : 0) * k, .20 - (salta ? .36 : .12) * k)
          ..taconI = .35 * k;
      }
    }

    if (b.p.rostro.trenza && dt > 0) {
      // Se queda atrás cuando el cuerpo arranca y sigue de largo cuando se detiene, como un péndulo.
      final bx = corre + lado * .45 + torsion * .22 + cabezaGiro * .10, bz = frente * .45 - cabezaBaja * .10;
      final ax = -((bx - _bx) / dt).clamp(-3.0, 3.0) * 3.2, az = -((bz - _bz) / dt).clamp(-3.0, 3.0) * 3.2;
      _bx = bx;
      _bz = bz;
      // En pasos cortos: en un teléfono lento no se dispara.
      final n = (dt / .012).ceil(), h = dt / n;
      for (var i = 0; i < n; i++) {
        _tvx += (ax - 95 * _tx - 7 * _tvx) * h;
        _tvz += (az - 95 * _tz - 7 * _tvz) * h;
        _tx += _tvx * h;
        _tz += _tvz * h;
      }
      q
        ..trenzaX = _tx.clamp(-.10, .10)
        ..trenzaZ = _tz.abs().clamp(0.0, .10);
    }
    q
      ..x = b.x + sg * (zancada - retro)
      ..z = b.z + cg * (zancada - retro)
      ..giro = b.giro
      ..agacha = agacha
      ..corre = corre
      ..frente = frente
      ..lado = lado
      ..torsion = torsion
      ..cintura = cintura
      ..cabezaBaja = cabezaBaja
      ..cabezaGiro = cabezaGiro
      ..cabezaLado = cabezaLado
      ..manoI = gi
      ..manoD = gd
      ..codoI = ci
      ..codoD = cd
      ..caida = suave(0, 1, _cae) * .999
      ..gesto = gesto;
  }
}
