/// Lo que el jugador dejó configurado en Pet Battle: el reparto de cada mascota, cuál escogió, su
/// compañera para el 2 vs 2 y cuánta vida llevan en el combate.
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mascotas.dart';

class GuardadoMascotas {
  SharedPreferences? _p;
  final _repartos = <String, Reparto>{};

  /// La mascota con la que va a pelear.
  String elegida = mascotas.first.id;

  /// La que la acompaña en el 2 vs 2 (siempre distinta de [elegida]).
  String companera = mascotas[1].id;

  /// Los combates de dos contra dos (si no, uno contra uno).
  bool dosContraDos = false;

  Duracion duracion = Duracion.normal;

  Reparto repartoDe(Mascota m) => _repartos[m.id] ?? m.porDefecto;

  /// Las que lleva a la pelea, en orden: una, o dos en el 2 vs 2.
  List<Mascota> get equipo => [mascotaDe(elegida)!, if (dosContraDos) mascotaDe(companera)!];

  Future<void> cargar() async {
    try {
      final p = _p = await SharedPreferences.getInstance();
      for (final m in mascotas) {
        final r = Reparto.deTexto(p.getString('mascotas_reparto_${m.id}'));
        if (r != null) _repartos[m.id] = r;
      }
      elegida = mascotaDe(p.getString('mascotas_elegida'))?.id ?? elegida;
      companera = mascotaDe(p.getString('mascotas_companera'))?.id ?? companera;
      _arreglarCompanera();
      dosContraDos = p.getBool('mascotas_2vs2') ?? false;
      duracion = Duracion.de(p.getString('mascotas_duracion'));
    } catch (e) {
      // Sin guardado se juega igual, con lo que viene por defecto.
      debugPrint('Mascotas: $e');
    }
  }

  void _arreglarCompanera() {
    if (companera == elegida) companera = mascotas.firstWhere((m) => m.id != elegida).id;
  }

  void ponerReparto(Mascota m, Reparto r) {
    _repartos[m.id] = r;
    _guardar((p) => p.setString('mascotas_reparto_${m.id}', r.texto));
  }

  void elegir(Mascota m) {
    // Si era la compañera, cambian de puesto.
    if (m.id == companera) companera = elegida;
    elegida = m.id;
    _arreglarCompanera();
    _guardar((p) => p.setString('mascotas_elegida', elegida));
    _guardar((p) => p.setString('mascotas_companera', companera));
  }

  void acompanar(Mascota m) {
    if (m.id == elegida) return;
    companera = m.id;
    _guardar((p) => p.setString('mascotas_companera', companera));
  }

  void ponerDosContraDos(bool si) {
    dosContraDos = si;
    _guardar((p) => p.setBool('mascotas_2vs2', si));
  }

  void ponerDuracion(Duracion d) {
    duracion = d;
    _guardar((p) => p.setString('mascotas_duracion', d.name));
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
