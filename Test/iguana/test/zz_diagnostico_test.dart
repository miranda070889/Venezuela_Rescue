// Temporal: ¿dónde deja de obedecer el volante?
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';

void main() {
  test('orillas y saltos', () {
    final porque = <String, int>{}, ejemplos = <String, List<String>>{};
    var casos = 0, sinHacerCaso = 0, enElAire = 0, rebotesMax = 0, aireMax = 0.0;
    var peorDonde = '';
    for (final e in etapas) {
      final p = Pista(e);
      // Manejando por la orilla, derecho y rápido, y se gira hacia el centro durante un segundo y medio.
      for (var s = 100.0; s < p.meta - 100; s += 37) {
        for (final lado in [-1.0, 1.0]) {
          final borde = lado > 0 ? p.en(p.bordeD, s) : p.en(p.bordeI, s);
          final a = Auto(0, p)..ponerEn(s, lado * (borde - medioAncho - .05));
          a
            ..avance = s
            ..vx = 42 * sin(a.rumbo)
            ..vz = -42 * cos(a.rumbo);
          final m = Mandos()
            ..acelera = true
            ..giro = -lado;
          final rumbo0 = a.rumbo;
          var aire = 0, rebotes = 0, antes = false, tocando = 0.0, ultimo = -100;
          for (var i = 0; i < 90; i++) {
            a.paso(m);
            if (a.enAire) aire++;
            if (a.enAire && !antes && i - ultimo < 4) rebotes++;
            if (!a.enAire && antes) ultimo = i;
            antes = a.enAire;
          }
          // Cuánto giró respecto a la carretera.
          tocando = ((a.rumbo - rumbo0) - (p.en(p.rumbo, a.s) - p.en(p.rumbo, s))) * -lado * 180 / pi;
          casos++;
          rebotesMax = max(rebotesMax, rebotes);
          if (aire > 45) enElAire++;
          if (tocando < 8) {
            sinHacerCaso++;
            final golpes = a.sucesos.where((x) => x.$1 == Suceso.golpe).length, roces = a.sucesos.where((x) => x.$1 == Suceso.roce).length;
            final i = p.muestra(s);
            final k = aire > 30 ? 'en el aire' : golpes > 0 ? 'choca' : p.curva[i].abs() > .006 ? 'curva' : roces > 3 ? 'roza' : a.fantasma > 0 ? 'repuesto' : 'otro';
            porque[k] = (porque[k] ?? 0) + 1;
            (ejemplos[k] ??= []).add('${e.nombre} s=${s.round()} lado $lado giro ${tocando.toStringAsFixed(1)} aire $aire sup ${a.sup.name} d ${a.d.toStringAsFixed(1)} v ${(a.rapidez * 3.6).round()} saltos ${p.y[i] - p.y[i + 8]}');
          }
          if (aire / 60 > aireMax) {
            aireMax = aire / 60;
            peorDonde = '${e.nombre} s=${s.round()} rebotes $rebotes';
          }
        }
      }
    }
    // ignore: avoid_print
    print('casos $casos: no giran $sinHacerCaso, más de la mitad en el aire $enElAire, rebotes máx $rebotesMax, aire máx ${aireMax.toStringAsFixed(2)} s de 1,5 ($peorDonde)');
    // ignore: avoid_print
    print(porque);
    for (final e in ejemplos.entries) {
      // ignore: avoid_print
      print('${e.key}: ${(e.value..shuffle(Random(1))).take(5).join(' || ')}');
    }
  });
}
