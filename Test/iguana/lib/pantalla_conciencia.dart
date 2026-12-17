import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'arte_base.dart';
import 'arte_vuelo.dart' show dibujarGuacamaya, nube;
import 'main.dart' hide Boton3D;
import 'pantalla_menu.dart'
    show Boton3D, crema, dorado, tintaNaranja, tintaVerde;

/// Música de esta pantalla (herramientas/musica.py, conciencia()).
const musicaConciencia = 'conciencia';

/// Un problema de Venezuela que el juego enfrenta: ícono, nombre y una línea.
typedef Problema = (IconData icono, String nombre, String linea, Color color);

const problemas = <Problema>[
  (
    Icons.hardware,
    'Minería ilegal',
    'Envenena los ríos con mercurio y arrasa la selva.',
    Color(0xffffc030),
  ),
  (
    Icons.oil_barrel,
    'Derrames petroleros',
    'Manchan costas, lagos y manglares.',
    Color(0xffcfd8dc),
  ),
  (
    Icons.waves,
    'Mares contaminados',
    'Plástico y aguas negras ahogan arrecifes y playas.',
    Color(0xff4fc3f7),
  ),
  (
    Icons.local_fire_department,
    'Tala y quema',
    'Cada incendio borra el hogar de miles de especies.',
    Color(0xffff7043),
  ),
  (
    Icons.pets,
    'Fauna en peligro',
    'La caza y el tráfico vacían nuestros bosques.',
    Color(0xff9ccc65),
  ),
  (
    Icons.factory,
    'Contaminación',
    'Humo, químicos y aguas sucias enferman a la gente.',
    Color(0xffe0e6ea),
  ),
  (
    Icons.flood,
    'Inundaciones',
    'Drenajes tapados y ríos sin cuidar se desbordan.',
    Color(0xff64b5f6),
  ),
  (
    Icons.delete_outline,
    'Basura en las calles',
    'Se acumula, contamina y trae enfermedades.',
    Color(0xffd7b49e),
  ),
  (
    Icons.power_off,
    'Apagones',
    'Ciudades a oscuras, sin agua ni comunicación.',
    Color(0xfffff176),
  ),
  (
    Icons.add_road,
    'Calles destruidas',
    'Huecos y vías sin asfaltar aíslan a los pueblos.',
    Color(0xffffb74d),
  ),
  (
    Icons.local_hospital,
    'Salud en crisis',
    'Hospitales sin insumos y familias sin atención.',
    Color(0xffef5350),
  ),
];

const tituloConciencia = 'Venezuela te necesita';
const introConciencia =
    'Tenemos selvas, tepuyes, ríos, mares y una fauna única en el mundo. Pero todo está en peligro:';

/// Lo que se hace en cada misión (la segunda página).
const accionesConciencia = <(IconData, String)>[
  (Icons.cleaning_services, 'Limpia'),
  (Icons.build, 'Repara'),
  (Icons.shield, 'Protege'),
  (Icons.volunteer_activism, 'Rescata'),
];

/// La introducción, al abrir el juego (antes del menú): de qué trata Venezuela Rescue, en dos
/// páginas que caben sin deslizar. 1: el llamado de atención (los problemas del país). 2: la
/// invitación a ser parte de la solución. Abajo: saltar la introducción, seguir, y "No volver a
/// mostrar". Sobre el Amazonas al amanecer, con su música.
class PantallaConciencia extends StatefulWidget {
  const PantallaConciencia(this.j, {super.key});
  final JuegoIguanas j;

  @override
  State<PantallaConciencia> createState() => _PantallaConcienciaState();
}

class _PantallaConcienciaState extends State<PantallaConciencia>
    with TickerProviderStateMixin {
  final _paginas = PageController();
  int _pagina = 0;
  bool _noMostrar = false;

  /// La entrada de cada página: título, tarjetas una tras otra.
  late final _entra = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  )..forward();

  /// El latido del botón de seguir.
  late final _late = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _paginas.dispose();
    _entra.dispose();
    _late.dispose();
    super.dispose();
  }

  void _salir() => widget.j.cerrarIntro(noMostrar: _noMostrar);

  void _seguir() {
    if (_pagina == 0) {
      _paginas.animateToPage(
        1,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _salir();
    }
  }

  Widget _aparece(double a, double b, Widget hijo, {double dy = 16}) {
    final u = CurvedAnimation(
      parent: _entra,
      curve: Interval(a, b, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: u,
      builder: (_, h) => Opacity(
        opacity: u.value,
        child: Transform.translate(
          offset: Offset(0, (1 - u.value) * dy),
          child: h,
        ),
      ),
      child: hijo,
    );
  }

  static const _sombra = [
    Shadow(color: Colors.black87, blurRadius: 12, offset: Offset(0, 3)),
  ];

  /// Página 1: el llamado de atención.
  Widget _problemas(double ancho, double esc) {
    final columnas = ancho > 1000
        ? 4
        : ancho > 560
        ? 4
        : 2;
    const sep = 8.0;
    final w = (ancho - sep * (columnas - 1)) / columnas;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _aparece(
          0,
          .2,
          Text(
            '¿DE QUÉ SE TRATA VENEZUELA RESCUE?',
            style: TextStyle(
              color: crema.withValues(alpha: .9),
              fontSize: 12.5 * esc,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.6,
            ),
          ),
        ),
        _aparece(
          .05,
          .28,
          Text(
            tituloConciencia,
            style: TextStyle(
              color: dorado,
              fontSize: 30 * esc,
              fontWeight: FontWeight.w900,
              height: 1.1,
              shadows: _sombra,
            ),
          ),
        ),
        SizedBox(height: 2 * esc),
        _aparece(
          .12,
          .34,
          Text(
            introConciencia,
            style: TextStyle(
              color: Colors.white,
              fontSize: 14.5 * esc,
              height: 1.3,
              fontWeight: FontWeight.w600,
              shadows: _sombra,
            ),
          ),
        ),
        SizedBox(height: 10 * esc),
        Wrap(
          spacing: sep,
          runSpacing: sep,
          children: [
            for (var k = 0; k < problemas.length; k++) _tarjeta(k, w, esc),
          ],
        ),
      ],
    );
  }

  /// Una tarjeta por problema; entran una tras otra.
  Widget _tarjeta(int k, double ancho, double esc) {
    final (icono, nombre, linea, color) = problemas[k];
    final a = .2 + k * .045;
    return _aparece(
      a,
      min(1, a + .2),
      SizedBox(
        width: ancho,
        height: 72 * esc,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 8 * esc, vertical: 5 * esc),
          decoration: BoxDecoration(
            color: const Color(0xb3101820),
            borderRadius: BorderRadius.circular(12),
            border: Border(left: BorderSide(color: color, width: 4)),
          ),
          child: Row(
            children: [
              Container(
                width: 30 * esc,
                height: 30 * esc,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .2),
                  shape: BoxShape.circle,
                ),
                child: Icon(icono, color: color, size: 18 * esc),
              ),
              SizedBox(width: 7 * esc),
              Expanded(
                // El texto se achica solo si no cabe en la tarjeta (sin cortarse ni desbordar).
                child: LayoutBuilder(
                  builder: (_, c) => FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: c.maxWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(nombre, style: TextStyle(color: color, fontSize: 13.5 * esc, fontWeight: FontWeight.w900)),
                          Text(linea, style: TextStyle(color: Colors.white.withValues(alpha: .92), fontSize: 11.2 * esc, height: 1.2)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Página 2: la invitación a ser parte de la solución.
  Widget _llamado(double ancho, double esc) => SizedBox(
    width: min(ancho, 760 * esc),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Sé parte de la solución',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: dorado,
            fontSize: 32 * esc,
            fontWeight: FontWeight.w900,
            height: 1.1,
            shadows: _sombra,
          ),
        ),
        SizedBox(height: 10 * esc),
        Text(
          'Ahora más que nunca, Venezuela necesita de tu ayuda para salir adelante.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 19 * esc,
            height: 1.3,
            fontWeight: FontWeight.w800,
            shadows: _sombra,
          ),
        ),
        SizedBox(height: 6 * esc),
        Text(
          'En cada misión enfrentarás uno de estos problemas:',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: .9),
            fontSize: 15 * esc,
            height: 1.3,
            fontWeight: FontWeight.w600,
            shadows: _sombra,
          ),
        ),
        SizedBox(height: 12 * esc),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (k, (icono, texto)) in accionesConciencia.indexed)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8 * esc),
                  child: Column(
                    children: [
                      Container(
                        width: 52 * esc,
                        height: 52 * esc,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xff6fe08f), Color(0xff1f9a4a)],
                          ),
                          border: Border.all(color: Colors.white70, width: 2),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black54,
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Icon(icono, color: Colors.white, size: 28 * esc),
                      ),
                      SizedBox(height: 4 * esc),
                      Text(
                        texto,
                        style: TextStyle(
                          color: k.isEven ? crema : Colors.white,
                          fontSize: 14 * esc,
                          fontWeight: FontWeight.w900,
                          shadows: _sombra,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  /// "Conviértete en un verdadero" y el logo de la app debajo, centrado, del tamaño que quepa.
  Widget _logo(double esc) => _aparece(
    .35,
    .75,
    Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Conviértete en un verdadero',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 17 * esc,
            fontWeight: FontWeight.w800,
            shadows: _sombra,
          ),
        ),
        SizedBox(height: 6 * esc),
        Flexible(
          child: Image.asset(
            'assets/menu/logo_solo.webp',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            semanticLabel: 'Venezuela Rescue',
          ),
        ),
      ],
    ),
    dy: 24,
  );

  /// La página [k], que nunca se desliza: si no cabe, se achica un poco.
  Widget _unaPagina(int k, double esc) => k == 1
      ? _segunda(esc)
      : LayoutBuilder(
          builder: (_, t) => Align(
            alignment: k == 0 ? Alignment.topLeft : Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: k == 0 ? Alignment.topLeft : Alignment.center,
              child: SizedBox(
                width: t.maxWidth,
                child: k == 0
                    ? _problemas(t.maxWidth, esc)
                    : Center(child: _llamado(t.maxWidth, esc)),
              ),
            ),
          ),
        );

  /// La segunda página: el llamado y el logo. En horizontal, lado a lado; en vertical, el logo
  /// debajo, en lo que quede de alto. El texto se achica un poco si no cabe; nunca se desliza.
  Widget _segunda(double esc) => LayoutBuilder(
    builder: (_, t) {
      Widget texto(double ancho) =>
          FittedBox(fit: BoxFit.scaleDown, child: _llamado(ancho, esc));
      if (t.maxWidth > t.maxHeight * 1.3) {
        final anchoLogo = min(t.maxWidth * .4, t.maxHeight * .92);
        return Row(
          children: [
            Expanded(
              child: Center(child: texto(t.maxWidth - anchoLogo - 20 * esc)),
            ),
            SizedBox(width: 20 * esc),
            SizedBox(width: anchoLogo, child: _logo(esc)),
          ],
        );
      }
      return Column(
        children: [
          Flexible(child: texto(t.maxWidth)),
          SizedBox(height: 14 * esc),
          Expanded(child: _logo(esc)),
        ],
      );
    },
  );

  Widget _barra(double esc) => LayoutBuilder(
    builder: (_, t) {
      final ultima = _pagina == 1;
      final angosto = t.maxWidth < 700 * esc;
      // No volver a mostrar.
      final marca = InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _noMostrar = !_noMostrar),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 4 * esc, vertical: 5 * esc),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _noMostrar ? Icons.check_box : Icons.check_box_outline_blank,
                color: _noMostrar ? dorado : Colors.white70,
                size: 22 * esc,
              ),
              SizedBox(width: 6 * esc),
              Flexible(
                child: Text(
                  'No volver a mostrar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13.5 * esc,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      // En qué página va.
      final puntos = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var k = 0; k < 2; k++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: EdgeInsets.symmetric(horizontal: 4 * esc),
              width: (k == _pagina ? 22 : 9) * esc,
              height: 9 * esc,
              decoration: BoxDecoration(
                color: k == _pagina ? dorado : Colors.white38,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
        ],
      );
      final saltar = TextButton(
        onPressed: _salir,
        child: Text(
          'Saltar intro',
          maxLines: 1,
          style: TextStyle(
            color: Colors.white,
            fontSize: 15 * esc,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      Widget seguir(double ancho) => AnimatedBuilder(
        animation: _late,
        builder: (_, h) => Transform.scale(
          scale:
              1 +
              Curves.easeInOut.transform(_late.value) * (ultima ? .05 : .02),
          child: h,
        ),
        child: Boton3D(
          key: ValueKey(ultima),
          icono: ultima ? Icons.check_circle : Icons.arrow_forward,
          texto: ultima ? '¡Entendido!' : 'Siguiente',
          ancho: ancho,
          alto: 50 * esc,
          tamTexto: 20 * esc,
          tinta: ultima ? tintaVerde : tintaNaranja,
          alPulsar: _seguir,
        ),
      );
      if (!angosto) {
        return Row(
          children: [
            Flexible(
              flex: 3,
              child: Align(alignment: Alignment.centerLeft, child: marca),
            ),
            puntos,
            Expanded(
              flex: 5,
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      saltar,
                      SizedBox(width: 8 * esc),
                      seguir(200 * esc),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      }
      // Angosta (vertical): arriba la marca y los puntos; abajo, saltar y seguir.
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(alignment: Alignment.centerLeft, child: marca),
              ),
              puntos,
            ],
          ),
          SizedBox(height: 4 * esc),
          Row(
            children: [
              saltar,
              SizedBox(width: 8 * esc),
              Expanded(
                child: LayoutBuilder(
                  builder: (_, c) => Align(
                    alignment: Alignment.centerRight,
                    child: seguir(min(c.maxWidth, 220 * esc)),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: Stack(
      fit: StackFit.expand,
      children: [
        const Amazonas(),
        // Un velo oscuro, para que se lea sobre el paisaje (más fuerte en la página de la lista).
        AnimatedOpacity(
          duration: const Duration(milliseconds: 450),
          opacity: _pagina == 0 ? 1 : .7,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xb0061018),
                  Color(0x80061018),
                  Color(0xc0061018),
                ],
                stops: [0, .55, 1],
              ),
            ),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (_, t) {
              // En pantallas chicas todo un poco más pequeño; en tablets, más grande.
              final esc = min(
                t.maxWidth / 900,
                t.maxHeight / 420,
              ).clamp(.72, 1.35).toDouble();
              final pad = 14 * esc;
              return Padding(
                padding: EdgeInsets.fromLTRB(pad, pad, pad, pad * .6),
                child: Column(
                  children: [
                    Expanded(
                      child: PageView(
                        controller: _paginas,
                        onPageChanged: (k) {
                          setState(() => _pagina = k);
                          _entra.forward(from: 0);
                        },
                        children: [_unaPagina(0, esc), _unaPagina(1, esc)],
                      ),
                    ),
                    SizedBox(height: 6 * esc),
                    _barra(esc),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------------- El paisaje

/// El Amazonas venezolano al amanecer, vivo: el Salto Ángel cayendo del tepuy, la neblina, el
/// río que brilla, la selva que se mece, nubes, rayos de sol, guacamayas y luciérnagas. Lo que no
/// se mueve se dibuja una vez por tamaño de pantalla; en cada cuadro, solo lo que se mueve.
class Amazonas extends StatefulWidget {
  const Amazonas({super.key});

  @override
  State<Amazonas> createState() => _AmazonasState();
}

class _AmazonasState extends State<Amazonas>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tic)..start();
  final _t = ValueNotifier<double>(0);
  final _escena = _EscenaAmazonas();
  Duration _antes = Duration.zero;

  void _tic(Duration d) {
    final dt = (d - _antes).inMicroseconds / 1e6;
    _antes = d;
    _t.value += dt.clamp(0.0, .1);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    _escena.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _PintaAmazonas(
        _escena,
        _t,
        MediaQuery.devicePixelRatioOf(context),
      ),
      child: const SizedBox.expand(),
    ),
  );
}

class _PintaAmazonas extends CustomPainter {
  _PintaAmazonas(this.e, this.t, this.pr) : super(repaint: t);
  final _EscenaAmazonas e;
  final ValueNotifier<double> t;
  final double pr;

  @override
  void paint(Canvas canvas, Size size) => e.pintar(canvas, size, t.value, pr);

  @override
  bool shouldRepaint(_PintaAmazonas old) => old.e != e || old.pr != pr;
}

/// Alto del dibujo (el ancho sale de la pantalla), la línea del río y dónde cae la cascada.
const _altoA = 900.0, _yRio = 660.0;

class _EscenaAmazonas {
  Size? _tam;
  double w = 1600;
  ui.Image? _fondo, _selva, _frente;

  /// Dónde está el tepuy de la cascada (x del borde del que cae el agua) y su cima.
  double get _xSalto => w * .3;
  static const _ySalto = 196.0, _yPie = 600.0;

  void dispose() {
    for (final im in [_fondo, _selva, _frente]) {
      im?.dispose();
    }
    _fondo = _selva = _frente = null;
  }

  ui.Image _hornear(
    double pr,
    double esc,
    double ancho,
    void Function(Canvas) f,
  ) {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec)..scale(esc * pr);
    f(c);
    final pic = rec.endRecording();
    final im = pic.toImageSync(
      (ancho * esc * pr).ceil(),
      (_altoA * esc * pr).ceil(),
    );
    pic.dispose();
    return im;
  }

  void _preparar(Size tam, double pr) {
    if (_tam == tam && _fondo != null) return;
    dispose();
    _tam = tam;
    final esc = tam.height / _altoA;
    w = tam.width / esc;
    // Más ancho que la pantalla: las capas se mecen de lado a lado sin mostrar el borde.
    final ancho = w + 160;
    // La resolución justa: no hace falta más que la de la pantalla.
    final k = min(pr, 2.0);
    _fondo = _hornear(k, esc, ancho, _pintarFondo);
    _selva = _hornear(k, esc, ancho, _pintarSelva);
    _frente = _hornear(k, esc, ancho, _pintarFrente);
  }

  void pintar(Canvas c, Size tam, double t, double pr) {
    if (tam.isEmpty) return;
    _preparar(tam, pr);
    final esc = tam.height / _altoA;
    c.save();
    c.scale(esc);
    // Un paneo muy lento, como una cámara que respira.
    final mece = sin(t * .07) * 40;
    void capa(ui.Image im, double par, {double dy = 0}) {
      final dst = Rect.fromLTWH(-80 + mece * par, dy, w + 160, _altoA);
      c.drawImageRect(
        im,
        Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()),
        dst,
        Paint()..filterQuality = FilterQuality.medium,
      );
    }

    capa(_fondo!, .3);
    _rayos(c, t);
    _nubes(c, t);
    c.save();
    c.translate(mece * .3, 0);
    _cascada(c, t);
    c.restore();
    capa(_selva!, .6);
    c.save();
    c.translate(mece * .6, 0);
    _neblina(c, t);
    c.restore();
    _rio(c, t, mece);
    _guacamayas(c, t);
    _luciernagas(c, t);
    // El frente se mece con la brisa.
    c.save();
    c.translate(0, sin(t * .8) * 3);
    capa(_frente!, 1);
    c.restore();
    c.restore();
  }

  // ---------------------------------------------------------------- Lo quieto

  void _pintarFondo(Canvas c) {
    final ancho = w + 160;
    c.translate(80, 0);
    // Cielo del amanecer: azul arriba, dorado sobre la selva.
    c.drawRect(
      Rect.fromLTWH(-80, 0, ancho, _altoA),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          const Offset(0, _yRio),
          const [
            Color(0xff0d2547),
            Color(0xff2b5f92),
            Color(0xff8fb4c8),
            Color(0xffffc98a),
            Color(0xffffe7b8),
          ],
          const [0, .35, .62, .86, 1],
        ),
    );
    // El sol saliendo detrás de los tepuyes.
    final sol = Offset(w * .74, 470);
    c.drawCircle(
      sol,
      420,
      Paint()
        ..shader = ui.Gradient.radial(sol, 420, const [
          Color(0x66ffe2a0),
          Color(0x00ffd080),
        ]),
    );
    c.drawCircle(
      sol,
      62,
      Paint()
        ..shader = ui.Gradient.radial(
          sol,
          62,
          const [Color(0xffffffff), Color(0xfffff0c0), Color(0xffffd27a)],
          const [0, .55, 1],
        ),
    );
    // Tepuyes lejanos, azulados por la distancia.
    final r = Random(5);
    void tepuy(
      double x,
      double ancho,
      double cima,
      Color col, {
      bool grietas = false,
    }) {
      final base = _yPie + 20;
      final p = Path()..moveTo(x - ancho / 2 - 60, base);
      p.lineTo(x - ancho / 2 - 8, cima + 40);
      p.lineTo(x - ancho / 2 + 10, cima + 6);
      for (var q = 0.0; q <= 1; q += .08) {
        p.lineTo(
          x - ancho / 2 + 10 + q * (ancho - 20),
          cima + r.nextDouble() * 6,
        );
      }
      p.lineTo(x + ancho / 2 + 6, cima + 30);
      p.lineTo(x + ancho / 2 + 50, base);
      p.close();
      c.drawPath(
        p,
        Paint()
          ..shader = ui.Gradient.linear(Offset(0, cima), Offset(0, base), [
            col,
            Color.lerp(col, const Color(0xff10303a), .5)!,
          ]),
      );
      if (grietas) {
        // Las paredes verticales de roca, con vetas.
        for (var q = 0; q < 26; q++) {
          final gx = x - ancho / 2 + 6 + r.nextDouble() * (ancho - 12);
          c.drawLine(
            Offset(gx, cima + 14 + r.nextDouble() * 30),
            Offset(
              gx + r.nextDouble() * 8 - 4,
              base - 40 - r.nextDouble() * 120,
            ),
            Paint()
              ..strokeWidth = 1.4 + r.nextDouble() * 1.6
              ..color = const Color(0x33000000),
          );
        }
        // Selva en la cima.
        for (var q = x - ancho / 2 + 14; q < x + ancho / 2 - 10; q += 16) {
          c.drawCircle(
            Offset(q, cima + 4 + r.nextDouble() * 4),
            9 + r.nextDouble() * 5,
            Paint()..color = const Color(0xff2f5e44),
          );
        }
      }
    }

    tepuy(w * .08, 300, 330, const Color(0xff7f9fb8));
    tepuy(w * .62, 420, 300, const Color(0xff86a4bc));
    tepuy(w * .95, 360, 350, const Color(0xff8aa6bc));
    tepuy(w * .82, 260, 390, const Color(0xff6f8fa6));
    // El tepuy del Salto Ángel, cerca y grande; la cascada cae de su borde (se pinta aparte).
    tepuy(_xSalto - 120, 520, _ySalto, const Color(0xff7a6a6a), grietas: true);
    // Una franja de luz cálida en las paredes que miran al sol.
    c.drawRect(
      Rect.fromLTWH(_xSalto - 380, _ySalto, 520, _yPie - _ySalto),
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.linear(
          Offset(_xSalto - 380, 0),
          Offset(_xSalto + 140, 0),
          const [Color(0x00000000), Color(0x22ff9a50)],
        ),
    );
  }

  void _pintarSelva(Canvas c) {
    final ancho = w + 160;
    c.translate(80, 0);
    final r = Random(17);
    // Dos franjas de copas: la de atrás más azul y la de adelante más verde.
    for (final (y0, alto, colA, colB, n) in [
      (_yPie - 30, 90.0, const Color(0xff3c6b5a), const Color(0xff24483c), 70),
      (_yPie + 10, 110.0, const Color(0xff2e6a3a), const Color(0xff163a22), 60),
    ]) {
      final p = Path()..moveTo(-80, _yRio + 6);
      for (var x = -80.0; x <= ancho; x += 18) {
        p.lineTo(x, y0 - sin(x * .013) * 18 - r.nextDouble() * 22);
      }
      p
        ..lineTo(ancho, _yRio + 6)
        ..close();
      c.drawPath(
        p,
        Paint()
          ..shader = ui.Gradient.linear(Offset(0, y0 - 40), Offset(0, _yRio), [
            colA,
            colB,
          ]),
      );
      for (var k = 0; k < n; k++) {
        final o = Offset(
          -80 + r.nextDouble() * ancho,
          y0 - 10 + r.nextDouble() * alto * .6,
        );
        final rad = 18 + r.nextDouble() * 26;
        c.drawCircle(
          o,
          rad,
          Paint()
            ..shader = ui.Gradient.radial(
              o.translate(-rad * .3, -rad * .4),
              rad * 1.3,
              [Color.lerp(colA, Colors.white, .12)!, colB],
            ),
        );
      }
    }
    // Árboles gigantes que sobresalen de la selva (como las ceibas), con copas en pisos.
    for (var k = 0; k < 7; k++) {
      final x = -40 + (k + .5) * ancho / 7 + r.nextDouble() * 120 - 60;
      final alto = 150 + r.nextDouble() * 110, base = _yPie + 40;
      c.drawLine(
        Offset(x, base),
        Offset(x + 6, base - alto),
        Paint()
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xff4a3a2c),
      );
      for (var q = 0; q < 3; q++) {
        final cy = base - alto + q * 26.0,
            ra = 70.0 - q * 6 + r.nextDouble() * 20;
        for (var h = 0; h < 5; h++) {
          final o = Offset(
            x + 6 + (h - 2) * ra * .38,
            cy - sin(h / 4 * pi) * 18,
          );
          final rad = ra * .42 + r.nextDouble() * 8;
          final verde = Color.lerp(
            const Color(0xff2f7a3c),
            const Color(0xff5a9a3a),
            r.nextDouble(),
          )!;
          c.drawCircle(
            o,
            rad,
            Paint()
              ..shader = ui.Gradient.radial(
                o.translate(-rad * .3, -rad * .45),
                rad * 1.3,
                [
                  Color.lerp(verde, const Color(0xffffe0a0), .25)!,
                  Color.lerp(verde, Colors.black, .45)!,
                ],
              ),
          );
        }
      }
    }
    // Unas pocas palmas de moriche, finas, entre los árboles.
    final p = Pincel(c, 1);
    for (var k = 0; k < 4; k++) {
      final x = ancho * (.12 + k * .26) + r.nextDouble() * 80;
      c.save();
      c.translate(0, _yRio - 4);
      p.palma(x, 90 + r.nextDouble() * 50, .55);
      c.restore();
    }
  }

  void _pintarFrente(Canvas c) {
    final ancho = w + 160;
    c.translate(80, 0);
    final r = Random(29);
    // Hojas grandes en las esquinas de abajo (como si se viera desde la orilla).
    void hoja(Offset base, double ang, double largo, Color col) {
      c.save();
      c.translate(base.dx, base.dy);
      c.rotate(ang);
      final h = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(largo * .25, -largo * .22, largo, 0)
        ..quadraticBezierTo(largo * .25, largo * .22, 0, 0);
      c.drawPath(
        h,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(largo, 0), [
            col,
            Color.lerp(col, Colors.black, .35)!,
          ]),
      );
      c.drawLine(
        Offset.zero,
        Offset(largo * .95, 0),
        Paint()
          ..strokeWidth = 2
          ..color = const Color(0x55d8ffb0),
      );
      for (var q = .15; q < .9; q += .12) {
        c.drawLine(
          Offset(largo * q, 0),
          Offset(largo * (q + .08), -largo * .12 * (1 - q)),
          Paint()
            ..strokeWidth = 1
            ..color = const Color(0x33d8ffb0),
        );
        c.drawLine(
          Offset(largo * q, 0),
          Offset(largo * (q + .08), largo * .12 * (1 - q)),
          Paint()
            ..strokeWidth = 1
            ..color = const Color(0x33d8ffb0),
        );
      }
      c.restore();
    }

    for (var k = 0; k < 9; k++) {
      hoja(
        Offset(-60 + r.nextDouble() * 120, _altoA + 20),
        -pi / 2 + (k - 4) * .22,
        260 + r.nextDouble() * 120,
        Color.lerp(
          const Color(0xff1d5a2a),
          const Color(0xff3f8a3a),
          r.nextDouble(),
        )!,
      );
      hoja(
        Offset(ancho - 140 + r.nextDouble() * 100, _altoA + 20),
        -pi / 2 + (k - 4) * .2,
        240 + r.nextDouble() * 110,
        Color.lerp(
          const Color(0xff1d5a2a),
          const Color(0xff3f8a3a),
          r.nextDouble(),
        )!,
      );
    }
    // Juncos en la orilla.
    for (var k = 0; k < 70; k++) {
      final x = -80 + r.nextDouble() * ancho, y = _altoA - r.nextDouble() * 30;
      c.drawLine(
        Offset(x, y),
        Offset(x + r.nextDouble() * 16 - 8, y - 40 - r.nextDouble() * 50),
        Paint()
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = Color.lerp(
            const Color(0xff1c4a24),
            const Color(0xff4c8a34),
            r.nextDouble(),
          )!,
      );
    }
  }

  // ---------------------------------------------------------------- Lo que se mueve

  void _rayos(Canvas c, double t) {
    final sol = Offset(w * .74, 470);
    for (var k = 0; k < 7; k++) {
      final a = -pi / 2 - 1.2 + k * .4 + sin(t * .15 + k) * .05;
      final brillo = .05 + .04 * sin(t * .6 + k * 1.7);
      final p = Path()
        ..moveTo(sol.dx, sol.dy)
        ..lineTo(sol.dx + cos(a - .05) * 1400, sol.dy + sin(a - .05) * 1400)
        ..lineTo(sol.dx + cos(a + .05) * 1400, sol.dy + sin(a + .05) * 1400)
        ..close();
      c.drawPath(
        p,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(sol, 1100, [
            Color.fromRGBO(255, 230, 170, brillo),
            const Color(0x00ffe0a0),
          ]),
      );
    }
  }

  void _nubes(Canvas c, double t) {
    for (var k = 0; k < 5; k++) {
      final x = (k * 420 + t * (6 + k * 2)) % (w + 500) - 250;
      nube(
        c,
        x,
        90.0 + k * 38 % 140,
        220 + k * 30,
        60 + k * 8,
        semilla: k + 3,
        a: .75,
        sombra: const Color(0xffd8b8a8),
      );
    }
  }

  /// El Salto Ángel: el agua cae del borde del tepuy en hilos que bajan y se deshacen en polvo.
  void _cascada(Canvas c, double t) {
    final x0 = _xSalto - 150, arriba = _ySalto + 6, abajo = _yPie - 10;
    final cuerpo = Rect.fromLTRB(x0 - 16, arriba, x0 + 16, abajo);
    c.drawRect(
      cuerpo,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, arriba),
          Offset(0, abajo),
          const [Color(0xeef4fbff), Color(0xccdcecf4), Color(0x88e8f2f8)],
          const [0, .5, 1],
        ),
    );
    c.save();
    c.clipRect(cuerpo.inflate(10));
    for (var k = 0; k < 14; k++) {
      final dx = x0 - 14 + k * 2.2 + sin(t * 2 + k) * 1.5;
      final fase = (t * (220 + k * 13) + k * 47) % 120;
      for (var y = arriba - 120 + fase; y < abajo; y += 120) {
        c.drawLine(
          Offset(dx, y),
          Offset(dx + sin(y * .02) * 3, y + 54),
          Paint()
            ..strokeWidth = 1.6
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xbbffffff),
        );
      }
    }
    c.restore();
    // La nube de agua al pie.
    for (var k = 0; k < 9; k++) {
      final u = (t * .25 + k / 9) % 1;
      final o = Offset(x0 + sin(k * 2.3 + t * .4) * 40, abajo - u * 80);
      c.drawCircle(
        o,
        24 + u * 40,
        Paint()..color = Color.fromRGBO(240, 248, 255, .28 * (1 - u)),
      );
    }
  }

  void _neblina(Canvas c, double t) {
    for (var k = 0; k < 4; k++) {
      final x = (k * 520 + t * (10 + k * 3)) % (w + 900) - 450;
      final r = Rect.fromCenter(
        center: Offset(x, _yPie - 6 + k * 14),
        width: 700,
        height: 70,
      );
      c.drawOval(
        r,
        Paint()
          ..shader = ui.Gradient.radial(r.center, 350, const [
            Color(0x55f4f0ea),
            Color(0x00f4f0ea),
          ]),
      );
    }
  }

  /// El río: refleja el cielo, el sol y la cascada, con brillos que corren.
  void _rio(Canvas c, double t, double mece) {
    final r = Rect.fromLTWH(-80, _yRio, w + 160, _altoA - _yRio);
    c.drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, _yRio),
          const Offset(0, _altoA),
          const [Color(0xffe8c48a), Color(0xff6f8f8a), Color(0xff1c3a40)],
          const [0, .35, 1],
        ),
    );
    // El reflejo del sol: una columna de destellos.
    final sx = w * .74 + mece * .3;
    for (var k = 0; k < 18; k++) {
      final y = _yRio + 6 + k * 13.0;
      final ancho = 90 - k * 3.5 + sin(t * 3 + k) * 14;
      c.drawLine(
        Offset(sx - ancho / 2, y),
        Offset(sx + ancho / 2, y),
        Paint()
          ..strokeWidth = 3
          ..color = Color.fromRGBO(255, 240, 200, (.75 - k * .035).clamp(0, 1)),
      );
    }
    // Ondas que corren.
    for (var k = 0; k < 40; k++) {
      final y = _yRio + 10 + (k * 37 % 230).toDouble();
      final x = (k * 173 + t * (18 + k % 5 * 6)) % (w + 200) - 100;
      final largo = 30 + (k % 4) * 16.0;
      c.drawLine(
        Offset(x, y),
        Offset(x + largo, y),
        Paint()
          ..strokeWidth = 1.6
          ..color = Color.fromRGBO(255, 255, 255, .18 + .12 * sin(t * 2 + k)),
      );
    }
    // La orilla de enfrente se refleja más oscura.
    c.drawRect(
      Rect.fromLTWH(-80, _yRio, w + 160, 14),
      Paint()..color = const Color(0x55163a22),
    );
  }

  void _guacamayas(Canvas c, double t) {
    for (var k = 0; k < 4; k++) {
      final x = (t * (60 + k * 9) + k * 380) % (w + 600) - 300,
          y = 230.0 + k * 46 + sin(t * 1.1 + k * 2) * 26;
      c.save();
      c.translate(x, y);
      c.scale(.7 - k * .08);
      dibujarGuacamaya(Pincel(c, 1), t: t + k * .6, tipo: k % 3);
      c.restore();
    }
  }

  void _luciernagas(Canvas c, double t) {
    for (var k = 0; k < 26; k++) {
      final x = (k * 97.3 + sin(t * .3 + k) * 60) % w;
      final y = _yRio + 30 + (k * 53 % 200) + sin(t * .7 + k * 1.3) * 18;
      final brillo = (.5 + .5 * sin(t * (1.5 + k % 4 * .4) + k)).clamp(
        0.0,
        1.0,
      );
      c.drawCircle(
        Offset(x, y),
        7,
        Paint()..color = Color.fromRGBO(255, 230, 120, .18 * brillo),
      );
      c.drawCircle(
        Offset(x, y),
        2.2,
        Paint()..color = Color.fromRGBO(255, 248, 200, .9 * brillo),
      );
    }
  }
}
