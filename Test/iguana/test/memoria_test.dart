// Cada mundo carga solo las imágenes que usa: con todas juntas un teléfono modesto se queda sin memoria.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('cada mundo carga solo lo suyo, y no le falta nada al recorrerlo', (tester) async {
    await tester.runAsync(() async {
      final pintor = Pintor();
      for (final n in [...niveles, nivel1]) {
        await pintor.prepararNivel(n);
        final mb = pintor.memoria / (1 << 20);
        pintor.faltaron = 0;
        void ver(Mundo m) => pintor.pintar(Canvas(PictureRecorder()), const Size(1600, 720), m, 1 / 60);
        for (var x = 0.0; x < n.largo; x += 150) {
          final m = Mundo(nivel: n)
            ..x = x
            ..enJefe = x > n.inicioJefe;
          ver(m);
          // Con la luz ya devuelta (mundo del apagón).
          for (final p in m.postes) {
            p
              ..listo = true
              ..luz = 1;
          }
          ver(m);
          if (n.margarita && x > n.fondoMar) ver(m..buceo = true);
          if (n.boca != null && x > n.dentro) ver(m..dentro = true);
        }
        // ignore: avoid_print
        print('mundo ${n.numero}: ${mb.round()} MB, faltaron ${pintor.faltaron}');
        expect(mb, lessThan(150));
        expect(pintor.faltaron, 0);
      }
    });
  });
}
