/// El cuerpo de un boxeador: la malla (torso, brazos, guantes, piernas, short, botas y cabeza) y
/// el esqueleto que la mueve según una [Postura].
library;

import 'dart:math';
import 'dart:ui';

import 'accesorios.dart';
import 'atuendo.dart';
import 'motor3d.dart';
import 'peleadores.dart';
import 'rostro.dart';

/// Medidas del atlas: dos boxeadores, uno encima del otro; cada uno con sus 6 caras (3 x 2), su
/// torso y su brazo.
const ladoTorso = 512.0;
///
/// En la pelea de tres, el tercero (n = 2) va debajo, en una franja como la del primero pero sin el
/// lugar del segundo: el atlas mide [altoAtlasTres].
const anchoAtlas = anchoCara * 3 + ladoTorso, altoAtlas = altoCara * 4 + 16 + altoShort + _altoExtra;
const altoAtlasTres = altoAtlas + altoCara * 2 + altoShort + _altoExtra;

/// Cuánto baja todo lo del tercero respecto a lo del primero: sus caras, y lo demás.
Offset _banda(int n, {bool cara = false}) => n < 2 ? Offset.zero : Offset(0, cara ? altoAtlas - 16 : altoAtlas - 16 - altoCara * 2);
Offset origenCara(int n, Gesto g) => Offset((g.index % 3) * anchoCara, 16 + n % 2 * altoCara * 2 + (g.index ~/ 3) * altoCara) + _banda(n, cara: true);
Offset origenTorso(int n) => Offset(anchoCara * 3, 16 + n % 2 * altoCara * 2) + _banda(n, cara: true);
Offset origenBrazo(int n) => origenTorso(n) + const Offset(0, ladoTorso);

Offset origenShort(int n) => Offset(n % 2 * anchoShort, 16 + altoCara * 4) + _banda(n);

/// Lo demás que se pinta al vestirlo: los guantes (al lado de los shorts) y, en la última franja,
/// la piel del brazo izquierdo (aparte de la del derecho, para que cada uno lleve su tatuaje o su
/// venda), las dos piernas y el pedazo de espalda del tatuaje.
const _altoExtra = 512.0, anchoEspalda = 192.0, altoEspalda = 256.0;
Offset origenGuante(int n) => Offset(anchoShort * 2, 16 + altoCara * 4 + n % 2 * ladoGuante) + _banda(n);

/// El dibujo del cabezal, en lo que sobra al lado de los guantes.
Offset origenCabezal(int n) => Offset(anchoShort * 2 + ladoGuante, 16 + altoCara * 4 + n % 2 * altoCabezal) + _banda(n);
Offset _origenExtra(int n) => Offset(n % 2 * anchoAtlas / 2, 16 + altoCara * 4 + altoShort) + _banda(n);
Offset origenBrazoI(int n) => _origenExtra(n);
Offset origenPierna(int n, int l) => _origenExtra(n) + Offset(ladoTorso + l * anchoPierna, 0);
Offset origenEspalda(int n) => _origenExtra(n) + const Offset(ladoTorso + anchoPierna * 2, 0);
Offset origenSangre(int n) => origenEspalda(n) + const Offset(0, altoEspalda);

/// Las filas del torso (altura desde la cadera). La última es donde nace el cuello.
const _yTorso = [
  -.100, -.060, -.020, .025, .062, .064, .092, .122, .116, .145, .167, .190, .214, .238, .262, .284, .304, .322, .340, .365, .395, .425, .452, .480, .510, //
];

/// El cuello: un solo tubo que sale de la última fila del torso y entra bajo la quijada. (dónde va
/// cada anillo, 0..1; ancho, adelante, atrás.) El último anillo es el borde mismo de la cabeza.
const _cuello = [
  (.16, .0990, .0640, .0860), (.32, .0770, .0560, .0760), (.48, .0655, .0530, .0690), (.64, .0595, .0520, .0645), (.80, .0555, .0515, .0615), (.92, .0525, .0530, .0605), //
];

/// Los marcos del esqueleto, en orden.
const filasTorso = 25, anillosCuello = 6, filasBrazo = 24, filasPierna = 13;
const mCuello = filasTorso;
const mBrazoI = mCuello + anillosCuello, mBrazoD = mBrazoI + filasBrazo, mPiernaI = mBrazoD + filasBrazo, mPiernaD = mPiernaI + filasPierna;
const mCabeza = mPiernaD + filasPierna, mGuanteI = mCabeza + 1, mGuanteD = mGuanteI + 1, mPieI = mGuanteD + 1, mPieD = mPieI + 1;

/// El pulgar se mueve con el guante; va aparte para que su borde salga limpio.
const mPulgarI = mPieD + 1, mPulgarD = mPulgarI + 1;

/// Las orejas van con la cabeza, aparte por lo mismo.
const mOreja = mPulgarD + 1;

/// El pedazo de espalda del tatuaje: va encima de la piel, fila por fila con el torso.
const filasEspalda = 14, _filaEspalda = 10, _colsEspalda = 6, mEspalda = mOreja + 1;

/// Las heridas de la cara: cuelgan de la cabeza, encima de la piel.
const mSangre = mEspalda + filasEspalda, mTrenza = mSangre + 1, nudosTrenza = 10;

/// El cabezal va con la cabeza (la banda, por encima de lo demás); su mentonera o su correa, con la
/// quijada.
const mCabezal = mTrenza + nudosTrenza, mMentonera = mCabezal + 1, mBanda = mMentonera + 1;

/// La cortada del estómago: va encima de la piel, fila por fila con el torso, como el tatuaje.
const filasVientre = 7, _filaVientre = 9, mVientre = mBanda + 1;

/// Los glúteos van con la cadera, por encima del borde del torso y de donde nacen las piernas.
const mGluteo = mVientre + filasVientre, totalMarcos = mGluteo + 1;

/// Filas del torso que se usan por su nombre.
const mPelvis = 2, mBarriga = 11, mPecho = 14, _mHombros = 22;

/// Cuánto se adelanta cada parte al ordenar lo que se tapa (m): donde dos partes se cruzan, gana
/// siempre la misma y el borde sale limpio.
final adelantos = [
  for (var i = 0; i < totalMarcos; i++)
    if (i == mGluteo) .062 else if (i >= mVientre) .014 else if (i == mBanda) .057 else if (i >= mCabezal) .045 else if (i >= mTrenza) .030 else if (i == mSangre) .027 else if (i >= mEspalda) .012 else if (i >= mPiernaI && i < mPiernaI + 4 || i >= mPiernaD && i < mPiernaD + 4) .05 else if (i == mPulgarI || i == mPulgarD) .075 else if (i == mGuanteI || i == mGuanteD) .057 else if (i >= mBrazoI && i < mPiernaI) (i - mBrazoI) % filasBrazo > 15 ? .048 : .034 else if (i == mOreja) .032 else if (i == mCabeza) .02 else 0.0,
];

/// A qué parte pertenece cada marco (una parte no se hace sombra a sí misma). La punta del cuello
/// va con la cabeza: así su sombra entra poco a poco y no deja una raya en la unión.
final grupos = [
  for (var i = 0; i < totalMarcos; i++)
    if (i >= mVientre) 0 else if (i >= mTrenza || i == mSangre) 3 else if (i >= mEspalda) 0 else if (i >= mCuello + 5 && i < mBrazoI) 3 else if (i < mBrazoI) 0 else if (i < mBrazoD || i == mGuanteI || i == mPulgarI) 1 else if (i < mPiernaI || i == mGuanteD || i == mPulgarD) 2 else if (i == mCabeza || i == mOreja) 3 else 4,
];

/// Lo que tapa la luz en este cuerpo: la cabeza, los guantes y los brazos.
List<Bulto> bultosDe(CuerpoBoxeador b, List<Marco> m, int quien, {bool soloBrazos = false}) => [
  if (!soloBrazos) Bulto(m[mCabeza].punto(const V3(0, -.01, 0)), .082, quien, 3),
  for (final (base, guante, g) in const [(mBrazoI, mGuanteI, 1), (mBrazoD, mGuanteD, 2)]) ...[
    Bulto(m[guante].o, .058, quien, g),
    Bulto(m[base + 19].o, .038 * b.s, quien, g),
    Bulto(m[base + 15].o, .044 * b.s, quien, g),
    Bulto(m[base + 9].o, .052 * b.s, quien, g),
  ],
];

/// De la altura .610 de la columna al centro de la cabeza.
const _altoCuello = .094, _cuelloAdelante = .016;

/// Brazo: (avance: 0 hombro, 1 codo, 2 muñeca; radios). Los músculos van aparte, en [_musculos].
const _brazo = [
  (-.18, .014, .016), (-.150, .034, .036), (-.10, .0470, .0480), (-.04, .0545, .0555), (.04, .0580, .0590), (.12, .0585, .0590), (.20, .0565, .0575), (.28, .0535, .0555), //
  (.36, .0500, .0535), (.44, .0475, .0520), (.52, .0462, .0510), (.61, .0452, .0498), (.71, .0442, .0482), (.81, .0430, .0460), (.91, .0420, .0440), (1.0, .0425, .0425), //
  (1.10, .0440, .0430), (1.20, .0445, .0428), (1.31, .0432, .0410), (1.43, .0405, .0382), (1.56, .0372, .0345), (1.70, .0338, .0308), (1.84, .0315, .0282), (2.02, .0305, .0275),
];

/// Cuánto sobresale cada músculo del brazo en el avance [t]. [f]: hacia afuera del cuerpo; [q]:
/// hacia el tríceps (-1: hacia el bíceps).
double _musculos(double t, double f, double q) {
  var d = .0105 * campana(t - .13, .15) * suave(-.5, .75, f); // Deltoides.
  d -= .0032 * campana(t - .40 + .10 * q.abs(), .055) * suave(-.1, .7, f); // Su borde, en V.
  d += .0125 * campana(t - .60, .15) * suave(.10, .95, -q + .10 * f); // Bíceps.
  d += .0105 * campana(t - .46, .15) * suave(.10, .95, q * .85 + f * .40); // Tríceps, por fuera.
  d += .0060 * campana(t - .56, .16) * suave(.25, .95, q * .75 - f * .60); // Y por dentro.
  d -= .0065 * campana(t - .64, .17) * campana(q - .02, .20); // El surco entre los dos.
  d += .0055 * campana(t - 1.0, .045) * suave(.55, 1, q); // La punta del codo.
  d -= .0040 * campana(t - .97, .05) * suave(.4, 1, -q); // El pliegue de adentro.
  d += .0100 * campana(t - 1.20, .12) * suave(.05, .95, f * .75 - q * .60); // Antebrazo, por fuera.
  d += .0070 * campana(t - 1.27, .14) * suave(.10, .95, -f * .85 - q * .10); // Y los flexores.
  d -= .0035 * campana(t - 1.32, .17) * campana(f * .5 + q * .85 - .25, .14);
  return d;
}

/// Pierna: (avance: 0 cadera, 1 rodilla, 2 tobillo; radios). Hasta el dobladillo es el short.
const _pierna = [
  (-.10, .086, .100), (.10, .094, .108), (.34, .099, .110), (.58, .104, .112), (.585, .074, .080), (.80, .061, .066), (1.0, .0560, .0600), //
  (1.15, .0510, .0570), (1.36, .0540, .0610), (1.54, .0500, .0540), (1.545, .0530, .0570), (1.80, .0420, .0460), (2.02, .0430, .0500),
];

/// Las de mujer: más finas, y el short ajustado hasta medio muslo.
const _piernaElla = [
  (-.10, .070, .085), (.10, .0915, .106), (.34, .0875, .098), (.52, .0785, .087), (.505, .0735, .081), (.80, .0600, .0650), (1.0, .0530, .0565), //
  (1.15, .0480, .0535), (1.36, .0520, .0590), (1.54, .0465, .0505), (1.545, .0490, .0530), (1.80, .0390, .0430), (2.02, .0400, .0465),
];

/// Los vértices de una malla que cambian con la ropa: las muñecas (venda o piel), los zapatos (cada
/// uno con si es suela, 0; puntera, 2; o lo demás, 1) y el pedazo de espalda.
class _Partes {
  final vendaI = <int>[], vendaD = <int>[], espalda = <int>[], brazoI = <int>[];

  /// La piel del torso con el cuello, y la de los dos brazos: con camisa o chaqueta, la malla va
  /// en blanco y el color de la piel pasa al dibujo (ver Pieles.vestir).
  final torso = <int>[], brazos = <int>[];

  /// La pierna del short, con dónde va cada vértice (y su normal) cuando lleva mono: pegada a la
  /// pierna y sin ondas en el ruedo.
  final pierna = <(int, V3, V3)>[];

  /// La herida de la frente, la del ojo y la del estómago.
  final sangre = [<int>[], <int>[], <int>[]];
  final zapato = <(int, int)>[];
}

class CuerpoBoxeador {
  /// [ficha]: para la pantalla de escoger, que lo mira de cerca y de medio lado.
  CuerpoBoxeador(this.p, this.n, this.atuendo, {bool ficha = false}) : forma = FormaCabeza(p.rostro, ficha: ficha) {
    final m = _armar(todo: true), suyas = _anota;
    viva = m.viva(totalMuecas, mCabeza, anchoCara);
    _anota = _Partes();
    brazos = _armar(todo: false).lista();
    _mallas = [(viva.base, suyas), (viva.malla, suyas), (brazos, _anota)];
    _posEspalda = [for (final i in suyas.espalda) ...viva.base.pos.sublist(i * 3, i * 3 + 3)];
    _posShort = [for (final (i, _, _) in suyas.pierna) ...[...viva.base.pos.sublist(i * 3, i * 3 + 3), ...viva.base.nor.sublist(i * 3, i * 3 + 3)]];
    _posSangre = [for (final l in suyas.sangre) [for (final i in l) ...viva.base.pos.sublist(i * 3, i * 3 + 3)]];
    _posGuante = [for (final (m, _) in _mallas) _guarda(m, (k) => k == mGuanteI || k == mGuanteD || k == mPulgarI || k == mPulgarD)];
    _posCabeza = _guarda(viva.base, (k) => k == mCabeza || k == mOreja);
    vestir(atuendo);
    sangrar(0);
  }
  final Peleador p;

  /// Las filas de sus piernas. Con el short corto, la tela sube y la piel empieza más arriba, con el
  /// muslo más grueso.
  late final List<(double, double, double)> pierna = p.mujer
      ? _piernaElla
      : p.largoShort == 1
      ? _pierna
      : [
          for (final (f, (t, x, y)) in _pierna.indexed)
            if (f < 4)
              (-.10 + (t + .10) * p.largoShort, x, y)
            else if (f == 4)
              (-.095 + .68 * p.largoShort, x + .030 * (1 - p.largoShort), y + .036 * (1 - p.largoShort))
            else
              (t, x, y),
        ];

  /// Su puesto en el atlas (0 o 1).
  final int n;
  /// Qué lleva puesto ([vestir] lo cambia).
  Atuendo atuendo;
  final FormaCabeza forma;

  /// Todo el cuerpo (cambia de gesto, se marca con los golpes y el hombro se estira con el brazo), y
  /// solo los brazos con los guantes (la vista en primera persona).
  late final MallaViva viva;
  late final Malla brazos;

  /// Una sola pierna (0: la izquierda), para verse patear en primera persona.
  late final piernas = [
    for (final (base, pie) in const [(mPiernaI, mPieI), (mPiernaD, mPieD)]) viva.malla.solo((k) => k == pie || k >= base && k < base + filasPierna),
  ];

  /// Los vértices que cambian con la ropa, en cada malla.
  var _anota = _Partes();
  late final List<(Malla, _Partes)> _mallas;
  late final List<double> _posEspalda;

  /// Dónde va cada vértice de la pierna del short (y su normal) con el short puesto.
  late final List<double> _posShort;

  /// Lo que lleva encima que no es boxeo clásico (null: nada), y lo mismo en primera persona.
  Malla? accesorios, accesoriosBrazos;
  bool _sinGuantes = false, _tapado = false;

  /// Dónde va cada vértice de los guantes de boxeo (por malla) y de la cabeza, para devolverlos.
  late final List<Map<int, V3>> _posGuante;
  late final Map<int, V3> _posCabeza;
  static Map<int, V3> _guarda(Malla m, bool Function(int marco) cuales) => {
    for (var i = 0; i < m.vertices; i++)
      if (cuales(m.marco[i])) i: V3(m.pos[i * 3], m.pos[i * 3 + 1], m.pos[i * 3 + 2]),
  };
  static void _pone(Malla m, int i, V3 p) {
    m.pos[i * 3] = p.x;
    m.pos[i * 3 + 1] = p.y;
    m.pos[i * 3 + 2] = p.z;
  }

  /// Cambia los guantes de boxeo por los de otro tipo y pone o quita el cabezal.
  void _ponerAccesorios(Atuendo a) {
    final sin = a.tipo != TipoGuante.boxeo, tapa = a.cabezal > 0;
    if (sin != _sinGuantes) {
      _sinGuantes = sin;
      for (final (k, (m, _)) in _mallas.indexed) {
        _posGuante[k].forEach((i, p) => _pone(m, i, sin ? V3.cero : p));
      }
    }
    if (tapa != _tapado) {
      _tapado = tapa;
      // El pelo y las orejas quedan apretados debajo.
      _posCabeza.forEach((i, p) {
        final q = tapa ? forma.bajoCabezal(p * (1 / escalaCabeza)) * escalaCabeza : p;
        _pone(viva.base, i, q);
        _pone(viva.malla, i, q);
      });
    }
    accesorios = armarAccesorios(this);
    if (_pielSola) _moverAccesorios(1);
    accesoriosBrazos = sin ? armarAccesorios(this, todo: false) : null;
  }
  late final List<List<double>> _posSangre;
  int _heridas = -1;

  /// Muestra las heridas: [cuales] como en Boxeador.heridas (1: la frente; 2: el ojo; 4: el estómago).
  void sangrar(int cuales) {
    if (cuales == _heridas) return;
    _heridas = cuales;
    final pos = viva.malla.pos, q = _mallas[1].$2;
    for (final (k, l) in q.sangre.indexed) {
      for (final (j, i) in l.indexed) {
        for (var e = 0; e < 3; e++) {
          pos[i * 3 + e] = cuales >> k & 1 == 1 ? _posSangre[k][j * 3 + e] : 0;
        }
      }
    }
  }

  bool _pielSola = false;

  /// Con la piel suelta (la cara de cerca, en las fichas) no está la copia del brazo izquierdo: lee
  /// la del derecho.
  void pielSola(bool si) {
    if (si == _pielSola) return;
    _pielSola = si;
    _moverAccesorios(si ? 1 : -1);
    final d = (origenBrazo(n) - origenBrazoI(n)) * (si ? 1 : -1), uv = viva.malla.uv;
    for (final i in _mallas[1].$2.brazoI) {
      uv[i * 2] += d.dx;
      uv[i * 2 + 1] += d.dy;
    }
  }

  /// En la piel suelta, los dibujos de los guantes y del cabezal van debajo de todo.
  static const altoSuelta = 16 + altoCara * 2;
  void _moverAccesorios(int sg) {
    final m = accesorios, dy = (altoSuelta + n * altoCara * 2 - origenGuante(n).dy) * sg;
    if (m == null) return;
    for (var i = 0; i < m.vertices; i++) {
      if (m.uv[i * 2] > 16) m.uv[i * 2 + 1] += dy;
    }
  }

  /// El color de su piel sobre el dibujo del torso y los brazos, que es un poco gris: así queda del
  /// tono de la cara.
  late final Tono pielTono = () {
    final t = tono(p.piel);
    return (t.$1 * pielCuerpo.$1, t.$2 * pielCuerpo.$2, t.$3 * pielCuerpo.$3);
  }();
  /// El color de la malla donde va la piel del torso y los brazos: con camiseta, todo viene ya con su
  /// color en el dibujo.
  Tono get _tinte => p.mujer ? const (1, 1, 1) : pielTono;

  /// Lo mismo según lo que lleve puesto: bajo la camisa (o la chaqueta, en los brazos), blanco.
  Tono get _tinteTorso => atuendo.tapaTorso ? const (1, 1, 1) : _tinte;
  Tono get _tinteBrazo => atuendo.tapaBrazos ? const (1, 1, 1) : _tinte;
  Color get colorPiel => Color.from(alpha: 1, red: pielTono.$1, green: pielTono.$2, blue: pielTono.$3);

  /// Lo que cambia en la malla al vestirlo: el color de los zapatos, las muñecas vendadas y si se
  /// ve el tatuaje de la espalda. Los dibujos van en el atlas (ver Pieles.vestir).
  void vestir(Atuendo a) {
    a = atuendo = p.mujer ? deMujer(a) : a;
    final bota = tono(a.colorBota), k = contraste(Color(a.colorBota)), puntera = a.zapato == 1 || a.zapato == 3 ? (k.r * .9 + bota.$1 * .1, k.g * .9 + bota.$2 * .1, k.b * .9 + bota.$3 * .1) : bota;
    final espalda = tatuajeEspalda;
    _ponerAccesorios(a);
    for (final (m, q) in _mallas) {
      void pinta(int i, Tono t) {
        m.col[i * 3] = t.$1;
        m.col[i * 3 + 1] = t.$2;
        m.col[i * 3 + 2] = t.$3;
      }

      for (final i in q.torso) {
        pinta(i, _tinteTorso);
      }
      for (final i in q.brazos) {
        pinta(i, _tinteBrazo);
      }
      for (final (l, venda) in [(q.vendaI, a.venda(vendaBrazoI)), (q.vendaD, a.venda(vendaBrazoD))]) {
        for (final i in l) {
          pinta(i, venda ? const (1, 1, 1) : _tinteBrazo);
        }
      }
      for (final (i, tipo) in q.zapato) {
        pinta(i, tipo == 0 ? const (.90, .88, .84) : (tipo == 2 ? puntera : bota));
      }
      for (final (j, (i, v, nv)) in q.pierna.indexed) {
        for (final (e, (x, nx)) in [(v.x, nv.x), (v.y, nv.y), (v.z, nv.z)].indexed) {
          m.pos[i * 3 + e] = a.tapaPiernas ? x : _posShort[j * 6 + e];
          m.nor[i * 3 + e] = a.tapaPiernas ? nx : _posShort[j * 6 + 3 + e];
        }
      }
      for (final (j, i) in q.espalda.indexed) {
        for (var e = 0; e < 3; e++) {
          m.pos[i * 3 + e] = espalda ? _posEspalda[j * 3 + e] : 0;
        }
      }
    }
  }

  double get s => p.escala;

  /// La cabeza casi no cambia con la estatura.
  double get escalaCabeza => (.62 + .38 * s + .03) * p.rostro.cabeza;

  static const _wEl = [(-.10, .150), (-.02, .166), (.06, .157), (.14, .143), (.22, .149), (.30, .163), (.38, .177), (.44, .187), (.485, .168), (.52, .116), (.555, .070), (.61, .046)];
  static const _fEl = [(-.10, .092), (-.02, .104), (.06, .102), (.14, .098), (.22, .104), (.30, .113), (.38, .120), (.44, .112), (.485, .092), (.52, .070), (.555, .052), (.61, .040)];
  static const _bEl = [(-.10, .112), (-.02, .120), (.06, .102), (.14, .088), (.22, .090), (.30, .100), (.38, .110), (.44, .110), (.485, .106), (.52, .092), (.555, .072), (.61, .050)];

  static const _wElla = [(-.10, .105), (-.05, .165), (-.02, .187), (.06, .162), (.14, .132), (.22, .139), (.30, .158), (.38, .174), (.44, .183), (.485, .180), (.52, .146), (.555, .070), (.61, .046)];
  static const _fElla = [(-.10, .060), (-.05, .096), (-.02, .108), (.06, .106), (.14, .096), (.22, .100), (.30, .112), (.38, .118), (.44, .110), (.485, .092), (.52, .070), (.555, .052), (.61, .040)];
  static const _bElla = [(-.10, .070), (-.05, .122), (-.02, .136), (.06, .112), (.14, .090), (.22, .092), (.30, .102), (.38, .110), (.44, .108), (.485, .104), (.52, .092), (.555, .072), (.61, .050)];
  late final _w = p.mujer ? _wElla : _wEl, _f = p.mujer ? _fElla : _fEl, _b = p.mujer ? _bElla : _bEl;

  V3 _torso(double a, double y) {
    // Bajo la camiseta los músculos apenas se adivinan.
    final sa = sin(a), ca = cos(a), m = p.musculo * (p.mujer ? .35 : 1), g = p.cuerpo;
    final cu = y > .5 ? g + (p.cuello - g) * suave(.5, .56, y) : g;
    var w = curva(_w, y) * cu;
    // La contextura: barriga, costados y pecho más llenos.
    final gordo = p.lleno * (.030 * campana(y - .150, .075) + .010 * campana(y - .34, .05)) + p.barriga * campana(y - .135, .085), costado = p.lleno * (.017 * campana(y - .135, .070) + .006 * campana(y - .30, .08));
    w += costado;
    final x = w * sa.sign * pow(sa.abs(), .88);
    var z = ca >= 0 ? (curva(_f, y) * cu + gordo * (.75 + .25 * ca)) * pow(ca, .80) : -(curva(_b, y) * cu + costado * .5) * pow(-ca, .82);
    final ax = x.abs() / g;
    if (ca > 0) {
      final k = suave(0, .35, ca);
      if (p.mujer) {
        z += k * .024 * campana(ax - .064, .050) * campana(y - .374, .042);
      } else {
        z += k * (.011 + .010 * m) * campana(ax - .072, .042) * suave(.318, .345, y) * (1 - suave(.415, .475, y)); // Pectorales.
      }
      z -= k * .006 * m * campana(ax, .010) * (1 - .5 * p.lleno) * suave(.12, .20, y) * (1 - suave(.42, .46, y)); // Línea del centro.
      for (final ya in const [.165, .215, .262]) {
        z += k * .0085 * m * (1 - .62 * p.lleno) * campana(ax - .030, .0165) * campana(y - ya, .0145); // Abdominales.
      }
      for (final ya in const [.245, .275, .305]) {
        z += k * .0050 * m * (1 - .7 * p.lleno) * campana(ax - .122, .014) * campana(y - ya + (ax - .122) * .5, .0085); // Serratos.
      }
      z -= k * .0045 * m * (1 - .6 * p.lleno) * campana(ax - .068, .011) * suave(.13, .17, y) * (1 - suave(.28, .31, y)); // El borde del abdomen.
      z += k * .004 * campana(y - .478, .010) * campana(ax - .075, .045); // Clavículas.
      z -= k * .006 * campana(ax, .016) * campana(y - .492, .014);
    } else {
      final k = suave(0, .35, -ca);
      z += k * .008 * campana(ax, .012) * suave(.08, .16, y) * (1 - suave(.44, .50, y)); // Columna.
      z -= k * (.006 + .006 * m) * campana(ax - .085, .035) * campana(y - .395, .045); // Omóplatos.
      z -= k * .005 * m * campana(ax - .045, .020) * campana(y - .16, .08); // Lumbares.
    }
    if (ca < 0 && p.gluteos > 0) {
      // Los glúteos: dos, llenos y más abajo que la faja, con su hendidura en el medio.
      z -= p.gluteos * suave(0, .55, -ca) * curva(const [(-.10, .70), (-.06, .60), (-.02, .35), (.025, .20), (.075, .0)], y) * (.72 + .28 * campana(ax - .080, .050));
    }
    if (ca < 0) z -= p.joroba * .075 * campana(y - .425, .060) * suave(0, .6, -ca); // La espalda encorvada.
    return V3(x * 1.0, 0, z);
  }

  ConstructorMalla _armar({required bool todo}) {
    final m = ConstructorMalla(), piel = _tinte;

    if (todo) {
      // Torso: cada fila cuelga de su propio marco, así se dobla y gira sin quebrarse.
      const cols = 44;
      final origen = origenTorso(n), corto = origenShort(n);
      final desde = m.vertice(V3.cero, V3.arriba, marco: 0) + 1;
      for (var f = 0; f < filasTorso; f++) {
        final y = _yTorso[f], tela = f <= 4, faja = f >= 5 && f <= 7;
        for (var k = 0; k <= cols; k++) {
          final a = (k / cols * 2 - 1) * pi;
          final e = p.mujer ? (tela ? 1.012 : (faja ? 1.022 : 1.0)) : (tela ? 1.05 : (faja ? 1.065 : 1.0));
          final q = _torso(a, y);
          final du = _torso(a + .05, y) - _torso(a - .05, y);
          final y0 = y - .008, y1 = y + .008;
          final dv = _torso(a, y1) - _torso(a, y0) + const V3(0, .016, 0);
          var nn = dv.cruz(du).unidad;
          if (nn.x * sin(a) + nn.z * cos(a) < 0) nn = nn * -1;
          final i = m.vertice(
            V3(q.x * e, 0, q.z * e) * s,
            nn,
            marco: f,
            // El short se lee de frente: al revés que el ángulo.
            uv: tela || faja
                ? corto + Offset((.5 - a / (2 * pi)) * (anchoShort - 8) + 4, tela ? zonaCadera.top + 3 + (.062 - y) / .162 * (zonaCadera.height - 6) : zonaFaja.top + 2 + (.122 - y) / .058 * (zonaFaja.height - 4))
                : origen + Offset(_uTorso(a), vTorso(y) * ladoTorso),
            color: tela || faja ? (1, 1, 1) : piel,
            brillo: tela || faja || p.mujer ? .10 : .34,
          );
          if (!tela && !faja) {
            _anota.torso.add(i);
            _moretones(m, i, a, y, nn);
          }
        }
      }
      for (var f = 0; f <= anillosCuello; f++) {
        // El cuello sigue la misma vuelta de vértices: no hay costura con el torso ni con la cabeza.
        final fin = f == anillosCuello;
        final t = fin ? 1.0 : _cuello[f].$1;
        for (var k = 0; k <= cols; k++) {
          final a = (k / cols * 2 - 1) * pi;
          final V3 q;
          if (fin) {
            q = forma.base(a) * escalaCabeza;
          } else {
            q = _anillo(f, a);
          }
          final n0 = fin ? forma.normalUnion(a) : V3(sin(a), f == 0 ? .55 : (f == 1 ? .30 : .05), cos(a));
          final i = m.vertice(q, n0.unidad, marco: fin ? mCabeza : mCuello + f, uv: origen + Offset(_uTorso(a), vTorso(.51 + .10 * t) * ladoTorso), color: piel, brillo: .28 - .16 * t);
          _anota.torso.add(i);
          // El borde acompaña a la quijada: si no, se abre una raya en la unión.
          if (fin) forma.acompana(m, i, a, FormaCabeza.corte * p.rostro.alto, escalaCabeza);
        }
      }
      // Un anillo más, metido en la cabeza: tapa la unión.
      for (var k = 0; k <= cols; k++) {
        final a = (k / cols * 2 - 1) * pi, q = forma.base(a) * escalaCabeza;
        _anota.torso.add(m.vertice(V3(q.x * .72, q.y + .012, q.z * .72), V3(sin(a), 0, cos(a)), marco: mCabeza, uv: origen + Offset(_uTorso(a), vTorso(.61) * ladoTorso), color: piel));
      }
      // El short y la piel van aparte: la piel sale de adentro de la faja.
      m
        ..rejilla(desde, 5, cols + 1)
        ..rejilla(desde + 5 * (cols + 1), 3, cols + 1)
        ..rejilla(desde + 8 * (cols + 1), filasTorso - 8 + anillosCuello + 2, cols + 1);

      // El pedazo de espalda que lleva el tatuaje: la misma piel, un pelo más afuera.
      final oe = origenEspalda(n), ini = m.cuantos;
      const paso = 2 * pi / cols;
      for (var j = 0; j < filasEspalda; j++) {
        final y = _yTorso[_filaEspalda + j];
        for (var i = -_colsEspalda; i <= _colsEspalda; i++) {
          final a = i > 0 ? pi - i * paso : -pi - i * paso, q = _torso(a, y);
          var nn = (_torso(a, y + .008) - _torso(a, y - .008) + const V3(0, .016, 0)).cruz(_torso(a + .05, y) - _torso(a - .05, y)).unidad;
          if (nn.x * sin(a) + nn.z * cos(a) < 0) nn = nn * -1;
          _anota.espalda.add(m.vertice(V3(q.x, 0, q.z) * s + nn * .0015, nn, marco: mEspalda + j, uv: oe + Offset(3 + (i + _colsEspalda) / (2 * _colsEspalda) * (anchoEspalda - 6), 3 + (_yEspalda.$2 - y) / (_yEspalda.$2 - _yEspalda.$1) * (altoEspalda - 6)), color: piel, brillo: .34));
        }
      }
      m.rejilla(ini, filasEspalda, 2 * _colsEspalda + 1, alReves: true);

      // Los glúteos: dos, redondos, de la faja al muslo, con el mismo dibujo del short.
      if (p.gluteos > 0) {
        for (final lado in const [-1.0, 1.0]) {
          final cg = V3(lado * .072 * p.cuerpo, -.070, -.040), rg = V3(.100 * p.cuerpo, .128, .110 + p.gluteos);
          const fg = 15, vg = 17;
          final ini = m.cuantos;
          for (var i = 0; i < fg; i++) {
            final u = i / (fg - 1) * pi;
            for (var k = 0; k < vg; k++) {
              final v = pi + k / (vg - 1) * pi, d = V3(sin(u) * cos(v), cos(u), sin(u) * sin(v));
              // Solo la mitad de atrás, y cada uno de su lado: se juntan en una línea limpia.
              final q = V3(lado * max(0, (cg.x + d.x * rg.x) * lado), cg.y + d.y * rg.y, cg.z + d.z * rg.z);
              // Del lado de atrás el ángulo no salta: la costura del dibujo cae en la hendidura.
              final a = atan2(lado * max(.0005, q.x * lado), min(-.0005, q.z)), y = q.y.clamp(-.098, .060);
              m.vertice(
                V3(q.x, q.y - _yTorso[mPelvis], q.z) * s,
                // La luz, casi como en el torso: un bulto suave y no una bola.
                V3(d.x / rg.x * .62, d.y / rg.y * .55, d.z / rg.z).unidad,
                marco: mGluteo,
                uv: corto + Offset((.5 - a / (2 * pi)) * (anchoShort - 8) + 4, zonaCadera.top + 3 + (.062 - y) / .162 * (zonaCadera.height - 6)),
                brillo: .10,
              );
            }
          }
          m.rejilla(ini, fg, vg);
        }
      }

      // Piernas.
      for (final l in const [0, 1]) {
        final base = l == 0 ? mPiernaI : mPiernaD;
        final k = (.5 + .5 * p.cuerpo + .10 * p.lleno) * s, lado = l == 0 ? -1.0 : 1.0;
        // El muslo más lleno, y menos la pantorrilla.
        double lleno(int f) => 1 + (p.muslos - 1) * const [1.0, 1.0, 1.0, 1.0, 1.0, .9, .6, .6, .8, .5, .4, .2, .1][f];
        // Por detrás y arriba, el glúteo sigue en la pierna: así no termina en un escalón.
        double gluteo(int f, double sb) => sb < 0 ? p.gluteos * .85 * const [.50, .70, .45, .0][f] * -sb : 0;
        // La pierna del short: suelta y con ondas en el ruedo. El frente va al centro del dibujo.
        final zona = (l == 0 ? zonaPiernaI : zonaPiernaD).shift(corto), tela = m.cuantos;
        const vueltas = 24;
        for (var f = 0; f < 4; f++) {
          final (_, x0, y0) = pierna[f];
          final x = x0 * lleno(f), y = y0 * lleno(f);
          final onda = p.mujer ? 0.0 : const [0.0, .006, .018, .030][f];
          // Con el mono, la tela baja derecho hasta casi el grosor de la pierna.
          final t = const [0.0, .3, .65, 1.0][f], xm = x + (pierna[4].$2 * lleno(4) * 1.01 - x) * t, ym = y + (pierna[4].$3 * lleno(4) * 1.01 - y) * t;
          for (var c = 0; c <= vueltas; c++) {
            final b = pi / 2 + (c / vueltas * 2 - 1) * pi, o = 1 + onda * 1.6 * sin(b * 6 + l) + onda, cb = cos(b), sb = sin(b);
            final u = .5 + lado * (b - pi / 2) / (2 * pi);
            _anota.pierna.add((m.cuantos, V3(lado * cb * xm * k, sb * ym * k - gluteo(f, sb) * s, 0), V3(lado * cb / xm, sb / ym, f == 0 ? -4 : 0).unidad));
            m.vertice(
              V3(lado * cb * x * k * o, sb * y * k * o - gluteo(f, sb) * s, 0),
              V3(lado * cb / x - lado * .9 * onda * cos(b * 6 + l) * 60 * sb, sb / y + .9 * onda * cos(b * 6 + l) * 60 * cb, f == 0 ? -4 : 0).unidad,
              marco: base + f,
              uv: Offset(zona.left + 3 + u * (zona.width - 6), zona.top + 3 + (_pierna[f].$1 + .10) / .68 * (zona.height - 6)),
              brillo: .14,
            );
          }
        }
        m.rejilla(tela, 4, vueltas + 1, alReves: l == 0);
        // De ahí al tobillo, con su dibujo: la piel, el tatuaje, la venda, la media y la caña del
        // zapato. La costura va por dentro, y el costado de afuera, al medio del dibujo.
        final op = origenPierna(n, l), tubo = m.cuantos;
        const cols = 14;
        for (var f = 4; f < pierna.length; f++) {
          final (t, x0, y0) = pierna[f];
          final x = x0 * lleno(f), y = y0 * lleno(f);
          for (var c = 0; c <= cols; c++) {
            final a = l == 0 ? c / cols * 2 * pi : pi - c / cols * 2 * pi, ca = cos(a), sa = sin(a);
            final extra = f > 6 && f < 10 ? V3(0, -.012 * campana(f - 8.0, 1) * max(0, -sa), 0) * s : V3.cero;
            final i = m.vertice(V3(ca * x * k, sa * y * k, 0) + extra, V3(ca / x, sa / y, 0).unidad, marco: base + f, uv: op + Offset(3 + c / cols * (anchoPierna - 6), yPierna(t)), brillo: f >= 10 ? .10 : .26);
            if (l == 0 && f > 4 && f < 9) {
              // La rodilla y lo que la rodea, más por delante y por fuera.
              final w = exp(-pow((t - 1.02) / .30, 2)) * (.62 + .38 * cos(a - 2.0));
              m.moldea(moldePiernaMala, i, V3(ca, sa, 0) * (.0150 * w * s), V3.cero, 1.05 * min(1, w * 1.2));
            }
          }
        }
        m.rejilla(tubo, pierna.length - 4, cols + 1, alReves: l == 1);
        // Bota.
        m.superficie(
          9,
          12,
          (u, v) {
            final a = u * 2 * pi, z = -.072 + v * .250;
            final ancho = curva(const [(-.072, .004), (-.055, .030), (0, .040), (.07, .046), (.12, .048), (.155, .036), (.178, .002)], z);
            final alto = curva(const [(-.072, .020), (-.05, .075), (0, .085), (.05, .066), (.10, .046), (.15, .034), (.178, .014)], z);
            return V3(cos(a) * ancho, -.085 + max(0, .5 + .5 * sin(a)) * alto, z) * s;
          },
          marco: l == 0 ? mPieI : mPieD,
          centro: V3(0, -.06, .03) * s,
          // El color lo pone [vestir]: aquí se anota si es suela, puntera o lo demás.
          color: (u, v, q) {
            _anota.zapato.add((m.cuantos, q.y < -.076 * s ? 0 : (q.z > .118 * s ? 2 : 1)));
            return const (1, 1, 1);
          },
        );
      }

      forma.armar(m, mCabeza, origenCara(n, Gesto.normal), pielTono, escala: escalaCabeza, oreja: mOreja);
      if (p.rostro.trenza) _trenza(m);
      // Las heridas: el corte y lo que chorrea, pegado a la piel. La de la frente baja junto a la
      // nariz; la del ojo nace sobre la punta de la ceja y baja por el costado, del lado que
      // ve la cámara: el derecho en el jugador (puesto 0) y el izquierdo en el rival.
      const fs = 12, cs = 4;
      final ve = n == 0 ? 1.0 : -1.0;
      for (final (k, (a0, a1, y0, y1, ancho)) in const [(-.10, -.25, .052, -.040, .17), (.66, .75, .032, -.066, .17)].indexed) {
        final ini = m.cuantos, os = origenSangre(n) + Offset(k * anchoEspalda / 2, 0);
        for (var f = 0; f < fs; f++) {
          final v = f / (fs - 1), y = (y0 + (y1 - y0) * v) * p.rostro.alto;
          for (var c = 0; c <= cs; c++) {
            final u = c / cs, a = (k == 0 ? 1 : ve) * (a0 + (a1 - a0) * v) + (u - .5) * 2 * ancho, nn = forma.normal(a, y);
            _anota.sangre[k].add(m.vertice((forma.punto(a, y) + nn * .0012) * escalaCabeza, nn, marco: mSangre, uv: os + Offset(3 + u * (anchoEspalda / 2 - 6), 3 + v * (altoEspalda - 6)), brillo: .5));
          }
        }
        m.rejilla(ini, fs, cs + 1, alReves: true);
      }
      // La del estómago, con el mismo dibujo, a un lado del ombligo: el que ve la cámara.
      final vientre = m.cuantos, os = origenSangre(n);
      const cv = 4;
      for (var j = 0; j < filasVientre; j++) {
        final y = _yTorso[_filaVientre + j], v = 1 - j / (filasVientre - 1);
        for (var c = 0; c <= cv; c++) {
          final u = c / cv, a = ve * .42 + (u - .5) * .50, q = _torso(a, y);
          var nn = (_torso(a, y + .008) - _torso(a, y - .008) + const V3(0, .016, 0)).cruz(_torso(a + .05, y) - _torso(a - .05, y)).unidad;
          if (nn.x * sin(a) + nn.z * cos(a) < 0) nn = nn * -1;
          _anota.sangre[2].add(m.vertice(V3(q.x, 0, q.z) * s + nn * .0018, nn, marco: mVientre + j, uv: os + Offset(3 + u * (anchoEspalda / 2 - 6), 3 + v * (altoEspalda - 6)), brillo: .4));
        }
      }
      m.rejilla(vientre, filasVientre, cv + 1);
    }

    // Brazos.
    for (final l in const [0, 1]) {
      final base = l == 0 ? mBrazoI : mBrazoD, lado = l == 0 ? -1.0 : 1.0;
      final ob = origenBrazo(n);
      // El izquierdo lee su propia copia de la piel.
      final suya = l == 0 ? origenBrazoI(n) : ob, venda = l == 0 ? _anota.vendaI : _anota.vendaD;
      const cols = _vueltasBrazo;
      V3 piel3(double t, double a) => _pielBrazo(lado, t, a);

      final desde = m.cuantos;
      for (var f = 0; f < filasBrazo; f++) {
        final t = _brazo[f].$1;
        for (var k = 0; k <= cols; k++) {
          final a = (k / cols * 2 - 1) * pi, p3 = piel3(t, a);
          final t0 = max(-.18, t - .02), t1 = min(2.02, t + .02);
          var nn = (piel3(t1, a) - piel3(t0, a)).cruz(piel3(t, a + .06) - piel3(t, a - .06)).unidad;
          if (nn.x * p3.x + nn.y * p3.y < 0) nn = nn * -1;
          final i = m.vertice(V3(p3.x, p3.y, 0), nn, marco: base + f, uv: suya + Offset((.004 + .992 * k / cols) * ladoTorso, vBrazo(t) * ladoTorso), color: piel, brillo: p.mujer ? .10 : .36);
          if (l == 0) _anota.brazoI.add(i);
          _anota.brazos.add(i);
          if (todo && l == 1 && f >= _filaBrazo) {
            // El golpe grande encima del codo, hacia afuera, y otro que baja por el antebrazo.
            double cae(double t0, double a0, double st, double sa) => exp(-pow((t - t0) / st, 2) - pow(atan2(sin(a - a0), cos(a - a0)) / sa, 2)).toDouble();
            final w = min(1.0, cae(.80, -.15, .36, 1.7) + .85 * cae(1.28, .15, .24, 1.5)) * suave(.24, .66, t);
            if (w > .03) m.moldea(moldeBrazoMalo, i, nn * (.0150 * w * s), V3.cero, 1.22 * min(1, w * 1.2) * (.84 + .16 * sin(a * 3 + t * 9)));
          }
          if (f >= _filaVenda) venda.add(i);
        }
      }
      m.rejilla(desde, filasBrazo, cols + 1, alReves: lado > 0);
      _guante(m, l == 0 ? mGuanteI : mGuanteD, lado);
    }
    if (todo && p.axilas) {
      // El vello de las axilas: aquí solo se reserva; lo acomoda estirarHombros con la piel.
      final pelo = tono(p.rostro.pelo), punta = (pelo.$1 * 1.9, pelo.$2 * 1.8, pelo.$3 * 1.7);
      _inicioAxila = m.cuantos;
      for (final base in const [mBrazoI, mBrazoD]) {
        for (var i = 0; i < _vellos.length; i++) {
          m.mecha(V3.cero, const V3(0, -1, 0), V3.cero, const V3(1, 0, 0), .01, .001, marco: base + 2, raiz: pelo, punta: punta);
        }
      }
    }
    return m;
  }

  double get _grosorBrazo => (.54 + .55 * p.cuerpo + .07 * p.lleno) * (p.mujer ? .88 : 1) * s;

  V3 _pielBrazo(double lado, double t, double a) {
    final g = _grosorBrazo, fuerte = (.45 + .85 * p.musculo) * s, f = cos(a), q = sin(a);
    final hombro = (p.mujer ? 1 - .17 * campana(t - .04, .26) : 1.0) * (1 + (p.brazos - 1) * (1 - suave(1.1, 1.8, t))), rx = curva(_anchoBrazo, t) * g * hombro, ry = curva(_altoBrazo, t) * g * hombro, d = _musculos(t, f, q) * fuerte * suave(-.18, -.05, t);
    return V3(-lado * f * (rx + d), q * (ry + d), t * .275 * s);
  }

  /// Lo más grueso del brazo en [t] (1: el codo; 2: la muñeca).
  double gruesoEn(double t) {
    var r = 0.0;
    for (var k = 0; k < 16; k++) {
      final q = _pielBrazo(1, t, k * pi / 8);
      r = max(r, sqrt(q.x * q.x + q.y * q.y));
    }
    return r;
  }

  static final _anchoBrazo = [for (final (t, x, _) in _brazo) (t, x)], _altoBrazo = [for (final (t, _, y) in _brazo) (t, y)];

  V3 _anillo(int f, double a) {
    final (_, w, d, b) = _cuello[f];
    final ca = cos(a), sa = sin(a), k = p.cuello * (.5 + .5 * s);
    // Los esternocleidomastoideos bajan en V hacia el centro, y la nuez.
    final t = _cuello[f].$1, v = .0045 * campana(sa.abs() - .30 - .45 * t, .14) * suave(0, .3, ca) * (.4 + .6 * p.musculo);
    final nuez = p.mujer ? 0.0 : .0040 * campana(sa, .13) * campana(t - .60, .14) * (ca > 0 ? 1 : 0);
    // El trapecio llena la nuca del encorvado: ahí no puede haber un quiebre.
    final nuca = ca < 0 ? p.joroba * .085 * campana(t - .42, .22) : 0.0;
    final propio = V3(w * k * sa, 0, ((ca >= 0 ? d : b) * k + nuca) * ca + v + nuez);
    // Hacia arriba va tomando la forma exacta del borde de la cabeza: es una sola piel.
    final q = forma.base(a) * escalaCabeza;
    // Con la nuca llena, por detrás la toma desde más abajo: baja derecha, sin escalón.
    final sigue = forma.nuca > 0 ? suave(.45, -.35, ca) : 0.0;
    return V3.mezcla(propio, V3(q.x, 0, q.z), suave(.40, 1.0, t) * (1 - sigue) + suave(.0, .80, t) * sigue);
  }

  /// La trenza: un tubo con los tres cabos que se cruzan (bultos que se alternan a cada lado), la liga
  /// y la punta suelta. Cada tramo cuelga de su propio nudo (ver [_colgarTrenza]).
  double get largoTrenza => p.rostro.cola ? _largoCola : _largoTrenza;

  void _trenza(ConstructorMalla m) {
    final base = tono(p.rostro.pelo), azar = Random(19);
    Tono tinte(double k) => (min(1.0, base.$1 * k), min(1.0, base.$2 * k), min(1.0, base.$3 * k));
    const filas = 92, cols = 14, vueltas = 8.5, fin = .90;
    final desde = m.cuantos;
    final cola = p.rostro.cola;
    // Negro arriba y castaño hacia las puntas.
    Tono tinta(double k, double t) {
      final u = .75 * suave(.25, .95, t), c = tono(0xff43281c);
      double v(double a, double b) => min(1.0, (a + (b - a) * u) * k);
      return (v(base.$1, c.$1), v(base.$2, c.$2), v(base.$3, c.$3));
    }

    (V3, double) en(double t, double a) {
      if (cola) {
        // Lisa: apretada en la liga, se llena y se afina hacia la punta, con surcos entre los mechones.
        final grueso = curva(const [(0.0, .0180), (.03, .0160), (.06, .0190), (.15, .0340), (.45, .0375), (.75, .0310), (.90, .0150)], t) * s, surco = campana(sin(a * 2.5 + 1.1 + t * 1.6), .30) * suave(.05, .16, t);
        return (V3(cos(a) * grueso * 1.25 * (1 - .10 * surco), sin(a) * grueso * .80 * (1 - .10 * surco), 0), .30 * surco);
      }
      final grueso = curva(const [(0.0, .0215), (.15, .0205), (.6, .0180), (.86, .0135), (.885, .0085), (.90, .0080)], t) * s;
      final x = cos(a), y = sin(a), lado = x >= 0 ? 0.0 : .5;
      // Cada cabo baja en diagonal, del borde hacia el medio.
      final f = (t / fin * vueltas + lado - .42 * x.abs()) % 1, bulto = pow(sin(f * pi), .55).toDouble();
      final liga = t > .862 ? 0.0 : 1.0;
      final rad = grueso * (1 - .34 * liga * (1 - bulto) - .12 * liga * campana(x, .22));
      return (V3(x * rad * 1.10, y * rad * .82, 0), liga * (1 - bulto) + .5 * liga * campana(x, .16));
    }

    for (var i = 0; i < filas; i++) {
      final t = i / (filas - 1) * fin, donde = t * (nudosTrenza - 1), k = min(nudosTrenza - 2, donde.floor()), largo = largoTrenza / (nudosTrenza - 1) * s;
      for (var c = 0; c < cols; c++) {
        final a = c / cols * 2 * pi, q1 = en(min(fin, t + .006), a).$1, q0 = en(max(0, t - .006), a).$1, qa = en(t, a + .12).$1, qb = en(t, a - .12).$1;
        final (q, hondo) = en(t, a);
        var n = (qa - qb).cruz(V3(q1.x - q0.x, q1.y - q0.y, .012 * largoTrenza * s)).unidad;
        if (n.x * q.x + n.y * q.y < 0) n = n * -1;
        // Las hebras de cada cabo.
        final hebra = cola ? .95 + .35 * sin(a * 11 + t * 3) + .20 * sin(a * 23 - t * 5) : .86 + .24 * sin(a * 9 + t * 150 * (cos(a) >= 0 ? 1 : -1));
        final liga = cola ? t > .012 && t < .052 : t > .862 && t < .888;
        m.vertice(V3(q.x, q.y, (donde - k) * largo), n, marco: mTrenza + k, brillo: .16, color: liga ? (cola ? const (.80, .10, .12) : const (.89, .33, .60)) : cola ? tinta(hebra * (1.05 - .60 * hondo), t) : tinte(hebra * (1.12 - .72 * hondo)));
      }
    }
    m.rejilla(desde, filas, cols, cierra: true);
    if (cola) {
      // Hebras sueltas a todo lo largo, por encima del bulto.
      for (var h = 0; h < 48; h++) {
        const tramos = 22;
        final a0 = azar.nextDouble() * 2 * pi, hasta = .74 + .24 * azar.nextDouble(), luz = azar.nextDouble() < .3 ? 2.2 + azar.nextDouble() : .8 + .9 * azar.nextDouble(), ola = azar.nextDouble() * 6, sale = 1.02 + .13 * azar.nextDouble(), primero = m.cuantos;
        for (var i = 0; i < tramos; i++) {
          final t = .055 + (hasta - .055) * i / (tramos - 1), donde = t * (nudosTrenza - 1), k = min(nudosTrenza - 2, donde.floor()), a = a0 + .16 * sin(t * 7 + ola);
          final (q, _) = en(min(t, fin), a);
          final n = V3(cos(a), sin(a), 0), ancho = .0014 * s * (1 - .7 * suave(.7, 1, i / (tramos - 1)));
          for (final e in const [-1.0, 1.0]) {
            m.vertice(V3(q.x * sale - sin(a) * ancho * e, q.y * sale + cos(a) * ancho * e, (donde - k) * largoTrenza / (nudosTrenza - 1) * s), (n + V3(-sin(a), cos(a), 0) * (.5 * e)).unidad, marco: mTrenza + k, brillo: .20, color: tinta(luz, t));
          }
        }
        m
          ..rejilla(primero, tramos, 2)
          ..rejilla(primero, tramos, 2, alReves: true);
      }
    }
    for (var i = 0; i < 70; i++) {
      final a = azar.nextDouble() * 2 * pi, rr = (cola ? .0100 : .0065) * s * sqrt(azar.nextDouble()), p0 = V3(cos(a) * rr, sin(a) * rr, (.02 + .25 * azar.nextDouble()) * .03 * s);
      final d = V3(cos(a) * .22, sin(a) * .22, 1).unidad, luz = .75 + .75 * azar.nextDouble();
      m.mecha(p0, d, V3(cos(a) * -.25, sin(a) * -.25, 0), V3(cos(a), sin(a), 0), (.040 + .026 * azar.nextDouble()) * s, .0022 * s, marco: mTrenza + nudosTrenza - 2, raiz: cola ? tinta(luz * .9, 1) : tinte(luz * .85), punta: cola ? tinta(luz * 1.2, 1) : tinte(luz * 1.15));
    }
  }

  /// Dónde se marcan los golpes al cuerpo: las costillas de cada lado y el estómago.
  void _moretones(ConstructorMalla m, int i, double a, double y, V3 normal) {
    if (cos(a) < -.35) return;
    final mancha = .75 + .25 * sin(a * 11 + y * 60);
    for (final (k, ca, cy, sa, sy) in const [(0, .98, .265, .30, .042), (1, -.98, .265, .30, .042), (2, .05, .225, .24, .034)]) {
      final w = campana(a - ca, sa) * campana(y - cy, sy);
      if (w > .03) m.moldea(Mueca.values.length + k, i, V3(normal.x, 0, normal.z) * (.0035 * w * s), V3.cero, p.mujer ? 0 : .85 * w * mancha);
    }
  }

  /// El guante: la muñequera, el dorso que sube derecho desde el antebrazo, el puño lleno con los
  /// dedos doblados hacia la palma y el pulgar pegado al costado de adentro.
  void _guante(ConstructorMalla m, int marco, double lado) {
    // El color y el diseño van en el atlas (ver pintarGuante): aquí, solo la sombra de las costuras.
    final og = origenGuante(n);
    // Más filas en el puño, que es donde está la forma.
    double zDe(double v) => v < .04 ? -.135 + v * .10 : -.131 + (v - .04) / .96 * .212;
    const ancho = [(-.135, .0005), (-.134, .0400), (-.126, .0425), (-.100, .0415), (-.076, .0405), (-.060, .0430), (-.038, .0500), (-.010, .0570), (.018, .0600), (.042, .0570), (.062, .0460), (.075, .0290), (.081, .0005)];
    const alto = [(-.135, .0005), (-.134, .0375), (-.126, .0400), (-.100, .0390), (-.076, .0375), (-.060, .0395), (-.038, .0450), (-.010, .0510), (.018, .0545), (.042, .0525), (.062, .0430), (.075, .0275), (.081, .0005)];
    m.superficie(
      25,
      22,
      (u, v) {
        final a = u * 2 * pi, z = zDe(v);
        final c = cos(a), q = sin(a), rx = curva(ancho, z), ry = curva(alto, z);
        final puno = suave(-.05, .01, z) * (1 - suave(.055, .081, z));
        // Sección algo cuadrada en los nudillos.
        final k = 1 + .07 * puno * pow(sin(2 * a), 2);
        var y = q * ry * k;
        if (q < 0) y -= .0100 * puno * -q; // Los dedos doblados.
        if (q < 0) y += .0110 * campana(z + .030, .013) * pow(-q, 2); // El hueco de la palma.
        y += .0040 * campana(z - .030, .022) * suave(.3, 1, q); // Los nudillos.
        return V3(c * rx * k, y - .0060 * suave(.0, .08, z), z);
      },
      marco: marco,
      centro: const V3(0, 0, -.02),
      brillo: .62,
      costura: true,
      uv: (u, v) => og + Offset(3 + u * (ladoGuante - 6), yGuante(zDe(v))),
      color: (u, v, q) {
        if (q.z < -.070) return const (1, 1, 1);
        final costura = 1 - .38 * campana(q.y + .014, .0030) * suave(-.03, .02, q.z) - .30 * campana(q.z + .062, .005) - .25 * campana(q.z + .030, .012) * suave(.2, .8, -q.y / .05);
        return (costura, costura, costura);
      },
    );
    m.superficie(
      13,
      12,
      (u, v) {
        final a = u * 2 * pi, r = .0215 * pow(sin(v * pi).clamp(0.0, 1.0), .55), cur = sin(v * pi);
        // Nace en la muñeca, sale un poco y vuelve hacia los nudillos.
        return V3(-lado * (.0410 + .0130 * cur + r * cos(a) * .92), -.006 + .016 * v + r * sin(a), -.052 + .104 * v);
      },
      marco: lado < 0 ? mPulgarI : mPulgarD,
      centro: V3(-lado * .050, .002, .0),
      brillo: .58,
      // El pulgar sale del costado: lee el borde del dibujo.
      uv: (u, v) => og + Offset(ladoGuante / 2, yGuante(-.052 + .104 * v)),
      color: (u, v, q) {
        final f = .96 - .22 * campana(q.x.abs() - .040, .006);
        return (f, f, f);
      },
    );
  }

  /// Sin llegar al borde: al lado hay otro dibujo.
  static double _uTorso(double a) => 4 + uDe(a) * (ladoTorso - 8);
  // --- El hombro ---------------------------------------------------------------------------
  // Las primeras filas del brazo no son un tubo metido en el cuerpo: nacen en la piel del torso
  // (alrededor de la axila, el pecho y el trapecio) y se estiran hasta el brazo, esté donde esté.

  static const _filaBrazo = 7, _pasos = 48;

  /// Desde qué fila va la venda (ahí empieza justo; la de antes sigue siendo piel).
  static const _filaVenda = 19;
  static const _yEspalda = (.167, .480);

  // --- Lo que va encima de la piel -----------------------------------------------------------

  bool _vendado(int l) => atuendo.venda(l == 0 ? vendaBrazoI : vendaBrazoD);
  bool _tatuado(int l) => atuendo.tatuado(l == 0 ? Lugar.brazoIzq : Lugar.brazoDer);

  /// El brazo [l] (0: el izquierdo) lleva algo encima de la piel.
  bool adornaBrazo(int l) => _vendado(l) || _tatuajeBrazo(l);
  bool get adornaTorso => atuendo.tatuado(Lugar.pecho) && !atuendo.tapaTorso;

  /// Los tatuajes que la ropa de la calle no tapa.
  bool _tatuajeBrazo(int l) => _tatuado(l) && !atuendo.tapaBrazos;
  bool get tatuajeEspalda => atuendo.tatuado(Lugar.espalda) && !atuendo.tapaTorso;

  /// De dónde a dónde (de arriba abajo del dibujo del brazo, 0..1) la piel va pasando del color
  /// de la piel al blanco de la venda: ahí el dibujo se oscurece lo justo para que siga pareciendo
  /// piel y la venda empiece de golpe. null: ese brazo no lleva venda.
  (double, double)? degradeVenda(int l) => _vendado(l) && !p.mujer && !atuendo.tapaBrazos ? (vBrazo(_brazo[_filaVenda - 1].$1), vBrazo(_brazo[_filaVenda].$1)) : null;

  /// El tatuaje y la venda del brazo [l], sobre el dibujo de su piel (lo demás, transparente).
  void pintarAdornoBrazo(Canvas c, int l) {
    if (_tatuajeBrazo(l)) {
      c
        ..save()
        // Del hombro a donde termina el bíceps, abrazando todo el costado.
        ..translate(ladoTorso * .5, vBrazo(.36) * ladoTorso)
        ..scale(l == 0 ? -112 : 112, 100);
      pintarTatuaje(c, atuendo.tatuaje);
      c.restore();
    }
    if (_vendado(l)) pintarVenda(c, Rect.fromLTRB(0, vBrazo(_brazo[_filaVenda].$1) * ladoTorso, ladoTorso, ladoTorso), paso: 15);
  }

  /// La camiseta en el dibujo del torso: la tela, el cuello, las costuras y los pliegues. Del cuello
  /// redondo para arriba es piel.
  void pintarCamiseta(Canvas c) {
    final tela = atuendo.corto, base = Color(tela.base), detalle = Color(tela.detalle), azar = Random(13);
    Offset q(double x, double y) {
      final a = asin(pow((x.abs() / curva(_w, y)).clamp(0.0, 1.0), 1 / .88).toDouble()) * x.sign;
      return Offset(_uTorso(a), vTorso(y) * ladoTorso);
    }

    // El cuello redondo: más abajo adelante que en la nuca.
    final cuello = Path();
    for (var i = 0; i <= 48; i++) {
      final a = (i / 24 - 1) * pi, o = Offset(_uTorso(a), vTorso(.540 - .016 * cos(a)) * ladoTorso);
      i == 0 ? cuello.moveTo(0, o.dy) : cuello.lineTo(o.dx, o.dy);
    }
    cuello.lineTo(ladoTorso, vTorso(.556) * ladoTorso);
    c
      ..save()
      ..clipPath(Path.from(cuello)
        ..lineTo(ladoTorso, ladoTorso)
        ..lineTo(0, ladoTorso)
        ..close())
      ..drawRect(const Rect.fromLTWH(0, 0, ladoTorso, ladoTorso), Paint()..color = base);
    for (final l in const [-1.0, 1.0]) {
      // Del cuello a la axila, y de ahí derecho a la cintura.
      final costura = Path();
      for (final (i, (x, y)) in const [(.066, .526), (.082, .470), (.100, .425), (.118, .385), (.122, .345), (.113, .300), (.100, .240), (.094, .180), (.096, .110)].indexed) {
        final o = q(l * x, y);
        i == 0 ? costura.moveTo(o.dx, o.dy) : costura.lineTo(o.dx, o.dy);
      }
      c.drawPath(costura, Paint()
        ..color = detalle
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeJoin = StrokeJoin.round);
    }
    _pliegues(c, azar, 14);
    c
      ..drawPath(cuello, Paint()
        ..color = const Color(0x33000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 25)
      ..drawPath(cuello, Paint()
        ..color = detalle
        ..style = PaintingStyle.stroke
        ..strokeWidth = 21)
      ..restore();
  }

  /// La camisa de la calle (ver [Atuendo.prenda]) en el dibujo del torso: del escote para abajo y,
  /// en la guardacamisa, sin las sisas. Lo demás queda transparente.
  void pintarCamisa(Canvas c) {
    final k = atuendo.prenda, base = Color(k.base), detalle = Color(k.detalle), azar = Random(29), chaqueta = k.corte == Corte.chaqueta;
    const l = ladoTorso, negro = Color(0xff000000);
    Offset q(double a, double y) => Offset(_uTorso(a), vTorso(y) * l);
    // La guardacamisa baja adelante; la chaqueta cierra alrededor del cuello.
    double escote(double a) => chaqueta ? .548 - .010 * cos(a) : .512 - .052 * pow(max(0.0, cos(a)), 1.6);
    final borde = Path();
    for (var i = 0; i <= 64; i++) {
      final a = (i / 32 - 1) * pi, o = q(a, escote(a));
      i == 0 ? borde.moveTo(o.dx, o.dy) : borde.lineTo(o.dx, o.dy);
    }
    var tela = Path()
      ..moveTo(0, q(-pi, escote(-pi)).dy)
      ..addPath(borde, Offset.zero)
      ..lineTo(l, q(pi, escote(pi)).dy)
      ..lineTo(l, l)
      ..lineTo(0, l)
      ..close();
    final sisas = <Path>[];
    if (!chaqueta) {
      for (final s in const [-1.0, 1.0]) {
        final sisa = Path();
        for (var i = 0; i <= 48; i++) {
          final t = i / 48 * 2 * pi, o = q(s * (pi / 2 + .66 * cos(t)), .418 + .070 * sin(t));
          i == 0 ? sisa.moveTo(o.dx, o.dy) : sisa.lineTo(o.dx, o.dy);
        }
        sisas.add(sisa..close());
        tela = Path.combine(PathOperation.difference, tela, sisa);
      }
    }
    Paint p(Color k) => Paint()..color = k;
    c
      ..save()
      ..clipPath(tela)
      ..drawRect(const Rect.fromLTWH(0, 0, l, l), p(base));
    if (k.dibujo == Dibujo.camuflaje) camuflaje(c, const Rect.fromLTWH(0, 0, l, l), k.manchas, azar, e: .8);
    final frente = _uTorso(0);
    if (!chaqueta) {
      // El tejido acanalado.
      for (var x = 2.0; x < l; x += 6) {
        c.drawRect(Rect.fromLTWH(x, 0, 1.6, l), p(const Color(0x12000000)));
      }
    } else {
      if (k.dibujo == Dibujo.franjas) {
        // La deportiva: franjas por los costados.
        for (final s in const [-1.0, 1.0]) {
          final x = _uTorso(s * pi / 2);
          for (final d in const [-9.0, 9.0]) {
            c.drawRect(Rect.fromCenter(center: Offset(x + d, l / 2), width: 7, height: l), p(detalle));
          }
        }
      }
      if (k.dibujo == Dibujo.ribete) {
        // El jean: botones al frente, pespuntes y los bolsillos del pecho.
        pespunte(c, frente - 15, 0, l, detalle);
        pespunte(c, frente + 15, 0, l, detalle);
        for (final y in const [.21, .28, .35, .42, .49]) {
          c.drawCircle(Offset(frente + 8, q(0, y).dy), 5.5, p(detalle));
        }
        for (final s in const [-1.0, 1.0]) {
          final b = Rect.fromPoints(q(s * .30, .455), q(s * .62, .385));
          c.drawRect(b, Paint()
            ..color = detalle
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6);
        }
      } else {
        // La cremallera.
        c.drawRect(Rect.fromLTRB(frente - 4, 0, frente + 4, l), p(Color.lerp(base, negro, .45)!));
        for (var y = 2.0; y < l; y += 6) {
          c.drawRect(Rect.fromLTWH(frente - 3.5, y, 7, 2.6), p(detalle));
        }
        if (k.dibujo == Dibujo.liso) {
          // El cuero: las solapas, con su brillo.
          for (final s in const [-1.0, 1.0]) {
            final solapa = Path()
              ..moveTo(q(s * .10, .545).dx, q(s * .10, .545).dy)
              ..lineTo(q(s * .62, .505).dx, q(s * .62, .505).dy)
              ..lineTo(q(s * .30, .380).dx, q(s * .30, .380).dy)
              ..lineTo(q(s * .05, .440).dx, q(s * .05, .440).dy)
              ..close();
            c
              ..drawPath(solapa, p(Color.lerp(base, const Color(0xffffffff), .10)!))
              ..drawPath(solapa, Paint()
                ..color = Color.lerp(base, negro, .5)!
                ..style = PaintingStyle.stroke
                ..strokeWidth = 3);
          }
          for (var i = 0; i < 6; i++) {
            final o = Offset(azar.nextDouble() * l, azar.nextDouble() * l);
            c.drawOval(Rect.fromCenter(center: o, width: 90, height: 30), p(const Color(0x10ffffff)));
          }
        }
      }
      // Los bolsillos de los lados y el ruedo elástico.
      for (final s in const [-1.0, 1.0]) {
        c.drawLine(q(s * .62, .250), q(s * .80, .170), Paint()
          ..color = Color.lerp(base, negro, .5)!
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round);
      }
      final ruedo = q(0, .150).dy;
      c.drawRect(Rect.fromLTRB(0, ruedo, l, l), p(Color.lerp(base, negro, .22)!));
      for (var x = 3.0; x < l; x += 7) {
        c.drawRect(Rect.fromLTRB(x, ruedo, x + 2, l), p(const Color(0x18000000)));
      }
    }
    _pliegues(c, azar, 12, tela: base);
    c.restore();
    if (chaqueta) {
      // El cuello de la chaqueta, parado sobre el cuello; abierto adelante.
      final cuello = Path();
      for (var i = 0; i <= 64; i++) {
        final a = (i / 32 - 1) * pi, o = q(a, escote(a));
        i == 0 ? cuello.moveTo(o.dx, o.dy) : cuello.lineTo(o.dx, o.dy);
      }
      for (var i = 64; i >= 0; i--) {
        final a = (i / 32 - 1) * pi, o = q(a, .574 - .010 * cos(a) - .02 * campana(a, .35));
        cuello.lineTo(o.dx, o.dy);
      }
      c
        ..drawPath(cuello..close(), p(Color.lerp(base, negro, .12)!))
        ..drawPath(borde, Paint()
          ..color = Color.lerp(base, negro, .45)!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
    } else {
      // Los ribetes del escote y de las sisas.
      final ribete = Paint()
        ..color = detalle
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9;
      c
        ..save()
        ..clipPath(Path()
          ..moveTo(0, q(-pi, escote(-pi)).dy)
          ..addPath(borde, Offset.zero)
          ..lineTo(l, q(pi, escote(pi)).dy)
          ..lineTo(l, l)
          ..lineTo(0, l)
          ..close())
        ..drawPath(borde, ribete);
      for (final s in sisas) {
        c.drawPath(s, ribete);
      }
      c.restore();
    }
  }

  /// La manga de la chaqueta en el dibujo de cada brazo: del hombro al puño. Lo de más abajo (la
  /// muñeca) queda transparente.
  void pintarMangaCamisa(Canvas c) {
    final k = atuendo.prenda, base = Color(k.base), detalle = Color(k.detalle);
    const l = ladoTorso;
    final puno = vBrazo(1.62) * l, tela = Rect.fromLTRB(0, 0, l, puno + 14);
    c
      ..save()
      ..clipRect(tela)
      ..drawRect(tela, Paint()..color = base);
    if (k.dibujo == Dibujo.camuflaje) camuflaje(c, tela, k.manchas, Random(31), e: .8);
    switch (k.dibujo) {
      case Dibujo.franjas:
        // Por el lado de afuera, del hombro al puño.
        for (final d in const [-13.0, 0.0, 13.0]) {
          c.drawRect(Rect.fromCenter(center: Offset(l * .5 + d, tela.center.dy), width: 8, height: tela.height), Paint()..color = detalle);
        }
      case Dibujo.ribete:
        pespunte(c, l * .75 - 5, 0, puno, detalle);
        pespunte(c, l * .75 + 5, 0, puno, detalle);
      default:
        c.drawRect(Rect.fromLTRB(l * .75 - 3, 0, l * .75 + 3, puno), Paint()..color = Color.lerp(base, const Color(0xff000000), .35)!);
    }
    _pliegues(c, Random(17), 12, tela: base);
    c
      ..drawRect(Rect.fromLTWH(0, puno, l, 14), Paint()..color = Color.lerp(base, const Color(0xff000000), .25)!)
      ..restore();
  }

  /// La piel lisa, para Darianny cuando no lleva su camiseta: el torso (sin tocar el cuello) o el
  /// brazo entero.
  void pintarPielTorso(Canvas c) => c.drawRect(Rect.fromLTRB(0, vTorso(.52) * ladoTorso, ladoTorso, ladoTorso), Paint()..color = colorPiel);
  void pintarPielBrazo(Canvas c) => c.drawRect(const Rect.fromLTWH(0, 0, ladoTorso, ladoTorso), Paint()..color = colorPiel);

  /// La manga: va en el dibujo de cada brazo, hasta el guante.
  void pintarManga(Canvas c) {
    final tela = atuendo.corto, detalle = Paint()..color = Color(tela.detalle);
    c
      ..save()
      ..clipRect(const Rect.fromLTWH(0, 0, ladoTorso, ladoTorso))
      ..drawRect(const Rect.fromLTWH(0, 0, ladoTorso, ladoTorso), Paint()..color = Color(tela.base))
      // La costura de atrás, del codo a la muñeca, y el puño.
      ..drawRect(Rect.fromLTRB(ladoTorso * .75 - 4, vBrazo(.30) * ladoTorso, ladoTorso * .75 + 4, ladoTorso), detalle);
    _pliegues(c, Random(17), 12);
    c
      ..drawRect(Rect.fromLTWH(0, vBrazo(1.62) * ladoTorso, ladoTorso, 12), detalle)
      ..restore();
  }

  /// Arrugas suaves de la tela, atravesadas: trazos uno dentro de otro (desenfocar gasta memoria).
  void _pliegues(Canvas c, Random azar, int cuantos, {Color? tela}) {
    final claro = (tela ?? Color(atuendo.corto.base)).computeLuminance() > .4;
    for (var i = 0; i < cuantos; i++) {
      final y = (i + azar.nextDouble()) / cuantos * ladoTorso, x = azar.nextDouble() * ladoTorso, w = 70 + azar.nextDouble() * 90, oscuro = i.isEven;
      final pliegue = Path()
        ..moveTo(x - w, y - 12 + 24 * azar.nextDouble())
        ..quadraticBezierTo(x, y + 16 * sin(i * 1.7), x + w, y - 12 + 24 * azar.nextDouble());
      for (final ancho in const [20.0, 13.0, 7.0, 3.0]) {
        c.drawPath(
          pliegue,
          Paint()
            ..color = (oscuro ? const Color(0xff101828) : const Color(0xffffffff)).withValues(alpha: oscuro ? (claro ? .026 : .050) : .030)
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = ancho,
        );
      }
    }
  }

  /// El tatuaje del pecho, sobre el dibujo del torso.
  void pintarAdornoTorso(Canvas c) {
    Offset q(double x, double y) {
      final w = curva(_w, y), a = asin(pow((x.abs() / w).clamp(0.0, 1.0), 1 / .88).toDouble()) * x.sign;
      return Offset(_uTorso(a), vTorso(y) * ladoTorso);
    }

    final o = q(-.082, .388);
    c
      ..save()
      ..translate(o.dx, o.dy)
      ..scale(-(q(-.030, .388).dx - q(-.134, .388).dx) / 2, 54);
    pintarTatuaje(c, atuendo.tatuaje);
    c.restore();
  }

  /// El tatuaje de la espalda, en su pedazo.
  void pintarAdornoEspalda(Canvas c) {
    c
      ..save()
      ..translate(anchoEspalda / 2, altoEspalda / 2)
      ..scale(86, 116);
    pintarTatuaje(c, atuendo.tatuaje);
    c.restore();
  }

  /// En qué punto del dibujo del torso está la piel que tapa el punto ([u], [v]: 0..1) del pedazo
  /// de espalda. Igual que la malla: derecho entre columna y columna.
  Offset pielDeEspalda(double u, double v) {
    const paso = 2 * pi / 44;
    final i = u * 2 * _colsEspalda - _colsEspalda, k = i.floor(), f = i - k, y = _yEspalda.$2 - v * (_yEspalda.$2 - _yEspalda.$1);
    double col(int j) => _uTorso(i >= 0 ? pi - j * paso : -pi - j * paso);
    return origenTorso(n) + Offset(col(k) + (col(k + 1) - col(k)) * f, vTorso(y) * ladoTorso);
  }

  /// El borde del hombro sobre el torso, en el marco de los hombros: punto y normal por ángulo (0:
  /// arriba; un cuarto de vuelta: adelante).
  late final _bordeHombro = [
    for (final lado in const [-1.0, 1.0])
      [
        for (var i = 0; i < _pasos; i++)
          () {
            final th = i / _pasos * 2 * pi;
            V3 q(double du, double df) {
              final y = .412 + .082 * (cos(th) + du), a = lado * (pi / 2 - .74 * (sin(th) + df));
              final t = _torso(a, y);
              return V3(t.x, y - _yTorso[_mHombros], t.z) * s;
            }

            final o = q(0, 0);
            var n = (q(.05, 0) - q(-.05, 0)).cruz(q(0, .05) - q(0, -.05)).unidad;
            if (n.x * lado < 0) n = n * -1;
            return (o + n * (.0015 * s), n);
          }(),
      ],
  ];

  static const _vueltasBrazo = 24;

  /// Cada vello de la axila: dónde nace en la piel del hombro (vuelta, con 0 en lo más bajo, y
  /// fila), hacia dónde se tuerce, largo y grueso.
  static final _vellos = () {
    final azar = Random(37);
    double cerca() => (azar.nextDouble() + azar.nextDouble() + azar.nextDouble()) / 1.5 - 1;
    return [for (var i = 0; i < 64; i++) (-.125 + .085 * cerca(), 2.5 + 2.0 * cerca(), V3(cerca() * .7, -.15 * azar.nextDouble(), cerca() * .9), .011 + .011 * azar.nextDouble(), .0011 + .0006 * azar.nextDouble())];
  }();
  int _inicioAxila = 0;
  late final _inicioBrazo = [for (final b in const [mBrazoI, mBrazoD]) viva.malla.marco.indexOf(b)];

  /// Acomoda la piel de los hombros para el esqueleto [m].
  void estirarHombros(List<Marco> m) {
    final h = m[_mHombros], pos = viva.malla.pos, nor = viva.malla.nor;
    V3 adentro(V3 v) => V3(v.punto(h.ex), v.punto(h.ey), v.punto(h.ez));
    const n = _vueltasBrazo + 1;
    final g = List<V3>.filled(n * (_filaBrazo + 1), V3.cero), borde = List<V3>.filled(n, V3.cero);
    for (final l in const [0, 1]) {
      final lado = l == 0 ? -1.0 : 1.0, b = m[(l == 0 ? mBrazoI : mBrazoD) + _filaBrazo], ini = _inicioBrazo[l];
      final eje = adentro(b.ez), ex = adentro(b.ex), ey = adentro(b.ey), o = adentro(b.o - h.o);
      // Cómo quedan «arriba» y «adelante» al llevar el costado del cuerpo hasta el eje del brazo.
      final v = V3(lado, 0, 0).cruz(eje), c = max(.2, 1 + lado * eje.x);
      V3 gira(V3 u) => u + v.cruz(u) + v.cruz(v.cruz(u)) * (1 / c);
      double angulo(V3 u) => atan2(u.punto(ey), -lado * u.punto(ex));
      final arriba = angulo(gira(V3.arriba)), delante = angulo(gira(const V3(0, 0, 1)));
      final sentido = sin(delante - arriba) >= 0 ? 1.0 : -1.0;
      for (var k = 0; k < n; k++) {
        final a = (k / _vueltasBrazo * 2 - 1) * pi;
        final t = (sentido * (a - arriba) / (2 * pi) % 1) * _pasos, i = t.floor() % _pasos, f = t - t.floor();
        final (p1, n1) = _bordeHombro[l][i];
        final (p2, n2) = _bordeHombro[l][(i + 1) % _pasos];
        final p0 = V3.mezcla(p1, p2, f), n0 = borde[k] = V3.mezcla(n1, n2, f).unidad;
        final j = (ini + _filaBrazo * n + k) * 3, p3 = o + ex * pos[j] + ey * pos[j + 1];
        final largo = (p3 - p0).largo;
        final d0 = (V3(lado * .85, 0, 0) + n0 * .35).unidad * (largo * 1.05), d1 = eje * (largo * .95);
        for (var r = 0; r <= _filaBrazo; r++) {
          final u = r / _filaBrazo, u2 = u * u, u3 = u2 * u;
          g[r * n + k] = p0 * (2 * u3 - 3 * u2 + 1) + d0 * (u3 - 2 * u2 + u) + p3 * (3 * u2 - 2 * u3) + d1 * (u3 - u2);
        }
      }
      for (var r = 0; r < _filaBrazo; r++) {
        for (var k = 0; k < n; k++) {
          final q = g[r * n + k], j = (ini + r * n + k) * 3;
          pos[j] = q.x;
          pos[j + 1] = q.y;
          pos[j + 2] = q.z;
          final antes = k == 0 ? n - 2 : k - 1, luego = k == n - 1 ? 1 : k + 1;
          var nn = (g[(r + 1) * n + k] - g[max(0, r - 1) * n + k]).cruz(g[r * n + luego] - g[r * n + antes]) * lado;
          final m2 = nn.largo < 1e-9 ? borde[k] : V3.mezcla(nn.unidad, borde[k], pow(1 - r / _filaBrazo, 2.5).toDouble()).unidad;
          nor[j] = m2.x;
          nor[j + 1] = m2.y;
          nor[j + 2] = m2.z;
        }
      }
      if (!p.axilas) continue;
      // Con el brazo pegado al cuerpo casi no se ve; al levantarlo, se abre.
      final abre = .30 + .70 * suave(-.90, -.30, eje.y);
      for (final (i, (vuelta, fila, tuerce, largo, ancho)) in _vellos.indexed) {
        final a = arriba + sentido * (.5 + vuelta) * 2 * pi, kk = (a / (2 * pi) + .5) % 1 * _vueltasBrazo;
        final k = kk.floor() % _vueltasBrazo, u = kk - kk.floor(), r = fila.floor(), v = fila - r;
        final q = V3.mezcla(V3.mezcla(g[r * n + k], g[r * n + k + 1], u), V3.mezcla(g[(r + 1) * n + k], g[(r + 1) * n + k + 1], u), v);
        final jn = (ini + r * n + k) * 3, nn = V3(nor[jn], nor[jn + 1], nor[jn + 2]);
        final d = (nn * .40 + const V3(0, -.80, 0) + tuerce).unidad, l2 = largo * abre * s;
        final lateral = d.cruz(nn).unidad * (ancho / 2), raiz = q - nn * .001, medio = q + d * (l2 * .5), fin = q + d * (l2 * .88) + V3(0, -l2 * .30, 0);
        final luz = (nn + d * .35).unidad, j0 = (_inicioAxila + (l * _vellos.length + i) * 5) * 3;
        for (final (c, punto) in [raiz - lateral, raiz + lateral, medio - lateral, medio + lateral, fin].indexed) {
          pos[j0 + c * 3] = punto.x;
          pos[j0 + c * 3 + 1] = punto.y;
          pos[j0 + c * 3 + 2] = punto.z;
          nor[j0 + c * 3] = luz.x;
          nor[j0 + c * 3 + 1] = luz.y;
          nor[j0 + c * 3 + 2] = luz.z;
        }
      }
    }
  }

  static double vTorso(double y) => .99 - .98 * (y - .12) / (.62 - .12);
  static double vBrazo(double t) => .01 + .98 * ((t + .18) / 2.20).clamp(0.0, 1.0);

  // --- El dibujo del torso (grises que se multiplican por la piel) ------------------------

  void pintarTorso(Canvas c) {
    if (p.mujer) {
      // Solo el cuello es piel, con su color; lo demás, la camiseta.
      c
        ..save()
        ..clipRect(const Rect.fromLTWH(0, 0, ladoTorso, ladoTorso))
        ..drawRect(const Rect.fromLTWH(0, 0, ladoTorso, ladoTorso), Paint()..color = const Color(0xfff0eae7));
      _poros(c, 900);
      c
        ..drawRect(
          const Rect.fromLTWH(0, 0, ladoTorso, ladoTorso),
          Paint()
            ..color = colorPiel
            ..blendMode = BlendMode.multiply,
        )
        ..restore();
      return pintarCamiseta(c);
    }
    const zona = Rect.fromLTWH(0, 0, ladoTorso, ladoTorso);
    final m = .35 + .65 * p.musculo, fino = 1 - .65 * p.lleno;
    Offset q(double x, double y) {
      final w = curva(_w, y);
      final a = asin(pow((x.abs() / w).clamp(0.0, 1.0), 1 / .88).toDouble()) * x.sign;
      return Offset(uDe(a) * ladoTorso, vTorso(y) * ladoTorso);
    }

    Offset atras(double x, double y) {
      final w = curva(_w, y);
      final a = asin(pow((x.abs() / w).clamp(0.0, 1.0), 1 / .88).toDouble());
      return Offset(uDe((pi - a) * (x < 0 ? -1 : 1)) * ladoTorso, vTorso(y) * ladoTorso);
    }

    Path linea(List<Offset> p) {
      final s = Path()..moveTo(p.first.dx, p.first.dy);
      for (var i = 0; i < p.length - 1; i++) {
        final a = p[max(0, i - 1)], b = p[i], d = p[i + 1], e = p[min(p.length - 1, i + 2)];
        s.cubicTo(b.dx + (d.dx - a.dx) / 6, b.dy + (d.dy - a.dy) / 6, d.dx - (e.dx - b.dx) / 6, d.dy - (e.dy - b.dy) / 6, d.dx, d.dy);
      }
      return s;
    }

    Paint pluma(double a, double ancho, double borroso, [Color k = const Color(0xff5a2a1c)]) => Paint()
      ..color = k.withValues(alpha: a.clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = ancho
      ..strokeCap = StrokeCap.round
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, borroso);
    c
      ..save()
      ..clipRect(zona)
      ..drawRect(zona, Paint()..color = const Color(0xfff0eae7));
    _volumen(c, q);
    for (final l in const [-1.0, 1.0]) {
      final pecho = linea([q(l * .006, .350), q(l * .040, .334), q(l * .090, .334), q(l * .135, .352), q(l * .160, .395)]);
      c
        ..drawPath(pecho, pluma(.34 * m, 15, 10))
        ..drawPath(pecho, pluma(.16 * m, 4.5, 3))
        ..drawPath(linea([q(l * .010, .478), q(l * .060, .484), q(l * .120, .474)]), pluma(.30, 5, 3.5))
        // Serratos y oblicuos.
        ..drawPath(linea([q(l * .070, .300), q(l * .066, .22), q(l * .060, .15)]), pluma(.20 * m * fino, 13, 9));
      for (var i = 0; i < 4; i++) {
        c.drawPath(linea([q(l * .145, .325 - i * .030), q(l * .115, .302 - i * .030)]), pluma(.17 * m * fino, 8, 6));
      }
      // Pezones.
      final z = q(l * .082, .362);
      c
        ..drawOval(
          Rect.fromCenter(center: z, width: 17, height: 13),
          Paint()
            ..color = const Color(0x99713a30)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
        )
        ..drawCircle(z, 2.4, Paint()..color = const Color(0x885a2820));
      // Espalda.
      c
        ..drawPath(linea([atras(l * .030, .455), atras(l * .060, .37), atras(l * .120, .345), atras(l * .150, .39)]), pluma(.32 * m, 11, 7))
        ..drawPath(linea([atras(l * .150, .34), atras(l * .100, .25), atras(l * .050, .16)]), pluma(.26 * m, 12, 8))
        ..drawPath(linea([atras(l * .014, .40), atras(l * .020, .28), atras(l * .022, .14)]), pluma(.22 * m, 7, 5));
    }
    final ombligo = q(0, .163);
    c
      ..drawPath(linea([q(0, .455), q(0, .35), q(0, .25), q(0, .18)]), pluma(.20 * m * fino, 10, 7))
      ..drawOval(
        Rect.fromCenter(center: ombligo, width: 9, height: 10),
        Paint()
          ..color = const Color(0xaa4a2218)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      )
      ..drawLine(Offset(1, vTorso(.46) * ladoTorso), Offset(1, vTorso(.12) * ladoTorso), pluma(.20, 16, 9))
      ..drawLine(Offset(ladoTorso - 1, vTorso(.46) * ladoTorso), Offset(ladoTorso - 1, vTorso(.12) * ladoTorso), pluma(.20, 16, 9));
    _poros(c, 900);
    if (p.velloPecho > 0) _velloPecho(c, q);
    c.restore();
  }

  /// El vello del pecho, pelo por pelo: más junto en el medio, ralo hacia los lados, y una rayita que
  /// baja hasta el ombligo.
  void _velloPecho(Canvas c, Offset Function(double x, double y) q) {
    final azar = Random(41);
    void pelo(double x, double y, double largo, double fuerza) {
      final a = q(x, y);
      // Caen hacia abajo y hacia el medio, cada uno un poco a su manera.
      final giro = pi / 2 + x.sign * .55 * (x.abs() / .09).clamp(0, 1) + (azar.nextDouble() - .5) * 1.3;
      final d = Offset(cos(giro), sin(giro)) * largo, curva = Offset(-d.dy, d.dx) * (azar.nextDouble() - .5) * .7;
      c.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(a.dx + d.dx * .5 + curva.dx, a.dy + d.dy * .5 + curva.dy, a.dx + d.dx, a.dy + d.dy),
        Paint()
          ..color = const Color(0xff1c1310).withValues(alpha: fuerza)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .7 + azar.nextDouble() * .5
          ..strokeCap = StrokeCap.round,
      );
    }

    final cuantos = (520 * p.velloPecho).round();
    for (var i = 0, n = 0; i < 9000 && n < cuantos; i++) {
      final x = (azar.nextDouble() * 2 - 1) * .115, y = .335 + azar.nextDouble() * .125;
      final junto = exp(-pow(x / .045, 2) - pow((y - .400) / .040, 2));
      if (azar.nextDouble() > junto) continue;
      n++;
      pelo(x, y, 5 + azar.nextDouble() * 6, .40 + .35 * azar.nextDouble());
    }
    for (var i = 0; i < 70 * p.velloPecho; i++) {
      pelo((azar.nextDouble() - .5) * .014, .175 + azar.nextDouble() * .165, 4 + azar.nextDouble() * 4, .28 + .25 * azar.nextDouble());
    }
  }

  /// La luz y la sombra de los músculos del frente. Cada cuadro del abdomen es un bulto: claro
  /// arriba, oscuro donde da la vuelta abajo, y ninguno igual al otro. En el de contextura llena
  /// apenas se adivinan bajo la piel.
  void _volumen(Canvas c, Offset Function(double x, double y) q) {
    final fuerza = (.30 + .75 * p.musculo) * (1 - .66 * p.lleno);
    void mancha(double x, double y, double ancho, double alto, Color k, double f, double borroso) {
      final a = q(x - ancho / 2, y + alto / 2), b = q(x + ancho / 2, y - alto / 2);
      c.drawOval(
        Rect.fromPoints(a, b),
        Paint()
          ..color = k.withValues(alpha: f.clamp(0.0, 1.0))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, borroso),
      );
    }

    const luz = Color(0xffffffff), sombra = Color(0xff6a3826);
    for (final l in const [-1.0, 1.0]) {
      mancha(l * .078, .392, .085, .060, luz, .80, 15); // El pecho.
      mancha(l * .070, .448, .100, .020, luz, .45, 8);
      final d = l * .0025;
      for (final (y, h, w) in const [(.287, .036, .046), (.238, .040, .050), (.188, .040, .048)]) {
        mancha(l * .033, y + d - h * .52, w * 1.08, h * .42, sombra, .46 * fuerza, 5.5);
        mancha(l * .033 + l * w * .50, y + d - h * .10, .012, h * .9, sombra, .26 * fuerza, 6);
        mancha(l * .031, y + d + h * .06, w * .66, h * .56, luz, .95 * fuerza + .05, 6);
      }
      mancha(l * .026, .140, .040, .045, luz, .40 * fuerza, 9);
      // La V de la cintura.
      mancha(l * .100, .146, .030, .050, sombra, .22 * fuerza, 9);
    }
    if (p.lleno > 0) {
      // La barriga: una sola curva, clara en lo alto y en sombra al llegar a la faja.
      mancha(0, .205, .170, .090, luz, .55 * p.lleno, 20);
      mancha(0, .128, .230, .022, sombra, .30 * p.lleno, 9);
    }
  }

  /// Piel de cerca: poros, pecas y un jaspeado muy suave.
  void _poros(Canvas c, int cuantos) {
    final azar = Random(7 + n);
    for (var i = 0; i < 46; i++) {
      c.drawCircle(
        Offset(azar.nextDouble() * ladoTorso, azar.nextDouble() * ladoTorso),
        14 + azar.nextDouble() * 26,
        Paint()
          ..color = (i.isEven ? const Color(0xffb4503a) : const Color(0xffffffff)).withValues(alpha: .055)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
    }
    for (var i = 0; i < cuantos; i++) {
      c.drawCircle(Offset(azar.nextDouble() * ladoTorso, azar.nextDouble() * ladoTorso), .5 + azar.nextDouble() * .6, Paint()..color = const Color(0xff6a3322).withValues(alpha: .08 + azar.nextDouble() * .14));
    }
  }

  /// El brazo extendido: a lo ancho da la vuelta (al centro, el lado de afuera; un cuarto antes, el
  /// bíceps; un cuarto después, el tríceps) y a lo alto va del hombro a la muñeca.
  void pintarBrazo(Canvas c) {
    if (p.mujer) return pintarManga(c);
    const l = ladoTorso, sombra = Color(0xff5a2a1c);
    final m = .40 + .75 * p.musculo;
    Offset q(double a, double t) => Offset((.5 + a / (2 * pi)) * l, vBrazo(t) * l);
    Path linea(List<(double, double)> p) {
      final o = [for (final (a, t) in p) q(a, t)], s = Path()..moveTo(o.first.dx, o.first.dy);
      for (var i = 0; i < o.length - 1; i++) {
        final a = o[max(0, i - 1)], b = o[i], d = o[i + 1], e = o[min(o.length - 1, i + 2)];
        s.cubicTo(b.dx + (d.dx - a.dx) / 6, b.dy + (d.dy - a.dy) / 6, d.dx - (e.dx - b.dx) / 6, d.dy - (e.dy - b.dy) / 6, d.dx, d.dy);
      }
      return s;
    }

    void raya(List<(double, double)> p, double a, double ancho, double borroso, [Color k = sombra]) => c.drawPath(
      linea(p),
      Paint()
        ..color = k.withValues(alpha: a.clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = ancho
        ..strokeCap = StrokeCap.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, borroso),
    );
    void mancha(double a, double t, double w, double h, double f, Color k, double borroso) => c.drawOval(
      Rect.fromCenter(center: q(a, t), width: w, height: h),
      Paint()
        ..color = k.withValues(alpha: f.clamp(0.0, 1.0))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, borroso),
    );

    c
      ..save()
      ..clipRect(const Rect.fromLTWH(0, 0, l, l))
      ..drawRect(const Rect.fromLTWH(0, 0, l, l), Paint()..color = const Color(0xfff0eae7));
    // Los músculos, más claros en lo alto.
    const claro = Color(0xffffffff);
    mancha(.0, .12, 130, 70, .75, claro, 18);
    mancha(-1.55, .58, 62, 84, .85, claro, 15);
    mancha(1.15, .44, 58, 84, .75, claro, 15);
    mancha(-.45, 1.20, 60, 74, .70, claro, 14);
    mancha(-2.75, 1.26, 50, 70, .55, claro, 14);
    // El borde del deltoides (una V que termina por fuera) y los surcos.
    for (final (f, w, b) in const [(.34, 11.0, 6.0), (.38, 3.2, 1.8)]) {
      // El borde del hombro se funde: nada de líneas marcadas.
      raya(const [(-1.45, .16), (-.95, .30), (-.40, .42)], f * m * .42, w * 1.5, b * 1.7);
      raya(const [(1.45, .18), (.95, .31), (.40, .42)], f * m * .42, w * 1.5, b * 1.7);
      raya(const [(-.10, .50), (-.12, .66), (-.22, .82), (-.42, .95)], f * m * 1.1, w, b);
      raya(const [(-3.02, .34), (-2.95, .58), (-2.80, .82)], f * m, w, b);
      raya(const [(1.70, .34), (1.62, .52), (1.50, .68)], f * m * .75, w * .8, b);
      raya(const [(.30, 1.04), (.34, 1.22), (.20, 1.48)], f * m * .9, w * .8, b);
      raya(const [(-1.25, 1.02), (-1.35, 1.24), (-1.15, 1.55)], f * m * .75, w * .8, b);
    }
    // Estrías del hombro y del tríceps.
    for (var i = 0; i < 5; i++) {
      raya([(-.62 + i * .30, .02), (-.36 + i * .18, .30)], .10 * m, 2.2, 1.8);
      raya([(.95 + i * .13, .36), (1.10 + i * .11, .60)], .08 * m, 2.0, 1.6);
    }
    // El codo y el pliegue de adentro.
    mancha(1.57, 1.0, 44, 24, .30, const Color(0xff8a3a2a), 7);
    raya(const [(1.20, .965), (1.57, .95), (1.95, .965)], .30, 1.8, 1.0);
    raya(const [(1.25, 1.03), (1.57, 1.05), (1.90, 1.03)], .24, 1.6, 1.0);
    raya(const [(-2.15, .965), (-1.57, .985), (-.95, .955)], .36, 2.2, 1.1);
    raya(const [(-2.00, 1.005), (-1.57, 1.015), (-1.15, 1.0)], .20, 1.6, 1.0);
    // Venas: una sombra al lado y el filo claro encima.
    for (final v in const [
      [(-1.02, .40), (-.98, .60), (-1.12, .80), (-1.02, .98), (-1.22, 1.16), (-1.02, 1.36), (-1.10, 1.62), (-.95, 1.84)],
      [(-1.12, .80), (-1.55, .94), (-1.92, 1.10), (-1.85, 1.34), (-2.02, 1.60)],
      [(-.20, 1.30), (-.02, 1.46), (-.12, 1.64), (.10, 1.84)],
      [(-1.02, 1.36), (-.60, 1.50), (-.12, 1.64)],
    ]) {
      raya([for (final (a, t) in v) (a + .030, t + .004)], .26 * m, 3.4, 1.5, const Color(0xff4a3038));
      raya(v, .42 * m, 1.7, .7, claro);
    }
    // Vello del antebrazo.
    final azar = Random(21 + n);
    for (var i = 0; i < 520; i++) {
      final t = 1.12 + azar.nextDouble() * .78, a = (azar.nextDouble() + azar.nextDouble() - 1) * 1.5 + .25, o = q(a, t);
      c.drawLine(o, o + Offset(1.4 + azar.nextDouble() * 2.5, 3 + azar.nextDouble() * 4), Paint()
        ..color = const Color(0xff2a1a14).withValues(alpha: .10 + .16 * azar.nextDouble())
        ..strokeWidth = .7);
    }
    // La axila y donde entra el guante.
    c.drawRect(Rect.fromLTWH(0, vBrazo(1.62) * l, l, l), Paint()..shader = Gradient.linear(Offset(0, vBrazo(1.62) * l), Offset(0, vBrazo(1.80) * l), const [Color(0x005a2a1c), Color(0x425a2a1c)]));
    _poros(c, 900);
    c.restore();
  }
}

/// Las caras, el torso y los brazos de un boxeador. Es un dibujo muy pesado: se hace en la
/// computadora (herramientas/hornear_boxeo_test.dart), nunca en el teléfono.
Future<Image> pintarPiel(CuerpoBoxeador b) async {
  final rec = PictureRecorder(), c = Canvas(rec)..translate(0, -16);
  for (final g in Gesto.values) {
    final o = origenCara(0, g);
    c
      ..save()
      ..translate(o.dx, o.dy);
    b.forma.pintar(c, Color(b.p.piel), g);
    c.restore();
  }
  final o = origenTorso(0);
  c
    ..save()
    ..translate(o.dx, o.dy);
  b.pintarTorso(c);
  c
    ..restore()
    ..save()
    ..translate(o.dx, o.dy + ladoTorso);
  b.pintarBrazo(c);
  c.restore();
  final pic = rec.endRecording(), im = await pic.toImage(anchoAtlas.toInt(), altoCara.toInt() * 2);
  pic.dispose();
  return im;
}

/// Las muecas de la cara y las tres zonas del cuerpo que se marcan.
final totalMuecas = Mueca.values.length + 5;

/// Después de las marcas del cuerpo, el morado y la hinchazón de una lesión: el brazo derecho y la pierna
/// izquierda (los mismos que cuelgan y cojean en animacion.dart).
final moldeBrazoMalo = Mueca.values.length + 3, moldePiernaMala = moldeBrazoMalo + 1;

/// Cómo está puesto el cuerpo en este momento. Las posiciones van en los ejes del boxeador
/// (x: su derecha, z: su frente), en metros de una persona de 1,75 (se escalan solas), menos las
/// manos, que van en metros reales.
class Postura {
  double x = 0, z = 0, giro = 0;

  /// Cuánto baja la cadera, cuánto se corre a los lados y cuánto se inclina el pecho.
  double agacha = .05, corre = 0, frente = .16, lado = 0;

  /// Giro de los hombros (positivo: el izquierdo adelante).
  double torsion = .55;

  /// Giro de la cadera: aparte, para que la cintura se enrosque (null: acompaña a los hombros).
  double? cintura;
  double cabezaBaja = .10, cabezaGiro = 0, cabezaLado = 0;
  V3 manoI = V3.cero, manoD = V3.cero;

  /// Hacia dónde apunta cada codo.
  V3 codoI = const V3(-.5, -1, -.1), codoD = const V3(.5, -1, -.1);
  V3 pieI = const V3(-.11, 0, .18), pieD = const V3(.13, 0, -.18);
  double taconD = .25;

  /// La patada: cuánto manda (0..1) y con qué pierna; hacia dónde apunta la rodilla, cuánto se estira
  /// la punta del pie (rad) y cuánto pivotea el pie de apoyo.
  double pata = 0, punta = 0, pivote = 0;
  bool pataIzq = false;

  /// La cadera al patear: cuánto se va hacia adelante y cuánto sube y se adelanta el lado de esa
  /// pierna (m). [taconI]: lo que se levanta el talón del pie de adelante cuando es el de apoyo.
  double empuja = 0, abreCadera = 0, taconI = 0;

  /// Cuánto se echa atrás el tronco desde la cadera, lejos del rival, mire hacia donde mire el pecho (rad).
  double echa = 0;
  V3 rodilla = V3.arriba;

  /// Al patear, los brazos cuelgan del pecho, que gira y se inclina mucho: cuánto (0..1), dónde va la
  /// mano desde el hombro (en los ejes del pecho, m) y hacia dónde el codo.
  double sueltaI = 0, sueltaD = 0;
  V3 brazoI = V3.cero, brazoD = V3.cero, poloI = V3.cero, poloD = V3.cero;

  /// 0: de pie; 1: tendido de espaldas en la lona.
  double caida = 0;

  /// Cuánto se va la punta de la trenza hacia su derecha y hacia adelante (m).
  double trenzaX = 0, trenzaZ = 0;
  Gesto gesto = Gesto.normal;

  /// Cuánto pesa cada [Mueca], y después los moretones del cuerpo (costillas D e I, estómago).
  final muecas = List<double>.filled(totalMuecas, 0);
}

/// Dónde quedan el codo y la mano (si no llega, se queda corta).
(V3 codo, V3 mano) _dosHuesos(V3 a, V3 b, double l1, double l2, V3 polo) {
  var d = b - a;
  final largo = d.largo, tope = (l1 + l2) * .995;
  if (largo > tope) d = d * (tope / largo);
  final dist = max(d.largo, (l1 - l2).abs() + .02);
  final u = d.unidad;
  final k = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist);
  final h = sqrt(max(0, l1 * l1 - k * k));
  final v = (polo - u * polo.punto(u)).unidad;
  return (a + u * k + v * h, a + u * dist);
}

void _miembro(List<Marco> m, int base, List<(double, double, double)> filas, V3 a, V3 b, V3 c, V3 polo) {
  final d1 = (b - a).unidad, d2 = (c - b).unidad;
  for (var i = 0; i < filas.length; i++) {
    final t = filas[i].$1;
    final p = t < 1 ? a + (b - a) * t : b + (c - b) * (t - 1);
    // En la articulación el eje va girando poco a poco.
    final f = suave(.72, 1.28, t);
    m[base + i] = Marco.eje(p, V3.mezcla(d1, d2, f), polo);
  }
}

/// Los marcos de todo el cuerpo para [q]. Devuelve la lista que usa la malla.
List<Marco> esqueleto(CuerpoBoxeador b, Postura q) {
  final s = b.s, m = List<Marco>.filled(totalMarcos, Marco.base);
  final cadera = V3(q.corre * .6, .92 - q.agacha, -.01 + q.empuja);
  // La columna: cada fila se inclina y gira un poco más que la de abajo.
  final cintura = q.cintura ?? q.torsion * .55;
  var nuca = Marco.base;
  var pos = cadera + V3(0, _yTorso.first, 0);
  for (var i = 0; i <= filasTorso; i++) {
    final y = i < filasTorso ? _yTorso[i] : .610, t = suave(.0, .40, y);
    final giro = cintura + (q.torsion - cintura) * suave(-.02, .34, y);
    // Arriba el cuello se endereza para mirar al frente.
    final c = suave(.47, .60, y);
    // El encorvado dobla la parte alta de la espalda y echa el cuello adelante.
    final frente = q.frente * t * (1 - .35 * c) + b.p.joroba * (suave(.22, .46, y) - .25 * c), lado = q.lado * t * (1 - .4 * c);
    var f = Marco.giro(pos, giro * (1 - .75 * c), frente, lado);
    final atras = q.echa == 0 ? null : Marco.giro(V3.cero, 0, -q.echa * (.30 + .70 * t) * (1 - .35 * c));
    if (atras != null) f = Marco(atras.vector(f.ex), atras.vector(f.ey), atras.vector(f.ez), pos);
    if (i == filasTorso) {
      nuca = Marco(f.ex, f.ey, f.ez, f.o * s);
      break;
    }
    m[i] = f;
    final g = Marco.giro(V3.cero, 0, frente, lado), sube = (i + 1 < filasTorso ? _yTorso[i + 1] : .610) - y;
    pos = pos + (atras == null ? g.ey : atras.vector(g.ey)) * sube + V3(q.corre * .4 * sube / .6, 0, 0);
  }
  for (var i = 0; i < filasTorso; i++) {
    m[i] = Marco(m[i].ex, m[i].ey, m[i].ez, m[i].o * s);
  }
  for (var j = 0; j < filasEspalda; j++) {
    m[mEspalda + j] = m[_filaEspalda + j];
  }
  for (var j = 0; j < filasVientre; j++) {
    m[mVientre + j] = m[_filaVientre + j];
  }
  // Cabeza: gira sobre la punta del cuello, no sobre su propio centro.
  final gira = Marco.giro(V3.cero, q.cabezaGiro, q.cabezaBaja, q.lado * .35 + q.cabezaLado);
  // Una cabeza alta sube un poco: si se come el cuello, la piel se pliega en la unión.
  final hondo = -FormaCabeza.corte * b.p.rostro.alto * b.escalaCabeza, alza = max(_altoCuello * s, hondo - .025);
  final cabeza = m[mSangre] = m[mOreja] = m[mCabeza] = Marco(gira.ex, gira.ey, gira.ez, nuca.o + gira.ey * alza + gira.ez * _cuelloAdelante);
  m[mBanda] = m[mCabezal] = cabeza;
  // La mentonera baja con la quijada, que gira junto a la oreja.
  final abre = .28 * q.muecas[Mueca.boca.index].clamp(0.0, 1.1), hy = -.022 * b.p.rostro.alto * b.escalaCabeza, hz = .005 * b.escalaCabeza;
  final jy = cabeza.ey * cos(abre) + cabeza.ez * sin(abre), jz = cabeza.ez * cos(abre) - cabeza.ey * sin(abre);
  m[mMentonera] = Marco(cabeza.ex, jy, jz, cabeza.punto(V3(0, hy, hz)) - jy * hy - jz * hz);
  // El cuello: una curva que sale derecha del torso y entra derecha en la cabeza.
  final t0 = m[filasTorso - 1], fin = cabeza.punto(V3(0, -hondo, 0));
  // Entre las dos puntas va casi derecho: muy curvo parece de goma.
  final recto = (fin - t0.o).unidad, tira = (fin - t0.o).largo * .8;
  final sale = V3.mezcla(t0.ey, recto, .55).unidad, entra = V3.mezcla(cabeza.ey, recto, .45).unidad;
  for (var i = 0; i < anillosCuello; i++) {
    final t = _cuello[i].$1, t2 = t * t, t3 = t2 * t, k = suave(0, 1, t);
    final o = t0.o * (2 * t3 - 3 * t2 + 1) + sale * (tira * (t3 - 2 * t2 + t)) + fin * (3 * t2 - 2 * t3) + entra * (tira * (t3 - t2));
    m[mCuello + i] = Marco.eje(o, V3.mezcla(t0.ez, cabeza.ez, k), V3.mezcla(t0.ey, cabeza.ey, k));
  }
  if (b.p.rostro.trenza) _colgarTrenza(b, m, q, cabeza);
  // Brazos.
  final hombros = m[_mHombros];
  for (final l in const [0, 1]) {
    final sg = l == 0 ? -1.0 : 1.0;
    final h = hombros.punto(V3(sg * .170 * b.p.cuerpo * s, -.006, -.004));
    var mano = l == 0 ? q.manoI : q.manoD, codo = l == 0 ? q.codoI : q.codoD;
    final suelta = l == 0 ? q.sueltaI : q.sueltaD;
    if (suelta > 0) {
      // De la guardia a su sitio da la vuelta por fuera: por el camino corto pasaría pegada al hombro y
      // el codo saltaría.
      final hasta = h + hombros.vector(l == 0 ? q.brazoI : q.brazoD) * s, vuelta = hombros.vector(V3(sg * .16, -.10, .20)) * (s * sin(suelta * pi));
      mano = V3.mezcla(mano, hasta, suelta) + vuelta;
      codo = V3.mezcla(codo, hombros.vector(l == 0 ? q.poloI : q.poloD), suelta);
    }
    _ponerBrazo(b, m, l, h, mano, codo);
    // Estas filas las acomoda estirarHombros, en los ejes de los hombros.
    for (var f = 0; f < CuerpoBoxeador._filaBrazo; f++) {
      m[(l == 0 ? mBrazoI : mBrazoD) + f] = hombros;
    }
  }
  // Piernas.
  final pelvis = m[mPelvis];
  m[mGluteo] = pelvis;
  for (final l in const [0, 1]) {
    final sg = l == 0 ? -1.0 : 1.0, izq = l == 0;
    final abre = izq == q.pataIzq ? q.abreCadera : 0.0;
    final h = pelvis.punto(V3(sg * .088 * s, -.035 * s, 0)) + V3(0, abre * .8, abre) * s;
    final pie = izq ? q.pieI : q.pieD;
    final tacon = izq ? q.taconI : q.taconD;
    final patea = izq == q.pataIzq ? q.pata : 0.0;
    final giroPie = (izq ? .18 : .85) + (izq == q.pataIzq ? 0 : q.pivote);
    var tobillo = V3(pie.x * s, (pie.y + .088 + tacon * .06) * s, pie.z * s);
    if (patea > 0) {
      // La rodilla no se dobla más de lo que da: el pie recogido no llega a la cadera.
      final d = tobillo - h, corto = .58 * s;
      if (d.largo < corto) tobillo = h + d.unidad * corto;
    }
    // La rodilla de atrás no sigue del todo al pie, que va abierto: mira más hacia el rival. Si no, con la
    // rodilla doblada se sale hacia el costado y, vista de frente o de espaldas, la pierna parece volteada.
    final giroRodilla = giroPie - (izq ? 0 : .65);
    var polo = V3(sin(giroRodilla) * .9 + sg * .12, .1, cos(giroRodilla));
    if (patea > 0) polo = V3.mezcla(polo, q.rodilla, patea);
    final (rodilla, fin) = _dosHuesos(h, tobillo, .435 * s, .425 * s, polo);
    // Hacia donde apunta la rodilla, de través a la pierna: con [polo] a secas, una pierna muy doblada
    // se torcía media vuelta en la rodilla y se veía cortada.
    final eje = (fin - h).unidad, dobla = (polo - eje * polo.punto(eje)).unidad;
    _miembro(m, izq ? mPiernaI : mPiernaD, b.pierna, h, rodilla, fin, dobla);
    if (patea > 0) {
      // Con el muslo arriba, la pata del short sale de la cadera hacia abajo y se va doblando: si no,
      // queda como un tubo cortado.
      final muslo = rodilla - h, largo = muslo.largo, sigue = muslo.unidad, cae = pelvis.ey * -1;
      for (final (f, k) in const [(0, .62), (1, .40), (2, .12)]) {
        final d = V3.mezcla(sigue, cae, k * patea).unidad;
        m[(izq ? mPiernaI : mPiernaD) + f] = Marco.eje(h + d * (b.pierna[f].$1 * largo), d, dobla);
      }
    }
    var bota = Marco.giro(fin, giroPie, tacon);
    if (patea > 0) {
      // En el aire el pie va con la canilla: [d] a lo largo y [f] hacia adelante.
      final d = (fin - rodilla).unidad, f = (dobla - d * dobla.punto(d)).unidad, c = cos(q.punta), v = sin(q.punta);
      bota = Marco.eje(fin, V3.mezcla(bota.ez, f * c + d * v, patea), V3.mezcla(bota.ey, f * v - d * c, patea));
    }
    m[izq ? mPieI : mPieD] = bota;
  }
  // Al mundo (y, si cae, todo el cuerpo rueda hacia atrás sobre los talones).
  final raiz = Marco.giro(V3(q.x, 0, q.z), q.giro);
  final c = q.caida;
  final rueda = c <= 0 ? null : Marco.giro(V3(0, .13 * c, -.10 * c), 0, -1.50 * c, .05 * c);
  for (var i = 0; i < totalMarcos; i++) {
    m[i] = (rueda == null ? m[i] : m[i].dentroDe(rueda)).dentroDe(raiz);
  }
  return m;
}

/// Cuánto mide la trenza, del nudo a la liga (m, en una persona de 1,75).
const _largoTrenza = .42, _largoCola = .50;

/// La trenza sale del nudo de atrás, pasa sobre el hombro y cae por delante del pecho, del lado que
/// ve la cámara (el derecho en el jugador, el izquierdo en el rival).
void _colgarTrenza(CuerpoBoxeador b, List<Marco> m, Postura q, Marco cabeza) {
  final s = b.s, l = b.n == 0 ? 1.0 : -1.0, e = b.escalaCabeza, alto = b.p.rostro.alto;
  V3 pecho(int fila, double x, double z, [double y = 0]) => m[fila].punto(V3(l * x, y, z) * s);
  final cola = b.p.rostro.cola, g = b.p.cuerpo, largoTrenza = b.largoTrenza;
  final paso = cola ? [
    cabeza.punto(b.forma.nudoCola * e),
    cabeza.punto((b.forma.nudoCola + V3(l * .002, .004, -.030)) * e),
    cabeza.punto((b.forma.nudoCola + V3(l * .005, -.050, -.048)) * e),
    cabeza.punto((b.forma.nudoCola + V3(l * .008, -.115, -.044)) * e),
    pecho(_mHombros, .012, -.150 * g, .010),
    pecho(19, .014, -.154 * g),
    pecho(17, .014, -.152 * g),
    pecho(15, .012, -.144 * g),
    pecho(13, .010, -.134 * g),
    pecho(11, .010, -.128 * g),
  ] : [
    cabeza.punto(V3(l * .004, -.014 * alto, -.112) * e),
    cabeza.punto(V3(l * .036, -.062 * alto, -.100) * e),
    cabeza.punto(V3(l * .064, -.112 * alto, -.060) * e),
    pecho(_mHombros, .082, .010, .066),
    pecho(_mHombros, .088, .088, .018),
    pecho(19, .086, .132),
    pecho(17, .082, .142),
    pecho(15, .078, .132),
    pecho(13, .074, .122),
  ];
  // La misma distancia entre nudo y nudo, midiendo sobre la curva.
  final fino = <V3>[];
  for (var i = 0; i < paso.length - 1; i++) {
    final a = paso[max(0, i - 1)], p1 = paso[i], p2 = paso[i + 1], d = paso[min(paso.length - 1, i + 2)];
    for (var k = 0; k < 8; k++) {
      final t = k / 8, t2 = t * t, t3 = t2 * t;
      fino.add((p1 * 2 + (p2 - a) * t + (a * 2 - p1 * 5 + p2 * 4 - d) * t2 + (p1 * 3 - a - p2 * 3 + d) * t3) * .5);
    }
  }
  fino.add(paso.last);
  final tramo = largoTrenza / (nudosTrenza - 1) * s, puntos = [fino.first];
  var falta = tramo;
  for (var i = 1; i < fino.length && puntos.length <= nudosTrenza; i++) {
    var desde = fino[i - 1];
    var queda = (fino[i] - desde).largo;
    while (queda >= falta && puntos.length <= nudosTrenza) {
      desde = desde + (fino[i] - desde).unidad * falta;
      puntos.add(desde);
      queda -= falta;
      falta = tramo;
    }
    falta -= queda;
  }
  while (puntos.length <= nudosTrenza) {
    puntos.add(puntos.last + (puntos.last - puntos[puntos.length - 2]).unidad * tramo);
  }
  // Se mece: más mientras más cerca de la punta.
  final torso = m[_mHombros];
  for (var i = 0; i < puntos.length; i++) {
    final k = pow(suave(.40, 1, i / nudosTrenza), 1.3) * s;
    puntos[i] = puntos[i] + torso.ex * (q.trenzaX * k) + torso.ez * ((cola ? -1 : 1) * max(0.0, q.trenzaZ) * k);
  }
  for (var i = 0; i < nudosTrenza; i++) {
    final t = i / (nudosTrenza - 1);
    // En la cola cada tramo llega justo donde empieza el otro: lisa como es, los cortes se verían.
    final d = (puntos[i + 1] - puntos[cola ? i : max(0, i - 1)]).unidad;
    // La cara plana mira hacia atrás en la nuca y hacia adelante en el pecho, pasando por fuera.
    final polo = torso.ez * (2 * suave(.15, .65, t) - 1) + torso.ex * (l * 1.2 * sin(pi * suave(0, .8, t))) + torso.ey * .2;
    m[mTrenza + i] = Marco.eje(puntos[i], d, cola ? d.cruz(torso.ex) : polo);
  }
}

/// Un brazo del hombro [h] al guante (su centro en [mano]). La mano es la continuación del
/// antebrazo: la muñeca nunca se quiebra.
void _ponerBrazo(CuerpoBoxeador b, List<Marco> m, int l, V3 h, V3 mano, V3 polo) {
  const puno = .100;
  final s = b.s, sg = l == 0 ? -1.0 : 1.0, l2 = .250 * s;
  final (codo, centro) = _dosHuesos(h, mano, .285 * s, l2 + puno, polo);
  final dir = (centro - codo).unidad, muneca = codo + dir * l2;
  final p = codo - (h + muneca) * .5;
  _miembro(m, l == 0 ? mBrazoI : mBrazoD, _brazo, h, codo, muneca, p.largo < .01 ? polo : p);
  m[l == 0 ? mPulgarI : mPulgarD] = m[l == 0 ? mGuanteI : mGuanteD] = Marco.eje(centro, dir, _dorso(dir, sg));
}

/// Hacia dónde mira el dorso del guante: hacia arriba en los golpes rectos y los ganchos; hacia
/// afuera y adelante con el puño en alto (guardia y uppercut).
V3 _dorso(V3 dir, double sg) {
  final v = dir.y.abs();
  return V3(sg * .55 * v, 1 - v * .92, .70 * v * dir.y.sign);
}

/// Los brazos propios en primera persona: salen de los hombros, justo debajo de la cámara.
List<Marco> brazosPropios(CuerpoBoxeador b, Marco cam, V3 manoI, V3 manoD, V3 codoI, V3 codoD) {
  final m = List<Marco>.filled(totalMarcos, Marco.base);
  for (final l in const [0, 1]) {
    final sg = l == 0 ? -1.0 : 1.0;
    final h = V3(sg * .19, -.27, .02);
    _ponerBrazo(b, m, l, h, l == 0 ? manoI : manoD, l == 0 ? codoI : codoD);
  }
  for (var i = 0; i < totalMarcos; i++) {
    m[i] = m[i].dentroDe(cam);
  }
  return m;
}
