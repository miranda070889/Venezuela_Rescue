/// Las reglas de la pelea, sin dibujo: movimiento, golpes, defensa, caídas, asaltos y la máquina.
///
/// En línea cada teléfono manda en su propio boxeador: quien recibe el golpe decide si le llegó, lo
/// tapó o lo esquivó, y le avisa al otro (ver conexion.dart).
library;

import 'dart:math';

import 'atuendo.dart' show Atuendo;
import 'casa_mapa.dart';
import 'impostor/reglas.dart';
import 'motor3d.dart';
import 'objetos.dart';
import 'peleadores.dart';

export 'objetos.dart';

part 'combate_casa.dart';
part 'combate_objetos.dart';
part 'combate_fabrica.dart';
part 'combate_malla.dart';
part 'combate_vacio.dart';
part 'impostor/combate_impostor.dart';

enum Golpe {
  jab('Jab', izquierda: true, impacto: .150, total: .36, dano: 4, gasto: 4, alcance: 1),
  recto('Recto', izquierda: false, impacto: .195, total: .48, dano: 8, gasto: 8, alcance: 1.02),
  ganchoIzq('Gancho', izquierda: true, impacto: .215, total: .52, dano: 9, gasto: 9, alcance: .84),
  ganchoDer('Gancho', izquierda: false, impacto: .230, total: .55, dano: 9.5, gasto: 9.5, alcance: .84),
  upper('Uppercut', izquierda: false, impacto: .245, total: .60, dano: 11, gasto: 11, alcance: .76),

  /// El golpe especial, el más fuerte (ver [Boxeador.volados]). Van al final: por la red viaja el
  /// número de cada golpe.
  voladoDer('Volado de derecha', izquierda: false, impacto: .400, total: .98, dano: 26, gasto: 22, alcance: 1),
  voladoIzq('Volado de izquierda', izquierda: true, impacto: .400, total: .98, dano: 26, gasto: 22, alcance: 1),

  /// El overhead: la derecha sube por encima de la cabeza y cae como un martillo. Más lento que el
  /// recto, y puede abrirle la frente.
  overhead('Overhead', izquierda: false, impacto: .310, total: .76, dano: 14, gasto: 13, alcance: .98),

  /// El de la habilidad Letal: se tira como un volado, pero no gasta nada y solo sale una vez.
  letalDer('Letal', izquierda: false, impacto: .400, total: .98, dano: 12, gasto: 0, alcance: 1),
  letalIzq('Letal', izquierda: true, impacto: .400, total: .98, dano: 12, gasto: 0, alcance: 1),

  /// Las patadas de la pelea callejera, de muay thai: llegan más lejos que las manos, pero tardan más.
  /// Van a la cabeza o al cuerpo, como los puños: nunca a las piernas. La frontal, con la de adelante,
  /// empuja; la circular, con la de atrás, entra por el costado; y la del salto es la más fuerte.
  frontal('Patada frontal', izquierda: true, impacto: .250, total: .66, dano: 6, gasto: 8.5, alcance: 1.14),
  circular('Patada circular', izquierda: false, impacto: .310, total: .80, dano: 10, gasto: 12.5, alcance: 1.08),
  salto('Patada en salto', izquierda: false, impacto: .370, total: .92, dano: 11.5, gasto: 14, alcance: 1.18),

  /// Con un objeto en la mano: el rápido y el fuerte de una mano, el rápido y el fuerte de dos, y
  /// lanzarlo. Cuánto quitan depende del objeto (ver [Arma]): el daño de aquí es solo para dibujar.
  corte('Golpe de lado', izquierda: false, impacto: .215, total: .54, dano: 8, gasto: 9, alcance: 1),
  tajo('Golpe de arriba', izquierda: false, impacto: .290, total: .70, dano: 10.5, gasto: 11.5, alcance: 1),
  batazo('Batazo', izquierda: false, impacto: .300, total: .76, dano: 9, gasto: 10.5, alcance: 1),
  mazazo('Mazazo', izquierda: false, impacto: .350, total: .86, dano: 11, gasto: 13, alcance: 1),
  lanza('Lanzar', izquierda: false, impacto: .300, total: .72, dano: 9, gasto: 9, alcance: 1);

  const Golpe(this.nombre, {required this.izquierda, required this.impacto, required this.total, required this.dano, required this.gasto, required this.alcance});
  final String nombre;
  final bool izquierda;

  /// Segundos hasta que llega y hasta que la mano vuelve.
  final double impacto, total, dano, gasto, alcance;
  bool get gancho => this == ganchoIzq || this == ganchoDer;
  bool get patada => this == frontal || this == circular || this == salto;
  bool get conArma => this == corte || this == tajo || this == batazo || this == mazazo;

  /// Los que caen desde arriba, y los que cargan todo el cuerpo atrás antes de salir.
  bool get porArriba => this == overhead || this == tajo || this == mazazo || this == lanza;
  bool get cargado => volado || porArriba || this == batazo || this == corte;

  /// El fuerte de los dos que tiene cada objeto.
  bool get armaFuerte => this == tajo || this == mazazo;

  /// Cuánto echa para atrás una patada (m); tapada, la mitad. Lo demás de la sacudida es solo dibujo: con
  /// más, quien tiene los brazos cortos pierde demasiado tiempo volviendo a acercarse.
  double get empuje => switch (this) {
    frontal => .18,
    circular => .12,
    salto => .20,
    _ => 0,
  };

  /// Los que entran por el costado.
  bool get deLado => gancho || this == circular || this == corte || this == batazo;
  bool get letal => this == letalDer || this == letalIzq;

  /// Los que salen de atrás, con todo el cuerpo.
  bool get volado => this == voladoDer || this == voladoIzq || letal;
}

/// Por la red viaja el número: lo nuevo va al final.
/// [Accion.tumbado]: lo tiró una explosión, o se cayó de la malla; se para solo y sin conteo.
/// [Accion.trepado]: guindado en la malla de la jaula (ver combate_malla.dart).
/// [Accion.clinch]: va a agarrar al otro, o ya lo tiene; [Accion.vacio]: se salió del borde y va cayendo (ver
/// combate_vacio.dart).
/// En La Fábrica (combate_fabrica.dart): [Accion.escala], por la escalera; [Accion.cadena], guindado de una;
/// [Accion.salta], en el aire hacia la siguiente; [Accion.ahoga], metiendo al otro en el agua, y
/// [Accion.ahogado], el que está debajo.
enum Accion { libre, bloqueo, esquiva, aturdido, caido, ko, abrazo, recoge, tumbado, trepado, clinch, vacio, escala, cadena, salta, ahoga, ahogado, muro }

enum Esquiva { izquierda, derecha, abajo, atras }

/// Lo especial de cada uno: escoge una antes de la pelea y la usa una sola vez.
enum Habilidad {
  recuperacion('Recuperación', 'En rojo, recupera 70 puntos de vida'),
  resurreccion('Resurrección', 'En la lona, te para al instante, en cualquier momento del conteo'),
  letal('Letal', 'Un golpe sin gastar energía: 60\u00a0% de tumbarlo'),
  energizer('Energizer', 'La energía vuelve al 100\u00a0%, como al empezar');

  const Habilidad(this.nombre, this.ayuda);
  final String nombre, ayuda;

  static Habilidad? leer(String n) => values.asNameMap()[n];
}

/// La vida está en rojo de aquí para abajo, y en verde de aquí para arriba.
const vidaRoja = 25.0, vidaVerde = 50.0;

/// Recuperación: cuántos puntos devuelve (o los que falten para quedar en verde) y cuántos por segundo.
const puntosRecuperacion = 70.0, _curaPorSegundo = 45.0;

/// Resurrección: hasta qué número del conteo sirve. Letal: con qué frecuencia tumba si entra limpio.
const conteoResurreccion = 9, chanceLetal = .60;

/// En Street Fight, al que se para de su tercera caída le queda lastimado un brazo o una pierna, al azar: con el
/// brazo no pega con las manos (ni armas, ni malla, ni clinch), y con la pierna cojea y no patea. Una sola vez
/// por pelea, y la caja médica la cura. Viaja en línea por su número: las nuevas, al final.
enum Lesion { ninguna, brazo, pierna }

const caidasLesion = 3;

/// Qué tan rápido camina el que cojea.
const pasoCojo = .80;

enum Resultado { falla, esquivado, bloqueado, limpio }

enum Fase { presentacion, pelea, descanso, fin }

enum Final { ninguno, gana, pierde, empate }

/// Medio lado del cuadrilátero por donde se puede caminar (m).
const medioRing = 2.65;
const asaltos = 6, segundosAsalto = 100.0, segundosDescanso = 9.0, segundosPresentacion = 6.6;
const durEsquiva = .52, durAturdido = 1.5, segundoConteo = 1.1, durTumbado = 1.6;

/// Cuánto rinde la energía en todo lo que la gasta: más alto, más golpes antes de agotarse. Aparte,
/// cada boxeador tiene su aguante.
const rindeEnergia = 2.8;

/// Cuánta energía vuelve por segundo sin pegar (menos si está golpeado al cuerpo o bloqueando).
const recargaEnergia = 22.8;

/// Al quedarse en cero de energía, cuánto tarda en empezar a recuperarla. Mientras tanto no puede
/// pegar: si ataca, se lanza a abrazar al otro.
const segundosAgotado = 2.5;

/// El abrazo: cuánto dura el intento, cuánto aguanta agarrado y cuánto espera para otro.
const durIntento = .75, durAbrazo = 1.7, entreAbrazos = 2.0;
const _distanciaAbrazo = .46;

/// Cuánto quitan los golpes frente a los 100 puntos de vida: más bajo, pelea más larga.
const escalaDano = .16;

/// El volado: cuántos trae cada uno (al empezar un asalto sin ninguno, le dan otro: siempre hay al
/// menos uno por asalto), y con qué frecuencia noquea si llega limpio.
const voladosPorPelea = 5, chanceNocaut = .08;

/// El recto limpio a la cabeza: con qué frecuencia tumba (con conteo). Para cuando ya no quedan volados.
const chanceRecto = .02;

/// Con cuánta vida vuelve el que se para de la lona, en las dos modalidades: la cabeza y el cuerpo.
const cabezaAlPararse = 30.0, cuerpoAlPararse = 50.0;

/// Con el cuerpo castigado se aguanta menos un golpe de poder: con el cuerpo en cero, hasta esto más
/// de chance de que un volado limpio noquee o de que el golpe que cierra un combo lo tumbe.
const chancePorCuerpo = .12;

/// Cuánto quita un golpe al cuerpo frente al mismo golpe a la cabeza. Con lo mismo, pegar solo abajo gana
/// tanto como pegar solo arriba (simulado): con .90 no valía la pena, y con 1.15 era una ventaja.
const _danoCuerpo = 1.0;

/// Y cuánta energía le saca al otro, por cada punto de daño: la de ahora, y la que puede volver a tener.
const _ahogaCuerpo = 2.5, _fondoCuerpo = .60;

/// Con el botón de esquivar sostenido hace sombras: esquiva seguido para todos lados, y si le entra un
/// golpe de poder, la chance de que lo noquee o lo tumbe baja en esta parte.
const alivioSombra = .30;

/// En la calle no se esquiva: se corre. Cuánto más rápido que caminando, cuánta energía gasta por segundo
/// (de 100; con todo el aire alcanza para unos diez segundos) y cuánta hace falta para arrancar.
const rapidezTrote = 1.55, gastoTrote = 10.0, energiaTrote = 8.0;

/// Las heridas (se suman): con qué frecuencia abre un overhead limpio la frente, o un gancho limpio
/// encima del ojo, y cada cuántos segundos de pelea le cuesta cada una un punto de vida.
const heridaFrente = 1, heridaOjo = 2, heridaVientre = 4;
const chanceHerida = .03, segundosPorPunto = 15.0;

/// Entre un volado y el siguiente. Al jugador solo se le apaga el botón: los tiempos no se muestran.
const segundosEntreVolados = 5.0;
const _freno = 8.0;

/// Con qué frecuencia se puede levantar de la primera caída de la pelea, de la segunda... De la
/// quinta en adelante, la última. Se sortea al caer.
const chancePararse = [.90, .80, .65, .40, .30];

/// Combinaciones con premio: el último golpe sale más fuerte, si alguno de los de antes hizo
/// contacto (al aire no vale). El gancho vale con cualquier mano. Son solo de la pelea callejera.
enum Combo {
  unoDosTres('Uno-dos-tres', [Golpe.jab, Golpe.recto, Golpe.ganchoIzq], 1.60),
  metralleta('Metralleta', [Golpe.jab, Golpe.jab, Golpe.jab, Golpe.recto], 1.70),
  relampago('Relámpago', [Golpe.jab, Golpe.jab, Golpe.frontal], 1.65),
  trueno('Trueno', [Golpe.jab, Golpe.recto, Golpe.circular], 1.70),
  tumbarobles('Tumbarobles', [Golpe.ganchoIzq, Golpe.ganchoIzq, Golpe.salto], 1.70),
  rompecostillas('Rompecostillas', [Golpe.ganchoIzq, Golpe.ganchoIzq, Golpe.recto], 1.75, alCuerpo: true),
  rompehigado('Rompehígado', [Golpe.jab, Golpe.jab, Golpe.ganchoIzq], 1.85, alCuerpo: true),
  latigo('Látigo', [Golpe.frontal, Golpe.frontal, Golpe.circular], 1.70),
  zarpazo('Zarpazo', [Golpe.circular, Golpe.recto, Golpe.ganchoIzq], 1.70),
  avalancha('Avalancha', [Golpe.ganchoIzq, Golpe.recto, Golpe.salto], 1.75),
  huracan('Huracán', [Golpe.frontal, Golpe.circular, Golpe.salto], 1.85),
  derrumbe('Derrumbe', [Golpe.jab, Golpe.frontal, Golpe.circular], 1.80, alCuerpo: true);

  const Combo(this.nombre, this.golpes, this.premio, {this.alCuerpo = false});
  final String nombre;
  final List<Golpe> golpes;
  final double premio;

  /// Todos los golpes tienen que ir al cuerpo.
  final bool alCuerpo;
  bool get conPatadas => golpes.any((g) => g.patada);

  /// El que se completa con los últimos golpes de [cadena].
  static Combo? de(List<(Golpe, bool)> cadena) {
    for (final c in values) {
      final desde = cadena.length - c.golpes.length;
      if (desde < 0) continue;
      var si = true;
      for (var i = 0; i < c.golpes.length && si; i++) {
        final (g, cuerpo) = cadena[desde + i];
        final pide = c.golpes[i];
        si = (g == pide || (g.gancho && pide.gancho)) && (!c.alCuerpo || cuerpo);
      }
      if (si) return c;
    }
    return null;
  }
}

/// Entre un golpe y el siguiente, para que sigan siendo la misma combinación.
const segundosCombo = 1.15;

/// Un golpe así de fuerte (de 1.4) sacude la pantalla y detiene un instante la imagen.
const golpeFuerte = .85;

/// En línea, hasta cuántos cuadros atrás (de 60 por segundo) se mira dónde estaba quien recibe.
const cuadrosRastro = 8;

/// En línea, cuánto espera un golpe a que el otro teléfono diga si alcanzó, y cuánto se le cree de más (m).
const segundosLlegada = .15, holguraRed = .45;

/// En línea, cuánto se sigue mostrando el daño que a quien pegó le pareció hacer, si el otro teléfono
/// no responde.
const segundosPrevisto = 2.5;

/// Lo más cerca que pueden estar los dos.
const distanciaMinima = .64;

/// Algo que se ve o se oye (lo consume la pantalla).
class Suceso {
  const Suceso(this.tipo, {this.aMi = false, this.golpe, this.resultado, this.cuerpo = false, this.fuerza = 0, this.numero = 0, this.combo, this.habilidad, this.objeto, this.arma, this.quien, this.de});

  /// 'lanza', 'impacto', 'campana', 'cae', 'conteo', 'sube', 'fin', 'asalto', 'agotado', 'agarra', 'combo',
  /// 'habilidad' (la usó; cuál, en [habilidad]),
  /// 'ceba' y 'explota' (la granada, en [objeto]), 'onda' (la explosión lo tiró al piso),
  /// 'herida' (en [numero], cuál), 'toma' y 'rompe' (cuál, en [objeto]), 'fuera' (en la de tres, quedó
  /// eliminado [quien]; en [numero], en qué lugar).
  final String tipo;

  /// Le pasó a este jugador (si no, al rival).
  final bool aMi;

  /// A quién le pasó (en un impacto, quien lo recibe) y quién lo hizo. En la de tres hace falta saberlo:
  /// [aMi] no dice cuál de los dos rivales fue. null: no se sabe.
  final Boxeador? quien, de;
  final Golpe? golpe;
  final Resultado? resultado;
  final bool cuerpo;
  final double fuerza;
  final int numero;
  final Combo? combo;
  final Habilidad? habilidad;
  final Objeto? objeto;

  /// En un impacto, con qué le pegó.
  final Arma? arma;
}

class Boxeador {
  Boxeador(this.p, this.x, this.z);
  final Peleador p;
  double x, z, vx = 0, vz = 0, giro = 0;

  /// A qué altura tiene los pies (m): más de cero, trepado en la malla o cayendo de ella; menos, cayendo al
  /// vacío.
  double alto = 0, _bajando = 0;

  /// Trepado: hacia dónde quiere ir (hacia arriba, y hacia su derecha, mirando la malla).
  double trepaY = 0, trepaX = 0;

  /// Está en el piso porque se cayó de la malla (no por una explosión), y cuánto le va a doler al llegar.
  bool porMalla = false;
  double _dolera = 0;
  bool get trepado => accion == Accion.trepado;

  /// En el clinch: tiene el botón sostenido, de verdad empuja (le queda aire), hacia qué lado gira, cuánto
  /// falta para poder agarrar otra vez y hace cuánto que no empuja ninguno.
  bool quiereClinch = false, empuja = false;
  double clinchLado = 0, _esperaClinch = 0, _flojo = 0;

  /// Para dibujarlo: está en un clinch, y qué tanto se le acaba el piso (0..1). Los pone [Combate.paso].
  bool enClinch = false;
  double tambalea = 0;
  bool get cayendo => accion == Accion.vacio || alto < 0;

  /// En La Fábrica: hacia dónde va por la escalera o las cadenas (1: hacia la plataforma), en cuál va, si el
  /// salto que dio llega, y desde dónde salió.
  double rumbo = 1;
  int nodo = 0;
  bool _llega = true;
  V _desde = const V(0, 0, 0);
  List<V> _ruta = const [];
  double _andado = 0;

  /// Cuánto le queda para poder ahogar al otro, cuánto falta para otra vez, si ya lo tiene debajo del agua;
  /// y del que está debajo: cuánto lleva zafándose (1: se suelta) y cuánto ha tragado.
  int _cierra = -1;
  double ventaja = 0, _esperaAhogo = 0, forcejeo = 0, _tragado = 0;
  bool _loTiene = false;

  /// Lo que tiene lastimado, y si ya le tocó en esta pelea.
  Lesion lesion = Lesion.ninguna;
  bool _yaLesion = false;
  bool get manco => lesion == Lesion.brazo;
  bool get cojo => lesion == Lesion.pierna;

  /// De qué murió, si no fue de un nocaut.
  String? muerte;

  /// Lo que todavía lo arrastra el empujón de un volado (metros por segundo; se frena solo).
  double arrastreX = 0, arrastreZ = 0;
  double cabeza = 100, cuerpo = 100, energia = 100;

  /// La vida que se muestra en pantalla. En línea, la de un rival la dice su teléfono, y llega tarde:
  /// mientras tanto, quien le pegó la ve bajar ya con lo que parece que le quitó (ver
  /// [Combate._prever]). Es solo lo que se dibuja: las reglas siguen usando [cabeza] y [cuerpo].
  double get cabezaVista => _vista(false);
  double get cuerpoVisto => _vista(true);

  /// Los golpes de este teléfono que parecieron entrarle limpios y todavía no tienen respuesta: cuál,
  /// dónde, cuánto parece que quitó y hace cuánto. Y la vida que tenía al primero de ellos.
  final _previstos = <({int serie, bool cuerpo, double dano, double t})>[];
  final _base = [0.0, 0.0];

  double _vista(bool abajo) {
    final real = abajo ? cuerpo : cabeza;
    if (_previstos.isEmpty || !enPie) return real;
    var falta = 0.0;
    for (final p in _previstos) {
      if (p.cuerpo == abajo) falta += p.dano;
    }
    // Nunca en cero por adelantado: si cae o no, lo dice su teléfono.
    return falta <= 0 ? real : min(real, max(1.0, _base[abajo ? 1 : 0] - falta));
  }

  /// Hasta dónde puede volver la energía: baja de a poco con cada golpe lanzado o recibido en el
  /// cuerpo, y en la esquina recupera una parte.
  double fondo = 100;

  /// Segundos que faltan para que empiece a recuperar la energía (0: no está agotado).
  double agotado = 0;

  /// Para que los golpes del otro no lo dejen agotado una y otra vez: tiene que haber recuperado
  /// algo antes. Gastarla por su cuenta siempre lo agota.
  bool _recargado = true;
  bool get sinFuerza => agotado > 0 || energia < 1;

  /// Al bloquear tapa el cuerpo (si no, la cabeza): lo otro queda abierto.
  bool guardiaBaja = false;

  /// Dónde está sangrando ([heridaFrente] y [heridaOjo], sumadas). Le dura toda la pelea.
  int heridas = 0;
  int get cortes => (heridas & ~cerradas & 1) + ((heridas & ~cerradas) >> 1 & 1);

  /// Las que se ven pero ya no sangran como las de los puños. En la calle se cierran entre asaltos.
  int cerradas = 0;

  /// Las cortadas de los objetos, en la cabeza y en el estómago: cuánto les queda, cada cuánto quitan
  /// vida y cuánto falta para la próxima (s).
  final _sangra = [0.0, 0.0], _cadaSangre = [0.0, 0.0], _gotea = [0.0, 0.0];
  bool get sangraCabeza => _sangra[0] > 0 || cortes > 0;
  bool get sangraCuerpo => _sangra[1] > 0;

  /// Lo que dice la red del rival.
  void ponerSangre(bool cabeza, bool cuerpo) {
    _sangra[0] = cabeza ? 1 : 0;
    _sangra[1] = cuerpo ? 1 : 0;
  }

  /// Su número en la pelea, el mismo en todos los teléfonos (0: el anfitrión, que lleva el reloj).
  int puesto = 0;

  /// En La Casa: está en guardia frente a otro (si no, anda por su cuenta), y desde dónde empezó a treparse.
  bool _encara = false;

  /// En La Casa: cuánto lleva alejándose del otro (s), si ya le dio la espalda, y si lo maneja una máquina.
  double _seAleja = 0;
  bool _deEspalda = false, _esMaquina = false;
  V3 _desdeMuro = V3.cero;

  /// A quién mira y le pega, y a quién va el golpe que está tirando (ver [Combate.blancoDe]).
  Boxeador? blanco, objetivo;

  /// En la pelea de tres: ya no pelea (noqueado, o se fue), y en qué lugar quedó (1: ganó).
  bool fuera = false;
  int lugar = 0;

  /// Su teléfono dejó de dar señales, o se salió.
  bool desconectado = false;

  /// En línea, de un boxeador de otro teléfono: el último de sus golpes que terminó de salir y cuáles
  /// alcanzaron (ver [Combate.llegadas]); cuánto lleva esperándolo el que ya tiene que caer; dónde está
  /// de verdad (el que se dibuja va un poco atrás); sus golpes que llegaron juntos, que salen uno detrás
  /// del otro; y si ya se vio su Letal.
  int _ultimaRed = -1, _llegadasRed = 0;
  double _esperaLlegada = 0;
  (double, double)? sitio;
  final _enEspera = <(int, Golpe, bool, double, Boxeador, Arma?)>[];
  bool _letalVisto = false;

  /// Lo que carga (null: nada), y la última arma que tuvo.
  Objeto? lleva;
  Arma? ultimaArma;

  /// En otro teléfono: con qué arma dice que va el golpe que está tirando (null: no lo dijo o va sin
  /// nada). Manda sobre lo que aquí se crea que lleva: si se perdió un aviso, igual pega con ella.
  Arma? armaRed;
  bool get conCaja => lleva?.caja ?? false;

  /// Lo que está agarrando (-1: nada), y cuánto más se espera la respuesta del anfitrión.
  ///
  /// Pasada la espera ya puede pedir otra cosa, pero lo pedido sigue en pie un rato más: con la red lenta la
  /// respuesta llegaba tarde, este teléfono la rechazaba, y los demás le veían en las manos una caja que él no
  /// tenía.
  int _pide = -1;
  double _esperaPide = 0;
  bool get pidiendo => _pide >= 0 && _esperaPide > 0;

  /// Lo que le suma el cuerpo castigado a la chance de caer con un golpe de poder.
  double get flaqueza => chancePorCuerpo * (1 - cuerpo.clamp(0, 100) / 100);

  /// La chance de que un golpe de poder limpio lo tumbe: [base] es la del golpe.
  double chanceCaer(double base) => (base + flaqueza) * (sombra ? 1 - alivioSombra : 1);

  /// En el abrazo ya alcanzó al otro, y cuánto falta para poder intentar otro.
  bool agarro = false;
  bool get agarra => (accion == Accion.abrazo || accion == Accion.clinch || accion == Accion.ahoga) && agarro;
  double _esperaAbrazo = 0;

  /// Los volados que le quedan, y con qué mano los tira.
  int volados = voladosPorPelea;
  double esperaVolado = 0;
  bool get puedeVolado => !manco && volados > 0 && esperaVolado <= 0;
  Golpe get suLetal => p.zurdo ? Golpe.letalIzq : Golpe.letalDer;

  /// La que escogió (null: no se sabe, juega una versión vieja), y si todavía no la ha usado.
  Habilidad? habilidad;
  bool habilidadLista = true;

  /// Lo que le falta por recuperar de la cabeza y del cuerpo, y si se está parando con Resurrección.
  double _curaCabeza = 0, _curaCuerpo = 0;
  bool resucita = false;
  bool get enRojo => cabeza <= vidaRoja || cuerpo <= vidaRoja;

  Golpe get suVolado => p.zurdo ? Golpe.voladoIzq : Golpe.voladoDer;

  /// Los últimos golpes seguidos, si alguno hizo contacto, y el combo que trae el golpe de ahora.
  final cadena = <(Golpe, bool)>[];
  bool cadenaToca = false;
  Combo? combo;

  /// En el boxeo no hay combos: los golpes se encadenan igual, pero sin premio.
  bool conCombos = true;

  void encadenar(Golpe g, bool cuerpo) {
    if (sinGolpear > segundosCombo) {
      cadena.clear();
      cadenaToca = false;
    }
    cadena.add((g, cuerpo));
    if (cadena.length > 6) cadena.removeAt(0);
    combo = conCombos && cadenaToca ? Combo.de(cadena) : null;
    if (combo != null) {
      // El siguiente empieza de cero.
      cadena.clear();
      cadenaToca = false;
    }
  }

  /// Golpes lanzados sin respirar: cada uno cuesta más que el anterior.
  int racha = 0;
  Accion accion = Accion.libre;
  double tAccion = 0;
  Esquiva esquiva = Esquiva.atras;

  /// Tiene el botón de esquivar sostenido, y ya está haciendo sombras (de la segunda esquiva en
  /// adelante: un toque solo no cuenta). [esquivas]: cuántas lleva en la pelea.
  bool quiereSombra = false, sombra = false;
  int esquivas = 0;

  /// Tiene el botón de correr sostenido, y ya va corriendo (hace falta empujar la palanca).
  bool quiereCorrer = false, corriendo = false;

  Golpe? golpe;
  double tGolpe = 0;
  bool alCuerpo = false, resuelto = false;
  double potencia = 1;
  int serie = 0;
  (Golpe, bool)? enCola;

  /// Ventaja después de esquivar: el próximo golpe pega más.
  double contra = 0;
  double mareo = 0, sinGolpear = 9, intocable = 0;

  int caidas = 0, caidasAsalto = 0, conteo = 0;
  double levanta = 0;

  /// Salió sorteado que de esta caída se puede levantar (ver [chancePararse]).
  bool sePara = true;

  /// Para la decisión: cuánto daño lleva recibido, y cuántos golpes lanzó y metió.
  double recibido = 0;
  int lanzados = 0, conectados = 0;

  /// La última sacudida (para la animación): hace cuánto, de qué golpe y si fue al cuerpo.
  double tSacudida = 9, fuerzaSacudida = 0;
  Golpe golpeSacudida = Golpe.jab;

  /// Fue con un objeto: se siente (y se ve) mucho más.
  bool sacudidaObjeto = false;
  bool sacudidaCuerpo = false;

  /// Lo que se le va marcando (0..1, para dibujarlo): pómulo derecho e izquierdo, boca, costillas
  /// derechas e izquierdas y estómago. No cambia las reglas.
  final marcas = List<double>.filled(6, 0);

  void _marcar(Golpe g, bool cuerpo, double dano) {
    final k = dano / escalaDano;
    void suma(int i, double f) => marcas[i] = min(1, marcas[i] + k * f);
    // La mano izquierda del otro cae en su lado derecho.
    final lado = g.izquierda ? 0 : 1;
    if (cuerpo) {
      suma(3 + lado, g.deLado ? .022 : .007);
      suma(5, g.deLado ? .006 : .017);
    } else if (g == Golpe.upper) {
      suma(2, .020);
      suma(lado, .005);
    } else {
      suma(lado, g.deLado ? .017 : .010);
      suma(2, g.deLado ? .003 : .008);
    }
  }

  bool get enPie => accion != Accion.caido && accion != Accion.ko && accion != Accion.tumbado && accion != Accion.vacio;
  bool get puedeActuar => accion == Accion.libre || accion == Accion.bloqueo;

  /// Cuánto le queda de sano: lo que ha recibido, sobre todo al cuerpo, también le quita fuerza.
  double get entero => .55 + .45 * (cabeza * .4 + cuerpo * .6) / 100;

  /// Cansado pega menos y más lento, poco a poco: con todo el aire, 1; sin nada, .35 de la fuerza.
  double get vigor => .35 + .65 * pow((energia / 70).clamp(0.0, 1.0), .8);

  /// Con cuánta fuerza sale un golpe ahora (1: toda).
  double get poder => agotado > 0 ? 0 : vigor * entero;
  double get ritmo => p.velocidad * (.86 + .14 * cabeza / 100) * (.72 + .28 * (energia / 45).clamp(0.0, 1.0));
  bool get cansado => energia < 25;

  bool get esquivando => accion == Accion.esquiva && tAccion > .05 && tAccion < .40;

  bool evita(Golpe g, bool cuerpo) {
    if (!esquivando) return false;
    if (g.letal || g == Golpe.lanza) return true;
    if (esquiva == Esquiva.atras) return true;
    if (cuerpo) return false;
    return switch (esquiva) {
      // Al que salta de frente no se le pasa por debajo; al que entra por el costado, no se le va de lado.
      Esquiva.abajo => g != Golpe.upper && g != Golpe.salto,
      _ => !g.deLado,
    };
  }
}

class Combate {
  /// [mas]: en la pelea de tres, el otro rival ([suyo] es el primero), con su habilidad en
  /// [masHabilidades]; los dos van en el orden de sus puestos. [puesto]: el de este jugador (0: el
  /// anfitrión). Sin [mas], es la pelea de dos de siempre.
  Combate({required Peleador mio, required Peleador suyo, bool anfitrion = true, this.remoto = false, int? semilla, Habilidad? miHabilidad, Habilidad? suHabilidad, bool combos = true, this.rafagas = true, this.patadas = true, this.correr = false, this.jaula = false, this.vacio = false, this.fabrica = false, this.casa = false, this.objetos, List<Peleador> mas = const [], List<Habilidad?> masHabilidades = const [], int puesto = 0})
    : yo = Boxeador(mio, 0, 0),
      otros = [Boxeador(suyo, 0, 0), for (final p in mas) Boxeador(p, 0, 0)],
      anfitrion = mas.isEmpty ? anfitrion : puesto == 0,
      _azar = Random(semilla ?? (remoto ? null : 1)) {
    if (mas.isEmpty) {
      yo.puesto = anfitrion ? 0 : 1;
      rival.puesto = 1 - yo.puesto;
    } else {
      yo.puesto = puesto;
      for (final (i, b) in otros.indexed) {
        b.puesto = i < puesto ? i : i + 1;
      }
    }
    todos = [yo, ...otros]..sort((a, b) => a.puesto.compareTo(b.puesto));
    salidas = casa ? salidasCasa(objetos?.semilla ?? semilla ?? 1) : const [];
    yo.habilidad = miHabilidad;
    rival.habilidad = suHabilidad;
    for (final (i, b) in otros.skip(1).indexed) {
      b.habilidad = i < masHabilidades.length ? masHabilidades[i] : null;
    }
    for (final b in todos) {
      b.conCombos = combos;
      _aSuEsquina(b, trio ? 1.45 : 1.0);
    }
    if (vacio) objetos?.redondear();
    if (fabrica) objetos?.enDosPisos();
    if (casa) objetos?.porLaCasa();
    _elegirBlancos();
    _mirarse(9);
  }

  /// El jugador de este teléfono y sus rivales (en la de dos, uno solo: [rival]).
  final Boxeador yo;
  final List<Boxeador> otros;
  Boxeador get rival => otros.first;

  /// Todos, en el orden de sus puestos.
  late final List<Boxeador> todos;

  /// Pelea de tres, todos contra todos.
  bool get trio => otros.length > 1;

  /// Esa puerta no se mueve: la trancó el impostor. En las demás peleas, nunca.
  bool trancada(int i) => false;

  /// Cuánto más rápido se corre que se camina, y lo que cansa por segundo (el Impostor los cambia).
  double get rapidezCorrer => rapidezTrote;
  double get gastoCorrer => gastoTrote;

  /// Quien lleva el reloj y da la decisión. En la de tres, si el anfitrión se va, lo pasa a ser el de
  /// puesto más bajo que siga conectado (ver [pasarReloj]).
  bool anfitrion;

  /// El de puesto más bajo que sigue conectado lleva el reloj.
  void pasarReloj() {
    final quien = todos.where((b) => !b.desconectado).firstOrNull;
    anfitrion = identical(quien, yo);
  }

  /// Dónde espera cada uno: en la de dos, uno frente al otro; en la de tres, en triángulo.
  void _aSuEsquina(Boxeador b, double r) {
    if (casa) return _aSuSalida(b);
    if (!trio) {
      b
        ..x = b.puesto == 0 ? -r : r
        ..z = 0;
      return;
    }
    final a = pi + 2 * pi * b.puesto / 3;
    b
      ..x = r * cos(a)
      ..z = r * sin(a);
  }

  /// A quién mira [b]: en la de dos, al otro; en la de tres, al que tenga más cerca de los que siguen
  /// en pie (no cambia por poco: que no salte de uno a otro).
  Boxeador blancoDe(Boxeador b) => b.blanco ?? (identical(b, yo) ? rival : yo);

  static double _entre(Boxeador a, Boxeador b) => sqrt(pow(a.x - b.x, 2) + pow(a.z - b.z, 2));

  /// Qué tan lejos tiene [b] a quien mira.
  double distanciaDe(Boxeador b) => _entre(b, blancoDe(b));

  void _elegirBlancos() {
    if (!trio) {
      yo.blanco = rival;
      rival.blanco = yo;
      return;
    }
    for (final b in todos) {
      if (b.accion == Accion.ahoga) continue;
      // El de otro teléfono lo dice él (ver Enlace); hasta que lo diga, se calcula aquí.
      if (remoto && !identical(b, yo) && b.blanco != null) continue;
      Boxeador? mejor;
      var dm = double.infinity;
      for (final o in todos) {
        if (identical(o, b) || o.fuera) continue;
        // Al que está en la lona, solo si no queda otro.
        var d = _entre(b, o) + (_conPisos ? (o.alto - b.alto).abs() : o.alto) * 1.2 + (o.enPie ? 0 : 6) + (casa && !seVen(b, o) ? 12 : 0);
        if (identical(o, b.blanco)) d -= .5;
        if (d < dm) {
          dm = d;
          mejor = o;
        }
      }
      if (mejor != null) b.blanco = mejor;
    }
  }

  /// En línea, si la red se tranca, los golpes del rival llegan juntos. Con ráfagas salen pegados, uno
  /// tras otro; sin ellas, cada uno guarda la misma pausa que tuvo que guardar quien los tiró.
  final bool rafagas;

  /// Se vale patear (en el boxeo no).
  final bool patadas;

  /// Se corre en vez de esquivar (en la calle).
  final bool correr;

  /// Se pelea dentro de la jaula: ocho lados de malla, y se puede trepar.
  final bool jaula;

  /// Se pelea en lo alto, sin nada alrededor: el que se sale se cae y pierde, y en vez de correr se agarra.
  final bool vacio;

  /// Se pelea en La Fábrica: dos pisos, y el de abajo se llena de agua.
  final bool fabrica;

  /// Se pelea en La Casa: se camina por toda ella, por dentro y por fuera; y dónde empieza cada puesto.
  final bool casa;
  late final List<V3> salidas;

  /// Cuánto llevan meciéndose las cadenas (s).
  double relojCadenas = 0;

  /// El rival es otra persona: sus golpes y su estado llegan por la red.
  final bool remoto;
  final Random _azar;

  Fase fase = Fase.presentacion;
  int asalto = 1;
  double restante = segundosPresentacion;
  Final resultado = Final.ninguno;
  String motivo = '';

  final sucesos = <Suceso>[];

  /// Las cajas de la calle y lo que traen (null: no hay), y lo que va por el aire.
  final Objetos? objetos;
  final vuelos = <Vuelo<Boxeador>>[];

  /// Dónde fue la última explosión.
  (double, double)? explosion;

  /// Lo que hay que mandarle al rival: golpes que salen y resultados de los suyos.
  final golpesPorMandar = <({int serie, Golpe golpe, bool cuerpo, double potencia, int blanco, Arma? arma})>[];
  final objetosPorMandar = <AvisoObjeto>[];

  /// En La Casa: las puertas que están cerradas (un bit por cada una), y hace cuánto que alguien movió alguna.
  late int cerradas = casa ? (1 << puertasCasa.length) - 1 : 0;
  double _quietas = 99;
  /// [de]: el puesto de quien tiró el golpe (en la de tres lo leen los dos rivales).
  final resultadosPorMandar = <({int serie, Golpe golpe, bool cuerpo, Resultado resultado, double dano, int de})>[];

  /// Los golpes propios que este teléfono ya mostró como buenos, mientras llega la respuesta.
  final _mostrados = <int, Resultado>{};

  /// Qué tan lejos está quien mira este jugador.
  double get distancia => distanciaDe(yo);

  /// En línea: dónde está el rival de verdad, según su teléfono. El que se dibuja va un poco atrás.
  (double, double)? get sitioRival => rival.sitio;
  set sitioRival((double, double)? s) => rival.sitio = s;

  /// Si el golpe alcanza lo dice quien lo tira, por lo que ve en su teléfono; el otro decide si lo
  /// tapó o lo esquivó, y cuánto le quitó. Aquí, el último golpe de este jugador que terminó de salir,
  /// y un bit por cada uno de los últimos ocho: 1, alcanzó (el de más a la derecha es el último).
  int ultimaLlegada = 0, llegadas = 0;

  /// Lo que dice [de] (sin decirlo, el rival) de sus últimos golpes.
  void llegadasDelRival(int ultima, int cuales, {Boxeador? de}) {
    (de ?? rival)
      .._ultimaRed = ultima
      .._llegadasRed = cuales;
  }

  /// null: todavía no se sabe.
  bool? _alcanzo(Boxeador a, int serie) {
    final k = a._ultimaRed - serie;
    return k < 0 || k > 7 ? null : a._llegadasRed >> k & 1 == 1;
  }

  /// Por dónde ha pasado este jugador en el último instante.
  final _rastro = <(double, double)>[];

  /// Qué tan lejos está [d] de [a] para saber si el golpe llega. Con el del rival, se mide desde
  /// donde él está de verdad, hasta donde veía a este jugador al pegar. Antes se medía desde su
  /// dibujo, que va atrasado: el que tiene que acercarse para pegar perdía casi la mitad de los
  /// golpes que en su teléfono entraban, y el de brazos largos casi ninguno.
  ///
  /// Solo se usa si no llega a tiempo lo que dice [llegadasDelRival].
  double _lejos(Boxeador a, Boxeador d) {
    final s = a.sitio;
    if (!remoto || s == null || identical(a, yo) || !identical(d, yo)) return _entre(a, d);
    double de((double, double) p) => sqrt(pow(p.$1 - s.$1, 2) + pow(p.$2 - s.$2, 2));
    final ya = de((yo.x, yo.z));
    return _rastro.isEmpty ? ya : min(ya, de(_rastro.first));
  }
  /// En la de tres: él, o a quien mira.
  bool get alguienCaido => !yo.enPie || !blancoDe(yo).enPie;

  /// Se puede pegar. En la de dos, con uno en la lona todo se detiene; en la de tres siguen los otros.
  bool get peleando => fase == Fase.pelea && (trio ? todos.where((b) => b.enPie).length >= 2 : !alguienCaido);

  // --- Órdenes ------------------------------------------------------------------------------

  /// Lo que se empuja la palanca: [adelante] hacia el rival, [lado] hacia su derecha (-1..1).
  void mover(Boxeador b, double adelante, double lado) {
    if (b.trepado) {
      // En la malla: hacia arriba, y hacia su derecha.
      b
        ..trepaY = peleando ? adelante.clamp(-1.0, 1.0) : 0
        ..trepaX = peleando ? lado.clamp(-1.0, 1.0) : 0
        ..corriendo = false;
      return;
    }
    if (b.accion == Accion.muro) return;
    // Entre asalto y asalto cada quien espera donde quedó.
    if (casa && fase == Fase.descanso) adelante = lado = 0;
    if (CombateFabrica._enCamino(b) || b.accion == Accion.ahoga || b.accion == Accion.ahogado) {
      // En una cadena, la palanca escoge para qué lado saltar.
      if (b.accion == Accion.cadena && adelante.abs() > .4) b.rumbo = adelante.sign;
      b.corriendo = false;
      if (!CombateFabrica._enCamino(b)) b.vx = b.vz = 0;
      return;
    }
    // En el clinch la palanca solo gira: los pasos los da la fuerza de los dos.
    final clinch = enLoAlto(b) && (b.accion == Accion.clinch || agarradoPor(b) != null);
    b.clinchLado = clinch ? lado.clamp(-1.0, 1.0) : 0;
    if (clinch || fase == Fase.fin || fase == Fase.presentacion || !b.enPie || b.accion == Accion.aturdido || b.accion == Accion.abrazo || b.accion == Accion.recoge) {
      b.corriendo = false;
      b.vx = b.vz = 0;
      return;
    }
    final l = sqrt(adelante * adelante + lado * lado);
    if (l > 1) {
      adelante /= l;
      lado /= l;
    }
    var v = b.p.piernas * (b.cojo ? pasoCojo : 1) * (b.accion == Accion.bloqueo ? .55 : 1) * (b.golpe != null ? .5 : 1) * (sujeto(b) ? .2 : 1) * (b.conCaja ? .72 : 1) * (.78 + .22 * b.energia / 100);
    // Encima del rival no hay a dónde correr hacia adelante.
    final topa = adelante > .5 && distanciaDe(b) < distanciaMinima + .12;
    b.corriendo = correr && !b.cojo && !enLoAlto(b) && b.quiereCorrer && peleando && l > .35 && !topa && b.accion == Accion.libre && b.golpe == null && b.agotado <= 0 && b.energia >= (b.corriendo ? 1 : energiaTrote) && !sujeto(b);
    if (b.corriendo) v *= rapidezCorrer;
    // Con el agua encima cuesta caminar.
    if (abajo(b)) v *= 1 - .36 * min(1, agua / 1.2);
    // Hacia atrás casi igual de rápido: se puede huir.
    if (adelante < 0) v *= .96;
    final s = sin(b.giro), c = cos(b.giro);
    b
      ..vx = (s * adelante + c * lado) * v
      ..vz = (c * adelante - s * lado) * v;
  }

  /// [abajo]: tapa el cuerpo en vez de la cabeza (null: como esté; al empezar, la cabeza).
  void bloquear(Boxeador b, bool si, {bool? abajo}) {
    if (b.conCaja) si = false; // Tiene las manos ocupadas.
    if (si && b.accion == Accion.bloqueo) {
      b.guardiaBaja = abajo ?? b.guardiaBaja;
    } else if (si && b.accion == Accion.libre && b.golpe == null && fase != Fase.fin) {
      b
        ..accion = Accion.bloqueo
        ..guardiaBaja = abajo ?? false
        ..tAccion = 0;
    } else if (!si && b.accion == Accion.bloqueo) {
      b.accion = Accion.libre;
    }
  }

  Boxeador _otro(Boxeador b) => blancoDe(b);

  /// Alguien lo tiene abrazado: no puede pegar ni esquivar.
  bool sujeto(Boxeador b) => todos.any((o) => !identical(o, b) && o.agarra && identical(blancoDe(o), b));

  /// Sin fuerzas para pegar, se lanza a abrazar.
  void abrazar(Boxeador b) {
    if (!peleando || !b.puedeActuar || b.manco || b.golpe != null || b._esperaAbrazo > 0 || sujeto(b) || b.conCaja) return;
    b
      ..accion = Accion.abrazo
      ..tAccion = 0
      ..agarro = false
      ..enCola = null;
  }

  /// Si ahora mismo [b] puede usar su habilidad.
  bool puedeHabilidad(Boxeador b) {
    if (!b.habilidadLista || fase != Fase.pelea) return false;
    return switch (b.habilidad) {
      null => false,
      Habilidad.recuperacion => b.enPie && b.enRojo,
      Habilidad.resurreccion => b.accion == Accion.caido && b.conteo <= conteoResurreccion,
      Habilidad.letal => peleando && !b.manco && b.puedeActuar && !sujeto(b),
      Habilidad.energizer => b.enPie,
    };
  }

  /// Usa la habilidad que escogió: una sola vez en toda la pelea.
  bool usarHabilidad(Boxeador b) {
    if (!puedeHabilidad(b)) return false;
    if (b.habilidad == Habilidad.letal) return lanzar(b, b.suLetal); // Se gasta al salir el golpe.
    switch (b.habilidad!) {
      case Habilidad.recuperacion:
        double cuanto(double v) => max(puntosRecuperacion, vidaVerde + 1 - v);
        if (b.cabeza <= b.cuerpo) {
          b._curaCabeza = cuanto(b.cabeza);
        } else {
          b._curaCuerpo = cuanto(b.cuerpo);
        }
      case Habilidad.resurreccion:
        b.resucita = true;
      case Habilidad.energizer:
        b
          ..fondo = 100
          ..energia = 100
          ..agotado = 0
          ..racha = 0;
      case Habilidad.letal:
    }
    _gastaHabilidad(b);
    return true;
  }

  void _gastaHabilidad(Boxeador b) {
    b.habilidadLista = false;
    sucesos.add(Suceso('habilidad', aMi: identical(b, yo), habilidad: b.habilidad, quien: b));
  }

  /// Lo que hay que esperar desde que un golpe cae hasta que sale el otro: con la otra mano, menos.
  static double _pausa(Golpe a, Golpe b) => a.izquierda != b.izquierda ? .07 : .17;

  /// Con un objeto en la mano, el jab es su golpe rápido y el recto el fuerte; con una caja, cualquiera
  /// la lanza.
  bool lanzar(Boxeador b, Golpe pedido, {bool cuerpo = false}) {
    if (b.trepado) return _saltarEncima(b);
    final sale = _conLoQueLleva(b, pedido);
    if (sale == null) return false;
    final g = sale;
    if (g.patada && !patadas) return false;
    if (g.patada ? b.cojo : b.manco) return false;
    if (g.letal && (b.habilidad != Habilidad.letal || !b.habilidadLista)) return false;
    if (peleando && b.sombra && b.accion == Accion.esquiva) {
      // Haciendo sombras, el golpe sale apenas termina la esquiva.
      b.enCola = (g, cuerpo);
      return false;
    }
    if (!peleando || !b.puedeActuar || sujeto(b)) return false;
    if (b.sinFuerza && !g.letal && g != Golpe.lanza) {
      abrazar(b);
      return false;
    }
    if (g.volado && !g.letal && !b.puedeVolado) return false;
    if (g.volado) cuerpo = false; // Siempre a la cabeza.
    final ya = b.golpe;
    if (ya != null) {
      // Combinaciones: después del impacto, la otra mano ya puede salir.
      final libre = b.tGolpe > ya.impacto + _pausa(ya, g);
      if (!libre) {
        b.enCola = (g, cuerpo);
        return false;
      }
    }
    if (g.letal) {
      _gastaHabilidad(b);
    } else if (g.volado) {
      b
        ..volados -= 1
        ..esperaVolado = segundosEntreVolados;
    }
    b
      ..racha = b.sinGolpear < .95 ? b.racha + 1 : 0
      ..objetivo = blancoDe(b);
    // Descansado y con aire, el golpe de poder sale con todo.
    final lleno = g != Golpe.jab && b.sinGolpear > 1.1 && b.energia > 65;
    b.encadenar(g, cuerpo);
    final premio = b.combo?.premio ?? 1.0;
    final gasto = g.gasto * (armaDe(b, g) == Arma.cadenas ? 1.2 : 1) * 1.1 * (1 + .14 * min(b.racha, 10)) / (b.p.aguante * rindeEnergia);
    b
      ..accion = Accion.libre
      ..golpe = g
      ..tGolpe = 0
      ..alCuerpo = cuerpo
      ..resuelto = false
      ..enCola = null
      // El Letal no depende del cansancio.
      ..potencia = g.letal ? b.p.fuerza : b.p.fuerza * b.poder * (lleno ? 1.25 : 1) * (b.contra > 0 ? b.p.contragolpe : 1) * premio
      ..contra = 0
      ..serie += 1
      ..sinGolpear = 0
      ..lanzados += 1
      ..energia = max(0, b.energia - gasto)
      ..fondo = max(40, b.fondo - gasto * (g.volado ? .33 : .13));
    if (b.energia < 1 && !g.letal) b._recargado = true;
    final mio = identical(b, yo), a = b.objetivo;
    sucesos.add(Suceso('lanza', aMi: identical(a, yo), golpe: g, quien: a, de: b));
    if (b.combo != null) sucesos.add(Suceso('combo', aMi: identical(a, yo), golpe: g, combo: b.combo, quien: a, de: b));
    if (mio && remoto) golpesPorMandar.add((serie: b.serie, golpe: g, cuerpo: cuerpo, potencia: b.potencia, blanco: a?.puesto ?? 0, arma: armaDe(b, g)));
    return true;
  }

  void esquivar(Boxeador b, Esquiva e) {
    if (correr || !peleando || !b.puedeActuar || b.energia < 5 || sujeto(b) || b.conCaja) return;
    if (b.golpe != null && b.tGolpe < b.golpe!.impacto + .08) return;
    b
      ..golpe = null
      ..enCola = null
      ..accion = Accion.esquiva
      ..esquiva = e
      ..esquivas += 1
      ..tAccion = 0
      ..energia = max(0, b.energia - 7 / (b.p.aguante * rindeEnergia));
    if (b.energia < 1) b._recargado = true;
  }

  /// Con el botón sostenido, una esquiva detrás de otra, sin repetir la de antes.
  void _sombrear(Boxeador b) {
    if (!b.quiereSombra || !peleando || (b.accion != Accion.libre && b.accion != Accion.esquiva)) {
      b.sombra = false;
      return;
    }
    if (b.accion != Accion.libre || b.golpe != null) return;
    final cola = b.enCola;
    b.enCola = null;
    if (cola != null && b.sombra && lanzar(b, cola.$1, cuerpo: cola.$2)) return;
    final antes = b.esquivas;
    esquivar(b, Esquiva.values[(b.esquiva.index + 1 + alAzar(Esquiva.values.length - 1)) % Esquiva.values.length]);
    b.sombra = b.esquivas != antes;
  }

  /// Caído: cada toque ayuda a levantarse (cada caída cuesta más). Si no salió sorteado, se queda
  /// a un pelo.
  void empujon(Boxeador b) {
    // Debajo del agua, cada toque ayuda a zafarse.
    if (b.accion == Accion.ahogado) b.forcejeo = min(1, b.forcejeo + 1 / 13);
    if (b.accion != Accion.caido) return;
    b.levanta = min(b.sePara ? 1 : .88, b.levanta + 1 / (7 + 4 * min(b.caidas, 5)));
  }

  // --- El tiempo ----------------------------------------------------------------------------

  void paso(double dt) {
    if (remoto) {
      _rastro.add((yo.x, yo.z));
      if (_rastro.length > cuadrosRastro) _rastro.removeAt(0);
      for (final b in otros) {
        if (b._enEspera.isNotEmpty && _puedeSalir(b, b._enEspera.first.$2)) {
          final (serie, g, cuerpo, potencia, a, arma) = b._enEspera.removeAt(0);
          _saleDelRival(serie, g, cuerpo, potencia, b, a, arma);
        }
      }
    }
    _reloj(dt);
    if (fabrica) relojCadenas += dt;
    _quietas += dt;
    for (final b in todos) {
      _cuerpo(b, dt);
    }
    if (fabrica) _inunda();
    _despega = max(0, _despega - dt);
    _elegirBlancos();
    for (final b in todos) {
      // Abrazado, el golpe que iba saliendo se queda en nada.
      if (sujeto(b)) {
        b
          ..golpe = null
          ..enCola = null;
      }
    }
    // Dos veces: si uno está contra las cuerdas, el otro cede lo que falta.
    _separar();
    _separar();
    for (final b in todos) {
      _rodear(b);
    }
    _mirarse(dt);
    for (final b in todos) {
      _golpes(b, dt);
    }
    _volar(dt);
    for (final o in objetos?.lista ?? const <Objeto>[]) {
      o.t += dt;
    }
    _mechas();
    if (remoto) _repasar();
    if (vacio || fabrica) {
      for (final b in todos) {
        b
          ..enClinch = enClinchCon(b) != null
          ..tambalea = alBorde(b);
      }
    }
    _finales();
  }

  void _reloj(double dt) {
    // En la de dos el reloj se detiene con uno en la lona; en la de tres sigue: los otros pelean.
    if (fase == Fase.fin || (fase == Fase.pelea && !trio && alguienCaido)) return;
    restante = max(0, restante - dt);
    if (restante > 0 || !anfitrion) return;
    switch (fase) {
      case Fase.presentacion:
        cambiarFase(Fase.pelea, asalto, segundosAsalto);
      case Fase.pelea:
        if (asalto >= asaltos) {
          decidir();
        } else {
          cambiarFase(Fase.descanso, asalto, segundosDescanso);
        }
      case Fase.descanso:
        cambiarFase(Fase.pelea, asalto + 1, segundosAsalto);
      case Fase.fin:
    }
  }

  /// También la llama la red: el invitado sigue el reloj del anfitrión.
  void cambiarFase(Fase f, int a, double r) {
    if (fase == Fase.fin) return;
    final nueva = f != fase || a != asalto;
    fase = f;
    asalto = a;
    restante = r;
    if (!nueva) return;
    for (final b in otros) {
      b._enEspera.clear();
      b._previstos.clear();
    }
    sucesos.add(Suceso(f == Fase.pelea ? 'asalto' : 'campana', numero: a));
    for (final b in todos) {
      // En la esquina le ponen hielo: la hinchazón baja un poco.
      if (f == Fase.descanso) {
        for (var i = 0; i < b.marcas.length; i++) {
          b.marcas[i] *= .85;
        }
      }
      b
        ..golpe = null
        ..enCola = null
        ..combo = null
        ..cadenaToca = false
        ..cadena.clear();
      if (f == Fase.pelea) b.volados = max(1, b.volados);
      if (f == Fase.descanso && (!remoto || identical(b, yo))) {
        b
          ..cabeza = min(100, b.cabeza + (objetos != null ? recargaCalle : recargaBoxeo))
          ..cuerpo = min(100, b.cuerpo + (objetos != null ? recargaCalle : recargaBoxeo))
          ..fondo = min(100, b.fondo + 16)
          ..energia = min(100, b.fondo + 16)
          ..racha = 0
          ..agotado = 0
          ..caidasAsalto = 0
          ..mareo = 0;
        if (b.enPie || b.accion == Accion.tumbado) b.accion = Accion.libre;
        b._dolera = 0;
        // En la de tres el reloj no se detiene: al que la campana agarra en la lona, lo salva.
        if (trio && b.accion == Accion.caido) _pararse(b);
      }
    }
    _campanaObjetos(f, a);
    if (f == Fase.descanso) {
      // Cada uno a su esquina.
      for (final b in todos) {
        if (b.cayendo) continue;
        if (casa) {
          // En La Casa el asalto que viene sigue desde donde quedó cada quien.
          if (!remoto || identical(b, yo)) b.vx = b.vz = b.arrastreX = b.arrastreZ = 0;
          continue;
        }
        if (fabrica) {
          if (!remoto || identical(b, yo)) _aSuSitio(b);
          continue;
        }
        b.arrastreX = b.arrastreZ = b.alto = b._bajando = 0;
        if (!remoto || identical(b, yo)) _aSuEsquina(b, trio ? 1.8 : 1.5);
      }
    }
  }

  void decidir() {
    double cuenta(Boxeador b) => b.recibido + b.caidas * 15;
    if (trio) {
      // Gana quien haya recibido menos de los que siguen; los demás, en ese orden.
      final quedan = todos.where((b) => !b.fuera).toList()..sort((a, b) => cuenta(a).compareTo(cuenta(b)));
      for (final (i, b) in quedan.indexed) {
        b.lugar = i + 1;
      }
      return terminar(identical(quedan.firstOrNull, yo) ? Final.gana : Final.pierde, 'Decisión de los jueces');
    }
    final d = cuenta(rival) - cuenta(yo);
    terminar(d.abs() < 1 ? Final.empate : (d > 0 ? Final.gana : Final.pierde), 'Decisión de los jueces');
  }

  void terminar(Final f, String porque) {
    if (fase == Fase.fin) return;
    fase = Fase.fin;
    resultado = f;
    motivo = porque;
    sucesos.add(const Suceso('fin'));
  }

  void _cuerpo(Boxeador b, double dt) {
    final mio = identical(b, yo), manda = mio || !remoto;
    b
      ..tAccion += dt
      ..tSacudida += dt
      ..sinGolpear += dt
      ..contra = max(0, b.contra - dt)
      ..intocable = max(0, b.intocable - dt)
      ..mareo = max(0, b.mareo - 9 * dt);
    if (b._previstos.isNotEmpty) {
      // Lo adelantado que nadie respondió (se perdió el aviso) no se queda para siempre.
      for (var i = b._previstos.length - 1; i >= 0; i--) {
        final p = b._previstos[i];
        if (p.t + dt > segundosPrevisto || !b.enPie) {
          b._previstos.removeAt(i);
        } else {
          b._previstos[i] = (serie: p.serie, cuerpo: p.cuerpo, dano: p.dano, t: p.t + dt);
        }
      }
    }
    b.cayendo ? _cayendo(b, dt) : _bajar(b, dt);
    if (b.cayendo) return;
    if (fabrica && manda) _ahogos(b, dt);
    if (manda) {
      final x0 = b.x, z0 = b.z;
      if (b.trepado) {
        _porLaMalla(b, dt);
      } else if (vacio) {
        _enLoAlto(b, dt);
        if (b.cayendo) return;
      } else if (fabrica) {
        _porLaFabrica(b, dt);
        if (b.cayendo) return;
      } else if (casa) {
        _porLaCasa(b, dt);
      } else {
        b
          ..x += (b.vx + b.arrastreX) * dt
          ..z += (b.vz + b.arrastreZ) * dt
          ..arrastreX = b.arrastreX * exp(-_freno * dt)
          ..arrastreZ = b.arrastreZ * exp(-_freno * dt);
        _dentro(b);
      }
      if (b.corriendo && (b.accion != Accion.libre || b.golpe != null || !peleando)) b.corriendo = false;
      if (b.corriendo) {
        // Contra el borde no avanza, y tampoco se cansa.
        final va = sqrt(b.vx * b.vx + b.vz * b.vz) * dt, fue = sqrt(pow(b.x - x0, 2) + pow(b.z - z0, 2));
        b.energia = max(0, b.energia - gastoCorrer * dt * (va <= 0 ? 0 : min(1, fue / va)) / b.p.aguante);
        if (b.energia < 1) b._recargado = true;
      }
      final sube = recargaEnergia * (.5 + .5 * b.cuerpo / 100) * (b.accion == Accion.bloqueo || b.sombra ? .55 : 1) * b.p.aguante;
      if (b.energia > 15) b._recargado = true;
      if (!b.enPie && b.accion != Accion.tumbado) {
        b._curaCabeza = b._curaCuerpo = 0;
      } else {
        final ca = min(b._curaCabeza, _curaPorSegundo * dt), cu = min(b._curaCuerpo, _curaPorSegundo * dt);
        b
          ..cabeza = min(100, b.cabeza + ca)
          ..cuerpo = min(100, b.cuerpo + cu)
          .._curaCabeza -= ca
          .._curaCuerpo -= cu;
      }
      // Sangrar desgasta, pero por sí solo no tumba a nadie.
      if (peleando && b.cabeza > 1) b.cabeza = max(1, b.cabeza - b.cortes * dt / segundosPorPunto);
      if (peleando) _sangrar(b, dt);
      if ((b._esperaPide -= dt) <= (remoto && !anfitrion ? -_pideVale : 0)) b._pide = -1;
      b
        .._esperaAbrazo = max(0, b._esperaAbrazo - dt)
        .._esperaClinch = max(0, b._esperaClinch - dt)
        ..esperaVolado = max(0, b.esperaVolado - dt)
        ..agotado = max(0, b.agotado - dt);
      if (b.energia < 1 && b._recargado && b.enPie && !b.trepado && b.accion != Accion.cadena && fase == Fase.pelea) {
        b
          .._recargado = false
          ..energia = 0
          ..agotado = segundosAgotado
          ..enCola = null;
        sucesos.add(Suceso('agotado', aMi: mio, quien: b));
      }
      if (b.agotado <= 0 && !b.corriendo && !b.trepado && b.accion != Accion.cadena && !b.empuja && b.sinGolpear > .75 && b.enPie && b.energia < b.fondo) b.energia = min(b.fondo, b.energia + sube * dt);
    }
    switch (b.accion) {
      case Accion.esquiva:
        // Haciendo sombras se echa hacia atrás sin moverse del sitio.
        if (b.esquiva == Esquiva.atras && !b.sombra && b.tAccion < .22 && manda) {
          b
            ..x -= sin(b.giro) * 1.7 * dt
            ..z -= cos(b.giro) * 1.7 * dt;
          _dentro(b);
        }
        if (b.tAccion >= durEsquiva && manda) b.accion = Accion.libre;
      case Accion.aturdido:
        if (b.tAccion >= durAturdido && manda) b.accion = Accion.libre;
      case Accion.abrazo:
        if (manda) _abrazo(b, dt);
      case Accion.clinch:
        if (manda) _clinch(b, dt);
      case Accion.caido:
        if (manda) _enLona(b);
      case Accion.recoge:
        if (manda) _recoge(b);
      case Accion.tumbado:
        if (manda && b.tAccion >= durTumbado) {
          b
            ..accion = Accion.libre
            ..tAccion = 0
            ..intocable = .7;
          if (b.porMalla) _pararDeMalla(b);
        }
      case Accion.libre || Accion.bloqueo || Accion.ko || Accion.trepado || Accion.vacio || Accion.escala || Accion.cadena || Accion.salta || Accion.ahoga || Accion.ahogado || Accion.muro:
    }
    if (manda) _sombrear(b);
  }

  void _abrazo(Boxeador b, double dt) {
    final o = _otro(b), distancia = distanciaDe(b);
    void suelta(double empuje) => b
      ..accion = Accion.libre
      ..tAccion = 0
      ..agarro = false
      .._esperaAbrazo = entreAbrazos
      ..arrastreX = -sin(b.giro) * empuje * _freno
      ..arrastreZ = -cos(b.giro) * empuje * _freno;
    if (!o.enPie || (o.alto - (_conPisos ? b.alto : 0)).abs() > (casa ? .5 : .2) || (casa && !sinEstorbo(b, o)) || fase != Fase.pelea) return suelta(0);
    if (distancia > _distanciaAbrazo) {
      final v = min(b.agarro ? 1.0 : b.p.piernas * .80, (distancia - _distanciaAbrazo) / dt);
      b
        ..x += sin(b.giro) * v * dt
        ..z += cos(b.giro) * v * dt;
      _dentro(b);
    }
    if (b.agarro) {
      if (b.tAccion >= durAbrazo || distancia > 1.1) suelta(.22);
    } else if (distancia < .78 && o.esquivando) {
      // Se le escapó, y queda regalado.
      o.contra = .8;
      suelta(0);
    } else if (distancia <= .62) {
      b
        ..agarro = true
        ..tAccion = 0;
      sucesos.add(Suceso('agarra', aMi: identical(o, yo), quien: o, de: b));
    } else if (b.tAccion >= durIntento) {
      suelta(0);
    }
  }

  void _enLona(Boxeador b) {
    final n = (b.tAccion / segundoConteo).floor();
    if (n > b.conteo) {
      b.conteo = min(10, n);
      sucesos.add(Suceso('conteo', numero: b.conteo, aMi: identical(b, yo), quien: b));
    }
    // Con Resurrección se para siempre, apenas termina de caer.
    if ((b.sePara && b.levanta >= 1 && b.conteo >= 3) || (b.resucita && b.tAccion > 1.1)) {
      _pararse(b);
    } else if (b.conteo >= 10) {
      b.accion = Accion.ko;
    }
  }

  void _pararse(Boxeador b) {
    {
      b
        ..resucita = false
        ..accion = Accion.libre
        ..tAccion = 0
        ..cabeza = cabezaAlPararse
        ..cuerpo = cuerpoAlPararse
        ..energia = min(70, b.fondo)
        ..agotado = 0
        ..mareo = 0
        ..intocable = 1.2;
      sucesos.add(Suceso('sube', aMi: identical(b, yo), quien: b));
      if (correr && patadas && b.caidas >= caidasLesion && !b._yaLesion) lesionar(b, _azar.nextBool() ? Lesion.brazo : Lesion.pierna);
    }
  }

  /// Se le lastima [cual], o se le cura. En línea lo decide el teléfono de cada quien.
  void lesionar(Boxeador b, Lesion cual) {
    if (cual == b.lesion) return;
    b.lesion = cual;
    if (cual == Lesion.ninguna || b._yaLesion) return;
    b
      .._yaLesion = true
      ..enCola = null
      ..corriendo = false;
    // Lo que tuviera en los puños se le cae.
    if (b.manco) _soltar(b);
    sucesos.add(Suceso('lesion', numero: cual.index, aMi: identical(b, yo), quien: b));
  }

  /// Después de un abrazo se separan poco a poco, no de un salto.
  double _despega = 0;

  void _separar() {
    for (var i = 0; i < todos.length; i++) {
      for (var j = i + 1; j < todos.length; j++) {
        // En la de dos, el del jugador va primero (como siempre).
        final (a, b) = identical(todos[j], yo) ? (todos[j], todos[i]) : (todos[i], todos[j]);
        _separarDos(a, b);
      }
    }
  }

  void _separarDos(Boxeador yo, Boxeador rival) {
    // Uno en la malla y el otro debajo: no se estorban.
    if (yo.accion == Accion.muro || rival.accion == Accion.muro || CombateFabrica._enCamino(yo) || CombateFabrica._enCamino(rival) || yo.accion == Accion.ahogado || rival.accion == Accion.ahogado || yo.trepado || rival.trepado || yo.cayendo || rival.cayendo || (yo.alto - rival.alto).abs() > .8) return;
    final dx = rival.x - yo.x, dz = rival.z - yo.z, d = max(.001, sqrt(dx * dx + dz * dz));
    // Con uno en la lona, el otro se aparta (del que ya quedó fuera de la de tres, menos).
    bool abraza(Boxeador k, Boxeador o) => (k.accion == Accion.abrazo || k.accion == Accion.clinch) && identical(blancoDe(k), o);
    final junto = abraza(yo, rival) || abraza(rival, yo);
    if (junto) _despega = .6;
    final alguienCaido = !yo.enPie || !rival.enPie;
    final minimo = alguienCaido ? (yo.fuera || rival.fuera ? .9 : 1.5) : (junto ? _distanciaAbrazo : distanciaMinima);
    if (d >= minimo) return;
    final falta = minimo - d, k = alguienCaido ? min(falta, .03) : (_despega > 0 && !junto ? min(falta, .010) : falta);
    void corre(Boxeador b, double s, double parte) {
      b
        ..x += s * dx / d * k * parte
        ..z += s * dz / d * k * parte;
      // En el clinch no hay tope en la orilla: si lo están empujando, se tiene que poder caer.
      if (!enLoAlto(b) || enClinchCon(b) == null) _dentro(b);
    }

    if (remoto) {
      // Cada teléfono mueve solo al suyo.
      if (identical(yo, this.yo) && yo.enPie) corre(yo, -1, rival.enPie ? .6 : 1);
      if (identical(rival, this.yo) && rival.enPie) corre(rival, 1, yo.enPie ? .6 : 1);
    } else if (!rival.enPie) {
      corre(yo, -1, 1);
    } else if (!yo.enPie) {
      corre(rival, 1, 1);
    } else {
      corre(yo, -1, .5);
      corre(rival, 1, .5);
    }
  }

  void _mirarse(double dt) {
    void mira(Boxeador a, Boxeador b) {
      if (!a.enPie) return;
      // En la malla queda de cara a ella.
      if (casa) _verSiEncara(a, dt);
      final meta = casa ? _rumboCasa(a) : a.trepado ? paredDe(a.x, a.z) : a.accion == Accion.escala ? (a.rumbo > 0 ? 0.0 : pi) : a.accion == Accion.cadena || a.accion == Accion.salta ? a.rumbo * pi / 2 : atan2(b.x - a.x, b.z - a.z);
      final d = atan2(sin(meta - a.giro), cos(meta - a.giro));
      a.giro += d * min(1, dt * 10);
    }

    for (final b in todos) {
      mira(b, blancoDe(b));
    }
  }

  void _golpes(Boxeador a, double dt) {
    final g = a.golpe;
    if (g == null) return;
    final d = a.objetivo ?? blancoDe(a);
    a.tGolpe += dt * a.ritmo;
    if (!a.resuelto && a.tGolpe >= g.impacto) {
      if (g != Golpe.lanza && remoto && a._ultimaRed >= 0 && !identical(a, yo) && identical(d, yo) && _alcanzo(a, a.serie) == null && a._esperaLlegada < segundosLlegada) {
        // Se queda un instante a punto de pegar, hasta saber si alcanza.
        a._esperaLlegada += dt;
        a.tGolpe = g.impacto;
        return;
      }
      a._esperaLlegada = 0;
      _cae(a, d, g);
    }
    final cola = a.enCola;
    if (cola != null && a.resuelto && a.tGolpe > g.impacto + _pausa(g, cola.$1)) {
      a.enCola = null;
      if (lanzar(a, cola.$1, cuerpo: cola.$2)) return;
    }
    if (a.tGolpe >= g.total) a.golpe = null;
  }

  /// Llega el golpe [g] de [a].
  void _cae(Boxeador a, Boxeador d, Golpe g) {
    a.resuelto = true;
    if (g == Golpe.lanza) return _despegar(a, d);
    final mio = identical(a, yo);
    // Entre los dos de otros teléfonos: lo decide el que lo recibe, y aquí se ve cuando lo diga.
    if (remoto && !mio && !identical(d, yo)) return;
    final r = a.enPie ? juzgar(a, d, g, a.alCuerpo) : Resultado.falla;
    if (r == Resultado.limpio || r == Resultado.bloqueado) {
      a.cadenaToca = true;
      if (g.patada && a.enCola != null && (mio || !remoto)) {
        // Con otro golpe pedido, sigue al que empujó: así el combo no se queda corto.
        final e = g.empuje * (r == Resultado.limpio ? .9 : .45) * _freno;
        a
          ..arrastreX = sin(a.giro) * e
          ..arrastreZ = cos(a.giro) * e;
      }
    }
    if (mio && remoto) {
      llegadas = (llegadas << (a.serie - ultimaLlegada).clamp(0, 8) | (_entre(a, d) <= _hastaDonde(a, g) && alcanzaAlto(a, d, g) ? 1 : 0)) & 255;
      ultimaLlegada = a.serie;
      // El daño lo decide el otro teléfono; aquí se ve enseguida lo que parece que pasó.
      _mostrados[a.serie] = r;
      _mostrados.remove(a.serie - 12);
      if (r != Resultado.falla) _mostrar(d, g, a.alCuerpo, r, g.dano * a.potencia * escalaDano, de: a);
      if (r == Resultado.limpio) _prever(d, a.serie, a.alCuerpo, _cuanto(a, d, g, a.alCuerpo, r, a.potencia));
    } else {
      final dano = _aplicar(a, d, g, a.alCuerpo, r, a.potencia);
      if (r != Resultado.falla) _mostrar(d, g, a.alCuerpo, r, dano, de: a);
      if (r == Resultado.limpio || r == Resultado.bloqueado) _gastar(a, g);
      if (remoto) resultadosPorMandar.add((serie: a.serie, golpe: g, cuerpo: a.alCuerpo, resultado: r, dano: dano, de: a.puesto));
    }
  }

  double _hastaDonde(Boxeador a, Golpe g) => a.p.alcance * g.alcance + .06 + (g.conArma ? armaDe(a, g)?.largo ?? 0 : 0);

  /// Qué pasa si [a] le llega ahora a [d].
  Resultado juzgar(Boxeador a, Boxeador d, Golpe g, bool cuerpo) {
    if (!d.enPie || fase != Fase.pelea || (d.agarra && d.accion == Accion.abrazo) || !alcanzaAlto(a, d, g)) return Resultado.falla;
    final si = remoto && !identical(a, yo) ? _alcanzo(a, a.serie) : null;
    // Aunque el otro diga que alcanzó, de muy lejos no puede ser.
    if (si == false || _lejos(a, d) > _hastaDonde(a, g) + (si == null ? 0 : holguraRed)) return Resultado.falla;
    if (d.evita(g, cuerpo) || d.intocable > 0) return Resultado.esquivado;
    if (d.accion == Accion.bloqueo && (g.letal || cuerpo == d.guardiaBaja)) return Resultado.bloqueado;
    return Resultado.limpio;
  }

  /// Cuánto le quita a [d] un golpe que le llega tapado o limpio. No cambia nada: solo la cuenta.
  double _cuanto(Boxeador a, Boxeador d, Golpe g, bool cuerpo, Resultado r, double potencia, {Objeto? lanzado}) {
    final arma = lanzado == null ? armaDe(a, g) : lanzado.arma;
    var dano = (g.conArma && arma != null ? (g.armaFuerte ? arma.fuerte : arma.rapido) : g.dano * escalaDano) * potencia / d.p.defensa;
    if (r == Resultado.bloqueado) {
      // Bien tapado no duele: solo cansa un poco. El metal sí se siente.
      dano = arma?.metal ?? false ? danoTapado : 0;
    } else {
      if (d.accion == Accion.aturdido) dano *= 1.25;
      if (lanzado != null) {
        dano = arma == null ? danoCaja : minimoDe(arma);
      } else if (arma == Arma.cadenas) {
        // Más duro, pero sin pasarse; el que cierra un combo ya venía más fuerte.
        dano = max(dano, min(topeDe(arma!), dano * premioCadenas + sumaCadenas));
      } else if (arma != null) {
        dano = min(topeDe(arma), dano);
      }
    }
    if (cuerpo && r == Resultado.limpio && arma == null) dano *= _danoCuerpo;
    if (r == Resultado.limpio && lanzado == null && arma != null) dano = max(dano, minimoDe(arma));
    return dano;
  }

  /// En línea, al que pega le pareció que su golpe [serie] le entró limpio a [d]: su barra baja ya, sin
  /// esperar la respuesta. El daño de verdad lo sigue decidiendo el teléfono de [d] (ver
  /// [respuestaDelRival]): esto es solo lo que se ve mientras tanto.
  void _prever(Boxeador d, int serie, bool cuerpo, double dano) {
    if (dano <= 0 || !d.enPie) return;
    if (!d._previstos.any((p) => p.cuerpo == cuerpo)) d._base[cuerpo ? 1 : 0] = cuerpo ? d.cuerpo : d.cabeza;
    d._previstos.add((serie: serie, cuerpo: cuerpo, dano: dano, t: 0.0));
  }

  /// Llegó la respuesta del golpe [serie]: lo adelantado se quita, y queda lo que diga su teléfono.
  void _resolver(Boxeador d, int serie, Resultado r, double dano) {
    final i = d._previstos.indexWhere((p) => p.serie == serie);
    if (i < 0) return;
    final p = d._previstos.removeAt(i);
    // Si quedan otros por responder, se cuentan desde lo que este quitó de verdad.
    if (r == Resultado.limpio) d._base[p.cuerpo ? 1 : 0] -= dano;
  }

  /// Le aplica a [d] el golpe y devuelve el daño.
  double _aplicar(Boxeador a, Boxeador d, Golpe g, bool cuerpo, Resultado r, double potencia, {Objeto? lanzado}) {
    if (r == Resultado.falla) return 0;
    if (r == Resultado.esquivado) {
      d.contra = .8;
      return 0;
    }
    final arma = lanzado == null ? armaDe(a, g) : lanzado.arma;
    final dano = _cuanto(a, d, g, cuerpo, r, potencia, lanzado: lanzado);
    if (r == Resultado.bloqueado) {
      d.energia = max(0, d.energia - g.gasto * .9 / rindeEnergia);
    } else {
      a.conectados++;
      _estorba(d, g);
    }
    if (cuerpo) {
      d
        ..cuerpo = max(0, d.cuerpo - dano)
        ..energia = max(0, d.energia - dano * _ahogaCuerpo / rindeEnergia)
        ..fondo = max(40, d.fondo - dano * _fondoCuerpo);
    } else {
      d
        ..cabeza = max(0, d.cabeza - dano)
        ..mareo += dano / escalaDano * (g.conArma ? .5 : 1);
    }
    d.recibido += dano;
    if (r == Resultado.limpio && !cuerpo) {
      if (g == Golpe.overhead || g == Golpe.circular || g == Golpe.salto) _herir(d, heridaFrente);
      if (g.gancho) _herir(d, heridaOjo);
    }
    if (arma != null && r == Resultado.limpio) _cortar(d, cuerpo, arma);
    if (lanzado != null || arma != null) {
      // Un objeto echa para atrás; tapado, menos.
      final e = (lanzado != null || g.armaFuerte ? .20 : (g.conArma ? .13 : .06)) * (r == Resultado.limpio ? 1 : .4) * _freno;
      d
        ..arrastreX = sin(a.giro) * e
        ..arrastreZ = cos(a.giro) * e;
    }
    if (g.patada) {
      // Una patada mueve a cualquiera, aunque la tape.
      final e = g.empuje * (r == Resultado.limpio ? 1 : .5) * _freno;
      d
        ..arrastreX = sin(a.giro) * e
        ..arrastreZ = cos(a.giro) * e;
    }
    if (g.volado && r == Resultado.limpio) {
      // Lo echa para atrás; y a veces lo duerme ahí mismo.
      d
        ..arrastreX = sin(a.giro) * .28 * _freno
        ..arrastreZ = cos(a.giro) * .28 * _freno;
    }
    if (enLoAlto(d)) _empujar(a, d, g, r, lanzado != null);
    if (g.volado && r == Resultado.limpio) {
      if (g.letal) {
        // Tumba, pero no noquea: siempre hay conteo, y se puede parar.
        if (_azar.nextDouble() < chanceLetal) {
          derribar(d, conConteo: true);
          return dano;
        }
      } else if (_azar.nextDouble() < d.chanceCaer(chanceNocaut)) {
        // En el primer asalto lo tumba, pero con conteo: que la pelea no se acabe empezando.
        asalto == 1 ? derribar(d, conConteo: true) : noquear(d);
        return dano;
      }
    } else if (a.combo != null && r == Resultado.limpio && _azar.nextDouble() < d.chanceCaer(0)) {
      derribar(d);
      return dano;
    } else if (g == Golpe.recto && r == Resultado.limpio && !cuerpo && _azar.nextDouble() < chanceRecto) {
      // Siempre con conteo: la tercera caída del asalto, si es por un recto, no acaba la pelea ahí mismo.
      derribar(d, conConteo: true);
      return dano;
    }
    if (d.cabeza <= 0 || d.cuerpo <= 0) {
      derribar(d);
    } else if (d.accion == Accion.muro && r == Resultado.limpio) {
      // No terminó de treparse: se viene abajo, parado.
      d
        ..accion = Accion.libre
        ..tAccion = 0;
    } else if (d.trepado && r == Resultado.limpio) {
      caerDeMalla(d, danoTumbado);
    } else if (CombateFabrica._enCamino(d) && r == Resultado.limpio) {
      caerDeCadena(d, d.accion == Accion.escala ? danoEscalera : danoCadena);
    } else if (d.accion == Accion.ahoga && r == Resultado.limpio) {
      _sueltaAhogo(d);
    } else if (d.mareo > 30 && d.accion != Accion.aturdido && d.accion != Accion.ahogado) {
      d
        ..accion = Accion.aturdido
        ..tAccion = 0
        ..golpe = null
        ..enCola = null
        ..mareo = 0;
    }
    return dano;
  }

  void _herir(Boxeador d, int cual) {
    // La que ya se cerró se puede volver a abrir.
    if (d.heridas & ~d.cerradas & cual != 0 || _azar.nextDouble() >= chanceHerida) return;
    d
      ..heridas |= cual
      ..cerradas &= ~cual;
    sucesos.add(Suceso('herida', aMi: identical(d, yo), numero: cual, quien: d));
  }

  /// Nocaut de un solo golpe: cae y no se levanta.
  void noquear(Boxeador d) {
    derribar(d);
    d
      ..accion = Accion.ko
      ..cabeza = 0
      ..conteo = 10;
  }

  void derribar(Boxeador d, {bool conConteo = false}) {
    if (d.lleva?.arma != Arma.cadenas) _soltar(d);
    d._pide = -1;
    d
      ..resucita = false
      ..accion = Accion.caido
      ..tAccion = 0
      ..golpe = null
      ..enCola = null
      ..caidas += 1
      ..caidasAsalto += 1
      ..conteo = 0
      ..levanta = 0
      ..agarro = false
      ..empuja = false
      ..sePara = _azar.nextDouble() < chancePararse[(d.caidas - 1).clamp(0, chancePararse.length - 1)]
      ..vx = 0
      ..vz = 0;
    if (d.cuerpo <= 0) d.cuerpo = 15;
    sucesos.add(Suceso('cae', aMi: identical(d, yo), quien: d));
    if (d.caidasAsalto >= 3 && !conConteo) d.accion = Accion.ko;
  }

  /// [de]: quien pegó (sin decirlo, a quien mira [d]).
  void _mostrar(Boxeador d, Golpe g, bool cuerpo, Resultado r, double dano, {Boxeador? de}) {
    var f = (dano / escalaDano / 12).clamp(.25, 1.4);
    // Una patada se siente más dura de lo que quita.
    if (g.patada) f = max(f, (f * 1.5).clamp(.6, 1.05));
    // Y un objeto, mucho más: es un golpe fuerte aunque quite poco.
    final a = de ?? _otro(d), arma = armaDe(a, g);
    if (g.conArma || g == Golpe.lanza) f = g.armaFuerte || g == Golpe.lanza ? 1.04 : .92;
    if (arma == Arma.cadenas) f = max(f, .72);
    if (r == Resultado.limpio || r == Resultado.bloqueado) {
      d
        ..tSacudida = 0
        ..fuerzaSacudida = r == Resultado.limpio ? f : f * .5
        ..golpeSacudida = g
        ..sacudidaObjeto = arma != null || g == Golpe.lanza
        ..sacudidaCuerpo = cuerpo;
      if (r == Resultado.limpio) d._marcar(g, cuerpo, dano);
      // El golpe que cierra un combo deja al otro servido para ahogarlo.
      if (fabrica && r == Resultado.limpio && a.golpe == g && a.combo != null && abajo(d)) {
        a
          ..ventaja = _ventajaAhogo
          .._cierra = a.serie;
      }
    }
    // Si es el golpe que cierra un combo, el impacto lo dice (para dibujarlo con su poder).
    sucesos.add(Suceso('impacto', arma: arma, aMi: identical(d, yo), golpe: g, resultado: r, cuerpo: cuerpo, fuerza: f, combo: a.golpe == g ? a.combo : null, quien: d, de: a));
  }

  void _finales() {
    if (fase == Fase.fin) return;
    if (trio) return _finalesTrio();
    final a = yo.accion == Accion.ko && !porCaer(yo), b = rival.accion == Accion.ko && !porCaer(rival);
    if (!a && !b) return;
    final cual = a ? yo : rival;
    terminar(a && b ? Final.empate : (a ? Final.pierde : Final.gana), cual.muerte ?? (cual.cayendo ? 'Cayó al vacío' : cual.conteo >= 10 ? 'Nocaut' : 'Nocaut técnico'));
  }

  /// En la de tres, el noqueado (o el que se fue) queda fuera y se queda mirando; gana el último en pie.
  void _finalesTrio() {
    for (final b in todos) {
      if (!b.fuera && (b.accion == Accion.ko && !porCaer(b) || b.desconectado)) eliminar(b);
    }
    final quedan = todos.where((b) => !b.fuera).toList();
    if (quedan.length > 1) return;
    for (final b in quedan) {
      b.lugar = 1;
    }
    // Si los dos últimos quedaron noqueados casi a la vez no queda nadie en pie: gana el que aguantó más,
    // que es el que tiene el primer lugar (y así lo ven también los otros teléfonos).
    terminar(yo.lugar == 1 ? Final.gana : Final.pierde, todos.where((b) => b.lugar == 2).firstOrNull?.muerte ?? (todos.any((b) => b.cayendo && b.lugar == 2) ? 'Cayó al vacío' : 'Nocaut'));
  }

  /// Sale de la pelea de tres: queda en el lugar de los que todavía siguen, más uno.
  void eliminar(Boxeador b) {
    if (b.fuera) return;
    b
      ..lugar = todos.where((k) => !k.fuera).length
      ..fuera = true
      ..golpe = null
      ..enCola = null
      .._enEspera.clear();
    if (b.enPie) {
      // Se fue: cae como si lo hubieran noqueado, para que no estorbe.
      b
        ..accion = Accion.ko
        ..conteo = 10;
    }
    if (b.lleva?.arma != Arma.cadenas) _soltar(b);
    sucesos.add(Suceso('fuera', aMi: identical(b, yo), numero: b.lugar, quien: b));
  }

  // --- Lo que llega de la red -----------------------------------------------------------------

  /// El golpe de antes de [b] ya cayó y, sin ráfagas, también pasó la pausa entre los dos: la de
  /// [lanzar], con un cuadro de gracia para no irse atrasando.
  bool _puedeSalir(Boxeador b, Golpe g) {
    final ya = b.golpe;
    if (ya == null) return true;
    return b.resuelto && (rafagas || b.tGolpe > ya.impacto + _pausa(ya, g) - .02);
  }

  /// El golpe empieza a verse cuando llega el aviso: los dos tienen el mismo tiempo para taparse,
  /// sin importar la hora de cada teléfono ni quién entró primero. [de]: quien lo tira (sin decirlo, el
  /// rival); [a]: a quién (sin decirlo, a este jugador).
  void golpeDelRival(int serie, Golpe g, bool cuerpo, double potencia, {Boxeador? de, Boxeador? a, Arma? arma}) {
    final b = de ?? rival, blanco = a ?? yo;
    if (g.patada && !patadas) return;
    if (fase != Fase.pelea || !b.enPie || b.fuera) return;
    // Si los avisos llegan pegados (la red se trancó), ninguno se pierde ni cae sin verse venir:
    // esperan su turno.
    if (b._enEspera.length < 6 && (b._enEspera.isNotEmpty || !_puedeSalir(b, g))) {
      b._enEspera.add((serie, g, cuerpo, potencia, blanco, arma));
      return;
    }
    _saleDelRival(serie, g, cuerpo, potencia, b, blanco, arma);
  }

  void _saleDelRival(int serie, Golpe g, bool cuerpo, double potencia, Boxeador b, Boxeador a, [Arma? arma]) {
    if (fase != Fase.pelea || !b.enPie || !a.enPie || (g.volado && !g.letal && b.volados <= 0)) return;
    if (g.letal) {
      if (b._letalVisto || b.habilidad != Habilidad.letal) return;
      b._letalVisto = true;
    } else if (g.volado) {
      b.volados--;
    }
    b
      ..armaRed = arma
      ..encadenar(g, cuerpo)
      ..golpe = g
      ..tGolpe = 0
      ..alCuerpo = cuerpo
      ..resuelto = false
      ..potencia = potencia.clamp(.1, 4)
      ..serie = serie
      ..objetivo = a
      ..accion = b.accion == Accion.bloqueo || b.accion == Accion.esquiva ? Accion.libre : b.accion
      ..sinGolpear = 0
      ..lanzados += 1;
    final aMi = identical(a, yo);
    sucesos.add(Suceso('lanza', aMi: aMi, golpe: g, quien: a, de: b));
    if (b.combo != null) sucesos.add(Suceso('combo', aMi: aMi, golpe: g, combo: b.combo, quien: a, de: b));
  }

  /// La respuesta de [de] (sin decirlo, el rival) a un golpe de este jugador.
  void respuestaDelRival(int serie, Golpe g, bool cuerpo, Resultado r, double dano, {Boxeador? de}) {
    final d = de ?? rival;
    _resolver(d, serie, r, dano);
    final visto = _mostrados.remove(serie);
    if (r == Resultado.limpio) yo.conectados++;
    if (r == Resultado.limpio || r == Resultado.bloqueado) _gastar(yo, g);
    if (r == Resultado.esquivado) d.contra = .8;
    // Si aquí ya se vio igual, no se repite.
    if (r == Resultado.falla || visto == r) return;
    _mostrar(d, g, cuerpo, r, dano, de: yo);
  }

  /// En la de tres: [d] dice cómo le cayó un golpe de [a], los dos de otros teléfonos. Aquí solo se ve.
  void golpeEntreOtros(Boxeador a, Boxeador d, Golpe g, bool cuerpo, Resultado r, double dano) {
    if (r == Resultado.esquivado) d.contra = .8;
    if (r == Resultado.limpio) a.conectados++;
    if (r != Resultado.falla) _mostrar(d, g, cuerpo, r, dano, de: a);
  }

  /// En la de tres, volvió a dar señales uno que se daba por perdido: solo se le había trancado la red, y en su
  /// teléfono nunca dejó de pelear. Regresa a la pelea.
  void regresar(Boxeador b) {
    if (!trio || fase == Fase.fin || !b.desconectado) return;
    b
      ..desconectado = false
      ..fuera = false
      ..lugar = 0
      ..conteo = 0
      ..accion = Accion.libre
      ..tAccion = 0;
    for (final k in todos) {
      if (k.fuera) k.lugar = 3;
    }
    pasarReloj();
  }

  int alAzar(int n) => _azar.nextInt(n);
  double azar() => _azar.nextDouble();
}

/// La máquina, para practicar: se acerca a su distancia, tira combinaciones y se defiende.
class Maquina {
  Maquina(this.c, {this.nivel = .55, Boxeador? quien}) : _b = quien ?? c.rival {
    _b._esMaquina = true;
  }
  final Combate c;

  /// A quién maneja: al rival, o al de este lado (para medir peleas de máquina contra máquina).
  final Boxeador _b;

  /// 0: muy fácil; 1: difícil.
  final double nivel;
  double _piensa = 1, _lado = 0, _cambiaLado = 0, _cubre = 0;
  int _vistos = 0;

  /// Sin aire, se aleja hasta recuperarlo.
  bool _descansa = false;

  /// Tapa el cuerpo en vez de la cabeza.
  bool _abajo = false;
  final _combo = <(Golpe, bool)>[];

  /// La granada que ya vio encendida, y cuánto tarda en darse cuenta de que tiene que correr.
  Objeto? _mecha;
  double _seEntera = 0;

  /// Cerca de una granada encendida, sale corriendo: a veces a tiempo y a veces no.
  bool _porGranada(Boxeador b) {
    final o = c.amenaza(b, .35);
    if (o == null) return false;
    if (!identical(o, _mecha)) {
      _mecha = o;
      _seEntera = .34 + .90 * c.azar() + .20 * (1 - nivel);
    }
    if (o.t < _seEntera || b.golpe != null) return false;
    _combo.clear();
    _quiere = null;
    // Si tiene la malla al lado, también se salva subiéndose.
    if (c.puedeTrepar(b) && c.trepar(b)) return true;
    final (adelante, lado) = c.salidaDe(b, o);
    b.quiereCorrer = c.correr;
    c
      ..bloquear(b, false)
      ..mover(b, adelante, lado);
    return true;
  }

  /// Cuánto más piensa quedarse guindada en la malla.
  double _guinda = 0;

  /// Cuánto más camina hacia la malla para treparse.
  double _vaALaMalla = 0;

  /// Trepa cuando está golpeada y tiene la malla al lado; arriba se mueve, y baja antes de quedarse sin aire o
  /// le salta encima al otro.
  bool _porMalla(double dt, Boxeador b, Boxeador yo, double distancia) {
    if (!c.jaula) return false;
    if (b.trepado) {
      _combo.clear();
      _quiere = null;
      _guinda -= dt;
      if (_guinda <= 0 || b.energia < 24) {
        // Con aire y el otro a tiro, le cae encima; si no, se suelta.
        if (b.energia > 30 && distancia < 2.4 && yo.enPie && c.azar() < .35 + .4 * nivel && c.lanzar(b, Golpe.salto)) return true;
        c.soltarse(b);
        return true;
      }
      // Si el otro viene a buscarla abajo, se corre hacia el lado contrario.
      final a = c.paredDe(b.x, b.z), hacia = (yo.x - b.x) * cos(a) - (yo.z - b.z) * sin(a);
      c.mover(b, 1, distancia < 1.5 ? (hacia > 0 ? -.8 : .8) : _lado * .5);
      return true;
    }
    _vaALaMalla -= dt;
    if (b.lleva != null || b.energia < 50 || yo.trepado || !b.puedeActuar || b.golpe != null) return false;
    final mal = min(b.cabeza, b.cuerpo) < 50;
    if (c.puedeTrepar(b) && (_vaALaMalla > 0 || (_combo.isEmpty && distancia < 2.2 && c.azar() < dt * (mal ? 2.5 : .7)))) {
      _vaALaMalla = 0;
      _combo.clear();
      _guinda = 2.0 + 3.5 * c.azar();
      return c.trepar(b);
    }
    if (_vaALaMalla <= 0) {
      if (_combo.isNotEmpty || c.azar() >= dt * (mal ? .16 : .03)) return false;
      _vaALaMalla = 2.2;
    }
    // Hacia el lado más cercano, corriendo; si ahí hay una caja, se corre a lo largo de la malla.
    final a = c.paredDe(b.x, b.z), llego = b.x * sin(a) + b.z * cos(a) > ladoJaula - .2, d = (llego ? a + pi / 2 : a) - b.giro;
    b.quiereCorrer = true;
    c
      ..bloquear(b, false)
      ..mover(b, cos(d), sin(d));
    return true;
  }

  /// En el clinch: si se va a defender, cuánto tarda en reaccionar y hacia qué lado gira.
  bool _agarrada = false, _seDefiende = true;
  double _reacciona = 0, _vuelta = 1;

  /// En lo alto: empuja o se defiende en el clinch, y agarra al que tenga la espalda contra el borde.
  bool _enLoAlto(double dt, Boxeador b, Boxeador yo, double distancia) {
    if (!c.enLoAlto(b)) return false;
    double lejos(Boxeador k) => c.lejosDelCentro(k);
    if (c.enClinchCon(b) case final o?) {
      if (!_agarrada) {
        _agarrada = true;
        _seDefiende = b.agarra || c.azar() < .65 + .33 * nivel;
        _reacciona = b.agarra ? 0 : .20 + .60 * c.azar();
        _vuelta = c.azar() < .5 ? -1 : 1;
        _combo.clear();
        _quiere = null;
      }
      _reacciona -= dt;
      b.quiereClinch = _seDefiende && _reacciona <= 0 && b.energia > 6;
      // De espaldas al borde trata de darle la vuelta.
      c.mover(b, 0, _reacciona <= 0 && lejos(b) > lejos(o) + .05 ? _vuelta * (.4 + .6 * nivel) : 0);
      return true;
    }
    _agarrada = b.quiereClinch = false;
    if (b.accion == Accion.clinch) return true;
    // Al que está al borde, casi siempre; si no, de vez en cuando.
    final orilla = lejos(yo) > (c.fabrica ? .75 : 1.7) && lejos(yo) > lejos(b) + .2, r = orilla ? .22 : .07;
    if (distancia < 1.25 && b.energia > 32 && yo.enPie && c.azar() < dt * r * (.5 + nivel) && c.clinchar(b)) {
      _combo.clear();
      return true;
    }
    return false;
  }

  /// Camina, y en lo alto se cuida la espalda: mientras más cerca del borde, más tira hacia el centro.
  void _camina(Boxeador b, double adelante, double lado) {
    final l = c.lejosDelCentro(b), tope = c.fabrica ? .85 : 2.0;
    if (c.enLoAlto(b) && l > tope) {
      final (cx, cz) = c.fabrica ? (xPlataforma, zCadenas) : (0.0, 0.0);
      final k = (l - tope) * (c.fabrica ? 2.0 : 1.1), x = (cx - b.x) / l * k, z = (cz - b.z) / l * k, s = sin(b.giro), h = cos(b.giro);
      adelante += s * x + h * z;
      lado += h * x - s * z;
    }
    c.mover(b, adelante, lado);
  }

  /// En La Fábrica: cuánto lleva el otro en otro piso, cuánto espera en cada cadena, y con cuánto tiempo de
  /// sobra sube antes de que se inunde.
  double _solo = 0, _esperaSalto = .5;
  late final _previene = 14 + 34 * c.azar();

  void _va(Boxeador b, double x, double z) {
    final d = atan2(x - b.x, z - b.z) - b.giro;
    c
      ..bloquear(b, false)
      ..mover(b, cos(d), sin(d));
  }

  /// Sube cuando el agua aprieta o el otro ya subió, salta las cadenas casi siempre a tiempo, y ahoga al que
  /// quede mareado. Devuelve si está en eso.
  bool _porFabrica(double dt, Boxeador b, Boxeador yo, double distancia) {
    if (!c.fabrica) return false;
    if (b.accion == Accion.ahogado) {
      if (c.azar() < dt * (3.0 + 2.2 * nivel)) c.empujon(b);
      return true;
    }
    if (b.accion == Accion.ahoga || b.accion == Accion.escala || b.accion == Accion.salta) return true;
    final juntos = (yo.alto - b.alto).abs() < .6;
    _solo = juntos ? 0 : _solo + dt;
    void salta() {
      _esperaSalto -= dt;
      if (_esperaSalto > 0 || !c.puedeSaltar(b)) return;
      final bien = c.buenMomento(c.sitioDe(b), c.destinoDe(b));
      // De vez en cuando se apura y se cae.
      if (!bien && c.azar() > dt * .13 * (1.2 - nivel)) return;
      if (c.saltarCadena(b)) _esperaSalto = .30 + .5 * c.azar();
    }

    if (b.accion == Accion.cadena) {
      if (c.faltaInundar < 60) b.rumbo = 1;
      salta();
      return true;
    }
    if (c.puedeAhogar(b) && c.azar() < dt * (.28 + .7 * nivel) && c.ahogar(b)) {
      _combo.clear();
      return true;
    }
    if (c.enRellano(b)) {
      _combo.clear();
      if (c.abajo(yo) && c.faltaInundar > 70) return c.bajar(b) || true;
      if (c.arriba(yo) || !juntos || c.faltaInundar < 70) {
        salta();
        return true;
      }
      return false;
    }
    if (c.arriba(b)) {
      if (juntos) return false;
      _combo.clear();
      if (c.faltaInundar > 80 && c.abajo(yo) && _solo > 6) {
        _va(b, xPlataforma - 1.2, zCadenas);
        salta();
        return true;
      }
      // Lo espera en el medio, y le lanza lo que tenga.
      if (b.lleva != null && b.lleva!.arma != Arma.cadenas && c.azar() < dt * .8) c.lanzarObjeto(b);
      final x = xPlataforma + .3 - b.x, z = zCadenas - b.z;
      x * x + z * z > .1 ? _va(b, xPlataforma + .3, zCadenas) : c.mover(b, 0, 0);
      return true;
    }
    if (b.alto > .05 || b.conCaja || !(c.faltaInundar < _previene || _solo > 2.5)) return false;
    _combo.clear();
    b.quiereCorrer = b.energia > (b.corriendo ? 15 : 35);
    if (!c.subir(b)) _va(b, pieEscalera.$1, pieEscalera.$2);
    return true;
  }

  /// El otro está en la malla, donde no le llega: lo espera debajo, y le lanza lo que tenga a mano.
  bool _acecha(double dt, Boxeador b, Boxeador yo, double distancia) {
    if (c.casa || yo.alto < altoPunos) return false;
    _combo.clear();
    _antoja = min(_antoja, .5);
    if (b.lleva?.arma case final arma? when arma != Arma.cadenas && c.azar() < dt * (c.fabrica ? .4 : 1.3)) c.lanzarObjeto(b);
    c.mover(b, ((1.45 - distancia) * -3).clamp(-1.0, 1.0), _lado * .6);
    return true;
  }

  static const _combos = [
    [(Golpe.jab, false)],
    [(Golpe.jab, false), (Golpe.jab, false)],
    [(Golpe.jab, false), (Golpe.recto, false)],
    [(Golpe.jab, false), (Golpe.recto, false), (Golpe.ganchoIzq, false)],
    [(Golpe.jab, true), (Golpe.recto, false)],
    [(Golpe.ganchoIzq, true), (Golpe.ganchoDer, false)],
    [(Golpe.ganchoIzq, false), (Golpe.upper, false)],
    [(Golpe.recto, true)],
    [(Golpe.ganchoIzq, false), (Golpe.ganchoDer, false), (Golpe.upper, false)],
    [(Golpe.jab, false), (Golpe.recto, false), (Golpe.overhead, false)],
    [(Golpe.overhead, false)],
    [(Golpe.ganchoIzq, true), (Golpe.ganchoIzq, true), (Golpe.recto, true)],
    [(Golpe.jab, false), (Golpe.ganchoDer, true)],
  ];

  /// Lo que quiere ir a buscar, cuánto más lo intenta y cuánto falta para que se le ocurra otra vez.
  Objeto? _quiere;
  double _insiste = 0, _antoja = 3;

  /// Va por una caja o un arma, si el otro no está encima. Devuelve si está en eso.
  bool _porObjetos(double dt, Boxeador b, Boxeador yo) {
    final m = c.objetos;
    if (m == null) return false;
    if (b.accion == Accion.recoge) return true;
    final distancia = c.distanciaDe(b);
    if (b.conCaja) {
      // La lanza cuando ve al otro descuidado; muy de cerca, enseguida.
      _quiere = null;
      if (c.azar() < dt * (distancia < 1.3 ? 4 : (distancia < 2.6 && yo.accion != Accion.bloqueo ? 1.8 : .4))) c.lanzarObjeto(b);
      c.mover(b, distancia > 2 ? .8 : 0, _lado * .5);
      return true;
    }
    if (b.lleva?.arma == Arma.granada) {
      // Se separa un poco y la lanza: de cerca, la explosión lo agarra también a él.
      _quiere = null;
      if (distancia > 1.5 ? c.azar() < dt * 2.2 : c.azar() < dt * .25) c.lanzarObjeto(b);
      c.mover(b, ((2.1 - distancia) * -3).clamp(-1.0, 1.0), _lado * .6);
      return true;
    }
    if (b.lleva != null) return false;
    _antoja -= dt;
    if (_quiere == null && _antoja <= 0) {
      _antoja = 5 + 6 * c.azar();
      final libres = m.enPiso.where((o) => !m.tapada(o) && c.mismoPiso(b, o) && (!c.casa || (_hasta(b, o) < 25 && c.caminoA(b, o))) && (!b.manco || o.caja || o.arma == Arma.botiquin)).toList()..sort((p, q) => _hasta(b, p).compareTo(_hasta(b, q)));
      if (libres.isNotEmpty && c.azar() < .35 + .35 * nivel) {
        _quiere = libres.first;
        _insiste = 3.5;
      }
    }
    final o = _quiere;
    if (o == null) return false;
    _insiste -= dt;
    if (o.sitio != Sitio.piso || !c.mismoPiso(b, o) || _insiste <= 0 || (distancia < .95 && _insiste < 2.6) || b.golpe != null) {
      _quiere = null;
      return false;
    }
    if (c.agarrar(b)) {
      _quiere = null;
      return true;
    }
    final dx = o.x - b.x, dz = o.z - b.z, s = sin(b.giro), k = cos(b.giro), l = max(.01, sqrt(dx * dx + dz * dz));
    c.mover(b, (s * dx + k * dz) / l, (k * dx - s * dz) / l);
    return true;
  }

  static double _hasta(Boxeador b, Objeto o) => pow(o.x - b.x, 2).toDouble() + pow(o.z - b.z, 2);

  /// Los que más empujan.
  static const _sacan = [
    [(Golpe.frontal, true)],
    [(Golpe.jab, false), (Golpe.frontal, false)],
    [(Golpe.salto, false)],
  ];

  /// En la calle: patadas en vez de uppercut y overhead.
  static const _combosCalle = [
    [(Golpe.jab, false)],
    [(Golpe.jab, false), (Golpe.jab, false)],
    [(Golpe.jab, false), (Golpe.recto, false)],
    [(Golpe.jab, false), (Golpe.recto, false), (Golpe.ganchoIzq, false)],
    [(Golpe.jab, true), (Golpe.recto, false)],
    [(Golpe.ganchoIzq, true), (Golpe.ganchoDer, false)],
    [(Golpe.recto, true)],
    [(Golpe.frontal, true)],
    [(Golpe.frontal, false), (Golpe.recto, false)],
    [(Golpe.jab, false), (Golpe.recto, false), (Golpe.circular, false)],
    [(Golpe.circular, false)],
    [(Golpe.circular, true)],
    [(Golpe.salto, false)],
    [(Golpe.circular, false), (Golpe.recto, false), (Golpe.ganchoIzq, false)],
    [(Golpe.frontal, false), (Golpe.circular, false), (Golpe.salto, false)],
    [(Golpe.jab, true), (Golpe.frontal, true), (Golpe.circular, true)],
    [(Golpe.ganchoIzq, true), (Golpe.ganchoIzq, true), (Golpe.recto, true)],
    [(Golpe.jab, false), (Golpe.ganchoDer, true)],
  ];

  /// Lo que todavía puede tirar, según lo que tenga lastimado.
  List<List<(Golpe, bool)>> _puede(Boxeador b, List<List<(Golpe, bool)>> l) => b.lesion == Lesion.ninguna ? l : [for (final k in l) if (k.every((g) => g.$1.patada == b.manco)) k];

  /// En La Casa: cómo busca a los demás.
  late final _busca = _Buscadora(c, _b);

  void paso(double dt) {
    final b = _b, yo = c.blancoDe(b), distancia = c.distanciaDe(b);
    if (_combo.any((g) => g.$1.patada ? b.cojo : b.manco)) _combo.clear();
    if (b.fuera) return;
    // Corre para alcanzar al que se le fue lejos, y deja de correr al llegar.
    b.quiereCorrer = c.correr && distancia > b.p.alcance + (b.corriendo ? .35 : 1.0) && b.energia > (b.corriendo ? 40 : 60);
    if (b.accion == Accion.caido) {
      if (b.conteo >= 1 && c.azar() < dt * .8) c.usarHabilidad(b);
      if (c.azar() < dt * 5) c.empujon(b);
      return;
    }
    if (!c.peleando) {
      c
        ..bloquear(b, false)
        ..mover(b, 0, 0);
      _combo.clear();
      return;
    }
    final usa = switch (b.habilidad) {
      Habilidad.recuperacion || Habilidad.resurreccion => true,
      Habilidad.letal => distancia < b.p.alcance && yo.accion != Accion.bloqueo && yo.accion != Accion.esquiva && b.golpe == null && c.asalto > 1,
      Habilidad.energizer => b.fondo < 70 && b.energia < 30,
      null => false,
    };
    if (usa && c.azar() < dt * 1.5) c.usarHabilidad(b);
    _piensa -= dt;
    _cubre -= dt;
    _cambiaLado -= dt;
    if (_cambiaLado <= 0) {
      _cambiaLado = .8 + c.azar() * 1.6;
      _lado = (c.alAzar(3) - 1) * .7;
    }
    // Reacciona una vez a cada golpe que le lanzan.
    // Del que le tira a él: lo que le pega al otro no le importa.
    final viene = c.todos.where((k) => !identical(k, b) && k.golpe != null && !k.resuelto && identical(k.objetivo ?? c.blancoDe(k), b) && k.tGolpe > .07).firstOrNull;
    if (viene != null && viene.serie + viene.puesto * 100000 != _vistos) {
      _vistos = viene.serie + viene.puesto * 100000;
      final r = c.azar(), g = viene.golpe!;
      if (Combate._entre(b, viene) < viene.p.alcance * (g.patada ? g.alcance : 1) + .15 && b.golpe == null) {
        if (r < .30 * nivel + .06 && !c.correr) {
          c.esquivar(b, g.deLado ? (c.azar() < .5 ? Esquiva.abajo : Esquiva.atras) : Esquiva.values[c.alAzar(4)]);
        } else if (r < .85 * nivel + .06) {
          _cubre = .45 + c.azar() * .4;
          // Casi siempre adivina por dónde viene; mejor mientras más difícil.
          _abajo = c.azar() < .50 + .45 * nivel ? viene.alCuerpo : !viene.alCuerpo;
        }
      }
    }
    c.bloquear(b, _cubre > 0, abajo: _abajo);
    if (c.casa && b.accion != Accion.aturdido) {
      if (_porGranada(b)) return;
      // Con una caja a la vista y nadie enfrente, la abre primero.
      if (!b._encara && _combo.isEmpty && b.lleva == null && _porObjetos(dt, b, yo)) return;
      if (_busca.paso(dt, yo)) return _combo.clear();
    }
    if (b.accion != Accion.aturdido && _porFabrica(dt, b, yo, distancia)) return;
    if (_enLoAlto(dt, b, yo, distancia)) return;
    if (_porMalla(dt, b, yo, distancia)) return;
    if (b.accion != Accion.aturdido && _porGranada(b)) return;
    if (_combo.isEmpty && b.accion != Accion.aturdido && _porObjetos(dt, b, yo)) return;

    if (_acecha(dt, b, yo, distancia)) return;

    final alcance = b.p.alcance, d = distancia;
    // Descansa hasta recuperar aire; con el fondo bajo la energía no pasa de ahí, y esperar más sería
    // quedarse caminando sin pelear.
    final huye = b.energia < (_descansa ? min(48.0, b.fondo - 8) : 20) || b.accion == Accion.aturdido;
    _descansa = huye;
    final meta = huye ? alcance + .75 : (_combo.isEmpty ? alcance * .97 : alcance * .80);
    _camina(b, ((meta - d) * -3).clamp(-1.0, 1.0), _lado);

    if (b.sinFuerza) {
      // Agotada: se aleja, y si la acorralan, abraza.
      _combo.clear();
      if (d < alcance * .95 && c.azar() < dt * 1.1) c.abrazar(b);
      return;
    }
    if (_combo.isNotEmpty) {
      final (g, cuerpo) = _combo.first;
      final listo = b.golpe == null || b.tGolpe > b.golpe!.impacto + .18;
      if (listo && d <= alcance * g.alcance + .04) {
        if (c.lanzar(b, g, cuerpo: cuerpo)) _combo.removeAt(0);
      } else if (_piensa < -1.4) {
        _combo.clear();
      }
      return;
    }
    if (_piensa <= 0 && !huye && _cubre <= 0 && d < alcance + .18) {
      final todos = _puede(b, c.patadas ? _combosCalle : _combos), sacan = _puede(b, _sacan);
      // El volado lo guarda: casi siempre para cuando el otro está tocado.
      final volado = b.puedeVolado && b.energia > 45 && c.azar() < (yo.accion == Accion.aturdido ? .75 : .06);
      // Con el otro al borde, una patada que lo saque.
      final fuera = c.enLoAlto(yo) && c.lejosDelCentro(yo) > (c.fabrica ? 1.0 : 2.2) && c.azar() < .4 + .4 * nivel;
      _combo.addAll(volado ? [(b.suVolado, false)] : (fuera && sacan.isNotEmpty ? sacan[c.alAzar(sacan.length)] : todos[c.alAzar(todos.length)]));
      _piensa = 1.5 - nivel + c.azar() * 1.1;
    }
  }
}
