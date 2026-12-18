import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'fantasma.dart';
import 'main.dart' show JuegoIguanas;
import 'mapa_datos.dart';
import 'mundo.dart';
import 'paisaje.dart';
import 'pantalla_menu.dart';
import 'pintor.dart' show reloj;

/// De qué lado de la ficha se escribe el nombre del lugar.
enum Rotulo { arriba, abajo, izquierda, ninguno }

/// Dónde ocurre cada misión: longitud y latitud del lugar, y dónde va su ficha en el mapa
/// (apartada del punto y unida con una línea: alrededor de Maturín hay cinco y no caben encima).
class Lugar {
  const Lugar(this.nombre, this.lon, this.lat, this.fichaLon, this.fichaLat, [this.rotulo = Rotulo.abajo]);
  final String nombre;
  final double lon, lat, fichaLon, fichaLat;
  final Rotulo rotulo;
}

const lugares = <int, Lugar>{
  1: Lugar('Cueva del Guácharo', -63.55, 10.17, -57.5, 12.1, Rotulo.arriba),
  // Las tres de Maturín llevan un solo nombre, debajo de la del medio.
  2: Lugar('Maturín', -63.18, 9.75, -59.3, 9.9, Rotulo.ninguno),
  3: Lugar('Maturín', -63.18, 9.75, -57.3, 9.9),
  4: Lugar('La Guaira', -66.93, 10.6, -68.4, 12.6, Rotulo.arriba),
  5: Lugar('Gran Sabana', -61.2, 5.3, -63.3, 4.3),
  6: Lugar('Margarita', -63.95, 10.98, -65.3, 12.6, Rotulo.arriba),
  7: Lugar('Lago de Maracaibo', -71.55, 9.8, -73.9, 10.4),
  8: Lugar('Maturín', -63.18, 9.75, -55.3, 9.9, Rotulo.ninguno),
  9: Lugar('Carúpano', -63.25, 10.67, -62.1, 12.6, Rotulo.arriba),
  10: Lugar('Pico Bolívar', -71.05, 8.54, -73.9, 7.3),
  11: Lugar('Médanos de Coro', -69.68, 11.43, -71.2, 12.6, Rotulo.izquierda),
  12: Lugar('Minas de Bolívar', -61.83, 7.35, -64.6, 7.4),
  13: Lugar('San Fernando de Apure', -67.47, 7.89, -69.2, 6.2),
  14: Lugar('Barquisimeto', -69.32, 10.07, -69.6, 9.2),
};

const _rojo = Color(0xffff3b30), _verde = Color(0xff58d06a), _ambar = Color(0xffffc030), _gris = Color(0xff7c8894);

typedef _Record = ({Fantasma? record, bool mio, bool fallo});

/// Escoger la misión, como un mapa de operaciones: a la izquierda Venezuela con el punto de cada
/// misión y, debajo, el récord mundial de la escogida; a la derecha (o abajo, con el teléfono
/// parado) sus fichas en carrusel. Tocar un punto mueve el carrusel, y pasar la ficha mueve el punto.
class PantallaMundos extends StatefulWidget {
  const PantallaMundos(this.j, {super.key});
  final JuegoIguanas j;
  @override
  State<PantallaMundos> createState() => _PantallaMundosState();
}

class _PantallaMundosState extends State<PantallaMundos> {
  JuegoIguanas get j => widget.j;

  /// El carrusel da la vuelta: la página es el índice de la misión más muchas vueltas.
  static final _vuelta = niveles.length * 500;

  /// Empieza en la próxima misión por cumplir.
  late int _i = max(0, niveles.indexWhere((n) => j.progreso.abierto(n.numero) && !j.progreso.superados.contains(n.numero)));
  late final _paginas = PageController(initialPage: _vuelta + _i);

  /// Al girar la pantalla el carrusel cambia de sitio sin perder la página.
  final _llave = GlobalKey();

  /// Va en camino a la misión tocada: las fichas por las que pasa no cuentan.
  int _viajes = 0;

  /// Los récords ya leídos (no se vuelven a pedir mientras la pantalla está abierta).
  final _records = <int, _Record>{};
  Timer? _pedir;

  Nivel get _sel => niveles[_i];

  @override
  void initState() {
    super.initState();
    _buscarRecord();
  }

  @override
  void dispose() {
    _pedir?.cancel();
    _paginas.dispose();
    super.dispose();
  }

  /// Espera un momento antes de pedirlo: pasando fichas rápido no se pide el de cada una.
  void _buscarRecord() {
    _pedir?.cancel();
    final n = _sel.numero, antes = _records[n];
    if (antes != null && !antes.fallo) return;
    _pedir = Timer(const Duration(milliseconds: 250), () async {
      final r = await j.nube.consultarRecord(n);
      if (mounted) setState(() => _records[n] = r);
    });
  }

  void _escoger(int i) {
    if (i == _i) return;
    setState(() => _i = i);
    _buscarRecord();
  }

  /// Lleva el carrusel a la misión que está [pasos] más adelante, por el lado más corto.
  Future<void> _mover(int pasos) async {
    final i = (_i + pasos) % niveles.length;
    final pagina = (_paginas.page ?? _vuelta.toDouble()).round();
    var d = (i - pagina) % niveles.length;
    if (d > niveles.length / 2) d -= niveles.length;
    _escoger(i);
    _viajes++;
    await _paginas.animateToPage(pagina + d, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    _viajes--;
  }

  // --- El mapa ----------------------------------------------------------------------------------

  Widget _mapa() => Container(
    key: const Key('mapa'),
    clipBehavior: Clip.antiAlias,
    foregroundDecoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xffa8b878), width: 2),
    ),
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), color: const Color(0xff0c2430)),
    child: LayoutBuilder(
      builder: (_, c) {
        final v = _Vista(c.biggest);
        final lado = (v.escala * 1.7).clamp(22.0, 46.0);
        return Stack(
          children: [
            Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _PintaMapa(v)))),
            Positioned.fill(child: CustomPaint(painter: _PintaLineas(v, _sel.numero))),
            Positioned(
              left: 12,
              bottom: 8,
              child: Text(
                'OPERACIONES\n${j.progreso.superados.length} de ${niveles.length} cumplidas',
                style: const TextStyle(fontSize: 11, height: 1.3, letterSpacing: 1.1, fontWeight: FontWeight.w900, color: Color(0xffc8d89a)),
              ),
            ),
            for (final n in niveles) _rotulo(v, lugares[n.numero]!, lado),
            // La escogida, de última: queda encima.
            for (var k = 0; k < niveles.length; k++)
              if (k != _i) _punto(v, k, lado),
            _punto(v, _i, lado),
          ],
        );
      },
    ),
  );

  Widget _rotulo(_Vista v, Lugar l, double lado) {
    if (l.rotulo == Rotulo.ninguno) return const SizedBox();
    const ancho = 130.0;
    final letra = (v.escala * .62).clamp(8.5, 15.0), alto = letra * 1.45;
    final o = v.en(l.fichaLon, l.fichaLat) +
        switch (l.rotulo) {
          Rotulo.arriba => Offset(-ancho / 2, -lado / 2 - alto - 2),
          Rotulo.izquierda => Offset(-lado / 2 - 5 - ancho, -alto / 2),
          _ => Offset(-ancho / 2, lado / 2 + 2),
        };
    return Positioned(
      left: o.dx,
      top: o.dy,
      width: ancho,
      height: alto,
      child: IgnorePointer(
        child: Text(
          l.nombre,
          textAlign: l.rotulo == Rotulo.izquierda ? TextAlign.right : TextAlign.center,
          maxLines: 1,
          style: TextStyle(
            fontSize: letra,
            height: 1.3,
            fontWeight: FontWeight.w900,
            color: l.nombre == lugares[_sel.numero]!.nombre ? const Color(0xffffb0a8) : Colors.white,
            shadows: const [Shadow(blurRadius: 3), Shadow(blurRadius: 3)],
          ),
        ),
      ),
    );
  }

  Widget _punto(_Vista v, int k, double lado) {
    final n = niveles[k], l = lugares[n.numero]!, sel = k == _i, p = j.progreso, abierto = p.abierto(n.numero);
    final color = sel
        ? _rojo
        : p.superados.contains(n.numero)
        ? _verde
        : abierto
        ? _ambar
        : _gris;
    final o = v.en(l.fichaLon, l.fichaLat), toque = max(lado, 32.0), d = sel ? lado + 4 : lado;
    return Positioned(
      left: o.dx - toque / 2,
      top: o.dy - toque / 2,
      width: toque,
      height: toque,
      child: Semantics(
        button: true,
        selected: sel,
        label: 'Misión ${n.numero}, ${l.nombre}',
        child: GestureDetector(
          key: Key('punto_${n.numero}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => unawaited(_mover(k - _i)),
          child: Center(
            child: Container(
              width: d,
              height: d,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: sel ? 3 : 1.5),
                boxShadow: [BoxShadow(color: sel ? const Color(0xccff3b30) : const Color(0x88000000), blurRadius: sel ? 14 : 5, spreadRadius: sel ? 2 : 0)],
              ),
              child: abierto
                  ? Text(
                      '${n.numero}',
                      style: TextStyle(fontSize: lado * .5, height: 1, fontWeight: FontWeight.w900, color: sel ? Colors.white : const Color(0xff18240c)),
                    )
                  : Icon(Icons.lock, size: lado * .5, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }

  // --- El récord mundial ------------------------------------------------------------------------

  Widget _recordMundial() {
    final r = _records[_sel.numero], f = r?.record;
    const estilo = TextStyle(fontSize: 14, fontWeight: FontWeight.w700);
    const fuerte = TextStyle(fontSize: 16, fontWeight: FontWeight.w900);
    return Container(
      key: const Key('record_mundial'),
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xe0463408), Color(0xe0201a10)]),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: dorado, width: 1.5),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events, color: dorado, size: 26),
            const SizedBox(width: 8),
            Text('World Record', style: fuerte.copyWith(fontSize: 14, color: crema)),
            const SizedBox(width: 12),
            if (f != null) ...[
              Estrellas(f.estrellas, tam: 20),
              const SizedBox(width: 8),
              Text(reloj(f.tiempo), style: fuerte),
              const SizedBox(width: 12),
              Icon(Icons.person, size: 18, color: r!.mio ? _verde : Colors.white70),
              const SizedBox(width: 3),
              Text(r.mio ? '${f.nombre} (¡eres tú!)' : f.nombre, style: fuerte.copyWith(color: r.mio ? const Color(0xff9cff9c) : Colors.white)),
            ] else
              Text(
                r == null
                    ? 'Buscando…'
                    : r.fallo
                    ? 'Sin conexión: no se pudo consultar'
                    : 'Nadie lo tiene todavía. ¡Sé el primero!',
                style: estilo.copyWith(color: Colors.white70),
              ),
          ],
        ),
      ),
    );
  }

  /// Empieza la misión escogida (con candado, si todavía no se ha abierto).
  Widget _comenzar() {
    final n = _sel, abierto = j.progreso.abierto(n.numero);
    return Boton3D(
      icono: abierto ? Icons.play_arrow : Icons.lock,
      texto: abierto ? 'Comenzar' : 'Bloqueada',
      ancho: 160,
      alto: 44,
      tamTexto: 18,
      tinta: tintaVerde,
      alPulsar: abierto ? () => j.empezar(n) : null,
    );
  }

  // --- Las fichas -------------------------------------------------------------------------------

  /// El alto de la imagen de la ficha: deja sitio para el texto.
  static double _altoImagen(BoxConstraints c) => min(c.maxWidth / 1.6, c.maxHeight * .34);

  Widget _ficha(Nivel n) {
    final p = j.progreso, abierto = p.abierto(n.numero), record = p.records[n.numero];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Container(
        clipBehavior: Clip.antiAlias,
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white70, width: 2),
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xf0123a78), Color(0xf00a1c40)]),
          borderRadius: BorderRadius.circular(16),
        ),
        child: LayoutBuilder(
          builder: (_, c) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: _altoImagen(c),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset('assets/menu/mundo${n.numero}.webp', fit: BoxFit.cover),
                    if (!abierto)
                      const ColoredBox(
                        color: Color(0x99081018),
                        child: Icon(Icons.lock, color: Colors.white, size: 40),
                      ),
                    if (p.superados.contains(n.numero)) const Positioned(top: 6, right: 6, child: Icon(Icons.check_circle, color: Color(0xff7ad860), size: 24)),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 5, 12, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Misión ${n.numero} · ${n.nombre}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 17, height: 1.2, fontWeight: FontWeight.w900, color: crema),
                      ),
                      Row(
                        children: [
                          Estrellas(record?.estrellas ?? 0, tam: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                record != null
                                    ? 'Mi récord: ${reloj(record.tiempo)}'
                                    : abierto
                                    ? 'Aún sin récord'
                                    : 'Completa la Misión ${n.numero - 1}',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: record != null ? Colors.white : Colors.white60),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Expanded(child: _Texto(n.mision)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _flecha(IconData i, String nombre, int paso) => IconButton(
    tooltip: nombre,
    onPressed: () => unawaited(_mover(paso)),
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 40, height: 40),
    style: IconButton.styleFrom(backgroundColor: const Color(0xb0000000), side: const BorderSide(color: dorado, width: 1.5)),
    icon: Icon(i, color: crema, size: 30),
  );

  Widget _carrusel() => Column(
    children: [
      Expanded(
        child: LayoutBuilder(
          builder: (_, c) {
            // Las flechas van sobre la imagen: no tapan el texto.
            final arriba = _altoImagen(c) / 2 - 20;
            return Stack(
              children: [
                PageView.builder(
                  key: _llave,
                  allowImplicitScrolling: true, // Las fichas de al lado ya listas, con su imagen.
                  controller: _paginas,
                  onPageChanged: (p) {
                    if (_viajes == 0) _escoger(p % niveles.length);
                  },
                  itemBuilder: (_, p) => _ficha(niveles[p % niveles.length]),
                ),
                Positioned(left: 9, top: arriba, child: _flecha(Icons.chevron_left, 'Misión anterior', -1)),
                Positioned(right: 9, top: arriba, child: _flecha(Icons.chevron_right, 'Misión siguiente', 1)),
              ],
            );
          },
        ),
      ),
      const SizedBox(height: 5),
      // En cuál va: un punto por misión.
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var k = 0; k < niveles.length; k++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              width: k == _i ? 18 : 7,
              height: 7,
              decoration: BoxDecoration(color: k == _i ? _rojo : const Color(0xb0ffffff), borderRadius: BorderRadius.circular(4)),
            ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Paisaje(animar: !pantallaTapada(j, 'mundos'), velo: .22),
        SafeArea(
          child: ListenableBuilder(
            listenable: j.progreso,
            builder: (_, _) => Column(
              children: [
                Encabezado(j, 'Misiones', 'mundos'),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 2, 9, 8),
                    child: LayoutBuilder(
                      builder: (_, c) {
                        final operaciones = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _mapa()),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(child: _recordMundial()),
                                const SizedBox(width: 8),
                                _comenzar(),
                              ],
                            ),
                          ],
                        );
                        if (c.maxWidth > c.maxHeight) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: operaciones),
                              const SizedBox(width: 7),
                              SizedBox(width: (c.maxWidth * .36).clamp(220.0, 440.0), child: _carrusel()),
                            ],
                          );
                        }
                        return Column(
                          children: [
                            Expanded(flex: 9, child: operaciones),
                            const SizedBox(height: 8),
                            Expanded(flex: 10, child: _carrusel()),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// La descripción, con su barra a la vista cuando no cabe entera.
class _Texto extends StatefulWidget {
  const _Texto(this.texto);
  final String texto;
  @override
  State<_Texto> createState() => _TextoState();
}

class _TextoState extends State<_Texto> {
  final _s = ScrollController();

  @override
  void dispose() {
    _s.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _s,
    thumbVisibility: true,
    thickness: 4,
    child: SingleChildScrollView(
      controller: _s,
      padding: const EdgeInsets.only(right: 9),
      child: Text(widget.texto, style: const TextStyle(fontSize: 13.5, height: 1.3)),
    ),
  );
}

/// Cómo se pasa de longitud y latitud a la pantalla: cabe todo el país, con las fichas alrededor.
class _Vista {
  _Vista(this.tam) : escala = min(tam.height / (_norte - _sur), tam.width / (_este - _oeste));
  static const _norte = 14.8, _sur = .2, _oeste = -76.6, _este = -54.2;
  final Size tam;

  /// Píxeles por grado.
  final double escala;

  Offset en(double lon, double lat) => Offset(tam.width / 2 + (lon - (_oeste + _este) / 2) * escala, tam.height / 2 - (lat - (_norte + _sur) / 2) * escala);

  Path camino(List<List<double>> poligonos) {
    final p = Path();
    for (final l in poligonos) {
      p.addPolygon([for (var k = 0; k < l.length; k += 2) en(l[k], l[k + 1])], true);
    }
    return p;
  }
}

/// El mapa: el mar con su cuadrícula, los vecinos en penumbra y Venezuela con sus estados.
class _PintaMapa extends CustomPainter {
  _PintaMapa(this.v);
  final _Vista v;

  @override
  void paint(Canvas c, Size s) {
    final todo = Offset.zero & s;
    c.drawRect(todo, Paint()..shader = const RadialGradient(radius: 1, colors: [Color(0xff1c5468), Color(0xff0c2430)]).createShader(todo));
    c.drawPath(v.camino(mapaVecinos), Paint()..color = const Color(0xff24382e));
    final pais = v.camino(mapaVenezuela);
    c.drawPath(
      pais.shift(const Offset(0, 4)),
      Paint()
        ..color = const Color(0x99000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    c.drawPath(
      pais,
      Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xff8f9a55), Color(0xff4f6b3a)]).createShader(todo),
    );
    c.drawPath(
      v.camino(mapaEstados),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0x55182408),
    );
    c.drawPath(
      pais,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xffe8f0b8),
    );
    final raya = Paint()..color = const Color(0x1effffff);
    for (var g = -100.0; g <= -30; g += 2) {
      final x = v.en(g, 0).dx;
      c.drawLine(Offset(x, 0), Offset(x, s.height), raya);
    }
    for (var g = -20.0; g <= 34; g += 2) {
      final y = v.en(0, g).dy;
      c.drawLine(Offset(0, y), Offset(s.width, y), raya);
    }
  }

  @override
  bool shouldRepaint(_PintaMapa o) => o.v.tam != v.tam;
}

/// El punto exacto de cada misión y la línea hasta su ficha.
class _PintaLineas extends CustomPainter {
  _PintaLineas(this.v, this.sel);
  final _Vista v;
  final int sel;

  @override
  void paint(Canvas c, Size s) {
    final orden = [...lugares.keys.where((n) => n != sel), sel];
    for (final n in orden) {
      final l = lugares[n]!, es = n == sel;
      c.drawLine(
        v.en(l.lon, l.lat),
        v.en(l.fichaLon, l.fichaLat),
        Paint()
          ..strokeWidth = es ? 2.5 : 1.2
          ..color = es ? _rojo : const Color(0xaaffffff),
      );
    }
    for (final n in orden) {
      final l = lugares[n]!, p = v.en(l.lon, l.lat), es = n == sel;
      c.drawCircle(p, es ? 5 : 3.2, Paint()..color = Colors.white);
      c.drawCircle(p, es ? 3.5 : 2, Paint()..color = es ? _rojo : const Color(0xff18240c));
      if (!es) continue;
      // La mira.
      final mira = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = _rojo;
      c.drawCircle(p, 10, mira);
      for (final d in const [Offset(1, 0), Offset(-1, 0), Offset(0, 1), Offset(0, -1)]) {
        c.drawLine(p + d * 7, p + d * 14, mira);
      }
    }
  }

  @override
  bool shouldRepaint(_PintaLineas o) => o.sel != sel || o.v.tam != v.tam;
}
