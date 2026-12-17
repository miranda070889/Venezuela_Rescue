/// Los poderes con los que ataca el jugador. Solo datos: el disparo está en mundo.dart.
library;

const corto = 380.0, medio = 680.0, largo = 1200.0;

enum Elemento { rayo, fuego, agua, tierra }

class Poder {
  const Poder(
    this.id,
    this.nombre,
    this.elemento, {
    required this.precio,
    this.creditos = false,
    this.premium = false,
    this.alcance = corto,
    this.velocidad = 850,
    this.rafaga = 1,
    this.lineas = 1,
    this.fuerza = 1,
    this.espera = .32,
    this.abanico = 0,
  });
  final String id, nombre;
  final Elemento elemento;

  /// Lo que cuesta en la tienda (en XP; con [creditos], en créditos).
  final int precio;
  final bool premium, creditos;

  /// Distancia que recorre y qué tan rápido vuela. Al borde de la pantalla hay unos 830
  /// (1030 en teléfonos alargados): [corto] es un tercio, [medio] dos tercios y [largo] la pasa.
  final double alcance, velocidad;

  /// Disparos seguidos por pulsada, y líneas paralelas de cada disparo.
  final int rafaga, lineas;

  /// Daño de cada disparo y segundos entre una pulsada y la siguiente.
  final int fuerza;
  final double espera;

  /// Radianes entre una línea y la siguiente: > 0 abre las líneas en abanico desde el arma
  /// (al frente, arriba y abajo), como minibombas de fuego. 0 = líneas paralelas.
  final double abanico;
}

/// El primero es el que trae el juego: el más sencillo.
const poderes = [
  Poder('rayo1', 'Chispita', Elemento.rayo, precio: 0),
  Poder('rayo2', 'Rayo largo', Elemento.rayo, precio: 1050, alcance: largo, velocidad: 1250, espera: .26),
  Poder('rayo3', 'Tormenta', Elemento.rayo, precio: 3500, premium: true, alcance: largo, velocidad: 1150, rafaga: 3, lineas: 2, espera: .9),
  Poder('fuego1', 'Bola de fuego', Elemento.fuego, precio: 1250, velocidad: 700, fuerza: 2, espera: .42),
  Poder('fuego2', 'Aliento de dragón', Elemento.fuego, precio: 3150, premium: true, alcance: medio, velocidad: 900, rafaga: 3, fuerza: 2, espera: .95),
  Poder('agua1', 'Chorro doble', Elemento.agua, precio: 1050, alcance: medio, velocidad: 1050, rafaga: 2, espera: .42),
  Poder('agua2', 'Olas gemelas', Elemento.agua, precio: 1400, alcance: medio, velocidad: 900, lineas: 2, espera: .4),
  Poder('tierra1', 'Lanzapiedras', Elemento.tierra, precio: 1550, velocidad: 620, lineas: 2, fuerza: 2, espera: .75),
  Poder('tierra2', 'Terremoto', Elemento.tierra, precio: 3850, premium: true, alcance: largo, velocidad: 820, rafaga: 2, lineas: 2, fuerza: 2, espera: 1.15),
  // El más poderoso: dos andanadas seguidas de minibombas de fuego en cinco direcciones (una por línea). Va al final para
  // no cambiar el número de los otros (el duelo los manda por su posición).
  Poder('fuego3', 'Supernova', Elemento.fuego, precio: 150, creditos: true, premium: true, alcance: largo, velocidad: 1000, rafaga: 2, lineas: 5, fuerza: 3, espera: 1.0, abanico: .27),
];

Poder poderDe(String? id) => poderes.firstWhere((p) => p.id == id, orElse: () => poderes.first);
