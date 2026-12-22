/// Los poderes de cada mascota: seis por cabeza, y los seis van a la pelea.
/// Solo datos; lo que hacen en el combate está en combate.dart.
library;

import 'elementos.dart';
import 'mascotas.dart';

enum Clase { ataque, defensa, apoyo }

/// Lo que le puede quedar puesto a una mascota por unos turnos.
enum Estado {
  /// Pierde su próximo turno.
  aturdido('Aturdido', 0xffd23a),

  /// Pierde vida al final de cada turno.
  radiacion('Radiación', 0x6ad23c),

  /// Sus ataques pegan menos.
  intimidado('Intimidado', 0xc07aff),

  /// Aguanta más (se lo pone uno mismo).
  fortalecido('Fortalecido', 0x5aa8ff),

  /// Pierde un poco de vida al final de cada turno y se cura la mitad.
  quemado('Quemadura', 0xff7a2a),

  /// Sus ataques pegan más (se lo pone uno mismo).
  furia('Furia', 0xff4a5a),

  /// Si cae mientras le dure, vuelve con parte de su vida (se lo pone uno mismo).
  renacer('Renacer', 0xffd040);

  const Estado(this.nombre, this.color);
  final String nombre;
  final int color;

  bool get propio => this == fortalecido || this == furia || this == renacer;

  /// Los que le hacen mal a quien los tiene (los que quita una limpieza).
  bool get malo => !propio;
}

/// Cómo se ve al lanzarlo.
enum Animacion { embestida, proyectil, escudo, aura, rugido, definitivo }

class Poder {
  const Poder(
    this.id,
    this.nombre,
    this.detalle,
    this.clase,
    this.animacion, {
    this.elemento,
    this.base = 0,
    this.costo = 0,
    this.enfriamiento = 0,
    this.precision = 100,
    this.critico = 0,
    this.unaVez = false,
    this.estado,
    this.probEstado = 0,
    this.turnosEstado = 0,
    this.roba = 0,
    this.perfora = 0,
    this.bloquea = 0,
    this.devuelve = 0,
    this.esquiva = 0,
    this.cura = 0,
    this.golpes = 1,
    this.quitaEnergia = 0,
    this.prioridad = false,
    this.seguro = false,
    this.limpia = false,
  });
  final String id, nombre, detalle;
  final Clase clase;
  final Animacion animacion;

  /// null: sin elemento (ni ventaja ni desventaja).
  final Elemento? elemento;

  /// La fuerza del golpe, antes de las cuentas.
  final int base;

  /// La energía que gasta y los turnos que hay que esperar para repetirlo.
  final int costo, enfriamiento;

  /// De 0 a 100: lo fácil que es acertarlo.
  final int precision;

  /// Lo que suma a la probabilidad de crítico (partes de 1).
  final double critico;

  /// El definitivo: una sola vez por combate.
  final bool unaVez;

  /// El estado que pone (al rival, o a uno mismo si es [Estado.propio]), con qué probabilidad y por cuántos turnos.
  final Estado? estado;
  final double probEstado;
  final int turnosEstado;

  /// Parte del daño que vuelve como vida, y parte de la defensa del rival que no cuenta.
  final double roba, perfora;

  /// Defensas: parte del daño que para, parte que le devuelve al atacante y probabilidad de esquivarlo del todo.
  final double bloquea, devuelve, esquiva;

  /// Parte de la vida total que recupera (también en una defensa).
  final double cura;

  /// Cuántas veces pega: [base] es lo de cada golpe, y cada uno puede ser crítico.
  final int golpes;

  /// La energía que le quita al rival (y se queda quien la quita).
  final double quitaEnergia;

  /// Ataca antes que los demás ataques y los apoyos (las defensas siguen yendo primero).
  final bool prioridad;

  /// No falla ni se puede esquivar (los bloqueos sí lo frenan).
  final bool seguro;

  /// Le quita a quien lo usa los estados malos que tenga.
  final bool limpia;

  /// El de todos los turnos: gratis y sin espera. Va siempre a la pelea.
  bool get basico => costo == 0 && enfriamiento == 0 && !unaVez;
}

/// Cuántos se llevan a la pelea: todos.
const poderesEnPelea = 6;

const _exodia = [
  Poder('exo_puno', 'Puño de roca', 'Golpe sin elemento. Gratis: nunca te deja sin jugada.', Clase.ataque, Animacion.embestida, base: 42),
  Poder(
    'exo_temblor', 'Temblor', 'Púas de roca bajo el rival. Puede aturdirlo: pierde su próximo turno.', Clase.ataque, Animacion.proyectil,
    elemento: Elemento.tierra, base: 50, costo: 3, estado: Estado.aturdido, probEstado: .25, turnosEstado: 1,
  ),
  Poder(
    'exo_avalancha', 'Avalancha', 'Pega durísimo y con muchos críticos, pero puede fallar.', Clase.ataque, Animacion.proyectil,
    elemento: Elemento.tierra, base: 80, costo: 5, enfriamiento: 2, precision: 80, critico: .25,
  ),
  Poder(
    'exo_muro', 'Muro de piedra', 'Este turno para el 70 % del daño y le devuelve una parte al atacante.', Clase.defensa, Animacion.escudo,
    elemento: Elemento.tierra, costo: 2, enfriamiento: 3, bloquea: .7, devuelve: .3,
  ),
  Poder(
    'exo_ambar', 'Piel de ámbar', 'Recupera algo de vida y aguanta más durante 3 turnos.', Clase.apoyo, Animacion.aura,
    elemento: Elemento.tierra, costo: 4, enfriamiento: 5, cura: .06, estado: Estado.fortalecido, probEstado: 1, turnosEstado: 3,
  ),
  Poder(
    'exo_coloso', 'Furia del coloso', 'Definitivo: una vez por combate. Atraviesa la mitad de la defensa.', Clase.ataque, Animacion.definitivo,
    elemento: Elemento.tierra, base: 115, costo: 8, unaVez: true, perfora: .5,
  ),
];

const _drago = [
  Poder('dra_mordisco', 'Mordisco', 'Golpe sin elemento, con más críticos. Gratis.', Clase.ataque, Animacion.embestida, base: 44, critico: .12),
  Poder(
    'dra_aliento', 'Aliento radiactivo', 'Puede dejar Radiación: el rival pierde vida 3 turnos seguidos.', Clase.ataque, Animacion.proyectil,
    elemento: Elemento.dragon, base: 76, costo: 3, estado: Estado.radiacion, probEstado: .5, turnosEstado: 3,
  ),
  Poder(
    'dra_garra', 'Garra drenadora', 'Sin elemento. La mitad del daño que hace vuelve como vida.', Clase.ataque, Animacion.embestida,
    base: 76, costo: 3, enfriamiento: 1, roba: .5,
  ),
  Poder(
    'dra_vuelo', 'Vuelo esquivo', 'Este turno es muy probable que esquive el ataque del rival.', Clase.defensa, Animacion.escudo,
    elemento: Elemento.dragon, costo: 2, enfriamiento: 2, esquiva: .75,
  ),
  Poder(
    'dra_rugido', 'Rugido', 'Intimida: los ataques del rival pegan menos durante 3 turnos.', Clase.apoyo, Animacion.rugido,
    costo: 2, enfriamiento: 3, estado: Estado.intimidado, probEstado: 1, turnosEstado: 3,
  ),
  Poder(
    'dra_supernova', 'Supernova verde', 'Definitivo: una vez por combate. Deja Radiación segura.', Clase.ataque, Animacion.definitivo,
    elemento: Elemento.dragon, base: 150, costo: 8, unaVez: true, estado: Estado.radiacion, probEstado: 1, turnosEstado: 3,
  ),
];

const _cerberus = [
  Poder(
    'cer_triple', 'Triple mordida', 'Sin elemento. Muerde con las tres cabezas: tres golpes, cada uno puede ser crítico. Gratis.', Clase.ataque, Animacion.embestida,
    base: 18, golpes: 3, precision: 95,
  ),
  Poder(
    'cer_colmillos', 'Colmillos ígneos', 'Puede dejar Quemadura: pierde vida 3 turnos y se cura la mitad.', Clase.ataque, Animacion.proyectil,
    elemento: Elemento.fuego, base: 68, costo: 3, estado: Estado.quemado, probEstado: .35, turnosEstado: 3,
  ),
  Poder(
    'cer_cadenas', 'Cadenas del Hades', 'Sin elemento. No fallan, atraviesan la mitad de la defensa y le roban 3 de energía al rival.', Clase.ataque, Animacion.embestida,
    base: 50, costo: 2, enfriamiento: 2, seguro: true, perfora: .5, quitaEnergia: 3,
  ),
  Poder(
    'cer_guardian', 'Guardián de la puerta', 'Este turno para la mitad del daño y muerde de vuelta: devuelve la mitad.', Clase.defensa, Animacion.escudo,
    elemento: Elemento.fuego, costo: 2, enfriamiento: 2, bloquea: .5, devuelve: .5,
  ),
  Poder(
    'cer_aullido', 'Aullido infernal', 'Entra en Furia: sus ataques pegan un 35 % más durante 3 turnos.', Clase.apoyo, Animacion.rugido,
    elemento: Elemento.fuego, costo: 3, enfriamiento: 4, estado: Estado.furia, probEstado: 1, turnosEstado: 3,
  ),
  Poder(
    'cer_infierno', 'Infierno de tres cabezas', 'Definitivo: una vez por combate. Tres llamaradas y Quemadura segura.', Clase.ataque, Animacion.definitivo,
    elemento: Elemento.fuego, base: 44, golpes: 3, costo: 8, unaVez: true, estado: Estado.quemado, probEstado: 1, turnosEstado: 3,
  ),
];

const _fenix = [
  Poder('fen_ala', 'Ala veloz', 'Sin elemento. Siempre ataca primero (las defensas van antes). Gratis.', Clase.ataque, Animacion.embestida, base: 38, prioridad: true),
  Poder(
    'fen_bola', 'Bola de fuego', 'Puede dejar Quemadura: pierde vida 3 turnos y se cura la mitad.', Clase.ataque, Animacion.proyectil,
    elemento: Elemento.fuego, base: 60, costo: 3, estado: Estado.quemado, probEstado: .3, turnosEstado: 3,
  ),
  Poder(
    'fen_solar', 'Rayo solar', 'Luz pura, sin elemento: no falla y atraviesa cualquier esquiva.', Clase.ataque, Animacion.proyectil,
    base: 84, costo: 5, enfriamiento: 2, seguro: true,
  ),
  Poder(
    'fen_cenizas', 'Velo de cenizas', 'Este turno para la mitad del daño, y quien lo ataque puede quemarse.', Clase.defensa, Animacion.escudo,
    elemento: Elemento.fuego, costo: 2, enfriamiento: 3, bloquea: .5, estado: Estado.quemado, probEstado: .5, turnosEstado: 3,
  ),
  Poder(
    'fen_lagrimas', 'Lágrimas de fénix', 'Recupera vida y se quita Radiación, Quemadura, Intimidado y Aturdido.', Clase.apoyo, Animacion.aura,
    elemento: Elemento.fuego, costo: 4, enfriamiento: 5, cura: .08, limpia: true,
  ),
  Poder(
    'fen_renacer', 'Renacer', 'Definitivo: una vez por combate. Si cae en los próximos 6 turnos, renace con la cuarta parte de su vida.', Clase.apoyo, Animacion.aura,
    elemento: Elemento.fuego, costo: 6, unaVez: true, estado: Estado.renacer, probEstado: 1, turnosEstado: 6,
  ),
];

/// La vida con que renace quien tiene Renacer (parte de la total).
const vidaRenacer = .25;

/// Los seis de [m], con el básico primero.
List<Poder> poderesDe(Mascota m) => switch (m.id) {
  'drago' => _drago,
  'cerberus' => _cerberus,
  'fenix' => _fenix,
  _ => _exodia,
};
