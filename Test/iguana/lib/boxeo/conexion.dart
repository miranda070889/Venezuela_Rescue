/// Lo que el boxeo necesita para pelear en línea. Aquí no se nombra ningún servicio: quien use
/// esta carpeta pone el suyo (aquí, lib/boxeo_conexion.dart).
library;

import 'dart:async';
import 'dart:math';

import 'combate.dart';
import 'modalidad.dart';
import 'registro.dart';

part 'impostor/enlace_impostor.dart';
part 'impostor/maquinas_en_linea.dart';

/// Busca a alguien que también esté buscando pelea.
abstract class ConexionBoxeo {
  bool get disponible;

  /// Espera hasta que haya rival de la misma modalidad (con [jugadores] 3, dos rivales: la pelea de
  /// tres). null: se canceló la búsqueda. [alContar]: en la de tres, cada vez que cambia cuántos hay
  /// ya en la sala (1 a 3). [alOtraVersion]: si alguien espera con una versión del juego más vieja (-1) o más
  /// nueva (1) que esta, y cuando ya no (0).
  Future<Encuentro?> buscar({required Modalidad modalidad, required String peleador, String atuendo = '', String apodo = '', String escenario = '', String habilidad = '', Marca? marca, int jugadores = 2, void Function(int enSala)? alContar, void Function(int cual)? alOtraVersion});

  /// Deja de buscar.
  Future<void> cancelar();
}

/// Uno de los rivales, con lo que escogió y su puesto en la pelea (0: el anfitrión).
class Contrincante {
  const Contrincante({required this.nombre, required this.peleador, required this.puesto, this.atuendo = '', this.apodo = '', this.escenario = '', this.habilidad = '', this.marca});
  final String nombre, peleador, atuendo, apodo, escenario, habilidad;
  final int puesto;
  final Marca? marca;
}

class Encuentro {
  const Encuentro({required this.nombre, required this.peleador, required this.anfitrion, required this.canal, this.atuendo = '', this.semilla = 0, this.apodo = '', this.escenario = '', this.habilidad = '', this.marca, this.otros = const [], this.puesto = 0});

  /// El nombre del rival y el boxeador que escogió.
  final String nombre, peleador;

  /// El apodo del rival y las peleas que lleva en su teléfono (null: no se sabe).
  final String apodo;
  final Marca? marca;

  /// Lo que se puso (ver Atuendo.codigo), y un número que es el mismo en los dos teléfonos.
  final String atuendo;
  final int semilla;

  /// Dónde quería pelear el rival (el nombre de su Escenario; vacío: no lo dijo).
  final String escenario;

  /// La habilidad que escogió (el nombre de su Habilidad; vacío: no lo dijo).
  final String habilidad;

  /// Este teléfono entró primero a la sala: lleva el reloj de la pelea y pone el escenario.
  final bool anfitrion;
  final CanalBoxeo canal;

  /// En la pelea de tres: los dos rivales, en el orden de sus puestos, y el puesto de este jugador.
  /// Vacía: la pelea de dos (el rival es el de arriba).
  final List<Contrincante> otros;
  final int puesto;
}

/// Lo que llega de otro teléfono. [de]: en la pelea de tres, el puesto de quien lo manda (null: el
/// rival, en la de dos).
sealed class Mensaje {
  Mensaje([this.de]);
  final int? de;
}

class MensajeEstado extends Mensaje {
  MensajeEstado(this.datos, [super.de]);
  final List<int> datos;
}

class MensajeGolpe extends Mensaje {
  MensajeGolpe(this.datos, [super.de]);
  final List<int> datos;
}

class MensajeResultado extends Mensaje {
  MensajeResultado(this.datos, [super.de]);
  final List<int> datos;
}

class MensajeSeFue extends Mensaje {
  MensajeSeFue([super.de]);
}

/// La pelea ya empezada. Todo viaja como listas de enteros:
/// - estado (12 veces por segundo y antes de cada golpe; se pisa el anterior), ver [Enlace._estado];
/// - golpe: [ms, serie, golpe, al cuerpo, potencia·100, hora, a quién (su puesto)];
/// - objeto (por el canal de los golpes): [ms, 0, 100 + qué, objeto·100 + n, x·1000, z·1000];
/// - resultado: [ms, serie, golpe, al cuerpo, resultado, daño·100, puesto de quien pegó + 1 (0: no se
///   dice; en la de dos, siempre es el rival)].
///
/// En la pelea de tres, cada teléfono manda lo suyo una sola vez y lo leen los otros dos.
abstract class CanalBoxeo {
  Stream<Mensaje> get mensajes;

  /// La hora común de los teléfonos (ms), si se sabe.
  int? get hora;
  void estado(List<int> datos);
  void golpe(List<int> datos);
  void resultado(List<int> datos);
  Future<void> salir();
}

/// Lo que se sabe de un rival por la red: a dónde va según su último estado, con qué velocidad y hace
/// cuánto lo dijo, y hace cuánto que no dice nada.
class _Otro {
  _Otro(this.b);
  final Boxeador b;
  double alto = 0, rx = 0, rz = 0, rvx = 0, rvz = 0, hace = 0, silencio = 0;
  bool llego = false;

  /// Cuánto lleva diciendo que tiene en la mano algo distinto de lo que se ve aquí, y hace cuánto que no manda
  /// dónde están los objetos.
  double difiere = 0, sinTabla = 0;

  /// Cuánto tarda en llegar lo que manda (ms, suavizado; null: no se sabe).
  double? retraso;
}

/// Une un [Combate] con el de los otros teléfonos.
class Enlace {
  Enlace(this.c, this.canal) {
    for (final b in c.otros) {
      _otros[b.puesto] = _Otro(b);
    }
    _sub = canal.mensajes.listen(recibir);
  }
  final Combate c;
  final CanalBoxeo canal;
  late final StreamSubscription<Mensaje> _sub;

  static const paso = 1 / 12, _tope = 10.0;

  /// Lo fijo de un estado. Después, en uno de cada [_cadaTabla] de los que manda quien reparte, va dónde está
  /// cada objeto (ver CombateObjetos.tablaObjetos).
  static const _fijos = 41, _cadaTabla = 6;
  int _turnoTabla = 0;

  /// En el lugar del golpe, de aquí en adelante es algo que le pasó a un objeto.
  static const _objeto = 100;
  double _falta = 0;
  bool _cerrado = false;
  int _ms = 0;
  final _otros = <int, _Otro>{};

  /// Cuánto se sigue solo, con la velocidad que traía, mientras llega su próximo estado.
  static const _sigue = .20;
  Accion _antes = Accion.libre;
  int _faseAntes = 0, _esquivasAntes = 0, _llegadaAntes = 0;
  bool _habilidadAntes = true, _corriaAntes = false, _empujabaAntes = false;

  /// Ya se sabe de los rivales: todos tienen la pelea cargada (los que se fueron no cuentan).
  bool get listo => _otros.values.every((o) => o.llego || o.b.desconectado);

  /// Alguno dejó de dar señales hace rato.
  bool get esperando => _otros.values.any((o) => !o.b.desconectado && o.silencio > 2);

  /// De quién es un mensaje: en la de dos, del rival.
  _Otro? _de(int? puesto) => puesto == null ? _otros[c.rival.puesto] : _otros[puesto];

  Boxeador? _puesto(int n) => c.todos.where((b) => b.puesto == n).firstOrNull;

  List<int> _estado() {
    final y = c.yo;
    final gano = c.fase == Fase.fin ? c.todos.where((b) => b.lugar == 1).firstOrNull : null;
    return [
      _ms, (y.x * 1000).round(), (y.z * 1000).round(), y.accion.index, y.esquiva.index, //
      (y.cabeza * 10).round(), (y.cuerpo * 10).round(), (y.energia * 10).round(), y.caidas, y.conteo, (y.levanta * 100).round(),
      c.fase.index, c.asalto, (c.restante * 1000).round(), c.resultado.index, (y.recibido * 10).round(), y.caidasAsalto,
      (y.vx * 1000).round(), (y.vz * 1000).round(), (y.fondo * 10).round(), y.agarra ? 1 : 0, (y.agotado * 10).round(),
      y.guardiaBaja ? 1 : 0, y.heridas, y.sombra ? 1 : 0, y.esquivas, c.ultimaLlegada, c.llegadas, y.habilidadLista ? 1 : 0,
      (y.sangraCabeza ? 1 : 0) + (y.sangraCuerpo ? 2 : 0),
      // A quién mira, y quién ganó (su puesto + 1; 0: nadie todavía). Solo los usa la pelea de tres.
      c.blancoDe(y).puesto, gano == null ? 0 : gano.puesto + 1,
      // Lo que lleva en la mano (+1; 0: nada): si a otro teléfono no le llegó que lo agarró, así se entera.
      (y.lleva?.id ?? -1) + 1,
      // La hora común al mandarlo (sus últimos 100 s, +1; 0: no se sabe): el otro mide cuánto tardó.
      _horaCorta(),
      // Va corriendo.
      y.corriendo ? 1 : 0,
      // A qué altura va en la malla, y si está en el piso porque se cayó de ella.
      (y.alto * 1000).round(), y.porMalla ? 1 : 0,
      // En el clinch, si empuja y hacia qué lado gira.
      y.empuja ? 1 : 0, (y.clinchLado * 100).round(),
      // Lo que tiene lastimado.
      y.lesion.index,
      // En La Casa, las puertas cerradas.
      c.cerradas,
      if (c.anfitrion && c.objetos != null && c.fase == Fase.pelea && _turnoTabla++ % _cadaTabla == 0) ...c.tablaObjetos(),
    ];
  }

  static const _vuelta = 100000;

  int _horaCorta() {
    final h = canal.hora;
    return h == null ? 0 : h % _vuelta + 1;
  }

  /// Cuánto tarda en llegar lo de los rivales (ms; el peor de ellos). null: no se sabe.
  int? get retraso {
    double? peor;
    for (final o in _otros.values) {
      final r = o.retraso;
      if (r != null && !o.b.desconectado && (peor == null || r > peor)) peor = r;
    }
    return peor?.round();
  }

  void cuadro(double dt) {
    if (_cerrado) return;
    _ms += (dt * 1000).round();
    // Antes de un golpe va el estado: quien lo recibe sabe desde dónde salió. Y con la respuesta a un
    // golpe recibido: lleva la vida que quedó, que el otro no tenga que esperarla aparte.
    final cambio = c.golpesPorMandar.isNotEmpty || c.resultadosPorMandar.isNotEmpty || c.ultimaLlegada != _llegadaAntes || c.yo.habilidadLista != _habilidadAntes || c.yo.accion != _antes || c.fase.index != _faseAntes || c.yo.esquivas != _esquivasAntes || c.yo.corriendo != _corriaAntes || c.yo.empuja != _empujabaAntes;
    _falta -= dt;
    if (_falta <= 0 || cambio) {
      _falta = paso;
      _antes = c.yo.accion;
      _faseAntes = c.fase.index;
      _llegadaAntes = c.ultimaLlegada;
      _habilidadAntes = c.yo.habilidadLista;
      _esquivasAntes = c.yo.esquivas;
      _corriaAntes = c.yo.corriendo;
      _empujabaAntes = c.yo.empuja;
      canal.estado(_estado());
    }
    // Lo que no espera: objetos, golpes y resultados. Los objetos van por el canal de los golpes, para
    // que lleguen en orden: primero agarra el bate y después pega con él.
    for (final a in c.objetosPorMandar) {
      canal.golpe([_ms, 0, _objeto + a.que.index, a.id * 100 + a.n, (a.x * 1000).round(), (a.z * 1000).round()]);
    }
    c.objetosPorMandar.clear();
    for (final g in c.golpesPorMandar) {
      // Al final, con qué arma (+1; 0: sin nada): una versión vieja no lo lee.
      canal.golpe([_ms, g.serie, g.golpe.index, g.cuerpo ? 1 : 0, (g.potencia * 100).round(), canal.hora ?? 0, g.blanco, (g.arma?.index ?? -1) + 1]);
    }
    for (final r in c.resultadosPorMandar) {
      canal.resultado([_ms, r.serie, r.golpe.index, r.cuerpo ? 1 : 0, r.resultado.index, (r.dano * 100).round(), r.de + 1]);
    }
    c.golpesPorMandar.clear();
    c.resultadosPorMandar.clear();
    for (final o in _otros.values) {
      o.sinTabla += dt;
      _seguir(o, dt);
    }
  }

  /// El rival se mueve suave hacia donde dice que está; y si calla mucho rato, se fue.
  void _seguir(_Otro o, double dt) {
    final r = o.b;
    if (o.llego && !r.desconectado) {
      o.hace += dt;
      final k = (dt * 14).clamp(0.0, 1.0), t = o.hace.clamp(0.0, _sigue);
      var (x, z) = c.adentro(o.rx + o.rvx * t, o.rz + o.rvz * t, -.05);
      // Trepado va por donde diga su teléfono; al soltarse, cae solo (ver Combate).
      if (c.casa || r.trepado || (c.fabrica && !r.cayendo && !(r.accion == Accion.tumbado && r.porMalla))) r.alto += (o.alto - r.alto) * k;
      // Sin meterse en el de este lado.
      final dx = x - c.yo.x, dz = z - c.yo.z, d = sqrt(dx * dx + dz * dz);
      if (c.peleando && r.enPie && c.yo.enPie && d < distanciaMinima && d > .01 && !r.agarra && !c.yo.agarra && r.accion != Accion.ahogado && c.yo.accion != Accion.ahogado && (c.fabrica || c.casa ? (r.alto - c.yo.alto).abs() : max(r.alto, c.yo.alto)) < .3) {
        x = c.yo.x + dx / d * distanciaMinima;
        z = c.yo.z + dz / d * distanciaMinima;
      }
      r
        ..sitio = (x, z)
        ..x += (x - r.x) * k
        ..z += (z - r.z) * k;
    }
    if (c.fase != Fase.fin && !r.desconectado) {
      o.silencio += dt;
      if (o.silencio > (o.llego ? _tope : 25)) _seFue(o, 'Tu rival perdió la conexión');
    }
  }

  /// Un rival se fue. En la de dos, gana este jugador; en la de tres, ese queda fuera.
  void _seFue(_Otro o, String porque) {
    if (!c.trio) return c.terminar(Final.gana, porque);
    o.b.desconectado = true;
    c.pasarReloj();
  }

  void recibir(Mensaje m) {
    final o = _de(m.de);
    if (o == null) return;
    final r = o.b;
    switch (m) {
      case MensajeEstado(:final datos):
        if (datos.length >= 19) _alEstado(datos, o);
      case MensajeGolpe(:final datos):
        if (datos.length < 6) return;
        final que = datos[2] - _objeto;
        if (que >= 0 && que < QueObjeto.values.length) {
          // En La Casa la z trae también el piso (ver CombateCasa).
          final (x, z) = c.casa ? (datos[4] / 1000, datos[5] / 1000) : c.adentro(datos[4] / 1000, datos[5] / 1000);
          return c.objeto((que: QueObjeto.values[que], id: datos[3] ~/ 100, n: datos[3] % 100, x: x, z: z), delRival: true, de: r);
        }
        if (datos[2] < 0 || datos[2] >= Golpe.values.length) return;
        // En la de dos, siempre a este jugador.
        final a = c.trio && datos.length > 6 ? _puesto(datos[6]) : null;
        if (c.trio && (a == null || identical(a, r))) return;
        final arma = datos.length > 7 && datos[7] > 0 && datos[7] <= Arma.values.length ? Arma.values[datos[7] - 1] : null;
        c.golpeDelRival(datos[1], Golpe.values[datos[2]], datos[3] == 1, datos[4] / 100, de: r, a: a, arma: arma);
      case MensajeResultado(:final datos):
        if (datos.length < 6 || datos[2] < 0 || datos[2] >= Golpe.values.length || datos[4] < 0 || datos[4] >= Resultado.values.length) return;
        final g = Golpe.values[datos[2]], cuerpo = datos[3] == 1, res = Resultado.values[datos[4]], dano = datos[5] / 100;
        final pego = c.trio && datos.length > 6 && datos[6] > 0 ? _puesto(datos[6] - 1) : null;
        if (pego == null || identical(pego, c.yo)) {
          c.respuestaDelRival(datos[1], g, cuerpo, res, dano, de: r);
        } else if (!identical(pego, r)) {
          c.golpeEntreOtros(pego, r, g, cuerpo, res, dano);
        }
      case MensajeSeFue():
        _seFue(o, 'Tu rival se retiró');
    }
  }

  static T _uno<T>(List<T> l, int i, T si) => i >= 0 && i < l.length ? l[i] : si;

  void _alEstado(List<int> d, _Otro o) {
    final r = o.b;
    if (r.desconectado) {
      // Se le había dado por perdido y sigue peleando: era la red. Si en su teléfono ya terminó, no.
      if (!c.trio || c.fase == Fase.fin || d[11] == Fase.fin.index) return;
      c.regresar(r);
    }
    final callado = min(o.silencio, .5);
    final (rx, rz) = c.adentro(d[1] / 1000, d[2] / 1000, -.05);
    o
      ..silencio = 0
      ..rx = rx
      ..rz = rz
      ..alto = d.length > 35 ? (d[35] / 1000).clamp(0.0, c.casa ? 9.0 : c.fabrica ? pisoAlto + .5 : topeMalla) : 0
      ..rvx = d[17] / 1000
      ..rvz = d[18] / 1000
      ..hace = 0;
    // Una versión vieja no lo manda: se calcula aquí.
    if (d.length > 27) c.llegadasDelRival(d[26], d[27], de: r);
    r.sitio = (o.rx, o.rz);
    if (d.length > 32) {
      if (d[32] > 0) c.llevaDeRed(r, d[32] - 1);
      // También si este jugador cree tener lo mismo. A lo que se le acaba de dar se le espera más: tiene que ir
      // el aviso y volver la respuesta.
      final dice = d[32] - 1;
      o.difiere = (r.lleva?.id ?? -1) == dice && (dice < 0 || c.yo.lleva?.id != dice) ? 0 : o.difiere + callado;
      if (o.difiere > aguantaDiferencia && (dice >= 0 || (r.lleva?.t ?? 9) > 2 * aguantaDiferencia)) {
        o.difiere = 0;
        c.corregirLleva(r, dice);
      }
    }
    final ahora = canal.hora;
    if (d.length > 33 && d[33] > 0 && ahora != null) {
      // Si los relojes no cuadran y sale negativo, no se cuenta.
      final tardo = (ahora % _vuelta - (d[33] - 1)) % _vuelta;
      if (tardo < _vuelta ~/ 2) o.retraso = o.retraso == null ? tardo.toDouble() : o.retraso! + (tardo - o.retraso!) * .08;
    }
    if (c.trio && d.length > 30) {
      final mira = _puesto(d[30]);
      if (mira != null && !identical(mira, r)) r.blanco = mira;
    }
    if (!o.llego) {
      o.llego = true;
      r
        ..x = o.rx
        ..z = o.rz;
      if (c.casa) r.alto = o.alto;
    }
    final a = _uno(Accion.values, d[3], Accion.libre);
    if (a != r.accion) {
      final cayo = (a == Accion.caido || a == Accion.ko) && r.enPie, subio = r.accion == Accion.caido && a != Accion.ko;
      r
        ..accion = a
        ..tAccion = 0;
      if (!r.enPie || a == Accion.aturdido) r.golpe = null;
      if (a == Accion.vacio && c.fabrica) {
        r
          ..alto = pisoAlto
          ..muerte = 'Cayó del segundo piso';
      }
      if (a == Accion.ko && c.fabrica && c.faltaInundar < 1 && r.alto < 1) r.muerte ??= 'Se ahogó';
      if (a == Accion.salta || a == Accion.cadena || a == Accion.escala) r.rumbo = (a == Accion.escala ? d[18] : d[17]) < 0 ? -1 : 1;
      if (a == Accion.vacio) c.sucesos.add(Suceso('vacio', quien: r));
      if (a == Accion.trepado) c.sucesos.add(Suceso('trepa', quien: r));
      if (a == Accion.tumbado) r.porMalla = d.length > 36 && d[36] == 1;
      // Se soltó de las cadenas: que aquí no quede parado en el aire, como si pisara la plataforma.
      if (a == Accion.tumbado && r.porMalla && c.fabrica) r.alto = min(r.alto, pisoAlto - .06);
      if (a == Accion.tumbado && r.porMalla) {
        c.sucesos.add(Suceso('resbala', quien: r));
      } else if (a == Accion.tumbado) {
        if (c.explosion case (final x, final z)) c.encarar(r, x, z);
        c.sucesos.add(Suceso('onda', quien: r));
      }
      if (cayo) c.sucesos.add(Suceso('cae', quien: r));
      if (subio) c.sucesos.add(Suceso('sube', quien: r));
    }
    final agarra = d.length > 20 && d[20] == 1, agotado = d.length > 21 ? d[21] / 10 : 0.0;
    if (agarra && !r.agarra) {
      final a = c.blancoDe(r);
      c.sucesos.add(Suceso('agarra', aMi: identical(a, c.yo), quien: a, de: r));
    }
    if (agotado > 0 && r.agotado <= 0) c.sucesos.add(Suceso('agotado', quien: r));
    // Haciendo sombras pega una esquiva con otra: cada una empieza de nuevo.
    final esquivas = d.length > 25 ? d[25] : r.esquivas;
    if (a == Accion.esquiva && esquivas != r.esquivas) r.tAccion = 0;
    r
      ..esquivas = esquivas
      ..sombra = d.length > 24 && d[24] == 1
      ..corriendo = d.length > 34 && d[34] == 1
      ..empuja = d.length > 37 && d[37] == 1
      ..clinchLado = d.length > 38 ? (d[38] / 100).clamp(-1.0, 1.0) : 0;
    if (d.length > 28 && d[28] == 0 && r.habilidadLista) {
      r.habilidadLista = false;
      c.sucesos.add(Suceso('habilidad', habilidad: r.habilidad, quien: r));
    }
    r.guardiaBaja = d.length > 22 && d[22] == 1;
    if (d.length > 39) c.lesionar(r, _uno(Lesion.values, d[39], Lesion.ninguna));
    final heridas = d.length > 23 ? d[23] & 7 : 0;
    for (final cual in const [heridaFrente, heridaOjo, heridaVientre]) {
      if (heridas & cual != 0 && r.heridas & cual == 0) c.sucesos.add(Suceso('herida', numero: cual, quien: r));
    }
    final sangra = d.length > 29 ? d[29] : 0;
    r
      ..heridas = heridas
      ..cerradas = heridas
      ..ponerSangre(sangra & 1 != 0, sangra & 2 != 0);
    r
      ..agarro = agarra
      ..agotado = agotado;
    if (d[9] > r.conteo && a == Accion.caido) c.sucesos.add(Suceso('conteo', numero: d[9], quien: r));
    r
      ..esquiva = _uno(Esquiva.values, d[4], Esquiva.atras)
      ..cabeza = d[5] / 10
      ..cuerpo = d[6] / 10
      ..energia = d[7] / 10
      ..caidas = d[8]
      ..conteo = d[9]
      ..levanta = d[10] / 100
      ..recibido = d[15] / 10
      ..caidasAsalto = d[16]
      ..vx = d[17] / 1000
      ..vz = d[18] / 1000
      ..fondo = d.length > 19 ? d[19] / 10 : 100;
    // El reloj es el de quien lo lleva (en la de dos, el anfitrión; en la de tres, el de puesto más
    // bajo que siga conectado).
    final lleva = c.todos.where((b) => !b.desconectado).firstOrNull, manda = !c.trio || identical(lleva, r);
    final f = _uno(Fase.values, d[11], Fase.pelea);
    if (manda && !c.anfitrion && f != Fase.fin) {
      // Si solo difiere un poco, no se toca.
      final t = d[13] / 1000;
      if (f != c.fase || d[12] != c.asalto || (t - c.restante).abs() > .4) c.cambiarFase(f, d[12], t);
    }
    if (manda && !c.anfitrion && c.casa && d.length > 40) c.puertasDeRed(d[40]);
    if (manda && !c.anfitrion && d.length > _fijos) {
      c.leerTabla(d.sublist(_fijos), min(o.sinTabla, 1.5));
      o.sinTabla = 0;
    }
    if (f == Fase.fin && c.fase != Fase.fin) {
      final alguienCayo = c.todos.any((b) => b.cayendo), muerte = c.todos.map((b) => b.muerte).nonNulls.firstOrNull;
      if (c.trio) {
        // Solo cuenta el que lleva el reloj: el que se va de la pelea también termina la suya.
        if (!manda) return;
        // Lo dicen los jueces (o quedó uno solo): gana el que diga.
        final gano = d.length > 31 && d[31] > 0 ? _puesto(d[31] - 1) : null;
        if (gano != null) gano.lugar = 1;
        return c.terminar(identical(gano, c.yo) ? Final.gana : Final.pierde, alguienCayo && c.todos.where((b) => !b.cayendo).length <= 1 ? muerte ?? 'Cayó al vacío' : a == Accion.ko || c.todos.where((b) => !b.fuera).length <= 1 ? 'Nocaut' : 'Decisión de los jueces');
      }
      // El otro ya terminó: aquí es el mismo final, visto del otro lado.
      final suyo = _uno(Final.values, d[14], Final.ninguno);
      final (mio, porque) = switch (suyo) {
        Final.gana => (Final.pierde, c.yo.enPie ? 'Decisión de los jueces' : 'Nocaut'),
        Final.pierde => (Final.gana, a == Accion.ko ? (r.conteo >= 10 ? 'Nocaut' : 'Nocaut técnico') : 'Decisión de los jueces'),
        _ => (Final.empate, 'Decisión de los jueces'),
      };
      c.terminar(mio, muerte ?? (alguienCayo ? 'Cayó al vacío' : porque));
    }
  }

  Future<void> cerrar() async {
    if (_cerrado) return;
    _cerrado = true;
    await _sub.cancel();
    await canal.salir();
  }
}
