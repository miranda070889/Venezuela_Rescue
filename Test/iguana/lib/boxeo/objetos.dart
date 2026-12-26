/// Las cajas de madera de la pelea callejera y lo que traen adentro: dónde están, qué contienen y
/// quién lleva qué. Las reglas (agarrar, lanzar, pegar) están en combate_objetos.dart.
///
/// Todo sale de una semilla: con la misma, dos teléfonos tienen las mismas cajas en el mismo sitio.
/// Nada de aquí supone que sean dos peleadores.
library;

import 'dart:math';

import 'casa_mapa.dart';

/// Lo que se puede llevar en la mano. [rapido] y [fuerte]: cuánta vida quita cada golpe, de 100 (ver
/// [topeArma]). [largo]: cuánto más lejos llega (m), lo mismo para brazos cortos o largos.
///
/// Por la red solo viaja el número del objeto, y cuál arma es sale de la semilla: cambiar esta lista
/// o el sorteo obliga a cambiar de sala (ver salaDe).
enum Arma {
  estaca('Estaca', metal: false, rapido: 3.0, fuerte: 3.3, largo: .08),
  bate('Bate', metal: false, rapido: 3.0, fuerte: 3.3, largo: .18, dosManos: true),
  escoba('Palo', metal: false, rapido: 3.0, fuerte: 3.3, largo: .22, dosManos: true),
  navaja('Navaja', metal: true, rapido: 4.0, fuerte: 4.3, largo: .03),
  llave('Llave', metal: true, rapido: 4.0, fuerte: 4.3, largo: .08),

  /// Van enrolladas en los dos puños: se pega con los puños de siempre, un poco más duro (ver
  /// [premioCadenas]).
  cadenas('Cadenas', metal: true, rapido: 0, fuerte: 0, largo: 0),

  /// Se pega con el lado plano de la cabeza, no con el filo.
  hacha('Hacha', metal: true, rapido: 4.0, fuerte: 4.3, largo: .16, dosManos: true),

  /// Un palo con una bola de púas colgando de una cadena corta.
  mangual('Mangual', metal: true, rapido: 4.0, fuerte: 4.3, largo: .18),

  /// Pesado y corto: se agarra del cuello y se pega con el tanque.
  extintor('Extintor', metal: true, rapido: 4.0, fuerte: 4.3, largo: .06, dosManos: true),

  /// El más largo: la cabeza de acero en la punta.
  golf('Palo de golf', metal: true, rapido: 4.0, fuerte: 4.3, largo: .30, dosManos: true),

  /// La caja médica: no es un arma. Quien la agarra recupera [puntosBotiquin] y ahí se gasta: no se
  /// lleva en la mano ni se lanza.
  botiquin('Caja médica', metal: false, rapido: 0, fuerte: 0, largo: 0),

  /// Con cualquier golpe de mano se lanza (las patadas no). Al llegar no quita nada: queda encendida en el
  /// piso y explota (ver [mechaGranada]).
  granada('Granada', metal: true, rapido: 0, fuerte: 0, largo: 0),

  /// La más peligrosa: siempre quita [danoMandarria], y es la que menos sale (ver [chanceMandarria]).
  mandarria('Mandarria', metal: true, rapido: 6.0, fuerte: 6.0, largo: .18, dosManos: true);

  const Arma(this.nombre, {required this.metal, required this.rapido, required this.fuerte, required this.largo, this.dosManos = false});
  final String nombre;
  final bool metal, dosManos;
  final double rapido, fuerte, largo;
}

/// Lo que pidió el usuario: la madera quita 3 puntos y el hierro 4. Un golpe limpio nunca quita menos
/// que eso ([minimoDe]), aunque quien pega esté cansado o pegue al cuerpo; y ninguno pasa de medio
/// punto más ([topeDe]). Tapada, la madera no quita nada; el metal, un punto. Lanzada, lo mismo que
/// en la mano; y una caja lanzada, como la madera.
const minimoMadera = 3.0, minimoAcero = 4.0, danoTapado = 1.0, danoCaja = 3.0, danoMandarria = 6.0;
double minimoDe(Arma a) => a == Arma.mandarria ? danoMandarria : a.metal ? minimoAcero : minimoMadera;
double topeDe(Arma a) => minimoDe(a) + (a == Arma.mandarria ? 0 : .5);

/// En cuántas de cada cien barajadas de armas va la mandarria. Las otras diez salen el 9,3 % de las veces cada
/// una, y ella el 7,3 %: dos puntos menos, como pidió el usuario.
const chanceMandarria = .784;

/// La caja médica: cuánta vida devuelve en total (primero a lo más golpeado, cabeza o cuerpo), y en
/// cuántas peleas de cada cien viene una. Nunca hay más de una por pelea.
const puntosBotiquin = 60.0, chanceBotiquin = .85, chanceOtroBotiquin = .20;

/// En La Casa, que es grande, lo que pidió el usuario: como mínimo una por pelea y como máximo tres.
const minCurasCasa = 1, maxCurasCasa = 3;

/// La granada: cuánto tarda en explotar desde que cae (s), hasta dónde alcanza (m) y cuánta vida le quita a
/// cada uno que esté ahí, también al que la lanzó: toda de la cabeza (repartida entre las dos barras casi no se
/// notaba). No se puede tapar:
/// hay que alejarse. Las cajas que estén a menos de [radioCajas] revientan.
const mechaGranada = 1.0, radioGranada = 1.35, danoGranada = 25.0, radioCajas = 1.1;

/// En cada descanso, cuánto se recupera de cabeza y cuánto de cuerpo. En la calle eran 32: el usuario pidió un
/// 30 % menos, para no tener que volver a quitarle lo mismo al otro.
const recargaBoxeo = 15.4, recargaCalle = 22.4;

/// Cuántos golpes que toquen al otro aguanta un objeto.
const usosArma = 5;

/// Con cadenas, cuánto más duro pegan los puños: por cuánto se multiplica cada golpe, y lo que se le
/// suma. Medio punto y no uno entero, porque con ellas también el jab, que sale seguido, pega más.
const premioCadenas = 1.25, sumaCadenas = .5;

/// La cortada de un objeto: con qué frecuencia sale, cada cuánto quita [puntosSangre] y cuánto dura (s):
/// un minuto, 5 puntos cada 10 segundos, igual con madera que con hierro. También se detiene al empezar
/// el siguiente asalto, o con la caja médica.
const puntosSangre = 5.0, duraSangre = 60.0;
double chanceCorte(Arma a) => a.metal ? .30 : .20;
double cadaSangre(Arma a) => 10;

/// Cajas: con cuántas empieza la pelea, cuántas llegan a salir ([cajasPorDescanso] en cada descanso) y
/// cuántas puede haber a la vez; y cuántas armas caben en el piso.
/// En cada descanso salen las que hagan falta para volver a tener [cajasPorRound] (al menos
/// [cajasPorDescanso]): 4 o 5 en cada asalto, para que ninguno se quede sin.
const cajasAlEmpezar = 5, cajasEnTotal = 30, cajasALaVez = 9, cajasPorDescanso = 2, cajasPorRound = 5, armasEnElPiso = 10;

/// El tamaño de una caja (m) y lo cerca que se le puede parar uno.
const ladoCaja = .46, radioCaja = .44;

/// Lo más lejos del centro que cae un arma: más afuera quedaba contra la cuerda.
const orillaArmas = 2.3;

/// Dónde está un objeto: todavía no sale (o va dentro de su caja), en el piso, en la mano de alguien,
/// volando, ya no existe, o es una granada encendida en el piso.
enum Sitio { guardado, piso, mano, vuela, roto, viva }

class Objeto {
  Objeto(this.id, this.arma, {this.x = 0, this.z = 0, this.giro = 0, this.nivel = 0}) : casaX = x, casaZ = z;
  final int id;

  /// null: es una caja.
  final Arma? arma;
  bool get caja => arma == null;
  double x, z, giro;

  /// A qué altura está el piso donde quedó (solo en La Casa), y la de donde salió.
  double y = 0, casaY = 0;

  /// La granada, de dónde viene rodando (para dibujarla).
  double desdeX = 0, desdeZ = 0;

  /// Donde salió: ahí vuelve si suena la campana con la caja en las manos.
  double casaX, casaZ;

  /// 1: apilada encima de otra.
  int nivel;
  Sitio sitio = Sitio.guardado;
  int usos = usosArma;

  /// Hace cuánto que está así (s), para dibujarlo cayendo.
  double t = 9;

  /// En línea, cuánto lleva quien reparte diciendo que está en otra parte (s).
  double distinto = 0;

  /// Lo que trae la caja.
  final dentro = <Objeto>[];
}

class Objetos {
  /// En el disco del vacío todo queda a menos de esto del centro (null: el ring cuadrado).
  double? _redondo;

  void redondear() {
    _redondo = 2.30;
    for (final o in lista.where((o) => o.caja)) {
      final k = min(1.0, 2.45 / max(.01, sqrt(o.x * o.x + o.z * o.z)));
      o
        ..x = o.casaX = o.x * k
        ..z = o.casaZ = o.z * k;
    }
  }

  /// En La Fábrica: ninguna caja estorba al pie de la escalera, y de la sexta en adelante una de cada dos sale
  /// arriba, en la plataforma.
  void enDosPisos() {
    const altos = [(3.25, 1.10), (5.45, 3.30), (5.45, 1.10), (3.25, 3.30)];
    var n = 0;
    for (final o in lista.where((o) => o.caja)) {
      final (x, z) = o.id >= cajasAlEmpezar && o.id.isOdd ? altos[n++ % altos.length] : (o.x < -2 && o.z < -1 ? (-1.45, -1.05) : (o.x, o.z));
      o
        ..x = o.casaX = x
        ..z = o.casaZ = z;
    }
  }

  /// En La Casa: repartidas por todos los rincones (ver [cajasCasa]), en el mismo orden en todos los teléfonos.
  void porLaCasa() {
    final azar = Random(semilla + 7), l = [...cajasCasa.take(5).toList()..shuffle(azar), ...cajasCasa.skip(5).toList()..shuffle(azar)];
    for (final o in lista.where((o) => o.caja)) {
      final (x, z, piso) = l[(o.nivel > 0 ? 0 : o.id) % l.length];
      o
        ..x = o.casaX = x
        ..z = o.casaZ = z
        ..y = o.casaY = alturaDePiso(x, z, piso);
    }
    _curasDeLaCasa();
  }

  /// En La Casa siempre hay cajas médicas: entre [minCurasCasa] y [maxCurasCasa] por pelea, en cajas distintas. La primera
  /// va en una de las que salen al empezar, para que de verdad aparezca; las otras, en las de los asaltos siguientes.
  void _curasDeLaCasa() {
    final azar = Random(semilla + 11), n = minCurasCasa + azar.nextInt(maxCurasCasa - minCurasCasa + 1);
    lista.removeWhere((o) => o.arma == Arma.botiquin);
    final cajas = lista.where((o) => o.caja).toList();
    for (final c in cajas) {
      c.dentro.removeWhere((o) => o.arma == Arma.botiquin);
    }
    final luego = [for (var i = cajasAlEmpezar; i < cajasAlEmpezar + 8; i++) i]..shuffle(azar);
    for (final i in [azar.nextInt(cajasAlEmpezar), ...luego.take(n - 1)]) {
      final o = Objeto(_idDe(i, 4), Arma.botiquin, giro: azar.nextDouble() * 2 * pi);
      cajas[i].dentro.insert(0, o);
      lista.add(o);
    }
  }

  final int semilla;

  Objetos(this.semilla) {
    final azar = Random(semilla);
    // Alrededor, por donde se camina poco, y lejos de donde empieza cada uno.
    final puestos = [(-2.25, 2.0), (-.55, 2.38), (.95, 2.32), (2.30, 1.75), (2.36, -1.55), (1.05, -2.36), (-.65, -2.34), (-2.30, -1.75), (2.42, .10), (-2.42, .20), (-1.45, 2.30), (1.75, -2.22)]..shuffle(azar);
    final pila = azar.nextBool();
    // Como barajar: hasta que no salen todas las armas, no se repite ninguna.
    final mazo = <Arma>[];
    Arma saca() {
      if (mazo.isEmpty) {
        final va = azar.nextDouble() < chanceMandarria;
        mazo.addAll([for (final a in Arma.values) if (a != Arma.estaca && a != Arma.botiquin && (a != Arma.mandarria || va)) a]..shuffle(azar));
      }
      return mazo.removeLast();
    }

    for (var i = 0; i < cajasEnTotal; i++) {
      final encima = i == 1 && pila;
      // Hay más cajas que sitios: los sitios se repiten (nunca dos a la vez, ver CombateObjetos).
      final (x, z) = encima ? (lista[0].x, lista[0].z) : puestos[i % puestos.length];
      final c = Objeto(i, null, x: x, z: z, giro: (azar.nextDouble() - .5) * 1.4, nivel: encima ? 1 : 0);
      lista.add(c);
      // Vacía 25 %, un objeto 45 %, dos 22 %, tres 8 %.
      final r = azar.nextDouble(), cuantos = r < .25 ? 0 : (r < .70 ? 1 : (r < .92 ? 2 : 3));
      for (var k = 0; k < cuantos; k++) {
        c.dentro.add(Objeto(_idDe(i, k), saca(), giro: azar.nextDouble() * 2 * pi));
      }
      // Y a veces, de la propia caja queda un trozo con punta.
      if (azar.nextDouble() < .14) c.dentro.add(Objeto(_idDe(i, 3), Arma.estaca, giro: azar.nextDouble() * 2 * pi));
    }
    // Que las primeras no salgan todas vacías.
    if (lista.take(cajasAlEmpezar).every((c) => c.dentro.isEmpty)) lista[0].dentro.add(Objeto(_idDe(0, 0), saca(), giro: 1));
    // La caja médica: no siempre, y a lo sumo dos, en cajas distintas. Va de primera en su caja,
    // para que siempre salga.
    if (azar.nextDouble() < chanceBotiquin) {
      final i = azar.nextInt(cajasEnTotal);
      lista[i].dentro.insert(0, Objeto(_idDe(i, 4), Arma.botiquin, giro: azar.nextDouble() * 2 * pi));
      if (azar.nextDouble() < chanceOtroBotiquin) {
        final j = (i + 1 + azar.nextInt(cajasEnTotal - 1)) % cajasEnTotal;
        lista[j].dentro.insert(0, Objeto(_idDe(j, 4), Arma.botiquin, giro: azar.nextDouble() * 2 * pi));
      }
    }
    for (final c in [...lista]) {
      if (c.id < cajasAlEmpezar) c.sitio = Sitio.piso;
      lista.addAll(c.dentro);
    }
  }

  static int _idDe(int caja, int k) => cajasEnTotal + caja * 5 + k;

  /// Primero las cajas.
  final lista = <Objeto>[];
  Objeto? por(int id) => lista.where((o) => o.id == id).firstOrNull;
  Iterable<Objeto> get enPiso => lista.where((o) => o.sitio == Sitio.piso);

  /// Las cajas que siguen enteras.
  int get cajas => lista.where((o) => o.caja && o.sitio != Sitio.guardado && o.sitio != Sitio.roto).length;

  /// Encima tiene otra: primero hay que quitar esa.
  bool tapada(Objeto o) => o.caja && enPiso.any((k) => k.caja && k.nivel > o.nivel && k.x == o.x && k.z == o.z && k.y == o.y);

  /// A dónde cae la cosa número [k] de una caja que se rompe en ([x], [z]): repartidas para todos
  /// lados, que ninguno las tenga siempre más a mano. Nunca encima de donde va una caja (quedaba
  /// escondida, y al ir a agarrarla se agarraba la caja) ni pegada a la cuerda: se gira hasta un
  /// sitio libre. Solo cuenta dónde van las cajas, no dónde están: así todos los teléfonos dan lo mismo.
  (double, double) riega(Objeto caja, int k, double x, double z) {
    final a0 = caja.giro * 3 + k * 2.4, d0 = .62 + .27 * ((caja.id * 7 + k * 5) % 4);
    bool libre(double px, double pz) => lista.every((o) => !o.caja || (o.id == caja.id && o.nivel == caja.nivel) || pow(o.casaX - px, 2) + pow(o.casaZ - pz, 2) >= pow(radioCaja + .16, 2));
    (double, double) en(double a, double d) {
      // En la plataforma de La Fábrica (ver enDosPisos).
      if (x > 2.7) return ((x + sin(a) * d).clamp(3.05, 5.65), (z + cos(a) * d).clamp(.9, 3.5));
      final px = (x + sin(a) * d).clamp(-orillaArmas, orillaArmas), pz = (z + cos(a) * d).clamp(-orillaArmas, orillaArmas), k = min(1.0, (_redondo ?? 9) / max(.01, sqrt(px * px + pz * pz)));
      return (px * k, pz * k);
    }

    for (var i = 0; i < 24; i++) {
      // Primero girando; después, también más hacia el centro.
      final a = a0 + (i % 12) * .52, d = i < 12 ? d0 : d0 * .6;
      final (px, pz) = en(a, d);
      if (libre(px, pz)) return (px, pz);
    }
    // Rodeado de cajas: hacia el centro del ring, que ahí no hay.
    final l = max(.01, sqrt(x * x + z * z)), h = min(1.2, l);
    return en(atan2(-x / l, -z / l), h);
  }
}

/// Lo que le pasa a un objeto y tiene que saber el otro teléfono (viaja el número: lo nuevo, al final).
/// En el piso manda el anfitrión: si dos quieren lo mismo, él dice de quién es ([toma]). En la mano
/// manda quien lo lleva: él dice cuándo se le cae o se rompe.
enum QueObjeto { aparece, pide, toma, suelta, rompe, ceba, puerta }

/// [n]: en [QueObjeto.toma], de quién (0: el anfitrión); en [QueObjeto.suelta], los usos que le quedan;
/// en [QueObjeto.rompe], cuántas cosas salen de la caja. [QueObjeto.ceba]: la granada quedó encendida ahí.
/// [QueObjeto.puerta], solo en La Casa: el id es la puerta, y n, si quedó abierta.
typedef AvisoObjeto = ({QueObjeto que, int id, int n, double x, double z});

/// Algo que va por el aire: lo lanzó [de], hacia [a].
class Vuelo<B> {
  Vuelo(this.de, this.o, this.serie, this.x0, this.z0, this.x1, this.z1, this.dura, {this.a});
  final B de;
  final B? a;
  final Objeto o;
  final int serie;
  final double x0, z0, x1, z1, dura;

  /// A qué altura están quien lo lanza y quien lo recibe.
  double alto0 = 0, alto1 = 0;
  double t = 0;
  double get k => (t / dura).clamp(0.0, 1.0);
}
