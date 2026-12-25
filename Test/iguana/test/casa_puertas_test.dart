// Las puertas de La Casa por la red, con tres teléfonos: la que uno mueve queda igual en los otros dos.
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/combate.dart';

import 'sincronia_test.dart' show Mesa;

void main() {
  test('abrir y cerrar se ve igual en los tres, también con la red lenta y mala', () {
    for (final (demora, pierde) in const [(.07, .0), (.45, .06)]) {
      final m = Mesa(5, n: 3, casa: true, trancones: false, demora: demora, pierde: pierde)..corre(segundosPresentacion + 2.5);
      expect(m.cs.map((c) => c.fase), everyElement(Fase.pelea));
      // Quien la mueve, al lado de ella; los otros, en la calle.
      void sitio(int quien, int puerta) {
        final p = puertasCasa[puerta];
        for (final (i, c) in m.cs.indexed) {
          final x = i == quien ? p.x1 + .55 : 8.0 + i * 2, z = i == quien ? p.cz : -4.0;
          c.yo
            ..x = x
            ..z = puerta == 2 && i == quien ? p.cz : z
            ..alto = alturaDePiso(x, z, 0);
        }
      }

      for (final (quien, puerta) in const [(1, 0), (2, 0), (0, 1), (2, 2), (1, 1), (0, 0)]) {
        m.corre(1.5, antes: () => sitio(quien, puerta));
        final c = m.cs[quien], antes = c.puertaCerrada(puerta);
        expect(c.puertaCerca(c.yo), puerta);
        expect(c.moverPuerta(c.yo), isTrue);
        m.corre(6, antes: () => sitio(quien, puerta));
        expect([for (final k in m.cs) k.puertaCerrada(puerta)], everyElement(!antes), reason: '$quien movió la $puerta, demora $demora');
        expect({for (final k in m.cs) k.cerradas}.length, 1);
      }
      m.cerrar();
    }
  });
}
