// Las salas donde se encuentran los jugadores, con la red en memoria (sin Firebase): lenta, y con cortes.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/duelo.dart';

const ana = Jugador(uid: 'a', nombre: 'Ana', sexo: 'f', puesto: ['policia']);
const beto = Jugador(uid: 'b', nombre: 'Beto', sexo: 'm', puesto: []);

/// Un teléfono buscando pelea.
class Tel {
  Tel(ServidorLocal s, this.uid) : red = RedLocal(s, uid);
  final String uid;
  final RedLocal red;
  Reunion? r;
  int enSala = 0, otra = 0;
  bool volvio = false;
  final _cancela = Completer<void>();

  void busca({int cupo = 2, int version = 13, int mision = 1, List<int> viejas = const []}) => unawaited(
    red.buscar(mision, Jugador(uid: uid, nombre: uid, sexo: 'm', puesto: const []), _cancela.future, cupo: cupo, version: version, viejas: viejas, alContar: (n) => enSala = n, alOtraVersion: (n) => otra = n).then((x) {
      r = x;
      volvio = true;
    }),
  );
  void cancela() => _cancela.complete();
}

/// Todos en la misma sala, cada uno en su puesto y viendo a los mismos.
void juntos(List<Tel> ts) {
  for (final t in ts) {
    expect(t.r, isNotNull, reason: '${t.uid} se quedó afuera');
    expect(t.r!.sala, ts.first.r!.sala);
    expect(t.r!.jugadores.map((j) => j.uid), ts.first.r!.jugadores.map((j) => j.uid));
    expect(t.r!.jugadores[t.r!.puesto].uid, t.uid);
  }
}

void main() {
  /// Un servidor cuyo reloj avanza con el de la prueba.
  ServidorLocal servidor(WidgetTester t, {int ms = 80}) {
    final desde = t.binding.clock.now();
    return ServidorLocal(retardo: Duration(milliseconds: ms))..hora = () => 1000000 + t.binding.clock.now().difference(desde).inMilliseconds;
  }

  Future<void> pasa(WidgetTester t, double seg) async {
    for (var i = 0; i < seg * 20; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  for (final cupo in [2, 3]) {
    testWidgets('de a $cupo: entren cuando entren, terminan todos en la misma sala', (t) async {
      // A la vez, casi a la vez, y uno mucho después; con la red rápida y lenta.
      for (final ms in [0, 80, 400]) {
        for (final espera in [0.0, .05, .1, .2, .4, .8, 1.5, 40.0]) {
          final s = servidor(t, ms: ms), ts = [for (var i = 0; i < cupo; i++) Tel(s, 'j$i')];
          for (final x in ts) {
            x.busca(cupo: cupo);
            if (espera > 0) await pasa(t, espera);
          }
          await pasa(t, 25);
          juntos(ts);
        }
      }
    });

    testWidgets('de a $cupo: al que espera se le corta la red y vuelve: no se queda en una sala que ya no existe', (t) async {
      for (final corte in [1.0, 8.0, 40.0]) {
        final s = servidor(t), ts = [for (var i = 0; i < cupo; i++) Tel(s, 'j$i')];
        for (final x in ts.take(cupo - 1)) {
          x.busca(cupo: cupo);
          await pasa(t, 2);
        }
        ts.first.red.cortar();
        await pasa(t, corte);
        ts.first.red.volver();
        await pasa(t, 20);
        expect(ts.first.volvio, isFalse, reason: 'sigue esperando');
        ts.last.busca(cupo: cupo);
        await pasa(t, 30);
        juntos(ts);
      }
    });

    testWidgets('de a $cupo: con otra versión no se juntan, pero se les avisa', (t) async {
      final s = servidor(t), a = Tel(s, 'a'), b = Tel(s, 'b');
      a.busca(cupo: cupo);
      await pasa(t, 1);
      b.busca(cupo: cupo, version: 14);
      await pasa(t, 10);
      expect((a.volvio, b.volvio, a.otra, b.otra), (false, false, 1, -1));
      b.cancela();
      await pasa(t, 10);
      expect((a.otra, b.volvio, b.r), (0, true, null));
      // Uno de cuando la versión era el número de la sala.
      final c = Tel(s, 'c')..busca(mision: 99, version: 0);
      final d = Tel(s, 'd')..busca(cupo: cupo, version: 15, viejas: [99]);
      await pasa(t, 10);
      expect((c.volvio, d.otra), (false, -1));
      for (final x in [a, c, d]) {
        x.cancela();
      }
      await pasa(t, 5);
      expect(s.salas, isEmpty);
    });
  }

  testWidgets('cuatro que buscan a la vez pelean de a dos, y al quinto no lo mete nadie en una sala llena', (t) async {
    final s = servidor(t), ts = [for (var i = 0; i < 5; i++) Tel(s, 'j$i')..busca()];
    await pasa(t, 40);
    final con = ts.where((x) => x.r != null).toList();
    expect(con, hasLength(4));
    for (final x in con) {
      juntos(con.where((y) => y.r!.sala == x.r!.sala).toList());
      expect(con.where((y) => y.r!.sala == x.r!.sala), hasLength(2));
    }
    ts.firstWhere((x) => x.r == null).cancela();
    await pasa(t, 5);
  });

  testWidgets('sin red al empezar se sabe enseguida', (t) async {
    final red = RedLocal(servidor(t), 'a')..cortar();
    Object? error;
    unawaited(red.buscar(1, ana, Completer<void>().future).then<void>((_) {}, onError: (Object e) => error = e));
    await pasa(t, 3);
    expect(error, isNotNull);
  });

  test('entrar a una sala: el primer intento de Firebase llega vacío y no se abandona', () {
    final vacio = unirse(null, beto);
    expect((vacio.cambio.aborted, vacio.puesto), (false, 0));
    final sala = {'estado': 'espera', 'version': 13, 'a': ana.aMapa()};
    final entra = unirse(sala, beto, version: 13);
    expect((entra.cambio.aborted, entra.puesto), (false, 1));
    expect((entra.cambio.value as Map)['estado'], 'lista');
    expect(unirse(sala, beto, version: 12).cambio.aborted, isTrue, reason: 'otra versión');
    expect(unirse(sala, ana, version: 13).cambio.aborted, isTrue, reason: 'su propia sala');
    expect(unirse(entra.cambio.value, beto, version: 13).cambio.aborted, isTrue, reason: 'ya está llena');
  });
  test('salir de una sala la borra de verdad, aunque Firebase llame primero con null', () {
    final sala = {'estado': 'espera', 'ta': 1000, 'a': ana.aMapa(), 'b': beto.aMapa(), 'tb': 1000};
    // Antes se abandonaba aquí, y la sala quedaba para siempre con gente que ya se había ido.
    expect(dejarSala(null, ana, 0).aborted, isFalse);
    final dueno = dejarSala(sala, ana, 0);
    expect((dueno.aborted, dueno.value), (false, null));
    final segundo = dejarSala(sala, beto, 1);
    expect(segundo.aborted, isFalse);
    expect((segundo.value as Map).containsKey('b'), isFalse);
    expect((segundo.value as Map)['a'], isNotNull);
    expect(dejarSala(sala, beto, 0).aborted, isTrue, reason: 'no es suya');
    expect(dejarSala({...sala, 'estado': 'lista'}, ana, 0).aborted, isTrue, reason: 'ya empezó');
  });

  test('a una sala cuyo dueño ya no da señales no entra nadie, y el segundo que calla pierde el puesto', () {
    const caro = Jugador(uid: 'c', nombre: 'Caro', sexo: 'f', puesto: []);
    const ahora = 100000;
    final viva = {'estado': 'espera', 'ta': ahora - 5000, 'a': ana.aMapa()};
    final muerta = {...viva, 'ta': ahora - caducaSala - 1};
    expect((salaVencida(viva, ahora), salaVencida(muerta, ahora), salaVencida(null, ahora)), (false, true, true));
    expect(unirse(muerta, beto, ahora: ahora).cambio.aborted, isTrue);
    expect(unirse(muerta, beto, cupo: 3, ahora: ahora).cambio.aborted, isTrue);
    // Entra de segundo, y el tercero completa la sala.
    final dos = unirse(viva, beto, cupo: 3, ahora: ahora);
    expect(dos.puesto, 1);
    final tres = unirse(dos.cambio.value, caro, cupo: 3, ahora: ahora + 1000);
    expect((tres.puesto, (tres.cambio.value as Map)['estado']), (2, 'lista'));
    // Si el segundo dejó de dar señales, el que llega toma su puesto en vez de pelear con un fantasma.
    final llega = unirse({...(dos.cambio.value as Map), 'ta': ahora + caducaSala}, caro, cupo: 3, ahora: ahora + caducaSala + 2000);
    expect((llega.puesto, ((llega.cambio.value as Map)['b'] as Map)['uid'], (llega.cambio.value as Map)['estado']), (1, 'c', 'espera'));
    // El dueño avisa que sigue ahí, y de paso saca al segundo que calló.
    final late = latirSala({...(dos.cambio.value as Map)}, ana, 0, ahora + caducaSala + 2000);
    expect(((late.value as Map)['ta'], (late.value as Map).containsKey('b')), (ahora + caducaSala + 2000, false));
    expect(latirSala(viva, beto, 0, ahora).aborted, isTrue, reason: 'no es su sala');
    // Una sala llena que nadie borró también caduca.
    expect(salaVencida({...viva, 'estado': 'lista', 'llena': ahora}, ahora + caducaSala + 1), isTrue);
  });
}
