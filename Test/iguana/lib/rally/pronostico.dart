/// El pronóstico del tiempo que ve cada piloto antes de escoger los cauchos. A cada uno le llega el suyo: unos aciertan, otros confunden
/// y otros se equivocan, para que no salgan todos con lo mismo. Nada en la pantalla dice cuál es cuál.
library;

import 'package:flutter/material.dart';

import 'pista.dart';
import 'reglas.dart';
import 'trazado.dart';

enum Clima {
  soleado('Soleado', Icons.wb_sunny, Color(0xffffc62e)),
  seco('Seco', Icons.grain, Color(0xffe0b070)),
  nublado('Nublado', Icons.cloud, Color(0xffb8c2cf)),
  humedo('Húmedo', Icons.water_drop, Color(0xff5ab4ff)),
  aRatos('Lluvia por ratos', Icons.umbrella, Color(0xff7cc4ff)),
  lluvioso('Lluvioso', Icons.thunderstorm, Color(0xff4a9dff));

  const Clima(this.nombre, this.icono, this.color);
  final String nombre;
  final IconData icono;
  final Color color;
}

enum Acierto { cierto, confuso, falso }

/// Lo que se anuncia: el clima, la probabilidad de lluvia y la humedad (por ciento).
class Pronostico {
  const Pronostico(this.acierto, this.clima, this.cae, this.humedad);
  final Acierto acierto;
  final List<Clima> clima;
  final int cae, humedad;

  /// De cada cinco etapas, a cada piloto le llegan tres ciertos; los otros dos son confusos o falsos. Y en una misma etapa, con cuatro
  /// pilotos, aciertan dos o tres, nunca todos.
  static Acierto reparto(int semilla, int etapa, int piloto) {
    final azar = Azar.deEtapa(semilla * 7 + 13, etapa ~/ 5);
    List<int> revuelve() {
      final l = [0, 1, 2, 3, 4];
      for (var i = 4; i > 0; i--) {
        final j = azar.hasta(i + 1), t = l[i];
        l[i] = l[j];
        l[j] = t;
      }
      return l;
    }

    final etapas = revuelve(), pilotos = revuelve(), n = (etapas[etapa % 5] + pilotos[piloto % 5]) % 5;
    if (n < 3) return Acierto.cierto;
    return n == 3 || Azar.deEtapa(semilla * 17 + 3 + piloto * 1009, etapa).sale(.25) ? Acierto.confuso : Acierto.falso;
  }

  /// El que ve el [piloto] en la [etapa], con el tiempo que de verdad hace [hoy].
  factory Pronostico.para(Tiempo hoy, {required int semilla, required int etapa, required int piloto}) {
    final que = reparto(semilla, etapa, piloto), azar = Azar.deEtapa(semilla * 11 + 5 + piloto * 7919, etapa);
    int entre(int a, int b) => a + azar.hasta(b - a + 1);
    if (que == Acierto.confuso) {
      // Lo que dice el cielo no cuadra con los números: sirve para varios cauchos.
      final l = const [
        [Clima.nublado, Clima.humedo],
        [Clima.soleado, Clima.humedo],
        [Clima.nublado, Clima.seco],
        [Clima.nublado, Clima.aRatos],
        [Clima.soleado, Clima.aRatos],
      ][azar.hasta(5)];
      return Pronostico(que, l, entre(34, 62), entre(42, 74));
    }
    final dice = que == Acierto.cierto ? hoy : [for (final t in const [Tiempo.seco, Tiempo.ratos, Tiempo.lluvia]) if (t != hoy) t][azar.hasta(2)];
    return switch (dice) {
      Tiempo.lluvia => Pronostico(que, const [Clima.lluvioso, Clima.humedo], entre(74, 95), entre(78, 96)),
      Tiempo.ratos => Pronostico(que, const [Clima.aRatos], entre(46, 70), entre(56, 77)),
      _ => Pronostico(que, const [Clima.soleado, Clima.seco], entre(4, 26), entre(20, 46)),
    };
  }

  /// Los cauchos que escogería quien le hace caso.
  Neumatico get sugiere => cae >= 72 ? Neumatico.lluvia : cae >= 40 ? Neumatico.intermedio : Neumatico.seco;
}
