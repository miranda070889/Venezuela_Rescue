/// El combate por turnos de Pet Battle, sin pantalla: los dos bandos dan su orden a la vez y aquí se resuelve.
/// Con la misma semilla y las mismas órdenes sale siempre lo mismo (para jugar en línea sin mandar más que órdenes).
library;

import 'dart:math';

import 'elementos.dart';
import 'mascotas.dart';
import 'poderes.dart';

/// La energía con que se empieza y el tope.
const energiaInicial = 5.0, energiaMaxima = 12.0;

/// Lo que achica todo el daño, para que una pelea dure sus buenos turnos.
const escalaDano = .8;

/// Lo que multiplica un crítico, la parte de la vida que quitan la Radiación y la Quemadura por turno, y
/// lo que cambian Intimidado y Furia (el poder) y Fortalecido (la defensa).
const multCritico = 1.5, danoRadiacion = .05, danoQuemadura = .04, multIntimidado = .65, multFuria = 1.35, multFortalecido = 1.3;

/// Desde qué turno el público se enciende y cuánto más pegan los ataques por cada turno que pasa: así
/// ningún combate se estanca en curas y defensas.
const furorDesde = 12, furorPorTurno = .08;

/// Una mascota peleando: lo que le queda de vida y energía, y lo que tiene puesto.
class Luchador {
  Luchador(this.mascota, this.reparto, this.poderes, {double multVida = 1}) : vidaMax = (reparto.vidaTotal * multVida).round() {
    vida = vidaMax;
  }
  final Mascota mascota;
  final Reparto reparto;
  final List<Poder> poderes;
  final int vidaMax;
  late int vida;
  double energia = energiaInicial;

  /// Turnos que le quedan a cada estado, y turnos en que no se le puede volver a poner.
  final estados = <Estado, int>{}, inmune = <Estado, int>{};

  /// Turnos que faltan para repetir cada poder, y los definitivos ya usados.
  final espera = <String, int>{};
  final gastados = <String>{};

  bool get vivo => vida > 0;
  double get poder => reparto.poder * (estados.containsKey(Estado.intimidado) ? multIntimidado : 1) * (estados.containsKey(Estado.furia) ? multFuria : 1);
  double get defensa => reparto.defensa * (estados.containsKey(Estado.fortalecido) ? multFortalecido : 1);

  /// Por qué no puede usar [p] ahora; null si puede.
  String? noPuede(Poder p) {
    if (gastados.contains(p.id)) return 'Ya se usó';
    final e = espera[p.id] ?? 0;
    if (e > 0) return e == 1 ? 'Listo en 1 turno' : 'Listo en $e turnos';
    if (energia + 1e-9 < p.costo) return 'Falta energía';
    return null;
  }
}

sealed class Orden {
  const Orden();
}

/// Usar el poder número [i] de los que lleva la mascota que está peleando.
class UsarPoder extends Orden {
  const UsarPoder(this.i);
  final int i;
}

/// Sacar a la mascota número [i] del equipo. Gasta el turno.
class Cambiar extends Orden {
  const Cambiar(this.i);
  final int i;
}

enum Tipo { usa, dano, falla, esquiva, cura, estado, pierdeTurno, radiacion, quemadura, devuelve, energia, limpia, renace, cae, entra, furor, fin }

/// Algo que pasó en el turno, en orden, para que la pantalla lo cuente.
class Suceso {
  Suceso(this.tipo, this.bando, this.texto, {this.poder, this.cantidad = 0, this.critico = false, this.eficacia = 1, this.estado, this.bloqueado = false});
  final Tipo tipo;

  /// A quién le pasa (en [Tipo.usa], quién lo lanza; en [Tipo.fin], quién gana).
  final int bando;

  /// En [Tipo.entra], el número en su equipo de la que entra; en los demás, lo que sube o baja.
  final String texto;
  final Poder? poder;
  final int cantidad;
  final bool critico, bloqueado;
  final double eficacia;
  final Estado? estado;

  /// Cómo quedan los dos bandos justo después: cuál pelea, su vida, su energía y sus estados.
  late final List<int> activos, vidas;
  late final List<double> energias;
  late final List<Set<Estado>> estados;
}

class Combate {
  Combate(List<Luchador> a, List<Luchador> b, int semilla) : equipos = [a, b], _azar = Random(semilla);
  final List<List<Luchador>> equipos;
  final Random _azar;
  final activo = [0, 0];

  /// El bando que ganó; null mientras se pelea.
  int? ganador;
  var turnos = 0;

  Luchador luchador(int bando) => equipos[bando][activo[bando]];

  /// Las defensas que cada bando levantó en este turno.
  final _guardia = <Poder?>[null, null];

  void _anota(List<Suceso> s, Suceso x) {
    x
      ..activos = [...activo]
      ..vidas = [luchador(0).vida, luchador(1).vida]
      ..energias = [luchador(0).energia, luchador(1).energia]
      ..estados = [luchador(0).estados.keys.toSet(), luchador(1).estados.keys.toSet()];
    s.add(x);
  }

  /// El daño de [p] de [yo] contra [rival], sin azar, crítico ni defensas levantadas.
  static double danoEsperado(Luchador yo, Luchador rival, Poder p) {
    final e = p.elemento;
    return p.base *
        (100 + yo.poder) /
        (100 + rival.defensa * (1 - p.perfora)) *
        (e == null ? 1 : e.contra(rival.mascota.elemento)) *
        (e == yo.mascota.elemento ? bonoPropio : 1) *
        escalaDano;
  }

  /// Lo que multiplica el daño de los ataques en este turno por el furor del público.
  double get furor => 1 + max(0, turnos - furorDesde + 1) * furorPorTurno;

  /// Lo fácil que [rival] esquiva por ser más ágil que [yo] (partes de 1).
  static double esquivaDe(Luchador yo, Luchador rival) => (.05 + (rival.reparto.agilidad - yo.reparto.agilidad) * .004).clamp(.03, .35);

  /// Resuelve un turno con la orden de cada bando y cuenta lo que pasó.
  List<Suceso> turno(Orden a, Orden b) {
    final s = <Suceso>[];
    if (ganador != null) return s;
    final ordenes = [a, b];
    _guardia[0] = _guardia[1] = null;
    // Los cambios van antes que todo.
    for (var i = 0; i < 2; i++) {
      final o = ordenes[i];
      if (o is Cambiar && o.i != activo[i] && o.i >= 0 && o.i < equipos[i].length && equipos[i][o.i].vivo) {
        activo[i] = o.i;
        _anota(s, Suceso(Tipo.entra, i, '¡Adelante, ${luchador(i).mascota.nombre}!', cantidad: o.i));
      }
    }
    // Después las defensas y los apoyos, y al final los ataques; entre iguales, el más ágil.
    final desempate = _azar.nextBool();
    int rango(int i) {
      final p = _poderDe(i, ordenes[i]);
      return p == null ? 9 : (p.clase == Clase.defensa ? 0 : (p.clase == Clase.apoyo || p.prioridad ? 1 : 2));
    }

    final quienes = [0, 1]
      ..sort((x, y) {
        final r = rango(x).compareTo(rango(y));
        if (r != 0) return r;
        final g = luchador(y).reparto.agilidad.compareTo(luchador(x).reparto.agilidad);
        return g != 0 ? g : (desempate ? x - y : y - x);
      });
    for (final i in quienes) {
      final p = _poderDe(i, ordenes[i]);
      if (p != null && ganador == null) _actuar(i, p, s);
    }
    if (ganador == null) _cerrarTurno(s);
    turnos++;
    if (ganador == null && turnos == furorDesde - 1) _anota(s, Suceso(Tipo.furor, 0, '¡El público ruge! Desde ahora cada golpe pega más.'));
    return s;
  }

  /// El poder que pide [o]; si no puede usarlo, el básico. null si la orden era cambiar.
  Poder? _poderDe(int bando, Orden o) {
    if (o is! UsarPoder) return null;
    final l = luchador(bando);
    final p = o.i >= 0 && o.i < l.poderes.length ? l.poderes[o.i] : l.poderes.first;
    return l.noPuede(p) == null ? p : l.poderes.firstWhere((x) => x.basico, orElse: () => p);
  }

  void _actuar(int i, Poder p, List<Suceso> s) {
    final yo = luchador(i), rival = luchador(1 - i), nombre = yo.mascota.nombre;
    if (!yo.vivo) return;
    if (yo.estados.remove(Estado.aturdido) != null) {
      yo.inmune[Estado.aturdido] = 2;
      _anota(s, Suceso(Tipo.pierdeTurno, i, '$nombre está aturdido y pierde el turno.'));
      return;
    }
    yo.energia -= p.costo;
    if (p.enfriamiento > 0) yo.espera[p.id] = p.enfriamiento + 1;
    if (p.unaVez) yo.gastados.add(p.id);
    _anota(s, Suceso(Tipo.usa, i, '$nombre usa ${p.nombre}.', poder: p));
    if (p.limpia) {
      final malos = yo.estados.keys.where((e) => e.malo).toList();
      if (malos.isNotEmpty) {
        yo.estados.removeWhere((e, _) => e.malo);
        _anota(s, Suceso(Tipo.limpia, i, '$nombre se libra de ${malos.map((e) => e.nombre).join(', ')}.'));
      }
    }
    if (p.cura > 0) _curar(i, (yo.vidaMax * p.cura).round(), s);
    switch (p.clase) {
      case Clase.defensa:
        _guardia[i] = p;
      case Clase.apoyo:
        _ponerEstado(i, p, s);
      case Clase.ataque:
        _atacar(i, p, s);
    }
    if (!rival.vivo || !yo.vivo) _revisarCaidos(s, primero: 1 - i);
  }

  void _atacar(int i, Poder p, List<Suceso> s) {
    final yo = luchador(i), rival = luchador(1 - i), guardia = _guardia[1 - i];
    if (!p.seguro && guardia != null && _azar.nextDouble() < guardia.esquiva) {
      _anota(s, Suceso(Tipo.esquiva, 1 - i, '¡${rival.mascota.nombre} lo esquiva!'));
      return;
    }
    if (!p.seguro && (_azar.nextDouble() * 100 >= p.precision || _azar.nextDouble() < esquivaDe(yo, rival))) {
      _anota(s, Suceso(Tipo.falla, i, '${yo.mascota.nombre} falla.'));
      return;
    }
    final e = p.elemento, eficacia = e == null ? 1.0 : e.contra(rival.mascota.elemento), para = guardia?.bloquea ?? 0;
    var total = 0, golpes = 0;
    for (var g = 0; g < p.golpes && rival.vivo && yo.vivo; g++) {
      final critico = _azar.nextDouble() < yo.reparto.critico + p.critico;
      final bruto = danoEsperado(yo, rival, p) * furor * (critico ? multCritico : 1) * (.9 + .2 * _azar.nextDouble());
      final dano = max(1, (bruto * (1 - para)).round());
      rival.vida = max(0, rival.vida - dano);
      total += dano;
      golpes++;
      _anota(s, Suceso(
        Tipo.dano, 1 - i,
        [
          if (p.golpes > 1) 'Golpe ${g + 1}.',
          if (critico) '¡Golpe crítico!',
          if (g == 0 && eficacia > 1) '¡Es muy eficaz!',
          if (g == 0 && eficacia < 1) 'Es poco eficaz.',
          if (g == 0 && para > 0) '${rival.mascota.nombre} aguanta tras su defensa.',
        ].join(' '),
        poder: p, cantidad: dano, critico: critico, eficacia: eficacia, bloqueado: para > 0,
      ));
      if (guardia != null && guardia.devuelve > 0 && yo.vivo) {
        final vuelta = max(1, (bruto * guardia.devuelve).round());
        yo.vida = max(0, yo.vida - vuelta);
        _anota(s, Suceso(Tipo.devuelve, i, 'El golpe rebota contra ${yo.mascota.nombre}.', cantidad: vuelta));
      }
    }
    // Una defensa que castiga al que la golpea (por ejemplo, con Quemadura).
    if (guardia?.estado != null && yo.vivo) _ponerEstado(1 - i, guardia!, s);
    if (golpes > 1) _anota(s, Suceso(Tipo.dano, 1 - i, '¡$golpes golpes: $total de daño!', poder: p, eficacia: eficacia));
    if (p.roba > 0 && yo.vivo) _curar(i, (total * p.roba).round(), s);
    if (p.quitaEnergia > 0 && rival.vivo && rival.energia > 0) {
      final q = min(rival.energia, p.quitaEnergia);
      rival.energia -= q;
      yo.energia = min(energiaMaxima, yo.energia + q);
      _anota(s, Suceso(Tipo.energia, 1 - i, '${yo.mascota.nombre} le roba energía a ${rival.mascota.nombre}.', cantidad: q.round()));
    }
    if (rival.vivo) _ponerEstado(i, p, s);
  }

  void _curar(int i, int cuanto, List<Suceso> s) {
    final l = luchador(i), quemado = l.estados.containsKey(Estado.quemado);
    final sube = min(quemado ? cuanto ~/ 2 : cuanto, l.vidaMax - l.vida);
    if (sube <= 0) return;
    l.vida += sube;
    _anota(s, Suceso(Tipo.cura, i, '${l.mascota.nombre} recupera vida.', cantidad: sube));
  }

  void _ponerEstado(int i, Poder p, List<Suceso> s) {
    final e = p.estado;
    if (e == null) return;
    final b = e.propio ? i : 1 - i, l = luchador(b);
    if ((l.inmune[e] ?? 0) > 0) return;
    // La Energía del que lo recibe lo protege de los estados del rival, salvo de los que son seguros.
    final prob = e.propio || p.probEstado >= 1 ? p.probEstado : p.probEstado * (1 - l.reparto.energia / 250);
    if (_azar.nextDouble() >= prob) return;
    l.estados[e] = p.turnosEstado;
    _anota(s, Suceso(Tipo.estado, b, switch (e) {
      Estado.aturdido => '¡${l.mascota.nombre} queda aturdido!',
      Estado.radiacion => '${l.mascota.nombre} queda con Radiación.',
      Estado.intimidado => '${l.mascota.nombre} se intimida: pega menos.',
      Estado.fortalecido => '${l.mascota.nombre} se endurece: aguanta más.',
      Estado.quemado => '¡${l.mascota.nombre} se quema!',
      Estado.furia => '¡${l.mascota.nombre} entra en Furia!',
      Estado.renacer => '${l.mascota.nombre} guarda una llama para renacer.',
    }, estado: e));
  }

  /// Saca a los que cayeron: entra el siguiente del equipo o se acaba el combate. Si caen los dos a la
  /// vez, se revisa antes a [primero] (pierde el que se queda sin equipo primero).
  void _revisarCaidos(List<Suceso> s, {required int primero}) {
    for (final b in [primero, 1 - primero]) {
      final l = luchador(b);
      if (l.vivo || ganador != null) continue;
      if (l.estados.remove(Estado.renacer) != null) {
        l.vida = max(1, (l.vidaMax * vidaRenacer).round());
        _anota(s, Suceso(Tipo.renace, b, '¡${l.mascota.nombre} renace de sus cenizas!', cantidad: l.vida));
        continue;
      }
      _anota(s, Suceso(Tipo.cae, b, '${l.mascota.nombre} cae.'));
      final sigue = equipos[b].indexWhere((x) => x.vivo);
      if (sigue < 0) {
        ganador = 1 - b;
        _anota(s, Suceso(Tipo.fin, 1 - b, '¡Gana ${luchador(1 - b).mascota.nombre}!'));
      } else {
        activo[b] = sigue;
        _anota(s, Suceso(Tipo.entra, b, '¡Adelante, ${luchador(b).mascota.nombre}!', cantidad: sigue));
      }
    }
  }

  void _cerrarTurno(List<Suceso> s) {
    for (var b = 0; b < 2; b++) {
      final l = luchador(b);
      if (l.vivo && l.estados.containsKey(Estado.radiacion)) {
        final d = max(1, (l.vidaMax * danoRadiacion).round());
        l.vida = max(0, l.vida - d);
        _anota(s, Suceso(Tipo.radiacion, b, 'La Radiación daña a ${l.mascota.nombre}.', cantidad: d));
      }
      if (l.vivo && l.estados.containsKey(Estado.quemado)) {
        final d = max(1, (l.vidaMax * danoQuemadura).round());
        l.vida = max(0, l.vida - d);
        _anota(s, Suceso(Tipo.quemadura, b, 'La Quemadura daña a ${l.mascota.nombre}.', cantidad: d));
      }
    }
    // Si la Radiación o la Quemadura tumban a los dos, pierde el menos ágil.
    final lento = luchador(0).reparto.agilidad <= luchador(1).reparto.agilidad ? 0 : 1;
    _revisarCaidos(s, primero: lento);
    for (final equipo in equipos) {
      for (final l in equipo) {
        void baja(Map<Object, int> m) => m
          ..updateAll((_, v) => v - 1)
          ..removeWhere((_, v) => v <= 0);
        baja(l.espera);
        baja(l.inmune);
        // Al aturdido se le quita cuando pierde el turno, no por tiempo.
        final aturdido = l.estados[Estado.aturdido];
        baja(l.estados);
        if (aturdido != null) l.estados[Estado.aturdido] = aturdido;
      }
    }
    for (var b = 0; b < 2; b++) {
      final l = luchador(b);
      if (l.vivo) l.energia = min(energiaMaxima, l.energia + l.reparto.energiaPorTurno);
    }
  }
}

/// La orden de la máquina para [bando]: pesa cada poder que puede usar y escoge, con algo de capricho.
Orden ordenDeMaquina(Combate c, int bando, Random azar) {
  final yo = c.luchador(bando), rival = c.luchador(1 - bando);
  var mejor = 0, nota = -1.0;
  for (final (i, p) in yo.poderes.indexed) {
    if (yo.noPuede(p) != null) continue;
    double n;
    switch (p.clase) {
      case Clase.ataque:
        final d = Combate.danoEsperado(yo, rival, p) * p.golpes * (p.seguro ? 1 : p.precision / 100);
        n = d / rival.vidaMax * 2.2 + (d >= rival.vida ? 2 : 0) + p.roba * (1 - yo.vida / yo.vidaMax) * .5;
        if (p.quitaEnergia > 0) n += .05 * min(rival.energia, p.quitaEnergia);
        if (p.prioridad && d >= rival.vida) n += .5;
        if (p.estado != null && !rival.estados.containsKey(p.estado)) n += .18 * p.probEstado;
        // El definitivo no se gasta para rematar a quien ya cae con menos.
        if (p.unaVez && rival.vida < rival.vidaMax * .3) n -= .3;
      case Clase.defensa:
        n = .14 + (rival.energia >= 8 ? .16 : 0) + (yo.vida < yo.vidaMax * .4 ? .1 : 0) + p.cura * (1 - yo.vida / yo.vidaMax);
      case Clase.apoyo:
        final e = p.estado, quien = e != null && e.propio ? yo : rival;
        n = (p.cura > 0 ? (1 - yo.vida / yo.vidaMax) * .7 * (yo.estados.containsKey(Estado.quemado) ? .5 : 1) : 0) + (e != null && !quien.estados.containsKey(e) ? .34 : 0);
        if (p.limpia) n += .22 * yo.estados.keys.where((x) => x.malo).length;
        // Renacer sirve cuando ya se está cayendo.
        if (e == Estado.renacer) n = yo.vida < yo.vidaMax * .45 ? .9 : .05;
    }
    n *= .7 + .6 * azar.nextDouble();
    if (n > nota) {
      nota = n;
      mejor = i;
    }
  }
  return UsarPoder(mejor);
}
