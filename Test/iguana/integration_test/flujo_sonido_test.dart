// Prueba en el teléfono de verdad, con sonido real: termina el mundo 6, pasa al 7, pelea con
// Barrilón y lo termina. Registra cualquier error y el estado de la música en cada paso.
//   flutter test integration_test/flujo_sonido_test.dart -d <teléfono>
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/main.dart';
import 'package:iguana/niveles.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final b = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  b.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('del mundo 6 al 7 y fin del 7, con sonido', (t) async {
    final errores = <String>[];
    final antes = PlatformDispatcher.instance.onError;
    PlatformDispatcher.instance.onError = (e, s) {
      errores.add('PlatformDispatcher: $e');
      debugPrint('ERROR NO ATRAPADO: $e\n$s');
      return true;
    };
    AudioLogger.logLevel = AudioLogLevel.error;
    var tardanzas = 0;
    final imprimir = debugPrint;
    debugPrint = (String? m, {int? wrapWidth}) {
      if (m != null && m.contains('TimeoutException')) tardanzas++;
      imprimir(m, wrapWidth: wrapWidth);
    };

    await t.pumpWidget(const Aplicacion());
    Future<void> esperar(double s) async {
      for (var k = 0; k < s * 10; k++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    final j = t.widget<GameWidget<JuegoIguanas>>(find.byType(GameWidget<JuegoIguanas>)).game!;
    void estado(String paso) {
      final p = FlameAudio.bgm.audioPlayer;
      debugPrint('PASO $paso: pista=${j.mundo.pista} música=${p.state} sonando=${j.sonido.sonando} errores=${errores.length} tardanzas=$tardanzas');
    }

    await esperar(4);
    estado('menú');

    Future<void> mision(Nivel n) async {
      j.empezar(n);
      await esperar(4);
      estado('${n.numero} inicio');
      for (var k = 0; k < 20; k++) {
        j.mundo.sonidos.addAll(['salto', 'luz', 'golpe', 'mango']);
        await esperar(.25);
      }
      estado('${n.numero} con efectos');
      // Al jefe.
      j.mundo
        ..montado = true
        ..x = n.inicioJefe + 50;
      await esperar(8);
      estado('${n.numero} jefe');
      j.mundo.gano = true;
      j.mundo.sonidos.add('victoria');
      await esperar(7);
      estado('${n.numero} fin (overlay fin=${j.overlays.isActive('fin')})');
    }

    await mision(nivel6);
    await mision(nivel7);
    j.irAlMenu();
    await esperar(4);
    estado('menú final');
    // Otra vuelta al 7, como quien vuelve a jugar.
    j.empezar(nivel7);
    await esperar(5);
    estado('7 otra vez');

    PlatformDispatcher.instance.onError = antes;
    debugPrint = imprimir;
    debugPrint('ERRORES: ${errores.length}  TARDANZAS: $tardanzas\n${errores.join('\n')}');
    expect(errores, isEmpty);
    expect(tardanzas, 0);
    expect(j.sonido.sonando, 'lago');
    expect(FlameAudio.bgm.audioPlayer.state, PlayerState.playing);
    j.irAlMenu();
    await esperar(1);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
