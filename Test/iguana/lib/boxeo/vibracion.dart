/// Hace vibrar el teléfono de verdad (con el motor, no con el toque del teclado). Al llevar el boxeo
/// a otra app hay que llevarse también el canal 'boxeo/vibrar' de MainActivity.kt y el permiso
/// VIBRATE; si no están, usa la vibración corta de Flutter.
library;

import 'dart:async';

import 'package:flutter/services.dart';

const _canal = MethodChannel('boxeo/vibrar');

/// [fuerza]: 0..1.
void vibrar(int milisegundos, double fuerza) => unawaited(() async {
  try {
    await _canal.invokeMethod<void>('vibrar', {'ms': milisegundos, 'fuerza': (fuerza * 255).round().clamp(1, 255)});
  } catch (_) {
    await HapticFeedback.heavyImpact();
  }
}());
