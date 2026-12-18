/// El fantasma del récord: cómo se graba una partida y cómo se vuelve a ver.
/// Solo es visual: no toca ni colisiona con nada del [Mundo].
library;

import 'dart:io' show gzip;
import 'dart:typed_data';

import 'mundo.dart';

/// Versión de los recorridos. Súbela si cambia el trazado de las misiones: los récords
/// anteriores quedan aparte, porque su fantasma ya no coincidiría con el nivel.
const versionFantasma = 1;

/// Segundos entre muestra y muestra (10 por segundo).
const pasoMuestra = .1;

/// Cada muestra: x (4 bytes), y (2) y las banderas (1).
const _largo = 7;

/// Tope: 20 minutos. Una partida más larga no se publica.
const maxMuestras = 12000;

/// Cómo se mueve el jugador en ese momento.
/// [camion]: el mundo 9; ahí x es lo que avanzó por la carretera e y, dónde va de lado a lado.
/// [patrulla]: el mundo 14; ahí (x, y) es el punto del plano de la ciudad.
enum Modo { pie, bici, nado, avion, moto, camion, vagon, patrulla }

/// Cómo se mueve el jugador ahora (para dibujar al fantasma o al rival del duelo).
Modo modoDe(Mundo m) => m.carrera != null
    ? Modo.camion
    : m.persecucion != null
    ? Modo.patrulla
    : m.vuelo
    ? Modo.avion
    : m.lago
    ? Modo.moto
    : m.buceo || m.nada && m.muerto < 0
    ? Modo.nado
    : m.sismo
    ? Modo.bici
    : m.enVagon
    ? Modo.vagon
    : Modo.pie;

/// Gana quien tenga más estrellas y, con las mismas, el menor tiempo.
bool superaRecord(int estrellas, double tiempo, Fantasma? record) =>
    record == null || estrellas > record.estrellas || (estrellas == record.estrellas && tiempo < record.tiempo);

/// La partida que se está jugando: se anota dónde va el jugador.
class Grabacion {
  final _b = <int>[];
  int get muestras => _b.length ~/ _largo;
  bool get completa => muestras > 0 && muestras < maxMuestras;

  void tomar(Mundo m) {
    while (muestras < maxMuestras && m.tiempo >= muestras * pasoMuestra) {
      agregar(m.x, m.y, izq: m.dir < 0, suelo: m.suelo, agachado: m.agachado, oculto: m.muerto >= 0 || m.entrando >= 0, modo: modoDe(m));
    }
  }

  void agregar(double x, double y, {bool izq = false, bool suelo = true, bool agachado = false, bool oculto = false, Modo modo = Modo.pie}) {
    final xi = x.round(), yi = y.round().clamp(-32768, 32767);
    _b
      ..add(xi & 0xff)
      ..add((xi >> 8) & 0xff)
      ..add((xi >> 16) & 0xff)
      ..add((xi >> 24) & 0xff)
      ..add(yi & 0xff)
      ..add((yi >> 8) & 0xff)
      ..add((izq ? 1 : 0) | (suelo ? 2 : 0) | (agachado ? 4 : 0) | (oculto ? 8 : 0) | modo.index << 4);
  }

  /// Comprimida para subirla: una misión larga pesa unos pocos KB.
  Uint8List comprimir() => Uint8List.fromList(gzip.encode(_b));
}

/// Dónde está y qué hace el fantasma en un instante.
typedef Pose = ({double x, double y, double vx, double vy, bool izq, bool suelo, bool agachado, bool oculto, Modo modo});

/// El récord de una misión: de quién es, cuánto hizo y su recorrido.
class Fantasma {
  Fantasma({required this.nombre, required this.sexo, required this.puesto, required this.estrellas, required this.tiempo, required this.datos})
    : _d = ByteData.sublistView(Uint8List.fromList(gzip.decode(datos)));

  final String nombre, sexo;

  /// Lo que llevaba puesto (ids de la tienda).
  final List<String> puesto;
  final int estrellas;
  final double tiempo;

  /// La grabación comprimida, tal como se guarda.
  final Uint8List datos;
  final ByteData _d;

  int get muestras => _d.lengthInBytes ~/ _largo;

  /// La pose en el segundo [t]; al terminar su recorrido se queda en la meta. null = sin datos.
  Pose? en(double t) {
    final n = muestras;
    if (n == 0 || t < 0) return null;
    final u = t / pasoMuestra, i = u.floor().clamp(0, n - 1), j = (i + 1).clamp(0, n - 1);
    final a = i * _largo, b = j * _largo;
    final ax = _d.getInt32(a, Endian.little).toDouble(), ay = _d.getInt16(a + 4, Endian.little).toDouble();
    var dx = _d.getInt32(b, Endian.little) - ax, dy = _d.getInt16(b + 4, Endian.little) - ay;
    final f = (u - i).clamp(0.0, 1.0), k = _d.getUint8(a + 6);
    // Reapareció en otro lado: no se desliza por el mapa. El camión sí avanza mucho en cada muestra.
    final modo = k >> 4;
    if (dx.abs() > (modo == Modo.camion.index || modo == Modo.patrulla.index ? 900 : 200) || dy.abs() > (modo == Modo.patrulla.index ? 900 : 200)) dx = dy = 0;
    return (
      x: ax + dx * f,
      y: ay + dy * f,
      vx: dx / pasoMuestra,
      vy: dy / pasoMuestra,
      izq: k & 1 != 0,
      suelo: k & 2 != 0,
      agachado: k & 4 != 0,
      oculto: k & 8 != 0,
      modo: Modo.values[(k >> 4).clamp(0, Modo.values.length - 1)],
    );
  }
}
