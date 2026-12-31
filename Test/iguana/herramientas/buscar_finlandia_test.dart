// Qué semillas dan un buen trazado para Finlandia: saltos en rectas largas y una curva enseguida.
// flutter test herramientas/buscar_finlandia_test.dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/pista.dart';

void main() => test('semillas', () {
  final r = <(double, String)>[];
  for (var k = 300; k < 440; k++) {
    final e = finlandia, p = Pista(Etapa(e.nombre, e.secciones, semilla: k, arboles: true, lenos: true, agarre: e.agarre, receta: e.receta));
    final a = p.muestra(Pista.salida), b = p.muestra(p.meta);
    var racha = 0, larga = 0, recto = 0, cerradas = 0, saltos = 0;
    for (var i = a; i < b; i++) {
      racha = p.curva[i].abs() < 1 / 300 ? racha + 1 : 0;
      if (racha > 0) recto++;
      larga = max(larga, racha);
      if (p.curva[i].abs() > 1 / 60) cerradas++;
      if (p.cresta[i] > 4 && p.cresta[i - 1] <= 4) saltos++;
    }
    final horquillas = p.notas.where((n) => n.severidad == 1).length, bien = saltos >= 6 && larga * 2 < 250 && b * 2 - 40 < 7150;
    r.add((bien ? recto / (b - a) + 0 - horquillas * .012 - cerradas / (b - a) * .5 : 9, '$k recto ${(recto / (b - a)).toStringAsFixed(2)} larga ${larga * 2} cerradas ${(cerradas / (b - a)).toStringAsFixed(2)} saltos $saltos horquillas $horquillas largo ${b * 2 - 40} notas ${p.notas.length}'));
  }
  r.sort((a, b) => a.$1.compareTo(b.$1));
  // ignore: avoid_print
  print(r.take(12).map((x) => x.$2).join('\n'));
  // Cuánto vuela en los saltos de la escogida, y cómo le va a un piloto bueno, a uno regular y a uno flojo.
  final p = Pista(finlandia);
  for (final mana in [2.0, 1.2, .4]) {
    final a = Auto(0, p)..aLaParrilla(1), c = Chofer(a, mana, 5);
    var t = 0, golpes = 0, rep = 0, alto = 0.0, aire = 0, vuelo = 0.0, desde = 0.0;
    for (; a.s < p.meta && t < 60 * 700; t++) {
      c.pensar([a]);
      final volaba = a.enAire;
      a.paso(c.mandos);
      if (a.enAire && !volaba) desde = a.s;
      if (a.enAire) {
        aire++;
        alto = max(alto, a.y - p.altura(a.s, a.d));
        vuelo = max(vuelo, a.s - desde);
      }
      golpes += a.sucesos.where((x) => x.$1 == Suceso.golpe).length;
      rep += a.sucesos.where((x) => x.$1 == Suceso.repuesto).length;
      a.sucesos.clear();
    }
    // ignore: avoid_print
    print('maña $mana: ${t / 60} s, golpes $golpes, repuesto $rep, en el aire ${(aire / 60).toStringAsFixed(1)} s, hasta ${alto.toStringAsFixed(1)} m de alto y ${vuelo.toStringAsFixed(0)} m de largo, daño ${a.dano}');
  }
}, timeout: const Timeout(Duration(minutes: 3)));
