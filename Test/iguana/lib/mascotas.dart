/// Las mascotas que acompañan al jugador en las misiones. Solo datos: lo que hacen está en
/// mundo.dart y cómo se ven, en arte_mascotas.dart.
library;

import 'poderes.dart';

class Mascota {
  const Mascota(this.id, this.nombre, this.oficio, this.habilidad, this.detalle, this.precio, this.ataca, {this.sana = false});
  final String id, nombre, oficio, habilidad, detalle;

  /// XP que cuesta en la tienda.
  final int precio;

  /// true = ayuda atacando; false = ayuda defendiendo (o sanando, con [sana]).
  final bool ataca;

  /// Ayuda sanando: recarga los corazones.
  final bool sana;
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
];

Mascota? mascotaDe(String? id) => mascotas.where((m) => m.id == id).firstOrNull;

/// El zarpazo de Michu vuela como un disparo del jugador.
const zarpazo = Poder('michu', 'Zarpazo', Elemento.rayo, precio: 0, alcance: 640, velocidad: 950, fuerza: 2);
