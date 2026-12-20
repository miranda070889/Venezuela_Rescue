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
}
