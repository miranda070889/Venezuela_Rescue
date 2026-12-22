/// Lo que el jugador dejó configurado en Pet Battle: el reparto de cada mascota y cuál escogió.
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mascotas.dart';
import 'poderes.dart';

class GuardadoMascotas {
  SharedPreferences? _p;
  final _repartos = <String, Reparto>{};
  final _poderes = <String, List<Poder>>{};

  /// La mascota con la que va a pelear.
  String elegida = mascotas.first.id;

  Reparto repartoDe(Mascota m) => _repartos[m.id] ?? m.porDefecto;

  /// Los cuatro poderes que lleva a la pelea.
  List<Poder> poderesDe(Mascota m) => _poderes[m.id] ?? poderesPorDefecto(m);

  Future<void> cargar() async {
    try {
      final p = _p = await SharedPreferences.getInstance();
      for (final m in mascotas) {
        final r = Reparto.deTexto(p.getString('mascotas_reparto_${m.id}'));
        if (r != null) _repartos[m.id] = r;
        final ids = p.getString('mascotas_poderes_${m.id}');
        if (ids != null) _poderes[m.id] = poderesElegidos(m, ids.split(','));
      }
      elegida = mascotaDe(p.getString('mascotas_elegida'))?.id ?? elegida;
    } catch (e) {
      // Sin guardado se juega igual, con lo que viene por defecto.
      debugPrint('Mascotas: $e');
    }
  }

  void ponerReparto(Mascota m, Reparto r) {
    _repartos[m.id] = r;
    _guardar((p) => p.setString('mascotas_reparto_${m.id}', r.texto));
  }

  void ponerPoderes(Mascota m, List<Poder> lleva) {
    _poderes[m.id] = lleva;
    _guardar((p) => p.setString('mascotas_poderes_${m.id}', [for (final x in lleva) x.id].join(',')));
  }

  void elegir(Mascota m) {
    elegida = m.id;
    _guardar((p) => p.setString('mascotas_elegida', m.id));
  }

  void _guardar(Future<bool> Function(SharedPreferences) f) {
    final p = _p;
    if (p == null) return;
    f(p).catchError((Object e) {
      debugPrint('Mascotas: $e');
      return false;
    });
  }
}
