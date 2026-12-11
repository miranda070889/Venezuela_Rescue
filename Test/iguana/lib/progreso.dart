import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalogo.dart';

/// Pruebas: dejar presionado Confirmar 5 segundos en la tienda da el artículo gratis.
/// Poner en false antes de publicar el juego.
const modoPruebas = true;

/// Cambio de XP por mangos en la tienda.
const xpCanje = 100, mangosCanje = 10;

/// Algo que se compra con bombillos. Su efecto está en mundo.dart.
class Mejora {
  const Mejora(this.id, this.nombre, this.detalle, this.precio, this.icono);
  final String id, nombre, detalle;
  final int precio;
  final IconData icono;
}

const mejoras = [
  Mejora('iman', 'Imán de mangos', 'Recoges los mangos desde más lejos.', 8, Icons.travel_explore),
  Mejora('escudo', 'Escudo reforzado', 'Te cubre 4 segundos en vez de 3.', 12, Icons.shield),
  Mejora('rayo', 'Disparo veloz', 'Lanzas tu poder más seguido.', 15, Icons.bolt),
  Mejora('corazon', 'Corazón extra', 'Tienes 4 corazones en vez de 3.', 20, Icons.favorite),
];

/// Lo que se conserva entre partidas. Si no se puede guardar, el juego sigue igual.
class Progreso extends ChangeNotifier {
  int bombillos = 0, mangos = 0, xp = 0;
  bool musica = true;
  final compras = <String>{};

  /// Artículos de la tienda que ya son del jugador, y los que lleva puestos.
  final articulos = <String>{};
  Map<Ranura, String> puesto = {};

  /// Mundos completados: abren el siguiente y se pueden volver a jugar.
  final superados = <int>{};
  SharedPreferences? _p;

  Future<void> cargar() async {
    try {
      final p = _p = await SharedPreferences.getInstance();
      bombillos = p.getInt('bombillos') ?? 0;
      mangos = p.getInt('mangos') ?? 0;
      xp = p.getInt('xp') ?? 0;
      musica = p.getBool('musica') ?? true;
      compras.addAll(p.getStringList('compras') ?? const []);
      articulos.addAll(p.getStringList('articulos') ?? const []);
      // Antes el apagón era el mundo 1 y la inundación el 2; ahora la cueva va de primera.
      final corre = (p.getInt('orden') ?? 1) < 2 ? 1 : 0;
      superados.addAll((p.getStringList('superados') ?? const []).map((s) => int.parse(s) + corre));
      if (corre > 0) {
        await p.setStringList('superados', [for (final s in superados) '$s']);
        await p.setInt('orden', 2);
      }
      for (final id in p.getStringList('puesto') ?? const <String>[]) {
        final a = articulo(id);
        if (a != null) puesto[a.ranura] = id;
      }
      // La vida extra ya no existe (siempre se empieza con 3): se devuelven sus bombillos.
      if (compras.remove('vida')) {
        bombillos += 6;
        await _guardar();
      }
    } catch (e) {
      debugPrint('Progreso: $e');
    }
    notifyListeners();
  }

  /// El mundo 1 siempre está abierto; los demás, al completar el anterior.
  bool abierto(int mundo) => mundo == 1 || superados.contains(mundo) || superados.contains(mundo - 1);

  void superar(int mundo, int xpGanado) {
    superados.add(mundo);
    xp += xpGanado;
    _guardar();
  }

  void sumar(int n) {
    bombillos += n;
    _guardar();
  }

  void sumarMangos(int n) {
    mangos += n;
    _guardar();
  }

  bool canjearXp() {
    if (xp < xpCanje) return false;
    xp -= xpCanje;
    mangos += mangosCanje;
    _guardar();
    return true;
  }

  bool tiene(Articulo a) => a.precio == 0 || articulos.contains(a.id);

  /// Compra el artículo si hace falta y se lo pone. false = no alcanzan los mangos.
  bool adquirir(Articulo a, {bool gratis = false}) {
    if (!tiene(a)) {
      if (!gratis) {
        if (mangos < a.precio) return false;
        mangos -= a.precio;
      }
      articulos.add(a.id);
    }
    puesto = ponerse(puesto, a);
    _guardar();
    return true;
  }

  void quitar(Articulo a) {
    puesto = {...puesto}..remove(a.ranura);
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
      await _p?.setInt('mangos', mangos);
      await _p?.setInt('xp', xp);
      await _p?.setBool('musica', musica);
      await _p?.setStringList('compras', [...compras]);
      await _p?.setStringList('articulos', [...articulos]);
      await _p?.setStringList('puesto', [...puesto.values]);
      await _p?.setStringList('superados', [for (final s in superados) '$s']);
    } catch (e) {
      debugPrint('Progreso: $e');
    }
  }
}
