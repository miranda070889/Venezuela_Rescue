part of 'pintor.dart';

/// Mundo 14: la ciudad vista desde atrás de la patrulla, como el mundo 9, pero en perspectiva de
/// verdad: la cámara gira en las esquinas. El piso va por polígonos, los edificios son cajas con
/// sus fachadas pegadas (de un atlas) y todo lo demás, sprites escalados. Se pinta por celdas
/// (calles y manzanas), de la más lejana a la más cercana.

/// Lo más lejos que se dibuja, y dónde empieza y termina la niebla.
const _lejosCiudad = 50000.0, _nieblaDesde = 12000.0, _nieblaHasta = 47000.0;

/// Más cerca que esto de la cámara no se dibuja.
const _cercaCiudad = 110.0;

/// Cuánto miden las manzanas de afuera, alrededor de la ciudad.
const _orillaCiudad = 9000.0;

/// Un edificio: una caja de (x0, z0) a (x1, z1) y de la altura y0 a [alto], con su fachada.
class _Edificio {
  _Edificio(this.x0, this.z0, this.x1, this.z1, this.alto, this.cara, {this.y0 = 0, double? baldosa}) : baldosa = baldosa ?? (cara < 4 ? alto * .5 : 2600);
  final double x0, z0, x1, z1, y0, alto, baldosa;
  final int cara;
}

/// Algo parado en el piso, que siempre mira a la cámara.
class _Parado {
  const _Parado(this.tipo, this.x, this.z, [this.esc = 1, this.espejo = false]);
  final String tipo;
  final double x, z, esc;
  final bool espejo;
}

/// Triángulos por pintar en una sola llamada.
class _Malla {
  _Malla(int n, {bool textura = false}) : pos = Float32List(n * 2), col = Int32List(textura ? 0 : n), tex = Float32List(textura ? n * 2 : 0);
  final Float32List pos, tex;
  final Int32List col;
  int n = 0;
  bool cabe(int k) => (n + k) * 2 <= pos.length;

  void v(double x, double y, int c) {
    pos[n * 2] = x;
    pos[n * 2 + 1] = y;
    col[n++] = c;
  }

  void t(double x, double y, double u, double w) {
    pos[n * 2] = x;
    pos[n * 2 + 1] = y;
    tex[n * 2] = u;
    tex[n * 2 + 1] = w;
    n++;
  }

  void pintar(Canvas c, [Shader? s]) {
    if (n == 0) return;
    final p = Float32List.sublistView(pos, 0, n * 2);
    s == null
        ? c.drawVertices(Vertices.raw(VertexMode.triangles, p, colors: Int32List.sublistView(col, 0, n)), BlendMode.dst, Paint())
        : c.drawVertices(Vertices.raw(VertexMode.triangles, p, textureCoordinates: Float32List.sublistView(tex, 0, n * 2)), BlendMode.srcOver, Paint()..shader = s);
    n = 0;
  }
}

/// La ciudad lista para pintar: lo que hay en cada celda y las imágenes grandes. Las celdas
/// impares son calles; las pares, manzanas (la primera y la última, las de afuera).
class _PlanoCiudad {
  _PlanoCiudad(this.c) {
    List<double> bordes(List<double> en, List<double> ancho) => [for (var i = 0; i < en.length; i++) ...[en[i] - ancho[i], en[i] + ancho[i]]];
    bx = bordes(c.xs, c.anchoX);
    bz = bordes(c.zs, c.anchoZ);
    nx = bx.length + 1;
    nz = bz.length + 1;
    edificios = List.generate(nx * nz, (_) => <_Edificio>[]);
    parados = List.generate(nx * nz, (_) => <_Parado>[]);
    for (var kx = 0; kx < nx; kx++) {
      for (var kz = 0; kz < nz; kz++) {
        _poblar(kx, kz);
      }
    }
    _autopista();
  }
  final Ciudad c;
  late final List<double> bx, bz;
  late final int nx, nz;
  late final List<List<_Edificio>> edificios;
  late final List<List<_Parado>> parados;
  Image? atlas, cerros, nubes;
  ImageShader? sombreador;

  static int _en(List<double> b, double v) {
    var k = 0;
    while (k < b.length && v >= b[k]) {
      k++;
    }
    return k;
  }

  int celdaX(double x) => _en(bx, x);
  int celdaZ(double z) => _en(bz, z);
  int celda(double x, double z) => celdaX(x) * nz + celdaZ(z);
  double desdeX(int k) => k == 0 ? bx.first - _orillaCiudad : bx[k - 1];
  double hastaX(int k) => k == nx - 1 ? bx.last + _orillaCiudad : bx[k];
  double desdeZ(int k) => k == 0 ? bz.first - _orillaCiudad : bz[k - 1];
  double hastaZ(int k) => k == nz - 1 ? bz.last + _orillaCiudad : bz[k];

  /// La manzana de esa celda; null = es de las de afuera.
  Manzana? manzana(int kx, int kz) {
    final i = kx ~/ 2 - 1, j = kz ~/ 2 - 1;
    return i < 0 || j < 0 || i >= c.columnas - 1 || j >= c.filas - 1 ? null : c.manzanas[j][i];
  }

  /// Las manzanas que tapan lo que tienen detrás (de la pared de un lado a la del otro).
  late final macizas = [
    for (var kx = 2; kx < nx - 1; kx += 2)
      for (var kz = 2; kz < nz - 1; kz += 2)
        if (const {Manzana.casas, Manzana.oficinas}.contains(manzana(kx, kz))) (desdeX(kx) + 900, desdeZ(kz) + 900, hastaX(kx) - 900, hastaZ(kz) - 900),
  ];

  /// En esa cuadra no hay calle: es un paseo peatonal.
  bool paseo(int kx, int kz) =>
      kx.isEven && kz.isOdd && kx > 0 && kx < nx - 1 && c.sinCalleX.contains((kx ~/ 2 - 1, kz ~/ 2)) || kx.isOdd && kz.isEven && kz > 0 && kz < nz - 1 && c.sinCalleZ.contains((kx ~/ 2, kz ~/ 2 - 1));

  void _poblar(int kx, int kz) {
    final r = Random(kx * 97 + kz * 31 + 7), k = kx * nz + kz, ed = edificios[k], pa = parados[k];
    final x0 = desdeX(kx), x1 = hastaX(kx), z0 = desdeZ(kz), z1 = hastaZ(kz);
    void poner(String t, double x, double z, [double esc = 1]) => pa.add(_Parado(t, x, z, esc, r.nextBool()));
    if (kx.isOdd || kz.isOdd) {
      if (!paseo(kx, kz)) return;
      // El paseo: árboles a los dos lados, bancos, faroles y gente.
      final alo = kx.isEven, largo = alo ? x1 - x0 : z1 - z0, cx = (x0 + x1) / 2, cz = (z0 + z1) / 2, medio = (alo ? z1 - z0 : x1 - x0) / 2;
      void en(String t, double a, double l, [double esc = 1]) => alo ? poner(t, x0 + a, cz + l, esc) : poner(t, cx + l, z0 + a, esc);
      for (var a = 700.0; a < largo - 500; a += 1700) {
        en(a % 3400 < 1700 ? 'cuji' : 'palma', a, -medio * .62, .8);
        en('cuji', a + 400, medio * .62, .8);
        en('bancoPlaza', a + 800, -medio * .3);
        if (r.nextBool()) en('gente${r.nextInt(5)}', a + 1100, (r.nextDouble() - .5) * medio);
      }
      for (final a in [160.0, largo - 160]) {
        for (final l in const [-.8, -.4, 0.0, .4, .8]) {
          en('jardinera', a, medio * l, .8);
        }
      }
      return;
    }
    final m = manzana(kx, kz), borde = m == null;
    // Las aceras: postes de luz, palmas, matas y gente; y los semáforos en las esquinas.
    void acera(double xa, double za, double xb, double zb) {
      final l = (xb - xa).abs() + (zb - za).abs();
      var q = 0;
      for (var a = 900.0; a < l - 700; a += 1500 + r.nextDouble() * 500) {
        final u = a / l, t = const ['farolDoble', 'palma', 'gente', 'cuji', 'farolDoble', 'mata', 'gente'][q++ % 7];
        poner(t == 'gente' ? 'gente${r.nextInt(5)}' : t, xa + (xb - xa) * u, za + (zb - za) * u, t == 'cuji' ? .62 : t == 'palma' ? .8 : 1);
      }
    }

    const al = 150.0;
    if (kz > 0) acera(x0 + al, z0 + al, x1 - al, z0 + al);
    if (kz < nz - 1) acera(x0 + al, z1 - al, x1 - al, z1 - al);
    if (kx > 0) acera(x0 + al, z0 + al, x0 + al, z1 - al);
    if (kx < nx - 1) acera(x1 - al, z0 + al, x1 - al, z1 - al);
    if (!borde) {
      poner('semaforo', x0 + al, z0 + al);
      poner('semaforo', x1 - al, z1 - al);
    }
    // Una fila de casas pegadas a lo largo de un lado.
    void hilera(double a0, double a1, double b0, double fondo, bool enX, List<int> caras, (double, double) altos) {
      var a = a0;
      while (a < a1 - 900) {
        var w = 2000 + r.nextDouble() * 1400;
        if (a1 - a - w < 1500) w = a1 - a;
        final cara = caras[r.nextInt(caras.length)];
        final alto = cara < 4 ? altos.$2 * (.7 + r.nextDouble() * .5) : altos.$1 * (.85 + r.nextDouble() * .5);
        ed.add(enX ? _Edificio(a, b0, a + w, b0 + fondo, alto, cara, baldosa: cara < 4 ? null : w) : _Edificio(b0, a, b0 + fondo, a + w, alto, cara, baldosa: cara < 4 ? null : w));
        a += w;
      }
    }

    const ac = aceraCiudad, fondo = 2300.0;
    void contorno(List<int> caras, (double, double) altos) {
      if (kz > 0) hilera(x0 + ac, x1 - ac, z0 + ac, fondo, true, caras, altos);
      if (kz < nz - 1) hilera(x0 + ac, x1 - ac, z1 - ac - fondo, fondo, true, caras, altos);
      final a = z0 + ac + (kz > 0 ? fondo : 0), b = z1 - ac - (kz < nz - 1 ? fondo : 0);
      if (kx > 0) hilera(a, b, x0 + ac, fondo, false, caras, altos);
      if (kx < nx - 1) hilera(a, b, x1 - ac - fondo, fondo, false, caras, altos);
    }

    final cx = (x0 + x1) / 2, cz = (z0 + z1) / 2;
    if (m == null) {
      if (kx > 0 && kx < nx - 1 || kz > 0 && kz < nz - 1) {
        contorno((kx + kz) % 4 == 0 ? const [0, 1, 4, 3] : const [4, 9, 5, 6, 10, 4], (1050, 5200));
      }
      return;
    }
    switch (m) {
      case Manzana.casas:
        contorno(const [4, 9, 5, 4, 6, 10, 9, 7], (1080, 0));
        // Adentro, un edificio más alto que asoma.
        ed.add(_Edificio(cx - 1500, cz - 1200, cx + 900, cz + 1200, 4600, r.nextInt(2) * 3));
      case Manzana.oficinas:
        contorno(const [2, 7, 1, 5, 2, 3, 7, 10], (1500, 5600));
      case Manzana.torres:
        for (var i = 0; i < 3; i++) {
          for (var j = 0; j < 2; j++) {
            final x = x0 + 2900 + i * (x1 - x0 - 5800) / 2, z = z0 + 3200 + j * (z1 - z0 - 6400);
            final cara = const [0, 1, 0, 3, 0, 1][(i + j * 3 + kx) % 6];
            ed.add(_Edificio(x - 1350, z - 1150, x + 1350, z + 1150, 6600 + r.nextDouble() * 3000, cara, baldosa: 2700));
          }
        }
        for (var a = x0 + 900; a < x1 - 700; a += 1280) {
          pa.add(_Parado('cerca', a, z0 + ac + 60));
          pa.add(_Parado('cerca', a, z1 - ac - 60));
        }
        for (var q = 0; q < 8; q++) {
          poner('cuji', x0 + 1300 + r.nextDouble() * (x1 - x0 - 2600), q.isEven ? cz + (r.nextDouble() - .5) * 2000 : (r.nextBool() ? z0 + 1100 : z1 - 1100), .9);
        }
      case Manzana.mall:
        ed.add(_Edificio(x0 + 2200, z0 + 2000, x1 - 2200, z1 - 2000, 2500, 8, baldosa: 3000));
        for (var a = x0 + 1500; a < x1 - 1000; a += 2300) {
          poner('palma', a, z0 + 1200);
          poner('palma', a, z1 - 1200);
          pa.add(_Parado('carro${r.nextInt(4)}', a + 900, z0 + 1300));
        }
      case Manzana.letras:
        // BARQUISIMETO, letra por letra, de cara a la avenida.
        pa.removeWhere((p) => p.z < z0 + 2600 && p.tipo != 'semaforo' && !p.tipo.startsWith('gente'));
        const nombre = 'BARQUISIMETO';
        for (var q = 0; q < nombre.length; q++) {
          pa.add(_Parado('letra${nombre[q]}', cx + (q - 5.5) * 1180, z0 + 1150));
        }
        for (var q = 0; q < 8; q++) {
          poner('palma', x0 + 1400 + q * 1750, cz - 1500 + (q % 3) * 1200, 1.2);
        }
      default:
        // Una plaza, con su monumento en el medio. La autopista pasa por el lado oeste.
        pa.add(_Parado(m.name, kx == 6 ? cx + 1500 : cx, cz));
        for (var q = 0; q < 10; q++) {
          final a = q * 2 * pi / 10 + .3, rx = (x1 - x0) * .38, rz = (z1 - z0) * .37;
          poner(const ['palma', 'cuji', 'bancoPlaza', 'farolDoble', 'mata'][q % 5], cx + cos(a) * rx, cz + sin(a) * rz);
          if (q.isEven) poner('gente${r.nextInt(5)}', cx + cos(a + .25) * rx * .8, cz + sin(a + .25) * rz * .8);
        }
        if (m == Manzana.parque) {
          for (var q = 0; q < 12; q++) {
            poner(q % 3 == 0 ? 'arbol' : 'cuji', x0 + 1600 + r.nextDouble() * (x1 - x0 - 3200), z0 + 1600 + r.nextDouble() * (z1 - z0 - 3200));
          }
        }
    }
  }

  /// La autopista elevada: cruza toda la ciudad de sur a norte, por encima de la avenida y al lado
  /// del Obelisco. La patrulla pasa por debajo.
  void _autopista() {
    final xa = bx[5] + 1500, xb = xa + 2300, k = celdaX(xa);
    for (var z = 0; z < nz; z++) {
      final a = desdeZ(z), b = hastaZ(z), lista = edificios[k * nz + z], par = parados[k * nz + z];
      lista.removeWhere((e) => e.x1 > xa - 300 && e.x0 < xb + 300);
      par.removeWhere((p) => p.x > xa - 500 && p.x < xb + 500 && !p.tipo.startsWith('gente') && p.tipo != 'mata');
      // Por pedazos, para que se ordene bien con lo que tiene al lado.
      final n = ((b - a) / 3800).ceil();
      for (var q = 0; q < n; q++) {
        lista.add(_Edificio(xa, a + (b - a) * q / n, xb, a + (b - a) * (q + 1) / n, 2350, 11, y0: 1850, baldosa: (b - a) / n));
      }
      if (z.isOdd) continue;
      for (var q = 0; q <= 2; q++) {
        final zp = a + 500 + (b - a - 1000) * q / 2;
        lista.add(_Edificio((xa + xb) / 2 - 330, zp - 200, (xa + xb) / 2 + 330, zp + 200, 1850, 11, baldosa: 900));
      }
    }
  }

  void soltar() {
    atlas?.dispose();
    cerros?.dispose();
    nubes?.dispose();
    sombreador?.dispose();
    atlas = cerros = nubes = null;
    sombreador = null;
  }
}

extension PintorPersecucion on Pintor {
  Future<void> _prepararCiudad(Ciudad ciudad) async {
    if (_plano?.c == ciudad && _plano!.atlas != null) return;
    _plano?.soltar();
    final pl = _plano = _PlanoCiudad(ciudad);
    final rec = PictureRecorder(), c = Canvas(rec);
    for (final (v, r) in carasLara.indexed) {
      c.save();
      c.clipRect(r);
      c.translate(r.left, r.bottom);
      dibujarCaraLara(Pincel(c, 1, v + 3), v);
      c.restore();
    }
    final pic = rec.endRecording();
    pl.atlas = await pic.toImage(atlasLara.width.round(), atlasLara.height.round());
    pic.dispose();
    pl.sombreador = ImageShader(pl.atlas!, TileMode.clamp, TileMode.clamp, Float64List.fromList(const [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]), filterQuality: FilterQuality.medium);
    Future<Image> lienzo(double w, double h, void Function(Pincel) f) async {
      final r = PictureRecorder(), cc = Canvas(r)..translate(0, h);
      f(Pincel(cc, 1, 8));
      final p = r.endRecording();
      final im = await p.toImage(w.round(), h.round());
      p.dispose();
      return im;
    }

    pl.cerros = await lienzo(2600, 420, dibujarCerrosLejanos);
    pl.nubes = await lienzo(2600, 300, dibujarNubesCarupano);
  }

  /// Recorre la ciudad al cargar: así los monumentos y los árboles ya están hechos al jugar.
  Future<void> _precalentarCiudad(Nivel nivel, int carga) async {
    final m = Mundo(nivel: nivel), k = m.persecucion!, c = nivel.ciudad!;
    m.tiempo = duraRobo + 1;
    for (final (n, o) in k.motos.indexed) {
      o.estado = const ['corre', 'preso', 'corre'][n];
    }
    await _recorrerAlCargar(carga, (c.columnas * c.filas * 4 - 1).toDouble(), 1, (x, lienzo) {
      final n = x.round(), i = n ~/ 4 ~/ c.filas, j = n ~/ 4 % c.filas, d = n % 4;
      if (!c.calle(i, j, d)) return;
      k.yo
        ..i = i
        ..j = j
        ..d = d
        ..s = 3000
        ..lado = 0
        ..ubicar(c);
      for (final (q, o) in k.motos.indexed) {
        o
          ..x = k.yo.x + Movil.senRumbo(d) * 4000
          ..z = k.yo.z + Movil.cosRumbo(d) * 4000
          ..cae = 1
          ..rumbo = (n + q) * pi / 2;
      }
      m
        ..x = k.yo.x
        ..y = k.yo.z;
      _rumboCam = null;
      pintar(lienzo, const Size(1600, altoVista), m, 0, hud: false);
    });
    _rumboCam = null;
  }

  static const _monumentos = {'obelisco', 'flor', 'catedral', 'sol', 'manto', 'cuatro', 'domo'};

  static final _moldesCiudad = <String, _Molde>{
    'obelisco': (const Rect.fromLTWH(-260, -1070, 520, 1075), 12, .8, dibujarObelisco),
    'flor': (const Rect.fromLTWH(-500, -520, 1000, 525), 8.5, .8, dibujarFlorVenezuela),
    'catedral': (const Rect.fromLTWH(-625, -930, 1250, 935), 8, .7, dibujarCatedralBarquisimeto),
    'sol': (const Rect.fromLTWH(-960, -500, 1920, 505), 6.6, .7, dibujarSolNaciente),
    'manto': (const Rect.fromLTWH(-440, -910, 880, 915), 9, .7, dibujarMantoMaria),
    'cuatro': (const Rect.fromLTWH(-260, -980, 520, 985), 8.5, .7, dibujarCuatroGigante),
    'domo': (const Rect.fromLTWH(-630, -425, 1260, 430), 9.5, .7, dibujarDomo),
    'parque': (const Rect.fromLTWH(-155, -335, 310, 340), 4.4, .8, (p) => dibujarToldo(p, 0xd83a30)),
    'cerca': (const Rect.fromLTWH(-202, -155, 404, 160), 3.2, .7, dibujarCercaConjunto),
    'cuji': (const Rect.fromLTWH(-330, -490, 660, 495), 5.0, .7, dibujarCuji),
    for (final l in const ['B', 'A', 'R', 'Q', 'U', 'I', 'S', 'M', 'E', 'T', 'O']) 'letra$l': (const Rect.fromLTWH(-75, -165, 150, 170), 8.6, 1.2, (p) => dibujarLetraGigante(p, l)),
  };

  // ------------------------------------------------------------ La cámara

  /// De un punto del plano: cuánto a la derecha de la cámara y qué tan adelante.
  double _latC(double x, double z) => (x - _camCx) * _camCos - (z - _camCz) * _camSen;
  double _profC(double x, double z) => (x - _camCx) * _camSen + (z - _camCz) * _camCos;

  /// Proyecta (x, z) a la altura [h]: dónde queda y píxeles por unidad; null = detrás de la cámara.
  (double, double, double)? _proyC(double x, double z, [double h = 0]) {
    final p = _profC(x, z);
    if (p < _cercaCiudad) return null;
    final s = _focal / p;
    return (_w / 2 + _latC(x, z) * s, _hz + (_altoCam - h) * s, s);
  }

  static double _nieblaC(double d) => ((d - _nieblaDesde) / (_nieblaHasta - _nieblaDesde)).clamp(0.0, 1.0) * .96;

  /// El color [k] (0xRRGGBB) con [f] de niebla.
  static int _conNiebla(int k, double f) {
    const n = 0xcfe2f0;
    final q = (f * 256).round();
    int m(int s) => (((k >> s & 255) * (256 - q) + (n >> s & 255) * q) >> 8) << s;
    return 0xff000000 | m(16) | m(8) | m(0);
  }

  void _mirar(Mundo m, double dt) {
    final yo = m.persecucion!.yo;
    final lado = (yo.giro >= 0 ? yo.ladoSalida : yo.lado) * .4;
    if (_rumboCam == null) {
      _rumboCam = yo.rumbo;
      _ladoCam = lado;
    } else {
      final falta = atan2(sin(yo.rumbo - _rumboCam!), cos(yo.rumbo - _rumboCam!));
      _rumboCam = _rumboCam! + falta * min(1.0, dt * 8);
      _ladoCam += (lado - _ladoCam) * min(1.0, dt * 4);
    }
    _camSen = sin(_rumboCam!);
    _camCos = cos(_rumboCam!);
    // Se corre un poco hacia el centro de la calle: así se ve mejor lo que viene.
    _camCx = m.x - _camSen * _distCam - _camCos * _ladoCam;
    _camCz = m.y - _camCos * _distCam + _camSen * _ladoCam;
  }

  // ------------------------------------------------------------ Todo el cuadro

  void _pintarPersecucion(Mundo m, double dt, {bool hud = true}) {
    final k = m.persecucion!, pl = _plano;
    if (pl == null || pl.atlas == null) {
      _c.drawRect(Rect.fromLTWH(0, 0, _w, altoVista), Paint()..color = const Color(0xff7cc8ff));
      return;
    }
    _mirar(m, dt);
    _cieloCiudad(pl);
    // Las celdas que se ven, de lejos a cerca: entre dos, la que está a menos pasos de la cámara
    // (contando a lo ancho y a lo largo) nunca queda detrás de la otra.
    final kx = pl.celdaX(_camCx), kz = pl.celdaZ(_camCz), ven = <(int, int, int)>[];
    for (var a = 0; a < pl.nx; a++) {
      for (var b = 0; b < pl.nz; b++) {
        if (_seVe(pl.desdeX(a), pl.desdeZ(b), pl.hastaX(a), pl.hastaZ(b))) ven.add(((a - kx).abs() + (b - kz).abs(), a, b));
      }
    }
    ven.sort((p, q) => q.$1.compareTo(p.$1));
    for (final (_, a, b) in ven) {
      _pisoCelda(pl, a, b);
    }
    _mallaPiso.pintar(_c);
    _planosCiudad(m, k);
    final cosas = <int, List<(double, void Function())>>{};
    _moverseCiudad(m, k, (x, z, f) {
      final p = _profC(x, z), l = _latC(x, z);
      if (p < 260 || p > _lejosCiudad || l.abs() > p * (_w / 2 + 60) / _focal + 2200 || p > 3000 && _tapado(pl, x, z)) return;
      (cosas[pl.celda(x, z)] ??= []).add((p * p + l * l, f));
    });
    for (final (_, a, b) in ven) {
      _celda(pl, a * pl.nz + b, cosas[a * pl.nz + b]);
    }
    if (hud) _marcas(m, k);
  }

  /// ¿Lo tapa una manzana de casas o de oficinas? (Van pegadas por todo el borde: por la calle de
  /// al lado no se ve nada.) No vale la pena armar un carro que no se ve.
  bool _tapado(_PlanoCiudad pl, double x, double z) {
    final dx = x - _camCx, dz = z - _camCz, largo = sqrt(dx * dx + dz * dz);
    for (final (x0, z0, x1, z1) in pl.macizas) {
      var a = 0.0, b = 1.0;
      void corta(double o, double d, double m, double n) {
        if (d.abs() < 1) {
          if (o < m || o > n) b = -1;
          return;
        }
        final p = (m - o) / d, q = (n - o) / d;
        a = max(a, min(p, q));
        b = min(b, max(p, q));
      }

      corta(_camCx, dx, x0, x1);
      corta(_camCz, dz, z0, z1);
      if ((b - a) * largo > 2600) return true;
    }
    return false;
  }

  /// ¿Se ve algo de ese rectángulo del piso?
  bool _seVe(double x0, double z0, double x1, double z1) {
    var atras = true, izq = true, der = true, lejos = true;
    final tope = (_w / 2 + 60) / _focal;
    for (var q = 0; q < 4; q++) {
      final x = q.isEven ? x0 : x1, z = q < 2 ? z0 : z1, p = _profC(x, z), l = _latC(x, z);
      if (p > _cercaCiudad) atras = false;
      if (p < _lejosCiudad) lejos = false;
      if (l > -tope * p) izq = false;
      if (l < tope * p) der = false;
    }
    return !atras && !izq && !der && !lejos;
  }

  void _cieloCiudad(_PlanoCiudad pl) {
    final cielo = Rect.fromLTWH(0, 0, _w, _hz + 20);
    _c.drawRect(cielo, Paint()..shader = Gradient.linear(cielo.topCenter, cielo.bottomCenter, const [Color(0xff2a86dc), Color(0xff84c4f0), Color(0xfff4e6cc)], const [0, .7, 1]));
    void franja(Image im, double y, double alto) {
      // Dos vueltas del dibujo son un giro completo: gira igual que la ciudad.
      const w = pi * _focal;
      // (Las uniones quedan en diagonal: casi nunca se miran de frente.)
      final r = _rumboCam! + pi / 4;
      var q = (r / pi - _w / 2 / w).floor();
      for (var x = _w / 2 - r * _focal + q * w; x < _w; x += w, q++) {
        // Uno al derecho y el siguiente al revés: así las puntas siempre pegan.
        _c.save();
        _c.translate(q.isEven ? x : x + w, y - alto);
        if (q.isOdd) _c.scale(-1, 1);
        _c.drawImageRect(im, Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()), Rect.fromLTWH(0, 0, w + .5, alto), Paint()..filterQuality = FilterQuality.low);
        _c.restore();
      }
    }

    franja(pl.nubes!, _hz - 70, 230);
    franja(pl.cerros!, _hz + 5, 270);
    final piso = Rect.fromLTWH(0, _hz, _w, altoVista - _hz);
    _c.drawRect(piso, Paint()..shader = Gradient.linear(piso.topCenter, piso.bottomCenter, const [_niebla, Color(0xff88a868), Color(0xff6f9850)], const [0, .25, 1]));
  }

  // ------------------------------------------------------------ El piso

  /// Un rectángulo del plano a la altura [h], recortado contra la cámara y con su niebla.
  void _losa(double x0, double z0, double x1, double z1, int color, [double h = 0, _Malla? en]) {
    final malla = en ?? _mallaPiso, lats = _lat4, profs = _prof4;
    if (!malla.cabe(12)) return;
    for (var q = 0; q < 4; q++) {
      final x = q == 0 || q == 3 ? x0 : x1, z = q < 2 ? z0 : z1;
      lats[q] = _latC(x, z);
      profs[q] = _profC(x, z);
    }
    var puntos = 0, ac = 0, bc = 0;
    var ax = 0.0, ay = 0.0, bx = 0.0, by = 0.0;
    void punto(double l, double p) {
      final s = _focal / p, x = _w / 2 + l * s, y = _hz + (_altoCam - h) * s, c = _conNiebla(color, _nieblaC(p));
      if (puntos == 0) {
        ax = x;
        ay = y;
        ac = c;
      } else {
        if (puntos > 1) {
          malla
            ..v(ax, ay, ac)
            ..v(bx, by, bc)
            ..v(x, y, c);
        }
        bx = x;
        by = y;
        bc = c;
      }
      puntos++;
    }

    for (var q = 0; q < 4; q++) {
      final r = (q + 1) % 4, pa = profs[q], pb = profs[r];
      if (pa >= _cercaCiudad) punto(lats[q], pa);
      if ((pa < _cercaCiudad) != (pb < _cercaCiudad)) {
        punto(lats[q] + (lats[r] - lats[q]) * (_cercaCiudad - pa) / (pb - pa), _cercaCiudad);
      }
    }
  }

  /// Lo mismo, en cuadros de a lo sumo [paso] (para que la niebla quede pareja).
  void _piso(double x0, double z0, double x1, double z1, int color, [double paso = 5200]) {
    final n = ((x1 - x0) / paso).ceil(), o = ((z1 - z0) / paso).ceil();
    for (var a = 0; a < n; a++) {
      final xa = x0 + (x1 - x0) * a / n, xb = x0 + (x1 - x0) * (a + 1) / n;
      for (var b = 0; b < o; b++) {
        final za = z0 + (z1 - z0) * b / o, zb = z0 + (z1 - z0) * (b + 1) / o;
        if (n * o == 1 || _seVe(xa, za, xb, zb)) _losa(xa, za, xb, zb, color);
      }
    }
  }

  void _pisoCelda(_PlanoCiudad pl, int a, int b) {
    final x0 = pl.desdeX(a), x1 = pl.hastaX(a), z0 = pl.desdeZ(b), z1 = pl.hastaZ(b);
    if (a.isOdd && b.isOdd) return _piso(x0, z0, x1, z1, 0x7c7a78, 1300);
    if (a.isEven && b.isEven) {
      // Una manzana: la acera con su brocal amarillo y lo de adentro.
      final m = pl.manzana(a, b);
      _piso(x0, z0, x1, z1, 0xf0c020);
      _piso(x0 + 45, z0 + 45, x1 - 45, z1 - 45, 0xcac0b2);
      const ac = aceraCiudad;
      final pasto = m == null || m.abierta || m == Manzana.torres, dura = m == Manzana.catedral || m == Manzana.domo || m == Manzana.flor;
      _piso(x0 + ac, z0 + ac, x1 - ac, z1 - ac, dura ? 0xc4b09a : m == Manzana.mall ? 0x8c8a88 : pasto ? 0x6aa548 : 0xa8a298);
      if (m != null && m.abierta) {
        // Los caminos de la plaza, en cruz, y el redondel del monumento.
        final cx = a == 6 ? (x0 + x1) / 2 + 1500 : (x0 + x1) / 2, cz = (z0 + z1) / 2, camino = dura ? 0x7cab58 : 0xd8c8a8;
        _piso(cx - 450, z0 + ac, cx + 450, z1 - ac, camino);
        _piso(x0 + ac, cz - 450, x1 - ac, cz + 450, camino);
        _piso(cx - 2900, cz - 2500, cx + 2900, cz + 2500, 0xddd0b8);
      }
      return;
    }
    if (pl.paseo(a, b)) {
      _piso(x0, z0, x1, z1, 0xd8c4a4);
      if (a.isEven) {
        _piso(x0 + 500, z0 + 250, x1 - 500, z0 + 800, 0x74a850);
        _piso(x0 + 500, z1 - 800, x1 - 500, z1 - 250, 0x74a850);
      } else {
        _piso(x0 + 250, z0 + 500, x0 + 800, z1 - 500, 0x74a850);
        _piso(x1 - 800, z0 + 500, x1 - 250, z1 - 500, 0x74a850);
      }
      return;
    }
    // Afuera, las calles se acaban en monte.
    if (a == 0 || b == 0 || a == pl.nx - 1 || b == pl.nz - 1) return _piso(x0, z0, x1, z1, 0x6aa048);
    // Una cuadra: franjas que dan la sensación de velocidad, las rayas y los rayados.
    final ns = a.isOdd, l0 = ns ? z0 : x0, l1 = ns ? z1 : x1, c0 = ns ? (x0 + x1) / 2 : (z0 + z1) / 2, medio = ns ? (x1 - x0) / 2 : (z1 - z0) / 2;
    void tira(double s0, double s1, double w0, double w1, int col) => ns ? _losa(c0 + w0, s0, c0 + w1, s1, col) : _losa(s0, c0 + w0, s1, c0 + w1, col);
    bool ve(double s0, double s1) => ns ? _seVe(x0, s0, x1, s1) : _seVe(s0, z0, s1, z1);
    final n = ((l1 - l0) / 1300).round() * 2, p = (l1 - l0) / n;
    for (var q = 0; q < n; q++) {
      final s0 = l0 + q * p, s1 = s0 + p;
      if (!ve(s0, s1)) continue;
      final cs = (s0 + s1) / 2, d = ns ? _profC(c0, cs) : _profC(cs, c0), lejos = d > 15000;
      tira(s0, s1, -medio, medio, lejos ? 0x7f7d7b : (q ~/ 2).isEven ? 0x84827f : 0x7b7977);
      if (d > 34000) continue;
      // Parches del asfalto viejo.
      final h = PintorCarrera._hash(q + a * 131, b * 17);
      if (!lejos && h % 5 == 0) {
        final w = (h % 1000 / 1000 - .5) * medio * 1.5;
        tira(s0 + 90, s1 - 60, w - 190, w + 210, 0x6f6d6a);
      }
      // Doble raya amarilla al centro, y la blanca de cada canal.
      tira(s0, s1, -58, -22, 0xf4c020);
      tira(s0, s1, 22, 58, 0xf4c020);
      if (d > 20000 || q.isOdd) continue;
      tira(s0, s1, -medio * .52 - 18, -medio * .52 + 18, 0xeeeeea);
      tira(s0, s1, medio * .52 - 18, medio * .52 + 18, 0xeeeeea);
    }
    // El paso de cebra en cada punta.
    for (final s in [l0 + 130, l1 - 530]) {
      if (!ve(s, s + 400)) continue;
      tira(s, s + 400, -medio, medio, 0x7c7a78);
      for (var w = -medio + 100; w < medio - 150; w += 330) {
        tira(s, s + 400, w, w + 185, 0xf2f2ee);
      }
    }
  }

  // ------------------------------------------------------------ Los edificios

  /// Pinta una celda: sus edificios y lo que tiene parado o pasando, de lejos a cerca.
  void _celda(_PlanoCiudad pl, int k, List<(double, void Function())>? pasan) {
    final l = <(double, _Edificio?, void Function()?)>[];
    for (final e in pl.edificios[k]) {
      if (!_seVe(e.x0, e.z0, e.x1, e.z1)) continue;
      final dx = (e.x0 + e.x1) / 2 - _camCx, dz = (e.z0 + e.z1) / 2 - _camCz;
      l.add((dx * dx + dz * dz, e, null));
    }
    for (final p in pl.parados[k]) {
      final d = _profC(p.x, p.z);
      if (d < 500 || d > _lejosCiudad) continue;
      // Los postes y la gente de muy lejos ni se notan.
      if (d > 26000 && !_monumentos.contains(p.tipo) && p.tipo != 'cuji' && p.tipo != 'palma') continue;
      if (d > 16000 && p.tipo.startsWith('gente')) continue;
      final lat = _latC(p.x, p.z);
      l.add((d * d + lat * lat, null, () => _parado(p, lat, d)));
    }
    if (pasan != null) {
      for (final (d, f) in pasan) {
        l.add((d, null, f));
      }
    }
    if (l.isEmpty) return;
    // De lejos a cerca: la distancia y cuál es, en un solo número (ordenar los registros era lo
    // más lento de todo el cuadro).
    final orden = [for (var i = 0; i < l.length; i++) l[i].$1.toInt() << 12 | i]..sort();
    for (var i = orden.length - 1; i >= 0; i--) {
      final (_, e, f) = l[orden[i] & 4095];
      if (e != null) {
        _edificio(e);
      } else {
        _soltarParedes(pl);
        f!();
      }
    }
    _soltarParedes(pl);
  }

  void _soltarParedes(_PlanoCiudad pl) {
    _mallaCaras.pintar(_c, pl.sombreador);
    _mallaVelo.pintar(_c);
  }

  void _parado(_Parado p, double lat, double d) {
    final s = _focal / d, f = _nieblaC(d);
    // Lo que se atraviesa entre la cámara y la patrulla se ve a través.
    final tapa = d < _distCam + 500 && lat.abs() < 1500 ? ((d - 500) / _distCam).clamp(0.0, 1.0) * .3 + .08 : 1.0;
    final v = min(tapa, 1 - f * .8);
    _pegarMolde(p.tipo, _w / 2 + lat * s, _hz + _altoCam * s, s, esc: p.esc, espejo: p.espejo, q: v < .96 ? (Paint()..color = Color.fromRGBO(255, 255, 255, v)) : null);
  }

  void _edificio(_Edificio e) {
    if (!_mallaCaras.cabe(6 * 160) || !_mallaVelo.cabe(6 * 170)) _soltarParedes(_plano!);
    // Solo las caras que miran a la cámara. De frente: el punto de la izquierda va primero.
    if (_camCz < e.z0) _fachada(e, e.x0, e.z0, e.x1, e.z0, 0);
    if (_camCz > e.z1) _fachada(e, e.x1, e.z1, e.x0, e.z1, .06);
    if (_camCx > e.x1) _fachada(e, e.x1, e.z0, e.x1, e.z1, .2);
    if (_camCx < e.x0) _fachada(e, e.x0, e.z1, e.x0, e.z0, .14);
    // El techo, si se ve desde arriba, o la parte de abajo de la autopista.
    if (e.alto < _altoCam - 60) _losa(e.x0, e.z0, e.x1, e.z1, techosLara[e.cara], e.alto, _mallaVelo);
    if (e.y0 > _altoCam) _losa(e.x0, e.z0, e.x1, e.z1, 0x6a6c70, e.y0, _mallaVelo);
  }

  /// Una pared de (xa, za) a (xb, zb), con su fachada repetida y la sombra y la niebla encima.
  void _fachada(_Edificio e, double xa, double za, double xb, double zb, double sombra) {
    final la = _latC(xa, za), lb = _latC(xb, zb), pa = _profC(xa, za), pb = _profC(xb, zb);
    if (pa < _cercaCiudad && pb < _cercaCiudad) return;
    final tope = (_w / 2 + 20) / _focal;
    if (la > tope * pa && lb > tope * pb || la < -tope * pa && lb < -tope * pb) return;
    // Recortada contra la cámara.
    var u0 = 0.0, u1 = 1.0;
    if (pa < _cercaCiudad) u0 = (_cercaCiudad - pa) / (pb - pa);
    if (pb < _cercaCiudad) u1 = (_cercaCiudad - pa) / (pb - pa);
    final r = carasLara[e.cara], largo = (xb - xa).abs() + (zb - za).abs(), veces = max(1, (largo / e.baldosa).round());
    int velo(double p) {
      final n = _nieblaC(p), al = 1 - (1 - sombra) * (1 - n);
      if (al < .01) return 0;
      final q = n / al;
      return Color.from(alpha: al, red: .812 * q, green: .886 * q, blue: .941 * q).toARGB32();
    }

    // La fachada del centro comercial no llena su cuadro: el velo, solo hasta la pared.
    final sube = e.cara == 8 ? .655 : 1.0, abajo = r.bottom - .5, arriba = r.top + .5;
    for (var v = 0; v < veces; v++) {
      final a = max(u0, v / veces), b = min(u1, (v + 1) / veces);
      if (b - a < 1e-5) continue;
      final da = pa + (pb - pa) * a, db = pa + (pb - pa) * b;
      final xA = _w / 2 + (la + (lb - la) * a) * _focal / da, xB = _w / 2 + (la + (lb - la) * b) * _focal / db;
      if (xA > _w + 20 && xB > _w + 20 || xA < -20 && xB < -20) continue;
      // Las que se ven muy de lado se parten (cada triángulo estira el dibujo en línea recta).
      final n = (xB - xA).abs() < 14 ? 1 : ((log(db / da)).abs() * 7).ceil().clamp(1, 12);
      var x0 = 0.0, yb0 = 0.0, yt0 = 0.0, t0 = 0.0, c0 = 0;
      for (var q = 0; q <= n; q++) {
        final p = q == 0 ? da : q == n ? db : da * pow(db / da, q / n), u = q == 0 ? a : q == n ? b : a + (b - a) * ((p - da) / (db - da));
        final s = _focal / p, x = _w / 2 + (la + (lb - la) * u) * s, yb = _hz + (_altoCam - e.y0) * s, yt = _hz + (_altoCam - e.alto) * s;
        final t = r.left + .5 + (r.width - 1) * (u * veces - v).clamp(0.0, 1.0), c = velo(p);
        if (q > 0) {
          // Y a lo alto, mientras más cambie de tamaño: si no, los pisos salen en zigzag.
          final o = (((yb0 - yt0) - (yb - yt)).abs() / 9).ceil().clamp(1, 30);
          if (!_mallaCaras.cabe(6 * o) || !_mallaVelo.cabe(6)) _soltarParedes(_plano!);
          for (var f = 0; f < o; f++) {
            final g = f / o, h = (f + 1) / o;
            final a0 = yb0 + (yt0 - yb0) * g, b0 = yb0 + (yt0 - yb0) * h, a1 = yb + (yt - yb) * g, b1 = yb + (yt - yb) * h;
            if (b0 > altoVista && b1 > altoVista || a0 < 0 && a1 < 0) continue;
            final w0 = abajo + (arriba - abajo) * g, w1 = abajo + (arriba - abajo) * h;
            _mallaCaras
              ..t(x0, a0, t0, w0)
              ..t(x0, b0, t0, w1)
              ..t(x, b1, t, w1)
              ..t(x0, a0, t0, w0)
              ..t(x, b1, t, w1)
              ..t(x, a1, t, w0);
          }
          if (c != 0 || c0 != 0) {
            final v0 = yb0 + (yt0 - yb0) * sube, v1 = yb + (yt - yb) * sube;
            _mallaVelo
              ..v(x0, yb0, c0)
              ..v(x0, v0, c0)
              ..v(x, v1, c)
              ..v(x0, yb0, c0)
              ..v(x, v1, c)
              ..v(x, yb, c);
          }
        }
        x0 = x;
        yb0 = yb;
        yt0 = yt;
        t0 = t;
        c0 = c;
      }
    }
  }

  // ------------------------------------------------------------ Lo que está pintado en la calle

  void _planosCiudad(Mundo m, Persecucion k) {
    for (final (n, (x, z)) in k.huecos.indexed) {
      final p = _proyC(x, z);
      if (p == null || p.$3 < .014) continue;
      final (px, py, s) = p;
      final w = 520 * s;
      _pegarRapido(_molde('hueco${n % variantesHueco}'), Rect.fromCenter(center: Offset(px, py), width: w, height: w * (_altoCam * s / _focal).clamp(.06, 1.0) * 1.2));
    }
    for (final g in k.miguelitos) {
      final p = _proyC(g.x, g.z);
      if (p == null || p.$3 < .012) continue;
      const b = Rect.fromLTWH(-80, -50, 160, 70);
      _c.save();
      _c.translate(p.$1, p.$2);
      _c.scale(p.$3 * 2.1);
      _pegarRapido(_sprite('miguelitos', b, 1.2, (c) => _dibujarMiguelitos(Pincel(c, 1))), b);
      _c.restore();
    }
  }

  static void _dibujarMiguelitos(Pincel p) {
    for (final (x, y) in const [(-58.0, 4.0), (-34.0, -18.0), (-10.0, 6.0), (14.0, -16.0), (38.0, 4.0), (60.0, -14.0), (2.0, -32.0)]) {
      for (final (dx, dy) in const [(0.0, -17.0), (-13.0, 8.0), (13.0, 8.0), (3.0, 10.0)]) {
        p.linea(Offset(x, y), Offset(x + dx, y + dy), 5, const Color(0xff2a2c32));
        p.linea(Offset(x, y), Offset(x + dx, y + dy), 2.4, const Color(0xffe4e8ee));
      }
    }
  }

  // ------------------------------------------------------------ Lo que se mueve

  void _moverseCiudad(Mundo m, Persecucion k, void Function(double x, double z, void Function()) meter) {
    for (final g in m.mangos) {
      if (g.tomado) continue;
      final d = _profC(g.x, g.y);
      if (d < 400 || d > 24000) continue;
      meter(g.x, g.y, () {
        final s = _focal / d, r = 250 * s;
        if (r < 1) return;
        final centro = Offset(_w / 2 + _latC(g.x, g.y) * s, _hz + (_altoCam - 400 - sin(_t * 4 + g.x) * 40) * s);
        _pegarRapido(_sprite('mango${g.dorado}', const Rect.fromLTWH(-52, -52, 104, 104), 1.5, (c) => dibujarMango(Pincel(c, 1), 0, g.dorado)), Rect.fromCircle(center: centro, radius: r));
      });
    }
    for (final v in k.vecinos) {
      final gira = v.choca >= 0 ? min(v.choca, .8) * 1.6 * v.gira : 0.0;
      meter(v.x + sin(v.rumbo) * v.largo * .4, v.z + cos(v.rumbo) * v.largo * .4, () => _vecino(v, v.rumbo + gira));
    }
    for (final o in k.motos) {
      meter(o.x, o.z, () => _motorizado(o));
    }
    _victima(m, k, meter);
    for (final s in k.tiros) {
      meter(s.x, s.z, () {
        final p = _proyC(s.x, s.z, s.h);
        if (p == null) return;
        final r = max(4.0, 120 * p.$3);
        _brillo(p.$1, p.$2, r * 2.4, coloresElemento[s.poder.elemento]!.$2.withValues(alpha: .8));
        _c.drawCircle(Offset(p.$1, p.$2), r * .55, Paint()..color = const Color(0xffffffff));
      });
    }
    meter(m.x + sin(k.yo.rumbo) * 420, m.y + cos(k.yo.rumbo) * 420, () => _patrullaPropia(m, k));
    // El fantasma del récord y el rival del duelo.
    final g = fantasma, p = g != null && !m.gano ? g.en(m.tiempo) : null;
    if (g != null && p != null && !p.oculto && p.modo == Modo.patrulla && (p.x - m.x).abs() + (p.y - m.y).abs() > 300) {
      meter(p.x, p.y, () {
        final q = _proyC(p.x, p.y);
        if (q == null) return;
        // Hacia dónde va: hacia donde estará en un momento (parado, como la propia).
        final s = g.en(m.tiempo + .2), rumbo = s != null && (s.x - p.x).abs() + (s.y - p.y).abs() > 20 ? atan2(s.x - p.x, s.y - p.y) : k.yo.rumbo;
        // Se ve a través.
        _c.saveLayer(Rect.fromCenter(center: Offset(q.$1, q.$2 - 300 * q.$3), width: 2800 * q.$3, height: 1500 * q.$3), Paint()..color = const Color(0x88ffffff));
        _modelo(_modeloPatrulla(patrullaBlanca), p.x, p.y, rumbo, _hojaMia());
        _c.restore();
        texto(_c, g.nombre, Offset(q.$1, q.$2 - 560 * q.$3 - 14), 18, al: TextAlign.center, ancho: 300, color: const Color(0xdda8ecff));
      });
    }
    final d = duelo, r = d?.poseRival();
    if (d != null && r != null && !r.oculto && r.modo == Modo.patrulla && _ropaRival != null) meter(r.x, r.y, () => _patrullaRival(d, r));
  }

  // ------------------------------------------------------------ Los vehículos, con volumen

  static final _modelos = <String, Modelo>{};
  Modelo _modeloPatrulla(int color) => _modelos['patrulla$color'] ??= modeloPatrulla(color);

  (Image, ImageShader) _hacerHoja(Atuendo ropa, {bool oscura = false}) {
    final rec = PictureRecorder();
    dibujarHojaVehiculos(Canvas(rec), ropa, oscura: oscura);
    final pic = rec.endRecording(), im = pic.toImageSync(ladoHoja.round(), ladoHoja.round());
    pic.dispose();
    return (im, ImageShader(im, TileMode.clamp, TileMode.clamp, Float64List.fromList(const [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]), filterQuality: FilterQuality.medium));
  }

  /// La hoja de calcomanías, con el jugador al volante (se rehace si cambia de ropa).
  ImageShader _hojaMia() {
    final h = _hojaVehiculos;
    if (h != null && identical(_ropaHoja, atuendo)) return h.$2;
    Pintor._soltarHoja(h);
    _ropaHoja = atuendo;
    return (_hojaVehiculos = _hacerHoja(atuendo)).$2;
  }

  ImageShader _hojaDelRival() => (_hojaRival ??= _hacerHoja(_ropaRival!, oscura: true)).$2;

  /// Pinta [o] con sus cauchos en (x, z) y mirando a [rumbo]: cada punto se gira, se ilumina y se
  /// proyecta; después se ordenan las caras que miran a la cámara. [ladea] lo acuesta de lado y
  /// [cabecea] le sube la trompa. [enMedio] se pinta dentro de la tolva (entre el piso y la lata).
  void _modelo(Modelo o, double x, double z, double rumbo, ImageShader hoja, {double ladea = 0, double cabecea = 0, double alza = 0, int luz = 0, bool freno = false, double rueda = 0, void Function()? enMedio}) {
    final sr = sin(rumbo), cr = cos(rumbo), sl = sin(ladea), cl = cos(ladea), sc = sin(cabecea), cc = cos(cabecea);
    final n = o.puntos, pos = _modPos, col = _modCol, prof = _modProf, lado = _modLat, alto = _modAlto, usado = _modUsado..fillRange(0, n, 0);
    final opos = o.pos, dx = x - _camCx, dz = z - _camCz, medioX = _w / 2;
    for (var i = 0, k = 0; i < n; i++, k += 3) {
      // Ladeado, cabeceado y girado.
      final lx = opos[k], ly = opos[k + 1], lz = opos[k + 2];
      final ax = lx * cl + ly * sl, ay0 = -lx * sl + ly * cl;
      final ay = ay0 * cc + lz * sc, az = lz * cc - ay0 * sc;
      final px = dx + ax * cr + az * sr, pz = dz - ax * sr + az * cr;
      final p = px * _camSen + pz * _camCos, lat = px * _camCos - pz * _camSen;
      prof[i] = p;
      if (p < _cercaCiudad) continue;
      lado[i] = lat;
      alto[i] = ay + alza;
      final e = _focal / p;
      pos[i * 2] = medioX + lat * e;
      pos[i * 2 + 1] = _hz + (_altoCam - ay - alza) * e;
    }
    // Las caras que miran a la cámara, en orden. Según dónde esté ella: qué pieza tapa a cuál y
    // qué costado se ve.
    final camL = -dx * cr + dz * sr, camA = -dx * sr - dz * cr;
    var aqui = 0;
    while (aqui < o.cortes.length && camA > o.cortes[aqui]) {
      aqui++;
    }
    final t = o.tri, m = o.triangulos, van = <int>[];
    final cerca = _profC(x, z) - 2600;
    for (var q = 0; q < m; q++) {
      final a = t[q * 3], b = t[q * 3 + 1], c = t[q * 3 + 2], pa = prof[a], pb = prof[b], pc = prof[c];
      if (pa < _cercaCiudad || pb < _cercaCiudad || pc < _cercaCiudad) continue;
      final ax = pos[a * 2], ay = pos[a * 2 + 1];
      if ((pos[b * 2] - ax) * (pos[c * 2 + 1] - ay) - (pos[b * 2 + 1] - ay) * (pos[c * 2] - ax) <= 0) continue;
      usado[a] = usado[b] = usado[c] = 1;
      final s = o.lado[q], capa = s != 0 && s * camL < 0 ? -2.0 : o.capa[q];
      // Pieza, capa, profundidad y cuál es, en un solo número: así se ordenan rapidito.
      van.add((((7 - (o.pieza[q] - aqui).abs()) << 8 | ((capa + 4) * 10).round()) << 13 | (8191 - ((pa + pb + pc) / 3 - cerca).clamp(0, 8191).toInt())) << 16 | q);
    }
    van.sort();
    // La luz, solo en los puntos que se ven: el sol (arriba, a un lado) y el cielo que se refleja.
    const sx = -.42, sy = .80, sz = -.43;
    final fase = (rueda * 3).floor() % 3, nb = _nieblaC(max(_cercaCiudad, cerca + 2600)), onor = o.nor;
    // De lejos basta con una sola dirección de vista para todo el modelo.
    final uno = cerca > 900, du = sqrt(dx * dx + dz * dz + 810000);
    var vx = -dx / du, vy = 900 / du, vz = -dz / du;
    for (var i = 0, k = 0; i < n; i++, k += 3) {
      if (usado[i] == 0) continue;
      final c = o.color[i], h = o.hecho[i];
      var r = (c >> 16 & 255).toDouble(), g = (c >> 8 & 255).toDouble(), b = (c & 255).toDouble();
      if (h == Hecho.luz) {
      } else if (h == Hecho.freno && freno) {
        r = 255;
        g = 52;
        b = 36;
      } else if ((h == Hecho.azulIzq && luz == 1) || (h == Hecho.azulDer && luz == 2)) {
        r = 150;
        g = 210;
        b = 255;
      } else {
        final qx = onor[k], qy = onor[k + 1], qz = onor[k + 2];
        final bx = qx * cl + qy * sl, by0 = -qx * sl + qy * cl;
        final by = by0 * cc + qz * sc, bz = qz * cc - by0 * sc;
        final nx = bx * cr + bz * sr, nz = -bx * sr + bz * cr;
        final sol = nx * sx + by * sy + nz * sz, ly = opos[k + 1];
        // Más oscuro abajo, cerca de la calle.
        var lum = (.56 + (sol > 0 ? .46 * sol : 0) + .1 * by) * (ly < 230 ? .74 + .26 * ly.abs() / 230 : 1);
        if (h == Hecho.rayo) lum *= (c >> 24 & 3) == fase ? 1.05 : .42;
        r *= lum;
        g *= lum;
        b *= lum;
        if (h != Hecho.mate && h != Hecho.rayo) {
          if (!uno) {
            final p = prof[i], la = lado[i], px = la * _camCos + p * _camSen, pz = p * _camCos - la * _camSen, py = alto[i] - _altoCam, e = 1 / sqrt(px * px + pz * pz + py * py);
            vx = -px * e;
            vy = -py * e;
            vz = -pz * e;
          }
          final nv = nx * vx + by * vy + nz * vz, w = nv > 0 ? 1 - nv : 1.0, vidrio = h == Hecho.vidrio;
          final f = w * w * w * (vidrio ? .75 : .34) + (vidrio ? .1 + (by > 0 ? .22 * by : 0) : 0);
          var br = 0.0;
          final hx = sx + vx, hy = sy + vy, hz = sz + vz, hh = nx * hx + by * hy + nz * hz;
          if (hh > 0) {
            br = hh * hh / (hx * hx + hy * hy + hz * hz);
            br *= br;
            br *= br;
            br *= br;
            br *= br * 120;
          }
          r += (176 - r) * f + br;
          g += (208 - g) * f + br;
          b += (232 - b) * f + br;
        }
      }
      col[i] = 0xff000000 | (r > 255 ? 255 : r < 0 ? 0 : r.toInt()) << 16 | (g > 255 ? 255 : g < 0 ? 0 : g.toInt()) << 8 | (b > 255 ? 255 : b < 0 ? 0 : b.toInt());
      if (nb > .02) col[i] = _conNiebla(col[i] & 0xffffff, nb);
    }
    final vPos = Float32List.sublistView(pos, 0, n * 2), vCol = Int32List.sublistView(col, 0, n);
    final pinta = Paint()..shader = hoja;
    void soltar(int desde, int hasta) {
      if (hasta <= desde) return;
      final ind = Uint16List((hasta - desde) * 3);
      for (var i = desde, k = 0; i < hasta; i++) {
        final q = (van[i] & 0xffff) * 3;
        ind[k++] = t[q];
        ind[k++] = t[q + 1];
        ind[k++] = t[q + 2];
      }
      final v = Vertices.raw(VertexMode.triangles, vPos, colors: vCol, textureCoordinates: o.uv, indices: ind);
      _c.drawVertices(v, BlendMode.modulate, pinta);
      v.dispose();
    }

    if (enMedio == null) return soltar(0, van.length);
    // La mascota va después del piso de la tolva y antes de la lata que la tapa.
    final corte = ((7 - (1 - aqui).abs()) << 8 | 36) << 29;
    var k = 0;
    while (k < van.length && van[k] < corte) {
      k++;
    }
    soltar(0, k);
    enMedio();
    soltar(k, van.length);
  }

  /// La sombra en la calle: de la forma del vehículo, con el borde difuminado. [atras] y
  /// [adelante]: dónde empieza y termina desde (x, z).
  void _sombraVehiculo(double x, double z, double rumbo, double medio, double atras, double adelante) {
    final f = sin(rumbo), g = cos(rumbo), pinta = Paint()..color = const Color(0x30000000);
    for (final e in const [46.0, 16.0, -14.0]) {
      final camino = Path();
      var k = 0;
      for (final (a, l) in [(atras - e, -medio * .6), (atras + 40, -medio - e), (adelante - 40, -medio - e), (adelante + e, -medio * .6), (adelante + e, medio * .6), (adelante - 40, medio + e), (atras + 40, medio + e), (atras - e, medio * .6)]) {
        final p = _proyC(x + f * a + g * l, z + g * a - f * l);
        if (p == null) return;
        k++ == 0 ? camino.moveTo(p.$1, p.$2) : camino.lineTo(p.$1, p.$2);
      }
      _c.drawPath(camino..close(), pinta);
    }
  }

  void _vecino(Vecino v, double rumbo) {
    final bus = v.tipo == 1, d = _profC(v.x, v.z), detalle = d < 4500 ? 2 : d < 10000 ? 1 : 0;
    if (d > 30000) return;
    _sombraVehiculo(v.x, v.z, rumbo, bus ? 286 : 222, 0, bus ? 1700 : 980);
    _modelo(
      _modelos['${bus ? 'bus' : 'carro${v.color}'}$detalle'] ??= bus ? modeloBus(detalle: detalle) : modeloCarro(v.color, detalle: detalle),
      v.x,
      v.z,
      rumbo,
      _hojaMia(),
      freno: v.velo < 900,
      rueda: (v.x + v.z).abs() / 420,
      ladea: v.choca >= 0 ? sin(min(v.choca, .5) * 2 * pi) * .09 * v.gira : 0,
    );
  }

  void _motorizado(Motorizado o) {
    final p = _proyC(o.x, o.z);
    if (p == null) return;
    final (x, y, s) = p;
    final f = 1.95 * s, col = o.tipo.color, preso = !o.libre && o.cae > .45;
    if (f * 200 < 2) return;
    final cae = o.libre ? 0.0 : (o.cae / .45).clamp(0.0, 1.0);
    final bambolea = o.tambalea > 0 ? sin(o.t * 34) * o.tambalea * .4 : 0.0;
    final d = _profC(o.x, o.z), detalle = d < 3800 ? 2 : d < 8000 ? 1 : 0;
    _sombraVehiculo(o.x, o.z, o.rumbo, preso ? 190 : 50, preso ? -170 : -210, preso ? 200 : 210);
    _modelo(
      _modelos['moto${o.n}$preso$detalle'] ??= modeloMoto(col, morral: o.n == 0, presa: preso, detalle: detalle),
      o.x,
      o.z,
      o.rumbo,
      _hojaMia(),
      // Se acuesta al doblar, como en una moto de verdad, y al caer.
      ladea: preso ? 0 : bambolea + cae * 1.2 + (o.giro >= 0 ? ((o.sale - o.d + 4) % 4 == 1 ? .34 : -.34) * sin(o.giro.clamp(0.0, 1.0) * pi) : 0),
      cabecea: o.escapa > .4 && o.libre ? .1 : 0,
      alza: preso ? 0 : sin(o.t * 21) * 2.5,
      rueda: o.t * o.velo / 420,
    );
    // Humo del escape cuando acelera, chispas del choque y el brillo del poder que lo frena.
    if (o.libre && o.escapa > 0) {
      for (var i = 0; i < 3; i++) {
        final u = (_t * 2.4 + i / 3) % 1;
        _mancha(Rect.fromCircle(center: Offset(x + 24 * f + sin(i * 2.0) * 14 * f, y - (30 + u * 60) * f), radius: (16 + u * 40) * f), Color.fromRGBO(120, 120, 126, .55 * (1 - u)), mezcla: BlendMode.srcOver);
      }
    }
    if (o.tambalea > .3 || !o.libre && o.cae < .3) {
      for (var i = 0; i < 7; i++) {
        final an = i * .9 + _t * 3, r = (60 + 40 * sin(i * 3.1)) * f;
        _brillo(x + cos(an) * r, y - 70 * f + sin(an) * r, 26 * f, const Color(0xccffc040));
      }
    }
    if (o.frenado > 0) _brillo(x, y - 110 * f, 170 * f, const Color(0x8860c8ff));
  }

  /// La víctima del robo: corre a la acera y pide ayuda.
  void _victima(Mundo m, Persecucion k, void Function(double, double, void Function()) meter) {
    if (m.tiempo > 25) return;
    final c = k.ciudad;
    final (i, j, d) = c.salida;
    final corre = ((m.tiempo - huyenRobo) / 2).clamp(0.0, 1.0);
    final v = Movil(i, j, d, 7700, -700 - corre * (c.medio(i, j, d) - 560))..ubicar(c);
    meter(v.x, v.z, () {
      final p = _proyC(v.x, v.z);
      if (p == null) return;
      final (x, y, s) = p;
      _sombraCalle(x, y, 260 * s);
      _pegarMolde('gente1', x, y - sin(m.tiempo * 9).abs() * 60 * s, s, esc: 1.15);
      if (m.tiempo < 9) _globo(m.tiempo < huyenRobo ? '¡Mi moto! ¡Mi teléfono!' : '¡Policía, atrápenlas!', x, y - 480 * s - 20);
    });
  }

  void _globo(String t, double x, double y) {
    final b = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y), width: t.length * 11.0 + 26, height: 36), const Radius.circular(14));
    _c.drawPath(
      Path()
        ..addRRect(b)
        ..addPolygon([Offset(x - 9, y + 16), Offset(x + 9, y + 16), Offset(x, y + 32)], true),
      Paint()..color = const Color(0xee14283c),
    );
    texto(_c, t, Offset(x, y), 19, al: TextAlign.center, ancho: 400, color: const Color(0xffffe27a));
  }

  // ------------------------------------------------------------ Las patrullas

  /// Unidades por cada punto de lo que va pintado encima de la patrulla.
  static const _escPatrulla = 1.75;

  /// La camioneta con la mascota montada en la tolva (o volando al lado, si vuela). [encima]: lo
  /// que se pinta por delante, con el (0, 0) en el medio de la cola.
  void _patrulla(double x, double z, double rumbo, int color, ImageShader hoja, {required int luz, required bool freno, double rueda = 0, double ladea = 0, double cabecea = 0, String? pet, double accion = 0, required void Function() encima}) {
    final fx = sin(rumbo), fz = cos(rumbo);
    (double, double, double)? en(double a, double h, double l) => _proyC(x + fz * a + fx * l, z - fx * a + fz * l, h);
    _sombraVehiculo(x, z, rumbo, 306, -40, 1290);
    _modelo(
      _modeloPatrulla(color),
      x,
      z,
      rumbo,
      hoja,
      luz: luz,
      freno: freno,
      rueda: rueda,
      ladea: ladea,
      cabecea: cabecea,
      enMedio: pet == null || mascotaVuela(pet)
          ? null
          : () {
              // Va parada en la tolva, agarrando brisa.
              final p = en(mascotaTolva.$1, mascotaTolva.$2, mascotaTolva.$3);
              if (p == null) return;
              final acc = accion > .3, q = (_t * 3).floor() % 2 * 2;
              const b = Rect.fromLTWH(-46, -104, 92, 110);
              _c.save();
              _c.translate(p.$1, p.$2);
              _c.scale(1.95 * p.$3);
              _pegar(
                _sprite('corre$pet$q$acc', b, 2.2, (c) => conContorno(c, 2, (p) => pet == 'michu' ? dibujarMichuCorre(p, paso: q / 4, accion: acc ? 1 : 0) : dibujarTsunamiCorre(p, paso: q / 4, accion: acc ? 1 : 0))),
                b,
              );
              _c.restore();
            },
    );
    for (final s in const [-1, 1]) {
      final p = en(lucesPatrulla.$1 * s, lucesPatrulla.$2, lucesPatrulla.$3);
      if (p != null && luz == (s < 0 ? 1 : 2)) _brillo(p.$1, p.$2, 230 * p.$3, const Color(0xcc3a90ff));
      final f = freno ? en(259.0 * s, 210, -10) : null;
      // El resplandor de los frenos, solo si se le ve la cola.
      if (f != null && (_camCx - x) * fx + (_camCz - z) * fz < 0) _brillo(f.$1, f.$2, 85 * f.$3, const Color(0x99ff2010));
    }
    final p = en(0, 0, 0);
    if (p == null) return;
    _c.save();
    _c.translate(p.$1, p.$2);
    _c.scale(_escPatrulla * p.$3);
    if (mascotaVuela(pet)) {
      _c.save();
      _c.translate(0, -52);
      _mascotaEspalda(pet!, accion, 0);
      _c.restore();
    }
    encima();
    _c.restore();
  }

  /// Deja hechos los dibujos de la patrulla del rival (en plena persecución serían un tirón).
  void _precalentarPatrullaRival(Atuendo ropa) {
    _modeloPatrulla(patrullaNegra);
    _hojaDelRival();
  }

  void _patrullaPropia(Mundo m, Persecucion k) {
    final p = _proyC(m.x, m.y);
    if (p == null) return;
    final sacude = k.golpe > 0 ? sin(_t * 70) * k.golpe * 12 : 0.0, bache = m.vx > 100 ? sin(_t * 23) * 1.2 : 0.0;
    final frena = m.entrada.abajo || m.vx < 1 && !m.gano;
    _c.save();
    _c.translate(sacude, bache);
    _patrulla(
      m.x,
      m.y,
      k.yo.rumbo,
      patrullaBlanca,
      _hojaMia(),
      luz: k.sirena ? 1 + (_t * 6).floor() % 2 : 0,
      freno: frena,
      rueda: k.yo.s / 420,
      // La carrocería se recuesta al girar, y la trompa baja al frenar y sube con el turbo.
      ladea: -k.inclina * .035 + (k.golpe > 0 ? sin(_t * 50) * k.golpe * .05 : 0),
      cabecea: m.vx < 60 ? 0 : frena ? -.018 : ((m.vx - veloPatrulla) / 60000).clamp(0.0, .03),
      pet: m.mascota,
      accion: m.petAccion,
      encima: () => _encimaPatrulla(m, k),
    );
    _c.restore();
  }

  /// Lo que lleva encima: el turbo, el escudo, el humo y las llamas del Fénix.
  void _encimaPatrulla(Mundo m, Persecucion k) {
    if (m.resucitando) {
      _c.save();
      _c.translate(0, -140);
      _c.scale(1.8);
      dibujarRenacer(_c, _t, m.muerto / duraRenacer);
      _c.restore();
    }
    final turbo = ((m.vx - veloPatrulla - 300) / 1500).clamp(0.0, 1.0);
    if (turbo > 0 && !m.entrada.abajo) {
      final largo = (50 + 34 * sin(_t * 41)) * turbo;
      _llama
        ..reset()
        ..moveTo(98, -30)
        ..quadraticBezierTo(109, largo * 1.1 - 20, 120, -30)
        ..close();
      _c.drawPath(_llama, _pintaLlama);
      _brillo(109, -16 + largo * .3, 26 + largo * .5, const Color(0x88ff9020));
    }
    if (m.escudo || m.burbuja > 0) _burbujaPatrulla(m.burbuja > 0 ? const Color(0xff7dffa0) : const Color(0xff9fe4ff));
    if (m.muerto >= 0 && !m.resucitando) {
      for (var i = 0; i < 6; i++) {
        final u = (m.muerto * .8 + i / 6) % 1;
        _mancha(Rect.fromCircle(center: Offset(sin(i * 2.1) * 60, -250 - u * 420), radius: 60 + u * 120), Color.fromRGBO(70, 70, 76, .7 * (1 - u)), mezcla: BlendMode.srcOver);
      }
    }
    if (k.golpe > .3) _brillo(0, -200, 240 * k.golpe, const Color(0x44ffffff));
  }

  void _burbujaPatrulla(Color k) {
    final r = Rect.fromCenter(center: const Offset(0, -140), width: 470, height: 350);
    _c.drawOval(r, Paint()..shader = Gradient.radial(r.center, 235, [k.withValues(alpha: .05), k.withValues(alpha: .25), k.withValues(alpha: .6)], const [0, .8, 1]));
  }

  /// La patrulla del rival: negra, para no confundirla con la propia.
  void _patrullaRival(Duelo d, Pose r) {
    _patrulla(
      r.x,
      r.y,
      d.rumboRival,
      patrullaNegra,
      _hojaDelRival(),
      luz: 1 + (_t * 6 + 1).floor() % 2,
      freno: false,
      rueda: (r.x + r.y).abs() / 420,
      pet: d.mascotaRival,
      accion: d.graciaRival,
      encima: () {
        if (d.escudoRival || d.burbujaRival) _burbujaPatrulla(d.burbujaRival ? const Color(0xff7dffa0) : const Color(0xff9fe4ff));
        if (d.renaceRival) _brillo(0, -150, 300, const Color(0xaaff7020));
      },
    );
    final p = _proyC(r.x, r.y, 720);
    if (p != null) texto(_c, d.rival.nombre, Offset(p.$1, p.$2 - 12), 18, al: TextAlign.center, ancho: 300, color: const Color(0xffffb347));
  }

  // ------------------------------------------------------------ Marcas y marcador

  static Color _colorLadron(int n) => const [Color(0xffff4a3c), Color(0xff3ae06a), Color(0xffe8ecf4)][n];

  /// Encima de cada motorizado libre: su flecha de color, los choques que le faltan y a cuántos
  /// metros va. Si no está en la pantalla, una flecha en el borde dice hacia qué lado queda.
  void _marcas(Mundo m, Persecucion k) {
    if (m.gano || m.tiempo < huyenRobo) return;
    final puestas = <Offset>[];
    for (final o in k.motos) {
      if (!o.libre || !o.aLaVista) continue;
      final d = Persecucion.distancia(k.yo, o), col = _colorLadron(o.n), p = _proyC(o.x, o.z, 620), metros = '${(d / unidadesMetro).round()} m';
      if (p != null && p.$1 > 70 && p.$1 < _w - 70) {
        // Las que van juntas, una encima de la otra.
        var alza = 0.0;
        final base = min(p.$2, _hz + 10) - 16;
        while (puestas.any((e) => (e.dx - p.$1).abs() < 62 && (e.dy - (base - alza)).abs() < 50)) {
          alza += 50;
        }
        puestas.add(Offset(p.$1, base - alza));
        final x = p.$1, y = base - alza - sin(_t * 6) * 3;
        _c.drawPath(Path()..addPolygon([Offset(x - 13, y - 14), Offset(x + 13, y - 14), Offset(x, y + 5)], true), Paint()..color = col);
        _puntosVida(x, y - 25, o.vida, col);
        texto(_c, metros, Offset(x, y - 44), 17, al: TextAlign.center, ancho: 200, color: col);
        if (k.apuntado != o) continue;
        final q = _proyC(o.x, o.z, 260)!, c = Offset(q.$1, q.$2), r = max(18.0, 250 * q.$3) * (1 + sin(_t * 8) * .08);
        final pinta = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xddff4030);
        _c.drawCircle(c, r, pinta);
        for (var i = 0; i < 4; i++) {
          final u = Offset.fromDirection(i * pi / 2 + _t * 1.5, r);
          _c.drawLine(c + u * .7, c + u * 1.25, pinta);
        }
      } else if (d < 16000) {
        final s = _latC(o.x, o.z) > 0 ? 1 : -1, x = s > 0 ? _w - 44.0 : 44.0, y = 300.0 + o.n * 58;
        _c.drawPath(
          Path()..addPolygon([Offset(x - s * 12, y - 17), Offset(x + s * 16, y), Offset(x - s * 12, y + 17)], true),
          Paint()..color = col.withValues(alpha: .75 + .25 * sin(_t * 8)),
        );
        texto(_c, metros, Offset(x - s * 4, y + 28), 14, al: TextAlign.center, ancho: 120, color: col);
      }
    }
  }

  void _puntosVida(double x, double y, int vida, Color col) {
    for (var q = 0; q < chocesParaCaer; q++) {
      final o = Offset(x + (q - 1) * 11, y);
      _c.drawCircle(o, 4.6, Paint()..color = const Color(0xaa000000));
      if (q < vida) _c.drawCircle(o, 3.4, Paint()..color = col);
    }
  }

  /// Arriba a la derecha, uno por motorizado: su casco y los choques que le faltan (preso: con la
  /// marca verde).
  void _iconoLadron(Mundo m, int n, double x, bool on) {
    final o = m.persecucion!.motos[n];
    if (on) _brillo(x, 32, 26, const Color(0x9970e090));
    _c.drawCircle(Offset(x, 30), 14, Paint()..color = const Color(0xccffffff));
    _c.drawCircle(Offset(x, 30), 12, Paint()..color = Color(0xff000000 | o.tipo.color));
    _c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 9, 28, 18, 7), const Radius.circular(3)), Paint()..color = const Color(0xff101418));
    if (!on) return _puntosVida(x, 52, o.vida, _colorLadron(n));
    _c.drawPath(
      Path()..addPolygon([Offset(x - 9, 30), Offset(x - 2, 38), Offset(x + 12, 20)], false),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xff4af07a),
    );
  }

  void _hudPersecucion(Mundo m) {
    final k = m.persecucion!;
    _radarCiudad(m, k);
    if (m.tiempo < huyenRobo + .6 && (_t * 4).floor().isEven) {
      texto(_c, '¡ROBO EN PROGRESO!', Offset(_w / 2, 96), 34, al: TextAlign.center, color: const Color(0xffff6a50));
    }
    if (m.gano || m.muerto >= 0 || m.tiempo < duraRobo || k.faltaCruce > 9500) return;
    // El cruce que viene: por dónde se puede ir y, en verde, por dónde van.
    final cx = _w / 2, y = 92.0, cerca = k.faltaCruce < 4500;
    for (var q = 0; q < 3; q++) {
      if (!k.salidas[q]) continue;
      final es = q == k.sugiere, x = cx + (q - 1) * 62, r = es ? 25.0 + (cerca ? sin(_t * 10) * 2.5 : 0) : 19.0;
      _c.drawCircle(Offset(x, y), r, Paint()..color = es ? const Color(0xee20b050) : const Color(0x99182030));
      _c.save();
      _c.translate(x, y);
      _c.rotate((q - 1) * pi / 2);
      _c.scale(r / 25);
      _c.drawPath(
        Path()..addPolygon(const [Offset(0, -16), Offset(13, 0), Offset(5, 0), Offset(5, 15), Offset(-5, 15), Offset(-5, 0), Offset(-13, 0)], true),
        Paint()..color = es ? const Color(0xffffffff) : const Color(0xbbffffff),
      );
      _c.restore();
    }
    texto(_c, '${max(0, k.faltaCruce / unidadesMetro).round()} m', Offset(cx, y + 36), 16, al: TextAlign.center, ancho: 200);
  }

  /// El radar: el plano de la ciudad con la patrulla y los motorizados. A los que están lejos solo
  /// se les ve dónde estaban hace un momento.
  void _radarCiudad(Mundo m, Persecucion k) {
    final c = k.ciudad;
    const b = Rect.fromLTWH(24, 92, 206, 130);
    final e = (b.width - 18) / (c.xs.last - c.xs.first), mx = (c.xs.first + c.xs.last) / 2, mz = (c.zs.first + c.zs.last) / 2;
    Offset en(double x, double z) => b.center + Offset((x - mx) * e, -(z - mz) * e);
    _pegar(
      _sprite('radar', b, 1.6, (cv) {
        cv.drawRRect(RRect.fromRectAndRadius(b, const Radius.circular(12)), Paint()..color = const Color(0xc8122030));
        cv.drawRRect(
          RRect.fromRectAndRadius(b.deflate(1), const Radius.circular(11)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = const Color(0x8890c0e8),
        );
        for (var i = 0; i < c.columnas; i++) {
          for (var j = 0; j < c.filas; j++) {
            for (final d in const [0, 1]) {
              if (!c.calle(i, j, d)) continue;
              cv.drawLine(
                en(c.xs[i], c.zs[j]),
                en(c.xs[i + Ciudad.pasoI[d]], c.zs[j + Ciudad.pasoJ[d]]),
                Paint()
                  ..strokeWidth = d == 1 && j == c.salida.$2 ? 6 : 4
                  ..strokeCap = StrokeCap.round
                  ..color = const Color(0xff8fa4b8),
              );
            }
          }
        }
      }),
      b,
    );
    for (final o in k.motos) {
      if (!o.libre) continue;
      final p = en(o.vistoX, o.vistoZ), col = _colorLadron(o.n);
      if (o.aLaVista) {
        _c.drawCircle(p, 8 + sin(_t * 6) * 1.5, Paint()..color = col.withValues(alpha: .35));
        _c.drawCircle(p, 5, Paint()..color = col);
        continue;
      }
      // Se va borrando hasta la próxima señal.
      final u = (m.tiempo / cadaRadar) % 1;
      _c.drawCircle(
        p,
        5 + u * 9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = col.withValues(alpha: 1 - u * .8),
      );
      _c.drawCircle(p, 3.4, Paint()..color = col.withValues(alpha: 1 - u * .5));
    }
    final r = duelo?.poseRival();
    if (r != null && r.modo == Modo.patrulla) _c.drawCircle(en(r.x, r.y), 4.5, Paint()..color = const Color(0xffffb347));
    final yo = en(m.x, m.y), flecha = Path()..addPolygon(const [Offset(0, -10), Offset(7, 7), Offset(0, 3), Offset(-7, 7)], true);
    _c.save();
    _c.translate(yo.dx, yo.dy);
    _c.rotate(k.yo.rumbo);
    _c.drawPath(flecha, Paint()..color = const Color(0xff4aa8ff));
    _c.drawPath(
      flecha,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xffffffff),
    );
    _c.restore();
  }
}
