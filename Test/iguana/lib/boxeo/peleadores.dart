/// Las fichas de los boxeadores: cómo son (rostro y cuerpo) y cómo pelean. Para agregar otro basta
/// con otra ficha aquí.
library;

import 'dart:math';

import 'molde_dariana.dart';
import 'molde_joseluis.dart';
import 'molde_yovanny.dart';

/// redonda: lomo casi recto y punta en bola; perfilada: más salida, con lomo y la punta levantada;
/// gruesa: punta ancha y redonda con la base plana.
enum Nariz { comun, redonda, perfilada, gruesa }

/// Una oreja: la mitad de su alto (m), su ancho, cuánto se separa de la cabeza hacia atrás (m por
/// cada metro), el tamaño del lóbulo y cuán pegado va a la cara (0..1), el grueso del borde
/// enrollado, cuánto se recuesta hacia atrás (radianes) y cuánto sobresale arriba, atrás.
class Oreja {
  const Oreja({this.alto = .031, this.ancho = 1, this.abre = .5, this.lobulo = 1, this.pegado = 0, this.borde = 1, this.inclina = .16, this.punta = 0, this.baja = 0, this.atras = 0});
  final double alto, ancho, abre, lobulo, pegado, borde, inclina, punta;

  /// Cuánto más abajo y más atrás va en la cabeza (m).
  final double baja, atras;
}

/// La forma de la cara. Son personajes de juego, parecidos a la persona pero hechos a mano con
/// números: aquí no hay ninguna foto. Medidas en metros; y = 0 a la altura de los ojos.
class Rostro {
  const Rostro({
    required this.ancho,
    required this.alto,
    required this.mejillas,
    required this.quijada,
    required this.menton,
    required this.narizAncho,
    required this.narizLargo,
    required this.ojoAncho,
    required this.ojoAlto,
    required this.cejaGruesa,
    required this.cejaCurva,
    required this.labios,
    required this.bocaAncha,
    required this.barba,
    required this.pelo,
    required this.peloAlto,
    required this.linea,
    required this.ondas,
    this.oreja = const Oreja(),
    this.narizSale = 1,
    this.copete = 0,
    this.mechones = false,
    this.demacrado = 0,
    this.labioArriba = 1,
    this.cejaClara = 0,
    this.ojoCae = 0,
    this.narizBola = 0,
    this.chiva = 0,
    this.rastrojo = 0,
    this.liso = false,
    this.arrugas = 0,
    this.cejaBaja = 0,
    this.perfil = Nariz.comun,
    this.perilla = 0,
    this.entradas = 0,
    this.fino = false,
    this.cejaCorte = false,
    this.cejaTinta = 1,
    this.parpado = 1,
    this.ojeras = 0,
    this.irisClaro = .30,
    this.lunares = const [],
    this.femenino = 0,
    this.trenza = false,
    this.cola = false,
    this.cuenca = 1,
    this.irisGrande = 1,
    this.coronilla = 0,
    this.masAncho = const [],
    this.masFrente = const [],
    this.masAtras = const [],
    this.contorno = const [],
    this.ajustes = const [],
    this.labio,
    this.molde = '',
    this.cabeza = 1,
    this.nuca = 0,
    this.nucaFicha = 0,
    this.craneoFicha = 0,
    this.surco = 1,
    this.frente = 0,
    this.cachetes = 0,
    this.arcos = 0,
    this.cascoJusto = false,
    required this.iris,
  });

  /// Multiplican el ancho y el alto de una cabeza media.
  final double ancho, alto;

  /// Cuánto llenan las mejillas (0..1), cuán marcada es la quijada (0..1) y el mentón (0..1).
  final double mejillas, quijada, menton;
  final double narizAncho, narizLargo, ojoAncho, ojoAlto, cejaGruesa, cejaCurva, labios, bocaAncha;

  /// Sombra de barba (0..1).
  final double barba;
  final int pelo;

  /// Cuánto levanta el pelo (m), dónde empieza en la frente (m) y si es ondulado (0..1).
  final double peloAlto, linea, ondas;
  final Oreja oreja;

  /// Cuánto más sale la nariz de perfil (1: lo normal).
  final double narizSale;

  /// Cuánto más levanta el pelo adelante, en el medio (m), y si se peina en mechones que se juntan
  /// en la punta.
  final double copete;
  final bool mechones;

  /// Mejillas hundidas, sienes marcadas y pómulos salidos (0..1).
  final double demacrado;

  /// El grueso del labio de arriba frente al de abajo, y cuánto se aclaran las cejas (0..1).
  final double labioArriba, cejaClara;

  /// Cuánto baja la esquina de afuera del ojo (m).
  final double ojoCae;

  /// Punta de la nariz redonda (0..1).
  final double narizBola;

  /// Barba de verdad en el mentón y el filo de la quijada (0..1).
  final double chiva;

  /// Barba de unos días: pelitos cortos y ralos en el bigote, el mentón y la quijada (0..1).
  final double rastrojo;

  /// Pelo lacio peinado hacia adelante y de lado, que cae sobre la frente (si no, hacia arriba).
  final bool liso;

  /// Las líneas de la edad (0..1) y cuánto bajan las cejas hacia los ojos (m).
  final double arrugas, cejaBaja;

  /// El perfil de la nariz, trazado punto por punto (ver FormaCabeza).
  final Nariz perfil;

  /// Barbita corta solo en el borde del mentón (0..1) y entradas del pelo en la frente (0..1).
  final double perilla, entradas;

  /// Cejas, ojos y boca dibujados con más detalle.
  final bool fino;

  /// La rayita en la ceja izquierda, y cuán oscuras y tupidas son las cejas (1: negras).
  final bool cejaCorte;
  final double cejaTinta;

  /// Cuánto se ve el párpado de arriba, cuánto se marcan las ojeras y cuán claro es el iris (0..1).
  final double parpado, ojeras, irisClaro;

  /// Dónde tiene lunares (m; x positiva: su derecha).
  final List<(double, double)> lunares;

  /// Rasgos de mujer (0..1): quijada y ceja más suaves, pestañas largas, labios y mejillas con color.
  final double femenino;

  /// Pelo recogido hacia atrás, con un mechón suelto a cada lado de la cara y una trenza sobre el hombro.
  final bool trenza;

  /// Cuán hundidos y oscuros se ven los ojos (1: lo normal).
  final double cuenca;

  /// El tamaño del iris (1: lo normal).
  final double irisGrande;

  /// Cuánto más alta es la coronilla (m).
  final double coronilla;

  /// Cuánto se sale de la cabeza media, medido en sus fotos: (altura, proporción) a los lados,
  /// adelante y atrás.
  final List<(double, double)> masAncho, masFrente, masAtras;

  /// La raya del pelo, medida: (grados desde la nariz, altura). Vacía: la común.
  final List<(double, double)> contorno;

  /// Cada rasgo corrido a su sitio de verdad (x positiva: su derecha): (x, y) de la cara media y
  /// cuánto empuja hacia su derecha, arriba y adelante, todo en milímetros.
  final List<(double, double, double, double, double)> ajustes;

  /// El color de los labios (null: sale del de la piel).
  final int? labio;

  /// La forma de la piel sacada de un modelo 3D (ver FormaCabeza). Vacío: la que dan los números de arriba.
  final String molde;

  /// Cuánto más grande es su cabeza que la que le toca por estatura.
  final double cabeza;

  /// El radio de la nuca donde nace el cuello (m), para que el cráneo se meta en curva (0: la del molde). [nucaFicha]: en la
  /// pantalla de escoger, que lo mira de cerca y de medio lado.
  final double nuca, nucaFicha;

  /// Cuánto más redondo y salido va el cráneo por detrás en la pantalla de escoger (.1: un 10 %).
  final double craneoFicha;

  /// Con [trenza]: en vez de trenzado, suelto en una cola lisa que cae por la espalda, sin raya ni mechones.
  final bool cola;

  /// Cuánto se marca el surco de la nariz a la boca (1: normal).
  final double surco;

  /// Cuánto más redonda y salida es la frente arriba, de perfil (m).
  final double frente;

  /// Cuánto se redondean los cachetes hacia afuera, y cuánto sobresale el hueso de encima de las cejas (m).
  final double cachetes, arcos;

  /// El cabezal se arma sobre la forma del molde, no sobre la cabeza media.
  final bool cascoJusto;
  final int iris;
}

class Peleador {
  const Peleador({
    required this.id,
    required this.nombre,
    required this.nacio,
    required this.estatura,
    required this.peso,
    required this.estilo,
    required this.piel,
    required this.cuerpo,
    required this.musculo,
    required this.lleno,
    required this.cuello,
    required this.fuerza,
    required this.velocidad,
    required this.aguante,
    required this.defensa,
    this.contragolpe = 1.4,
    this.agilidad = 1,
    this.joroba = 0,
    this.zurdo = false,
    this.porras = const [],
    this.axilas = false,
    this.velloPecho = 0,
    this.velloPiernas = 0,
    this.largoShort = 1,
    this.mujer = false,
    this.brazos = 1,
    this.muslos = 1,
    this.gluteos = 0,
    this.barriga = 0,
    this.lema = '',
    required this.rostro,
  });
  final String id, nombre, peso, estilo;

  /// Año, mes y día. Solo para la cuenta de la edad: la fecha no se muestra.
  final (int, int, int) nacio;
  int get edad => edadEl(DateTime.now());
  int edadEl(DateTime hoy) {
    final (a, m, d) = nacio;
    return hoy.year - a - (hoy.month < m || (hoy.month == m && hoy.day < d) ? 1 : 0);
  }

  /// Metros.
  final double estatura;
  final int piel;

  /// Ancho del cuerpo (1: medio), cuánto se marcan los músculos (0..1) y grosor del cuello.
  final double cuerpo, musculo, cuello;

  /// 0: delgado; 1: de contextura llena (barriga, costados y brazos más gruesos).
  final double lleno;

  /// Multiplican el daño, la rapidez de las manos y los pies, la energía y lo que resiste.
  final double fuerza, velocidad, aguante, defensa;

  /// Cuánto más pega justo después de esquivar, y cuán ligeras son sus piernas para su estatura.
  final double contragolpe, agilidad;

  /// Cuánto se encorva la espalda (radianes).
  final double joroba;

  /// Su mano fuerte es la izquierda: con ella tira el volado.
  final bool zurdo;

  /// Lo que dicen las pancartas de su gente.
  final List<String> porras;

  /// Con vello en las axilas: se ve al levantar los brazos.
  final bool axilas;

  /// Cuánto vello tiene en el pecho (0..1). Va en la piel: hay que hornearla si cambia.
  final double velloPecho;

  /// Cuánto vello tiene en las piernas (0..1). Se pinta al vestirlo: no hay que hornear nada.
  final double velloPiernas;

  /// Cuánto mide la pierna de su short (1: lo normal; menos, más corto).
  final double largoShort;

  /// Cuerpo de mujer. Pelea con camiseta de manga larga, del color de su short, y el short ajustado.
  final bool mujer;

  /// Cuánto más gruesos son sus brazos, del hombro al codo (1: lo normal).
  final double brazos;

  /// Lo mismo con sus piernas, y cuánto más salen los glúteos y la barriga (m).
  final double muslos, gluteos, barriga;

  /// Lo que dice la faja de su uniforme (vacío: su nombre).
  final String lema;
  final Rostro rostro;

  /// Escala del cuerpo frente a uno de 1,75 m.
  double get escala => estatura / 1.75;

  /// Metros por segundo moviéndose por el ring: el más bajo es más ágil; el más grande, más lento.
  double get piernas => 2.35 * agilidad * pow(1.75 / estatura, 1.15);

  /// Altura de los ojos, del mentón y del estómago en guardia (un poco agachado).
  double get ojos => estatura * .895 - joroba * .07;
  double get estomago => estatura * .63;

  /// Hasta dónde llega un golpe recto, de su centro a la cara del otro. El más alto llega más lejos,
  /// pero solo un poquito (2 cm entre el más alto y el más bajo): con más, ganaba casi todas las peleas.
  /// El más bajo lo compensa dando un pasito al pegar (ver Animador).
  double get alcance => 1.05 + (estatura - 1.75) * .08;
}

const peleadores = [
  Peleador(
    id: 'joseluis',
    nombre: 'José Luis',
    nacio: (1989, 8, 7),
    porras: ['José Luis te amo', '¡Arriba Carúpano!', '¡José campeón!'],
    estatura: 1.66,
    peso: 'Medio',
    estilo: 'Pega duro de cerca y se mueve rápido',
    piel: 0xffdba681,
    cuerpo: 1.10,
    musculo: .48,
    lleno: .80,
    cuello: 1.14,
    fuerza: 1.08,
    velocidad: 1.10,
    aguante: 1.06,
    defensa: .98,
    velloPiernas: .5,
    rostro: Rostro(
      ancho: 1.09,
      alto: 1.0,
      mejillas: .98,
      quijada: .42,
      ojoCae: .0022,
      narizBola: 1,
      perfil: Nariz.gruesa,
      perilla: 1,
      entradas: 1,
      fino: true,
      menton: 0,
      narizAncho: .97,
      narizLargo: .946,
      ojoAncho: .99,
      ojoAlto: .93,
      cejaGruesa: 1.62,
      cejaCurva: 0,
      labios: 1.12,
      bocaAncha: .86,
      barba: 0,
      pelo: 0xff151416,
      peloAlto: .002,
      linea: .068,
      ondas: 0,
      oreja: Oreja(alto: .0315, ancho: 1.02, abre: .42, lobulo: .92, pegado: .8, borde: 1.15, inclina: .12, baja: .0036, atras: .0070),
      cejaBaja: .0016,
      cejaTinta: .50,
      cejaClara: .62,
      parpado: 1.5,
      ojeras: .2,
      irisClaro: .06,
      cuenca: .45,
      irisGrande: 1.10,
      coronilla: 0.0056,
      labio: 0xffbd7f74,
      masAncho: [(-0.118, -0.123), (-0.100, -0.143), (-0.085, -0.192), (-0.070, -0.179), (-0.050, -0.124), (-0.025, -0.058), (0.000, -0.050), (0.030, -0.081), (0.060, -0.133), (0.085, -0.150), (0.105, -0.122)],
      masFrente: [(-0.110, -0.120), (-0.097, -0.125), (-0.082, -0.075), (-0.064, -0.073), (-0.020, -0.073), (0.015, -0.066), (0.040, -0.024), (0.065, -0.056), (0.090, -0.130), (0.105, -0.155)],
      masAtras: [(-0.060, 0.196), (-0.030, 0.239), (0.000, 0.201), (0.030, 0.175), (0.060, 0.154), (0.085, 0.212), (0.105, 0.226)],
      contorno: [(0.0, .0690), (18.0, .0685), (32.0, .0660), (42.0, .0605), (49.0, .0530), (53.0, .0440), (57.0, .0350), (61.0, .0290), (67.0, .0230), (73.0, .0140), (77.0, .0), (80.0, -.0040), (84.0, -.0010), (89.0, .0050), (95.0, .0100), (103.0, .0030), (111.0, -.0110), (115.0, -.0250), (120.0, -.0430), (126.0, -.0590), (134.0, -.0680), (152.0, -.0725), (180.0, -.0740)],
      ajustes: [(46.3, -1.0, -0.6, 0.5, 0.2), (-46.3, -1.0, 0.3, 0.2, 0.2), (16.7, -1.2, -0.4, -0.4, 0.9), (-16.7, -1.2, 0.2, -0.1, 0.9), (18.0, -37.0, -0.3, 0.5, -1.8), (-18.0, -37.0, 0.4, 0.9, -1.7), (0.0, -35.0, -0.2, 0.2, 1.7), (0.0, -44.0, 0.4, 0.9, -1.0), (0.0, -59.8, -0.1, -0.5, 1.8), (21.1, -66.2, -0.0, -0.1, -1.8), (-21.1, -66.2, 0.1, -0.2, -1.7), (0.0, -76.5, -0.4, 3.3, 2.7), (31.0, 18.5, -1.1, 0.2, -0.1), (-31.0, 18.5, 1.1, 0.1, -0.1), (0.0, 11.0, 0.1, -2.9, 1.4), (0.0, -82.5, 0.2, -3.0, -1.5)],
      iris: 0xff1c100a,
      molde: moldeJoseluis,
      cabeza: 1.10,
      nuca: .069,
      surco: .4,
      cascoJusto: true,
    ),
  ),
  Peleador(
    id: 'yovanny',
    nombre: 'Yovanny',
    nacio: (1999, 3, 26),
    porras: ['¡Viga mi wee!', '¡Vamos mi we!', '¡Mi we campeón!'],
    estatura: 1.85,
    peso: 'Medio',
    estilo: 'Brazos largos: pega desde lejos',
    piel: 0xffd0a284,
    cuerpo: .90,
    musculo: .74,
    lleno: 0,
    cuello: .94,
    fuerza: 1.03,
    velocidad: 1,
    aguante: 1,
    defensa: 1.07,
    zurdo: true,
    axilas: true,
    velloPecho: .5,
    velloPiernas: .5,
    largoShort: .6075,
    rostro: Rostro(
      ancho: 1.0,
      alto: 1.0,
      mejillas: .55,
      quijada: .74,
      menton: .5,
      chiva: 1,
      narizBola: 1,
      perfil: Nariz.gruesa,
      fino: true,
      narizAncho: 1.13,
      narizLargo: .946,
      narizSale: 1.06,
      ojoAncho: .82,
      ojoAlto: .86,
      ojoCae: .0004,
      cejaGruesa: 1.65,
      cejaTinta: 1.45,
      cejaCurva: -1,
      cejaBaja: .0018,
      labios: 1.35,
      bocaAncha: 1.05,
      barba: .30,
      pelo: 0xff121113,
      peloAlto: .009,
      copete: .011,
      linea: .061,
      entradas: .45,
      ondas: .7,
      oreja: Oreja(alto: .0306, ancho: .88, abre: .74, lobulo: 1.06, borde: .85, inclina: .12, punta: .04, baja: .0046, atras: -.0010),
      cejaCorte: true,
      ojeras: .3,
      irisClaro: .12,
      cuenca: .8,
      coronilla: -.0080,
      parpado: 1.5,
      irisGrande: 1.16,
      labio: 0xffb9796f,
      contorno: [(0.0, .0635), (16.0, .0630), (30.0, .0608), (42.0, .0572), (50.0, .0520), (56.0, .0450), (59.0, .0385), (61.5, .0290), (65.0, .0205), (69.0, .0090), (72.0, -.0120), (75.0, -.0300), (78.0, -.0160), (82.0, .0070), (89.0, .0170), (102.0, .0110), (112.0, -.0040), (119.0, -.0230), (125.0, -.0460), (133.0, -.0600), (150.0, -.0660), (180.0, -.0740)],
      masAncho: [(-0.118, -0.082), (-0.100, -0.077), (-0.085, -0.032), (-0.070, -0.027), (-0.050, -0.010), (-0.025, -0.007), (0.000, -0.018), (0.030, -0.048), (0.060, -0.066), (0.085, -0.095), (0.100, -0.170), (0.112, -0.240)],
      masFrente: [(-0.020, 0.220), (0.015, 0.256), (0.040, 0.238), (0.065, 0.265), (0.090, 0.370), (0.105, 0.300)],
      masAtras: [(-0.060, -0.188), (-0.030, -0.222), (0.000, -0.205), (0.030, -0.199), (0.060, -0.234), (0.085, -0.262), (0.105, -0.198)],
      ajustes: [(46.3, -1.0, 1.0, 1.7, -1.9), (-46.3, -1.0, -1.0, 1.8, -1.9), (16.7, -1.2, -0.8, 0.5, -0.2), (-16.7, -1.2, 1.1, 0.6, -0.2), (21.0, -37.0, -0.9, 1.5, 0.1), (-21.0, -37.0, 0.7, 1.4, 0.1), (0.0, -35.0, 0.1, 3.3, 0.7), (0.0, -44.0, 0.1, 0.2, -2.4), (0.0, -59.8, -0.3, 0.8, 1.6), (25.7, -66.2, -0.5, -0.5, -1.6), (-25.7, -66.2, 0.3, -0.5, -1.7), (0.0, -79.2, -0.1, 0.2, 5.3), (0.0, -108.5, 0.5, -5.2, 1.1), (31.0, 18.5, 1.1, -1.2, 0.0), (-31.0, 18.5, -0.6, -1.1, 0.0), (0.0, 11.0, -0.0, -1.1, 0.9), (0.0, -85.0, -0.0, 0.6, -3.9)],
      iris: 0xff22140d,
      molde: moldeYovanny,
      nucaFicha: .058,
      craneoFicha: .20,
    ),
  ),
  Peleador(
    id: 'arnaldo',
    nombre: 'Arnaldo',
    nacio: (1982, 5, 10),
    porras: ['¡Vamos Arnaldito!', '¡Tú puedes, Arnaldo!'],
    estatura: 1.84,
    peso: 'Medio',
    estilo: 'Veterano: aguanta todo y contragolpea',
    piel: 0xffe3b08c,
    cuerpo: .88,
    musculo: .60,
    lleno: 0,
    cuello: .93,
    fuerza: 1.01,
    velocidad: .91,
    aguante: 1.11,
    defensa: 1.07,
    contragolpe: 1.6,
    agilidad: .96,
    joroba: .26,
    axilas: true,
    rostro: Rostro(
      ancho: .97,
      alto: 1.06,
      mejillas: 0,
      demacrado: 1,
      quijada: .22,
      menton: .55,
      fino: true,
      rastrojo: 1,
      narizBola: .30,
      narizAncho: 1.0,
      narizLargo: 1.16,
      ojoAncho: .93,
      ojoAlto: .90,
      ojoCae: .0010,
      cejaGruesa: 1.05,
      cejaCurva: .05,
      cejaBaja: .0034,
      labios: .92,
      bocaAncha: .95,
      barba: .46,
      pelo: 0xff121114,
      peloAlto: .021,
      linea: .063,
      ondas: .25,
      liso: true,
      arrugas: .62,
      oreja: Oreja(alto: .0318, ancho: 1.04, abre: .60, lobulo: .96, borde: 1.05, inclina: .16, punta: .07),
      perfil: Nariz.redonda,
      cejaTinta: .75,
      ojeras: .6,
      irisClaro: .42,
      iris: 0xff2b190f,
    ),
  ),
  Peleador(
    id: 'jesusdaniel',
    nombre: 'Jesús Daniel',
    nacio: (2008, 12, 19), // AJUSTAR: falta su fecha de verdad; por ahora, 18 años.
    porras: ['¡Tú puedes, Chucho!', '¡Dale, Jesús Daniel!'],
    estatura: 1.73,
    peso: 'Medio',
    estilo: 'Joven y veloz: combina sin parar',
    piel: 0xffdaa27c,
    cuerpo: 1.0,
    musculo: .86,
    lleno: 0,
    cuello: 1.0,
    fuerza: 1,
    velocidad: 1.08,
    aguante: 1.06,
    defensa: 1.04,
    rostro: Rostro(
      ancho: 1.0,
      alto: 1.02,
      mejillas: .74,
      quijada: .40,
      menton: .55,
      fino: true,
      rastrojo: .14,
      narizAncho: 1.06,
      narizLargo: 1.03,
      perfil: Nariz.redonda,
      ojoAncho: .95,
      ojoAlto: .92,
      ojoCae: -.0006,
      cejaGruesa: 1.22,
      cejaCurva: .50,
      cejaBaja: .0004,
      cejaTinta: .56,
      cejaClara: .45,
      labios: 1.0,
      labioArriba: .70,
      bocaAncha: .90,
      barba: .0,
      pelo: 0xff33221a,
      peloAlto: .023,
      linea: .068,
      entradas: .35,
      ondas: .75,
      mechones: true,
      oreja: Oreja(alto: .0300, ancho: .98, abre: .54, lobulo: .92, pegado: .35, borde: 1, inclina: .20),
      parpado: 1.2,
      irisClaro: .34,
      lunares: [(-.0125, -.0548)],
      iris: 0xff28150d,
    ),
  ),
  Peleador(
    id: 'darianny',
    nombre: 'Darianny Alexandra',
    nacio: (2008, 12, 19), // AJUSTAR: falta su fecha de verdad; por ahora, 18 años.
    porras: ['¡Princesa Mestiza!', '¡Vamos, Darianny!'],
    estatura: 1.73,
    peso: 'Medio',
    estilo: 'Joven y veloz: combate con precisión',
    piel: 0xffe6b08e,
    cuerpo: .86,
    musculo: .34,
    lleno: 0,
    cuello: .78,
    fuerza: 1,
    velocidad: 1.08,
    aguante: 1.06,
    defensa: 1.04,
    mujer: true,
    lema: 'Princesa Mestiza',
    rostro: Rostro(
      ancho: .94,
      alto: 1.0,
      mejillas: .62,
      quijada: 0,
      menton: .34,
      femenino: 1,
      trenza: true,
      fino: true,
      narizAncho: .68,
      narizLargo: .90,
      narizSale: .72,
      perfil: Nariz.perfilada,
      ojoAncho: 1.10,
      ojoAlto: 1.0,
      ojoCae: -.0010,
      cejaGruesa: .74,
      cejaCurva: .95,
      cejaBaja: .0016,
      cejaTinta: .80,
      cejaClara: .20,
      labios: 1.16,
      labioArriba: 1.05,
      bocaAncha: .78,
      barba: 0,
      pelo: 0xff5c3320,
      peloAlto: .006,
      linea: .071,
      ondas: 0,
      oreja: Oreja(alto: .0270, ancho: .94, abre: .36, lobulo: .86, pegado: .5, borde: .9, inclina: .16),
      parpado: 1.3,
      irisClaro: .34,
      iris: 0xff4a4234,
    ),
  ),
  Peleador(
    id: 'dariana',
    nombre: 'Dariana',
    nacio: (1990, 11, 29),
    porras: ['¡Vamos, Dariana!', '¡Dariana campeona!'],
    estatura: 1.64,
    peso: 'Medio',
    estilo: 'Firme y paciente: no afloja nunca',
    piel: 0xffdfab88,
    cuerpo: 1.13,
    musculo: .25,
    lleno: 1.25,
    cuello: 1.16,
    fuerza: 1.04,
    velocidad: 1.06,
    aguante: 1.08,
    defensa: 1.02,
    mujer: true,
    brazos: 1.12,
    muslos: 1.10,
    gluteos: .018,
    barriga: .024,
    rostro: Rostro(
      ancho: 1.0,
      alto: 1.0,
      mejillas: .95,
      quijada: .1,
      menton: .2,
      femenino: 1,
      trenza: true,
      cola: true,
      fino: true,
      narizAncho: 1.04,
      narizLargo: .946,
      narizBola: 1,
      perfil: Nariz.gruesa,
      ojoAncho: .84,
      ojoAlto: .75,
      cejaGruesa: .95,
      cejaCurva: .2,
      cejaTinta: .85,
      cejaClara: .30,
      labios: 1.12,
      labioArriba: .70,
      bocaAncha: .92,
      barba: 0,
      pelo: 0xff141113,
      peloAlto: .007,
      linea: .083,
      ondas: 0,
      oreja: Oreja(alto: .0290, ancho: .96, abre: .40, lobulo: .95, pegado: .5, borde: .95, inclina: .16),
      parpado: 1.4,
      irisClaro: .10,
      irisGrande: 1.0,
      cuenca: .55,
      surco: 2.0,
      frente: .0036,
      cachetes: .0052,
      arcos: .0024,
      arrugas: .20,
      ojeras: .45,
      labio: 0xffc4636a,
      iris: 0xff24150e,
      masAncho: [(-.140, .0), (-.118, .12), (-.102, .37), (-.088, .41), (-.067, .31), (-.045, .20), (-.020, .10), (.010, .05), (.040, .04), (.105, .04)],
      lunares: [(.0270, -.0490)],
      ajustes: [(31.0, .0, -2.8, .0, .0), (-31.0, .0, 2.8, .0, .0), (31.0, 18.5, -3.0, .0, .0), (-31.0, 18.5, 3.0, .0, .0)],
      masAtras: [(-.050, .0), (-.015, .06), (.040, .10), (.085, .06), (.115, .0)],
      molde: moldeDariana,
      cabeza: 1.06,
    ),
  ),
];

Peleador peleadorDe(String? id) => peleadores.firstWhere((p) => p.id == id, orElse: () => peleadores.first);
