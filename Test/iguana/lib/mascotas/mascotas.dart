/// Las mascotas de Pet Battle y sus cinco habilidades. Solo datos y cuentas: cómo se ven está en
/// arte_*.dart y dónde se guardan, en guardado.dart.
library;

import 'elementos.dart';

enum Habilidad {
  vida('Vida', 'Cuánta vida tiene'),
  poder('Poder', 'El daño de sus ataques'),
  defensa('Defensa', 'El daño que aguanta'),
  agilidad('Agilidad', 'Ataca primero, esquiva y da críticos'),
  energia('Energía', 'Para lanzar poderes, resistir estados y curarse');

  const Habilidad(this.nombre, this.detalle);
  final String nombre, detalle;
}

/// Los puntos que se reparten entre las cinco habilidades, y lo mínimo y lo máximo de cada una.
const puntosTotales = 300, minimoHabilidad = 30, maximoHabilidad = 100;

/// Cuántos puntos tiene una mascota en cada habilidad.
class Reparto {
  const Reparto(this.vida, this.poder, this.defensa, this.agilidad, this.energia);
  final int vida, poder, defensa, agilidad, energia;

  int de(Habilidad h) => switch (h) {
    Habilidad.vida => vida,
    Habilidad.poder => poder,
    Habilidad.defensa => defensa,
    Habilidad.agilidad => agilidad,
    Habilidad.energia => energia,
  };

  int get total => vida + poder + defensa + agilidad + energia;

  /// Los puntos que faltan por repartir.
  int get libres => puntosTotales - total;

  bool get valido => libres >= 0 && Habilidad.values.every((h) => de(h) >= minimoHabilidad && de(h) <= maximoHabilidad);

  /// Con [h] en [valor], o lo más cerca que dejen los límites y los puntos libres.
  Reparto con(Habilidad h, int valor) {
    final v = valor.clamp(minimoHabilidad, maximoHabilidad).clamp(minimoHabilidad, de(h) + libres);
    int n(Habilidad o) => o == h ? v : de(o);
    return Reparto(n(Habilidad.vida), n(Habilidad.poder), n(Habilidad.defensa), n(Habilidad.agilidad), n(Habilidad.energia));
  }

  /// La vida con que entra a pelear (sin contar la duración que se escogió, ver [Duracion]).
  int get vidaTotal => 400 + vida * 8;

  /// La energía que recupera en cada turno.
  double get energiaPorTurno => 2.6 + energia / 40;

  /// La probabilidad de un golpe crítico, en partes de 1.
  double get critico => .05 + agilidad * .0015;

  String get texto => [for (final h in Habilidad.values) de(h)].join(',');

  /// El que se guardó con [texto]; null si no sirve (por ejemplo, si cambiaron las reglas).
  static Reparto? deTexto(String? s) {
    final v = [for (final x in (s ?? '').split(',')) int.tryParse(x)];
    if (v.length != Habilidad.values.length || v.contains(null)) return null;
    final r = Reparto(v[0]!, v[1]!, v[2]!, v[3]!, v[4]!);
    return r.valido ? r : null;
  }

  @override
  bool operator ==(Object other) => other is Reparto && other.texto == texto;

  @override
  int get hashCode => texto.hashCode;
}

class Mascota {
  const Mascota(this.id, this.nombre, this.especie, this.elemento, this.detalle, this.porDefecto, {this.vuela = false});
  final String id, nombre, especie, detalle;
  final Elemento elemento;

  /// El reparto con que viene, pensado para lo que es.
  final Reparto porDefecto;
  final bool vuela;
}

/// Cuánta vida llevan todas las mascotas en el combate: el jugador la escoge (en línea vale la mayor de
/// las dos).
enum Duracion {
  normal('Normal', 1),
  larga('Larga', 1.5),
  epica('Épica', 2);

  const Duracion(this.nombre, this.vida);
  final String nombre;
  final double vida;

  static Duracion de(String? s) => values.where((d) => d.name == s).firstOrNull ?? normal;
}

const mascotas = [
  Mascota(
    'exodia', 'Exodia', 'Coloso de piedra', Elemento.tierra,
    'Una montaña que camina. Lento, pero aguanta lo que le echen y cada golpe suyo hace temblar el suelo.',
    Reparto(85, 55, 70, 35, 55),
  ),
  Mascota(
    'drago', 'Drago', 'Bebé dragón radiactivo', Elemento.dragon,
    'Pequeño, veloz y siempre en el aire. Pega duro con su aliento, pero no aguanta mucho castigo.',
    Reparto(65, 75, 55, 55, 50),
    vuela: true,
  ),
  Mascota(
    'cerberus', 'Cerberus', 'Perro infernal de tres cabezas', Elemento.fuego,
    'El guardián del inframundo. Tres cabezas que muerden a la vez, cadenas que roban energía y un aullido que lo enfurece.',
    Reparto(65, 75, 60, 50, 50),
  ),
  Mascota(
    'fenix', 'Fénix', 'Ave de fuego inmortal', Elemento.fuego,
    'Rápida y brillante. Quema, se cura con sus lágrimas y, si la tumban, puede renacer de sus cenizas.',
    Reparto(55, 70, 45, 65, 65),
    vuela: true,
  ),
];

Mascota? mascotaDe(String? id) => mascotas.where((m) => m.id == id).firstOrNull;
