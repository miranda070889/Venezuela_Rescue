// Prepara escenas del Rally para verlas en la PC con el dibujante de verdad (herramientas/banco_rally).
// flutter test herramientas/fotos_rally_test.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/autos.dart';
import 'package:iguana/rally/escena.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/mallas.dart';
import 'package:iguana/rally/motor.dart';
import 'package:iguana/rally/mundo.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';
import 'package:iguana/rally/repeticion.dart';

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
  Future<int?> abrir(int an, int al, {bool liviano = false, bool light = false, bool ultra = false}) async => 0;
  @override
  void poner(Uint8List m) => _uno(0, m);
  @override
  void cuadro(Cuadro c) {
    if (Platform.environment['RELIEVE'] == '0') c.f[42] = 0;
    if (guarda) _uno(1, c.f.buffer.asUint8List());
  }

  @override
  void tamano(int an, int al) {}
  @override
  void suena(String cual, double fuerza) {}
  @override
  void siguen(List<(String, double, double)> sonidos) {}
  @override
  void dice(String frase) {}
  @override
  Future<(double, double)> medir() async => (0.0, 0.0);
  @override
  Future<void> cerrar() async {}
}

/// Con NUEVOS=0, los de un solo color; si no, los cuatro con nombre.
Color4 quien(int i) => Color4.values[i % 4];

void main() => testWidgets('escenas', (t) async {
  await t.runAsync(() async {
    final fuente = File('C:/Windows/Fonts/arialbd.ttf').readAsBytesSync();
    await (FontLoader('x')..addFont(Future.value(ByteData.sublistView(fuente)))).load();
    Directory('build/rally').createSync(recursive: true);
    final m = MotorArchivo(File('build/rally/escena.bin').openWrite());
    mensajesDeMallas().forEach(m.poner);
    m
      ..poner(await mensajeDeRecurso(0, 'assets/rally/suelo.webp'))
      ..poner(await mensajeDeRecurso(1, 'assets/rally/plantas.webp'))
      ..poner(await mensajeDeRecurso(12, 'assets/rally/fachadas.webp'));
    for (final (i, n) in ['jose', 'Yovanny', 'Dariana', 'Arnaldo'].indexed) {
      m.poner(await mensajeDePlaca(i, n, quien(i).placa, letra: 'x'));
      m.poner(await mensajeDePintura(i, quien(i).modelo));
    }
    // (pista, metros, daño del mío, cámara girada, turbo)
    double donde(Etapa e, bool Function(Pista p, int i) que, double corre) {
      final p = Pista(e);
      for (var i = 160; i < p.n; i++) {
        if (que(p, i)) return i * paso + corre;
      }
      return 300; // Esa pista ya no lo tiene.
    }

    // Dos trozos antes del primer molino.
    double molino() {
      final p = Pista(tierraDeCanales), m = Mundo(p);
      for (var t = 5; t < p.trozos; t++) {
        if (m.armar(t, 0).mensaje.buffer.asByteData().getInt32((4 + Cosa.molino.index) * 4, Endian.little) > 0) return (t - 2) * 48.0;
      }
      return 300;
    }

    double detalle(Etapa e, Detalle q, double corre) => Pista(e).detalles.where((x) => x.que == q && x.s > 200).firstOrNull?.s == null ? 300 : Pista(e).detalles.firstWhere((x) => x.que == q && x.s > 200).s + corre;
    bool cerrada(Pista p, int i) => p.curva[i].abs() > .035;
    final tomas = [
      (rioBravo, detalle(rioBravo, Detalle.porton, -22), 0, 0.0, false), // 0
      (rioBravo, detalle(rioBravo, Detalle.porton, 2), 0, 0.0, false),
      (altaMontana, detalle(altaMontana, Detalle.desvio, -20), 0, 0.0, false),
      (altaMontana, donde(altaMontana, (p, i) => p.vinas[i] > 0 && cerrada(p, i), -30), 0, 0.0, false),
      (altaMontana, donde(altaMontana, (p, i) => p.vinas[i] > 0, 120), 0, 0.0, false),
      (vueltaCompleta, donde(vueltaCompleta, cerrada, -34), 0, 0.0, false), // 5
      (vueltaCompleta, donde(vueltaCompleta, (p, i) => p.publico[i] > 0, -30), 0, 0.0, false),
      (dunasRojas, detalle(dunasRojas, Detalle.pacas, -16), 0, 0.0, false),
      (sierraNevada, donde(sierraNevada, cerrada, -30), 0, 0.0, false),
      (pasoDelCondor, donde(pasoDelCondor, (p, i) => cerrada(p, i) && p.altoI[i].abs() > 8, -26), 0, 0.0, false),
      (pasoDelCondor, donde(pasoDelCondor, (p, i) => p.y[i + 25] - p.y[i] > 7.5, -24), 0, 0.0, false), // 10
      (laTormenta, donde(laTormenta, (p, i) => p.bioma[i] == Bioma.nieve.index && p.niebla[i] > .7, 0), 0, 0.0, false),
      (nocheDeMontana, donde(nocheDeMontana, cerrada, -30), 0, 0.0, false),
      (nocheDelDesierto, detalle(nocheDelDesierto, Detalle.desvio, -16), 0, 0.0, false),
      (costaDelSol, donde(costaDelSol, (p, i) => p.playa[i] > .95, 160), 0, 0.0, false),
      (costaVerde, donde(costaVerde, (p, i) => p.tunel[i] > 0 && p.tunel[i - 1] == 0, -40), 0, 0.0, true), // 15
      (tierraDeCanales, molino(), 0, 0.0, false),
      (tierraDeCanales, donde(tierraDeCanales, (p, i) => p.rio[i] == 2, -50), 0, 0.0, false),
      (colinasMojadas, donde(colinasMojadas, (p, i) => p.lluvia[i] > .9 && cerrada(p, i), -30), 0, 0.0, false),
      (tierraDeHielo, donde(tierraDeHielo, (p, i) => p.rio[i] == 1, -55), 0, 0.0, false),
      (sabana, donde(sabana, (p, i) => p.cresta[i] > 3, -30), 0, 0.0, false), // 20
      (sabana, donde(sabana, cerrada, -10), 0, 0.0, false),
      (vueltaCompleta, 40.0, 0, 0.0, false),
      (rioBravo, donde(rioBravo, (p, i) => p.y[i + 25] - p.y[i] < -6, -20), 0, 0.0, false),
    ];
    // VER=pista:metros,pista:metros: solo esos sitios.
    if (Platform.environment['VER'] case final v?) {
      tomas
        ..clear()
        ..addAll([for (final q in v.split(',')) (etapas[int.parse(q.split(':')[0])], double.parse(q.split(':')[1]), 0, 0.0, false)]);
    }
    final filtro = Platform.environment['TOMAS']?.split(',').map(int.parse).toSet();
    for (final (k, toma) in tomas.indexed) {
      if (filtro != null && !filtro.contains(k)) continue;
      final p = Pista(toma.$1, tiempo: Tiempo.values.byName(Platform.environment['TIEMPO'] ?? 'propio')), s0 = toma.$2, parrilla = s0 == 40;
      final autos = [for (var i = 0; i < 4; i++) Auto(i, p)], ch = [for (final a in autos) Chofer(a, 1, a.id)];
      for (final (i, a) in autos.indexed) {
        if (parrilla) {
          a.aLaParrilla(3 - i);
        } else {
          a.ponerEn(s0 + const [0.0, 7, 9, 15][i], const [0.0, -3.4, 3.4, .5][i]);
          a
            ..vx = 19 * _s(a)
            ..vz = -19 * _c(a)
            ..avance = a.s;
        }
      }
      // Con GIRO se mira desde otro lado (radianes).
      final giro = double.tryParse(Platform.environment['GIRO'] ?? '');
      final e = Escena(p, m, autos, [for (var i = 0; i < 4; i++) quien(i)], light: Platform.environment['LIGHT'] == '1', solo: Platform.environment['ULTRA'] == '1')..olvidar();
      e.prepararPista(s0, cuantos: 20);
      // SOMBRA=metros: el fantasma del récord, a esos metros por delante.
      final delante = double.tryParse(Platform.environment['SOMBRA'] ?? '');
      if (delante != null) {
        m
          ..poner(await mensajeDePlaca(maxAutos, 'Récord', Color4.bmw.placa, letra: 'x'))
          ..poner(await mensajeDePintura(maxAutos, Modelo.ford));
        e
          ..sombraModelo = Modelo.ford
          ..sombra = Auto(maxAutos, p);
      }
      // SOLO=1: sin los demás delante. CALLE=k: metido en esa calle que no es, a CALLE_M metros.
      if (Platform.environment['SOLO'] != null) {
        for (final a in autos.skip(1)) {
          a.ponerEn(max(4, s0 - 200 - a.id * 9), 0);
        }
      }
      if (int.tryParse(Platform.environment['CALLE'] ?? '') case final k?) {
        final t = double.parse(Platform.environment['CALLE_M'] ?? '90'), a = autos[0], i = p.inicioCalle(k) + t ~/ paso;
        final (s, d) = p.ubicar(p.x[i], p.z[i], p.cruces[k].i * paso + min(t, 50));
        a
          ..x = p.x[i]
          ..z = p.z[i]
          ..rumbo = p.rumbo[i]
          ..vx = 0
          ..vz = 0
          ..s = s
          ..d = d
          ..avance = s
          ..calle = k
          ..situar();
        a.y = p.altura(a.ds, a.dd);
        e.prepararPista(a.s, cuantos: 20);
        for (var q = 0; q < 40; q++) {
          e.recordar();
          a.paso(Mandos()..acelera = true);
          m.guarda = q == 39;
          e.pintar(1, pasoFisica, giroVista: 0);
        }
        continue;
      }
      // REPITE=segundos: corre ese rato y se ve la repetición, con una foto de cada toma. PASOS: cuánto se corre antes de la foto.
      if (double.tryParse(Platform.environment['REPITE'] ?? '') case final seg?) {
        final peli = Pelicula(4);
        for (var q = 0; q < seg * 60; q++) {
          for (final (i, a) in autos.indexed) {
            ch[i].pensar(autos);
            final antes = a.sucesos.length;
            a.paso(ch[i].mandos);
            if (i == 3) peli.paso(autos, 0, antes);
            a.sucesos.clear();
          }
        }
        final r = Repeticion(p, peli, 0, autos, meta: true, semilla: int.parse(Platform.environment['SEMILLA'] ?? '1'));
        for (var n = 0; n < 6; n++) {
          e.corta(r.autos, r.camara);
          final rango = r.rango(r.toma);
          for (var q = 0; q < 12 && e.faltan(rango) > 0; q++) {
            e.prepararPista(0, cuantos: 20, rangos: [rango]);
          }
          // ignore: avoid_print
          print('toma ${n + 1}: ${r.toma.jugada.que.name} ${r.toma.tipo.name} metro ${r.mio.s.round()} faltan ${e.faltan(rango)}');
          final cuadros = (r.toma.hasta - r.toma.desde) / r.toma.velocidad;
          for (var q = 0; r.avanzar(pasoFisica); q++) {
            e.recordar();
            m.guarda = q == cuadros * .55 ~/ 1;
            e.pintar(1, pasoFisica * r.toma.velocidad);
          }
          r.siguiente();
        }
        continue;
      }
      final pasos = int.parse(Platform.environment['PASOS'] ?? '70');
      // AVERIA=rojo|explota|revienta, a EN pasos del final, para los autos de CUALES (0 es el que se ve de cerca).
      final averia = Platform.environment['AVERIA'], en = int.parse(Platform.environment['EN'] ?? '30'), cuales = (Platform.environment['CUALES'] ?? '0').split(',').map(int.parse);
      for (var q = 0; q < (parrilla ? 20 : pasos); q++) {
        e.recordar();
        for (final i in cuales) {
          if (averia == 'rojo') autos[i].calor = .94;
          if (averia == null || q != pasos - en) continue;
          if (averia == 'explota') autos[i].calor = 2;
          if (averia == 'revienta') {
            autos[i].reventado = int.parse(Platform.environment['CUAL'] ?? '2');
            autos[i].sucesos.add((Suceso.revienta, 1));
          }
        }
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
        if (delante != null) e.sombra!.ponerEn(autos[0].s + delante, 1.6);
        e.prepararPista(autos[0].s, cuantos: 3);
        autos[0].dano.fillRange(0, 4, toma.$3);
        m.guarda = q == (parrilla ? 19 : pasos - 1);
        e.pintar(1, pasoFisica, giroVista: giro ?? toma.$4);
      }
    }
    await m.s.close();
  });
}, timeout: const Timeout(Duration(minutes: 3)));

double _s(Auto a) => (a.pista.x[(a.s / 2).floor() + 1] - a.pista.x[(a.s / 2).floor()]) / 2;
double _c(Auto a) => -(a.pista.z[(a.s / 2).floor() + 1] - a.pista.z[(a.s / 2).floor()]) / 2;
