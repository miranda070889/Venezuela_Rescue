/// Lo que este teléfono recuerda de quien juega: su apodo y cuántas peleas ha ganado y perdido.
/// Es del jugador, no del boxeador que escoja.
library;

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

const largoApodo = 15;

/// Como se muestra y se guarda: sin comillas ni saltos, de [largoApodo] letras a lo sumo. También
/// se aplica al que llega del otro teléfono.
String limpiarApodo(String t) => t.replaceAll(RegExp(r'["“”«»\x00-\x1f\x7f]'), '').replaceAll(RegExp(r'\s+'), ' ').trim().characters.take(largoApodo).toString().trim();

/// José Luis "Manos de acero".
String conApodo(String nombre, String apodo) => apodo.isEmpty ? nombre : '$nombre "$apodo"';

/// Victorias y derrotas.
class Marca {
  const Marca([this.ganadas = 0, this.perdidas = 0]);
  final int ganadas, perdidas;

  String get codigo => '$ganadas-$perdidas';

  /// null: no vino o no se entiende.
  static Marca? leer(String t) {
    final m = RegExp(r'^(\d{1,6})-(\d{1,6})$').firstMatch(t);
    return m == null ? null : Marca(int.parse(m[1]!), int.parse(m[2]!));
  }

  @override
  String toString() => '$ganadas ${ganadas == 1 ? 'victoria' : 'victorias'} · $perdidas ${perdidas == 1 ? 'derrota' : 'derrotas'}';
}

class Registro {
  String apodo = '';
  int _ganadas = 0, _perdidas = 0;
  SharedPreferences? _p;

  /// La última configuración con la que peleó cada boxeador (por su id; en el boxeo,
  /// con «ring_» delante): su ropa y su habilidad.
  final fichas = <String, String>{};
  static const _ficha = 'boxeo_ficha_';

  Marca get marca => Marca(_ganadas, _perdidas);

  Future<void> cargar() async {
    try {
      final p = await SharedPreferences.getInstance();
      // Por si algo se anotó mientras cargaba.
      _ganadas += p.getInt('boxeo_ganadas') ?? 0;
      _perdidas += p.getInt('boxeo_perdidas') ?? 0;
      if (apodo.isEmpty) apodo = limpiarApodo(p.getString('boxeo_apodo') ?? '');
      for (final k in p.getKeys()) {
        final v = k.startsWith(_ficha) ? p.get(k) : null;
        if (v is String) fichas.putIfAbsent(k.substring(_ficha.length), () => v);
      }
      _p = p;
    } catch (e) {
      debugPrint('Boxeo, registro: $e');
    }
  }

  Future<void> ponerApodo(String t) async {
    apodo = limpiarApodo(t);
    await _guardar((p) => p.setString('boxeo_apodo', apodo));
  }

  Future<void> guardarFicha(String peleador, String ficha) async {
    fichas[peleador] = ficha;
    await _guardar((p) => p.setString('$_ficha$peleador', ficha));
  }

  Future<void> anotar({required bool gano}) async {
    gano ? _ganadas++ : _perdidas++;
    await _guardar((p) => gano ? p.setInt('boxeo_ganadas', _ganadas) : p.setInt('boxeo_perdidas', _perdidas));
  }

  Future<void> _guardar(Future<bool> Function(SharedPreferences) f) async {
    final p = _p;
    if (p == null) return;
    try {
      await f(p);
    } catch (e) {
      debugPrint('Boxeo, registro: $e');
    }
  }
}
