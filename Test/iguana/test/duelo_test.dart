// Las salas donde se encuentran dos jugadores, con la red en memoria (sin Firebase).
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/duelo.dart';

const ana = Jugador(uid: 'a', nombre: 'Ana', sexo: 'f', puesto: ['policia']);
const beto = Jugador(uid: 'b', nombre: 'Beto', sexo: 'm', puesto: []);

void main() {
  test('sin códigos: el segundo que busca entra a la sala del primero', () async {
    final s = ServidorLocal();
    final ra = RedLocal(s, 'a'), rb = RedLocal(s, 'b'), rc = RedLocal(s, 'c');
    final a = await ra.buscarSala(1, ana);
    expect(a.rival, isNull);
    final llega = ra.esperarRival(1, a.sala).first;
    final b = await rb.buscarSala(1, beto);
    expect((b.sala, b.rival?.uid), (a.sala, 'a'));
    expect((await llega).nombre, 'Beto');
    // Ya están los dos: el tercero no entra ahí, abre otra sala.
    final c = await rc.buscarSala(1, const Jugador(uid: 'c', nombre: 'Caro', sexo: 'f', puesto: []));
    expect(c.rival, isNull);
    expect(c.sala, isNot(a.sala));
    // Cancelar la quita.
    await rc.cancelarSala(1, c.sala);
    expect(s.salas, isEmpty);
  });

  test('unirse a una sala: el primer intento de Firebase llega vacío y no se abandona', () {
    final vacio = unirseASala(null, beto);
    expect((vacio.cambio.aborted, vacio.rival), (false, null));
    final sala = {'estado': 'espera', 'a': ana.aMapa()};
    final entra = unirseASala(sala, beto);
    expect((entra.cambio.aborted, entra.rival?.uid), (false, 'a'));
    expect((entra.cambio.value as Map)['estado'], 'lista');
    expect(unirseASala(sala, ana).cambio.aborted, isTrue, reason: 'su propia sala');
    expect(unirseASala(entra.cambio.value, beto).cambio.aborted, isTrue, reason: 'ya está llena');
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
    expect(unirseASala(muerta, beto, ahora: ahora).cambio.aborted, isTrue);
    expect(unirseATrio(muerta, beto, ahora: ahora).cambio.aborted, isTrue);
    // Entra de segundo, y el tercero completa la sala.
    final dos = unirseATrio(viva, beto, ahora: ahora);
    expect(dos.puesto, 1);
    final tres = unirseATrio(dos.cambio.value, caro, ahora: ahora + 1000);
    expect((tres.puesto, (tres.cambio.value as Map)['estado']), (2, 'lista'));
    // Si el segundo dejó de dar señales, el que llega toma su puesto en vez de pelear con un fantasma.
    final llega = unirseATrio({...(dos.cambio.value as Map), 'ta': ahora + caducaSala}, caro, ahora: ahora + caducaSala + 2000);
    expect((llega.puesto, ((llega.cambio.value as Map)['b'] as Map)['uid'], (llega.cambio.value as Map)['estado']), (1, 'c', 'espera'));
    // El dueño avisa que sigue ahí, y de paso saca al segundo que calló.
    final late = latirSala({...(dos.cambio.value as Map)}, ana, 0, ahora + caducaSala + 2000);
    expect(((late.value as Map)['ta'], (late.value as Map).containsKey('b')), (ahora + caducaSala + 2000, false));
    expect(latirSala(viva, beto, 0, ahora).aborted, isTrue, reason: 'no es su sala');
    // Una sala llena que nadie borró también caduca.
    expect(salaVencida({...viva, 'estado': 'lista', 'llena': ahora}, ahora + caducaSala + 1), isTrue);
  });
}
