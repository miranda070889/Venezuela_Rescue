/// Las reglas y los números del Rally, todos juntos para afinarlos. Los cuatro autos corren exactamente igual.
library;

import 'dart:math';

import 'autos.dart';
import 'trazado.dart' show Azar;

/// Sube cuando dos teléfonos con versiones distintas no harían lo mismo (pista, física que se ve, mensajes).
const versionRally = 29;

/// Sube cuando un tiempo de antes ya no se puede comparar: cambió una pista, o cómo se maneja el auto. Los récords empiezan de
/// cero.
const versionRecords = 2;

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

/// Al salir nadie tiene turbo: los segundos que faltan, desde la salida.
const turboAlSalir = 20.0;

/// Los golpes, por la velocidad contra lo golpeado: iguales para todos. El leve solo raya (amarillo); el mediano sube un
/// grado cada vez, así que el rojo llega al tercero; el fuerte deja en naranja, y el siguiente ya es rojo; y el brutal,
/// de frente a más de cien, rompe de una vez.
const golpeLeve = 20 / 3.6, golpeMediano = 40 / 3.6, golpeFuerte = 80 / 3.6, golpeBrutal = 100 / 3.6;

// --- El motor se calienta. De 0 (frío) a 1 (explota). Igual para todos: depende solo de cómo se maneja. ---
// Los números salen de medir los récords de verdad: a quien va siempre a fondo le explota cerca de una de cada tres o cuatro carreras; a
// quien va un poco más suave, casi nunca; y quien afloja cuando se lo avisan, se salva.
/// Con cuánto sale, desde cuánto va en rojo, y qué parte del calor de más le queda para la etapa que sigue.
const calorSale = .30, calorRojo = .85, calorQueda = .85;

/// Lo que se calienta por segundo acelerando: [calorSube] por cada 50 km/h que pase de [calorDesde], y con el turbo más.
const calorSube = .013, calorDesde = 85 / 3.6, calorTurbo = .006;

/// Lo que se enfría por segundo: acelerando, al soltar el gas, y además si va a menos de [calorFresco].
const calorBaja = .001, calorSuelto = .012, calorLento = .010, calorFresco = 80 / 3.6;

/// Cada etapa calienta distinto (entre tanto y tanto, igual para todos): nadie sabe cuánto aguanta hoy.
const calorMenos = .8, calorMas = 1.2;

/// Lo que tarda el motor en morirse después de explotar (s).
const motorMuere = 14.0;

// --- El caucho que revienta: pura suerte. No importa la velocidad, ni el caucho, ni lo gastado, ni la pista, ni el clima. ---
/// En cada etapa, la probabilidad de cada piloto, y entre qué partes del recorrido le toca: nunca antes de la mitad, ni ya en la meta.
const revientaSale = .17, revientaDesde = .50, revientaHasta = .92;

/// Lo más que corre con un caucho reventado, y lo más que frena el auto al reventar (m/s²): que no sea contra una pared.
const topeReventado = 120 / 3.6, frenaReventado = 8.0;

/// A qué parte del recorrido (0 a 1) le revienta un caucho al [piloto] en esa etapa, o null si no le toca.
double? dondeRevienta(int semilla, int etapa, int piloto) {
  // Se revuelve todo antes: con semillas parecidas el [Azar] da números amarrados, y a unos les tocaba según les tocara a otros.
  var h = (semilla * 73856093 ^ (etapa + 1) * 19349663 ^ (piloto + 1) * 83492791) & 0xffffffff;
  h = (h ^ h >> 16) * 0x45d9f3b & 0xffffffff;
  h = (h ^ h >> 16) * 0x45d9f3b & 0xffffffff;
  final azar = Azar(h ^ h >> 16);
  return azar.sale(revientaSale) ? azar.entre(revientaDesde, revientaHasta) : null;
}

// --- El rebufo: detrás de otro auto el aire pesa menos. ---
/// Entre cuántos metros y cuántos, cuánto empuja (m/s²) y cuánto sube la velocidad máxima.
const rebufoCerca = 5.0, rebufoLejos = 40.0, rebufoEmpuja = .9, rebufoSuma = 8 / 3.6;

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
  // El orden es el que viaja por la red y el que llevan los récords: los nuevos, al final. Para mostrarlos, [enFila].
  seco('Seco', 'S', 'Los mejores en piso seco.', 0xffffd21c, aguanta: double.infinity),
  lluvia('Lluvia', 'L', 'Los mejores con lluvia.', 0xff3a9bff, aguanta: 50),
  intermedio('Intermedio', 'I', 'Los mejores cuando llueve a ratos.', 0xff3ecf6a, aguanta: 30);

  const Neumatico(this.nombre, this.letra, this.para, this.valor, {required this.aguanta});
  final String nombre, letra, para;
  final int valor;

  /// Cuántos segundos de piso seco tarda en gastarse. Gastado agarra un poco menos ([quitaGastado]), nada más.
  final double aguanta;

  static const enFila = [seco, intermedio, lluvia];

  /// Por cuánto se multiplica el agarre con esa [humedad] (0 a 1). El de seco y el de lluvia se cruzan cerca de .40: cada uno es el mejor
  /// en lo suyo, y fuera de ahí cae rápido. El intermedio solo es el mejor cuando llueve a ratos: en una etapa toda
  /// seca o de lluvia cerrada pierde unos dieciocho segundos, para que no sea siempre la apuesta segura.
  double agarre(double humedad) => switch (this) {
    seco => humedad < .22 ? 1 - .165 * humedad : .9637 - .15 * (humedad - .22),
    intermedio => humedad < .22 ? 1.05 - .6 * (.22 - humedad) : humedad < .45 ? 1.05 - .0974 * (humedad - .22) : humedad < .64 ? 1.0276 - .4 * (humedad - .45) : .9516 - .285 * (humedad - .64),
    lluvia => humedad > .64 ? .893 + .107 * humedad : .9615 - .125 * (.64 - humedad),
  };

  /// Qué tan equivocado está para ese piso: 0 si es el mejor (o casi), y sube con lo que agarra de menos. Con esto la cola se suelta y
  /// el auto se mueve ([Auto]). Se compara con el de seco y el de lluvia: que haya intermedios no hace peores a esos dos. El
  /// intermedio, de dibujo mixto, colea la mitad. Lo gastado no cuenta: agarra menos, pero sin colear más.
  double falla(Superficie s, double llueve) {
    final mejor = max(seco.en(s, llueve), lluvia.en(s, llueve));
    return ((1 - en(s, llueve) / mejor - .025) * (this == intermedio ? fallaIntermedio : 1)).clamp(0.0, fallaTope);
  }

  /// Lo que agarra en ese piso, con lo que le llueve encima y lo [gastado] que va (0 a 1). En un charco el liso flota: no tiene por
  /// dónde sacar el agua. Y los blandos, gastados, agarran menos en todas partes.
  double en(Superficie s, double llueve, [double gastado = 0]) =>
      agarre(humedadDe(s, llueve)) * (this == seco && (s == Superficie.charco || s == Superficie.vado) ? flotaEnCharco : 1) * (1 - (this == intermedio ? quitaIntermedio : quitaGastado) * gastado);

  /// Cuánto se gasta por segundo (0 a 1), donde no hay agua que lo enfríe: el de lluvia y, más rápido, el intermedio.
  /// El intermedio se recupera rodando por lo mojado: lluvia a ratos es lo suyo, pero en una etapa toda seca se queda gastado.
  double gasta(Superficie s, double llueve) {
    final h = humedadDe(s, llueve);
    return this == seco ? 0 : this == intermedio && h > .55 ? -1 / recuperaEn : ((.55 - h) / .25).clamp(0.0, 1.0) / aguanta;
  }
}

/// Qué parte del agarre le queda al caucho de seco en un charco (además de lo que pierde por mojado), qué parte pierde uno
/// ya gastado (y el intermedio), en cuántos segundos de agua se recupera el intermedio, y cuánto se
/// descontrola como mucho el auto con los cauchos que no son ([Neumatico.falla]).
const flotaEnCharco = .76, quitaGastado = .09, quitaIntermedio = .14, recuperaEn = 10.0, fallaTope = .24, fallaIntermedio = .5;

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

/// Los puntos de cada uno en una etapa, por su puesto; quien no llegó a tiempo no suma.
const puntosPorPuesto = [10, 8, 6, 4];
List<int> puntosDeEtapa(List<int?> tiempos) => [for (final p in puestosDeEtapa(tiempos)) p == null ? 0 : puntosPorPuesto[p]];

/// Lo que se le suma a cada uno por una etapa (ms): su tiempo, si llegó; si no, el del primero más el plazo y el castigo.
List<int> tiemposDeEtapa(List<int?> tiempos) {
  final puestos = puestosDeEtapa(tiempos), llegaron = [for (final t in tiempos) ?t]..sort();
  final base = llegaron.isEmpty ? (topeEtapa * 1000).round() : llegaron.first + (segundosParaLlegar * 1000).round();
  final castigado = base + (segundosDeCastigo * 1000).round();
  return [for (final (i, t) in tiempos.indexed) puestos[i] == null ? castigado : t!];
}

/// Lo acumulado en todas las etapas: gana el que más puntos suma.
class Campeonato {
  Campeonato(this.autos);
  final int autos;

  /// Por etapa, el tiempo de cada uno.
  final etapas = <int, List<int?>>{};

  void anotar(int etapa, List<int?> tiempos) => etapas[etapa] = [...tiempos];

  int puntos(int auto) => etapas.values.fold(0, (a, t) => a + puntosDeEtapa(t)[auto]);

  /// El tiempo de todas las etapas (ms): solo desempata, y se ve en los detalles del final.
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

  /// Los autos del primero al último: más puntos; si empatan, más victorias, luego más segundos lugares, y así; y de último, menos tiempo.
  List<int> get orden => [for (var i = 0; i < autos; i++) i]..sort((a, b) {
    final c = comparar(a, b);
    return c != 0 ? c : a - b;
  });

  int comparar(int a, int b) {
    final p = puntos(b) - puntos(a);
    if (p != 0) return p;
    final ma = medallas(a), mb = medallas(b);
    for (var k = 0; k < maxAutos; k++) {
      if (ma[k] != mb[k]) return mb[k] - ma[k];
    }
    return total(a) - total(b);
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
