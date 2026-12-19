/// El escenario de la calle: las casas, las aceras, los cerros y el cielo, puestos en su sitio en
/// metros y dibujados con perspectiva de verdad. Los dibujos vienen hechos en assets/boxeo/calle.webp
/// (los pinta herramientas/pintar_calle.dart).
///
/// La calle corre a lo largo de X. Hacia +z queda la casa blanca; hacia -z, la del muro de ladrillo;
/// hacia +x, la bajada en curva, y hacia -x, la esquina de la casa verde.
library;

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'motor3d.dart';
import 'pieles.dart';

/// Un dibujo del atlas: su tamaño en metros y cuántos píxeles lleva cada metro.
class Zona {
  Zona(this.nombre, this.ancho, this.alto, this.ppm);
  final String nombre;
  final double ancho, alto, ppm;
  late final Offset origen;
  int get w => (ancho * ppm).round();
  int get h => (alto * ppm).round();
}

const anchoCalle = 2048;

/// Todos los dibujos, ya acomodados en el atlas, y el alto que ocupan. Al cambiar algo hay que
/// volver a hornear.
final (Map<String, Zona>, int) _atlas = _acomodar([
  Zona('casa', 6.9, 4.0, 130),
  Zona('muro', 9.0, 3.1, 112),
  Zona('patio', 9.4, 7.6, 62),
  Zona('rosa', 9.5, 5.4, 70),
  Zona('concreto', 8, 5.2, 36),
  Zona('turquesa', 6, 3.8, 80),
  Zona('murito', 6, 1.15, 80),
  Zona('crema', 9.55, 3.9, 88),
  Zona('blanco', 8.5, 3.6, 60),
  Zona('blancoPuerta', 8.5, 3.6, 80),
  Zona('naranja', 11.5, 2.9, 48),
  Zona('verdeLado', 8, 5.6, 52),
  Zona('verdeFrente', 8, 5.6, 52),
  Zona('hilera', 22, 4.5, 26),
  Zona('fondoIzq', 34, 5.6, 22),
  Zona('fondoDer', 26, 5, 22),
  Zona('cerroA', 110, 24, 8),
  Zona('cerroB', 110, 24, 8),
  Zona('cielo', 100, 18, 10),
  Zona('asfalto', 8.6, 8.6, 76),
  Zona('tiza', 6.6, 6.6, 84),
  Zona('acera', 4.3, 2.0, 100),
  Zona('bordillo', 4.3, .16, 100),
  Zona('teja', 2, .34, 100),
  Zona('tejaVieja', 2, .34, 100),
  Zona('moto', 2.1, 1.3, 150),
  Zona('camion', 2.5, 2.8, 46),
  Zona('carro', 1.9, 1.5, 50),
  Zona('poste', .34, 8, 40),
]);
Map<String, Zona> get zonas => _atlas.$1;
int get altoCalle => _atlas.$2;

(Map<String, Zona>, int) _acomodar(List<Zona> l) {
  const aire = 8;
  final orden = [...l]..sort((a, b) => b.h != a.h ? b.h - a.h : a.nombre.compareTo(b.nombre));
  // Del más alto al más bajo, cada uno en el hueco más arriba que encuentre, pegado a los de antes.
  final puestos = <Rect>[];
  for (final z in orden) {
    Rect? mejor;
    for (final x in [4.0, for (final p in puestos) ...[p.left, p.right]]) {
      for (final y in [4.0, for (final p in puestos) ...[p.top, p.bottom]]) {
        final r = Rect.fromLTWH(x, y, z.w + aire * 1.0, z.h + aire * 1.0);
        if (r.right > anchoCalle + 4 || puestos.any((p) => p.overlaps(r))) continue;
        if (mejor == null || r.bottom < mejor.bottom || (r.bottom == mejor.bottom && r.left < mejor.left)) mejor = r;
      }
    }
    puestos.add(mejor!);
    z.origen = mejor.topLeft;
  }
  final y = puestos.map((p) => p.bottom).reduce(max).round();
  return ({for (final z in orden) z.nombre: z}, y);
}

/// Hacia +x la calle se abre a la derecha en una curva suave mientras baja apenas. Todo se arma como si fuera recta y plana, y esto
/// lo lleva a su sitio: desde [_inicioCurva], con radio [_radio] hasta doblar [_giroTotal].
const _inicioCurva = 9.0, _radio = 62.0, _giroTotal = .85, _bajada = .045, _suave = 20.0;

double _anguloEn(double x) => ((x - _inicioCurva) / _radio).clamp(0.0, _giroTotal);

V3 _dobla(V3 p) {
  final s = p.x - _inicioCurva;
  if (s <= 0) return p;
  final a = _anguloEn(p.x), recto = max(0.0, s - _radio * _giroTotal), ca = cos(a), sa = sin(a);
  // La pendiente entra poco a poco, a lo largo de [_suave] metros.
  final cae = s < _suave ? _bajada * s * s / (2 * _suave) : _bajada * (s - _suave / 2);
  return V3(_inicioCurva + _radio * sa + recto * ca + p.z * sa, p.y - cae, -_radio * (1 - ca) - recto * sa + p.z * ca);
}

/// Una cara plana: [a] abajo a la izquierda, [b] abajo a la derecha y [d] arriba a la izquierda, vista
/// de frente. Por detrás no se ve.
class _Cara {
  _Cara(String zona, this.a, this.b, this.d, {this.luz = 1, double u0 = 0, double u1 = 1, double v0 = 0, double v1 = 1, this.siempre = false}) : c = b + (d - a), n = (b - a).cruz(d - a) {
    final z = zonas[zona]!, o = z.origen;
    // Medio píxel hacia adentro: que no se cuele el dibujo de al lado.
    uA = o.dx + .5 + (z.w - 1) * u0;
    uB = o.dx + .5 + (z.w - 1) * u1;
    vA = o.dy + .5 + (z.h - 1) * (1 - v0);
    vD = o.dy + .5 + (z.h - 1) * (1 - v1);
  }
  _Cara._en(_Cara k, this.a, this.b, this.c, this.d) : n = (b - a).cruz(d - a), luz = k.luz, siempre = k.siempre, uA = k.uA, uB = k.uB, vA = k.vA, vD = k.vD;

  /// La misma, en la parte de la calle que dobla y baja.
  _Cara get doblada => _Cara._en(this, _dobla(a), _dobla(b), _dobla(c), _dobla(d));

  final V3 a, b, c, d, n;
  final double luz;
  final bool siempre;
  late final double uA, uB, vA, vD;
}

/// Lo que se dibuja junto, de atrás hacia adelante. Entre dos grupos del mismo lado de la calle va
/// primero el que queda más lejos a lo largo de ella.
class _Grupo {
  _Grupo(this.x0, this.x1, this.caras);
  final double x0, x1;
  final List<_Cara> caras;
  double lejos(double x) => x < x0 ? x0 - x : (x > x1 ? x - x1 : 0);
}

class Calle {
  Calle._(this._im)
    : _pincel = Paint()
        ..filterQuality = FilterQuality.medium
        ..shader = ImageShader(_im, TileMode.clamp, TileMode.clamp, Float64List.fromList(const [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]), filterQuality: FilterQuality.medium);

  static Future<Calle> abrir() async => Calle._(await abrirImagen('calle'));

  final Image _im;
  final Paint _pincel;
  void soltar() => _im.dispose();

  /// El borde de la calle, el frente de las casas y lo alto de la acera.
  static const _borde = 4.3, _frente = 6.3, _acera = .14;

  /// Una pared a lo largo de la calle, a [pz] del centro. Del lado de la casa blanca la izquierda es
  /// -x; del otro, +x.
  static _Cara _pared(String z, double x0, double x1, double pz, double y0, double y1, bool casa, {double luz = 1, double u0 = 0, double u1 = 1}) =>
      casa ? _Cara(z, V3(x0, y0, pz), V3(x1, y0, pz), V3(x0, y1, pz), luz: luz, u0: u0, u1: u1) : _Cara(z, V3(x1, y0, -pz), V3(x0, y0, -pz), V3(x1, y1, -pz), luz: luz, u0: u0, u1: u1);

  /// Las casas de un dibujo largo, cada una derecha en su pedazo de la curva. [cortes]: dónde termina
  /// cada una en el dibujo (m).
  static List<_Cara> _casas(String z, double x0, double alto, bool casa, List<double> cortes) => [
    for (var i = 1; i < cortes.length; i++)
      () {
        final w = zonas[z]!.ancho, a = cortes[i - 1], b = cortes[i];
        return casa ? _pared(z, x0 + a, x0 + b, _frente, _acera, alto, true, u0: a / w, u1: b / w).doblada : _pared(z, x0 + w - b, x0 + w - a, _frente, _acera, alto, false, u0: a / w, u1: b / w).doblada;
      }(),
  ];

  /// Una pared a lo ancho: [haciaMas] si se ve mirando hacia +x.
  static _Cara _traves(String z, double x, double z0, double z1, double y0, double y1, bool haciaMas, {double luz = 1}) =>
      haciaMas ? _Cara(z, V3(x, y0, z1), V3(x, y0, z0), V3(x, y1, z1), luz: luz) : _Cara(z, V3(x, y0, z0), V3(x, y0, z1), V3(x, y1, z0), luz: luz);

  static _Cara _piso(String z, double x0, double x1, double z0, double z1, double y, {bool espejo = false, bool espejoZ = false, double luz = 1}) =>
      _Cara(z, V3(x0, y, z0), V3(x1, y, z0), V3(x0, y, z1), u0: espejo ? 1 : 0, u1: espejo ? 0 : 1, v0: espejoZ ? 1 : 0, v1: espejoZ ? 0 : 1, luz: luz);

  /// Un alero de tejas que sale [sale] de la pared, a lo largo de la calle.
  static List<_Cara> _alero(String z, double x0, double x1, double y, double sale, bool casa) => [
    for (var i = 0; i < ((x1 - x0) / 2).ceil(); i++)
      if (casa)
        _Cara(z, V3(x0 + i * 2, y, _frente - sale), V3(min(x1, x0 + i * 2 + 2), y, _frente - sale), V3(x0 + i * 2, y + .26, _frente), u1: min(1, (x1 - x0 - i * 2) / 2))
      else
        _Cara(z, V3(x1 - i * 2, y, -_frente + sale), V3(max(x0, x1 - i * 2 - 2), y, -_frente + sale), V3(x1 - i * 2, y + .26, -_frente), u1: min(1, (x1 - x0 - i * 2) / 2)),
  ];

  static final List<_Cara> _suelo = () {
    const l = 8.6;
    // Debajo de todo, la tierra que se pierde hacia los cerros.
    // Del lado de la bajada va cuesta abajo con ella, llena de monte.
    const baja = _inicioCurva + _suave / 2;
    final s = <_Cara>[
      _Cara('asfalto', const V3(-90, -.05, -90), const V3(baja, -.05, -90), const V3(-90, -.05, 90), luz: .72),
      _Cara('cerroA', const V3(baja, -.05, 90), const V3(baja, -.05, -90), const V3(90, -.05 - _bajada * (90 - baja), 90), v0: .1, v1: .4, luz: .8, siempre: true),
    ];
    void baldosas(int i0, int i1, int j0, int j1) {
      for (var i = i0; i <= i1; i++) {
        for (var j = j0; j <= j1; j++) {
          s.add(_piso('asfalto', i * l - l / 2, i * l + l / 2, j * l - l / 2, j * l + l / 2, 0, espejo: i.isOdd, espejoZ: j.isOdd));
        }
      }
    }

    baldosas(-7, 0, 0, 0);
    // La bajada, en tajadas para que la curva salga redonda.
    for (var q = 0; q < 33; q++) {
      final x = l / 2 + q * l / 4, u = q % 4 / 4, e = (q ~/ 4).isEven;
      s.add(_Cara('asfalto', V3(x, 0, -l / 2), V3(x + l / 4, 0, -l / 2), V3(x, 0, l / 2), u0: e ? 1 - u : u, u1: e ? .75 - u : u + .25, siempre: true).doblada);
    }
    baldosas(-2, -2, -4, -1); // La calle que cruza.
    baldosas(-2, -2, 1, 4);
    void aceras(double x0, double x1, bool casa) {
      final n = ((x1 - x0) / 4.3).round(), p = (x1 - x0) / n;
      for (var i = 0; i < n; i++) {
        final a = x0 + i * p, b = a + p, e = i.isOdd;
        s
          ..add(casa ? _piso('acera', a, b, _borde, _frente, _acera, espejo: e) : _Cara('acera', V3(b, _acera, -_borde), V3(a, _acera, -_borde), V3(b, _acera, -_frente), u0: e ? 1 : 0, u1: e ? 0 : 1))
          ..add(_pared('bordillo', a, b, _borde, 0, _acera, casa));
      }
    }

    // En la bajada siguen por debajo de las casas: así no queda un hueco entre la curva y las paredes.
    for (var q = 0; q < 31; q++) {
      final x = l + q * l / 4, y = x + l / 4, u = q.isEven ? .5 : 1.0;
      s
        ..add(_Cara('acera', V3(x, _acera, _borde), V3(y, _acera, _borde), V3(x, _acera, _frente + .6), u0: u - .5, u1: u).doblada)
        ..add(_Cara('acera', V3(y, _acera, -_borde), V3(x, _acera, -_borde), V3(y, _acera, -_frente - .6), u0: u - .5, u1: u).doblada)
        ..add(_pared('bordillo', x, y, _borde, 0, _acera, true, u0: u - .5, u1: u).doblada)
        ..add(_pared('bordillo', x, y, _borde, 0, _acera, false, u0: u - .5, u1: u).doblada);
    }
    aceras(-12.9, l, true);
    aceras(-55.9, -21.5, true);
    aceras(-12.9, l, false);
    aceras(-55.9, -21.5, false);
    s
      ..add(_Cara('acera', const V3(4.5, _acera, -_frente), const V3(-4.5, _acera, -_frente), const V3(4.5, _acera, -10.2), luz: .86))
      ..add(_piso('acera', 3.45, 9.5, _frente, 8.2, _acera, luz: .9))
      ..add(_piso('tiza', -3.3, 3.3, -3.3, 3.3, 0));
    return s;
  }();

  static final _ladoCasa = [
    _Grupo(-55, -21.5, [_pared('hilera', -55, -33, _frente, _acera, 4.2, true, luz: .92), _pared('blanco', -33, -21.5, _frente, _acera, 3.6, true, luz: .95)]),
    _Grupo(-12.9, -3.45, [_pared('crema', -12.9, -3.45, _frente, _acera, 3.9, true), ..._alero('teja', -12.9, -3.45, 3.72, .34, true)]),
    _Grupo(-3.45, 3.45, [
      _traves('concreto', 3.45, _frente, 8.2, _acera, 4.0, false),
      _pared('casa', -3.45, 3.45, _frente, _acera, 4.0, true),
      // El escalón de la entrada y el alero viejo.
      _Cara('acera', const V3(-3.45, .30, _frente - .42), const V3(3.45, .30, _frente - .42), const V3(-3.45, .30, _frente), v0: .6, v1: .9),
      _Cara('bordillo', const V3(-3.45, _acera, _frente - .42), const V3(3.45, _acera, _frente - .42), const V3(-3.45, .30, _frente - .42)),
      ..._alero('tejaVieja', -3.50, 3.50, 2.90, .34, true),
    ]),
    _Grupo(3.45, 9.5, [_pared('turquesa', 3.45, 9.5, 8.2, _acera, 3.8, true), _pared('murito', 3.45, 9.5, _frente, _acera, 1.15, true)]),
    _Grupo(55, 77, _casas('hilera', 55, 4.5, true, const [0, 7, 14, 22]).reversed.toList()),
    _Grupo(21, 55, _casas('fondoIzq', 21, 5.6, true, const [0, 4, 8.75, 13.5, 20, 27, 34]).reversed.toList()),
    _Grupo(9.5, 21, [_traves('concreto', 9.5, _frente, 13, _acera, 2.9, true).doblada, ..._casas('naranja', 9.5, 2.9, true, const [0, 5.2, 11.5])]),
  ];

  static final _ladoMuro = [
    _Grupo(-57, -21.5, [
      _pared('hilera', -51.5, -29.5, _frente, _acera, 4.5, false),
      _traves('verdeLado', -21.5, -14.3, -_frente, 0, 5.6, false),
      _pared('verdeFrente', -29.5, -21.5, _frente, _acera, 5.6, false),
    ]),
    _Grupo(-12.9, -4.5, [_pared('blancoPuerta', -12.9, -4.5, _frente, _acera, 3.6, false)]),
    _Grupo(-4.5, 4.5, [_pared('patio', -4.7, 4.7, 10.2, 0, 7.6, false), _traves('concreto', 4.5, -14.3, -_frente, _acera, 5.2, true), _traves('concreto', -4.5, -14.3, -_frente, _acera, 3.6, false, luz: .95), _pared('muro', -4.5, 4.5, _frente, _acera, 3.2, false), ..._alero('teja', -4.6, 4.6, 3.02, .22, false)]),
    _Grupo(4.5, 14, [_pared('rosa', 4.5, 14, _frente, _acera, 5.4, false).doblada]),
    _Grupo(14, 43, [..._casas('hilera', 21, 4.5, false, const [0, 7, 14, 22]), _pared('blanco', 14, 21, _frente, _acera, 3.4, false, luz: .85).doblada]),
  ];

  static V3 _enCerro(double centro, int k, double y) {
    final a = centro + (k / 12 - .5) * 1.75;
    return V3(sin(a) * 75, y, cos(a) * 75);
  }

  static final _fondo = [
    // Los cerros, a los dos lados de la calle.
    for (final (z, centro) in const [('cerroA', pi / 2), ('cerroB', -pi / 2)])
      for (var i = 0; i < 12; i++) _Cara(z, _enCerro(centro, i, centro > 0 ? -4 : -2), _enCerro(centro, i + 1, centro > 0 ? -4 : -2), _enCerro(centro, i, 25), u0: i / 12, u1: (i + 1) / 12, siempre: true),
    _Cara('fondoDer', const V3(-58, 0, -13), const V3(-58, 0, 13), const V3(-58, 5, -13)),
  ];

  /// Lo suelto: de pie y más o menos de cara a la cámara. [gira]: cuánto puede voltearse a mirarla.
  static const _sueltos = [
    (z: 'carro', x: 31.5, z0: 3.3, y: 0.0, mira: -pi / 2, gira: .4),
    (z: 'camion', x: 26.0, z0: 2.9, y: 0.0, mira: -pi / 2, gira: .4),
    (z: 'carro', x: -33.0, z0: 2.9, y: 0.0, mira: pi / 2, gira: .4),
    (z: 'poste', x: -12.2, z0: 4.75, y: 0.0, mira: 0.0, gira: 9.0),
    (z: 'poste', x: 9.9, z0: 4.75, y: 0.0, mira: 0.0, gira: 9.0),
    (z: 'poste', x: -5.0, z0: -4.85, y: 0.0, mira: 0.0, gira: 9.0),
    (z: 'poste', x: -23.0, z0: -4.9, y: 0.0, mira: 0.0, gira: 9.0),
    (z: 'poste', x: 27.0, z0: -4.9, y: 0.0, mira: 0.0, gira: 9.0),
    (z: 'moto', x: -2.45, z0: 5.05, y: _acera, mira: pi, gira: .55),
  ];

  // --- Del mundo a la pantalla ----------------------------------------------------------------

  static const _tope = 30000;
  final _xy = Float32List(_tope * 2), _uv = Float32List(_tope * 2), _col = Int32List(_tope);
  int _n = 0;
  late Camara _cam;

  /// Los bordes de la vista: lo de afuera se recorta antes de dibujar.
  double _izq = 0, _der = 0, _arr = 0, _aba = 0;

  /// Un punto visto por la cámara: x, y, z, u, v.
  Float64List _punto(V3 p, double u, double v) {
    final m = _cam.marco, d = p - _cam.o;
    return Float64List(5)
      ..[0] = d.punto(m.ex)
      ..[1] = d.punto(m.ey)
      ..[2] = d.punto(m.ez)
      ..[3] = u
      ..[4] = v;
  }

  static Float64List _entre(Float64List a, Float64List b, double t) {
    final r = Float64List(5);
    for (var i = 0; i < 5; i++) {
      r[i] = a[i] + (b[i] - a[i]) * t;
    }
    return r;
  }

  static List<Float64List> _corta(List<Float64List> p, double Function(Float64List) f) {
    final l = <Float64List>[];
    for (var i = 0; i < p.length; i++) {
      final a = p[i], b = p[(i + 1) % p.length], fa = f(a), fb = f(b);
      if (fa >= 0) l.add(a);
      if ((fa >= 0) != (fb >= 0)) l.add(_entre(a, b, fa / (fa - fb)));
    }
    return l;
  }

  late final _bordes = <double Function(Float64List)>[
    (q) => q[2] - .12,
    (q) => q[0] + _izq * q[2],
    (q) => _der * q[2] - q[0],
    (q) => _arr * q[2] - q[1],
    (q) => q[1] + _aba * q[2],
  ];

  void _poner(_Cara k, [double alfa = 1]) {
    if (!k.siempre && k.n.punto(_cam.o - k.a) >= 0) return;
    var p = [_punto(k.a, k.uA, k.vA), _punto(k.b, k.uB, k.vA), _punto(k.c, k.uB, k.vD), _punto(k.d, k.uA, k.vD)];
    for (final f in _bordes) {
      p = _corta(p, f);
      if (p.length < 3) return;
    }
    final l = (255 * k.luz).clamp(0, 255).toInt(), color = (255 * alfa).round() << 24 | l << 16 | l << 8 | l;
    for (var i = 1; i < p.length - 1; i++) {
      _triangulo(p[0], p[i], p[i + 1], color, 0);
    }
  }

  /// Cuánto se notaría no partir este lado: su largo en la pantalla por lo que se aleja.
  double _falla(Float64List p, Float64List q) {
    final x = p[0] / p[2] - q[0] / q[2], y = p[1] / p[2] - q[1] / q[2];
    return _cam.foco * sqrt(x * x + y * y) * ((p[2] > q[2] ? p[2] / q[2] : q[2] / p[2]) - 1);
  }

  static Float64List _medio(Float64List p, Float64List q) => _entre(p, q, (sqrt(p[2] * q[2]) - p[2]) / (q[2] - p[2]));

  /// El Canvas estira las imágenes sin perspectiva: los triángulos que se alejan mucho se parten, y
  /// así las líneas no se doblan.
  void _triangulo(Float64List a, Float64List b, Float64List c, int color, int nivel) {
    final ab = _falla(a, b), bc = _falla(b, c), ca = _falla(c, a), m = max(ab, max(bc, ca));
    if (m > _cam.foco * .008 && nivel < 16) {
      final (p, q, r) = m == ab ? (a, b, c) : (m == bc ? (b, c, a) : (c, a, b));
      final x = _medio(p, q);
      _triangulo(p, x, r, color, nivel + 1);
      _triangulo(x, q, r, color, nivel + 1);
      return;
    }
    if (_n + 3 > _tope) return;
    for (final p in [a, b, c]) {
      final q = _cam.foco / p[2];
      _xy[_n * 2] = _cam.cx + p[0] * q;
      _xy[_n * 2 + 1] = _cam.cy - p[1] * q;
      _uv[_n * 2] = p[3];
      _uv[_n * 2 + 1] = p[4];
      _col[_n++] = color;
    }
  }

  /// Cuántos vértices llevó el último cuadro (para las pruebas).
  int get vertices => _n;
  static const topeVertices = _tope;

  /// [cerca]: a qué distancia de la cámara están los boxeadores; lo suelto que quede más acá no se
  /// dibuja, porque los taparía.
  void pintar(Canvas c, Size t, Camara cam, double cerca) {
    _cam = cam;
    _n = 0;
    const aire = .05;
    _izq = cam.cx / cam.foco + aire;
    _der = (t.width - cam.cx) / cam.foco + aire;
    _arr = cam.cy / cam.foco + aire;
    _aba = (t.height - cam.cy) / cam.foco + aire;

    // El cielo siempre queda igual de lejos. La imagen se repite dos veces alrededor.
    const lados = 24, r = 60.0;
    V3 en(int k, double y) => V3(cam.o.x + sin(k / lados * 2 * pi) * r, y, cam.o.z + cos(k / lados * 2 * pi) * r);
    for (var i = 0; i < lados; i++) {
      _poner(_Cara('cielo', en(i, -9), en(i + 1, -9), en(i, 44), u0: i % (lados ~/ 2) / (lados / 2), u1: (i % (lados ~/ 2) + 1) / (lados / 2), siempre: true));
    }
    _fondo.forEach(_poner);
    _suelo.forEach(_poner);
    for (final lado in [_ladoCasa, _ladoMuro]) {
      for (final g in [...lado]..sort((a, b) => b.lejos(cam.o.x).compareTo(a.lejos(cam.o.x)))) {
        g.caras.forEach(_poner);
      }
    }
    double hasta(({String z, double x, double z0, double y, double mira, double gira}) s) {
      final p = _dobla(V3(s.x, 0, s.z0)) - cam.o;
      return p.x * p.x + p.z * p.z;
    }

    for (final s in [..._sueltos]..sort((a, b) => hasta(b).compareTo(hasta(a)))) {
      final z = zonas[s.z]!, o = _dobla(V3(s.x, s.y, s.z0)), mira = s.mira + _anguloEn(s.x), d = o - cam.o, alfa = ((d.punto(cam.marco.ez) - cerca) / .5).clamp(0.0, 1.0);
      if (alfa <= 0) continue;
      final a0 = atan2(-d.x, -d.z), dif = atan2(sin(a0 - mira), cos(a0 - mira)), a = mira + dif.clamp(-s.gira, s.gira);
      // Vista de frente, su izquierda.
      final l = V3(cos(a), 0, -sin(a)) * (z.ancho / 2);
      _poner(_Cara(s.z, o + l, o - l, o + l + V3(0, z.alto, 0)), alfa);
    }
    if (_n > 0) {
      final v = Vertices.raw(VertexMode.triangles, Float32List.sublistView(_xy, 0, _n * 2), textureCoordinates: Float32List.sublistView(_uv, 0, _n * 2), colors: Int32List.sublistView(_col, 0, _n));
      c.drawVertices(v, BlendMode.modulate, _pincel);
      v.dispose();
    }
    _cables(c);
  }

  /// Los cables de la luz (desde, hasta y cuánto cuelgan): van de poste a poste y algunos cruzan.
  static final _tendidos = [
    for (final (i, y) in const [5.05, 5.25, 5.42, 5.9, 6.1].indexed) ...[
      (V3(-12.2, y, 4.75 + i * .06), V3(9.9, y + .1, 4.75 + i * .06), .95 + .08 * (i * 7 % 3)),
      (V3(9.9, y + .1, 4.75 + i * .06), V3(27, y + 1.4, -4.9), .8),
      (V3(-12.2, y, 4.75), V3(-40, y, 5.2 + i * .05), 1.1),
    ],
    (const V3(-5.0, 6.6, -4.85), const V3(9.9, 6.0, 4.75), .5),
    (const V3(-5.0, 6.9, -4.85), const V3(-12.2, 6.3, 4.75), .5),
    (const V3(-5.0, 6.7, -4.85), const V3(27, 7.4, -4.9), .7),
    (const V3(-5.0, 6.7, -4.85), const V3(-23, 6.5, -4.9), .7),
    (const V3(-12.2, 6.0, 4.75), const V3(-23, 6.2, -4.9), .5),
    (const V3(-12.2, 6.2, 4.75), const V3(-23, 6.8, -4.9), .4),
  ];

  void _cables(Canvas c) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final (a0, b0, cae) in _tendidos) {
      final a = _dobla(a0), b = _dobla(b0);
      (double, double, double)? antes;
      for (var i = 0; i <= 14; i++) {
        final f = i / 14, o = V3.mezcla(a, b, f), q = _cam.ver(V3(o.x, o.y - 4 * cae * f * (1 - f), o.z));
        if (q != null && antes != null && q.$3 > .5 && antes.$3 > .5) {
          p
            ..strokeWidth = max(.8, _cam.foco * .022 / ((q.$3 + antes.$3) / 2))
            ..color = Color.lerp(const Color(0xff15181d), const Color(0xff5d7080), (q.$3 / 60).clamp(0.0, .6))!;
          c.drawLine(Offset(antes.$1, antes.$2), Offset(q.$1, q.$2), p);
        }
        antes = q;
      }
    }
  }
}
