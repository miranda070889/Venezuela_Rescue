/// Las reglas y los números del Rally, todos juntos para afinarlos. Los cuatro autos corren exactamente igual.
library;

import 'autos.dart';

/// Sube cuando dos teléfonos con versiones distintas no harían lo mismo (pista, física que se ve, mensajes).
const versionRally = 23;

/// Sube cuando un tiempo de antes ya no se puede comparar: cambió una pista, o cómo se maneja el auto. Los récords empiezan de
/// cero.
const versionRecords = 1;

const maxAutos = 4, maxEtapas = 20, etapasPorDefecto = 5;
const pasoFisica = 1 / 60;

/// Desde que llega el primero, lo que tienen los demás para llegar; lo que se le suma además al que no llega; y lo que
/// dura una etapa si no llega nadie.
const segundosParaLlegar = 60.0, segundosDeCastigo = 30.0, topeEtapa = 720.0;

// --- El auto. ---
// Cómo acelera, frena y agarra está en manejo.dart.
const velocidadMaxima = 175 / 3.6, reversaMaxima = 9.0;
const medioLargo = 2.05, medioAncho = .93;

/// Lo que pierde de velocidad máxima y de aceleración por cada parte dañada, según su color (sana, amarilla, naranja, roja).
/// Se suman las cuatro partes, hasta [castigoTope]: destruido del todo, todavía sube las cuestas y llega a la meta.
const castigoDano = [0.0, .02, .08, .15], castigoTope = .45;

/// El turbo: cuánto suma, cuánto dura y cuánto hay que esperar después (segundos).
const turboSuma = 30 / 3.6, turboDura = 10.0, turboEspera = 40.0;

/// Los golpes, por la velocidad contra lo golpeado: iguales para todos. El leve solo raya (amarillo); el mediano sube un
/// grado cada vez, así que el rojo llega al tercero; el fuerte deja en naranja, y el siguiente ya es rojo; y el brutal,
/// de frente a más de cien, rompe de una vez.
const golpeLeve = 20 / 3.6, golpeMediano = 40 / 3.6, golpeFuerte = 80 / 3.6, golpeBrutal = 100 / 3.6;

enum Color4 {
  /// Los ocho de rally, cada uno con su carrocería y su pintura. Todos se manejan igual.
  chucho('El Chucho', 0xffff8a1c, Modelo.chucho),
  impreza('Impreza', 0xff1c50e0, Modelo.impreza),
  citroen('Citroën C3', 0xffd3121e, Modelo.citroen),
  lancer('Lancer', 0xfff1f2f3, Modelo.lancer),
  toyota('Toyota', 0xff343a46, Modelo.toyota),
  hyundai('Hyundai i20', 0xff8d9ab4, Modelo.hyundai),
  bmw('BMW', 0xff0c0d12, Modelo.bmw),
  // En el mapa va amarillo: naranja se confundiría con El Chucho.
  ford('Ford Focus', 0xffffd21c, Modelo.ford);

  const Color4(this.nombre, this.valor, this.modelo);
  final Modelo modelo;
  final String nombre;
  final int valor;

  /// El color de su placa: la del Lancer va roja, porque blanca no se vería; y la del Ford, naranja como él.
  int get placa => switch (this) { lancer => 0xffd01818, ford => 0xffff7a08, _ => valor };

  /// La del BMW es toda negra, con las letras grises en relieve.
  bool get placaNegra => this == bmw;

  /// Su foto, para escogerlo.
  String get foto => 'assets/rally/mini_$name.webp';
}

enum Superficie {
  asfalto(1.0, .25, .13),
  tierra(.74, .6, .20),
  arena(.66, 1.3, .24),
  nieve(.56, .7, .25),
  lodo(.48, 3.6, .27),
  charco(.52, 2.4, .20),
  vado(.58, 5.2, .22),
  fuera(.50, 3.4, .26),
  grava(.70, .7, .22);

  const Superficie(this.agarre, this.resiste, this.resbala);

  /// Cuánto se agarra (parte del asfalto seco), cuánto frena por sí solo (m/s²), y con qué ángulo de la llanta (rad)
  /// agarra más: mientras más suelto el piso, más de lado hay que ir.
  final double agarre, resiste, resbala;
}

/// Lo mojado que está el suelo, de 0 a 1: lo que ese piso ya trae y lo que le llueve encima.
double humedadDe(Superficie s, double lluvia) {
  final trae = switch (s) {
    Superficie.asfalto || Superficie.arena => 0.0,
    Superficie.tierra || Superficie.grava => .15,
    Superficie.fuera => .3,
    Superficie.nieve => .7,
    Superficie.lodo || Superficie.charco || Superficie.vado => 1.0,
  };
  return trae + (1 - trae) * lluvia.clamp(0.0, 1.0);
}

/// Los cauchos. Se escogen antes de cada etapa, y solo cambian cuánto agarra el auto según lo mojado que esté el suelo: ni el
/// motor, ni el peso, ni la velocidad. El apropiado agarra como antes de que hubiera cauchos (los récords siguen valiendo); el equivocado, menos.
enum Neumatico {
  seco('Seco', 'Casi liso. El que más agarra en seco; en los charcos patina.', 0xffffd21c),
  intermedio('Intermedios', 'Para piso húmedo, o si llueve a ratos. Nunca falla del todo.', 0xff3ecf6a),
  lluvia('Lluvia', 'Surcos hondos que sacan el agua. En seco se gasta.', 0xff3a9bff);

  const Neumatico(this.nombre, this.para, this.valor);
  final String nombre, para;
  final int valor;

  /// Por cuánto se multiplica el agarre con esa [humedad] (0 a 1). Se cruzan cerca de .22 y de .64.
  double agarre(double humedad) => switch (this) {
    seco => 1 - .165 * humedad,
    intermedio => humedad < .45 ? .947 + .034 * humedad / .45 : .981 - .054 * (humedad - .45) / .55,
    lluvia => .893 + .107 * humedad,
  };

  /// Lo que agarra en ese piso, con lo que le llueve encima y lo [gastado] que va (0 a 1). En un charco el liso flota: no tiene por
  /// dónde sacar el agua. Y el de lluvia, gastado, agarra menos en todas partes.
  double en(Superficie s, double llueve, [double gastado = 0]) =>
      agarre(humedadDe(s, llueve)) * (this == seco && (s == Superficie.charco || s == Superficie.vado) ? flotaEnCharco : 1) * (1 - quitaGastado * gastado);

  /// Cuánto se gasta por metro (0 a 1): solo el de lluvia, que es blando, y solo donde no hay agua que lo enfríe.
  double gasta(Superficie s, double llueve) => this == lluvia ? (1 - humedadDe(s, llueve) / .3).clamp(0.0, 1.0) / metrosParaGastarse : 0;
}

/// Qué parte del agarre le queda al caucho de seco en un charco (además de lo que pierde por mojado), qué parte pierde el de lluvia
/// ya gastado, y en cuántos metros de pavimento seco se gasta del todo.
const flotaEnCharco = .78, quitaGastado = .07, metrosParaGastarse = 3000.0;

/// Lo que hay para escoger los cauchos antes de cada etapa (ms).
const paraEscoger = 15000;

/// El puesto en la etapa de cada uno (0 el primero), o null si no llegó a tiempo. [tiempos]: en ms, o null si no llegó.
/// Con el mismo tiempo comparten puesto.
List<int?> puestosDeEtapa(List<int?> tiempos) {
  final llegaron = [for (final t in tiempos) ?t]..sort();
  if (llegaron.isEmpty) return [for (final _ in tiempos) null];
  final cierre = llegaron.first + (segundosParaLlegar * 1000).round();
  return [for (final t in tiempos) t == null || t > cierre ? null : llegaron.indexOf(t)];
}

/// Lo que se le suma a cada uno por una etapa (ms): su tiempo, si llegó; si no, el del primero más el plazo y el castigo.
List<int> tiemposDeEtapa(List<int?> tiempos) {
  final puestos = puestosDeEtapa(tiempos), llegaron = [for (final t in tiempos) ?t]..sort();
  final base = llegaron.isEmpty ? (topeEtapa * 1000).round() : llegaron.first + (segundosParaLlegar * 1000).round();
  final castigado = base + (segundosDeCastigo * 1000).round();
  return [for (final (i, t) in tiempos.indexed) puestos[i] == null ? castigado : t!];
}

/// Lo acumulado en todas las etapas: gana el que menos tiempo suma.
class Campeonato {
  Campeonato(this.autos);
  final int autos;

  /// Por etapa, el tiempo de cada uno.
  final etapas = <int, List<int?>>{};

  void anotar(int etapa, List<int?> tiempos) => etapas[etapa] = [...tiempos];

  int total(int auto) => etapas.values.fold(0, (a, t) => a + tiemposDeEtapa(t)[auto]);

  /// Cuántas veces quedó en cada puesto.
  List<int> medallas(int auto) {
    final m = List.filled(maxAutos, 0);
    for (final t in etapas.values) {
      final p = puestosDeEtapa(t)[auto];
      if (p != null) m[p]++;
    }
    return m;
  }

  /// Los autos del primero al último: menos tiempo; si empatan, más victorias, luego más segundos lugares, y así.
  List<int> get orden => [for (var i = 0; i < autos; i++) i]..sort((a, b) {
    final c = comparar(a, b);
    return c != 0 ? c : a - b;
  });

  int comparar(int a, int b) {
    final p = total(a) - total(b);
    if (p != 0) return p;
    final ma = medallas(a), mb = medallas(b);
    for (var k = 0; k < maxAutos; k++) {
      if (ma[k] != mb[k]) return mb[k] - ma[k];
    }
    return 0;
  }

  /// El carril de cada auto en la salida (0 a la izquierda). Todos salen de la misma raya: nadie tiene ventaja. La
  /// primera etapa al azar, y después según cómo van.
  List<int> parrilla(int semilla) {
    final filas = etapas.isEmpty ? ([for (var i = 0; i < autos; i++) i]..sort((a, b) => _mezcla(semilla, a) - _mezcla(semilla, b))) : orden;
    return [for (var i = 0; i < autos; i++) filas.indexOf(i)];
  }

  static int _mezcla(int s, int i) => ((s + 1) * 7919 + i * 104729) * 31 % 10007;
}

/// Menos que esto (ms) no lo hace nadie: son seis kilómetros sin frenar nunca y con el turbo siempre puesto.
const tiempoImposible = 100000;
