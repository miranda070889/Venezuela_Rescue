/// La Casa por dentro: dónde hay paredes, a qué altura está cada piso y por dónde se pasa de un sitio a otro. Lo
/// usan las reglas (combate_casa.dart), la cámara y el dibujo (casa.dart), así que las medidas están una sola vez.
///
/// Vista desde la calle: +z entra a la casa y +x va hacia la derecha. Medidas en metros.
///
/// - Planta baja: la calle, el garage (a la derecha) y el porche de la ventana (a la izquierda). La puerta marrón
///   está en la pared izquierda del garage y da a la casa por dentro (ver casa_dentro.dart).
/// - La escalera sube pegada a la pared derecha, de la calle hacia el fondo.
/// - Primer piso: el salón al frente; el pasillo sigue por la derecha hasta el lavadero (cerrado con su reja: ídem);
///   el patio, detrás del salón, es un techo inclinado; y La Placa es el techo del cuarto de atrás.
library;

import 'dart:math';

import 'casa_barrio.dart';
import 'casa_dentro.dart';
import 'macizo.dart';
import 'motor3d.dart';

export 'casa_barrio.dart';
export 'casa_dentro.dart';
export 'macizo.dart';

// --- Las medidas ------------------------------------------------------------------------------------------

/// De izquierda a derecha: el muro izquierdo, el murito del salón (y la reja del pasillo) y el muro derecho.
const cxIzqF = -4.15, cxIzq = -4.0, cxMed0 = 2.40, cxMed1 = 2.52, cxDer = 3.75, cxDerF = 3.90;

/// De la calle hacia el fondo: la fachada, la pared turquesa, la del cuarto de atrás y el final de la placa.
const czFuera = 6.30, czDentro = 6.45, czTurq0 = 10.85, czTurq1 = 11.0, czAtras0 = 16.20, czAtras1 = 16.35, czLava = 19.4, czFin = 23.4;

/// Las alturas: el garage, el primer piso y la placa; y los techos.
const cyGarage = .15, cyAlto = 2.95, cyPlaca = 5.20, cyTechoG = 2.75, cyTechoS = 5.35, cyTechoP = 5.02, cyAzotea = 5.55;

/// El garage: el hueco de la entrada, la esquina de la puerta marrón y la pared del fondo.
const cxEntra0 = -.55, cxEntra1 = 2.46, cxPuerta = -.90, czPorche = 8.20, czGarage = 11.20, cyEntra = 2.60;

/// La escalera: el banco, el descanso, y dónde empieza y termina de subir.
const cyBanco = .42, cyDescanso = .62, czBanco = 7.35, czEsc0 = 7.30, czEsc1 = 9.90, escalonesCasa = 11;

/// El patio: a cuánto queda contra el pasillo (lo más bajo) y contra el muro beige. De ahí a la placa hay 1,25 m: los
/// 70 cm de verdad se veían muy bajitos al lado de un peleador.
const cyPatio0 = 2.78, cyPatio1 = 3.95;
double patioEn(double x) => cyPatio0 + (cxMed0 - x) / (cxMed0 - cxIzq) * (cyPatio1 - cyPatio0);

/// La puerta del pasillo al patio.
const czPasa0 = 15.10, czPasa1 = 16.05, cyPasa = 4.95;

/// El alero de la placa, por dónde se trepa (al lado del aire), y hasta dónde llega el muro beige: de punta a punta de la placa.
const czAlero = 15.90, cxTrepa0 = -3.95, cxTrepa1 = -1.85, czMuro = czFin, cyMuro = 6.35;

/// Lo que ocupa un peleador.
const radioCuerpo = .30;

// --- Lo macizo ---------------------------------------------------------------------------------------------

const _huella = (czEsc1 - czEsc0) / escalonesCasa, _contra = (cyAlto - cyDescanso) / escalonesCasa;

final List<Macizo> macizosCasa = [
  // Las calles, con todas sus casas (ver casa_barrio.dart).
  ...barrio.macizos,

  // La fachada de abajo: la ventana del porche y la entrada.
  const Macizo(cxIzqF, -3.35, -1, cyAlto, czFuera, czDentro),
  const Macizo(-3.35, -.80, -1, 1.10, czFuera, czDentro),
  const Macizo(-3.35, -.80, 1.10, 2.10, czFuera, czDentro, reja: true),
  const Macizo(-3.35, -.80, 2.10, cyAlto, czFuera, czDentro),
  const Macizo(-.80, cxEntra0, -1, cyAlto, czFuera, czDentro),
  const Macizo(cxEntra0, 3.45, cyEntra, cyAlto, czFuera, czDentro),
  const Macizo(cxEntra1, 3.45, -1, cyDescanso, czFuera, czDentro),
  const Macizo(cxEntra1, 3.45, cyDescanso, cyEntra, czFuera, czDentro, reja: true),
  const Macizo(3.45, cxDerF, -1, cyAlto, czFuera, czDentro),
  // La de arriba: el murito amarillo y las rejas de las ventanas.
  const Macizo(cxIzqF, cxDerF, cyAlto, 3.85, czFuera, czDentro),
  const Macizo(cxIzqF, cxDerF, 3.85, 5.10, czFuera, czDentro, reja: true),
  const Macizo(cxIzqF, cxDerF, 5.10, cyAzotea, czFuera, czDentro),

  // Los muros de los lados.
  const Macizo(cxIzqF, cxIzq, -1, cyAzotea, czFuera, dzAncho),
  const Macizo(cxIzqF, cxIzq, cyTechoG, cyAzotea, dzAncho, czTurq1),
  const Macizo(cxIzqF, cxIzq, cyTechoG, cyMuro, czTurq1, czMuro),
  const Macizo(cxDer, cxDerF, -1, cyPlaca, czFuera, dzSala),
  const Macizo(cxDer, cxDerF, cyTechoG, cyPlaca, dzSala, czFin),

  // Lo de abajo: la casa por dentro, y lo que todavía no se recorre.
  ..._macizosDentro,
  ..._macizosCerrados,
  // El aire del rincón, y debajo de la escalera.
  const Macizo(-.88, -.02, cyGarage, .88, 10.72, czGarage),
  const Macizo(cxMed0, cxMed1, cyGarage, cyTechoG, czEsc0 + .12, czEsc1, reja: true),
  const Macizo(1.98, cxMed0, cyBanco - .09, cyBanco, 6.50, czBanco),
  const Macizo(cxMed0, cxDer, cyDescanso - .10, cyDescanso, czDentro, czEsc0),
  // (Un poco por debajo de la rampa que se pisa: así el escalón de adelante no frena al que sube.)
  for (var i = 0; i < escalonesCasa; i++) Macizo(cxMed1, cxDer, cyDescanso + i * _contra - .18, cyDescanso + i * _contra, czEsc0 + i * _huella, czEsc0 + (i + 1) * _huella),

  // El piso del salón y del pasillo.
  const Macizo(cxIzqF, cxMed1, cyTechoG, cyAlto, czDentro, czGarage),
  const Macizo(cxMed1, cxDer, cyTechoG, cyAlto, czEsc1, czAtras1),
  // El murito que separa el salón de la escalera.
  const Macizo(cxMed0, cxMed1, cyTechoG, 3.85, czDentro, czEsc1),
  // La pared turquesa, y la del pasillo: abajo de bloque, arriba la reja blanca.
  const Macizo(cxIzqF, cxMed1, cyTechoG, cyTechoS, czTurq0, czTurq1),
  const Macizo(cxMed0, cxMed1, cyTechoG, 3.85, czTurq1, czPasa0),
  const Macizo(cxMed0, cxMed1, 3.85, cyTechoP, czTurq1, czPasa0, reja: true),
  const Macizo(cxMed0, cxMed1, cyPasa, cyTechoP, czPasa0, czPasa1),
  const Macizo(cxMed0, cxMed1, cyTechoG, cyTechoP, czPasa1, czAtras1),
  // El techo del salón y el del pasillo.
  const Macizo(cxIzqF, cxDerF, cyTechoS, cyAzotea, czFuera, czTurq1),
  const Macizo(cxMed0, cxDerF, cyTechoP, cyPlaca, czTurq1, czAlero),

  // El cuarto de atrás y el lavadero, con la placa encima.
  const Macizo(cxIzqF, -.75, cyTechoG, cyTechoP, czAtras0, czLava),
  const Macizo(-.75, cxMed0, cyTechoG, cyTechoP, czAtras0, czAtras1, reja: true),
  const Macizo(cxMed0, cxDer, cyTechoG, cyTechoP, czAtras0, czAtras1, reja: true),
  const Macizo(cxIzqF, cxDerF, cyTechoG, cyTechoP, czLava, czFin),
  const Macizo(cxIzqF, cxDerF, cyTechoP, cyPlaca, czAlero, czFin),
  // Debajo del alero no se mete nadie: el piso va subiendo y a mitad de camino ya no se cabe de pie.
  const Macizo(cxIzq, cxMed0, cyAlto - .2, cyTechoP, czAlero, czAtras0, nada: true),
  // El aire de la placa y la chimenea, y sus orillas: por ahora de ahí solo se baja al patio.
  const Macizo(-1.72, -.92, cyPlaca, 5.95, 16.05, 16.42),
  const Macizo(2.52, 3.28, cyPlaca, 5.80, 22.50, 23.26),
  const Macizo(cxDer - .25, cxDerF + 1, cyPlaca, 9, czTurq1, czFin + 1, nada: true),
  const Macizo(cxMed0 - .2, cxDerF, cyPlaca, 9, czTurq1, czAlero + .15, nada: true, ojo: true),
  const Macizo(cxIzqF - 1, cxDerF + 1, cyPlaca, 9, czFin - .15, czFin + 1, nada: true),
  const Macizo(cxIzqF - 1, cxIzq, cyMuro, 9, czTurq1, czFin + 1, nada: true, ojo: true),
  const Macizo(cxIzqF - 1, cxIzq, cyPlaca, 9, czMuro, czFin + 1, nada: true),
];

/// Las paredes y los muebles de la planta baja.
final _macizosDentro = [
  // El techo, de punta a punta: sin él la cámara se salía hacia el patio y se veía el segundo piso desde abajo.
  const Macizo(dxIzq, dxPared1, cyTechoG, cyTechoG + .02, dzCom, czFin),
  const Macizo(dxPared1, dxDer, cyTechoG, cyTechoG + .02, dzSala, czFin),
  // El frente del comedor y la pared de la puerta marrón, con sus huecos.
  const Macizo(cxIzqF, dxPared1, -1, cyTechoG, czPorche, dzCom),
  const Macizo(dxPared0, dxPared1, -1, cyTechoG, dzCom, 8.90),
  const Macizo(dxPared0, dxPared1, -1, cyTechoG, 9.90, dzSala),
  for (final p in puertasCasa) if (p.alto == altoPuerta) Macizo(p.x0, p.x1, altoPuerta, cyTechoG, p.z0, p.z1),
  // Por los nichos se ve, pero no se pega.
  const Macizo(dxPared0, dxPared1, -1, .55, dzSala, dzNicho),
  const Macizo(dxPared0, dxPared1, .55, 2.40, dzSala, dzNicho, reja: true),
  const Macizo(dxPared0, dxPared1, 2.40, cyTechoG, dzSala, dzNicho),
  const Macizo(dxPared0, dxPared1, -1, dyMurito, dzMurito, dzTele0),
  const Macizo(dxIzq, dxPared1, -1, cyTechoG, dzTele0, dzTele1),
  const Macizo(dxPared0, dxPared1, -1, cyTechoG, dzTele1, 15.15),
  const Macizo(dxPared0, dxPared1, -1, cyTechoG, 16.10, dzCuarto),
  // El fondo del garage, con el hoyo y el mesón que lo tapa.
  const Macizo(dxPared1, cxDerF, hoyoY, cyTechoG, czGarage, dzSala),
  const Macizo(dxPared1, hoyoX0, -1, hoyoY, czGarage, dzSala),
  const Macizo(hoyoX1, cxDerF, -1, hoyoY, czGarage, dzSala),
  const Macizo(mesonX0, hoyoX0, -1, mesonY, dzSala, mesonZ),
  const Macizo(hoyoX1, mesonX1, -1, mesonY, dzSala, mesonZ),
  const Macizo(mesonX0, mesonX1, hoyoY, mesonY, dzSala, mesonZ),
  const Macizo(hoyoX0, hoyoX1, -1, hoyoY, hoyoZ, mesonZ),
  // Los muebles de la sala y la cocina.
  Macizo(mesaCom.x0, mesaCom.x1, -1, mesaCom.y, mesaCom.z0, mesaCom.z1),
  const Macizo(cornetaX - .22, cornetaX + .22, -1, 1.75, cornetaZ - .2, cornetaZ + .2),
  Macizo(enfriador.x0, enfriador.x1, -1, 1.5, enfriador.z0, enfriador.z1),
  Macizo(bancoAmarillo.x0, bancoAmarillo.x1, -1, .62, bancoAmarillo.z0, bancoAmarillo.z1),
  Macizo(banquito.x0, banquito.x1, -1, .85, banquito.z0, banquito.z1),
  Macizo(sofaA.x0, sofaA.x1, -1, .60, sofaA.z0, sofaA.z1),
  Macizo(sofaA.x0, sofaA.x1, -1, 1.02, sofaA.z1 - .24, sofaA.z1),
  Macizo(sofaB.x0, sofaB.x1, -1, .60, sofaB.z0, sofaB.z1),
  Macizo(sofaB.x1 - .24, sofaB.x1, -1, 1.02, sofaB.z0, sofaB.z1),
  Macizo(barra.x0, barra.x1, -1, barra.y, barra.z0, barra.z1),
  Macizo(columna.x0, columna.x1, -1, cyTechoG, columna.z0, columna.z1),
  Macizo(nevera.x0, nevera.x1, -1, nevera.y, nevera.z0, nevera.z1),
  Macizo(mesonC.x0, mesonC.x1, -1, mesonC.y, mesonC.z0, mesonC.z1),
  Macizo(mesonD.x0, mesonD.x1, -1, mesonD.y, mesonD.z0, mesonD.z1),
  Macizo(mesonC.x0, dxDer, 1.65, 2.35, 18.25, dzCocina),
  Macizo(papelera.x0, papelera.x1, -1, .75, papelera.z0, papelera.z1),
  // El fondo de la cocina, el pasillito y la pared del espejo.
  const Macizo(dxPasillo, dxDer, -1, cyTechoG, dzCocina, dzCuarto),
  const Macizo(dxPasillo, dxOficina, -1, cyTechoG, dzCuarto, 18.92),
  const Macizo(dxPasillo, dxOficina, -1, cyTechoG, 19.85, dzNicho0),
  const Macizo(dxPared1, dxPasillo, -1, cyTechoG, dzEspejo, dzNicho0),
  // Los cuartos.
  const Macizo(dxIzq, dxPared1, -1, cyTechoG, dzCocina, dzCuarto),
  Macizo(camaA.x0, camaA.x1, -1, dyCama, camaA.z0, camaA.z1, paso: pasoCama),
  Macizo(camaB.x0, camaB.x1, -1, dyCama, camaB.z0, camaB.z1, paso: pasoCama),
  Macizo(estante.x0, estante.x1, -1, estante.y, estante.z0, estante.z1),
  Macizo(gavetero.x0, gavetero.x1, -1, gavetero.y, gavetero.z0, gavetero.z1),
  // El escaparate: las dos puertas de la izquierda (vistas desde el cuarto) se abren y se cabe adentro; la otra, no.
  Macizo(escaparate.x0, closetX0, -1, escaparate.y, escaparate.z0, escaparate.z1),
  Macizo(closetX1, escaparate.x1, -1, escaparate.y, escaparate.z0, escaparate.z1),
  Macizo(closetX0, closetX1, -1, escaparate.y, escaparate.z0, closetZ0),
  Macizo(closetX0, closetX1, closetAlto, escaparate.y, escaparate.z0, escaparate.z1),
  // El baño: sus paredes, lo que tiene al fondo y el vidrio fijo de la ducha.
  const Macizo(dxIzq, banoPuerta0, -1, cyTechoG, dzFondo, dzBano),
  const Macizo(banoPuerta1, banoX1 + .15, -1, cyTechoG, dzFondo, dzBano),
  const Macizo(banoX0 - .15, banoX0, -1, cyTechoG, dzBano, banoZ1 + .15),
  const Macizo(banoX1, banoX1 + .15, -1, cyTechoG, dzBano, banoZ1 + .15),
  const Macizo(banoX0, banoX1, -1, cyTechoG, banoZ1, banoZ1 + .15),
  const Macizo(banoX0, banoX1, cyTechoG, cyTechoG + .02, dzFondo, banoZ1 + .15),
  const Macizo(duchaX0, duchaX1, -1, duchaAlto + .10, duchaMedio, banoZ1),
  const Macizo(duchaX0, duchaX1, duchaAlto, duchaAlto + .10, dzBano, duchaMedio),
  Macizo(lavamanos.x0, lavamanos.x1, -1, lavamanos.y, lavamanos.z0, banoZ1),
  Macizo(poceta.x0, poceta.x1, -1, .60, poceta.z0, banoZ1),
  Macizo(poceta.x0, poceta.x1, -1, 1.0, banoZ1 - .22, banoZ1),
  Macizo(escritorio.x0, escritorio.x1, -1, escritorio.y, escritorio.z0, escritorio.z1),
  Macizo(silla.x0, silla.x1, -1, 1.05, silla.z0, silla.z1),
  Macizo(ventilador.x0, ventilador.x1, -1, 1.4, ventilador.z0, ventilador.z1),
];

/// Lo que está cerrado por ahora: el día que se abra el cuarto de la izquierda del pasillito, sale de aquí.
const _macizosCerrados = [Macizo(dxIzq, dxPared1, -1, cyTechoG, dzCuarto, czFin)];

/// Cada puerta, cerrada.
final hojasCasa = [for (final p in puertasCasa) p.aLoAncho ? Macizo(p.x0, p.x1, -1, p.alto, p.z0, p.z1) : Macizo(p.x0 + (p.corre ? 0 : .03), p.x1 - (p.corre ? 0 : .03), -1, p.alto, p.z0, p.z1)];

/// Todo lo que estorba con esas puertas cerradas ([cerradas]: un bit por cada una).
List<Macizo> _con(int cerradas) => _conPuertas[cerradas] ??= [...macizosCasa, for (final (i, h) in hojasCasa.indexed) if (cerradas & 1 << i != 0) h];
final _conPuertas = <int, List<Macizo>>{};

/// Lo que hay cerca de cada cuadro de [_cuadro] metros: para caminar no hace falta revisar la casa entera.
const _cuadro = 1.5;
final _cercaDe = <int, Map<int, List<Macizo>>>{};
List<Macizo> _alrededor(double x, double z, int cerradas) {
  final i = (x / _cuadro).floor(), j = (z / _cuadro).floor();
  return (_cercaDe[cerradas] ??= {})[(i + 500) * 1000 + j + 500] ??= [
    for (final m in _con(cerradas))
      if (m.x1 > i * _cuadro - 1 && m.x0 < (i + 1) * _cuadro + 1 && m.z1 > j * _cuadro - 1 && m.z0 < (j + 1) * _cuadro + 1) m,
  ];
}

// --- El piso -----------------------------------------------------------------------------------------------

/// Un pedazo de piso: dónde está y qué tan alto es en cada punto.
class _Suelo {
  const _Suelo(this.x0, this.x1, this.z0, this.z1, this.alto, [this.paso = pasoAlto]);
  final double x0, x1, z0, z1, paso;
  final double Function(double x, double z) alto;
}

final _suelos = [
  _Suelo(-60, 60, -60, 4.3, (_, _) => 0),
  // La rampa de la entrada; a los lados, la acera.
  _Suelo(-.62, 2.60, 4.3, czFuera, (_, z) => (z - 4.3) / (czFuera - 4.3) * cyGarage),
  _Suelo(-60, -.62, 4.3, 60, (_, _) => .14),
  _Suelo(2.60, 60, 4.3, 60, (_, _) => .14),
  _Suelo(-4, cxDer, czFuera, dzFondo, (_, _) => cyGarage),
  _Suelo(dxIzq, dxDer, dzAncho, dzFondo, (_, _) => cyGarage),
  _Suelo(banoX0, banoX1, dzFondo, banoZ1, (_, _) => cyGarage),
  _Suelo(camaA.x0, camaA.x1, camaA.z0, camaA.z1, (_, _) => dyCama, pasoCama),
  _Suelo(camaB.x0, camaB.x1, camaB.z0, camaB.z1, (_, _) => dyCama, pasoCama),
  _Suelo(1.98, cxMed0, 6.50, czBanco, (_, _) => cyBanco),
  _Suelo(cxMed0, cxDer, czDentro, czEsc0, (_, _) => cyDescanso),
  _Suelo(cxMed0, cxDer, czEsc0, czEsc1, (_, z) => cyDescanso + (z - czEsc0) / (czEsc1 - czEsc0) * (cyAlto - cyDescanso)),
  _Suelo(cxIzq, cxMed0, czDentro, czTurq0, (_, _) => cyAlto),
  _Suelo(cxMed0, cxDer, czEsc1, czLava, (_, _) => cyAlto),
  _Suelo(cxIzq, cxMed0, czTurq1, czAtras0, (x, _) => patioEn(x)),
  _Suelo(cxIzqF, cxDerF, czAlero, czFin, (_, _) => cyPlaca),
  for (final (x0, x1, z0, z1, alto) in barrio.suelos) _Suelo(x0, x1, z0, z1, alto),
];

/// El piso que pisa alguien en ([x], [z]) si tiene los pies en [y]: el más alto que alcance de un paso.
double sueloCasa(double x, double z, double y) {
  var mejor = -9.0;
  for (final s in _suelos) {
    if (x < s.x0 || x > s.x1 || z < s.z0 || z > s.z1) continue;
    final a = s.alto(x, z);
    if (a <= y + s.paso && a > mejor) mejor = a;
  }
  return mejor < -8 ? 0 : mejor;
}

/// En qué piso está algo que tiene los pies en [y], para mandarlo por la red: planta baja, primer piso o placa.
int pisoDeCasa(double y) => y < 1.6 ? 0 : (y < 4.85 ? 1 : 2);

/// La altura del suelo en ([x], [z]) de ese piso.
double alturaDePiso(double x, double z, int piso) => sueloCasa(x, z, const [.9, 4.2, 6.0][piso.clamp(0, 2)]);

/// Saca de las paredes a quien está en ([x], [z]) con los pies en [y]. [cerradas], aquí y en lo que sigue: las puertas
/// que están cerradas, un bit por cada una; sin decirlo, todas abiertas.
(double, double) fueraDeParedes(double x, double z, double y, [double radio = radioCuerpo, int cerradas = 0]) {
  for (var vez = 0; vez < 3; vez++) {
    var movio = false;
    for (final m in _alrededor(x, z, cerradas)) {
      if (m.y1 <= y + m.paso || m.y0 >= y + 1.62) continue;
      final px = x.clamp(m.x0, m.x1), pz = z.clamp(m.z0, m.z1), dx = x - px, dz = z - pz, d2 = dx * dx + dz * dz;
      if (d2 >= radio * radio) continue;
      movio = true;
      if (d2 > 1e-10) {
        final d = sqrt(d2);
        x = px + dx / d * radio;
        z = pz + dz / d * radio;
      } else {
        // Quedó adentro: sale por la cara más cercana.
        final l = [x - m.x0, m.x1 - x, z - m.z0, m.z1 - z], k = l.reduce(min);
        if (k == l[0]) {
          x = m.x0 - radio;
        } else if (k == l[1]) {
          x = m.x1 + radio;
        } else if (k == l[2]) {
          z = m.z0 - radio;
        } else {
          z = m.z1 + radio;
        }
      }
    }
    if (!movio) break;
  }
  return (x, z);
}

/// Hay camino recto por el aire entre [a] y [b]. [rejas]: los barrotes también estorban (para pegar o lanzar).
bool libreCasa(V3 a, V3 b, {bool rejas = true, int cerradas = 0}) {
  for (final m in _con(cerradas)) {
    if (m.nada || (m.reja && !rejas)) continue;
    if (m.corta(a, b) != null) return false;
  }
  return true;
}

/// Hasta dónde se llega de [a] hacia [b] antes de chocar (m).
/// [camara]: es para ella (ver [Macizo.ojo]).
double hastaPared(V3 a, V3 b, {double gordo = 0, bool rejas = true, int cerradas = 0, bool camara = false}) {
  var t = 1.0;
  for (final m in _con(cerradas)) {
    if ((m.nada && !(camara && m.ojo)) || (m.reja && !rejas)) continue;
    final k = m.corta(a, b, gordo);
    if (k != null && k < t) t = k;
  }
  return (b - a).largo * t;
}

/// Se puede caminar derecho de [a] a [b] (los pies): sin paredes y sin saltos de altura.
bool caminoCasa(V3 a, V3 b) {
  final dx = b.x - a.x, dz = b.z - a.z, l = sqrt(dx * dx + dz * dz), n = max(1, (l / .15).ceil());
  var y = a.y;
  for (var i = 1; i <= n; i++) {
    final x = a.x + dx * i / n, z = a.z + dz * i / n, s = sueloCasa(x, z, y);
    final (px, pz) = fueraDeParedes(x, z, y, radioCuerpo - .06);
    if ((px - x).abs() + (pz - z).abs() > .02 || (s - y).abs() > pasoCama) return false;
    y = s;
  }
  return (y - b.y).abs() < pasoAlto;
}

// --- Por dónde se va ---------------------------------------------------------------------------------------

/// Los sitios de paso, para las máquinas. Los pies van a la altura del suelo.
final sitiosCasa = <V3>[
  for (final (x, z, piso) in const [
    (-7.5, .5, 0), (-2.0, .5, 0), (3.0, .5, 0), (8.5, .5, 0), (.9, 5.4, 0), (6.4, 7.8, 0), // la calle
    (.9, 7.4, 0), (.9, 9.6, 0), (-.1, 7.35, 0), (-3.0, 7.35, 0), // el garage y el porche
    (1.6, 6.95, 0), (3.1, 6.88, 0), (3.13, 7.5, 0), (3.13, 9.85, 1), (3.1, 10.4, 1), // la escalera
    (1.9, 10.38, 1), (-.8, 8.7, 1), (-3.0, 8.7, 1), // el salón
    (3.13, 13.0, 1), (3.1, 15.57, 1), // el pasillo
    (1.8, 15.57, 1), (-.8, 13.6, 1), (-2.9, 12.4, 1), (-2.9, 15.1, 1), // el patio
    (-2.9, 17.2, 2), (0.0, 19.6, 2), (2.2, 17.6, 2), (-2.0, 21.8, 2), (2.2, 21.8, 2), // la placa
    (3.05, 10.5, 0), (3.05, 9.5, 0), // debajo de la escalera
    (-.35, 9.4, 0), (-1.6, 9.4, 0), (-1.55, 11.4, 0), (-3.0, 13.4, 0), (-1.5, 13.1, 0), (-.35, 13.1, 0), // el comedor y la sala
    (-4.45, 11.6, 0), (-4.4, 13.3, 0), (1.2, 13.0, 0), (3.4, 13.2, 0), (.6, 15.62, 0), (.3, 17.1, 0), (1.5, 17.0, 0), (3.4, 16.9, 0), // la cocina
    (-.40, 15.62, 0), (-1.6, 15.62, 0), (-3.0, 16.0, 0), (-2.2, 17.2, 0), (-4.0, 17.7, 0), // el primer cuarto
    (-.1, 18.3, 0), (-.1, 19.38, 0), (1.35, 19.38, 0), (2.0, 19.8, 0), (3.3, 19.9, 0), (2.6, 22.2, 0), (.3, 22.2, 0), (.0, 20.55, 0), // el pasillito y la oficina
    (3.0, 22.6, 0), (3.02, 24.0, 0), (2.55, 24.6, 0), (4.5, 24.0, 0), (4.5, 25.1, 0), (3.74, 20.0, 0), (3.74, 19.14, 0), // el baño, la ducha y el closet
    // La cuadra, hacia los dos lados, y el callejón.
    (12.0, 1.5, 0), (19.0, .5, 0), (26.0, .5, 0), (12.0, 7.6, 0), (12.2, 9.0, 0), (-14.0, .5, 0), (-18.6, .0, 0), (-25.5, .5, 0), (-32.0, .5, 0), (-38.5, .5, 0), //
    (-23.0, 7.4, 0), (-20.1, 7.4, 0), (-21.5, 9.0, 0), (-29.5, 7.6, 0), (-7.5, 8.6, 0), // el garage turquesa, el jardín y el de la naranja
    (-10.1, 6.6, 0), (-10.1, 8.85, 0), (-10.45, 9.6, 0), (-10.45, 12.9, 1), // la escalera de la naranja
    (-24.3, -7.2, 0), (-26.2, -8.8, 0), // las celosías
    // La calle A.
    (-18.6, -7.2, 0), (-18.6, -14.5, 0), (-18.6, -21.5, 0), (-18.6, -28.5, 0), (-18.6, -35.5, 0), (-18.6, -42.5, 0), (-18.6, -49.5, 0), (-18.6, -55.6, 0), //
    (-22.5, -7.2, 0), (-24.9, -16.5, 0), (-25.0, -20.6, 0), (-29.5, -20.6, 0), (-24.8, -47.0, 0), (-29.6, -47.5, 0), (-29.0, -53.8, 0), // el jardín, el paso y la placita
    // La azul y verde, y el porche de las columnas.
    (-6.0, -5.2, 0), (-5.6, -7.9, 0), (-11.8, -7.9, 0), (7.9, -5.2, 0), (7.9, -8.2, 0), (5.2, -8.6, 0), (11.0, -8.2, 0), (1.0, -5.2, 0), //
    // La calle B.
    (14.7, -3.0, 0), (14.7, -7.5, 0), (14.7, -14.5, 0), (14.7, -21.5, 0), (14.7, -28.5, 0), (14.7, -35.5, 0), (14.7, -42.5, 0), (14.7, -49.5, 0), (14.7, -55.6, 0), //
    (11.0, -25.4, 0), (8.6, -25.6, 0), (8.6, -29.8, 0), (18.5, -28.2, 0), (21.9, -28.2, 0), (22.0, -31.0, 0), // el porche verde y la terraza rosada
    (23.4, -5.2, 0), (23.45, -7.0, 0), (24.4, -9.6, 0), (20.8, -9.4, 0), // las rejas negras
  ])
    V3(x, alturaDePiso(x, z, piso), z),
];

/// De qué sitio se trepa a la placa, y a cuál se llega.
const sitioTrepa = 23, sitioPlaca = 24;

/// Por cada sitio, a cuáles se va derecho desde él, y a qué distancia.
final List<List<(int, double)>> _pasos = [
  for (var i = 0; i < sitiosCasa.length; i++)
    [
      for (var j = 0; j < sitiosCasa.length; j++)
        if (i != j && (sitiosCasa[i] - sitiosCasa[j]).largo < 9 && caminoCasa(sitiosCasa[i], sitiosCasa[j])) (j, (sitiosCasa[i] - sitiosCasa[j]).largo),
      if (i == sitioTrepa) (sitioPlaca, 3.0),
      if (i == sitioPlaca) (sitioTrepa, 2.0),
    ],
];

/// El sitio de paso más cercano al que se puede ir derecho desde [p].
int sitioCerca(V3 p) {
  final l = [for (final (i, s) in sitiosCasa.indexed) ((s - p).largo + 3 * (s.y - p.y).abs(), i)]..sort((a, b) => a.$1.compareTo(b.$1));
  // El que quedó al otro lado de una pared, solo si no hay más.
  for (final (_, i) in l) {
    if (caminoCasa(p, sitiosCasa[i])) return i;
  }
  return l.first.$2;
}

/// Los sitios por los que hay que pasar para ir de [a] a [b], de primero a último.
List<int> rutaCasa(V3 a, V3 b) {
  final desde = sitioCerca(a), hasta = sitioCerca(b), n = sitiosCasa.length;
  final d = List.filled(n, double.infinity), antes = List.filled(n, -1), listo = List.filled(n, false);
  d[desde] = 0;
  for (var k = 0; k < n; k++) {
    var i = -1;
    for (var j = 0; j < n; j++) {
      if (!listo[j] && (i < 0 || d[j] < d[i])) i = j;
    }
    if (i < 0 || d[i] == double.infinity || i == hasta) break;
    listo[i] = true;
    for (final (j, l) in _pasos[i]) {
      if (d[i] + l < d[j]) {
        d[j] = d[i] + l;
        antes[j] = i;
      }
    }
  }
  if (d[hasta] == double.infinity) return [desde];
  final r = [hasta];
  while (r.first != desde) {
    r.insert(0, antes[r.first]);
  }
  return r;
}

/// Dónde puede empezar cada uno, por zonas: a cada quien le toca una distinta. El piso va de último.
const _salidas = [
  [(-6.5, .4, 0), (7.0, .6, 0)], // la calle
  [(.6, 9.4, 0), (-3.1, 7.35, 0)], // el garage y el porche
  [(-2.8, 8.7, 1), (.4, 8.2, 1)], // el salón
  [(-1.6, 13.4, 1), (3.13, 13.2, 1)], // el patio y el pasillo
  [(.6, 20.6, 2), (-1.8, 19.2, 2)], // la placa
  [(-2.8, 13.3, 0), (.6, 16.4, 0)], // la sala y la cocina
  [(-2.8, 15.9, 0), (2.5, 20.9, 0)], // los cuartos
];

/// Dónde empieza cada puesto la pelea (los demás asaltos siguen desde donde quedó cada quien). Con la misma [semilla], igual en todos los teléfonos.
List<V3> salidasCasa(int semilla) {
  final azar = Random(semilla), l = [..._salidas]..shuffle(azar);
  return [
    for (final z in l)
      () {
        final (x, y, piso) = z[azar.nextInt(z.length)];
        return V3(x, alturaDePiso(x, y, piso), y);
      }(),
  ];
}

/// Dónde salen las cajas: (x, z, piso).
const cajasCasa = [
  (-.35, 10.2, 0), (-3.5, 10.35, 1), (-3.4, 11.6, 1), (-3.3, 22.7, 2), (-4.8, 2.6, 0), //
  (1.7, 7.0, 1), (6.8, 8.6, 0), (1.7, 11.6, 1), (-3.3, 19.6, 2), (-3.5, 6.95, 0), (6.6, -3.2, 0), (-1.2, -3.4, 0), (1.8, 10.6, 0), (2.9, 17.0, 2),
  (-4.5, 13.8, 0), (3.2, 17.1, 0), (-3.9, 15.5, 0), (2.4, 22.7, 0),
  (2.2, 24.2, 0), (4.6, 25.2, 0), (-7.0, 9.7, 0), (-10.45, 13.0, 1), (-22.8, 10.0, 0), (-32.5, 7.2, 0), (-40.0, 1.5, 0), (12.6, 9.4, 0), (28.5, 1.0, 0), //
  (-27.6, -9.8, 0), (-12.4, -8.4, 0), (5.0, -9.6, 0), (21.0, -10.4, 0), (-25.2, -17.8, 0), (-30.6, -20.7, 0), (-20.4, -34.0, 0), (-27.0, -50.4, 0), //
  (8.0, -31.0, 0), (22.8, -26.0, 0), (13.0, -38.5, 0), (16.6, -52.5, 0),
];
