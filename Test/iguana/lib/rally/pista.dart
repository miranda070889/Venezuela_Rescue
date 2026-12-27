/// Las pistas: una lista de piezas que se repiten. Aquí solo hay números; el dibujo se arma por trozos en mundo.dart.
///
/// Ejes: x a la derecha, y arriba; con rumbo 0 se mira hacia -z, y el rumbo crece girando a la derecha. A lo ancho, d es
/// positivo a la derecha del centro del camino.
library;

import 'dart:math';
import 'dart:typed_data';

import 'reglas.dart';

enum Bioma { bosque, desierto, montana, rio, nieve, playa, sabana }

/// Lo que hay al lado del camino: una loma baja, una pared de roca, el vacío (siempre con valla de metal), o la arena y el mar.
enum Lado { talud, pared, caida, playa }

class Pieza {
  const Pieza(this.largo, {this.giro = 0, this.sube = 0, this.ancho = 11, this.sup, this.izq = Lado.talud, this.der = Lado.talud, this.valla = false, this.lomas = 0, this.rio = 0, this.tunel = false, this.zonas = const []});
  final double largo;

  /// Grados que dobla (a la derecha, positivo) y metros que sube.
  final double giro, sube, ancho;
  final Superficie? sup;
  final Lado izq, der;
  final bool valla;

  /// Altura de las lomas del camino (saltos y badenes).
  final double lomas;

  /// Un río que cruza: 1, se pasa por dentro (vado); 2, por un puente.
  final int rio;

  /// Bajo techo. Siempre de 11 metros de ancho, como la figura del túnel.
  final bool tunel;
  final List<Zona> zonas;
}

/// Un charco o un lodazal: [en] y [largo] a lo largo de la pieza (de 0 a 1), [d] y [ancho] a lo ancho (de -1 a 1).
class Zona {
  const Zona(this.sup, this.en, this.largo, this.d, this.ancho);
  final Superficie sup;
  final double en, largo, d, ancho;
}

// --- Las piezas. Una pista nueva se arma con estas, en otro orden. ---
const _lodo = Superficie.lodo, _charco = Superficie.charco;
const recta = Pieza(120), rectaLarga = Pieza(210), rectaVallas = Pieza(140, valla: true);
const rectaCharcos = Pieza(150, zonas: [Zona(_charco, .25, .10, -.45, .4), Zona(_charco, .55, .12, .5, .4), Zona(_charco, .85, .09, 0, .5)]);
const rectaLodo = Pieza(130, zonas: [Zona(_lodo, .35, .22, -.35, .55), Zona(_lodo, .75, .18, .45, .5)]);
const suaveDer = Pieza(130, giro: 38), suaveIzq = Pieza(130, giro: -38);
const mediaDer = Pieza(95, giro: 62), mediaIzq = Pieza(95, giro: -62);
const mediaDerValla = Pieza(100, giro: 65, valla: true), mediaIzqValla = Pieza(100, giro: -65, valla: true);
const cerradaDer = Pieza(62, giro: 88, ancho: 12), cerradaIzq = Pieza(62, giro: -88, ancho: 12);
const horquillaDer = Pieza(82, giro: 158, ancho: 13, valla: true), horquillaIzq = Pieza(82, giro: -158, ancho: 13, valla: true);
const saltos = Pieza(170, lomas: 2.1), badenes = Pieza(140, lomas: 1.0);
const bajadaFuerte = Pieza(170, sube: -25), subidaFuerte = Pieza(170, sube: 24);
const cornisaDer = Pieza(130, giro: 42, sube: -7, izq: Lado.caida, der: Lado.pared), cornisaIzq = Pieza(130, giro: -42, sube: -7, izq: Lado.pared, der: Lado.caida);
const cornisaSube = Pieza(140, giro: 30, sube: 13, izq: Lado.caida, der: Lado.pared), cornisaRecta = Pieza(130, sube: -12, izq: Lado.pared, der: Lado.caida);
const canon = Pieza(180, giro: 24, izq: Lado.pared, der: Lado.pared), canonIzq = Pieza(150, giro: -40, izq: Lado.pared, der: Lado.pared);
const estrecho = Pieza(110, ancho: 8, valla: true), asfalto = Pieza(190, sup: Superficie.asfalto, valla: true);
const tunel = Pieza(170, tunel: true), tunelDer = Pieza(160, giro: 48, tunel: true), tunelIzq = Pieza(160, giro: -48, tunel: true), tunelBaja = Pieza(200, sube: -30, tunel: true);
const bajadaLarga = Pieza(340, sube: -68), bajadaDer = Pieza(240, giro: 44, sube: -44), bajadaIzq = Pieza(240, giro: -44, sube: -44);
const subidaEmpinada = Pieza(180, sube: 38), subidaLarga = Pieza(300, sube: 50), subidaDer = Pieza(200, giro: 40, sube: 32), subidaIzq = Pieza(200, giro: -40, sube: 32);
const granSalto = Pieza(230, lomas: 2.9), saltoCuesta = Pieza(220, sube: -34, lomas: 2.6);
const vado = Pieza(110, rio: 1), puente = Pieza(120, rio: 2, ancho: 9);
// La carretera: asfalto con barranco o farallón a los lados, y la costa con el mar a la derecha.
const _asf = Superficie.asfalto;
const carretera = Pieza(230, sup: _asf), carreteraDer = Pieza(170, giro: 36, sup: _asf), carreteraIzq = Pieza(170, giro: -36, sup: _asf), curvaDer = Pieza(110, giro: 66, sup: _asf, valla: true), curvaIzq = Pieza(110, giro: -66, sup: _asf, valla: true);
const puertoBaja = Pieza(360, sube: -72, sup: _asf, izq: Lado.pared, der: Lado.caida), puertoSube = Pieza(260, sube: 46, sup: _asf, izq: Lado.caida, der: Lado.pared);
const puertoDer = Pieza(230, giro: 52, sube: -40, sup: _asf, izq: Lado.caida, der: Lado.pared), puertoIzq = Pieza(230, giro: -52, sube: -40, sup: _asf, izq: Lado.pared, der: Lado.caida);
const viaducto = Pieza(180, sup: _asf, ancho: 10, izq: Lado.caida, der: Lado.caida), farallon = Pieza(200, giro: 28, sup: _asf, izq: Lado.pared, der: Lado.pared), puenteAlto = Pieza(150, rio: 2, ancho: 10, sup: _asf);
const herraduraDer = Pieza(92, giro: 150, sube: -7, ancho: 13, sup: _asf, valla: true), herraduraIzq = Pieza(92, giro: -150, sube: -7, ancho: 13, sup: _asf, valla: true);
const saltoAsfalto = Pieza(230, lomas: 2.4, sup: _asf);
const costa = Pieza(260, sup: _asf, der: Lado.playa), costaIzq = Pieza(200, giro: -30, sup: _asf, der: Lado.playa), costaDer = Pieza(200, giro: 24, sup: _asf, der: Lado.playa), costaArena = Pieza(230, lomas: 1.6, der: Lado.playa);

class Seccion {
  const Seccion(this.bioma, this.piezas, {this.lluvia = 0, this.niebla = 0, this.casas = false});
  final Bioma bioma;
  final List<Pieza> piezas;
  final double lluvia, niebla;

  /// Con casas cerca del camino.
  final bool casas;
}

class Etapa {
  const Etapa(this.nombre, this.secciones, {this.semilla = 1, this.noche = false, this.molinos = false});

  /// Un lugar de verdad que se le parece: la pista es inventada.
  final String nombre;

  /// Completamente a oscuras: alumbran los faros.
  final bool noche, molinos;
  final List<Seccion> secciones;
  final int semilla;
}

/// La primera: unos cinco minutos por el bosque con lluvia, el río, el desierto y la montaña con niebla.
const vueltaCompleta = Etapa('Cusco, Perú', semilla: 77, [
  Seccion(Bioma.bosque, [rectaVallas, recta, suaveDer, rectaCharcos, mediaIzq, recta, suaveIzq, saltos, mediaDerValla, rectaLodo], lluvia: 0),
  Seccion(Bioma.bosque, [suaveIzq, rectaCharcos, cerradaDer, recta, badenes, mediaIzqValla, rectaLodo, suaveDer, subidaFuerte], lluvia: 1),
  Seccion(Bioma.rio, [suaveIzq, vado, recta, mediaDer, puente, suaveIzq, asfalto, suaveDer, vado, rectaLodo], lluvia: .35),
  Seccion(Bioma.desierto, [rectaLarga, suaveDer, saltos, suaveIzq, canon, rectaLarga, mediaIzq, badenes, canonIzq, recta, mediaDer, saltos, rectaLarga]),
  Seccion(Bioma.montana, [subidaFuerte, cornisaSube, estrecho, cornisaIzq, bajadaFuerte, horquillaDer, cornisaRecta, horquillaIzq, cornisaDer, asfalto, mediaIzqValla, cornisaSube, bajadaFuerte, cerradaIzq, recta]),
  Seccion(Bioma.rio, [suaveDer, puente, rectaCharcos, mediaIzq, vado, suaveDer, recta]),
  Seccion(Bioma.desierto, [canon, saltos, rectaLarga, mediaDer, suaveIzq, badenes, rectaLarga]),
  Seccion(Bioma.bosque, [suaveIzq, recta, cerradaIzq, rectaLodo, saltos, suaveDer, rectaCharcos, mediaDerValla, recta, suaveIzq, rectaVallas, recta], lluvia: .5),
]);

const sierraNevada = Etapa('Zermatt, Suiza', semilla: 31, [
  Seccion(Bioma.nieve, [recta, suaveDer, rectaLarga, mediaIzq, saltos, subidaEmpinada, tunel, bajadaLarga, suaveIzq, recta]),
  Seccion(Bioma.nieve, [suaveDer, subidaLarga, cornisaSube, estrecho, recta, tunelIzq, recta, bajadaIzq, granSalto, mediaDerValla], niebla: 1),
  Seccion(Bioma.montana, [recta, subidaEmpinada, tunelDer, bajadaLarga, suaveIzq, saltoCuesta, asfalto], niebla: .4),
  Seccion(Bioma.nieve, [suaveIzq, granSalto, mediaDer, rectaLarga, subidaIzq, tunel, bajadaDer, recta, badenes, suaveIzq, rectaLarga, suaveDer, saltos, recta]),
  Seccion(Bioma.montana, [suaveIzq, subidaLarga, tunelBaja, bajadaLarga, rectaLarga, mediaDer, asfalto, granSalto]),
  Seccion(Bioma.nieve, [suaveIzq, rectaLarga, saltos, subidaEmpinada, tunel, bajadaLarga, suaveDer, granSalto, rectaVallas, mediaIzq, rectaLarga, recta], niebla: .6),
]);

const pasoDelCondor = Etapa('Mérida, Venezuela', semilla: 52, [
  Seccion(Bioma.montana, [rectaLarga, suaveDer, subidaLarga, cornisaSube, estrecho, bajadaLarga, mediaIzqValla, recta, subidaEmpinada]),
  Seccion(Bioma.montana, [bajadaDer, bajadaIzq, horquillaDer, cornisaRecta, suaveIzq, rectaLarga, granSalto, cerradaDer, recta], niebla: 1),
  Seccion(Bioma.montana, [suaveIzq, cornisaDer, rectaLarga, subidaDer, saltoCuesta, badenes, recta], niebla: .5),
  Seccion(Bioma.montana, [suaveIzq, subidaEmpinada, cornisaIzq, recta, bajadaLarga, bajadaDer, rectaVallas, cornisaIzq, subidaLarga, granSalto, tunelDer, bajadaLarga, recta]),
  Seccion(Bioma.bosque, [suaveIzq, rectaLarga, badenes, granSalto, suaveDer, rectaCharcos, bajadaFuerte, rectaLarga], niebla: .8),
  Seccion(Bioma.montana, [subidaLarga, suaveIzq, cornisaRecta, bajadaLarga, mediaDer, granSalto, estrecho, subidaEmpinada, cornisaIzq, bajadaLarga, suaveDer, rectaLarga, saltos, recta], niebla: .4),
]);

const dunasRojas = Etapa('Uarzazat, Marruecos', semilla: 63, [
  Seccion(Bioma.desierto, [rectaLarga, granSalto, suaveDer, saltos, mediaIzq, rectaLarga, canon, rectaLarga]),
  Seccion(Bioma.desierto, [subidaEmpinada, saltoCuesta, suaveIzq, granSalto, rectaLarga, cerradaDer, badenes, canonIzq, recta, subidaDer, bajadaLarga], casas: true),
  Seccion(Bioma.desierto, [suaveIzq, canon, rectaLarga, subidaEmpinada, granSalto, bajadaIzq, rectaLarga]),
  Seccion(Bioma.desierto, [suaveDer, rectaLarga, granSalto, mediaIzq, canon, rectaLarga, subidaEmpinada, bajadaLarga, suaveDer, saltos, granSalto, rectaLarga], casas: true),
  Seccion(Bioma.desierto, [suaveIzq, subidaLarga, canonIzq, bajadaLarga, badenes, mediaDer, rectaLarga]),
  Seccion(Bioma.desierto, [suaveIzq, granSalto, rectaLarga, canon, saltos, suaveDer, rectaLarga, badenes, mediaIzq, rectaLarga, subidaEmpinada, saltoCuesta, rectaLarga]),
]);

const rioBravo = Etapa('Bergen, Noruega', semilla: 74, [
  Seccion(Bioma.rio, [recta, vado, suaveDer, rectaLarga, puente, mediaIzq, granSalto, rectaCharcos, vado], lluvia: .4),
  Seccion(Bioma.bosque, [suaveIzq, rectaLodo, subidaEmpinada, saltoCuesta, mediaDerValla, rectaLarga, rectaCharcos, mediaIzq, recta, bajadaLarga], lluvia: 1),
  Seccion(Bioma.rio, [suaveDer, puente, rectaLodo, suaveIzq, vado, granSalto, rectaVallas, mediaDer, puente, rectaLarga], lluvia: .7),
  Seccion(Bioma.bosque, [suaveIzq, subidaLarga, badenes, bajadaDer, saltos, rectaCharcos, cerradaIzq, rectaLarga, granSalto, suaveDer, rectaLodo, rectaLarga], lluvia: 1),
  Seccion(Bioma.bosque, [suaveIzq, subidaEmpinada, rectaLodo, bajadaLarga, rectaCharcos, granSalto, suaveIzq, rectaLarga], lluvia: .6),
  Seccion(Bioma.rio, [mediaDer, puente, rectaLarga, vado, suaveIzq, granSalto, rectaCharcos, rectaLarga, suaveDer, puente, saltos, rectaLarga, recta]),
]);

const laTormenta = Etapa('Salt Lake City, Estados Unidos', semilla: 85, [
  Seccion(Bioma.bosque, [rectaLarga, rectaLodo, suaveDer, granSalto, mediaIzqValla, badenes, subidaEmpinada]),
  Seccion(Bioma.nieve, [suaveDer, bajadaLarga, suaveIzq, granSalto, rectaLarga, mediaDerValla, subidaLarga, cornisaIzq, saltoCuesta, rectaLarga], niebla: .8),
  Seccion(Bioma.desierto, [suaveIzq, canon, rectaLarga, granSalto, canon, mediaIzq, saltos, rectaLarga]),
  Seccion(Bioma.montana, [subidaEmpinada, cornisaDer, bajadaDer, horquillaIzq, rectaLarga, suaveDer, subidaLarga, bajadaLarga]),
  Seccion(Bioma.nieve, [suaveIzq, rectaLarga, granSalto, suaveDer, rectaVallas, recta]),
  Seccion(Bioma.desierto, [suaveIzq, rectaLarga, granSalto, suaveDer, rectaLarga, badenes, subidaEmpinada, bajadaLarga, rectaLarga]),
  Seccion(Bioma.nieve, [mediaIzq, rectaLarga, saltos, suaveDer, subidaLarga, cornisaSube, bajadaLarga, granSalto, rectaLarga, recta], niebla: 1),
]);

/// Asfalto de montaña: bajadas largas entre el farallón y el barranco, túneles y puentes.
const altaMontana = Etapa('Trento, Italia', semilla: 96, [
  Seccion(Bioma.montana, [carretera, carreteraDer, puertoSube, tunel, puertoBaja, puertoIzq, viaducto, puertoDer, carretera]),
  Seccion(Bioma.montana, [puenteAlto, puertoSube, tunelIzq, puertoBaja, herraduraDer, puertoIzq, farallon, carretera, saltoAsfalto], casas: true),
  Seccion(Bioma.bosque, [carreteraIzq, puertoSube, puertoDer, puenteAlto, carretera, curvaIzq, puertoBaja, tunelBaja, carretera]),
  Seccion(Bioma.montana, [puertoSube, viaducto, tunelDer, puertoBaja, puertoBaja, herraduraIzq, puertoDer, carretera, puenteAlto, curvaIzq], niebla: .3),
  Seccion(Bioma.montana, [puertoSube, carreteraIzq, tunel, puertoBaja, puertoIzq, viaducto, saltoAsfalto, carreteraDer, puertoBaja, carretera], casas: true),
]);

/// De noche por la montaña, con un tramo de nieve.
const nocheDeMontana = Etapa('Niza, Francia', semilla: 107, noche: true, [
  Seccion(Bioma.bosque, [carretera, carreteraDer, saltoAsfalto, curvaIzq, carretera, puertoSube, carreteraDer], casas: true),
  Seccion(Bioma.montana, [puertoBaja, puertoIzq, viaducto, curvaDer, puertoSube, farallon, puertoBaja, carretera]),
  Seccion(Bioma.bosque, [carreteraIzq, carretera, puertoSube, tunelDer, puertoIzq, carretera, saltoAsfalto, curvaIzq, carretera]),
  Seccion(Bioma.montana, [carreteraIzq, puertoSube, puertoBaja, herraduraDer, carretera, farallon, puertoIzq, carretera], casas: true),
  Seccion(Bioma.montana, [puertoSube, puertoDer, puertoBaja, carreteraIzq, viaducto, saltoAsfalto, carretera]),
  Seccion(Bioma.bosque, [carreteraDer, carretera, puertoSube, viaducto, puertoBaja, curvaDer, carretera, saltoAsfalto, carretera], casas: true),
]);

/// De noche por el desierto.
const nocheDelDesierto = Etapa('El Cairo, Egipto', semilla: 118, noche: true, [
  Seccion(Bioma.desierto, [carretera, carreteraDer, rectaLarga, saltos, suaveIzq, rectaLarga, canon], casas: true),
  Seccion(Bioma.desierto, [suaveIzq, rectaLarga, granSalto, mediaDer, rectaLarga, badenes, canonIzq, rectaLarga]),
  Seccion(Bioma.desierto, [suaveDer, puenteAlto, carretera, carreteraIzq, puenteAlto, carretera], casas: true),
  Seccion(Bioma.desierto, [subidaEmpinada, saltoCuesta, suaveIzq, rectaLarga, suaveDer, bajadaLarga, rectaLarga, mediaIzq, granSalto, rectaLarga]),
  Seccion(Bioma.desierto, [suaveDer, carretera, canon, rectaLarga, saltos, suaveIzq, rectaLarga, carretera, carreteraDer, recta], casas: true),
  Seccion(Bioma.desierto, [suaveIzq, granSalto, rectaLarga, canonIzq, rectaLarga, mediaDer, saltos, rectaLarga]),
  Seccion(Bioma.desierto, [carretera, carreteraIzq, puenteAlto, carretera, saltoAsfalto, carreteraDer, carretera], casas: true),
]);

/// La costa: el mar a la derecha, casas blancas y la sierra detrás.
const costaDelSol = Etapa('Málaga, España', semilla: 129, [
  Seccion(Bioma.playa, [carretera, costa, costaIzq, costa, saltoAsfalto, costaDer, costa], casas: true),
  Seccion(Bioma.montana, [carreteraIzq, puertoSube, curvaDer, puertoBaja, puertoIzq, viaducto, carretera, curvaDer, puertoSube, puertoBaja]),
  Seccion(Bioma.playa, [carreteraDer, costa, costaArena, costaIzq, costa, carretera, costaDer, costa]),
  Seccion(Bioma.desierto, [carreteraIzq, granSalto, carreteraDer, bajadaLarga, carretera, saltos, carreteraIzq], casas: true),
  Seccion(Bioma.playa, [carretera, costa, costaIzq, costaArena, costa, costaDer, costa, carretera], casas: true),
  Seccion(Bioma.montana, [carreteraIzq, puertoSube, puertoIzq, carretera, puertoBaja, carreteraDer]),
  Seccion(Bioma.playa, [carretera, costa, costaIzq, saltoAsfalto, costa]),
]);

/// Playa, selva y morros con túneles; llueve en la selva.
const costaVerde = Etapa('Río de Janeiro, Brasil', semilla: 140, [
  Seccion(Bioma.playa, [carretera, costaIzq, costa, costaArena, costaDer, costa], casas: true),
  Seccion(Bioma.bosque, [carreteraIzq, puertoSube, tunel, puertoBaja, carreteraDer, puenteAlto, rectaLodo, granSalto, suaveIzq], lluvia: .8),
  Seccion(Bioma.playa, [carretera, tunelDer, costa, costaIzq, costaArena, costa]),
  Seccion(Bioma.bosque, [carreteraIzq, puertoSube, viaducto, puertoDer, puertoBaja, vado, rectaLarga, saltos, tunelIzq, bajadaDer], niebla: .5),
  Seccion(Bioma.playa, [carretera, costa, saltoAsfalto, costaIzq, costa, costaDer, costa, carretera], casas: true),
  Seccion(Bioma.bosque, [carreteraIzq, subidaLarga, rectaLodo, bajadaLarga, granSalto, suaveDer, rectaCharcos], lluvia: .6),
  Seccion(Bioma.playa, [carretera, costa, costaIzq, costaArena, costa]),
]);

/// Llana, entre canales, con molinos.
const tierraDeCanales = Etapa('Ámsterdam, Holanda', semilla: 151, molinos: true, [
  Seccion(Bioma.rio, [carretera, carreteraDer, puenteAlto, carretera, carreteraIzq, puenteAlto, curvaDer, carretera], casas: true),
  Seccion(Bioma.rio, [suaveIzq, rectaLarga, puente, badenes, mediaIzq, rectaCharcos, rectaLarga, puente, suaveDer], niebla: .5),
  Seccion(Bioma.rio, [carreteraDer, carretera, puenteAlto, saltoAsfalto, carreteraIzq, carretera, puenteAlto, curvaIzq, carretera], casas: true),
  Seccion(Bioma.rio, [rectaLarga, suaveDer, rectaLodo, puente, rectaLarga, saltos, mediaDer, rectaLarga, puente, suaveIzq]),
  Seccion(Bioma.rio, [carretera, carreteraIzq, puenteAlto, carretera, saltoAsfalto, carreteraDer, carretera, puenteAlto, carretera], casas: true),
  Seccion(Bioma.rio, [suaveIzq, rectaLarga, puente, rectaLodo, saltos, mediaIzq, rectaLarga, puente, rectaLarga], niebla: .4),
  Seccion(Bioma.rio, [carretera, carreteraDer, puenteAlto, carretera, curvaDer, carretera, puenteAlto, carretera], casas: true),
]);

/// Colinas, asfalto mojado y puentes sobre el Danubio.
const colinasMojadas = Etapa('Budapest, Hungría', semilla: 162, [
  Seccion(Bioma.bosque, [carretera, carreteraIzq, saltoAsfalto, curvaDer, carretera, puenteAlto, carretera], casas: true),
  Seccion(Bioma.bosque, [carreteraDer, subidaLarga, farallon, curvaIzq, bajadaLarga, carretera, saltoAsfalto, carreteraIzq], lluvia: 1),
  Seccion(Bioma.rio, [puenteAlto, carretera, carreteraDer, puenteAlto, carretera, curvaIzq, carretera, puenteAlto], lluvia: .8, casas: true),
  Seccion(Bioma.bosque, [carreteraIzq, subidaDer, farallon, carretera, bajadaIzq, saltoAsfalto, curvaDer, carretera], lluvia: .5),
  Seccion(Bioma.bosque, [carretera, carreteraDer, subidaEmpinada, bajadaLarga, carretera, curvaIzq, saltoAsfalto, puenteAlto, carretera], casas: true),
  Seccion(Bioma.rio, [carreteraIzq, carretera, puenteAlto, curvaDer, carretera, saltoAsfalto, carreteraIzq, puenteAlto, carretera], lluvia: 1, casas: true),
  Seccion(Bioma.bosque, [subidaDer, carretera, bajadaIzq, farallon, carretera]),
]);

/// Grava negra, nieve a ratos, ríos helados que se cruzan por dentro y niebla.
const tierraDeHielo = Etapa('Reikiavik, Islandia', semilla: 173, [
  Seccion(Bioma.montana, [rectaLarga, suaveIzq, vado, rectaLarga, granSalto, mediaDer, badenes, rectaLarga]),
  Seccion(Bioma.nieve, [suaveIzq, rectaLarga, vado, saltos, suaveDer, subidaEmpinada, bajadaLarga, rectaLarga]),
  Seccion(Bioma.montana, [mediaIzq, rectaLarga, vado, suaveDer, granSalto, rectaLarga, vado, suaveIzq], niebla: .9),
  Seccion(Bioma.nieve, [suaveDer, subidaLarga, badenes, granSalto, bajadaIzq, vado, rectaLarga, mediaDer, rectaLarga]),
  Seccion(Bioma.montana, [suaveIzq, rectaLarga, saltos, vado, rectaLarga, suaveDer, granSalto, bajadaFuerte, rectaLarga], niebla: .3),
  Seccion(Bioma.nieve, [suaveIzq, rectaLarga, granSalto, mediaDer, subidaEmpinada, bajadaDer, vado, rectaLarga], niebla: .7),
  Seccion(Bioma.montana, [suaveIzq, rectaLarga, vado, badenes, suaveDer, granSalto, rectaLarga]),
]);

/// Sabana de tierra: la de los saltos, con lodo y charcos.
const sabana = Etapa('Nairobi, Kenia', semilla: 184, [
  Seccion(Bioma.sabana, [rectaLarga, granSalto, suaveDer, rectaLodo, saltos, mediaIzq, rectaLarga]),
  Seccion(Bioma.sabana, [suaveDer, granSalto, vado, rectaLarga, rectaLodo, subidaEmpinada, saltoCuesta, suaveIzq, badenes]),
  Seccion(Bioma.sabana, [mediaDer, rectaLarga, saltos, rectaCharcos, granSalto, suaveIzq, rectaLodo, rectaLarga], lluvia: .5),
  Seccion(Bioma.sabana, [suaveIzq, subidaEmpinada, granSalto, bajadaFuerte, mediaDer, vado, rectaLarga, saltos, cerradaIzq, rectaLarga]),
  Seccion(Bioma.sabana, [suaveDer, rectaLodo, granSalto, rectaLarga, badenes, mediaIzq, rectaLarga, saltoCuesta, rectaLarga]),
  Seccion(Bioma.sabana, [suaveIzq, granSalto, rectaCharcos, mediaDer, rectaLarga, saltos, suaveIzq, vado, rectaLarga, granSalto, rectaLarga]),
]);

/// En este orden se corren: seguidas nunca se parecen.
const etapas = [vueltaCompleta, sierraNevada, altaMontana, dunasRojas, nocheDeMontana, costaDelSol, rioBravo, sabana, tierraDeHielo, colinasMojadas, nocheDelDesierto, pasoDelCondor, costaVerde, laTormenta, tierraDeCanales];

const paso = 2.0;

/// Las muestras de un trozo: 24 pasos de 2 metros.
const pasosTrozo = 24;

/// Lo sólido que está suelto en el camino.
class Obstaculo {
  Obstaculo(this.x, this.y, this.z, this.radio, this.tipo, this.giro, this.escala, this.id);
  final double x, y, z, radio, giro, escala;
  final TipoObstaculo tipo;
  final int id;
}

enum TipoObstaculo { roca, cono, llantas, tronco }

/// Una etapa ya medida: el centro del camino cada dos metros.
class Pista {
  Pista(this.etapa, {this.espejo = false}) {
    _medir();
  }
  final Etapa etapa;

  /// La misma, con las curvas al otro lado.
  final bool espejo;

  late final int n;
  late final Float64List x, y, z, rumbo, ancho, peralte, bordeI, bordeD, altoI, altoD, lluvia, niebla, techo, playa;

  /// La curvatura (1/m), positiva a la derecha.
  late final Float64List curva;
  late final Uint8List sup, bioma, valla, rio, tunel, casas;
  final zonas = <({double s0, double s1, double d0, double d1, Superficie sup})>[];

  /// Dónde se sale y dónde está la meta (metros).
  static const salida = 40.0;
  late final double meta;
  double get largo => (n - 1) * paso;
  int get trozos => (n - 1) ~/ pasosTrozo;

  void _medir() {
    final e = espejo ? -1.0 : 1.0;
    final piezas = [
      for (final (k, s) in etapa.secciones.indexed) ...[
        if (k == 0) (s, const Pieza(100, valla: true, ancho: 13)),
        for (final p in s.piezas) (s, p),
      ],
      // Después de la meta queda camino para frenar y para que se vea algo.
      (etapa.secciones.last, const Pieza(420, valla: true, ancho: 12)),
    ];
    final pasos = [for (final (_, p) in piezas) (p.largo / paso).round()];
    n = pasos.fold(0, (a, b) => a + b) ~/ pasosTrozo * pasosTrozo + 1;
    Float64List f() => Float64List(n);
    x = f();
    y = f();
    z = f();
    rumbo = f();
    lluvia = f();
    bioma = Uint8List(n);
    sup = Uint8List(n);
    valla = Uint8List(n);
    rio = Uint8List(n);
    tunel = Uint8List(n);
    casas = Uint8List(n);
    final mar = Float64List(n);
    var c = f(), pend = f(), an = f(), lo = f(), bi = f(), bd = f(), ai = f(), ad = f(), ll = f(), ni = f();
    double borde(Lado l, Pieza p) => p.ancho / 2 + (p.rio == 2 ? .6 : p.tunel ? 1.25 : l == Lado.caida ? 2.2 : l == Lado.pared ? 2.6 : p.valla ? 2.6 : 5.0);
    double alto(Lado l) => switch (l) { Lado.talud => 2.4, Lado.pared => 17, Lado.caida => -15, Lado.playa => -2 };
    var i = 0;
    for (final (k, (s, p)) in piezas.indexed) {
      final m = pasos[k], i0 = i;
      for (var j = 0; j < m && i < n; j++, i++) {
        c[i] = e * p.giro * pi / 180 / p.largo;
        pend[i] = p.sube / p.largo;
        an[i] = p.ancho / 2;
        final v = j / m;
        lo[i] = p.lomas == 0 ? 0 : p.lomas * pow(sin(pi * v * 3), 2) * min(1, min(v, 1 - v) * 8);
        final izq = p.tunel ? Lado.pared : espejo ? p.der : p.izq, der = p.tunel ? Lado.pared : espejo ? p.izq : p.der;
        bi[i] = borde(izq, p);
        bd[i] = borde(der, p);
        ai[i] = alto(izq);
        ad[i] = alto(der);
        ll[i] = s.lluvia;
        ni[i] = s.niebla;
        if (p.tunel) tunel[i] = 1;
        if (s.casas) casas[i] = 1;
        if (p.der == Lado.playa) mar[i] = 1;
        bioma[i] = s.bioma.index;
        sup[i] = (p.sup ?? (p.tunel ? Superficie.asfalto : s.bioma == Bioma.desierto ? Superficie.arena : s.bioma == Bioma.nieve ? Superficie.nieve : Superficie.tierra)).index;
        if (s.bioma == Bioma.desierto && p.sup == null && !p.tunel) sup[i] = p.lomas > 0 ? Superficie.arena.index : Superficie.tierra.index;
        valla[i] = (p.valla || p.rio == 2 || izq == Lado.caida ? 1 : 0) | (p.valla || p.rio == 2 || der == Lado.caida ? 2 : 0);
        if (p.rio > 0 && (j - m ~/ 2).abs() <= (p.rio == 1 ? 6 : 11)) rio[i] = p.rio;
      }
      for (final q in p.zonas) {
        final s0 = (i0 + m * (q.en - q.largo / 2)) * paso, s1 = (i0 + m * (q.en + q.largo / 2)) * paso;
        zonas.add((s0: s0, s1: s1, d0: (q.d * e - q.ancho) * p.ancho / 2, d1: (q.d * e + q.ancho) * p.ancho / 2, sup: q.sup));
      }
    }
    for (; i < n; i++) {
      an[i] = an[i - 1];
      bi[i] = bi[i - 1];
      bd[i] = bd[i - 1];
      ai[i] = ai[i - 1];
      ad[i] = ad[i - 1];
      bioma[i] = bioma[i - 1];
      sup[i] = sup[i - 1];
      valla[i] = valla[i - 1];
      ll[i] = ll[i - 1];
      ni[i] = ni[i - 1];
    }
    // A la entrada del túnel las paredes ya están altas y el camino se va cerrando como un embudo, para no chocar de canto.
    final cerca = Float64List(n)..fillRange(0, n, 1e6);
    for (var k = 1; k < n; k++) {
      cerca[k] = tunel[k] > 0 ? 0 : cerca[k - 1] + 1;
    }
    for (var k = n - 2; k >= 0; k--) {
      cerca[k] = min(cerca[k], cerca[k + 1] + 1);
      if (cerca[k] < 9) ai[k] = ad[k] = alto(Lado.pared);
    }
    // Sin escalones entre piezas.
    c = _suave(_suave(c, 6), 6);
    pend = _suave(_suave(pend, 12), 12);
    ancho = _suave(an, 8);
    bordeI = _suave(bi, 7);
    bordeD = _suave(bd, 7);
    for (var k = 0; k < n; k++) {
      final m = 6.75 + max(0, cerca[k] - 1) * .28;
      bordeI[k] = min(bordeI[k], m);
      bordeD[k] = min(bordeD[k], m);
      ancho[k] = min(ancho[k], m - 1.2);
    }
    altoI = _suave(_suave(ai, 8), 8);
    altoD = _suave(_suave(ad, 8), 8);
    lluvia.setAll(0, _suave(_suave(ll, 40), 40));
    niebla = _suave(_suave(ni, 40), 40);
    techo = _suave(Float64List.fromList([for (final t in tunel) t.toDouble()]), 3);
    playa = _suave(_suave(mar, 8), 8);
    curva = c;
    peralte = _suave(Float64List.fromList([for (final k in c) (k * 5).clamp(-.10, .10)]), 10);
    var h = 0.0;
    for (var k = 1; k < n; k++) {
      rumbo[k] = rumbo[k - 1] + (c[k - 1] + c[k]) / 2 * paso;
      final m = (rumbo[k] + rumbo[k - 1]) / 2;
      x[k] = x[k - 1] + sin(m) * paso;
      z[k] = z[k - 1] - cos(m) * paso;
      h += pend[k] * paso;
      y[k] = h + lo[k];
    }
    // El vado baja al río.
    final hoyo = _suave(_suave(Float64List.fromList([for (final r in rio) r == 1 ? -1.1 : 0.0]), 5), 5);
    for (var k = 0; k < n; k++) {
      y[k] += hoyo[k];
    }
    meta = (n - 1) * paso - 400;
  }

  static Float64List _suave(Float64List v, int r) {
    final o = Float64List(v.length);
    var a = 0.0;
    final m = v.length;
    for (var i = -r; i <= r; i++) {
      a += v[i.clamp(0, m - 1)];
    }
    for (var i = 0; i < m; i++) {
      o[i] = a / (2 * r + 1);
      a += v[min(m - 1, i + r + 1)] - v[max(0, i - r)];
    }
    return o;
  }

  double en(Float64List v, double s) {
    final k = (s / paso).clamp(0.0, n - 1.001), i = k.floor(), f = k - i;
    return v[i] + (v[i + 1] - v[i]) * f;
  }

  int muestra(double s) => (s / paso).round().clamp(0, n - 1);

  /// El punto que está a [d] del centro en [s].
  (double, double, double) lugar(double s, double d) {
    final r = en(rumbo, s);
    return (en(x, s) + cos(r) * d, altura(s, d), en(z, s) + sin(r) * d);
  }

  /// La altura del suelo dentro del camino y sus orillas. Curva a la derecha: el lado de afuera (izquierda) va más alto.
  double altura(double s, double d) {
    final w = en(ancho, s);
    final dentro = d.clamp(-w, w), fuera = d.abs() - w;
    return en(y, s) - dentro * en(peralte, s) - (fuera > 0 ? min(fuera, 1.0) * .10 : 0);
  }

  /// A qué altura del camino está el punto, empezando a buscar en [cerca]: (s, d).
  (double, double) ubicar(double px, double pz, double cerca) {
    var i = muestra(cerca);
    double q(int k) => (x[k] - px) * (x[k] - px) + (z[k] - pz) * (z[k] - pz);
    var mejor = q(i);
    for (final dir in const [1, -1]) {
      var malos = 0;
      for (var k = i + dir; k >= 0 && k < n && malos < 6; k += dir) {
        final v = q(k);
        if (v < mejor) {
          mejor = v;
          i = k;
          malos = 0;
        } else {
          malos++;
        }
      }
    }
    final r = rumbo[i], dx = px - x[i], dz = pz - z[i];
    final av = dx * sin(r) - dz * cos(r), d = dx * cos(r) + dz * sin(r);
    // En las curvas, un metro de camino no es un metro a esa distancia del centro.
    return ((i * paso + av / max(.3, 1 - curva[i] * d)).clamp(0.0, largo), d);
  }

  Superficie superficie(double s, double d) {
    final i = muestra(s);
    if (rio[i] == 1) return Superficie.vado;
    if (d.abs() > ancho[i] + .3) return Superficie.fuera;
    for (final q in zonas) {
      if (s < q.s0 || s > q.s1) continue;
      final a = (s - (q.s0 + q.s1) / 2) / ((q.s1 - q.s0) / 2), b = (d - (q.d0 + q.d1) / 2) / ((q.d1 - q.d0) / 2);
      if (a * a + b * b < .85) return q.sup;
    }
    return Superficie.values[sup[i]];
  }

  final _obs = <int, List<Obstaculo>>{};

  /// Las rocas, conos y demás de un trozo: salen de la semilla, iguales en todos los teléfonos.
  List<Obstaculo> obstaculos(int trozo) => _obs[trozo] ??= () {
    final l = <Obstaculo>[], azar = Random(etapa.semilla * 100003 + trozo);
    if (trozo < 3 || trozo >= trozos || (trozo + 2) * pasosTrozo * paso > meta) return l;
    final b = Bioma.values[bioma[trozo * pasosTrozo]];
    void pon(TipoObstaculo t, double s, double d, double radio, double escala) {
      final (px, py, pz) = lugar(s, d);
      l.add(Obstaculo(px, py, pz, radio, t, azar.nextDouble() * 6.28, escala, trozo * 16 + l.length));
    }

    final s0 = trozo * pasosTrozo * paso;
    for (var k = 0; k < 3; k++) {
      final s = s0 + 6 + azar.nextDouble() * 36, i = muestra(s), lado = azar.nextBool() ? 1.0 : -1.0, que = azar.nextDouble();
      if (tunel[i] > 0 || rio[i] > 0 || rio[min(n - 1, i + 6)] > 0 || rio[max(0, i - 6)] > 0) continue;
      final w = ancho[i], bo = lado > 0 ? bordeD[i] : bordeI[i];
      if (bo - w > 3.5 && que < .55) {
        final e = .55 + azar.nextDouble() * .5;
        pon(b == Bioma.bosque && azar.nextDouble() < .35 ? TipoObstaculo.tronco : TipoObstaculo.roca, s, lado * (w + 1.5 + azar.nextDouble() * (bo - w - 2.5)), e, e);
      } else if (curva[i].abs() > .010 && que < .8) {
        // En el lado de afuera de las curvas.
        final f = curva[i] > 0 ? -1.0 : 1.0;
        pon(azar.nextBool() ? TipoObstaculo.llantas : TipoObstaculo.cono, s, f * (w + .5), .4, 1);
      } else if (que > .86) {
        pon(TipoObstaculo.cono, s, lado * w * .96, .3, 1);
      }
    }
    return l;
  }();
}
