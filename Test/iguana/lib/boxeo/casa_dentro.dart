/// La planta baja de La Casa por dentro, según las fotos de "casa 3d/segunda parte": el comedor y la sala, la cocina,
/// el primer cuarto y la oficina con cama. Las mismas medidas las usan las reglas y el dibujo. Ejes y unidades, los
/// de casa_mapa.dart.
///
/// Se entra por la puerta marrón del garage, hacia la izquierda: ahí está el comedor, con su ventana al porche, y
/// seguido la sala. Pasando el mueble de los nichos se abre la cocina, que queda detrás de la pared del fondo del
/// garage. El mesón blanco y negro es el hoyo del garage visto desde adentro.
library;

import 'dart:math';

import 'motor3d.dart';

/// La pared de la puerta marrón (de la sala, y de los cuartos), por dentro y por fuera; y las otras paredes.
const dxPared0 = -1.05, dxPared1 = -.90, dzCom = 8.35, dzSala = 11.35, dzTele0 = 14.85, dzTele1 = 15.0;

/// Por dentro es más ancha de lo que se ve por fuera: con las medidas de verdad quedaba estrecha para pelear. Pasada la
/// fachada de los vecinos ([dzAncho] a la izquierda y [dzSala] a la derecha), las paredes se corren hacia lo de ellos, que
/// está cerrado: desde la calle no se nota. Hasta el techo de abajo; arriba la casa sigue del ancho de siempre.
const dxIzq = -5.10, dxDer = 4.85, dzAncho = 10.60;

/// El mueble de los nichos, el paso a la cocina y el murito.
const dzNicho = 12.15, dzMurito = 14.25, dyMurito = .98;

/// El fondo de la cocina, el pasillito y la pared del espejo.
const dzCocina = 18.60, dzCuarto = 18.75, dxPasillo = .70, dxOficina = .85, dzEspejo = 19.90, dzNicho0 = 20.05, dzFondo = 23.25;

/// El hoyo del garage (y el mesón que lo tapa por dentro).
const hoyoX0 = .0, hoyoX1 = 2.05, hoyoY = 1.0, hoyoZ = 11.95;
const mesonX0 = -.35, mesonX1 = 3.35, mesonY = 1.12, mesonZ = 12.05;

/// Las camas: el colchón queda a esta altura, y se suben de un paso.
const dyCama = .68, pasoCama = .60;
const camaA = (x0: -5.05, x1: -2.65, z0: 16.50, z1: 18.55), camaB = (x0: -.85, x1: 1.65, z0: 21.10, z1: 23.20);

/// Los muebles.
/// El sofá, cortado de lado: del faldón de adelante al asiento, y del respaldo inclinado a la espalda. Cuánto se mete y a
/// qué altura.
const perfilSofa = <(double, double)>[
  (.05, .22), (.01, .30), (.0, .41), (.03, .50), (.10, .555), (.30, .575), (.55, .55), // el asiento
  (.60, .61), (.65, .80), (.69, .95), (.73, 1.02), (.78, 1.045), (.825, 1.0), (.85, .86), (.85, .22), // el respaldo
];

/// El brazo, cortado de frente.
const perfilBrazo = <(double, double)>[(.02, .25), (-.02, .40), (-.012, .56), (.035, .65), (.11, .685), (.185, .66), (.225, .60), (.23, .54)];

/// Lo que mide el perfil estirado, hasta cada punto.
List<double> estirado(List<(double, double)> p) {
  final l = [0.0];
  for (var i = 1; i < p.length; i++) {
    final a = p[i].$1 - p[i - 1].$1, b = p[i].$2 - p[i - 1].$2;
    l.add(l.last + sqrt(a * a + b * b));
  }
  return l;
}

const mesaCom = (x0: -3.70, x1: -2.50, z0: 10.45, z1: 12.25, y: .92);
const sofaA = (x0: 2.35, x1: 4.85, z0: 14.30, z1: 15.15), sofaB = (x0: 4.05, x1: 4.85, z0: 12.25, z1: 14.30);
const barra = (x0: 2.55, x1: 4.85, z0: 15.15, z1: 15.75, y: 1.08);
const columna = (x0: 3.02, x1: 3.30, z0: 15.30, z1: 15.58);
const nevera = (x0: 1.02, x1: 1.90, z0: 17.82, z1: 18.60, y: 2.32);
const mesonC = (x0: 1.90, x1: 4.85, z0: 18.0, z1: 18.60, y: 1.05), mesonD = (x0: 4.25, x1: 4.85, z0: 15.75, z1: 18.0, y: 1.05);
const cocinaZ0 = 16.65, cocinaZ1 = 17.30;
const enfriador = (x0: -.82, x1: -.46, z0: 11.37, z1: 11.75);
const banquito = (x0: 3.45, x1: 3.79, z0: 11.50, z1: 11.82), bancoAmarillo = (x0: -2.30, x1: -1.96, z0: 14.45, z1: 14.79);
const estante = (x0: -1.38, x1: -1.05, z0: 17.55, z1: 18.50, y: 1.95);
const gavetero = (x0: -5.06, x1: -4.60, z0: 15.04, z1: 15.56, y: 1.25);
const escaparate = (x0: 2.52, x1: 4.40, z0: 18.75, z1: 19.50, y: 2.36);

/// Por dentro del escaparate, de lado a lado y desde la tabla del fondo: caben los hombros de quien se esconde.
const closetX0 = 3.12, closetX1 = 4.36, closetZ0 = 18.78, closetAlto = 2.24;

/// El baño, detrás de la pared del fondo de la oficina: por dentro, su puerta, y la división de la ducha (el vidrio fijo va
/// de [duchaMedio] al fondo; el que rueda, del otro lado). Un poco más grande que el de verdad, para poder moverse.
const dzBano = 23.40, banoX0 = 1.85, banoX1 = 5.05, banoZ1 = 25.75, banoPuerta0 = 2.60, banoPuerta1 = 3.45;
const duchaX0 = 3.92, duchaX1 = 3.98, duchaMedio = 24.55, duchaAlto = 2.08;
const lavamanos = (x0: 1.98, x1: 2.52, z0: 25.30, y: .97), poceta = (x0: 3.10, x1: 3.52, z0: 25.03);
const escritorio = (x0: 4.17, x1: 4.85, z0: 20.05, z1: 21.85, y: .90);
const silla = (x0: 3.80, x1: 4.20, z0: 20.73, z1: 21.17);
const ventilador = (x0: 4.20, x1: 4.72, z0: 22.67, z1: 23.17);
const papelera = (x0: .71, x1: .99, z0: 18.26, z1: 18.54);
const cornetaX = -3.62, cornetaZ = 8.75, mataX = -1.32, mataZ = 8.62;

/// Una puerta que se abre y se cierra: el hueco, dónde tiene las bisagras y hacia dónde queda la hoja al abrirla. La
/// pared va a lo largo de la casa (por x fijo) o, [aLoAncho], de lado a lado (por z fijo).
class Puerta {
  const Puerta(this.x0, this.x1, this.z0, this.z1, {required this.bisagraFin, required this.haciaMas, required this.abre, this.aLoAncho = false, this.corre = false, this.doble = false, this.alto = altoPuerta});
  final double x0, x1, z0, z1, alto;
  final bool aLoAncho;

  /// Las bisagras están del lado de z1 (o de x1).
  final bool bisagraFin;

  /// Se abre hacia +x (o hacia +z).
  final bool haciaMas;

  /// Es de las que ruedan: no gira, se corre hacia z1 detrás del vidrio fijo.
  final bool corre;

  /// Son dos hojas, cada una con las bisagras de su lado.
  final bool doble;

  /// Cuánto gira (rad).
  final double abre;
  double get cx => (x0 + x1) / 2;
  double get cz => (z0 + z1) / 2;
}

const altoPuerta = 2.30;

/// La marrón de la entrada, la del primer cuarto, la de la oficina, la del baño, la rodante de la ducha y las del closet.
/// El orden es el de la red.
const puertasCasa = [
  Puerta(dxPared0, dxPared1, 8.90, 9.90, bisagraFin: true, haciaMas: false, abre: 3.05),
  Puerta(dxPared0, dxPared1, 15.15, 16.10, bisagraFin: false, haciaMas: false, abre: 1.62),
  Puerta(dxPasillo, dxOficina, 18.92, 19.85, bisagraFin: false, haciaMas: true, abre: 1.62),
  Puerta(banoPuerta0, banoPuerta1, dzFondo, dzBano, aLoAncho: true, bisagraFin: false, haciaMas: true, abre: 1.66),
  Puerta(duchaX0, duchaX1, dzBano, duchaMedio, corre: true, bisagraFin: false, haciaMas: true, abre: 0, alto: duchaAlto),
  Puerta(closetX0, closetX1, 19.46, 19.50, aLoAncho: true, doble: true, bisagraFin: false, haciaMas: true, abre: 1.75, alto: closetAlto),
];
const puertaDucha = 4, puertaCloset = 5;

/// Los pasos que se ven mientras gira la hoja: 0 es cerrada y este, abierta.
const pasosHoja = 5;

/// Está metido en el closet.
bool enElCloset(double x, double z, double y) => y < 1 && x > closetX0 - .05 && x < closetX1 + .05 && z > closetZ0 - .05 && z < 19.48;

/// Está dentro de la casa (planta baja).
bool dentroDeCasa(V3 p) =>
    p.y < 2.8 &&
    p.x > (p.z > dzAncho ? dxIzq - .1 : -4.1) &&
    p.x < (p.z > dzFondo ? banoX1 : dxDer) + .05 &&
    p.z < (p.x > banoX0 - .05 ? banoZ1 : dzFondo) + .1 &&
    (p.x < -.975 ? p.z > 8.275 : p.z > 11.275 && !(p.x > hoyoX0 && p.x < hoyoX1 && p.y < hoyoY && p.z < hoyoZ + .03));
