import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'arte_armas.dart';
import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_cascos.dart' show cascosListos;
import 'arte_personajes.dart';
import 'arte_rostro.dart' show cabezaTapada;
import 'arte_mascotas.dart';
import 'catalogo.dart';
import 'fondo_selva.dart';
import 'main.dart';
import 'mascotas.dart';
import 'pantalla_menu.dart';
import 'poderes.dart';
import 'progreso.dart';
import 'superpoderes.dart';

/// Distancia que ocupa el alcance más largo en la vista previa de los poderes.
const _anchoVista = 300.0;

const _violeta = Color(0xffc070ff);

/// Cuánto hay que dejar presionado Confirmar para el truco de pruebas.
const _truco = Duration(seconds: 5);

/// Botón Confirmar compacto: deja más espacio al personaje y a la lista.
final _estiloConfirmar = estiloDorado.copyWith(
  padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
  minimumSize: const WidgetStatePropertyAll(Size(0, 38)),
  textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
);

/// Las secciones de la tienda, en el orden de sus pestañas.
const _secciones = [
  (Icons.checkroom, 'Ropa'),
  (Icons.face, 'Rostro'),
  (Icons.backpack, 'Accesorios'),
  (Icons.gps_fixed, 'Armas'),
  (Icons.bolt, 'Power'),
  (Icons.pets, 'Mascotas'),
  (Icons.flash_on, 'Super'),
];

/// La insignia de la XP (lo especial se compra con XP).
Widget insigniaXp(double tam) => Container(
  padding: EdgeInsets.symmetric(horizontal: tam * .3, vertical: tam * .06),
  decoration: BoxDecoration(color: _violeta, borderRadius: BorderRadius.circular(tam * .35)),
  child: Text(
    'XP',
    style: TextStyle(fontSize: tam * .72, height: 1.15, fontWeight: FontWeight.w900, color: Colors.black),
  ),
);

/// La moneda de los créditos (los que se ganan cumpliendo objetivos).
Widget insigniaCreditos(double tam) => Icon(Icons.monetization_on, size: tam + 4, color: dorado);

/// El ícono de cada moneda: el mango, la insignia de XP o la moneda de créditos.
Widget iconoMoneda(Moneda m, double tam) => switch (m) {
  Moneda.mangos => IconoMango(tam + 3),
  Moneda.xp => insigniaXp(tam),
  Moneda.creditos => insigniaCreditos(tam),
};

/// Lo que cuesta algo, con el ícono de su moneda.
Widget _precio(int n, Moneda m, {double tam = 13.5}) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    iconoMoneda(m, tam),
    Text(
      ' $n',
      style: TextStyle(fontSize: tam, fontWeight: FontWeight.w900, color: m == Moneda.xp ? const Color(0xffe2c4ff) : m == Moneda.creditos ? dorado : crema),
    ),
  ],
);

/// Parte del héroe que se ve en la tarjeta de cada artículo.
Rect _encuadre(Ranura r) => switch (r) {
  Ranura.cabeza => const Rect.fromLTRB(-48, -184, 62, -84),
  Ranura.cuello => const Rect.fromLTRB(-58, -128, 42, -58),
  Ranura.bolso => const Rect.fromLTRB(-56, -112, 40, -28),
  Ranura.pies => const Rect.fromLTRB(-30, -38, 46, 14),
  Ranura.camisa => const Rect.fromLTRB(-44, -108, 56, -40),
  Ranura.pantalon => const Rect.fromLTRB(-42, -62, 46, 14),
  Ranura.peinado || Ranura.peloColor => const Rect.fromLTRB(-34, -158, 46, -84),
  Ranura.ojos || Ranura.ojoColor => const Rect.fromLTRB(-5, -121, 28, -97),
  Ranura.nariz || Ranura.boca => const Rect.fromLTRB(-3, -110, 26, -87),
  _ => const Rect.fromLTRB(-58, -182, 74, 14),
};

/// Cómo se ve el héroe con un artículo del rostro: con lo que ya lleva puesto y, si es del
/// pelo, sin gorra para que se vea el peinado.
Atuendo _conRostro(Map<Ranura, String> puesto, Articulo a, bool nina) {
  final at = vestir(ponerse(puesto, a), nina: nina);
  if ((a.ranura == Ranura.peinado || a.ranura == Ranura.peloColor) && cabezaTapada(at)) at.cabeza = 'pelo';
  return at;
}

/// Dibuja al héroe, o una parte de él, dentro del espacio que haya.
class _PintaHeroe extends CustomPainter {
  _PintaHeroe(this.atuendo, this.zona, {this.reloj, this.poder}) : super(repaint: Listenable.merge([reloj, cascosListos]));
  final Atuendo atuendo;
  final Rect zona;
  final Animation<double>? reloj;

  /// Si se está viendo un poder, lo dispara.
  final Poder? poder;

  @override
  void paint(Canvas canvas, Size size) {
    final t = reloj == null ? .4 : reloj!.value * 60;
    final e = min(size.width / zona.width, size.height / zona.height);
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2, size.height / 2)
      ..scale(e)
      ..translate(-zona.center.dx, -zona.center.dy);
    if (reloj != null) {
      canvas.drawOval(Rect.fromCenter(center: const Offset(4, 10), width: 120, height: 22), Paint()..color = const Color(0x66000000));
    }
    final p = poder;
    var fogonazo = 0.0;
    if (p != null) {
      // La vista previa repite la pulsada con su velocidad y su alcance.
      final ciclo = max(p.espera, p.alcance / p.velocidad) + .5, u = t % ciclo;
      for (var k = 0; k < p.rafaga; k++) {
        final v = u - k * .09;
        if (v > 0 && v < .1) fogonazo = .1;
        if (v < 0 || v * p.velocidad > p.alcance) continue;
        // El alcance se ve a escala: el más largo llega al borde.
        final d = v * p.velocidad * _anchoVista / largo;
        for (var l = 0; l < p.lineas; l++) {
          final m = l - (p.lineas - 1) / 2, ang = m * p.abanico;
          canvas.save();
          if (p.abanico > 0) {
            // En abanico: todas salen del arma, cada una en su dirección.
            canvas
              ..translate(60 + cos(ang) * d, -69 + sin(ang) * d)
              ..rotate(ang);
          } else {
            canvas.translate(70 + d, -69 + m * 44);
          }
          dibujarDisparo(canvas, p.elemento, t, bomba: p.abanico > 0);
          canvas.restore();
        }
      }
    }
    dibujarHeroe(Pincel(canvas, 1), fase: .5, correr: 0, suelo: true, vy: 0, apunta: 0, t: t, atuendo: atuendo, fogonazo: fogonazo);
  }

  @override
  bool shouldRepaint(_PintaHeroe o) => o.atuendo != atuendo || o.poder != poder || o.zona != zona;
}

/// Un arma de la tienda, sola y grande; con [reloj] se anima (chispas, burbujas...).
class _PintaArma extends CustomPainter {
  _PintaArma(this.id, {this.reloj}) : super(repaint: reloj);
  final String id;
  final Animation<double>? reloj;

  @override
  void paint(Canvas canvas, Size size) {
    final t = reloj == null ? .4 : reloj!.value * 60;
    canvas.clipRect(Offset.zero & size);
    dibujarArmaSola(canvas, id, t, size.center(Offset.zero), min(size.width / 62, size.height / 46));
  }

  @override
  bool shouldRepaint(_PintaArma o) => o.id != id;
}

/// Dibuja una mascota dentro del espacio que haya; con [reloj] camina en su sitio.
class _PintaMascota extends CustomPainter {
  _PintaMascota(this.id, {this.reloj}) : super(repaint: reloj);
  final String id;
  final Animation<double>? reloj;

  @override
  void paint(Canvas canvas, Size size) {
    final t = reloj == null ? .4 : reloj!.value * 60;
    final (w, h) = medidaMascota(id);
    final e = min(size.width / (w + 40), size.height / (h + 34));
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2 + 10 * e, size.height / 2 + h * e / 2)
      ..scale(e);
    if (reloj != null) {
      canvas.drawOval(Rect.fromCenter(center: const Offset(-6, 2), width: w * .9, height: 16), Paint()..color = const Color(0x66000000));
    }
    // Cada tanto muestra su gracia.
    final u = t % 4, accion = reloj != null && u > 3 ? sin((u - 3) * pi) : 0.0;
    dibujarMascota(id, Pincel(canvas, 1), t: t, fase: reloj == null ? .1 : t * 1.4, correr: reloj == null ? 0 : .8, accion: accion);
  }

  @override
  bool shouldRepaint(_PintaMascota o) => o.id != id;
}

/// Ícono de un poder: cuántos disparos salen y en cuántas líneas.
class _PintaPoder extends CustomPainter {
  const _PintaPoder(this.p);
  final Poder p;
  @override
  void paint(Canvas canvas, Size size) {
    final abanico = p.abanico > 0;
    final e = min(size.width / 300, size.height / (abanico ? 230 : 110));
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2, size.height / 2)
      ..scale(e * (p.rafaga == 1 ? 1.4 : 1));
    if (abanico) {
      // Bombitas en abanico: cada línea sale en su dirección.
      for (var l = 0; l < p.lineas; l++) {
        final ang = (l - (p.lineas - 1) / 2) * p.abanico;
        for (var k = 0; k < p.rafaga; k++) {
          canvas
            ..save()
            ..translate(-130 + cos(ang) * (90 + k * 70), sin(ang) * (90 + k * 70))
            ..rotate(ang);
          dibujarDisparo(canvas, p.elemento, .3 + k * .2, bomba: true);
          canvas.restore();
        }
      }
      return;
    }
    for (var l = 0; l < p.lineas; l++) {
      for (var k = 0; k < p.rafaga; k++) {
        canvas
          ..save()
          ..translate(36 + (k - (p.rafaga - 1) / 2) * 96, (l - (p.lineas - 1) / 2) * 44);
        dibujarDisparo(canvas, p.elemento, .3);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_PintaPoder o) => o.p != p;
}

class PantallaTienda extends StatefulWidget {
  const PantallaTienda(this.j, {super.key});
  final JuegoIguanas j;
  @override
  State<PantallaTienda> createState() => _PantallaTiendaState();
}

class _PantallaTiendaState extends State<PantallaTienda> with SingleTickerProviderStateMixin {
  late final _reloj = AnimationController(vsync: this, duration: const Duration(minutes: 1))..repeat();

  /// 0 ropa, 1 rostro, 2 accesorios, 3 armas, 4 power, 5 mascotas, 6 super.
  static const _mascotas = 5, _supers = 6;
  int _seccion = 0;
  Articulo? _sel;

  /// La mascota que se está viendo en la sección Mascotas.
  Mascota? _pet;

  /// El superpoder que se está viendo en la sección Super.
  Superpoder? _sp;

  Progreso get _p => widget.j.progreso;

  @override
  void dispose() {
    _borra?.cancel();
    _espera?.cancel();
    _reloj.dispose();
    super.dispose();
  }

  /// Mensaje en la vista previa: abajo taparía el botón Confirmar.
  String _aviso = '';
  Timer? _borra;
  void _decir(String t) {
    setState(() => _aviso = t);
    _borra?.cancel();
    _borra = Timer(const Duration(seconds: 3), () => setState(() => _aviso = ''));
  }

  // Truco de pruebas: dejar presionado Confirmar [_truco] regala lo que se está viendo.
  Timer? _espera;
  bool _regalado = false;
  void _presiona(bool Function()? regalo) {
    _regalado = false;
    _espera?.cancel();
    if (!modoPruebas || regalo == null) return;
    _espera = Timer(_truco, () {
      if (!mounted || !regalo()) return;
      _regalado = true;
      widget.j.sonido.efecto('compra');
      _decir('¡Es tuyo! (prueba)');
    });
  }

  /// Al soltar: si ya se regaló mientras estaba presionado, no hace nada más.
  void _suelta(VoidCallback alPulsar) {
    _espera?.cancel();
    if (_regalado) {
      _regalado = false;
      return;
    }
    alPulsar();
  }

  /// Lo que falta para comprar algo, para el aviso.
  String _falta(int precio, Moneda m) => switch (m) {
    Moneda.creditos => 'Te faltan ${_p.falta(precio, m)} créditos. Se ganan cumpliendo los objetivos de las misiones.',
    _ => 'Te faltan ${_p.falta(precio, m)} ${m == Moneda.xp ? 'XP' : 'mangos'}. ¡Sigue jugando!',
  };

  void _confirmar(Articulo a) {
    if (llevaPuesto(_p.puesto, a)) {
      if (a.precio > 0) _p.quitar(a);
      return;
    }
    final nuevo = !_p.tiene(a);
    if (!_p.adquirir(a)) {
      _decir(_falta(a.precio, a.moneda));
      return;
    }
    if (nuevo) widget.j.sonido.efecto('compra');
    _decir(nuevo ? '¡Es tuyo!' : '¡Listo!');
  }

  Widget _etiquetaPremium([double t = 11]) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(color: _violeta, borderRadius: BorderRadius.circular(8)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.workspace_premium, size: t + 3, color: Colors.black),
        Text(
          'PREMIUM',
          style: TextStyle(fontSize: t, fontWeight: FontWeight.w900, color: Colors.black),
        ),
      ],
    ),
  );

  // ---------------------------------------------------------------- Vista previa

  Widget _vista() {
    final a = _sel;
    final rostro = _seccion == Seccion.rostro.index;
    final atuendo = a != null && a.seccion == Seccion.rostro ? _conRostro(_p.puesto, a, _p.nina) : vestir(a == null ? _p.puesto : ponerse(_p.puesto, a), nina: _p.nina);
    // Con un arma, la prueba disparando el poder que lleva puesto.
    final poder = a?.poder ?? (a?.arma != null ? poderDe(_p.puesto[Ranura.poder]) : null);
    if (poder != null) atuendo.elemento = poder.elemento;
    return _marco(
      CustomPaint(
        size: Size.infinite,
        painter: _PintaHeroe(
          atuendo,
          poder != null
              ? const Rect.fromLTRB(-60, -190, _anchoVista + 70, 26)
              : rostro
              ? const Rect.fromLTRB(-48, -170, 64, -64)
              : const Rect.fromLTRB(-66, -188, 72, 20),
          reloj: _reloj,
          poder: poder,
        ),
      ),
      [
        _titulo(a?.nombre ?? (_p.nombre.isEmpty ? 'Tu personaje' : _p.nombre)),
        if (a != null && a.premium) Padding(padding: const EdgeInsets.only(top: 2), child: _etiquetaPremium(9.5)),
        if (_aviso.isNotEmpty)
          _avisoTexto()
        else if (a?.arma != null)
          _detalle(a!.arma!.detalle)
        else if (poder != null)
          _datos(poder),
        const SizedBox(height: 5),
        if (a == null) _detalle('Toca algo para probártelo') else _botonConfirmar(a),
      ],
    );
  }

  Widget _datos(Poder p) => Text(
    'Alcance ${p.alcance <= corto
        ? 'corto'
        : p.alcance <= medio
        ? 'medio'
        : 'largo: toda la pantalla'} · Velocidad ${p.velocidad < 750
        ? 'baja'
        : p.velocidad < 1000
        ? 'media'
        : 'alta'} · Fuerza ${p.fuerza}\n'
    '${p.rafaga == 1 ? '1 disparo' : '${p.rafaga} disparos seguidos'} · ${p.abanico > 0
        ? '${p.lineas} líneas en abanico: al frente, arriba y abajo'
        : p.lineas == 1
        ? 'una línea'
        : 'doble línea'}',
    textAlign: TextAlign.center,
    style: const TextStyle(fontSize: 11.5, height: 1.25, color: Colors.white70),
  );

  /// Confirmar (comprar, ponérselo o quitárselo), con el precio si todavía no es suyo.
  /// [regalo]: lo entrega gratis dejando presionado (truco de pruebas); solo si no es suyo.
  Widget _boton(String texto, VoidCallback alPulsar, {int? precio, Moneda moneda = Moneda.mangos, bool Function()? regalo}) => SizedBox(
    width: double.infinity,
    child: Listener(
      onPointerDown: (_) => _presiona(precio == null ? null : regalo),
      onPointerUp: (_) => _espera?.cancel(),
      onPointerCancel: (_) => _espera?.cancel(),
      child: FilledButton(
        key: const Key('confirmar'),
        style: _estiloConfirmar,
        onPressed: () => _suelta(alPulsar),
        child: FittedBox(
          child: Row(
            children: [
              Text(texto),
              if (precio != null) ...[
                const SizedBox(width: 8),
                iconoMoneda(moneda, moneda == Moneda.mangos ? 17 : 15),
                Text(' $precio'),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  Widget _botonConfirmar(Articulo a) {
    final puesto = llevaPuesto(_p.puesto, a);
    return _boton(puesto ? (a.precio > 0 ? 'Quitar' : 'En uso') : 'Confirmar', () => _confirmar(a), precio: _p.tiene(a) ? null : a.precio, moneda: a.moneda, regalo: () => _p.adquirir(a, gratis: true));
  }

  /// Nombre, aviso o detalle y el botón, debajo de la vista previa: letra pequeña.
  Widget _titulo(String t) => Text(
    t,
    textAlign: TextAlign.center,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(fontSize: 15, height: 1.15, fontWeight: FontWeight.w900, color: crema),
  );

  Widget _avisoTexto() => Text(
    _aviso,
    textAlign: TextAlign.center,
    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xff8ce8ff)),
  );

  Widget _detalle(String t) => Text(
    t,
    textAlign: TextAlign.center,
    maxLines: 4,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(fontSize: 11.5, height: 1.25, color: Colors.white70),
  );

  /// El marco de la vista previa: el dibujo arriba y lo demás abajo, justo.
  Widget _marco(Widget dibujo, List<Widget> abajo) => Container(
    decoration: BoxDecoration(color: const Color(0x66060d12), borderRadius: BorderRadius.circular(14)),
    padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
    child: Column(
      children: [
        Expanded(child: dibujo),
        ...abajo,
      ],
    ),
  );

  // ---------------------------------------------------------------- Artículos

  Widget _tarjeta(Articulo a) {
    final sel = a == _sel, mio = _p.tiene(a), puesto = llevaPuesto(_p.puesto, a);
    final borde = sel
        ? dorado
        : a.premium
        ? _violeta
        : Colors.white24;
    return GestureDetector(
      key: Key('art_${a.id}'),
      onTap: () => setState(() {
        _sel = a;
        _aviso = '';
      }),
      child: Container(
        decoration: BoxDecoration(
          color: a.premium ? const Color(0x552c1450) : const Color(0x66101c26),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borde, width: sel ? 3 : 1.5),
        ),
        padding: const EdgeInsets.all(5),
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: a.poder != null
                          ? _PintaPoder(a.poder!)
                          : a.arma != null
                          ? _PintaArma(a.arma!.id)
                          : _PintaHeroe(
                              a.seccion == Seccion.rostro ? _conRostro(_p.puesto, a, _p.nina) : vestir(a.precio == 0 ? const {} : {a.ranura: a.id}, nina: _p.nina),
                              _encuadre(a.ranura),
                            ),
                    ),
                  ),
                ),
                Text(
                  a.nombre,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, height: 1.1, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                if (mio)
                  Text(
                    puesto ? 'En uso' : 'Tuyo',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: puesto ? const Color(0xff7ad860) : Colors.white60),
                  )
                else
                  _precio(a.precio, a.moneda, tam: 12.5),
              ],
            ),
            if (a.premium) Positioned(top: 0, left: 0, child: _etiquetaPremium(7.5)),
            if (puesto) const Positioned(top: 0, right: 0, child: Icon(Icons.check_circle, size: 20, color: Color(0xff7ad860))),
          ],
        ),
      ),
    );
  }

  Widget _articulos() {
    final s = Seccion.values[_seccion], grupos = <String, List<Articulo>>{};
    // Solo lo del personaje escogido: ropa de niño o de niña.
    for (final a in catalogo.where((a) => a.seccion == s && a.para(_p.nina))) {
      grupos.putIfAbsent(a.grupo, () => []).add(a);
    }
    return CustomScrollView(
      key: ValueKey(_seccion),
      slivers: [
        for (final MapEntry(key: g, value: l) in grupos.entries) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(2, 8, 2, 5),
              child: Text(
                g,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: crema),
              ),
            ),
          ),
          SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 104, mainAxisExtent: 118, crossAxisSpacing: 6, mainAxisSpacing: 6),
            delegate: SliverChildListDelegate([for (final a in l) _tarjeta(a)]),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
    );
  }

  // ---------------------------------------------------------------- Super

  Superpoder? get _spActual => _sp ?? superDe(_p.superpoder);

  void _confirmarSuper(Superpoder s) {
    if (_p.superpoder == s.id) {
      _p.dejarSuper();
      _decir('Ya no llevas ${s.nombre}.');
      return;
    }
    final nuevo = !_p.tieneSuper(s.id);
    if (!_p.adquirirSuper(s)) {
      _decir(_falta(s.precio, Moneda.creditos));
      return;
    }
    if (nuevo) widget.j.sonido.efecto('compra');
    _decir(nuevo ? '¡${s.nombre} es tuyo!' : '¡Llevas ${s.nombre}!');
  }

  /// El ícono del superpoder en un círculo brillante de su color.
  Widget _iconoSuper(Superpoder s, double tam) => Container(
    width: tam,
    height: tam,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        center: const Alignment(-.3, -.4),
        colors: [Color.lerp(Color(s.color), Colors.white, .5)!, Color(s.color), Color.lerp(Color(s.color), Colors.black, .45)!],
        stops: const [0, .55, 1],
      ),
      border: Border.all(color: Colors.white70, width: 2.5),
      boxShadow: [BoxShadow(color: Color(s.color).withValues(alpha: .6), blurRadius: tam * .25, spreadRadius: 2)],
    ),
    child: Icon(iconoSuper(s.id), size: tam * .55, color: const Color(0xff1a1420)),
  );

  Widget _vistaSuper() {
    final s = _spActual;
    return _marco(
      Center(
        child: s == null
            ? const Icon(Icons.flash_on, size: 60, color: Colors.white38)
            : LayoutBuilder(builder: (_, c) => _iconoSuper(s, min(100, min(c.maxWidth, c.maxHeight) * .75))),
      ),
      [
        _titulo(s?.nombre ?? 'Tu superpoder'),
        if (_aviso.isNotEmpty)
          _avisoTexto()
        else if (s != null) ...[
          Text(
            '${s.efecto} · ${s.dura.round()} s',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: Color(s.color)),
          ),
          _detalle(s.detalle),
        ],
        const SizedBox(height: 5),
        if (s == null)
          _detalle('Toca un superpoder para conocerlo')
        else
          _boton(
            _p.superpoder == s.id ? 'Dejar de llevarlo' : (_p.tieneSuper(s.id) ? 'Llevarlo' : 'Confirmar'),
            () => _confirmarSuper(s),
            precio: _p.tieneSuper(s.id) ? null : s.precio,
            moneda: Moneda.creditos,
            regalo: () => _p.adquirirSuper(s, gratis: true),
          ),
      ],
    );
  }

  Widget _tarjetaSuper(Superpoder s) {
    final sel = s.id == _spActual?.id, mio = _p.tieneSuper(s.id), lleva = _p.superpoder == s.id;
    return GestureDetector(
      key: Key('super_${s.id}'),
      onTap: () => setState(() {
        _sp = s;
        _aviso = '';
      }),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0x66101c26),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sel ? dorado : Colors.white24, width: sel ? 3 : 1.5),
        ),
        padding: const EdgeInsets.all(8),
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(child: Center(child: _iconoSuper(s, 50))),
                FittedBox(fit: BoxFit.scaleDown, child: Text(s.nombre, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: crema))),
                Text(s.efecto, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: Colors.white70)),
                Text('${s.dura.round()} segundos', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(s.color))),
                const SizedBox(height: 2),
                if (mio)
                  Text(
                    lleva ? 'Lo llevas' : 'Tuyo',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: lleva ? const Color(0xff7ad860) : Colors.white60),
                  )
                else
                  _precio(s.precio, Moneda.creditos),
              ],
            ),
            if (lleva) const Positioned(top: 0, right: 0, child: Icon(Icons.check_circle, size: 22, color: Color(0xff7ad860))),
          ],
        ),
      ),
    );
  }

  Widget _listaSupers() => CustomScrollView(
    key: const ValueKey('supers'),
    slivers: [
      const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(2, 8, 2, 6),
          child: Text(
            'Lleva un superpoder y úsalo con su botón: una sola vez por partida. En el camión no se puede usar. Se compran con créditos (los ganas cumpliendo objetivos).',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: crema),
          ),
        ),
      ),
      SliverGrid(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 160, mainAxisExtent: 156, crossAxisSpacing: 8, mainAxisSpacing: 8),
        delegate: SliverChildListDelegate([for (final s in superpoderes) _tarjetaSuper(s)]),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 16)),
    ],
  );

  // ---------------------------------------------------------------- Mascotas

  Mascota? get _petActual => _pet ?? mascotaDe(_p.mascota);

  void _confirmarPet(Mascota m) {
    if (_p.mascota == m.id) {
      _p.dejarMascota();
      _decir('${m.nombre} se queda en casa.');
      return;
    }
    final nuevo = !_p.tieneMascota(m.id);
    if (!_p.adquirirMascota(m)) {
      _decir(_falta(m.precio, Moneda.xp));
      return;
    }
    if (nuevo) widget.j.sonido.efecto('compra');
    _decir(nuevo ? '¡${m.nombre} es tu mascota!' : '¡${m.nombre} va contigo!');
  }

  Widget _vistaMascota() {
    final m = _petActual;
    return _marco(
      m == null ? const Center(child: Icon(Icons.pets, size: 60, color: Colors.white38)) : CustomPaint(size: Size.infinite, painter: _PintaMascota(m.id, reloj: _reloj)),
      [
        _titulo(m?.nombre ?? 'Tu mascota'),
        if (_aviso.isNotEmpty)
          _avisoTexto()
        else if (m != null) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_iconoPet(m), size: 15, color: _colorPet(m)),
              Flexible(
                child: Text(
                  ' ${m.habilidad}',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: _colorPet(m)),
                ),
              ),
            ],
          ),
          _detalle(m.detalle),
        ],
        const SizedBox(height: 5),
        if (m == null)
          _detalle('Toca una mascota para conocerla')
        else
          _boton(
            _p.mascota == m.id ? 'Dejar en casa' : (_p.tieneMascota(m.id) ? 'Llevar conmigo' : 'Confirmar'),
            () => _confirmarPet(m),
            precio: _p.tieneMascota(m.id) ? null : m.precio,
            moneda: Moneda.xp,
            regalo: () => _p.adquirirMascota(m, gratis: true),
          ),
      ],
    );
  }

  IconData _iconoPet(Mascota m) => m.revive ? Icons.local_fire_department : m.sana ? Icons.favorite : m.ataca ? Icons.flash_on : Icons.shield;
  Color _colorPet(Mascota m) => m.revive ? const Color(0xffff7a30) : m.sana ? const Color(0xffff6a80) : m.ataca ? const Color(0xffffc030) : const Color(0xff58c8ff);

  Widget _tarjetaMascota(Mascota m) {
    final sel = m.id == _petActual?.id, mio = _p.tieneMascota(m.id), conmigo = _p.mascota == m.id;
    return GestureDetector(
      key: Key('pet_${m.id}'),
      onTap: () => setState(() {
        _pet = m;
        _aviso = '';
      }),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0x66101c26),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sel ? dorado : Colors.white24, width: sel ? 3 : 1.5),
        ),
        padding: const EdgeInsets.all(8),
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _PintaMascota(m.id))),
                ),
                Text(m.nombre, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: crema)),
                Text(m.oficio, style: const TextStyle(fontSize: 11.5, color: Colors.white70)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_iconoPet(m), size: 15, color: _colorPet(m)),
                    Text(m.revive ? ' Revive' : m.sana ? ' Sana' : m.ataca ? ' Ataca' : ' Defiende', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 2),
                if (mio)
                  Text(
                    conmigo ? 'Va contigo' : 'Tuya',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: conmigo ? const Color(0xff7ad860) : Colors.white60),
                  )
                else
                  _precio(m.precio, Moneda.xp),
              ],
            ),
            if (conmigo) const Positioned(top: 0, right: 0, child: Icon(Icons.check_circle, size: 22, color: Color(0xff7ad860))),
          ],
        ),
      ),
    );
  }

  Widget _listaMascotas() => CustomScrollView(
    key: const ValueKey('mascotas'),
    slivers: [
      const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(2, 8, 2, 6),
          child: Text(
            'Tu mascota te acompaña en todas las misiones. Nadie la puede lastimar. Se compran con XP.',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: crema),
          ),
        ),
      ),
      SliverGrid(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 160, mainAxisExtent: 178, crossAxisSpacing: 8, mainAxisSpacing: 8),
        delegate: SliverChildListDelegate([for (final m in mascotas) _tarjetaMascota(m)]),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 16)),
    ],
  );

  /// Las pestañas de las secciones: todas a la vista, cada una con su ícono y su nombre.
  Widget _pestanas() => SizedBox(
    height: 36,
    child: Row(
      children: [
        for (final (k, (i, n)) in _secciones.indexed)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Material(
                color: _seccion == k ? dorado : const Color(0x66101c26),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: _seccion == k ? dorado : Colors.white24),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() {
                    _seccion = k;
                    _sel = null;
                    _pet = null;
                    _sp = null;
                    _aviso = '';
                  }),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          children: [
                            Icon(k == 2 && _p.nina ? Icons.shopping_bag : i, size: 16, color: _seccion == k ? Colors.black : Colors.white),
                            const SizedBox(width: 3),
                            Text(
                              n,
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: _seccion == k ? Colors.black : Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: FondoSelva(
      child: SafeArea(
        child: ListenableBuilder(
          listenable: _p,
          builder: (_, _) => Column(
            children: [
              Encabezado(
                widget.j,
                'Tienda',
                'tienda',
                extra: OutlinedButton.icon(
                  onPressed: _p.xp < xpCanje
                      ? null
                      : () {
                          _p.canjearXp();
                          widget.j.sonido.efecto('mango');
                        },
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text('$xpCanje XP → $mangosCanje mangos'),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (_, c) {
                    final lista = Column(
                      children: [
                        _pestanas(),
                        const SizedBox(height: 4),
                        Expanded(
                          child: _seccion == _mascotas
                              ? _listaMascotas()
                              : _seccion == _supers
                              ? _listaSupers()
                              : _articulos(),
                        ),
                      ],
                    );
                    final ancho = c.maxWidth > c.maxHeight;
                    final vista = _seccion == _mascotas
                        ? _vistaMascota()
                        : _seccion == _supers
                        ? _vistaSuper()
                        : _vista();
                    // La vista previa ocupa lo justo para el personaje; el resto es para la lista.
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
                      child: Flex(
                        direction: ancho ? Axis.horizontal : Axis.vertical,
                        children: [
                          if (ancho) SizedBox(width: (c.maxWidth * .23).clamp(165.0, 260.0), child: vista) else SizedBox(height: (c.maxHeight * .36).clamp(200.0, 330.0), child: vista),
                          const SizedBox(width: 10, height: 8),
                          Expanded(child: lista),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
