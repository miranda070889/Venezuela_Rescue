/// Las reglas y los números del Rally, todos juntos para afinarlos. Los cuatro autos corren exactamente igual.
library;

/// Sube cuando dos teléfonos con versiones distintas no harían lo mismo (pista, física que se ve, mensajes).
const versionRally = 3;

const maxAutos = 4, maxEtapas = 15;
const pasoFisica = 1 / 60;

/// Lo que se gana en cada etapa según el puesto. Quien no llega, nada.
const puntosPorPuesto = [10, 7, 4, 1];

/// Desde que llega el primero, lo que tienen los demás para llegar; y lo que dura una etapa si no llega nadie.
const segundosParaLlegar = 40.0, topeEtapa = 720.0;

// --- El auto. ---
const velocidadMaxima = 175 / 3.6, aceleracion = 12.0, frenado = 15.0, reversaMaxima = 9.0;
const medioLargo = 2.05, medioAncho = .93;

/// Lo que pierde de velocidad máxima con el frente destruido.
const castigoFrente = .10;

/// El turbo: cuánto suma, cuánto dura y cuánto hay que esperar después (segundos).
const turboSuma = 30 / 3.6, turboDura = 10.0, turboEspera = 20.0;

/// Los golpes (m/s contra lo golpeado) desde los que se pasa a cada grado de daño: iguales para todos.
const gradosDeGolpe = [4.5, 10.0, 18.0];

enum Color4 {
  rojo('Rojo', 0xffd01818),
  azul('Azul', 0xff1238c8),
  verde('Verde', 0xff0f8f35),
  amarillo('Amarillo', 0xfff2b705);

  const Color4(this.nombre, this.valor);
  final String nombre;
  final int valor;
}

enum Superficie {
  asfalto(1.0, 1.0),
  tierra(.82, .98),
  arena(.68, .90),
  nieve(.66, .95),
  lodo(.52, .74),
  charco(.58, .84),
  vado(.62, .62),
  fuera(.58, .68);

  const Superficie(this.agarre, this.tope);

  /// Cuánto se agarra, y qué parte de la velocidad máxima deja alcanzar.
  final double agarre, tope;
}

/// Cómo quedó cada uno en una etapa: su tiempo en ms, o null si no llegó. Devuelve los puntos de cada uno.
/// Con el mismo tiempo comparten puesto y puntos.
List<int> puntosDeEtapa(List<int?> tiempos) {
  final llegaron = [for (final t in tiempos) ?t]..sort();
  if (llegaron.isEmpty) return [for (final _ in tiempos) 0];
  final cierre = llegaron.first + (segundosParaLlegar * 1000).round();
  return [for (final t in tiempos) t == null || t > cierre ? 0 : puntosPorPuesto[llegaron.indexOf(t)]];
}

/// El puesto en la etapa (0 el primero), o null si no llegó a tiempo.
List<int?> puestosDeEtapa(List<int?> tiempos) {
  final p = puntosDeEtapa(tiempos);
  return [for (final x in p) x == 0 ? null : puntosPorPuesto.indexOf(x)];
}

/// Lo acumulado en todas las etapas.
class Campeonato {
  Campeonato(this.autos);
  final int autos;

  /// Por etapa, el tiempo de cada uno.
  final etapas = <int, List<int?>>{};

  void anotar(int etapa, List<int?> tiempos) => etapas[etapa] = [...tiempos];

  int puntos(int auto) => etapas.values.fold(0, (a, t) => a + puntosDeEtapa(t)[auto]);

  /// Cuántas veces quedó en cada puesto.
  List<int> medallas(int auto) {
    final m = List.filled(maxAutos, 0);
    for (final t in etapas.values) {
      final p = puestosDeEtapa(t)[auto];
      if (p != null) m[p]++;
    }
    return m;
  }

  /// Los autos del primero al último: puntos; si empatan, más victorias, luego más segundos lugares, y así.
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
    return 0;
  }

  /// El lugar de cada auto en la parrilla (0 adelante): la primera etapa al azar, y después el que va ganando sale de último.
  List<int> parrilla(int semilla) {
    final filas = etapas.isEmpty ? ([for (var i = 0; i < autos; i++) i]..sort((a, b) => _mezcla(semilla, a) - _mezcla(semilla, b))) : orden.reversed.toList();
    return [for (var i = 0; i < autos; i++) filas.indexOf(i)];
  }

  static int _mezcla(int s, int i) => ((s + 1) * 7919 + i * 104729) * 31 % 10007;
}
