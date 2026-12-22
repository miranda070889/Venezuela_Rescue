// En línea con la red lenta: a quien pega, la barra del otro le baja enseguida, pero el daño lo sigue
// decidiendo el teléfono de quien lo recibe.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/conexion.dart';
import 'package:iguana/boxeo/peleadores.dart';

/// Un lado de la red: lo que sale tarda [retardo] segundos, y llega en orden.
class CanalLento implements CanalBoxeo {
  CanalLento(this.retardo);
  final double retardo;
  late final CanalLento otro;
  final _llega = StreamController<Mensaje>.broadcast(sync: true);
  final _viaje = <(double, Mensaje)>[];
  double ahora = 0;

  /// Lo que se manda se pierde (los avisos; el estado no).
  bool pierde = false;

  void pasar(double dt) {
    ahora += dt;
    while (_viaje.isNotEmpty && _viaje.first.$1 <= ahora) {
      otro._llega.add(_viaje.removeAt(0).$2);
    }
  }

  @override
  Stream<Mensaje> get mensajes => _llega.stream;
  @override
  int? get hora => (ahora * 1000).round() + 5000;
  @override
  void estado(List<int> d) => _viaje.add((ahora + retardo, MensajeEstado(d)));
  @override
  void golpe(List<int> d) => _viaje.add((ahora + retardo, MensajeGolpe(d)));
  @override
  void resultado(List<int> d) {
    if (!pierde) _viaje.add((ahora + retardo, MensajeResultado(d)));
  }

  @override
  Future<void> salir() async {}
}

void main() {
  final jose = peleadorDe('joseluis'), yovanny = peleadorDe('yovanny');

  late Combate a, b;
  late Enlace ea, eb;
  late CanalLento ca, cb;

  void corre(double s, [void Function()? f]) {
    for (var t = 0.0; t < s; t += 1 / 60) {
      f?.call();
      a.paso(1 / 60);
      ea.cuadro(1 / 60);
      b.paso(1 / 60);
      eb.cuadro(1 / 60);
      a.sucesos.clear();
      b.sucesos.clear();
      ca.pasar(1 / 60);
      cb.pasar(1 / 60);
    }
  }

  /// Los dos en la pelea, a distancia de pegarse, con la red tardando [retardo] de ida y otro de vuelta.
  void empezar(double retardo) {
    ca = CanalLento(retardo);
    cb = CanalLento(retardo);
    ca.otro = cb;
    cb.otro = ca;
    a = Combate(mio: jose, suyo: yovanny, anfitrion: true, remoto: true, semilla: 3);
    b = Combate(mio: yovanny, suyo: jose, anfitrion: false, remoto: true, semilla: 4);
    ea = Enlace(a, ca);
    eb = Enlace(b, cb);
    corre(segundosPresentacion + 1.5);
    expect((a.fase, b.fase), (Fase.pelea, Fase.pelea));
    corre(2.5, () {
      a.mover(a.yo, a.distancia > .8 ? 1 : 0, 0);
      b.mover(b.yo, 0, 0);
    });
    a.mover(a.yo, 0, 0);
    corre(1);
  }

  tearDown(() {
    unawaited(ea.cerrar());
    unawaited(eb.cerrar());
  });

  test('un golpe limpio: la barra baja al caer el golpe, y la vida de verdad la dice el otro teléfono', () {
    empezar(.30);
    a.lanzar(a.yo, Golpe.recto);
    // El golpe ya cayó en el teléfono de quien pega; al otro apenas le está llegando el aviso.
    corre(.28);
    expect(a.yo.resuelto, isTrue);
    expect(b.yo.cabeza, 100, reason: 'el que recibe todavía no ha decidido nada');
    expect(a.rival.cabeza, 100, reason: 'la vida de verdad no la toca quien pega');
    final vista = a.rival.cabezaVista;
    expect(vista, lessThan(98.5), reason: 'pero la barra ya bajó');
    // Llega la respuesta: queda lo que dijo el otro teléfono, que es lo mismo que se adelantó.
    corre(1.2);
    expect(b.yo.cabeza, lessThan(98.5));
    expect(a.rival.cabeza, closeTo(b.yo.cabeza, .11));
    expect(a.rival.cabezaVista, a.rival.cabeza);
    expect(vista, closeTo(b.yo.cabeza, .15), reason: 'lo adelantado era lo que de verdad le quitó');
    expect(a.yo.conectados, 1);
  });

  test('si el otro lo tapó a tiempo, la barra vuelve a lo que diga su teléfono', () {
    empezar(.30);
    a.lanzar(a.yo, Golpe.recto);
    // En su teléfono el golpe todavía viene: se tapa.
    corre(.28, () => b.bloquear(b.yo, true));
    expect(a.rival.cabezaVista, lessThan(98.5), reason: 'a quien pega le pareció limpio');
    corre(1.2, () => b.bloquear(b.yo, true));
    expect(b.yo.cabeza, 100, reason: 'decide quien lo recibe: lo tapó');
    expect((a.rival.cabeza, a.rival.cabezaVista), (100, 100));
    expect(a.yo.conectados, 0);
  });

  test('varios seguidos no se cuentan dos veces mientras llegan las respuestas', () {
    empezar(.25);
    var peor = 100.0;
    corre(2.2, () {
      if (a.yo.lanzados < 3) a.lanzar(a.yo, Golpe.jab);
      // Nunca se ve por debajo de lo que va a quedar de verdad.
      if (a.rival.cabezaVista < peor) peor = a.rival.cabezaVista;
    });
    expect(a.yo.lanzados, 3);
    expect(b.yo.cabeza, lessThan(99));
    expect(a.rival.cabezaVista, closeTo(b.yo.cabeza, .11));
    expect(peor, greaterThan(b.yo.cabeza - .3), reason: 'la barra no baja de más y vuelve a subir');
  });

  test('si la respuesta se pierde, lo adelantado no se queda para siempre', () {
    empezar(.10);
    cb.pierde = true;
    a.lanzar(a.yo, Golpe.recto);
    corre(segundosPrevisto + 1);
    expect(a.rival.cabezaVista, a.rival.cabeza);
    expect(a.rival.cabeza, closeTo(b.yo.cabeza, .11));
  });

  test('con el estado viaja la hora: cada teléfono sabe cuánto tarda la red', () {
    empezar(.20);
    expect(ea.retraso, closeTo(200, 25));
    expect(eb.retraso, closeTo(200, 25));
  });
}
