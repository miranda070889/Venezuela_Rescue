/// Lo que Pet Battle necesita para pelear en línea, sin saber de Firebase: lo pone lib/mascotas_conexion.dart.
///
/// Los dos teléfonos llevan el mismo combate (combate.dart es igual con la misma semilla y las mismas
/// órdenes): solo se mandan las órdenes de cada turno. Quien abrió la sala es el bando 0.
library;

import 'combate.dart';
import 'mascotas.dart';

/// Las salas: una para el 1 vs 1 y otra para el 2 vs 2 (cada jugador con dos mascotas).
int salaMascotas(int porEquipo) => porEquipo == 2 ? 2002 : 2001;

abstract class ConexionMascotas {
  /// Hay cómo conectarse.
  bool get disponible;

  /// Busca rival en la sala de [porEquipo] mascotas. [datos]: lo que el rival necesita saber (ver
  /// [datosDe]). null: se canceló.
  Future<RivalEnLinea?> buscar({required int porEquipo, required List<String> datos});

  Future<void> cancelar();
}

class RivalEnLinea {
  const RivalEnLinea({required this.nombre, required this.datos, required this.semilla, required this.anfitrion, required this.canal});
  final String nombre;
  final List<String> datos;
  final int semilla;

  /// Este jugador abrió la sala: es el bando 0.
  final bool anfitrion;
  final CanalMascotas canal;
}

abstract class CanalMascotas {
  /// Las órdenes del rival (ver [ordenATexto]); null: se fue.
  Stream<List<int>?> get llegan;

  void mandar(List<int> orden);

  Future<void> salir();
}

/// Lo que viaja de las mascotas de un jugador: cada una con su reparto, y la duración que escogió.
List<String> datosDe(List<(Mascota, Reparto)> equipo, Duracion d) => [for (final (m, r) in equipo) 'mascota:${m.id}:${r.texto}', 'duracion:${d.name}'];

/// Lo que mandó el rival; null si no sirve (otra versión, o no trae [porEquipo] mascotas válidas).
({List<(Mascota, Reparto)> equipo, Duracion duracion})? leerDatos(List<String> datos, int porEquipo) {
  final equipo = <(Mascota, Reparto)>[];
  var d = Duracion.normal;
  for (final x in datos) {
    final partes = x.split(':');
    if (partes.length == 3 && partes[0] == 'mascota') {
      final m = mascotaDe(partes[1]), r = Reparto.deTexto(partes[2]);
      if (m == null || r == null) return null;
      equipo.add((m, r));
    } else if (partes.length == 2 && partes[0] == 'duracion') {
      d = Duracion.de(partes[1]);
    }
  }
  return equipo.length == porEquipo ? (equipo: equipo, duracion: d) : null;
}

/// Una orden de un turno, como viaja: [turno, 0 poder / 1 cambio, número, 0, 0, 0].
List<int> ordenATexto(int turno, Orden o) => [turno, if (o is Cambiar) 1 else 0, switch (o) { UsarPoder(:final i) => i, Cambiar(:final i) => i }, 0, 0, 0];

(int, Orden)? leerOrden(List<int> d) {
  if (d.length < 3 || d[0] < 0 || d[2] < 0 || d[2] > 9) return null;
  return (d[0], d[1] == 1 ? Cambiar(d[2]) : UsarPoder(d[2]));
}
