/// Las mascotas que acompañan al jugador en las misiones. Solo datos: lo que hacen está en
/// mundo.dart y cómo se ven, en arte_mascotas.dart.
library;

import 'poderes.dart';

class Mascota {
  const Mascota(this.id, this.nombre, this.oficio, this.habilidad, this.detalle, this.precio, this.ataca, {this.sana = false, this.revive = false});
  final String id, nombre, oficio, habilidad, detalle;

  /// XP que cuesta en la tienda.
  final int precio;

  /// true = ayuda atacando; false = ayuda defendiendo (o sanando, con [sana]).
  final bool ataca;

  /// Ayuda sanando: recarga los corazones.
  final bool sana;

  /// Devuelve la vida (el Fénix).
  final bool revive;
}

/// Segundos entre un zarpazo de Michu y el siguiente, y hasta dónde ve a los enemigos.
const cadaZarpazo = 8.0, vistaMichu = 560.0;

/// Segundos que dura la burbuja verde de Tsunami, y los que descansa después de que se apaga
/// antes de poder cubrir otro golpe.
const duraBurbuja = 2.0, cadaGuardia = 14.0;

/// Segundos entre una sanación de Kody y la siguiente, y lo que se ve el corazón en pantalla.
const cadaSanar = 20.0, duraSanado = 2.2;

const mascotas = [
  Mascota('michu', 'Michu', 'Gato explorador', 'Ataque: zarpazo veloz', 'Cada 8 segundos le lanza un zarpazo al enemigo más cercano.', 2100, true),
  Mascota('tsunami', 'Tsunami', 'Perro rescatista', 'Defensa: ladrido protector', 'Al recibir un golpe te envuelve en una burbuja verde que te protege 2 segundos. Después descansa 14 segundos.', 2450, false),
  Mascota(
    'kody', 'Kody', 'Turpial sanador', 'Sanación: corazones llenos',
    'Vuela siempre sobre ti. Cada 20 segundos te recarga todos los corazones (no te da vidas extra).',
    3500, false, sana: true,
  ),
  Mascota(
    'drago', 'Drago', 'Bebé dragón radiactivo', 'Ataque: aliento radiactivo',
    'Vuela siempre detrás de ti y nadie le hace daño. Cada 10 segundos lanza dos ráfagas seguidas de gas de fuego verde radiactivo en 3 líneas diagonales, con alcance medio.',
    4800, true,
  ),
  Mascota(
    'fenix', 'Fénix', 'Ave de fuego adulta', 'Resurrección: te devuelve la vida',
    'Vuela siempre detrás de ti. Te revive donde caíste y sin gastar vidas: una vez en el recorrido y otra contra el jefe final, al que ataca con 3 ráfagas de fuego en todas las direcciones.',
    6500, false, revive: true,
  ),
];

/// Las mascotas que vuelan (no corren por el suelo): van por el aire también en la avioneta,
/// la moto de agua y el camión.
bool mascotaVuela(String? id) => id == 'kody' || id == 'drago' || id == 'fenix';

/// Segundos entre un ataque de Drago y el siguiente, y hasta dónde ve a los enemigos.
const cadaDrago = 10.0, vistaDrago = medio;

/// Las ráfagas de cada ataque y el tiempo entre una y otra.
const rafagasDrago = 2, pausaRafagaDrago = .2;

Mascota? mascotaDe(String? id) => mascotas.where((m) => m.id == id).firstOrNull;

/// El zarpazo de Michu vuela como un disparo del jugador.
const zarpazo = Poder('michu', 'Zarpazo', Elemento.rayo, precio: 0, alcance: 640, velocidad: 950, fuerza: 2);

/// El gas radiactivo de Drago: 3 líneas en diagonal (al frente, arriba y abajo), como la
/// Supernova pero de alcance medio.
const gasDrago = Poder('drago', 'Aliento radiactivo', Elemento.fuego, precio: 0, alcance: medio, velocidad: 760, lineas: 3, fuerza: 3, abanico: .34);

/// Las ráfagas del Fénix al resucitar contra el jefe, y el tiempo entre una y otra.
const rafagasFenix = 3, pausaRafagaFenix = .34;

/// El tamaño con que se dibuja el Fénix en las misiones (Drago, el bebé, va a .9 pero es más pequeño).
const escalaFenix = .74;

/// Segundos que el Fénix tarda en levantar al jugador, y los que nadie le hace daño después.
const duraRenacer = 1.5, invulRenacer = 3.0;

/// Cada ráfaga del Fénix: un círculo completo de bolas de fuego (16 x 22,5 grados).
const fuegoFenix = Poder('fenix', 'Renacer de fuego', Elemento.fuego, precio: 0, alcance: largo, velocidad: 820, lineas: 16, fuerza: 3, abanico: .39269908169872414);

/// Los disparos que se le mandan al rival del duelo, por su posición: los del jugador y, después,
/// los de las mascotas. Solo se agregan al final.
const poderesEnRed = [...poderes, zarpazo, gasDrago, fuegoFenix];
