/// Las pistas: los rasgos de cada lugar, y el camino ya medido. Las curvas las pone trazado.dart; el dibujo se arma por
/// trozos en mundo.dart. Aquí solo hay números.
///
/// Ejes: x a la derecha, y arriba; con rumbo 0 se mira hacia -z, y el rumbo crece girando a la derecha. A lo ancho, d es
/// positivo a la derecha del centro del camino.
library;

import 'dart:math';
import 'dart:typed_data';

import 'ciudad.dart';
import 'reglas.dart';
import 'trazado.dart';

export 'trazado.dart' show Cruce, Nota, Receta;

enum Bioma { bosque, desierto, montana, rio, nieve, playa, sabana, ciudad }

/// Lo que hay al lado del camino: una loma baja, una pared de roca, el vacío (siempre con valla de metal), o la arena y el mar.
enum Lado { talud, pared, caida, playa }

/// Lo propio de una pieza. [porton] y [pacas] se atraviesan en el camino; en el [desvio] sale otra calle.
/// Por el [portonAngosto] cabe el auto justo.
enum Detalle { porton, desvio, pacas, portonAngosto }

class Pieza {
  const Pieza(this.largo, {this.giro = 0, this.sube = 0, this.ancho = 11, this.sup, this.izq = Lado.talud, this.der = Lado.talud, this.valla = false, this.lomas = 0, this.cresta = 0, this.rio = 0, this.tunel = false, this.publico = false, this.detalle, this.zonas = const [], this.cruce = false, this.escuadra = false, this.sigue = const []});
  final double largo;

  /// Grados que dobla (a la derecha, positivo) y metros que sube.
  final double giro, sube, ancho;
  final Superficie? sup;
  final Lado izq, der;
  final bool valla;

  /// Altura de las lomas del camino (saltos y badenes): tres seguidas, o una sola ([cresta]).
  final double lomas, cresta;

  /// Un río que cruza: 1, se pasa por dentro (vado); 2, por un puente; 3, por uno donde cabe un solo auto.
  final int rio;

  /// Bajo techo. Siempre de 11 metros de ancho, como la figura del túnel.
  final bool tunel;

  /// Gente mirando.
  final bool publico;
  final Detalle? detalle;
  final List<Zona> zonas;

  /// Donde empieza a doblar, otra calle sigue derecho; y las piezas que van pegadas a esta, sin nada en medio.
  final bool cruce;
  final List<Pieza> sigue;

  /// La otra calle sale a noventa grados: de la mitad de la recta en un [Detalle.desvio]; en un [cruce], para el lado
  /// contrario al que dobla el camino (una T).
  final bool escuadra;

  Pieza con({double? giro, double? sube, Superficie? sup, Lado? izq, Lado? der}) => Pieza(largo, giro: giro ?? this.giro, sube: sube ?? this.sube, ancho: ancho, sup: sup ?? this.sup, izq: izq ?? this.izq, der: der ?? this.der, valla: valla, lomas: lomas, cresta: cresta, rio: rio, tunel: tunel, publico: publico, detalle: detalle, zonas: zonas, cruce: cruce, escuadra: escuadra);
}

/// Un charco o un lodazal: [en] y [largo] a lo largo de la pieza (de 0 a 1), [d] y [ancho] a lo ancho (de -1 a 1).
class Zona {
  const Zona(this.sup, this.en, this.largo, this.d, this.ancho);
  final Superficie sup;
  final double en, largo, d, ancho;
}

// --- Los rasgos: lo propio de cada lugar. Las curvas que los unen las pone trazado.dart. ---
const _lodo = Superficie.lodo, _charco = Superficie.charco, _asf = Superficie.asfalto;
const charcos = Pieza(90, giro: 24, ancho: 9.4, zonas: [Zona(_charco, .22, .16, -.45, .4), Zona(_charco, .52, .18, .5, .4), Zona(_charco, .82, .15, 0, .5)]);
const lodazal = Pieza(90, giro: 26, ancho: 9.4, zonas: [Zona(_lodo, .32, .28, -.35, .55), Zona(_lodo, .74, .24, .45, .5)]);
const salto = Pieza(54, cresta: 2.2, ancho: 9.6, publico: true), granSalto = Pieza(66, cresta: 3.5, ancho: 10, publico: true), saltoCuesta = Pieza(110, giro: 14, sube: -15, cresta: 3.2, ancho: 9.8, publico: true);
const badenes = Pieza(96, giro: 16, lomas: .95, ancho: 9.4), badenesRectos = Pieza(84, lomas: .8, ancho: 9);
const estrecho = Pieza(60, giro: 14, ancho: 6.8, valla: true);
const vado = Pieza(70, rio: 1, ancho: 9.6), puente = Pieza(70, rio: 2, ancho: 8.4), puenteAngosto = Pieza(70, rio: 3, ancho: 3.2);
const tunel = Pieza(120, giro: 24, tunel: true), tunelCurvo = Pieza(120, giro: 58, tunel: true), tunelBaja = Pieza(140, giro: 34, sube: -20, tunel: true);
const cornisaSube = Pieza(120, giro: 62, sube: 17, ancho: 8.6, izq: Lado.caida, der: Lado.pared), cornisaBaja = Pieza(120, giro: 58, sube: -18, ancho: 8.6, izq: Lado.pared, der: Lado.caida);
const canon = Pieza(110, giro: 46, ancho: 8.4, izq: Lado.pared, der: Lado.pared);
const viaducto = Pieza(100, giro: 24, sup: _asf, ancho: 9, izq: Lado.caida, der: Lado.caida);
const porton = Pieza(58, ancho: 7.4, valla: true, detalle: Detalle.porton);
const desvio = Pieza(84, ancho: 9.8, detalle: Detalle.desvio);
const pacas = Pieza(84, ancho: 9.4, detalle: Detalle.pacas);
/// Una recta larga con lomas que baja y acaba en una U; la segunda, además, tiene otra calle que sigue derecho.
const _u = Pieza(52, giro: 164, sube: 5.5, ancho: 10.6, valla: true, publico: true, zonas: [Zona(_lodo, .46, .34, .5, .5), Zona(_charco, .88, .18, -.4, .4)]);
const _uCruce = Pieza(52, giro: 164, sube: 5.5, ancho: 10.6, publico: true, cruce: true, zonas: [Zona(_charco, .5, .3, .5, .45)]);
const rectaConU = Pieza(180, lomas: 1.5, sube: -13, ancho: 9.4, sigue: [_u]), rectaConCruce = Pieza(168, lomas: 1.3, sube: 11, ancho: 9.4, sigue: [_uCruce]);

/// Noventa grados, y enseguida un portón por donde cabe el auto justo. La otra calle sigue derecho.
const cruceConPorton = Pieza(38, giro: 90, ancho: 9, cruce: true, sigue: [Pieza(46, ancho: 3.6, valla: true, detalle: Detalle.portonAngosto)]);

/// Los cruces que se avisan. Todos se ven igual al llegar: una recta, y calles del mismo ancho, sin rayas ni huellas que digan
/// cuál es la buena. A veces lo correcto es seguir derecho y a veces meterse de golpe por la callecita de noventa grados,
/// en llano, subiendo, bajando o detrás de un cambio de rasante; también hay T y Y. Cada una dice su lado (I o D), para que
/// salgan parejas: aquí no lo escoge el azar.
const _calleD = Pieza(20, giro: 88, ancho: 7.4, cruce: true), _calleI = Pieza(20, giro: -88, ancho: 7.4, cruce: true);
const _teD = Pieza(20, giro: 88, ancho: 7.4, cruce: true, escuadra: true), _teI = Pieza(20, giro: -88, ancho: 7.4, cruce: true, escuadra: true);
const calleD = Pieza(124, ancho: 7.6, sigue: [_calleD]), calleI = Pieza(124, ancho: 7.6, sigue: [_calleI]);
const calleSubeD = Pieza(124, sube: 13, ancho: 7.6, sigue: [_calleD]), calleBajaD = Pieza(124, sube: -12, ancho: 7.6, sigue: [_calleD]);
const calleCiegaD = Pieza(58, cresta: 1.9, ancho: 7.8, sigue: [Pieza(30, ancho: 7.6), _calleD]);
const cruceTeI = Pieza(104, ancho: 7.6, sigue: [_teI]), cruceTeBajaD = Pieza(110, sube: -12, ancho: 7.6, sigue: [_teD]);
const cruceYD = Pieza(70, ancho: 7.6, sigue: [Pieza(38, giro: 44, ancho: 7.6, cruce: true)]), cruceYI = Pieza(70, ancho: 7.6, sigue: [Pieza(38, giro: -44, ancho: 7.6, cruce: true)]);
const rectaCruzada = Pieza(130, ancho: 7.6, detalle: Detalle.desvio, escuadra: true), rectaCruzadaSube = Pieza(130, sube: 13, ancho: 7.6, detalle: Detalle.desvio, escuadra: true);
/// Los saltos de Finlandia: una recta larga para llegar a fondo, una loma muy alta, y al caer casi enseguida una curva cerrada.
const _curvaTrasSalto = Pieza(50, giro: 88, ancho: 7);
const saltoLargo = Pieza(90, ancho: 6.8, sigue: [Pieza(66, cresta: 4.6, ancho: 7.4, publico: true), Pieza(50, ancho: 7), _curvaTrasSalto]);
const saltoDoble = Pieza(84, ancho: 6.8, sigue: [Pieza(56, cresta: 3.1, ancho: 7.2), Pieza(62, cresta: 4.2, ancho: 7.4, publico: true), Pieza(46, ancho: 7), _curvaTrasSalto]);
const saltoTorcido = Pieza(88, sube: -7, ancho: 6.8, sigue: [Pieza(68, giro: 11, cresta: 4.4, ancho: 7.6, publico: true), Pieza(44, ancho: 7), Pieza(48, giro: 78, ancho: 7)]);

/// Y lo que obliga a frenar allí: una recta larga que acaba en una horquilla con barro por dentro, y una chicana que cambia de
/// lado tres veces seguidas, con agua a la salida.
const _horquilla = Pieza(46, giro: 162, ancho: 7.8, publico: true, zonas: [Zona(_lodo, .50, .34, .5, .48), Zona(_charco, .90, .18, -.4, .4)]);
const rectaHorquilla = Pieza(172, ancho: 6.8, sigue: [_horquilla]), bajaHorquilla = Pieza(156, sube: -13, ancho: 6.8, sigue: [_horquilla]);
const chicana = Pieza(48, ancho: 6.8, sigue: [Pieza(18, giro: 46, ancho: 7), Pieza(30, giro: -80, ancho: 7), Pieza(28, giro: 76, ancho: 7), Pieza(18, giro: -42, ancho: 7, zonas: [Zona(_charco, .6, .6, .35, .5)])]);
const adoquin = Pieza(120, giro: 48, sup: _asf, valla: true, ancho: 8);

class Seccion {
  const Seccion(this.bioma, this.piezas, {this.lluvia = 0, this.niebla = 0, this.casas = false, this.asfalto = false, this.mar = false, this.vinas = false, this.piso});
  final Bioma bioma;

  /// Los rasgos del lugar, en orden (o el camino entero, si la etapa no tiene receta).
  final List<Pieza> piezas;
  final double lluvia, niebla;

  /// Con casas cerca del camino; de asfalto; con el mar a la derecha; entre viñedos.
  final bool casas, asfalto, mar, vinas;

  /// El piso de todo el camino (null: el del lugar).
  final Superficie? piso;
}

class Etapa {
  const Etapa(this.nombre, this.secciones, {this.semilla = 1, this.noche = false, this.molinos = false, this.lenos = false, this.amanece = false, this.agarre = 1, this.arboles = false, this.atardece = false, this.plano, this.receta});

  /// Un lugar de verdad que se le parece: la pista es inventada.
  final String nombre;

  /// Completamente a oscuras: alumbran los faros.
  final bool noche, molinos;

  /// Se sale terminando la noche, y a mitad de camino sale el sol.
  final bool amanece;

  /// Qué parte del agarre de siempre queda en todos los pisos, además de lo que quita la lluvia.
  final double agarre;

  /// Sin vallas: al salirse hay varios metros de monte con árboles de verdad, y contra ellos el auto se para.
  final bool arboles;

  /// El sol a punto de ocultarse, de la salida a la meta.
  final bool atardece;

  /// Una ciudad: el camino son estas calles, y no hay receta (ver ciudad.dart).
  final List<Cuadra>? plano;

  /// Pilas de leña a la orilla: hay aserraderos.
  final bool lenos;
  final List<Seccion> secciones;
  final int semilla;

  /// Con receta las curvas las pone trazado.dart.
  final Receta? receta;
}

/// La primera: bosque con lluvia, el río, el desierto y la montaña con niebla.
const vueltaCompleta = Etapa('Cusco, Perú', semilla: 77, receta: Receta(desnivel: 90, cruces: 2, quebradas: true), [
  Seccion(Bioma.bosque, [charcos, porton, salto, lodazal]),
  Seccion(Bioma.bosque, [lodazal, badenes, charcos], lluvia: 1),
  Seccion(Bioma.rio, [vado, puenteAngosto, charcos], lluvia: .35),
  Seccion(Bioma.desierto, [canon, granSalto, badenes]),
  Seccion(Bioma.montana, [cornisaSube, estrecho, cornisaBaja], niebla: .3),
  Seccion(Bioma.bosque, [porton, salto, lodazal], lluvia: .5),
]);

const sierraNevada = Etapa('Zermatt, Suiza', semilla: 31, receta: Receta(severidad: 2.8, desnivel: 150), [
  Seccion(Bioma.nieve, [salto, tunel, badenes]),
  Seccion(Bioma.nieve, [cornisaSube, estrecho, granSalto], niebla: 1),
  Seccion(Bioma.montana, [tunelCurvo, cornisaBaja, saltoCuesta], niebla: .4),
  Seccion(Bioma.nieve, [granSalto, tunel, cornisaBaja]),
  Seccion(Bioma.nieve, [cornisaSube, salto, estrecho], niebla: .6),
]);

const pasoDelCondor = Etapa('Mérida, Venezuela', semilla: 52, receta: Receta(severidad: 2.6, desnivel: 190, quebradas: true), [
  Seccion(Bioma.montana, [cornisaSube, estrecho, cornisaSube]),
  Seccion(Bioma.montana, [cornisaBaja, salto, cornisaBaja], niebla: 1),
  Seccion(Bioma.montana, [saltoCuesta, badenes, cornisaSube], niebla: .5),
  Seccion(Bioma.bosque, [charcos, porton, badenes], niebla: .8),
  Seccion(Bioma.montana, [cornisaSube, tunelCurvo, cornisaBaja, salto], niebla: .4),
]);

const dunasRojas = Etapa('Uarzazat, Marruecos', semilla: 63, receta: Receta(severidad: 3.3, desnivel: 80, ancho: 9.3), [
  Seccion(Bioma.desierto, [granSalto, canon, badenes]),
  Seccion(Bioma.desierto, [saltoCuesta, pacas, canon], casas: true),
  Seccion(Bioma.desierto, [canon, granSalto, salto]),
  Seccion(Bioma.desierto, [pacas, badenes, saltoCuesta], casas: true),
  Seccion(Bioma.desierto, [canon, salto, granSalto]),
]);

/// Al estilo de los tramos de Finlandia: bosque cerrado, portones de finca, leña apilada, ríos y saltos.
const rioBravo = Etapa('Bergen, Noruega', semilla: 74, lenos: true, receta: Receta(severidad: 3.3, desnivel: 70, ancho: 8.6, cruces: 2), [
  Seccion(Bioma.bosque, [porton, salto, porton, granSalto]),
  Seccion(Bioma.rio, [vado, porton, puenteAngosto], lluvia: .4),
  Seccion(Bioma.bosque, [granSalto, porton, salto, lodazal], lluvia: .8),
  Seccion(Bioma.rio, [puente, salto, vado], lluvia: .7),
  Seccion(Bioma.bosque, [porton, saltoCuesta, porton, granSalto], lluvia: .3),
]);

const laTormenta = Etapa('Salt Lake City, Usa', semilla: 85, receta: Receta(desnivel: 110), [
  Seccion(Bioma.bosque, [lodazal, porton, granSalto]),
  Seccion(Bioma.nieve, [cornisaSube, saltoCuesta, badenes], niebla: .8),
  Seccion(Bioma.desierto, [canon, granSalto, canon]),
  Seccion(Bioma.montana, [cornisaBaja, estrecho, salto]),
  Seccion(Bioma.nieve, [salto, cornisaSube, granSalto], niebla: 1),
]);

/// Al estilo de los tramos de Alemania: asfalto angosto entre viñedos, piedras en las orillas, y curvas cerradas que
/// salen a una rampa.
const altaMontana = Etapa('Trento, Italia', semilla: 96, receta: Receta(severidad: 2.4, desnivel: 170, ancho: 8.4, cruces: 2, quebradas: true), [
  Seccion(Bioma.bosque, [adoquin, badenesRectos], asfalto: true, casas: true, vinas: true),
  Seccion(Bioma.montana, [cornisaSube, tunelCurvo, viaducto], asfalto: true),
  Seccion(Bioma.bosque, [desvio, adoquin, salto], asfalto: true, vinas: true),
  Seccion(Bioma.montana, [viaducto, cornisaBaja, tunelBaja], asfalto: true, niebla: .3),
  Seccion(Bioma.bosque, [badenesRectos, desvio, adoquin], asfalto: true, casas: true, vinas: true),
]);

/// De noche por la montaña.
const nocheDeMontana = Etapa('Niza, Francia', semilla: 107, noche: true, receta: Receta(severidad: 2.7, desnivel: 150, ancho: 9), [
  Seccion(Bioma.bosque, [adoquin, salto], asfalto: true, casas: true),
  Seccion(Bioma.montana, [cornisaSube, viaducto, cornisaSube], asfalto: true),
  Seccion(Bioma.bosque, [tunelCurvo, desvio, salto], asfalto: true),
  Seccion(Bioma.montana, [cornisaBaja, viaducto, cornisaBaja], asfalto: true),
  Seccion(Bioma.bosque, [desvio, adoquin, salto], asfalto: true, casas: true),
]);

/// De noche por el desierto.
const nocheDelDesierto = Etapa('El Cairo, Egipto', semilla: 118, noche: true, receta: Receta(severidad: 3.3, desnivel: 60, ancho: 9.3), [
  Seccion(Bioma.desierto, [adoquin, desvio], asfalto: true, casas: true),
  Seccion(Bioma.desierto, [granSalto, canon, badenes]),
  Seccion(Bioma.desierto, [puente, desvio], asfalto: true, casas: true),
  Seccion(Bioma.desierto, [saltoCuesta, canon, granSalto]),
  Seccion(Bioma.desierto, [salto, desvio], asfalto: true, casas: true),
]);

/// La costa: el mar a la derecha, casas blancas y la sierra detrás.
const costaDelSol = Etapa('Málaga, España', semilla: 129, receta: Receta(severidad: 3, desnivel: 110), [
  Seccion(Bioma.playa, [desvio, salto], asfalto: true, casas: true),
  Seccion(Bioma.montana, [cornisaSube, viaducto, cornisaBaja], asfalto: true),
  Seccion(Bioma.playa, [badenes, salto]),
  Seccion(Bioma.desierto, [granSalto, pacas], casas: true),
  Seccion(Bioma.playa, [desvio, badenes], asfalto: true, casas: true),
]);

/// Playa, selva y morros con túneles; llueve en la selva.
const costaVerde = Etapa('Río de Janeiro, Brasil', semilla: 140, receta: Receta(severidad: 2.9, desnivel: 120), [
  Seccion(Bioma.playa, [desvio, salto], asfalto: true, casas: true),
  Seccion(Bioma.bosque, [tunelCurvo, lodazal, granSalto], lluvia: .8),
  Seccion(Bioma.playa, [badenes, salto]),
  Seccion(Bioma.bosque, [vado, tunel, charcos], niebla: .5),
  Seccion(Bioma.playa, [desvio, salto], asfalto: true, casas: true),
]);

/// Llana, entre canales, con molinos.
const tierraDeCanales = Etapa('Ámsterdam, Holanda', semilla: 151, molinos: true, receta: Receta(severidad: 2.7, desnivel: 9), [
  Seccion(Bioma.rio, [puente, desvio, puente], asfalto: true, casas: true),
  Seccion(Bioma.rio, [pacas, puenteAngosto, charcos], niebla: .5),
  Seccion(Bioma.rio, [puente, adoquin, desvio], asfalto: true, casas: true),
  Seccion(Bioma.rio, [lodazal, puenteAngosto, pacas]),
  Seccion(Bioma.rio, [adoquin, puente, desvio], asfalto: true, casas: true),
]);

/// Colinas, asfalto mojado y puentes sobre el Danubio.
const colinasMojadas = Etapa('Budapest, Hungría', semilla: 162, receta: Receta(severidad: 2.6, desnivel: 90, cruces: 1, quebradas: true), [
  Seccion(Bioma.bosque, [adoquin, salto], asfalto: true, casas: true),
  Seccion(Bioma.bosque, [badenesRectos, desvio], asfalto: true, lluvia: 1, vinas: true),
  Seccion(Bioma.rio, [puente, adoquin, puenteAngosto], asfalto: true, lluvia: .8, casas: true),
  Seccion(Bioma.bosque, [salto, badenesRectos], asfalto: true, lluvia: .5, vinas: true),
  Seccion(Bioma.rio, [puente, desvio, adoquin], asfalto: true, lluvia: 1, casas: true),
]);

/// Grava negra, nieve a ratos, ríos helados que se cruzan por dentro y niebla.
const tierraDeHielo = Etapa('Reikiavik, Islandia', semilla: 173, receta: Receta(severidad: 3.1, desnivel: 80, ancho: 9), [
  Seccion(Bioma.montana, [vado, granSalto, badenes]),
  Seccion(Bioma.nieve, [vado, salto, badenes]),
  Seccion(Bioma.montana, [porton, vado, granSalto], niebla: .9),
  Seccion(Bioma.nieve, [salto, vado, granSalto], niebla: .5),
  Seccion(Bioma.montana, [porton, badenes, vado]),
]);

/// La del Mosela: asfalto angosto que sube y baja entre viñedos, horquillas en plena ladera, calles cerradas en cada cruce
/// y puentes donde cabe un solo auto.
const valleDelMosela = Etapa('Tréveris, Alemania', semilla: 195, receta: Receta(severidad: 2.2, desnivel: 150, ancho: 7.8, cruces: 4, quebradas: true), [
  Seccion(Bioma.bosque, [adoquin, desvio], asfalto: true, casas: true, vinas: true),
  Seccion(Bioma.rio, [puenteAngosto, badenesRectos], asfalto: true, vinas: true),
  Seccion(Bioma.bosque, [saltoCuesta, desvio, estrecho], asfalto: true, vinas: true),
  Seccion(Bioma.bosque, [charcos, salto, porton]),
  Seccion(Bioma.rio, [puenteAngosto, desvio, adoquin], asfalto: true, casas: true, vinas: true),
]);

/// Sabana de tierra: la de los saltos, con lodo y charcos.
const sabana = Etapa('Nairobi, Kenia', semilla: 184, receta: Receta(severidad: 3.4, desnivel: 60, ancho: 9.4), [
  Seccion(Bioma.sabana, [granSalto, lodazal, salto]),
  Seccion(Bioma.sabana, [vado, saltoCuesta, badenes]),
  Seccion(Bioma.sabana, [charcos, granSalto, lodazal], lluvia: .5),
  Seccion(Bioma.sabana, [salto, vado, granSalto]),
  Seccion(Bioma.sabana, [lodazal, saltoCuesta, salto]),
]);

/// Bosque de Finlandia con cruces de Alemania: grava, puro barro y asfalto entre viñedos; calles abiertas que no son y
/// nadie avisa, rectas largas con lomas que acaban en una U, y portones donde el auto pasa justo. Se sale de noche y a
/// mitad de camino amanece.
const bosqueDelAlba = Etapa('Jyväskylä, Finlandia', semilla: 230, amanece: true, lenos: true, receta: Receta(severidad: 2.9, desnivel: 90, ancho: 8.4, cruces: 2, quebradas: true, abiertos: true), [
  Seccion(Bioma.bosque, [cruceConPorton, salto, rectaConU], piso: Superficie.grava),
  Seccion(Bioma.bosque, [cruceConPorton, badenes], piso: Superficie.lodo),
  Seccion(Bioma.bosque, [rectaConCruce, granSalto, desvio]),
  Seccion(Bioma.bosque, [cruceConPorton, saltoCuesta], asfalto: true, vinas: true, casas: true),
  Seccion(Bioma.bosque, [rectaConU, granSalto, cruceConPorton], piso: Superficie.grava),
]);

/// La de los cruces, toda con lluvia y resbalosa: en rectas, subidas y bajadas se abre de repente otra calle igual de ancha.
/// Está abierta y se puede entrar; solo las señales y el copiloto dicen por dónde. Asfalto entre viñedos, bosque y grava.
const crucesDeZlin = Etapa('Zlín, Chequia', semilla: 1011, lenos: true, agarre: .95, receta: Receta(severidad: 2.7, largo: 6900, desnivel: 130, ancho: 8.4, quebradas: true, abiertos: true, avisa: true), [
  Seccion(Bioma.bosque, [calleI, rectaCruzada, cruceTeI], asfalto: true, vinas: true, casas: true, lluvia: 1),
  Seccion(Bioma.bosque, [cruceYD, calleSubeD, lodazal, rectaCruzada], piso: Superficie.grava, lluvia: 1),
  Seccion(Bioma.bosque, [rectaCruzadaSube, calleI, calleCiegaD], asfalto: true, lluvia: 1),
  Seccion(Bioma.bosque, [cruceTeBajaD, calleI, charcos, calleD], lluvia: 1),
  Seccion(Bioma.bosque, [rectaCruzada, calleBajaD, cruceYI, calleI], asfalto: true, vinas: true, casas: true, lluvia: 1),
]);

/// La más difícil: tierra mojada y angosta entre pinos y abedules, sin vallas y siempre lloviendo. Saltos muy altos con una
/// curva cerrada apenas se cae, chicanas, y horquillas al final de las rectas; quien se sale se mete entre los árboles.
const finlandia = Etapa('Finlandia', semilla: 428, arboles: true, lenos: true, agarre: .94, receta: Receta(severidad: 2.3, largo: 6500, desnivel: 60, ancho: 6.8, rectas: .06, quebradas: true), [
  Seccion(Bioma.bosque, [saltoLargo, chicana, rectaHorquilla], lluvia: .8),
  Seccion(Bioma.bosque, [saltoDoble, bajaHorquilla, chicana], lluvia: 1, niebla: .2),
  Seccion(Bioma.bosque, [rectaHorquilla, saltoTorcido, chicana], casas: true, lluvia: .9),
  Seccion(Bioma.bosque, [saltoLargo, bajaHorquilla, saltoDoble], lluvia: 1),
  Seccion(Bioma.bosque, [chicana, saltoTorcido, rectaHorquilla, saltoLargo], lluvia: 1),
]);

/// La ciudad, a las seis de la tarde: bulevares donde se corre, una colina con su rotonda enorme y una bajada larga al río, el puente,
/// el barrio viejo de calles angostas, un parque, un mirador, un viaducto y una bajada final con descansos donde se vuela. Con
/// rotondas que se toman por cualquier lado, callejones que son atajos (con menos curvas) y calles que no son.
const lyon = Etapa('Lyon, Francia', semilla: 1811, agarre: .93, atardece: true, plano: planoCentro, [Seccion(Bioma.ciudad, [], asfalto: true, casas: true)]);

/// Todas. En una carrera salen al azar, sin repetir.
const etapas = [vueltaCompleta, sierraNevada, altaMontana, dunasRojas, nocheDeMontana, costaDelSol, rioBravo, valleDelMosela, sabana, tierraDeHielo, colinasMojadas, nocheDelDesierto, pasoDelCondor, costaVerde, laTormenta, tierraDeCanales, bosqueDelAlba, crucesDeZlin, finlandia, lyon];

const paso = 2.0;

/// Las muestras de un trozo: 24 pasos de 2 metros.
const pasosTrozo = 24;

/// Lo sólido que está suelto en el camino.
class Obstaculo {
  Obstaculo(this.x, this.y, this.z, this.radio, this.tipo, this.giro, this.escala, this.id, this.s, this.d);
  final double x, y, z, radio, giro, escala;

  /// Dónde está del camino.
  final double s, d;
  final TipoObstaculo tipo;
  final int id;
}

/// [poste], [mojon], [cierre] (las vallas de una calle cerrada) y [arbol] son del paisaje: los dibuja mundo.dart. Lo que [cede] se lleva por delante.
enum TipoObstaculo {
  roca,
  cono,
  llantas,
  tronco,
  poste,
  mojon,
  cierre,
  paca,
  arbol;

  bool get cede => this == cono || this == llantas || this == paca;
  bool get fijo => this == poste || this == mojon || this == cierre || this == arbol;
}

/// Lo que queda libre entre los dos postes de un portón, a cada lado del centro.
const medioPorton = 2.8, medioPortonAngosto = 1.6;

/// Una etapa ya medida: el centro del camino cada dos metros.
/// El tiempo que hace el día de la carrera. Solo cambia dónde llueve: las curvas, el piso, los charcos, el lodo y la nieve son los
/// de siempre. [propio] es el habitual de esa pista.
enum Tiempo {
  propio,
  seco,
  ratos,
  lluvia;

  /// El habitual de [e], dicho como uno de los otros tres.
  static Tiempo habitual(Etapa e) {
    if (e.plano != null) return ratos;
    final moja = e.secciones.where((s) => s.lluvia > .2).length / e.secciones.length;
    return moja == 0 ? seco : moja > .75 ? lluvia : ratos;
  }

  /// El de la etapa [k] de una carrera de [total]: sale de su [semilla], igual en todos los teléfonos. Los tres se reparten por igual en
  /// la carrera (se llevan una etapa como mucho) y en desorden: ni la pista ni las etapas de antes dicen cuál toca.
  static Tiempo sorteado(Etapa e, int semilla, int k, int total) {
    final azar = Azar(semilla * 5 + 29), tres = [seco, ratos, lluvia];
    void revuelve(List<Tiempo> l) {
      for (var i = l.length - 1; i > 0; i--) {
        final j = azar.hasta(i + 1), t = l[i];
        l[i] = l[j];
        l[j] = t;
      }
    }

    // Cuál sale una vez de más también es al azar.
    revuelve(tres);
    final todos = [for (var i = 0; i < max(total, k + 1); i++) tres[i % 3]];
    revuelve(todos);
    // Los ratos van siempre medidos, también donde son lo habitual: así ninguno de los dos cauchos es lo seguro.
    return todos[k] == habitual(e) && todos[k] != ratos ? propio : todos[k];
  }
}

class Pista {
  Pista(this.etapa, {this.espejo = false, this.tiempo = Tiempo.propio}) {
    _medir();
  }
  final Etapa etapa;
  final Tiempo tiempo;

  /// Cambia dónde llueve ([ll], por muestra) si hoy no hace el tiempo habitual. Los ratos caen siempre en los mismos lugares de
  /// cada pista: así los récords con ese clima se pueden comparar.
  void _otroTiempo(Float64List ll) {
    if (tiempo == Tiempo.propio) return;
    final azar = Azar(etapa.semilla * 17 + 5);
    var cae = azar.sale(.5);
    for (var i = 0; i < ll.length;) {
      // A ratos llueve más de lo que escampa: mitad y mitad, el caucho seco salía ganando casi siempre.
      final hasta = i + azar.entre(250, 600) * (tiempo == Tiempo.ratos ? (cae ? 1.25 : .70) : 1) ~/ paso, cuanto = azar.entre(.8, 1);
      for (; i < ll.length && i < hasta; i++) {
        // Donde nieva no llueve.
        ll[i] = tiempo == Tiempo.seco || bioma[i] == Bioma.nieve.index || tiempo == Tiempo.ratos && !cae ? 0 : cuanto;
      }
      cae = !cae;
    }
  }

  /// Las calles y sus paredes, si es una ciudad.
  late final Ciudad? ciudad = etapa.plano == null ? null : Ciudad(etapa.plano!);

  /// En la ciudad: hasta dónde llega la calle a cada lado, antes de la acera (en las esquinas no es lo mismo por dentro que por
  /// fuera), y si es de adoquines.
  late final Float64List calleI, calleD;
  late final Uint8List adoquin;

  /// La misma, con las curvas al otro lado.
  final bool espejo;

  late final int n;
  /// Después de las [n] del camino van las muestras de las calles cerradas ([cruces]), una detrás de otra.
  late Float64List x, y, z, rumbo, ancho, peralte, bordeI, bordeD, altoI, altoD, lluvia, niebla, techo, playa, cresta;

  /// Cuánto se hunde la cuneta a cada lado: nada donde empalma otra calle.
  late Float64List zanjaI, zanjaD;

  /// En cuáles muestras del camino se puede entrar un poco a una calle cerrada: su número más uno.
  late final Uint8List bolsa;
  late final List<Cruce> cruces;

  /// La curvatura (1/m), positiva a la derecha.
  late Float64List curva;
  late Uint8List sup, bioma, valla, rio, tunel, casas, publico, vinas;

  /// Portones, desvíos y pacas: dónde empieza cada uno y cuánto mide. Y lo que el copiloto tiene que cantar.
  final detalles = <({double s, double largo, Detalle que})>[];
  final avisos = <(double, String)>[];
  late final List<Nota> notas = notasDe(this);
  final zonas = <({double s0, double s1, double d0, double d1, Superficie sup})>[];

  /// Dónde se sale y dónde está la meta (metros).
  static const salida = 40.0;
  late final double meta;
  double get largo => (n - 1) * paso;
  int get trozos => (n - 1) ~/ pasosTrozo;

  void _medir() {
    if (ciudad case final c?) return _medirCiudad(c);
    final e = espejo ? -1.0 : 1.0;
    final piezas = trazar(etapa);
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
    publico = Uint8List(n);
    vinas = Uint8List(n);
    cresta = f();
    final mar = Float64List(n);
    var c = f(), pend = f(), an = f(), lo = f(), bi = f(), bd = f(), ai = f(), ad = f(), ll = f(), ni = f();
    double borde(Lado l, Pieza p) => p.ancho / 2 + (p.rio == 2 ? .6 : p.rio == 3 ? .15 : p.tunel ? 1.25 : l == Lado.caida ? 2.2 : l == Lado.pared ? 2.6 : p.detalle == Detalle.porton || p.detalle == Detalle.portonAngosto ? 1.0 : p.valla ? 2.4 : etapa.arboles ? monte : 3.4);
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
        if (p.cresta > 0) {
          final q = sin(pi * v);
          lo[i] += p.cresta * q * q;
          cresta[i] = p.cresta;
        }
        final izq = p.tunel ? Lado.pared : espejo ? p.der : p.izq, der = p.tunel ? Lado.pared : espejo ? p.izq : p.der;
        bi[i] = borde(izq, p);
        bd[i] = borde(der, p);
        ai[i] = alto(izq);
        ad[i] = alto(der);
        ll[i] = s.lluvia;
        ni[i] = s.niebla;
        if (p.tunel) tunel[i] = 1;
        if (s.casas) casas[i] = 1;
        if (p.publico) publico[i] = 1;
        if (s.vinas && !p.tunel && p.rio == 0) vinas[i] = 1;
        if (p.der == Lado.playa) mar[i] = 1;
        bioma[i] = s.bioma.index;
        sup[i] = (p.sup ?? (p.tunel ? Superficie.asfalto : s.bioma == Bioma.desierto ? Superficie.arena : s.bioma == Bioma.nieve ? Superficie.nieve : s.bioma == Bioma.montana ? Superficie.grava : Superficie.tierra)).index;
        if (s.bioma == Bioma.desierto && p.sup == null && !p.tunel) sup[i] = p.lomas > 0 || p.cresta > 0 ? Superficie.arena.index : Superficie.tierra.index;
        valla[i] = (p.valla || p.rio >= 2 || izq == Lado.caida ? 1 : 0) | (p.valla || p.rio >= 2 || der == Lado.caida ? 2 : 0);
        if (p.rio > 0 && (j - m ~/ 2).abs() <= (p.rio == 1 ? 6 : p.rio == 2 ? 11 : 8)) rio[i] = p.rio;
      }
      final s0 = i0 * paso;
      if (p.detalle case final q?) detalles.add((s: s0, largo: m * paso, que: q));
      final aviso = switch (p) {
        Pieza(detalle: Detalle.porton) => 'portón, despacio',
        Pieza(detalle: Detalle.portonAngosto) => 'portón angosto, frena',
        Pieza(detalle: Detalle.pacas) => 'pacas en el camino',
        Pieza(rio: 1) => 'agua',
        Pieza(rio: 2) => 'puente',
        Pieza(rio: 3) => 'puente angosto, frena',
        Pieza(tunel: true) => 'túnel',
        Pieza(cresta: >= 2) => 'salto',
        Pieza(lomas: > 0) => 'badenes',
        Pieza(zonas: [Zona(sup: _lodo), ...]) => 'lodo',
        Pieza(zonas: [Zona(sup: Superficie.grava), ...]) => 'grava suelta',
        Pieza(zonas: [_, ...]) => 'charcos',
        Pieza(ancho: < 7) when !etapa.arboles => 'angosto',
        _ => null,
      };
      if (aviso != null && s0 > salida + 30) avisos.add((s0 + (p.cresta > 0 ? m : p.rio == 3 ? 0 : p.rio > 0 ? m * .6 : 12), aviso));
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
    c = _suave(_suave(c, 3), 3);
    pend = _suave(_suave(pend, 5), 5);
    ancho = _suave(an, 8);
    bordeI = _suave(bi, 7);
    bordeD = _suave(bd, 7);
    for (var k = 0; k < n; k++) {
      final m = 6.75 + max(0, cerca[k] - 1) * .28;
      bordeI[k] = min(bordeI[k], m);
      bordeD[k] = min(bordeD[k], m);
      ancho[k] = min(ancho[k], m - 1.2);
    }
    if (etapa.arboles) {
      // Por dentro de una curva cerrada el monte no puede pasar del centro de la curva.
      for (var k = 0; k < n; k++) {
        final o = c[k] > 0 ? bordeD : bordeI;
        o[k] = min(o[k], max(ancho[k] + 2.4, .62 / max(c[k].abs(), .001)));
      }
    }
    altoI = _suave(_suave(ai, 8), 8);
    altoD = _suave(_suave(ad, 8), 8);
    _otroTiempo(ll);
    lluvia.setAll(0, _suave(_suave(ll, 40), 40));
    niebla = _suave(_suave(ni, 40), 40);
    techo = _suave(Float64List.fromList([for (final t in tunel) t.toDouble()]), 3);
    playa = _suave(_suave(mar, 8), 8);
    curva = c;
    peralte = _suave(Float64List.fromList([for (final k in c) (k * 3.2).clamp(-.085, .085)]), 7);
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
    zanjaI = f()..fillRange(0, n, 1);
    zanjaD = f()..fillRange(0, n, 1);
    bolsa = Uint8List(n);
    cruces = [for (final q in crucesDe(etapa, piezas)) espejo ? Cruce(q.i, -q.lado, q.recta, q.cierre, abierto: q.abierto, avisa: q.avisa, escuadra: q.escuadra) : q];
    _calles();
  }

  /// En qué índice empiezan las muestras de la calle [c], y cuántas hay con todo.
  int inicioCalle(int c) => n + c * muestrasCalle;
  int get todas => n + cruces.length * muestrasCalle;
  bool get abiertas => etapa.receta?.abiertos ?? ciudad != null;

  /// Lo que mide cada una, y cuántos trozos de dibujo son.
  late final int muestrasCalle = ciudad != null || (etapa.receta?.avisa ?? false) ? Cruce.medianas : abiertas ? Cruce.largas : Cruce.muestras;
  int get trozosCalle => muestrasCalle ~/ pasosTrozo;

  /// El mismo [s], pero de una calle: los metros que lleva después de todo el camino. [altura], [en] y [superficie]
  /// entienden los dos.
  double enLaCalle(int c, double t) => _aparte + inicioCalle(c) * paso + t.clamp(0.0, (muestrasCalle - 1.01) * paso);
  static const _aparte = 1e6; // Muy lejos del camino: quien mira más allá de la meta no cae en una calle.
  bool _esCalle(double s) => s >= _aparte;

  /// Los metros que lleva por la calle [c] quien va en [s].
  double dentroDe(int c, double s) => s - _aparte - inicioCalle(c) * paso;

  /// La muestra de [s], y la que está a [mas] de otra sin pasarse a otra vía.
  int indice(double s) => _esCalle(s) ? ((s - _aparte) / paso).round().clamp(n, todas - 1) : muestra(s);
  int vecina(int i, int mas) {
    if (i < n) return (i + mas).clamp(0, n - 1);
    final a = n + (i - n) ~/ muestrasCalle * muestrasCalle;
    return (i + mas).clamp(a, a + muestrasCalle - 1);
  }

  /// Qué tan de noche es en [s], de 0 a 1.
  double noche(double s) {
    if (etapa.atardece) return .34;
    if (!etapa.amanece) return etapa.noche ? 1 : 0;
    final f = (((s - salida) / (meta - salida) - .24) / .26).clamp(0.0, 1.0);
    return .85 * (1 - f * f * (3 - 2 * f));
  }

  /// Las calles cerradas: por dónde van, y el pedazo donde se puede entrar hasta las vallas.
  void _calles() {
    if (cruces.isEmpty) return;
    Float64List mas(Float64List v) => Float64List(todas)..setAll(0, v);
    Uint8List mas8(Uint8List v) => Uint8List(todas)..setAll(0, v);
    x = mas(x);
    y = mas(y);
    z = mas(z);
    rumbo = mas(rumbo);
    ancho = mas(ancho);
    peralte = mas(peralte);
    bordeI = mas(bordeI);
    bordeD = mas(bordeD);
    altoI = mas(altoI);
    altoD = mas(altoD);
    lluvia = mas(lluvia);
    niebla = mas(niebla);
    techo = mas(techo);
    playa = mas(playa);
    cresta = mas(cresta);
    curva = mas(curva);
    zanjaI = mas(zanjaI);
    zanjaD = mas(zanjaD);
    sup = mas8(sup);
    bioma = mas8(bioma);
    valla = mas8(valla);
    rio = mas8(rio);
    tunel = mas8(tunel);
    casas = mas8(casas);
    publico = mas8(publico);
    vinas = mas8(vinas);
    const wb = Cruce.medio;
    for (final (k, q) in cruces.indexed) {
      final b = inicioCalle(k), l = q.lado, orilla = l > 0 ? bordeD : bordeI, zanja = l > 0 ? zanjaD : zanjaI;
      for (var j = 0; j < muestrasCalle; j++) {
        final a = b + j, de = q.i + (j < 20 ? j : 20);
        if (j == 0) {
          x[a] = x[q.i];
          z[a] = z[q.i];
          rumbo[a] = rumbo[q.i];
        } else {
          rumbo[a] = rumbo[a - 1] + (q.curva(j - 1) + q.curva(j)) / 2 * paso;
          final m = (rumbo[a] + rumbo[a - 1]) / 2;
          x[a] = x[a - 1] + sin(m) * paso;
          z[a] = z[a - 1] - cos(m) * paso;
        }
        curva[a] = q.curva(j);
        ancho[a] = wb;
        sup[a] = sup[q.i + 6];
        bioma[a] = bioma[q.i + 6];
        lluvia[a] = lluvia[de];
        niebla[a] = niebla[de];
        vinas[a] = j > q.cierre ? vinas[q.i] : 0;
        casas[a] = j > q.cierre + 4 ? casas[q.i] : 0;
        zanjaI[a] = zanjaD[a] = 1;
      }
      // Hasta dónde llega el camino por ese lado: entra a la otra calle, pero solo hasta un poco después de las vallas.
      final antes = Float64List.fromList(orilla);
      var ultima = q.i;
      for (var i = q.i; i < min(n, q.i + 60); i++) {
        final w = ancho[i];
        var llega = 0.0, tope = 1e9;
        for (var d = w; d < 40; d += .2) {
          final (t, u) = enCalle(k, x[i] + cos(rumbo[i]) * l * d, z[i] + sin(rumbo[i]) * l * d);
          if (t < 0 || t > 90) continue;
          if (u.abs() <= wb + .4 && t <= (q.cierre + (q.abierto ? 9 : 1)) * paso) {
            if (llega == 0 && d > w + 1.6 || llega > 0 && d - llega > 1) break;
            llega = d;
          } else if (u.abs() <= wb + .3) {
            tope = d;
            break;
          }
        }
        if (llega > antes[i]) {
          orilla[i] = llega;
        } else if (tope < antes[i]) {
          orilla[i] = max(w + .3, tope - .1);
        }
        if (llega > w + .8) {
          bolsa[i] = k + 1;
          ultima = i;
        }
      }
      for (var i = q.i; i <= ultima; i++) {
        zanja[i] = 0;
        valla[i] &= l > 0 ? 1 : 2;
      }
      // La gente se para en el pico, detrás de las vallas.
      for (var i = ultima + 2; i < min(n, ultima + 14); i++) {
        if (!q.abierto) publico[i] = 1;
      }
      for (var v = 1; v < 5; v++) {
        if (ultima + v < n) zanja[ultima + v] = v / 5;
        zanja[q.i - v] = min(zanja[q.i - v], v / 5);
      }
      // La altura: la del camino hasta las vallas, y de ahí sigue por su cuenta.
      var cuesta = 0.0;
      final quiere = (q.i.isEven ? 1 : -1) * .05;
      for (var j = 0; j < muestrasCalle; j++) {
        final a = b + j;
        final (s, d) = ubicar(x[a], z[a], (q.i + j) * paso);
        if (j <= q.cierre) {
          y[a] = altura(s, d);
          if (j > 0) cuesta += (((y[a] - y[a - 1]) / paso).clamp(-.12, .12) - cuesta) * .3;
        } else {
          cuesta += (quiere - cuesta) * .12;
          y[a] = y[a - 1] + cuesta * paso;
        }
        // Sus orillas: por fuera empalma con la del camino; por dentro, el pico entre las dos.
        final w = en(ancho, s), lejos = d * l, sola = j > 40, fuera = sola ? wb + 2.4 : max(wb + 2.4, w + 3.4 - lejos), dentro = sola ? wb + 2.4 : wb + ((lejos - w - wb) / 2).clamp(.1, 2.4);
        final afuera = l > 0 ? altoD[q.i] : altoI[q.i];
        (l > 0 ? bordeD : bordeI)[a] = fuera;
        (l > 0 ? bordeI : bordeD)[a] = dentro;
        (l > 0 ? altoD : altoI)[a] = afuera;
        (l > 0 ? altoI : altoD)[a] = 1.0;
      }
      if (q.avisa && q.recta) avisos.add((q.i * paso, cruceDerecho));
      if (!q.abierto) avisos.add((q.i * paso + 6, q.recta ? 'desvío cerrado, sigue derecho' : 'en el cruce'));
    }
  }

  /// La ciudad ya trae su camino medido: aquí se le ponen las orillas, el piso y la lluvia.
  void _medirCiudad(Ciudad c) {
    n = c.n;
    cruces = [for (final l in c.laterales) Cruce(l.i, l.lado, l.recta, 3, abierto: true, avisa: true, vuelve: l.vuelve, ultima: l.ultima)];
    final m = n + cruces.length * Ciudad.muestrasLateral, azar = Azar(etapa.semilla * 31);
    Float64List f([double v = 0]) => Float64List(m)..fillRange(0, m, v);
    Uint8List o() => Uint8List(m);
    x = f();
    y = f();
    z = f();
    rumbo = f();
    curva = f();
    ancho = f();
    bordeI = f();
    bordeD = f();
    calleI = f();
    calleD = f();
    zanjaI = f(1);
    zanjaD = f(1);
    altoI = f();
    altoD = f();
    peralte = f();
    lluvia = f();
    niebla = f();
    techo = f();
    playa = f();
    cresta = f();
    sup = o();
    bioma = o()..fillRange(0, m, Bioma.ciudad.index);
    valla = o();
    rio = o();
    tunel = o();
    casas = o();
    publico = o();
    vinas = o();
    adoquin = o();
    bolsa = Uint8List(n);
    meta = c.meta * paso;
    final ll = Float64List(n);
    for (var i = 0; i < n; i++) {
      x[i] = c.x[i];
      z[i] = c.z[i];
      rumbo[i] = c.rumbo[i];
      curva[i] = c.curva[i];
      final e = (i * paso - salida) / (meta - salida);
      ll[i] = Ciudad.llueve.any((q) => e >= q.$1 && e < q.$2) ? 1 : 0;
    }
    _otroTiempo(ll);
    lluvia.setAll(0, _suave(_suave(ll, 12), 12));
    for (final (k, l) in c.laterales.indexed) {
      final a = inicioCalle(k);
      for (var j = 0; j < Ciudad.muestrasLateral; j++) {
        x[a + j] = l.x[j];
        z[a + j] = l.z[j];
        rumbo[a + j] = l.rumbo[j];
        curva[a + j] = l.curva[j];
        lluvia[a + j] = lluvia[l.atajo ? l.i + (l.vuelve - l.i) * min(j, l.ultima) ~/ l.ultima : l.i];
      }
    }
    for (var i = 0; i < m; i++) {
      y[i] = c.suelo(x[i], z[i]);
      final cual = i < n ? -1 : (i - n) ~/ Ciudad.muestrasLateral, l = cual < 0 ? null : c.laterales[cual], cr = cos(rumbo[i]), sr = sin(rumbo[i]);
      for (final d in const [-1.0, 1.0]) {
        final b = l == null ? c.hastaDelCamino(x[i], z[i], cr * d, sr * d, 45) : c.hastaDeCalle(x[i], z[i], cr * d, sr * d, 9);
        // Donde se abre otra calle no hay acera.
        final px = x[i] + cr * d * (b + .3), pz = z[i] + sr * d * (b + .3), boca = l == null ? c.calleEn(px, pz) != null : l.atajo || c.enElCamino(x[i] + cr * d * (b - .2), z[i] + sr * d * (b - .2));
        final w = boca ? b : b - (l == null ? c.acera(i) : Ciudad.aceraAparte);
        (d < 0 ? bordeI : bordeD)[i] = b;
        (d < 0 ? calleI : calleD)[i] = w;
        if (boca) (d < 0 ? zanjaI : zanjaD)[i] = 0;
      }
      ancho[i] = min(9.0, min(calleI[i], calleD[i]));
      sup[i] = Superficie.asfalto.index;
    }
    // Por pedazos, adoquines o pavimento; los callejones, siempre de adoquines, y limpios: sin barro ni charcos.
    for (var i = 0; i < n; i++) {
      if (!c.plano[c.cuadraDe[i]].liso) adoquin[i] = 1;
    }
    for (final i in c.filos) {
      cresta.fillRange(max(0, i - 8), min(n, i + 14), 1.4);
      avisos.add((i * paso - 14, 'salto'));
    }
    for (final (k, q) in c.plano.indexed) {
      final i = c.rectas[k].$1;
      // Los pozos y el barro: casi siempre de un lado de la cuadra, y a veces en plena esquina.
      final s0 = i * paso;
      if (k > 0 && s0 + 20 < meta) {
        void pozo(double s, double largo, double d, double medio) => zonas.add((s0: s - largo / 2, s1: s + largo / 2, d0: d - medio, d1: d + medio, sup: azar.sale(.58) ? Superficie.charco : Superficie.lodo));
        final largo = (c.rectas[k].$2 - i) * paso;
        if (q.rotonda == 0 && q.escalones == 0 && largo > 14 && azar.sale(.72)) pozo(s0 + largo * azar.entre(.3, .75), azar.entre(6, 12), azar.entre(.25, .5) * q.medio * (azar.sale(.5) ? 1 : -1), azar.entre(1.2, 2.0));
        if (q.rotonda > 0) pozo(s0 + largo / 2 + azar.entre(-6, 6), 14, q.rotonda * .68 * (azar.sale(.5) ? 1 : -1), 2.4);
        if (q.giro != 0 && azar.sale(.30)) pozo(s0 + largo + 5, 9, azar.entre(-1.5, 1.5), 1.7);
      }
    }
    for (final (k, l) in c.laterales.indexed) {
      final a = inicioCalle(k);
      for (var j = 0; j < Ciudad.muestrasLateral; j++) {
        adoquin[a + j] = l.atajo ? 1 : adoquin[l.i];
      }
      if (l.recta) avisos.add((l.i * paso, cruceDerecho));
    }
    for (final r in c.rotondas) {
      avisos.add((r.i * paso - r.radio - 22, 'rotonda, por cualquier lado'));
    }
    for (final (k, q) in c.plano.indexed) {
      if (q.lomo > 2.5) avisos.add((c.rectas[k].$1 * paso, 'puente'));
      if (q.puerta) avisos.add((c.rectas[k].$1 * paso + 6, 'pasa el arco'));
    }
    // Con el día seco los charcos se secaron.
    if (tiempo == Tiempo.seco) zonas.removeWhere((q) => q.sup == Superficie.charco);
  }

  /// Lo que se levanta la acera a [d] del centro (muestra [i]): un bordillo que se sube con un golpe.
  double _acera(int i, double d) {
    final w = d < 0 ? calleI[i] : calleD[i], f = d.abs() - w;
    return f <= 0 ? 0 : Ciudad.alto * min(1, f / .2) * (d < 0 ? zanjaI[i] : zanjaD[i]);
  }

  /// Dónde queda un punto en la calle [c]: metros desde que empieza, y a cuánto de su centro.
  (double, double) enCalle(int c, double px, double pz) {
    final b = inicioCalle(c);
    var mejor = 1e18, a = b;
    for (var k = b; k < b + muestrasCalle; k++) {
      final q = (x[k] - px) * (x[k] - px) + (z[k] - pz) * (z[k] - pz);
      if (q < mejor) {
        mejor = q;
        a = k;
      }
    }
    final dx = px - x[a], dz = pz - z[a], r = rumbo[a];
    if (ciudad case final q?) return (min((a - b) * paso, q.laterales[c].largo) + dx * sin(r) - dz * cos(r), dx * cos(r) + dz * sin(r));
    return ((a - b) * paso + dx * sin(r) - dz * cos(r), dx * cos(r) + dz * sin(r));
  }

  /// La altura de la calle [c] en su muestra [j], a [d] de su centro. Donde empalma es la del camino, un pelo por debajo:
  /// así el dibujo del camino la tapa.
  double alturaCalle(int c, int j, double d) {
    if (ciudad case final q?) {
      // Un pelo por debajo donde pasa sobre el camino: el dibujo del camino la tapa.
      final a = inicioCalle(c) + j, px = x[a] + cos(rumbo[a]) * d, pz = z[a] + sin(rumbo[a]) * d;
      return q.suelo(px, pz) + _acera(a, d) - (q.enElCamino(px, pz) ? .04 : 0);
    }
    final q = cruces[c], a = inicioCalle(c) + j, f = ((j - q.cierre) / 8).clamp(0.0, 1.0), sola = f * f * (3 - 2 * f);
    final suya = y[a] - cuneta(max(0.0, d.abs() - Cruce.medio)) * (d.abs() > Cruce.medio ? sola : 0);
    if (j > q.cierre + 12) return suya;
    final (s, e) = ubicar(x[a] + cos(rumbo[a]) * d, z[a] + sin(rumbo[a]) * d, (q.i + min(j, 30)) * paso);
    final baja = ((en(ancho, s) + 3 - e.abs()) / 1.5).clamp(0.0, 1.0);
    return altura(s, e) * (1 - sola) + suya * sola - .05 * baja;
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
    final q = (_esCalle(s) ? s - _aparte : s) / paso, k = q < n ? q.clamp(0.0, n - 1.001) : q.clamp(n.toDouble(), todas - 1.001), i = k.floor(), f = k - i;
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
    if (_esCalle(s)) {
      final q = (s - _aparte) / paso - n, c = (q / muestrasCalle).floor().clamp(0, cruces.length - 1), j = q - c * muestrasCalle, k = min(j.floor(), muestrasCalle - 2);
      final a = alturaCalle(c, k, d);
      return a + (alturaCalle(c, k + 1, d) - a) * (j - k);
    }
    if (ciudad case final c?) return c.suelo(en(x, s) + cos(en(rumbo, s)) * d, en(z, s) + sin(en(rumbo, s)) * d) + _acera(muestra(s), d);
    final w = en(ancho, s);
    final dentro = d.clamp(-w, w), fuera = d.abs() - w;
    return en(y, s) - dentro * en(peralte, s) - (fuera > 0 ? (etapa.arboles ? _orilla(s, d, fuera) : cuneta(fuera)) * en(d > 0 ? zanjaD : zanjaI, s) : 0);
  }

  /// Los metros de monte que hay a cada lado en las pistas con [Etapa.arboles].
  static const monte = 11.0;

  /// Ahí la zanja es corta, y el monte sube despacio hasta donde se acaba: lo mismo que se dibuja.
  double _orilla(double s, double d, double f) {
    if (f < 1) return .3 * f;
    final hasta = max(1.5, en(d > 0 ? bordeD : bordeI, s) - en(ancho, s));
    return .3 - .24 * min(1, (f - 1) / (hasta - 1));
  }

  /// Lo que baja la orilla a [f] metros del borde del camino: una zanja, y después vuelve a subir.
  static double cuneta(double f) => f < 1.1 ? .30 * f / 1.1 : max(.06, .30 - (f - 1.1) * .16);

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
    if (_esCalle(s) && ciudad != null) return Superficie.values[sup[indice(s)]];
    if (_esCalle(s)) return d.abs() > Cruce.medio + .3 ? Superficie.fuera : Superficie.values[sup[indice(s)]];
    final i = muestra(s);
    if (rio[i] == 1) return Superficie.vado;
    if (ciudad == null && d.abs() > ancho[i] + .3) {
      final b = bolsa[i];
      if (b > 0 && d * cruces[b - 1].lado > 0) {
        final (px, _, pz) = lugar(s, d);
        if (enCalle(b - 1, px, pz).$2.abs() < Cruce.medio) return Superficie.values[sup[i]];
      }
      return Superficie.fuera;
    }
    for (final q in zonas) {
      if (s < q.s0 || s > q.s1) continue;
      final a = (s - (q.s0 + q.s1) / 2) / ((q.s1 - q.s0) / 2), b = (d - (q.d0 + q.d1) / 2) / ((q.d1 - q.d0) / 2);
      if (a * a + b * b < .85) return q.sup;
    }
    return Superficie.values[sup[i]];
  }

  /// Cómo está el camino de la salida a la meta: qué parte lleva lluvia, lo mojado del suelo (las dos de 0 a 1), y cuánto hay
  /// de cada piso.
  late final ({double lluvia, double humedad, Map<Superficie, double> pisos}) estado = () {
    var llueve = 0, moja = 0.0, m = 0;
    final pisos = <Superficie, double>{};
    for (var i = muestra(salida); i <= muestra(meta); i++, m++) {
      final sup = superficie(i * paso, 0), ll = lluvia[i] * (1 - techo[i]);
      if (ll > .2) llueve++;
      moja += humedadDe(sup, ll);
      pisos[sup] = (pisos[sup] ?? 0) + 1;
    }
    return (lluvia: llueve / m, humedad: moja / m, pisos: {for (final e in pisos.entries) e.key: e.value / m});
  }();

  /// Los que más agarran en promedio.
  late final Neumatico mejorNeumatico = () {
    double suma(Neumatico n) {
      var o = 0.0, gasto = 0.0;
      for (var i = muestra(salida); i <= muestra(meta); i += 2) {
        final sup = superficie(i * paso, 0), ll = lluvia[i] * (1 - techo[i]);
        o += n.en(sup, ll, gasto);
        gasto = min(1, gasto + n.gasta(sup, ll) * 2 * paso / 26);
      }
      return o;
    }

    return Neumatico.values.reduce((a, b) => suma(b) > suma(a) ? b : a);
  }();

  final _obs = <int, List<Obstaculo>>{};

  /// Las rocas, conos y demás de un trozo: salen de la semilla, iguales en todos los teléfonos.
  List<Obstaculo> obstaculos(int trozo) => _obs[trozo] ??= () {
    if (ciudad != null) return const <Obstaculo>[]; // Lo que estorba allí son paredes.
    final l = <Obstaculo>[], azar = Azar(etapa.semilla * 1009 + trozo * 7919);
    if (trozo < 3 || trozo >= trozos || (trozo + 2) * pasosTrozo * paso > meta) return l;
    final b = Bioma.values[bioma[trozo * pasosTrozo]];
    void pon(TipoObstaculo t, double s, double d, double radio, double escala, {double? giro}) {
      final (px, py, pz) = lugar(s, d);
      l.add(Obstaculo(px, py, pz, radio, t, giro ?? azar.da() * 6.28, escala, trozo * 64 + l.length, s, d));
    }

    final s0 = trozo * pasosTrozo * paso, s1 = s0 + pasosTrozo * paso;
    bool aqui(double s) => s >= s0 && s < s1;
    for (final q in detalles) {
      if (q.s > s1 || q.s + q.largo < s0) continue;
      switch (q.que) {
        case Detalle.porton || Detalle.portonAngosto:
          final s = q.s + q.largo * .5, medioPorton = q.que == Detalle.porton ? 2.8 : medioPortonAngosto;
          if (!aqui(s)) continue;
          for (final l in const [-1.0, 1.0]) {
            pon(TipoObstaculo.poste, s, l * medioPorton, .30, 1, giro: en(rumbo, s));
            pon(TipoObstaculo.poste, s, l * (medioPorton + 1.0), .45, 1, giro: en(rumbo, s));
          }
        case Detalle.desvio:
          break;
        case Detalle.pacas:
          final l = (q.s / paso).round() % 4 < 2 ? 1.0 : -1.0;
          for (final (k, e) in [l, -l, l].indexed) {
            final s = q.s + 14 + k * (q.largo - 26) / 2;
            if (!aqui(s)) continue;
            final w = ancho[muestra(s)];
            pon(TipoObstaculo.paca, s, e * (w - .6), .75, 1, giro: en(rumbo, s) + .1);
            // Solo la primera fila lleva dos: con más estorbaban demasiado.
            if (k == 0) pon(TipoObstaculo.paca, s, e * (w - 2.1), .75, 1, giro: en(rumbo, s) - .1);
          }
      }
    }
    // Las vallas que cierran la otra calle, de lado a lado.
    for (final (k, q) in cruces.indexed) {
      if (q.abierto) continue;
      final a = inicioCalle(k) + q.cierre;
      for (var u = -Cruce.medio + .5; u < Cruce.medio; u += .9) {
        final (s, d) = ubicar(x[a] + cos(rumbo[a]) * u, z[a] + sin(rumbo[a]) * u, (q.i + q.cierre) * paso);
        if (aqui(s)) pon(TipoObstaculo.cierre, s, d, .5, 1);
      }
    }
    bool libre(double s) => !detalles.any((q) => q.que != Detalle.desvio && s > q.s - 10 && s < q.s + q.largo + 10) && !cruces.any((q) => s > q.i * paso - 12 && s < q.i * paso + 76);
    for (var k = 0; k < 4; k++) {
      final s = s0 + 4 + azar.da() * 40, i = muestra(s), lado = azar.sale(.5) ? 1.0 : -1.0, que = azar.da();
      if (tunel[i] > 0 || rio[i] > 0 || rio[min(n - 1, i + 6)] > 0 || rio[max(0, i - 6)] > 0 || !libre(s)) continue;
      final w = ancho[i], bo = lado > 0 ? bordeD[i] : bordeI[i], k = curva[i].abs();
      if (k > .016 && que < .42) {
        // Donde se corta la curva: una paca (o una piedra blanca, en el asfalto) que cuida la parte de adentro.
        final dentro = curva[i] > 0 ? 1.0 : -1.0;
        // De las piedras se deja el 40 %, de las pacas y los troncos el 70 %, y de los pilones blancos el 15 %.
        final asfalto = sup[i] == Superficie.asfalto.index;
        if (!azar.sale(asfalto ? .15 : .7)) continue;
        asfalto ? pon(TipoObstaculo.mojon, s, dentro * (w + .75), .38, 1) : pon(TipoObstaculo.paca, s, dentro * (w + .8), .75, 1, giro: rumbo[i]);
      } else if (bo - w > 2.7 && que < .62) {
        final e = .5 + azar.da() * .42;
        final tronco = b == Bioma.bosque && azar.sale(.35);
        if (!azar.sale(tronco ? .62 : .4)) continue;
        pon(tronco ? TipoObstaculo.tronco : TipoObstaculo.roca, s, lado * min(bo + .1, w + 1.2 + e + azar.da() * (bo - w - 1.4)), e, e);
      } else if (k > .010 && que < .82) {
        // En el lado de afuera de las curvas.
        pon(azar.sale(.5) ? TipoObstaculo.llantas : TipoObstaculo.cono, s, (curva[i] > 0 ? -1.0 : 1.0) * (w + .6), .4, 1);
      } else if (que > .90) {
        pon(TipoObstaculo.cono, s, lado * w * .97, .3, 1);
      }
    }
    if (etapa.arboles) _arboles(s0, pon);
    return l;
  }();

  /// Los árboles contra los que se choca, a los dos lados: cada pocos metros uno, más cerca o más lejos del camino. Con su
  /// propio azar, y el último número dice cómo es (menos de 1, un pino; de ahí en adelante, un abedul).
  void _arboles(double s0, void Function(TipoObstaculo t, double s, double d, double radio, double escala, {double? giro}) pon) {
    final azar = Azar(etapa.semilla * 733 + s0.round() * 31);
    for (final lado in const [-1.0, 1.0]) {
      for (var s = s0 + azar.da() * 3; s < s0 + pasosTrozo * paso; s += azar.entre(3.6, 6.4)) {
        final i = muestra(s), w = ancho[i], hay = (lado > 0 ? bordeD : bordeI)[i] - w, q = azar.da(), escala = azar.entre(.8, 1.2), abedul = azar.sale(.42), giro = azar.da() * 6.28;
        if (hay < 4 || tunel[i] > 0 || rio[i] > 0) continue;
        pon(TipoObstaculo.arbol, s, lado * (w + 2.1 + q * (.35 + .65 * q) * (hay - 2.5)), .26 * escala, escala + (abedul ? 1 : 0), giro: giro);
      }
    }
  }
}
