// Tres teléfonos con una red mala (retrasos, trancones y cortes): lo que cada uno ve de los otros tiene que ser
// lo que de verdad está pasando. Se mide cuánto dura cada diferencia: con la red lenta siempre hay un atraso,
// pero ninguna se puede quedar para siempre.
import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/conexion.dart';
import 'package:iguana/boxeo/peleadores.dart';

class Red {
  Red(this.azar, {this.trancones = true, this.pierde = 0, this.demora = .07});
  final Random azar;
  final bool trancones;

  /// Qué parte de los avisos de objetos se pierde, y cuánto tarda en llegar lo que se manda (s).
  final double pierde, demora;
  final canales = <Canal>[];
  double ahora = 0;

  void pasar(double dt) {
    ahora += dt;
    for (final c in canales) {
      // De vez en cuando, lo que manda un teléfono se tranca un buen rato, y después llega todo junto.
      if (trancones && ahora > c._libre && azar.nextDouble() < dt / 14) c._libre = ahora + .4 + 2.2 * azar.nextDouble();
      while (c._viaje.isNotEmpty && c._viaje.first.$1 <= ahora) {
        c._llega.add(c._viaje.removeAt(0).$2);
      }
    }
  }
}

class Canal implements CanalBoxeo {
  Canal(this.red, this.puesto) {
    red.canales.add(this);
  }
  final Red red;
  final int puesto;
  final _llega = StreamController<Mensaje>.broadcast(sync: true);
  final _viaje = <(double, Mensaje)>[];
  final _ultimo = <int, double>{};
  double _libre = 0;
  bool mudo = false;

  void manda(Mensaje Function(int de) m) {
    if (mudo) return;
    final sale = max(red.ahora, _libre);
    for (final c in red.canales) {
      if (identical(c, this)) continue;
      // En orden lo de cada quien; entre uno y otro, no.
      final t = max(sale + red.demora + .12 * red.azar.nextDouble(), c._ultimo[puesto] ?? 0);
      c._ultimo[puesto] = t;
      final i = c._viaje.indexWhere((v) => v.$1 > t);
      c._viaje.insert(i < 0 ? c._viaje.length : i, (t, m(puesto)));
    }
  }

  @override
  Stream<Mensaje> get mensajes => _llega.stream;
  @override
  int? get hora => null;
  @override
  void estado(List<int> d) => manda((de) => MensajeEstado(d, de));
  @override
  void golpe(List<int> d) {
    if (d[2] >= 100 && red.azar.nextDouble() < red.pierde) return;
    manda((de) => MensajeGolpe(d, de));
  }
  @override
  void resultado(List<int> d) => manda((de) => MensajeResultado(d, de));
  @override
  Future<void> salir() async => manda(MensajeSeFue.new);
}

/// La pelea en los tres teléfonos.
class Mesa {
  Mesa(int semilla, {bool fabrica = false, bool jaula = false, bool vacio = false, bool casa = false, bool trancones = true, double pierde = 0, double demora = .07, this.n = 3}) : red = Red(Random(semilla), trancones: trancones, pierde: pierde, demora: demora) {
    final ps = [peleadores[0], peleadores[1], peleadores[4]];
    for (var i = 0; i < n; i++) {
      final otros = [for (var k = 0; k < n; k++) if (k != i) ps[k]];
      final c = Combate(mio: ps[i], suyo: otros[0], mas: [...otros.skip(1)], anfitrion: i == 0, puesto: i, remoto: true, jaula: jaula, vacio: vacio, fabrica: fabrica, casa: casa, correr: true, semilla: semilla * 7 + i, objetos: Objetos(semilla));
      cs.add(c);
      canales.add(Canal(red, i));
      es.add(Enlace(c, canales[i]));
      ms.add(Maquina(c, quien: c.yo, nivel: .7));
    }
  }
  final int n;
  final Red red;
  final cs = <Combate>[], canales = <Canal>[], es = <Enlace>[], ms = <Maquina>[];
  double t = 0;

  void paso({bool maquinas = true, void Function()? antes}) {
    const dt = 1 / 60;
    t += dt;
    antes?.call();
    for (var i = 0; i < n; i++) {
      if (maquinas) ms[i].paso(dt);
      if (!es[i].listo && cs[i].fase == Fase.presentacion) cs[i].restante = segundosPresentacion;
      cs[i].paso(dt);
      cs[i].sucesos.clear();
      es[i].cuadro(dt);
    }
    red.pasar(dt);
  }

  void corre(double s, {bool maquinas = false, void Function()? antes}) {
    for (final fin = t + s; t < fin;) {
      paso(maquinas: maquinas, antes: antes);
    }
  }

  void cerrar() {
    for (final e in es) {
      unawaited(e.cerrar());
    }
  }
}

/// Cuánto lleva cada diferencia sin arreglarse, y lo más que duró cada clase.
class Diferencias {
  final _va = <String, double>{}, peor = <String, double>{};
  final donde = <String, String>{};

  void mira(String clase, String cual, bool distinto, double dt, String Function() que) {
    final k = '$clase $cual', v = _va[k] = distinto ? (_va[k] ?? 0) + dt : 0;
    if (v > (peor[clase] ?? 0)) {
      peor[clase] = v;
      donde[clase] = '$cual: ${que()}';
    }
  }
}

/// Un arma que ya se rompió, o que se quedó sin salir de su caja: para quien juega es lo mismo, no está. Si sale después,
/// [CombateObjetos.leerTabla] la repone.
bool noEsta(Objeto o) => !o.caja && (o.sitio == Sitio.roto || o.sitio == Sitio.guardado);

/// Peleas completas en [lugar] de a [n], con la red mala: ninguna diferencia dura mucho.
void igualesEn(String lugar, int n, {List<int>? semillas}) {
    test('en $lugar de a $n, con la red mala, todos ven lo mismo: dónde está cada uno y qué lleva', () {
      final d = Diferencias();
      for (final s in semillas ?? [for (var k = 0; k < (n == 3 ? 4 : 2); k++) k]) {
        final m = Mesa(n == 3 ? s : s * 3, n: n, fabrica: lugar == 'fabrica', jaula: lugar == 'jaula', vacio: lugar == 'vacio', casa: lugar == 'casa', pierde: s.isOdd ? .06 : 0, demora: s >= 2 ? .45 : .07);
        var corte = 20.0;
        // En La Casa se camina largo: se compara con por dónde pasó de verdad hace un momento (lo que tarda la red).
        final pasos = [for (var k = 0; k < n; k++) <(double, double, double)>[]];
        while (m.t < 600 && m.cs.any((c) => c.fase != Fase.fin)) {
          m.paso();
          // A uno se le cae la red un instante: a los demás les llega que se fue, y él sigue peleando.
          if (n == 3 && m.t > corte) {
            corte += 45;
            m.canales[m.red.azar.nextInt(3)].manda(MensajeSeFue.new);
          }
          final pelea = m.cs.every((c) => c.fase == Fase.pelea);
          for (final (k, l) in pasos.indexed) {
            final y = m.cs[k].yo;
            l.add((y.x, y.alto, y.z));
            if (l.length > (lugar == 'casa' ? 90 : 1)) l.removeAt(0);
          }
          for (final (i, c) in m.cs.indexed) {
            for (final b in c.otros) {
              final y = m.cs[b.puesto].yo, q = 's$s, $i ve a ${b.puesto}';
              final sirve = pelea && !b.fuera && !y.fuera && !y.cayendo && !b.cayendo;
              String di() => 't ${m.t.toStringAsFixed(1)}, aquí (${b.x.toStringAsFixed(2)}, ${b.alto.toStringAsFixed(2)}, ${b.z.toStringAsFixed(2)}) ${b.accion.name} lleva ${b.lleva?.id}; de verdad (${y.x.toStringAsFixed(2)}, ${y.alto.toStringAsFixed(2)}, ${y.z.toStringAsFixed(2)}) ${y.accion.name} lleva ${y.lleva?.id}';
              d
                ..mira('altura', q, sirve && y.accion != Accion.trepado && pasos[b.puesto].every((v) => (b.alto - v.$2).abs() > .15), 1 / 60, di)
                ..mira('sitio', q, sirve && pasos[b.puesto].every((v) => sqrt(pow(b.x - v.$1, 2) + pow(b.z - v.$3, 2)) > .8), 1 / 60, di)
                ..mira('lleva', q, sirve && b.lleva?.id != y.lleva?.id, 1 / 60, di)
                ..mira('fuera', q, pelea && b.fuera != y.fuera, 1 / 60, di);
            }
            if (i == 0) continue;
            for (final o in c.objetos!.lista) {
              final h = m.cs[0].objetos!.por(o.id)!;
              d.mira('objeto', 's$s, $i, ${o.id}', pelea && !c.yo.fuera && o.sitio != h.sitio && !(noEsta(o) && noEsta(h)), 1 / 60, () => 't ${m.t.toStringAsFixed(1)} ${o.sitio.name} y en el anfitrión ${h.sitio.name}');
            }
          }
        }
        m.cerrar();
      }
      for (final e in d.peor.entries) {
        // ignore: avoid_print
        print('$lugar de a $n ${e.key}: ${e.value.toStringAsFixed(1)} s. ${d.donde[e.key]}');
      }
      for (final e in d.peor.entries) {
        // Con avisos perdidos, un objeto se corrige en dos pasos: primero quien reparte y después el otro.
        expect(e.value, lessThan(e.key == 'objeto' ? 12 : 7), reason: '${e.key}: ${d.donde[e.key]}');
      }
    }, timeout: const Timeout(Duration(minutes: 4)));
}

void main() {
  for (final l in ['calle', 'jaula', 'vacio', 'fabrica']) {
    for (final n in [2, 3]) {
      igualesEn(l, n);
    }
  }

  // Los cuatro fallos que se vieron jugando de a tres.

  Mesa lista({bool fabrica = false, double demora = .07}) {
    final m = Mesa(5, fabrica: fabrica, trancones: false, demora: demora)..corre(segundosPresentacion + 2.5);
    expect(m.cs.map((c) => c.fase), everyElement(Fase.pelea));
    return m;
  }

  void lleva(Mesa m, int quien, int? id) {
    for (final (i, c) in m.cs.indexed) {
      expect(c.todos[quien].lleva?.id, id, reason: 'lo que lleva $quien, visto en $i');
      expect(c.todos.where((b) => b.lleva != null).length, id == null ? 0 : 1, reason: 'uno solo la tiene, en $i');
    }
  }

  /// Pone a [quien] al lado de una caja, y a los demás lejos.
  Objeto junto(Mesa m, int quien) {
    final c = m.cs[quien], o = c.objetos!.enPiso.firstWhere((o) => o.caja && !c.objetos!.tapada(o));
    void quieto() {
      c.yo
        ..x = o.x * .72
        ..z = o.z * .72;
      for (final (i, k) in m.cs.indexed) {
        if (i != quien) {
          k.yo
            ..x = -o.x * .6 + i * .8 - .8
            ..z = -o.z * .6;
        }
      }
    }

    m.corre(1.5, antes: quieto);
    return o;
  }

  test('con la red muy lenta, la caja que pidió la recibe: no la ven los demás en unas manos vacías', () {
    final m = lista(demora: 1.0);
    final o = junto(m, 1), c = m.cs[1];
    expect(c.agarrar(c.yo), isTrue);
    m.corre(4);
    lleva(m, 1, o.id);
    m.cerrar();
  });

  test('si los demás le ven una caja que no tiene, se corrige y se puede volver a agarrar', () {
    final m = lista();
    final o = junto(m, 1), c = m.cs[1];
    for (final i in [0, 2]) {
      final k = m.cs[i], suya = k.objetos!.por(o.id)!..sitio = Sitio.mano;
      k.todos[1].lleva = suya..t = 0;
    }
    m.corre(9);
    lleva(m, 1, null);
    for (final k in m.cs) {
      expect(k.objetos!.por(o.id)!.sitio, Sitio.piso);
    }
    final otra = junto(m, 1);
    expect(c.agarrar(c.yo), isTrue);
    m.corre(2);
    lleva(m, 1, otra.id);
    m.cerrar();
  });

  test('si en un teléfono la tiene otro, manda el de quien de verdad la lleva', () {
    final m = lista();
    final o = junto(m, 1), c = m.cs[1];
    c.agarrar(c.yo);
    m.corre(2);
    lleva(m, 1, o.id);
    final k = m.cs[2];
    k.todos[0].lleva = k.todos[1].lleva;
    k.todos[1].lleva = null;
    m.corre(6);
    lleva(m, 1, o.id);
    // Y si dos creen tener la misma, queda en una sola mano.
    m.cs[2].yo.lleva = m.cs[2].objetos!.por(o.id);
    m.corre(10);
    lleva(m, 1, o.id);
    m.cerrar();
  });

  test('en el segundo piso de La Fábrica, al que está al lado se le ve al lado, aunque se pierda cómo llegó', () {
    final m = lista(fabrica: true);
    // Aparece arriba de golpe: es lo que se ve cuando la red se tranca mientras sube.
    for (final i in [0, 1]) {
      m.cs[i].yo
        ..x = xPlataforma - .5 + i
        ..z = zCadenas
        ..alto = pisoAlto;
    }
    m.corre(3);
    for (final (i, j) in [(0, 1), (1, 0), (2, 0), (2, 1)]) {
      expect(m.cs[i].todos[j].alto, closeTo(pisoAlto, .03), reason: '$i ve a $j');
      expect(m.cs[i].arriba(m.cs[i].todos[j]), isTrue);
    }
    // Y le llegan los golpes.
    final antes = m.cs[1].yo.cabeza;
    m.corre(3, antes: () {
      final c = m.cs[0];
      c.mover(c.yo, c.distancia > .75 ? 1 : 0, 0);
      if (c.distancia < .85) c.lanzar(c.yo, Golpe.recto);
    });
    expect(m.cs[1].yo.cabeza, lessThan(antes));
    m.cerrar();
  });

  test('a uno se le cae la red un rato: vuelve a la pelea en todos los teléfonos; el que se va, no', () {
    final m = lista();
    m.canales[0].manda(MensajeSeFue.new);
    m.corre(2);
    for (final (i, c) in m.cs.indexed) {
      expect(c.todos.where((b) => b.fuera || b.desconectado), isEmpty, reason: 'en $i');
      expect(c.anfitrion, i == 0, reason: 'un solo teléfono lleva el reloj y reparte');
      expect(c.todos.every((b) => b.enPie), isTrue);
    }
    m.canales[1].manda(MensajeSeFue.new);
    m.canales[1].mudo = true;
    m.corre(3);
    expect(m.cs[0].todos[1].fuera, isTrue);
    expect(m.cs[2].todos[1].fuera, isTrue);
    m.cerrar();
  });
}
