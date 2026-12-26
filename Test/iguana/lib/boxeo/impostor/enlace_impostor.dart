part of '../conexion.dart';

/// El enlace del Impostor. Viaja lo mismo que en las otras peleas, con dos añadidos:
/// - delante de cada estado, cuántos números son del Impostor y esos números (ver [CombateImpostor.foto]): solo los pone
///   quien lleva la partida, en uno de cada seis estados o apenas cambia algo;
/// - por el canal de los golpes, los avisos: [ms, 0, 300 + qué, a, b, c].
class EnlaceImpostor extends Enlace {
  EnlaceImpostor(CombateImpostor super.c, super.canal);
  CombateImpostor get i => c as CombateImpostor;

  static const _aviso = 300, _pasoLejos = 1 / 5;
  int _turnoFoto = 0;

  @override
  List<int> _estado() {
    final foto = c.anfitrion && (i.cambio || c.fase == Fase.fin || _turnoFoto++ % 6 == 0) ? i.foto() : const <int>[];
    i.cambio = false;
    return [foto.length, ...foto, ...super._estado()];
  }

  /// Sin nadie cerca basta con decir menos veces dónde está: son hasta seis, y cada estado les llega a los otros cinco.
  bool get _solo => !c.yo.fuera && c.otros.every((o) => o.fuera || (pow(o.x - c.yo.x, 2) + pow(o.z - c.yo.z, 2) + pow(3 * (o.alto - c.yo.alto), 2)) > 64) || c.yo.fuera;

  @override
  void cuadro(double dt) {
    if (_cerrado) return;
    if (i.cambio && c.anfitrion) _falta = 0;
    super.cuadro(dt);
    if (_falta == Enlace.paso && _solo) _falta = _pasoLejos;
    for (final a in i.avisosPorMandar) {
      canal.golpe([_ms, 0, _aviso + a.que.index, a.a, a.b, a.c]);
    }
    i.avisosPorMandar.clear();
  }

  @override
  void recibir(Mensaje m) {
    final o = _de(m.de);
    if (o == null) return;
    switch (m) {
      case MensajeEstado(:final datos):
        final n = datos.isEmpty ? -1 : datos.first;
        if (n < 0 || datos.length < n + 1 + 19) return;
        final foto = datos.sublist(1, n + 1), estado = datos.sublist(n + 1);
        final manda = identical(c.todos.where((b) => !b.desconectado).firstOrNull, o.b) && !c.anfitrion;
        if (estado[11] == Fase.fin.index) {
          // Terminó en su teléfono: cómo, lo dice la foto. Si no trae, es que se fue.
          o.silencio = 0;
          if (manda) i.leerFoto(foto);
          return;
        }
        super.recibir(MensajeEstado(estado, m.de));
        if (manda && foto.isNotEmpty) i.leerFoto(foto);
      case MensajeGolpe(:final datos) when datos.length >= 6 && datos[2] >= _aviso:
        final que = datos[2] - _aviso;
        if (que < QueAviso.values.length) i.aviso((que: QueAviso.values[que], a: datos[3], b: datos[4], c: datos[5]), o.b);
      default:
        super.recibir(m);
    }
  }
}
