/// Los escenarios de la calle: las casas, las aceras y el cielo, puestos en su sitio en metros y
/// dibujados con perspectiva de verdad. Cada calle es un [Plano] (calle_paez.dart y
/// vista_hermosa.dart) con sus dibujos ya hechos en assets/boxeo/ (los pinta herramientas/pintar_calle.dart).
///
/// La calle corre a lo largo de X y la casa principal queda hacia +z. En la Calle Páez, hacia -z está
/// la casa del muro de ladrillo; hacia +x, la bajada en curva, y hacia -x, la esquina de la casa verde.
/// En Vista Hermosa, hacia -z está la casa del portón blanco; hacia -x, el bus y el final ciego de la
/// calle, y hacia +x, la casa blanca, el poste de los transformadores y el resto de la cuadra.
///
/// La Jaula (jaula.dart) no es una calle: es un patio cuadrado con el octágono en el medio. El Vacío
/// (vacio.dart) tampoco: un disco que flota sobre una ciudad. Ni La Fábrica (fabrica.dart): una nave cerrada.
/// La Placa (placa.dart) es el techo de una casa: se mira el barrio desde arriba, en todas las direcciones.
library;

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'casa_mapa.dart';
import 'motor3d.dart';
import 'obra.dart';
import 'pieles.dart';

part 'casa.dart';
part 'casa_calles.dart';
part 'casa_cuartos.dart';
part 'calle_paez.dart';
part 'fabrica.dart';
part 'impostor/casa_aprisa.dart';
part 'jaula.dart';
part 'placa.dart';
part 'vacio.dart';
part 'vista_hermosa.dart';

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

(Map<String, Zona>, int) _acomodar(List<Zona> l) {
  const aire = 8;
  final orden = [...l]..sort((a, b) => b.h != a.h ? b.h - a.h : a.nombre.compareTo(b.nombre));
  // Del más alto al más bajo, cada uno en el hueco más arriba que encuentre, pegado a los de antes.
  final puestos = <Rect>[];
  for (final z in orden) {
    Rect? mejor;
    final w = z.w + aire * 1.0, h = z.h + aire * 1.0, xs = {4.0, for (final p in puestos) ...[p.left, p.right]}, ys = {4.0, for (final p in puestos) ...[p.top, p.bottom]}.toList()..sort();
    for (final x in xs) {
      if (x + w > anchoCalle + 4) continue;
      // Solo estorban los de esa franja; y de arriba abajo, el primer hueco es el mejor de ella.
      final franja = [for (final p in puestos) if (p.left < x + w && p.right > x) p];
      for (final y in ys) {
        if (mejor != null && y + h > mejor.bottom) break;
        final r = Rect.fromLTWH(x, y, w, h);
        if (franja.any((p) => p.overlaps(r))) continue;
        if (mejor == null || r.bottom < mejor.bottom || (r.bottom == mejor.bottom && r.left < mejor.left)) mejor = r;
        break;
      }
    }
    puestos.add(mejor!);
    z.origen = mejor.topLeft;
  }
  final y = puestos.map((p) => p.bottom).reduce(max).round();
  return ({for (final z in orden) z.nombre: z}, y);
}

Zona _zona(String nombre) => _zonasPaez.$1[nombre] ?? _zonasVista.$1[nombre] ?? _zonasJaula.$1[nombre] ?? _zonasVacio.$1[nombre] ?? _zonasPlaca.$1[nombre] ?? _zonasFabrica.$1[nombre] ?? _zonasCasa.$1[nombre]!;

/// Algo suelto, de pie y más o menos de cara a la cámara. [gira]: cuánto puede voltearse a mirarla.
typedef _Suelto = ({String z, double x, double z0, double y, double mira, double gira});

/// Una luz: dónde está, qué tan grande se ve su resplandor (m), su color y cuánto alumbra (0..1).
typedef _Luz = ({V3 o, double r, int color, double fuerza});

/// Algo con volumen que está parado en la calle, como un bus: sus caras y lo que ocupa en el piso.
class _Volumen {
  _Volumen(this.piso, this.caras);
  final Rect piso;
  final List<_Cara> caras;
}

/// Todo lo que hace falta para dibujar una calle.
class Plano {
  Plano._(this.imagen, this._zonas, {this.cielo = 'cielo', required this._suelo, required this._lados, required this._fondo, required this._sueltos, required this._tendidos, this._volumenes = const [], this._luces = const [], this._fuegos = const [], this._malla = const [], this._carteles = const [], this._isla = const [], this._piezas = const [], this.bruma, Arbol Function()? arbol, this._dobla = _derecha, this._angulo = _nada}) : _arbol = arbol;

  /// El nombre de su atlas en assets/boxeo/.
  final String imagen;

  /// Cuál de sus dibujos es el cielo.
  final String cielo;
  final (Map<String, Zona>, int) _zonas;
  Map<String, Zona> get zonas => _zonas.$1;
  int get alto => _zonas.$2;
  final List<_Cara> _suelo, _fondo;
  final List<List<_Grupo>> _lados;
  final List<_Suelto> _sueltos;
  final List<_Volumen> _volumenes;

  final List<_Luz> _luces;

  /// Dónde arde un barril.
  final List<V3> _fuegos;

  /// Los lados de la jaula: los de atrás se dibujan antes que los boxeadores, y los de adelante, después.
  final List<_Cara> _malla;

  /// Lo que cuelga de ella: solo se ve en los de atrás.
  final List<_Cara> _carteles;

  /// El piso que flota: se dibuja de último, encima de todo lo que queda abajo. Con ella, el cielo da una sola
  /// vuelta y lo lejano se pierde en la bruma de este color.
  final List<_Cara> _isla;

  /// Lo que puede quedar delante o detrás de un peleador, y se dibuja aparte (ver [Calle.pieza]).
  final List<List<_Cara>> _piezas;
  final int? bruma;

  /// La Casa: todo lo que se camina, ordenado para verlo desde cualquier sitio (ver casa.dart).
  final Arbol Function()? _arbol;

  /// Los cables de la luz: desde, hasta y cuánto cuelgan.
  final List<(V3, V3, double)> _tendidos;

  /// Cómo se tuerce la calle, y cuánto ha girado en cada punto.
  final V3 Function(V3) _dobla;
  final double Function(double) _angulo;
  static V3 _derecha(V3 p) => p;
  static double _nada(double x) => 0;
}

/// Un punto de un cable que cuelga [cae] m entre [a] y [b].
V3 _cuelgaEn(V3 a, V3 b, double cae, double f) {
  final o = V3.mezcla(a, b, f);
  return V3(o.x, o.y - 4 * cae * f * (1 - f), o.z);
}

/// El borde de la calle, el frente de las casas y lo alto de la acera.
const _borde = 4.3, _frente = 6.3, _acera = .14;

/// Una pared a lo largo de la calle, a [pz] del centro. Del lado de la casa blanca la izquierda es
/// -x; del otro, +x.
_Cara _pared(String z, double x0, double x1, double pz, double y0, double y1, bool casa, {double luz = 1, double u0 = 0, double u1 = 1}) =>
    casa ? _Cara(z, V3(x0, y0, pz), V3(x1, y0, pz), V3(x0, y1, pz), luz: luz, u0: u0, u1: u1) : _Cara(z, V3(x1, y0, -pz), V3(x0, y0, -pz), V3(x1, y1, -pz), luz: luz, u0: u0, u1: u1);

/// Una pared a lo ancho: [haciaMas] si se ve mirando hacia +x.
_Cara _traves(String z, double x, double z0, double z1, double y0, double y1, bool haciaMas, {double luz = 1}) =>
    haciaMas ? _Cara(z, V3(x, y0, z1), V3(x, y0, z0), V3(x, y1, z1), luz: luz) : _Cara(z, V3(x, y0, z0), V3(x, y0, z1), V3(x, y1, z0), luz: luz);

_Cara _piso(String z, double x0, double x1, double z0, double z1, double y, {bool espejo = false, bool espejoZ = false, double luz = 1}) =>
    _Cara(z, V3(x0, y, z0), V3(x1, y, z0), V3(x0, y, z1), u0: espejo ? 1 : 0, u1: espejo ? 0 : 1, v0: espejoZ ? 1 : 0, v1: espejoZ ? 0 : 1, luz: luz);

/// Una cara plana: [a] abajo a la izquierda, [b] abajo a la derecha y [d] arriba a la izquierda, vista
/// de frente. Por detrás no se ve.
class _Cara {
  _Cara(String zona, this.a, this.b, this.d, {this.luz = 1, double u0 = 0, double u1 = 1, double v0 = 0, double v1 = 1, this.siempre = false, this.tinte = 0xffffff, this.lejos = double.infinity}) : c = b + (d - a), n = (b - a).cruz(d - a) {
    final z = _zona(zona), o = z.origen;
    // Medio píxel hacia adentro: que no se cuele el dibujo de al lado.
    uA = o.dx + .5 + (z.w - 1) * u0;
    uB = o.dx + .5 + (z.w - 1) * u1;
    vA = o.dy + .5 + (z.h - 1) * (1 - v0);
    vD = o.dy + .5 + (z.h - 1) * (1 - v1);
  }
  _Cara._en(_Cara k, this.a, this.b, this.c, this.d) : n = (b - a).cruz(d - a), luz = k.luz, siempre = k.siempre, tinte = k.tinte, lejos = k.lejos, uA = k.uA, uB = k.uB, vA = k.vA, vD = k.vD;

  /// La misma, en la parte de la calle que dobla y baja.
  _Cara get doblada => _Cara._en(this, _dobla(a), _dobla(b), _dobla(c), _dobla(d));

  final V3 a, b, c, d, n;
  final double luz;
  final bool siempre;

  /// El color que la tiñe, y más allá de qué distancia ya no se dibuja (ver [Retazo]).
  final int tinte;
  final double lejos;
  late final double uA, uB, vA, vD;

  /// La luz y el tinte juntos, como los quiere el lienzo.
  late final int color = () {
    int f(int s) => ((tinte >> s & 255) * luz).clamp(0, 255).toInt() << s;
    return f(16) | f(8) | f(0);
  }();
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
  Calle._(this._plano, this._im)
    : _pincel = Paint()
        ..filterQuality = FilterQuality.medium
        ..shader = ImageShader(_im, TileMode.clamp, TileMode.clamp, Float64List.fromList(const [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]), filterQuality: FilterQuality.medium);

  static Future<Calle> abrir(Plano p) async => Calle._(p, await abrirImagen(p.imagen));

  final Plano _plano;
  late final Arbol? _arbol = _plano._arbol?.call();

  /// La Casa: por qué paso de su giro va cada puerta (ver [pasosHoja]).
  List<int> hojas = List.filled(puertasCasa.length, 0);

  /// En La Casa, a quién mira la cámara; y cuánto se ven las rejas que le quedan por delante.
  V3? mira;

  /// La puerta que se dibuja casi transparente: la del closet, para quien está escondido adentro.
  int? traslucida;

  /// Las casas que tapan a otras, para no dibujar lo de atrás (ver [CasaDibujada]). Se apaga solo en las pruebas.
  bool quitaLoTapado = true;

  /// La Casa por el camino corto (ver impostor/casa_aprisa.dart). Solo lo prende el Impostor.
  bool aprisa = false;

  /// Por ese camino, cuánto se simplifica lo pequeño y lo lejano (1: nada) cuando el teléfono va justo.
  double suelta = 1;
  final _tapias = <Macizo>[];
  final Map<_Cara, double> _velos = Map.identity();

  /// El reloj, para lo que se mueve (el fuego).
  double t = 0;
  final Image _im;
  final Paint _pincel;
  late final Paint _borra = Paint()
    ..shader = _pincel.shader
    ..filterQuality = FilterQuality.medium
    ..blendMode = BlendMode.dstOut;
  void soltar() => _im.dispose();

  // --- Del mundo a la pantalla ----------------------------------------------------------------

  /// La Casa: la cámara está adentro, se ve de un lado al otro por la puerta, y los bordes de ese hueco.
  bool _adentro = false, _cruza = false, _todoTapa = false;
  List<V3> _porPuerta = const [];

  /// Cuánto se deja doblar una línea antes de partir el triángulo.
  double _fino = .008;

  /// Al recortar un cuerpo: hasta qué distancia de la cámara cuenta lo que lo tapa.
  double _hasta = 0;

  /// La Casa: cuántos vértices llevó el cuadro anterior, y cuánto se afloja por eso el partir las caras.
  int _llevadosAntes = 0;
  double _apuro = 1;
  Canvas? _lienzo;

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
    if (m > _cam.foco * _fino && nivel < 16) {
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
  int get vertices => _llevados;
  int _llevados = 0;
  static const topeVertices = _tope;

  /// [cerca]: a qué distancia de la cámara están los boxeadores; lo suelto que quede más acá no se
  /// dibuja, porque los taparía.
  ///
  /// [debajo]: dibuja lo que va cayendo por detrás del piso que flota.
  void pintar(Canvas c, Size t, Camara cam, double cerca, {void Function()? debajo}) {
    _cam = cam;
    _n = _llevados = 0;
    const aire = .05;
    _izq = cam.cx / cam.foco + aire;
    _der = (t.width - cam.cx) / cam.foco + aire;
    _arr = cam.cy / cam.foco + aire;
    _aba = (t.height - cam.cy) / cam.foco + aire;

    if (_arbol case final a?) return _pintarCasa(c, a);

    // El cielo siempre queda igual de lejos. La imagen se repite dos veces alrededor.
    const lados = 24, r = 60.0;
    V3 en(int k, double y) => V3(cam.o.x + sin(k / lados * 2 * pi) * r, y, cam.o.z + cos(k / lados * 2 * pi) * r);
    // La que flota lo ve todo alrededor: una sola vuelta, con el mar (+z) en el medio de la imagen.
    final vuelta = _plano._isla.isEmpty ? lados ~/ 2 : lados, desde = _plano._isla.isEmpty ? 0 : lados ~/ 2;
    for (var i = 0; i < lados; i++) {
      final u0 = (i + desde) % vuelta / vuelta, u1 = u0 + 1 / vuelta;
      _poner(_Cara(_plano.cielo, en(i, -9), en(i + 1, -9), en(i, 44), u0: u0, u1: u1, siempre: true));
      // Más arriba sigue el mismo cielo, volteado (solo lo más alto, estirado): con la cabeza echada atrás
      // por una patada se veía el borde.
      _poner(_Cara(_plano.cielo, en(i, 97), en(i + 1, 97), en(i, 44), u0: u0, u1: u1, v0: .88, siempre: true));
    }
    // Mirando derecho hacia arriba (tendido en el piso) se veía el hueco: la tapa.
    _poner(_Cara(_plano.cielo, const V3(-62, 0, -62) + V3(cam.o.x, 96.5, cam.o.z), const V3(62, 0, -62) + V3(cam.o.x, 96.5, cam.o.z), const V3(-62, 0, 62) + V3(cam.o.x, 96.5, cam.o.z), u0: .5, u1: .501, v0: .88, v1: .882, siempre: true));
    _plano._fondo.forEach(_poner);
    _plano._suelo.forEach(_poner);
    if (_plano.bruma case final k?) {
      _soltarVertices(c);
      _n = 0;
      _neblina(c, t, Color(k));
    }
    for (final lado in _plano._lados) {
      for (final g in [...lado]..sort((a, b) => b.lejos(cam.o.x).compareTo(a.lejos(cam.o.x)))) {
        g.caras.forEach(_poner);
      }
    }
    double hasta(V3 q) => (q.x - cam.o.x) * (q.x - cam.o.x) + (q.z - cam.o.z) * (q.z - cam.o.z);
    final cosas = [
      for (final s in _plano._sueltos) (hasta(_plano._dobla(V3(s.x, 0, s.z0))), () => _suelto(s, cerca)),
      for (final v in _plano._volumenes) (hasta(V3(v.piso.center.dx, 0, v.piso.center.dy)), () => _volumen(v, cerca)),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    for (final (_, dibuja) in cosas) {
      dibuja();
    }
    _soltarVertices(c);
    _cables(c);
    _alumbrar(c, cerca);
    if (_plano._isla.isNotEmpty) {
      debajo?.call();
      _n = 0;
      _plano._isla.forEach(_poner);
      _soltarVertices(c);
    }
    if (_plano._malla.isNotEmpty) {
      _n = 0;
      for (final k in _plano._malla) {
        if (!_delante(k)) _poner(k);
      }
      _plano._carteles.forEach(_poner);
      _soltarVertices(c);
    }
  }

  void _soltarVertices(Canvas c) {
    _llevados += _n;
    if (_n == 0) return;
    final v = Vertices.raw(VertexMode.triangles, Float32List.sublistView(_xy, 0, _n * 2), textureCoordinates: Float32List.sublistView(_uv, 0, _n * 2), colors: Int32List.sublistView(_col, 0, _n));
    c.drawVertices(v, BlendMode.modulate, _pincel);
    v.dispose();
  }

  /// La cámara está afuera de este lado de la jaula: queda entre ella y la pelea.
  bool _delante(_Cara k) => (V3((k.a.x + k.b.x) / 2, 0, (k.a.z + k.b.z) / 2)).unidad.punto(_cam.o) > lejosMallaJaula - .02;

  /// Los lados de la jaula que quedan delante de la pelea, casi transparentes. Va después de los boxeadores.
  void pintarCerca(Canvas c, Size t, Camara cam) {
    if (_plano._malla.isEmpty) return;
    _cam = cam;
    _n = 0;
    for (final k in _plano._malla) {
      if (_delante(k)) _poner(k, .24);
    }
    _soltarVertices(c);
  }

  /// Dibuja una de las piezas sueltas del plano, después de [pintar]. [alfa]: transparente cuando queda delante.
  void pieza(Canvas c, Camara cam, int i, [double alfa = 1]) {
    _cam = cam;
    _n = 0;
    double lejos(_Cara k) => (V3.mezcla(k.a, k.c, .5) - cam.o).largo;
    for (final k in [..._plano._piezas[i]]..sort((a, b) => lejos(b).compareTo(lejos(a)))) {
      _poner(k, alfa);
    }
    _soltarVertices(c);
  }

  /// Lo que queda lejos se aclara hacia el horizonte.
  void _neblina(Canvas c, Size t, Color k) {
    final f = _cam.marco.ez, l = sqrt(f.x * f.x + f.z * f.z);
    if (l < .05) return;
    final h = _cam.ver(_cam.o + V3(f.x / l, 0, f.z / l) * 1000);
    if (h == null) return;
    // Hasta unos doce grados por debajo.
    final y = h.$2, alto = _cam.foco * .24 / l, z = Rect.fromLTRB(-t.width * .2, y - alto * .16, t.width * 1.2, y + alto);
    c.drawRect(z, Paint()..shader = Gradient.linear(z.topLeft, z.bottomLeft, [k.withValues(alpha: 0), k.withValues(alpha: .92), k.withValues(alpha: .38), k.withValues(alpha: 0)], const [0, .14, .42, 1]));
  }

  void _alumbrar(Canvas c, double cerca) {
    if (_plano._luces.isEmpty && _plano._fuegos.isEmpty) return;
    final p = Paint()..blendMode = BlendMode.plus, z = _cam.marco.ez;
    void brillo(V3 o, double r, Color k, double fuerza, {double alto = 1}) {
      final q = _cam.ver(o), f = fuerza * (((o - _cam.o).punto(z) - cerca) / .5).clamp(0.0, 1.0);
      if (q == null || f <= .01) return;
      final l = _cam.foco * r / q.$3;
      c
        ..save()
        ..translate(q.$1, q.$2)
        ..scale(l, l * alto)
        ..drawCircle(Offset.zero, 1, p..shader = Gradient.radial(Offset.zero, 1, [Color.lerp(k, const Color(0xffffffff), .6)!.withValues(alpha: f), k.withValues(alpha: f * .42), k.withValues(alpha: 0)], const [0, .22, 1]))
        ..restore();
    }

    for (final l in _plano._luces) {
      brillo(l.o, l.r, Color(l.color), l.fuerza);
    }
    for (final (i, o) in _plano._fuegos.indexed) {
      // Lenguas que suben y se apagan, cada una a su ritmo; y alrededor, el resplandor que tiembla.
      brillo(o + const V3(0, .2, 0), 1.25 + .12 * sin(t * 11 + i) + .08 * sin(t * 17.3 + i * 2), const Color(0xffff7a20), .42);
      for (var k = 0; k < 7; k++) {
        final u = (t * (1.1 + .13 * k) + k * .37 + i * .21) % 1, x = .16 * sin(k * 2.4 + i) * (1 - u) + .05 * sin(t * 6 + k);
        brillo(o + V3(x, .62 * u, .16 * cos(k * 2.4 + i) * (1 - u)), .24 * (1 - .65 * u), Color.lerp(const Color(0xffffb030), const Color(0xffff3a08), u)!, .85 * (1 - u) * min(1, u * 6), alto: 1.5);
      }
    }
  }

  void _suelto(_Suelto s, double cerca) {
    final (sx, sy, sz) = _seMueve(s, t);
    final z = _zona(s.z), o = _plano._dobla(V3(sx, sy, sz)), mira = s.mira + _plano._angulo(s.x), d = o - _cam.o, alfa = ((d.punto(_cam.marco.ez) - cerca) / .5).clamp(0.0, 1.0);
    if (alfa <= 0) return;
    final a0 = atan2(-d.x, -d.z), dif = atan2(sin(a0 - mira), cos(a0 - mira)), a = mira + dif.clamp(-s.gira, s.gira);
    // Vista de frente, su izquierda.
    final l = V3(cos(a), 0, -sin(a)) * (z.ancho / 2);
    _poner(_Cara(s.z, o + l, o - l, o + l + V3(0, z.alto, 0)), alfa);
  }

  /// Se desvanece cuando todo él queda más acá de los boxeadores.
  void _volumen(_Volumen v, double cerca) {
    final p = v.piso, f = _cam.marco.ez, lejos = [for (final q in [p.topLeft, p.topRight, p.bottomLeft, p.bottomRight]) (V3(q.dx, _cam.o.y, q.dy) - _cam.o).punto(f)].reduce(max);
    final alfa = ((lejos - cerca) / .5).clamp(0.0, 1.0);
    if (alfa <= 0) return;
    for (final k in v.caras) {
      _poner(k, alfa);
    }
  }

  void _cables(Canvas c) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final (a0, b0, cae) in _plano._tendidos) {
      final a = _plano._dobla(a0), b = _plano._dobla(b0);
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
