/// Datos de cada mundo: lo que cambia de uno a otro. Las reglas están en mundo.dart.
/// Suelo en y = 0; hacia arriba es negativo.
library;

import 'dart:math';

import 'ciudad.dart';
import 'montana.dart';
import 'ruta.dart';

export 'ciudad.dart';
export 'montana.dart';
export 'ruta.dart';

/// Medidas del mundo 2 (el apagón).
const largoNivel = 17500.0;
const inicioJefe = 16150.0;
const finArena = 17300.0;

/// Barrera colgante: se pasa agachado por debajo o saltando por encima.
const barraArriba = -150.0, barraAbajo = -88.0;

/// Altura de la tarima de las válvulas de desagüe (mundo 3).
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
  const Hueco(this.a, this.b, {this.agua = false, this.grieta = false});
  final double a, b;
  final bool agua;

  /// Lo abrió un sismo: queda para siempre.
  final bool grieta;
}

/// Obstáculo del vuelo: aguja de roca, nube de tormenta o árbol seco.
/// Ocupa de [x] a [x] + [w] a lo ancho, y de [arriba] a [abajo] a lo alto (hacia arriba es negativo).
class Obstaculo {
  const Obstaculo(this.tipo, this.x, this.w, this.arriba, [this.abajo = 0]);
  final String tipo;
  final double x, w, arriba, abajo;
}

/// Cañón de un castillo (mundo 6): parado en el piso o en una muralla, en [x] y a la altura [y]
/// (la de lo que pisa), mirando hacia [dir]. Dispara balas en línea recta cada cierto tiempo.
class Canon {
  const Canon(this.x, this.y, [this.dir = -1, this.desfase = 0]);
  final double x, y, desfase;
  final int dir;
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
    this.sismo = false,
    this.ratones = const [],
    this.zamuros = const [],
    this.boca,
    this.dentro = 0,
    this.pozos = const [],
    this.serpientes = const [],
    this.monos = const [],
    this.murcielagos = const [],
    this.vuelo = false,
    this.obstaculos = const [],
    this.orilla,
    this.fondoMar = 0,
    this.canones = const [],
    this.banderas = const [],
    this.medusas = const [],
    this.cardumenes = const [],
    this.pecesY = const [],
    this.lago = false,
    this.muelle,
    this.rampas = const [],
    this.tiburones = const [],
    this.catatumbo,
    this.zonas = const [],
    this.jaulas = const [],
    this.guacamayas = const [],
    this.tortugas = const [],
    this.caimanes = const [],
    this.tigres = const [],
    this.leones = const [],
    this.ruta,
    this.montana,
    this.medanos = false,
    this.vias = const [],
    this.cactus = const [],
    this.culebras = const [],
    this.anochecer = (1e9, 1e9),
    this.canales = const [],
    this.minas = false,
    this.colinas = const [],
    this.mina,
    this.gruas = const [],
    this.rocasMina = const [],
    this.ratas = const [],
    this.ratasArbol = const [],
    this.ratasMina = const [],
    this.campamentos = const [],
    this.bolsas = const [],
    this.iguanasGuaya = const [],
    this.ciudad,
    this.avisoInicio,
    this.avisoObjetivo = '¡Objetivo completado! +1 crédito',
    this.avisoTodos = '¡Todos los objetivos completados! +5 créditos',
    this.objetivos = 'Postes reparados',
    this.exito = '¡Volvió la luz!',
    this.reto = 'Le devolví la luz a la ciudad',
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

  /// Los objetivos. Mundo 1: cornetas. Mundo 2: postes de luz. Mundo 3: válvulas de desagüe.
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
  bool get guayas => !inundado && !cueva && !sismo && !vuelo && !margarita && !lago && !zoo && !medanos && !minas && !basurero && ruta == null && ciudad == null;

  /// Se juega volando en la avioneta: los objetivos son incendios que se apagan con agua.
  final bool vuelo;
  final List<Obstaculo> obstaculos;

  /// La tierra tiembla: se va en bicicleta y caen edificios (vacíos). Los objetivos son centros de acopio.
  final bool sismo;
  final List<double> ratones;

  /// Dónde vuela cada pareja de zamuros.
  final List<double> zamuros;

  /// Mundo de la cueva: x de la boca, donde termina el bosque, y x donde se aparece adentro.
  /// Es el mundo para aprender: cada golpe quita solo medio corazón.
  final double? boca;
  final double dentro;
  bool get cueva => boca != null;

  /// Hasta dónde llega la pantalla del bosque, pasada la boca.
  double get finBosque => boca! + 470;

  /// Charcos de la cueva: hondos hasta la rodilla, frenan pero no ahogan.
  final List<Hueco> pozos;
  final List<double> serpientes, monos;
  final List<(double, double)> murcielagos;

  /// Mundo de Margarita: x de la orilla (ahí se entra al mar) y x donde empieza el fondo del mar.
  /// Primero se camina por la playa y los castillos; después se bucea.
  final double? orilla;
  final double fondoMar;
  bool get margarita => orilla != null;
  final List<Canon> canones;

  /// Puntos de control en tierra: al pasar por la bandera, ahí se revive.
  final List<double> banderas;

  /// Bajo el agua: medusas (x, y), cardúmenes de sardinas (x, y) y la altura de cada pez atrapado.
  final List<(double, double)> medusas, cardumenes;
  final List<double> pecesY;

  /// Mundo del lago: se va en moto de agua. Los objetivos son manchas de petróleo y los
  /// obstáculos están en [obstaculos] (pasarelas, palafitos, murallas…).
  final bool lago;

  /// Mundo del lago: primero se camina por la ciudad (x negativas) y en [muelle] se sube a la
  /// moto de agua. Sin muelle se empieza ya en la moto.
  final double? muelle;

  /// Donde empieza el recorrido (la cámara no va más atrás).
  double get desde => min(0.0, inicio.$1 - 400);

  /// Dónde termina cada rampa flotante, y dónde nada cada tiburón.
  final List<double> rampas, tiburones;

  /// Tramo de los relámpagos del Catatumbo.
  final (double, double)? catatumbo;

  /// Lo que se ve de fondo hasta cada x: 'puente', 'petroleo', 'palafitos', 'catatumbo', 'castillo'.
  final List<(double, String)> zonas;

  /// Mundo del zoológico: qué animales van en cada jaula (una por objetivo, en el orden de
  /// [postes]). Los animales no se derrotan: se duermen y vuelven flotando a su jaula.
  final List<String> jaulas;
  bool get zoo => jaulas.isNotEmpty;

  /// Animales sueltos del zoológico: guacamayas que vuelan (x, y), tortugas en la orilla,
  /// caimanes dentro de las lagunas, tigres y leones que caminan.
  final List<(double, double)> guacamayas;
  final List<double> tortugas, caimanes, tigres, leones;

  /// Mundo 9: se va en el Malibú por esta carretera (vista desde atrás del carro).
  /// Los objetivos ([postes]) son las zonas de asfaltado.
  final Ruta? ruta;

  /// Mundo 10: se huye del cóndor montaña abajo, sin poder frenar (ver montana.dart).
  /// Los objetivos ([postes]) son los aros.
  final Montana? montana;

  /// Mundo 11: los Médanos de Coro. Se brinca entre dunas al atardecer y de noche, con luna
  /// llena. [vias]: carreteras que cruzan el desierto hacia el fondo (pasan carros);
  /// [cactus]: cardones y tunas del adorno; [culebras]: serpientes que salen de la arena;
  /// [anochecer]: entre qué x se hace de noche. Los objetivos ([postes]) son los letreros de
  /// zona protegida. [zonas]: el paisaje hasta cada x ('dunas', 'peces', 'hondonada', 'salinas').
  final bool medanos;
  final List<double> vias, cactus, culebras;
  final (double, double) anochecer;

  /// Mundo 11: canales de agua bajo la arena. Se entra por un pozo (un [Hueco] de agua dentro
  /// del canal), se nada por debajo del camino y se sale por otro pozo más adelante.
  final List<Hueco> canales;

  /// Mundo 12: la minería ilegal en el sur de Bolívar. Se sube y se baja por [colinas] (inicio,
  /// fin y altura de cada una; el piso de las reglas sube con ellas), se bucea en los pozos de
  /// agua dorada ([huecos] de agua con su [canales] igual) a sacar la pepita de oro del fondo
  /// (los objetivos, [postes]), se cruzan las carreteras de [gruas] (vienen de frente: hay que
  /// saltarlas) y se recorre la [mina] (de la bocamina a la salida) montado en un carrito sobre
  /// el riel, brincando los derrumbes ([rocasMina]) y los tramos de riel roto ([huecos] sin agua).
  /// Las ratas armadas caminan por la carretera ([ratas]), esperan en los árboles
  /// ([ratasArbol]) y en los túneles ([ratasMina]). Al final, dos ratas gigantes.
  final bool minas;
  final List<(double, double, double)> colinas;
  final (double, double)? mina;
  final List<(double, double)> gruas;
  final List<double> rocasMina, ratas, ratasArbol, ratasMina, campamentos;

  /// Mundo 13: San Fernando de Apure desbordada de basura. Cuántas bolsas hay en cada punto
  /// ([postes]): se lanzan al camión del aseo, que va pasando. [iguanasGuaya]: las que caminan
  /// por las guayas de la calle. [zonas]: el lugar de la ciudad hasta cada x.
  final List<int> bolsas;
  final List<double> iguanasGuaya;
  bool get basurero => bolsas.isNotEmpty;

  /// Mundo 14: las calles por donde se persigue en la patrulla a los motorizados ([postes]).
  final Ciudad? ciudad;

  /// Lo que se dice al empezar, con cada objetivo, con el último y al terminar.
  final String? avisoInicio;
  final String avisoObjetivo, avisoTodos, objetivos, exito, reto;

  String suelo(double x) => suelos.firstWhere((s) => x < s.$1).$2;
}

/// Mundo 1: de la plaza del Guácharo, por el bosque, hasta el fondo de la cueva. Es el más sencillo:
/// el único hueco es el río subterráneo y casi todo el recorrido es adentro.
const nivel1 = Nivel(
  numero: 1,
  nombre: 'La cueva ruidosa',
  jefe: 'EL MURCIELAGÓN',
  mision:
      '¡Alguien llenó de cornetas la Cueva del Guácharo! La bulla no deja dormir a los guácharos y enloqueció a los murciélagos. '
      'Apaga las cornetas y vence al Murcielagón para que vuelva la calma.',
  largo: 23400,
  boca: 4500,
  dentro: 6000,
  inicioJefe: 21200,
  finArena: 22450,
  tiempoMeta: 300,
  musica: 'bosque',
  musicaJefe: 'jefe_cueva',
  puntoJefe: (60, 0),
  vidaJefe: 48,
  vidaFuria: 18,
  avisoInicio: '¡Corre a la Cueva del Guácharo!',
  objetivos: 'Cornetas apagadas',
  exito: '¡Shhh… ya duermen!',
  reto: 'Devolví la calma a la Cueva del Guácharo',
  postes: [6900, 8000, 9050, 10150, 11250, 12350, 13400, 14500, 15750, 17200, 19300, 20920],
  // El río: se cruza saltando por los peldaños. La corneta de la isla guarda el avance.
  huecos: [Hueco(18000, 19150, agua: true), Hueco(19450, 20600, agua: true)],
  pozos: [
    Hueco(7330, 7590),
    Hueco(8420, 8720),
    Hueco(9680, 9900),
    Hueco(10640, 10960),
    Hueco(11760, 12020),
    Hueco(12860, 13140),
    Hueco(13800, 14050),
    Hueco(14860, 15100),
    Hueco(16150, 16600),
  ],
  plataformas: [
    // La plaza del Guácharo.
    Plataforma('bus', 960, -172, 420),
    Plataforma('bus', 1480, -172, 420),
    // Adentro: piedras para brincar y repisas con cornetas.
    Plataforma('roca', 7180, -62, 62, solida: true),
    Plataforma('roca', 8230, -62, 62, solida: true),
    Plataforma('repisa', 8950, -150, 200),
    Plataforma('roca', 9470, -62, 62, solida: true),
    Plataforma('roca', 10440, -62, 62, solida: true),
    Plataforma('repisa', 10720, -150, 200),
    Plataforma('repisa', 11150, -150, 200),
    Plataforma('roca', 12160, -62, 62, solida: true),
    Plataforma('roca', 12640, -62, 62, solida: true),
    Plataforma('repisa', 13300, -150, 200),
    Plataforma('roca', 14150, -62, 62, solida: true),
    Plataforma('roca', 15250, -62, 62, solida: true),
    Plataforma('roca', 15312, -62, 62, solida: true),
    Plataforma('roca', 15312, -124, 62, solida: true),
    Plataforma('repisa', 15650, -150, 200),
    Plataforma('repisa', 16270, -150, 200),
    Plataforma('roca', 16850, -62, 62, solida: true),
    Plataforma('roca', 17600, -62, 62, solida: true),
    // Peldaños del río.
    Plataforma('peldano', 18110, -60, 140),
    Plataforma('peldano', 18370, -120, 140),
    Plataforma('peldano', 18630, -180, 140),
    Plataforma('peldano', 18890, -100, 140),
    Plataforma('peldano', 19560, -80, 140),
    Plataforma('peldano', 19820, -150, 140),
    Plataforma('peldano', 20080, -210, 140),
    Plataforma('peldano', 20340, -110, 140),
    // La guarida del Murcielagón.
    Plataforma('repisa', 21420, -150, 200),
    Plataforma('repisa', 22020, -150, 200),
  ],
  escalones: [],
  arboles: [2080, 2440, 2800, 3160, 3500],
  serpientes: [2440, 3160],
  monos: [2080, 2800, 3500],
  murcielagos: [
    (6560, -250), (7250, -270), (7700, -230), (8300, -260), (8850, -300), (9560, -240), (9980, -280), //
    (10560, -290), (11020, -310), (11620, -250), (12180, -270), (12760, -250), (13220, -310), (13700, -260), (14220, -250), //
    (14950, -280), (15420, -300), (15980, -260), (16420, -300), (16820, -250), (17300, -280),
  ],
  dorados: [(13400, -285)],
  fondo: [
    ('arboleda', -330), ('arboleda', 1010), ('monumento', 190),
    ('selva', 1300), ('selva', 2050), ('selva', 2800), ('selva', 3550),
  ],
  cielo: [
    (0, 0x2c86d8, 0x7cc0ee, 0xd8eef4),
    (2200, 0x3a8cc8, 0x8cc8d8, 0xdcecc8),
    (4500, 0x3a8cc8, 0x8cc8d8, 0xdcecc8),
  ],
  suelos: [(1950, 'acera'), (5400, 'cesped'), (1e9, 'suelo_cueva')],
  carteles: [('letrero_cueva', 3640), ('boca', 4000)],
);

const nivel2 = Nivel(
  numero: 2,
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
  dorados: [(9105, -240)],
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

/// Mundo 3: de las letras de Maturín al distribuidor, con el agua subiendo.
/// Cada tramo termina en una válvula. Al principio se puede caminar por la calle;
/// más adelante solo sirve lo alto (toldos, autobuses) y lo que flota (balsas).
const nivel3 = Nivel(
  numero: 3,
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
  avisoInicio: '¡Abre los desagües antes de que se inunde!',
  objetivos: 'Desagües abiertos',
  exito: '¡Ciudad a salvo!',
  reto: 'Salvé a la ciudad de la inundación',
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
  dorados: [(10695, -330)],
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

/// Mundo 4: de la ciudad del teleférico, por el cerro, al puerto y a la playa. Todo en bicicleta.
/// Tema delicado: no se nombra ningún sitio, los edificios están vacíos y el mensaje es de ayuda.
const nivel4 = Nivel(
  numero: 4,
  nombre: 'El gran sismo',
  jefe: 'LA RATA TERREMOTO',
  mision:
      '¡La tierra tiembla! Todos salieron a tiempo de los edificios, pero necesitan medicinas. '
      'Llévalas en tu bicicleta a los 10 centros de acopio, cuidado con lo que se derrumba, y vence a la Rata Terremoto.',
  largo: 23700,
  inicioJefe: 21400,
  finArena: 22650,
  tiempoMeta: 340,
  sismo: true,
  avisoInicio: '¡Lleva las medicinas! Si tiembla, aléjate de las grietas',
  objetivos: 'Centros de acopio',
  exito: '¡La tierra se calmó!',
  reto: 'Llevé las medicinas en bicicleta en medio del sismo',
  musica: 'costa',
  musicaJefe: 'jefe_sismo',
  puntoJefe: (60, 0),
  vidaJefe: 120,
  vidaFuria: 52,
  postes: [1500, 3200, 4900, 6600, 8300, 10000, 11700, 13400, 15950, 18750],
  huecos: [
    Hueco(2500, 2655),
    Hueco(4000, 4155),
    Hueco(5300, 5455),
    Hueco(6230, 6385),
    Hueco(7810, 7965),
    Hueco(9600, 9755, agua: true),
    Hueco(11050, 11205, agua: true),
    Hueco(12700, 12855),
    Hueco(14400, 14555),
    Hueco(15550, 15705),
    Hueco(16900, 17055),
    Hueco(17500, 17655),
    Hueco(18350, 18505),
    Hueco(19800, 19955),
    Hueco(20850, 21005),
  ],
  plataformas: [
    // La ciudad del teleférico.
    Plataforma('escombro', 850, -50, 110, solida: true),
    Plataforma('losa', 1850, -182, 380),
    Plataforma('escombro', 2000, -62, 120, solida: true),
    Plataforma('losa', 2760, -182, 280),
    Plataforma('escombro', 3560, -56, 120, solida: true),
    // El cerro.
    Plataforma('pasarela', 4330, -182, 400),
    Plataforma('derrumbe', 4480, -62, 120, solida: true),
    Plataforma('pasarela', 5540, -182, 320),
    Plataforma('derrumbe', 5680, -62, 120, solida: true),
    Plataforma('pasarela', 5900, -290, 530),
    Plataforma('derrumbe', 6950, -70, 150, solida: true),
    Plataforma('pasarela', 7120, -182, 380),
    Plataforma('derrumbe', 7330, -62, 120, solida: true),
    // El puerto.
    Plataforma('contenedor', 8700, -62, 150, solida: true),
    Plataforma('colgante', 8950, -182, 260),
    Plataforma('contenedor', 9060, -62, 150, solida: true),
    Plataforma('colgante', 9310, -270, 480),
    Plataforma('contenedor', 10400, -62, 150, solida: true),
    Plataforma('contenedor', 10550, -62, 150, solida: true),
    Plataforma('contenedor', 10550, -124, 150, solida: true),
    Plataforma('colgante', 10790, -182, 440),
    // La playa.
    Plataforma('pasarela', 12060, -182, 340),
    Plataforma('escombro', 12220, -62, 130, solida: true),
    Plataforma('pasarela', 12960, -182, 260),
    Plataforma('escombro', 13940, -62, 130, solida: true),
    Plataforma('pasarela', 13880, -182, 720),
    // Lo que se derrumbó.
    Plataforma('losa', 14720, -182, 260),
    Plataforma('escombro', 15080, -70, 140, solida: true),
    Plataforma('losa', 16300, -182, 320),
    Plataforma('escombro', 16420, -62, 120, solida: true),
    Plataforma('losa', 17200, -182, 620),
    // El muelle roto y el campamento.
    Plataforma('losa', 19100, -182, 300),
    Plataforma('escombro', 19230, -62, 140, solida: true),
    Plataforma('losa', 20150, -182, 300),
    Plataforma('escombro', 20330, -62, 120, solida: true),
    Plataforma('pasarela', 20520, -290, 250),
    // La guarida de la rata.
    Plataforma('losa', 21600, -176, 220),
    Plataforma('losa', 22230, -176, 220),
  ],
  escalones: [],
  arboles: [480, 4700, 7050],
  ratones: [1150, 2260, 3000, 3820, 4720, 5900, 6800, 7560, 8520, 9350, 10250, 10900, 11950, 12500, 13600, 14280, 15150, 16250, 17000, 18150, 19300, 20050, 20700],
  zamuros: [1900, 2900, 4550, 5750, 7250, 9100, 10750, 12250, 14000, 15800, 17300, 19000, 20400],
  dorados: [(16460, -300)],
  // La torre de bienvenida, al bajar del cerro y entrar a la costa.
  carteles: [('letrero_guaira', 8000)],
  fondo: [
    ('ladera', 2050), ('ladera', 2800), ('ladera', 3500),
    ('urbe', -80), ('urbe', 1330),
    ('puerto', 4880),
    ('playa', 6220), ('playa', 7500), ('playa', 8900),
    ('escombrera', 7950), ('ruina_torre', 8050), ('escombrera', 9000), ('ruina_lado', 8480), ('ruina_losas', 9180),
    ('muelle_roto', 9400), ('campamento', 9700), ('ruina_torre', 10550), ('escombrera', 10600), ('ruina_lado', 11150), ('hotel_roto', 11650), ('escombrera', 11900),
  ],
  cielo: [
    (0, 0x1f7fe0, 0x6cbcf4, 0xd2eefa),
    (8000, 0x1f7fe0, 0x6cbcf4, 0xd2eefa),
    (12000, 0x1478e4, 0x58b8f8, 0xc8f2fa),
  ],
  suelos: [(4250, 'acera'), (8000, 'carretera'), (11300, 'muelle'), (14500, 'malecon'), (1e9, 'rota')],
  palmas: (11300, 14600),
);

/// Mundo 5: en avioneta, de Maiquetía a la selva del Amazonas, pasando por la Gran Sabana, Canaima,
/// el Roraima, el Salto Ángel, las cataratas y los ríos. Los objetivos son incendios: solo hay fuego
/// donde hay bosque, y el agua solo se suelta encima de un incendio.
const nivel5 = Nivel(
  numero: 5,
  nombre: 'El incendio',
  jefe: 'EL ÁGUILA ARPÍA',
  mision:
      'La Gran Sabana y el Amazonas están en peligro. Un incendio está consumiendo la vegetación y la fauna se ha salido de control. '
      'Rocía agua para apagar el incendio y enfrenta al Águila Arpía para que regrese la calma.',
  vuelo: true,
  largo: 25500,
  inicioJefe: 24000,
  finArena: 25300,
  tiempoMeta: 200,
  inicio: (260, 0),
  puntoJefe: (200, -260),
  vidaJefe: 150,
  vidaFuria: 64,
  musica: 'vuelo',
  musicaJefe: 'jefe_vuelo',
  avisoInicio: '¡Despegamos desde Maiquetía!',
  objetivos: 'Incendios apagados',
  exito: '¡La selva está a salvo!',
  reto: 'Apagué el incendio de la Gran Sabana y el Amazonas',
  // Incendios: cada uno en medio de un bosque (ver suelos).
  postes: [5600, 7900, 10800, 13300, 16200, 19800, 21900],
  plataformas: [],
  escalones: [],
  // Árboles grandes de la selva, con monos y serpientes.
  arboles: [17700, 18400, 21000, 22600],
  monos: [18400, 22600],
  serpientes: [17700, 21000],
  zamuros: [4600, 8500, 11800, 14800, 18800, 22400],
  murcielagos: [
    (3600, -330), (6400, -300), (9600, -380), (12000, -330), (14200, -360), //
    (17000, -320), (18900, -380), (20300, -300), (21700, -360), (23300, -330),
  ],
  obstaculos: [
    // La Gran Sabana, Canaima y Roraima: agujas de arenisca y nubes de tormenta.
    Obstaculo('aguja', 4400, 110, -250),
    Obstaculo('nube', 6600, 300, -490, -300),
    Obstaculo('aguja', 9500, 130, -290),
    Obstaculo('nube', 11700, 300, -490, -290),
    // Salto Ángel y cataratas.
    Obstaculo('aguja', 12400, 120, -240),
    Obstaculo('nube', 14100, 280, -410, -250),
    Obstaculo('aguja', 17000, 100, -220),
    // Los ríos y la selva.
    Obstaculo('nube', 18600, 300, -490, -300),
    Obstaculo('nube', 20400, 300, -490, -280),
    // Lo que dejaron la tala y la quema.
    Obstaculo('seco', 23300, 70, -290),
    Obstaculo('seco', 23700, 70, -270),
  ],
  dorados: [(15000, -440)],
  // Cada lugar una sola vez (el fondo va a mitad de velocidad: x del mundo ≈ 2·x − 450).
  fondo: [
    ('maiquetia', -60), ('sabana', 1640), ('canaima', 3240), ('roraima', 4840), ('salto_angel', 6340), ('cataratas', 7540),
    ('rio_selva', 9040), ('selva', 10640), ('quemado', 11540), ('selva', 12840),
  ],
  cielo: [
    (0, 0x1f78d8, 0x62b4f0, 0xd4eefa),
    (14000, 0x1f78d8, 0x66b8ee, 0xd8f2ee),
    (20000, 0x2a74c8, 0x70b0dc, 0xe0e8d8),
    (25000, 0x3070b8, 0x80a8c8, 0xe8d8c0),
  ],
  // Cómo es el suelo hasta cada x. Los incendios solo van en 'bosque' o 'selva'.
  suelos: [
    (2800, 'pista'), (4000, 'mar'), (5000, 'sabana'), (6200, 'bosque'),
    (6800, 'sabana'), (7300, 'laguna'), (8600, 'bosque'), (9300, 'sabana'),
    (10200, 'sabana'), (11400, 'bosque'), (12300, 'sabana'),
    (12700, 'rio'), (14000, 'bosque'), (14400, 'rio'),
    (15400, 'bosque'), (15700, 'rio'), (16800, 'bosque'), (17300, 'rio'),
    (18800, 'selva'), (19200, 'rio'), (20500, 'selva'), (20800, 'rio'),
    (23000, 'selva'), (1e9, 'quemado'),
  ],
);

const niveles = [nivel1, nivel2, nivel3, nivel4, nivel5, nivel6, nivel7, nivel8, nivel9, nivel10, nivel11, nivel12, nivel13, nivel14];

/// Mundo 6: las playas de Margarita. Primero a pie por la playa, entre castillos con cañones;
/// después se entra al mar y se bucea entre arrecifes para liberar a los peces atrapados.
const nivel6 = Nivel(
  numero: 6,
  nombre: 'Isla contaminada',
  jefe: 'SERENA LA SIRENA',
  mision:
      'Las playas de Margarita se han contaminado y los peces han comenzado a tomar venganza dirigidos por Serena la Sirena. '
      'Libera a los peces y acaba con la Sirena para que todo vuelva a la normalidad.',
  largo: 19900,
  orilla: 9400,
  fondoMar: 10400,
  inicioJefe: 18400,
  finArena: 19700,
  tiempoMeta: 300,
  inicio: (220, 0),
  puntoJefe: (220, -280),
  vidaJefe: 140,
  vidaFuria: 60,
  musica: 'margarita',
  musicaJefe: 'jefe_sirena',
  avisoInicio: '¡Bienvenido a Margarita! Cuidado con los cañones',
  objetivos: 'Peces liberados',
  exito: '¡El mar de Margarita está limpio!',
  reto: 'Liberé a los peces de Margarita y calmé a Serena la Sirena',
  // Los peces atrapados en plástico, bajo el agua.
  postes: [11300, 12500, 13700, 14900, 16100, 17300],
  pecesY: [-220, -380, -200, -320, -420, -230],
  plataformas: [
    // Castillo de San Carlos de Borromeo: murallas con su adarve.
    Plataforma('muralla', 2100, -182, 520),
    Plataforma('muralla', 2780, -290, 360),
    Plataforma('muralla', 3240, -182, 420),
    // Castillo de Santa Rosa: las murallas suben por el cerro.
    Plataforma('muralla', 5900, -150, 400),
    Plataforma('muralla', 6380, -260, 380),
    Plataforma('muralla', 6840, -370, 300),
    Plataforma('muralla', 7220, -260, 300),
    // El fortín, junto al faro.
    Plataforma('muralla', 8650, -182, 320),
  ],
  canones: [
    Canon(1750, 0),
    Canon(2545, -182, -1, .8),
    Canon(3000, 0, -1, 1.6),
    Canon(3585, -182, -1, .4),
    Canon(5650, 0),
    Canon(6685, -260, -1, .6),
    Canon(7000, 0, -1, 1.4),
    Canon(7445, -260, -1, .2),
    Canon(7760, 0, -1, 1.0),
    Canon(8500, 0),
    Canon(8895, -182, -1, .9),
  ],
  banderas: [2000, 4300, 5750, 8000],
  escalones: [],
  arboles: [],
  ratones: [1200, 2400, 3500, 4700, 5200, 6500, 8300, 8800],
  medusas: [
    (11800, -300), (12200, -160), (13100, -420), (13300, -250), (14400, -350), //
    (15300, -180), (15600, -420), (16600, -300), (17000, -150), (17800, -380),
  ],
  cardumenes: [(11600, -420), (12900, -220), (14100, -400), (15500, -280), (16800, -440), (17700, -260)],
  dorados: [(13950, -480)],
  // El letrero de bienvenida, en la arena.
  carteles: [('bienvenidos', 380)],
  palmas: (3800, 5600),
  fondo: [
    ('pampatar', -100), ('castillo_san_carlos', 1050), ('basilica', 2350), ('castillo_santa_rosa', 3350), ('fortin', 4500), ('faro', 5000),
    // Bajo el agua.
    ('arrecife', 5300), ('naufragio', 6900), ('arrecife_b', 8300), ('arrecife', 9900),
  ],
  cielo: [
    (0, 0x3a86c8, 0x86bce0, 0xd8e8ee),
    (5000, 0x3c84c0, 0x8ab8d8, 0xdce6ea),
    (9400, 0x3a80b8, 0x8cb4d0, 0xdee4e6),
  ],
  suelos: [
    (1900, 'arena'), (3800, 'empedrado'), (5600, 'arena'), (7900, 'empedrado'), (9100, 'arena'), (9400, 'orilla'), (10400, 'mar'), (1e9, 'lecho'),
  ],
);

/// Mundo 7: Maracaibo. Primero a pie por la ciudad (x negativas): el letrero, las casitas de
/// colores de la calle Carabobo, la avenida con árboles y autobuses, el paseo de la Chinita y
/// San Sebastián. En el muelle se sube a la moto de agua y sigue por el lago: bajo el puente,
/// entre balancines petroleros, palafitos, los relámpagos del Catatumbo y el castillo de San
/// Carlos. Las manchas de petróleo se limpian pasando (frenando) por encima.
const nivel7 = Nivel(
  numero: 7,
  nombre: 'El derrame',
  jefe: 'BARRILÓN, EL TIBURÓN',
  mision:
      'Un fuerte derrame petrolero contaminó el Lago de Maracaibo. Recorre el lago en tu moto y purifica el agua contaminada. '
      'Apresúrate y detén a Barrilón, para que no cause más estragos.',
  largo: 33400,
  inicioJefe: 31600,
  finArena: 33200,
  tiempoMeta: 370,
  inicio: (-12600, 0),
  muelle: 150,
  puntoJefe: (200, 0),
  vidaJefe: 130,
  vidaFuria: 55,
  lago: true,
  musica: 'lago',
  musicaJefe: 'jefe_tiburon',
  avisoInicio: '¡El lago está contaminado! Pasa por encima del petróleo para limpiarlo',
  avisoObjetivo: '¡Agua limpia! +1 crédito',
  avisoTodos: '¡Todo el lago está limpio! +5 créditos',
  objetivos: 'Manchas limpiadas',
  exito: '¡El Lago de Maracaibo está limpio!',
  reto: 'Limpié el Lago de Maracaibo y vencí a Barrilón',
  // Las manchas de petróleo.
  postes: [3600, 7000, 11400, 15300, 17900, 22000, 25400, 29900],
  catatumbo: (19800, 26400),
  zonas: [(13400, 'puente'), (16000, 'petroleo'), (19800, 'palafitos'), (26400, 'catatumbo'), (1e9, 'castillo')],
  banderas: [-8000, -3700, 9400, 13400, 16000, 19800, 24200, 26400],
  // Reglas para que siempre haya agua libre donde caer (normal 430, turbo 700):
  //  - tras saltar algo bajo se cae hasta ~600 más allá: lo siguiente va a 790 o más;
  //  - una rampa: nada desde 820 antes hasta 1050 después, salvo la muralla o el tanque a +240;
  //  - una mancha: nada bajo desde 910 antes de su centro ni hasta 710 después.
  rampas: [5000, 12400, 23200, 28000, 30600],
  obstaculos: [
    // El malecón y el puente.
    Obstaculo('barril', 1500, 60, -54),
    Obstaculo('tubo', 2600, 150, -40),
    // El tramo largo junto al puente: tiburones y medusas bajo las torres.
    Obstaculo('barril', 8400, 60, -54),
    Obstaculo('barril', 9900, 60, -54),
    Obstaculo('barril', 9990, 60, -54),
    Obstaculo('tanque', 12640, 130, -300),
    // La zona petrolera: plataformas altas (se pasa por debajo) y tuberías.
    Obstaculo('plataforma', 13700, 420, -360, -228),
    Obstaculo('tubo', 14350, 150, -40),
    Obstaculo('plataforma', 16100, 420, -360, -228),
    // Palafitos de Santa Rosa: casas por encima (se pasa por debajo) y una pasarela (se salta).
    Obstaculo('casa', 16900, 300, -430, -170),
    Obstaculo('casa', 18600, 300, -430, -170),
    Obstaculo('pasarela', 19400, 150, -58),
    // El Catatumbo: troncos, barriles y un tanque que se salta con la rampa.
    Obstaculo('tronco', 20700, 150, -44),
    Obstaculo('tanque', 23440, 130, -300),
    Obstaculo('barril', 24400, 60, -54),
    Obstaculo('tronco', 26200, 150, -44),
    // El castillo de San Carlos: murallas en el agua (con rampa) y un arco para pasar por debajo.
    Obstaculo('muro', 28240, 130, -320),
    Obstaculo('arco', 29100, 240, -420, -200),
    Obstaculo('muro', 30840, 130, -320),
  ],
  canones: [
    Canon(27100, -70),
    Canon(29220, -420, -1, .8), // Encima del arco.
    Canon(30905, -320, -1, .4), // Sobre la última muralla.
  ],
  medusas: [
    (2300, 40), (5600, 40), (6400, 40), (7900, 40), (8800, 40), (10500, 40), (12900, 40), (14100, 40), (17300, 40), (20500, 40), (21300, 40), //
    (22600, 40), (23900, 40), (24800, 40), (25900, 40), (27600, 40), (29500, 40), (30500, 40),
  ],
  tiburones: [2000, 4300, 6200, 7700, 8900, 10200, 13000, 14600, 18400, 20200, 21100, 22500, 24100, 25600, 27500, 29600],
  dorados: [(12690, -540)],
  escalones: [],
  // El paseo a pie: árboles con iguanas, autobuses rojos para subirse y lugares de fondo.
  arboles: [-6300, -5100, -3200, -2300],
  enArbol: [-6300, -5100, -3200, -2300],
  enPiso: [-11200, -9800, -8600, -7400, -3600, -1900],
  plataformas: [
    Plataforma('bus', -6900, -172, 420),
    Plataforma('bus', -5800, -172, 420),
    Plataforma('bus', -4700, -172, 420),
  ],
  carteles: [('letrero_maracaibo', -12450), ('san_sebastian', -1500)],
  fondo: [
    ('casas_carabobo', -5800), ('casas_carabobo_b', -4200), ('arboleda', -2600), ('plaza_chinita', -1880),
  ],
  cielo: [(-13000, 0x1a86f0, 0x62c8ff, 0xffd88a), (33400, 0x1a86f0, 0x62c8ff, 0xffd88a)],
  suelos: [(-3900, 'carretera'), (-700, 'empedrado'), (150, 'muelle'), (1e9, 'lago')],
);

/// Mundo 8: el Parque Zoológico La Guaricha, en Maturín. Alguien abrió todas las jaulas.
/// Se camina por las caminerías, la grama y las lagunas; cada tramo termina en una jaula y sus
/// animales andan cerca. El poder no hace daño: los duerme, y cada uno vuelve flotando a su
/// jaula. Con los de su tramo dormidos, se cierra la jaula. Los que atacan lo hacen de a uno.
const nivel8 = Nivel(
  numero: 8,
  nombre: 'La gran fuga',
  jefe: 'MANDRIL ESCURRIDIZO',
  mision:
      '¡Alguien abrió todas las jaulas del Parque Zoológico La Guaricha y los animales se escaparon! Tu poder no les hace daño: los duerme. '
      'Duerme a los animales para que vuelvan a sus jaulas, cierra cada jaula y atrapa al Mandril Escurridizo.',
  largo: 21100,
  inicioJefe: 19300,
  finArena: 20900,
  tiempoMeta: 330,
  musica: 'zoo',
  musicaJefe: 'jefe_mandril',
  puntoJefe: (80, 0),
  vidaJefe: 170,
  vidaFuria: 65,
  avisoInicio: '¡Los animales se escaparon! Duérmelos y cierra sus jaulas',
  avisoObjetivo: '¡Jaula cerrada! +1 crédito',
  avisoTodos: '¡Todos los animales están en casa! +5 créditos',
  objetivos: 'Jaulas cerradas',
  exito: '¡Todos a salvo y dormiditos!',
  reto: 'Devolví los animales de La Guaricha a sus jaulas',
  // Las jaulas, y quién vive en cada una.
  postes: [2300, 4600, 6900, 9300, 11600, 14100, 16400, 18500],
  jaulas: ['iguana', 'mono', 'guacamaya', 'tortuga', 'serpiente', 'caiman', 'tigre', 'leon'],
  // Las lagunas: la de las tortugas y las dos de los caimanes. Se cruzan por encima de las
  // tortugas gigantes (que no hacen nada) y de troncos que flotan.
  huecos: [Hueco(7900, 8450, agua: true), Hueco(12300, 12900, agua: true), Hueco(13250, 13650, agua: true)],
  plataformas: [
    Plataforma('banco', 1550, -50, 130),
    Plataforma('caparazon', 8020, -16, 110),
    Plataforma('caparazon', 8240, -16, 110),
    Plataforma('banco', 10900, -50, 130),
    Plataforma('troncoflota', 12420, -14, 110),
    Plataforma('troncoflota', 12650, -14, 110),
    Plataforma('troncoflota', 13390, -14, 120),
    Plataforma('banco', 15300, -50, 130),
  ],
  escalones: [],
  // Árboles: los del recorrido (con monos y serpientes) y los tres de la arena del mandril.
  arboles: [1150, 2900, 3500, 4100, 7250, 9900, 10500, 11100, 15100, 17450, 19700, 20080, 20450],
  monos: [2900, 3500, 4100, 7250, 10500, 15100],
  serpientes: [1150, 9900, 10500, 11100, 17450],
  enPiso: [900, 1300, 1700, 1950, 3200, 3800, 5500, 9600, 13900, 16900],
  guacamayas: [(4900, -300), (5200, -330), (5900, -300), (6450, -340), (10150, -340), (15400, -330)],
  tortugas: [7400, 8700, 9000],
  caimanes: [12600, 12800, 13450],
  tigres: [14600, 15250, 15800],
  leones: [16900, 17450, 17950],
  dorados: [(12540, -270)],
  palmas: (900, 19000),
  fondo: [
    ('guaricha_entrada', -100), ('guaricha_plaza', 1400), ('guaricha_laguna', 3000), ('guaricha_jaulas', 4700),
    ('guaricha_laguna_b', 6300), ('guaricha_jaulas_b', 8000), ('guaricha_bosque', 9600),
  ],
  cielo: [
    (0, 0x1f8ef0, 0x70ccff, 0xfff4c4),
    (12000, 0x1c88ec, 0x68c8ff, 0xffeeb8),
    (21100, 0x2a80e0, 0x7ac0f4, 0xffe0a8),
  ],
  suelos: [
    (2600, 'zoo_camino'), (4300, 'cesped'), (7000, 'zoo_camino'), (9500, 'cesped'), (11800, 'zoo_camino'), //
    (14300, 'cesped'), (16600, 'zoo_camino'), (19100, 'cesped'), (1e9, 'zoo_camino'),
  ],
);

/// Mundo 9: Carúpano manejando un Malibú. Se ve desde atrás del carro, con la mascota corriendo a
/// su lado. En cada zona de asfaltado espera estacionado el camión de asfalto: hay que frenar a su
/// lado para que riegue la calle (tres zonas en la ciudad y
/// tres en la subida a El Pilar) y al final esquivar las rocas del derrumbe. No hay jefe.
const nivel9 = Nivel(
  numero: 9,
  nombre: 'El asfaltado',
  jefe: 'EL DERRUMBE',
  mision:
      'Las calles del país están llenas de huecos y los vehículos se están rompiendo. '
      'Asfalta las calles y evade las rocas que caen desde las colinas.',
  largo: 480000,
  inicioJefe: 1e9,
  finArena: 480000,
  tiempoMeta: 230,
  musica: 'costa',
  inicio: (0, 0),
  ruta: rutaCarupano,
  // Las zonas de asfaltado: rutaCarupano.paradas × largoTramo.
  postes: [24000, 80000, 170000, 236000, 290000, 342000],
  plataformas: [],
  escalones: [],
  arboles: [],
  fondo: [],
  cielo: [(0, 0x2a8cf0, 0x7cc8ff, 0xfff0c8), (1e9, 0x2a8cf0, 0x7cc8ff, 0xfff0c8)],
  suelos: [(1e9, 'carretera')],
  avisoInicio: '¡A asfaltar Carúpano! Frena en cada zona marcada con conos',
  avisoObjetivo: '¡Calle asfaltada! +1 crédito',
  avisoTodos: '¡Todas las calles asfaltadas! +5 créditos',
  objetivos: 'Calles asfaltadas',
  exito: '¡Calles asfaltadas!',
  reto: 'Asfalté las calles del país',
);

/// Mundo 10: en la cumbre del Pico Bolívar el jugador le toma una foto a un nido y el gran cóndor
/// sale furioso. Hay que huir montaña abajo sin frenar: la bajada nevada, las guayas del
/// teleférico, Mucuchíes, el páramo mágico, otra bajada y, al final, lanzarse a la Laguna Negra.
const montanaMerida = Montana(
  tramos: [
    (3200, Tramo.cumbre),
    (34000, Tramo.nevada),
    (35600, Tramo.estacion),
    (51600, Tramo.guayas),
    (53200, Tramo.llegada),
    (74000, Tramo.pueblo),
    (103000, Tramo.paramo),
    (125500, Tramo.bajada),
    (135000, Tramo.laguna),
  ],
  aros: [
    (8000, 0), (14500, 1), (21000, 2), (27500, 1), (32500, 0), //
    (57500, 1), (63500, 0), (69500, 2),
    (77500, 1), (83500, 2), (89500, 0), (95500, 1),
    (107500, 1), (114000, 2), (120500, 0),
  ],
  orilla: 130000,
  nido: 330,
  monos: [59000, 66000, 72400, 80500, 86500, 92000, 98000, 105500, 110500, 117000, 122500],
);

const nivel10 = Nivel(
  numero: 10,
  nombre: 'El descenso',
  jefe: 'EL GRAN CÓNDOR',
  mision:
      'Un excursionista ha estado molestando a los pichones del Gran Cóndor Real y lo ha hecho enojar. '
      'Ahora está furioso y debes correr de prisa para escapar de sus ataques. '
      'Esquiva todos los obstáculos y escapa de Condorito.',
  largo: 135000,
  inicioJefe: 1e9,
  finArena: 135000,
  tiempoMeta: 225,
  musica: 'huida',
  inicio: (600, 0),
  montana: montanaMerida,
  postes: [8000, 14500, 21000, 27500, 32500, 57500, 63500, 69500, 77500, 83500, 89500, 95500, 107500, 114000, 120500],
  plataformas: [],
  escalones: [],
  arboles: [],
  fondo: [],
  cielo: [(0, 0x8aa4c0, 0xc8d4e0, 0xeef2f6), (1e9, 0x8aa4c0, 0xc8d4e0, 0xeef2f6)],
  suelos: [(1e9, 'nieve')],
  avisoInicio: '¡Mira, un nido de cóndor! Tómale una foto',
  avisoObjetivo: '¡Aro! +1 crédito',
  avisoTodos: '¡Pasaste por todos los aros! +5 créditos',
  objetivos: 'Aros superados',
  exito: '¡Escapaste del cóndor!',
  reto: 'Escapé del gran cóndor de Mérida',
);

/// Mundo 11: el Parque Nacional Médanos de Coro, en Falcón. Del atardecer a la noche de luna
/// llena: dunas para brincar, cardones, árboles secos, carreteras que cruzan el desierto, dos
/// oasis, las esculturas de peces de mosaico y las salinas rosadas a lado y lado del terraplén.
/// En cada letrero clavado florecen las dunas de alrededor. Al final, el Escorpión Fantasma.
const nivel11 = Nivel(
  numero: 11,
  nombre: 'Los médanos',
  jefe: 'ESCORPIÓN FANTASMA',
  mision:
      'Los Médanos de Coro están en peligro: basura, fogatas y vehículos rústicos que aplastan las dunas. '
      'Clava los letreros de zona protegida para que el desierto vuelva a florecer, cruza las dunas antes de '
      'que caiga la noche y atrapa al Escorpión Fantasma, que se esconde bajo la arena.',
  largo: 25300,
  inicioJefe: 23750,
  finArena: 25150,
  tiempoMeta: 300,
  musica: 'medanos',
  musicaJefe: 'jefe_escorpion',
  medanos: true,
  puntoJefe: (90, 0),
  vidaJefe: 90,
  vidaFuria: 35,
  anochecer: (8800, 11400),
  avisoInicio: '¡Los Médanos de Coro! Clava los letreros de zona protegida',
  avisoObjetivo: '¡Zona protegida! El desierto florece. +1 crédito',
  avisoTodos: '¡Todos los médanos protegidos! +5 créditos',
  objetivos: 'Letreros clavados',
  exito: '¡Los médanos están protegidos!',
  reto: 'Protegí los Médanos de Coro',
  postes: [2350, 4750, 7350, 9950, 12500, 14850, 16900, 19800, 22850],
  vias: [3400, 8550, 14250],
  huecos: [
    // Los dos oasis: se cruzan por las piedras del medio (los lagartos nadan adentro).
    Hueco(5520, 5920, agua: true),
    Hueco(13020, 13540, agua: true),
    // Las salinas: el terraplén está roto en tres partes.
    Hueco(15350, 15560, agua: true),
    Hueco(16150, 16450, agua: true),
    Hueco(17550, 17760, agua: true),
    // Los pozos: se brincan por arriba o se zambulle uno y sale por otro.
    Hueco(18250, 18430, agua: true),
    Hueco(19470, 19650, agua: true),
    Hueco(19950, 20130, agua: true),
    Hueco(20680, 20840, agua: true),
    Hueco(21270, 21450, agua: true),
  ],
  canales: [Hueco(18250, 19650, agua: true), Hueco(19950, 21450, agua: true)],
  plataformas: [
    Plataforma('duna', 700, -95, 240),
    Plataforma('piedra', 1300, -62, 70, solida: true),
    Plataforma('duna', 1650, -120, 260),
    Plataforma('duna', 2000, -210, 200),
    Plataforma('tronco', 2750, -44, 150),
    Plataforma('duna', 3950, -110, 280),
    Plataforma('duna', 4300, -200, 220),
    Plataforma('piedra', 5150, -62, 70, solida: true),
    Plataforma('islote', 5665, -18, 110),
    Plataforma('duna', 6150, -100, 260),
    Plataforma('duna', 6500, -190, 240),
    Plataforma('duna', 6850, -110, 220),
    Plataforma('piedra', 7800, -62, 70, solida: true),
    Plataforma('piedra', 7870, -124, 70, solida: true),
    Plataforma('piedra', 7940, -62, 70, solida: true),
    // Las esculturas de peces: se brinca de lomo en lomo.
    Plataforma('pez', 9150, -150, 190),
    Plataforma('pez', 9500, -235, 190),
    Plataforma('pez', 10250, -170, 190),
    Plataforma('pez', 10600, -250, 190),
    Plataforma('pez', 10950, -150, 190),
    // La hondonada oscura, entre dunas altas.
    Plataforma('duna', 11350, -110, 240),
    Plataforma('duna', 11700, -210, 220),
    Plataforma('tronco', 12150, -44, 150),
    Plataforma('duna', 12850, -120, 140),
    Plataforma('islote', 13160, -18, 100),
    Plataforma('islote', 13360, -18, 100),
    Plataforma('duna', 13800, -130, 260),
    // Las salinas.
    Plataforma('islote', 16255, -18, 90),
    // Los pozos: dunas entre uno y otro, por el camino de arriba.
    Plataforma('duna', 18750, -110, 240),
    Plataforma('duna', 19100, -200, 180),
    Plataforma('duna', 20300, -140, 220),
    Plataforma('duna', 21700, -100, 260),
    Plataforma('duna', 22050, -200, 230),
    Plataforma('piedra', 23300, -62, 70, solida: true),
  ],
  escalones: [],
  arboles: [1100, 3900, 6700, 11600, 21600],
  serpientes: [3900, 6700, 11600, 21600],
  culebras: [2900, 5150, 7700, 12200, 15950, 17200, 22450],
  cactus: [480, 1450, 2550, 3050, 4550, 5050, 6050, 7150, 7650, 8250, 12000, 12700, 13900, 14650, 18600, 21000, 22300, 23100, 23550],
  enPiso: [1500, 2950, 4250, 6400, 8000, 10450, 11950, 14650, 15850, 18950, 20450, 22050, 23250],
  guacamayas: [(1900, -300), (3700, -330), (5200, -290), (6950, -320), (8200, -300), (9600, -340)],
  caimanes: [5720, 13180, 13420],
  murcielagos: [
    (11300, -270), (11800, -310), (12300, -250), (12800, -300), (14000, -280), //
    (15500, -300), (16300, -260), (17100, -310), (17900, -270), (19000, -290), (20900, -300), (22500, -300),
  ],
  dorados: [(13260, -260)],
  zonas: [(8900, 'dunas'), (11150, 'peces'), (12950, 'hondonada'), (14900, 'dunas'), (17950, 'salinas'), (18000, 'dunas'), (21600, 'pozos'), (1e9, 'dunas')],
  fondo: [],
  cielo: [
    (0, 0x4a2a8a, 0xe0508a, 0xffb04a),
    (5000, 0x3a2280, 0xc8407a, 0xff8a48),
    (8800, 0x281a6a, 0x8a3070, 0xf06a50),
    (11400, 0x0a1038, 0x1a2a68, 0x3a4a8a),
    (25300, 0x080c30, 0x162660, 0x34468a),
  ],
  suelos: [(1e9, 'arena')],
);

/// Mundo 12: la mina, en el sur de Bolívar. Campamentos de lona, colinas de tierra
/// roja, pozos de agua dorada, grúas que bajan por la carretera, la mina con sus túneles (en
/// carrito, a oscuras, con los faroles de las paredes) y las ratas armadas que cuidan el oro
/// robado. Al final, los dos hermanos Ratazo, que corren, brincan y trepan por las paredes.
const nivel12 = Nivel(
  numero: 12,
  nombre: 'La mina',
  jefe: 'LOS HERMANOS RATAZO',
  mision:
      'En Bolívar, un grupo armado liderado por los hermanos Ratazo se ha apoderado ilegalmente del oro '
      'de la ciudad. Recoge el oro de los ríos buceando en los pozos dorados, ponlo a salvo y acaba con las '
      'ratas que atemorizan al pueblo: salta las grúas, cruza la mina en carrito y vence a los dos Ratazo.',
  largo: 24900,
  inicioJefe: 23580,
  finArena: 24730,
  tiempoMeta: 330,
  musica: 'musica2',
  musicaJefe: 'jefe_sismo',
  minas: true,
  puntoJefe: (120, 0),
  vidaJefe: 64,
  vidaFuria: 26,
  avisoInicio: '¡Las minas del sur! Bucea en los pozos dorados y saca el oro del fondo',
  avisoObjetivo: '¡Pepita de oro rescatada! +1 crédito',
  avisoTodos: '¡Todo el oro rescatado! +5 créditos',
  objetivos: 'Pepitas de oro',
  exito: '¡La selva está a salvo!',
  reto: 'Rescaté el oro de las minas del sur',
  postes: [2800, 6660, 8805, 18360, 21060, 22260],
  huecos: [
    // Los pozos de agua dorada: se bucea hasta el fondo a buscar la pepita.
    Hueco(2650, 2950, agua: true),
    Hueco(6500, 6820, agua: true),
    Hueco(8650, 8960, agua: true),
    // El riel roto dentro de la mina: se brinca con el carrito.
    Hueco(11900, 12050),
    Hueco(13650, 13800),
    Hueco(15350, 15520),
    Hueco(18200, 18520, agua: true),
    Hueco(20900, 21220, agua: true),
    Hueco(22100, 22420, agua: true),
  ],
  canales: [
    Hueco(2650, 2950, agua: true),
    Hueco(6500, 6820, agua: true),
    Hueco(8650, 8960, agua: true),
    Hueco(18200, 18520, agua: true),
    Hueco(20900, 21220, agua: true),
    Hueco(22100, 22420, agua: true),
  ],
  colinas: [(800, 2200, 150), (4950, 6250, 200), (9100, 10250, 140), (17200, 17950, 110), (21350, 21950, 120), (22560, 23100, 80)],
  mina: (10500, 17000),
  gruas: [(3150, 4750), (18700, 20600)],
  rocasMina: [11350, 12600, 13150, 14300, 14900, 16100, 16600],
  ratas: [650, 1150, 1950, 2500, 3500, 3900, 4300, 4650, 5450, 6150, 7300, 7950, 8400, 9200, 9700, 10200, 17500, 17900, 18900, 19200, 19700, 20150, 20500, 21550, 21800, 22800, 23150],
  ratasArbol: [1450, 5300, 5900, 9500, 21650],
  ratasMina: [11700, 12350, 13400, 14050, 14650, 15850, 16350],
  campamentos: [300, 2350, 7650, 17700, 22850],
  plataformas: [
    // Los bancos de la mina a cielo abierto: escalones de tierra.
    Plataforma('banco', 7100, -110, 260),
    Plataforma('banco', 7480, -205, 240),
    Plataforma('banco', 7850, -115, 260),
    Plataforma('banco', 8250, -190, 200),
    Plataforma('tabla', 3700, -150, 160),
    Plataforma('tabla', 19650, -160, 170),
  ],
  escalones: [],
  arboles: [480, 1450, 3000, 5300, 5900, 9500, 17700, 21650, 23000],
  monos: [3000, 17700],
  guacamayas: [(1300, -380), (4200, -400), (6000, -420), (8000, -380), (19300, -400), (21800, -390)],
  dorados: [(13700, -260)],
  fondo: [],
  cielo: [(0, 0x2a78d8, 0x78c0f0, 0xffe0a0), (1e9, 0x2a78d8, 0x78c0f0, 0xffe0a0)],
  suelos: [(1e9, 'tierra')],
);

/// Mundo 13: el basurero, en San Fernando de Apure. Se entra junto al puente sobre el río y se
/// cruza toda la ciudad por la calle, a la par del camión del aseo, botando las bolsas de cada
/// punto. Zamuros, ratones e iguanas en las guayas estorban. Al final, el basurero y su jefe.
const nivel13 = Nivel(
  numero: 13,
  nombre: 'El basurero',
  jefe: 'EL ZAMUROTE',
  mision:
      '¡San Fernando de Apure está desbordada! Hay basura por todos lados y los zamuros tomaron la ciudad. '
      'Ponte los guantes y el tapabocas, sigue al camión del aseo, lánzale las bolsas de cada punto '
      'y vence al Zamurote en el basurero.',
  largo: 25200,
  inicioJefe: 23700,
  finArena: 24950,
  tiempoMeta: 400,
  musica: 'basurero',
  musicaJefe: 'jefe_zamurote',
  puntoJefe: (120, 0),
  vidaJefe: 186,
  vidaFuria: 78,
  avisoInicio: '¡Viene el camión! Lánzale las bolsas',
  avisoObjetivo: '¡Punto limpio! +1 crédito',
  avisoTodos: '¡Toda la ciudad limpia! +5 créditos',
  objetivos: 'Puntos limpios',
  exito: '¡San Fernando está limpia!',
  reto: 'Limpié San Fernando de Apure',
  postes: [1500, 3400, 5300, 7200, 9100, 11000, 12900, 14800, 16700, 18600, 20500, 22300],
  bolsas: [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3],
  huecos: [Hueco(4150, 4300), Hueco(8120, 8280), Hueco(11900, 12060), Hueco(15700, 15870), Hueco(19600, 19770)],
  plataformas: [
    Plataforma('cajab', 2050, -62, 62, solida: true),
    Plataforma('pila', 2500, -56, 130, solida: true),
    Plataforma('basurero', 3800, -96, 190, solida: true),
    Plataforma('cajab', 4600, -62, 62, solida: true),
    Plataforma('cajab', 4662, -124, 62, solida: true),
    Plataforma('cajab', 4662, -62, 62, solida: true),
    Plataforma('toldo', 4800, -140, 210),
    Plataforma('pila', 5900, -56, 130, solida: true),
    Plataforma('basurero', 6450, -96, 190, solida: true),
    Plataforma('toldo', 6720, -140, 210),
    Plataforma('cajab', 7750, -62, 62, solida: true),
    Plataforma('pila', 8550, -56, 130, solida: true),
    Plataforma('banca', 9500, -50, 130),
    Plataforma('cajab', 9950, -62, 62, solida: true),
    Plataforma('basurero', 10350, -96, 190, solida: true),
    Plataforma('pila', 11500, -56, 130, solida: true),
    Plataforma('toldo', 12250, -140, 210),
    Plataforma('cajab', 13350, -62, 62, solida: true),
    Plataforma('cajab', 13412, -62, 62, solida: true),
    Plataforma('cajab', 13412, -124, 62, solida: true),
    Plataforma('pila', 14050, -56, 130, solida: true),
    Plataforma('basurero', 15250, -96, 190, solida: true),
    Plataforma('toldo', 16050, -140, 210),
    Plataforma('pila', 17200, -56, 130, solida: true),
    Plataforma('cajab', 17800, -62, 62, solida: true),
    Plataforma('basurero', 19050, -96, 190, solida: true),
    Plataforma('pila', 20000, -56, 130, solida: true),
    Plataforma('cajab', 21000, -62, 62, solida: true),
    Plataforma('basurero', 21400, -96, 190, solida: true),
    Plataforma('toldo', 21650, -140, 210),
    Plataforma('pila', 22800, -56, 130, solida: true),
  ],
  escalones: [],
  arboles: [],
  ratones: [
    1000, 1850, 2300, 2420, 2900, 3100, 3650, 4450, 4550, 5150, 5700, 5800, 6250, 6900, 7050, 7550, 7650, 8450, 8800, 9350, //
    9750, 9850, 10700, 10800, 11300, 11700, 11800, 12700, 12800, 13250, 13800, 13900, 14500, 14600, 15550, 16000, 16450, //
    17000, 17100, 17600, 18200, 18300, 18900, 19350, 19450, 20250, 20350, 20900, 21250, 21900, 22050, 22600, 22700, 23100, 23250,
  ],
  zamuros: [2300, 4700, 6900, 9400, 11400, 14200, 16400, 18900, 21200, 22900],
  iguanasGuaya: [1900, 3650, 5600, 7900, 8700, 10200, 12450, 13600, 15100, 17400, 18000, 19900, 21700, 22500],
  dorados: [(6545, -300)],
  zonas: [
    (2700, 'puente'), (5000, 'fuente'), (7300, 'camejo'), (9800, 'plaza'), (12300, 'palacio'), (14700, 'musica'), //
    (17000, 'esquina'), (19000, 'mujer'), (21300, 'museo'), (23300, 'barrio'), (1e9, 'basurero'),
  ],
  fondo: [],
  cielo: [
    (0, 0x2a7ad8, 0x7cc0f0, 0xffe8b8),
    (12000, 0x3a84d0, 0x90c4e4, 0xffe0a0),
    (20500, 0x5a80b0, 0xb0b8b8, 0xf4c888),
    (24000, 0x6a6a80, 0xb89a80, 0xf0a860),
  ],
  suelos: [(1e9, 'calle')],
);

/// Mundo 14: la persecución, en Barquisimeto. Tres ratas en moto roban una moto y un teléfono:
/// se las persigue en la patrulla por las calles y hay que chocar a cada una tres veces. No hay jefe.
const nivel14 = Nivel(
  numero: 14,
  nombre: 'La persecución',
  jefe: 'LAS RATAS MOTORIZADAS',
  mision:
      'Tres ratas motorizadas han tomado lo que no es suyo y se han dado a la fuga por la ciudad. '
      '¡Persíguelas y atrápalas para devolver la paz a Barquisimeto! Choca a cada una tres veces con la patrulla.',
  largo: 105000,
  inicioJefe: 1e9,
  finArena: 1e9,
  tiempoMeta: 300,
  musica: 'persecucion',
  musicaJefe: 'persecucion',
  avisoInicio: '¡Las ratas se llevan una moto y un teléfono!',
  avisoObjetivo: '¡Rata capturada! +1 crédito',
  avisoTodos: '¡Las tres ratas presas! +5 créditos',
  objetivos: 'Ratas capturadas',
  exito: '¡Barquisimeto está segura!',
  reto: 'Atrapé a las tres ratas motorizadas de Barquisimeto',
  ciudad: barquisimeto,
  postes: [1, 2, 3],
  plataformas: [],
  escalones: [],
  arboles: [],
  fondo: [],
  cielo: [(0, 0x2a86dc, 0x84c4f0, 0xfbe8c4), (1e9, 0x2a86dc, 0x84c4f0, 0xfbe8c4)],
  suelos: [(1e9, 'calle')],
);
