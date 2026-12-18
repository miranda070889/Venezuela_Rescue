part of 'pintor.dart';

/// Mundo 9: la carretera vista desde atrás del Malibú, como en los juegos de carreras clásicos.
/// La calle se arma por tramos de lejos a cerca; las fachadas se pegan a los lados desde un
/// atlas que se dibuja una sola vez al cargar el mundo, y todo lo demás son sprites escalados.

/// Línea del horizonte, altura de la cámara, distancia de la cámara a la cola del carro y
/// la distancia focal (la cola del carro toca la calle en y = 705).
const _hz = 290.0, _altoCam = 1150.0, _distCam = 1500.0;
const _focal = (705 - _hz) * _distCam / _altoCam;

/// Cuántos tramos se ven hacia adelante, y qué tanto se nota cada curva.
const _verTramos = 230, _doblaDibujo = 2.2;

/// Tramos por grupo al pintar (cada grupo es una sola llamada para el suelo y otra para las paredes).
const _porGrupo = 10;

const _niebla = Color(0xffcfe2f0);

/// Las casas del otro lado de las plazas: a qué distancia de la acera.
const fondoPlaza = 3800.0;

/// Algo fijo a un lado de la calle: qué es, dónde (lado desde el centro), variante y escala.
class _Cosa {
  const _Cosa(this.tipo, this.lado, [this.v = 0, this.esc = 1]);
  final String tipo;
  final double lado, esc;
  final int v;
}

/// Lo que se prepara una vez por mundo: las paredes de cada lado, lo que hay en cada tramo y
/// las imágenes grandes (el atlas de fachadas y el paisaje lejano).
class _Calle {
  _Calle(this.ruta) {
    final n = ruta.tramos;
    varIzq = Int8List(n)..fillRange(0, n, -1);
    varDer = Int8List(n)..fillRange(0, n, -1);
    uIzq = Float32List(n + 1);
    uDer = Float32List(n + 1);
    cosas = List.generate(n, (_) => <_Cosa>[]);
    _paredes(0, varIzq, uIzq, -1);
    _paredes(1, varDer, uDer, 1);
    _poblar();
  }
  final Ruta ruta;
  late final Int8List varIzq, varDer;

  /// Coordenada u (0 a 1 dentro de la fachada) al empezar cada tramo; el tramo va de u[t] a
  /// u[t] + paso. Se guarda el inicio y el paso de cada tramo.
  late final Float32List uIzq, uDer;
  final pasoIzq = <double>[], pasoDer = <double>[];
  late final List<List<_Cosa>> cosas;
  Image? atlas, cerros, nubes;
  ImageShader? sombreador;


  List<int> _opciones(Zona z, int lado) => switch (z) {
    Zona.colonial || Zona.pilar => [0, 1, 2, 3, 4, 5],
    // Casas viejas con su local abajo, entre casas coloniales: casi nada de edificios.
    Zona.comercial => [6, 8, 9, 0, 3, 6, 7, 1, 8, 5],
    Zona.malecon => [lado < 0 ? 14 : 15],
    Zona.barrio => [10, 11, 12, 13],
    Zona.salida => [19, 19, -1],
    Zona.monte => [lado < 0 ? 16 : 17],
    Zona.derrumbe => [lado < 0 ? 18 : 17],
  };

  void _paredes(int semilla, Int8List vars, Float32List us, int lado) {
    final r = Random(11 + semilla), paso = lado < 0 ? pasoIzq : pasoDer;
    paso.addAll(List.filled(ruta.tramos, 0));
    var t = 0;
    while (t < ruta.tramos) {
      final z = ruta.zona(t);
      // Bocacalles: en la ciudad, cada tanto se cruza una calle (las dos aceras a la vez). Donde
      // hay una plaza, las casas quedan al fondo, del otro lado de la plaza.
      if (ruta.cruce(t)) {
        t++;
        continue;
      }
      if (z == Zona.pilar && (t - ruta.arco).abs() < 4) {
        t++;
        continue;
      }
      final ops = _opciones(z, lado), v = ops[r.nextInt(ops.length)];
      if (v < 0) {
        t += 3;
        continue;
      }
      final ancho = altoFachadaMundo[v] * anchoFachada / altoFachada;
      final tramos = max(1, (ancho / largoTramo).round());
      for (var k = 0; k < tramos && t < ruta.tramos; k++, t++) {
        if ((ruta.zona(t) != z || ruta.cruce(t) || ruta.plazaEn(t, lado) != null) && k > 0) break;
        vars[t] = v;
        us[t] = k / tramos;
        paso[t] = 1 / tramos;
      }
    }
  }

  void _poner(int t, _Cosa c) {
    if (t >= 0 && t < cosas.length) cosas[t].add(c);
  }

  void _poblar() {
    final r = Random(21), borde = medioVia + anchoAcera;
    for (var t = 0; t < ruta.tramos; t++) {
      final z = ruta.zona(t);
      switch (z) {
        case Zona.colonial || Zona.comercial || Zona.barrio || Zona.pilar:
          if (t % 10 == 0) _poner(t, const _Cosa('poste', -(medioVia + 150)));
          if (t % 10 == 5) _poner(t, const _Cosa('poste', medioVia + 150));
          if (z == Zona.comercial && t % 9 == 3) _poner(t, _Cosa('toldo', (t % 18 < 9 ? -1 : 1) * (medioVia + 170), r.nextInt(3)));
          if (r.nextDouble() < (z == Zona.comercial ? .18 : .07)) {
            _poner(t, _Cosa('gente', (r.nextBool() ? -1 : 1) * (medioVia + 60 + r.nextDouble() * 180), r.nextInt(5)));
          }
          if (z != Zona.comercial && t % 37 == 20) _poner(t, _Cosa('arbol', (t % 74 < 37 ? -1 : 1) * (medioVia + 220), 0, .7));
          // Zamuros de la ciudad (adorno, no atacan): en algunos postes, en los techos y
          // caminando por la acera. [v] es la altura a la que están posados.
          if (z != Zona.pilar) {
            if (t % 30 == 0) _poner(t, _Cosa('zamuroAlto', -(medioVia + 150), 2450));
            if (t % 30 == 15) _poner(t, _Cosa('zamuroAlto', medioVia + 150, 2450));
            if (t % 26 == 9) {
              final l = t % 52 < 26 ? -1 : 1, v = (l < 0 ? varIzq : varDer)[t];
              if (v >= 0 && v < 14 && !ruta.cruce(t) && ruta.plazaEn(t, l) == null) {
                _poner(t, _Cosa('zamuroAlto', l * (borde + 140), altoFachadaMundo[v].round() + 10));
                if (t % 3 == 0) _poner(t + 1, _Cosa('zamuroAlto', l * (borde + 160), altoFachadaMundo[v].round() + 10));
              }
            }
            if (t % 41 == 20 && !ruta.cruce(t)) {
              final l = t % 82 < 41 ? -1 : 1;
              for (var k = 0; k < 3; k++) {
                _poner(t + k, _Cosa('zamuroCalle', l * (medioVia + 60 + k * 70)));
              }
            }
          }
        case Zona.malecon:
          // Del lado del cerro, palmeras; del lado del mar, el paseo con sus faroles, palmeras,
          // árboles, los bancos de mosaico y gente caminando.
          final paseo = ruta.paseoEn(t), plazoleta = paseo > anchoPaseo;
          if (t % 6 == 0) _poner(t, const _Cosa('palma', -(medioVia + 160)));
          if (t % 5 == 2) _poner(t, _Cosa('mata', -(borde + 200), 0, .8));
          if (t % 8 == 4) _poner(t, const _Cosa('farol', medioVia + 120));
          if (t % 7 == 1) _poner(t, _Cosa('palma', borde + 380));
          if (t % 9 == 5 && !plazoleta) _poner(t, _Cosa('arbol', borde + 1500, 0, .75));
          if (t % 6 == 3) _poner(t, _Cosa('banco', borde + (plazoleta ? 900 + r.nextDouble() * 1400 : 950), r.nextInt(3)));
          if (t % 8 == 0) _poner(t, _Cosa('farolDoble', borde + 1900));
          if (r.nextDouble() < (plazoleta ? .5 : .2)) {
            _poner(t, _Cosa('gente', borde + 250 + r.nextDouble() * (paseo - 500), r.nextInt(5)));
          }
          if (plazoleta && t % 4 == 0) _poner(t, _Cosa('arbol', borde + paseo - 500, 0, .7));
        case Zona.salida:
          if (t % 12 == 0) _poner(t, const _Cosa('poste', medioVia + 200));
          if (t % 5 == 1) _poner(t, _Cosa(r.nextBool() ? 'arbol' : 'mata', (r.nextBool() ? -1 : 1) * (borde + 400 + r.nextDouble() * 900), 0, .8 + r.nextDouble() * .4));
        case Zona.monte || Zona.derrumbe:
          if (t % (z == Zona.monte ? 4 : 7) == 0) _poner(t, _Cosa('arbol', -(borde + 260 + r.nextDouble() * 400), 0, .9 + r.nextDouble() * .5));
          if (t % 3 == 1) _poner(t, _Cosa(r.nextDouble() < .7 ? 'arbol' : 'mata', borde + 900 + r.nextDouble() * 3500, 0, .9 + r.nextDouble() * .6));
          if (t % 6 == 3) _poner(t, _Cosa('mata', -(borde + 80), 0, .6));
      }
    }
    // Las calles que cruzan: semáforos, la cara de la casa de la esquina que da a la bocacalle y
    // un carro esperando en la calle de al lado.
    for (var t = 1; t < ruta.tramos; t++) {
      if (ruta.cruce(t) && !ruta.cruce(t - 1)) {
        _poner(t - 1, const _Cosa('semaforo', medioVia + 120));
        _poner(t - 1, const _Cosa('semaforo', -(medioVia + 120)));
        if (t % 3 == 0) _poner(t + 2, _Cosa('carroLado', (t % 2 == 0 ? 1 : -1) * (borde + 1300), r.nextInt(4)));
      }
      if (!ruta.cruce(t) && ruta.cruce(t - 1)) {
        for (final l in const [-1, 1]) {
          final v = (l < 0 ? varIzq : varDer)[t];
          if (v >= 0 && v < 14 && ruta.plazaEn(t, l) == null) _poner(t, _Cosa('esquina', l * borde, v));
        }
      }
    }
    // Las plazas: caminerías, árboles, bancos, faroles y su monumento (la catedral de Santa Rosa
    // al fondo de la suya, y la estatua de Bermúdez en el centro de la otra).
    for (final (a, b, l, plaza) in ruta.plazas) {
      final medio = (a + b) ~/ 2;
      if (plaza == Plaza.bermudez) {
        _plazaBermudez(a, b, l, r);
        continue;
      }
      for (var t = a; t < b; t++) {
        // Delante de la catedral no hay árboles altos: que se vea desde lejos.
        final frenteIglesia = plaza == Plaza.santaRosa && t > b - 32;
        if (t % 5 == 2) {
          _poner(t, frenteIglesia ? _Cosa('mata', l * (borde + 700 + (t % 10 == 2 ? 1400 : 0)), 0, .7) : _Cosa('arbol', l * (borde + 700 + (t % 10 == 2 ? 1400 : 0)), 0, 1.15));
        }
        if (t % 6 == 0) _poner(t, _Cosa('bancoPlaza', l * (borde + 260)));
        if (t % 6 == 3) _poner(t, _Cosa('faroCol', l * (borde + 120)));
        if (t % 9 == 4 && !frenteIglesia) _poner(t, _Cosa('palma', l * (borde + 2300), 0, .9));
        if (r.nextDouble() < .35) _poner(t, _Cosa('gente', l * (borde + 200 + r.nextDouble() * 2200), r.nextInt(5)));
      }
      _poner(a + 2, _Cosa('placa${plaza.index}', l * (borde + 90)));
      if (plaza == Plaza.santaRosa) {
        // Al fondo de la plaza, mirando a la avenida: se ve de frente al irse acercando.
        _poner(b - 3, _Cosa('iglesia', l * (borde + 2900)));
      } else {
        _poner(medio, _Cosa('estatua', l * (borde + 1400)));
      }
    }
    // Señales de curva peligrosa, del lado de afuera.
    for (final c in ruta.curvas) {
      if (c.dobla.abs() < 2.8) continue;
      for (var t = c.desde + 4; t < c.desde + c.largo - 4; t += 5) {
        _poner(t, _Cosa('chevron', -c.dobla.sign * (medioVia + 130), c.dobla > 0 ? 1 : 0));
      }
    }
    // Las zonas de asfaltado: aviso, conos y la pancarta. Del lado derecho está estacionado el
    // camión de asfalto: los conos van antes y después de él.
    final camion = (colaAsfaltadora / largoTramo).round(), trompa = ((colaAsfaltadora - largoAsfaltadora) / largoTramo).floor();
    for (final p in ruta.paradas) {
      _poner(p - 30, const _Cosa('aviso', medioVia + 180));
      _poner(p - 14, const _Cosa('aviso', -(medioVia + 180)));
      for (var t = p - 8; t <= p + 2; t += 2) {
        _poner(t, const _Cosa('cono', -(medioVia + 40)));
      }
      for (final t in [p - camion - 2, p - trompa, p, p + 2]) {
        _poner(t, const _Cosa('cono', medioVia + 40));
      }
      _poner(p + 2, const _Cosa('pancarta', 0));
    }
    for (final (t, lado) in ruta.monos) {
      _poner(t, _Cosa('arbol', lado.sign * (medioVia + anchoAcera + 420), 0, 1.1));
    }
    _poner(ruta.concha, const _Cosa('concha', medioVia + anchoAcera + 4200));
    _poner(ruta.arco, const _Cosa('arco', 0));
  }

  /// La plaza Bermúdez como es: piso de concreto, árboles (algunos araguaneyes) con bancos redondos
  /// alrededor, jardineras amarillas, el pórtico de colores en la entrada y la estatua en su fuente.
  void _plazaBermudez(int a, int b, int l, Random r) {
    final borde = medioVia + anchoAcera, medio = (a + b) ~/ 2;
    _poner(a + 3, _Cosa('portico', l * (borde + 1500)));
    for (var t = a; t < b; t++) {
      final cerca = (t - medio).abs() < 7;
      if (t % 6 == 2 && !cerca) _poner(t, _Cosa((t ~/ 6).isEven ? 'arbolBancoA' : 'arbolBanco', l * (borde + 650 + ((t ~/ 6) % 3) * 900)));
      if (t % 6 == 5 && (t - a) > 6) _poner(t, _Cosa('arbol', l * (borde + 2700), 0, 1.1));
      if (t % 4 == 1) _poner(t, _Cosa('jardinera', l * (borde + 230)));
      if (t % 6 == 3) _poner(t, _Cosa('faroCol', l * (borde + 120)));
      if (r.nextDouble() < .4) _poner(t, _Cosa('gente', l * (borde + 300 + r.nextDouble() * 2400), r.nextInt(5)));
    }
    _poner(a + 2, _Cosa('placa${Plaza.bermudez.index}', l * (borde + 90)));
    _poner(medio, _Cosa('estatua', l * (borde + 1500)));
  }

  void soltar() {
    atlas?.dispose();
    cerros?.dispose();
    nubes?.dispose();
    sombreador?.dispose();
  }
}

/// Un sprite del mundo 9: su caja en el dibujo y cuántas unidades del mundo mide cada punto.
typedef _Molde = (Rect, double, double, void Function(Pincel));

extension PintorCarrera on Pintor {
  /// Dibuja el atlas y el paisaje lejano (una vez por mundo, al cargar).
  Future<void> _prepararCarrera(Ruta ruta) async {
    if (_calle?.ruta == ruta && _calle!.atlas != null) return;
    _calle?.soltar();
    final cal = _calle = _Calle(ruta);
    final rec = PictureRecorder(), c = Canvas(rec);
    for (var v = 0; v < fachadas; v++) {
      c.save();
      c.translate((v % 4) * anchoFachada, (v ~/ 4) * altoFachada + altoFachada);
      c.clipRect(const Rect.fromLTWH(0, -altoFachada, anchoFachada, altoFachada));
      dibujarFachada(Pincel(c, 1, v + 3), v);
      c.restore();
    }
    final pic = rec.endRecording();
    cal.atlas = await pic.toImage((4 * anchoFachada).round(), ((fachadas + 3) ~/ 4 * altoFachada).round());
    pic.dispose();
    cal.sombreador = ImageShader(cal.atlas!, TileMode.clamp, TileMode.clamp, Float64List.fromList(const [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]), filterQuality: FilterQuality.low);
    Future<Image> lienzo(double w, double h, void Function(Pincel) f) async {
      final r = PictureRecorder(), cc = Canvas(r)..translate(0, h);
      f(Pincel(cc, 1, 8));
      final p = r.endRecording();
      final im = await p.toImage(w.round(), h.round());
      p.dispose();
      return im;
    }

    cal.cerros = await lienzo(2600, 420, dibujarCerrosLejanos);
    cal.nubes = await lienzo(2600, 300, dibujarNubesCarupano);
  }

  static final _moldes = <String, _Molde>{
    'poste': (const Rect.fromLTWH(-70, -730, 140, 740), 3.6, .8, dibujarPosteCalle),
    'farol': (const Rect.fromLTWH(-20, -650, 110, 660), 3.8, .8, dibujarFarol),
    'arbol': (const Rect.fromLTWH(-310, -700, 620, 710), 5.0, .6, dibujarArbolCalle),
    'mata': (const Rect.fromLTWH(-100, -170, 200, 180), 4.0, .8, dibujarMata),
    'palma': (const Rect.fromLTWH(-200, -580, 400, 590), 5.0, .7, dibujarPalmaCalle),
    'chevron0': (const Rect.fromLTWH(-85, -265, 170, 270), 3.0, .8, (p) => dibujarChevron(p, false)),
    'chevron1': (const Rect.fromLTWH(-85, -265, 170, 270), 3.0, .8, (p) => dibujarChevron(p, true)),
    'cono': (const Rect.fromLTWH(-32, -92, 64, 94), 2.0, 1, dibujarCono),
    'aviso': (const Rect.fromLTWH(-85, -305, 170, 310), 3.0, .8, dibujarAvisoAsfalto),
    'pancarta': (const Rect.fromLTWH(-560, -425, 1120, 430), 2.0, .7, (p) => dibujarPancarta(p, 1100)),
    'arco': (const Rect.fromLTWH(-680, -910, 1360, 915), 2.0, .6, (p) => dibujarArcoPilar(p, 1300)),
    'concha': (const Rect.fromLTWH(-700, -600, 1400, 605), 7.0, .6, dibujarConcha),
    for (var i = 0; i < 3; i++) 'zamuroP$i': (const Rect.fromLTWH(-105, -155, 210, 160), 1.5, 1, (p) => dibujarZamuroPosado(p, i)),
    for (var i = 0; i < 3; i++) 'toldo$i': (const Rect.fromLTWH(-155, -335, 310, 340), 3.3, .8, (p) => dibujarToldo(p, const [0x2a6ad8, 0xd83a30, 0x2aa060][i])),
    for (var i = 0; i < 4; i++) 'carro$i': (const Rect.fromLTWH(-140, -195, 280, 200), 1.55, 1, (p) => dibujarCarroAtras(p, const [0xf4f4f0, 0x8a8e96, 0xc82a2a, 0x2a4a8a][i])),
    for (var i = 0; i < 5; i++)
      'gente$i': (
        const Rect.fromLTWH(-30, -185, 60, 190),
        2.1,
        1,
        (p) => dibujarPersona(p, const [0xd83a30, 0x2a8ad8, 0xf2c030, 0xf4f4f0, 0x3aa04a][i], const [0x2a3a6a, 0x3a3a40, 0xe86aa0, 0x5a4a3a, 0x2a3a6a][i], mujer: i.isEven),
      ),
    'busfalse': (const Rect.fromLTWH(-155, -345, 310, 350), 1.93, 1, (p) => dibujarBusAtras(p, blanco: false)),
    'bustrue': (const Rect.fromLTWH(-155, -345, 310, 350), 1.93, 1, (p) => dibujarBusAtras(p, blanco: true)),
    for (var i = 0; i < variantesHueco; i++) 'hueco$i': (const Rect.fromLTWH(-105, -205, 210, 210), 1, .7, (p) => dibujarHueco(p, variante: i)),
    'semaforo': (const Rect.fromLTWH(-30, -470, 150, 475), 3.0, .8, dibujarSemaforo),
    'farolDoble': (const Rect.fromLTWH(-150, -760, 300, 765), 4.2, .7, dibujarFarolDoble),
    'faroCol': (const Rect.fromLTWH(-40, -360, 80, 365), 3.0, .8, dibujarFaroColonial),
    'bancoPlaza': (const Rect.fromLTWH(-90, -70, 180, 75), 3.0, .9, dibujarBancoPlaza),
    'estatua': (const Rect.fromLTWH(-430, -900, 860, 905), 3.0, .6, dibujarEstatuaBermudez),
    'arbolBanco': (const Rect.fromLTWH(-320, -740, 640, 745), 4.2, .6, dibujarArbolBanco),
    'arbolBancoA': (const Rect.fromLTWH(-320, -740, 640, 745), 4.2, .6, (p) => dibujarArbolBanco(p, amarillo: true)),
    'portico': (const Rect.fromLTWH(-740, -520, 1100, 525), 3.0, .6, dibujarPorticoBermudez),
    'jardinera': (const Rect.fromLTWH(-92, -110, 184, 115), 3.0, .8, dibujarJardinera),
    'iglesia': (const Rect.fromLTWH(-700, -1250, 1400, 1255), 3.7, .6, dibujarCatedralSantaRosa),
    for (var i = 0; i < 3; i++) 'banco$i': (const Rect.fromLTWH(-140, -130, 280, 135), 4.0, .8, (p) => dibujarBancoMosaico(p, i)),
    for (var i = 0; i < 2; i++) 'placa$i': (const Rect.fromLTWH(-160, -260, 320, 265), 3.0, .8, (p) => dibujarPlacaPlaza(p, i == 0 ? 'PLAZA SANTA ROSA' : 'PLAZA BERMÚDEZ')),
    'piedra': (const Rect.fromLTWH(-28, -28, 56, 56), 4.5, 1, (p) => dibujarPiedra(p, 20, 0)),
  };

  static _Molde _datosMolde(String n) => (_moldes[n] ?? PintorPersecucion._moldesCiudad[n])!;

  Image _molde(String n) {
    final m = _datosMolde(n);
    return _sprite('c_$n', m.$1, m.$3, (c) => m.$4(Pincel(c, 1)));
  }

  /// Pega un sprite con la base en (x, y) y [s] píxeles por unidad del mundo.
  void _pegarMolde(String n, double x, double y, double s, {double esc = 1, bool espejo = false, Paint? q}) {
    final m = _datosMolde(n), f = m.$2 * s * esc, b = m.$1;
    final w = b.width * f;
    if (w < 1.2 || x + b.right * f < -50 || x + b.left * f > _w + 50 || y + b.top * f > altoVista + 50) return;
    final im = _molde(n);
    if (espejo) {
      _c.save();
      _c.translate(x, y);
      _c.scale(-1, 1);
      _pegarRapido(im, Rect.fromLTWH(b.left * f, b.top * f, w, b.height * f), q);
      _c.restore();
    } else {
      _pegarRapido(im, Rect.fromLTWH(x + b.left * f, y + b.top * f, w, b.height * f), q);
    }
  }

  void _pegarRapido(Image im, Rect dst, [Paint? q]) => _c.drawImageRect(im, Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()), dst, (q ?? Paint())..filterQuality = FilterQuality.low);

  void _pintarCarrera(Mundo m, double dt) {
    final k = m.carrera!, cal = _calle;
    if (cal == null || cal.atlas == null) {
      _c.drawRect(Rect.fromLTWH(0, 0, _w, altoVista), Paint()..color = const Color(0xff7cc8ff));
      return;
    }
    final n = k.n;
    final camZ = m.x - _distCam;
    final b = (camZ / largoTramo).floor().clamp(0, n - 1);
    final frac = camZ / largoTramo - b;
    final ver = min(_verTramos, n - b - 1);
    // Centro de la calle en cada borde de tramo (las curvas se acumulan), y su proyección.
    final offs = _offs, px = _px, py = _py, ps = _ps;
    var x = 0.0, dx = -k.curva[b] * frac * _doblaDibujo;
    for (var e = 0; e <= ver; e++) {
      offs[e] = x;
      x += dx;
      dx += k.curva[min(n - 1, b + e)] * _doblaDibujo;
    }
    double offEn(double z) {
      final u = ((z - b * largoTramo) / largoTramo).clamp(0.0, ver - 1.0), i = u.floor();
      return offs[i] + (offs[i + 1] - offs[i]) * (u - i);
    }

    final camLado = offEn(m.x) + m.y * .6, camAlto = k.alturaEn(m.x) + _altoCam;
    _camLado = camLado;
    _camAlto = camAlto;
    for (var e = 0; e <= ver; e++) {
      final dz = max(60.0, (e - frac) * largoTramo), s = _focal / dz;
      ps[e] = s;
      px[e] = _w / 2 + (offs[e] - camLado) * s;
      py[e] = _hz + (camAlto - k.altura[min(n, b + e)]) * s;
    }

    /// Proyecta un punto: z, lado desde el centro de la calle y altura sobre ella.
    (double, double, double) proyectar(double z, double lado, double h) {
      final s = _focal / max(60.0, z - camZ);
      return (_w / 2 + (offEn(z) + lado - camLado) * s, _hz + (camAlto - k.alturaEn(z) - h) * s, s);
    }

    _cieloCarrera(k, m);

    // Lo que se mueve, repartido por tramo.
    for (final l in _cubetas) {
      l.clear();
    }
    for (final l in _planas) {
      l.clear();
    }
    void meter(double z, void Function() f, {bool plana = false}) {
      if (!plana && z < camZ + 450) return;
      final e = ((z - b * largoTramo) / largoTramo).floor();
      if (e < 0 || e >= ver) return;
      (plana ? _planas : _cubetas)[e].add((z, f));
    }

    _meterCosas(m, k, meter, proyectar);

    // Tramos de lejos a cerca, por grupos. La cola del camión está en el tramo nC.
    final nC = ((m.x - b * largoTramo) / largoTramo).floor().clamp(0, ver - 1);
    _topes.clear();
    var hasta = ver - 1;
    while (hasta > nC) {
      final desde = max(nC + 1, hasta - _porGrupo + 1);
      _grupo(k, cal, b, desde, hasta, frac);
      for (var e = hasta; e >= desde; e--) {
        _pintarCubeta(_planas[e]);
        _cosasTramo(cal, b + e, e, m, proyectar);
        _pintarCubeta(_cubetas[e]);
      }
      hasta = desde - 1;
    }
    _cables();
    // Lo que está bajo el camión y detrás: primero el suelo y las paredes.
    _grupo(k, cal, b, 0, nC, frac);
    for (var e = nC; e >= 0; e--) {
      _pintarCubeta(_planas[e]);
    }
    final atras = <(double, void Function())>[];
    for (var e = nC; e >= 0; e--) {
      for (final o in _cubetas[e]) {
        if (o.$1 > m.x + 250) {
          o.$2();
        } else {
          atras.add(o);
        }
      }
    }
    final (cx, cy, cs) = proyectar(m.x, m.y, 0);
    _camion(m, k, cx, cy, cs, dt);
    atras.sort((a, b) => b.$1.compareTo(a.$1));
    for (final o in atras) {
      o.$2();
    }
    _efectosCamion(m, k, cx, cy, cs);
  }

  void _pintarCubeta(List<(double, void Function())> l) {
    if (l.length > 1) l.sort((a, b) => b.$1.compareTo(a.$1));
    for (final o in l) {
      o.$2();
    }
  }

  // ------------------------------------------------------------ El cielo

  void _cieloCarrera(Carrera k, Mundo m) {
    final cal = _calle!;
    final cielo = Rect.fromLTWH(0, 0, _w, _hz + 40);
    _c.drawRect(cielo, Paint()..shader = Gradient.linear(cielo.topCenter, cielo.bottomCenter, const [Color(0xff2a80e8), Color(0xff7cc4f8), Color(0xffd4e8f4)], const [0, .7, 1]));
    final giro = k.rumboEn(m.x) * 3.0;
    // Al subir, los cerros lejanos bajan.
    final baja = min(170.0, k.alturaEn(m.x) * .004);
    void franja(Image im, double paralaje, double y, double alto) {
      final w = im.width.toDouble();
      var x0 = -((giro * paralaje) % w);
      if (x0 > 0) x0 -= w;
      for (var x = x0; x < _w; x += w) {
        _c.drawImageRect(im, Rect.fromLTWH(0, 0, w, im.height.toDouble()), Rect.fromLTWH(x, y - alto, w, alto), Paint()..filterQuality = FilterQuality.low);
      }
    }

    franja(cal.nubes!, .4, _hz - 120 + baja * .3, 300);
    franja(cal.cerros!, 1, _hz + 6 + baja, 420);
    _c.drawRect(Rect.fromLTWH(0, _hz + baja, _w, altoVista), Paint()..color = _niebla);
  }

  // ------------------------------------------------------------ El suelo y las paredes

  static Color _mezclar(int col, double f) => Color.lerp(Color(0xff000000 | col), _niebla, f)!;

  static int _oscurecer(int col) => Color.lerp(Color(0xff000000 | col), const Color(0xff000000), .12)!.toARGB32() & 0xffffff;

  /// Pinta el suelo y las paredes de los tramos [desde]..[hasta] (de lejos a cerca).
  void _grupo(Carrera k, _Calle cal, int b, int desde, int hasta, double frac) {
    var nv = 0, nt = 0, nn = 0;
    final pos = _pos, col = _col, tp = _tpos, tx = _tex, np = _npos, nc = _ncol;
    void tri(double x1, double y1, double x2, double y2, double x3, double y3, int c) {
      pos[nv * 2] = x1;
      pos[nv * 2 + 1] = y1;
      pos[nv * 2 + 2] = x2;
      pos[nv * 2 + 3] = y2;
      pos[nv * 2 + 4] = x3;
      pos[nv * 2 + 5] = y3;
      col[nv] = col[nv + 1] = col[nv + 2] = c;
      nv += 3;
    }

    // Trapecio: borde cercano (a1..b1 en y1) y lejano (a2..b2 en y2).
    void trap(double a1, double b1, double y1, double a2, double b2, double y2, int c) {
      tri(a1, y1, b1, y1, b2, y2, c);
      tri(a1, y1, b2, y2, a2, y2, c);
    }

    for (var e = hasta; e >= desde; e--) {
      final t = b + e;
      if (t >= k.n) continue;
      final y1 = _py[e], y2 = _py[e + 1];
      if (y2 >= y1) continue; // Escondido detrás de una loma.
      final sueloVisible = y2 <= altoVista + 2;
      final s1 = _ps[e], s2 = _ps[e + 1], c1 = _px[e], c2 = _px[e + 1];
      final z = t * largoTramo, dz = (e - frac) * largoTramo;
      final niebla = ((dz - 14000) / (_verTramos * largoTramo - 14000)).clamp(0.0, 1.0) * .9;
      int k2(int c) => _mezclar(c, niebla).toARGB32();
      final zona = cal.ruta.zona(t);
      final ciudad = zona.index <= Zona.barrio.index || zona == Zona.pilar;
      final franja = (t ~/ 3).isEven;
      // Lo de afuera, a cada lado.
      final (fueraI, fueraD) = switch (zona) {
        Zona.malecon => (0x8a5a3a, 0x2a78b8),
        Zona.salida => (0x6a9a3a, 0x6a9a3a),
        Zona.monte => (0x4a7a2e, 0x3a6a2a),
        Zona.derrumbe => (0x6a5c4c, 0x3a6a2a),
        _ => (0x9a948a, 0x9a948a),
      };
      final h1 = medioVia * s1, h2 = medioVia * s2, a1 = anchoAcera * s1, a2 = anchoAcera * s2;
      final ruta = cal.ruta, cruce = ruta.cruce(t);
      final plazaI = ruta.plazaEn(t, -1) != null, plazaD = ruta.plazaEn(t, 1) != null;
      if (sueloVisible) {
        const asfalto = 0x807e7a, piso = 0xd8c8b0;
        // La plaza Bermúdez es de concreto gris, con sus juntas.
        int pisoDe(int lado) => ruta.plazaEn(t, lado) == Plaza.bermudez ? (franja ? 0xb6b2aa : 0xaeaaa2) : piso;
        trap(-10, c1, y1, -10, c2, y2, k2(cruce ? asfalto : plazaI ? pisoDe(-1) : fueraI));
        trap(c1, _w + 10, y1, c2, _w + 10, y2, k2(cruce ? asfalto : plazaD ? pisoDe(1) : fueraD));
        // Las plazas: grama a los lados de la caminería.
        for (final (lado, hay) in [(-1.0, plazaI), (1.0, plazaD)]) {
          if (!hay || ruta.plazaEn(t, lado.toInt()) == Plaza.bermudez) continue;
          final b1 = medioVia + anchoAcera;
          for (final (d0, d1) in const [(500.0, 1600.0), (1900.0, 3400.0)]) {
            if (t % 12 == 0) continue; // Un caminito que cruza la grama.
            trap(c1 + lado * (b1 + d0) * s1, c1 + lado * (b1 + d1) * s1, y1, c2 + lado * (b1 + d0) * s2, c2 + lado * (b1 + d1) * s2, y2, k2(franja ? 0x5a9a3a : 0x529236));
          }
        }
        // El paseo del malecón: baldosas entre la acera y el muro del mar.
        final paseo = ruta.paseoEn(t);
        if (paseo > 0) {
          final b1 = medioVia + anchoAcera;
          trap(c1 + b1 * s1, c1 + (b1 + paseo) * s1, y1, c2 + b1 * s2, c2 + (b1 + paseo) * s2, y2, k2(franja ? 0xd8ccb8 : 0xcfc2ac));
          if (paseo > anchoPaseo) {
            // Plazoleta de la concha: dibujo de baldosas rojizas.
            trap(c1 + (b1 + 900) * s1, c1 + (b1 + paseo - 700) * s1, y1, c2 + (b1 + 900) * s2, c2 + (b1 + paseo - 700) * s2, y2, k2(franja ? 0xc89a78 : 0xd8b090));
          } else {
            trap(c1 + (b1 + 1300) * s1, c1 + (b1 + 1700) * s1, y1, c2 + (b1 + 1300) * s2, c2 + (b1 + 1700) * s2, y2, k2(0x6aa040));
          }
        }
        // Aceras (o el hombrillo de tierra en la montaña).
        final acera = ciudad
            ? (franja ? 0xc8beb0 : 0xc0b6a8)
            : zona == Zona.malecon
            ? 0xd8d0c0
            : 0x8a7a5a;
        if (!cruce) {
          trap(c1 - h1 - a1, c1 - h1, y1, c2 - h2 - a2, c2 - h2, y2, k2(acera));
          trap(c1 + h1, c1 + h1 + a1, y1, c2 + h2, c2 + h2 + a2, y2, k2(acera));
        }
        // Brocal amarillo en la ciudad.
        if ((ciudad || zona == Zona.malecon) && !cruce) {
          final br = 40 * s1, br2 = 40 * s2, kb = k2(franja ? 0xf0c020 : 0xe0b018);
          trap(c1 - h1 - br, c1 - h1, y1, c2 - h2 - br2, c2 - h2, y2, kb);
          trap(c1 + h1, c1 + h1 + br, y1, c2 + h2, c2 + h2 + br2, y2, kb);
        }
        // La calzada: nueva, destruida o gastada.
        final fresco = k.asfaltadoEn(z), roto = !fresco && k.danadoEn(z), monte = !ciudad && zona != Zona.malecon;
        final mancha = ((t * 2654435761) >> 7) & 7;
        final via = fresco
            ? (franja ? 0x2e3034 : 0x34363a)
            : roto
            ? [0x76726c, 0x6e6a64, 0x807a72, 0x6a665f][mancha & 3]
            : monte
            ? (franja ? 0x6e6e70 : 0x67676a)
            : (mancha == 0
                  ? 0x7c7a76
                  : franja
                  ? 0x8c8a86
                  : 0x85837f);
        trap(c1 - h1, c1 + h1, y1, c2 - h2, c2 + h2, y2, k2(via));
        if (roto && mancha > 4) {
          // Parches y grietas.
          final u = (mancha - 4) * .2 - .3;
          trap(c1 + (u - .25) * h1, c1 + (u + .2) * h1, y1, c2 + (u - .2) * h2, c2 + (u + .25) * h2, y2, k2(0x5e5a54));
        }
        // La calle vieja: parches, grietas y manchas. Solo se ven: no hacen nada (los huecos son
        // los únicos que dañan). El asfalto nuevo queda limpio.
        if (!fresco) {
          // Un cuadrilátero sobre la calzada de este tramo, en (lado, u): u = 0 el borde
          // cercano, 1 el lejano.
          void sobre(double la, double ua, double lb, double ub, double lc, double uc, double ld, double ud, int col) {
            double px(double l, double u) => c1 + (c2 - c1) * u + l * (s1 + (s2 - s1) * u);
            double py(double u) => y1 + (y2 - y1) * u;
            final kc = k2(col);
            tri(px(la, ua), py(ua), px(lb, ub), py(ub), px(lc, uc), py(uc), kc);
            tri(px(la, ua), py(ua), px(lc, uc), py(uc), px(ld, ud), py(ud), kc);
          }

          _desgaste(t, roto ? 1.0 : monte ? .55 : .8, sobre, finas: 14 * s1 > .7);
        }
        // Paso de cebra antes y después de cada bocacalle.
        if (!cruce && (ruta.cruce(t + 1) || ruta.cruce(t - 1))) {
          for (var k = -6; k < 6; k++) {
            final u0 = (k + .15) / 6, u1 = (k + .75) / 6;
            trap(c1 + u0 * h1, c1 + u1 * h1, y1, c2 + u0 * h2, c2 + u1 * h2, y2, k2(0xf0f0ec));
          }
        }
        // Rayas.
        final w1 = 22 * s1, w2 = 22 * s2;
        if (fresco) {
          for (final d in [-1.6, 1.6]) {
            trap(c1 + d * w1 - w1 / 2, c1 + d * w1 + w1 / 2, y1, c2 + d * w2 - w2 / 2, c2 + d * w2 + w2 / 2, y2, k2(0xffd020));
          }
          for (final sg in [-1.0, 1.0]) {
            trap(c1 + sg * (h1 - 2 * w1) - w1 / 2, c1 + sg * (h1 - 2 * w1) + w1 / 2, y1, c2 + sg * (h2 - 2 * w2) - w2 / 2, c2 + sg * (h2 - 2 * w2) + w2 / 2, y2, k2(0xf4f4f4));
          }
        } else if (t % 6 < 3 && !roto) {
          final raya = monte ? 0xe8c030 : 0xb8a868;
          trap(c1 - w1 / 2, c1 + w1 / 2, y1, c2 - w2 / 2, c2 + w2 / 2, y2, k2(raya));
          if (monte) {
            for (final sg in [-1.0, 1.0]) {
              trap(c1 + sg * (h1 - 2 * w1) - w1 / 2, c1 + sg * (h1 - 2 * w1) + w1 / 2, y1, c2 + sg * (h2 - 2 * w2) - w2 / 2, c2 + sg * (h2 - 2 * w2) + w2 / 2, y2, k2(0xe8e8e8));
            }
          }
        }
      }
      // Las paredes (fachadas, cerro, baranda…), del atlas. Las cercanas se parten en pedazos
      // para que el dibujo no se tuerza (cada triángulo estira la textura en línea recta).
      for (final lado in const [-1, 1]) {
        final v = (lado < 0 ? cal.varIzq : cal.varDer)[t];
        if (v < 0) continue;
        final u0 = (lado < 0 ? cal.uIzq : cal.uDer)[t], du = (lado < 0 ? cal.pasoIzq : cal.pasoDer)[t];
        final alto = altoFachadaMundo[v];
        final baranda = v == 17;
        final incl = fachadaInclinada(v) ? alto * .55 : 0.0;
        final afuera = baranda
            ? 60.0
            : v == 15
            ? anchoAcera + cal.ruta.paseoEn(t)
            : cal.ruta.plazaEn(t, lado) != null
            ? anchoAcera + fondoPlaza
            : anchoAcera;
        final col0 = (v % 4) * anchoFachada, fila = (v ~/ 4) * altoFachada;
        final ancho = (c1 - c2).abs() + (h1 - h2) + alto * (s1 - s2);
        final partes = (ancho / 45).ceil().clamp(1, 12);
        double? pb, py0, pt, pty, pu;
        // Lo que sobresale (tejado, marquesina o zinc): arriba se ve la cara de encima y el borde.
        final (hA, salA, bajaA, colA, bordeA) = aleroFachada[v];
        final conAlero = hA > 0 && dz < 36000;
        final ladoPared = lado * (medioVia + afuera), ladoAlero = lado * (medioVia + afuera - salA);
        final kArriba = k2(colA), kArriba2 = k2(_oscurecer(colA)), kBorde = k2(bordeA);
        double? ai, aiy, ao, aoy, ab;
        for (var j = 0; j <= partes; j++) {
          final u = j / partes;
          final dz = max(60.0, (e + u - frac) * largoTramo), s = _focal / dz;
          final off = _offs[e] + (_offs[e + 1] - _offs[e]) * u;
          final alt = k.altura[min(k.n, t)] + (k.altura[min(k.n, t + 1)] - k.altura[min(k.n, t)]) * u;
          final cc = _w / 2 + (off - _camLado) * s, yy = _hz + (_camAlto - alt) * s;
          final base = cc + lado * (medioVia + afuera) * s, top = base + lado * incl * s, ytop = yy - alto * s;
          final uu = lado < 0 ? u0 + du * u : 1 - u0 - du * u;
          final tu = col0 + uu * (anchoFachada - 1);
          if (j > 0) {
            void tv(double x, double y, double tu, double tw) {
              tp[nt * 2] = x;
              tp[nt * 2 + 1] = y;
              tx[nt * 2] = tu;
              tx[nt * 2 + 1] = tw;
              nt++;
            }

            final abajo = fila + altoFachada - .5, arriba = fila + .5;
            tv(pb!, py0!, pu!, abajo);
            tv(pt!, pty!, pu, arriba);
            tv(top, ytop, tu, arriba);
            tv(pb, py0, pu, abajo);
            tv(top, ytop, tu, arriba);
            tv(base, yy, tu, abajo);
            if (niebla > .03) {
              final kn = _niebla.withValues(alpha: niebla).toARGB32();
              for (final (xx, yv) in [(pb, py0), (pt, pty), (top, ytop), (pb, py0), (top, ytop), (base, yy)]) {
                np[nn * 2] = xx;
                np[nn * 2 + 1] = yv;
                nc[nn] = kn;
                nn++;
              }
            }
          }
          if (conAlero) {
            final xi = cc + ladoPared * s, yi = yy - hA * s;
            final xo = cc + ladoAlero * s, yo = yy - (hA - bajaA) * s, yb = yo + 45 * s;
            if (j > 0 && nn < np.length ~/ 2 - 12) {
              void q(double x1, double y1, double x2, double y2, double x3, double y3, double x4, double y4, int k) {
                for (final (xx, yv) in [(x1, y1), (x2, y2), (x3, y3), (x1, y1), (x3, y3), (x4, y4)]) {
                  np[nn * 2] = xx;
                  np[nn * 2 + 1] = yv;
                  nc[nn] = k;
                  nn++;
                }
              }

              q(ai!, aiy!, xi, yi, xo, yo, ao!, aoy!, (t * 12 + j).isEven ? kArriba : kArriba2);
              q(ao, aoy, xo, yo, xo, yb, ao, ab!, kBorde);
            }
            ai = xi;
            aiy = yi;
            ao = xo;
            aoy = yo;
            ab = yb;
          }
          pb = base;
          py0 = yy;
          pt = top;
          pty = ytop;
          pu = tu;
        }
      }
      if (nv > _pos.length ~/ 2 - 200 || nt > _tpos.length ~/ 2 - 300 || nn > _npos.length ~/ 2 - 600) break;
    }
    if (nv > 0) {
      _c.drawVertices(Vertices.raw(VertexMode.triangles, Float32List.sublistView(pos, 0, nv * 2), colors: Int32List.sublistView(col, 0, nv)), BlendMode.dst, Paint());
    }
    if (nt > 0) {
      _c.drawVertices(
        Vertices.raw(VertexMode.triangles, Float32List.sublistView(tp, 0, nt * 2), textureCoordinates: Float32List.sublistView(tx, 0, nt * 2)),
        BlendMode.srcOver,
        Paint()..shader = cal.sombreador,
      );
    }
    if (nn > 0) {
      _c.drawVertices(Vertices.raw(VertexMode.triangles, Float32List.sublistView(np, 0, nn * 2), colors: Int32List.sublistView(nc, 0, nn)), BlendMode.dst, Paint());
    }
  }

  // ------------------------------------------------------------ Lo fijo de cada tramo

  void _cosasTramo(_Calle cal, int t, int e, Mundo m, (double, double, double) Function(double, double, double) proyectar) {
    if (t >= cal.cosas.length) return;
    final l = cal.cosas[t];
    if (l.isEmpty) return;
    final z = t * largoTramo;
    for (final o in l) {
      final (x, y, s) = proyectar(z, o.lado, 0);
      switch (o.tipo) {
        case 'poste':
          _pegarMolde('poste', x, y, s, espejo: o.lado > 0);
          _topes.add((t, o.lado < 0 ? -1 : 1, x + (o.lado < 0 ? 1 : -1) * 0, y - 2450 * s, s));
        case 'toldo' || 'carro' || 'gente' || 'banco':
          _pegarMolde('${o.tipo}${o.v}', x, y, s, esc: o.esc);
        case 'zamuroAlto':
          // Posado arriba; casi todos quietos, alguno abre las alas al sol o mira hacia abajo.
          final (xa, ya, sa) = proyectar(z, o.lado, o.v.toDouble());
          final pose = t % 3 == 0 ? 2 : ((_t * .5 + t * .7) % 6 < 1 ? 1 : 0);
          _pegarMolde('zamuroP$pose', xa, ya, sa, espejo: o.lado > 0);
        case 'zamuroCalle':
          final dz = z - m.x, fase = t * .37 + o.lado * .001;
          if (dz < 3400) {
            // El camión se acerca: alzan vuelo hacia afuera de la calle.
            final u = ((3400 - dz) / 3400).clamp(0.0, 1.0);
            final (xv, yv, sv) = proyectar(z + u * 1500, o.lado + o.lado.sign * u * 900, 40 + u * u * 2200);
            final ala = ((_t * 12 + fase * 10).floor()) % 4, f = 1.6 * sv;
            const b = Rect.fromLTWH(-140, -120, 280, 140);
            final im = _sprite('zf${ala}falsefalse', b, 1, (c) => dibujarZamuroFrente(Pincel(c, 1), ala: const <double>[-1, -.3, .6, 1][ala]));
            _pegarRapido(im, Rect.fromLTWH(xv + b.left * f, yv + b.top * f, b.width * f, b.height * f));
          } else {
            // Caminando de aquí para allá y picoteando.
            final (xc, yc, sc) = proyectar(z, o.lado + sin(_t * .7 + fase) * 50, 0);
            final pose = (_t * 1.4 + fase) % 2 < 1 ? 0 : 1;
            _pegarMolde('zamuroP$pose', xc, yc, sc, espejo: cos(_t * .7 + fase) < 0);
          }
        case 'carroLado':
          _pegarMolde('carro${o.v}', x, y, s, esc: o.esc);
        case 'esquina':
          // La pared de la casa de la esquina que da a la calle que cruza: de frente a la cámara.
          final alto = altoFachadaMundo[o.v], ancho = 2600.0;
          final x2 = x + o.lado.sign * ancho * s;
          if (ancho * s < 2 || max(x, x2) < -20 || min(x, x2) > _w + 20) break;
          final col0 = (o.v % 4) * anchoFachada, fila = (o.v ~/ 4) * altoFachada;
          final src = Rect.fromLTWH(col0 + 1, fila + 1, anchoFachada * .62, altoFachada - 2);
          final dst = Rect.fromLTRB(min(x, x2), y - alto * s, max(x, x2), y);
          final pinta = Paint()
            ..filterQuality = FilterQuality.low
            ..colorFilter = const ColorFilter.mode(Color(0x30000000), BlendMode.srcATop);
          _c.drawImageRect(cal.atlas!, src, dst, pinta);
          final (hA, salA, bajaA, colA, bordeA) = aleroFachada[o.v];
          if (hA > 0) {
            final ya = y - hA * s, yb = y - (hA - bajaA) * s;
            final xa = x - o.lado.sign * salA * s;
            _c.drawPath(
              Path()..addPolygon([Offset(xa, yb), Offset(x2, yb), Offset(x2, ya - 4), Offset(xa, ya - 4)], true),
              Paint()..color = Color(0xff000000 | bordeA),
            );
          }
        case 'chevron':
          _pegarMolde('chevron${o.v}', x, y, s);
        default:
          // Lo que tiene letras o colores en orden no se voltea.
          const derechos = {'concha', 'portico', 'estatua', 'placa0', 'placa1'};
          _pegarMolde(o.tipo, x, y, s, esc: o.esc, espejo: o.lado > 0 && !derechos.contains(o.tipo));
      }
    }
  }

  /// Los cables entre poste y poste de cada acera (y alguno que cruza la calle).
  void _cables() {
    if (_topes.length < 2) return;
    final camino = Path();
    for (final lado in const [-1, 1]) {
      (int, int, double, double, double)? antes;
      for (final p in _topes) {
        if (p.$2 != lado) continue;
        if (antes != null && (antes.$1 - p.$1).abs() <= 12) {
          for (var k = 0; k < 3; k++) {
            final ya = antes.$4 + k * 40 * antes.$5, yb = p.$4 + k * 40 * p.$5;
            final cae = (antes.$3 - p.$3).abs() * .1 + 6;
            camino
              ..moveTo(antes.$3, ya)
              ..quadraticBezierTo((antes.$3 + p.$3) / 2, (ya + yb) / 2 + cae, p.$3, yb);
          }
        }
        antes = p;
      }
    }
    // Uno que cruza la calle cada tanto.
    for (final p in _topes) {
      if (p.$2 != -1 || p.$1 % 30 != 0) continue;
      for (final q in _topes) {
        if (q.$2 == 1 && (q.$1 - p.$1 - 5).abs() <= 1) {
          camino
            ..moveTo(p.$3, p.$4)
            ..quadraticBezierTo((p.$3 + q.$3) / 2, (p.$4 + q.$4) / 2 + 30, q.$3, q.$4);
        }
      }
    }
    _c.drawPath(
      camino,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xcc1a1a22),
    );
  }

  /// Un número al azar, siempre el mismo para (a, b).
  static int _hash(int a, int b) {
    var x = (a * 0x27d4eb2d) ^ (b * 0x165667b1) ^ 0x5bd1e995;
    x = ((x ^ (x >> 15)) * 0x2c1b3c6d) & 0xffffffff;
    return (x ^ (x >> 13)) & 0x7fffffff;
  }

  /// Entre 0 y 1, siempre el mismo para (a, b).
  static double _azar(int a, int b) => _hash(a, b) % 10000 / 10000;

  /// El desgaste de la calzada en el tramo [t]: parches de asfalto (de varios tonos, con su
  /// junta), grietas a lo largo y de lado a lado, piel de cocodrilo y manchas de aceite.
  /// [cuanto]: 1 en la calle destruida, menos en la gastada. [finas]: las grietas se alcanzan a ver
  /// (de lejos no se dibujan). Solo es dibujo: no choca con nada.
  void _desgaste(int t, double cuanto, void Function(double, double, double, double, double, double, double, double, int) sobre, {required bool finas}) {
    const ancho = medioVia - 120;
    // Una raya quebrada de (la, ua) a (lb, ub), de [g] de grueso (en unidades del mundo).
    void raja(double la, double ua, double lb, double ub, double g, int col) {
      final dl = lb - la, dz = (ub - ua) * largoTramo, d = max(1.0, sqrt(dl * dl + dz * dz));
      final nl = -dz / d * g / 2, nu = dl / d * g / 2 / largoTramo;
      sobre(la - nl, ua - nu, lb - nl, ub - nu, lb + nl, ub + nu, la + nl, ua + nu, col);
    }

    // Parches: bloques de 6 tramos; cada uno puede tener uno, de 2 a 5 tramos de largo.
    final bp = t ~/ 6, hp = _hash(bp, 11);
    if (hp % 100 < 30 + 45 * cuanto) {
      final t0 = bp * 6 + (_azar(bp, 12) * 2).floor(), largo = 2 + (_azar(bp, 13) * 4).floor();
      if (t >= t0 && t < t0 + largo) {
        final centro = (_azar(bp, 14) - .5) * 1700, medio = 140 + _azar(bp, 15) * 380;
        // Los bordes un poco torcidos (hechos a mano), iguales en el tramo de al lado.
        double borde(int tt, int lado) => centro + lado * medio + (_azar(tt, 16 + lado) - .5) * 70;
        final ua = t == t0 ? _azar(bp, 17) * .5 : 0.0, ub = t == t0 + largo - 1 ? .5 + _azar(bp, 18) * .5 : 1.0;
        final ia = borde(t, -1), da = borde(t, 1), ib = borde(t + 1, -1), db = borde(t + 1, 1);
        const tonos = [0x55534f, 0x494846, 0x6b6964, 0x5f5c57, 0x75726c];
        final tono = tonos[_hash(bp, 19) % tonos.length];
        // La junta (más oscura) y el parche encima.
        const j = 16.0, ju = j / largoTramo;
        sobre(ia - j, max(0, ua - ju), da + j, max(0, ua - ju), db + j, min(1, ub + ju), ib - j, min(1, ub + ju), 0x3e3c39);
        sobre(ia, ua, da, ua, db, ub, ib, ub, tono);
        // Un parche sobre otro, más chico, a veces.
        if (_hash(bp, 20) % 3 == 0 && finas) {
          final c2 = centro + (_azar(bp, 21) - .5) * medio, m2 = medio * .35;
          sobre(c2 - m2, max(ua, .15), c2 + m2, max(ua, .15), c2 + m2, min(ub, .85), c2 - m2, min(ub, .85), tono == 0x494846 ? 0x5f5c57 : 0x494846);
        }
      }
    }
    if (!finas) return;
    const grieta = 0x3a3835;
    // Grietas a lo largo: bloques de 9 tramos, quebradas, con cortes.
    final bl = t ~/ 9;
    if (_hash(bl, 23) % 100 < 25 + 50 * cuanto) {
      final base = (_azar(bl, 24) - .5) * 2 * ancho;
      double donde(int tt) => (base + sin(tt * 1.7 + bl) * 70 + (_azar(tt, 25) - .5) * 60).clamp(-ancho, ancho);
      if (_hash(t, 26) % 6 != 0) raja(donde(t), 0, donde(t + 1), 1, 12 + 6 * cuanto, grieta);
      // Una rama que se abre hacia un lado.
      if (_hash(t, 27) % 7 == 0) {
        final l0 = donde(t), s = _hash(t, 28).isEven ? 1 : -1;
        raja(l0, .3, l0 + s * (120 + _azar(t, 29) * 220), .9, 9, grieta);
      }
    }
    // Grietas de lado a lado, algo torcidas.
    if (_hash(t, 31) % 100 < 6 + 16 * cuanto) {
      final la = (_azar(t, 32) - .5) * 2 * ancho, largo = 300 + _azar(t, 33) * 900;
      final lb = (la + (la > 0 ? -largo : largo)).clamp(-ancho, ancho), u0 = .15 + _azar(t, 34) * .5, du = (_azar(t, 35) - .5) * .5;
      final lm = (la + lb) / 2 + (_azar(t, 36) - .5) * 120, um = u0 + du / 2 + (_azar(t, 37) - .5) * .2;
      raja(la, u0, lm, um, 11, grieta);
      raja(lm, um, lb, u0 + du, 11, grieta);
    }
    // Piel de cocodrilo: una red de grietas cortas.
    if (_hash(t, 41) % 100 < 4 + 18 * cuanto) {
      final lc = (_azar(t, 42) - .5) * 1700;
      for (var i = 0; i < 6; i++) {
        final la = lc + (_azar(t, 43 + i) - .5) * 420, ua = _azar(t, 50 + i) * .8;
        final lb = la + (_azar(t, 57 + i) - .5) * 220, ub = (ua + .1 + _azar(t, 64 + i) * .4).clamp(0.0, 1.0);
        raja(la, ua, lb, ub, 8, 0x45423e);
      }
    }
    // Manchas de aceite y de humedad, por donde pasan los carros.
    if (_hash(t, 71) % 100 < 5 + 6 * cuanto) {
      final lc = const [-850.0, -300.0, 300.0, 850.0][_hash(t, 72) % 4] + (_azar(t, 73) - .5) * 100, m = 90 + _azar(t, 74) * 120;
      sobre(lc - m, .2, lc + m * .8, .25, lc + m, .75, lc - m * .7, .8, 0x6a6863);
      sobre(lc - m * .45, .35, lc + m * .4, .38, lc + m * .5, .62, lc - m * .4, .66, 0x5a5855);
    }
  }

  // ------------------------------------------------------------ Lo que se mueve

  void _meterCosas(Mundo m, Carrera k, void Function(double, void Function(), {bool plana}) meter, (double, double, double) Function(double, double, double) proyectar) {
    final lejos = m.x + _verTramos * largoTramo;
    // Huecos.
    for (final h in k.hoyos) {
      if (h.z < m.x - _distCam || h.tapado) continue;
      if (h.z > lejos) break;
      meter(h.z, plana: true, () {
        // El dibujo trae el borde roto y las grietas alrededor: se agranda para que el hueco en
        // sí quede del tamaño con que choca la rueda.
        const borde = 1.5;
        final (x, yc, s) = proyectar(h.z - h.r * borde, h.lado, 0);
        final (_, yl, _) = proyectar(h.z + h.r * borde, h.lado, 0);
        final w = h.r * 2 * s * 1.1 * borde;
        if (w < 1.5) return;
        final v = ((h.z * .37).round() + (h.lado * 1.3).round()).abs() % variantesHueco;
        _pegarRapido(_molde('hueco$v'), Rect.fromLTRB(x - w / 2, yl, x + w / 2, max(yl + 1, yc)));
      });
    }
    // Rayas de parada (antes y después de la zona de asfaltado).
    for (final p in m.postes) {
      if (p.listo) continue;
      for (final z in [p.x - antesCheck, p.x + despuesCheck]) {
        if (z < m.x - _distCam || z > lejos) continue;
        meter(z, plana: true, () {
          final (xa, ya, _) = proyectar(z, -medioVia, 0);
          final (xb, _, _) = proyectar(z, medioVia, 0);
          final (xc, yc, _) = proyectar(z + 90, -medioVia, 0);
          final (xd, _, _) = proyectar(z + 90, medioVia, 0);
          _c.drawPath(Path()..addPolygon([Offset(xa, ya), Offset(xb, ya), Offset(xd, yc), Offset(xc, yc)], true), Paint()..color = const Color(0xeefafafa));
        });
      }
    }
    // Mangos.
    for (final g in m.mangos) {
      if (g.tomado || g.x < m.x - _distCam) continue;
      if (g.x > lejos) continue;
      meter(g.x, () {
        final (x, y, s) = proyectar(g.x, g.y, 420 + sin(_t * 4 + g.x) * 40);
        final r = 260 * s;
        if (r < 1) return;
        _pegarRapido(_sprite('mango${g.dorado}', const Rect.fromLTWH(-52, -52, 104, 104), 1.5, (c) => dibujarMango(Pincel(c, 1), 0, g.dorado)), Rect.fromCircle(center: Offset(x, y), radius: r));
      });
    }
    // Autobuses.
    for (final o in k.buses) {
      if (o.z < m.x - _distCam - largoBus || o.z > lejos) continue;
      meter(o.z, () {
        final (x, y, s) = proyectar(o.z, o.b.lado, 0);
        _sombraCalle(x, y, 600 * s);
        _pegarMolde('bus${o.b.blanco}', x, y, s);
      });
    }
    // El deportivo.
    final dep = k.deportivo;
    if (dep.estado != 'espera' && dep.z > m.x - _distCam && dep.z < lejos) {
      meter(dep.z, () {
        final (x, y, s) = proyectar(dep.z, dep.lado, 0);
        final f = 1.75 * s;
        const b = Rect.fromLTWH(-160, -150 * altoDeportivo, 320, 150 * altoDeportivo + 5);
        if (b.width * f < 2) return;
        _sombraCalle(x, y, 340 * f);
        final frenando = dep.velo < veloCamion * .8;
        final im = _sprite('deportivo$frenando', b, 1.2, (c) => dibujarDeportivoAtras(Pincel(c, 1), freno: frenando));
        _pegarRapido(im, Rect.fromLTWH(x + b.left * f, y + b.top * f, b.width * f, b.height * f));
      });
    }
    // Animales.
    for (final a in k.animales) {
      if (a.estado == 'fuera' || a.z < m.x - _distCam || a.z > lejos) continue;
      meter(a.z, () {
        final (x, y, s) = proyectar(a.z, a.lado, a.h);
        switch (a.plaga) {
          case Plaga.zamuro:
            final muerto = a.estado == 'cae', pica = a.estado == 'pica' || (a.estado == 'acecha' && a.reloj < .7);
            final int ala = muerto ? 0 : (a.t * 7).floor() % 4;
            final im = _sprite(
              'zf$ala$pica$muerto',
              const Rect.fromLTWH(-140, -120, 280, 140),
              1,
              (c) => dibujarZamuroFrente(Pincel(c, 1), ala: const <double>[-1, -.3, .6, 1][ala], pica: pica, muerto: muerto),
            );
            final f = 3.6 * s;
            _sombraCalle(proyectar(a.z, a.lado, 0).$1, proyectar(a.z, a.lado, 0).$2, 300 * s);
            _c.save();
            _c.translate(x, y);
            if (muerto) _c.rotate(a.reloj * 4);
            _pegarRapido(im, Rect.fromLTWH(-140 * f, -120 * f, 280 * f, 140 * f));
            _c.restore();
            if (pica && (_t * 8).floor().isEven) _brillo(x, y - 40 * f, 70 * f, const Color(0x66ff4020));
            if (a.estado == 'acecha' && a.reloj < 1.2 && (_t * 6).floor().isEven) {
              texto(_c, '!', Offset(x, y - 150 * f - 20), 44, al: TextAlign.center, color: const Color(0xffff5030));
            }
          case Plaga.mono:
            final muerto = a.estado == 'cae';
            final im = _sprite('mono${a.lanza > .3}$muerto', const Rect.fromLTWH(-56, -100, 112, 140), 1.2, (c) => dibujarMono(Pincel(c, 1), t: .3, lanza: a.lanza > .3 ? 1 : 0, muerto: muerto));
            final f = 3.5 * s;
            _c.save();
            _c.translate(x, y);
            if (a.lado > 0) _c.scale(-1, 1);
            _pegarRapido(im, Rect.fromLTWH(-56 * f, -100 * f, 112 * f, 140 * f));
            _c.restore();
          case Plaga.serpiente:
            final q = (a.t * 6).floor() % 4;
            final im = _sprite('serp$q', const Rect.fromLTWH(-115, -40, 260, 52), 1, (c) => dibujarSerpienteCruza(Pincel(c, 1), t: q / 4 * pi / 4.5));
            final f = 3.0 * s;
            _c.save();
            _c.translate(x, y);
            if (a.dir < 0) _c.scale(-1, 1);
            _pegarRapido(im, Rect.fromLTWH(-115 * f, -40 * f, 260 * f, 52 * f));
            _c.restore();
        }
      });
    }
    // La mira: el animal al que va a ir el próximo disparo.
    final ap = k.apuntado;
    if (ap != null && ap.vivo) {
      meter(ap.z + 1, () {
        final (x, y, s) = proyectar(ap.z, ap.lado, ap.h + (ap.plaga == Plaga.mono ? 60 : -60));
        final r = max(16.0, 230 * s) * (1 + sin(_t * 8) * .08);
        final pinta = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xddff4030);
        _c.drawCircle(Offset(x, y), r, pinta);
        for (var i = 0; i < 4; i++) {
          final a = i * pi / 2 + _t * 1.5;
          _c.drawLine(Offset(x + cos(a) * r * .7, y + sin(a) * r * .7), Offset(x + cos(a) * r * 1.25, y + sin(a) * r * 1.25), pinta);
        }
      });
    }
    // Carros que vienen de frente.
    for (final c in k.carros) {
      if (c.estado == 'espera' || c.estado == 'fuera' || c.z > lejos || c.z < m.x + 300) continue;
      meter(c.z, () {
        final (x, y, s) = proyectar(c.z, c.lado, 0);
        _sombraCalle(x, y, 560 * s);
        // Los estacionados del lado derecho miran hacia adelante: se les ve la cola.
        final cola = c.parado && c.lado > 0;
        final f = (cola ? 1.55 : 1.9) * s;
        final b = cola ? const Rect.fromLTWH(-140, -195, 280, 200) : const Rect.fromLTWH(-150, -205, 300, 210);
        final im = cola
            ? _sprite('atras${c.color}', b, 1, (cv) => dibujarCarroAtras(Pincel(cv, 1), c.color))
            : _sprite('frente${c.color}', b, 1, (cv) => dibujarCarroFrente(Pincel(cv, 1), c.color));
        _c.save();
        _c.translate(x, y);
        if (c.giro != 0) _c.rotate(c.giro * .5);
        _pegarRapido(im, Rect.fromLTWH(b.left * f, b.top * f, b.width * f, b.height * f));
        _c.restore();
        // Los faros se ven desde lejos.
        if (c.estado == 'viene' && !c.parado && s < .2) {
          for (final d in const [-98.0, 98.0]) {
            _brillo(x + d * f, y - 68 * f, max(6.0, 60 * f), const Color(0x99fff4c0));
          }
        }
      });
    }
    // Piedras de los monos, con su sombra donde van a caer.
    for (final p in k.piedras) {
      meter(p.z, () {
        final (x, y, s) = proyectar(p.z, p.lado, p.h);
        final (sx, sy, _) = proyectar(p.z1, p.l1, 0);
        _sombraCalle(sx, sy, 260 * s * (.4 + p.u));
        _pegarMolde('piedra', x, y + 28 * 4.5 * s, s);
      });
    }
    // Rocas del derrumbe.
    for (final o in k.rocas) {
      if (o.z > lejos) continue;
      meter(o.z, () {
        final (x, y, s) = proyectar(o.z, o.lado, 0);
        final f = 2.2 * tamanoRoca * s;
        _sombraCalle(x, y, 380 * tamanoRoca * s);
        if (o.rota >= 0) {
          // Se parte en pedazos.
          for (var i = 0; i < 7; i++) {
            final a = i * 0.9, d = o.rota * 700 * tamanoRoca * s;
            final im = _molde('piedra');
            _pegarRapido(im, Rect.fromCircle(center: Offset(x + cos(a) * d, y - 150 * f + sin(a) * d * .6 + o.rota * o.rota * 900 * s), radius: 70 * tamanoRoca * s));
          }
          return;
        }
        final bote = (sin(o.t * 6)).abs() * 60 * tamanoRoca * s;
        final im = _sprite('roca', const Rect.fromLTWH(-170, -320, 340, 340), .9, (c) => dibujarRocaGrande(Pincel(c, 1), 0));
        _c.save();
        _c.translate(x, y - 150 * f - bote);
        _c.rotate(-o.giro);
        _pegarRapido(im, Rect.fromLTWH(-170 * f, -170 * f, 340 * f, 340 * f));
        _c.restore();
        // Polvo.
        _mancha(
          Rect.fromCenter(center: Offset(x, y - 40 * f), width: 520 * f, height: 160 * f),
          const Color(0x55c8b498),
          mezcla: BlendMode.srcOver,
        );
      });
    }
    // Disparos.
    for (final d in k.disparos) {
      meter(d.z, () {
        final (x, y, s) = proyectar(d.z, d.lado, d.h);
        final r = max(4.0, 120 * s);
        _brillo(x, y, r * 2.4, coloresElemento[d.poder.elemento]!.$2.withValues(alpha: .8));
        _c.drawCircle(Offset(x, y), r * .55, Paint()..color = const Color(0xffffffff));
      });
    }
    // El camión de asfalto estacionado en cada zona; riega cuando el carro se detiene a su lado.
    for (var i = 0; i < k.fresco.length; i++) {
      final z = k.zAsfaltadora(i);
      if (z + largoAsfaltadora < m.x - _distCam || z > lejos) continue;
      meter(z, () {
        final (x, y, s) = proyectar(z, ladoAsfaltadora, 0);
        final f = 1.75 * s;
        if (cajaCamion.width * f < 2) return;
        _sombraCalle(x, y + 4, 380 * f);
        _c.save();
        _c.translate(x, y);
        _c.scale(f);
        _pegarRapido(_sprite('camionfalse0', cajaCamion, 1.2, (c) => dibujarCamion(Pincel(c, 1))), cajaCamion);
        // Las licuadoras del techo, alternando: se ve desde lejos que allí es.
        final gira = (_t * 3).floor() % 2;
        _brillo(gira == 0 ? -88 : 88, -388, 40, const Color(0xaaffa020));
        if (k.asfaltando == i) dibujarRiego(_c, _t);
        _c.restore();
      });
    }
    // La mascota, corriendo al lado del carro.
    final pet = m.mascota;
    if (pet != null && !mascotaVuela(pet) && m.muerto < 0) {
      meter(k.petZ, () {
        final (x, y, s) = proyectar(k.petZ, k.petLado, 0);
        final f = 2.0 * s;
        _sombraCalle(x, y, 90 * f);
        final corre = m.vx > 60, acc = m.petAccion > .3 || m.burbuja > 0;
        final q = corre ? (k.petPaso * 4).floor() % 4 : 0;
        const b = Rect.fromLTWH(-46, -104, 92, 110);
        final im = _sprite('corre$pet$q$acc', b, 2.2, (c) {
          conContorno(c, 2, (p) => pet == 'michu' ? dibujarMichuCorre(p, paso: q / 4, accion: acc ? 1 : 0) : dibujarTsunamiCorre(p, paso: q / 4, accion: acc ? 1 : 0));
        });
        _pegarRapido(im, Rect.fromLTWH(x + b.left * f, y + b.top * f, b.width * f, b.height * f));
        if (m.burbuja > 0) _brillo(x, y - 50 * f, 70 * f, const Color(0x557dffa0));
      });
    }
    // El fantasma del récord: un carro transparente.
    final g = fantasma;
    if (g != null && !m.gano) {
      final p = g.en(m.tiempo);
      if (p != null && !p.oculto && p.modo == Modo.camion && (p.x - m.x).abs() > 20 && p.x < lejos && p.x > m.x - _distCam + 300) {
        meter(p.x, () {
          final (x, y, s) = proyectar(p.x, p.y, 0);
          final f = 1.8 * s;
          const b = cajaMalibu;
          final im = _silueta('malibu', b, (c) => dibujarMalibu(Pincel(c, 1), chofer: (cc) => dibujarChofer(cc, _ropaFantasma ?? Atuendo())));
          _pegarRapido(im, Rect.fromLTWH(x + b.left * f, y + b.top * f, b.width * f, b.height * f), Paint()..color = const Color(0x99ffffff));
          texto(_c, g.nombre, Offset(x, y + b.top * f - 14), 18, al: TextAlign.center, ancho: 300, color: const Color(0xdda8ecff));
        });
      }
    }
    // El rival del duelo: su Malibú verde (para no confundirlo con el propio), con su chofer
    // vestido como él.
    final d = duelo, ropa = _ropaRival;
    final r = d?.poseRival();
    if (d != null && ropa != null && r != null && !r.oculto && r.modo == Modo.camion && r.x < lejos && r.x > m.x - _distCam + 300) {
      meter(r.x, () {
        final (x, y, s) = proyectar(r.x, r.y, 0);
        final f = 1.8 * s;
        const b = cajaMalibu;
        if (b.width * f < 2) return;
        _sombraCalle(x, y + 4, 380 * f);
        final cuadro = ((r.x / 120) % 1 * 4).floor();
        final im = _malibuRival(cuadro, ropa);
        _pegarRapido(im, Rect.fromLTWH(x + b.left * f, y + b.top * f, b.width * f, b.height * f));
        if (d.escudoRival) {
          final o = Rect.fromCenter(center: Offset(x, y - 110 * f), width: 430 * f, height: 270 * f);
          _c.drawOval(o, Paint()..shader = Gradient.radial(o.center, 215 * f, const [Color(0x0d9fe4ff), Color(0x409fe4ff), Color(0x999fe4ff)], const [0, .8, 1]));
        }
        final sp = d.superRival, pet = d.mascotaRival;
        if (sp != null) _brillo(x, y - 110 * f, 260 * f, Color(sp.color).withValues(alpha: .4));
        if (pet != null) {
          _c.save();
          _c.translate(x, y);
          _c.scale(f);
          _mascotaEspalda(pet, d.graciaRival, r.x / 260);
          _c.restore();
        }
        texto(_c, d.rival.nombre, Offset(x, y + b.top * f - 14), 18, al: TextAlign.center, ancho: 300, color: const Color(0xffffb347));
      });
    }
  }

  Image _malibuRival(int cuadro, Atuendo ropa) =>
      _rivales['malibu$cuadro'] ??= Pintor._crearSprite(cajaMalibu, 1.2, (c) => dibujarMalibu(Pincel(c, 1), rueda: cuadro / 4, chofer: (cc) => dibujarChofer(cc, ropa), carroceria: verdeMalibu));

  void _sombraCalle(double x, double y, double ancho) {
    if (ancho < 2) return;
    _c.drawOval(Rect.fromCenter(center: Offset(x, y), width: ancho, height: ancho * .18), Paint()..color = const Color(0x55000000));
  }

  // ------------------------------------------------------------ El carro y su chofer

  /// El Malibú del jugador: lo maneja él (se le ve por el vidrio de atrás). El poder sale por
  /// delante del carro, sin brazo.
  void _camion(Mundo m, Carrera k, double x, double y, double s, double dt) {
    final f = 1.8 * s;
    final frena = m.entrada.abajo || m.vx < 1 && !m.gano;
    final sacude = k.golpe > 0 ? sin(_t * 70) * k.golpe * 14 : 0.0;
    final bache = m.vx > 100 ? sin(_t * 23) * 1.2 : 0.0;
    _sombraCalle(x, y + 4, 380 * f);
    _c.save();
    _c.translate(x + sacude, y + bache);
    _c.rotate(k.giro * .025 + (k.golpe > 0 ? sin(_t * 50) * k.golpe * .05 : 0));
    _c.scale(f);
    final cuadro = ((m.x / 120) % 1 * 4).floor();
    final ropa = atuendo, id = identityHashCode(ropa);
    final agacha = k.picado > 0 || m.muerto >= 0;
    _pegarRapido(
      _sprite('malibu$id$frena$cuadro$agacha', cajaMalibu, 1.2, (c) {
        dibujarMalibu(Pincel(c, 1), freno: frena, rueda: cuadro / 4, chofer: (cc) => dibujarChofer(cc, ropa, agacha: agacha ? 1 : 0));
      }),
      cajaMalibu,
    );
    if (mascotaVuela(m.mascota)) _mascotaEspalda(m.mascota!, m.petAccion, 0);
    if (m.resucitando) {
      _c.save();
      _c.translate(0, -120);
      _c.scale(1.7);
      dibujarRenacer(_c, _t, m.muerto / duraRenacer);
      _c.restore();
    }
    // Turbo: llamarada por el tubo de escape.
    final turbo = ((m.vx - veloCamion - 300) / 1500).clamp(0.0, 1.0);
    if (turbo > 0 && !frena) {
      final largo = (50 + 34 * sin(_t * 41)) * turbo;
      _llama
        ..reset()
        ..moveTo(-124, -26)
        ..quadraticBezierTo(-112, largo * 1.1 - 20, -100, -26)
        ..close();
      _c.drawPath(_llama, _pintaLlama);
      _brillo(-112, -12 + largo * .3, 26 + largo * .5, const Color(0x88ff9020));
    }
    // Escudo (o la burbuja de Tsunami) alrededor del carro.
    if (m.escudo || m.burbuja > 0) {
      final k2 = m.burbuja > 0 ? const Color(0xff7dffa0) : const Color(0xff9fe4ff);
      final r = Rect.fromCenter(center: const Offset(0, -110), width: 430, height: 270);
      _c.drawOval(r, Paint()..shader = Gradient.radial(r.center, 215, [k2.withValues(alpha: .05), k2.withValues(alpha: .25), k2.withValues(alpha: .6)], const [0, .8, 1]));
    }
    // Plumas cuando un zamuro le acaba de picar al chofer.
    if (k.picado > 0) {
      for (var i = 0; i < 6; i++) {
        final u = 1 - k.picado / .6, a = i * 1.05;
        _c.save();
        _c.translate(xChofer + cos(a) * (20 + u * 70), -190 + sin(a) * 30 + u * 60);
        _c.rotate(a + u * 3);
        _c.drawOval(const Rect.fromLTWH(-9, -3, 18, 6), Paint()..color = Color.fromRGBO(40, 40, 48, 1 - u));
        _c.restore();
      }
    }
    _c.restore();
  }

  /// La mascota junto al carro, de espaldas como el chofer. (0,0) es el pie del carro. Las que
  /// corren solo se dibujan así con el rival ([paso]): la propia va aparte, esquivando cosas.
  void _mascotaEspalda(String id, double accion, double paso) {
    _c.save();
    switch (id) {
      case 'kody': // Sobre el carro.
        _c.translate(0, cajaMalibu.top - 30 + sin(_t * 3) * 8);
        _c.scale(1.7);
        dibujarKodyEspalda(Pincel(_c, 1), aleteo: _t * 2.2 % 1, accion: accion);
      case 'drago': // A un lado, para no tapar el carril por donde se va.
        _c.translate(-165, cajaMalibu.top + 24 + sin(_t * 2.6) * 8);
        _c.scale(1.15);
        dibujarAuraDrago(_c, _t);
        final q = (_t * 2.4 * 12).floor() % 12;
        _pegar(_sprite('pet/dragoE/$q', cajaDragoEspalda, 2, (c) => dibujarDragoEspalda(Pincel(c, 1), aleteo: q / 12)), cajaDragoEspalda);
      case 'fenix':
        _c.translate(-215, cajaMalibu.top + 70 + sin(_t * 2.1) * 10);
        dibujarAuraFenix(_c, _t, fuerza: 1 + accion * .8);
        final q = (_t * 1.25 * 20).floor() % 20;
        _pegar(_sprite('pet/fenixE/$q', cajaFenixEspalda, 1.4, (c) => dibujarFenixEspalda(Pincel(c, 1), aleteo: q / 20)), cajaFenixEspalda);
      default: // Corriendo al lado.
        final q = (paso * 4).floor() % 4, acc = accion > .3;
        const b = Rect.fromLTWH(-46, -104, 92, 110);
        _c.translate(260, 0);
        _c.scale(1.1);
        _pegar(_sprite('corre$id$q$acc', b, 2.2, (c) {
          conContorno(c, 2, (p) => id == 'michu' ? dibujarMichuCorre(p, paso: q / 4, accion: acc ? 1 : 0) : dibujarTsunamiCorre(p, paso: q / 4, accion: acc ? 1 : 0));
        }), b);
    }
    _c.restore();
  }

  void _efectosCamion(Mundo m, Carrera k, double x, double y, double s) {
    final f = 1.8 * s;
    if (m.muerto >= 0 && !m.resucitando) {
      // Humo del motor.
      for (var i = 0; i < 6; i++) {
        final u = (m.muerto * .8 + i / 6) % 1;
        _mancha(
          Rect.fromCircle(center: Offset(x + sin(i * 2.1) * 60 * f, y - (240 + u * 500) * f), radius: (60 + u * 120) * f),
          Color.fromRGBO(70, 70, 76, .7 * (1 - u)),
          mezcla: BlendMode.srcOver,
        );
      }
    }
    if (k.golpe > .3) _brillo(x, y - 200 * f, 220 * f * k.golpe, const Color(0x44ffffff));
  }

  // ------------------------------------------------------------ Marcador

  void _iconoCalle(double x, bool on) {
    if (on) _brillo(x, 34, 26, const Color(0x99ffd020));
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 34), width: 26, height: 26), const Radius.circular(5));
    _c.drawRRect(r, Paint()..color = on ? const Color(0xff2e3034) : const Color(0xcc8a857d));
    if (on) {
      _c.drawRect(Rect.fromCenter(center: Offset(x, 34), width: 3, height: 20), Paint()..color = const Color(0xffffd020));
    } else {
      for (final (dx, dy) in const [(-5.0, -5.0), (5.0, 4.0)]) {
        _c.drawOval(Rect.fromCenter(center: Offset(x + dx, 34 + dy), width: 9, height: 6), Paint()..color = const Color(0xff2a2622));
      }
    }
  }

  void _hudCarrera(Mundo m) {
    final k = m.carrera!;
    if (k.enRocas && !m.gano) {
      final total = k.ruta.rocas.length;
      texto(_c, 'Rocas esquivadas: ${k.rocasPasadas}/$total', Offset(_w / 2, 92), 26, al: TextAlign.center, color: const Color(0xffffd8a0));
      return;
    }
    if (k.asfaltando >= 0) {
      final i = k.asfaltando, total = k.finDanado(i) - k.inicioFresco(i);
      final b = Rect.fromLTWH(_w / 2 - 160, 100, 320, 16);
      _c.drawRRect(RRect.fromRectAndRadius(b.inflate(3), const Radius.circular(10)), Paint()..color = const Color(0xbb000000));
      _c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(b.left, b.top, b.width * (k.fresco[i] / total).clamp(0, 1), b.height), const Radius.circular(8)),
        Paint()..color = const Color(0xffffd020),
      );
      texto(_c, 'Asfaltando…', Offset(_w / 2, 84), 20, al: TextAlign.center);
      return;
    }
    // Distancia hasta la próxima zona de asfaltado; dentro, el aviso de tocar el botón del camión.
    for (final p in m.postes) {
      if (p.listo) continue;
      final d = p.x - m.x;
      if (d < -despuesCheck || d > 12000) continue;
      final ya = d < antesCheck;
      final metros = max(0, (d - antesCheck) / unidadesMetro).round();
      if (ya && (_t * 4).floor().isEven) _brillo(_w / 2, 96, 120, const Color(0x5532d070));
      texto(_c, ya ? '¡ASFALTA AHORA! (botón del camión)' : 'Zona de asfaltado: $metros m', Offset(_w / 2, 96), ya ? 30 : 22, al: TextAlign.center, color: ya ? const Color(0xff6cf0a0) : const Color(0xffe8f0ff));
      break;
    }
  }
}
