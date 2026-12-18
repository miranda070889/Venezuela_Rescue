part of 'pintor.dart';

/// Distancia del ojo al plano del juego y altura del horizonte sobre la calle: con ellas se
/// calcula la perspectiva de toda la ciudad.
const _ojo = 900.0, _altoOjo = -210.0;

/// Donde termina la calle y empieza la acera (hacia el fondo), y hasta dónde llega la ciudad.
const _bordillo = 110.0, _finCiudad = 3000.0;

/// Una fachada parada en la ciudad. [z]: qué tan lejos está de la calle. [e]: su tamaño.
/// [fondo]: lo que mide hacia adentro; entonces es un edificio con sus costados ([lado]).
/// [u0] y [u1]: el pedazo de la pieza que se usa.
class _Casa {
  const _Casa(this.n, this.x, this.z, this.e, {this.fondo = 0, this.lado, this.u0 = 0, this.u1, this.espejo = false});
  final String n;
  final double x, z, e, fondo, u0;
  final double? u1;
  final String? lado;
  final bool espejo;
}

/// Un pedazo de piso: de [xa] a [xb], desde la profundidad [za] hasta [zb].
typedef _Piso = (String tipo, double xa, double xb, double za, double zb);

const _pisosSF = <_Piso>[
  ('acera', 1900, 3300, 260, 1500),
  ('losas', 3300, 5000, 260, 2300),
  ('calle', 5000, 5420, _bordillo, _finCiudad),
  ('grama', 5420, 7240, 260, 2300),
  ('calle', 7240, 7600, _bordillo, _finCiudad),
  ('ladrillo', 7600, 9900, 260, 1500),
  ('calle', 9900, 10300, _bordillo, _finCiudad),
  ('acera', 10300, 11640, 260, 1400),
  ('calle', 11640, 12080, _bordillo, _finCiudad),
  ('losas', 12900, 14600, 260, 2300),
  ('calle', 14600, 15000, _bordillo, _finCiudad),
  ('calle', 16360, 16800, _bordillo, _finCiudad),
  ('grama', 17860, 19240, 260, 2300),
  ('calle', 19240, 19600, _bordillo, _finCiudad),
  ('losas', 19600, 21250, 260, 1200),
  ('calle', 21250, 21640, _bordillo, _finCiudad),
  ('tierra', 23150, 26800, _bordillo, _finCiudad),
];

/// San Fernando, de lo más lejano a lo más cercano.
final _ciudadSF = <_Casa>[
  // Entrada: el río Apure y el puente que lo cruza se dibujan aparte.
  const _Casa('sf_casas', 2060, 330, 1.45, fondo: 1500, lado: 'sf_casas_b', u1: 830),
  // La fuente de los caimanes, con el obelisco y el edificio federal.
  const _Casa('sf_federal', 3150, 1500, 2.1, fondo: 900, lado: 'sf_casas'),
  const _Casa('sf_obelisco', 4640, 820, 1.35),
  const _Casa('palma', 4300, 700, 1.5),
  const _Casa('palma', 3080, 900, 1.5),
  const _Casa('sf_fuente', 3480, 400, 1.1),
  const _Casa('palma', 4560, 330, 1.25),
  // El Negro Primero, en su redoma de grama.
  const _Casa('sf_casas_b', 5300, 1750, 2, u1: 1180),
  const _Casa('samanS', 5350, 1000, 1.5),
  const _Casa('samanS', 6560, 900, 1.5),
  const _Casa('sf_farol', 5560, 620, 1.3),
  const _Casa('sf_farol', 6900, 620, 1.3),
  const _Casa('sf_negro', 5980, 420, 1.02),
  const _Casa('sf_farol', 5650, 300, 1.15),
  const _Casa('sf_farol', 6800, 300, 1.15),
  // La plaza de ladrillo, con su casona de arcos y los árboles grandes.
  const _Casa('sf_casona', 7650, 960, 1.75, fondo: 1100, lado: 'sf_casona'),
  const _Casa('samanS', 7500, 620, 1.45),
  const _Casa('araguaney', 9150, 600, 1.3),
  const _Casa('sf_busto', 8640, 400, 1.5),
  const _Casa('samanS', 8850, 300, 1.2),
  // El Palacio Barbarito, en su esquina.
  const _Casa('sf_palacio', 10300, 400, 1.36, fondo: 1300, lado: 'sf_palacio'),
  const _Casa('sf_casas', 12080, 340, 1.4, fondo: 1500, lado: 'sf_casas_b', u0: 540, u1: 1120),
  // El monumento a la música llanera.
  const _Casa('sf_casas_b', 12700, 1700, 2, u1: 1180),
  const _Casa('araguaney', 12800, 760, 1.4),
  const _Casa('palma', 14150, 640, 1.5),
  const _Casa('sf_musica', 13160, 400, 1.08),
  // La casa amarilla y la calle del comercio.
  const _Casa('sf_amarilla', 15000, 340, 1.5, fondo: 1350, lado: 'sf_amarilla'),
  const _Casa('sf_rosado', 16800, 340, 1.45, fondo: 1500, lado: 'sf_rosado'),
  // La mujer llanera, en su parque.
  const _Casa('sf_casas', 17700, 1750, 2, u1: 900),
  const _Casa('bucare', 17900, 900, 1.5),
  const _Casa('samanS', 18600, 760, 1.4),
  const _Casa('sf_farol', 18120, 420, 1.2),
  const _Casa('sf_farol', 18860, 420, 1.2),
  const _Casa('sf_mujer', 18440, 330, 1.12),
  // El museo.
  const _Casa('sf_museo', 19640, 520, 1.45, fondo: 900, lado: 'sf_casas'),
  const _Casa('palma', 19420, 330, 1.2),
  const _Casa('araguaney', 20820, 330, 1.1),
  // El barrio, antes del basurero.
  const _Casa('sf_barrio', 21640, 340, 1.16, fondo: 1200, lado: 'sf_barrio'),
  // El basurero: cerros y cerros de basura.
  const _Casa('sf_monton', 22700, 2300, 3.4),
  const _Casa('sf_monton', 25300, 2400, 3.8, espejo: true),
  const _Casa('sf_monton', 23900, 1500, 2.3),
  const _Casa('sf_monton', 25600, 1300, 2.2),
  const _Casa('sf_monton', 23100, 800, 1.5, espejo: true),
  const _Casa('sf_monton', 24700, 700, 1.35),
  const _Casa('sf_monton', 23850, 330, .85, espejo: true),
  const _Casa('sf_monton', 25350, 330, 1),
]..sort((a, b) => b.z.compareTo(a.z));

/// San Fernando de Apure (mundo 13), en perspectiva de verdad: cada fachada está parada en su
/// sitio de la ciudad, con sus costados y sus calles que se van a lo lejos, y el piso llega hasta
/// el horizonte. Al caminar, lo cercano pasa rápido y lo lejano despacio: uno va por dentro.
extension PintorBasurero on Pintor {
  Future<void> _precalentarBasurero(Nivel nivel, int carga) {
    final m = Mundo(nivel: nivel);
    return _recorrerAlCargar(carga, nivel.largo, 800, (x, lienzo) {
      m
        ..x = x
        ..enJefe = x > nivel.inicioJefe;
      pintar(lienzo, const Size(1600, altoVista), m, 0, hud: false);
    });
  }

  double get _centroSF => camX + _w / 2;

  /// Un punto de la ciudad, en la pantalla (con el juego ya trasladado: x del nivel, piso en 0).
  Offset _pt(double x, double y, double z) {
    final s = _ojo / (_ojo + z);
    return Offset(_centroSF + (x - _centroSF) * s, _altoOjo + (y - _altoOjo) * s);
  }

  Path _sueloPath(double xa, double xb, double za, double zb) => Path()..addPolygon([_pt(xa, 0, za), _pt(xb, 0, za), _pt(xb, 0, zb), _pt(xa, 0, zb)], true);

  /// La bruma del llano, que va tapando lo lejano.
  Color _brumaSF(double z) => Color.lerp(const Color(0xffcfe2ee), const Color(0xffe0b890), ((_m.x - 21500) / 2500).clamp(0.0, 1.0))!.withValues(alpha: ((z - 500) / 4200).clamp(0.0, .62));

  void _piso(String tipo, double xa, double xb, double za, double zb) {
    final im = _imagen('sf_p_$tipo');
    // Solo lo que se ve: a lo lejos se ve más ancho.
    final medio = (_w / 2 + 80) * (_ojo + zb) / _ojo;
    xa = max(xa, _centroSF - medio);
    xb = min(xb, _centroSF + medio);
    if (im == null || xb <= xa) return;
    _c.save();
    _c.translate(_centroSF, _altoOjo);
    _c.transform(matriz(1, 0, 0, 0, 0, 1 / _ojo, -_centroSF, -_altoOjo, 1));
    final e = 400 / im.width;
    _c.drawRect(
      Rect.fromLTRB(xa, za, xb, zb),
      Paint()..shader = ImageShader(im, TileMode.repeated, TileMode.repeated, (Matrix4SF.escala(e)), filterQuality: FilterQuality.medium),
    );
    _c.restore();
  }

  /// Un pedazo de fachada (de [u0] a [u1]) que arranca en ([x], [z]) y sigue hacia ([dx], [dz]).
  void _pared3(String n, double u0, double u1, double x, double z, double dx, double dz, double e, {double luz = 1, bool espejo = false}) {
    final im = _imagen(n), p = piezas[n]!;
    if (im == null) return;
    final f = im.width / p.ancho;
    final bruma = _brumaSF(z + (dz > 0 ? (u1 - u0) * e * .4 : 0));
    _c.save();
    _c.translate(_centroSF, _altoOjo);
    _c.transform(matriz(dx * e, 0, dz * e / _ojo, 0, e, 0, x - _centroSF, -_altoOjo, (_ojo + z) / _ojo));
    if (espejo) {
      _c
        ..translate(u1 - u0, 0)
        ..scale(-1, 1);
    }
    final pinta = Paint()..filterQuality = FilterQuality.medium;
    // A la sombra y con bruma en una sola pasada: color * luz + bruma.
    final a = bruma.a, k = luz * (1 - a);
    if (a > .01 || luz < 1) {
      pinta.colorFilter = ColorFilter.matrix([k, 0, 0, 0, bruma.r * a * 255, 0, k, 0, 0, bruma.g * a * 255, 0, 0, k, 0, bruma.b * a * 255, 0, 0, 0, 1, 0]);
    }
    _c.drawImageRect(im, Rect.fromLTWH(u0 * f, 0, (u1 - u0) * f, im.height.toDouble()), Rect.fromLTWH(0, -p.alto, u1 - u0, p.alto + p.abajo), pinta);
    _c.restore();
  }

  bool _seVe(double xa, double xb, double za, double zb) {
    var izq = false, der = false;
    for (final z in [za, zb]) {
      final a = _pt(xa, 0, z).dx - camX, b = _pt(xb, 0, z).dx - camX;
      izq = izq || b > -20;
      der = der || a < _w + 20;
    }
    return izq && der;
  }

  void _casa(_Casa k) {
    final n = k.n == 'samanS' ? 'saman' : k.n, p = piezas[n]!;
    final u1 = k.u1 ?? p.ancho, ancho = (u1 - k.u0) * k.e;
    if (!_seVe(k.x, k.x + ancho, k.z, k.z + k.fondo)) return;
    if (k.fondo > 0) {
      // Los costados: solo el que da hacia nosotros.
      final l = k.lado!, anchoLado = piezas[l]!.ancho, izq = _centroSF < k.x;
      if (izq || _centroSF > k.x + ancho) {
        // El costado tiene la altura de su propia pieza: se estira para calzar con el frente.
        final e = k.e;
        for (var d = k.fondo; d > 1;) {
          final largo = min(anchoLado, d / e), resto = d % (anchoLado * e), tramo = resto > 1 && d == k.fondo ? resto / e : largo;
          d -= tramo * e;
          _pared3(l, 0, tramo, izq ? k.x : k.x + ancho, k.z + d, 0, 1, e, luz: .74);
        }
      }
    } else {
      // Sombra al pie, para que no flote.
      final o = _pt(k.x + ancho / 2, 0, k.z), s = _ojo / (_ojo + k.z);
      _mancha(Rect.fromCenter(center: o, width: ancho * s * (p.ancho > 450 && p.ancho < 530 ? .5 : 1.1), height: 46 * s), const Color(0x66000000), mezcla: BlendMode.srcOver);
    }
    // Los cerros de basura, un poco a la sombra: lo que se juega resalta delante.
    _pared3(n, k.u0, u1, k.x, k.z, 1, 0, k.e, espejo: k.espejo, luz: n == 'sf_monton' ? .74 : 1);
  }

  // ------------------------------------------------------------ Cielo

  void _cieloBasurero(Mundo m) {
    final u = ((m.x - 21500) / 2500).clamp(0.0, 1.0);
    final sol = Offset(_w * .78 - camX * .004 % 60, 120);
    _brillo(sol.dx, sol.dy, 400, Color.lerp(const Color(0x66fff0b0), const Color(0x66ff9a40), u)!);
    _c.drawCircle(sol, 46, Paint()..color = Color.lerp(const Color(0xfffffbe0), const Color(0xffffd890), u)!);
    for (var q = 0; q < 6; q++) {
      final x = (q * 410 - camX * .02 + _t * 6) % (_w + 700) - 350, y = 70.0 + q * 53 % 190;
      const b = Rect.fromLTRB(-230, -110, 230, 40);
      final im = _sprite('nubeMin${q % 3}', b, .6, (c) {
        final rr = Random(q % 3 + 71);
        for (var k = 0; k < 9; k++) {
          final rad = 34 + rr.nextDouble() * 34 - (k - 4).abs() * 4, o = Offset(-170 + k * 42.0 + rr.nextDouble() * 20, -rad * .6 + 10);
          c.drawCircle(o, rad, Paint()..shader = Gradient.radial(o.translate(-rad * .3, -rad * .4), rad * 1.4, const [Color(0xffffffff), Color(0xfff2f6fa), Color(0xffbccad8)], const [0, .55, 1]));
        }
        c.drawRect(const Rect.fromLTRB(-230, 18, 230, 40), Paint()..blendMode = BlendMode.clear);
      });
      _pegar(im, b.shift(Offset(x, y)), Paint()..color = Color.fromRGBO(255, 255, 255, .9 - .5 * u));
    }
    // Los zamuros, dando vueltas en remolino sobre toda la ciudad (y más todavía en el basurero).
    final n = ligero ? 6 : (9 + u * 9).round();
    for (var q = 0; q < n; q++) {
      final a = _t * (.28 + q % 4 * .06) + q * 2.1, r = 70.0 + q % 5 * 38;
      final cx = (_w * (.12 + q % 4 * .26) - camX * (.03 + q % 3 * .01)) % (_w + 400) - 200;
      final o = Offset(cx + cos(a) * r, 120 + q * 47 % 190 + sin(a) * r * .3), tam = .3 + q % 3 * .12 + sin(a) * .05;
      const ciclo = 2 * pi / 7, b = Rect.fromLTRB(-92, -62, 82, 64);
      // Planean casi todo el tiempo; de vez en cuando aletean.
      final aletea = sin(_t * .9 + q * 1.3) > .5, f = aletea ? ((_t + q) % ciclo / ciclo * 12).floor() % 12 : 1;
      _c.save();
      _c.translate(o.dx, o.dy);
      _c.scale(sin(a) > 0 ? -tam : tam, tam);
      _pegar(_sprite('zamuro/$f/false/false/false', b, 1.2, (c) => dibujarZamuro(Pincel(c, 1), t: f / 12 * ciclo)), b, Paint()..color = Color.fromRGBO(255, 255, 255, .55 + tam * .5));
      _c.restore();
    }
  }

  // ------------------------------------------------------------ La ciudad

  void _fondoBasurero(Mundo m) {
    _c.save();
    _c.translate(-camX, ySuelo);
    final cx = _centroSF;
    // El monte del llano en el horizonte, y el suelo hasta allá.
    _c.drawPath(_sueloPath(cx - 9000, cx + 9000, 2500, 9000), Paint()..color = Color.lerp(const Color(0xffa8bc8c), const Color(0xffb09468), ((m.x - 21500) / 2500).clamp(0.0, 1.0))!);
    for (var x = ((cx - 4200) / 2400).floor() * 2400.0; x < cx + 4200; x += 2400) {
      _pared3('sf_ribera', 0, 1600, x, 3600, 1, 0, 1.52);
    }
    final rio = cx - (_w / 2 + 80) * 3.2 < 2100;
    if (cx > 800) {
      _piso('acera', max(2000, cx - 6000), 23150, _bordillo, _finCiudad);
      // Una cuadra de casas cierra el fondo de la ciudad.
      for (var k = 0; k < 8; k++) {
        final x = 2100 + k * 2650.0;
        if (_seVe(x, x + 2600, 2650, 2650)) _pared3(k.isEven ? 'sf_casas_b' : 'sf_casas', 0, 1300, x, 2650, 1, 0, 2.04);
      }
    }
    if (rio) _rioApure(m);
    for (final (t, xa, xb, za, zb) in _pisosSF) {
      if (_seVe(xa, xb, za, zb)) _piso(t, xa, xb, za, zb);
    }
    // Bruma sobre el piso lejano.
    final y0 = _pt(0, 0, 600).dy, y1 = _pt(0, 0, 3000).dy;
    _c.drawRect(Rect.fromLTRB(camX - 20, y1, camX + _w + 20, y0), Paint()..shader = Gradient.linear(Offset(0, y1), Offset(0, y0), [_brumaSF(3000), _brumaSF(0)]));
    for (final k in _ciudadSF) {
      _casa(k);
    }
    if (cx > 22000) _humoBasurero(m);
    _aceraYCalle(m);
    _c.restore();
  }

  /// El Apure, ancho y marrón, con el puente que lo cruza hasta la otra orilla.
  void _rioApure(Mundo m) {
    final cx = _centroSF, izq = cx - 5200;
    final a = _pt(izq, 0, 270), b = _pt(izq, 0, 3400);
    _c.drawPath(
      _sueloPath(izq, 2000, 270, 3400),
      Paint()..shader = Gradient.linear(Offset(0, b.dy), Offset(0, a.dy), const [Color(0xffc8d0c0), Color(0xffb09a70), Color(0xff8a6a42)], const [0, .35, 1]),
    );
    // Brillos del agua, que se mueven con la corriente.
    final r = Random(9);
    for (var k = 0; k < (ligero ? 40 : 90); k++) {
      final u = r.nextDouble(), z = 290 + u * u * 2600, medio = (_w / 2 + 60) * (_ojo + z) / _ojo;
      final x = cx - medio + (r.nextDouble() * medio * 2 - cx + _t * 34) % (medio * 2), l = 40 + r.nextDouble() * 90;
      if (x + l > 2000) continue;
      final f = .5 + .5 * sin(_t * 1.6 + k);
      _c.drawLine(_pt(x, 0, z), _pt(x + l, 0, z), Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3.4 * _ojo / (_ojo + z)
        ..color = Color.fromRGBO(255, 240, 205, .18 + .4 * f));
    }
    // El puente sale de este lado y se va achicando hasta la otra orilla.
    const largo = 3150.0, e = largo / 1500;
    _c.save();
    _c.translate(0, 0);
    for (var k = 4; k >= 0; k--) {
      // Por tramos, para que cada uno tenga su bruma.
      final u = k * 300.0;
      _pared3('sf_puente', u, u + 301, 1900 - u * e * .72, 420 + u * e * .694, -.72, .694, e);
    }
    _c.restore();
    // Una curiara con su pescador.
    final bx = 300 + (_t * 16) % 900, o = _pt(bx, 0, 620);
    const bb = Rect.fromLTRB(-90, -80, 90, 20);
    _pegar(
      _sprite('curiaraSF', bb, 1, (c) {
        final p = Pincel(c, 1);
        p.rama(const Offset(6, -8), const Offset(8, -40), 9, 8, 0xf0ece0);
        p.bola(9, -50, 7, 8, 0xa8704a);
        p.poli(const [Offset(-8, -52), Offset(26, -52), Offset(14, -64), Offset(4, -64)], 0xe8c878);
        p.linea(const Offset(14, -34), const Offset(52, 12), 3, p.tono(0x6a4426));
        p.camino(
          Path()
            ..moveTo(-84, -16)
            ..quadraticBezierTo(0, -2, 84, -18)
            ..quadraticBezierTo(50, 10, 0, 10)
            ..quadraticBezierTo(-50, 10, -84, -16)
            ..close(),
          0x8a4c28,
          vert: true,
        );
      }),
      bb.shift(o + Offset(0, sin(_t * 1.4) * 2)),
    );
    // El malecón: acera y baranda.
    _piso('acera', izq, 2000, _bordillo, 270);
    for (var x = ((cx - (_w / 2 + 80) * 1.3) / 480).floor() * 480.0; x < 2000; x += 480) {
      _pared3('sf_baranda', 0, 400, x, 262, 1, 0, 1.2);
    }
  }

  /// Humo del basurero, que sube entre los cerros.
  void _humoBasurero(Mundo m) {
    for (final (k, x) in const [22900.0, 24200.0, 25300.0, 26100.0].indexed) {
      for (var q = 0; q < (ligero ? 5 : 10); q++) {
        final u = (q / 10 + _t * .05 + k * .13) % 1, o = _pt(x + sin(u * 5 + k) * 60 + u * 220, -240 - u * 900, 1400);
        _mancha(Rect.fromCenter(center: o, width: 90 + u * 240, height: 80 + u * 170), const Color(0xff5c5650).withValues(alpha: .34 * sin(pi * u)), mezcla: BlendMode.srcOver);
      }
    }
  }

  /// La acera de este lado del fondo, el bordillo y la calle donde se juega.
  void _aceraYCalle(Mundo m) {
    final cx = _centroSF, a = cx - 1000, b = cx + 1000;
    final tierra = cx > 22300;
    _piso('calle', a, min(b, 23150), -352, _bordillo);
    if (tierra) _piso('tierra', 23150, b, -352, _bordillo);
    // Bordillo: se corta en las bocacalles.
    final calles = [for (final p in _pisosSF) if (p.$1 == 'calle') (p.$2, p.$3)];
    var x = a;
    for (final (ca, cb) in [...calles, (23150.0, 99999.0)]) {
      if (cb < a) continue;
      if (x < ca && ca > a) {
        final p1 = _pt(x, 0, _bordillo), p2 = _pt(min(ca, b), 0, _bordillo);
        _c.drawRect(Rect.fromLTRB(p1.dx, p1.dy - 9, p2.dx, p1.dy + 1), Paint()..color = const Color(0xffe6dccb));
        _c.drawRect(Rect.fromLTRB(p1.dx, p1.dy - 2, p2.dx, p1.dy + 4), Paint()..color = const Color(0x77503c28));
        // Tramos amarillos: no estacionarse.
        for (var q = (x / 640).ceil() * 640.0; q < min(ca, b); q += 640) {
          final r1 = _pt(q, 0, _bordillo), r2 = _pt(min(q + 220, ca), 0, _bordillo);
          _c.drawRect(Rect.fromLTRB(r1.dx, p1.dy - 9, r2.dx, p1.dy - 1), Paint()..color = const Color(0xfff2c02c));
        }
      }
      x = cb;
      if (x > b) break;
    }
    if (cx < 24000) {
      for (var q = (a / 340).floor() * 340.0; q < min(b, 23000); q += 340) {
        _c.drawPath(_sueloPath(q, q + 170, -118, -96), Paint()..color = const Color(0xccf4ecd0));
      }
    }
    // Basura regada por las aceras, con sus zamuros comiendo.
    for (var k = ((cx - 1300) / 290).floor(); k < (cx + 1300) / 290; k++) {
      if (k < 1) continue;
      final r = Random(k * 7 + 1), px = k * 290 + r.nextDouble() * 160, z = 150 + r.nextDouble() * 70, o = _pt(px, 0, z), s = _ojo / (_ojo + z);
      final v = r.nextInt(3), bp = Rect.fromLTWH(-6, -100, 232, 112);
      if (k % 5 != 4) {
        final im = _sprite('pilaSF$v', bp, 1, (c) => dibujarMonton(Pincel(c, 1), 150.0 + v * 35, 50.0 + v * 16, v + 11));
        _pegar(im, Rect.fromLTWH(o.dx + bp.left * s, o.dy + bp.top * s, bp.width * s, bp.height * s));
      }
      if (k % 3 == 0) {
        const bz = Rect.fromLTRB(-105, -155, 105, 10);
        final pose = (_t * .7 + k).floor() % 3;
        _c.save();
        _c.translate(o.dx + (k % 2 == 0 ? 70 : -20), o.dy - (k % 2 == 0 && k % 5 != 4 ? 42 : 0));
        _c.scale(k % 4 < 2 ? .66 : -.66, .66);
        _pegar(_sprite('posado$pose', bz, 1.2, (c) => dibujarZamuroPosado(Pincel(c, 1), pose)), bz);
        _c.restore();
      }
    }
  }

  // ------------------------------------------------------------ El juego

  void _capaBasurero(Mundo m) {
    final x0 = camX - 60, x1 = camX + _w + 60;
    bool ve(double x, double w) => x + w > x0 && x < x1;
    _guayasSF(m, x0, x1);
    for (final h in m.huecos) {
      if (ve(h.a - 40, h.b - h.a + 80)) _hoyoSF(h);
    }
    // El camión va por el canal de atrás: las cajas y la basura quedan delante.
    if (ve(m.camion.x - 260, 520)) _camionSF(m.camion);
    for (final p in m.plataformas) {
      if (ve(p.x - 30, p.w + 60)) _cosaSF(m, p);
    }
    for (final (k, p) in m.postes.indexed) {
      if (ve(p.x - 200, 400)) _puntoSF(m, k, p);
    }
    for (final b in m.bolsas) {
      if (b.donde == DondeBolsa.piso && ve(b.x - 40, 80)) _bolsaSF(b.x, b.y + 3, b.forma, 0);
    }
    for (final g in m.mangos) {
      if (!g.tomado && ve(g.x, 10)) _mango(g.x, g.y + sin(_t * 3 + g.x) * 4, g.dorado);
    }
    for (final i in m.iguanas) {
      if (ve(i.x - 400, 800)) _iguana(m, i);
    }
    _fantasma(m);
    _rival(m);
    _mascota(m);
    final mano = m.bolsaEnMano;
    if (mano != null && m.muerto < 0) {
      _tiroSF(m);
      _bolsaSF(m.x - m.dir * 4, m.y - 136 + 40 * m.agache + sin(m.fase * 2) * 2, mano.forma, -m.dir * .12);
    }
    if (!(m.invul > 0 && m.muerto < 0 && (_t * 12).floor().isEven)) _conSuper(m, () => _heroe(m));
    for (final b in m.bolsas) {
      if (b.donde == DondeBolsa.aire) _bolsaSF(b.x, b.y + 20, b.forma, b.giro);
    }
    for (final p in m.proyectiles) {
      _proyectil(m, p);
    }
    for (final p in m.particulas) {
      final a = (p.vida / p.total).clamp(0.0, 1.0), k = Color(p.color);
      _c.drawCircle(Offset(p.x, p.y), p.r * (.4 + a * .6), Paint()..color = k.withValues(alpha: k.a * a));
    }
  }

  void _bolsaSF(double x, double y, int forma, double giro) {
    const b = Rect.fromLTRB(-36, -62, 36, 6);
    _c.save();
    _c.translate(x, y - 22);
    _c.rotate(giro);
    _pegar(_sprite('bolsa$forma', b, 1.5, (c) => dibujarBolsa(Pincel(c, 1), forma)), b.shift(const Offset(0, 22)));
    _c.restore();
  }

  /// Los postes de la calle y sus guayas, por donde caminan las iguanas.
  void _guayasSF(Mundo m, double x0, double x1) {
    const b = Rect.fromLTRB(-70, -380, 70, 12);
    final im = _sprite('posteSF', b, 1.2, (c) {
      final p = Pincel(c, 1);
      p.rama(const Offset(0, 4), const Offset(0, -366), 8, 6, 0x9a968e);
      p.caja(-46, -340, 92, 8, 0x6a5038, vert: true);
      p.caja(-34, -318, 68, 7, 0x6a5038, vert: true);
      for (final x in [-40.0, 0.0, 40.0]) {
        p.caja(x - 3, -350, 6, 11, 0x5a9a8c, rad: 2);
      }
      p.caja(12, -306, 24, 38, 0x8a9098, rad: 5);
      p.linea(const Offset(0, -280), const Offset(-46, -292), 4, p.tono(0x7a7a78));
      p.caja(-64, -296, 24, 8, 0xd8d8c8, rad: 3);
    });
    for (var x = (x0 / cadaPosteAseo).floor() * cadaPosteAseo; x < x1 + cadaPosteAseo; x += cadaPosteAseo) {
      if (x < m.inicioJefe) _pegar(im, b.shift(Offset(x, -20)));
    }
    final fin = min(x1, (m.inicioJefe / cadaPosteAseo).floor() * cadaPosteAseo);
    for (final (d, g) in const [(0.0, 3.6), (-16.0, 2.0), (14.0, 2.0)]) {
      final c = Path()..moveTo(x0, m.alturaGuaya(x0) + d);
      for (var x = x0; x < fin; x += 26) {
        c.lineTo(x, m.alturaGuaya(x) + d);
      }
      if (fin > x0) {
        _c.drawPath(c, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = g
          ..color = const Color(0xff24242a));
      }
    }
  }

  /// Un hueco en la calle: el asfalto partido y la tierra abajo.
  void _hoyoSF(Hueco h) {
    final r = Random(h.a.round());
    List<Offset> borde(double x, double s) => [for (var k = 0; k <= 8; k++) Offset(x + s * (k.isEven ? 0 : 7 + r.nextDouble() * 9) - s * k * 2.4, -16 + k * 19.0)];
    final izq = borde(h.a, 1), der = borde(h.b, -1);
    _c.drawPath(Path()..addPolygon([...izq.map((o) => o.translate(-8, -3)), ...der.reversed.map((o) => o.translate(8, -3))], true), Paint()..color = const Color(0xffb8aa94));
    final hoyo = Path()..addPolygon([...izq, ...der.reversed], true);
    _c.drawPath(hoyo, Paint()..shader = Gradient.linear(const Offset(0, -16), const Offset(0, 110), const [Color(0xff6a4a30), Color(0xff2c1c12), Color(0xff080504)], const [0, .35, 1]));
    for (var k = 0; k < 5; k++) {
      final o = Offset(h.a + 22 + r.nextDouble() * (h.b - h.a - 50), -14 + r.nextDouble() * 20);
      _c.drawCircle(o, 3 + r.nextDouble() * 4, Paint()..color = const Color(0xff84664a));
    }
  }

  void _cosaSF(Mundo m, Plataforma p) {
    final w = p.w;
    if (p.y > -100) _c.drawOval(Rect.fromLTRB(p.x - 8, -4, p.x + w + 14, 11), Paint()..color = const Color(0x55000000));
    switch (p.tipo) {
      case 'cajab':
        const b = Rect.fromLTRB(-10, -72, 74, 2);
        _pegar(_sprite('cajaSF', b, 1.5, (c) => dibujarCajaBasura(Pincel(c, 1))), b.shift(Offset(p.x, p.y + 62)));
      case 'basurero':
        const b = Rect.fromLTRB(-10, -142, 202, 8);
        _pegar(_sprite('contSF', b, 1.5, (c) => dibujarContenedor(Pincel(c, 1))), b.shift(Offset(p.x, 4)));
      case 'pila':
        const b = Rect.fromLTRB(-22, -96, 172, 8);
        _pegar(_sprite('pilaJuego', b, 1.5, (c) => dibujarMonton(Pincel(c, 1), 146, 66, 21)), b.shift(Offset(p.x - 8, 4)));
      case 'banca':
        const b = Rect.fromLTRB(-8, -94, 138, 6);
        _pegar(
          _sprite('bancaSF', b, 1.5, (c) {
            final q = Pincel(c, 1);
            for (final x in [10.0, 108.0]) {
              q.caja(x, -88, 8, 46, 0x1c4a9a);
              q.caja(x, -44, 9, 46, 0x1c4a9a);
            }
            for (final y in [-90.0, -74.0]) {
              q.caja(0, y, 130, 12, 0x2c78e0, vert: true, a: 1.3, rad: 4);
            }
            q.caja(-4, -52, 138, 12, 0x3a88f0, vert: true, a: 1.3, rad: 4);
          }),
          b.shift(Offset(p.x, 3)),
        );
      default:
        final q = piezas[p.tipo]!;
        _pieza(p.tipo, p.x - (q.ancho - w) / 2, p.y + q.alto - 10, 1);
    }
  }

  /// El punto de las bolsas: un cartel en la acera y, si falta, una flecha que lo señala.
  void _puntoSF(Mundo m, int k, Poste p) {
    final total = m.nivel.bolsas[k], van = m.bolsasDentro(k);
    const b = Rect.fromLTRB(-64, -170, 64, 6);
    final im = _sprite('puntoSF${p.listo}', b, 1.3, (c) {
      final q = Pincel(c, 1);
      q.rama(const Offset(0, 2), const Offset(0, -100), 5, 5, 0x8a9098);
      q.caja(-58, -164, 116, 66, p.listo ? 0x38a850 : 0xe8a020, vert: true, rad: 9);
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-53, -159, 106, 56), const Radius.circular(6)), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = const Color(0xffffffff));
      rotulo(c, p.listo ? '¡LIMPIO!' : 'PUNTO DE', 0, p.listo ? -131 : -143, p.listo ? 21 : 17, const Color(0xffffffff), espacio: 0);
      if (!p.listo) rotulo(c, 'BASURA', 0, -121, 21, const Color(0xffffffff), espacio: 0);
    });
    _pegar(im, b.shift(Offset(p.x + total * 27 + 66, -18)));
    if (p.listo) return;
    texto(_c, '$van/$total', Offset(p.x + total * 27 + 66, -200), 22, al: TextAlign.center, ancho: 100, color: const Color(0xffffe070));
    for (final s in m.bolsas) {
      if (s.punto != k || s.donde != DondeBolsa.piso) continue;
      final y = s.y - 78 + sin(_t * 5) * 6, cerca = m.bolsaCerca == s;
      _brillo(s.x, s.y - 24, 52, Color(cerca ? 0xaaffe060 : 0x66ffe060));
      _c.drawPath(
        Path()..addPolygon([Offset(s.x - 13, y - 12), Offset(s.x + 13, y - 12), Offset(s.x, y + 6)], true),
        Paint()..color = cerca ? const Color(0xff7aff5a) : const Color(0xffffd030),
      );
    }
  }

  /// Los puntos por donde iría la bolsa: verdes si cae en la tolva.
  void _tiroSF(Mundo m) {
    final t = m.trayectoria();
    for (final (k, (x, y)) in t.puntos.indexed) {
      final r = max(4.0, 8 - k * .25);
      _c.drawCircle(Offset(x, y), r + 1.6, Paint()..color = const Color(0x88000000));
      _c.drawCircle(Offset(x, y), r, Paint()..color = t.cae ? const Color(0xff6cff4c) : const Color(0xffffffff));
    }
    final c = m.camion.x;
    if (t.cae) _brillo(c - 170, -112, 90, const Color(0xaa60ff50));
  }

  /// Duelo: las bolsas que lanzó el rival y, si su camión va por otro lado, su camión (se ve
  /// transparente: el que sirve aquí es el propio).
  void _basuraRival(Mundo m, Duelo d) {
    final cx = m.camionRival;
    if (cx != null && (cx - m.camion.x).abs() > separaCamiones && cx + 260 > camX && cx - 260 < camX + _w) {
      _c.saveLayer(Rect.fromLTRB(cx - 320, -340, cx + 320, 40), Paint()..color = const Color(0x80ffffff));
      _camionSF(CamionAseo(cx));
      _c.restore();
      texto(_c, 'Camión de ${d.rival.nombre}', Offset(cx, -212), 16, al: TextAlign.center, ancho: 300, color: const Color(0xffffb347));
    }
    for (final b in m.bolsasRival) {
      _bolsaSF(b.x, b.y + 20, b.forma, b.giro);
    }
  }

  void _camionSF(CamionAseo k) {
    final anda = k.v > 0;
    _c.save();
    _c.translate(k.x, -12);
    _c.drawOval(const Rect.fromLTRB(-236, -8, 240, 12), Paint()..color = const Color(0x66000000));
    final tiembla = anda ? sin(_t * 31) * .9 : sin(_t * 22) * .4;
    _c.save();
    _c.translate(0, tiembla);
    const b = Rect.fromLTRB(-242, -186, 242, 10);
    _pegar(_sprite('aseoFondo', b, 1, (c) => dibujarTolvaFondo(Pincel(c, 1))), b);
    // Lo que lleva adentro, y la placa que lo va tragando.
    final u = k.traga > 0 ? sin(pi * (1 - k.traga)) : 0.0;
    for (final (q, (x, y)) in const [(-196.0, -42.0), (-146.0, -40.0), (-172.0, -56.0)].indexed) {
      _bolsaSF(x + u * 26, y + 4 - u * 4, q, q * .5);
    }
    dibujarPlacaTolva(Pincel(_c, 1), u);
    _pegar(_sprite('aseoCuerpo', b, 1.5, (c) => dibujarCamionAseo(Pincel(c, 1))), b);
    _c.restore();
    for (final x in ejesAseo) {
      const r = Rect.fromLTRB(-29, -29, 29, 29);
      _c.save();
      _c.translate(x, -25);
      _c.rotate(k.x / 27);
      _pegar(_sprite('aseoRueda', r, 1.5, (c) => dibujarRuedaAseo(Pincel(c, 1))), r);
      _c.restore();
    }
    // Cocuyeras y humo del escape.
    final giro = (_t * 2.4) % 1;
    _brillo(148, -176, 40 + 26 * (giro < .5 ? 1 : 0), Color(giro < .5 ? 0xccffb030 : 0x44ffb030));
    _brillo(174, -176, 40 + 26 * (giro >= .5 ? 1 : 0), Color(giro >= .5 ? 0xccffb030 : 0x44ffb030));
    for (var q = 0; q < 4; q++) {
      final v = (q / 4 + _t * .8) % 1;
      _mancha(Rect.fromCenter(center: Offset(112 - v * 46, -186 - v * 60), width: 20 + v * 44, height: 18 + v * 36), Color.fromRGBO(90, 90, 96, .36 * (1 - v)), mezcla: BlendMode.srcOver);
    }
    _c.restore();
  }

  // ------------------------------------------------------------ El Zamurote

  void _zamurote(Mundo m, Iguana i) {
    final furia = i.vida < m.vidaFuriaJefe, e = i.estado;
    if (i.viva) {
      _sombra(i.x, 300 - min(150, -i.y * .3));
      // Dónde va a caer.
      if (e == 'picada' || e == 'cae') {
        final f = .5 + .5 * sin(_t * 18);
        _c.drawOval(Rect.fromCenter(center: Offset(i.x, 4), width: 270, height: 34), Paint()..color = const Color(0xffe02010).withValues(alpha: .35 + .35 * f));
      }
      if (e == 'embiste' && i.reloj > 0) _alerta(i.x + i.dir * 190, -150, 56);
    }
    final mareado = !i.viva || e == 'mareada';
    final ala = switch (e) {
      'picada' => .9 + sin(_t * 16) * .1,
      'cae' => 1.0,
      'embiste' when i.reloj <= 0 => .1 + sin(_t * 9) * .12,
      'aletea' => sin(_t * 17),
      _ => sin(i.t * 5.4),
    };
    _c.save();
    _c.translate(i.x, i.y + 4);
    if (!i.viva) {
      _c.translate(0, -70);
      _c.rotate(i.dir * min(1.6, i.caida * 2));
      _c.translate(0, 70);
    }
    final t = 1.22 * (i.golpe > 0 ? 1.03 : 1);
    _c.scale(i.dir * t, t);
    if (e == 'cae') _c.rotate(.2);
    dibujarZamurote(Pincel(_c, 1), ala: ala, boca: i.boca, plano: e == 'embiste' && i.reloj <= 0, mareado: mareado, furia: furia);
    _c.restore();
    if (i.golpe > 0) _brillo(i.x, i.y - 110, 190, const Color(0x99fff6d0));
    if (i.viva && e == 'mareada') {
      for (var k = 0; k < 4; k++) {
        final a = _t * 5 + k * pi / 2;
        final o = Offset(i.x + i.dir * 100 + cos(a) * 46, -226 + sin(a) * 12);
        _c.drawPath(
          Path()..addPolygon([for (var q = 0; q < 10; q++) o + Offset(sin(q * pi / 5), -cos(q * pi / 5)) * (q.isEven ? 13 : 5.5)], true),
          Paint()..color = const Color(0xffffe040),
        );
      }
    }
  }

  /// Los proyectiles del mundo 13: bolsas que caen y bolas de basura que ruedan.
  bool _proyectilSF(Proyectil p) {
    switch (p.tipo) {
      case TipoProy.ladrillo:
        if (!p.mia) _c.drawOval(Rect.fromCenter(center: Offset(p.x, 4), width: 70 - ((-p.y) / 700).clamp(0.0, 1.0) * 30, height: 13), Paint()..color = const Color(0x99d02010));
        if (p.espera <= 0) _bolsaSF(p.x, p.y + 22, p.x.round().abs() % 4, p.t * 5);
        return true;
      case TipoProy.rodante || TipoProy.piedra:
        final r = p.tipo == TipoProy.piedra ? .42 : 1.0;
        if (p.mia) _brillo(p.x, p.y, 70, const Color(0xaa70d0ff));
        const b = Rect.fromLTRB(-44, -44, 44, 44);
        _c.save();
        _c.translate(p.x, p.y);
        _c.rotate(p.t * p.vx.sign * 8);
        _c.scale(r);
        _pegar(
          _sprite('bolaBasura', b, 1.3, (c) {
            final q = Pincel(c, 1);
            q.bola(0, 0, 35, 35, 0x6a5a40);
            for (var k = 0; k < 9; k++) {
              c
                ..save()
                ..rotate(k * .7)
                ..translate(0, -8)
                ..scale(.52);
              if (k % 3 == 1) {
                q.caja(-20, -44, 38, 30, 0xc89860, vert: true);
              } else {
                dibujarBolsa(q, k % 4);
              }
              c.restore();
            }
          }),
          b,
        );
        _c.restore();
        return true;
      default:
        return false;
    }
  }

  // ------------------------------------------------------------ Delante de todo, y el tablero

  void _frenteBasurero(Mundo m) {
    _c.save();
    _c.translate(-camX, ySuelo);
    // Matas y bolsas en la acera de este lado: pasan más rápido que la calle.
    const z = -300.0, s = _ojo / (_ojo + z);
    final cx = _centroSF, medio = _w / 2 / s + 200;
    for (var k = ((cx - medio) / 410).floor(); k < (cx + medio) / 410; k++) {
      final o = _pt(k * 410 + k * 137 % 190, 0, z);
      if (k % 3 == 0 && k * 410 < 23000) {
        const b = Rect.fromLTRB(-80, -110, 80, 14);
        _pegar(_sprite('mataSF', b, 1, (c) => Pincel(c, 1).arbusto(0, 4, 50, flores: true)), Rect.fromLTRB(o.dx - 96, o.dy - 92, o.dx + 96, o.dy + 57));
      } else {
        _c.save();
        _c.translate(o.dx, o.dy + 26);
        _c.scale(s * 1.15);
        _bolsaSF(0, 0, k % 4, 0);
        if (k.isEven) _bolsaSF(46, 6, (k + 1) % 4, .2);
        _c.restore();
      }
    }
    _c.restore();
  }

  void _iconoBolsa(double x, bool on) {
    if (on) _brillo(x, 34, 24, const Color(0x9970ff80));
    final k = on ? const Color(0xff50d060) : const Color(0x99404a68);
    _c.drawOval(Rect.fromCenter(center: Offset(x, 39), width: 25, height: 23), Paint()..color = k);
    _c.drawPath(Path()..addPolygon([Offset(x - 8, 21), Offset(x, 29), Offset(x + 8, 21), Offset(x + 4, 33), Offset(x - 4, 33)], true), Paint()..color = k);
    if (on) {
      _c.drawPath(
        Path()
          ..moveTo(x - 5, 39)
          ..lineTo(x - 1, 43)
          ..lineTo(x + 6, 34),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xffffffff),
      );
    }
  }

  /// Dónde va el camión cuando no se ve: una flecha en el borde, con la distancia.
  void _hudCamion(Mundo m) {
    if (m.enJefe || m.gano) return;
    final d = m.camion.x - camX;
    if (d > -200 && d < _w + 200) return;
    final der = d > 0, x = der ? _w - 92 : 92.0;
    const y = 190.0;
    _c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y), width: 148, height: 74), const Radius.circular(16)), Paint()..color = const Color(0xaa101828));
    const b = Rect.fromLTRB(-242, -186, 242, 10);
    _c.save();
    _c.translate(x + (der ? -14 : 14), y + 14);
    _c.scale(.2);
    _pegar(_sprite('aseoCuerpo', b, 1.5, (c) => dibujarCamionAseo(Pincel(c, 1))), b);
    _c.restore();
    final f = sin(_t * 6) * 4, q = der ? 1.0 : -1.0;
    _c.drawPath(Path()..addPolygon([Offset(x + q * (44 + f), y - 18), Offset(x + q * (64 + f), y - 4), Offset(x + q * (44 + f), y + 10)], true), Paint()..color = const Color(0xffffd030));
    texto(_c, '${((m.camion.x - m.x).abs() / 50).round()} m', Offset(x, y + 25), 16, al: TextAlign.center, ancho: 140);
  }
}

abstract final class Matrix4SF {
  static Float64List escala(double e) => Float64List.fromList([e, 0, 0, 0, 0, e, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);
}
