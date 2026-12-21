/// Las dos maneras de pelear. El boxeo es boxeo y nada más; en la calle vale todo.
library;

enum Modalidad {
  /// Sin patadas, combos, ráfagas ni habilidades, con guantes de boxeo, sin cabezal y siempre en el ring.
  boxeo('Boxeo', 'Boxeo puro, en el ring', 'Súbete al ring y compite contra otro jugador con las reglas clásicas del boxeo'),

  /// Con todo, menos el ring: lo nuevo que se invente para la pelea callejera va aquí.
  calle('Street Fight', 'En la calle vale todo', 'Patadas, combos, poderes y objetos especiales');

  const Modalidad(this.nombre, this.lema, this.reglas);
  final String nombre, lema, reglas;

  /// Se vale todo lo que no es boxeo: patadas, combos, habilidades, otros guantes, cabezales y otros lugares.
  bool get valeTodo => this == calle;
}
