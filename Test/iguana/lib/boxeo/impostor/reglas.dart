/// El Impostor: los números, las gemas, las misiones, las pistas y las frases. Nada de esto lo usan las otras modalidades.
library;

import 'dart:math';
import 'dart:ui';

import '../atuendo.dart';

/// Cuántos juegan, y cuántos rounds son.
const minJugadores = 3, maxJugadores = 6, rondas = 7;

/// Cuántas personas hacen falta en una sala para completarla con máquinas.
const minConMaquinas = 2;

/// Cuánto se ve al empezar la tarjeta que le dice a cada uno qué le tocó (s; los últimos tres, la cuenta).
const segundosPapel = 12.0;

/// Lo que dura votar y ver qué salió (s).
const segundosVoto = 15.0, segundosVeredicto = 6.0;

/// Lo que se queda en el piso el que tumban (s).
const segundosEnPiso = 10.0;

/// El ataque especial del impostor: la chance de matar, cada cuánto lo puede usar (s) y cuánto espera al empezar el round.
/// Mata a uno por round, a lo sumo.
const chanceEspecial = .45, esperaEspecial = 60.0, graciaEspecial = 20.0, alcanceEspecial = 1.35;

/// Cuánto deja trancada una puerta, cuánto espera después para trancar otra (s), y cuántos toques hacen falta para forzarla.
const segundosTranca = 60.0, esperaTranca = 20.0, toquesPuerta = 15;

/// Corriendo: cuántas veces más rápido que caminando, y cuánta energía gasta por segundo (en Street Fight, 1.55 y 10).
const rapidezImpostor = 1.95, gastoImpostor = 5.0;

/// Dos gemas por jugador.
int gemasPara(int jugadores) => 2 * jugadores;

/// Con cuántas gana el impostor, si las lleva encima: la mitad.
int gemasDelImpostor(int todas) => (todas / 2).ceil();

enum ColorGema {
  roja('roja', 'rojas', Color(0xffff2d3f)),
  verde('verde', 'verdes', Color(0xff22e06a)),
  azul('azul', 'azules', Color(0xff2f8cff)),
  morada('morada', 'moradas', Color(0xffb44dff));

  const ColorGema(this.nombre, this.varias, this.color);
  final String nombre, varias;
  final Color color;
}

/// El color del bolso de cada puesto: también es el de su nombre.
const coloresBolso = [Color(0xffd2262b), Color(0xff2a62d8), Color(0xffe0a010), Color(0xff16a457), Color(0xffd92a7c), Color(0xffb4bcc8)];
const nombresBolso = ['rojo', 'azul', 'amarillo', 'verde', 'rosado', 'blanco'];

/// Dónde se pueden esconder las gemas: (x, z, piso), por toda la urbanización. Los revisa impostor_test.dart.
const sitiosGemas = [
  // La casa: el porche, el salón, el pasillo, el patio y la placa.
  (-3.4, 7.7, 0), (-1.6, 6.9, 0), (-3.5, 9.8, 1), (1.6, 8.0, 1), (-3.4, 7.2, 1), (3.2, 14.6, 1), (-3.4, 12.8, 1), (1.7, 12.8, 1), (-3.4, 20.8, 2), (3.0, 20.4, 2), (.6, 22.6, 2), (3.1, 17.6, 2),
  // Por dentro.
  (-3.0, 9.6, 0), (-3.9, 14.2, 0), (-1.5, 12.5, 0), (3.9, 13.6, 0), (3.8, 16.9, 0), (-4.2, 16.0, 0), (-1.8, 17.6, 0), (.2, 19.4, 0), (3.6, 22.4, 0), (.2, 22.7, 0), (2.4, 25.2, 0), (3.8, 24.9, 0),
  // La cuadra y el callejón.
  (-5.6, 2.0, 0), (5.4, -1.0, 0), (6.8, 9.2, 0), (12.4, 9.0, 0), (20.5, 1.8, 0), (28.0, -.6, 0), (-13.6, 1.8, 0), (-22.6, 9.4, 0), (-29.6, 8.2, 0), (-39.0, 1.6, 0), (-7.4, 9.0, 0), (-10.45, 11.8, 1), (-26.6, -9.2, 0),
  // Los patios del frente.
  (-6.0, -7.8, 0), (-12.0, -8.2, 0), (5.4, -8.8, 0), (11.2, -8.6, 0), (1.4, -4.6, 0),
  // La calle A y la placita.
  (-17.0, -12.0, 0), (-20.4, -25.0, 0), (-16.6, -33.0, 0), (-20.2, -41.0, 0), (-17.2, -52.0, 0), (-29.0, -20.6, 0), (-28.6, -53.2, 0), (-24.6, -16.0, 0),
  // La calle B, el porche verde, la terraza y las rejas negras.
  (13.0, -12.0, 0), (16.6, -20.0, 0), (12.8, -33.0, 0), (16.4, -41.0, 0), (13.4, -52.5, 0), (8.6, -29.4, 0), (22.0, -30.4, 0), (24.2, -9.4, 0),
];

/// Cuántos de esos sitios son de la casa: ahí va la mitad de las gemas, y las demás, por las calles.
const sitiosDeCasa = 24;

/// Dónde van las [n] gemas de una partida: separadas unas de otras, y las mismas en todos los teléfonos.
List<(double, double, int)> repartirGemas(int n, int semilla) {
  final azar = Random(semilla + 31), r = <(double, double, int)>[];
  void pon(List<(double, double, int)> de, int cuantas) {
    final l = [...de]..shuffle(azar);
    // Primero lejos unas de otras; si no alcanzan los sitios, más juntas.
    for (final lejos in const [7.0, 4.0, 1.0]) {
      for (final s in l) {
        if (cuantas == 0) return;
        if (r.any((o) => o == s || (o.$3 == s.$3 && sqrt(pow(o.$1 - s.$1, 2) + pow(o.$2 - s.$2, 2)) < lejos))) continue;
        r.add(s);
        cuantas--;
      }
    }
  }

  pon(sitiosGemas.sublist(0, sitiosDeCasa), n ~/ 2);
  pon(sitiosGemas.sublist(sitiosDeCasa), n - n ~/ 2);
  return r;
}

/// De qué puesto es el impostor.
int impostorDe(int jugadores, int semilla) => Random(semilla * 7 + 13).nextInt(jugadores);

// --- Las misiones ---------------------------------------------------------------------------------------------

enum TipoMision { color, guarda, noquea, puertas, visita, closet, invicto, roba }

class Mision {
  Mision(this.tipo, this.texto, this.meta, {this.color});
  final TipoMision tipo;
  final String texto;
  final int meta;
  final ColorGema? color;
  double lleva = 0;
  bool get lista => lleva >= meta;
}

/// Las tres de un jugador. [colores]: de qué color son las gemas de esta partida.
List<Mision> misionesDe(int puesto, int semilla, List<ColorGema> colores) {
  final azar = Random(semilla * 31 + puesto * 101 + 5);
  final hay = [for (final c in ColorGema.values) if (colores.where((k) => k == c).length >= 2) c]..shuffle(azar);
  Mision una(TipoMision t) => switch (t) {
    TipoMision.color => Mision(t, 'Consigue 2 gemas ${hay.first.varias}', 2, color: hay.first),
    TipoMision.guarda => Mision(t, 'Guarda 2 gemas en el cofre', 2),
    TipoMision.noquea => Mision(t, 'Noquea a un peleador', 1),
    TipoMision.puertas => Mision(t, 'Cierra 3 puertas', 3),
    TipoMision.visita => Mision(t, 'Pasa por la placa, la cocina y el garage en un mismo round', 3),
    TipoMision.closet => Mision(t, 'Escóndete 15 segundos en el closet', 15),
    TipoMision.invicto => Mision(t, 'Termina un round sin que te tumben', 1),
    TipoMision.roba => Mision(t, 'Quítale gemas a otro peleador', 1),
  };
  final l = [for (final t in TipoMision.values) if (t != TipoMision.color || hay.isNotEmpty) t]..shuffle(azar);
  return [for (final t in l.take(3)) una(t)];
}

// --- Las pistas -----------------------------------------------------------------------------------------------

/// Cómo se llama un color, a ojo. [f]: en femenino.
String nombreDeColor(int k, {bool f = false}) {
  final r = (k >> 16 & 255) / 255, g = (k >> 8 & 255) / 255, b = (k & 255) / 255, alto = max(r, max(g, b)), bajo = min(r, min(g, b)), d = alto - bajo;
  if (alto < .24) return f ? 'negra' : 'negro';
  if (d < .12) return alto > .80 ? (f ? 'blanca' : 'blanco') : 'gris';
  var h = alto == r ? (g - b) / d : (alto == g ? 2 + (b - r) / d : 4 + (r - g) / d);
  h = (h * 60 + 360) % 360;
  if (h < 16 || h >= 345) return f ? 'roja' : 'rojo';
  if (h < 40) return alto < .55 || d < .35 ? 'marrón' : 'naranja';
  if (h < 66) return d < .35 ? 'beige' : (f ? 'amarilla' : 'amarillo');
  if (h < 165) return 'verde';
  if (h < 250) return 'azul';
  if (h < 300) return f ? 'morada' : 'morado';
  return f ? 'rosada' : 'rosado';
}

String _pantalon(Atuendo a) => 'el pantalón ${nombreDeColor(a.largo?.base ?? a.corto.base)}';
String _guantes(Atuendo a) => a.tipo == TipoGuante.ninguno ? 'las manos sin guantes' : 'guantes ${guantes[a.guante].nombre.toLowerCase()}';
String _camisa(Atuendo a) => a.prenda.corte == Corte.nada ? 'nada encima (ni camisa ni chaqueta)' : '${a.prenda.corte == Corte.chaqueta ? 'chaqueta' : 'guardacamisa'} ${nombreDeColor(a.prenda.base, f: true)}';
String _zapatos(Atuendo a) => 'zapatos ${coloresZapato[a.colorZapato].nombre.toLowerCase()}';

/// Lo que se le puede ir contando a [puesto] sobre el impostor. Ninguna lo señala: siempre hay al menos otro que
/// también cumple. [ropas]: en el orden de los puestos.
List<String> pistasDe(List<Atuendo> ropas, int impostor, int puesto, int semilla) {
  final azar = Random(semilla * 17 + puesto * 7 + 3), buenas = <String>[], flojas = <String>[];
  for (final como in [_pantalon, _guantes, _camisa, _zapatos]) {
    final suyo = como(ropas[impostor]), iguales = ropas.where((a) => como(a) == suyo).length;
    if (iguales == ropas.length) {
      flojas.add('El impostor lleva $suyo');
    } else if (iguales > 1) {
      buenas.add('El impostor lleva $suyo');
    } else {
      // Es el único: se dice junto con lo de otro. A todos se les dice el mismo, que dos pistas distintas no lo señalen.
      final otros = {for (final a in ropas) if (como(a) != suyo) como(a)}.toList(), dos = [suyo, otros[Random(semilla + suyo.length).nextInt(otros.length)]]..sort();
      buenas.add('El impostor lleva ${dos.join(' o ')}');
    }
  }
  return [...buenas..shuffle(azar), ...flojas];
}

// --- Las frases -----------------------------------------------------------------------------------------------

/// Lo que se puede decir al votar. {x}: el que se tenga marcado.
const frases = [
  'Sospecho de {x}',
  'Vi a {x} matar a alguien',
  '{x} me robó las gemas',
  'Vi a {x} trancar una puerta',
  '{x} es inocente',
  'Yo no soy el impostor',
  'Estaba guardando gemas',
  'No votemos a nadie',
];
bool fraseConNombre(int i) => frases[i].contains('{x}');

// --- Cómo termina ---------------------------------------------------------------------------------------------

/// El número es lo que viaja en línea.
enum FinImpostor {
  cofre(false, 'Todas las gemas están en el cofre'),
  expulsado(false, 'Sacaron al impostor en la votación'),
  muerto(false, 'Mataron al impostor'),
  abandono(false, 'El impostor dejó la partida'),
  gemas(true, 'El impostor se quedó con la mitad de las gemas'),
  todos(true, 'El impostor quedó solo'),
  tiempo(true, 'Se acabaron los rounds y nadie sacó al impostor');

  const FinImpostor(this.impostor, this.texto);

  /// Gana él (si no, los vecinos).
  final bool impostor;
  final String texto;
}
