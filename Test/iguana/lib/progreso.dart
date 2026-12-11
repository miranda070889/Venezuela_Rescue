import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Algo que se compra en el taller. Su efecto está en mundo.dart.
class Mejora {
  const Mejora(this.id, this.nombre, this.detalle, this.precio, this.icono);
  final String id, nombre, detalle;
  final int precio;
  final IconData icono;
}

const mejoras = [
  Mejora('vida', 'Vida extra', 'Empiezas con 4 vidas en vez de 3.', 6, Icons.person_add),
  Mejora('iman', 'Imán de mangos', 'Recoges los mangos desde más lejos.', 8, Icons.travel_explore),
  Mejora('escudo', 'Escudo reforzado', 'Te cubre 4 segundos en vez de 3.', 12, Icons.shield),
  Mejora('rayo', 'Rayo veloz', 'Lanzas rayos más seguido.', 15, Icons.bolt),
  Mejora('corazon', 'Corazón extra', 'Tienes 4 corazones en vez de 3.', 20, Icons.favorite),
];

/// Lo que se conserva entre partidas. Si no se puede guardar, el juego sigue igual.
class Progreso extends ChangeNotifier {
  int bombillos = 0;
  bool musica = true;
  final compras = <String>{};
  SharedPreferences? _p;

  Future<void> cargar() async {
    try {
      final p = _p = await SharedPreferences.getInstance();
      bombillos = p.getInt('bombillos') ?? 0;
      musica = p.getBool('musica') ?? true;
      compras.addAll(p.getStringList('compras') ?? const []);
    } catch (e) {
      debugPrint('Progreso: $e');
    }
    notifyListeners();
  }

  void sumar(int n) {
    bombillos += n;
    _guardar();
  }

  bool comprar(Mejora m) {
    if (compras.contains(m.id) || bombillos < m.precio) return false;
    bombillos -= m.precio;
    compras.add(m.id);
    _guardar();
    return true;
  }

  void guardarMusica(bool v) {
    musica = v;
    _guardar();
  }

  Future<void> _guardar() async {
    notifyListeners();
    try {
      await _p?.setInt('bombillos', bombillos);
      await _p?.setBool('musica', musica);
      await _p?.setStringList('compras', [...compras]);
    } catch (e) {
      debugPrint('Progreso: $e');
    }
  }
}
