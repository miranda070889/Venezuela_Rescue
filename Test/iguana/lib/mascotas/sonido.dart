/// Los sonidos de Pet Battle (assets/mascotas/, hechos por herramientas/sonidos_mascotas.py): la música
/// de fondo del combate y los efectos de cada cosa que pasa. Si el equipo no puede sonar, se juega igual.
library;

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class SonidoMascotas {
  SonidoMascotas({this.activo = true});
  final bool activo;

  static const _volumen = {
    'golpe': .8, 'critico': .95, 'fuego': .85, 'tierra': .9, 'aliento': .8, 'escudo': .7, 'cura': .7, 'rugido': .9, 'aullido': .9,
    'estado': .65, 'falla': .6, 'cae': .9, 'entra': .7, 'renacer': .95, 'victoria': .9, 'derrota': .85, 'toque': .5,
  };
  final _p = <String, List<AudioPlayer>>{};
  final _turno = <String, int>{};
  AudioPlayer? _musica;
  bool _cerrado = false;

  Future<void> cargar() async {
    if (!activo) return;
    for (final e in _volumen.entries) {
      // Dos de los que suenan seguido (los golpes de varias mordidas), uno de los demás.
      final n = const {'golpe', 'critico', 'toque'}.contains(e.key) ? 2 : 1;
      for (var k = 0; k < n && !_cerrado; k++) {
        try {
          final p = AudioPlayer()..positionUpdater = null;
          (_p[e.key] ??= []).add(p);
          await p.setPlayerMode(PlayerMode.lowLatency);
          await p.setReleaseMode(ReleaseMode.stop);
          await p.setSource(AssetSource('mascotas/${e.key}.wav'));
          await p.setVolume(e.value);
        } catch (x) {
          debugPrint('Mascotas: $x');
        }
      }
    }
  }

  void suena(String n) {
    final l = _p[n];
    if (_cerrado || l == null || l.isEmpty) return;
    final k = _turno[n] = ((_turno[n] ?? -1) + 1) % l.length, p = l[k];
    unawaited(() async {
      try {
        await p.stop();
        if (!_cerrado) await p.resume();
      } catch (x) {
        debugPrint('Mascotas: $x');
      }
    }());
  }

  /// La música de fondo, dando vueltas (o callada).
  void musica(bool si) {
    if (!activo || _cerrado) return;
    unawaited(() async {
      try {
        var p = _musica;
        if (p == null) {
          if (!si) return;
          p = _musica = AudioPlayer()..positionUpdater = null;
          await p.setReleaseMode(ReleaseMode.loop);
          await p.setSource(AssetSource('mascotas/musica_mascotas.ogg'));
          await p.setVolume(.45);
        }
        si && !_cerrado ? await p.resume() : await p.pause();
      } catch (x) {
        debugPrint('Mascotas: $x');
      }
    }());
  }

  void cerrar() {
    _cerrado = true;
    for (final p in [?_musica, ..._p.values.expand((l) => l)]) {
      unawaited(p.dispose().catchError((Object x) => debugPrint('Mascotas: $x')));
    }
    _musica = null;
    _p.clear();
  }
}
