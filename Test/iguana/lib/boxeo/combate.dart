/// Las reglas de la pelea, sin dibujo: movimiento, golpes, defensa, caídas, asaltos y la máquina.
///
/// En línea cada teléfono manda en su propio boxeador: quien recibe el golpe decide si le llegó, lo
/// tapó o lo esquivó, y le avisa al otro (ver conexion.dart).
library;

import 'dart:math';

import 'peleadores.dart';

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
  /// recto, pero entra por arriba de la guardia.
  overhead('Overhead', izquierda: false, impacto: .310, total: .76, dano: 14, gasto: 13, alcance: .98);

  const Golpe(this.nombre, {required this.izquierda, required this.impacto, required this.total, required this.dano, required this.gasto, required this.alcance});
  final String nombre;
  final bool izquierda;

  /// Segundos hasta que llega y hasta que la mano vuelve.
  final double impacto, total, dano, gasto, alcance;
  bool get gancho => this == ganchoIzq || this == ganchoDer;
  bool get volado => this == voladoDer || this == voladoIzq;
}

/// Por la red viaja el número: lo nuevo va al final.
enum Accion { libre, bloqueo, esquiva, aturdido, caido, ko, abrazo }

enum Esquiva { izquierda, derecha, abajo, atras }

enum Resultado { falla, esquivado, bloqueado, limpio }

enum Fase { presentacion, pelea, descanso, fin }

enum Final { ninguno, gana, pierde, empate }

/// Medio lado del cuadrilátero por donde se puede caminar (m).
const medioRing = 2.65;
const asaltos = 6, segundosAsalto = 100.0, segundosDescanso = 9.0, segundosPresentacion = 6.6;
const durEsquiva = .52, durAturdido = 1.5, segundoConteo = 1.1;

/// Cuánto rinde la energía en todo lo que la gasta: más alto, más golpes antes de agotarse. Aparte,
/// cada boxeador tiene su aguante.
const rindeEnergia = 2.8;

/// Cuánta energía vuelve por segundo sin pegar (menos si está golpeado al cuerpo o bloqueando).
const recargaEnergia = 25.3;

/// Al quedarse en cero de energía, cuánto tarda en empezar a recuperarla. Mientras tanto no puede
/// pegar: si ataca, se lanza a abrazar al otro.
const segundosAgotado = 2.5;

/// El abrazo: cuánto dura el intento, cuánto aguanta agarrado y cuánto espera para otro.
const durIntento = .75, durAbrazo = 1.7, entreAbrazos = 2.0;
const _distanciaAbrazo = .46;

/// Cuánto quitan los golpes frente a los 100 puntos de vida: más bajo, pelea más larga.
const escalaDano = .22;

/// El volado: cuántos trae cada uno (al empezar un asalto sin ninguno, le dan otro: siempre hay al
/// menos uno por asalto), y con qué frecuencia noquea si llega limpio.
const voladosPorPelea = 5, chanceNocaut = .13;

/// Con el cuerpo castigado se aguanta menos un golpe de poder: con el cuerpo en cero, hasta esto más
/// de chance de que un volado limpio noquee o de que el golpe que cierra un combo lo tumbe.
const chancePorCuerpo = .12;

/// Cuánto quita un golpe al cuerpo frente al mismo golpe a la cabeza.
const _danoCuerpo = 1.35;

/// Con el botón de esquivar sostenido hace sombras: esquiva seguido para todos lados, y si le entra un
/// golpe de poder, la chance de que lo noquee o lo tumbe baja en esta parte.
const alivioSombra = .30;

/// Las heridas (se suman): con qué frecuencia abre un overhead limpio la frente, o un gancho limpio
/// encima del ojo, y cada cuántos segundos de pelea le cuesta cada una un punto de vida.
const heridaFrente = 1, heridaOjo = 2;
const chanceHerida = .03, segundosPorPunto = 15.0;

/// Entre un volado y el siguiente. Al jugador solo se le apaga el botón: los tiempos no se muestran.
const segundosEntreVolados = 5.0;
const _freno = 8.0;

/// Con qué frecuencia se puede levantar de la primera caída de la pelea, de la segunda... De la
/// quinta en adelante, la última. Se sortea al caer.
const chancePararse = [.90, .80, .65, .40, .30];

/// Combinaciones con premio: el último golpe sale más fuerte, si alguno de los de antes hizo
/// contacto (al aire no vale). El gancho vale con cualquier mano.
enum Combo {
  unoDosTres('Uno-dos-tres', [Golpe.jab, Golpe.recto, Golpe.ganchoIzq], 1.35),
  metralleta('Metralleta', [Golpe.jab, Golpe.jab, Golpe.jab, Golpe.recto], 1.45),
  relampago('Relámpago', [Golpe.jab, Golpe.upper, Golpe.ganchoIzq], 1.40),
  trueno('Trueno', [Golpe.jab, Golpe.recto, Golpe.overhead], 1.45),
  tumbarobles('Tumbarobles', [Golpe.ganchoIzq, Golpe.ganchoIzq, Golpe.upper], 1.45),
  rompecostillas('Rompecostillas', [Golpe.ganchoIzq, Golpe.ganchoIzq, Golpe.recto], 1.50, alCuerpo: true);

  const Combo(this.nombre, this.golpes, this.premio, {this.alCuerpo = false});
  final String nombre;
  final List<Golpe> golpes;
  final double premio;

  /// Todos los golpes tienen que ir al cuerpo.
  final bool alCuerpo;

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

/// Lo más cerca que pueden estar los dos.
const distanciaMinima = .64;

/// Algo que se ve o se oye (lo consume la pantalla).
class Suceso {
  const Suceso(this.tipo, {this.aMi = false, this.golpe, this.resultado, this.cuerpo = false, this.fuerza = 0, this.numero = 0, this.combo});

  /// 'lanza', 'impacto', 'campana', 'cae', 'conteo', 'sube', 'fin', 'asalto', 'agotado', 'agarra', 'combo',
  /// 'herida' (en [numero], cuál).
  final String tipo;

  /// Le pasó a este jugador (si no, al rival).
  final bool aMi;
  final Golpe? golpe;
  final Resultado? resultado;
  final bool cuerpo;
  final double fuerza;
  final int numero;
  final Combo? combo;
}

class Boxeador {
  Boxeador(this.p, this.x, this.z);
  final Peleador p;
  double x, z, vx = 0, vz = 0, giro = 0;

  /// Lo que todavía lo arrastra el empujón de un volado (metros por segundo; se frena solo).
  double arrastreX = 0, arrastreZ = 0;
  double cabeza = 100, cuerpo = 100, energia = 100;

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
  int get cortes => (heridas & 1) + (heridas >> 1 & 1);

  /// Lo que le suma el cuerpo castigado a la chance de caer con un golpe de poder.
  double get flaqueza => chancePorCuerpo * (1 - cuerpo.clamp(0, 100) / 100);

  /// La chance de que un golpe de poder limpio lo tumbe: [base] es la del golpe.
  double chanceCaer(double base) => (base + flaqueza) * (sombra ? 1 - alivioSombra : 1);

  /// En el abrazo ya alcanzó al otro, y cuánto falta para poder intentar otro.
  bool agarro = false;
  bool get agarra => accion == Accion.abrazo && agarro;
  double _esperaAbrazo = 0;

  /// Los volados que le quedan, y con qué mano los tira.
  int volados = voladosPorPelea;
  double esperaVolado = 0;
  bool get puedeVolado => volados > 0 && esperaVolado <= 0;
  Golpe get suVolado => p.zurdo ? Golpe.voladoIzq : Golpe.voladoDer;

  /// Los últimos golpes seguidos, si alguno hizo contacto, y el combo que trae el golpe de ahora.
  final cadena = <(Golpe, bool)>[];
  bool cadenaToca = false;
  Combo? combo;

  void encadenar(Golpe g, bool cuerpo) {
    if (sinGolpear > segundosCombo) {
      cadena.clear();
      cadenaToca = false;
    }
    cadena.add((g, cuerpo));
    if (cadena.length > 6) cadena.removeAt(0);
    combo = cadenaToca ? Combo.de(cadena) : null;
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
      suma(3 + lado, g.gancho ? .022 : .007);
      suma(5, g.gancho ? .006 : .017);
    } else if (g == Golpe.upper) {
      suma(2, .020);
      suma(lado, .005);
    } else {
      suma(lado, g.gancho ? .017 : .010);
      suma(2, g.gancho ? .003 : .008);
    }
  }

  bool get enPie => accion != Accion.caido && accion != Accion.ko;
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
    if (esquiva == Esquiva.atras) return true;
    if (cuerpo) return false;
    return switch (esquiva) {
      Esquiva.abajo => g != Golpe.upper,
      _ => !g.gancho,
    };
  }
}

class Combate {
  Combate({required Peleador mio, required Peleador suyo, this.anfitrion = true, this.remoto = false, int? semilla})
    : yo = Boxeador(mio, anfitrion ? -1.0 : 1.0, 0),
      rival = Boxeador(suyo, anfitrion ? 1.0 : -1.0, 0),
      _azar = Random(semilla ?? (remoto ? null : 1)) {
    _mirarse(9);
  }

  final Boxeador yo, rival;

  /// Quien lleva el reloj y da la decisión.
  final bool anfitrion;

  /// El rival es otra persona: sus golpes y su estado llegan por la red.
  final bool remoto;
  final Random _azar;

  Fase fase = Fase.presentacion;
  int asalto = 1;
  double restante = segundosPresentacion;
  Final resultado = Final.ninguno;
  String motivo = '';

  final sucesos = <Suceso>[];

  /// Lo que hay que mandarle al rival: golpes que salen y resultados de los suyos.
  final golpesPorMandar = <({int serie, Golpe golpe, bool cuerpo, double potencia})>[];
  final resultadosPorMandar = <({int serie, Golpe golpe, bool cuerpo, Resultado resultado, double dano})>[];

  /// Los golpes propios que este teléfono ya mostró como buenos, mientras llega la respuesta.
  final _mostrados = <int, Resultado>{};

  double get distancia => sqrt(pow(yo.x - rival.x, 2) + pow(yo.z - rival.z, 2));
  bool get alguienCaido => !yo.enPie || !rival.enPie;
  bool get peleando => fase == Fase.pelea && !alguienCaido;

  // --- Órdenes ------------------------------------------------------------------------------

  /// Lo que se empuja la palanca: [adelante] hacia el rival, [lado] hacia su derecha (-1..1).
  void mover(Boxeador b, double adelante, double lado) {
    if (fase == Fase.fin || fase == Fase.presentacion || !b.enPie || b.accion == Accion.aturdido || b.accion == Accion.abrazo) {
      b.vx = b.vz = 0;
      return;
    }
    final l = sqrt(adelante * adelante + lado * lado);
    if (l > 1) {
      adelante /= l;
      lado /= l;
    }
    var v = b.p.piernas * (b.accion == Accion.bloqueo ? .55 : 1) * (b.golpe != null ? .5 : 1) * (sujeto(b) ? .2 : 1) * (.78 + .22 * b.energia / 100);
    // Hacia atrás casi igual de rápido: se puede huir.
    if (adelante < 0) v *= .96;
    final s = sin(b.giro), c = cos(b.giro);
    b
      ..vx = (s * adelante + c * lado) * v
      ..vz = (c * adelante - s * lado) * v;
  }

  /// [abajo]: tapa el cuerpo en vez de la cabeza (null: como esté; al empezar, la cabeza).
  void bloquear(Boxeador b, bool si, {bool? abajo}) {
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

  Boxeador _otro(Boxeador b) => identical(b, yo) ? rival : yo;

  /// El otro lo tiene abrazado: no puede pegar ni esquivar.
  bool sujeto(Boxeador b) => _otro(b).agarra;

  /// Sin fuerzas para pegar, se lanza a abrazar.
  void abrazar(Boxeador b) {
    if (!peleando || !b.puedeActuar || b.golpe != null || b._esperaAbrazo > 0 || sujeto(b)) return;
    b
      ..accion = Accion.abrazo
      ..tAccion = 0
      ..agarro = false
      ..enCola = null;
  }

  bool lanzar(Boxeador b, Golpe g, {bool cuerpo = false}) {
    if (peleando && b.sombra && b.accion == Accion.esquiva) {
      // Haciendo sombras, el golpe sale apenas termina la esquiva.
      b.enCola = (g, cuerpo);
      return false;
    }
    if (!peleando || !b.puedeActuar || sujeto(b)) return false;
    if (b.sinFuerza) {
      abrazar(b);
      return false;
    }
    if (g.volado && !b.puedeVolado) return false;
    if (g.volado) cuerpo = false; // Siempre a la cabeza.
    final ya = b.golpe;
    if (ya != null) {
      // Combinaciones: después del impacto, la otra mano ya puede salir.
      final libre = b.tGolpe > ya.impacto + (ya.izquierda != g.izquierda ? .07 : .17);
      if (!libre) {
        b.enCola = (g, cuerpo);
        return false;
      }
    }
    if (g.volado) {
      b
        ..volados -= 1
        ..esperaVolado = segundosEntreVolados;
    }
    b.racha = b.sinGolpear < .95 ? b.racha + 1 : 0;
    // Descansado y con aire, el golpe de poder sale con todo.
    final lleno = g != Golpe.jab && b.sinGolpear > 1.1 && b.energia > 65;
    b.encadenar(g, cuerpo);
    final premio = b.combo?.premio ?? 1.0;
    final gasto = g.gasto * 1.1 * (1 + .14 * min(b.racha, 10)) / (b.p.aguante * rindeEnergia);
    b
      ..accion = Accion.libre
      ..golpe = g
      ..tGolpe = 0
      ..alCuerpo = cuerpo
      ..resuelto = false
      ..enCola = null
      ..potencia = b.p.fuerza * b.poder * (lleno ? 1.25 : 1) * (b.contra > 0 ? b.p.contragolpe : 1) * premio
      ..contra = 0
      ..serie += 1
      ..sinGolpear = 0
      ..lanzados += 1
      ..energia = max(0, b.energia - gasto)
      ..fondo = max(40, b.fondo - gasto * (g.volado ? .33 : .13));
    if (b.energia < 1) b._recargado = true;
    final mio = identical(b, yo);
    sucesos.add(Suceso('lanza', aMi: !mio, golpe: g));
    if (b.combo != null) sucesos.add(Suceso('combo', aMi: !mio, golpe: g, combo: b.combo));
    if (mio && remoto) golpesPorMandar.add((serie: b.serie, golpe: g, cuerpo: cuerpo, potencia: b.potencia));
    return true;
  }

  void esquivar(Boxeador b, Esquiva e) {
    if (!peleando || !b.puedeActuar || b.energia < 5 || sujeto(b)) return;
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
    if (b.accion != Accion.caido) return;
    b.levanta = min(b.sePara ? 1 : .88, b.levanta + 1 / (7 + 4 * min(b.caidas, 5)));
  }

  // --- El tiempo ----------------------------------------------------------------------------

  void paso(double dt) {
    _reloj(dt);
    _cuerpo(yo, dt);
    _cuerpo(rival, dt);
    _despega = max(0, _despega - dt);
    for (final b in [yo, rival]) {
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
    _mirarse(dt);
    _golpes(yo, rival, dt);
    _golpes(rival, yo, dt);
    _finales();
  }

  void _reloj(double dt) {
    if (fase == Fase.fin || (fase == Fase.pelea && alguienCaido)) return;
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
    sucesos.add(Suceso(f == Fase.pelea ? 'asalto' : 'campana', numero: a));
    for (final b in [yo, rival]) {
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
          ..cabeza = min(100, b.cabeza + 22)
          ..cuerpo = min(100, b.cuerpo + 22)
          ..fondo = min(100, b.fondo + 16)
          ..energia = min(100, b.fondo + 16)
          ..racha = 0
          ..agotado = 0
          ..caidasAsalto = 0
          ..mareo = 0;
        if (b.enPie) b.accion = Accion.libre;
      }
    }
    if (f == Fase.descanso) {
      // Cada uno a su esquina.
      final l = anfitrion ? -1.0 : 1.0;
      for (final b in [yo, rival]) {
        b.arrastreX = b.arrastreZ = 0;
      }
      yo
        ..x = l * 1.5
        ..z = 0;
      if (!remoto) {
        rival
          ..x = -l * 1.5
          ..z = 0;
      }
    }
  }

  void decidir() {
    double cuenta(Boxeador b) => b.recibido + b.caidas * 15;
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
    if (manda) {
      b
        ..x = (b.x + (b.vx + b.arrastreX) * dt).clamp(-medioRing, medioRing)
        ..z = (b.z + (b.vz + b.arrastreZ) * dt).clamp(-medioRing, medioRing)
        ..arrastreX = b.arrastreX * exp(-_freno * dt)
        ..arrastreZ = b.arrastreZ * exp(-_freno * dt);
      final sube = recargaEnergia * (.5 + .5 * b.cuerpo / 100) * (b.accion == Accion.bloqueo || b.sombra ? .55 : 1) * b.p.aguante;
      if (b.energia > 15) b._recargado = true;
      // Sangrar desgasta, pero por sí solo no tumba a nadie.
      if (peleando && b.cabeza > 1) b.cabeza = max(1, b.cabeza - b.cortes * dt / segundosPorPunto);
      b
        .._esperaAbrazo = max(0, b._esperaAbrazo - dt)
        ..esperaVolado = max(0, b.esperaVolado - dt)
        ..agotado = max(0, b.agotado - dt);
      if (b.energia < 1 && b._recargado && b.enPie && fase == Fase.pelea) {
        b
          .._recargado = false
          ..energia = 0
          ..agotado = segundosAgotado
          ..enCola = null;
        sucesos.add(Suceso('agotado', aMi: mio));
      }
      if (b.agotado <= 0 && b.sinGolpear > .75 && b.enPie && b.energia < b.fondo) b.energia = min(b.fondo, b.energia + sube * dt);
    }
    switch (b.accion) {
      case Accion.esquiva:
        // Haciendo sombras se echa hacia atrás sin moverse del sitio.
        if (b.esquiva == Esquiva.atras && !b.sombra && b.tAccion < .22 && manda) {
          b
            ..x = (b.x - sin(b.giro) * 1.7 * dt).clamp(-medioRing, medioRing)
            ..z = (b.z - cos(b.giro) * 1.7 * dt).clamp(-medioRing, medioRing);
        }
        if (b.tAccion >= durEsquiva && manda) b.accion = Accion.libre;
      case Accion.aturdido:
        if (b.tAccion >= durAturdido && manda) b.accion = Accion.libre;
      case Accion.abrazo:
        if (manda) _abrazo(b, dt);
      case Accion.caido:
        if (manda) _enLona(b);
      case Accion.libre || Accion.bloqueo || Accion.ko:
    }
    if (manda) _sombrear(b);
  }

  void _abrazo(Boxeador b, double dt) {
    final o = _otro(b);
    void suelta(double empuje) => b
      ..accion = Accion.libre
      ..tAccion = 0
      ..agarro = false
      .._esperaAbrazo = entreAbrazos
      ..arrastreX = -sin(b.giro) * empuje * _freno
      ..arrastreZ = -cos(b.giro) * empuje * _freno;
    if (!o.enPie || fase != Fase.pelea) return suelta(0);
    if (distancia > _distanciaAbrazo) {
      final v = min(b.agarro ? 1.0 : b.p.piernas * .80, (distancia - _distanciaAbrazo) / dt);
      b
        ..x = (b.x + sin(b.giro) * v * dt).clamp(-medioRing, medioRing)
        ..z = (b.z + cos(b.giro) * v * dt).clamp(-medioRing, medioRing);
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
      sucesos.add(Suceso('agarra', aMi: identical(o, yo)));
    } else if (b.tAccion >= durIntento) {
      suelta(0);
    }
  }

  void _enLona(Boxeador b) {
    final n = (b.tAccion / segundoConteo).floor();
    if (n > b.conteo) {
      b.conteo = min(10, n);
      sucesos.add(Suceso('conteo', numero: b.conteo, aMi: identical(b, yo)));
    }
    if (b.sePara && b.levanta >= 1 && b.conteo >= 3) {
      b
        ..accion = Accion.libre
        ..tAccion = 0
        // Lo acaban de tumbar: se para tocado, y cada vez más.
        ..cabeza = max(22, (58 - 10.0 * b.caidas) * .8)
        ..cuerpo = max(28, b.cuerpo * .8)
        ..energia = min(70, b.fondo)
        ..agotado = 0
        ..mareo = 0
        ..intocable = 1.2;
      sucesos.add(Suceso('sube', aMi: identical(b, yo)));
    } else if (b.conteo >= 10) {
      b.accion = Accion.ko;
    }
  }

  /// Después de un abrazo se separan poco a poco, no de un salto.
  double _despega = 0;

  void _separar() {
    final dx = rival.x - yo.x, dz = rival.z - yo.z, d = max(.001, sqrt(dx * dx + dz * dz));
    // Con uno en la lona, el otro se aparta.
    final junto = yo.accion == Accion.abrazo || rival.accion == Accion.abrazo;
    if (junto) _despega = .6;
    final minimo = alguienCaido ? 1.5 : (junto ? _distanciaAbrazo : distanciaMinima);
    if (d >= minimo) return;
    final falta = minimo - d, k = alguienCaido ? min(falta, .03) : (_despega > 0 && !junto ? min(falta, .010) : falta);
    void corre(Boxeador b, double s, double parte) => b
      ..x = (b.x + s * dx / d * k * parte).clamp(-medioRing, medioRing)
      ..z = (b.z + s * dz / d * k * parte).clamp(-medioRing, medioRing);
    if (remoto) {
      // Cada teléfono mueve solo al suyo.
      if (yo.enPie) corre(yo, -1, rival.enPie ? .6 : 1);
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
      final meta = atan2(b.x - a.x, b.z - a.z);
      final d = atan2(sin(meta - a.giro), cos(meta - a.giro));
      a.giro += d * min(1, dt * 10);
    }

    mira(yo, rival);
    mira(rival, yo);
  }

  void _golpes(Boxeador a, Boxeador d, double dt) {
    final g = a.golpe;
    if (g == null) return;
    a.tGolpe += dt * a.ritmo;
    if (!a.resuelto && a.tGolpe >= g.impacto) _cae(a, d, g);
    final cola = a.enCola;
    if (cola != null && a.resuelto && a.tGolpe > g.impacto + (g.izquierda != cola.$1.izquierda ? .07 : .17)) {
      a.enCola = null;
      if (lanzar(a, cola.$1, cuerpo: cola.$2)) return;
    }
    if (a.tGolpe >= g.total) a.golpe = null;
  }

  /// Llega el golpe [g] de [a].
  void _cae(Boxeador a, Boxeador d, Golpe g) {
    a.resuelto = true;
    final mio = identical(a, yo);
    final r = a.enPie ? juzgar(a, d, g, a.alCuerpo) : Resultado.falla;
    if (r == Resultado.limpio || r == Resultado.bloqueado) a.cadenaToca = true;
    if (mio && remoto) {
      // El daño lo decide el otro teléfono; aquí se ve enseguida lo que parece que pasó.
      _mostrados[a.serie] = r;
      _mostrados.remove(a.serie - 12);
      if (r != Resultado.falla) _mostrar(d, g, a.alCuerpo, r, g.dano * a.potencia * escalaDano);
    } else {
      final dano = _aplicar(a, d, g, a.alCuerpo, r, a.potencia);
      if (r != Resultado.falla) _mostrar(d, g, a.alCuerpo, r, dano);
      if (remoto) resultadosPorMandar.add((serie: a.serie, golpe: g, cuerpo: a.alCuerpo, resultado: r, dano: dano));
    }
  }

  /// Qué pasa si [a] le llega ahora a [d].
  Resultado juzgar(Boxeador a, Boxeador d, Golpe g, bool cuerpo) {
    if (!d.enPie || fase != Fase.pelea || d.agarra) return Resultado.falla;
    if (distancia > a.p.alcance * g.alcance + .06) return Resultado.falla;
    if (d.evita(g, cuerpo) || d.intocable > 0) return Resultado.esquivado;
    if (d.accion == Accion.bloqueo && d.energia > 3 && cuerpo == d.guardiaBaja) return Resultado.bloqueado;
    return Resultado.limpio;
  }

  /// Le aplica a [d] el golpe y devuelve el daño.
  double _aplicar(Boxeador a, Boxeador d, Golpe g, bool cuerpo, Resultado r, double potencia) {
    if (r == Resultado.falla) return 0;
    if (r == Resultado.esquivado) {
      d.contra = .8;
      return 0;
    }
    var dano = g.dano * potencia * escalaDano / d.p.defensa;
    if (r == Resultado.bloqueado) {
      // El uppercut se cuela entre los guantes, y el overhead les cae por encima.
      dano *= cuerpo ? .14 : (g == Golpe.upper ? .40 : (g == Golpe.overhead ? .30 : .14));
      d.energia = max(0, d.energia - g.gasto * .9 / rindeEnergia);
    } else {
      a.conectados++;
      if (d.accion == Accion.aturdido) dano *= 1.25;
    }
    if (cuerpo) {
      dano *= _danoCuerpo;
      d
        ..cuerpo = max(0, d.cuerpo - dano)
        ..energia = max(0, d.energia - dano * 2 / rindeEnergia)
        ..fondo = max(40, d.fondo - dano * .5);
    } else {
      d
        ..cabeza = max(0, d.cabeza - dano)
        ..mareo += dano / escalaDano;
    }
    d.recibido += dano;
    if (r == Resultado.limpio && !cuerpo) {
      if (g == Golpe.overhead) _herir(d, heridaFrente);
      if (g.gancho) _herir(d, heridaOjo);
    }
    if (g.volado && r == Resultado.limpio) {
      // Lo echa para atrás; y a veces lo duerme ahí mismo.
      d
        ..arrastreX = sin(a.giro) * .28 * _freno
        ..arrastreZ = cos(a.giro) * .28 * _freno;
      if (_azar.nextDouble() < d.chanceCaer(chanceNocaut)) {
        noquear(d);
        return dano;
      }
    } else if (a.combo != null && r == Resultado.limpio && _azar.nextDouble() < d.chanceCaer(0)) {
      derribar(d);
      return dano;
    }
    if (d.cabeza <= 0 || d.cuerpo <= 0) {
      derribar(d);
    } else if (d.mareo > 30 && d.accion != Accion.aturdido) {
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
    if (d.heridas & cual != 0 || _azar.nextDouble() >= chanceHerida) return;
    d.heridas |= cual;
    sucesos.add(Suceso('herida', aMi: identical(d, yo), numero: cual));
  }

  /// Nocaut de un solo golpe: cae y no se levanta.
  void noquear(Boxeador d) {
    derribar(d);
    d
      ..accion = Accion.ko
      ..cabeza = 0
      ..conteo = 10;
  }

  void derribar(Boxeador d) {
    d
      ..accion = Accion.caido
      ..tAccion = 0
      ..golpe = null
      ..enCola = null
      ..caidas += 1
      ..caidasAsalto += 1
      ..conteo = 0
      ..levanta = 0
      ..sePara = _azar.nextDouble() < chancePararse[(d.caidas - 1).clamp(0, chancePararse.length - 1)]
      ..vx = 0
      ..vz = 0;
    if (d.cuerpo <= 0) d.cuerpo = 15;
    sucesos.add(Suceso('cae', aMi: identical(d, yo)));
    if (d.caidasAsalto >= 3) d.accion = Accion.ko;
  }

  void _mostrar(Boxeador d, Golpe g, bool cuerpo, Resultado r, double dano) {
    final f = (dano / escalaDano / 12).clamp(.25, 1.4);
    if (r == Resultado.limpio || r == Resultado.bloqueado) {
      d
        ..tSacudida = 0
        ..fuerzaSacudida = r == Resultado.limpio ? f : f * .5
        ..golpeSacudida = g
        ..sacudidaCuerpo = cuerpo;
      if (r == Resultado.limpio) d._marcar(g, cuerpo, dano);
    }
    // Si es el golpe que cierra un combo, el impacto lo dice (para dibujarlo con su poder).
    final a = _otro(d);
    sucesos.add(Suceso('impacto', aMi: identical(d, yo), golpe: g, resultado: r, cuerpo: cuerpo, fuerza: f, combo: a.golpe == g ? a.combo : null));
  }

  void _finales() {
    if (fase == Fase.fin) return;
    final a = yo.accion == Accion.ko, b = rival.accion == Accion.ko;
    if (!a && !b) return;
    final cual = a ? yo : rival;
    terminar(a && b ? Final.empate : (a ? Final.pierde : Final.gana), cual.conteo >= 10 ? 'Nocaut' : 'Nocaut técnico');
  }

  // --- Lo que llega de la red -----------------------------------------------------------------

  /// El golpe empieza a verse cuando llega el aviso: los dos tienen el mismo tiempo para taparse,
  /// sin importar la hora de cada teléfono ni quién entró primero.
  void golpeDelRival(int serie, Golpe g, bool cuerpo, double potencia) {
    if (fase != Fase.pelea || !rival.enPie || (g.volado && rival.volados <= 0)) return;
    // Si los avisos llegan pegados, el golpe de antes no se pierde: cae ahora.
    if (rival.golpe != null && !rival.resuelto) {
      _cae(rival, yo, rival.golpe!);
      if (!rival.enPie || !yo.enPie) return;
    }
    if (g.volado) rival.volados--;
    rival
      ..encadenar(g, cuerpo)
      ..golpe = g
      ..tGolpe = 0
      ..alCuerpo = cuerpo
      ..resuelto = false
      ..potencia = potencia.clamp(.1, 3)
      ..serie = serie
      ..sinGolpear = 0
      ..lanzados += 1;
    sucesos.add(Suceso('lanza', aMi: true, golpe: g));
    if (rival.combo != null) sucesos.add(Suceso('combo', aMi: true, golpe: g, combo: rival.combo));
  }

  void respuestaDelRival(int serie, Golpe g, bool cuerpo, Resultado r, double dano) {
    final visto = _mostrados.remove(serie);
    if (r == Resultado.limpio) yo.conectados++;
    if (r == Resultado.esquivado) rival.contra = .8;
    // Si aquí ya se vio igual, no se repite.
    if (r == Resultado.falla || visto == r) return;
    _mostrar(rival, g, cuerpo, r, dano);
  }

  int alAzar(int n) => _azar.nextInt(n);
  double azar() => _azar.nextDouble();
}

/// La máquina, para practicar: se acerca a su distancia, tira combinaciones y se defiende.
class Maquina {
  Maquina(this.c, {this.nivel = .55});
  final Combate c;

  /// 0: muy fácil; 1: difícil.
  final double nivel;
  double _piensa = 1, _lado = 0, _cambiaLado = 0, _cubre = 0;
  int _vistos = 0;

  /// Sin aire, se aleja hasta recuperarlo.
  bool _descansa = false;

  /// Tapa el cuerpo en vez de la cabeza.
  bool _abajo = false;
  final _combo = <(Golpe, bool)>[];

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

  void paso(double dt) {
    final b = c.rival, yo = c.yo;
    if (b.accion == Accion.caido) {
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
    _piensa -= dt;
    _cubre -= dt;
    _cambiaLado -= dt;
    if (_cambiaLado <= 0) {
      _cambiaLado = .8 + c.azar() * 1.6;
      _lado = (c.alAzar(3) - 1) * .7;
    }
    // Reacciona una vez a cada golpe que le lanzan.
    if (yo.golpe != null && !yo.resuelto && yo.serie != _vistos && yo.tGolpe > .07) {
      _vistos = yo.serie;
      final r = c.azar();
      if (c.distancia < yo.p.alcance + .15 && b.golpe == null) {
        if (r < .30 * nivel + .06) {
          c.esquivar(b, yo.golpe!.gancho ? (c.azar() < .5 ? Esquiva.abajo : Esquiva.atras) : Esquiva.values[c.alAzar(4)]);
        } else if (r < .85 * nivel + .06) {
          _cubre = .45 + c.azar() * .4;
          // Casi siempre adivina por dónde viene; mejor mientras más difícil.
          _abajo = c.azar() < .50 + .45 * nivel ? yo.alCuerpo : !yo.alCuerpo;
        }
      }
    }
    c.bloquear(b, _cubre > 0, abajo: _abajo);

    final alcance = b.p.alcance, d = c.distancia;
    final huye = b.energia < (_descansa ? 48 : 20) || b.accion == Accion.aturdido;
    _descansa = huye;
    final meta = huye ? alcance + .75 : (_combo.isEmpty ? alcance * .97 : alcance * .80);
    c.mover(b, ((meta - d) * -3).clamp(-1.0, 1.0), _lado);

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
      // El volado lo guarda: casi siempre para cuando el otro está tocado.
      final volado = b.puedeVolado && b.energia > 45 && c.azar() < (yo.accion == Accion.aturdido ? .75 : .06);
      _combo.addAll(volado ? [(b.suVolado, false)] : _combos[c.alAzar(_combos.length)]);
      _piensa = 1.5 - nivel + c.azar() * 1.1;
    }
  }
}
