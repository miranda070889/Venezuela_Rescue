/// Arma los trozos de pista en otro hilo: hacerlo donde corre el juego paraba la imagen un momento cada 48 metros.
library;

import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';

import 'mallas.dart' show P3;
import 'mundo.dart';
import 'pista.dart';

class Obrero {
  Obrero(Pista p, {bool limpio = false}) {
    _buzon.listen(_llega);
    unawaited(_empieza(p.etapa, p.espejo, p.tiempo, limpio));
  }
  final _buzon = ReceivePort();
  Isolate? _hilo;
  SendPort? _pide;
  bool _cerrado = false;

  /// El otro hilo no abrió o se cayó: los trozos se arman en el del juego, como antes.
  bool roto = false;

  /// Los que se pidieron y no han llegado, y los que ya están armados.
  final _faltan = <int>{};
  final listos = <int, Trozo>{};

  /// Con dos en camino basta: el orden puede cambiar si el auto se devuelve.
  bool get libre => _pide != null && _faltan.length < 2;
  bool pedido(int t) => _faltan.contains(t);

  Future<void> _empieza(Etapa e, bool espejo, Tiempo tiempo, bool limpio) async {
    try {
      final h = await Isolate.spawn(_trabaja, (_buzon.sendPort, e, espejo, tiempo, limpio), debugName: 'rally', onError: _buzon.sendPort, onExit: _buzon.sendPort);
      if (_cerrado) return h.kill(priority: Isolate.immediate);
      _hilo = h;
    } catch (e) {
      roto = true;
      debugPrint('Rally: $e');
    }
  }

  void pedir(int t) {
    if (_faltan.add(t)) _pide!.send(t);
  }

  void _llega(Object? m) {
    switch (m) {
      case final SendPort p:
        _pide = p;
      case (final int t, final TransferableTypedData d, final List<P3> rayos):
        _faltan.remove(t);
        listos[t] = Trozo(d.materialize().asUint8List(), rayos);
      // Un error, o que terminó.
      default:
        if (!_cerrado) roto = true;
        if (m != null) debugPrint('Rally: $m');
    }
  }

  void cerrar() {
    _cerrado = true;
    _pide = null;
    _buzon.close();
    _hilo?.kill(priority: Isolate.immediate);
    listos.clear();
  }

  static void _trabaja((SendPort, Etapa, bool, Tiempo, bool) x) {
    final (sale, etapa, espejo, tiempo, limpio) = x;
    final m = Mundo(Pista(etapa, espejo: espejo, tiempo: tiempo), limpio: limpio), entra = ReceivePort();
    sale.send(entra.sendPort);
    entra.listen((t) {
      final z = m.armar(t as int, 0);
      sale.send((t, TransferableTypedData.fromList([z.mensaje]), z.rayos));
    });
  }
}
