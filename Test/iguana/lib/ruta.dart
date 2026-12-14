/// La carretera del mundo 9: el camión de asfalto que va de Carúpano a El Pilar. Solo datos: las
/// reglas están en mundo_carrera.dart y el dibujo en pintor_carrera.dart.
///
/// Medidas en unidades del mundo: el camión mide 560 de ancho (unos 2,5 m), así que 1 m ≈ 224.
library;

/// Largo de cada tramo de la carretera.
const largoTramo = 200.0;

/// Medio ancho de la calzada y ancho de la acera (o del hombrillo, en la montaña).
const medioVia = 1250.0, anchoAcera = 240.0;

/// Unidades por metro, para los avisos ("Zona de asfaltado en 40 m").
const unidadesMetro = 224.0;

/// Lo que se ve a los lados en cada parte del recorrido.
enum Zona {
  /// Casas coloniales de colores con brocales amarillos.
  colonial,

  /// Calle comercial: edificios, santamarías y buhoneros con toldos.
  comercial,

  /// El malecón: el cerro a la izquierda y el mar con la concha acústica a la derecha.
  malecon,

  /// Casas sencillas con cables enredados: la salida de la ciudad.
  barrio,

  /// Ya casi no hay casas: monte bajo.
  salida,

  /// La subida a El Pilar: vegetación, árboles y curvas peligrosas con baranda.
  monte,

  /// El final de la subida: el talud de roca de donde bajan las rocas.
  derrumbe,

  /// La llegada a El Pilar.
  pilar,
}

/// Las plazas de Carúpano que se ven desde la calle.
enum Plaza { santaRosa, bermudez }

/// El paseo de la orilla del malecón, y la plazoleta de la concha acústica.
const anchoPaseo = 2200.0, anchoPlazoleta = 7200.0;

/// Curva o cuesta: desde qué tramo, cuántos tramos dura, cuánto dobla (positivo = a la derecha;
/// 2 es suave y 5 es peligrosa) y cuánto sube en total.
class CurvaRuta {
  const CurvaRuta(this.desde, this.largo, this.dobla, [this.sube = 0]);
  final int desde, largo;
  final double dobla, sube;
}

/// Autobús: tramo, dónde va de lado a lado, velocidad (0 = estacionado) y si es de los blancos.
class Bus {
  const Bus(this.tramo, this.lado, {this.velo = 0, this.blanco = false});
  final int tramo;
  final double lado, velo;
  final bool blanco;
}

/// Una roca del derrumbe: segundos desde que empieza, dónde baja (null = apunta al camión),
/// su velocidad y cuánto zigzaguea.
class RocaRuta {
  const RocaRuta(this.t, this.lado, this.velo, [this.zigzag = 0]);
  final double t;
  final double? lado;
  final double velo, zigzag;
}

class Ruta {
  const Ruta({
    required this.tramos,
    required this.zonas,
    required this.curvas,
    required this.paradas,
    required this.largoDanado,
    required this.buses,
    required this.zamuros,
    required this.monos,
    required this.serpientes,
    required this.filasMango,
    required this.dorados,
    required this.inicioRocas,
    required this.rocas,
    required this.concha,
    required this.arco,
    this.plazas = const [],
    this.cadaCruce = 64,
  });

  /// Cuántos tramos tiene la carretera.
  final int tramos;

  /// Hasta qué tramo llega cada zona.
  final List<(int, Zona)> zonas;
  final List<CurvaRuta> curvas;

  /// Tramo de cada zona de asfaltado (los objetivos), y cuántos tramos de calle destruida hay
  /// después de cada una: eso es lo que queda asfaltado.
  final List<int> paradas;
  final int largoDanado;
  final List<Bus> buses;

  /// Tramos donde se lanza cada bandada de zamuros (dos zamuros).
  final List<int> zamuros;

  /// Monos en los árboles: tramo y lado (negativo = a la izquierda).
  final List<(int, double)> monos;

  /// Tramos donde una serpiente cruza la carretera.
  final List<int> serpientes;

  /// Filas de mangos: tramo donde empieza, lado y cuántos (uno cada 3 tramos).
  final List<(int, double, int)> filasMango;

  /// Mangos dorados (dan una vida): tramo y lado.
  final List<(int, double)> dorados;

  /// Tramo donde empieza el derrumbe, y las rocas que bajan.
  final int inicioRocas;
  final List<RocaRuta> rocas;

  /// Tramo de la concha acústica del malecón y del arco de bienvenida de El Pilar.
  final int concha, arco;

  /// Plazas de la ciudad: desde y hasta qué tramo, de qué lado (-1 izquierda, 1 derecha) y cuál.
  final List<(int, int, int, Plaza)> plazas;

  /// Cada cuántos tramos se cruza una calle en la ciudad (la bocacalle dura [anchoCruce] tramos).
  final int cadaCruce;
  static const anchoCruce = 6;

  /// Aquí hay una calle que cruza (solo en la ciudad).
  bool cruce(int t) {
    final z = zona(t);
    if (z != Zona.colonial && z != Zona.comercial && z != Zona.barrio && z != Zona.pilar) return false;
    return t % cadaCruce >= cadaCruce - anchoCruce;
  }

  /// La plaza que hay en el tramo [t] del lado [lado] (o null).
  Plaza? plazaEn(int t, int lado) {
    for (final (a, b, l, p) in plazas) {
      if (l == lado && t >= a && t < b) return p;
    }
    return null;
  }

  /// Ancho del paseo del malecón (entre la acera y el muro del mar); junto a la concha acústica
  /// se abre en una plazoleta.
  double paseoEn(int t) {
    if (zona(t) != Zona.malecon) return 0;
    return (t - concha).abs() < 26 ? anchoPlazoleta : anchoPaseo;
  }

  Zona zona(int tramo) {
    for (final (hasta, z) in zonas) {
      if (tramo < hasta) return z;
    }
    return zonas.last.$2;
  }

  /// La zona de asfaltado más cercana a [tramo] (o -1).
  int paradaEn(int tramo) {
    for (final (i, p) in paradas.indexed) {
      if (tramo >= p - 6 && tramo < p + largoDanado) return i;
    }
    return -1;
  }
}

/// Carúpano → El Pilar. Unos 2300 tramos: ciudad (colonial, comercial, malecón y barrio), la
/// salida, la subida con curvas y el derrumbe del final.
const rutaCarupano = Ruta(
  tramos: 2400,
  zonas: [(300, Zona.colonial), (560, Zona.comercial), (800, Zona.malecon), (960, Zona.barrio), (1040, Zona.salida), (1880, Zona.monte), (2120, Zona.derrumbe), (2400, Zona.pilar)],
  curvas: [
    // En la ciudad: calles casi rectas, alguna esquina suave.
    CurvaRuta(190, 40, 1.4),
    CurvaRuta(330, 34, -1.8),
    CurvaRuta(470, 40, 1.6, 300),
    // El malecón sigue la costa.
    CurvaRuta(575, 60, -2.2),
    CurvaRuta(680, 70, 2.4),
    CurvaRuta(870, 34, -1.6, 400),
    // La salida empieza a subir.
    CurvaRuta(960, 80, .8, 2600),
    // La subida a El Pilar: cada vez más cerradas.
    CurvaRuta(1060, 50, 3.0, 1800),
    CurvaRuta(1130, 30, 0, 1000),
    CurvaRuta(1240, 56, -3.6, 2200),
    CurvaRuta(1310, 44, 4.0, 1800),
    CurvaRuta(1390, 50, -4.4, 2000),
    CurvaRuta(1500, 44, 4.8, 1800),
    CurvaRuta(1560, 60, -5.0, 2400),
    CurvaRuta(1650, 50, 4.6, 1800),
    CurvaRuta(1765, 56, -5.4, 2200),
    CurvaRuta(1830, 40, 5.0, 1400),
    // El derrumbe: curvas largas mientras bajan las rocas.
    CurvaRuta(1890, 100, -2.0, 3000),
    CurvaRuta(2000, 100, 2.4, 3200),
    CurvaRuta(2110, 80, -1.8, 2200),
    CurvaRuta(2200, 60, 1.2, 600),
  ],
  paradas: [120, 400, 850, 1180, 1450, 1710],
  largoDanado: 50,
  // Los estacionados van pegados a la acera (±900); los que manejan, por el carril derecho (350).
  // Por la izquierda vienen los carros de frente (se ponen solos al armar la carretera).
  buses: [
    Bus(60, 900),
    Bus(95, 350, velo: 2600, blanco: true),
    Bus(175, -900, blanco: true),
    Bus(250, 900, velo: 2400),
    Bus(330, 900),
    Bus(365, -900, blanco: true),
    Bus(440, 350, velo: 2500, blanco: true),
    Bus(470, 900, blanco: true),
    Bus(520, -900),
    Bus(540, 350, velo: 2300),
    Bus(610, 350, velo: 2700, blanco: true),
    Bus(700, 900),
    Bus(760, 900, velo: 2600),
    Bus(830, -900, blanco: true),
    Bus(910, 900),
    Bus(935, 350, velo: 2400, blanco: true),
  ],
  zamuros: [140, 290, 430, 545, 660, 790, 900, 1000, 1300, 1600],
  monos: [(1090, -1), (1150, 1), (1220, -1), (1270, 1), (1340, -1), (1420, 1), (1500, -1), (1540, 1), (1620, -1), (1680, 1), (1760, -1), (1820, 1)],
  serpientes: [1110, 1200, 1290, 1370, 1480, 1590, 1640, 1740, 1850],
  filasMango: [
    (20, 350, 6), (80, -650, 5), (210, 650, 6), (280, -650, 5), (345, 350, 6), (440, 600, 5), //
    (500, -600, 6), (590, 350, 7), (640, -650, 6), (720, 600, 6), (780, -450, 5), (880, 350, 5), //
    (930, 650, 5), (990, 0, 7), (1050, -520, 5), (1120, 520, 5), (1260, 0, 5), (1330, -450, 5), //
    (1400, 450, 5), (1530, 0, 5), (1610, -450, 5), (1690, 450, 5), (1790, 0, 5), (1860, 0, 5),
  ],
  dorados: [(258, 800), (725, -850), (1525, 850)],
  inicioRocas: 1900,
  rocas: [
    RocaRuta(1.2, null, 2600),
    RocaRuta(2.9, null, 2800),
    RocaRuta(4.5, -850, 2800),
    RocaRuta(4.5, 60, 2800),
    RocaRuta(6.3, null, 2600, 600),
    RocaRuta(7.9, 850, 3000),
    RocaRuta(7.9, -60, 3000),
    RocaRuta(9.4, null, 3400),
    RocaRuta(10.4, null, 3400),
    RocaRuta(11.9, 0, 2800, 750),
    RocaRuta(13.2, -880, 3000),
    RocaRuta(13.6, 880, 3000),
    RocaRuta(14.0, null, 3000),
    RocaRuta(15.6, null, 3800),
    RocaRuta(16.6, null, 3800),
  ],
  concha: 655,
  arco: 2130,
  // La plaza Santa Rosa (frente a la catedral) y la plaza Bermúdez, cada una justo después de
  // una esquina.
  plazas: [(192, 236, -1, Plaza.santaRosa), (448, 492, 1, Plaza.bermudez)],
);
