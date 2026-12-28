// Prepara escenas del Rally para verlas en la PC con el dibujante de verdad (herramientas/banco_rally).
// flutter test herramientas/fotos_rally_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/escena.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/mallas.dart';
import 'package:iguana/rally/motor.dart';
import 'package:iguana/rally/mundo.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';

class MotorArchivo implements Motor {
  MotorArchivo(this.s);
  final IOSink s;
  bool guarda = false;
  void _uno(int clase, Uint8List d) {
    s
      ..add(Int32List.fromList([clase, d.length]).buffer.asUint8List())
      ..add(Uint8List.fromList(d));
  }

  @override
  Future<bool> basico() async => false;
  @override
  void alivia() {}
  @override
  Future<int?> abrir(int an, int al, {bool liviano = false}) async => 0;
  @override
  void poner(Uint8List m) => _uno(0, m);
  @override
  void cuadro(Cuadro c) {
    if (guarda) _uno(1, c.f.buffer.asUint8List());
  }

  @override
  void tamano(int an, int al) {}
  @override
  void suena(String cual, double fuerza) {}
  @override
  void sigue(String cual, double fuerza, double ritmo) {}
  @override
  Future<(double, double)> medir() async => (0.0, 0.0);
  @override
  Future<void> cerrar() async {}
}

void main() => testWidgets('escenas', (t) async {
  await t.runAsync(() async {
    final fuente = File('C:/Windows/Fonts/arialbd.ttf').readAsBytesSync();
    await (FontLoader('x')..addFont(Future.value(ByteData.sublistView(fuente)))).load();
    Directory('build/rally').createSync(recursive: true);
    final m = MotorArchivo(File('build/rally/escena.bin').openWrite());
    mensajesDeMallas().forEach(m.poner);
    m
      ..poner(await mensajeDeRecurso(0, 'assets/rally/suelo.webp'))
      ..poner(await mensajeDeRecurso(1, 'assets/rally/plantas.webp'));
    for (final (i, n) in ['jose', 'Yovanny', 'Dariana', 'Arnaldo'].indexed) {
      m.poner(await mensajeDePlaca(i, n, Color4.values[(i + 1) % 4].valor, letra: 'x'));
    }
    // (pista, metros, daño del mío, cámara girada, turbo)
    double donde(Etapa e, bool Function(Pista p, int i) que, double corre) {
      final p = Pista(e);
      for (var i = 160; i < p.n; i++) {
        if (que(p, i)) return i * paso + corre;
      }
      return 300; // Esa pista ya no lo tiene.
    }

    bool boca(Pista p, int i) => p.tunel[i] > 0 && p.tunel[i - 1] == 0;
    // Dos trozos antes del primer molino.
    double molino() {
      final p = Pista(tierraDeCanales), m = Mundo(p);
      for (var t = 5; t < p.trozos; t++) {
        if (m.armar(t, 0).mensaje.buffer.asByteData().getInt32((4 + Cosa.molino.index) * 4, Endian.little) > 0) return (t - 2) * 48.0;
      }
      return 300;
    }

    final tomas = [
      (sierraNevada, 330.0, 0, 0.0, false),
      (sierraNevada, donde(sierraNevada, boca, -115), 0, 0.0, false),
      (sierraNevada, donde(sierraNevada, boca, -30), 0, 0.0, false),
      (sierraNevada, donde(sierraNevada, boca, 55), 0, 0.0, true),
      (sierraNevada, donde(sierraNevada, (p, i) => p.niebla[i] > .98, 0), 0, 0.0, false),
      (pasoDelCondor, donde(pasoDelCondor, boca, 0), 0, 0.0, true),
      (pasoDelCondor, donde(pasoDelCondor, (p, i) => p.niebla[i] > .98, 60), 0, 0.0, false),
      (dunasRojas, donde(dunasRojas, boca, -110), 0, 0.0, true),
      (dunasRojas, 500.0, 0, 0.0, false),
      (rioBravo, donde(rioBravo, (p, i) => p.lluvia[i] > .98, 100), 0, 0.0, false),
      (rioBravo, donde(rioBravo, (p, i) => p.lluvia[i] > .98 && p.y[i + 30] - p.y[i] < -9, -60), 1, 0.0, true),
      (laTormenta, donde(laTormenta, (p, i) => p.bioma[i] == Bioma.nieve.index && p.niebla[i] > .7, 0), 0, 0.0, false),
      (vueltaCompleta, 40.0, 0, 0.0, false),
      (vueltaCompleta, 330.0, 0, 0.0, false),
      (sierraNevada, 600.0, 3, .75, false),
      (altaMontana, donde(altaMontana, (p, i) => p.altoD[i] < -12, 20), 0, 0.0, false),
      (altaMontana, donde(altaMontana, (p, i) => p.rio[i] == 2, -90), 0, 0.0, false),
      (altaMontana, donde(altaMontana, (p, i) => p.altoD[i] < -12 && p.altoI[i] < -12, -70), 0, 0.0, false),
      (nocheDeMontana, 330.0, 0, 0.0, false),
      (nocheDeMontana, donde(nocheDeMontana, (p, i) => p.altoD[i] < -12, 20), 0, 0.0, false),
      (nocheDeMontana, donde(nocheDeMontana, (p, i) => p.bioma[i] == Bioma.nieve.index, 80), 0, 0.0, false),
      (nocheDelDesierto, 400.0, 0, 0.0, false),
      (nocheDelDesierto, donde(nocheDelDesierto, boca, -80), 0, 0.0, false),
      (costaDelSol, donde(costaDelSol, (p, i) => p.playa[i] > .95, 60), 0, 0.0, false),
      (costaDelSol, donde(costaDelSol, (p, i) => p.playa[i] > .95, 200), 0, .5, false),
      (tierraDeCanales, donde(tierraDeCanales, (p, i) => p.rio[i] == 2, -70), 0, 0.0, false),
      (tierraDeCanales, 520.0, 0, 0.0, false),
      (tierraDeHielo, donde(tierraDeHielo, (p, i) => p.rio[i] == 1, -75), 0, 0.0, false),
      (sabana, 300.0, 0, 0.0, false),
      (colinasMojadas, donde(colinasMojadas, (p, i) => p.lluvia[i] > .9 && p.casas[i] > 0 || p.lluvia[i] > .75 && p.casas[i] > 0, 60), 0, 0.0, false),
      (tierraDeCanales, molino(), 0, 0.0, false),
      (costaVerde, donde(costaVerde, (p, i) => p.playa[i] > .95 && p.curva[i] < -.002, 40), 0, 0.0, false),
      // Bajadas: que el auto no tape el camino.
      for (final e in [altaMontana, rioBravo, sierraNevada]) (e, donde(e, (p, i) => i + 40 < p.n && p.y[i + 40] - p.y[i] < -8 && p.y[i + 20] - p.y[i] < -4, -20), 0, 0.0, false),
    ];
    final filtro = Platform.environment['TOMAS']?.split(',').map(int.parse).toSet();
    for (final (k, toma) in tomas.indexed) {
      if (filtro != null && !filtro.contains(k)) continue;
      final p = Pista(toma.$1), s0 = toma.$2, parrilla = s0 == 40;
      final autos = [for (var i = 0; i < 4; i++) Auto(i, p)], ch = [for (final a in autos) Chofer(a, 1, a.id)];
      for (final (i, a) in autos.indexed) {
        if (parrilla) {
          a.aLaParrilla(3 - i);
        } else {
          a.ponerEn(s0 + const [0.0, 7, 9, 15][i], const [0.0, -3.4, 3.4, .5][i]);
          a
            ..vx = 40 * _s(a)
            ..vz = -40 * _c(a)
            ..avance = a.s;
        }
      }
      // Con BLANCO=1 el mío es la edición especial; con GIRO se mira desde otro lado (radianes).
      final blanco = Platform.environment['BLANCO'] != null, giro = double.tryParse(Platform.environment['GIRO'] ?? '');
      final e = Escena(p, m, autos, [for (var i = 0; i < 4; i++) (blanco && i == 0 ? Color4.blanco : Color4.values[(i + 1) % 4]).valor])..olvidar();
      e.prepararPista(s0, cuantos: 20);
      for (var q = 0; q < (parrilla ? 20 : 70); q++) {
        e.recordar();
        for (final (i, a) in autos.indexed) {
          ch[i].pensar(autos);
          if (i == 0 && toma.$5) ch[i].mandos.turbo = true;
          a.paso(ch[i].mandos, suelto: !parrilla);
          for (final (x, f) in a.sucesos) {
            e.suceso(a, x, f);
          }
          a.sucesos.clear();
        }
        for (var i = 0; i < 4; i++) {
          for (var j = 0; j < 4; j++) {
            if (i != j) autos[i].chocar(autos[j]);
          }
        }
        e.prepararPista(autos[0].s, cuantos: 3);
        autos[0].dano.fillRange(0, 4, toma.$3);
        m.guarda = q == (parrilla ? 19 : 69);
        e.pintar(1, pasoFisica, giroVista: giro ?? toma.$4);
      }
    }
    await m.s.close();
  });
}, timeout: const Timeout(Duration(minutes: 3)));

double _s(Auto a) => (a.pista.x[(a.s / 2).floor() + 1] - a.pista.x[(a.s / 2).floor()]) / 2;
double _c(Auto a) => -(a.pista.z[(a.s / 2).floor() + 1] - a.pista.z[(a.s / 2).floor()]) / 2;
