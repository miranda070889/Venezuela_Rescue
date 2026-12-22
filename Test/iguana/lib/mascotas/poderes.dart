/// Los poderes de cada mascota: seis por cabeza, de los que se llevan cuatro a la pelea (el básico va siempre).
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

  /// Aguanta más. Es el único que se pone uno mismo.
  fortalecido('Fortalecido', 0x5aa8ff);

  const Estado(this.nombre, this.color);
  final String nombre;
  final int color;

  bool get propio => this == fortalecido;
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

  /// Parte de la vida total que recupera.
  final double cura;

  /// El de todos los turnos: gratis y sin espera. Va siempre a la pelea.
  bool get basico => costo == 0 && enfriamiento == 0 && !unaVez;
}

/// Cuántos se llevan a la pelea.
const poderesEnPelea = 4;

const _exodia = [
  Poder('exo_puno', 'Puño de roca', 'Golpe sin elemento. Gratis: nunca te deja sin jugada.', Clase.ataque, Animacion.embestida, base: 42),
  Poder(
    'exo_temblor', 'Temblor', 'Púas de roca bajo el rival. Puede aturdirlo: pierde su próximo turno.', Clase.ataque, Animacion.proyectil,
    elemento: Elemento.tierra, base: 55, costo: 3, estado: Estado.aturdido, probEstado: .35, turnosEstado: 1,
  ),
  Poder(
    'exo_avalancha', 'Avalancha', 'Pega durísimo y con muchos críticos, pero puede fallar.', Clase.ataque, Animacion.proyectil,
    elemento: Elemento.tierra, base: 85, costo: 5, enfriamiento: 2, precision: 80, critico: .25,
  ),
  Poder(
    'exo_muro', 'Muro de piedra', 'Este turno para el 70 % del daño y le devuelve una parte al atacante.', Clase.defensa, Animacion.escudo,
    elemento: Elemento.tierra, costo: 2, enfriamiento: 2, bloquea: .7, devuelve: .3,
  ),
  Poder(
    'exo_ambar', 'Piel de ámbar', 'Recupera algo de vida y aguanta más durante 3 turnos.', Clase.apoyo, Animacion.aura,
    elemento: Elemento.tierra, costo: 4, enfriamiento: 4, cura: .12, estado: Estado.fortalecido, probEstado: 1, turnosEstado: 3,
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
    elemento: Elemento.dragon, base: 70, costo: 3, estado: Estado.radiacion, probEstado: .5, turnosEstado: 3,
  ),
  Poder(
    'dra_garra', 'Garra drenadora', 'Sin elemento. La mitad del daño que hace vuelve como vida.', Clase.ataque, Animacion.embestida,
    base: 62, costo: 3, enfriamiento: 1, roba: .5,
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
    elemento: Elemento.dragon, base: 135, costo: 8, unaVez: true, estado: Estado.radiacion, probEstado: 1, turnosEstado: 3,
  ),
];

/// Los seis de [m], con el básico primero.
List<Poder> poderesDe(Mascota m) => m.id == 'drago' ? _drago : _exodia;

/// Los que lleva si el jugador no escogió: el básico, el de su elemento, la defensa y el definitivo.
List<Poder> poderesPorDefecto(Mascota m) {
  final p = poderesDe(m);
  return [p[0], p[1], p[3], p[5]];
}

/// Los de [m] cuyos nombres clave están en [ids], en su orden; los de por defecto si no forman una selección válida.
List<Poder> poderesElegidos(Mascota m, Iterable<String> ids) {
  final p = [for (final x in poderesDe(m)) if (x.basico || ids.contains(x.id)) x];
  return p.length == poderesEnPelea ? p : poderesPorDefecto(m);
}
