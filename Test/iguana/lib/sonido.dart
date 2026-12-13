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
    'trueno': .85, 'retumbo': .45,
  };
  /// Reproductores de cada efecto, en modo de baja latencia (SoundPool en Android).
  /// Los de MediaPlayer se acumulaban y, al terminar en mal estado, cerraban el juego.
  final _efectosCargados = <String, List<AudioPlayer>>{};
  final _turno = <String, int>{};
  final _ultimo = <String, int>{};

  /// Reproductores que todavía no terminan de atender la orden anterior.
  final _ocupados = <AudioPlayer>{};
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
              // El volumen de cada efecto no cambia: se pone una sola vez.
              await p.setVolume(_efectos[n]!);
              return p;
            }(),
        ];
      });
    }
  }

  /// Cuántos efectos pueden estar esperando al sistema de sonido a la vez. Si el equipo va
  /// cargado, los de más se saltan: así nunca se forma una cola que siga sonando tarde.
  static const _maxEnCurso = 6;

  /// Cambia al salir de una misión: lo que estaba por sonar de la misión anterior ya no suena.
  int _tanda = 0;

  void efecto(String n) {
    final l = _efectosCargados[n];
    if (_silencio || l == null || l.isEmpty || _ocupados.length >= _maxEnCurso) return;
    final t = _reloj.elapsedMilliseconds;
    if (t - (_ultimo[n] ?? -999) < 70) return;
    _ultimo[n] = t;
    // Se turnan: así un sonido puede sonar encima del anterior.
    final k = _turno[n] = ((_turno[n] ?? -1) + 1) % l.length;
    final p = l[k];
    // Si el anterior de este reproductor no ha respondido, se salta este sonido en vez de
    // hacer cola: las órdenes acumuladas dejaban el audio trabado.
    if (!_ocupados.add(p)) return;
    final tanda = _tanda;
    unawaited(_seguro(() async {
      try {
        await p.stop();
        if (tanda == _tanda && !_silencio) await p.resume();
      } finally {
        _ocupados.remove(p);
      }
    }));
  }

  /// Al salir de una misión: los efectos que todavía no arrancan ya no suenan.
  void callarEfectos() => _tanda++;

  // La música se maneja con una sola fila de órdenes: se anota lo que se quiere (pista y
  // pausa) y un solo ciclo lo va aplicando, siempre con lo último que se pidió. Antes, poner
  // y quitar la música casi al mismo tiempo se mezclaban a medias y la música quedaba muda.
  String? _sonando;
  bool _pausada = false, _enPausa = false, _ajustando = false;

  void musica(String? pista) {
    if (pista == _pista) return;
    _pista = pista;
    _pausada = false;
    _ajustar();
  }

  void pausa(bool v) {
    _pausada = v;
    _ajustar();
  }

  Future<void> _ajustar() async {
    if (_ajustando) return; // El ciclo que ya corre verá lo nuevo.
    _ajustando = true;
    try {
      // Con un tope de vueltas, por si el equipo no puede reproducir nada.
      for (var vuelta = 0; vuelta < 8; vuelta++) {
        final pista = _pista, pausada = _pausada && pista != null;
        if (pista == _sonando && pausada == _enPausa) break;
        await _seguro(() async {
          if (pista != _sonando) {
            pista == null ? await FlameAudio.bgm.stop() : await FlameAudio.bgm.play('$pista.wav', volume: _vol);
            _enPausa = false;
          }
          if (pista != null && pausada != _enPausa) {
            pausada ? await FlameAudio.bgm.pause() : await FlameAudio.bgm.resume();
          }
        });
        _sonando = pista;
        _enPausa = pausada;
      }
    } finally {
      _ajustando = false;
    }
  }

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
