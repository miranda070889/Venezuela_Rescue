/// La bolsa de las pistas: en qué orden salen. Un sorteo nuevo en cada carrera repetía mucho (con cinco de veinte, casi siempre
/// volvía a salir alguna de la anterior). Aquí cada teléfono recuerda cuántas veces corrió cada una, y salen primero las que
/// menos se han corrido entre todos los que van a jugar; entre iguales, al azar. Así todas salen lo mismo.
library;

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pista.dart';

class BolsaPistas {
  BolsaPistas(this._donde);

  /// Con qué nombre se guarda: las carreras en línea y las prácticas llevan cada una la suya.
  final String _donde;

  /// Por la semilla de cada pista, que no cambia aunque la lista crezca: las veces que se corrió.
  final _veces = <int, int>{};

  /// Las de la última carrera: a igualdad, esperan.
  final _ultimas = <int>{};

  Future<void> leer() async {
    try {
      final l = (await SharedPreferences.getInstance()).getStringList(_donde) ?? const [];
      for (final t in l) {
        final p = t.split(':').map(int.tryParse).toList();
        if (p case [final int semilla, final int veces, final int ultima]) {
          _veces[semilla] = veces;
          if (ultima == 1) _ultimas.add(semilla);
        }
      }
    } catch (e) {
      debugPrint('Rally: $e');
    }
  }

  Future<void> _guardar() async {
    try {
      await (await SharedPreferences.getInstance()).setStringList(_donde, [for (final e in _veces.entries) '${e.key}:${e.value}:${_ultimas.contains(e.key) ? 1 : 0}']);
    } catch (e) {
      debugPrint('Rally: $e');
    }
  }

  /// Empieza otra carrera.
  void nueva() => _ultimas.clear();

  /// Se dio la salida en la pista [i]. Las que no se llegan a correr no cuentan.
  void corrio(int i) {
    // Todas quedan anotadas desde la primera carrera: si no, las que faltan parecerían ya corridas.
    final van = [for (var k = 0; k < etapas.length; k++) _de(k)], s = etapas[i].semilla;
    for (final (k, v) in van.indexed) {
      _veces[etapas[k].semilla] = v;
    }
    _veces[s] = van[i] + 1;
    _ultimas.add(s);
    _guardar();
  }

  /// Las de una pista recién agregada son las de la que menos tiene: si contara desde cero, saldría en todas las carreras.
  int _de(int i) => _veces[etapas[i].semilla] ?? (_veces.isEmpty ? 0 : _veces.values.reduce(min));

  /// Una letra por pista, para mandarlo a la sala: las veces de más sobre la que menos tiene, y si salió en la última.
  String get texto {
    final v = [for (var i = 0; i < etapas.length; i++) _de(i)], menos = v.reduce(min);
    return [for (var i = 0; i < v.length; i++) (min(v[i] - menos, 17) * 2 + (_ultimas.contains(etapas[i].semilla) ? 1 : 0)).toRadixString(36)].join();
  }

  /// Las [cuantas] pistas que tocan, sin repetir ninguna. [historias]: el [texto] de cada jugador.
  static List<int> saca(int cuantas, Iterable<String> historias, Random azar) {
    final veces = List.filled(etapas.length, 0), ultima = List.filled(etapas.length, 0);
    for (final h in historias) {
      if (h.length != etapas.length) continue;
      for (var i = 0; i < h.length; i++) {
        final q = int.tryParse(h[i], radix: 36) ?? 0;
        veces[i] += q ~/ 2;
        ultima[i] += q % 2;
      }
    }
    final l = [for (var i = 0; i < etapas.length; i++) i]..shuffle(azar);
    final puesto = {for (final (k, i) in l.indexed) i: k};
    l.sort((a, b) => veces[a] != veces[b] ? veces[a] - veces[b] : ultima[a] != ultima[b] ? ultima[a] - ultima[b] : puesto[a]! - puesto[b]!);
    // El orden dentro de la carrera también es al azar.
    return l.take(cuantas).toList()..shuffle(azar);
  }

  /// Lo mismo, solo con lo que recuerda este teléfono; [primera]: la que se escogió para empezar.
  List<int> tocan(int cuantas, Random azar, {int? primera}) {
    if (primera == null) return saca(cuantas, [texto], azar);
    final l = saca(min(etapas.length, cuantas + 1), [texto], azar)..remove(primera);
    return [primera, ...l.take(cuantas - 1)];
  }
}
