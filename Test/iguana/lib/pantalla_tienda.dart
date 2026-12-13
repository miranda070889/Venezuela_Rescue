import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_personajes.dart';
import 'arte_mascotas.dart';
import 'catalogo.dart';
import 'fondo_selva.dart';
import 'main.dart';
import 'mascotas.dart';
import 'pantalla_menu.dart';
import 'poderes.dart';
import 'progreso.dart';

/// Cuánto hay que dejar presionado Confirmar para el truco de pruebas.
const _truco = Duration(seconds: 5);

/// Distancia que ocupa el alcance más largo en la vista previa de los poderes.
const _anchoVista = 300.0;

const _violeta = Color(0xffc070ff);

/// Parte del héroe que se ve en la tarjeta de cada artículo.
Rect _encuadre(Ranura r) => switch (r) {
  Ranura.cabeza => const Rect.fromLTRB(-48, -184, 62, -84),
  Ranura.cuello => const Rect.fromLTRB(-58, -128, 42, -58),
  Ranura.bolso => const Rect.fromLTRB(-56, -112, 40, -28),
  Ranura.pies => const Rect.fromLTRB(-30, -38, 46, 14),
  Ranura.camisa => const Rect.fromLTRB(-44, -108, 56, -40),
  Ranura.pantalon => const Rect.fromLTRB(-42, -62, 46, 14),
  _ => const Rect.fromLTRB(-58, -182, 74, 14),
};

/// Dibuja al héroe, o una parte de él, dentro del espacio que haya.
class _PintaHeroe extends CustomPainter {
  _PintaHeroe(this.atuendo, this.zona, {this.reloj, this.poder}) : super(repaint: reloj);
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
        for (var l = 0; l < p.lineas; l++) {
          canvas
            ..save()
            // El alcance se ve a escala: el más largo llega al borde.
            ..translate(70 + v * p.velocidad * _anchoVista / largo, -69 + (l - (p.lineas - 1) / 2) * 44);
          dibujarDisparo(canvas, p.elemento, t);
          canvas.restore();
        }
      }
    }
    dibujarHeroe(Pincel(canvas, 1), fase: .5, correr: 0, suelo: true, vy: 0, apunta: 0, t: t, atuendo: atuendo, fogonazo: fogonazo);
  }

  @override
  bool shouldRepaint(_PintaHeroe o) => o.atuendo != atuendo || o.poder != poder || o.zona != zona;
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
    final e = min(size.width / 300, size.height / 110);
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2, size.height / 2)
      ..scale(e * (p.rafaga == 1 ? 1.4 : 1));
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

  /// 0 ropa, 1 accesorios, 2 power, 3 mejoras, 4 mascotas.
  int _seccion = 0;
  Articulo? _sel;

  /// La mascota que se está viendo en la sección Mascotas.
  Mascota? _pet;
  Timer? _espera;
  bool _regalado = false;

  Progreso get _p => widget.j.progreso;

  @override
  void dispose() {
    _espera?.cancel();
    _borra?.cancel();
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

  // Truco de pruebas: dejar presionado Confirmar.
  void _presiona(Articulo a) {
    _regalado = false;
    _espera?.cancel();
    if (!modoPruebas || _p.tiene(a)) return;
    _espera = Timer(_truco, () {
      _regalado = true;
      _p.adquirir(a, gratis: true);
      widget.j.sonido.efecto('compra');
      _decir('¡Es tuyo! (prueba)');
    });
  }

  void _confirmar(Articulo a) {
    _espera?.cancel();
    // Ya se entregó mientras estaba presionado: soltar no hace nada más.
    if (_regalado) {
      _regalado = false;
      return;
    }
    if (llevaPuesto(_p.puesto, a)) {
      if (a.precio > 0) _p.quitar(a);
      return;
    }
    final nuevo = !_p.tiene(a);
    if (!_p.adquirir(a)) {
      _decir('Te faltan ${a.precio - _p.mangos} mangos. ¡Sigue jugando!');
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
    final atuendo = vestir(a == null ? _p.puesto : ponerse(_p.puesto, a), nina: _p.nina);
    final poder = a?.poder;
    if (poder != null) atuendo.elemento = poder.elemento;
    return Container(
      decoration: BoxDecoration(color: const Color(0x66060d12), borderRadius: BorderRadius.circular(16)),
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Expanded(
            child: CustomPaint(
              size: Size.infinite,
              painter: _PintaHeroe(
                atuendo,
                poder == null ? const Rect.fromLTRB(-76, -190, 82, 26) : const Rect.fromLTRB(-60, -190, _anchoVista + 70, 26),
                reloj: _reloj,
                poder: poder,
              ),
            ),
          ),
          Text(
            a?.nombre ?? (_p.nombre.isEmpty ? 'Tu personaje' : _p.nombre),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: crema),
          ),
          if (a != null && a.premium) Padding(padding: const EdgeInsets.only(top: 2), child: _etiquetaPremium()),
          if (_aviso.isNotEmpty)
            Text(
              _aviso,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xff8ce8ff)),
            )
          else if (poder != null)
            _datos(poder),
          const SizedBox(height: 6),
          if (a == null) const Text('Toca algo para probártelo', style: TextStyle(color: Colors.white70)) else _botonConfirmar(a),
        ],
      ),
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
    '${p.rafaga == 1 ? '1 disparo' : '${p.rafaga} disparos seguidos'} · ${p.lineas == 1 ? 'una línea' : 'doble línea'}',
    textAlign: TextAlign.center,
    style: const TextStyle(fontSize: 12.5, height: 1.3, color: Colors.white70),
  );

  Widget _botonConfirmar(Articulo a) {
    final mio = _p.tiene(a), puesto = llevaPuesto(_p.puesto, a);
    return Listener(
      onPointerDown: (_) => _presiona(a),
      onPointerUp: (_) => _espera?.cancel(),
      onPointerCancel: (_) => _espera?.cancel(),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          key: const Key('confirmar'),
          style: estiloDorado,
          onPressed: () => _confirmar(a),
          child: FittedBox(
            child: Row(
              children: [
                Text(puesto ? (a.precio > 0 ? 'Quitar' : 'En uso') : 'Confirmar'),
                if (!mio) ...[const SizedBox(width: 10), const IconoMango(24), Text(' ${a.precio}')],
              ],
            ),
          ),
        ),
      ),
    );
  }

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
        padding: const EdgeInsets.all(6),
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: a.poder != null ? _PintaPoder(a.poder!) : _PintaHeroe(vestir(a.precio == 0 ? const {} : {a.ranura: a.id}, nina: _p.nina), _encuadre(a.ranura)),
                    ),
                  ),
                ),
                Text(
                  a.nombre,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, height: 1.1, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                if (mio)
                  Text(
                    puesto ? 'En uso' : 'Tuyo',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: puesto ? const Color(0xff7ad860) : Colors.white60),
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const IconoMango(17),
                      Text(
                        ' ${a.precio}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: crema),
                      ),
                    ],
                  ),
              ],
            ),
            if (a.premium) Positioned(top: 0, left: 0, child: _etiquetaPremium(8.5)),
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
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
              child: Text(
                g,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: crema),
              ),
            ),
          ),
          SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 130, mainAxisExtent: 148, crossAxisSpacing: 8, mainAxisSpacing: 8),
            delegate: SliverChildListDelegate([for (final a in l) _tarjeta(a)]),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
    );
  }

  // ---------------------------------------------------------------- Mascotas

  Mascota? get _petActual => _pet ?? mascotaDe(_p.mascota);

  // Truco de pruebas: dejar presionado Confirmar.
  void _presionaPet(Mascota m) {
    _regalado = false;
    _espera?.cancel();
    if (!modoPruebas || _p.tieneMascota(m.id)) return;
    _espera = Timer(_truco, () {
      _regalado = true;
      _p.adquirirMascota(m, gratis: true);
      widget.j.sonido.efecto('compra');
      _decir('¡${m.nombre} es tu mascota! (prueba)');
    });
  }

  void _confirmarPet(Mascota m) {
    _espera?.cancel();
    if (_regalado) {
      _regalado = false;
      return;
    }
    if (_p.mascota == m.id) {
      _p.dejarMascota();
      _decir('${m.nombre} se queda en casa.');
      return;
    }
    final nuevo = !_p.tieneMascota(m.id);
    if (!_p.adquirirMascota(m)) {
      _decir('Te faltan ${m.precio - _p.mangos} mangos. ¡Sigue jugando!');
      return;
    }
    if (nuevo) widget.j.sonido.efecto('compra');
    _decir(nuevo ? '¡${m.nombre} es tu mascota!' : '¡${m.nombre} va contigo!');
  }

  Widget _vistaMascota() {
    final m = _petActual;
    return Container(
      decoration: BoxDecoration(color: const Color(0x66060d12), borderRadius: BorderRadius.circular(16)),
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Expanded(
            child: m == null
                ? const Center(child: Icon(Icons.pets, size: 72, color: Colors.white38))
                : CustomPaint(size: Size.infinite, painter: _PintaMascota(m.id, reloj: _reloj)),
          ),
          Text(
            m?.nombre ?? 'Tu mascota',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: crema),
          ),
          if (_aviso.isNotEmpty)
            Text(
              _aviso,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xff8ce8ff)),
            )
          else if (m != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(m.ataca ? Icons.flash_on : Icons.shield, size: 18, color: m.ataca ? const Color(0xffffc030) : const Color(0xff58c8ff)),
                Flexible(
                  child: Text(
                    ' ${m.habilidad}',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: m.ataca ? const Color(0xffffc030) : const Color(0xff58c8ff)),
                  ),
                ),
              ],
            ),
            Text(
              m.detalle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, height: 1.25, color: Colors.white70),
            ),
          ],
          const SizedBox(height: 6),
          if (m == null)
            const Text('Toca una mascota para conocerla', style: TextStyle(color: Colors.white70))
          else
            Listener(
              onPointerDown: (_) => _presionaPet(m),
              onPointerUp: (_) => _espera?.cancel(),
              onPointerCancel: (_) => _espera?.cancel(),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('confirmar'),
                  style: estiloDorado,
                  onPressed: () => _confirmarPet(m),
                  child: FittedBox(
                    child: Row(
                      children: [
                        Text(_p.mascota == m.id ? 'Dejar en casa' : (_p.tieneMascota(m.id) ? 'Llevar conmigo' : 'Confirmar')),
                        if (!_p.tieneMascota(m.id)) ...[const SizedBox(width: 10), const IconoMango(24), Text(' ${m.precio}')],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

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
                Text(m.nombre, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: crema)),
                Text(m.oficio, style: const TextStyle(fontSize: 12.5, color: Colors.white70)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(m.ataca ? Icons.flash_on : Icons.shield, size: 15, color: m.ataca ? const Color(0xffffc030) : const Color(0xff58c8ff)),
                    Text(m.ataca ? ' Ataca' : ' Defiende', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 2),
                if (mio)
                  Text(
                    conmigo ? 'Va contigo' : 'Tuya',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: conmigo ? const Color(0xff7ad860) : Colors.white60),
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const IconoMango(17),
                      Text(
                        ' ${m.precio}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: crema),
                      ),
                    ],
                  ),
              ],
            ),
            if (conmigo) const Positioned(top: 0, right: 0, child: Icon(Icons.check_circle, size: 22, color: Color(0xff7ad860))),
          ],
        ),
      ),
    );
  }

  Widget _mascotas() => CustomScrollView(
    key: const ValueKey('mascotas'),
    slivers: [
      const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(4, 10, 4, 6),
          child: Text(
            'Tu mascota te acompaña en todas las misiones. Nadie la puede lastimar.',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: crema),
          ),
        ),
      ),
      SliverGrid(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisExtent: 216, crossAxisSpacing: 10, mainAxisSpacing: 10),
        delegate: SliverChildListDelegate([for (final m in mascotas) _tarjetaMascota(m)]),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 16)),
    ],
  );

  /// Lo que se compra con los créditos ganados al completar objetivos.
  Widget _mejoras() => ListView(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
        child: Row(
          children: [
            const Icon(Icons.toll, color: crema),
            Text(' ${_p.bombillos} ${_p.bombillos == 1 ? 'crédito' : 'créditos'}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Cada objetivo completado te da 1 crédito, y completarlos todos, 4 más.', style: TextStyle(color: Colors.white70)),
            ),
          ],
        ),
      ),
      for (final m in mejoras)
        ListTile(
          leading: Icon(m.icono, size: 32, color: const Color(0xff58c8ff)),
          title: Text(m.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(m.detalle),
          trailing: _p.compras.contains(m.id)
              ? const Icon(Icons.check_circle, color: Color(0xff7ad860))
              : FilledButton.icon(
                  onPressed: _p.bombillos < m.precio ? null : () => _p.comprar(m),
                  icon: const Icon(Icons.toll, size: 18),
                  label: Text('${m.precio}'),
                ),
        ),
    ],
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
                        SizedBox(
                          height: 46,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              for (final (k, (i, n)) in [
                                (Icons.checkroom, 'Ropa'),
                                (_p.nina ? Icons.shopping_bag : Icons.backpack, 'Accesorios'),
                                (Icons.bolt, 'Power'),
                                (Icons.lightbulb, 'Mejoras'),
                                (Icons.pets, 'Mascotas'),
                              ].indexed)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    avatar: Icon(i, size: 18, color: _seccion == k ? Colors.black : Colors.white),
                                    showCheckmark: false,
                                    label: Text(n),
                                    selected: _seccion == k,
                                    selectedColor: dorado,
                                    labelStyle: TextStyle(fontWeight: FontWeight.w900, color: _seccion == k ? Colors.black : Colors.white),
                                    onSelected: (_) => setState(() {
                                      _seccion = k;
                                      _sel = null;
                                      _pet = null;
                                      _aviso = '';
                                    }),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: _seccion == 3
                              ? _mejoras()
                              : _seccion == 4
                              ? _mascotas()
                              : _articulos(),
                        ),
                      ],
                    );
                    final ancho = c.maxWidth > c.maxHeight;
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: Flex(
                        direction: ancho ? Axis.horizontal : Axis.vertical,
                        children: [
                          Expanded(flex: ancho ? 34 : 40, child: _seccion == 4 ? _vistaMascota() : _vista()),
                          const SizedBox(width: 12, height: 8),
                          Expanded(flex: ancho ? 66 : 60, child: lista),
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
