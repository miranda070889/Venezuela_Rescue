/// Lo que el boxeo necesita para pelear en línea. Aquí no se nombra ningún servicio: quien use
/// esta carpeta pone el suyo (aquí, lib/boxeo_conexion.dart).
library;

import 'dart:async';
import 'dart:math';

import 'combate.dart';
import 'modalidad.dart';
import 'registro.dart';

/// Busca a alguien que también esté buscando pelea.
abstract class ConexionBoxeo {
  bool get disponible;

  /// Espera hasta que haya rival de la misma modalidad. null: se canceló la búsqueda.
  Future<Encuentro?> buscar({required Modalidad modalidad, required String peleador, String atuendo = '', String apodo = '', String escenario = '', String habilidad = '', Marca? marca});

  /// Deja de buscar.
  Future<void> cancelar();
}

class Encuentro {
  const Encuentro({required this.nombre, required this.peleador, required this.anfitrion, required this.canal, this.atuendo = '', this.semilla = 0, this.apodo = '', this.escenario = '', this.habilidad = '', this.marca});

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
}

sealed class Mensaje {}

class MensajeEstado extends Mensaje {
  MensajeEstado(this.datos);
  final List<int> datos;
}

class MensajeGolpe extends Mensaje {
  MensajeGolpe(this.datos);
  final List<int> datos;
}

class MensajeResultado extends Mensaje {
  MensajeResultado(this.datos);
  final List<int> datos;
}

class MensajeSeFue extends Mensaje {}

/// La pelea ya empezada. Todo viaja como listas de enteros:
/// - estado (12 veces por segundo y antes de cada golpe; se pisa el anterior), ver [Enlace._estado];
/// - golpe: [ms, serie, golpe, al cuerpo, potencia·100, hora];
/// - objeto (por el canal de los golpes): [ms, 0, 100 + qué, objeto·100 + n, x·1000, z·1000];
/// - resultado: [ms, serie, golpe, al cuerpo, resultado, daño·100, 0].
abstract class CanalBoxeo {
  Stream<Mensaje> get mensajes;

  /// La hora común de los dos teléfonos (ms), si se sabe.
  int? get hora;
  void estado(List<int> datos);
  void golpe(List<int> datos);
  void resultado(List<int> datos);
  Future<void> salir();
}

/// Une un [Combate] con el del otro teléfono.
class Enlace {
  Enlace(this.c, this.canal) {
    _sub = canal.mensajes.listen(recibir);
  }
  final Combate c;
  final CanalBoxeo canal;
  late final StreamSubscription<Mensaje> _sub;

  static const paso = 1 / 12, _tope = 10.0;

  /// En el lugar del golpe, de aquí en adelante es algo que le pasó a un objeto.
  static const _objeto = 100;
  double _falta = 0, _silencio = 0;
  bool _cerrado = false, _llego = false;
  int _ms = 0;

  /// A dónde va el rival según su último estado, con qué velocidad y hace cuánto lo dijo.
  double _rx = 0, _rz = 0, _rvx = 0, _rvz = 0, _hace = 0;

  /// Cuánto se sigue solo, con la velocidad que traía, mientras llega su próximo estado.
  static const _sigue = .20;
  Accion _antes = Accion.libre;
  int _faseAntes = 0, _esquivasAntes = 0, _llegadaAntes = 0;
  bool _habilidadAntes = true;

  /// Ya se sabe del rival: los dos tienen la pelea cargada.
  bool get listo => _llego;

  /// El rival dejó de dar señales hace rato.
  bool get esperando => _silencio > 2;

  List<int> _estado() {
    final y = c.yo;
    return [
      _ms, (y.x * 1000).round(), (y.z * 1000).round(), y.accion.index, y.esquiva.index, //
      (y.cabeza * 10).round(), (y.cuerpo * 10).round(), (y.energia * 10).round(), y.caidas, y.conteo, (y.levanta * 100).round(),
      c.fase.index, c.asalto, (c.restante * 1000).round(), c.resultado.index, (y.recibido * 10).round(), y.caidasAsalto,
      (y.vx * 1000).round(), (y.vz * 1000).round(), (y.fondo * 10).round(), y.agarra ? 1 : 0, (y.agotado * 10).round(),
      y.guardiaBaja ? 1 : 0, y.heridas, y.sombra ? 1 : 0, y.esquivas, c.ultimaLlegada, c.llegadas, y.habilidadLista ? 1 : 0,
      (y.sangraCabeza ? 1 : 0) + (y.sangraCuerpo ? 2 : 0),
    ];
  }

  void cuadro(double dt) {
    if (_cerrado) return;
    _ms += (dt * 1000).round();
    // Antes de un golpe va el estado: quien lo recibe sabe desde dónde salió.
    final cambio = c.golpesPorMandar.isNotEmpty || c.ultimaLlegada != _llegadaAntes || c.yo.habilidadLista != _habilidadAntes || c.yo.accion != _antes || c.fase.index != _faseAntes || c.yo.esquivas != _esquivasAntes;
    _falta -= dt;
    if (_falta <= 0 || cambio) {
      _falta = paso;
      _antes = c.yo.accion;
      _faseAntes = c.fase.index;
      _llegadaAntes = c.ultimaLlegada;
      _habilidadAntes = c.yo.habilidadLista;
      _esquivasAntes = c.yo.esquivas;
      canal.estado(_estado());
    }
    // Lo que no espera: objetos, golpes y resultados. Los objetos van por el canal de los golpes, para
    // que lleguen en orden: primero agarra el bate y después pega con él.
    for (final a in c.objetosPorMandar) {
      canal.golpe([_ms, 0, _objeto + a.que.index, a.id * 100 + a.n, (a.x * 1000).round(), (a.z * 1000).round()]);
    }
    c.objetosPorMandar.clear();
    for (final g in c.golpesPorMandar) {
      canal.golpe([_ms, g.serie, g.golpe.index, g.cuerpo ? 1 : 0, (g.potencia * 100).round(), canal.hora ?? 0]);
    }
    for (final r in c.resultadosPorMandar) {
      canal.resultado([_ms, r.serie, r.golpe.index, r.cuerpo ? 1 : 0, r.resultado.index, (r.dano * 100).round(), 0]);
    }
    c.golpesPorMandar.clear();
    c.resultadosPorMandar.clear();
    // El rival se mueve suave hacia donde dice que está.
    if (_llego) {
      _hace += dt;
      final r = c.rival, k = (dt * 14).clamp(0.0, 1.0), t = _hace.clamp(0.0, _sigue);
      var x = (_rx + _rvx * t).clamp(-medioRing, medioRing), z = (_rz + _rvz * t).clamp(-medioRing, medioRing);
      // Sin meterse en el de este lado.
      final dx = x - c.yo.x, dz = z - c.yo.z, d = sqrt(dx * dx + dz * dz);
      if (c.peleando && d < distanciaMinima && d > .01 && !r.agarra && !c.yo.agarra) {
        x = c.yo.x + dx / d * distanciaMinima;
        z = c.yo.z + dz / d * distanciaMinima;
      }
      c.sitioRival = (x, z);
      r
        ..x += (x - r.x) * k
        ..z += (z - r.z) * k;
    }
    if (c.fase != Fase.fin) {
      _silencio += dt;
      if (_silencio > (_llego ? _tope : 25)) c.terminar(Final.gana, 'Tu rival perdió la conexión');
    }
  }

  void recibir(Mensaje m) {
    switch (m) {
      case MensajeEstado(:final datos):
        if (datos.length >= 19) _alEstado(datos);
      case MensajeGolpe(:final datos):
        if (datos.length < 6) return;
        final que = datos[2] - _objeto;
        if (que >= 0 && que < QueObjeto.values.length) {
          return c.objeto((que: QueObjeto.values[que], id: datos[3] ~/ 100, n: datos[3] % 100, x: (datos[4] / 1000).clamp(-medioRing, medioRing), z: (datos[5] / 1000).clamp(-medioRing, medioRing)), delRival: true);
        }
        if (datos[2] < 0 || datos[2] >= Golpe.values.length) return;
        c.golpeDelRival(datos[1], Golpe.values[datos[2]], datos[3] == 1, datos[4] / 100);
      case MensajeResultado(:final datos):
        if (datos.length < 6 || datos[2] < 0 || datos[2] >= Golpe.values.length || datos[4] < 0 || datos[4] >= Resultado.values.length) return;
        c.respuestaDelRival(datos[1], Golpe.values[datos[2]], datos[3] == 1, Resultado.values[datos[4]], datos[5] / 100);
      case MensajeSeFue():
        c.terminar(Final.gana, 'Tu rival se retiró');
    }
  }

  static T _uno<T>(List<T> l, int i, T si) => i >= 0 && i < l.length ? l[i] : si;

  void _alEstado(List<int> d) {
    _silencio = 0;
    final r = c.rival;
    _rx = (d[1] / 1000).clamp(-medioRing, medioRing);
    _rz = (d[2] / 1000).clamp(-medioRing, medioRing);
    _rvx = d[17] / 1000;
    _rvz = d[18] / 1000;
    _hace = 0;
    // Una versión vieja no lo manda: se calcula aquí.
    if (d.length > 27) c.llegadasDelRival(d[26], d[27]);
    c.sitioRival = (_rx, _rz);
    if (!_llego) {
      _llego = true;
      r
        ..x = _rx
        ..z = _rz;
    }
    final a = _uno(Accion.values, d[3], Accion.libre);
    if (a != r.accion) {
      final cayo = (a == Accion.caido || a == Accion.ko) && r.enPie, subio = r.accion == Accion.caido && a != Accion.ko;
      r
        ..accion = a
        ..tAccion = 0;
      if (!r.enPie || a == Accion.aturdido) r.golpe = null;
      if (cayo) c.sucesos.add(const Suceso('cae'));
      if (subio) c.sucesos.add(const Suceso('sube'));
    }
    final agarra = d.length > 20 && d[20] == 1, agotado = d.length > 21 ? d[21] / 10 : 0.0;
    if (agarra && !r.agarra) c.sucesos.add(const Suceso('agarra', aMi: true));
    if (agotado > 0 && r.agotado <= 0) c.sucesos.add(const Suceso('agotado'));
    // Haciendo sombras pega una esquiva con otra: cada una empieza de nuevo.
    final esquivas = d.length > 25 ? d[25] : r.esquivas;
    if (a == Accion.esquiva && esquivas != r.esquivas) r.tAccion = 0;
    r
      ..esquivas = esquivas
      ..sombra = d.length > 24 && d[24] == 1;
    if (d.length > 28 && d[28] == 0 && r.habilidadLista) {
      r.habilidadLista = false;
      c.sucesos.add(Suceso('habilidad', habilidad: r.habilidad));
    }
    r.guardiaBaja = d.length > 22 && d[22] == 1;
    final heridas = d.length > 23 ? d[23] & 7 : 0;
    for (final cual in const [heridaFrente, heridaOjo, heridaVientre]) {
      if (heridas & cual != 0 && r.heridas & cual == 0) c.sucesos.add(Suceso('herida', numero: cual));
    }
    final sangra = d.length > 29 ? d[29] : 0;
    r
      ..heridas = heridas
      ..cerradas = heridas
      ..ponerSangre(sangra & 1 != 0, sangra & 2 != 0);
    r
      ..agarro = agarra
      ..agotado = agotado;
    if (d[9] > r.conteo && a == Accion.caido) c.sucesos.add(Suceso('conteo', numero: d[9]));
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
    final f = _uno(Fase.values, d[11], Fase.pelea);
    if (!c.anfitrion && f != Fase.fin) {
      // El reloj es el del anfitrión; si solo difiere un poco, no se toca.
      final t = d[13] / 1000;
      if (f != c.fase || d[12] != c.asalto || (t - c.restante).abs() > .4) c.cambiarFase(f, d[12], t);
    }
    if (f == Fase.fin && c.fase != Fase.fin) {
      // El otro ya terminó: aquí es el mismo final, visto del otro lado.
      final suyo = _uno(Final.values, d[14], Final.ninguno);
      final (mio, porque) = switch (suyo) {
        Final.gana => (Final.pierde, c.yo.enPie ? 'Decisión de los jueces' : 'Nocaut'),
        Final.pierde => (Final.gana, a == Accion.ko ? (r.conteo >= 10 ? 'Nocaut' : 'Nocaut técnico') : 'Decisión de los jueces'),
        _ => (Final.empate, 'Decisión de los jueces'),
      };
      c.terminar(mio, porque);
    }
  }

  Future<void> cerrar() async {
    if (_cerrado) return;
    _cerrado = true;
    await _sub.cancel();
    await canal.salir();
  }
}
