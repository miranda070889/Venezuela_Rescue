/// Las fichas de los boxeadores: cómo son (rostro y cuerpo) y cómo pelean. Para agregar otro basta
/// con otra ficha aquí.
library;

import 'dart:math';

/// redonda: lomo casi recto y punta en bola; perfilada: más salida, con lomo y la punta levantada.
enum Nariz { comun, redonda, perfilada }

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
    required this.orejas,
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
  final double orejas;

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
  final Rostro rostro;

  /// Escala del cuerpo frente a uno de 1,75 m.
  double get escala => estatura / 1.75;

  /// Metros por segundo moviéndose por el ring: el más bajo es más ágil; el más grande, más lento.
  double get piernas => 2.35 * agilidad * pow(1.75 / estatura, 1.15);

  /// Altura de los ojos, del mentón y del estómago en guardia (un poco agachado).
  double get ojos => estatura * .895 - joroba * .07;
  double get estomago => estatura * .63;

  /// Hasta dónde llega un golpe recto, de su centro a la cara del otro.
  double get alcance => estatura * .60;
}

const peleadores = [
  Peleador(
    id: 'joseluis',
    nombre: 'José Luis',
    nacio: (1989, 8, 7),
    porras: ['José Luis te amo', '¡Arriba Carúpano!', '¡José campeón!'],
    estatura: 1.60,
    peso: 'Medio',
    estilo: 'Pega duro de cerca y se mueve rápido',
    piel: 0xffe3ab82,
    cuerpo: 1.10,
    musculo: .48,
    lleno: .80,
    cuello: 1.14,
    fuerza: 1.14,
    velocidad: 1.10,
    aguante: 1.06,
    defensa: 1.08,
    rostro: Rostro(
      ancho: 1.09,
      alto: 1.0,
      mejillas: .98,
      quijada: .30,
      ojoCae: .0006,
      narizBola: 1,
      perfil: Nariz.redonda,
      perilla: 1,
      entradas: 1,
      fino: true,
      menton: .40,
      narizAncho: 1.20,
      narizLargo: 1.04,
      ojoAncho: 1.07,
      ojoAlto: 1.04,
      cejaGruesa: 1.26,
      cejaCurva: .42,
      labios: 1.22,
      bocaAncha: 1.02,
      barba: .16,
      pelo: 0xff171210,
      peloAlto: .002,
      linea: .068,
      ondas: 0,
      orejas: 1.10,
      iris: 0xff1c100a,
    ),
  ),
  Peleador(
    id: 'yovanny',
    nombre: 'Yovanny',
    nacio: (1999, 3, 26),
    porras: ['¡Vamos mi we!', '¡Mi we campeón!'],
    estatura: 1.85,
    peso: 'Medio',
    estilo: 'Brazos largos: pega desde lejos',
    piel: 0xffd39d78,
    cuerpo: .90,
    musculo: .74,
    lleno: 0,
    cuello: .94,
    fuerza: 1,
    velocidad: 1,
    aguante: 1,
    defensa: 1,
    zurdo: true,
    axilas: true,
    rostro: Rostro(
      ancho: 1.02,
      alto: 1.04,
      mejillas: .42,
      quijada: .74,
      menton: .78,
      chiva: 1,
      narizBola: .25,
      perfil: Nariz.perfilada,
      fino: true,
      narizAncho: 1.10,
      narizLargo: 1.05,
      ojoAncho: 1.04,
      ojoAlto: .86,
      ojoCae: .0008,
      cejaGruesa: 1.42,
      cejaCurva: .10,
      cejaBaja: .0022,
      labios: 1.36,
      bocaAncha: 1.04,
      barba: .30,
      pelo: 0xff15110f,
      peloAlto: .015,
      linea: .061,
      entradas: .45,
      ondas: 1,
      orejas: 1.12,
      iris: 0xff22140d,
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
    piel: 0xffecbf9f,
    cuerpo: .88,
    musculo: .60,
    lleno: 0,
    cuello: .93,
    fuerza: 1.04,
    velocidad: .91,
    aguante: 1.20,
    defensa: 1.16,
    contragolpe: 1.75,
    agilidad: .96,
    joroba: .26,
    axilas: true,
    rostro: Rostro(
      ancho: .96,
      alto: 1.06,
      mejillas: .24,
      quijada: .36,
      menton: .55,
      chiva: .20,
      rastrojo: 1,
      narizBola: .30,
      narizAncho: 1.0,
      narizLargo: 1.12,
      ojoAncho: 1.0,
      ojoAlto: .72,
      ojoCae: .0020,
      cejaGruesa: 1.12,
      cejaCurva: .05,
      cejaBaja: .0044,
      labios: .82,
      bocaAncha: .98,
      barba: .46,
      pelo: 0xff14100e,
      peloAlto: .021,
      linea: .063,
      ondas: .25,
      liso: true,
      arrugas: .65,
      orejas: 1.06,
      iris: 0xff2b190f,
    ),
  ),
];

Peleador peleadorDe(String? id) => peleadores.firstWhere((p) => p.id == id, orElse: () => peleadores.first);
