/// Los superpoderes de la tienda (sección Super). Solo datos: lo que hacen está en mundo.dart
/// y cómo se ven, en arte_super.dart.
///
/// Se lleva uno a la vez y se usa una sola vez por partida, con su botón. En el camión
/// (mundo 9) no se puede usar ninguno.
library;

class Superpoder {
  const Superpoder(this.id, this.nombre, this.efecto, this.detalle, this.precio, this.dura, this.color);
  final String id, nombre, efecto, detalle;

  /// XP que cuesta en la tienda.
  final int precio;

  /// Segundos que dura el efecto.
  final double dura;

  /// Color del botón y del brillo.
  final int color;
}

/// Regeneración: cada cuántos segundos llena los corazones.
const cadaRegenera = 5.0;


/// Super salto: cuánto más rápido sale el salto (√2: el doble de alto) y cuánto más rápido
/// avanza en el aire (con √2 de tiempo en el aire, el doble de lejos).
const fuerzaSuperSalto = 1.4142;

const superpoderes = [
  Superpoder('invisible', 'Invisible', 'Nadie te hace daño', 'Te vuelves transparente como un fantasma: durante 20 segundos nada te hace daño.', 50, 20, 0xff9ad8ff),
  Superpoder('tormenta', 'Tormenta de truenos', 'Relámpagos del cielo', 'Durante 15 segundos caen relámpagos por toda la pantalla y vencen al instante a todos los enemigos que se vean. No sirve contra los jefes: ahí queda bloqueada. El cóndor no cae.', 60, 15, 0xffffe050),
  Superpoder('iman', 'Imán cósmico', 'Atrae los mangos', 'Durante 25 segundos todos los mangos que se ven en la pantalla vuelan hacia ti.', 10, 25, 0xffff9a3c),
  Superpoder('regenera', 'Regeneración', 'Corazones llenos x6', 'Durante 30 segundos te llena los corazones cada 5 segundos: 6 veces seguidas. No te da vidas extra.', 30, 30, 0xffff6a80),
  Superpoder('salto', 'Super salto', 'Saltas el doble', 'Durante 30 segundos saltas el doble de alto y el doble de lejos. No sirve en la avioneta, la moto de agua ni buceando.', 40, 30, 0xff7ad860),
];

Superpoder? superDe(String? id) => superpoderes.where((s) => s.id == id).firstOrNull;
