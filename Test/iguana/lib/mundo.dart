import 'dart:math';

import 'mascotas.dart';
import 'niveles.dart';
import 'poderes.dart';
import 'superpoderes.dart';

export 'niveles.dart';
export 'poderes.dart';
export 'superpoderes.dart';

part 'mundo_vuelo.dart';
part 'mundo_mar.dart';
part 'mundo_lago.dart';
part 'mundo_zoo.dart';
part 'mundo_carrera.dart';
part 'mundo_huida.dart';
part 'mundo_medanos.dart';
part 'mundo_minas.dart';
part 'mundo_basurero.dart';
part 'mundo_persecucion.dart';

/// Reglas del juego, sin nada gráfico. Suelo en y = 0; hacia arriba es negativo.
const vidaJefe = 60, vidaFuria = 28;

/// Altura del jugador de pie y agachado.
const altoDePie = 108.0, altoAgachado = 70.0;

/// Escudo: segundos que cubre y segundos que tarda en volver a estar listo.
const duraEscudo = 3.0, esperaEscudo = 7.0;

/// Escalones de luz de la jefa: segundos que aguantan y segundos que tardan en volver.
const duraEscalon = 2.0, vuelveEscalon = 5.0;

/// Mundo de la cueva: hondura de los charcos, lo que tarda el jugador en entrar caminando
/// y lo que tarda en aclararse adentro.
const hondoPozo = 30.0, duraEntrada = 2.0, duraAclara = 1.2;

/// Hasta dónde baja la serpiente al atacar: agachado no alcanza.
const ySerpiente = -205.0, yMordida = -78.0;

/// Estrellas por cómo se completó un nivel (ver [Mundo.estrellas]).
int estrellasPor({required bool gano, required int objetivos, required int totalObjetivos, required int mangos, required int totalMangos}) {
  if (!gano || objetivos <= 0) return 0;
  final faltanObjetivos = totalObjetivos - objetivos, faltanMangos = max(0, totalMangos - mangos);
  if (faltanObjetivos <= 0 && faltanMangos == 0) return 3;
  if (faltanObjetivos < 5 && faltanMangos < 10) return 2;
  return 1;
}

/// Mundo inundado: nivel mínimo del agua, cuánto sube por segundo, con cuánta se pierde,
/// cuánto baja al abrir un desagüe y cuánto sube el mínimo con cada uno (el agua siempre gana terreno).
const aguaMin = 22.0, aguaSube = 3.2, aguaMax = 240.0, aguaBaja = 95.0, aguaPiso = 8.0;

/// Profundidad a la que el jugador se ahoga, y nivel del agua en la pelea con el bagre.
const hondo = 58.0, aguaJefe = 118.0;

/// Inundación: desde qué altura del agua se nada (con menos se camina por la calle) y cuánto
/// se hunde el cuerpo cuando flota en la superficie.
const aguaNado = 95.0, flote = 48.0;

/// Cada cuántos mangos se gana una vida, con cuántas se empieza y hasta cuántas se llega.
const mangosPorVida = 40, vidasInicio = 3, maxVidas = 5;

/// XP al completar un mundo: por terminarlo, por cada objetivo, por cumplirlos todos
/// y por cada segundo que sobre de Nivel.tiempoMeta.
const xpMundo = 100, xpObjetivo = 20, xpTodos = 100, xpSegundo = 1, xpEnemigo = 5;

/// Con menos objetivos cumplidos que estos no se gana XP, aunque se derrote al jefe.
const minObjetivos = 3;

/// Clima del mundo inundado: segundos nublado, segundos con sol y lo que tarda el cambio.
/// Nunca deja de llover.
const duraNublado = 25.0, duraSol = 25.0, duraCambio = 4.0;

/// Mundo del sismo: cada cuánto tiembla, lo que tarda en abrirse la grieta y el ancho del hoyo que queda.
const sismoCada = 15.0, sismoAviso = 2.0, sismoAncho = 150.0;

/// Caminando (corriendo) y agachado.
const veloCamina = 410.0, veloAgachado = 215.0;

/// La bicicleta: velocidad máxima, hacia atrás y agachado.
const veloBici = 530.0, veloAtras = 340.0, veloBiciBajo = 315.0;

/// La avioneta (mundo 5): velocidad de crucero, la más rápida, hacia atrás y la de subir o bajar.
const veloCrucero = 365.0, veloAvion = 650.0, veloReversa = 310.0, veloSube = 440.0;

/// Cuánto cambia la velocidad de la avioneta por segundo: al acelerar y al frenar.
const aceleraAvion = 820.0, frenaAvion = 2600.0;

/// Alturas entre las que vuela (la de las ruedas), y su alto y medio largo para los choques.
const techoVuelo = -470.0, pisoVuelo = -46.0, altoAvion = 58.0, largoAvion = 74.0;

/// El agua: segundos entre una descarga y otra, cuántas apagan un incendio y cuánto cae por segundo.
const esperaAgua = .45, aguaPorIncendio = 3, gravedadAgua = 900.0;

/// Cada incendio: su ancho, la altura de las copas que arden (donde cae el agua) y la de sus llamas.
const anchoIncendio = 300.0, copaIncendio = 120.0, altoLlamas = 175.0;

/// Los árboles de la selva del mundo 5 son más grandes, y las serpientes bajan hasta acá.
const escalaSelva = 1.3, bajaSerpiente = 185.0;

/// Margarita (mundo 6), bajo el agua: velocidad al nadar, de subir y bajar, alto del buzo nadando
/// y hasta dónde se puede subir (la superficie) o bajar (el fondo).
const veloNado = 360.0, veloBucea = 310.0, altoNado = 56.0, techoMar = -540.0, pisoMar = -24.0;

/// Cañones: segundos entre disparos, aviso de la mecha, velocidad de la bala y hasta dónde ven.
const cadaCanon = 3.2, mechaCanon = .8, veloBala = 560.0, alcanceCanon = 1050.0;

/// Tamaño de los cañones respecto a su dibujo: son piezas grandes, de castillo.
const escCanon = 1.6;

/// El lago (mundo 7), en moto de agua: velocidad normal, con turbo y hacia atrás.
const veloMoto = 430.0, veloTurbo = 700.0, veloAtrasMoto = 240.0, veloAbsorbe = 125.0;

/// Salto con el botón, salto en una rampa y lo que tira el agua hacia abajo.
const saltoMoto = 860.0, saltoRampa = 1350.0, gravedadMoto = 2000.0;

/// Alto del niño sobre la moto y medio largo de la moto, para los choques.
const altoMoto = 128.0, largoMoto = 70.0;

/// Rampa flotante: largo y alto de la subida.
const largoRampa = 170.0, altoRampa = 46.0;

/// Mancha de petróleo: ancho y segundos encima para limpiarla toda.
const anchoMancha = 620.0, limpiaMancha = 2.0;

/// Relámpago del Catatumbo: segundos de aviso y lo que dura la descarga.
const avisoRayo = 1.15, duraRayo = .3;

/// Hondura a la que nadan los tiburones, y la del jefe cuando se hunde.
const hondoJefe = 300.0;

/// Lo que dura un tiburón asomado; y la velocidad fija de la moto en el vuelo de una rampa.
const duraAsoma = 1.0, veloVueloRampa = 600.0;

class Entrada {
  bool izq = false, der = false, luz = false;

  /// El botón de salto. Al pulsarlo queda anotado en [saltoPulsado] hasta que el juego lo
  /// atiende: así un toque muy corto (o un cuadro lento) no se pierde.
  bool get salto => _salto;
  bool _salto = false;
  bool saltoPulsado = false;
  set salto(bool v) {
    if (v && !_salto) saltoPulsado = true;
    _salto = v;
  }

  bool arriba = false, abajo = false, escudo = false;

  /// Tocó el botón del superpoder (se atiende una vez y se borra).
  bool superpoder = false;

  /// Tocó el botón de la bolsa (mundo 13): carga o lanza. Se atiende una vez y se borra.
  bool agarra = false;

  /// El botón de turbo (solo en el camión).
  bool turbo = false;

  /// El botón de salto se deslizó hacia arriba: ese salto llega hasta lo más alto.
  bool saltoLargo = false;

  /// Dirección exacta de la linterna (dedo o ratón); null = la deciden las flechas.
  double? angulo;
}

enum Tipo { piso, cable, arbol, planea, jefe, sardina, serpiente, mono, murcielago, zamuro, raton, medusa, tiburon, felino, caiman, guacamaya, tortuga }

enum TipoProy { luz, chispa, piedra, rodante, roca, lanzada, onda, gota, ola, sonido, ladrillo, agua, llama, tornado, bala, nota, barril, rayo, aceite, fruta, rama, veneno, tiro }

class Poste {
  Poste(this.x);
  final double x;
  double progreso = 0, luz = 0;
  bool listo = false;

  /// Segundos desde que se apagó (los incendios del mundo 5) o desde que se liberó el pez (mundo 6).
  double apagado = 0;

  /// Zoológico: los animales que ya volvieron dormidos a esta jaula.
  final dormidos = <String>[];
}

/// Un cañón del castillo mientras se juega: cuánto falta para el disparo y cuánto hace del último.
class Canion {
  Canion(this.c) : reloj = cadaCanon * .6 + c.desfase;
  final Canon c;
  double reloj, fuego = 9;

  /// Está encendida la mecha: va a disparar.
  bool get mecha => reloj < mechaCanon;
}

/// Grieta que abre la jefa al pisotear: primero avisa, luego se abre y al rato se cierra.
/// Un relámpago de la tormenta de truenos: cae del cielo en [x] hasta [y] (el enemigo o el
/// suelo). [t] son los segundos desde que cayó; [ancla] hace que no todos caigan derechos.
class Relampago {
  Relampago(this.x, this.y, this.ancla);
  final double x, y, ancla;
  double t = 0;
  static const dura = .35;
}

class Grieta {
  Grieta(this.x);
  static const aviso = 1.1, dura = 2.6, ancho = 116.0;
  final double x;
  double t = 0;
  double get a => x - ancho / 2;
  double get b => x + ancho / 2;
  bool get abierta => t >= aviso && t < aviso + dura;
}

/// Grieta del sismo: el piso se raja y a los 2 segundos se abre un hoyo que ya no se cierra.
class Derrumbe {
  Derrumbe(this.x, [this.t = 0]);
  final double x;
  double t;
}

/// Guácharo posado en el muro. No es enemigo: se duerme cuando apagan la corneta de su zona.
class Guacharo {
  Guacharo(this.x, this.y, this.corneta);
  final double x, y;
  final Poste corneta;

  /// 0 = despierto y atormentado, 1 = dormido.
  double sueno = 0;
}

class Mango {
  Mango(this.x, this.y, {this.dorado = false});

  /// Se mueve solo con el imán cósmico, que lo trae volando hasta el jugador.
  double x, y;
  final bool dorado;
  bool tomado = false;
}

class Iguana {
  Iguana(this.tipo, this.x, this.y, {this.poste = -1})
    : x0 = x,
      y0 = y,
      vida = switch (tipo) {
        Tipo.jefe => vidaJefe,
        Tipo.sardina || Tipo.serpiente || Tipo.mono || Tipo.murcielago || Tipo.raton || Tipo.guacamaya => 1,
        Tipo.felino || Tipo.caiman => 3,
        _ => 2,
      };
  final Tipo tipo;
  final double x0, y0;
  int poste;

  /// Su número en el nivel (para el duelo en línea); -1 = todavía no se le dio.
  int id = -1;

  /// Duelo: ahora va por el rival (el que tiene más cerca).
  bool alRival = false;

  /// El otro zamuro de la pareja.
  Iguana? par;

  /// Punto hacia donde se lanza (murciélagos).
  double metaX = 0, metaY = 0;
  double x, y, vx = 0, vy = 0, t = 0, reloj = 1.2, golpe = 0, boca = 0;
  int dir = -1, vida;

  /// Puesto dentro de su cardumen (sardinas bajo el agua); saltos seguidos del mandril.
  int orden = 0;

  /// Zoológico: qué animal es ('tigre', 'leon'…) y si es de los que se escaparon de la jaula
  /// de su tramo (hay que dormirlos para poder cerrarla).
  String especie = '';
  bool residente = false;

  /// Ya llegó dormido a su jaula; segundos para volver a esquivar (el mandril) y lo que
  /// hará al caer de su brinco.
  bool guardado = false;
  double esquiva = 0;
  String luego = '';
  bool bajo = false, alta = false, segunda = false;
  String ultimo = '';

  /// Segundos desde que fue derrotada (para la caída); negativo = viva.
  double caida = -1;
  String estado = 'espera';
  bool get viva => caida < 0;
  double altoJefe = 200, largoJefe = 330;
  double get largo => switch (tipo) {
    Tipo.jefe => largoJefe,
    Tipo.sardina => 76,
    Tipo.serpiente => 54,
    Tipo.mono => 76,
    Tipo.murcielago => 84,
    Tipo.zamuro => 96,
    Tipo.raton => 62,
    Tipo.medusa => 70,
    Tipo.tiburon => 170,
    Tipo.felino => 150,
    Tipo.caiman => 170,
    Tipo.guacamaya => 70,
    Tipo.tortuga => 96,
    _ => especie.startsWith('rata') ? 74 : 120,
  };
  double get alto => switch (tipo) {
    Tipo.jefe => altoJefe,
    Tipo.sardina => 30,
    Tipo.serpiente => especie == 'arena' ? 80 : 50,
    Tipo.mono => 78,
    Tipo.murcielago => 46,
    Tipo.zamuro => 44,
    Tipo.raton => 32,
    Tipo.medusa => 96,
    Tipo.tiburon => 76,
    Tipo.felino => 84,
    Tipo.caiman => estado == 'nada' || estado == 'burbujea' ? 56 : 60,
    Tipo.guacamaya => 50,
    Tipo.tortuga => 54,
    _ => especie.startsWith('rata') ? 98 : 62,
  };
}

class Proyectil {
  Proyectil(this.tipo, this.x, this.y, this.vx, this.vy, {this.espera = 0, this.poder});
  TipoProy tipo;

  /// El poder que lo lanzó; null si es de los enemigos.
  final Poder? poder;

  /// Segundos de aviso antes de caer.
  double espera;

  /// Devuelta con el escudo: ahora golpea a las iguanas.
  bool mia = false;

  /// Duelo: disparo del rival (se ve, pero el daño lo cuenta quien disparó), y bala de un
  /// enemigo que el anfitrión ya le mandó al rival.
  /// [enviado]: ya se le mandó al rival del duelo, llegó de él o es de este jugador solo (cañones,
  /// relámpagos, el sismo): no se manda.
  bool ajeno = false, enviado = false;
  double x, y, vx, vy, t = 0;

  /// Segundos desde que cayó el relámpago (después del aviso).
  double vivo = 0;
  bool muerto = false;
  double get radio => switch (tipo) {
    TipoProy.luz => 16,
    TipoProy.chispa => 12,
    TipoProy.piedra => 22,
    TipoProy.rodante => 34,
    TipoProy.roca => 46,
    TipoProy.lanzada => 30,
    TipoProy.onda => 20,
    TipoProy.gota => 14,
    TipoProy.ola => 30,
    TipoProy.sonido => 20,
    TipoProy.ladrillo => 24,
    TipoProy.agua => 16,
    TipoProy.llama => 22,
    TipoProy.tornado => 44,
    TipoProy.bala => 30,
    TipoProy.nota => 16,
    TipoProy.barril => 30,
    TipoProy.rayo => 56,
    TipoProy.aceite => 18,
    TipoProy.fruta => 20,
    TipoProy.rama => 40,
    TipoProy.veneno => 18,
    TipoProy.tiro => 9,
  };
}

/// De quién es un golpe a un enemigo (ver Mundo._golpear).
enum _Quien { yo, rival, red }

class Particula {
  Particula(this.x, this.y, this.vx, this.vy, this.vida, this.color, this.r)
    : total = vida;
  double x, y, vx, vy, vida;
  final double total, r;
  final int color;
}

class Mundo {
  /// [mejoras]: lo comprado con los bombillos. [mangosPrevios]: los acumulados antes de entrar
  /// (solo se muestran: no cuentan para ganar vidas).
  Mundo({this.mejoras = const {}, this.nivel = nivel1, Poder? poder, this.mangosPrevios = 0, String? mascota, String? superpoder})
    : poder = poder ?? poderes.first,
      // En el camión (mundo 9) y en la patrulla (mundo 14) no se usa ningún superpoder.
      superpoder = nivel.ruta == null && nivel.ciudad == null ? superDe(superpoder) : null,
      // En la huida del cóndor se corre solo.
      mascota = nivel.montana == null ? mascota : null {
    corazones = maxCorazones;
    x = puntoX = sueloX = nivel.inicio.$1;
    y = puntoY = nivel.inicio.$2;
    petX = x - 80;
    petY = y;
    if (inundado) agua = aguaMin;
    if (vuelo) {
      // Empieza rodando por la pista; si cae antes del primer incendio, aparece ya en el aire.
      despegue = 0;
      puntoY = -250;
    }
    _crear();
    // Cada enemigo con su número: así los dos jugadores de un duelo saben de cuál se habla.
    // Los que aparecen después (los que llama el jefe) siguen la cuenta.
    for (final (k, i) in iguanas.indexed) {
      i.id = k;
    }
    _proximoId = iguanas.length;
    if (paseo) {
      _avisar('¡Bienvenido a Maracaibo! Camina hasta el muelle del lago');
      avisoT = 4.5;
    } else if (nivel.avisoInicio != null) {
      _avisar(nivel.avisoInicio!);
      avisoT = 4.5;
    }
  }
  final Nivel nivel;
  final Set<String> mejoras;
  final Poder poder;
  final int mangosPrevios;

  /// La mascota que acompaña ('michu', 'tsunami', 'kody', 'drago' o 'fenix'); null = va solo. Nadie la puede herir.
  final String? mascota;
  double petX = 0, petY = 0, petFase = 0, petVelo = 0;
  int petDir = 1;

  /// De 1 a 0 mientras hace su gracia (zarpazo o ladrido), y segundos para repetirla.
  double petAccion = 0, petEspera = 2;

  /// Tsunami está listo para cubrir el próximo golpe.
  bool get guardia => mascota == 'tsunami' && petEspera <= 0;

  /// El Fénix devuelve la vida dos veces por misión: una en el recorrido y otra contra el jefe
  /// final (en la carrera, en el derrumbe). true = todavía no la ha usado.
  bool fenixRuta = true, fenixJefe = true;

  /// El Fénix lo está levantando ([muerto] son los segundos que lleva): de dónde y a dónde.
  bool resucitando = false;
  double _muereX = 0, _muereY = 0, _renaceX = 0, _renaceY = 0;
  int _fenixRafagas = 0;
  double _fenixT = 0;

  /// En la persecución el final es cuando queda un solo motorizado libre.
  bool get _enFinal => enJefe || (carrera?.enRocas ?? false) || persecucion?.libres == 1;

  /// Va manejando, visto desde atrás (mundos 9 y 14): ahí (x, y) es un punto del piso.
  bool get alVolante => carrera != null || persecucion != null;
  bool get fenixListo => mascota == 'fenix' && (_enFinal ? fenixJefe : fenixRuta);

  /// Cuánto va girado el jugador al caer vencido (el Fénix lo levanta derecho).
  double get giroMuerte => resucitando ? 0 : max(0, muerto) * 5;

  /// Segundos que le quedan a la burbuja verde de Tsunami (mientras dure, nada te hace daño).
  double burbuja = 0;

  /// Segundos que se ve el corazón de Kody en el centro de la pantalla, después de sanar.
  double sanado = 0;

  /// El superpoder que lleva (null = ninguno o no se puede en este mundo). Se usa una sola
  /// vez por partida: [superUsado]. [superT] son los segundos que le quedan al efecto.
  final Superpoder? superpoder;
  bool superUsado = false;
  double superT = 0;
  int _regenerado = 0;
  double _rayoT = 0;

  /// Relámpagos de la tormenta que se están viendo: dónde caen y desde cuándo.
  final relampagos = <Relampago>[];

  bool _activo(String id) => superpoder?.id == id && superT > 0;
  bool get invisible => _activo('invisible');
  bool get tormenta => _activo('tormenta');
  bool get imanCosmico => _activo('iman');
  bool get regenerando => _activo('regenera');
  bool get superSalto => _activo('salto');

  /// El super salto solo sirve donde se salta a pie (no en la avioneta, la moto ni buceando).
  bool get _modoSalto => !vuelo && !lago && !buceo && zambullida < 0 && despegue < 0 && entrando < 0 && !(huida?.colgado ?? false) && (huida?.corriendo ?? true);

  /// Se puede usar ahora el superpoder. La tormenta no sirve contra los jefes: queda bloqueada.
  bool get puedeSuper =>
      superpoder != null && !superUsado && muerto < 0 && !gano && entrando < 0 && (superpoder!.id != 'salto' || _modoSalto) && (superpoder!.id != 'tormenta' || !enJefe) && (huida?.corriendo ?? true);

  /// Para el botón: 1 = listo, 0 = ya se usó, de 0 a 1 = no se puede aquí, negativo = activo.
  double get cargaSuper => superT > 0 ? -superT / superpoder!.dura : superUsado ? 0 : puedeSuper ? 1 : .5;
  double get maxCorazones => mejoras.contains('corazon') ? 4 : 3;
  double get _duraEscudo => duraEscudo + (mejoras.contains('escudo') ? 1 : 0);
  final rnd = Random(4);


  final entrada = Entrada();
  late final postes = [for (final x in nivel.postes) Poste(x)];
  /// Los del nivel más los que abren los sismos, en orden.
  late final huecos = [...nivel.huecos];
  late final plataformas = [...nivel.plataformas];
  List<Escalon> get escalones => nivel.escalones;
  List<double> get arboles => nivel.arboles;
  List<double> get apamates => nivel.apamates;
  List<double> get datileras => nivel.datileras;
  double get inicioJefe => nivel.inicioJefe;
  double get finArena => nivel.finArena;

  /// Por escalón: -1 = listo; si no, segundos desde que el jugador lo pisó.
  late final escalonT = [for (final _ in escalones) -1.0];
  bool hayEscalon(int k) => enJefe && escalonT[k] < duraEscalon;

  final grietas = <Grieta>[];
  Grieta? grietaEn(double x) => grietas.where((g) => g.abierta && x > g.a && x < g.b).firstOrNull;

  // El sismo (mundo 4).
  bool get sismo => nivel.sismo;

  /// Segundos desde el último sismo, y lo que se está cayendo.
  double sismoT = 0;
  final derrumbes = <Derrumbe>[];

  /// ¿Se puede abrir un hoyo aquí sin tapar nada importante?
  bool _cabeHoyo(double c) {
    final a = c - sismoAncho / 2, b = c + sismoAncho / 2;
    return a > 500 &&
        (b < inicioJefe - 300 || (a > inicioJefe + 200 && b < finArena - 140)) &&
        (b < puntoX - 260 || a > puntoX + 260) &&
        !huecos.any((h) => b > h.a - 280 && a < h.b + 280) &&
        !postes.any((p) => b > p.x - 170 && a < p.x + 170) &&
        !plataformas.any((p) => p.solida && b > p.x - 110 && a < p.x + p.w + 110);
  }

  /// La tierra se raja cerca de [c]; si no cabe un hoyo, no pasa nada.
  void _rajar(double c, [double t = 0]) {
    for (final d in [0.0, 180, -180, 360, -360, 540, -540]) {
      if (_cabeHoyo(c + d) && !derrumbes.any((o) => (o.x - c - d).abs() < 450)) {
        derrumbes.add(Derrumbe(c + d, t));
        return;
      }
    }
  }

  void _sismo(double dt) {
    for (final d in derrumbes) {
      d.t += dt;
      if (d.t < sismoAviso) continue;
      // Se abre el hoyo, para siempre.
      temblor = max(temblor, .6);
      sonar('derrumbe');
      for (var k = -3; k <= 3; k++) {
        _chispas(d.x + k * 25, -6, 9, k.isEven ? 0xffb8a890 : 0xff6c6258, 380);
      }
      for (final i in iguanas) {
        if (i.tipo == Tipo.raton && i.viva && (i.x - d.x).abs() < sismoAncho / 2 + 20) i.caida = 0;
      }
      huecos
        ..add(Hueco(d.x - sismoAncho / 2, d.x + sismoAncho / 2, grieta: true))
        ..sort((p, q) => p.a.compareTo(q.a));
    }
    derrumbes.removeWhere((d) => d.t >= sismoAviso);
    if (muerto >= 0 || enJefe || gano || x > inicioJefe - 1000) return;
    sismoT += dt;
    if (sismoT < sismoCada) return;
    sismoT = 0;
    temblor = 1.5;
    sonar('sismo');
    _avisar('¡Está temblando! Aléjate de la grieta');
    // Se raja hacia donde va el jugador: hay que frenar o saltar. Y caen rocas del cerro.
    _rajar(max(600, x + (vx * 1.6).clamp(-560.0, 560.0)));
    // Tres rocas: una cerca de donde estará el jugador al caer, y dos sueltas alrededor.
    final orden = [0, 1, 2]..shuffle(rnd);
    for (final (k, d) in [
      (orden[0], (rnd.nextDouble() - .5) * 200),
      (orden[1], (rnd.nextBool() ? 1 : -1) * (180 + rnd.nextDouble() * 280)),
      (orden[2], (rnd.nextDouble() - .5) * 1000),
    ]) {
      final espera = .6 + k * .6;
      // Cae en 1 s más o menos: apunta adonde irá si sigue igual.
      // Cada jugador tiene su sismo: en el duelo estas rocas no se le mandan al rival.
      proyectiles.add(Proyectil(TipoProy.roca, x + vx * (espera + 1) * .85 + d, -780, 0, 0, espera: espera)..enviado = true);
    }
  }

  // El vuelo (mundo 5).
  bool get vuelo => nivel.vuelo;

  /// Segundos rodando por la pista; negativo = ya despegó.
  double despegue = -1;

  /// Segundos para poder soltar agua otra vez.
  double aguaEspera = 0;

  // Margarita (mundo 6).
  bool get margarita => nivel.margarita;

  /// Ya está bajo el agua, y segundos desde que se sumergió.
  bool buceo = false;
  double buceoT = 0;

  /// Segundos entrando caminando al mar; negativo = no está entrando.
  double zambullida = -1;
  late final canones = [for (final c in nivel.canones) Canion(c)];

  // El lago (mundo 7).
  bool get lago => nivel.lago && (montado || nivel.muelle == null);

  /// Ya va en la moto de agua: en el mundo 7 primero se camina por la ciudad hasta el muelle.
  bool montado = false;

  /// Camina por Maracaibo, antes de subirse a la moto.
  bool get paseo => nivel.lago && !lago;

  /// Segundos desde que se subió a la moto (para el fundido de la escena).
  double montadoT = 9;

  /// Los obstáculos del lago: los del nivel y las bases de los cañones.
  late final obstaculosLago = [...nivel.obstaculos];

  /// Segundos para el próximo relámpago del Catatumbo.
  double rayoT = 2;

  /// Relámpagos de fondo del Catatumbo: cuántos van, segundos desde el último y cada cuánto.
  int rayoFondo = 0;
  double rayoFondoT = 0, rayoFondoCada = .95;

  /// La moto va volando de una rampa.
  bool vueloRampa = false;

  // El zoológico (mundo 8).
  bool get zoo => nivel.zoo;

  // Los Médanos de Coro (mundo 11).
  bool get medanos => nivel.medanos;

  // Las minas del sur (mundo 12): las grúas que vienen por la carretera y cuándo sale la próxima.
  bool get minas => nivel.minas;
  final gruas = <Grua>[];
  double gruaT = 0;

  // San Fernando y el basurero (mundo 13): el camión del aseo y las bolsas.
  bool get basurero => nivel.basurero;
  late final camion = CamionAseo(nivel.inicio.$1 - 620);
  final bolsas = <Bolsa>[];

  /// Va parado en el techo del camión.
  bool enTecho = false;

  // El camión de asfalto (mundo 9): la carretera y todo lo que pasa en ella.
  late final Carrera? carrera = nivel.ruta == null ? null : Carrera(nivel.ruta!, rnd);

  // La persecución por Barquisimeto (mundo 14): las calles, los motorizados y el tráfico.
  late final Persecucion? persecucion = nivel.ciudad == null ? null : Persecucion(nivel.ciudad!, rnd);

  // La huida del cóndor (mundo 10): la montaña, los obstáculos, las guayas y el cóndor.
  late final Huida? huida = nivel.montana == null ? null : Huida(nivel.montana!, rnd);

  // La cueva (mundo 1).
  bool get cueva => nivel.cueva;

  /// Ya está adentro, y segundos desde que entró.
  bool dentro = false;
  double dentroT = 0;

  /// Segundos caminando hacia la boca; negativo = no está entrando.
  double entrando = -1;
  final guacharos = <Guacharo>[];

  /// Cruzando el río: ahí los murciélagos no atacan.
  bool get enRio => cueva && huecos.isNotEmpty && x > huecos.first.a - 120 && x < huecos.last.b + 80;

  /// Altura del piso: baja dentro de los charcos y sube con las colinas (mundo 12).
  double pisoEn(double x) {
    if (minas) return -alturaColina(x);
    for (final h in nivel.pozos) {
      if (x > h.a && x < h.b) return hondoPozo * min(1, min(x - h.a, h.b - x) / 60);
    }
    return 0;
  }

  /// Altura a la que hay que estar parado para cumplir el objetivo.
  double yPoste(Poste p) {
    if (inundado) return yValvula;
    if (margarita) return nivel.pecesY[postes.indexOf(p)];
    return cueva ? plataformas.where((q) => q.tipo == 'repisa' && p.x > q.x && p.x < q.x + q.w).firstOrNull?.y ?? 0 : 0;
  }

  /// Qué tanto se oye la bulla donde está el jugador (0 a 1).
  double get bulla {
    var b = 0.0;
    for (final p in postes) {
      if (!p.listo) b = max(b, 1 - (p.x - x).abs() / 1500);
    }
    return .25 + .75 * b;
  }

  /// La música que toca ahora.
  String? get pista => gano
      ? null
      : enJefe
      ? nivel.musicaJefe
      : dentro
      ? (listos < postes.length ? 'bulla' : 'cueva')
      : buceo
      ? 'mar'
      : minas && enMina
      ? 'cueva'
      : nivel.musica;

  // Inundación (mundo 3).
  bool get inundado => nivel.inundado;

  /// 0 = nublado, 1 = sol radiante. Cambia poco a poco.
  double get sol {
    if (!inundado) return 0;
    final t = tiempo % (duraNublado + duraSol);
    final u = min((t - duraNublado) / duraCambio, (duraNublado + duraSol - t) / duraCambio).clamp(0.0, 1.0);
    return u * u * (3 - 2 * u);
  }

  /// Altura del agua sobre la calle, y lo que falta por bajar tras abrir un desagüe.
  double agua = 0, _drena = 0;
  bool inundada = false;

  /// Está nadando dentro del agua de la inundación.
  bool nada = false;

  /// Con cada desagüe abierto el agua ya no baja tanto como antes.
  double get pisoAgua => aguaMin + listos * aguaPiso;

  /// Segundos que faltan para que la ciudad se inunde por completo.
  double get cuenta => max(0, (aguaMax - agua) / aguaSube);
  double yDe(Plataforma p) => p.flota ? -agua - 10 : p.y;
  Plataforma? _sobre;
  final _nuevas = <Iguana>[];

  final mangos = <Mango>[];
  final iguanas = <Iguana>[];
  final proyectiles = <Proyectil>[];
  final particulas = <Particula>[];

  // Héroe
  double x = 200, y = 0, vx = 0, vy = 0;
  int dir = 1, vidas = vidasInicio, cuentaMangos = 0;
  double corazones = 3;

  /// Postes reparados a mano y bombillos ganados en esta partida.
  int reparados = 0, bombillos = 0;
  bool suelo = true, enJefe = false;
  bool agachado = false;

  /// Segundos de escudo que quedan y segundos para poder usarlo otra vez.
  double escudoT = 0, escudoEspera = 0, agache = 0;
  bool get escudo => escudoT > 0;

  /// 1 = listo o recién activado, 0 = acaba de gastarse.
  double get cargaEscudo => escudo ? escudoT / _duraEscudo : 1 - escudoEspera / esperaEscudo;

  /// Sonidos pendientes: el juego los reproduce y vacía la lista.
  final sonidos = <String>[];
  double get alto => vuelo ? altoAvion : lago ? altoMoto : buceo || nada ? altoNado : agachado ? altoAgachado : altoDePie;
  double invul = 0, recarga = 0, tiempo = 0, fase = 0, apunta = 0;
  double muerto = -1, temblor = 0, fogonazo = 0;
  double _coyote = 0, _buffer = 0, _bloqT = 0;
  final _avisado = <String>{};
  bool _saltoAntes = false, _cortar = false, _arribaAntes = false, _abajoAntes = false;
  double _saltoT = 9;
  double puntoX = 200, puntoY = 0, sueloX = 200;
  String aviso = '';
  double avisoT = 0;
  bool perdio = false, gano = false;
  double ganoT = 0;

  /// Enemigos vencidos en esta partida (dan XP).
  int vencidos = 0;

  /// Duelo en línea: lo que este jugador tomó primero ('m3' mango, 'e7' enemigo, 'c2' corneta,
  /// 'jefe'). El duelo lo envía y vacía las listas.
  bool get enLinea => _enLinea;
  bool _enLinea = false;
  set enLinea(bool v) {
    if (v == _enLinea) return;
    _enLinea = v;
    // Entre dos es muy fácil: en línea los jefes tienen el doble de vida.
    // (Los dos hermanos Ratazo del mundo 12, cada uno.)
    for (final j in iguanas.where((i) => i.tipo == Tipo.jefe && i.viva)) {
      j.vida = v ? j.vida * 2 : (j.vida / 2).ceil();
    }
  }

  /// Con la Supernova (el arma más poderosa) el jefe aguanta más y ataca más seguido:
  /// [vidaSupernova] veces su vida y sus ataques llegan [furiaSupernova] veces más rápido. La Supernova le hace
  /// su daño de siempre. Con cualquier otra arma, todo sigue igual.
  bool get conSupernova => poder.id == 'fuego3';
  static const vidaSupernova = 1.75, furiaSupernova = 1.6;
  int _conVidaSupernova(int v) => conSupernova ? (v * vidaSupernova).round() : v;

  /// La vida del jefe (llena) y desde cuánta se enfurece: el doble en línea.
  int get vidaMaxJefe => _conVidaSupernova(nivel.vidaJefe) * (enLinea ? 2 : 1);
  int get vidaFuriaJefe => _conVidaSupernova(nivel.vidaFuria) * (enLinea ? 2 : 1);
  final reclamos = <String>[];

  /// En la carrera y en la huida (mundos 9 y 10) no hay un anfitrión que mueva a los enemigos:
  /// cada teléfono mueve los suyos. Los mangos y los objetivos sí son del primero que llega, como
  /// en las demás misiones.
  bool get cadaUno => carrera != null || huida != null;

  /// Duelo: los disparos de este jugador por enviar, [x, y, vx, vy, poder] (el centro de cada uno).
  final tiros = <List<int>>[];

  /// Duelo: lo que lanzó la mascota también se le manda al rival. ([vx], [vy]) es la dirección
  /// del centro; el abanico lo arma el otro teléfono.
  void _tiroMascota(double px, double py, double vx, double vy, Poder p) {
    if (enLinea) tiros.add([px.round(), py.round(), vx.round(), vy.round(), poderesEnRed.indexOf(p)]);
  }

  /// Duelo: las bolsas de basura que lanzó el rival y van por el aire (mundo 13), y por dónde va
  /// su camión: cada jugador tiene el suyo.
  final bolsasRival = <Bolsa>[];
  double? camionRival;

  /// Duelo: dónde está el rival, para que los enemigos vayan por el que tengan más cerca
  /// (null = no se le ve: todavía no llega, murió o terminó). [rivalEnJefe]: ya llegó al jefe.
  ({double x, double y, double vx})? rival;
  bool rivalEnJefe = false;

  /// Duelo, el invitado: los enemigos los mueve el anfitrión y aquí solo se dibujan y muerden.
  /// Los golpes que les da este jugador se ven al momento y se le mandan al anfitrión: (id, daño).
  bool enemigosRemotos = false;
  final golpes = <(int, int)>[];

  /// Duelo, el anfitrión: los enemigos que venció el rival ('e7', 'jefe'); se le anotan a él.
  final bajasRival = <String>[];

  /// Enemigos ya vencidos: una foto vieja del anfitrión no los revive.
  final vencidosIds = <int>{};
  int _proximoId = 0;

  /// Lo que pasa lejos del jugador (un enemigo que ataca al rival) no se oye.
  bool _callado = false;

  /// Un disparo del rival: se ve salir y chocar, pero no hace daño aquí. [atraso]: segundos
  /// que lleva volando.
  void tiroRival(List<int> d, double atraso) {
    if (d.length < 5) return;
    if (persecucion != null) return _tiroAjenoCiudad(d);
    if (d[4] >= tiroBolsa) return _bolsaAjena(d, atraso);
    final pod = poderesEnRed[d[4].clamp(0, poderesEnRed.length - 1)];
    final vx = d[2].toDouble(), vy = d[3].toDouble(), v = max(1.0, sqrt(vx * vx + vy * vy)), ux = vx / v, uy = vy / v;
    for (var k = 0; k < pod.lineas; k++) {
      final m = k - (pod.lineas - 1) / 2;
      if (pod.abanico > 0) {
        // En abanico: la misma salida, cada línea girada.
        final ca = cos(m * pod.abanico), sa = sin(m * pod.abanico), wx = vx * ca - vy * sa, wy = vx * sa + vy * ca;
        proyectiles.add(
          Proyectil(TipoProy.luz, d[0] + wx * atraso, d[1] + wy * atraso, wx, wy, poder: pod)
            ..ajeno = true
            ..t = atraso,
        );
        continue;
      }
      final lado = m * 44;
      proyectiles.add(
        Proyectil(TipoProy.luz, d[0] - uy * lado + vx * atraso, d[1] + ux * lado + vy * atraso, vx, vy, poder: pod)
          ..ajeno = true
          ..t = atraso,
      );
    }
  }

  /// Una bala de un enemigo que mueve el anfitrión: [tipo, x, y, vx, vy, espera en ms]. Aquí
  /// vuela por su cuenta y cada jugador decide si lo alcanzó.
  void balaRemota(List<int> d, double atraso) {
    if (d.length < 6 || d[0] < 0 || d[0] >= TipoProy.values.length) return;
    final p = Proyectil(TipoProy.values[d[0]], d[1].toDouble(), d[2].toDouble(), d[3].toDouble(), d[4].toDouble(), espera: d[5] / 1000)..enviado = true;
    if (p.espera > 0) {
      p.espera = max(.01, p.espera - atraso);
    } else {
      p
        ..x += p.vx * atraso
        ..y += p.vy * atraso;
    }
    proyectiles.add(p);
  }

  /// El anfitrión aplica un golpe que el rival le dio a un enemigo (el rival ya lo vio).
  void golpeDelRival(int id, int fuerza) {
    if (persecucion != null) return _golpeRivalMoto(id, fuerza);
    final i = iguanas.where((i) => i.id == id && i.viva).firstOrNull;
    if (i == null) return;
    _callado = (i.x - x).abs() > 1100;
    _golpear(i, 0, fuerza, _Quien.rival);
    _callado = false;
  }

  /// El invitado: el enemigo [id] según el anfitrión; lo crea si es nuevo (los que llama el
  /// jefe). null si ya se venció aquí.
  Iguana? enemigoRed(int id, Tipo tipo, double ex, double ey) {
    for (final i in iguanas) {
      if (i.id == id) return i.viva ? i : null;
    }
    if (vencidosIds.contains(id)) return null;
    final i = Iguana(tipo, ex, ey)..id = id;
    iguanas.add(i);
    _proximoId = max(_proximoId, id + 1);
    return i;
  }

  /// El invitado: un enemigo cambió de estado en el anfitrión. Aquí no corre su ataque, así
  /// que se ponen los avisos que se oyen y se sienten.
  void cambioRemoto(Iguana i, String antes) {
    if ((i.x - x).abs() > 1100) return;
    final ahora = i.estado;
    switch (i.tipo) {
      case Tipo.serpiente when ahora == 'avisa':
        sonar('siseo');
      case Tipo.murcielago when antes == 'grita':
        sonar('chillido');
      case Tipo.jefe when vuelo:
        // El Águila Arpía.
        if (antes == 'espera') sonar('aguila');
        if (antes == 'fuego' || antes == 'lluvia') sonar('llamarada');
        if (antes == 'tornado') sonar('tornado');
        if (ahora == 'picada') {
          // La línea roja apunta al que tenga más cerca (como decide el anfitrión).
          final r = rival;
          final alRival = r != null && (r.x - i.x).abs() + (r.y - i.y).abs() * .5 < (x - i.x).abs() + (y - i.y).abs() * .5;
          i
            ..metaX = alRival ? r.x : x
            ..metaY = (alRival ? r.y : y) - altoAvion / 2 + 60;
        }
        if (antes == 'cae') {
          temblor = .3;
          sonar('piedra');
          _chispas(i.x, i.y - 60, 16, 0xffd8d0c0, 260);
        }
      case Tipo.felino when ahora == 'agazapa' || (ahora == 'salta' && antes != 'agazapa'):
        sonar('ruge');
      case Tipo.guacamaya when ahora == 'grazna':
        sonar('graznido');
      case Tipo.jefe when medanos:
        // El Escorpión: sale de la arena sin aviso (solo se oye) y se vuelve a meter.
        if (ahora == 'asoma' || ahora == 'hunde') {
          sonar('tierra');
          _chispas(i.x, -8, 16, 0xffe8b070, 280);
        }
        if (ahora == 'carga') sonar('chillido');
        if (antes == 'escupe') sonar('lanza');
      case Tipo.jefe when zoo:
        // El Mandril.
        if (ahora == 'brinca') sonar('chillido');
        if (ahora == 'lanza') sonar('lanza');
      case Tipo.medusa when ahora == 'descarga':
        sonar('corrientazo');
        _chispas(i.x, i.y - 48, 22, 0xffb8f0ff, 380);
      case Tipo.jefe when margarita:
        // Serena la Sirena.
        if (antes == 'espera' || antes == 'canto') sonar('canto');
        if (antes == 'grito' || antes == 'embiste') sonar('grito');
        if (antes == 'cardumen') sonar('burbujas');
        if (ahora == 'embiste') {
          // La línea roja apunta al que tenga más cerca (como decide el anfitrión).
          final r = rival;
          final alRival = r != null && (r.x - i.x).abs() + (r.y - i.y).abs() * .5 < (x - i.x).abs() + (y - i.y).abs() * .5;
          i
            ..metaX = alRival ? r.x : x
            ..metaY = (alRival ? r.y : y) - altoNado / 2 + 50;
        }
        if (antes == 'nada') {
          temblor = .3;
          sonar('golpe');
          _chispas(i.x, i.y - 60, 18, 0xffe0f4ff, 240);
        }
      case Tipo.jefe when lago:
        // Barrilón.
        if (antes == 'espera' || ahora == 'mareada') sonar('ruge');
        if (antes == 'barriles' || antes == 'lluvia') sonar('canon');
        if (antes == 'ola') {
          sonar('desague');
          temblor = max(temblor, .25);
        }
        if (ahora == 'sube') {
          sonar('zambullida');
          temblor = .4;
          _chispas(i.x, -10, 30, 0xddf0fff0, 420);
        }
      case Tipo.jefe when basurero:
        // El Zamurote.
        if (antes == 'espera') sonar('graznido');
        if (antes == 'lanza') sonar('lanza');
        if (antes == 'cae') {
          temblor = .45;
          sonar('piedra');
          _chispas(i.x, -10, 30, 0xff8a7a58, 420);
        }
      case Tipo.jefe when sismo:
        // La Rata Terremoto: el pisotón raja el piso de este jugador (cada uno tiene el suyo).
        if (antes == 'espera') sonar('ruge');
        if (antes == 'escombro') sonar('lanza');
        if (antes == 'ratones') sonar('raton');
        if (antes == 'pisoton') {
          temblor = 1.3;
          sonar('sismo');
          sonar('piedra');
          _chispas(i.x + i.dir * 70, -8, 30, 0xffb8a890, 380);
          final previos = derrumbes.length;
          if (huecos.where((h) => h.a > inicioJefe).length < 2) _rajar(x, .7);
          if (derrumbes.length == previos) grietas.add(Grieta(x.clamp(inicioJefe + 120, finArena - 100)));
        }
        if (antes == 'embiste' && ahora == 'mareada') {
          temblor = .4;
          sonar('piedra');
        }
      case Tipo.jefe:
        if (antes == 'espera') sonar(ahora == 'sonido' || ahora == 'llama' ? 'chillido' : 'ruge');
        if (antes == 'sonido' || antes == 'llama') sonar('chillido');
        if (antes == 'cae' || antes == 'arrastra') {
          temblor = .4;
          sonar('piedra');
          _chispas(i.x, -8, 22, 0xff9a8f80);
        }
      default:
    }
  }

  /// Lo tomó el rival (o el anfitrión confirmó a quién se le anota): aquí desaparece sin
  /// premio para este jugador. Si ya no estaba, no pasa nada.
  void tomadoPorRival(String clave) {
    final n = int.tryParse(clave.substring(1)) ?? -1;
    switch (clave[0]) {
      case 'm' when n >= 0 && n < mangos.length:
        final m = mangos[n];
        if (m.tomado) return;
        m.tomado = true;
        _chispas(m.x, m.y, 5, 0xff9ad8ff, 180);
      case 'e' when carrera == null: // En la carrera cada quien tiene sus animales.
        vencidosIds.add(n);
        for (final i in iguanas.toList()) {
          if (i.id != n || !i.viva) continue;
          if (i.tipo == Tipo.jefe) {
            // Uno de los hermanos Ratazo (el otro sigue); los demás jefes van por 'jefe'.
            if (minas) {
              i.vida = 0;
              _golpear(i, 0, 0, _Quien.red);
            }
            continue;
          }
          i.caida = 0;
          if (zoo) {
            // En el zoológico no cae: se duerme en su burbuja y vuela a su jaula.
            _dormir(i);
            continue;
          }
          i.vy = -420;
          _chispas(i.x, i.y - i.alto * .6, 6, 0xff9ad8ff);
        }
      case 'c' when persecucion != null && n >= 0 && n < postes.length:
        _presoDelRival(n);
      case 'j' when persecucion != null:
        // El anfitrión ya terminó: cayeron todos.
        for (var k = 0; k < postes.length; k++) {
          _presoDelRival(k);
        }
      case 'c' when n >= 0 && n < postes.length:
        // El agua es de toda la ciudad: el desagüe que abre el rival también la baja aquí.
        if (inundado && !postes[n].listo) _drena += aguaBaja;
        postes[n].listo = true;
        carrera?.asfaltada(n);
      case 'j':
        // El jefe cayó (comparten su vida): termina la misión para los dos. En las minas son
        // dos: caen los que queden.
        for (final j in [...iguanas.where((i) => i.tipo == Tipo.jefe && i.viva)]) {
          j.vida = 0;
          _golpear(j, 0, 0, _Quien.red);
          if (!minas) break;
        }
    }
  }

  /// Puntos de experiencia ganados: más objetivos y menos tiempo, más XP.
  bool get ganaXp => gano && reparados >= (persecucion != null ? 1 : minObjetivos);
  int get xpTiempo => ganaXp ? max(0, nivel.tiempoMeta - tiempo).floor() * xpSegundo : 0;
  int get xpObjetivos => ganaXp ? reparados * xpObjetivo + (reparados == postes.length ? xpTodos : 0) : 0;
  int get xpEnemigos => ganaXp ? vencidos * xpEnemigo : 0;
  int get xp => ganaXp ? xpMundo + xpObjetivos + xpTiempo + xpEnemigos : 0;

  /// Mangos del nivel que cuentan para las estrellas (los dorados dan vida, no cuentan).
  /// En la persecución hay por toda la ciudad: basta con [mangosPersecucion].
  int get mangosNivel => persecucion != null ? mangosPersecucion : mangos.where((g) => !g.dorado).length;

  /// Estrellas ganadas al completar el nivel:
  ///   3 = todos los objetivos (créditos) y todos los mangos;
  ///   2 = faltaron menos de 5 objetivos y menos de 10 mangos;
  ///   1 = faltaron más;
  ///   0 = sin completar ningún objetivo (o sin terminar el nivel).
  int get estrellas => estrellasPor(gano: gano, objetivos: reparados, totalObjetivos: postes.length, mangos: cuentaMangos, totalMangos: mangosNivel);

  /// Suma una vida si no se ha llegado al tope.
  bool _sumarVida() {
    if (vidas >= maxVidas) return false;
    vidas++;
    return true;
  }

  // Ráfaga en curso: disparos que faltan y segundos para el próximo.
  int _rafaga = 0;
  double _rafagaT = 0;

  int get listos => postes.where((p) => p.listo).length;
  Iguana? get jefe => iguanas.where((i) => i.tipo == Tipo.jefe).firstOrNull;

  void _crear() {
    if (nivel.ruta != null) return _crearCarrera();
    if (nivel.montana != null) return _crearHuida();
    if (nivel.ciudad != null) return _crearPersecucion();
    // Mangos sueltos: unos a mano, otros altos, otros colgando de los árboles.
    // Con la ciudad inundada van todos altos, para que el agua no los tape.
    final alturas = inundado
        ? const [-190.0, -255.0, -215.0, -285.0, -200.0, -240.0]
        : const [-58.0, -205.0, -110.0, -255.0, -70.0, -160.0, -235.0, -95.0];
    var k = 0;
    if (vuelo) _mangosVuelo();
    if (margarita) _crearMar();
    // En el lago los mangos van aparte; en el paseo a pie de Maracaibo, por la calle hasta el muelle.
    final hastaMango = nivel.lago ? (nivel.muelle ?? -1e9) - 350 : inicioJefe - 150;
    for (var mx = paseo ? nivel.inicio.$1 + 250 : 350.0; mx < hastaMango && !vuelo; mx += 150 + rnd.nextDouble() * 210) {
      if (cueva && mx > nivel.boca! - 880 && mx < nivel.dentro + 120) continue; // Entre el bosque y la cueva no hay nada.
      if (margarita && mx > nivel.orilla! - 250) break; // Bajo el agua van aparte.
      // Nunca encima de un cañón.
      if (canones.any((c) => (c.c.x - mx).abs() < 100 && c.c.y == 0)) continue;
      var my = alturas[k++ % alturas.length] + (rnd.nextDouble() - .5) * 30;
      if (huecos.any((h) => mx > h.a - 30 && mx < h.b + 30)) my = min(my, -140);
      for (final p in plataformas) {
        // Nunca dentro de un obstáculo ni de una tarima.
        if (mx > p.x - 45 && mx < p.x + p.w + 45) my = min(my, p.y - 70 - rnd.nextDouble() * 60);
      }
      mangos.add(Mango(mx, my));
    }
    for (final (i, x) in arboles.indexed) {
      if (!vuelo) mangos.add(Mango(x + (i.isEven ? -95 : 110), -225));
    }
    for (final p in nivel.dorados) {
      mangos.add(Mango(p.$1, p.$2, dorado: true));
    }
    void ig(Tipo t, double x, [double y = 0, int poste = -1]) =>
        iguanas.add(Iguana(t, x, y, poste: poste));
    if (nivel.guayas) {
      for (var k = 0; k < postes.length; k++) {
        final p = postes[k].x;
        ig(Tipo.cable, p + 200, alturaCable(p + 200), k);
        if (nivel.dobles.contains(k)) ig(Tipo.cable, p - 260, alturaCable(p - 260), k);
      }
    }
    for (final x in nivel.enPiso) {
      ig(Tipo.piso, x);
    }
    for (final x in nivel.enArbol) {
      ig(Tipo.arbol, x + 10, -232);
    }
    for (final x in nivel.planeadoras) {
      ig(Tipo.planea, x, -240);
    }
    for (final x in nivel.sardinas) {
      // De dos en dos, separadas y a destiempo.
      ig(Tipo.sardina, x - 130, -agua + 34);
      ig(Tipo.sardina, x + 130, -agua + 34);
      iguanas.last.reloj += 1;
    }
    // En la selva del mundo 5 los árboles son más grandes: todo sube con ellos.
    final s = vuelo ? escalaSelva : 1.0;
    for (final x in nivel.serpientes) {
      ig(Tipo.serpiente, x - 100 * s, ySerpiente * s); // De la rama izquierda.
    }
    for (final x in nivel.monos) {
      ig(Tipo.mono, x + 88 * s, -220 * s); // En la rama derecha.
    }
    for (final (k, p) in nivel.murcielagos.indexed) {
      ig(Tipo.murcielago, p.$1, p.$2);
      iguanas.last.t = k * 1.7;
    }
    if (cueva) {
      for (final (k, p) in postes.indexed) {
        for (final (dx, y) in const [(-320.0, -262.0), (-70.0, -338.0), (240.0, -286.0)]) {
          guacharos.add(Guacharo(p.x + dx + k * 53 % 60, y - k * 37 % 30, p));
        }
      }
    }
    for (final x in nivel.ratones) {
      ig(Tipo.raton, x);
    }
    for (final x in nivel.zamuros) {
      // En pareja: uno alto que suelta ladrillos y otro más bajo que se lanza en picada.
      ig(Tipo.zamuro, x - 230, -350);
      final a = iguanas.last..alta = true;
      ig(Tipo.zamuro, x + 270, -225);
      iguanas.last
        ..par = a
        ..dir = 1
        ..reloj = 2.2;
      a.par = iguanas.last;
    }
    ig(Tipo.jefe, finArena - 350);
    jefe!.vida = _conVidaSupernova(nivel.vidaJefe);
    if (cueva) {
      jefe!
        ..altoJefe = 150
        ..largoJefe = 230
        ..y = -150;
    }
    if (inundado) {
      jefe!
        ..altoJefe = 130
        ..y = -aguaJefe + 60;
    }
    if (vuelo) {
      jefe!
        ..altoJefe = 200
        ..largoJefe = 250
        ..y = -300;
    }
    if (margarita) {
      jefe!
        ..altoJefe = 110
        ..largoJefe = 250
        ..y = -260;
    }
    if (nivel.lago) _crearLago();
    if (zoo) _crearZoo();
    if (medanos) _crearMedanos();
    if (minas) _crearMinas();
    if (basurero) _crearBasurero();
  }

  /// Altura de la guaya (cuelga entre poste y poste).
  double alturaCable(double x) {
    final ps = [-640.0, ...nivel.postes, nivel.postes.last + 1400, nivel.postes.last + 2800];
    for (var i = 0; i < ps.length - 1; i++) {
      if (x <= ps[i + 1]) {
        final u = (x - ps[i]) / (ps[i + 1] - ps[i]);
        return -395 + 4 * u * (1 - u) * 70;
      }
    }
    return -395;
  }

  double luzEn(double wx) {
    if (!nivel.guayas) return 1; // Solo en el mundo 2 hay apagón.
    var l = 0.0;
    for (final p in postes) {
      final d = (wx - p.x).abs();
      l = max(l, p.luz * (1 - ((d - 560) / 300).clamp(0.0, 1.0)));
    }
    return gano ? max(l, (ganoT / 2).clamp(0.0, 1.0)) : l;
  }

  Hueco? huecoEn(double x) {
    for (final h in huecos) {
      if (x > h.a && x < h.b) return h;
    }
    return null;
  }

  void sonar(String s) => sonidos.length < 30 && !_callado ? sonidos.add(s) : null;

  void _avisar(String s) {
    aviso = s;
    avisoT = 2.6;
  }

  void _chispas(double px, double py, int n, int color, [double f = 260]) {
    for (var i = 0; i < n; i++) {
      final a = rnd.nextDouble() * 2 * pi, v = f * (.3 + rnd.nextDouble());
      particulas.add(Particula(px, py, cos(a) * v, sin(a) * v - 60, .3 + rnd.nextDouble() * .5, color, 2 + rnd.nextDouble() * 3));
    }
  }

  void actualizar(double dtReal) {
    // Pasos cortos para que nada atraviese nada si baja el rendimiento.
    var queda = min(dtReal, .1);
    while (queda > 0) {
      final dt = min(queda, 1 / 60);
      _paso(dt);
      queda -= dt;
    }
    entrada.saltoPulsado = false;
  }

  void _paso(double dt) {
    if (perdio) return;
    if (gano) {
      ganoT += dt;
    } else {
      tiempo += dt;
    }
    avisoT -= dt;
    montadoT += dt;
    temblor = max(0, temblor - dt);
    fogonazo = max(0, fogonazo - dt);
    for (var g = 0; g < escalonT.length; g++) {
      if (escalonT[g] < 0) continue;
      escalonT[g] += dt;
      if (escalonT[g] > duraEscalon + vuelveEscalon) escalonT[g] = -1;
    }
    for (final g in grietas) {
      g.t += dt;
    }
    grietas.removeWhere((g) => g.t > Grieta.aviso + Grieta.dura);
    if (inundado) _marea(dt);
    if (sismo) _sismo(dt);
    if (dentro) dentroT += dt;
    if (buceo) buceoT += dt;
    if ((margarita && !buceo) || lago) _canones(dt);
    for (final p in postes) {
      if ((vuelo || margarita || lago || medanos || minas) && p.listo) p.apagado += dt;
    }
    for (final g in guacharos) {
      if (g.corneta.listo) g.sueno = min(1, g.sueno + dt * .6);
    }
    for (final p in postes) {
      if (p.listo) p.luz = min(1, p.luz + dt * .9);
    }
    for (final p in particulas) {
      p
        ..vida -= dt
        ..vy += 500 * dt
        ..x += p.vx * dt
        ..y += p.vy * dt;
    }
    particulas.removeWhere((p) => p.vida <= 0);
    if (persecucion != null) {
      if (resucitando) _renacer(dt);
      _perseguir(dt);
    } else if (muerto >= 0 && resucitando) {
      _renacer(dt);
    } else if (muerto >= 0 && carrera != null) {
      // El camión se detiene echando humo.
      muerto += dt;
      vx = max(0, vx - frenaCamion * dt);
      x += vx * dt;
      if (muerto > 1.5) _revivir();
    } else if (muerto >= 0) {
      muerto += dt;
      vy += (buceo ? 260 : 1800) * dt;
      y += vy * dt;
      if (muerto > 1.5) _revivir();
    } else if (entrando >= 0) {
      entrando += dt;
      fase += dt * 9;
      if (entrando >= duraEntrada) _entrar();
    } else if (despegue >= 0) {
      _despegar(dt);
    } else if (vuelo) {
      _volar(dt);
    } else if (carrera != null) {
      _conducir(dt);
    } else if (huida != null) {
      _correr(dt);
    } else if (lago) {
      _moto(dt);
    } else if (zambullida >= 0) {
      _zambullir(dt);
    } else if (buceo) {
      _nadar(dt);
    } else if (enPozo) {
      _pozo(dt);
    } else if (enVagon) {
      _vagon(dt);
    } else {
      _heroe(dt);
    }
    if (minas) _minas(dt);
    if (basurero) _basurero(dt);
    if (superpoder != null) _super(dt);
    for (final i in iguanas) {
      _iguana(i, dt);
    }
    for (final i in _nuevas) {
      i.id = _proximoId++;
    }
    iguanas.addAll(_nuevas);
    _nuevas.clear();
    iguanas.removeWhere((i) => i.tipo != Tipo.jefe && i.caida > (zoo ? duraViaje : 1.6));
    if (mascota != null) _mascota(dt);
    _proyectiles(dt);
  }

  /// La mascota sigue al jugador a un paso de distancia: corre, salta, nada o vuela con él.
  /// No choca con nada ni nadie la toca: solo acompaña y ayuda.
  void _mascota(double dt) {
    if (mascota == 'kody') return _kody(dt);
    if (mascota == 'drago') return _drago(dt);
    if (mascota == 'fenix') return _fenix(dt);
    final tx = vuelo || lago ? x - dir * 46 : x - dir * (sismo ? 118 : 82), ty = y;
    if ((tx - petX).abs() > 700 || (ty - petY).abs() > 700 || vuelo || lago) {
      // Entró a la cueva, revivió lejos o va sentada en la avioneta o en la moto.
      petX = tx;
      petY = ty;
      petVelo = 0;
    } else {
      final antes = petX;
      petX += (tx - petX) * min(1, dt * 6);
      petY += (ty - petY) * min(1, dt * 10);
      petVelo = (petX - antes) / dt;
      petFase += petVelo.abs() * dt * .012;
    }
    if (petAccion <= 0) petDir = petVelo.abs() > 40 ? (petVelo > 0 ? 1 : -1) : dir;
    petAccion = max(0, petAccion - dt * 2.2);
    petEspera = max(0, petEspera - dt);
    burbuja = max(0, burbuja - dt);
    if (mascota != 'michu' || petEspera > 0 || muerto >= 0 || gano || entrando >= 0 || despegue >= 0) return;
    // Michu: zarpazo al enemigo más cercano que tenga a la vista.
    Iguana? cerca;
    var mejor = vistaMichu;
    for (final i in iguanas) {
      if (!i.viva || (i.tipo == Tipo.jefe && !enJefe)) continue;
      final d = (i.x - petX).abs() + (i.y - i.alto * .5 - (petY - 30)).abs() * .8;
      if (d < mejor) {
        mejor = d;
        cerca = i;
      }
    }
    if (cerca == null) return;
    final ox = petX, oy = petY - (vuelo ? 62 : lago ? 70 : 34);
    final a = atan2(cerca.y - cerca.alto * .5 - oy, cerca.x - ox);
    proyectiles.add(Proyectil(TipoProy.luz, ox + cos(a) * 24, oy + sin(a) * 24, cos(a) * zarpazo.velocidad, sin(a) * zarpazo.velocidad, poder: zarpazo));
    _tiroMascota(ox + cos(a) * 24, oy + sin(a) * 24, cos(a) * zarpazo.velocidad, sin(a) * zarpazo.velocidad, zarpazo);
    petDir = cerca.x >= petX ? 1 : -1;
    petAccion = 1;
    petEspera = cadaZarpazo;
    sonar('lanza');
  }

  /// Kody vuela sobre la cabeza del jugador (también sobre la avioneta, la moto y el carro)
  /// y cada [cadaSanar] segundos le recarga todos los corazones. No da vidas.
  void _kody(double dt) {
    final tx = x - dir * 28, ty = y - alto - (vuelo ? 40 : lago ? 70 : 52) + sin(tiempo * 3) * 5;
    if ((tx - petX).abs() > 700 || (ty - petY).abs() > 700) {
      petX = tx;
      petY = ty;
    } else {
      petX += (tx - petX) * min(1, dt * 7);
      petY += (ty - petY) * min(1, dt * 7);
    }
    petDir = dir;
    petAccion = max(0, petAccion - dt * .8);
    petEspera = max(0, petEspera - dt);
    sanado = max(0, sanado - dt);
    if (petEspera > 0 || muerto >= 0 || gano) return;
    petEspera = cadaSanar;
    // Con los corazones llenos no hay nada que sanar: espera a la próxima vuelta.
    if (corazones >= maxCorazones) return;
    corazones = maxCorazones;
    sanado = duraSanado;
    petAccion = 1;
    sonar('vida');
    _chispas(x, y - alto / 2, 14, 0xffff5a6a, 220);
    _avisar('Kody te ha sanado');
  }

  /// Ráfagas de Drago que faltan por soltar, cuánto falta para la próxima y hacia dónde.
  int _dragoRafagas = 0;
  double _dragoT = 0, _dragoAng = 0;

  /// Drago vuela detrás del jugador, a la altura de su cabeza (no estorba). Cada [cadaDrago]
  /// segundos, si ve un enemigo a distancia media, le echa dos ráfagas de gas radiactivo en
  /// tres líneas diagonales.
  void _drago(double dt) {
    final tx = x - dir * (vuelo ? 70 : lago ? 80 : 74), ty = y - (vuelo ? 30 : lago ? 70 : alto - 6) + sin(tiempo * 2.6) * 6;
    if ((tx - petX).abs() > 700 || (ty - petY).abs() > 700) {
      petX = tx;
      petY = ty;
    } else {
      petX += (tx - petX) * min(1, dt * 5);
      petY += (ty - petY) * min(1, dt * 5);
    }
    petAccion = max(0, petAccion - dt * .9);
    petEspera = max(0, petEspera - dt);
    if (petAccion <= 0) petDir = dir;
    if (muerto >= 0 || gano || entrando >= 0 || despegue >= 0) {
      _dragoRafagas = 0;
      return;
    }
    if (_dragoRafagas > 0) {
      if ((_dragoT -= dt) <= 0) {
        _dragoRafagas--;
        _dragoT = pausaRafagaDrago;
        _gasDrago();
      }
      return;
    }
    if (petEspera > 0) return;
    // El enemigo más cercano a su alcance.
    Iguana? cerca;
    var mejor = vistaDrago;
    final oy = petY - 50;
    for (final i in iguanas) {
      if (!i.viva || (i.tipo == Tipo.jefe && !enJefe)) continue;
      final d = sqrt(pow(i.x - petX, 2) + pow(i.y - i.alto * .5 - oy, 2));
      if (d < mejor) {
        mejor = d;
        cerca = i;
      }
    }
    if (cerca == null) return;
    petDir = cerca.x >= petX ? 1 : -1;
    _dragoAng = atan2(cerca.y - cerca.alto * .5 - oy, (cerca.x - petX).abs());
    _dragoRafagas = rafagasDrago;
    _dragoT = .25; // Primero toma aire: se ve la boca abierta y el brillo.
    petAccion = 1;
    petEspera = cadaDrago;
  }

  /// Una ráfaga de Drago: tres bocanadas en abanico desde su boca.
  void _gasDrago() {
    const e = .9;
    final bx = petX + petDir * 47 * e, by = petY - 60 * e;
    final v = gasDrago.velocidad;
    for (var k = 0; k < gasDrago.lineas; k++) {
      final a = _dragoAng + (k - 1) * gasDrago.abanico;
      proyectiles.add(Proyectil(TipoProy.luz, bx, by, petDir * cos(a) * v, sin(a) * v, poder: gasDrago));
    }
    _tiroMascota(bx, by, petDir * cos(_dragoAng) * v, sin(_dragoAng) * v, gasDrago);
    sonar('fuego');
  }

  /// El Fénix vuela detrás del jugador, más alto que Drago. Cuando el jugador cae vencido, baja a
  /// envolverlo; si fue contra el jefe, después suelta sus ráfagas.
  void _fenix(double dt) {
    final (tx, ty) = resucitando
        ? (x, y + 34)
        : (x - dir * (vuelo ? 112 : lago ? 118 : 100), y - (vuelo ? 4 : lago ? 34 : buceo || nada ? 0 : 26) + sin(tiempo * 2.1) * 8);
    if ((tx - petX).abs() > 700 || (ty - petY).abs() > 700) {
      petX = tx;
      petY = ty;
    } else {
      final k = min(1.0, dt * (resucitando ? 9 : 4.5));
      petX += (tx - petX) * k;
      petY += (ty - petY) * k;
    }
    petDir = dir;
    petAccion = resucitando || _fenixRafagas > 0 ? 1 : max(0, petAccion - dt * .9);
    if (_fenixRafagas == 0) return;
    if (muerto >= 0 || gano) {
      _fenixRafagas = 0;
      return;
    }
    if ((_fenixT -= dt) > 0) return;
    _fenixRafagas--;
    _fenixT = pausaRafagaFenix;
    _fuegoFenix();
  }

  /// Una ráfaga del Fénix: un círculo completo de bolas de fuego; una va derecho al jefe.
  void _fuegoFenix() {
    const e = escalaFenix;
    final ox = petX + petDir * 20 * e, oy = petY - 118 * e, v = fuegoFenix.velocidad;
    final js = iguanas.where((i) => i.tipo == Tipo.jefe && i.viva).toList()..sort((p, q) => (p.x - ox).abs().compareTo((q.x - ox).abs()));
    final j = js.firstOrNull;
    // Las líneas van a los lados del centro: medio paso más allá queda una apuntando al jefe.
    final centro = (j == null ? 0.0 : atan2(j.y - j.alto * .5 - oy, j.x - ox)) + fuegoFenix.abanico / 2;
    for (var k = 0; k < fuegoFenix.lineas; k++) {
      final a = centro + (k - (fuegoFenix.lineas - 1) / 2) * fuegoFenix.abanico;
      proyectiles.add(Proyectil(TipoProy.luz, ox, oy, cos(a) * v, sin(a) * v, poder: fuegoFenix));
    }
    _tiroMascota(ox, oy, cos(centro) * v, sin(centro) * v, fuegoFenix);
    temblor = max(temblor, .25);
    sonar('fuego');
    _chispas(ox, oy, 20, 0xffff6a20, 420);
  }

  /// Dónde revive: donde cayó. Si fue en un hueco, en su orilla (en el carrito de la mina, del
  /// otro lado: siempre avanza y no alcanzaría a brincar).
  (double, double) _dondeRenace({required bool vagon, required bool pozo}) {
    if (vuelo) return (x, y.clamp(-460.0, -150.0));
    if (lago || buceo || nada || pozo || alVolante) return (x, lago ? min(0, y) : y);
    final h = huecoEn(x), g = grietaEn(x);
    if (h == null && g == null) return (x, min(y, pisoEn(x)));
    // Estaba parado (o iba a caer) en algo que está sobre el hueco: un peldaño, una tabla…
    final bajo = [for (final p in plataformas) if (x > p.x - 10 && x < p.x + p.w + 10 && yDe(p) >= y - 2) yDe(p)];
    if (bajo.isNotEmpty) return (x, bajo.reduce(min));
    final a = h?.a ?? g!.a, b = h?.b ?? g!.b;
    final orillas = vagon ? [b + 90, b + 160] : [sueloX <= a ? a - 50 : b + 50, sueloX <= a ? b + 50 : a - 50, sueloX];
    final rx = orillas.where((o) => huecoEn(o) == null && grietaEn(o) == null).firstOrNull ?? puntoX;
    // Nunca dentro de una caja: encima.
    var ry = pisoEn(rx);
    for (final p in plataformas) {
      if (p.solida && rx > p.x - 20 && rx < p.x + p.w + 20) ry = min(ry, yDe(p));
    }
    return (rx, ry);
  }

  /// El Fénix levanta al jugador entre llamas y, al final, lo devuelve a la vida.
  void _renacer(double dt) {
    muerto += dt;
    final u = (muerto / duraRenacer).clamp(0.0, 1.0), s = u * u * (3 - 2 * u);
    vx = vy = 0;
    x = _muereX + (_renaceX - _muereX) * s;
    y = _muereY + (_renaceY - _muereY) * s - (!alVolante && !buceo ? 34 * sin(u * pi) : 0);
    if (!alVolante && rnd.nextDouble() < dt * 50) _chispas(x + (rnd.nextDouble() - .5) * 90, y - rnd.nextDouble() * 90, 1, rnd.nextBool() ? 0xffffb030 : 0xffff4020, 160);
    if (muerto < duraRenacer) return;
    muerto = -1;
    resucitando = false;
    x = _renaceX;
    y = _renaceY;
    suelo = !vuelo && !buceo && !nada;
    corazones = maxCorazones;
    invul = invulRenacer;
    escudoEspera = 0;
    // Las llamas queman las balas que venían en camino.
    proyectiles.removeWhere((p) => p.poder == null && !p.mia && p.tipo != TipoProy.agua);
    temblor = max(temblor, .35);
    sonar('vida');
    if (!alVolante) _chispas(x, y - alto / 2, 46, 0xffff8030, 480);
    if (persecucion != null && _enFinal) {
      // Sus llamas alcanzan al último motorizado: un rato corre menos.
      for (final m in persecucion!.motos) {
        if (m.libre) m.frenado = 4;
        if (m.libre && enemigosRemotos) golpes.add((m.n, 0));
      }
      sonar('fuego');
      _avisar('¡El Fénix te revivió! ¡Ve por la última!');
    } else if (_enFinal && carrera == null) {
      _fenixRafagas = rafagasFenix;
      _fenixT = .12;
      _avisar('¡El Fénix te revivió! ¡Fuego contra el jefe!');
    } else {
      _avisar('¡El Fénix te devolvió a la vida!');
    }
  }

  /// ¿Hay una barrera colgante justo encima?
  Plataforma? _barraEncima() {
    for (final p in plataformas) {
      if (p.tipo == 'barra' && x > p.x - 18 && x < p.x + p.w + 18 && y > barraArriba + 6) return p;
    }
    return null;
  }

  void _escudo(double dt) {
    _bloqT -= dt;
    if (escudo) {
      escudoT = max(0, escudoT - dt);
      if (!escudo) {
        escudoEspera = esperaEscudo;
        sonar('roto');
      }
    } else {
      escudoEspera = max(0, escudoEspera - dt);
      if (entrada.escudo && escudoEspera <= 0) {
        escudoT = _duraEscudo;
        sonar('escudo');
      }
    }
    // Se activa con un toque: no hace falta dejarlo presionado.
    entrada.escudo = false;
  }

  /// El superpoder: se activa con su botón (una vez por partida) y dura lo que dice la tienda.
  void _super(double dt) {
    final sp = superpoder!;
    for (final r in relampagos) {
      r.t += dt;
    }
    relampagos.removeWhere((r) => r.t > Relampago.dura);
    if (entrada.superpoder) {
      entrada.superpoder = false;
      if (puedeSuper) {
        superUsado = true;
        superT = sp.dura;
        _regenerado = 0;
        _rayoT = 0;
        temblor = max(temblor, .3);
        sonar(sp.id == 'tormenta' ? 'trueno' : sp.id == 'regenera' ? 'vida' : 'escudo');
        _chispas(x, y - alto / 2, 30, sp.color, 420);
        _avisar('¡${sp.nombre}!');
      }
    }
    if (superT <= 0) return;
    // Si llega al jefe con la tormenta encendida, se acaba ahí.
    if (sp.id == 'tormenta' && enJefe) {
      superT = 0;
      sonar('roto');
      _avisar('La tormenta no sirve contra el jefe');
      return;
    }
    superT = max(0, superT - dt);
    switch (sp.id) {
      case 'tormenta':
        _tormenta(dt);
      case 'iman':
        _atraerMangos(dt);
      case 'regenera':
        // Llena los corazones cada 5 segundos mientras dura.
        final veces = (sp.dura / cadaRegenera).round(), hechos = min(veces, ((sp.dura - superT + 1e-6) / cadaRegenera).floor());
        if (hechos > _regenerado) {
          _regenerado = hechos;
          if (muerto < 0) {
            corazones = maxCorazones;
            sanado = duraSanado;
            sonar('vida');
            _chispas(x, y - alto / 2, 20, 0xffff6a80, 300);
            _avisar('¡Regeneración! ($hechos de $veces)');
          }
        }
    }
    if (superT <= 0) sonar('roto');
  }

  /// En la pantalla (más o menos lo que se ve alrededor del jugador).
  bool _enPantalla(double ex, double ey) => ex > x - 760 && ex < x + 1150 && ey > y - 900 && ey < y + 500;

  /// Tormenta de truenos: rayos por toda la pantalla; cada enemigo que se ve cae al instante.
  /// Los jefes solo pierden un poco de vida, y el cóndor (que no es un enemigo) no cae.
  void _tormenta(double dt) {
    _rayoT -= dt;
    if (_rayoT <= 0) {
      _rayoT = .09 + rnd.nextDouble() * .08;
      // Un rayo suelto, para que llueva en todas partes.
      relampagos.add(Relampago(x - 700 + rnd.nextDouble() * 1800, huida != null || vuelo || lago || buceo ? y + 60 : 0, rnd.nextDouble() * 2 - 1));
      if (rnd.nextDouble() < .35) sonar('retumbo');
    }
    for (final i in iguanas) {
      if (!i.viva || !_enPantalla(i.x, i.y)) continue;
      if (i.tipo == Tipo.jefe) continue; // Al jefe no le hace nada.
      relampagos.add(Relampago(i.x, i.y - i.alto * .5, rnd.nextDouble() * 2 - 1));
      _chispas(i.x, i.y - i.alto * .5, 14, 0xffffe878, 360);
      _golpear(i, x < i.x ? 1 : -1, 999);
    }
  }

  /// Imán cósmico: los mangos que se ven vuelan hasta el jugador.
  void _atraerMangos(double dt) {
    final cx = x, cy = y - alto / 2;
    for (final m in mangos) {
      if (m.tomado || !_enPantalla(m.x, m.y)) continue;
      final dx = cx - m.x, dy = cy - m.y, d = sqrt(dx * dx + dy * dy);
      if (d < 1) continue;
      final paso = min(d, (500 + 900 * (1 - min(1, d / 1200))) * dt);
      m
        ..x += dx / d * paso
        ..y += dy / d * paso;
    }
  }

  /// 0 = no cubre, 1 = bloqueado, 2 = devuelto (activado justo a tiempo).
  int _bloquea() {
    if (burbuja > 0) {
      // La burbuja de Tsunami: lo que la toca se deshace.
      if (_bloqT <= 0) {
        _bloqT = .4;
        sonar('bloqueo');
        _chispas(x, y - 60, 12, 0xff7dffa0, 260);
      }
      return 1;
    }
    if (!escudo) return 0;
    if (_bloqT <= 0) {
      _bloqT = .4;
      sonar('bloqueo');
      _chispas(x, y - 60, 14, 0xff9fe4ff, 300);
    }
    return _duraEscudo - escudoT < .22 ? 2 : 1;
  }

  void _heroe(double dt) {
    final e = entrada;
    final quiere = (e.der ? 1 : 0) - (e.izq ? 1 : 0);
    _escudo(dt);
    if (quiere != 0) dir = quiere;
    var ang = 0.0; // 0 = al frente, negativo = hacia arriba.
    if (e.angulo != null) {
      final a = e.angulo!;
      if (cos(a).abs() > .12) dir = cos(a) < 0 ? -1 : 1;
      ang = atan2(sin(a), cos(a).abs());
    } else if (e.arriba) {
      ang = quiere != 0 ? -pi / 4 : -pi / 2;
    } else if (e.abajo && !suelo) {
      ang = quiere != 0 ? pi / 4 : pi / 2;
    } else if (e.abajo && y < -30) {
      ang = pi / 5;
    }

    final encima = _barraEncima();
    // Inundación: con el agua honda se nada; con poca, se camina por la calle. Sobre una tarima
    // o un techo sumergido también se camina.
    nada = inundado && !gano && agua >= aguaNado && y + agua >= flote - .5 && !(suelo && _sobre != null);
    agachado = !nada && (encima != null || (suelo && e.abajo));
    agache += ((agachado ? 1 : 0) - agache) * min(1, dt * 18);
    // Con el agua por las rodillas se camina más lento.
    final vado = inundado && y + agua > 14 || y > 12 ? .72 : basurero && bolsaEnMano != null ? .86 : 1.0;
    final meta = quiere * (agachado ? veloAgachado : veloCamina) * vado;
    if (nada) {
      vx += (quiere * veloNado * .9 - vx).clamp(-900 * dt, 900 * dt);
    } else if (sismo) {
      // La bicicleta toma velocidad y frena poco a poco.
      final tope = quiere * (agachado ? veloBiciBajo : quiere < 0 ? veloAtras : veloBici);
      final ac = (quiere == 0 ? 850 : quiere * vx < 0 ? 1700 : 860) * (suelo ? 1 : .8) * dt;
      vx += (tope - vx).clamp(-ac, ac);
    } else {
      final ac = (suelo ? 3600 : 2800) * dt;
      // Con el super salto avanza más rápido por el aire: llega el doble de lejos.
      vx += (meta * (superSalto && !suelo ? fuerzaSuperSalto : 1.0) - vx).clamp(-ac, ac);
    }
    fase += vx.abs() * dt * .031;

    // El toque queda anotado aunque haya sido más corto que un cuadro.
    final pulso = e.saltoPulsado || (e.salto && !_saltoAntes);
    e.saltoPulsado = false;
    _coyote = suelo ? .15 : _coyote - dt;
    _buffer = pulso ? .2 : _buffer - dt;
    _saltoT += dt;
    if (nada) {
      _buffer = _coyote = 0;
      if (pulso) {
        if (y + agua < flote + 30) {
          // En la superficie: salta fuera del agua.
          vy = -900;
          sonar('salto');
          _salpicar(x, 10);
        } else {
          // Adentro: una brazada hacia arriba.
          vy = min(vy, -330);
          sonar('burbujas');
        }
      }
    } else if (_buffer > 0 && _coyote > 0 && encima == null) {
      final via = plataformas.any((p) => !p.solida && p.tipo != 'tabla' && y == yDe(p) && x > p.x - 16 && x < p.x + p.w + 16) || enTecho;
      if (e.abajo && suelo && via) {
        // Abajo + salto: bajarse de la tarima.
        y += 8;
        vy = 80;
      } else {
        vy = -960 * (superSalto ? fuerzaSuperSalto : 1.0);
        _saltoT = 0;
        if (superSalto) _chispas(x, y, 10, 0xff7ad860, 200);
        _cortar = false;
        sonar('salto');
        _chispas(x, y, 5, 0x66cfc4b0, 90);
      }
      _buffer = _coyote = 0;
    }
    // Soltar el botón corta el salto, pero nunca antes de un salto mínimo decente:
    // con un toque rápido en la pantalla el salto quedaba enano.
    if (!e.salto && _saltoAntes && !e.saltoLargo) _cortar = true;
    if (nada || vy >= 0 || e.saltoLargo) _cortar = false;
    if (_cortar && _saltoT >= .17) {
      _cortar = false;
      final corte = -540 * (superSalto ? fuerzaSuperSalto : 1.0);
      if (vy < corte) vy = corte;
    }
    _saltoAntes = e.salto;

    // Flota un poquito arriba y cae más rápido: da más control.
    final g = vy.abs() < 130 && e.salto ? 1500 : (vy > 0 ? 2600 : 2250);
    if (!nada || vy < -600 && y + agua < flote + 40) {
      // Fuera del agua, o saliendo de un salto.
      vy = min(vy + g * dt, 1100);
    } else {
      // Nadando: sube o baja con la palanca; sin tocar nada, flota hacia la superficie.
      final sube = (e.abajo ? 1 : 0) - (e.arriba ? 1 : 0);
      vy = vy.clamp(-420.0, 320.0);
      vy += ((sube != 0 ? sube * veloBucea : -70.0) - vy).clamp(-900 * dt, 900 * dt);
    }
    // Lo que flota sube y baja con el agua, y el jugador con ello.
    if (suelo && (_sobre?.flota ?? false)) y = yDe(_sobre!);
    final yAntes = y, sueloAntes = suelo;
    x += (vx + (enTecho ? camion.v : 0)) * dt;
    x = x.clamp(enJefe ? inicioJefe - 60 : dentro ? nivel.dentro - 120 : paseo ? nivel.desde + 120 : 40, cueva && !dentro ? nivel.boca! : margarita ? nivel.orilla! : paseo ? nivel.muelle! : finArena);
    if (paseo && x >= nivel.muelle! - 2) {
      // Llegó al muelle: salta a la moto de agua y sigue por el lago.
      _montar();
      return;
    }
    if (margarita && suelo && x >= nivel.orilla! - 2) {
      // Llegó al agua: entra caminando al mar.
      zambullida = 0;
      dir = 1;
      _rafaga = 0;
      agachado = false;
      proyectiles.clear();
      sonar('agua');
      return;
    }
    if (cueva && !dentro && suelo && x >= nivel.boca! - 2) {
      // Llegó al final del bosque: entra caminando.
      entrando = 0;
      dir = 1;
      _rafaga = 0;
      agachado = false;
      proyectiles.clear();
      return;
    }
    // Cajas y barreras: chocan de lado. La bicicleta es más larga.
    final lado = sismo ? 36.0 : 18.0;
    for (final p in plataformas) {
      final barra = p.tipo == 'barra';
      if (!p.solida && !barra) continue;
      final abajo = barra ? barraAbajo : p.y + 62;
      if (x > p.x - lado && x < p.x + p.w + lado && y > p.y + 6 && y - (barra ? alto : 100) < abajo) {
        x = x < p.x + p.w / 2 ? p.x - lado : p.x + p.w + lado;
        vx = 0;
      }
    }
    y += vy * dt;
    if (encima != null && y - altoAgachado < barraAbajo) {
      y = barraAbajo + altoAgachado;
      vy = max(0, vy);
    }
    if (nada) {
      // No pasa de la superficie (salvo saltando) ni del piso de la calle.
      if (vy > -600 && y < flote - agua) {
        y = flote - agua;
        vy = max(0, vy);
      }
      if (y > 0) {
        y = 0;
        vy = min(0, vy);
      }
    }
    suelo = false;
    _sobre = null;
    for (final p in plataformas) {
      final py = yDe(p);
      if (vy >= 0 && x > p.x - 16 && x < p.x + p.w + 16 && yAntes <= py + 1 && y >= py) {
        y = py;
        vy = 0;
        suelo = true;
        _sobre = p;
      }
    }
    for (final (k, p) in escalones.indexed) {
      if (hayEscalon(k) && vy >= 0 && x > p.x - 16 && x < p.x + p.w + 16 && yAntes <= p.y + 1 && y >= p.y) {
        y = p.y;
        vy = 0;
        suelo = true;
        // A los dos segundos de pisarlo se desvanece: no sirve para quedarse.
        if (escalonT[k] < 0) escalonT[k] = 0;
      }
    }
    enTecho = basurero && !suelo && _pisaCamion(yAntes);
    if (enTecho) suelo = true;
    final piso = pisoEn(x);
    if (sueloAntes && !suelo && vy >= 0 && piso > 0 && y > 0 && y < piso) y = piso; // Baja pegado al charco.
    if (minas && sueloAntes && !suelo && vy >= 0 && y < piso && piso - y < 16 && huecoEn(x) == null) y = piso; // Baja pegado a la colina.
    if (huecoEn(x) == null && grietaEn(x) == null && y >= piso && yAntes <= 24 + piso) {
      if (piso > 12 && vy > 250) {
        _chispas(x, 6, 10, 0xffa8c8d0, 200);
        sonar('agua');
      }
      y = piso;
      vy = 0;
      suelo = true;
      sueloX = x;
    } else if (y > 24 + piso) {
      // Dentro del hueco: no atraviesa las paredes.
      for (final h in huecos) {
        if (x > h.a - 40 && x < h.b + 40) x = x.clamp(h.a + 18, h.b - 18);
      }
      for (final g in grietas) {
        if (g.abierta && x > g.a - 40 && x < g.b + 40) x = x.clamp(g.a + 18, g.b - 18);
      }
    }
    if (inundado && !gano) {
      if (yAntes + agua <= 0 && y + agua > 0 && vy > 250) {
        _salpicar(x, 8);
        sonar('agua');
      }
      // El agua ya no ahoga: se camina por la calle o se nada. Solo se pierde si la ciudad se inunda.
      if (yAntes + agua <= flote && y + agua > flote && vy > 250 && agua >= aguaNado) _salpicar(x, 18);
      if (nada && rnd.nextDouble() < .06) _burbuja(x);
      if (nada && _avisado.add('nada')) _avisar('¡A nadar! En la superficie, salta para salir del agua');
    }
    if (cueva && y > 70) {
      // Cayó al río.
      _chispas(x, 12, 26, 0xffa8d8e8, 300);
      sonar('agua');
      _morir();
      return;
    }
    if (y > 330) {
      _morir();
      return;
    }

    invul -= dt;
    recarga -= dt;
    apunta += (ang - apunta) * min(1, dt * 24);
    _disparos(ang, dt);
    for (final p in plataformas) {
      if (p.tipo == 'barra' && (p.x - x).abs() < 190 && _avisado.add('barra')) _avisar('¡Agáchate para pasar!');
    }

    _tomarMangos();
    for (var k = 0; k < postes.length && !minas && !basurero; k++) {
      final p = postes[k];
      if (p.listo || (p.x - x).abs() > (sismo ? 100 : 70)) continue;
      if ((inundado || cueva || sismo) && (y - yPoste(p)).abs() > 3) continue; // Hay que subirse a la tarima.
      if (iguanas.any((i) => i.poste == k && i.viva && (!zoo || i.residente))) {
        if (avisoT < 0) _avisar(zoo ? _faltanEnJaula(k) : '¡Primero espanta a la iguana de la guaya!');
      } else if (suelo) {
        p.progreso += dt;
        if (rnd.nextDouble() < .3) _chispas(p.x, (cueva ? yPoste(p) : 0) - 90, 2, sismo ? 0xffff80b8 : 0xff8fe3ff, 160);
        if (p.progreso >= 1) _cumplir(p);
      }
    }
    if (margarita || paseo) _banderas();
    if (medanos) {
      _carreteras();
      _avisosMedanos();
    }
    if (sismo && !enJefe) {
      for (final (k, p) in postes.indexed) {
        if (!p.listo && x > p.x + 380 && _avisado.add('falta$k')) _avisar('¡Te faltó un centro de acopio! Está atrás');
      }
    }
    if (cueva && !enJefe) {
      if (enRio && _avisado.add('rio')) _avisar('¡El río! Salta los peldaños sin caer');
      for (final (k, p) in postes.indexed) {
        if (!p.listo && x > p.x + 330 && _avisado.add('falta$k')) _avisar('¡Te faltó una corneta! Está atrás');
      }
    }
    if (!enJefe && x > inicioJefe) {
      enJefe = true;
      puntoX = inicioJefe + nivel.puntoJefe.$1;
      puntoY = nivel.puntoJefe.$2;
      temblor = .8;
      sonar('ruge');
      _avisar('¡${nivel.jefe}!');
    }
  }

  /// Dispara con el botón de luz (en ráfagas, según el poder).
  void _disparos(double ang, double dt) {
    if (entrada.luz && recarga <= 0) {
      recarga = poder.espera * (mejoras.contains('rayo') ? .73 : 1);
      _rafaga = poder.rafaga;
      _rafagaT = 0;
    }
    if (_rafaga > 0 && (_rafagaT -= dt) <= 0) {
      _rafaga--;
      _rafagaT = .09;
      _disparar(ang);
    }
  }

  /// Recoge los mangos que toca.
  void _tomarMangos() {
    for (final (k, m) in mangos.indexed) {
      if (m.tomado) continue;
      final iman = mejoras.contains('iman') ? 55 : 0;
      if ((m.x - x).abs() > 42 + iman || m.y > y + 10 + iman || m.y < y - alto - 22 - iman) continue;
      m.tomado = true;
      if (enLinea) reclamos.add('m$k');
      sonar(m.dorado ? 'vida' : 'mango');
      _chispas(m.x, m.y, 8, 0xffffc93c);
      if (m.dorado) {
        _avisar(_sumarVida() ? '¡Mango dorado! +1 vida' : '¡Ya tienes $maxVidas vidas!');
      } else if (++cuentaMangos % mangosPorVida == 0 && _sumarVida()) {
        sonar('vida');
        _avisar('¡$mangosPorVida mangos! +1 vida');
      }
    }
  }

  /// Objetivo cumplido: poste reparado, corneta apagada, desagüe abierto, medicinas entregadas o incendio apagado.
  void _cumplir(Poste p) {
    p.listo = true;
    if (enLinea) reclamos.add('c${postes.indexOf(p)}');
    final antesX = puntoX;
    puntoX = p.x;
    puntoY = vuelo ? -260 : margarita ? yPoste(p) + 40 : lago ? 0 : yPoste(p);
    if (minas) {
      // Se revive en la orilla del pozo, no dentro del agua.
      final c = canalEn(p.x);
      puntoX = (c?.b ?? p.x) + 90;
      puntoY = 0;
    }
    sonar(carrera != null || huida != null ? 'libre' : cueva ? 'corneta' : sismo ? 'timbre' : vuelo ? 'apagado' : margarita || lago || medanos ? 'libre' : zoo ? 'jaula' : 'poste');
    if (medanos) sonar('tierra');
    if (minas) sonar('mango');
    if (basurero) puntoX = max(antesX, p.x);
    if (inundado) {
      _drena += aguaBaja;
      sonar('desague');
    }
    corazones = maxCorazones;
    reparados++;
    final todos = listos == postes.length;
    bombillos += todos ? 5 : 1; // El último trae 4 de premio.
    temblor = .15;
    _chispas(p.x, cueva ? yPoste(p) - 90 : sismo ? -150 : vuelo ? -200 : margarita ? yPoste(p) : lago ? -40 : zoo ? -180 : medanos ? -120 : minas ? fondoCanal - 30 : basurero ? -60 : -330, 40, cueva ? 0xff8fb8ff : sismo ? 0xffff80b8 : vuelo ? 0xffa8e4ff : margarita ? 0xffc8f4ff : lago ? 0xff7fe0ff : zoo ? 0xffb8ff9a : medanos ? 0xffff8ad8 : basurero ? 0xff8af06a : 0xffffe08a, 420);
    _avisar(todos ? nivel.avisoTodos : nivel.avisoObjetivo);
  }

  /// Duelo: pasó por un objetivo que ya cumplió el rival. No da puntos ni créditos, pero sí los
  /// corazones y el punto de control: ir detrás no debe dejarlo sin dónde revivir.
  void _puntoAjeno(double px) {
    puntoX = px;
    puntoY = 0;
    corazones = maxCorazones;
    sonar('libre');
  }

  /// Un disparo del poder: una o más líneas paralelas hacia donde se apunta.
  void _disparar(double ang) {
    fogonazo = .1;
    sonar(const ['luz', 'fuego', 'chorro', 'tierra'][poder.elemento.index]);
    final hacia = huida?.atras ?? false ? -1 : dir;
    final ux = hacia * cos(ang), uy = sin(ang), v = poder.velocidad;
    // En la avioneta sale del cañón del ala.
    final mano = huida?.colgado ?? false ? y - 150 : vuelo ? y - 24 : lago ? y - 80 : buceo || nada ? y - 30 : y - (agachado ? 44 : 72), largo = vuelo ? 40.0 : lago ? 60.0 : buceo || nada ? 66.0 : 46.0;
    for (var k = 0; k < poder.lineas; k++) {
      final m = k - (poder.lineas - 1) / 2;
      if (poder.abanico > 0) {
        // En abanico: todas salen del arma, cada una en su dirección (al frente, arriba y abajo).
        final a = ang + m * poder.abanico, wx = hacia * cos(a), wy = sin(a);
        proyectiles.add(Proyectil(TipoProy.luz, x + ux * largo, mano + uy * largo, wx * v, wy * v, poder: poder));
        continue;
      }
      final lado = m * (vuelo ? 30 : 44);
      proyectiles.add(Proyectil(TipoProy.luz, x + ux * largo - uy * lado, mano + uy * largo + ux * lado, ux * v, uy * v, poder: poder));
    }
    if (enLinea) tiros.add([(x + ux * largo).round(), (mano + uy * largo).round(), (ux * v).round(), (uy * v).round(), poderes.indexOf(poder)]);
  }

  /// Aparece adentro de la cueva.
  void _entrar() {
    entrando = -1;
    dentro = true;
    x = puntoX = sueloX = nivel.dentro;
    y = puntoY = 0;
    vx = vy = 0;
    suelo = true;
    _avisar('¡Apaga las cornetas para que duerman los guácharos!');
    avisoT = 4.5;
  }

  void _danar([double cuanto = 1]) {
    // Invisible: los golpes lo atraviesan como a un fantasma.
    if (invul > 0 || muerto >= 0 || gano || entrando >= 0 || invisible || _bloquea() > 0) return;
    if (guardia) {
      // Tsunami se atraviesa y ladra: este golpe no entra y te envuelve en su burbuja verde.
      // Cuando la burbuja se apaga, descansa antes de poder cubrirte otra vez.
      burbuja = duraBurbuja;
      petEspera = duraBurbuja + cadaGuardia;
      petAccion = 1;
      sonar('bloqueo');
      _chispas(x, y - 60, 16, 0xffffe050, 300);
      _avisar('¡Tsunami te protegió!');
      return;
    }
    sonar('dano');
    corazones -= cueva ? .5 : cuanto;
    invul = 1.4;
    temblor = .25;
    if (corazones <= 0) {
      corazones = 0;
      _morir();
    } else if (carrera != null) {
      carrera!.golpe = .5;
    } else if (persecucion != null) {
      persecucion!.golpe = .5;
      invul = 2.4; // Entre el tráfico, un respiro más largo.
    } else if (huida != null) {
      // Corriendo no se echa para atrás: tropieza y sigue.
      huida!.tropiezo = duraTropiezo;
    } else if (enVagon) {
      // En el carrito no se echa para atrás (caería al riel roto): solo da un saltico.
      vy = min(vy, -300);
      suelo = false;
    } else {
      vy = -420;
      // El golpe no te tira a un hoyo: si hay uno detrás, solo te levanta.
      vx = huecoEn(x - dir * 190) != null || huecoEn(x - dir * 95) != null ? 0 : -dir * 300;
    }
  }

  void _morir() {
    if (muerto >= 0 || gano) return;
    final vagon = enVagon, pozo = enPozo, revive = fenixListo;
    muerto = 0;
    if (basurero) _soltarBolsa();
    enTecho = false;
    _rafaga = 0;
    escudoT = 0;
    burbuja = 0;
    agachado = false;
    sonar('muerte');
    vy = buceo ? -160 : -720;
    vx = 0;
    temblor = .3;
    if (!revive) {
      vidas--;
      return;
    }
    // El Fénix: esta vez no pierde la vida.
    _enFinal ? fenixJefe = false : fenixRuta = false;
    resucitando = true;
    corazones = 0;
    _muereX = x;
    _muereY = y;
    final (rx, ry) = _dondeRenace(vagon: vagon, pozo: pozo);
    _renaceX = rx;
    _renaceY = ry;
    sonar('aguila');
    sonar('fuego');
  }

  /// Al final del paseo: se sube a la moto de agua que espera en el muelle.
  void _montar() {
    montado = true;
    montadoT = 0;
    x = nivel.muelle! + 70;
    y = 0;
    vy = 0;
    vx = veloMoto * .6;
    dir = 1;
    suelo = true;
    agachado = false;
    _rafaga = 0;
    proyectiles.clear();
    puntoX = max(puntoX, x);
    puntoY = 0;
    sonar('zambullida');
    _chispas(x, -10, 24, 0xddf0fff0, 320);
    if (nivel.avisoInicio != null) {
      _avisar(nivel.avisoInicio!);
      avisoT = 4.5;
    }
  }

  void _revivir() {
    muerto = -1;
    if (vidas <= 0) {
      perdio = true;
      return;
    }
    x = puntoX;
    y = puntoY;
    vy = vx = 0;
    if (inundado && !enJefe) {
      // Al revivir el agua da un respiro.
      agua = max(pisoAgua, min(agua - 60, 120));
      _drena = 0;
    }
    corazones = maxCorazones;
    invul = 2;
    escudoEspera = 0;
    if (nivel.muelle != null) montado = puntoX >= nivel.muelle!;
    if (lago) {
      y = 0;
      suelo = true;
      vx = veloMoto * .5;
      rayoT = 3;
    }
    if (carrera != null) _revivirCamion();
    if (persecucion != null) _revivirPatrulla();
    if (huida != null) _revivirHuida();
    grietas.clear();
    derrumbes.clear();
    sismoT = min(sismoT, sismoCada - 6); // Un respiro antes del próximo.
    escalonT.fillRange(0, escalonT.length, -1);
    proyectiles.clear();
    final j = jefe;
    if (enJefe && j != null) {
      j
        ..x = finArena - 350
        ..y = cueva ? -150 : vuelo ? -300 : margarita ? -260 : lago ? hondoJefe : zoo ? yRamaDer : basurero ? -300 : 0
        ..vx = 0
        ..vy = 0
        ..estado = medanos ? 'oculto' : 'espera'
        ..reloj = 1.5;
    }
    if (minas) _revivirMinas();
    if (basurero) _revivirBasurero();
  }

  void _iguana(Iguana i, double dt) {
    i.t += dt;
    i.golpe -= dt;
    if (!i.viva) {
      i.caida += dt;
      if (zoo && i.tipo != Tipo.jefe) {
        _llevarDormido(i);
      } else if (i.tipo != Tipo.jefe) {
        i.vy += 1500 * dt;
        i.y += i.vy * dt;
        i.x += i.vx * dt;
      } else if (vuelo) {
        // El águila se calma y se va volando.
        i.y -= 110 * dt;
        i.x += 70 * dt;
      } else if (lago) {
        // Barrilón se hunde despacio y el lago queda en paz.
        i.y += 70 * dt;
      } else if (margarita) {
        // La sirena se calma y se va nadando hacia la superficie.
        i.y = max(techoMar - 200, i.y - 90 * dt);
        i.x += 60 * dt;
      } else if (inundado) {
        // El bagre queda flotando panza arriba.
        i.y += (-agua + 96 - i.y).clamp(-300 * dt, 300 * dt);
      } else {
        i.y = min(0, i.y + 900 * dt);
      }
      return;
    }
    final activo = muerto < 0 && !gano && entrando < 0 && despegue < 0;
    if (enemigosRemotos) {
      // Lo mueve el anfitrión: aquí solo puede morder.
      i.reloj -= dt;
    } else {
      // En el duelo va por el jugador que tenga más cerca: mientras ataca, el rival es "el
      // jugador" (x, y), y luego todo vuelve a ser de este.
      final r = rival, sx = x, sy = y, svx = vx, sDentro = dentro;
      final alRival = r != null && _vaPorRival(i, r, activo);
      try {
        if (alRival) {
          x = r.x;
          y = r.y;
          vx = r.vx;
          if (cueva) dentro = r.x >= nivel.dentro;
          _callado = (i.x - sx).abs() > 1100;
        }
        final dx = x - i.x;
        if (dx.abs() <= 1500) {
          i.reloj -= i.tipo == Tipo.jefe && conSupernova ? dt * furiaSupernova : dt;
          _atacar(i, dt, dx, alRival || activo);
        }
      } finally {
        // Pase lo que pase, este jugador vuelve a ser él.
        x = sx;
        y = sy;
        vx = svx;
        dentro = sDentro;
        _callado = false;
      }
      if ((x - i.x).abs() > 1500) return;
    }
    _morder(i, activo);
  }

  /// ¿Va por el rival? El que esté más cerca, con un margen para que no cambie a cada rato.
  bool _vaPorRival(Iguana i, ({double x, double y, double vx}) r, bool activo) {
    // Este jugador no se puede atacar (murió, entra a la cueva…): va por el rival si lo tiene a la vista.
    if (!activo) return i.alRival = (r.x - i.x).abs() <= 1500;
    final yo = (x - i.x).abs() + (y - i.y).abs() * .5, el = (r.x - i.x).abs() + (r.y - i.y).abs() * .5;
    return i.alRival = i.alRival ? el < yo + 80 : el + 80 < yo;
  }

  /// Lo que hace cada enemigo; [x], [y] son los del jugador al que ataca.
  void _atacar(Iguana i, double dt, double dx, bool activo) {
    final cerca = dx.abs();
    if (minas && i.especie.startsWith('rata')) return _rataMinera(i, dt, dx, activo);
    if (i.especie == 'guaya') return _iguanaGuaya(i, dt, dx, activo);
    switch (i.tipo) {
      case Tipo.piso:
        _piso(i, dt, dx);
      case Tipo.cable:
        i.dir = i.x > postes[i.poste].x ? -1 : 1;
        i.boca = .5 + .5 * sin(i.t * 9);
        if (rnd.nextDouble() < .12) _chispas(i.x + i.dir * 62, i.y - 14, 2, 0xffa8ecff, 170);
        if (activo && i.reloj <= 0 && cerca < 560) {
          i.reloj = 3.1;
          sonar('chispa');
          _lanzar(TipoProy.chispa, i.x + i.dir * 60, i.y - 20, 250);
        }
      case Tipo.arbol || Tipo.mono:
        i.dir = dx > 0 ? 1 : -1;
        i.boca = i.reloj < .4 ? 1 : 0;
        if (activo && i.reloj <= 0 && cerca < 600 && cerca > 60) {
          i.reloj = i.tipo == Tipo.mono ? (vuelo ? 3.8 : zoo ? 2.3 : 3.4) : 2.7;
          // Tiro en parábola hacia donde está el jugador (en el aire, hacia la avioneta).
          final t = vuelo ? 1.0 : 1.15;
          const g = 1100.0;
          final destino = vuelo ? (y - altoAvion / 2) - (i.y - 40) : -40 - (i.y - 40);
          final lejos = vuelo ? dx + vx * t * .5 : huida != null ? dx + vx * t * .9 : dx;
          proyectiles.add(Proyectil(TipoProy.piedra, i.x, i.y - 40, lejos / t, destino / t - g * t / 2));
        }
      case Tipo.planea:
        i.dir = dx > 0 ? 1 : -1;
        if (i.bajo) {
          _piso(i, dt, dx);
        } else if (i.estado == 'vuela') {
          i.y += 170 * dt;
          i.x += i.dir * 210 * dt;
          if (i.y >= 0) {
            i.y = 0;
            i.bajo = true;
          }
        } else if (activo && cerca < 430) {
          i.estado = 'vuela';
        }
      case Tipo.sardina:
        buceo ? _sardinaMar(i, dt, dx, activo) : _sardina(i, dt, dx, activo);
      case Tipo.medusa:
        _medusa(i, dt, dx, activo);
      case Tipo.tiburon:
        _tiburon(i, dt, dx, activo);
      case Tipo.jefe:
        if (enJefe || rivalEnJefe) {
          basurero
              ? _zamurote(i, dt, dx, activo)
              : minas
              ? _ratazo(i, dt, dx, activo)
              : medanos
              ? _escorpion(i, dt, dx, activo)
              : zoo
              ? _mandril(i, dt, dx, activo)
              : vuelo
              ? _aguila(i, dt, dx, activo)
              : lago
              ? _tiburonJefe(i, dt, dx, activo)
              : margarita
              ? _sirena(i, dt, dx, activo)
              : inundado
              ? _bagre(i, dt, dx, activo)
              : cueva
              ? _murcielagon(i, dt, dx, activo)
              : sismo
              ? _rata(i, dt, dx, activo)
              : _jefe(i, dt, dx, activo);
        }
      case Tipo.serpiente:
        i.especie == 'arena' ? _culebra(i, dt, dx, activo) : _serpiente(i, dt, dx, activo);
      case Tipo.murcielago:
        _murcielago(i, dt, dx, activo);
      case Tipo.zamuro:
        if (i.estado == 'posado') {
          // Posado en la guaya del teleférico: no hace nada (el choque está en mundo_huida).
        } else {
          vuelo ? _zamuroVuelo(i, dt, dx, activo) : _zamuro(i, dt, dx, activo);
        }
      case Tipo.raton:
        _raton(i, dt, dx, activo);
      case Tipo.felino:
        _felino(i, dt, dx, activo);
      case Tipo.caiman:
        _caiman(i, dt, dx, activo);
      case Tipo.guacamaya:
        _guacamaya(i, dt, dx, activo);
      case Tipo.tortuga:
        _tortuga(i, dt, dx, activo);
    }
  }

  /// Si toca al jugador, le hace daño.
  void _morder(Iguana i, bool activo) {
    if (!activo) return;
    if (i.tipo == Tipo.murcielago && enRio) return;
    if (i.estado == 'posado') return;
    // Los peces solo hacen daño cuando saltan fuera del agua, o bajo el agua cuando embisten.
    if (i.tipo == Tipo.sardina && i.estado != (buceo ? 'carga' : 'salta')) return;
    // La sirena aturdida tampoco.
    if (i.tipo == Tipo.jefe && margarita && (i.estado == 'mareada' || !enJefe)) return;
    if (i.tipo == Tipo.jefe && inundado && i.estado != 'aire') return;
    // Mareado en el piso, el Murcielagón no hace daño: es el momento de atacarlo.
    if (i.tipo == Tipo.jefe && cueva && (!enJefe || i.estado == 'mareada')) return;
    // Los hermanos Ratazo, mareados tras el brinco, tampoco.
    if (i.tipo == Tipo.jefe && minas && i.estado == 'mareada') return;
    // Ni el Zamurote, mareado en el piso.
    if (i.tipo == Tipo.jefe && basurero && i.estado == 'mareada') return;
    // La rata cansada tampoco: es cuando más daño recibe.
    if (i.tipo == Tipo.jefe && sismo && i.estado == 'mareada') return;
    // Ni el águila aturdida.
    if (i.tipo == Tipo.jefe && vuelo && i.estado == 'mareada') return;
    // Barrilón muerde cuando sale de golpe; el tiburón, cuando se asoma. (Aquí y no en su ataque:
    // en el duelo el enemigo lo mueve uno solo y cada jugador revisa si a él lo alcanzó.)
    if (i.tipo == Tipo.jefe && lago) {
      if (i.estado == 'sube' && i.reloj > .2 && (x - i.x).abs() < 130 && y > -200) _danar(1);
      return;
    }
    // La descarga de la medusa alcanza alrededor.
    if (i.tipo == Tipo.medusa && i.estado == 'descarga') {
      final dx = x - i.x, dy = y - alto / 2 - (i.y - 48);
      if (dx * dx + dy * dy < 150 * 150 && invul <= 0 && !escudo) {
        _corrientazo();
        _danar(1);
      }
    }
    if (i.tipo == Tipo.tiburon && i.estado != 'asoma') return;
    if (!_muerdeZoo(i)) return;
    if (_bajoArena(i)) return;
    // El escorpión solo hace daño cuando embiste; después de morder se esconde.
    if (i.tipo == Tipo.jefe && medanos && i.estado != 'carga') return;
    if ((i.x - x).abs() < i.largo * .40 + (vuelo ? largoAvion * .75 : lago ? largoMoto * .6 : buceo || nada ? 44 : 12) && y > i.y - i.alto && y - alto < i.y) {
      if (i.tipo == Tipo.medusa) _corrientazo();
      _danar(buceo && i.tipo == Tipo.sardina ? .5 : i.tipo == Tipo.sardina ? maxCorazones / 2 : i.tipo == Tipo.raton || (zoo && _leve(i)) ? .5 : 1);
      if (i.tipo == Tipo.jefe && medanos && !enemigosRemotos) {
        i
          ..estado = 'hunde'
          ..reloj = .28;
        _chispas(i.x, -6, 16, 0xffe8b070, 260);
      }
    }
  }

  void _piso(Iguana i, double dt, double dx) {
    final embiste = dx.abs() < 330 && y > -90;
    if (embiste) {
      i.dir = dx > 0 ? 1 : -1;
    } else if ((i.x - i.x0).abs() > 150 && (i.x - i.x0) * i.dir > 0) {
      i.dir = -i.dir;
    }
    final nx = i.x + i.dir * (embiste ? 165 : 75) * dt;
    final choca = plataformas.any((p) => p.solida && nx + i.dir * 60 > p.x && nx + i.dir * 60 < p.x + p.w);
    if (choca || huecoEn(nx + i.dir * 70) != null) {
      if (!embiste) i.dir = -i.dir;
    } else {
      i.x = nx;
    }
    i.boca = embiste ? .5 + .5 * sin(i.t * 10) : 0;
  }

  void _lanzar(TipoProy t, double px, double py, double v) {
    final a = atan2(y - 60 - py, x - px);
    proyectiles.add(Proyectil(t, px, py, cos(a) * v, sin(a) * v));
  }

  /// La Iguanota: cada ataque se anuncia y tiene su forma de esquivarlo.
  ///   roca    -> sombra roja en el piso: moverse
  ///   lanza   -> piedra alta: agacharse; piedra baja: saltar
  ///   salto   -> correr por debajo y saltar la onda
  ///   pisoteo -> se abren grietas: apartarse antes o saltarlas
  ///   embiste -> subir a los escalones y saltarla, o cubrirse; si choca queda mareada (doble daño)
  void _jefe(Iguana i, double dt, double dx, bool activo) {
    final furia = i.vida < vidaFuriaJefe;
    final frente = i.x + i.dir * 150;
    i.boca = 0;
    switch (i.estado) {
      case 'espera':
        i.dir = dx > 0 ? 1 : -1;
        i.x += i.dir * 55 * dt;
        if (i.reloj <= 0 && activo) {
          // Si el jugador se queda arriba de los escalones, usa ataques que llegan hasta allá.
          final op = y < -150 ? ['roca', 'salto', 'escupe'] : ['roca', 'lanza', 'salto', 'embiste', 'escupe', 'rueda', 'pisoteo'];
          op.remove(i.ultimo);
          i.ultimo = i.estado = op[rnd.nextInt(op.length)];
          i.alta = rnd.nextBool();
          i.segunda = false;
          i.reloj = i.estado == 'embiste' ? .8 : .85;
          if (i.estado != 'lanza') sonar('ruge');
        }
      case 'roca':
        i.boca = 1;
        temblor = max(temblor, .1);
        if (i.reloj <= 0) {
          // Una roca grande donde está el jugador; con furia, otra a un lado.
          proyectiles.add(Proyectil(TipoProy.roca, x, -780, 0, 0, espera: .5));
          if (furia) proyectiles.add(Proyectil(TipoProy.roca, x + (rnd.nextBool() ? 320 : -320), -780, 0, 0, espera: 1.0));
          _descansa(i, 2.0);
        }
      case 'pisoteo':
        i.boca = .6;
        if (i.reloj <= 0) {
          temblor = .5;
          sonar('piedra');
          _chispas(frente - i.dir * 40, -8, 24, 0xff9a8f80);
          double dentro(double v) => v.clamp(inicioJefe + 120, finArena - 100);
          grietas.add(Grieta(dentro(x)));
          if (furia) grietas.add(Grieta(dentro(x + (x < (inicioJefe + finArena) / 2 ? 290 : -290))));
          _descansa(i, 1.9);
        }
      case 'lanza':
        i.boca = 1;
        i.dir = dx > 0 ? 1 : -1;
        if (i.reloj <= 0) {
          sonar('lanza');
          proyectiles.add(Proyectil(TipoProy.lanzada, frente, i.alta ? -118 : -30, i.dir * 430, 0));
          if (furia && !i.segunda) {
            i.segunda = true;
            i.alta = !i.alta;
            i.reloj = .95;
          } else {
            _descansa(i, 1.4);
          }
        }
      case 'escupe':
        i.boca = 1;
        if (i.reloj <= 0) {
          sonar('chispa');
          for (var k = -1; k <= 1; k++) {
            final a = atan2(y - 60 - (i.y - 170), x - i.x) + k * .24;
            proyectiles.add(Proyectil(TipoProy.chispa, frente, i.y - 170, cos(a) * 340, sin(a) * 340));
          }
          _descansa(i, 1.4);
        }
      case 'rueda':
        i.boca = i.reloj < .5 ? 1 : 0;
        if (i.reloj <= 0) {
          sonar('lanza');
          proyectiles.add(Proyectil(TipoProy.rodante, i.x + i.dir * 170, -34, i.dir * 300, 0));
          _descansa(i, 1.6);
        }
      case 'salto':
        // Se agacha para avisar.
        i.dir = dx > 0 ? 1 : -1;
        if (i.reloj <= 0) {
          i.estado = 'aire';
          i.vy = -1100;
          i.vx = (x.clamp(inicioJefe + 150, finArena - 150) - i.x).clamp(-650.0, 650.0);
        }
      case 'aire':
        i.boca = 1;
        i.vy += 2100 * dt;
        i.x += i.vx * dt;
        i.y += i.vy * dt;
        if (i.y >= 0) {
          i.y = i.vy = i.vx = 0;
          temblor = .45;
          sonar('piedra');
          for (final s in [-1, 1]) {
            proyectiles.add(Proyectil(TipoProy.onda, i.x + s * 130, -16, s * 360, 0));
          }
          _descansa(i, 1.5);
        }
      case 'embiste':
        // Primero avisa (se agacha) y después sale corriendo.
        if (i.reloj > 0) {
          i.dir = dx > 0 ? 1 : -1;
          i.boca = .6;
        } else {
          i.boca = 1;
          i.x += i.dir * (furia ? 560 : 470) * dt;
          if (i.x < inicioJefe + 130 || i.x > finArena - 130) {
            i.x = i.x.clamp(inicioJefe + 130, finArena - 130);
            temblor = .4;
            sonar('piedra');
            i.estado = 'mareada';
            i.reloj = 1.9;
          }
        }
      case 'mareada':
        if (i.reloj <= 0) _descansa(i, 1);
    }
    i.x = i.x.clamp(inicioJefe + 120, finArena - 120);
  }

  void _salpicar(double px, int n) => _chispas(px, -agua, n, 0xffc8ecff, 230);

  void _burbuja(double px) =>
      particulas.add(Particula(px + (rnd.nextDouble() - .5) * 120, -agua + 4, 0, -150, .35, 0xccd8f4ff, 3 + rnd.nextDouble() * 3));

  /// El agua sube sin parar; cada desagüe la baja, pero cada vez menos.
  void _marea(double dt) {
    if (gano) {
      agua = max(aguaMin, agua - 45 * dt);
      return;
    }
    if (enJefe) {
      agua += (aguaJefe - agua).clamp(-40 * dt, 14 * dt);
      _drena = 0;
      return;
    }
    if (muerto < 0) agua += aguaSube * dt;
    if (_drena > 0 && agua > pisoAgua) {
      final d = min(_drena, 60 * dt);
      _drena -= d;
      agua -= d;
    } else {
      _drena = 0;
    }
    if (cuenta < 30 && _avisado.add('cuenta$listos')) _avisar('¡Apúrate! Abre el próximo desagüe');
    if (agua >= aguaMax) {
      perdio = inundada = true;
      sonar('muerte');
    }
  }

  /// Sardina: nada a ras del agua y salta hacia el jugador. Solo hace daño en el aire.
  void _sardina(Iguana i, double dt, double dx, bool activo) {
    final nado = -agua + 34;
    switch (i.estado) {
      case 'salta':
        i.vy += 1300 * dt;
        i.x += i.vx * dt;
        i.y += i.vy * dt;
        if (i.vy > 0 && i.y >= nado) {
          i.y = nado;
          i.estado = 'espera';
          i.reloj = 2.6 + rnd.nextDouble() * 3;
          _salpicar(i.x, 8);
          sonar('agua');
          if (i.bajo) i.caida = 5; // Las que llama el bagre se van.
        }
      case 'avisa':
        // Burbujea un momento antes de saltar.
        // No todas van por el jugador: muchas saltan hacia donde iban, o caen cerca de él.
        if (!i.segunda) i.dir = dx > 0 ? 1 : -1;
        i.y = nado;
        if (i.reloj <= 0) {
          const t = .55, g = 1300.0;
          final lejos = i.segunda ? i.dir * (120 + rnd.nextDouble() * 200) : dx + (rnd.nextDouble() - .5) * 420;
          i.vx = (lejos / t).clamp(-430.0, 430.0);
          final sube = i.segunda ? -90 - rnd.nextDouble() * 220 : (y - 55 - i.y).clamp(-330.0, -90.0);
          i.vy = sube / t - g * t / 2;
          i.estado = 'salta';
          _salpicar(i.x, 8);
          sonar('agua');
        }
      default:
        if ((i.x - i.x0).abs() > 160 && (i.x - i.x0) * i.dir > 0) i.dir = -i.dir;
        i.x += i.dir * 70 * dt;
        i.y = nado;
        if (activo && i.reloj <= 0 && dx.abs() < 520) {
          i.estado = 'avisa';
          i.reloj = .6;
          i.segunda = rnd.nextDouble() < .45;
        }
    }
  }

  /// El Bagre: nada medio sumergido y cada ataque se anuncia.
  ///   salto    -> burbujas donde va a salir: apartarse
  ///   escupe   -> saca la cabeza y lanza tres chorros: saltar o cubrirse
  ///   ola      -> coletazo que manda una ola: saltarla
  ///   cardumen -> llama sardinas que saltan
  void _bagre(Iguana i, double dt, double dx, bool activo) {
    final furia = i.vida < vidaFuriaJefe;
    final nado = -agua + 60;
    void hacia(double meta, double v) => i.y += (meta - i.y).clamp(-v * dt, v * dt);
    i.boca = 0;
    switch (i.estado) {
      case 'espera':
        i.dir = dx > 0 ? 1 : -1;
        if (dx.abs() > 240) i.x += i.dir * 80 * dt;
        hacia(nado, 260);
        if (i.reloj <= 0 && activo) {
          final op = ['salto', 'escupe', 'ola', 'cardumen']..remove(i.ultimo);
          i.ultimo = i.estado = op[rnd.nextInt(op.length)];
          i.segunda = false;
          i.reloj = i.estado == 'salto' ? 1.3 : .9;
          sonar('ruge');
        }
      case 'salto':
        // Se hunde, persigue por debajo y deja de moverse un instante antes de salir.
        hacia(min(40, nado + 150), 500);
        if (i.reloj > .6) i.x += (x - i.x).clamp(-380 * dt, 380 * dt);
        if (rnd.nextDouble() < .6) _burbuja(i.x);
        if (i.reloj <= 0) {
          i.estado = 'aire';
          i.vy = -1250;
          temblor = .2;
          sonar('agua');
          _salpicar(i.x, 30);
        }
      case 'aire':
        i.boca = 1;
        i.vy += 2100 * dt;
        i.y += i.vy * dt;
        if (i.vy > 0 && i.y >= nado) {
          i.y = nado;
          temblor = .4;
          sonar('piedra');
          _salpicar(i.x, 40);
          if (furia) {
            // Al caer levanta olas a los dos lados.
            for (final s in [-1, 1]) {
              proyectiles.add(Proyectil(TipoProy.ola, i.x + s * 150, -agua, s * 300, 0));
            }
          }
          _descansa(i, 1.5);
        }
      case 'escupe':
        i.dir = dx > 0 ? 1 : -1;
        i.boca = 1;
        hacia(nado - 90, 300);
        if (i.reloj <= 0) {
          sonar('lanza');
          final bx = i.x + i.dir * 140, by = i.y - 70;
          for (var k = -1; k <= 1; k++) {
            final a = atan2(y - 60 - by, x - bx) + k * .22;
            proyectiles.add(Proyectil(TipoProy.gota, bx, by, cos(a) * 380, sin(a) * 380));
          }
          if (furia && !i.segunda) {
            i.segunda = true;
            i.reloj = .7;
          } else {
            _descansa(i, 1.4);
          }
        }
      case 'ola':
        i.dir = dx > 0 ? 1 : -1;
        i.boca = .5;
        hacia(nado - 30, 200);
        if (i.reloj <= 0) {
          sonar('lanza');
          _salpicar(i.x + i.dir * 150, 20);
          proyectiles.add(Proyectil(TipoProy.ola, i.x + i.dir * 150, -agua, i.dir * (furia ? 400.0 : 330.0), 0));
          _descansa(i, 1.6);
        }
      case 'cardumen':
        i.boca = 1;
        hacia(nado - 40, 200);
        if (i.reloj <= 0) {
          for (var k = 0; k < (furia ? 3 : 2); k++) {
            _nuevas.add(
              Iguana(Tipo.sardina, (x + (k - 1) * 260).clamp(inicioJefe + 40, finArena - 40), -agua + 34)
                ..bajo = true
                ..estado = 'avisa'
                ..reloj = .6 + k * .45,
            );
          }
          _descansa(i, 1.8);
        }
    }
    i.x = i.x.clamp(inicioJefe + 150, finArena - 150);
  }

  /// Serpiente colgada de una rama: sisea y después se descuelga. Se pasa corriendo, agachado o espantándola.
  void _serpiente(Iguana i, double dt, double dx, bool activo) {
    i.dir = dx > 0 ? 1 : -1;
    void hacia(double meta, double v) => i.y += (meta - i.y).clamp(-v * dt, v * dt);
    i.boca = i.estado == 'espera' || i.estado == 'sube' ? 0 : 1;
    switch (i.estado) {
      case 'avisa':
        if (i.reloj <= 0) {
          i.estado = 'ataca';
          i.reloj = .7;
        }
      case 'ataca':
        hacia(vuelo ? i.y0 + bajaSerpiente : yMordida, 700);
        if (i.reloj <= 0) {
          i.estado = 'sube';
          i.reloj = 1.6;
        }
      default:
        hacia(i.y0, 160);
        if (i.reloj <= 0) {
          i.estado = 'espera';
          // En el aire solo se descuelga si la avioneta pasa por debajo de su rama.
          if (activo && dx.abs() < 190 && (!vuelo || (y > i.y0 - 30 && y - altoAvion < i.y0 + bajaSerpiente + 20))) {
            i.estado = 'avisa';
            i.reloj = .6;
            sonar('siseo');
          }
        }
    }
  }

  /// Vuela suavemente hacia un punto.
  void _vuela(Iguana i, double px, double py, double v, double dt) {
    final ex = px - i.x, ey = py - i.y, d = max(1.0, sqrt(ex * ex + ey * ey)), k = min(v, d * 4), f = min(1.0, dt * 6);
    i
      ..vx += (ex / d * k - i.vx) * f
      ..vy += (ey / d * k - i.vy) * f
      ..x += i.vx * dt
      ..y += i.vy * dt;
  }

  /// Onda de sonido desde la boca de un murciélago.
  void _grita(double px, double py, double v, [double giro = 0]) {
    final a = atan2(y - 60 - py, x - px) + giro;
    proyectiles.add(Proyectil(TipoProy.sonido, px, py, cos(a) * v, sin(a) * v));
  }

  /// Murciélago: ronda arriba; a ratos avisa y se lanza, o baja y grita una onda de sonido.
  /// Nunca atacan más de dos a la vez.
  void _murcielago(Iguana i, double dt, double dx, bool activo) {
    i.dir = dx > 0 ? 1 : -1;
    i.boca = 0;
    if (enRio && i.estado != 'espera') i.estado = 'espera'; // Lo dejan cruzar tranquilo.
    switch (i.estado) {
      case 'mira':
        _vuela(i, i.x, i.y, 60, dt);
        if (i.reloj <= 0) {
          if (i.alta) {
            i
              ..estado = 'pica'
              ..metaX = x + i.dir * 90
              ..metaY = y - 48
              ..reloj = 1.6;
          } else {
            i
              ..estado = 'baja'
              ..reloj = 1.3;
          }
        }
      case 'pica':
        i.dir = i.metaX > i.x ? 1 : -1;
        _vuela(i, i.metaX, i.metaY, 300, dt);
        if (i.reloj <= 0 || (i.metaX - i.x).abs() < 30) {
          i
            ..estado = 'sube'
            ..reloj = 1.3;
        }
      case 'baja':
        _vuela(i, x - i.dir * 250, y - 46, 260, dt);
        if (i.reloj <= 0) {
          i
            ..estado = 'grita'
            ..reloj = .6;
        }
      case 'grita':
        i.boca = 1;
        _vuela(i, i.x, y - 46, 70, dt);
        if (i.reloj <= 0) {
          sonar('chillido');
          if (activo) _grita(i.x + i.dir * 34, i.y - 24, vuelo ? 200 : 240);
          i
            ..estado = 'sube'
            ..reloj = 1.4;
        }
      case 'sube':
        _vuela(i, i.x - i.dir * 60, i.y0, 230, dt);
        if (i.reloj <= 0) {
          i
            ..estado = 'espera'
            ..reloj = vuelo ? 2.6 + rnd.nextDouble() * 1.6 : 1.4 + rnd.nextDouble() * 1.2;
        }
      default:
        _vuela(i, i.x0 + sin(i.t * .9) * 150, i.y0 + sin(i.t * 2.1) * 34, 190, dt);
        final atacan = iguanas.where((o) => o.tipo == Tipo.murcielago && o.viva && o.estado != 'espera' && o.estado != 'sube').length;
        // Volando, ataca uno a la vez.
        if (activo && (dentro || vuelo || medanos) && !enRio && i.reloj <= 0 && dx.abs() < 540 && atacan < (vuelo ? 1 : 2)) {
          i
            ..estado = 'mira'
            ..alta = rnd.nextBool()
            ..reloj = .5;
        }
    }
  }

  /// Arroja un ladrillo en arco, como la rata, para que caiga en [destino] (al nivel del jugador).
  void _arrojar(double px, double py, double destino) {
    const t = 1.0, g = 900.0;
    proyectiles.add(Proyectil(TipoProy.ladrillo, px, py, (destino - px) / t, (y - 40 - py) / t - g * t / 2));
  }

  /// Zamuros en pareja, siempre separados y por turnos:
  ///   el de arriba va y viene y suelta ladrillos; el de abajo avisa y se lanza en picada.
  void _zamuro(Iguana i, double dt, double dx, bool activo) {
    // En el duelo, los que llamó el jefe le llegan al invitado sin su pareja.
    final otro = i.par?.viva ?? false ? i.par : null;
    // Solo, sin su pareja, ataca igual pero con calma.
    void cede() => otro?.reloj = max(otro.reloj, 1.5);
    if (i.alta) {
      i.y = i.y0 + sin(i.t * 1.8) * 20;
      // Va y viene por su zona, sin perseguir al jugador.
      if ((i.x - i.x0).abs() > 380 && (i.x - i.x0) * i.dir > 0) i.dir = -i.dir;
      i.x += i.dir * 165 * dt;
      final libre = otro?.estado != 'pica' && otro?.estado != 'avisa';
      if (activo && i.reloj <= 0 && libre && dx.abs() < 650) {
        // Ataca cada tanto y al azar: a veces suelta el ladrillo donde va, a veces lo tira
        // hacia la zona del jugador, sin apuntarle justo.
        i.reloj = 2.6 + rnd.nextDouble() * 2.4;
        cede();
        sonar('graznido');
        if (rnd.nextBool()) {
          proyectiles.add(Proyectil(TipoProy.ladrillo, i.x, i.y + 22, i.dir * 80, 30));
        } else {
          _arrojar(i.x, i.y + 22, x + (rnd.nextDouble() - .5) * 520);
        }
      }
      return;
    }
    switch (i.estado) {
      case 'avisa':
        i.dir = dx > 0 ? 1 : -1;
        if (i.reloj <= 0) {
          i
            ..estado = 'pica'
            ..reloj = 1.3
            // Se lanza hacia la zona del jugador, no justo encima.
            ..metaX = x + (rnd.nextDouble() - .5) * 320
            ..metaY = y - 42;
        }
      case 'pica':
        i.dir = i.metaX > i.x ? 1 : -1;
        _vuela(i, i.metaX, i.metaY, 480, dt);
        if (i.reloj <= 0 || (i.metaX - i.x).abs() + (i.metaY - i.y).abs() < 45) {
          i
            ..estado = 'sube'
            ..reloj = 1.5;
        }
      case 'sube':
        _vuela(i, i.x + i.dir * 160, i.y0, 260, dt);
        if (i.reloj <= 0) {
          i
            ..estado = 'espera'
            ..reloj = 2.2 + rnd.nextDouble() * 2.6;
        }
      default:
        // Vuela más rápido y ondulado que su pareja.
        if ((i.x - i.x0).abs() > 240 && (i.x - i.x0) * i.dir > 0) i.dir = -i.dir;
        i.x += i.dir * 215 * dt;
        i.y += ((i.y0 + sin(i.t * 3.3) * 40) - i.y) * min(1, dt * 4);
        i.vx = i.vy = 0;
        if (activo && i.reloj <= 0 && dx.abs() < 480) {
          cede();
          sonar('graznido');
          if (rnd.nextDouble() < .35 && dx.abs() > 200) {
            // A veces, en vez de lanzarse, le arroja un ladrillo.
            i.dir = dx > 0 ? 1 : -1;
            _arrojar(i.x, i.y + 22, x + (rnd.nextDouble() - .5) * 460);
            i.reloj = 2.4 + rnd.nextDouble() * 2;
          } else {
            i
              ..estado = 'avisa'
              ..reloj = .5;
          }
        }
    }
  }

  /// Ratón: recorre un buen tramo, corre muy rápido hacia el jugador, se pasa de largo y vuelve.
  /// Salta hacia el jugador si está arriba o muy cerca, y salta los escombros.
  void _raton(Iguana i, double dt, double dx, bool activo) {
    const g = 1500.0;
    if (i.estado == 'salta') {
      i.vy += g * dt;
      final ny = i.y + i.vy * dt;
      i.x = (i.x + i.vx * dt).clamp(40.0, finArena - 30);
      final s = i.vy > 0 ? _pisoRaton(i.x, i.y, ny) : null;
      if (s != null) {
        i
          ..y = s
          ..vy = 0
          ..vx = 0
          ..estado = 'corre';
        return;
      }
      i.y = ny;
      // Cayó en un hoyo.
      if (i.y > 30) i.caida = 0;
      return;
    }
    // Se le acabó el piso (borde de una losa, o se abrió un hoyo): cae.
    if (_pisoRaton(i.x, i.y - 2, i.y + 2) == null) {
      i
        ..estado = 'salta'
        ..vx = i.dir * 140
        ..vy = 0;
      return;
    }
    final corre = activo && dx.abs() < 760;
    final dy = y - i.y;
    void salta(double alto, double ancho) {
      final v = sqrt(2 * g * alto);
      i
        ..estado = 'salta'
        ..vy = -v
        ..vx = (ancho / (2 * v / g)).clamp(-430.0, 430.0)
        ..reloj = 1.3;
      sonar('raton');
    }

    if (activo && i.reloj <= 0) {
      // El jugador está arriba (en una losa o saltando) y cerca: brinca hacia él.
      if (dy < -60 && dy > -300 && dx.abs() < 320) {
        i.dir = dx > 0 ? 1 : -1;
        salta(min(-dy + 60, 300), dx * 1.1);
        return;
      }
      // Muy cerca en el piso: a veces se le lanza encima.
      if (dx.abs() < 190 && dy.abs() < 40 && rnd.nextDouble() < dt * 1.6) {
        i.dir = dx > 0 ? 1 : -1;
        salta(110, dx * 1.3);
        return;
      }
    }
    if (i.reloj <= 0) {
      if (corre && dx * i.dir < -180) i.dir = -i.dir;
      // Sin el jugador cerca recorre un buen tramo, no se queda en un sitio.
      if (!corre && (i.x - i.x0).abs() > 420 && (i.x - i.x0) * i.dir > 0) i.dir = -i.dir;
    }
    final nx = i.x + i.dir * (corre ? 360 : 190) * dt;
    final pila = plataformas.where((p) => p.solida && nx + i.dir * 34 > p.x && nx + i.dir * 34 < p.x + p.w && p.y < i.y - 5).firstOrNull;
    if (pila != null && i.y > -5) {
      // Un escombro adelante: lo salta.
      salta(i.y - pila.y + 50, i.dir * (pila.w + 120));
      i.reloj = .4;
      return;
    }
    final hoyo = i.y > -5 ? [60, 120, 180].map((d) => huecoEn(nx + i.dir * d)).nonNulls.firstOrNull : null;
    if (hoyo != null && corre && dx * i.dir > 0 && (x - (hoyo.a + hoyo.b) / 2) * i.dir > 0) {
      // El jugador está al otro lado: salta el hoyo al llegar al borde.
      final borde = i.dir > 0 ? hoyo.a : hoyo.b;
      if ((borde - i.x).abs() < 70) {
        salta(100, (i.dir > 0 ? hoyo.b + 80 : hoyo.a - 80) - i.x);
        i.reloj = .6;
      } else {
        i.x = nx;
      }
    } else if (hoyo != null || nx < 40 || nx > finArena - 30) {
      i.dir = -i.dir;
      i.reloj = .5;
    } else {
      i.x = nx;
    }
  }

  /// Dónde se para un ratón que baja de [y0] a [y1] en [px]: una plataforma o el piso; null = aire o hoyo.
  double? _pisoRaton(double px, double y0, double y1) {
    double? mejor;
    for (final p in plataformas) {
      final py = yDe(p);
      if (px > p.x - 6 && px < p.x + p.w + 6 && py >= y0 - 1 && py <= y1 && (mejor == null || py < mejor)) mejor = py;
    }
    if (mejor == null && y0 <= 1 && y1 >= 0 && huecoEn(px) == null) mejor = 0;
    return mejor;
  }

  /// La Rata Terremoto: cada ataque se anuncia.
  ///   pisoton  -> se alza y pisa: tiembla, se abren grietas y salen ondas; después queda cansada (doble daño)
  ///   escombro -> arroja tres ladrillos: moverse entre las sombras
  ///   roca     -> con el temblor cae un peñasco sobre la sombra roja
  ///   embiste  -> corre: subirse a una losa o saltarla; si choca queda cansada
  ///   ratones  -> llama a dos ratones
  void _rata(Iguana i, double dt, double dx, bool activo) {
    final furia = i.vida < vidaFuriaJefe;
    void cansa(double s) {
      i
        ..estado = 'mareada'
        ..reloj = s;
    }

    // Descansa poco: es más agresiva que los otros jefes.
    void descansa(double s) => _descansa(i, s * .72);

    i.boca = 0;
    switch (i.estado) {
      case 'espera':
        i.dir = dx > 0 ? 1 : -1;
        if (dx.abs() > 220) i.x += i.dir * 80 * dt;
        if (i.reloj <= 0 && activo) {
          final solo = !iguanas.any((o) => o.tipo == Tipo.raton && o.viva && o.x > inicioJefe - 100);
          // Pisotea más que nada: cada pisotón raja el piso.
          final op = y < -120 ? ['roca', 'escombro', 'pisoton'] : ['pisoton', 'pisoton', 'escombro', 'roca', 'embiste', if (solo) 'ratones'];
          op.remove(i.ultimo);
          i.ultimo = i.estado = op[rnd.nextInt(op.length)];
          i.reloj = i.estado == 'pisoton' ? .95 : .8;
          sonar('ruge');
        }
      case 'pisoton':
        i.boca = .6;
        if (i.reloj <= 0) {
          temblor = 1.3;
          sonar('sismo');
          sonar('piedra');
          _chispas(i.x + i.dir * 70, -8, 30, 0xffb8a890, 380);
          // Raja el piso donde está el jugador (el hoyo queda) y, con furia, también a un lado.
          final antes = derrumbes.length;
          if (huecos.where((h) => h.a > inicioJefe).length < 2) _rajar(x, .7);
          if (furia) _rajar(x + (x < (inicioJefe + finArena) / 2 ? 330 : -330), .7);
          // Si ya no cabe un hoyo, la grieta se abre un rato y se cierra.
          if (derrumbes.length == antes) grietas.add(Grieta(x.clamp(inicioJefe + 120, finArena - 100)));
          for (final s in [-1, 1]) {
            proyectiles.add(Proyectil(TipoProy.onda, i.x + s * 130, -16, s * 360, 0));
          }
          proyectiles.add(Proyectil(TipoProy.roca, x + (rnd.nextBool() ? 280 : -280), -780, 0, 0, espera: .6));
          cansa(furia ? 1.0 : 1.3);
        }
      case 'escombro':
        i
          ..boca = 1
          ..dir = dx > 0 ? 1 : -1;
        if (i.reloj <= 0) {
          sonar('lanza');
          const t = 1.1, g = 900.0;
          final px = i.x + i.dir * 60, py = i.y - 190;
          for (var k = -1; k <= (furia ? 2 : 1); k++) {
            final destino = x + k * 180 - px;
            proyectiles.add(Proyectil(TipoProy.ladrillo, px, py, destino / t, (-40 - py) / t - g * t / 2));
          }
          descansa(1.5);
        }
      case 'roca':
        i.boca = 1;
        temblor = max(temblor, .25);
        if (i.reloj <= 0) {
          proyectiles.add(Proyectil(TipoProy.roca, x, -780, 0, 0, espera: .5));
          proyectiles.add(Proyectil(TipoProy.roca, x + (rnd.nextBool() ? 320 : -320), -780, 0, 0, espera: .9));
          if (furia) proyectiles.add(Proyectil(TipoProy.roca, x + (rnd.nextBool() ? 560 : -560), -780, 0, 0, espera: 1.3));
          descansa(1.8);
        }
      case 'embiste':
        if (i.reloj > 0) {
          i.dir = dx > 0 ? 1 : -1;
          i.boca = .6;
        } else {
          i.boca = 1;
          i.x += i.dir * (furia ? 640 : 540) * dt;
          if (i.x < inicioJefe + 130 || i.x > finArena - 130) {
            temblor = .4;
            sonar('piedra');
            cansa(1.4);
          }
        }
      case 'ratones':
        i.boca = 1;
        if (i.reloj <= 0) {
          sonar('raton');
          for (final s in [-1, 1]) {
            final rx = (x + s * 420).clamp(inicioJefe + 40, finArena - 60);
            if (huecoEn(rx) != null) continue;
            _nuevas.add(Iguana(Tipo.raton, rx, 0)
              ..dir = -s
              ..reloj = 0);
          }
          descansa(2);
        }
      case 'mareada':
        if (i.reloj <= 0) descansa(1);
    }
    i.x = i.x.clamp(inicioJefe + 120, finArena - 120);
  }

  /// El Murcielagón: ataca por aire y por tierra, y cada ataque se anuncia.
  ///   sonido -> grita ondas de sonido en abanico: pasar entre ellas o cubrirse
  ///   picada -> sube, marca una sombra roja y cae: apartarse; queda mareado (doble daño)
  ///   tierra -> aterriza, se arrastra hacia el jugador y golpea el piso: alejarse y saltar la onda
  ///   llama  -> llama a dos murciélagos
  void _murcielagon(Iguana i, double dt, double dx, bool activo) {
    final furia = i.vida < vidaFuriaJefe;
    void ondas() {
      temblor = .4;
      sonar('piedra');
      _chispas(i.x, -8, 20, 0xff9a8f80);
      for (final s in [-1, 1]) {
        proyectiles.add(Proyectil(TipoProy.onda, i.x + s * 110, -16, s * 300, 0));
      }
    }

    i.boca = 0;
    switch (i.estado) {
      case 'espera':
        i.dir = dx > 0 ? 1 : -1;
        // Sube y baja: en lo más bajo se le puede pegar de frente.
        _vuela(i, x - i.dir * 290, -100 - 60 * sin(i.t * 1.6), 190, dt);
        if (i.reloj <= 0 && activo) {
          final solo = !iguanas.any((o) => o.tipo == Tipo.murcielago && o.viva && o.x > inicioJefe);
          final op = ['sonido', 'picada', 'tierra', if (solo) 'llama']..remove(i.ultimo);
          i.ultimo = i.estado = op[rnd.nextInt(op.length)];
          i.segunda = false;
          i.reloj = i.estado == 'picada' ? 1.3 : 1;
          sonar(i.estado == 'sonido' || i.estado == 'llama' ? 'chillido' : 'ruge');
        }
      case 'sonido':
        i.dir = dx > 0 ? 1 : -1;
        i.boca = 1;
        _vuela(i, i.x, -70, 120, dt);
        if (i.reloj <= 0) {
          sonar('chillido');
          for (var k = -1; k <= 1; k++) {
            _grita(i.x + i.dir * 60, i.y - 105, 270, k * .34);
          }
          if (furia && !i.segunda) {
            i.segunda = true;
            i.reloj = .9;
          } else {
            _descansa(i, 1.9);
          }
        }
      case 'picada':
        // Sigue al jugador desde arriba y deja de moverse un instante antes de caer.
        _vuela(i, i.reloj > .5 ? x : i.x, -290, 420, dt);
        if (i.reloj <= 0) {
          i
            ..estado = 'cae'
            ..vx = 0
            ..vy = 350;
        }
      case 'cae':
        i.boca = 1;
        i.vy += 2400 * dt;
        i.y += i.vy * dt;
        if (i.y >= 0) {
          i
            ..y = 0
            ..vy = 0
            ..estado = 'mareada'
            ..reloj = 2.2;
          temblor = .4;
          sonar('piedra');
          _chispas(i.x, -8, 24, 0xff9a8f80);
          if (furia) ondas();
        }
      case 'mareada':
        if (i.reloj <= 0) _descansa(i, 1.4);
      case 'tierra':
        i.dir = dx > 0 ? 1 : -1;
        i.vx = 0;
        i.y = min(0, i.y + 330 * dt);
        if (i.y >= 0) {
          i
            ..estado = 'arrastra'
            ..reloj = 1.9;
        }
      case 'arrastra':
        i.boca = .5;
        if (dx.abs() > 60) i.dir = dx > 0 ? 1 : -1;
        i.x += i.dir * (furia ? 200 : 160) * dt;
        if (i.reloj <= 0) {
          ondas();
          _descansa(i, 2);
        }
      case 'llama':
        i.boca = 1;
        _vuela(i, i.x, -180, 150, dt);
        if (i.reloj <= 0) {
          sonar('chillido');
          for (final s in [-1, 1]) {
            _nuevas.add(Iguana(Tipo.murcielago, (x + s * 300).clamp(inicioJefe + 60, finArena - 60), -280)..reloj = 1.2);
          }
          _descansa(i, 2);
        }
    }
    i.x = i.x.clamp(inicioJefe + 110, finArena - 110);
    i.y = min(0, i.y);
  }

  void _descansa(Iguana i, double s) {
    i.estado = 'espera';
    i.reloj = i.vida < vidaFuriaJefe ? s * .8 : s;
  }

  bool _alcanza(Proyectil p, Iguana i) =>
      i.viva && (i.tipo != Tipo.jefe || enJefe) && !_bajoArena(i) && (p.x - i.x).abs() < i.largo * .5 + 14 && p.y > i.y - i.alto - (i.tipo == Tipo.raton ? 44 : 16) && p.y < i.y + 16;

  void _proyectiles(double dt) {
    for (final p in proyectiles.toList()) {
      p.t += dt;
      if (p.espera > 0) {
        p.espera -= dt;
        if (p.espera <= 0 && p.tipo == TipoProy.rayo) {
          sonar('trueno');
          temblor = max(temblor, .3);
        }
        continue;
      }
      if (p.tipo == TipoProy.piedra || p.tipo == TipoProy.fruta || p.tipo == TipoProy.veneno) p.vy += 1100 * dt;
      if (p.tipo == TipoProy.roca) p.vy += 1500 * dt;
      if (p.tipo == TipoProy.rama) p.vy += 1700 * dt;
      if (p.tipo == TipoProy.ladrillo) p.vy += 900 * dt;
      if (p.tipo == TipoProy.sonido && enRio) p.muerto = true;
      if (p.tipo == TipoProy.ola) p.y = -agua;
      if (p.tipo == TipoProy.agua) p.vy += gravedadAgua * dt;
      if (p.tipo == TipoProy.barril) p.vy += 900 * dt;
      if (p.tipo == TipoProy.aceite) p.vy += 500 * dt;
      if (p.tipo == TipoProy.rayo && (p.vivo += dt) > duraRayo) p.muerto = true;
      if ((p.tipo == TipoProy.barril || p.tipo == TipoProy.aceite) && p.y > 0) {
        // Cae al agua: salpica crudo.
        p.muerto = true;
        _chispas(p.x, -4, p.tipo == TipoProy.barril ? 16 : 8, 0xff1c1612, 240);
        if (p.tipo == TipoProy.barril) sonar('agua');
        continue;
      }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      if (p.tipo == TipoProy.agua) {
        _aguaCae(p);
        continue;
      }
      if (p.tipo == TipoProy.bala && !p.mia && _balaChoca(p)) continue;
      if (p.tipo == TipoProy.tiro && !p.mia && _tiroChoca(p)) continue;
      if (p.tipo == TipoProy.nota && !p.mia && p.t < 1.2) _persigue(p, dt);
      if (p.t > (p.poder == null ? (p.tipo == TipoProy.sonido && margarita ? 4.2 : p.tipo == TipoProy.sonido || p.tipo == TipoProy.nota ? 3.5 : 7) : p.poder!.alcance / p.poder!.velocidad)) {
        p.muerto = true;
        // Se apaga donde termina su alcance.
        if (p.poder != null) _chispas(p.x, p.y, 7, p.poder!.id == 'drago' ? 0xff8aff4a : const [0xffffd850, 0xffff8030, 0xff70c8ff, 0xffb08858][p.poder!.elemento.index], 130);
      }
      if (p.ajeno) {
        // Del rival: choca y echa chispas, pero el golpe lo cuenta él.
        if (iguanas.any((i) => _alcanza(p, i))) {
          p.muerto = true;
          _chispas(p.x, p.y, 6, 0xfffff3b0);
        }
        continue;
      }
      if (p.tipo == TipoProy.luz && (margarita || lago)) {
        // Un disparo revienta la bala del cañón, la nota del canto, el barril o el petróleo.
        const rompibles = [TipoProy.bala, TipoProy.nota, TipoProy.barril, TipoProy.aceite];
        final b = proyectiles.where((q) => rompibles.contains(q.tipo) && q.espera <= 0 && !q.mia && !q.muerto && (q.x - p.x).abs() < q.radio + 18 && (q.y - p.y).abs() < q.radio + 18).firstOrNull;
        if (b != null) {
          p.muerto = b.muerto = true;
          _chispas(b.x, b.y, 14, b.tipo == TipoProy.nota ? 0xffffb0e0 : b.tipo == TipoProy.bala ? 0xff8a8a8a : 0xff2a2018, 260);
          sonar('golpe');
          continue;
        }
      }
      if (p.tipo == TipoProy.luz || p.mia) {
        for (final i in iguanas) {
          if (!_alcanza(p, i)) continue;
          p.muerto = true;
          _golpear(i, p.vx, p.mia ? 4 : p.poder?.fuerza ?? 1);
          break;
        }
        continue;
      }
      final cae = p.tipo == TipoProy.piedra || p.tipo == TipoProy.roca || p.tipo == TipoProy.ladrillo || p.tipo == TipoProy.fruta || p.tipo == TipoProy.rama || p.tipo == TipoProy.veneno;
      if (cae && p.y > -p.radio * (p.tipo == TipoProy.rama ? .3 : 1) - agua && huecoEn(p.x) == null) {
        p.muerto = true;
        _chispas(p.x, -8 - agua, p.tipo == TipoProy.roca ? 26 : 10, p.tipo == TipoProy.veneno ? 0xff9aff3a : p.tipo == TipoProy.rama ? 0xff4a8a2a : inundado ? 0xffc8ecff : 0xff9a8f80);
        if (p.tipo == TipoProy.rama) sonar('piedra');
        if (p.tipo == TipoProy.roca) {
          temblor = max(temblor, .25);
          sonar('piedra');
        }
      }
      if (p.tipo == TipoProy.chispa && p.y > 0) p.muerto = true;
      if (p.tipo == TipoProy.gota && p.y > -agua) p.muerto = true;
      if (p.tipo == TipoProy.llama && p.y > -12) {
        p.muerto = true;
        _chispas(p.x, -14, 10, 0xffff9a30, 200);
      }
      final rasante = p.tipo == TipoProy.rodante || p.tipo == TipoProy.lanzada || p.tipo == TipoProy.onda || p.tipo == TipoProy.ola || p.tipo == TipoProy.tornado;
      if (rasante && (p.x < inicioJefe - 120 || p.x > finArena + 120)) p.muerto = true;
      // La ola es alta: alcanza a quien no la salte.
      final toca = p.tipo == TipoProy.rayo
          // El relámpago es una columna: alcanza a toda altura.
          ? (p.x - x).abs() < p.radio + largoMoto * .4
          : p.tipo == TipoProy.ola
          // Nadando, se puede pasar la ola por debajo, bien hondo.
          ? (p.x - x).abs() < 34 && y > -agua - 92 && !(nada && y + agua > 96)
          : p.tipo == TipoProy.tornado
          ? (p.x - x).abs() < 34 + largoAvion * .7 && (p.y - (y - altoAvion / 2)).abs() < 80 + altoAvion / 2
          : vuelo
          ? (p.x - x).abs() < p.radio + largoAvion * .8 && p.y > y - alto - p.radio && p.y < y + p.radio * .5
          : lago
          ? (p.x - x).abs() < p.radio + largoMoto * .7 && p.y > y - alto - p.radio && p.y < y + p.radio * .5
          : buceo && p.tipo == TipoProy.sonido
          // El grito de la sirena es una onda alta: hay que apartarse bien hacia arriba o hacia abajo.
          ? (p.x - x).abs() < 50 && (p.y - (y - altoNado / 2)).abs() < 50 + altoNado / 2
          : buceo || nada
          ? (p.x - x).abs() < p.radio + 46 && (p.y - (y - altoNado / 2)).abs() < p.radio + altoNado / 2
          : (p.x - x).abs() < p.radio + 15 && p.y > y - alto - p.radio && p.y < y + p.radio * .5;
      if (!toca || muerto >= 0 || invul > 0 || gano) continue;
      final b = _bloquea();
      if (b == 2 && p.tipo != TipoProy.onda && p.tipo != TipoProy.rodante && p.tipo != TipoProy.roca && p.tipo != TipoProy.ola && p.tipo != TipoProy.tornado && p.tipo != TipoProy.rama) {
        p
          ..mia = true
          ..tipo = p.tipo == TipoProy.piedra ? TipoProy.lanzada : p.tipo
          ..vx = -p.vx * 1.5
          ..vy = -p.vy.abs() * .3
          ..t = 0;
        _avisar('¡Devuelta!');
        continue;
      }
      p.muerto = true;
      if (b > 0) continue;
      // Una piedra quita media vida (dos matan); lo demás, un corazón.
      const piedras = [TipoProy.piedra, TipoProy.roca, TipoProy.rodante];
      // En la avioneta: la piedra de los monos quita un corazón y cada bola de fuego medio.
      _danar(vuelo ? (p.tipo == TipoProy.llama ? .5 : 1) : p.tipo == TipoProy.nota || p.tipo == TipoProy.aceite || p.tipo == TipoProy.rayo || p.tipo == TipoProy.fruta || p.tipo == TipoProy.rama || p.tipo == TipoProy.tiro ? .5 : zoo && p.tipo == TipoProy.piedra ? 1 : piedras.contains(p.tipo) ? maxCorazones / 2 : 1);
    }
    proyectiles.removeWhere((p) => p.muerto);
  }

  /// [quien]: el golpe de este jugador, uno del rival que aplica el anfitrión, o un enemigo
  /// que la red ya dio por vencido.
  void _golpear(Iguana i, double vxLuz, [int fuerza = 1, _Quien quien = _Quien.yo]) {
    if (!i.viva) return;
    if (zoo && _resiste(i)) return;
    // Cada golpe espanta al escorpión: se esconde.
    if (medanos && i.tipo == Tipo.jefe) i.segunda = true;
    // El del rival ya viene con el doble si lo vio mareado.
    final dano = quien == _Quien.yo && i.tipo == Tipo.jefe && i.estado == 'mareada' ? 2 * fuerza : fuerza;
    i.vida -= dano;
    // El invitado lo ve al momento; el que cuenta es el anfitrión.
    if (enemigosRemotos && quien == _Quien.yo && dano > 0 && i.id >= 0) golpes.add((i.id, dano));
    sonar('golpe');
    i.golpe = .16;
    _chispas(i.x, i.y - i.alto * .6, 8, 0xfffff3b0);
    if (i.vida > 0) return;
    i.caida = 0;
    if (i.id >= 0) vencidosIds.add(i.id);
    if (fuerza > 0 && quien == _Quien.yo) vencidos++;
    // Quién lo venció lo anota el anfitrión (el invitado solo lo ve caer).
    // Los hermanos Ratazo: el primero que cae va como un enemigo más; el último, como el jefe.
    final quedaRatazo = minas && iguanas.any((o) => o.tipo == Tipo.jefe && o.viva);
    if (enLinea && !enemigosRemotos && quien != _Quien.red && i.id >= 0) {
      (quien == _Quien.rival ? bajasRival : reclamos).add(i.tipo == Tipo.jefe && !quedaRatazo ? 'jefe' : 'e${i.id}');
    }
    if (zoo) {
      _dormir(i);
      return;
    }
    sonar(i.tipo == Tipo.jefe ? 'victoria' : i.tipo == Tipo.murcielago ? 'chillido' : i.tipo == Tipo.raton ? 'raton' : i.tipo == Tipo.zamuro ? 'graznido' : i.tipo == Tipo.medusa ? 'chispa' : i.tipo == Tipo.tiburon ? 'zambullida' : i.tipo == Tipo.sardina && buceo ? 'burbujas' : 'iguana');
    if (i.tipo == Tipo.jefe && quedaRatazo) {
      // Cayó uno de los hermanos Ratazo: el otro sigue (y ya está furioso).
      temblor = .6;
      _chispas(i.x, i.y - 80, 40, 0xffffd060, 460);
      _avisar('¡Cayó un Ratazo! Falta el otro');
      return;
    }
    if (i.tipo == Tipo.jefe) {
      gano = true;
      temblor = 1;
      proyectiles.clear();
      for (final p in postes) {
        p.listo = true;
      }
      _chispas(i.x, -120, 80, 0xffffe08a, 600);
    } else {
      i.vy = -520;
      i.vx = vxLuz.sign * 140;
    }
  }
}
