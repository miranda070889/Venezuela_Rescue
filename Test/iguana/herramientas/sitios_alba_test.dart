// Dónde queda cada cosa en la etapa del amanecer, para fotografiarla con VER=16:metros.
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';

void main() => test('sitios', () {
  final p = Pista(bosqueDelAlba);
  // ignore: avoid_print
  print('CRUCES ${p.cruces.map((c) => '${(c.i * paso).round()} cierre ${c.cierre} fin ${c.fin}')}\nDETALLES ${p.detalles.map((d) => '${d.que.name} ${d.s.round()}')}\nmeta ${p.meta}');
  var a = -1, desde = 0;
  final o = StringBuffer('PISOS ');
  for (var i = 0; i < p.n; i++) {
    if (p.sup[i] != a) {
      if (a >= 0 && i - desde > 15) o.write('${Superficie.values[a].name} ${desde * 2}-${i * 2}, ');
      a = p.sup[i];
      desde = i;
    }
  }
  // ignore: avoid_print
  print('$o');
});
