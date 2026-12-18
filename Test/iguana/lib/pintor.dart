import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart' show rootBundle;

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_cascos.dart' show cargarCascos;
import 'arte_barquisimeto.dart';
import 'arte_basurero.dart';
import 'arte_bici.dart';
import 'arte_camion.dart';
import 'arte_carupano.dart';
import 'arte_ciudad.dart';
import 'arte_costa.dart' show cruzRosada;
import 'arte_cueva.dart' show bocaCentro, bocaInicio, caminoBoca;
import 'arte_fauna.dart';
import 'arte_drago.dart';
import 'arte_fenix.dart';
import 'arte_kody.dart';
import 'arte_lago.dart';
import 'arte_malibu.dart';
import 'arte_margarita.dart';
import 'arte_medanos.dart';
import 'arte_merida.dart';
import 'arte_minas.dart';
import 'arte_mascotas.dart';
import 'arte_maturin.dart' show ejeBalancin;
import 'arte_peces.dart';
import 'arte_sanfernando.dart' show rotulo;
import 'arte_vehiculos.dart';
import 'arte_vuelo.dart';
import 'arte_zoo.dart';
import 'arte_personajes.dart';
import 'catalogo.dart' show articulo, vestir;
import 'duelo.dart' show Duelo;
import 'fantasma.dart';
import 'mascotas.dart' show duraRenacer, duraSanado, escalaFenix, mascotaVuela;
import 'modelo.dart';
import 'mundo.dart';

part 'pintor_basurero.dart';
part 'pintor_carrera.dart';
part 'pintor_costa.dart';
part 'pintor_cueva.dart';
part 'pintor_fantasma.dart';
part 'pintor_huida.dart';
part 'pintor_huida2.dart';
part 'pintor_fantasia.dart';
part 'pintor_lago.dart';
part 'pintor_maracaibo.dart';
part 'pintor_persecucion.dart';
part 'pintor_mar.dart';
part 'pintor_medanos.dart';
part 'pintor_minas.dart';
part 'pintor_super.dart';
part 'pintor_vuelo.dart';
part 'pintor_zoo.dart';

const altoVista = 720.0;
const ySuelo = 588.0;
const _paralaje = .5;

class Pintor {
  /// Imágenes de los lugares ya cargadas: con luz y con apagón ('n' y 'n_0').
  /// Solo se tienen en memoria las del mundo que se juega: todas juntas no caben en un teléfono modesto.
  final _img = <String, Image>{};
  final _pedidas = <String>{};

  /// Mientras se recorre el nivel para saber qué imágenes usa, solo se anotan.
  Set<String>? _anotar;

  /// Ya están cargadas las imágenes del mundo que se va a jugar.
  bool listo = true;

  /// Veces que se quiso dibujar un lugar que no estaba cargado (para las pruebas).
  int faltaron = 0;

  /// Memoria que ocupan las imágenes de los lugares, en bytes.
  int get memoria => _img.values.fold(0, (s, im) => s + im.width * im.height * 4);

  /// Sprites y textos ya preparados, y lo que ocupan en bytes (para las pruebas de rendimiento).
  int get sprites => _cache.length + _textos.length;
  int get memoriaSprites => _bytesCache + _textos.values.fold(0, (s, e) => s + e.$1.width * e.$1.height * 4);

  /// Sprites creados desde que se empezó (cada uno es un pequeño tirón): para medir.
  int creados = 0;
  static const _esc = 1.5;

  /// Teléfono lento: se dibujan menos adornos (lluvia, cocuyos, nubes, chispas). Ya no se
  /// activa solo: los efectos se ven siempre. Queda por si algún día se ofrece como opción.
  bool ligero = false;

  /// Ropa del jugador, según lo escogido en la tienda.
  Atuendo atuendo = Atuendo();

  /// El récord de la misión, si hay: se ve como una silueta. Ver pintor_fantasma.dart.
  Fantasma? fantasma;
  Atuendo? _ropaFantasma;
  final _siluetas = <String, Image>{};

  void ponerFantasma(Fantasma? f) {
    for (final im in _siluetas.values) {
      im.dispose();
    }
    _siluetas.clear();
    fantasma = f;
    _ropaFantasma = f == null ? null : vestir({for (final id in f.puesto) ?articulo(id)?.ranura: id}, nina: f.sexo == 'f');
  }

  /// El rival del duelo en línea: se dibuja con sus colores. Ver pintor_fantasma.dart.
  Duelo? duelo;
  Atuendo? _ropaRival;
  final _rivales = <String, Image>{};

  /// Su mascota, que lo sigue con suavidad: dónde va, a qué velocidad, su paso y el último cuadro.
  double _petRivalX = -1e9, _petRivalY = 0, _petRivalV = 0, _petRivalFase = 0, _petRivalT = 0;

  void ponerRival(Duelo? d) {
    for (final im in _rivales.values) {
      im.dispose();
    }
    _rivales.clear();
    _soltarHoja(_hojaRival);
    _hojaRival = null;
    duelo = d;
    _ropaRival = d == null ? null : vestir({for (final id in d.rival.puesto) ?articulo(id)?.ranura: id}, nina: d.rival.sexo == 'f');
  }

  double camX = 0, _t = 0;

  // Mundo 9 (pintor_carrera.dart): la calle preparada, lo de cada cuadro y los búferes.
  _Calle? _calle;
  final _offs = Float64List(_verTramos + 2), _px = Float64List(_verTramos + 2), _py = Float64List(_verTramos + 2), _ps = Float64List(_verTramos + 2);
  final _pos = Float32List(2 * 6 * 30 * _porGrupo + 4000), _col = Int32List(6 * 30 * _porGrupo + 2000);
  // Paredes: hasta 12 pedazos por lado en cada tramo, y el grupo de cerca puede tener ~20 tramos.
  final _tpos = Float32List(2 * 6 * 2 * 12 * 24), _tex = Float32List(2 * 6 * 2 * 12 * 24);
  final _npos = Float32List(2 * 6 * 2 * 12 * 48), _ncol = Int32List(6 * 2 * 12 * 48);

  /// Llamas del turbo del camión (se reusan cada cuadro).
  final _llama = Path();
  final _pintaLlama = Paint()..color = const Color(0xffffc040);
  final _cubetas = List.generate(_verTramos + 2, (_) => <(double, void Function())>[]);
  final _planas = List.generate(_verTramos + 2, (_) => <(double, void Function())>[]);
  final _topes = <(int, int, double, double, double)>[];
  double _camLado = 0, _camAlto = 0;
  double? _camSuave;

  // Mundo 14 (pintor_persecucion.dart): la ciudad preparada, la cámara (dónde está y hacia dónde
  // mira) y los búferes.
  _PlanoCiudad? _plano;

  // Los búferes de los modelos con volumen: los puntos en la pantalla, su color y dónde quedan.
  static const _topeModelo = 8000;
  final _modPos = Float32List(_topeModelo * 2), _modCol = Int32List(_topeModelo);
  final _modProf = Float64List(_topeModelo), _modLat = Float64List(_topeModelo), _modAlto = Float64List(_topeModelo);
  final _modUsado = Uint8List(_topeModelo);

  // Las calcomanías de los vehículos: la propia (con la ropa que tenía) y la del rival.
  (Image, ImageShader)? _hojaVehiculos, _hojaRival;
  Atuendo? _ropaHoja;
  static void _soltarHoja((Image, ImageShader)? h) {
    h?.$2.dispose();
    h?.$1.dispose();
  }
  double? _rumboCam;
  double _ladoCam = 0, _camCx = 0, _camCz = 0, _camSen = 0, _camCos = 1;
  late final _mallaPiso = _Malla(60000), _mallaCaras = _Malla(9000, textura: true), _mallaVelo = _Malla(12000);
  final _lat4 = Float64List(4), _prof4 = Float64List(4);

  // Mundo 10 (pintor_huida.dart): la altura de la cámara sobre la montaña, y cuánto más arriba
  // o abajo de lo normal queda el jugador en la pantalla (para apuntar con el dedo).
  double? _camYHuida;
  double _desvioY = 0;

  // Mundo 11: cuánto baja la cámara al nadar por un canal bajo la arena.
  double _bajaMed = 0;

  /// Mundo 12: cuánto se baja la vista porque el jugador subió una colina (o sube si bucea).
  double _subeMin = 0;
  late Canvas _c;
  late Mundo _m;
  late double _w;

  static Future<Image> _hornear(double w, double alto, double abajo, double l, void Function(Pincel) f) async {
    final rec = PictureRecorder();
    final c = Canvas(rec)
      ..scale(_esc)
      ..translate(0, alto);
    f(Pincel(c, l));
    final pic = rec.endRecording();
    final im = await pic.toImage((w * _esc).ceil(), ((alto + abajo) * _esc).ceil());
    pic.dispose();
    return im;
  }

  /// Dibuja todos los lugares, con apagón (0) y con luz (1).
  /// Solo lo usa herramientas/hornear_arte.dart para crear assets/arte.
  static Stream<(String, Image)> hornearTodo([String solo = '']) async* {
    final todas = {...piezas, 'lejos': const Pieza(1600, 330, _lejos)};
    for (final MapEntry(key: n, value: p) in todas.entries) {
      if (solo.isNotEmpty && !solo.split(',').contains(n)) continue;
      for (final l in [if (!p.fija) 0, 1]) {
        yield ('${n}_$l', await _hornear(p.ancho, p.alto, p.abajo, l.toDouble(), p.dibujar));
      }
    }
  }

  /// Nombre del archivo de un lugar: con luz, o con apagón si no es fijo.
  static String _archivo(String n, bool oscura) => oscura && !(piezas[n]?.fija ?? false) ? '${n}_0' : '${n}_1';

  /// Imagen de un lugar, o null si todavía no está cargada (entonces se pide).
  Image? _imagen(String n, {bool oscura = false}) {
    final a = _archivo(n, oscura);
    if (_anotar != null) {
      _anotar!.add(a);
      return null;
    }
    final im = _img[a];
    if (im == null) {
      faltaron++;
      unawaited(_leer(a));
    }
    return im;
  }

  /// Las imágenes están dibujadas a 1.5x (para pantallas de 1080 de alto). En una pantalla más
  /// pequeña se cargan reducidas: se ven igual y ocupan hasta la mitad de memoria.
  static double? escalaImagenes;
  static double get _escalaCarga {
    if (escalaImagenes != null) return escalaImagenes!;
    final vistas = PlatformDispatcher.instance.views;
    if (vistas.isEmpty) return 1;
    final s = vistas.first.physicalSize;
    if (s.isEmpty) return 1;
    return (s.shortestSide / altoVista / _esc).clamp(.5, 1.0);
  }

  Future<void> _leer(String a) async {
    if (_img.containsKey(a) || !_pedidas.add(a)) return;
    try {
      final d = await rootBundle.load('assets/arte/$a.webp');
      final buf = await ImmutableBuffer.fromUint8List(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes));
      final desc = await ImageDescriptor.encoded(buf);
      final f = _escalaCarga;
      final codec = await desc.instantiateCodec(
        targetWidth: f < .99 ? max(1, (desc.width * f).round()) : null,
        targetHeight: f < .99 ? max(1, (desc.height * f).round()) : null,
      );
      final im = (await codec.getNextFrame()).image;
      codec.dispose();
      desc.dispose();
      buf.dispose();
      if (_pedidas.contains(a)) {
        _img[a] = im;
      } else {
        im.dispose(); // Ya se cambió de mundo.
      }
    } finally {
      _pedidas.remove(a);
    }
  }

  /// Carga todos los lugares de todos los mundos (para las capturas y pruebas).
  Future<void> cargar() async {
    await Future.wait([
      cargarCascos(),
      for (final n in [...piezas.keys, 'lejos'])
        for (final o in [false, true]) _leer(_archivo(n, o)),
    ]);
  }

  /// Antes de jugar un mundo: recorre el nivel para saber qué imágenes usa, carga esas
  /// y suelta las demás. Así la memoria no se llena aunque haya muchos mundos.
  Future<void> prepararNivel(Nivel nivel) async {
    final carga = ++_carga;
    listo = false;
    final usadas = <String>{};
    final (t, cam, suave, mundo) = (_t, camX, _camSuave, _mm);
    _anotar = usadas;
    try {
      void recorrer(void Function(Mundo) poner, double desde, double hasta) {
        final rec = PictureRecorder(), lienzo = Canvas(rec);
        // El mismo mundo para todo el recorrido: crear uno en cada paso era lo más lento.
        final m = Mundo(nivel: nivel);
        for (var x = desde; x <= hasta; x += 400) {
          m.x = x;
          poner(m);
          m.enJefe = x > nivel.inicioJefe;
          _camSuave = null;
          pintar(lienzo, const Size(1600, altoVista), m, 0, hud: false);
        }
        rec.endRecording().dispose();
      }

      // El camión y la patrulla (mundos 9 y 14) no usan los lugares del fondo: su calle se dibuja aparte.
      if (nivel.ruta == null && nivel.ciudad == null) recorrer((m) => m.montado = m.x >= (nivel.muelle ?? -1e9), nivel.desde, nivel.largo);
      if (nivel.margarita) recorrer((m) => m.buceo = true, nivel.fondoMar, nivel.largo);
      if (nivel.boca != null) recorrer((m) => m.dentro = true, nivel.dentro, nivel.largo);
    } finally {
      _anotar = null;
      _t = t;
      camX = cam;
      _camSuave = suave;
      if (mundo != null) _m = mundo;
    }
    // Con apagón también se ven las versiones con luz, y la ciudad lejana tiene las dos.
    for (final a in usadas.toList()) {
      if (a.endsWith('_0')) usadas.add('${a.substring(0, a.length - 2)}_1');
    }
    if (usadas.any((a) => a.startsWith('lejos'))) usadas.addAll(['lejos_0', 'lejos_1']);
    for (final a in _img.keys.where((a) => !usadas.contains(a)).toList()) {
      _img.remove(a)!.dispose();
    }
    _pedidas.removeWhere((a) => !usadas.contains(a));
    for (final im in _cache.values) {
      im.dispose();
    }
    _cache.clear();
    _bytesCache = 0;
    if (nivel.lago) _precalentarLago();
    if (nivel.montana != null) await _precalentarHuida(nivel, carga);
    if (nivel.medanos) await _precalentarMedanos(nivel, carga);
    if (carga != _carga) return; // Ya se está cargando otro mundo: ese termina lo suyo.
    if (nivel.ruta != null) {
      await _prepararCarrera(nivel.ruta!);
      // La iglesia, los árboles, la gente…: hechos en plena carrera, cada uno era un tirón.
      final m = Mundo(nivel: nivel);
      await _recorrerAlCargar(carga, nivel.largo, 4000, (x, lienzo) {
        m.x = x;
        pintar(lienzo, const Size(1600, altoVista), m, 0, hud: false);
      });
      if (carga != _carga) return;
    } else {
      _calle?.soltar();
      _calle = null;
    }
    if (nivel.ciudad != null) {
      await _prepararCiudad(nivel.ciudad!);
      await _precalentarCiudad(nivel, carga);
      if (carga != _carga) return;
    } else {
      _plano?.soltar();
      _plano = null;
    }
    await Future.wait([cargarCascos(), ...usadas.map(_leer)]);
    if (carga != _carga) return;
    // Las minas se precalientan con los árboles ya cargados (si no, quedan pedidos a medias).
    if (nivel.minas) await _precalentarMinas(nivel, carga);
    if (nivel.basurero) await _precalentarBasurero(nivel, carga);
    if (carga != _carga) return;
    _precalentarRival(nivel);
    listo = true;
  }

  /// El número de la última carga pedida: si cambia a mitad de otra, la vieja se abandona.
  int _carga = 0;

  /// Recorre el mundo pintándolo en el aire para dejar listos sus sprites, de a pedazos: entre
  /// uno y otro el teléfono atiende la pantalla y la red (de una sola vez la app quedaba
  /// congelada varios segundos, y en el duelo parecía que el segundo jugador no entraba).
  Future<void> _recorrerAlCargar(int carga, double hasta, double paso, void Function(double x, Canvas lienzo) pintarEn) async {
    final reloj = Stopwatch()..start();
    var x = 0.0;
    while (x <= hasta) {
      if (carga != _carga) return;
      final (t, cam, suave, mundo, camY, desvio, sube) = (_t, camX, _camSuave, _mm, _camYHuida, _desvioY, _subeMin);
      listo = true; // Si no, pintar solo muestra «Cargando…».
      try {
        final rec = PictureRecorder(), lienzo = Canvas(rec);
        reloj.reset();
        while (x <= hasta && reloj.elapsedMilliseconds < 12) {
          _camSuave = null;
          _camYHuida = null;
          pintarEn(x, lienzo);
          x += paso;
        }
        rec.endRecording().dispose();
      } finally {
        _t = t;
        camX = cam;
        _camSuave = suave;
        _camYHuida = camY;
        _desvioY = desvio;
        _subeMin = sube;
        if (mundo != null) _m = mundo;
        listo = false;
      }
      await Future<void>.delayed(Duration.zero);
    }
  }

  /// El mundo 10 tiene muchas imágenes (montañas, casas, obstáculos…): se preparan todas al
  /// cargar recorriéndolo, para que no se hagan en plena carrera (cada una es un tirón).
  Future<void> _precalentarHuida(Nivel nivel, int carga) async {
    // Las cordilleras son lo más pesado: de a una, para no congelar la pantalla.
    for (final estilo in const ['nieve', 'verde', 'paramo', 'laguna']) {
      for (final (f, _) in PintorHuida._capasMonte) {
        if (carga != _carga) return;
        _monte(estilo, f);
        await Future<void>.delayed(Duration.zero);
      }
    }
    final m = Mundo(nivel: nivel);
    m.huida!.intro = duraIntro; // Ya corriendo: la cámara sigue al jugador.
    // La vista mide más de 1600: no se salta nada.
    await _recorrerAlCargar(carga, nivel.largo, 1000, (x, lienzo) {
      m.x = x;
      pintar(lienzo, const Size(1600, altoVista), m, 0, hud: false);
    });
  }

  Mundo? get _mm {
    try {
      return _m;
    } catch (_) {
      return null;
    }
  }

  static void _lejos(Pincel p) {
    void cerro(double alto, Color k, double f) {
      final o = [const Offset(0, 0)];
      for (var x = 0.0; x <= 1600; x += 20) {
        o.add(Offset(x, -alto - sin(x / 1600 * 2 * pi * f) * 34 - sin(x / 1600 * 2 * pi * f * 3 + 1) * 12));
      }
      o.add(const Offset(1600, 0));
      p.c.drawPath(Path()..addPolygon(o, true), Paint()..color = k);
    }

    cerro(230, const Color(0x55384a86), 2);
    cerro(180, const Color(0x88303e74), 3);
    for (var i = 0; i < 44; i++) {
      final x = i * 36.4, w = 24 + p.r.nextDouble() * 34, h = 70 + p.r.nextDouble() * 120;
      final b = Rect.fromLTWH(min(x, 1600 - w), -h, w, h);
      p.c.drawRect(
        b,
        Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, const [Color(0xff28335f), Color(0xff4a4f84)]),
      );
      for (var y = -h + 8; y < -10; y += 11) {
        for (var q = 4.0; q < w - 6; q += 9) {
          if (p.r.nextDouble() < .45) {
            final k = Color.lerp(const Color(0x22a0b8ff), Color(0xffffcf80).withValues(alpha: .4 + p.r.nextDouble() * .5), p.l)!;
            p.c.drawRect(Rect.fromLTWH(b.left + q, y, 4, 5), Paint()..color = k);
          }
        }
      }
    }
  }

  void _pieza(String n, double x, double y, double luz, {bool espejo = false}) {
    final p = piezas[n]!;
    if (p.fija) luz = 1;
    final a = luz < 1 ? _imagen(n, oscura: true) : null, b = luz > 0 ? _imagen(n) : null;
    if ((luz < 1 && a == null) || (luz > 0 && b == null)) return;
    final dst = Rect.fromLTWH(0, -p.alto, p.ancho, p.alto + p.abajo);
    final src = Rect.fromLTWH(0, 0, (a ?? b)!.width.toDouble(), (a ?? b)!.height.toDouble());
    _c.save();
    _c.translate(x + (espejo ? p.ancho : 0), y);
    if (espejo) _c.scale(-1, 1);
    final q = Paint()..filterQuality = FilterQuality.low;
    if (luz < 1) _c.drawImageRect(a!, src, dst, q);
    if (luz > 0) _c.drawImageRect(b!, src, dst, q..color = Color.fromRGBO(255, 255, 255, luz));
    _c.restore();
  }

  // Imágenes pequeñas ya preparadas: evitan crear degradados en cada cuadro.
  final _cache = <String, Image>{};
  static Image? _vacia;
  Image _sprite(String n, Rect b, double esc, void Function(Canvas) f) {
    if (_anotar != null) {
      // Solo se recorre el nivel para saber qué lugares usa: no vale la pena dibujar nada.
      return _vacia ??= () {
        final rec = PictureRecorder();
        Canvas(rec);
        final pic = rec.endRecording();
        final im = pic.toImageSync(1, 1);
        pic.dispose();
        return im;
      }();
    }
    return _spriteReal(n, b, esc, f);
  }

  /// Tope de memoria de los sprites. Las poses de las iguanas (cuadro, boca, paso, piel…) son
  /// cientos de combinaciones: sin tope llenaban la memoria de video del teléfono al avanzar en la
  /// misión, y el juego se iba poniendo cada vez más lento. Al pasarse, se sueltan los que llevan
  /// más tiempo sin usarse; lo que está en pantalla siempre se queda.
  static const topeSprites = 40 << 20;
  int _bytesCache = 0;

  Image _spriteReal(String n, Rect b, double esc, void Function(Canvas) f) {
    // El Map recuerda el orden: el usado ahora pasa al final, y los primeros son los más viejos.
    final ya = _cache.remove(n);
    if (ya != null) return _cache[n] = ya;
    final im = _crearSprite(b, esc, f);
    creados++;
    _bytesCache += im.width * im.height * 4;
    while (_bytesCache > topeSprites && _cache.isNotEmpty) {
      final viejo = _cache.remove(_cache.keys.first)!;
      _bytesCache -= viejo.width * viejo.height * 4;
      viejo.dispose();
    }
    return _cache[n] = im;
  }

  static Image _crearSprite(Rect b, double esc, void Function(Canvas) f) {
    final rec = PictureRecorder();
    f(
      Canvas(rec)
        ..scale(esc)
        ..translate(-b.left, -b.top),
    );
    final pic = rec.endRecording();
    final im = pic.toImageSync((b.width * esc).ceil(), (b.height * esc).ceil());
    pic.dispose();
    return im;
  }

  void _pegar(Image im, Rect dst, [Paint? q]) => _c.drawImageRect(
    im,
    Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
    dst,
    (q ?? Paint())..filterQuality = FilterQuality.medium,
  );

  void _mancha(Rect r, Color k, {BlendMode mezcla = BlendMode.plus}) {
    const b = Rect.fromLTWH(-64, -64, 128, 128);
    final im = _sprite('brillo', b, 1, (c) => Pincel(c, 1).resplandor(0, 0, 64, const Color(0xffffffff)));
    _pegar(
      im,
      r,
      Paint()
        ..blendMode = mezcla
        ..color = Color.fromRGBO(255, 255, 255, k.a)
        ..colorFilter = ColorFilter.mode(k.withValues(alpha: 1), BlendMode.modulate),
    );
  }

  void _brillo(double x, double y, double r, Color k) => _mancha(Rect.fromCircle(center: Offset(x, y), radius: r), k);

  void _mango(double x, double y, bool dorado) {
    const b = Rect.fromLTWH(-52, -52, 104, 104);
    _pegar(_sprite('mango$dorado', b, 1.5, (c) => dibujarMango(Pincel(c, 1), 0, dorado)), b.shift(Offset(x, y)));
    _destelloMango(x, y);
  }

  /// Ángulo desde la linterna del jugador hasta un punto de la pantalla.
  double anguloHacia(Offset punto, Size tam, Mundo m) {
    final e = tam.height / altoVista;
    final mano = m.huida?.colgado ?? false
        ? 150
        : m.vuelo
        ? 24
        : m.lago
        ? 80
        : m.buceo || m.nada
        ? 30
        : m.agachado
        ? 44
        : 72;
    return atan2(punto.dy / e - ySuelo - _desvioY - (m.y - mano), punto.dx / e + camX - m.x);
  }

  void pintar(Canvas lienzo, Size tam, Mundo m, double dt, {bool hud = true}) {
    if (!listo && _anotar == null) {
      // Mientras se cargan las imágenes del mundo.
      lienzo.drawRect(Offset.zero & tam, Paint()..color = const Color(0xff10141c));
      texto(lienzo, 'Cargando…', Offset(tam.width / 2, tam.height / 2 - 20), 34, al: TextAlign.center, ancho: 400, color: const Color(0xffe8eef8));
      return;
    }
    _c = lienzo;
    _m = m;
    _t += dt;
    final esc = tam.height / altoVista;
    final et = (esc * 1.1).clamp(1.0, 2.0);
    if ((et - _escTexto).abs() > .05) {
      _escTexto = et;
      for (final (im, _) in _textos.values) {
        im.dispose();
      }
      _textos.clear();
    }
    _w = tam.width / esc;
    if (m.alVolante || m.huida != null) {
      if (_anotar != null) return;
      _c.save();
      _c.clipRect(Offset.zero & tam);
      _c.scale(esc);
      if (m.temblor > 0) {
        final f = min(m.temblor, .4) * 18;
        _c.translate(sin(_t * 71) * f, cos(_t * 63) * f);
      }
      m.huida != null
          ? _pintarHuida(m, dt)
          : m.persecucion != null
          ? _pintarPersecucion(m, dt, hud: hud)
          : _pintarCarrera(m, dt);
      _c.restore();
      if (hud) {
        _c.save();
        _c.scale(esc);
        _hud(m);
        _c.restore();
      }
      return;
    }
    _c.save();
    _c.clipRect(Offset.zero & tam);
    _c.scale(esc);
    var meta = m.vuelo || m.lago ? m.x - _w * .30 + m.dir * 60 : m.x - _w * .38 + m.dir * 40;
    final fin = m.cueva && !m.dentro ? m.nivel.finBosque : m.margarita && !m.buceo ? m.nivel.orilla! + 900 : m.paseo ? m.nivel.muelle! + 520 : m.finArena + 60;
    final desde = m.paseo ? m.nivel.desde : 0.0;
    meta = meta.clamp(m.enJefe ? min(m.inicioJefe - 110, fin - _w) : m.dentro ? m.nivel.dentro - 300 : m.buceo ? m.nivel.fondoMar - 300 : desde, max(desde, fin - _w));
    _camSuave = _camSuave == null || (meta - _camSuave!).abs() > 1500 ? meta : _camSuave! + (meta - _camSuave!) * min(1, dt * 7);
    camX = _camSuave!;
    if (m.temblor > 0) {
      final f = min(m.temblor, .4) * 22;
      _c.translate(sin(_t * 71) * f, cos(_t * 63) * f);
    }
    _c.save();
    if (m.medanos) {
      _bajaMed += ((m.nada ? 110.0 : 0.0) - _bajaMed) * min(1, dt * 4);
      _desvioY = -_bajaMed;
      _c.translate(0, -_bajaMed);
    }
    if (m.minas) _camaraMinas(m, dt);
    if (m.entrando >= 0) _acercar(m);
    if (m.dentro) {
      _pared();
    } else {
      _cielo(m);
      _capaFondo(m);
    }
    _c.save();
    _c.translate(-camX, ySuelo);
    _capaJuego(m);
    _c.restore();
    _chispitas(m);
    m.dentro ? _oscuridad(m) : _frente(m);
    if (m.cueva) _telon(m);
    _c.restore();
    _c.restore();
    if (hud) {
      _c.save();
      _c.scale(esc);
      _hud(m);
      _c.restore();
    }
  }

  void _cielo(Mundo m) {
    if (m.lago) return _cieloLago(m);
    if (m.minas) return _cieloMinas(m);
    final hora = m.nivel.cielo;
    Color k3(int v) => Color(0xff000000 | v);
    var i = 0;
    while (i < hora.length - 2 && m.x > hora[i + 1].$1) {
      i++;
    }
    final a = hora[i], b = hora[i + 1], u = ((m.x - a.$1) / (b.$1 - a.$1)).clamp(0.0, 1.0);
    final k = [Color.lerp(k3(a.$2), k3(b.$2), u)!, Color.lerp(k3(a.$3), k3(b.$3), u)!, Color.lerp(k3(a.$4), k3(b.$4), u)!];
    final sol = m.sol;
    if (sol > 0) {
      for (final (n, dia) in const [0xff1c84e4, 0xff62b8f2, 0xffccecfa].indexed) {
        k[n] = Color.lerp(k[n], Color(dia), sol)!;
      }
    }
    // Colores más vivos para los niños.
    for (var n = 0; n < k.length; n++) {
      k[n] = PintorFantasia.saturar(k[n], 1.3);
    }
    final r = Rect.fromLTWH(-20, -20, _w + 40, altoVista + 40);
    _c.drawRect(r, Paint()..shader = Gradient.linear(Offset.zero, const Offset(0, ySuelo), k, [0, .55, 1]));
    if (m.basurero) return _cieloBasurero(m);
    _arcoiris(m);
    if (m.medanos) return _cieloMedanos(m);
    if (m.paseo) return _cieloPaseo(m);
    if (m.zoo) return _cieloZoo(m);
    if (m.vuelo) return _cieloVuelo(m);
    if (m.margarita) return _cieloMar(m);
    if (m.cueva) return _dia(m);
    if (m.sismo) return _cieloCosta(m);
    if (!m.inundado) {
    final az = Random(3);
    for (var s = 0; s < (ligero ? 40 : 110); s++) {
      final x = az.nextDouble() * 2400 % _w, y = az.nextDouble() * 330;
      final br = .25 + .75 * (.5 + .5 * sin(_t * (1 + az.nextDouble() * 2) + s));
      _c.drawCircle(Offset(x, y), .6 + az.nextDouble() * 1.2,
          Paint()..color = Color.fromRGBO(255, 250, 230, br * .8 * (1 - y / 360)));
    }
    final lx = _w * .80 - camX * .012;
    _brillo(lx, 120, 230, const Color(0x50d8e0ff));
    _c.drawCircle(
      Offset(lx, 120),
      50,
      Paint()..shader = Gradient.radial(Offset(lx - 14, 104), 74, const [Color(0xfffffdf0), Color(0xfff2e8cc), Color(0xffb8b4c0)], const [0, .55, 1]),
    );
    for (final (x, y, q) in const [(-16.0, -8.0, 10.0), (14.0, 12.0, 13.0), (20.0, -20.0, 6.0), (-8.0, 22.0, 7.0)]) {
      _c.drawCircle(Offset(lx + x, 120 + y), q, Paint()..color = const Color(0x18504860));
    }
    }
    for (var n = 0; n < 6; n++) {
      final x = (n * 420 - camX * .05 + _t * 6) % (_w + 700) - 350, y = 90.0 + (n * 97 % 210);
      for (var q = 0; q < 4; q += ligero ? 2 : 1) {
        final o = Rect.fromCenter(center: Offset(x + q * 60, y + sin(q * 2.0 + n) * 12), width: 260, height: 60);
        _mancha(o, Color.lerp(k[1], const Color(0xffffffff), .25)!.withValues(alpha: .3), mezcla: BlendMode.srcOver);
      }
    }
    if (sol > 0) _sol(sol);
    if (m.inundado) {
      // Nubarrones y, de vez en cuando, un relámpago.
      for (var n = 0; n < 9; n++) {
        final x = (n * 310 - camX * .08 + _t * 14) % (_w + 700) - 350, y = 40.0 + n * 53 % 170;
        _mancha(Rect.fromCenter(center: Offset(x, y), width: 520, height: 150), const Color(0xff283040).withValues(alpha: .6 * (1 - sol)), mezcla: BlendMode.srcOver);
      }
      final ry = _t % 9;
      if (sol == 0 && (ry < .08 || (ry > .16 && ry < .26))) _c.drawRect(r, Paint()..color = const Color(0x55ffffff));
    }
    // Ciudad lejana.
    final d = _imagen('lejos', oscura: true), l = _imagen('lejos');
    final frac = m.gano ? 1.0 : m.listos / m.postes.length;
    final ox = -(camX * .13) % 1600;
    for (var x = ox - 1600; x < _w && d != null && l != null; x += 1600) {
      final src = Rect.fromLTWH(0, 0, d.width.toDouble(), d.height.toDouble());
      final dst = Rect.fromLTWH(x, ySuelo - 330, 1600.5, 330);
      _c.drawImageRect(d, src, dst, Paint()..color = Color.fromRGBO(255, 255, 255, .82 - .4 * sol));
      if (frac > 0) _c.drawImageRect(l, src, dst, Paint()..color = Color.fromRGBO(255, 255, 255, frac));
    }
    _c.drawRect(
      Rect.fromLTWH(-20, ySuelo - 260, _w + 40, 270),
      Paint()..shader = Gradient.linear(const Offset(0, ySuelo - 260), const Offset(0, ySuelo), [k[2].withValues(alpha: 0), k[2].withValues(alpha: .34)]),
    );
  }

  void _capaFondo(Mundo m) {
    if (m.lago) return _fondoLago(m);
    if (m.medanos) return _fondoMedanos(m);
    if (m.minas) return _fondoMinas(m);
    if (m.basurero) return _fondoBasurero(m);
    final ox = -camX * _paralaje;
    for (final (n, x) in m.nivel.fondo) {
      if (m.margarita && _piezasBajoAgua.contains(n) != m.buceo) continue;
      final p = piezas[n]!, sx = x + ox;
      if (sx > _w + 40 || sx + p.ancho < -40) continue;
      // Punto del nivel donde este lugar queda en el centro de la pantalla.
      final wx = (x + p.ancho / 2 - 640) / _paralaje + 560;
      final luz = m.luzEn(max(400, wx));
      _pieza(n, sx, ySuelo + 5, luz);
      if (n == 'laguna') _fuentes(sx, luz);
      if (n == 'balancin') {
        // El balancín vuelve a trabajar cuando regresa la luz.
        _c.save();
        _c.translate(sx + ejeBalancin.dx, ySuelo + 5 + ejeBalancin.dy);
        _c.rotate(-.10 + sin(_t * 1.5) * .17 * luz);
        _pieza('brazo', -170, 0, luz);
        _c.restore();
      }
    }
    if (m.vuelo) return _fondoVuelo(m);
    if (m.paseo) return _brumaPaseo();
    if (m.zoo) return _brumaZoo();
    if (m.margarita) return _fondoMar(m);
    if (m.cueva) return _rayos(m, paralaje: .7, f: .6, cada: 250);
    if (m.sismo) return _telefericos();
    // Bruma que separa el fondo de la calle.
    _c.drawRect(
      Rect.fromLTWH(-20, 150, _w + 40, ySuelo - 140),
      Paint()..shader = Gradient.linear(const Offset(0, 150), const Offset(0, ySuelo), [const Color(0x00203058), Color.lerp(const Color(0x66203058), const Color(0x22c8e8f8), m.sol)!]),
    );
  }

  /// Sol radiante que asoma entre la lluvia.
  void _sol(double f) {
    final o = Offset(_w * .72 - camX * .01, 130);
    _brillo(o.dx, o.dy, 420, const Color(0xfffff0b0).withValues(alpha: .75 * f));
    _c.save();
    _c.translate(o.dx, o.dy);
    _c.rotate(_t * .05);
    for (var n = 0; n < 12; n++) {
      _c.rotate(pi / 6);
      _c.drawPath(
        Path()..addPolygon(const [Offset(-7, -58), Offset(7, -58), Offset(34, -330), Offset(-34, -330)], true),
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = Gradient.linear(const Offset(0, -50), const Offset(0, -330), [const Color(0xfffff0b0).withValues(alpha: .24 * f), const Color(0x00fff0b0)]),
      );
    }
    _c.restore();
    _c.drawCircle(o, 50, Paint()..color = const Color(0xfffffae0).withValues(alpha: f));
  }

  /// Chorros de agua de la laguna.
  void _fuentes(double sx, double luz) {
    final k = Color.lerp(const Color(0x887fa8d8), const Color(0xbbfff0c8), luz)!;
    for (final (x, d, alto) in const [(520.0, 120.0, 170.0), (520.0, -95.0, 140.0), (1010.0, 110.0, 150.0), (1010.0, -110.0, 150.0)]) {
      for (var h = 0; h < 4; h++) {
        for (var g = 0; g < 15; g += ligero ? 3 : 1) {
          final u = (g / 15 + _t * .55 + h * .21) % 1, dd = d * (.75 + h * .12), hh = alto * (.8 + h * .08);
          final o = Offset(sx + x + dd * u, ySuelo - 92 - hh * 4 * u * (1 - u));
          final v = Offset(dd, -hh * 4 * (1 - 2 * u)) * .06;
          _c.drawLine(o, o + v, Paint()
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round
            ..color = k.withValues(alpha: k.a * (1 - u * .6)));
        }
      }
      _brillo(sx + x + d, ySuelo - 92, 34, k.withValues(alpha: .3));
    }
  }

  /// Escalones de luz de la arena: delgados y translúcidos, para no tapar la catedral.
  void _escalones(Mundo m) {
    for (final (i, e) in _m.escalones.indexed) {
      if (!m.hayEscalon(i)) continue;
      final t = m.escalonT[i];
      final queda = t < 0 ? 1.0 : 1 - t / duraEscalon;
      // Parpadea cuando está por desaparecer.
      final f = queda < .5 && (_t * 10).floor().isEven ? .35 : 1.0;
      final r = Rect.fromLTWH(e.x, e.y, e.w, 13), k = Color.lerp(const Color(0xffff7040), const Color(0xff70d8ff), queda)!;
      _mancha(r.inflate(26), k.withValues(alpha: .35 * f));
      _c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)), Paint()..color = k.withValues(alpha: .6 * f));
      _c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(e.x, e.y, e.w, 3), const Radius.circular(2)), Paint()..color = Color.fromRGBO(255, 255, 255, .9 * f));
    }
  }

  /// Grietas de la jefa: raya roja que avisa, y después el piso abierto.
  void _grietas(Mundo m) {
    for (final g in m.grietas) {
      final az = Random(g.x.round());
      List<Offset> borde(double x, double d) => [
        for (var k = 0; k <= 7; k++) Offset(x + d * (k * 3 + (k == 0 ? 0 : az.nextDouble() * 12)), k * 24.0 - 1),
      ];
      if (!g.abierta) {
        final u = (g.t / Grieta.aviso).clamp(0.0, 1.0), f = .5 + .5 * sin(_t * 22);
        _mancha(Rect.fromCenter(center: Offset(g.x, 4), width: Grieta.ancho * 1.5, height: 60), Color.fromRGBO(255, 70, 30, .35 + .35 * f));
        for (var k = 0; k < 5; k++) {
          var o = Offset(g.x + (k - 2) * 8.0, 0);
          final rayo = Path()..moveTo(o.dx, o.dy);
          for (var q = 0; q < 5; q++) {
            o += Offset(((k - 2) * 10 + (az.nextDouble() - .5) * 24) * u, 14 + 10 * u);
            rayo.lineTo(o.dx, o.dy);
          }
          _c.drawPath(rayo, Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2 + 3 * u
            ..color = const Color(0xee0a0608));
        }
        if (f > .4) texto(_c, '!', Offset(g.x, -70), 46, al: TextAlign.center, ancho: 100, color: const Color(0xffff5030));
      } else {
        final hoyo = Path()..addPolygon([...borde(g.a, 1), ...borde(g.b, -1).reversed], true);
        _c.drawPath(hoyo, Paint()..shader = Gradient.linear(Offset.zero, const Offset(0, 150), const [Color(0xff16090c), Color(0xff000000)]));
        _c.drawPath(hoyo, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xffc8603c));
        _mancha(Rect.fromLTRB(g.a, 60, g.b, 200), const Color(0x66ff5020));
      }
    }
  }

  String _tipoSuelo(double x) {
    final t = _m.nivel.suelo(x);
    // Bajo el agua, el mar bajito de la orilla ya es fondo.
    // Fuera del agua, la arena sigue igual hasta meterse en el mar (el agua la pone el pintor).
    return t == 'mar' ? (_m.buceo ? 'lecho' : 'orilla') : t == 'lago' ? 'orilla' : t;
  }

  void _capaJuego(Mundo m) {
    final x0 = camX - 60, x1 = camX + _w + 60;
    if (m.vuelo) return _capaVuelo(m);
    if (m.lago) return _capaLago(m);
    if (m.margarita) return _capaMar(m);
    if (m.medanos) return _capaMedanos(m);
    if (m.minas) return _capaMinas(m);
    if (m.basurero) return _capaBasurero(m);
    bool ve(double x, double w) => x + w > x0 && x < x1;
    if (m.dentro) _muros(m, x0, x1);
    for (var i = 0; i < 68; i++) {
      final x = 90.0 + i * 257;
      if (_m.huecos.any((h) => x + 150 > h.a && x < h.b) || !ve(x, 400)) continue;
      if (i % 3 == 1 && x > m.nivel.palmas.$1 && x < m.nivel.palmas.$2) _pieza('palma', x, 3, m.luzEn(x));
    }
    for (var i = 0; i < _m.arboles.length; i++) {
      final x = _m.arboles[i];
      if (ve(x - 252, 520)) _pieza(m.zoo ? const ['saman', 'araguaney', 'saman', 'bucare'][i % 4] : 'saman', x - 252, 0, m.luzEn(x));
    }
    for (final x in _m.apamates) {
      if (ve(x - 252, 520)) _pieza('apamate', x - 252, 0, m.luzEn(x));
    }
    for (final x in _m.datileras) {
      if (ve(x - 180, 400)) _pieza('datilera', x - 180, 2, m.luzEn(x));
    }
    for (final (n, x) in m.nivel.carteles) {
      if (n != 'boca' && ve(x, piezas[n]!.ancho)) _pieza(n, x, 0, max(.45, m.luzEn(x + 150)));
    }
    if (m.nivel.guayas) {
      for (final p in m.postes) {
        if (ve(p.x - 700, 1400)) _haz(p);
        if (ve(p.x - 100, 200)) _pieza('poste', p.x - 100, 0, p.luz);
      }
      _cables(m, x0, x1);
    }
    for (final p in _m.plataformas) {
      if (p.tipo == 'tabla' || p.tipo == 'peldano' || p.flota || p.tipo == 'caparazon' || p.tipo == 'troncoflota') continue;
      if (_estiradas.containsKey(p.tipo)) {
        if (ve(p.x - 20, p.w + 40)) _estirada(p);
        continue;
      }
      final q = piezas[p.tipo]!;
      if (ve(p.x, q.ancho)) _pieza(p.tipo, p.x - (q.ancho - p.w) / 2, p.y + (q.alto - (p.tipo == 'toldo' ? 10 : p.tipo == 'bus' ? 14 : p.tipo == 'banco' ? 20 : 0)), m.luzEn(p.x));
      if (p.tipo == 'toldo' && p.y < -200) {
        for (final dx in [18.0, 192.0]) {
          Pincel(_c, m.luzEn(p.x)).caja(p.x + dx, p.y + 139, 8, -(p.y + 139), 0xa8a8ae);
        }
      }
    }
    if (m.inundado) {
      for (final p in m.postes) {
        if (ve(p.x - 120, 240)) _valvula(m, p);
      }
    }
    if (m.dentro) _cornetas(m, x0, x1);
    if (m.sismo) _acopios(m, x0, x1);
    if (m.zoo) _jaulasZoo(m, x0, x1);
    _suelo(m, x0, x1);
    if (m.zoo) _lagunasZoo(m, x0, x1);
    if (m.paseo) _orillaPaseo(m, x0, x1);
    if (m.dentro) _pozos(m, x0, x1);
    if (m.sismo) _hoyos(m, x0, x1);
    for (final (n, x) in m.nivel.carteles) {
      // Su camino va por encima de la grama.
      if (n == 'boca' && ve(x, 1100)) _pieza(n, x, 0, 1);
    }
    _grietas(m);
    _escalones(m);
    for (final p in _m.plataformas) {
      if (p.tipo == 'peldano' && ve(p.x - 20, 180)) _pieza('peldano', p.x - 20, p.y, 1);
      if ((p.tipo == 'tabla' || p.flota) && ve(p.x, 200)) {
        _c.save();
        _c.translate(p.x, m.yDe(p));
        _c.scale(p.w / 180, 1);
        _pieza(p.tipo, 0, 0, max(.35, m.luzEn(p.x)));
        _c.restore();
      }
    }
    for (var i = 0; i < 100; i++) {
      final x = 30.0 + i * 197;
      if (m.cueva && x > m.nivel.boca! - 900) break; // Ni en el letrero, ni en la boca, ni adentro.
      if (m.cueva && i.isOdd) continue;
      if (m.sismo && (x > m.nivel.suelos[1].$1 - 150 || i.isOdd || m.postes.any((p) => (p.x - x - 75).abs() < 220) || m.plataformas.any((p) => x > p.x - 160 && x < p.x + p.w + 20))) continue;
      if (!ve(x, 150) || _m.plataformas.any((p) => p.tipo == 'bus' && x > p.x - 130 && x < p.x + p.w) || _m.huecos.any((h) => x + 130 > h.a && x + 20 < h.b)) continue;
      if (_tipoSuelo(x) == 'cesped' || i % 4 == 0) _pieza('mata', x, 2, m.luzEn(x));
    }
    for (final g in m.mangos) {
      if (g.tomado || !ve(g.x, 10)) continue;
      _mango(g.x, g.y + sin(_t * 3 + g.x) * 4, g.dorado);
    }
    for (final i in m.iguanas) {
      if (ve(i.x - 350, 700)) _iguana(m, i);
    }
    final j = m.jefe;
    if (j != null && j.viva && j.estado == 'lanza' && !m.inundado) {
      final o = Offset(j.x + j.dir * 150, j.alta ? -118 : -30);
      _brillo(o.dx, o.dy, 60 + sin(_t * 20) * 8, const Color(0x88ff8040));
      _c.save();
      _c.translate(o.dx, o.dy);
      dibujarPiedra(Pincel(_c, .9), 30, 0);
      _c.restore();
      texto(_c, j.alta ? '▼' : '▲', Offset(m.x, m.y - 175), 30, al: TextAlign.center, ancho: 100, color: const Color(0xffffc040));
    }
    _fantasma(m);
    _rival(m);
    _mascota(m);
    if (!(m.invul > 0 && m.muerto < 0 && (_t * 12).floor().isEven)) _conSuper(m, () => _heroe(m));
    if (m.inundado) _agua(m, x0, x1);
    if (m.dentro) _aguaPozos(m, x0, x1);
    if (m.dentro) _avisoCornetas(m);
    if (m.sismo) _avisoAcopios(m);
    if (m.zoo) _avisoJaulas(m);
    if (m.sismo) _derrumbes(m);
    for (final p in m.proyectiles) {
      _proyectil(m, p);
    }
    for (final p in m.particulas) {
      final a = (p.vida / p.total).clamp(0.0, 1.0), k = Color(p.color);
      _c.drawCircle(Offset(p.x, p.y), p.r * (.4 + a * .6), Paint()..color = k.withValues(alpha: k.a * a));
      if (!ligero) {
        _c.drawCircle(Offset(p.x, p.y), p.r * 2.6, Paint()
          ..blendMode = BlendMode.plus
          ..color = k.withValues(alpha: .14 * a));
      }
    }
    _mariposas(m, x0, x1);
    // Cocuyos (con lluvia no salen).
    for (var i = (x0 / 170).floor(); i < x1 / 170 && !ligero && !m.inundado && !m.cueva && !m.sismo; i++) {
      final x = i * 170 + sin(_t * .7 + i * 1.7) * 50, y = -60 - (i * 73 % 190) + sin(_t * 1.1 + i) * 24;
      _brillo(x, y, 9, Color.fromRGBO(200, 255, 130, .55 * max(0, sin(_t * 2 + i * 2.1))));
    }
  }

  void _haz(Poste p) {
    final lx = p.x - 59;
    if (p.luz > 0) {
      final l = p.luz;
      const b = Rect.fromLTRB(-240, -345, 240, 30);
      final im = _sprite('cono', b, .5, (c) {
        final cono = Path()..addPolygon(const [Offset(-14, -318), Offset(14, -318), Offset(210, 4), Offset(-210, 4)], true);
        c.drawPath(
          cono,
          Paint()
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9)
            ..shader = Gradient.linear(const Offset(0, -318), const Offset(0, 4), [const Color(0xffffd890).withValues(alpha: .42), const Color(0xffffb050).withValues(alpha: .06)]),
        );
      });
      _pegar(im, b.shift(Offset(lx, 0)), Paint()
        ..blendMode = BlendMode.plus
        ..color = Color.fromRGBO(255, 255, 255, l));
      _brillo(lx, -318, 120, Color(0xffffdc98).withValues(alpha: .55 * l));
    }
    if (!p.listo) {
      _brillo(p.x, -100, 40 + sin(_t * 5) * 8, const Color(0x8050c8ff));
      if (p.progreso > 0) {
        final r = Rect.fromCircle(center: Offset(p.x, -100), radius: 34);
        _c.drawArc(r, 0, 2 * pi, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..color = const Color(0x66000000));
        _c.drawArc(r, -pi / 2, 2 * pi * p.progreso, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..color = const Color(0xffffd84a));
      }
    }
  }

  void _cables(Mundo m, double x0, double x1) {
    for (final d in [0.0, 9.0]) {
      final c = Path()..moveTo(x0, _m.alturaCable(x0) - d * 1.2);
      for (var x = x0; x < x1; x += 24) {
        c.lineTo(x, _m.alturaCable(x) - d * 1.2);
      }
      _c.drawPath(c, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = d == 0 ? 4 : 2.4
        ..color = const Color(0xff0d0f18));
      _c.drawPath(c.shift(const Offset(0, -1.4)), Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0x55a8b8e0));
    }
  }

  void _suelo(Mundo m, double x0, double x1) {
    // Debajo de las piezas, un fondo del mismo color: así no se notan las juntas.
    final base = m.buceo ? const [Color(0xff9aa89a), Color(0xff5a665e)] : m.margarita ? const [Color(0xffe0c690), Color(0xffa88c5c)] : const [Color(0xff1a1620), Color(0xff050408)];
    _c.drawRect(Rect.fromLTWH(x0, 2, x1 - x0, 178), Paint()..shader = Gradient.linear(const Offset(0, 0), const Offset(0, 130), base));
    for (final h in _m.huecos) {
      if (!h.agua || h.b < x0 || h.a > x1) continue;
      final l = m.luzEn((h.a + h.b) / 2);
      _c.drawRect(
        Rect.fromLTRB(h.a, 10, h.b, 170),
        Paint()..shader = Gradient.linear(const Offset(0, 10), const Offset(0, 150), [Color.lerp(const Color(0xff2a6c8c), const Color(0xff4ab0b8), l)!, const Color(0xff061828)]),
      );
      for (var k = 0; k < 9; k++) {
        final x = h.a + ((k * 61 + _t * 22) % (h.b - h.a - 34)), y = 18.0 + k * 12;
        _c.drawLine(Offset(x, y), Offset(x + 30, y + sin(_t * 3 + k) * 1.5), Paint()
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = Color.fromRGBO(190, 235, 255, .34 - k * .03));
      }
      final o = Path()..moveTo(h.a, 18);
      for (var x = h.a; x <= h.b; x += 8) {
        o.lineTo(x, 9 + sin(x * .06 + _t * 2.4) * 3);
      }
      o
        ..lineTo(h.b, 18)
        ..close();
      _c.drawPath(o, Paint()..color = const Color(0x8890dcec));
    }
    var a = min(-500.0, x0 - 400);
    for (final b in [..._m.huecos.map((h) => h.a), _m.nivel.largo + 1500]) {
      if (b > x0 && a < x1) {
        _c.save();
        _c.clipRect(Rect.fromLTRB(a, -20, b, 180));
        // En franjas angostas, para que la luz cambie de forma gradual.
        for (var x = (max(a, x0) / 400).floor() * 400.0; x < min(b, x1); x += 400) {
          // Franjas de 25: las seguidas con el mismo suelo y la misma luz van de una sola vez.
          var q0 = x;
          while (q0 < x + 400) {
            final n = _tipoSuelo(q0 + 12), l = m.luzEn(q0 + 12);
            var q1 = q0 + 25;
            while (q1 < x + 400 && _tipoSuelo(q1 + 12) == n && (m.luzEn(q1 + 12) - l).abs() < .02) {
              q1 += 25;
            }
            _franja(n, x, q0, q1, l);
            q0 = q1;
          }
        }
        for (final (e, s) in [(a, 1.0), (b, -1.0)]) {
          _c.drawRect(Rect.fromLTRB(min(e, e + 16 * s), 0, max(e, e + 16 * s), 180),
              Paint()..shader = Gradient.linear(Offset(e, 0), Offset(e + 16 * s, 0), const [Color(0xaa000000), Color(0x00000000)]));
        }
        _c.restore();
      }
      final i = _m.huecos.indexWhere((h) => h.a == b);
      if (i >= 0) a = _m.huecos[i].b;
    }
    // Conos de seguridad junto a los huecos de la calle.
    for (final h in _m.huecos) {
      if (h.agua || h.grieta) continue;
      for (final x in [h.a - 22, h.b + 22]) {
        final p = Pincel(_c, max(.5, m.luzEn(x)));
        p.caja(x - 13, -5, 26, 6, 0xe06018, rad: 2);
        p.poli([Offset(x - 9, -4), Offset(x - 2.5, -34), Offset(x + 2.5, -34), Offset(x + 9, -4)], 0xff7a1e);
        p.poli([Offset(x - 6.6, -14), Offset(x - 4.8, -22), Offset(x + 4.8, -22), Offset(x + 6.6, -14)], 0xfff6e8);
      }
    }
  }

  /// El pedazo [q0, q1] de un suelo que empieza en [x]: solo esa parte de la imagen, sin recortar el lienzo.
  void _franja(String n, double x, double q0, double q1, double luz) {
    final p = piezas[n]!;
    if (p.fija) luz = 1;
    final a = luz < 1 ? _imagen(n, oscura: true) : null, b = luz > 0 ? _imagen(n) : null;
    if ((luz < 1 && a == null) || (luz > 0 && b == null)) return;
    final im = (a ?? b)!, k = im.width / p.ancho;
    final src = Rect.fromLTRB((q0 - x) * k, 0, min(im.width.toDouble(), (q1 - x + .5) * k), im.height.toDouble());
    final dst = Rect.fromLTRB(q0, -p.alto, q0 + src.width / k, p.abajo);
    final q = Paint()..filterQuality = FilterQuality.low;
    if (luz < 1) _c.drawImageRect(a!, src, dst, q);
    if (luz > 0) _c.drawImageRect(b!, src, dst, q..color = Color.fromRGBO(255, 255, 255, luz));
  }

  /// El agua de la inundación: cubre todo lo que queda por debajo de su nivel.
  void _agua(Mundo m, double x0, double x1) {
    final s = -m.agua;
    _c.drawRect(
      Rect.fromLTRB(x0, s, x1, 190),
      Paint()..shader = Gradient.linear(Offset(0, s), Offset(0, s + 170), const [Color(0x7058a0b0), Color(0xb82c6478), Color(0xe0143848)], const [0, .35, 1]),
    );
    final ola = Path()..moveTo(x0, s);
    for (var x = (x0 / 16).floor() * 16.0; x <= x1 + 16; x += 16) {
      ola.lineTo(x, s + sin(x * .045 + _t * 2.6) * 2.5 + sin(x * .11 - _t * 1.7) * 1.5);
    }
    _c.drawPath(ola, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = const Color(0xc0e8f8ff));
    // Anillos de la lluvia al caer.
    for (var k = (x0 / 90).floor(); k < x1 / 90; k++) {
      final u = (_t * 1.5 + k * .37) % 1, x = k * 90.0 + (k * 53 % 70), y = s + 8 + (k * 31 % 5) * 9.0;
      _c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 8 + 34 * u, height: 2 + 7 * u), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Color.fromRGBO(230, 245, 255, .5 * (1 - u)));
    }
    // Remolino donde hay un desagüe abierto.
    for (final p in m.postes) {
      if (!p.listo || p.x < x0 - 200 || p.x > x1 + 200) continue;
      for (var k = 0; k < 3; k++) {
        final u = (_t * .9 + k / 3) % 1;
        _c.drawArc(Rect.fromCenter(center: Offset(p.x + 120, s + 10), width: 120 * (1 - u) + 14, height: 22 * (1 - u) + 4), _t * 5 + k * 2, 4.2, false, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = Color.fromRGBO(255, 255, 255, .2 + .5 * u));
      }
    }
  }

  /// Válvula del desagüe: el volante gira mientras el jugador la abre.
  void _valvula(Mundo m, Poste p) {
    final q = Pincel(_c, 1), cx = p.x - 50, cy = -250.0;
    q.caja(cx - 6, -236, 12, 86, 0x8a9098);
    q.caja(cx - 11, -160, 22, 10, 0x6a7078, rad: 2);
    if (!p.listo) _brillo(cx, cy, 46 + sin(_t * 5) * 8, const Color(0x8050c8ff));
    final col = Color(p.listo ? 0xff48b060 : 0xffd83a34);
    _c.save();
    _c.translate(cx, cy);
    _c.rotate(p.listo ? .5 : p.progreso * 4 * pi);
    _c.drawCircle(Offset.zero, 24, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = col);
    for (var k = 0; k < 3; k++) {
      final d = Offset(cos(k * pi / 3), sin(k * pi / 3)) * 24;
      _c.drawLine(-d, d, Paint()
        ..strokeWidth = 5
        ..color = col);
    }
    _c.drawCircle(Offset.zero, 6, Paint()..color = const Color(0xff40444c));
    _c.restore();
    if (!p.listo && p.progreso > 0) {
      final r = Rect.fromCircle(center: Offset(cx, cy), radius: 38);
      _c.drawArc(r, 0, 2 * pi, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..color = const Color(0x66000000));
      _c.drawArc(r, -pi / 2, 2 * pi * p.progreso, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..color = const Color(0xff58d8ff));
    }
  }

  void _sardina(Mundo m, Iguana i) {
    if (i.estado == 'avisa') {
      // Burbujea antes de saltar.
      final u = (_t * 3) % 1;
      _c.drawOval(Rect.fromCenter(center: Offset(i.x, -m.agua), width: 30 + 50 * u, height: 6 + 10 * u), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = Color.fromRGBO(255, 255, 255, 1 - u));
      if ((_t * 10).floor().isEven) texto(_c, '!', Offset(i.x, -m.agua - 34), 30, al: TextAlign.center, ancho: 60, color: const Color(0xffff5030));
    }
    final salta = i.estado == 'salta';
    _c.save();
    _c.translate(i.x, i.y - 15);
    if (!i.viva) _c.rotate(i.caida * 9);
    _c.scale(salta ? (i.vx >= 0 ? 1 : -1) : i.dir.toDouble(), 1);
    if (salta) _c.rotate(atan2(i.vy, i.vx.abs() + 1));
    _c.scale(1.15);
    dibujarSardina(Pincel(_c, 1), i.t);
    _c.restore();
  }

  void _bagre(Mundo m, Iguana i) {
    if (i.viva && i.estado == 'salto') {
      // Burbujas y aviso donde va a salir.
      final s = -m.agua;
      _c.drawOval(Rect.fromCenter(center: Offset(i.x, s + 6), width: 280, height: 26), Paint()..color = Color.fromRGBO(230, 30, 20, .3 + .3 * sin(_t * 20).abs()));
      for (var k = 0; k < 6; k++) {
        final u = (_t * 2.2 + k * .17) % 1;
        _c.drawCircle(Offset(i.x + (k - 2.5) * 40, s - 4 - 30 * u), 5 + 6 * u, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Color.fromRGBO(255, 255, 255, 1 - u));
      }
      if ((_t * 8).floor().isEven) texto(_c, '!', Offset(i.x, s - 80), 46, al: TextAlign.center, ancho: 100, color: const Color(0xffff5030));
    }
    _c.save();
    _c.translate(i.x, i.y);
    _c.scale(2.6 * i.dir, 2.6);
    _c.translate(0, -25);
    if (!i.viva) {
      _c.scale(1, -1);
    } else if (i.estado == 'aire') {
      _c.rotate((i.vy / 1250).clamp(-1.0, 1.0) * .5);
    }
    _c.translate(0, 25);
    dibujarBagre(Pincel(_c, 1), t: i.t, boca: i.boca, golpe: i.golpe, furia: i.vida < m.vidaFuriaJefe, muerto: !i.viva);
    _c.restore();
  }

  void _sombra(double x, double w, [double f = 1]) {
    if (_m.inundado || _m.huecoEn(x) != null) return;
    final k = _m.huida;
    if (k != null && (k.colgado || k.final_ >= 0 || k.brechaEn(x) != null || x < 150)) return;
    _mancha(
      Rect.fromCenter(center: Offset(x, 5 + (_m.minas ? _m.pisoEn(x) : 0)), width: w * 1.5, height: 26),
      Color.fromRGBO(0, 0, 0, .8 * f),
      mezcla: BlendMode.srcOver,
    );
  }

  void _iguana(Mundo m, Iguana i) {
    final jefe = i.tipo == Tipo.jefe;
    if (m.zoo && _animalZoo(m, i)) return;
    if (m.medanos && _animalMedanos(m, i)) return;
    if (m.minas && _animalMinas(m, i)) return;
    if (i.tipo == Tipo.medusa) return m.lago ? _medusaLago(m, i) : _medusa(i);
    if (i.tipo == Tipo.tiburon) return _tiburonLago(m, i);
    if (jefe && m.lago) return _barrilon(m, i);
    if (i.tipo == Tipo.sardina) return m.buceo ? _sardinaMar(i) : _sardina(m, i);
    if (jefe && m.margarita) return _sirena(m, i);
    if (jefe && m.inundado) return _bagre(m, i);
    if (jefe && m.cueva) return _murcielagon(m, i);
    if (jefe && m.vuelo) return _aguila(m, i);
    if (jefe && m.sismo) return _rata(m, i);
    if (jefe && m.basurero) return _zamurote(m, i);
    if (i.tipo == Tipo.zamuro) return _zamuro(i);
    if (i.tipo == Tipo.raton) return _raton(i);
    if (i.tipo == Tipo.murcielago) return _murcielago(m, i);
    if (i.tipo == Tipo.serpiente) return _serpiente(m, i);
    if (i.tipo == Tipo.mono) return _mono(m, i);
    final piel = jefe ? pielVolcan : i.tipo == Tipo.arbol || i.tipo == Tipo.planea ? pielNaranja : pielVerde;
    if (i.viva && i.y > -20) _sombra(i.x, jefe ? 420 : 170);
    _c.save();
    _c.translate(i.x, i.y + (i.tipo == Tipo.cable ? 2 : 0));
    final e = jefe ? 2.6 : .86;
    _c.scale(e * i.dir, e);
    if (!i.viva) {
      if (jefe) {
        _c.scale(1, -1);
        _c.translate(0, 62);
      } else {
        _c.rotate(i.caida * 7);
      }
    }
    // Levanta las patas delanteras antes de pisotear.
    if (jefe && i.estado == 'pisoteo') _c.rotate(-.12 * sin((1 - i.reloj / .85).clamp(0.0, 1.0) * pi * 3).abs());
    final corre = jefe && i.estado == 'embiste' && i.reloj <= 0;
    final paso = i.tipo == Tipo.cable && i.especie != 'guaya' || i.estado == 'avisa' && i.especie == 'guaya' || i.tipo == Tipo.arbol || i.estado == 'mareada' ? 0.0 : 1.0;
    final mareada = !i.viva || i.estado == 'mareada', planea = i.estado == 'vuela' && !i.bajo;
    final luz = max(.6, m.luzEn(i.x));
    if (jefe) {
      dibujarIguana(Pincel(_c, luz), piel, t: i.t * (corre ? 2.2 : .6), paso: paso, boca: i.boca, golpe: i.golpe, mareada: mareada, furia: i.vida < m.vidaFuriaJefe);
    } else {
      // 16 cuadros de animación por pose, preparados una sola vez.
      const ciclo = 2 * pi / 5.5, b = Rect.fromLTWH(-150, -115, 275, 125);
      final q = (i.t % ciclo / ciclo * 16).floor() % 16, boca = (i.boca * 2).round() / 2;
      final im = _sprite('ig${piel.cuerpo}/$q/$boca/$paso/$mareada/$planea', b, 1.3,
          (c) => dibujarIguana(Pincel(c, 1), piel, t: q / 16 * ciclo, paso: paso, boca: boca, mareada: mareada, planea: planea));
      final tinte = Color.lerp(const Color(0xff5c6ea0), const Color(0xffffffff), luz)!;
      _pegar(im, b, Paint()..colorFilter = ColorFilter.mode(tinte, BlendMode.modulate));
      if (i.golpe > 0) _brillo(10, -36, 95, const Color(0xaafff6d0));
    }
    _c.restore();
  }

  /// La mascota, a un paso del jugador. En la avioneta y en la moto va en el puesto de atrás.
  void _mascota(Mundo m) {
    final id = m.mascota;
    if (mascotaVuela(id)) return _kody(m);
    if (id == null || m.entrando >= 0 || m.vuelo || m.lago) return;
    final agua = m.buceo || m.nada;
    if (!agua && m.petY > -260 && m.huecoEn(m.petX) == null && (m.petY - m.y).abs() < 30 && m.suelo) _sombra(m.petX, 46);
    _corredora(id, m.petX, m.petY, m.petDir, agua ? _t * 1.6 : m.petFase, agua ? .8 : (m.petVelo.abs() / 300).clamp(0.0, 1.0), m.petAccion, m.luzEn(m.petX), agua: agua);
    // Tsunami listo para cubrirte: un brillo dorado sobre él.
    if (m.guardia) _brillo(m.petX, m.petY - 96 * .86 - (agua ? 16 : 0), 20 + sin(_t * 5) * 4, const Color(0xaaffe050));
  }

  /// Michu o Tsunami (la propia o la del rival), con estampas ya hechas: 12 de carrera y 8 de espera.
  void _corredora(String id, double x, double y, int dir, double fase, double corre, double accion, double luz, {bool agua = false}) {
    final e = id == 'tsunami' ? .86 : .8;
    _c.save();
    _c.translate(x, y + 2 - (agua ? 16 : 0));
    _c.scale(dir * e, e);
    if (agua) _c.rotate(-.16 + sin(_t * 3) * .05);
    _estampaMascota(id, luz, fase, corre, accion);
    _c.restore();
  }

  /// La mascota que vuela junto al jugador (Kody, Drago o el Fénix).
  void _kody(Mundo m) {
    final id = m.mascota;
    if (id == null || !mascotaVuela(id) || m.entrando >= 0) return;
    _volador(id, m.petX, m.petY, m.petDir, m.petAccion, m.luzEn(m.petX));
  }

  /// Una mascota que vuela (la propia o la del rival): cuadros de aleteo ya hechos; mientras hace
  /// su gracia, y todo lo que brilla, en vivo.
  void _volador(String id, double x, double y, int dir, double accion, double luzAqui) {
    final luz = max(.72, luzAqui), k = .4 + .6 * luz;
    final tinte = k > .99 ? null : (Paint()..colorFilter = ColorFilter.mode(Color.from(alpha: 1, red: k, green: k, blue: k), BlendMode.modulate));
    final e = switch (id) { 'drago' => .9, 'fenix' => escalaFenix, _ => 1.0 };
    _c.save();
    _c.translate(x, y);
    _c.scale(dir * e, e);
    switch (id) {
      case 'fenix':
        dibujarAuraFenix(_c, _t, fuerza: 1 + accion * .8);
        if (accion > 0) {
          dibujarFenix(Pincel(_c, 1), aleteo: _t * 1.25 % 1, accion: accion);
        } else {
          // Brilla solo: no se oscurece con el apagón. 20 cuadros de aleteo.
          final q = (_t * 1.25 * 20).floor() % 20;
          _pegar(_sprite('pet/fenix/$q', cajaFenix, 1.4, (c) => dibujarFenix(Pincel(c, 1), aleteo: q / 20)), cajaFenix);
        }
      case 'drago':
        dibujarAuraDrago(_c, _t, fuerza: 1 + accion * .8);
        if (accion > 0) {
          dibujarDrago(Pincel(_c, luz), aleteo: _t * 2.4 % 1, accion: accion, t: _t);
          // Toma aire (la boca brilla) y suelta el gas.
          dibujarAlientoDrago(_c, _t, 1 - accion, fuerte: accion);
        } else {
          // 12 cuadros de aleteo; la cola se mece con ellos.
          final q = (_t * 2.4 * 12).floor() % 12;
          const b = Rect.fromLTRB(-112, -126, 84, 4);
          _pegar(_sprite('pet/drago/$q', b, 2.0, (c) => dibujarDrago(Pincel(c, 1), aleteo: q / 12, t: q / 12 * 2 * pi / 2.2)), b, tinte);
          // De vez en cuando se le escapa una bocanadita verde.
          final u = (_t % 3.2) / 1.1;
          if (u < 1) dibujarAlientoDrago(_c, _t, u);
        }
      default:
        if (accion > 0) {
          _brillo(0, -30, 60 * accion, Color.fromRGBO(255, 120, 140, .5 * accion));
          dibujarKody(Pincel(_c, luz), aleteo: _t * 2.2 % 1, accion: accion, pico: picoKody(_t));
        } else {
          // 12 cuadros de aleteo y 3 aperturas del pico.
          final q = (_t * 26.4).floor() % 12, k0 = (picoKody(_t) * 2).round();
          const b = Rect.fromLTRB(-62, -90, 44, 6);
          _pegar(_sprite('pet/kody/$q/$k0', b, 1.3, (c) => dibujarKody(Pincel(c, 1), aleteo: q / 12, pico: k0 / 2)), b, tinte);
        }
    }
    _c.restore();
  }

  /// Kody acaba de sanar: un corazón rojo con un "+" en el centro de la pantalla.
  void _corazonSanado(Mundo m) {
    final u = 1 - m.sanado / duraSanado, alfa = (m.sanado * 2).clamp(0.0, 1.0);
    // Aparece de golpe, rebota un poco y se va desvaneciendo.
    final e = u < .15 ? Curva.suave(u / .15) * 1.15 : 1.15 - .15 * Curva.suave(((u - .15) / .2).clamp(0, 1));
    final o = Offset(_w / 2, altoVista / 2 - 10);
    _brillo(o.dx, o.dy, 130 * e, Color.fromRGBO(255, 90, 110, .45 * alfa));
    dibujarCorazon(_c, o, 62 * e, alfa: alfa);
    // El "+" en una bolita blanca.
    final mas = o + Offset(48 * e, -46 * e);
    _c.drawCircle(mas, 20 * e, Paint()..color = Color.fromRGBO(255, 255, 255, alfa));
    _c.drawCircle(mas, 20 * e, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Color.fromRGBO(200, 30, 50, alfa));
    final barra = Paint()
      ..strokeWidth = 6 * e
      ..strokeCap = StrokeCap.round
      ..color = Color.fromRGBO(220, 30, 50, alfa);
    _c.drawLine(mas - Offset(10 * e, 0), mas + Offset(10 * e, 0), barra);
    _c.drawLine(mas - Offset(0, 10 * e), mas + Offset(0, 10 * e), barra);
  }

  void _estampaMascota(String id, double luz, double fase, double corre, double accion) {
    if (accion > 0) {
      // Su gracia dura un instante: se dibuja en vivo.
      return dibujarMascota(id, Pincel(_c, max(.72, luz)), t: _t, fase: fase, correr: corre, accion: accion);
    }
    final mueve = corre > .08;
    final q = mueve ? (fase * 12).floor() % 12 : (_t * 6).floor() % 8;
    const b = Rect.fromLTRB(-90, -108, 66, 12);
    final im = _sprite('pet/$id/$mueve/$q', b, 1.3, (c) => dibujarMascota(id, Pincel(c, 1), t: q / (mueve ? 12 : 8) * 2 * pi / 3, fase: q / 12, correr: mueve ? 1 : 0));
    final k = .4 + .6 * max(.72, luz);
    _pegar(im, b, k > .99 ? null : (Paint()..colorFilter = ColorFilter.mode(Color.from(alpha: 1, red: k, green: k, blue: k), BlendMode.modulate)));
  }

  void _heroe(Mundo m) {
    if (m.buceo || m.nada && m.muerto < 0) return _buzo(m);
    final entra = m.entrando >= 0;
    if (m.muerto < 0 && m.y > -260 && !entra) _sombra(m.x, 62, (1 + m.y / 260).clamp(0, 1));
    _c.save();
    if (entra) {
      // Camina hacia el fondo: cada vez más pequeño y más oscuro.
      final u = (m.entrando / duraEntrada).clamp(0.0, 1.0);
      final (o, tam) = caminoBoca(u);
      _c.translate(m.nivel.boca! - bocaInicio.dx + o.dx, o.dy + 2);
      _c.scale(tam);
      final k = 1 - .8 * u * u;
      _c.saveLayer(const Rect.fromLTWH(-120, -200, 240, 230), Paint()..colorFilter = ColorFilter.mode(Color.from(alpha: 1, red: k, green: k, blue: k), BlendMode.modulate));
    } else {
      _c.translate(m.x, m.y + 2);
      _c.scale(m.dir.toDouble(), 1);
    }
    if (m.muerto >= 0) {
      _c.translate(0, -60);
      _c.rotate(-m.giroMuerte);
      _c.translate(0, 60);
    } else if (!m.sismo && !m.cueva && !m.basurero && !m.margarita && !m.zoo || m.dentro || m.fogonazo > 0) {
      // Haz de luz (de día no se nota).
      final o = Offset(4 + cos(m.apunta) * 56 - sin(m.apunta) * 15, -84 + sin(m.apunta) * 56 + cos(m.apunta) * 15);
      _c.save();
      _c.translate(o.dx, o.dy + 40 * m.agache);
      _c.rotate(m.apunta);
      final fuerte = m.fogonazo > 0;
      const b = Rect.fromLTRB(-24, -118, 424, 118);
      final im = _sprite('haz$fuerte', b, .5, (c) => c.drawPath(
        Path()
          ..moveTo(0, -8)
          ..lineTo(370, -92)
          ..quadraticBezierTo(410, 0, 370, 92)
          ..lineTo(0, 8)
          ..close(),
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
          ..shader = Gradient.radial(Offset.zero, 400, [const Color(0xfffff0b8).withValues(alpha: fuerte ? .6 : .36), const Color(0x22ffe8a0), const Color(0x00ffe8a0)], [0, .55, 1]),
      ));
      _pegar(im, b, Paint()..blendMode = BlendMode.plus);
      _c.restore();
    }
    if (m.sismo) {
      // En el aire la bicicleta se inclina un poco.
      if (!m.suelo && m.muerto < 0) _c.rotate((m.vy / 1000).clamp(-.8, .8) * .22);
      _c.translate(0, -altoSillin);
    }
    atuendo.aseo = m.basurero; // Guantes y tapabocas.
    final pedal = m.sismo ? m.x / 60 * m.dir : null;
    // En la mina va de pie dentro del carrito.
    final carrito = m.minas && m.dentroMina(m.x) && !m.gano && !entra;
    if (carrito) _c.translate(0, -24);
    dibujarHeroe(
      Pincel(_c, max(.72, m.luzEn(m.x))),
      fase: m.fase,
      correr: entra || m.zambullida >= 0 ? 1 : m.sismo || carrito ? 0 : (m.vx.abs() / 330).clamp(0, 1),
      suelo: m.suelo || m.sismo,
      pedal: pedal,
      montura: pedal == null ? null : () => dibujarBici(Pincel(_c, 1), rueda: m.x / 23.5 * m.dir, pedal: pedal, carga: 1 - m.listos / m.postes.length),
      vy: m.vy,
      apunta: m.apunta,
      t: _t,
      fogonazo: m.fogonazo,
      agache: m.agache,
      atuendo: atuendo,
      buceo: m.margarita,
    );
    if (carrito) {
      _c.translate(0, 24);
      dibujarCarrito(Pincel(_c, 1), rueda: m.x / 11);
    }
    if (m.escudo || m.burbuja > 0) _escudo(m);
    if (entra) _c.restore();
    _c.restore();
  }

  /// Burbujas que cubren al jugador por completo: la azul del escudo y la verde de Tsunami.
  void _escudo(Mundo m) {
    final o = Offset(2, -m.alto / 2 - 8), r = max(74.0, (m.alto + 66) / 2);
    if (m.escudo) _burbuja(o, r, const Color(0xff58c8ff), _parpadeo(m.escudoT));
    if (m.burbuja > 0) _burbuja(o, r + 8, const Color(0xff4cff7a), _parpadeo(m.burbuja));
  }

  /// El último medio segundo parpadea: avisa que se acaba.
  double _parpadeo(double queda) => queda < .6 && (_t * 12).floor().isEven ? .4 : 1.0;

  /// Una burbuja perfectamente redonda, con su brillo, centrada en [o].
  void _burbuja(Offset o, double r, Color k, double f) {
    final b = Rect.fromCircle(center: o, radius: r + sin(_t * 6) * 1.5);
    _mancha(b.inflate(30), k.withValues(alpha: .3 * f));
    _c.drawOval(
      b,
      Paint()..shader = Gradient.radial(b.center, b.width / 2, [k.withValues(alpha: .04), k.withValues(alpha: .10 * f), k.withValues(alpha: .5 * f)], const [0, .65, 1]),
    );
    _c.drawOval(b, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Color.lerp(k, const Color(0xffffffff), .8)!.withValues(alpha: .9 * f));
    _c.drawArc(b.deflate(9), pi * 1.1, .7, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xffffffff).withValues(alpha: .7 * f));
  }

  void _proyectil(Mundo m, Proyectil p) {
    if (m.basurero && _proyectilSF(p)) return;
    final l = Pincel(_c, max(.6, m.luzEn(p.x)));
    switch (p.tipo) {
      case TipoProy.luz:
        final a = atan2(p.vy, p.vx);
        final e = p.poder?.elemento ?? Elemento.rayo;
        _c.save();
        _c.translate(p.x, p.y);
        _c.rotate(a);
        if (p.poder?.id == 'michu') {
          // El zarpazo de Michu: tres rasguños grandes y brillantes, con un borde oscuro para
          // que se vean sobre cualquier fondo.
          for (final borde in [true, false]) {
            for (final d in [-20.0, 0.0, 20.0]) {
              _c.drawPath(
                Path()
                  ..moveTo(-36, d - 9)
                  ..quadraticBezierTo(6, d - 16, 32, d + 9),
                Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = borde ? 13 : 8
                  ..strokeCap = StrokeCap.round
                  ..color = borde ? const Color(0x88602800) : d == 0 ? const Color(0xffffffff) : const Color(0xffffe060),
              );
            }
          }
        } else if (p.poder?.id == 'drago') {
          dibujarGasDrago(_c, p.t);
        } else if (p.poder?.id == 'fenix') {
          dibujarFuegoFenix(_c, p.t);
        } else {
          dibujarDisparo(_c, e, p.t, bomba: (p.poder?.abanico ?? 0) > 0);
        }
        _c.restore();
        _brillo(p.x, p.y, p.poder?.id == 'michu' ? 96 : p.poder?.id == 'drago' ? 90 : 64, p.poder?.id == 'drago' ? const Color(0x7766ff44) : p.poder?.id == 'fenix' ? const Color(0x88ff3818) : coloresElemento[e]!.$3);
      case TipoProy.chispa:
        _brillo(p.x, p.y, 34, const Color(0xaa40c8ff));
        final r = Random((_t * 30).floor());
        for (var i = 0; i < 6; i++) {
          final a = r.nextDouble() * 2 * pi;
          _c.drawLine(Offset(p.x, p.y), Offset(p.x + cos(a) * 20, p.y + sin(a) * 20), Paint()
            ..strokeWidth = 2
            ..color = const Color(0xffc8f4ff));
        }
        _c.drawCircle(Offset(p.x, p.y), 7, Paint()..color = const Color(0xffffffff));
      case TipoProy.onda:
        for (var i = 0; i < 4; i++) {
          _mancha(Rect.fromCenter(center: Offset(p.x - p.vx.sign * i * 14, -10), width: 60 - i * 8, height: 46 - i * 8),
              Color.fromRGBO(255, 190, 110, .5 - i * .1));
        }
        _c.drawPath(
          Path()
            ..moveTo(p.x - 30, 0)
            ..quadraticBezierTo(p.x, -62, p.x + 30, 0)
            ..close(),
          Paint()..color = const Color(0xccc8a070),
        );
      case TipoProy.gota:
        final a = atan2(p.vy, p.vx);
        for (var i = 0; i < 4; i++) {
          _c.drawCircle(Offset(p.x - cos(a) * i * 11, p.y - sin(a) * i * 11), 13 - i * 2.6, Paint()..color = Color.fromRGBO(120, 200, 240, .9 - i * .2));
        }
        _c.drawCircle(Offset(p.x - 4, p.y - 4), 4, Paint()..color = const Color(0xccffffff));
      case TipoProy.sonido:
        if (m.margarita) {
          // El grito de la sirena: una onda grande.
          _c.save();
          _c.translate(p.x, p.y);
          _c.scale(3);
          _c.translate(-p.x, -p.y);
          _ondaSonido(p);
          _c.restore();
        } else {
          _ondaSonido(p);
        }
      case TipoProy.ladrillo:
        // Sombra roja: avisa dónde va a caer.
        if (!p.mia && !m.vuelo) _c.drawOval(Rect.fromCenter(center: Offset(p.x, 4), width: 66 - ((-p.y) / 700).clamp(0.0, 1.0) * 30, height: 13), Paint()..color = const Color(0x88d02010));
        _c.save();
        _c.translate(p.x, p.y);
        _c.rotate(p.t * 4);
        _c.scale(1.6);
        dibujarLadrillo(l);
        _c.restore();
      case TipoProy.ola:
        final d = p.vx.sign, s = -m.agua;
        final ola = Path()
          ..moveTo(p.x - d * 70, s + 4)
          ..quadraticBezierTo(p.x - d * 20, s - 30, p.x + d * 4, s - 92)
          ..quadraticBezierTo(p.x + d * 40, s - 96, p.x + d * 44, s - 60)
          ..quadraticBezierTo(p.x + d * 22, s - 70, p.x + d * 18, s - 40)
          ..quadraticBezierTo(p.x + d * 20, s - 10, p.x + d * 40, s + 4)
          ..close();
        _c.drawPath(ola, Paint()..shader = Gradient.linear(Offset(0, s - 92), Offset(0, s), const [Color(0xeec8f0ff), Color(0xcc3c8cb0)]));
        _c.drawPath(ola, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xffffffff));
      case TipoProy.piedra || TipoProy.rodante || TipoProy.roca || TipoProy.lanzada:
        if (p.mia) _brillo(p.x, p.y, 70, const Color(0xaa70d0ff));
        if (p.tipo == TipoProy.roca) {
          // Aviso claro: sombra que crece y se pone roja donde va a caer.
          final u = (p.t / 1.4).clamp(0.0, 1.0);
          _c.drawOval(Rect.fromCenter(center: Offset(p.x, 5), width: 40 + 80 * u, height: 12 + 8 * u),
              Paint()..color = Color.fromRGBO(230, 30, 20, .25 + .4 * u));
          if ((_t * 8).floor().isEven) texto(_c, '!', Offset(p.x, -150), 44, al: TextAlign.center, ancho: 100, color: const Color(0xffff5030));
          if (p.espera > 0) return;
        }
        if (p.tipo == TipoProy.piedra && !m.vuelo) {
          // Sombra roja: avisa dónde va a caer.
          final caida = ((-p.y) / 700).clamp(0.0, 1.0);
          _c.drawOval(Rect.fromCenter(center: Offset(p.x, 4), width: 70 - caida * 30, height: 13), Paint()..color = const Color(0x77d02010));
        }
        _c.save();
        _c.translate(p.x, p.y);
        dibujarPiedra(l, p.radio, p.tipo == TipoProy.roca ? p.t * 2 : p.x / p.radio);
        _c.restore();
      case TipoProy.agua || TipoProy.llama || TipoProy.tornado:
        _proyectilVuelo(p);
      case TipoProy.bala || TipoProy.nota:
        _proyectilMar(p);
      case TipoProy.barril || TipoProy.rayo || TipoProy.aceite:
        _proyectilLago(m, p);
      case TipoProy.fruta:
        _c.drawOval(Rect.fromCenter(center: Offset(p.x, 4), width: 60 - ((-p.y) / 700).clamp(0.0, 1.0) * 26, height: 12), Paint()..color = const Color(0x77d02010));
        _c.save();
        _c.translate(p.x, p.y);
        _c.rotate(p.t * 9);
        _c.scale(1.4);
        dibujarCambur(_c);
        _c.restore();
      case TipoProy.rama:
        _ramaCae(p);
      case TipoProy.veneno:
        _venenoCae(p);
      case TipoProy.tiro:
        _tiroMina(p);
    }
  }

  /// Rama que se cae cuando el mandril brinca: primero la sombra roja que avisa, luego cae girando.
  void _ramaCae(Proyectil p) {
    final aviso = p.espera > 0;
    final cerca = ((p.y + 610) / 610).clamp(0.0, 1.0);
    final parpadeo = aviso && (p.t * 10).floor().isEven;
    _c.drawOval(
      Rect.fromCenter(center: Offset(p.x, 4), width: 70 + cerca * 50, height: 14 + cerca * 4),
      Paint()..color = Color(parpadeo ? 0xaaff3020 : 0x77d02010),
    );
    _c.save();
    _c.translate(p.x + (aviso ? sin(p.t * 40) * 4 : 0), p.y);
    _c.rotate(aviso ? sin(p.t * 30) * .08 : .3 + p.t * 3 + p.vivo);
    final palo = Paint()
      ..color = const Color(0xff6a4422)
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;
    _c.drawLine(const Offset(-58, 6), const Offset(58, -6), palo);
    _c.drawLine(const Offset(-8, 2), const Offset(-30, -26), palo..strokeWidth = 7);
    _c.drawLine(const Offset(22, -2), const Offset(40, 22), palo);
    for (final (dx, dy, r) in const [(-62.0, 2.0, 20.0), (-32.0, -30.0, 18.0), (60.0, -8.0, 22.0), (42.0, 24.0, 16.0), (10.0, -14.0, 14.0)]) {
      _c.drawCircle(Offset(dx, dy), r, Paint()..color = const Color(0xff3e8a2c));
      _c.drawCircle(Offset(dx - r * .3, dy - r * .3), r * .55, Paint()..color = const Color(0xff5aaa3a));
    }
    _c.restore();
  }

  void _frente(Mundo m) {
    if (m.vuelo) return _frenteVuelo(m);
    if (m.lago) return _frenteLago(m);
    if (m.paseo) return;
    if (m.zoo) return _frenteZoo(m);
    if (m.medanos) return _frenteMedanos(m);
    if (m.minas) return _frenteMinas(m);
    if (m.basurero) return _frenteBasurero(m);
    if (m.margarita) return _frenteMar(m);
    if (m.cueva) _rayos(m, paralaje: 1.15, f: .28, cada: 620);
    if (m.sismo) return; // Todo claro y con color.
    // Hojas muy cercanas, oscuras y desenfocadas: dan profundidad.
    final ox = camX * 1.35;
    for (var i = (ox / 940).floor() - 1; i < (ox + _w) / 940 + 1; i++) {
      final x = i * 940.0 + (i * 331 % 300) - ox;
      const b = Rect.fromLTWH(-160, -150, 320, 150);
      final im = _sprite('hojas${i % 3}', b, 1, (c) {
        final q = Random(i % 3 + 50);
        for (var k = 0; k < 9; k++) {
          final a = -pi / 2 + (q.nextDouble() - .5) * 2.2, L = 70 + q.nextDouble() * 70;
          final o = const Offset(0, 24), e = o + Offset(cos(a), sin(a)) * L, n = Offset(-sin(a), cos(a)) * 15;
          final md = Offset.lerp(o, e, .5)!;
          c.drawPath(
            Path()
              ..moveTo(o.dx, o.dy)
              ..quadraticBezierTo(md.dx + n.dx, md.dy + n.dy, e.dx, e.dy)
              ..quadraticBezierTo(md.dx - n.dx, md.dy - n.dy, o.dx, o.dy),
            Paint()
              ..color = const Color(0xee070b14)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
          );
        }
      });
      _pegar(im, b.shift(Offset(x, altoVista)));
    }
    if (m.inundado) {
      // Aguacero.
      _c.drawRect(Rect.fromLTWH(-20, -20, _w + 40, altoVista + 40), Paint()..color = Color.lerp(const Color(0x1c0c1830), const Color(0x14ffe8a0), m.sol)!);
      final q = Paint()
        ..strokeWidth = 1.6
        ..color = const Color(0x70d8e8ff);
      for (var k = 0; k < (ligero ? 50 : 120); k++) {
        final y = (k * 71.3 + _t * (820 + k % 7 * 70)) % (altoVista + 60) - 30;
        final x = (k * 131.7 - camX * .6) % (_w + 240) - y * .2;
        _c.drawLine(Offset(x, y), Offset(x - 5, y + 24), q);
      }
    }
    final r = Rect.fromLTWH(-20, -20, _w + 40, altoVista + 40);
    _c.drawRect(r, Paint()..shader = Gradient.radial(r.center, _w * .66, [const Color(0x00000010), const Color(0x00000010), Color.lerp(Color(m.cueva ? 0x22102008 : 0x5a000010), const Color(0x18000010), m.sol)!], const [0, .6, 1]));
  }

  /// Textos ya armados, con su sombra difusa, como imagen: armar y difuminar párrafos en cada
  /// cuadro es de lo más caro para un teléfono modesto. Se guardan los últimos que se usaron.
  final _textos = <String, (Image, Rect)>{};
  double _escTexto = 1.5;

  void texto(Canvas c, String t, Offset o, double tam, {Color color = const Color(0xffffffff), TextAlign al = TextAlign.left, double ancho = 900}) {
    final clave = '$t|$tam|${color.toARGB32() | 0xff000000}|${al.index}|$ancho';
    var e = _textos.remove(clave);
    if (e == null) {
      final p = ParagraphBuilder(ParagraphStyle(textAlign: al))
        ..pushStyle(TextStyle(
          color: color.withValues(alpha: 1),
          fontFamily: 'Segoe UI',
          fontSize: tam,
          fontWeight: FontWeight.w900,
          shadows: const [Shadow(color: Color(0xdd000000), blurRadius: 6, offset: Offset(1.5, 2))],
        ))
        ..addText(t);
      final g = p.build()..layout(ParagraphConstraints(width: ancho));
      final corre = al == TextAlign.center ? ancho / 2 : al == TextAlign.right ? ancho : 0.0;
      final izq = al == TextAlign.center ? (ancho - g.longestLine) / 2 : al == TextAlign.right ? ancho - g.longestLine : 0.0;
      // Solo la parte con letras, más el borde de la sombra.
      final caja = Rect.fromLTWH(izq - 10, -8, g.longestLine + 22, g.height + 18);
      final rec = PictureRecorder();
      Canvas(rec)
        ..scale(_escTexto)
        ..translate(-caja.left, -caja.top)
        ..drawParagraph(g, Offset.zero);
      final pic = rec.endRecording();
      final im = pic.toImageSync(max(1, (caja.width * _escTexto).ceil()), max(1, (caja.height * _escTexto).ceil()));
      pic.dispose();
      e = (im, caja.shift(Offset(-corre, -g.height / 2)));
      g.dispose();
      if (_textos.length >= 40) _textos.remove(_textos.keys.first)!.$1.dispose();
    }
    _textos[clave] = e;
    final (im, caja) = e;
    c.drawImageRect(
      im,
      Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
      caja.shift(o),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(255, 255, 255, color.a),
    );
  }

  void _hud(Mundo m) {
    _c.drawRect(Rect.fromLTWH(0, 0, _w, 100),
        Paint()..shader = Gradient.linear(Offset.zero, const Offset(0, 100), const [Color(0x99060818), Color(0x00060818)]));
    final mx = m.maxCorazones.round(), dx = (mx - 3) * 40.0;
    for (var i = 0; i < mx; i++) {
      final x = 44.0 + i * 40;
      final h = Path()
        ..moveTo(x, 56)
        ..cubicTo(x - 30, 34, x - 14, 18, x, 32)
        ..cubicTo(x + 14, 18, x + 30, 34, x, 56);
      void pinta(List<Color> k) => _c.drawPath(h, Paint()..shader = Gradient.radial(Offset(x - 5, 30), 30, k, const [0, .5, 1]));
      pinta(const [Color(0x66303850), Color(0x66202840), Color(0x66101828)]);
      final lleno = (m.corazones - i).clamp(0.0, 1.0); // Puede quedar medio corazón.
      if (lleno > 0) {
        _c.save();
        _c.clipRect(Rect.fromLTWH(x - 20, 10, 40 * lleno, 60));
        pinta(const [Color(0xffff9a8a), Color(0xffe02030), Color(0xff8a0818)]);
        _c.restore();
      }
      _c.drawPath(h, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xaaffffff));
    }
    // Energía del escudo.
    final eb = const Rect.fromLTWH(30, 70, 124, 9);
    _c.drawRRect(RRect.fromRectAndRadius(eb.inflate(2), const Radius.circular(6)), Paint()..color = const Color(0x99000000));
    final listo = !m.escudo && m.escudoEspera <= 0;
    _c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(eb.left, eb.top, eb.width * m.cargaEscudo, eb.height), const Radius.circular(5)),
      Paint()..color = listo ? const Color(0xff58c8ff) : m.escudo ? const Color(0xffe8f8ff) : const Color(0xff7080a0),
    );
    texto(_c, m.escudo ? '¡Cubierto!' : listo ? 'Escudo listo' : 'Escudo en ${m.escudoEspera.ceil()}', const Offset(164, 74), 15);
    texto(_c, 'Vidas ${m.vidas}/$maxVidas', Offset(170 + dx, 38), 22);
    _mango(318 + dx, 38, false);
    // Con las vidas al tope, los mangos solo se acumulan.
    final tope = m.vidas >= maxVidas;
    if (!tope) texto(_c, '${m.cuentaMangos % mangosPorVida}/$mangosPorVida', Offset(340 + dx, 38), 22);
    texto(_c, 'Total ${m.mangosPrevios + m.cuentaMangos}', Offset((tope ? 340 : 412) + dx, 38), tope ? 22 : 17, color: const Color(0xffffd890));
    // Bombillos: uno por poste.
    for (var i = 0; i < m.postes.length; i++) {
      final x = _w - 40 - (m.postes.length - 1 - i) * 34, on = m.postes[i].listo;
      if (m.inundado) {
        // Desagües: una tapa por válvula.
        if (on) _brillo(x, 34, 24, const Color(0x9958c8ff));
        _c.drawCircle(Offset(x, 34), 12, Paint()..color = on ? const Color(0xff58c8ff) : const Color(0x88303a58));
        for (final d in [-5.0, 0.0, 5.0]) {
          _c.drawLine(Offset(x - 7, 34 + d), Offset(x + 7, 34 + d), Paint()
            ..strokeWidth = 2
            ..color = on ? const Color(0xff10405c) : const Color(0x88808aa8));
        }
        continue;
      }
      if (m.persecucion != null) {
        _iconoLadron(m, i, x, on);
        continue;
      }
      if (m.carrera != null) {
        _iconoCalle(x, on);
        continue;
      }
      if (m.vuelo) {
        _iconoIncendio(x, on);
        continue;
      }
      if (m.nivel.lago) {
        _iconoMancha(x, on);
        continue;
      }
      if (m.zoo) {
        _iconoJaula(x, on);
        continue;
      }
      if (m.medanos) {
        _iconoLetrero(x, on);
        continue;
      }
      if (m.basurero) {
        _iconoBolsa(x, on);
        continue;
      }
      if (m.margarita) {
        _iconoPez(x, on);
        continue;
      }
      if (m.sismo) {
        // Cajas de medicina: con su cruz rosada cuando ya se entregaron.
        if (on) _brillo(x, 34, 26, const Color(0x99ff70b0));
        _c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 34), width: 25, height: 25), const Radius.circular(5)), Paint()..color = on ? const Color(0xffffffff) : const Color(0x99303a58));
        cruzRosada(_c, x, 34, 16, on ? const Color(0xffff4f9c) : const Color(0x88c0c8e0));
        continue;
      }
      if (m.cueva) {
        // Cornetas: azul y tranquila cuando ya está apagada.
        if (on) _brillo(x, 34, 24, const Color(0x9970e0a0));
        _c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 35), width: 20, height: 30), const Radius.circular(4)), Paint()..color = on ? const Color(0xff58d088) : const Color(0xcc303a58));
        for (final (dy, r) in const [(27.0, 4.0), (40.0, 6.5)]) {
          _c.drawCircle(Offset(x, dy), r, Paint()..color = on ? const Color(0xff10502c) : const Color(0xffff6a50));
        }
        continue;
      }
      if (on) _brillo(x, 34, 26, const Color(0x99ffd060));
      _c.drawCircle(Offset(x, 32), 10, Paint()..color = on ? const Color(0xfffff0a8) : const Color(0x88303a58));
      _c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 5, 41, 10, 9), const Radius.circular(2)), Paint()..color = const Color(0xff9a9aa4));
    }
    if (!m.inundado) {
      texto(_c, _reloj(m.tiempo), Offset(_w - 24, 72), 18, al: TextAlign.right);
    } else if (!m.enJefe && !m.gano) {
      // Cuenta regresiva: lo que falta para que el agua lo tape todo.
      final poco = m.cuenta < 30;
      if (!poco || (_t * 4).floor().isEven) {
        texto(_c, 'Se inunda en ${_reloj(m.cuenta)}', Offset(_w - 24, 76), poco ? 28 : 23, al: TextAlign.right, color: poco ? const Color(0xffff5a40) : const Color(0xffd8f0ff));
      }
    }
    if (m.carrera != null) _hudCarrera(m);
    if (m.persecucion != null) _hudPersecucion(m);
    if (m.basurero) _hudCamion(m);
    final j = m.jefe;
    if (m.minas) {
      _hudRatazos(m);
    } else if (m.enJefe && j != null && j.viva) {
      final b = Rect.fromLTWH(_w / 2 - 230, 78, 460, 18);
      _c.drawRRect(RRect.fromRectAndRadius(b.inflate(3), const Radius.circular(12)), Paint()..color = const Color(0xbb000000));
      _c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(b.left, b.top, b.width * j.vida.clamp(0, m.vidaMaxJefe) / m.vidaMaxJefe, 18), const Radius.circular(9)),
        Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, const [Color(0xffff9a50), Color(0xffc01818)]),
      );
      texto(_c, m.nivel.jefe, Offset(_w / 2, 62), 20, al: TextAlign.center, color: const Color(0xffffd8a0));
    }
    _hudSuper(m);
    if (m.sanado > 0) _corazonSanado(m);
    if (m.avisoT > 0) {
      final a = min(1.0, m.avisoT * 2);
      texto(_c, m.aviso, Offset(_w / 2, 150), 34, al: TextAlign.center, color: const Color(0xffffe6a0).withValues(alpha: a));
    }
  }

  static String _reloj(double t) => reloj(t);
}

String reloj(double t) => '${t ~/ 60}:${(t % 60).floor().toString().padLeft(2, '0')}';
