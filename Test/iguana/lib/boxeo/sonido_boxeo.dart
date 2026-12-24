/// Los efectos del boxeo (assets/boxeo/). Si el equipo no puede sonar, la pelea sigue igual.
library;

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class SonidoBoxeo {
  SonidoBoxeo({this.activo = true});
  final bool activo;
  static const _volumen = {'jab': .7, 'fuerte': .9, 'cuerpo': .8, 'bloqueo': .6, 'aire': .35, 'potente': 1.0, 'campana': .8, 'ovacion': .75, 'caida': .9, 'conteo': .5, 'madera': .8, 'metal': .55, 'malla': .8, 'vacio': .9, 'rompe': 1.0, 'explosion': 1.0, 'agua': .9, 'alarma': .6};
  final _p = <String, List<AudioPlayer>>{};
  final _turno = <String, int>{};
  final _ocupados = <AudioPlayer>{};
  bool _cerrado = false;

  Future<void> cargar() async {
    if (!activo) return;
    for (final e in _volumen.entries) {
      for (var k = 0; k < 2 && !_cerrado; k++) {
        try {
          // Sin avisos de posición: si no, cada reproductor le pregunta al teléfono en cada cuadro.
          final p = AudioPlayer()..positionUpdater = null;
          (_p[e.key] ??= []).add(p);
          await p.setPlayerMode(PlayerMode.lowLatency);
          await p.setReleaseMode(ReleaseMode.stop);
          await p.setSource(AssetSource('boxeo/${e.key}.wav'));
          await p.setVolume(e.value);
        } catch (x) {
          debugPrint('Boxeo: $x');
        }
      }
    }
  }

  void suena(String n) {
    final l = _p[n];
    if (_cerrado || l == null || l.isEmpty || _ocupados.length > 5) return;
    final k = _turno[n] = ((_turno[n] ?? -1) + 1) % l.length, p = l[k];
    if (!_ocupados.add(p)) return;
    unawaited(() async {
      try {
        await () async {
          await p.stop();
          if (!_cerrado) await p.resume();
        }().timeout(const Duration(milliseconds: 1500));
      } catch (x) {
        debugPrint('Boxeo: $x');
      }
      _ocupados.remove(p);
    }());
  }

  // --- El público de fondo: una bulla que no para y sube con los golpes buenos. ---------------

  static const _calma = .34;
  AudioPlayer? _fondo;
  double _animo = 0, _puesto = _calma, _falta = 0;
  bool _quiere = false;

  void ambiente(bool si) {
    if (!activo || _cerrado || si == _quiere) return;
    _quiere = si;
    unawaited(() async {
      try {
        var p = _fondo;
        if (p == null) {
          if (!si) return;
          p = _fondo = AudioPlayer()..positionUpdater = null;
          await p.setReleaseMode(ReleaseMode.loop);
          await p.setSource(AssetSource('boxeo/ambiente.wav'));
          await p.setVolume(_calma);
        }
        // Lo último que se pidió es lo que vale.
        _quiere && !_cerrado ? await p.resume() : await p.pause();
      } catch (x) {
        debugPrint('Boxeo: $x');
      }
    }());
  }

  // --- La música de la pantalla de escoger: una por modalidad, con el público encima. ---------

  static const _volumenMusica = .55;
  AudioPlayer? _musica;
  bool _quiereMusica = false;

  /// Suena [cual] (assets/boxeo/musica_*.ogg) dando vueltas, o se calla (null). Al volver, sigue donde
  /// iba.
  void musica(String? cual) {
    final si = cual != null;
    if (!activo || _cerrado || si == _quiereMusica) return;
    _quiereMusica = si;
    unawaited(() async {
      try {
        var p = _musica;
        if (p == null) {
          if (!si) return;
          p = _musica = AudioPlayer()..positionUpdater = null;
          await p.setReleaseMode(ReleaseMode.loop);
          await p.setSource(AssetSource('boxeo/musica_$cual.ogg'));
          await p.setVolume(_volumenMusica);
        }
        // Lo último que se pidió es lo que vale.
        _quiereMusica && !_cerrado ? await p.resume() : await p.pause();
      } catch (x) {
        debugPrint('Boxeo: $x');
      }
    }());
  }

  /// El público se emociona ([cuanto]: 0..1) y después se va calmando.
  void animar(double cuanto) => _animo = (_animo + cuanto).clamp(0.0, 1.0);

  void pasar(double dt) {
    _animo -= _animo * dt * .35;
    _falta -= dt;
    final v = _calma + (1 - _calma) * .9 * _animo;
    // Pocas órdenes al equipo: solo si cambia de verdad.
    if (_falta > 0 || (v - _puesto).abs() < .05 || _fondo == null || _cerrado) return;
    _falta = .25;
    _puesto = v;
    unawaited(_fondo!.setVolume(v).catchError((Object x) => debugPrint('Boxeo: $x')));
  }

  void cerrar() {
    _cerrado = true;
    final fondos = [?_fondo, ?_musica];
    _fondo = _musica = null;
    for (final p in [...fondos, ..._p.values.expand((l) => l)]) {
      unawaited(p.dispose().catchError((Object x) => debugPrint('Boxeo: $x')));
    }
    _p.clear();
  }
}
