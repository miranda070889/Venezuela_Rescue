/// Datos de cada mundo: lo que cambia de uno a otro. Las reglas están en mundo.dart.
/// Suelo en y = 0; hacia arriba es negativo.
library;

/// Medidas del mundo 1.
const largoNivel = 17500.0;
const inicioJefe = 16150.0;
const finArena = 17300.0;

/// Barrera colgante: se pasa agachado por debajo o saltando por encima.
const barraArriba = -150.0, barraAbajo = -88.0;

/// Altura de la tarima de las válvulas de desagüe (mundo 2).
const yValvula = -150.0;

class Plataforma {
  const Plataforma(this.tipo, this.x, this.y, this.w, {this.solida = false, this.flota = false});
  final String tipo;
  final double x, y, w;
  final bool solida;

  /// Flota: siempre queda a ras del agua, suba o baje.
  final bool flota;
}

class Escalon {
  const Escalon(this.x, this.y, this.w);
  final double x, y, w;
}

class Hueco {
  const Hueco(this.a, this.b, {this.agua = false});
  final double a, b;
  final bool agua;
}

class Nivel {
  const Nivel({
    required this.numero,
    required this.nombre,
    required this.jefe,
    required this.mision,
    this.tiempoMeta = 300,
    required this.largo,
    required this.inicioJefe,
    required this.finArena,
    required this.postes,
    required this.plataformas,
    required this.escalones,
    required this.arboles,
    required this.fondo,
    required this.cielo,
    required this.suelos,
    this.huecos = const [],
    this.apamates = const [],
    this.datileras = const [],
    this.enPiso = const [],
    this.enArbol = const [],
    this.planeadoras = const [],
    this.sardinas = const [],
    this.dobles = const [],
    this.dorados = const [],
    this.carteles = const [],
    this.palmas = (0, 0),
    this.inicio = (200, 0),
    this.puntoJefe = (30, 0),
    this.vidaJefe = 60,
    this.vidaFuria = 28,
    this.inundado = false,
    this.musica = 'musica',
    this.musicaJefe = 'jefe',
  });
  final int numero;
  /// Lo que se cuenta al elegir el mundo: cuál es el problema y qué hay que hacer.
  final String mision;

  /// Segundos: si se termina antes, cada uno que sobre da XP.
  final double tiempoMeta;
  final String nombre, jefe, musica, musicaJefe;
  final double largo, inicioJefe, finArena;

  /// Mundo 1: postes de luz. Mundo 2: válvulas de desagüe.
  final List<double> postes;
  final List<Hueco> huecos;
  final List<Plataforma> plataformas;
  final List<Escalon> escalones;
  final List<double> arboles, apamates, datileras;

  /// Dónde van las iguanas (piso, árbol, planeadoras) y las parejas de sardinas.
  final List<double> enPiso, enArbol, planeadoras, sardinas;

  /// Postes con una segunda iguana en la guaya.
  final List<int> dobles;
  final List<(double, double)> dorados;

  /// Lugares del fondo, en orden de dibujo (x dentro de su propia capa).
  final List<(String, double)> fondo;

  /// Cielo según avanza el jugador: x, arriba, medio, horizonte.
  final List<(double, int, int, int)> cielo;

  /// Tipo de piso hasta cada x.
  final List<(double, String)> suelos;
  final List<(String, double)> carteles;
  final (double, double) palmas, inicio;

  /// Dónde se revive en la pelea final: distancia desde el inicio de la arena y altura.
  final (double, double) puntoJefe;
  final int vidaJefe, vidaFuria;

  /// La ciudad se inunda: llueve, el agua sube y hay que abrir desagües.
  final bool inundado;
  bool get guayas => !inundado;

  String suelo(double x) => suelos.firstWhere((s) => x < s.$1).$2;
}

const nivel1 = Nivel(
  numero: 1,
  nombre: 'El apagón',
  jefe: 'LA IGUANOTA',
  mision:
      '¡Maturín se quedó a oscuras! Una colonia de iguanas salvajes está atacando los postes de luz. '
      'Espántalas, repara los 11 postes y vence a la Iguanota para que la luz vuelva a la ciudad.',
  largo: largoNivel,
  inicioJefe: inicioJefe,
  finArena: finArena,
  postes: [760, 2150, 3560, 5000, 6480, 7900, 9380, 10850, 12300, 13750, 15200],
  dobles: [4, 7, 9],
  huecos: [
    Hueco(1330, 1490),
    Hueco(2760, 2930),
    Hueco(5640, 5800),
    Hueco(7160, 7330),
    Hueco(8520, 8750, agua: true),
    Hueco(8980, 9200, agua: true),
    Hueco(9680, 10080, agua: true),
    Hueco(10300, 10500, agua: true),
    Hueco(12640, 12840, agua: true),
    Hueco(14420, 14600),
  ],
  plataformas: [
    // Centro
    Plataforma('barra', 520, barraArriba, 90),
    Plataforma('caja', 1060, -62, 62, solida: true),
    Plataforma('toldo', 1600, -140, 210),
    Plataforma('caja', 2480, -62, 62, solida: true),
    Plataforma('caja', 2542, -124, 62, solida: true),
    Plataforma('caja', 2604, -62, 62, solida: true),
    Plataforma('bus', 3080, -172, 420),
    // Paseo El Balancín
    Plataforma('barra', 4120, barraArriba, 90),
    Plataforma('banco', 4640, -50, 130),
    Plataforma('toldo', 5200, -140, 210),
    Plataforma('toldo', 5420, -240, 210),
    Plataforma('caja', 6060, -62, 62, solida: true),
    Plataforma('barra', 6640, barraArriba, 90),
    Plataforma('toldo', 6800, -140, 210),
    Plataforma('toldo', 7040, -240, 210),
    Plataforma('caja', 7540, -62, 62, solida: true),
    // La Cascada
    Plataforma('banco', 8205, -50, 130),
    Plataforma('tabla', 9050, -150, 110),
    Plataforma('tabla', 9730, -60, 170),
    Plataforma('tabla', 9940, -90, 150),
    Plataforma('caja', 10640, -62, 62, solida: true),
    // Redoma Juana la Avanzadora
    Plataforma('barra', 11180, barraArriba, 90),
    Plataforma('bus', 11560, -172, 420),
    Plataforma('banco', 12080, -50, 130),
    Plataforma('tabla', 12690, -130, 100),
    Plataforma('caja', 13120, -62, 62, solida: true),
    Plataforma('caja', 13182, -124, 62, solida: true),
    Plataforma('barra', 13480, barraArriba, 90),
    // Hacia la catedral
    Plataforma('bus', 13960, -172, 420),
    Plataforma('toldo', 14750, -140, 210),
    Plataforma('banco', 15480, -50, 130),
    Plataforma('caja', 15780, -62, 62, solida: true),
  ],
  // Escalones de la arena, para pasarle por encima a la jefa. Los bajos llevan a los altos.
  escalones: [
    Escalon(16260, -105, 100),
    Escalon(16390, -215, 110),
    Escalon(16540, -105, 100),
    Escalon(16670, -215, 110),
    Escalon(16950, -215, 110),
    Escalon(17080, -105, 100),
  ],
  arboles: [1180, 1950, 3000, 3720, 6300, 8390, 8890, 9520, 10600, 14280, 14980, 15950],
  apamates: [4420, 11380, 13650],
  datileras: [4820, 7010],
  enPiso: [1150, 1900, 2380, 3500, 4500, 5350, 6250, 6980, 7650, 8250, 9460, 10750, 11420, 12220, 13350, 13950, 14900, 15360],
  enArbol: [1950, 3720, 4420, 8415, 10600, 13650, 14980],
  planeadoras: [3000, 5050, 6300, 8875, 11800, 14280],
  dorados: [(5520, -330), (9105, -240), (12740, -235), (16060, -70)],
  fondo: [
    ('edificio', -150), ('comercios', 60), ('centro', 820), ('torre', 1540),
    ('arboleda', 1680), ('balancin', 2080),
    ('entrada', 3590),
    ('laguna', 4480), ('arboleda', 5780),
    ('redoma', 6080), ('torre', 7420),
    ('edificio', 7860), ('arboleda', 7680), ('casas', 7460),
    ('edificio', 9230), ('locales', 9380), ('casas', 10200), ('catedral', 8270),
  ],
  cielo: [
    (0, 0x1b1a48, 0x6a3f78, 0xe88a52),
    (7300, 0x141a44, 0x3f3a78, 0xb0688a),
    (9500, 0x081b38, 0x17526e, 0x5fa39c),
    (12700, 0x0c1636, 0x2b3a70, 0x7a6a9c),
    (16800, 0x0a0c2a, 0x2a2258, 0x8a4a78),
  ],
  suelos: [(4000, 'acera'), (6600, 'paseo'), (8175, 'acera'), (10910, 'cesped'), (14000, 'paseo'), (15050, 'acera'), (1e9, 'plaza')],
  carteles: [('cartel_balancin', 4330), ('cartel_redoma', 11020)],
  palmas: (9300, 11100),
);

/// Mundo 2: de las letras de Maturín al distribuidor, con el agua subiendo.
/// Cada tramo termina en una válvula. Al principio se puede caminar por la calle;
/// más adelante solo sirve lo alto (toldos, autobuses) y lo que flota (balsas).
const nivel2 = Nivel(
  numero: 2,
  nombre: 'La inundación',
  jefe: 'EL BAGRE',
  mision:
      '¡No para de llover y Maturín se está inundando! Un bagre malvado y su cardumen de sardinas te quieren atrapar. '
      'Abre las llaves de los desagües para que baje el agua y derrota al gran bagre.',
  largo: 18400,
  inicioJefe: 16950,
  finArena: 18200,
  tiempoMeta: 360,
  inundado: true,
  musica: 'musica2',
  musicaJefe: 'jefe2',
  inicio: (300, -172),
  puntoJefe: (200, -172),
  vidaJefe: 55,
  vidaFuria: 26,
  postes: [1500, 2950, 4400, 5850, 7300, 8750, 10200, 11650, 13100, 14550, 16000],
  plataformas: [
    // Las letras de Maturín: el agua apenas moja los zapatos.
    Plataforma('bus', 90, -172, 420),
    Plataforma('banco', 640, -50, 130),
    Plataforma('caja', 860, -62, 62, solida: true),
    Plataforma('toldo', 1040, -140, 210),
    Plataforma('caja', 1330, -62, 62, solida: true),
    Plataforma('valvula', 1435, yValvula, 130),
    // Primera balsa.
    Plataforma('caja', 1650, -62, 62, solida: true),
    Plataforma('caja', 1712, -62, 62, solida: true),
    Plataforma('caja', 1712, -124, 62, solida: true),
    Plataforma('caja', 1774, -62, 62, solida: true),
    Plataforma('balsa', 1900, 0, 150, flota: true),
    Plataforma('bus', 2090, -172, 420),
    Plataforma('toldo', 2620, -140, 210),
    Plataforma('valvula', 2885, yValvula, 130),
    // Hacia la farmacia.
    Plataforma('toldo', 3120, -140, 210),
    Plataforma('toldo', 3350, -240, 210),
    Plataforma('balsa', 3640, 0, 150, flota: true),
    Plataforma('caja', 3880, -62, 62, solida: true),
    Plataforma('caja', 3942, -62, 62, solida: true),
    Plataforma('caja', 3942, -124, 62, solida: true),
    Plataforma('caja', 4004, -62, 62, solida: true),
    Plataforma('toldo', 4110, -140, 210),
    Plataforma('valvula', 4335, yValvula, 130),
    Plataforma('bus', 4560, -172, 420),
    Plataforma('balsa', 5080, 0, 150, flota: true),
    Plataforma('toldo', 5330, -140, 210),
    Plataforma('caja', 5600, -62, 62, solida: true),
    Plataforma('caja', 5600, -124, 62, solida: true),
    Plataforma('valvula', 5785, yValvula, 130),
    // Plaza del Indio: ya no se toca el piso.
    Plataforma('banco', 5930, -50, 130),
    Plataforma('toldo', 6010, -140, 210),
    Plataforma('toldo', 6240, -240, 210),
    Plataforma('balsa', 6540, 0, 150, flota: true),
    Plataforma('bus', 6780, -172, 420),
    Plataforma('valvula', 7235, yValvula, 130),
    Plataforma('balsa', 7470, 0, 150, flota: true),
    Plataforma('caja', 7720, -62, 62, solida: true),
    Plataforma('caja', 7720, -124, 62, solida: true),
    Plataforma('toldo', 7860, -140, 210),
    Plataforma('toldo', 8090, -240, 210),
    Plataforma('balsa', 8390, 0, 150, flota: true),
    Plataforma('valvula', 8685, yValvula, 130),
    // El avión.
    Plataforma('bus', 8910, -172, 420),
    Plataforma('balsa', 9430, 0, 150, flota: true),
    Plataforma('toldo', 9680, -140, 210),
    Plataforma('caja', 9950, -62, 62, solida: true),
    Plataforma('caja', 9950, -124, 62, solida: true),
    Plataforma('valvula', 10135, yValvula, 130),
    // EPA.
    Plataforma('banco', 10280, -50, 130),
    Plataforma('toldo', 10360, -140, 210),
    Plataforma('toldo', 10590, -240, 210),
    Plataforma('balsa', 10890, 0, 150, flota: true),
    Plataforma('bus', 11130, -172, 420),
    Plataforma('valvula', 11585, yValvula, 130),
    // Monagas Plaza.
    Plataforma('balsa', 11820, 0, 150, flota: true),
    Plataforma('caja', 12070, -62, 62, solida: true),
    Plataforma('caja', 12070, -124, 62, solida: true),
    Plataforma('toldo', 12210, -140, 210),
    Plataforma('toldo', 12440, -240, 210),
    Plataforma('balsa', 12740, 0, 150, flota: true),
    Plataforma('valvula', 13035, yValvula, 130),
    // Hacia el distribuidor.
    Plataforma('bus', 13260, -172, 420),
    Plataforma('balsa', 13780, 0, 150, flota: true),
    Plataforma('balsa', 14040, 0, 150, flota: true),
    Plataforma('toldo', 14280, -240, 210),
    Plataforma('valvula', 14485, yValvula, 130),
    Plataforma('banco', 14640, -50, 130),
    Plataforma('toldo', 14710, -140, 210),
    Plataforma('bus', 15010, -172, 420),
    Plataforma('balsa', 15520, 0, 150, flota: true),
    Plataforma('toldo', 15750, -240, 210),
    Plataforma('valvula', 15935, yValvula, 130),
    Plataforma('balsa', 16160, 0, 150, flota: true),
    Plataforma('bus', 16400, -172, 420),
    // El distribuidor: la pelea con el bagre.
    Plataforma('bus', 17010, -172, 420),
    Plataforma('balsa', 17510, 0, 130, flota: true),
    Plataforma('bus', 17720, -172, 420),
  ],
  escalones: [Escalon(17450, -280, 110), Escalon(17600, -280, 110)],
  arboles: [800, 1960, 3700, 5150, 6610, 8460, 9500, 10960, 12810, 15590],
  apamates: [3050],
  enArbol: [1960, 3700, 5150, 6610, 8460, 9500, 10960, 12810, 15590],
  sardinas: [1000, 2300, 2760, 3250, 4250, 4800, 5450, 6100, 7000, 7780, 8200, 9150, 9800, 10450, 11350, 12130, 12550, 13450, 13910, 14800, 15250, 15850, 16250, 16650],
  dorados: [(3455, -330), (6345, -330), (10695, -330), (14115, -265), (16610, -270)],
  fondo: [
    ('edificio', -150), ('arboleda', 1100), ('letras', 300), ('casas', 1240),
    ('farmatodo', 2010), ('torre', 3000), ('arboleda', 3200), ('plaza_indio', 3510),
    ('avion', 4820), ('epa', 5850), ('monagas_plaza', 6680), ('torre', 8110), ('distribuidor', 8295),
  ],
  cielo: [
    (0, 0x2c3644, 0x4c5c6a, 0x8c969a),
    (7000, 0x242e3e, 0x404e5e, 0x78848c),
    (18400, 0x1a2230, 0x323e4e, 0x5e6a74),
  ],
  suelos: [(6600, 'acera'), (8700, 'plaza'), (1e9, 'acera')],
);

const niveles = [nivel1, nivel2];
