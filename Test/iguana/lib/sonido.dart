import 'dart:async';

import 'package:flame_audio/bgm.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/widgets.dart';

/// Lo que la música necesita del equipo. En las pruebas se cambia por uno de mentira para
/// ver que el juego se recupera cuando el reproductor se traba.
abstract class MotorMusica {
  Future<void> poner(String pista, double volumen);
  Future<void> parar();
  Future<void> pausar();
  Future<void> seguir();
  Future<void> volumen(double v);

  /// Si de verdad está sonando.
  bool get sonando;

  /// Cambia el reproductor por uno nuevo: el anterior quedó trabado o lo cortó el sistema.
  Future<void> renovar();
}

/// La música de verdad, con el reproductor de fondo de Flame (se pausa sola si la app se va
/// al fondo y vuelve a sonar al regresar).
class MotorFlame implements MotorMusica {
  Bgm get _b => FlameAudio.bgm;

  @override
  Future<void> poner(String pista, double volumen) => _b.play('$pista.wav', volume: volumen);
  @override
  Future<void> parar() => _b.stop();
  @override
  Future<void> pausar() => _b.pause();
  @override
  Future<void> seguir() => _b.resume();
  @override
  Future<void> volumen(double v) => _b.audioPlayer.setVolume(v);
  @override
  bool get sonando => _b.audioPlayer.state == PlayerState.playing;

  @override
  Future<void> renovar() async {
    final viejo = _b.audioPlayer;
    _b.audioPlayer = sinPosicion(AudioPlayer()..audioCache = viejo.audioCache);
    // El viejo se suelta sin esperarlo: si está trabado, no debe trabar al nuevo.
    unawaited(() async {
      try {
        await viejo.dispose();
      } catch (_) {}
    }());
    await _b.audioPlayer.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build());
  }
}

/// Quita a [p] el aviso de posición. Por defecto, mientras un reproductor está "sonando",
/// audioplayers le pregunta al teléfono en qué segundo va EN CADA CUADRO. Los efectos cortos
/// (SoundPool) nunca avisan que terminaron, así que cada efecto que había sonado una vez seguía
/// preguntando para siempre: decenas de llamadas por cuadro que ahogaban el hilo principal del
/// teléfono (que en Android es el mismo del juego). Por eso los sonidos salían tarde, después
/// se callaban del todo, y al final Android daba el juego por congelado. El juego nunca usa la
/// posición: se quita a todos.
AudioPlayer sinPosicion(AudioPlayer p) => p..positionUpdater = null;

/// Música y efectos. Si el equipo no puede reproducir algo, el juego sigue igual.
class Sonido {
  Sonido({MotorMusica? motor, int Function()? ahora}) : _motor = motor ?? MotorFlame(), _ahora = ahora ?? _relojReal;

  static final _cronometro = Stopwatch()..start();
  static int _relojReal() => _cronometro.elapsedMilliseconds;

  final MotorMusica _motor;
  final int Function() _ahora;

  static const _efectos = {
    'salto': .45, 'luz': .22, 'golpe': .5, 'iguana': .6, 'mango': .55, 'vida': .8, 'poste': .8, //
    'dano': .8, 'muerte': .8, 'chispa': .4, 'lanza': .6, 'piedra': .8, 'escudo': .5, 'bloqueo': .7,
    'roto': .7, 'ruge': .8, 'victoria': .9, 'agua': .5, 'desague': .8, //
    'fuego': .3, 'chorro': .25, 'tierra': .4, 'compra': .6, //
    'chillido': .45, 'siseo': .5, 'corneta': .8, //
    'sismo': .9, 'derrumbe': .9, 'timbre': .8, 'raton': .45, 'graznido': .4, //
    'soltar': .5, 'vapor': .45, 'apagado': .8, 'tornado': .6, 'llamarada': .55, 'aguila': .6,
    'canon': .7, 'canonazo': .95, 'mecha': .35, 'zambullida': .6, 'corrientazo': .5, 'libre': .8, 'canto': .5, 'grito': .55, 'burbujas': .35,
    'trueno': 1.0, 'retumbo': .6, 'dormir': .6, 'jaula': .8, 'bolsa': .55, 'compacta': .8,
    'sirena': .4, 'moto': .45, 'frenazo': .5,
  };

  /// Reproductores de cada efecto, en modo de baja latencia (SoundPool en Android).
  /// Los de MediaPlayer se acumulaban y, al terminar en mal estado, cerraban el juego.
  final _efectosCargados = <String, List<AudioPlayer>>{};
  final _turno = <String, int>{};
  final _ultimo = <String, int>{};

  /// Reproductores que todavía no terminan de atender la orden anterior.
  final _ocupados = <AudioPlayer>{};
  String? _pista;
  static const _volMusica = .18;
  bool _silencio = false, _sinMusica = false;
  bool get silencio => _silencio;
  bool get sinMusica => _sinMusica;
  double _fuerza = 1;
  double get _vol => _silencio || _sinMusica ? 0 : _volMusica * _fuerza;

  /// Cuánto se le espera al equipo antes de darlo por trabado. Antes se esperaba sin tope: si
  /// el reproductor no respondía, la música de las misiones siguientes nunca llegaba a sonar.
  static const _topePoner = Duration(seconds: 5), _topeCorto = Duration(seconds: 2), _topeEfecto = Duration(milliseconds: 1500);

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

  /// Hace [f] con un tope de tiempo; dice si salió bien.
  Future<bool> _orden(Future<void> Function() f, Duration tope) async {
    try {
      await f().timeout(tope);
      return true;
    } catch (e) {
      debugPrint('Sonido: $e');
      return false;
    }
  }

  Future<void> cargar() async {
    // Que los efectos no interrumpan la música.
    await _seguro(() => AudioPlayer.global.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build()));
    sinPosicion(FlameAudio.bgm.audioPlayer);
    await _seguro(() async => FlameAudio.bgm.initialize());
    for (final n in _efectos.keys) {
      await _seguro(() async {
        final varios = const {'luz', 'golpe', 'fuego', 'chorro', 'tierra'}.contains(n) ? 3 : 2;
        _efectosCargados[n] = [for (var k = 0; k < varios; k++) await _nuevoEfecto(n)];
      });
    }
  }

  Future<AudioPlayer> _nuevoEfecto(String n) async {
    final p = sinPosicion(AudioPlayer());
    await p.setPlayerMode(PlayerMode.lowLatency);
    await p.setReleaseMode(ReleaseMode.stop);
    await p.setSource(AssetSource('audio/$n.wav'));
    // El volumen de cada efecto no cambia: se pone una sola vez.
    await p.setVolume(_efectos[n]!);
    return p;
  }

  /// Cuántos efectos pueden estar esperando al sistema de sonido a la vez. Si el equipo va
  /// cargado, los de más se saltan: así nunca se forma una cola que siga sonando tarde.
  static const _maxEnCurso = 6;

  /// Cambia al salir de una misión: lo que estaba por sonar de la misión anterior ya no suena.
  int _tanda = 0;

  void efecto(String n) {
    final l = _efectosCargados[n];
    if (_silencio || l == null || l.isEmpty || _ocupados.length >= _maxEnCurso) return;
    final t = _ahora();
    if (t - (_ultimo[n] ?? -999) < 70) return;
    _ultimo[n] = t;
    // Se turnan: así un sonido puede sonar encima del anterior.
    final k = _turno[n] = ((_turno[n] ?? -1) + 1) % l.length;
    final p = l[k];
    // Si el anterior de este reproductor no ha respondido, se salta este sonido en vez de
    // hacer cola: las órdenes acumuladas dejaban el audio trabado.
    if (!_ocupados.add(p)) return;
    final tanda = _tanda;
    unawaited(() async {
      await _orden(() async {
        await p.stop();
        if (tanda == _tanda && !_silencio) await p.resume();
      }, _topeEfecto);
      // Si no respondió a tiempo, igual deja libre su puesto: antes se quedaba ocupándolo
      // para siempre y, con seis así, todos los efectos se callaban.
      _ocupados.remove(p);
    }());
  }

  /// Al salir de una misión: los efectos que todavía no arrancan ya no suenan, y los que se
  /// hayan trabado dejan de contar como ocupados.
  void callarEfectos() {
    _tanda++;
    _ocupados.clear();
  }

  // La música se maneja con una sola fila de órdenes: se anota lo que se quiere (pista y
  // pausa) y un solo ciclo lo va aplicando, siempre con lo último que se pidió. Antes, poner
  // y quitar la música casi al mismo tiempo se mezclaban a medias y la música quedaba muda.

  /// Pista que no es ninguna: el reproductor quedó en un estado desconocido y hay que volver a
  /// ponerla sí o sí.
  static const _desconocida = '\u0000';
  String? _sonando;
  bool _pausada = false, _enPausa = false, _ajustando = false;
  int _ultimoAjuste = 0, _ultimaRevision = 0, _fallos = 0;

  /// Veces seguidas que el vigilante tuvo que volver a poner la misma pista. Si un equipo
  /// informa mal si está sonando, se rinde a las dos para no reiniciar la música a cada rato.
  int _rescates = 0;

  /// Para las pruebas: qué cree el juego que suena.
  @visibleForTesting
  String? get sonando => _sonando;

  /// La música que se pidió (aunque el equipo todavía no la esté tocando).
  String? get pista => _pista;

  void musica(String? pista) {
    if (pista == _pista) return;
    _pista = pista;
    _pausada = false;
    _rescates = 0;
    unawaited(_ajustar());
  }

  void pausa(bool v) {
    _pausada = v;
    unawaited(_ajustar());
  }

  Future<void> _ajustar() async {
    if (_ajustando) return; // El ciclo que ya corre verá lo nuevo.
    _ajustando = true;
    try {
      // Con un tope de vueltas, por si el equipo no puede reproducir nada; el vigilante
      // vuelve a intentarlo más tarde.
      for (var vuelta = 0; vuelta < 4; vuelta++) {
        final pista = _pista, pausada = _pausada && pista != null;
        if (pista == _sonando && pausada == _enPausa) break;
        var bien = true;
        if (pista != _sonando) {
          final vol = _vol;
          bien = await _orden(() => pista == null ? _motor.parar() : _motor.poner(pista, vol), pista == null ? _topeCorto : _topePoner);
          if (bien) {
            _sonando = pista;
            _enPausa = false;
          }
        }
        if (bien && pista != null && pausada != _enPausa) {
          bien = await _orden(pausada ? _motor.pausar : _motor.seguir, _topeCorto);
          if (bien) _enPausa = pausada;
        }
        if (!bien) {
          // Antes se daba por puesta aunque fallara, y la misión quedaba sin música. Ahora
          // el vigilante lo reintenta en un momento; si falla dos veces seguidas, con un
          // reproductor nuevo (sin amontonar órdenes mientras el teléfono está ocupado).
          _sonando = _desconocida;
          _enPausa = false;
          if (++_fallos >= 2) {
            _fallos = 0;
            await _orden(_motor.renovar, _topeCorto);
          }
          break;
        }
        _fallos = 0;
      }
    } finally {
      _ajustando = false;
      _ultimoAjuste = _ahora();
    }
  }

  /// Lo llama el juego en cada cuadro. Cada dos segundos revisa que suene lo que debe: si una
  /// orden quedó a medias o el sistema calló la música (otra app, una llamada, el equipo
  /// cargado), la vuelve a poner.
  void vigilar() {
    final t = _ahora();
    if (t - _ultimaRevision < 2000 || _ajustando) return;
    _ultimaRevision = t;
    final pausada = _pausada && _pista != null;
    if (_pista != _sonando || pausada != _enPausa) {
      unawaited(_ajustar());
      return;
    }
    if (_pista == null || pausada || t - _ultimoAjuste < 3000 || !_appAlFrente) return;
    if (_motor.sonando) {
      _rescates = 0;
    } else if (_rescates < 2) {
      _rescates++;
      _sonando = _desconocida;
      unawaited(_ajustar());
    }
  }

  static bool get _appAlFrente {
    try {
      final e = WidgetsBinding.instance.lifecycleState;
      return e == null || e == AppLifecycleState.resumed;
    } catch (_) {
      return true;
    }
  }

  void _aplicar() => unawaited(_orden(() => _motor.volumen(_vol), _topeCorto));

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
