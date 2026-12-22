/// Dibuja la pelea: el público, el cuadrilátero, los boxeadores y los efectos. Dos cámaras: la de
/// la transmisión (los dos de lado, gira con ellos) y la de los ojos del jugador.
library;

import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'animacion.dart';
import 'atuendo.dart';
import 'calle.dart';
import 'combate.dart';
import 'cuerpo.dart';
import 'motor3d.dart';
import 'objetos_dibujo.dart';
import 'pancartas.dart';
import 'peleadores.dart';
import 'pieles.dart';
import 'rostro.dart';

enum Vista { transmision, ojos }

/// Dónde es la pelea: no cambia las reglas. El nombre del valor viaja en línea: no cambiarlo.
enum Escenario {
  estadio('Estadio'),
  calle('Calle Páez'),
  vistaHermosa('Vista Hermosa');

  const Escenario(this.nombre);
  final String nombre;
}

/// Qué se mira del boxeador en su ficha: según lo que se le esté cambiando.
enum Enfoque { busto, cuerpo, piernas, espalda, brazoIzq, brazoDer, piernaIzq, piernaDer, cabeza }

/// El poder que lleva un golpe especial: llamas o descargas, y sus colores (del centro hacia afuera).
class _Poder {
  const _Poder(this.claro, this.medio, this.oscuro, {this.rayos = false});
  final Color claro, medio, oscuro;
  final bool rayos;
}

const _poderVolado = _Poder(Color(0xfffff6c0), Color(0xffffa51e), Color(0xffe2330f));
const _poderLetal = _Poder(Color(0xffffffff), Color(0xffff3b5c), Color(0xff8a0030), rayos: true);
const _poderCombo = {
  Combo.unoDosTres: _Poder(Color(0xfffff1b8), Color(0xffff8a1c), Color(0xffd62a10)),
  Combo.metralleta: _Poder(Color(0xffffffff), Color(0xffffe45a), Color(0xffff9d1e), rayos: true),
  Combo.relampago: _Poder(Color(0xffffffff), Color(0xff8fd4ff), Color(0xff2a6cff), rayos: true),
  Combo.trueno: _Poder(Color(0xffffffff), Color(0xffcfa4ff), Color(0xff7a2cf0), rayos: true),
  Combo.tumbarobles: _Poder(Color(0xfff6ffc0), Color(0xff7be23a), Color(0xff128a2e)),
  Combo.rompecostillas: _Poder(Color(0xffffe6c8), Color(0xffff4f2a), Color(0xffb5121a)),
  Combo.rompehigado: _Poder(Color(0xffe8fff8), Color(0xff34e0b8), Color(0xff0a7f78)),
  Combo.latigo: _Poder(Color(0xffffffff), Color(0xffb8d8e8), Color(0xff3f78a8), rayos: true),
  Combo.zarpazo: _Poder(Color(0xffffeccb), Color(0xffff7a3c), Color(0xff9c2a08)),
  Combo.avalancha: _Poder(Color(0xffffffff), Color(0xff7fe8ff), Color(0xff1a7fc0)),
  Combo.huracan: _Poder(Color(0xffffffff), Color(0xff6dffd0), Color(0xff0a9a6a), rayos: true),
  Combo.derrumbe: _Poder(Color(0xffffe0f0), Color(0xffff5ab0), Color(0xffa0105a)),
};

/// Con qué pega: el guante o la bota.
int _marcoDe(Golpe g) => g.patada ? (g.izquierda ? mPieI : mPieD) : (g.izquierda ? mGuanteI : mGuanteD);

/// Solo llevan poder el volado y el golpe que cierra un combo.
_Poder? _poderDe(Golpe g, Combo? k) => g.letal ? _poderLetal : g.volado ? _poderVolado : _poderCombo[k];

/// Una chispa o una lengua de fuego que suelta el guante.
class _Brasa {
  _Brasa(this.p, this.v, this.vida, this.tam, this.k) : dura = vida;
  V3 p, v;
  double vida;
  final double dura, tam;
  final _Poder k;
}

class _Gota {
  _Gota(this.p, this.v, this.vida);
  V3 p, v;
  double vida;
}

/// Un pedacito de lo que se rompió: salta, cae y se queda un momento en el piso.
class _Astilla {
  _Astilla(this.p, this.v, this.eje, this.vida, this.color);
  V3 p, v;
  final V3 eje;
  double vida;
  final Color color;
}

class _Destello {
  _Destello(this.p, this.fuerza, this.resultado, {this.guante, this.poder});

  /// El golpe venía con poder: el choque lleva su color, una onda y, si es de rayos, descargas.
  final _Poder? poder;
  V3 p;

  /// En el volado, las chispas salen de donde está el guante: quién pega, a quién, y con cuál mano.
  final (Boxeador, Boxeador, int)? guante;
  final double fuerza;
  final Resultado resultado;
  double t = 0;
}

class PintorBoxeo {
  PintorBoxeo._(this.yo, this.rival, this._atlas, this._publico, this._lona, this._escala, this._pieles, [this._pancartas, this._calle, this.tercero]) : _animYo = Animador(yo), _animRival = Animador(rival), _animTercero = tercero == null ? null : Animador(tercero) {
    _pAtlas = _pincel(_atlas, 1 / _escala);
    _pPublico = _pincel(_publico);
    _pLona = _pincel(_lona);
  }

  /// [otro]: en la pelea de tres, el segundo rival, con [suRopa2].
  static Future<PintorBoxeo> crear(Peleador mio, Peleador suyo, {Atuendo miRopa = const Atuendo(0, 0), Atuendo suRopa = const Atuendo(1, 1), bool soloRetrato = false, Escenario escenario = Escenario.estadio, Peleador? otro, Atuendo suRopa2 = const Atuendo(2, 2)}) async {
    // En la transmisión, del jugador se ve el costado derecho, y del rival, el izquierdo.
    final (a, b) = await (_cuerpo(mio, 0, soloRetrato ? miRopa : miRopa.deLado(false)), _cuerpo(suyo, 1, soloRetrato ? suRopa : suRopa.deLado(true))).wait;
    final c = otro == null ? null : await _cuerpo(otro, 2, suRopa2.deLado(true));
    // Las fichas se ven pequeñas: con la mitad del detalle basta, y sin estadio. Con tres, el atlas es
    // más alto: un poco menos de detalle, para no pasar de lo que aguanta cualquier teléfono.
    final p = await Pieles.armar([a, b, ?c], escala: soloRetrato ? .5 : (c == null ? 1 : .79)), im = await p.imagen();
    if (soloRetrato) return PintorBoxeo._(a, b, im, await _nada(), await _nada(), p.escala, p);
    final plano = switch (escenario) {
      Escenario.estadio => null,
      Escenario.calle => planoPaez,
      Escenario.vistaHermosa => planoVista,
    };
    if (plano != null) return PintorBoxeo._(a, b, im, await _nada(), await _nada(), p.escala, null, null, await Calle.abrir(plano), c);
    return PintorBoxeo._(a, b, im, await abrirImagen('publico'), await abrirImagen('lona'), p.escala, null, await Pancartas.crear(mio, suyo), null, c);
  }

  /// Armar un cuerpo tarda: se hace aparte, para que la pantalla no se quede congelada mientras tanto.
  static Future<CuerpoBoxeador> _cuerpo(Peleador p, int n, Atuendo ropa) => Isolate.run(() => CuerpoBoxeador(p, n, ropa));

  static Future<Image> _nada() async {
    final rec = PictureRecorder();
    Canvas(rec).drawColor(const Color(0xff000000), BlendMode.src);
    final p = rec.endRecording(), im = await p.toImage(1, 1);
    p.dispose();
    return im;
  }

  final CuerpoBoxeador yo, rival;

  /// En la pelea de tres, el segundo rival (null: la de dos).
  final CuerpoBoxeador? tercero;

  /// Píxeles de verdad por cada punto del atlas.
  final double _escala;

  /// Para cambiar de short (solo en las fichas: en la pelea no hace falta guardarlas).
  final Pieles? _pieles;
  Future<void> _cola = Future.value();
  bool _suelto = false;
  Image _atlas;
  final Image _publico, _lona;
  final Pancartas? _pancartas;

  /// El escenario de la calle (null: el estadio).
  final Calle? _calle;
  late Paint _pAtlas;
  late final Paint _pPublico, _pLona;
  final Animador _animYo, _animRival;
  final Animador? _animTercero;
  final _escena = Escena();
  final camara = Camara();
  final _azar = Random(3);

  Vista vista = Vista.transmision;
  double _t = 0, _sacude = 0, _golpeado = 0, _giroCam = 0, _distCam = 3, _cerca = 0, _empuje = 0, _quieto = 0, _parejo = 0;
  bool _primera = true;
  V3 _medio = V3.cero;
  /// El fogonazo blanco de un volado que entra limpio.
  double _fogonazo = 0;
  final _gotas = <_Gota>[];
  final _destellos = <_Destello>[];
  List<Marco>? _mYo, _mRival, _mTercero;

  /// La pelea del último cuadro: para saber de quién son los marcos de un suceso.
  Combate? _c;

  /// Los marcos de [b] en el último cuadro.
  List<Marco>? _marcosDe(Boxeador? b) {
    final c = _c;
    if (c == null || b == null) return null;
    if (identical(b, c.yo)) return _mYo;
    if (identical(b, c.rival)) return _mRival;
    return c.trio && identical(b, c.otros[1]) ? _mTercero : null;
  }

  /// Cuántos vértices llevó el último cuadro (para las pruebas).
  int get vertices => _escena.vertices;
  int get verticesCalle => _calle?.vertices ?? 0;

  static Paint _pincel(Image i, [double e = 1]) => Paint()
    ..shader = ImageShader(i, TileMode.clamp, TileMode.clamp, Float64List.fromList([e, 0, 0, 0, 0, e, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]), filterQuality: FilterQuality.medium)
    ..filterQuality = FilterQuality.medium;

  /// Cambia la ropa del boxeador [n] (0 o 1) en las fichas.
  Future<void> vestir(int n, Atuendo a) {
    final b = n == 0 ? yo : rival, p = _pieles;
    final otra = b.atuendo != a;
    b.vestir(a);
    if (!otra || p == null) return Future.value();
    // Uno detrás de otro: manda el último que se tocó.
    return _cola = _cola.then((_) async {
      if (_suelto) return;
      await p.vestir(b);
      final im = await p.imagen();
      if (_suelto) return im.dispose();
      final antes = _atlas;
      _atlas = im;
      _pAtlas = _pincel(im, 1 / _escala);
      antes.dispose();
      if (_mirado == n) {
        // La de cerca también lleva dibujado lo que se puso.
        _mirado = null;
        await acercar(n);
      }
    });
  }

  /// La piel con todo su detalle del que se mira de cerca en las fichas (null: ninguno).
  Image? _piel;
  Paint? _pPiel;
  int? _mirado;

  /// Carga el detalle del boxeador [n] para verle la cara de cerca, o lo suelta (null). Es uno solo a
  /// la vez, para no gastar memoria; mientras abre, se ve el de las fichas.
  Future<void> acercar(int? n) async {
    if (n == _mirado) return;
    _mirado = n;
    _soltarPiel();
    if (n == null) return;
    final b = n == 0 ? yo : rival, im = await abrirImagen('piel_${b.p.id}');
    if (_suelto || _mirado != n) return im.dispose();
    // Como en el atlas: una franja blanca arriba, para lo que no lleva dibujo.
    final rec = PictureRecorder(), lienzo = Canvas(rec)
      ..drawColor(const Color(0xffffffff), BlendMode.src)
      ..drawImage(im, const Offset(0, 16), Paint());
    // Con la camiseta o la ropa de la calle que lleve puesta (como en Pieles.vestir): debajo de la
    // ropa la malla va en blanco, y la piel que se ve lleva aquí su color.
    final ropa = b.atuendo, piel = Paint()
      ..color = b.colorPiel
      ..blendMode = BlendMode.multiply;
    void pielDe(Canvas c) => c.drawRect(const Rect.fromLTWH(0, 0, ladoTorso, ladoTorso), piel);
    final torso = <void Function(Canvas)>[
      if (ropa.tapaTorso) ...[b.p.mujer ? b.pintarPielTorso : pielDe, b.pintarCamisa] else if (b.p.mujer) b.pintarCamiseta,
    ];
    final brazo = <void Function(Canvas)>[
      if (ropa.tapaBrazos) ...[b.p.mujer ? b.pintarPielBrazo : pielDe, b.pintarMangaCamisa] else if (b.p.mujer) ropa.tapaTorso ? b.pintarPielBrazo : b.pintarManga,
    ];
    for (final (o, pintas) in [(origenTorso(0), torso), (origenBrazo(0), brazo)]) {
      for (final pinta in pintas) {
        lienzo
          ..save()
          ..translate(o.dx, o.dy)
          ..clipRect(const Rect.fromLTWH(0, 0, ladoTorso, ladoTorso));
        pinta(lienzo);
        lienzo.restore();
      }
    }
    // Lo que lleva encima, debajo de todo (ver CuerpoBoxeador.pielSola).
    final a = b.atuendo, lleva = b.accesorios != null, g = origenGuante(0).dx;
    if (lleva) {
      for (final (x, pinta) in [(g, pintarGuante), (origenCabezal(0).dx, pintarCabezal)]) {
        lienzo
          ..save()
          ..translate(x, CuerpoBoxeador.altoSuelta);
        pinta(lienzo, a);
        lienzo.restore();
      }
    }
    final pic = rec.endRecording(), lista = await pic.toImage(im.width, im.height + 16 + (lleva ? ladoGuante.toInt() : 0));
    pic.dispose();
    im.dispose();
    if (_suelto || _mirado != n) return lista.dispose();
    _soltarPiel();
    _piel = lista;
    _pPiel = Paint()
      ..shader = ImageShader(lista, TileMode.clamp, TileMode.clamp, Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, n * Pieles.altoPiel, 0, 1]), filterQuality: FilterQuality.medium)
      ..filterQuality = FilterQuality.medium;
  }

  void _soltarPiel() {
    _piel?.dispose();
    _piel = null;
    _pPiel = null;
  }

  void soltar() {
    _suelto = true;
    _soltarPiel();
    _atlas.dispose();
    _publico.dispose();
    _lona.dispose();
    _pancartas?.soltar();
    _calle?.soltar();
  }

  void cambiarVista() {
    vista = vista == Vista.transmision ? Vista.ojos : Vista.transmision;
    _primera = true;
  }

  /// Un golpe que llegó: sacude la cámara, salta el sudor.
  void suceso(Suceso s) {
    if (s.tipo == 'rompe') return _romper(s.objeto!);
    if (s.tipo != 'impacto') return;
    final m = s.quien != null ? _marcosDe(s.quien) : (s.aMi ? _mYo : _mRival);
    if (m == null) return;
    final limpio = s.resultado == Resultado.limpio;
    if (s.resultado == Resultado.esquivado) return;
    if (s.aMi && !limpio) _sacude = min(1, _sacude + .22);
    final p = s.resultado == Resultado.bloqueado ? V3.mezcla(m[mGuanteI].o, m[mGuanteD].o, .5) : (s.cuerpo ? m[mBarriga].punto(const V3(0, 0, .13)) : m[mCabeza].punto(V3(s.golpe!.deLado ? (s.golpe!.izquierda ? .07 : -.07) : 0, -.05, .09)));
    final poder = limpio ? _poderDe(s.golpe!, s.combo) : null;
    final de = s.de ?? _c?.blancoDe(s.quien ?? _c!.yo), a = s.quien ?? _c?.yo;
    _destellos.add(_Destello(p, s.fuerza, s.resultado!, guante: limpio && s.golpe!.volado && de != null && a != null ? (de, a, s.golpe!.izquierda ? mGuanteI : mGuanteD) : null, poder: poder));
    if (poder != null) {
      // El golpe con poder revienta: las brasas saltan para todos lados.
      for (var i = 0; i < 30; i++) {
        final v = V3(_azar.nextDouble() - .5, _azar.nextDouble() - .35, _azar.nextDouble() - .5).unidad * (.9 + 2.4 * _azar.nextDouble());
        _brasas.add(_Brasa(p, v, .28 + .30 * _azar.nextDouble(), .030 + .030 * _azar.nextDouble(), poder));
      }
    }
    if (limpio) {
      final duro = s.fuerza >= golpeFuerte;
      // La pantalla solo tiembla cuando el golpe lo recibe el jugador. Al darlo, la cámara se acerca
      // de golpe. Todos detienen la imagen un instante; los duros, más.
      if (s.aMi) _sacude = min(1.35, _sacude + .42 + .50 * s.fuerza + (duro ? .20 : 0));
      _empuje = min(1, _empuje + .45 * s.fuerza + (duro ? .25 : 0));
      _quieto = s.golpe!.volado ? .26 : (s.golpe!.patada ? .13 : (s.golpe!.armaFuerte || s.golpe == Golpe.lanza ? .17 : (s.golpe!.conArma ? .13 : (duro ? .10 : .045))));
      // Con un objeto, a quien pega también se le sacude un poco.
      if (!s.aMi && (s.golpe!.conArma || s.golpe == Golpe.lanza)) _sacude = min(1, _sacude + .45);
      if (s.golpe!.volado) {
        _empuje = 1;
        _fogonazo = 1;
      }
      if (s.aMi) _golpeado = min(1, _golpeado + .75 * s.fuerza);
      final desde = s.de != null ? _marcosDe(s.de) : (s.aMi ? _mRival : _mYo);
      final d = desde == null ? V3.cero : (p - desde[mCabeza].o).unidad;
      for (var i = 0; i < 7 + 12 * s.fuerza; i++) {
        _gotas.add(_Gota(p + V3(_azar.nextDouble() - .5, _azar.nextDouble() - .5, _azar.nextDouble() - .5) * .09, d * (.4 + _azar.nextDouble()) + V3(_azar.nextDouble() - .5, _azar.nextDouble() * 1.3, _azar.nextDouble() - .5) * 1.6, .35 + _azar.nextDouble() * .3));
      }
    }
  }

  final _astillas = <_Astilla>[];
  void _romper(Objeto o) {
    final metal = o.arma?.metal ?? false;
    for (var i = 0; i < (o.caja ? 34 : 10); i++) {
      V3 azar() => V3(_azar.nextDouble() - .5, _azar.nextDouble() - .5, _azar.nextDouble() - .5);
      final f = .72 + .28 * _azar.nextDouble();
      _astillas.add(_Astilla(
        V3(o.x, o.caja ? .75 : .95, o.z) + azar() * (o.caja ? .40 : .20),
        azar() * 3.4 + const V3(0, 1.3, 0),
        azar().unidad * (o.caja ? .035 + .075 * _azar.nextDouble() : .020 + .030 * _azar.nextDouble()),
        .9 + .8 * _azar.nextDouble(),
        metal ? Color.from(alpha: 1, red: .66 * f, green: .69 * f, blue: .75 * f) : Color.from(alpha: 1, red: .84 * f, green: .60 * f, blue: .34 * f),
      ));
    }
  }

  void cuadro(Combate c, double real) {
    var dt = real;
    if (_quieto > 0) {
      // El instante del impacto: casi congelado.
      _quieto -= real;
      dt = real * .08;
    }
    _t += real;
    _sacude = max(0, _sacude - real * 2.8);
    _empuje = max(0, _empuje - real * 4.5);
    _fogonazo = max(0, _fogonazo - real * 5);
    _golpeado = max(0, _golpeado - dt * 1.7);
    _c = c;
    final fin = c.fase == Fase.fin;
    // Celebra el que ganó (en la de tres, el del primer lugar).
    bool festeja(Boxeador b) => fin && (c.trio ? b.lugar == 1 : (identical(b, c.yo) ? c.resultado == Final.gana : c.resultado == Final.pierde));
    _animYo.cuadro(c.yo, c.blancoDe(c.yo), dt, festeja: festeja(c.yo));
    _animRival.corta = vista == Vista.ojos ? .20 : 0;
    _animRival.cuadro(c.rival, c.blancoDe(c.rival), dt, festeja: festeja(c.rival));
    _mYo = esqueleto(yo, _animYo.q);
    _mRival = esqueleto(rival, _animRival.q);
    _seguir(_estelaYo, _mYo!, c.yo, _animYo);
    _seguir(_estelaRival, _mRival!, c.rival, _animRival);
    _cargados.clear();
    _cargar(c.yo, vista == Vista.ojos ? _mios ?? _mYo! : _mYo!, real);
    _cargar(c.rival, _mRival!, real);
    if ((tercero, _animTercero) case (final t?, final a?) when c.trio) {
      final b = c.otros[1];
      a
        ..corta = vista == Vista.ojos ? .20 : 0
        ..cuadro(b, c.blancoDe(b), dt, festeja: festeja(b));
      _mTercero = esqueleto(t, a.q);
      _seguir(_estelaTercero, _mTercero!, b, a);
      _cargar(b, _mTercero!, real);
    }
    for (final b in _brasas) {
      b
        ..vida -= dt
        ..p = b.p + b.v * dt
        ..v = b.v * (1 - 2.2 * dt) + V3(0, (b.k.rayos ? -3.5 : 1.6) * dt, 0);
    }
    _brasas.removeWhere((b) => b.vida <= 0);
    for (final g in _gotas) {
      g
        ..vida -= dt
        ..p = g.p + g.v * dt
        ..v = g.v + V3(0, -7 * dt, 0);
    }
    _gotas.removeWhere((g) => g.vida <= 0);
    for (final a in _astillas) {
      a.vida -= dt;
      if (a.p.y <= .012 && a.v.y <= 0) continue;
      a
        ..p = a.p + a.v * dt
        ..v = a.v + V3(0, -9 * dt, 0);
      if (a.p.y < .012) a.p = V3(a.p.x, .012, a.p.z);
    }
    _astillas.removeWhere((a) => a.vida <= 0);
    for (final d in _destellos) {
      if (d.guante case (final de, final a, final mano) when d.t < .03) {
        final antes = d.p, md = _marcosDe(de), ma = _marcosDe(a);
        if (md != null && ma != null) d.p = V3.mezcla(md[mano].o, ma[mCabeza].punto(const V3(0, -.05, .06)), .45);
        for (final g in _gotas) {
          g.p = g.p + (d.p - antes);
        }
      }
      d.t += dt;
    }
    _destellos.removeWhere((d) => d.t > .28);
    _moverCamara(c, real);
  }

  /// Los guantes que van cargados de poder en este cuadro (dónde, cuál y con cuánta fuerza), y lo
  /// que van soltando.
  final _cargados = <(V3, _Poder, double)>[];
  final _brasas = <_Brasa>[];
  final _llamas = <_Poder, (Shader, Shader)>{};
  double _debe = 0;

  /// Los brazos propios del último cuadro, con la vista de los ojos.
  List<Marco>? _mios;

  /// El volado, desde que se arma, y el golpe que cierra un combo: el guante arde o echa chispas
  /// hasta que llega. Los demás golpes no llevan nada.
  void _cargar(Boxeador b, List<Marco> m, double dt) {
    final g = b.golpe;
    if (g == null || b.tGolpe > g.impacto + .09) return;
    final k = _poderDe(g, b.combo);
    if (k == null) return;
    final fuerza = g.volado ? .35 + .65 * suave(.03, g.impacto * .75, b.tGolpe) : 1.0;
    // Con la vista de los ojos, los pies salen del cuerpo entero.
    final o = (g.patada && identical(m, _mios) ? _mYo! : m)[_marcoDe(g)].punto(const V3(0, 0, .01));
    _cargados.add((o, k, fuerza));
    _debe += dt * (k.rayos ? 55 : 150) * fuerza;
    for (; _debe >= 1; _debe -= 1) {
      if (_brasas.length > 200) continue;
      final r = V3(_azar.nextDouble() - .5, _azar.nextDouble() - .5, _azar.nextDouble() - .5);
      _brasas.add(
        k.rayos
            ? _Brasa(o + r * .10, r.unidad * (.8 + 1.6 * _azar.nextDouble()), .12 + .16 * _azar.nextDouble(), .012 + .012 * _azar.nextDouble(), k)
            : _Brasa(o + r * .10, V3(r.x * .8, .5 + .9 * _azar.nextDouble(), r.z * .8), .14 + .17 * _azar.nextDouble(), .040 + .034 * _azar.nextDouble(), k),
      );
    }
  }

  /// Una descarga: una línea quebrada que sale de [o] hacia [hacia], de [largo] puntos.
  void _descarga(Canvas c, Offset o, double hacia, double largo, double grueso, _Poder k, double alfa) {
    final d = Offset(cos(hacia), sin(hacia)), n = Offset(-d.dy, d.dx), r = Path()..moveTo(o.dx, o.dy);
    for (var i = 1; i <= 4; i++) {
      final q = o + d * (largo * i / 4) + n * ((_azar.nextDouble() - .5) * largo * .42);
      r.lineTo(q.dx, q.dy);
    }
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..blendMode = BlendMode.plus;
    c
      ..drawPath(
        r,
        p
          ..strokeWidth = grueso * 3.2
          ..color = k.oscuro.withValues(alpha: .55 * alfa),
      )
      ..drawPath(
        r,
        p
          ..strokeWidth = grueso
          ..color = k.claro.withValues(alpha: alfa),
      );
  }

  /// Por dónde acaba de pasar el guante que pega.
  final _estelaYo = <V3>[], _estelaRival = <V3>[], _estelaTercero = <V3>[];
  static void _seguir(List<V3> e, List<Marco> m, Boxeador b, Animador a) {
    final g = b.golpe;
    if (g != null && b.tGolpe > g.impacto * (g.volado ? .60 : .42) && b.tGolpe < g.impacto + (g.volado || g.patada || g.conArma ? .10 : .05)) {
      // Con un arma, lo que deja la estela es la punta.
      final arma = g.conArma ? b.lleva?.arma : null;
      e.add(arma == null ? m[_marcoDe(g)].o : m[mGuanteD].o + Marco.giro(V3.cero, b.giro).vector(a.rumbo) * (puntaDe(arma) * .8));
      if (e.length > 7) e.removeAt(0);
    } else if (e.isNotEmpty) {
      e.removeAt(0);
    }
  }

  static bool _ancha(Boxeador b) => (b.golpe?.patada ?? false) || (b.golpe?.conArma ?? false);

  /// [pata]: lo que pasa es una pierna o un arma, más ancha y más visible.
  void _estela(Canvas c, List<V3> e, int color, bool pata) {
    final p = Paint()..strokeCap = StrokeCap.round;
    for (var i = 1; i < e.length; i++) {
      final a = camara.ver(e[i - 1]), b = camara.ver(e[i]), f = i / e.length;
      if (a == null || b == null) continue;
      p
        ..color = Color.lerp(Color(color), const Color(0xffffffff), .35)!.withValues(alpha: (pata ? .42 : .24) * f * f)
        ..strokeWidth = camara.foco * (pata ? .17 : .105) * (.35 + .65 * f) / b.$3;
      c.drawLine(Offset(a.$1, a.$2), Offset(b.$1, b.$2), p);
    }
  }

  /// Cuánto vibra la pantalla (en partes del alto): solo con golpes fuertes.
  Offset get vibra => Offset(sin(_t * 97) + .5 * sin(_t * 61), sin(_t * 113) + .5 * sin(_t * 47)) * (_sacude * _sacude * .0155);

  // --- Escoger boxeador -----------------------------------------------------------------------

  late final _posan = [for (final b in [yo, rival]) (Animador(b), Boxeador(b.p, 0, 0)..giro = pi - .35, Boxeador(b.p, 0, -1))];

  void pasarRetratos(double dt) {
    _t += dt;
    for (final (n, (a, b, otro)) in _posan.indexed) {
      // Gira y se acerca poco a poco a lo que se quiere ver.
      final meta = _mirada(n, _enfoques[n]), v = _miran[n], k = 1 - exp(-7 * dt);
      v[0] += atan2(sin(meta[0] - v[0]), cos(meta[0] - v[0])) * k;
      for (var i = 1; i < 4; i++) {
        v[i] += (meta[i] - v[i]) * k;
      }
      b.giro = v[0];
      _posar(a, b, otro, dt);
    }
  }

  /// Solo para las capturas: las heridas, vistas de cerca.
  void heridasDeFicha(int n, int cuales) => _posan[n].$2.heridas = cuales;

  final _enfoques = [Enfoque.busto, Enfoque.busto];
  late final _miran = [for (var n = 0; n < 2; n++) _mirada(n, Enfoque.busto)];

  /// Cambia lo que se mira del boxeador [n] en su ficha.
  void enfocar(int n, Enfoque e) => _enfoques[n] = e;

  /// Hacia dónde mira el boxeador, a qué altura va la cámara y cuánto se acerca (según el alto y
  /// según el ancho de la ficha).
  List<double> _mirada(int n, Enfoque e) {
    final p = (n == 0 ? yo : rival).p, busto = p.ojos - .40 + (1.60 - p.ojos) * .12;
    return switch (e) {
      Enfoque.busto => [pi - .35, busto, 2.12, 3.0],
      Enfoque.cuerpo => [pi - .35, p.estatura * .49, 1.12, 3.0],
      Enfoque.piernas => [pi - .50, p.estatura * .21, 2.35, 4.4],
      Enfoque.espalda => [-.22, busto - .04, 2.12, 3.0],
      Enfoque.brazoIzq => [pi + 1.05, busto - .06, 2.5, 3.6],
      Enfoque.brazoDer => [pi - 1.05, busto - .06, 2.5, 3.6],
      Enfoque.piernaIzq => [pi + 1.20, p.estatura * .21, 2.35, 4.4],
      Enfoque.piernaDer => [pi - 1.20, p.estatura * .21, 2.35, 4.4],
      Enfoque.cabeza => [pi - .62, p.ojos - .10 + (1.60 - p.ojos) * .12, 4.1, 5.4],
    };
  }

  /// Para la foto: los puños más abajo, que se vea el rostro.
  static void _posar(Animador a, Boxeador b, Boxeador otro, double dt) {
    a.cuadro(b, otro, dt);
    a.q
      ..manoI = a.q.manoI + const V3(-.05, -.21, 0)
      ..manoD = a.q.manoD + const V3(.05, -.21, .04)
      ..torsion = .35
      ..cabezaBaja = .04
      ..cabezaGiro = .18;
  }

  /// Uno de los dos, de frente y de la cintura para arriba, con la estatura a la vista. [zoom]: de 0
  /// a 1, se acerca al rostro.
  /// [giro]: para verlo de otro lado (en las capturas).
  void retrato(Canvas c, Size t, int n, [double zoom = 0, double giro = 0]) {
    final b = n == 0 ? yo : rival, a = _posan[n].$1, e = _posan[n].$2;
    if (a.q.manoI.y == 0) _posar(a, e, _posan[n].$3, 0);
    if (giro != 0) a.q.giro = e.giro + giro;
    final m = esqueleto(b, a.q), v = _miran[n];
    camara
      ..o = V3.mezcla(V3(0, v[1], -2.6), m[mCabeza].punto(const V3(0, -.015, 0)) + const V3(0, 0, -2.6), zoom)
      ..giro = 0
      ..baja = .02 * (1 - zoom)
      ..lado = 0
      ..cx = t.width / 2
      ..cy = t.height * .52
      ..foco = _entre(min(t.height * v[2], t.width * v[3]), min(t.height * 7.0, t.width * 8.6), zoom)
      ..lista();
    c
      ..save()
      ..clipRect(Offset.zero & t);
    _escena
      ..luz = const V3(-.45, .70, -.90).unidad
      ..contra = const V3(.6, .4, .8).unidad
      ..limpiar();
    final sola = zoom > .6 && _mirado == n && _pPiel != null;
    b.pielSola(sola);
    _agregar(b, m, a, e, bultosDe(b, m, b.n));
    // Ya cerca no se ve el short, que en la piel sola no viene.
    _escena.dibujar(c, sola ? _pPiel! : _pAtlas);
    c.restore();
  }

  static double _entre(double a, double b, double t) => a + (b - a) * t;

  /// Cuánto se abre la cámara porque alguien patea (0..1): que se vean las piernas.
  double _pateando = 0;

  void _moverCamara(Combate c, double dt) {
    final a = c.yo, b = c.blancoDe(c.yo);
    bool patea(Boxeador k) => k.golpe?.patada ?? false;
    final abre = c.todos.any(patea);
    _pateando += ((abre ? 1 : 0) - _pateando) * (1 - exp(-(abre ? 11 : 4) * dt));
    if (vista == Vista.ojos) {
      final m = _mYo![mCabeza];
      // Al patear se echa atrás y mira hacia abajo: así se ve la pierna propia.
      final cae = _animYo.cae, pata = _animYo.q.pata;
      camara
        ..o = V3(a.x, 0, a.z) + (m.o - V3(a.x, 0, a.z)) * 1.0 + m.ez * .03 - V3(sin(a.giro), 0, cos(a.giro)) * (.24 * pata) + V3(0, .05 * (1 - cae) + .10 * cae, 0)
        ..giro = a.giro + _animYo.q.cabezaGiro * .22
        ..baja = cae > 0 ? -.75 * suave(.2, 1, cae) : atan2(a.p.ojos - (b.p.ojos - .20), max(.7, c.distancia)) * .75 + (_animYo.q.cabezaBaja - .12) * .30 + (a.alCuerpo ? .27 : .14) * pata
        ..lado = _animYo.q.lado * .28 + (a.accion == Accion.aturdido ? .07 * sin(_t * 4) : 0);
      _primera = true;
      return;
    }
    // Los dos de perfil, el jugador a la izquierda; un poco por detrás de él para ver la cara del
    // rival. La cámara gira alrededor según se mueven.
    final dx = b.x - a.x, dz = b.z - a.z;
    var d = max(.2, sqrt(dx * dx + dz * dz));
    final caido = c.alguienCaido;
    // En la de tres entran todos los que siguen peleando: se aleja lo que haga falta.
    final activos = [for (final k in c.todos) if (!k.fuera || identical(k, a)) k];
    if (c.trio) {
      for (final i in activos) {
        for (final j in activos) {
          d = max(d, sqrt(pow(i.x - j.x, 2) + pow(i.z - j.z, 2)));
        }
      }
    }
    final giro = atan2(-dz, dx) + .20;
    // Donde hay objetos se ve más lejos y un poco desde arriba: así se distingue lo que hay en el piso.
    final lejos = c.objetos != null;
    final meta = (lejos ? 2.35 + d * .55 : 1.12 + d * .62) + (caido ? (lejos ? .20 : .75) : 0) + (c.fase == Fase.descanso ? (lejos ? .4 : 1.1) : 0) + (c.fase == Fase.presentacion ? 1.2 * suave(1.0, 3.4, c.restante) : 0);
    final nueva = _primera;
    if (_primera) {
      _giroCam = giro;
      _distCam = meta;
      _primera = false;
    }
    final falta = atan2(sin(giro - _giroCam), cos(giro - _giroCam));
    _giroCam += falta * (1 - exp(-5 * dt));
    _distCam += (meta - _distCam) * (1 - exp(-3.5 * dt));
    _cerca += (max(_sacude * .10, _empuje * .13) - _cerca) * (1 - exp(-20 * dt));
    _parejo += (((a.p.ojos + b.p.ojos) / 2) - _parejo) * (_parejo == 0 ? 1 : 1 - exp(-4 * dt));
    // Si uno está tendido, el centro es donde quedó su cuerpo.
    V3 donde(Boxeador k, List<Marco> m) => k.enPie ? V3(k.x, 0, k.z) : V3(m[mPecho].o.x, 0, m[mPecho].o.z);
    var centro = V3.mezcla(donde(a, _mYo!), donde(b, _marcosDe(b) ?? _mRival!), .5);
    if (c.trio) {
      centro = V3.cero;
      for (final k in activos) {
        centro = centro + donde(k, _marcosDe(k) ?? _mYo!) * (1 / activos.length);
      }
    }
    final medio = _medio += (centro - _medio) * (nueva ? 1 : 1 - exp(-9 * dt));
    final tiembla = _sacude * _sacude * .030;
    final dist = _distCam * (1 - _cerca) * (1 + (lejos ? .06 : .30) * _pateando);
    final mira = lejos ? (caido ? .62 : .86) : (caido ? .72 : _parejo - .30 - .20 * _pateando);
    final baja = lejos ? .20 : (caido ? .24 : .075);
    final f = Marco.giro(V3.cero, _giroCam, baja);
    camara
      ..giro = _giroCam + tiembla * sin(_t * 71)
      ..baja = baja + tiembla * sin(_t * 83)
      ..lado = tiembla * .6 * sin(_t * 63)
      ..o = medio + V3(0, mira, 0) - f.ez * dist;
  }

  // --- Dibujo -------------------------------------------------------------------------------

  void pintar(Canvas c, Size t, Combate k) {
    if (_mYo == null) return;
    final ojos = vista == Vista.ojos;
    camara
      ..cx = t.width / 2
      ..cy = t.height * (ojos ? .5 : .615)
      ..foco = t.height * (ojos ? .92 : 1.27)
      ..lista();
    c
      ..save()
      ..clipRect(Offset.zero & t)
      ..drawRect(Offset.zero & t, Paint()..color = const Color(0xff07080c))
      ..translate(vibra.dx * t.height, vibra.dy * t.height);
    if (_calle case final calle?) {
      final o = camara.o, frente = camara.marco.ez;
      calle.pintar(c, t, camara, ojos ? 0 : [_mYo!, _mRival!, ?_mTercero].map((m) => (m[mPecho].o - o).punto(frente)).reduce(max));
    } else {
      _fondo(c);
      _pancartas?.pintar(c, camara, _t);
      _tarima(c);
      _cuerdas(c);
    }
    _sombras(c, ojos);
    _sombrasObjetos(c, k);

    _estela(c, _estelaRival, rival.atuendo.colorGuante, _ancha(k.rival));
    if ((tercero, _mTercero) case (final t?, _?) when k.trio) _estela(c, _estelaTercero, t.atuendo.colorGuante, _ancha(k.otros[1]));
    if (!ojos) _estela(c, _estelaYo, yo.atuendo.colorGuante, _ancha(k.yo));

    // La luz viene de arriba y del lado de la cámara: así las caras siempre se leen.
    final m = camara.marco;
    _escena
      ..luz = (V3(0, .72, 0) - m.ez * .90 + m.ex * -.36).unidad
      ..contra = (m.ez * .8 + const V3(0, .5, 0) + m.ex * .5).unidad
      ..limpiar();
    final mios = ojos ? _misBrazos(k) : _mYo!;
    _mios = ojos ? mios : null;
    final tres = k.trio && tercero != null && _mTercero != null && _animTercero != null;
    final bultos = [...bultosDe(rival, _mRival!, rival.n), if (tres) ...bultosDe(tercero!, _mTercero!, tercero!.n), ...bultosDe(yo, mios, yo.n, soloBrazos: ojos)];
    _objetos(k, ojos, ojos ? 0 : [_mYo!, _mRival!, if (tres) _mTercero!].map((x) => (x[mPecho].o - camara.o).punto(m.ez)).reduce(min), bultos);
    _agregar(rival, _mRival!, _animRival, k.rival, bultos);
    _enMano(k.rival, rival, _mRival!, _animRival, bultos);
    if (tres) {
      _agregar(tercero!, _mTercero!, _animTercero, k.otros[1], bultos);
      _enMano(k.otros[1], tercero!, _mTercero!, _animTercero, bultos);
    }
    _enMano(k.yo, yo, mios, _animYo, bultos);
    if (ojos) {
      _escena.agregar(yo.brazos, mios, camara, adelanto: adelantos, bultos: bultos, quien: yo.n, grupos: grupos);
      _accesorios(yo, yo.accesoriosBrazos, mios, bultos);
      if (k.yo.golpe case final g? when g.patada) _escena.agregar(yo.piernas[g.izquierda ? 0 : 1], _mYo!, camara, adelanto: adelantos, bultos: bultos, quien: yo.n, grupos: grupos);
    } else {
      _agregar(yo, _mYo!, _animYo, k.yo, bultos);
    }
    _escena.dibujar(c, _pAtlas);
    _efectos(c, t);
    c.restore();
  }

  // --- Las cajas y las armas ------------------------------------------------------------------

  /// A qué altura va: las nuevas caen del cielo, y lo que sale de una caja da un salto.
  static double _altura(Objeto o) {
    final base = o.caja ? ladoCaja * (.5 + o.nivel) : 0.0;
    if (o.caja) return base + 3.4 * pow(1 - (o.t / .45).clamp(0.0, 1.0), 2);
    final f = (o.t / .35).clamp(0.0, 1.0);
    return base + 1.6 * f * (1 - f) + .45 * (1 - f);
  }

  /// Lo que está en el piso o volando. [cerca]: a qué distancia está el peleador más cercano; la caja que
  /// quede más acá se transparenta, para no tapar la pelea.
  void _objetos(Combate k, bool ojos, double cerca, List<Bulto> bultos) {
    final m = k.objetos;
    if (m == null) return;
    final o0 = camara.o, z = camara.marco.ez;
    for (final o in m.enPiso) {
      final y = _altura(o);
      if (!o.caja) {
        _escena.agregar(mallaArma(o.arma!), [enElPiso(o, y)], camara);
        continue;
      }
      final f = (V3(o.x, .4, o.z) - o0).punto(z), alfa = ojos ? 1.0 : (.50 + .50 * suave(cerca - .55, cerca - .15, f)) * suave(.55, .95, f);
      if (alfa > .02) _escena.agregar(mallaCaja(), [Marco.giro(V3(o.x, y, o.z), o.giro)], camara, alfa: alfa);
    }
    for (final v in k.vuelos) {
      final f = v.k, p = V3(v.x0 + (v.x1 - v.x0) * f, 1.50 - .15 * f + .8 * v.dura * f * (1 - f) * 2, v.z0 + (v.z1 - v.z0) * f);
      final giro = atan2(v.x1 - v.x0, v.z1 - v.z0);
      _escena.agregar(v.o.caja ? mallaCaja() : mallaArma(v.o.arma!), [Marco.giro(p, giro, v.t * (v.o.caja ? 6 : 17))], camara);
    }
  }

  /// Lo que carga [b]. [m]: sus marcos (o los brazos propios, con la vista de los ojos).
  void _enMano(Boxeador b, CuerpoBoxeador c, List<Marco> m, Animador a, List<Bulto> bultos) {
    final o = b.lleva;
    if (o == null) return;
    final i = m[mGuanteI], d = m[mGuanteD];
    if (o.caja) {
      _escena.agregar(mallaCaja(), [Marco.giro(V3.mezcla(i.o, d.o, .5), b.giro, .12)], camara);
    } else if (o.arma == Arma.cadenas) {
      final puno = mallaPuno(c.atuendo.tipo != TipoGuante.boxeo);
      for (final g in [i, d]) {
        _escena.agregar(puno, [g], camara, adelanto: adelantoPuno);
      }
    } else {
      _escena.agregar(mallaArma(o.arma!), [enLaMano(d, Marco.giro(V3.cero, b.giro).vector(a.rumbo))], camara);
    }
  }

  void _sombrasObjetos(Canvas c, Combate k) {
    final m = k.objetos;
    if (m == null) return;
    final mia = k.puedeAgarrar(k.yo) ? k.alcanzable(k.yo) : null;
    Path? aro(double x, double z, double rx, double rz, double giro) {
      final s = Path(), sg = sin(giro), cg = cos(giro);
      for (var i = 0; i < 16; i++) {
        final a = i / 16 * 2 * pi, u = cos(a) * rx, v = sin(a) * rz, p = camara.ver(V3(x + u * cg + v * sg, 0, z - u * sg + v * cg));
        if (p == null || p.$3 < .4) return null;
        i == 0 ? s.moveTo(p.$1, p.$2) : s.lineTo(p.$1, p.$2);
      }
      return s..close();
    }

    // Las armas sueltas son pequeñas: un círculo de luz debajo dice dónde están.
    final luz = .5 + .5 * sin(_t * 4);
    for (final o in m.enPiso) {
      if (!o.caja) {
        final s = aro(o.x, o.z, .27, .27, 0);
        if (s != null) {
          c
            ..drawPath(s, Paint()..color = Color.fromRGBO(255, 214, 90, .20 + .14 * luz))
            ..drawPath(s, Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6
              ..color = Color.fromRGBO(255, 224, 120, .55 + .25 * luz));
        }
      }
      if (o.nivel == 0) {
        final s = o.caja ? aro(o.x, o.z, .36, .36, 0) : aro(o.x, o.z, .07, max(.12, puntaDe(o.arma!) * .62), o.giro);
        if (s != null) c.drawPath(s, Paint()..color = Color.fromRGBO(4, 8, 20, o.caja ? .34 : .26));
      }
      if (!identical(o, mia)) continue;
      // Lo que agarraría ahora el jugador.
      final r = (o.caja ? .44 : .30) + .02 * sin(_t * 7), s = aro(o.x, o.z, r, r, 0);
      if (s != null) {
        c.drawPath(s, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = const Color(0xddffc43a));
      }
    }
    // Con las manos vacías, una flecha en el piso apunta a lo más cercano.
    if (vista == Vista.transmision && mia == null && k.peleando && k.yo.enPie && k.yo.lleva == null) {
      final b = k.yo;
      double hasta(Objeto o) => sqrt(pow(o.x - b.x, 2) + pow(o.z - b.z, 2));
      final o = m.enPiso.where((o) => !m.tapada(o)).fold<Objeto?>(null, (p, o) => p == null || hasta(o) < hasta(p) ? o : p);
      if (o != null && hasta(o) > .9) {
        final a = atan2(o.x - b.x, o.z - b.z), l = .72 + .05 * luz, f = Path();
        var bien = true;
        for (final (i, (u, v)) in const [(0.0, .20), (.13, -.04), (0.0, .03), (-.13, -.04)].indexed) {
          final p = camara.ver(V3(b.x + sin(a) * (l + v) + cos(a) * u, 0, b.z + cos(a) * (l + v) - sin(a) * u));
          if (p == null) {
            bien = false;
            break;
          }
          i == 0 ? f.moveTo(p.$1, p.$2) : f.lineTo(p.$1, p.$2);
        }
        if (bien) c.drawPath(f..close(), Paint()..color = Color.fromRGBO(255, 214, 90, .60 + .25 * luz));
      }
    }
    for (final v in k.vuelos) {
      final s = aro(v.x0 + (v.x1 - v.x0) * v.k, v.z0 + (v.z1 - v.z0) * v.k, .26, .26, 0);
      if (s != null) c.drawPath(s, Paint()..color = const Color(0x40040814));
    }
  }

  void _agregar(CuerpoBoxeador b, List<Marco> m, Animador a, Boxeador e, List<Bulto> bultos) {
    // La cara cambia de gesto moviendo dónde lee el atlas y empujando la piel.
    b.viva
      ..cara(origenCara(b.n, a.q.gesto) - origenCara(b.n, Gesto.normal))
      ..aplicar(a.q.muecas);
    b
      ..sangrar(e.heridas)
      ..estirarHombros(m);
    // Castigado: la piel se enrojece un poco (sin sangre).
    final rojo = .09 * (1 - e.cabeza / 100);
    _escena.agregar(b.viva.malla, m, camara, adelanto: adelantos, tinte: (1, 1 - rojo, 1 - rojo), bultos: bultos, quien: b.n, grupos: grupos);
    _accesorios(b, b.accesorios, m, bultos);
  }

  /// Los guantes de kickboxing o muay thai y el cabezal, si lleva.
  void _accesorios(CuerpoBoxeador b, Malla? que, List<Marco> m, List<Bulto> bultos) {
    if (que != null) _escena.agregar(que, m, camara, adelanto: adelantos, bultos: bultos, quien: b.n, grupos: grupos);
  }

  List<Marco> _misBrazos(Combate k) {
    final b = k.yo, s = yo.s, cu = _animYo.cubre, ab = _animYo.abajo, bob = sin(_animYo.tiempo * 5.2) * .008;
    var gi = V3.mezcla(V3(-.195, -.235 + bob, .47), V3(-.105 - .03 * ab, -.115 - .17 * ab, .40), cu), gd = V3.mezcla(V3(.205, -.245 - bob, .42), V3(.105 + .03 * ab, -.115 - .17 * ab, .39), cu);
    var ci = const V3(-.7, -1, -.2), cd = const V3(.7, -1, -.2);
    final caja = b.conCaja;
    if (caja) {
      // La caja contra el pecho; al lanzarla, sube y sale hacia adelante.
      final e = b.golpe == Golpe.lanza ? salida(Golpe.lanza, b.tGolpe) : 0.0, alto = -.42 + .34 * max(0, -e) + .22 * max(0, e), lejos = .52 + .18 * max(0, e);
      gi = V3(-ladoCaja * .60, alto + bob, lejos);
      gd = V3(ladoCaja * .60, alto - bob, lejos);
    }
    if (b.accion == Accion.recoge) {
      final k = sin((b.tAccion / durRecoge).clamp(0.0, 1.0) * pi);
      gi = gi + V3(.06, -.30, .10) * k;
      gd = gd + V3(-.06, -.30, .10) * k;
    }
    // El arma, un poco más arriba y a un lado: que se vea sin tapar al otro.
    // Con una sola mano, más afuera y más abajo: que no parezca que la agarra con las dos.
    if (b.lleva?.arma case final arma? when arma != Arma.cadenas) gd = gd + (arma.dosManos ? const V3(.05, .02, .02) : const V3(.13, -.04, .02));
    final g = caja ? null : b.golpe;
    if (g != null && !g.patada) {
      final e = salida(g, b.tGolpe);
      final otro = _marcosDe(k.blancoDe(b)) ?? _mRival!;
      final p = b.alCuerpo ? otro[mBarriga].punto(const V3(0, 0, .12)) : otro[mCabeza].punto(V3(0, g == Golpe.upper ? -.11 : -.04, .08));
      final m = camara.marco, v = p - m.o;
      var blanco = V3(v.punto(m.ex), v.punto(m.ey), v.punto(m.ez) - .05);
      final arma = b.lleva?.arma, tope = .78 * s;
      // Con un arma llega la punta: la mano se queda antes.
      if (arma != null && (g.conArma || g == Golpe.lanza)) blanco = V3(blanco.x * .6 + .06, blanco.y * .6 - .10, max(.50, blanco.z - puntaDe(arma) * .85));
      if (blanco.largo > tope) blanco = blanco * (tope / blanco.largo);
      final r = caminoMano(g, e, b.tGolpe, g.izquierda ? gi : gd, blanco);
      if (g.izquierda) {
        gi = r.mano;
        ci = r.codo;
      } else {
        gd = r.mano;
        cd = r.codo;
      }
    }
    if ((b.lleva?.arma?.dosManos ?? false) && !(g != null && g.izquierda && !g.patada)) {
      final w = Marco.giro(V3.cero, b.giro).vector(_animYo.rumbo), m = camara.marco;
      gi = gd - V3(w.punto(m.ex), w.punto(m.ey), w.punto(m.ez)) * .115 + const V3(-.02, 0, 0);
    }
    if (b.accion == Accion.aturdido || !b.enPie) {
      gi = gi + const V3(-.05, -.14, 0);
      gd = gd + const V3(.05, -.16, 0);
    }
    return brazosPropios(yo, camara.marco, gi, gd, ci, cd);
  }

  static const _ladosPublico = 72;
  void _fondo(Canvas c) {
    // Un cilindro con el público alrededor.
    final xy = <double>[], uv = <double>[], idx = <int>[];
    const r = 8.5, abajo = -1.1, arriba = 5.2;
    var n = 0;
    var antes = false;
    for (var i = 0; i <= _ladosPublico; i++) {
      final a = i / _ladosPublico * 2 * pi;
      final p = camara.ver(V3(sin(a) * r, abajo, cos(a) * r)), q = camara.ver(V3(sin(a) * r, arriba, cos(a) * r));
      if (p == null || q == null || p.$3 < .8) {
        antes = false;
        continue;
      }
      final u = (i / _ladosPublico * 2 % 1) == 0 && i > 0 ? i / _ladosPublico * 2 : i / _ladosPublico * 2;
      xy.addAll([p.$1, p.$2, q.$1, q.$2]);
      // La imagen se repite dos veces alrededor; a la segunda va en espejo para no tener costura.
      final uu = (u <= 1 ? u : 2 - u) * (_publico.width - 2) + 1;
      uv.addAll([uu, _publico.height - 1.0, uu, 1]);
      if (antes) idx.addAll([n - 2, n - 1, n, n, n - 1, n + 1]);
      n += 2;
      antes = true;
    }
    if (idx.isEmpty) return;
    final v = Vertices.raw(VertexMode.triangles, Float32List.fromList(xy), textureCoordinates: Float32List.fromList(uv), indices: Uint16List.fromList(idx));
    c.drawVertices(v, BlendMode.src, _pPublico);
    v.dispose();
  }

  static const _borde = 3.45, _cuerda = 3.02;
  void _tarima(Canvas c) {
    const n = 18;
    final xy = Float32List((n + 1) * (n + 1) * 2), uv = Float32List((n + 1) * (n + 1) * 2), col = Int32List((n + 1) * (n + 1));
    final hay = List.filled((n + 1) * (n + 1), false);
    for (var i = 0; i <= n; i++) {
      for (var j = 0; j <= n; j++) {
        final k = i * (n + 1) + j, x = (j / n * 2 - 1) * _borde, z = (i / n * 2 - 1) * _borde;
        uv[k * 2] = j / n * _lona.width;
        uv[k * 2 + 1] = (1 - i / n) * _lona.height;
        final p = camara.ver(V3(x, 0, z));
        if (p == null) continue;
        hay[k] = true;
        xy[k * 2] = p.$1;
        xy[k * 2 + 1] = p.$2;
        final l = (235 - 10 * (x * x + z * z)).clamp(120, 235).toInt();
        col[k] = 0xff000000 | l << 16 | l << 8 | l;
      }
    }
    final idx = <int>[];
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        final a = i * (n + 1) + j, b = a + 1, d = a + n + 1, e = d + 1;
        if (hay[a] && hay[b] && hay[d]) idx.addAll([a, b, d]);
        if (hay[b] && hay[d] && hay[e]) idx.addAll([b, e, d]);
      }
    }
    if (idx.isEmpty) return;
    final v = Vertices.raw(VertexMode.triangles, xy, textureCoordinates: uv, colors: col, indices: Uint16List.fromList(idx));
    c.drawVertices(v, BlendMode.modulate, _pLona);
    v.dispose();
  }

  static const _alturas = [.42, .74, 1.06, 1.36];
  static const _colores = [Color(0xffd8dbe0), Color(0xffb9232a), Color(0xffd8dbe0), Color(0xff2a56b8)];
  void _cuerdas(Canvas c) {
    final o = camara.o;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const esquinas = [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)];
    // Solo los lados que quedan detrás de los boxeadores: los de este lado taparían la pelea.
    bool adentro(int i) => switch (i) {
      0 => o.z > -_cuerda,
      1 => o.x < _cuerda,
      2 => o.z < _cuerda,
      _ => o.x > -_cuerda,
    };
    for (var i = 0; i < 4; i++) {
      if (!adentro(i)) continue;
      final (ax, az) = esquinas[i];
      final (bx, bz) = esquinas[(i + 1) % 4];
      for (var h = 0; h < 4; h++) {
        (double, double, double)? antes;
        for (var s = 0; s <= 10; s++) {
          final f = s / 10, cuelga = .05 * sin(f * pi) + .006 * sin(_t * 2 + h + f * 9) * _sacude;
          final q = camara.ver(V3((ax + (bx - ax) * f) * _cuerda, _alturas[h] - cuelga, (az + (bz - az) * f) * _cuerda));
          if (q != null && antes != null) {
            final g = camara.foco * .034 / ((q.$3 + antes.$3) / 2);
            final a = Offset(antes.$1, antes.$2), b = Offset(q.$1, q.$2);
            c
              ..drawLine(
                a,
                b,
                p
                  ..color = Color.lerp(_colores[h], const Color(0xff000000), .45)!
                  ..strokeWidth = g,
              )
              ..drawLine(
                a - Offset(0, g * .16),
                b - Offset(0, g * .16),
                p
                  ..color = _colores[h]
                  ..strokeWidth = g * .58,
              );
          }
          antes = q;
        }
      }
    }
    // Postes con su almohadilla.
    for (var i = 0; i < 4; i++) {
      if (!adentro(i) && !adentro((i + 3) % 4)) continue;
      final (ex, ez) = esquinas[i];
      final k = _cuerda + .10;
      final a = camara.ver(V3(ex * k, 0, ez * k)), b = camara.ver(V3(ex * k, 1.50, ez * k));
      final d = camara.ver(V3(ex * _cuerda, .34, ez * _cuerda)), e = camara.ver(V3(ex * _cuerda, 1.44, ez * _cuerda));
      if (a == null || b == null || d == null || e == null) continue;
      final g = camara.foco / a.$3;
      final color = i == 0 ? const Color(0xffb61f26) : (i == 2 ? const Color(0xff1f4db4) : const Color(0xffe4e6ea));
      p.strokeCap = StrokeCap.butt;
      c
        ..drawLine(
          Offset(a.$1, a.$2),
          Offset(b.$1, b.$2),
          p
            ..color = const Color(0xff3a3f4a)
            ..strokeWidth = g * .10,
        )
        ..drawLine(
          Offset(d.$1, d.$2),
          Offset(e.$1, e.$2),
          p
            ..color = Color.lerp(color, const Color(0xff000000), .35)!
            ..strokeWidth = g * .24,
        )
        ..drawLine(
          Offset(d.$1 - g * .02, d.$2),
          Offset(e.$1 - g * .02, e.$2),
          p
            ..color = color
            ..strokeWidth = g * .15,
        );
      p.strokeCap = StrokeCap.round;
    }
  }

  void _sombras(Canvas c, bool ojos) {
    void mancha(V3 o, double r, double alfa) {
      final s = Path();
      for (var i = 0; i < 14; i++) {
        final a = i / 14 * 2 * pi;
        final p = camara.ver(V3(o.x + cos(a) * r, 0, o.z + sin(a) * r));
        if (p == null) return;
        i == 0 ? s.moveTo(p.$1, p.$2) : s.lineTo(p.$1, p.$2);
      }
      final lejos = camara.ver(V3(o.x, 0, o.z))!.$3;
      c.drawPath(
        s..close(),
        Paint()
          ..color = Color.fromRGBO(4, 8, 20, alfa)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, camara.foco * r * .16 / lejos),
      );
    }

    for (final m in [_mRival!, ?_mTercero, if (!ojos) _mYo!]) {
      mancha(m[2].o, .46, .42);
      mancha(m[mCabeza].o, .22, .16);
      mancha(m[mPieI].punto(const V3(0, 0, .04)), .13, .50);
      mancha(m[mPieD].punto(const V3(0, 0, .04)), .13, .50);
    }
  }

  void _efectos(Canvas c, Size t) {
    final gota = Paint()..strokeCap = StrokeCap.round;
    for (final g in _gotas) {
      final p = camara.ver(g.p), q = camara.ver(g.p - g.v * .009);
      if (p == null || q == null) continue;
      gota
        ..color = Color.fromRGBO(235, 245, 255, (g.vida * 2).clamp(0.0, .55))
        ..strokeWidth = max(1, camara.foco * .0042 / p.$3);
      c.drawLine(Offset(p.$1, p.$2), Offset(q.$1, q.$2), gota);
    }
    for (final a in _astillas) {
      final p = camara.ver(a.p - a.eje), q = camara.ver(a.p + a.eje);
      if (p == null || q == null) continue;
      gota
        ..color = a.color.withValues(alpha: (a.vida * 3).clamp(0.0, 1.0))
        ..strokeWidth = max(1, camara.foco * .014 / p.$3);
      c.drawLine(Offset(p.$1, p.$2), Offset(q.$1, q.$2), gota);
    }
    // El poder: el guante cargado brilla, y arde o echa descargas.
    final suma = Paint()..blendMode = BlendMode.plus;
    for (final b in _brasas) {
      final p = camara.ver(b.p);
      if (p == null) continue;
      final f = 1 - b.vida / b.dura, k = b.k;
      if (k.rayos) {
        c.drawCircle(Offset(p.$1, p.$2), camara.foco * b.tam * (1 - f) / p.$3, suma..color = Color.lerp(k.claro, k.medio, f)!.withValues(alpha: .9 * (1 - f)));
        continue;
      }
      // Una lengua de fuego: de bordes suaves, más alta que ancha, clara al nacer y roja al apagarse.
      final (joven, vieja) = _llamas[k] ??= (
        Gradient.radial(Offset.zero, 1, [k.claro, k.medio.withValues(alpha: .55), k.oscuro.withValues(alpha: 0)], const [0, .45, 1]),
        Gradient.radial(Offset.zero, 1, [k.medio.withValues(alpha: .85), k.oscuro.withValues(alpha: .45), k.oscuro.withValues(alpha: 0)], const [0, .5, 1]),
      );
      final r = camara.foco * b.tam * (.75 + .9 * f) * (1 - .5 * f * f) / p.$3;
      c
        ..save()
        ..translate(p.$1, p.$2 - r * .25)
        ..scale(r * .82, r * 1.30)
        ..drawCircle(Offset.zero, 1, Paint()
          ..blendMode = BlendMode.plus
          ..shader = f < .4 ? joven : vieja
          ..color = Color.fromRGBO(255, 255, 255, .85 * pow(1 - f, 1.2)))
        ..restore();
    }
    for (final (donde, k, fuerza) in _cargados) {
      final p = camara.ver(donde);
      if (p == null) continue;
      final o = Offset(p.$1, p.$2), r = camara.foco * (.125 + .02 * sin(_t * 43)) * (.6 + .4 * fuerza) / p.$3;
      c.drawCircle(o, r, Paint()
        ..blendMode = BlendMode.plus
        ..shader = Gradient.radial(o, r, [k.claro.withValues(alpha: .80 * fuerza), k.medio.withValues(alpha: .42 * fuerza), k.oscuro.withValues(alpha: 0)], const [0, .42, 1]));
      if (!k.rayos) continue;
      for (var i = 0; i < 4; i++) {
        _descarga(c, o, _azar.nextDouble() * 2 * pi, r * (.9 + 1.1 * _azar.nextDouble()), camara.foco * .0045 / p.$3, k, .9);
      }
    }
    for (final d in _destellos) {
      final p = camara.ver(d.p);
      if (p == null) continue;
      final f = d.t / .28, r = camara.foco * (.07 + .13 * d.fuerza * sqrt(f)) / p.$3 * (d.poder == null ? 1 : 1.5), o = Offset(p.$1, p.$2);
      final k = d.poder?.claro ?? (d.resultado == Resultado.limpio ? const Color(0xfffff2d0) : const Color(0xffbcd4ff));
      c.drawCircle(o, r, Paint()..shader = Gradient.radial(o, r, [k.withValues(alpha: .60 * (1 - f)), k.withValues(alpha: 0)]));
      if (d.poder case final poder?) {
        // La onda del golpe con poder, y las descargas si es de rayos.
        final u = camara.foco / p.$3, sale = 1 - pow(1 - f, 3).toDouble();
        c.drawCircle(o, u * (.08 + .34 * sale), Paint()
          ..style = PaintingStyle.stroke
          ..blendMode = BlendMode.plus
          ..strokeWidth = u * .024 * (1 - f)
          ..color = poder.medio.withValues(alpha: .85 * (1 - f)));
        if (poder.rayos) {
          for (var i = 0; i < 6; i++) {
            _descarga(c, o, i * pi / 3 + _azar.nextDouble(), u * (.16 + .30 * sale), u * .006, poder, 1 - f);
          }
        }
      }
      if (d.resultado != Resultado.limpio) continue;
      // Los rayos del choque, más grandes mientras más duro.
      final u = camara.foco / p.$3, sale = 1 - pow(1 - f, 3).toDouble(), raya = Paint()..strokeCap = StrokeCap.round;
      for (var i = 0; i < 11; i++) {
        final a = i * 2.399 + d.p.x * 9 + d.p.y * 31, l = .6 + .4 * sin(i * 5.3 + d.p.z * 40), v = Offset(cos(a), sin(a));
        final r1 = u * (.05 + .17 * d.fuerza * sale * l), r2 = r1 + u * (.015 + .09 * d.fuerza * (1 - f) * l);
        raya
          ..strokeWidth = u * .006 * (1 - f) * l
          ..color = k.withValues(alpha: .70 * (1 - f));
        c.drawLine(o + v * r1, o + v * r2, raya);
      }
    }
    // Viñeta; al recibir se oscurece y enrojece el borde.
    final centro = t.center(Offset.zero), radio = t.longestSide * .62;
    c.drawRect(
      Offset.zero & t,
      Paint()..shader = Gradient.radial(centro, radio, [const Color(0x00000000), const Color(0x00000000), Color.lerp(Color(_calle == null ? 0x88000000 : 0x38000000), const Color(0xcc7a0c0c), _golpeado * (vista == Vista.ojos ? 1 : .55))!], const [0, .62, 1]),
    );
    if (_fogonazo > 0) c.drawRect(Offset.zero & t, Paint()..color = Color.fromRGBO(255, 250, 235, .38 * _fogonazo * _fogonazo));
  }

  // --- Imágenes del lugar -------------------------------------------------------------------

  static Future<Image> pintarPublico() async {
    const w = 2048.0, h = 720.0;
    final rec = PictureRecorder(), c = Canvas(rec), azar = Random(21);
    c.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..shader = Gradient.linear(Offset.zero, const Offset(0, h), const [Color(0xff05060a), Color(0xff0c0f1a), Color(0xff161a28), Color(0xff08090e)], const [0, .35, .75, 1]));
    // Las luces del techo y su resplandor.
    for (var i = 0; i < 11; i++) {
      final x = 70 + i * 190.0 + azar.nextDouble() * 40, y = 62 + azar.nextDouble() * 34;
      final k = i % 3 == 0 ? const Color(0xff8fb4ff) : const Color(0xfffff0d4);
      c
        ..drawCircle(Offset(x, y), 92, Paint()..shader = Gradient.radial(Offset(x, y), 92, [k.withValues(alpha: .34), k.withValues(alpha: 0)]))
        ..drawOval(Rect.fromCenter(center: Offset(x, y), width: 34, height: 13), Paint()..color = k);
    }
    // Filas de gente: más lejos, más oscura y pequeña.
    const ropa = [0xff2c3550, 0xff50303a, 0xff3a3a40, 0xff5b4a34, 0xff27433f, 0xff6a6a72, 0xff43325a, 0xff7a3030];
    const piel = [0xffc99775, 0xffa87452, 0xff7c5238, 0xffdcb091];
    for (var f = 0; f < 9; f++) {
      final y = 258 + f * 43.0, e = .62 + f * .095, luz = .24 + f * .066;
      c.drawRect(Rect.fromLTWH(0, y + 22 * e, w, 60), Paint()..color = const Color(0xcc05070c));
      for (var x = azar.nextDouble() * 20 - 10; x < w; x += (30 + azar.nextDouble() * 13) * e) {
        Color osc(int k) => Color.lerp(const Color(0xff04050a), Color(k), luz)!;
        final yy = y + azar.nextDouble() * 9, ro = osc(ropa[azar.nextInt(ropa.length)]), pi_ = osc(piel[azar.nextInt(piel.length)]);
        c
          ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, yy + 30 * e), width: 31 * e, height: 42 * e), Radius.circular(11 * e)), Paint()..color = ro)
          ..drawOval(Rect.fromCenter(center: Offset(x, yy), width: 15 * e, height: 19 * e), Paint()..color = pi_)
          ..drawArc(Rect.fromCenter(center: Offset(x, yy - 2 * e), width: 17 * e, height: 19 * e), pi, pi, true, Paint()..color = osc(0xff1a1210));
        if (azar.nextDouble() < .13) {
          c.drawLine(
            Offset(x + 10 * e, yy + 18 * e),
            Offset(x + 15 * e, yy - 16 * e),
            Paint()
              ..color = pi_
              ..strokeWidth = 5 * e
              ..strokeCap = StrokeCap.round,
          );
        }
        if (azar.nextDouble() < .035) {
          final o = Offset(x + 12 * e, yy + 8);
          c.drawCircle(o, 13, Paint()..shader = Gradient.radial(o, 13, const [Color(0xddeaf2ff), Color(0x00eaf2ff)]));
        }
      }
    }
    c.drawRect(const Rect.fromLTWH(0, 640, w, 80), Paint()..color = const Color(0xff07080c));
    // Un poco fuera de foco: la atención va a la pelea.
    final pic = rec.endRecording();
    final nitida = await pic.toImage(w.toInt(), h.toInt());
    pic.dispose();
    final r2 = PictureRecorder();
    Canvas(r2)
      ..drawImage(nitida, Offset.zero, Paint())
      ..drawImage(nitida, Offset.zero, Paint()..imageFilter = ImageFilter.blur(sigmaX: 2.2, sigmaY: 2.2, tileMode: TileMode.clamp));
    final p2 = r2.endRecording();
    final im = await p2.toImage(w.toInt(), h.toInt());
    p2.dispose();
    nitida.dispose();
    return im;
  }

  static Future<Image> pintarLona() async {
    const l = 1024.0;
    final rec = PictureRecorder(), c = Canvas(rec), azar = Random(5);
    const todo = Rect.fromLTWH(0, 0, l, l);
    c
      ..drawRect(todo, Paint()..color = const Color(0xff17408a))
      ..drawRect(todo.deflate(62), Paint()..shader = Gradient.radial(const Offset(l / 2, l / 2), l * .7, const [Color(0xff4b93c9), Color(0xff2c6fae)]))
      ..drawRect(
        todo.deflate(62),
        Paint()
          ..color = const Color(0xffe9eef4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7,
      )
      ..drawCircle(
        const Offset(l / 2, l / 2),
        172,
        Paint()
          ..color = const Color(0x9ff2f6fa)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9,
      );
    void texto(String s, double y, double tam, double giro) {
      final b = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, fontSize: tam, fontWeight: FontWeight.w900))
        ..pushStyle(TextStyle(color: const Color(0xb8f2f6fa), letterSpacing: 4, fontFamily: 'Segoe UI'))
        ..addText(s);
      final p = b.build()..layout(const ParagraphConstraints(width: l));
      c
        ..save()
        ..translate(l / 2, l / 2)
        ..rotate(giro)
        ..translate(-l / 2, y - p.height / 2);
      c.drawParagraph(p, Offset.zero);
      c.restore();
      p.dispose();
    }

    texto('TOTAL', -34, 74, 0);
    texto('BOXING', 42, 74, 0);
    for (var i = 0; i < 4; i++) {
      texto('TOTAL BOXING', -388, 46, i * pi / 2);
    }
    // Roces y manchas del uso.
    for (var i = 0; i < 160; i++) {
      final o = Offset(90 + azar.nextDouble() * (l - 180), 90 + azar.nextDouble() * (l - 180)), a = azar.nextDouble() * pi;
      c.drawLine(
        o,
        o + Offset(cos(a), sin(a)) * (10 + azar.nextDouble() * 46),
        Paint()
          ..color = azar.nextBool() ? const Color(0x14ffffff) : const Color(0x16000000)
          ..strokeWidth = 2 + azar.nextDouble() * 5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }
    final pic = rec.endRecording();
    final im = await pic.toImage(l.toInt(), l.toInt());
    pic.dispose();
    return im;
  }
}
