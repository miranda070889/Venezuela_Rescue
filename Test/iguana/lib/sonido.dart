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
    'sismo': .9, 'derrumbe': .9, 'timbre': .8, 'raton': .45, 'graznido': .4, //
    'soltar': .5, 'vapor': .45, 'apagado': .8, 'tornado': .6, 'llamarada': .55, 'aguila': .6,
    'canon': .7, 'canonazo': .95, 'mecha': .35, 'zambullida': .6, 'corrientazo': .5, 'libre': .8, 'canto': .5, 'grito': .55, 'burbujas': .35,
  };
  /// Reproductores de cada efecto, en modo de baja latencia (SoundPool en Android).
  /// Los de MediaPlayer se acumulaban y, al terminar en mal estado, cerraban el juego.
  final _efectosCargados = <String, List<AudioPlayer>>{};
  final _turno = <String, int>{};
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
      await _seguro(() async {
        final varios = const {'luz', 'golpe', 'fuego', 'chorro', 'tierra'}.contains(n) ? 3 : 2;
        _efectosCargados[n] = [
          for (var k = 0; k < varios; k++)
            await () async {
              final p = AudioPlayer();
              await p.setPlayerMode(PlayerMode.lowLatency);
              await p.setReleaseMode(ReleaseMode.stop);
              await p.setSource(AssetSource('audio/$n.wav'));
              return p;
            }(),
        ];
      });
    }
  }

  void efecto(String n) {
    final l = _efectosCargados[n];
    if (_silencio || l == null || l.isEmpty) return;
    final t = _reloj.elapsedMilliseconds;
    if (t - (_ultimo[n] ?? -999) < 70) return;
    _ultimo[n] = t;
    // Se turnan: así un sonido puede sonar encima del anterior.
    final k = _turno[n] = ((_turno[n] ?? -1) + 1) % l.length;
    final p = l[k];
    unawaited(_seguro(() async {
      await p.stop();
      await p.setVolume(_efectos[n]!);
      await p.resume();
    }));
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
