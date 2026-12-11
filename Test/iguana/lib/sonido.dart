import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

/// Música y efectos. Si el equipo no puede reproducir algo, el juego sigue igual.
class Sonido {
  static const _efectos = {
    'salto': .45, 'luz': .22, 'golpe': .5, 'iguana': .6, 'mango': .55, 'vida': .8, 'poste': .8, //
    'dano': .8, 'muerte': .8, 'chispa': .4, 'lanza': .6, 'piedra': .8, 'escudo': .5, 'bloqueo': .7,
    'roto': .7, 'ruge': .8, 'victoria': .9, 'agua': .5, 'desague': .8, //
    'fuego': .3, 'chorro': .25, 'tierra': .4, 'compra': .6, //
    'chillido': .45, 'siseo': .5, 'corneta': .8, //
    'sismo': .9, 'derrumbe': .9, 'timbre': .8, 'raton': .45, 'graznido': .4,
  };
  final _pools = <String, AudioPool>{};
  final _ultimo = <String, int>{};
  final _reloj = Stopwatch()..start();
  String? _pista;
  static const _volMusica = .18;
  bool _silencio = false, _sinMusica = false;
  bool get silencio => _silencio;
  bool get sinMusica => _sinMusica;
  double _fuerza = 1;
  double get _vol => _silencio || _sinMusica ? 0 : _volMusica * _fuerza;

  /// Qué tan fuerte suena la música (la bulla de las cornetas baja al alejarse).
  void fuerza(double f) {
    if (f == _fuerza || ((f - _fuerza).abs() < .06 && f != 1)) return;
    _fuerza = f;
    _aplicar();
  }

  Future<void> _seguro(Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      debugPrint('Sonido: $e');
    }
  }

  Future<void> cargar() async {
    // Que los efectos no interrumpan la música.
    await _seguro(() => AudioPlayer.global.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build()));
    await _seguro(() async => FlameAudio.bgm.initialize());
    for (final n in _efectos.keys) {
      await _seguro(() async => _pools[n] = await FlameAudio.createPool('$n.wav', minPlayers: 1, maxPlayers: const {'luz', 'golpe', 'fuego', 'chorro', 'tierra'}.contains(n) ? 4 : 2));
    }
  }

  void efecto(String n) {
    final p = _pools[n];
    if (_silencio || p == null) return;
    final t = _reloj.elapsedMilliseconds;
    if (t - (_ultimo[n] ?? -999) < 70) return;
    _ultimo[n] = t;
    unawaited(_seguro(() async => p.start(volume: _efectos[n]!)));
  }

  void musica(String? pista) {
    if (pista == _pista) return;
    _pista = pista;
    unawaited(_seguro(() async {
      pista == null ? await FlameAudio.bgm.stop() : await FlameAudio.bgm.play('$pista.wav', volume: _vol);
    }));
  }

  void pausa(bool v) => unawaited(_seguro(() async => v ? FlameAudio.bgm.pause() : FlameAudio.bgm.resume()));

  void _aplicar() => unawaited(_seguro(() => FlameAudio.bgm.audioPlayer.setVolume(_vol)));

  /// Todo el sonido.
  void alternar() {
    _silencio = !_silencio;
    _aplicar();
  }

  /// Solo la música de fondo; los efectos siguen.
  void alternarMusica() => ponerMusica(_sinMusica);

  void ponerMusica(bool v) {
    _sinMusica = !v;
    _aplicar();
  }
}
