/// Los cinco elementos de Pet Battle y quién le gana a quién. Cada uno le gana a dos y pierde contra dos.
library;

enum Elemento {
  fuego('Fuego', 0xff6a2a),
  agua('Agua', 0x3aa0ff),
  tierra('Tierra', 0xc89040),
  hielo('Hielo', 0x8fe6ff),
  dragon('Dragón', 0x6ad23c);

  const Elemento(this.nombre, this.color);
  final String nombre;

  /// Su color (rojo, verde y azul), para chapas y brillos.
  final int color;

  /// Los dos a los que les pega más fuerte.
  List<Elemento> get leGanaA => switch (this) {
    fuego => const [hielo, dragon],
    agua => const [fuego, tierra],
    tierra => const [fuego, dragon],
    hielo => const [agua, tierra],
    dragon => const [hielo, agua],
  };

  /// Los dos que le pegan más fuerte a él.
  List<Elemento> get pierdeContra => [for (final e in values) if (e.leGanaA.contains(this)) e];

  /// Por cuánto se multiplica el daño de un poder de este elemento contra una mascota de [otro].
  double contra(Elemento otro) => leGanaA.contains(otro) ? ventaja : (otro.leGanaA.contains(this) ? desventaja : 1);
}

/// Lo que cambia el daño con ventaja y con desventaja de elemento, y lo que suma usar un poder del
/// elemento de la propia mascota.
const ventaja = 1.5, desventaja = .65, bonoPropio = 1.2;
