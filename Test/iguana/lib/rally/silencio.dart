/// Sin notificaciones encima de la carrera. Lo hace Silencio.kt con el «No molestar» del teléfono.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _canal = MethodChannel('rally/silencio');

Future<T?> _pide<T>(String que, [Object? dato]) async {
  try {
    return await _canal.invokeMethod<T>(que, dato);
  } catch (e) {
    debugPrint('Rally: $e');
    return null;
  }
}

/// Si ya se dio el permiso; null si este teléfono no puede hacerlo.
Future<bool?> silencioPermitido() => _pide<bool>('permitido');

/// Abre los ajustes donde se da el permiso.
Future<void> abrirAjustesDeSilencio() => _pide<void>('ajustes');

/// Calla las notificaciones (al empezar a correr) o las devuelve (al salir).
Future<void> silenciar(bool si) => _pide<void>('pon', si);
