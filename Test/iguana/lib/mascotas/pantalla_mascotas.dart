/// Pet Battle: se ven las mascotas, se reparten los puntos de cada una, se escogen sus poderes y se sale a pelear.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import 'elementos.dart';
import 'en_linea.dart';
import 'guardado.dart';
import 'mascotas.dart';
import 'pantalla_combate.dart';
import 'poderes.dart';
import 'vista.dart';

const _panel_ = Color(0xf0151c30), _borde = Color(0xff2ad4c8), _rosa = Color(0xffd92a7c), _verde = Color(0xff16a457);

Color _colorDe(Habilidad h) => switch (h) {
  Habilidad.vida => const Color(0xff4ad66d),
  Habilidad.poder => const Color(0xffff6a4a),
  Habilidad.defensa => const Color(0xff5aa8ff),
  Habilidad.agilidad => const Color(0xffffd23a),
  Habilidad.energia => const Color(0xffc07aff),
};

/// Lo que muestra el panel de la derecha.
enum _Panel { puntos, poderes, combate }

class PantallaMascotas extends StatefulWidget {
  const PantallaMascotas({super.key, this.conexion, this.sonido = true});

  /// Para pelear en línea (null: no se puede).
  final ConexionMascotas? conexion;
  final bool sonido;
  @override
  State<PantallaMascotas> createState() => _PantallaMascotasState();
}

class _PantallaMascotasState extends State<PantallaMascotas> {
  final _guardado = GuardadoMascotas(), _disparador = Disparador();
  var _i = 0;

  var _panel = _Panel.puntos;

  Mascota get _m => mascotas[_i];
  Reparto get _r => _guardado.repartoDe(_m);

  @override
  void initState() {
    super.initState();
    _guardado.cargar().then((_) {
      if (mounted) setState(() => _i = mascotas.indexWhere((m) => m.id == _guardado.elegida).clamp(0, mascotas.length - 1));
    });
  }

  @override
  void dispose() {
    _disparador.dispose();
    super.dispose();
  }

  void _pasar(int d) => setState(() => _i = (_i + d) % mascotas.length);

  void _poner(Habilidad h, int valor) {
    final n = _r.con(h, valor);
    if (n != _r) setState(() => _guardado.ponerReparto(_m, n));
  }

  List<(Mascota, Reparto)> get _miEquipo => [for (final m in _guardado.equipo) (m, _guardado.repartoDe(m))];

  /// Si se pelea con la mascota que se ve, que sea la primera del equipo.
  void _ponerDelante() {
    if (_guardado.equipo.contains(_m)) return;
    _guardado.elegir(_m);
  }

  /// A pelear contra la máquina: el rival son otras, al azar.
  Future<void> _contraMaquina() async {
    setState(_ponerDelante);
    final mio = _miEquipo;
    final otras = [for (final m in mascotas) if (!mio.any((x) => x.$1 == m)) m]..shuffle();
    while (otras.length < mio.length) {
      otras.add(mascotas[otras.length % mascotas.length]);
    }
    final rival = [for (final m in otras.take(mio.length)) (m, m.porDefecto)];
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PantallaCombate(mio: mio, rival: rival, duracion: _guardado.duracion, sonido: widget.sonido)),
    );
  }

  /// A buscar a otra persona en la sala de 1 vs 1 o de 2 vs 2.
  Future<void> _enLinea() async {
    final con = widget.conexion;
    final avisar = ScaffoldMessenger.maybeOf(context);
    if (con == null || !con.disponible) {
      avisar?.showSnackBar(const SnackBar(content: Text('Sin conexión: por ahora solo se puede jugar contra la máquina.')));
      return;
    }
    setState(_ponerDelante);
    final mio = _miEquipo, porEquipo = mio.length, duracion = _guardado.duracion;
    final navegador = Navigator.of(context);
    var cerrado = false;
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (c) => _Buscando(porEquipo: porEquipo, alCancelar: () {
          cerrado = true;
          unawaited(con.cancelar());
          Navigator.of(c).pop();
        }),
      ),
    );
    RivalEnLinea? r;
    try {
      r = await con.buscar(porEquipo: porEquipo, datos: datosDe(mio, duracion));
    } catch (e) {
      debugPrint('Mascotas: $e');
    }
    if (cerrado) return;
    navegador.pop();
    if (r == null) {
      avisar?.showSnackBar(const SnackBar(content: Text('No se pudo buscar rival. Revisa la conexión e intenta otra vez.')));
      return;
    }
    final suyo = leerDatos(r.datos, porEquipo);
    if (suyo == null) {
      unawaited(r.canal.salir());
      avisar?.showSnackBar(const SnackBar(content: Text('El rival tiene otra versión del juego.')));
      return;
    }
    // Vale la duración más larga de las dos.
    final d = suyo.duracion.vida > duracion.vida ? suyo.duracion : duracion;
    await navegador.push(MaterialPageRoute<void>(builder: (_) => PantallaCombate(mio: mio, rival: suyo.equipo, duracion: d, enLinea: r, sonido: widget.sonido)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff0b0d14),
    body: DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(-.55, -.1),
          radius: 1.2,
          colors: [Color.lerp(const Color(0xff141a30), Color(_m.elemento.color | 0xff000000), .30)!, const Color(0xff10142a), const Color(0xff080a14)],
          stops: const [0, .55, 1],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 12, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 43, child: _izquierda(context)),
              const SizedBox(width: 12),
              Expanded(flex: 57, child: _derecha()),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _izquierda(BuildContext context) {
    final dos = _guardado.dosContraDos, puesto = _guardado.equipo.indexOf(_m), elegida = puesto >= 0;
    final marca = !elegida ? null : (dos ? (puesto == 0 ? '1ª DEL EQUIPO' : '2ª DEL EQUIPO') : 'ELEGIDA');
    final (textoElegir, alElegir) = !dos
        ? (elegida ? 'ELEGIDA' : 'ELEGIR', elegida ? null : () => setState(() => _guardado.elegir(_m)))
        : switch (puesto) {
            0 => ('1ª', null),
            1 => ('SALE 1ª', () => setState(() => _guardado.elegir(_m))),
            _ => ('AL EQUIPO', () => setState(() => _guardado.acompanar(_m))),
          };
    final modo = dos ? '2 VS 2' : '1 VS 1';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(tooltip: 'Volver', visualDensity: VisualDensity.compact, onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_back, color: Colors.white)),
            const Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text('ESCOGE TU MASCOTA', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: 1)),
              ),
            ),
          ],
        ),
        Expanded(
          child: Container(
            key: Key('mascota_${_m.id}'),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: elegida ? const Color(0xffffd83a) : _borde, width: 3),
              gradient: RadialGradient(
                center: const Alignment(0, .1),
                radius: .9,
                colors: [Color.lerp(const Color(0xff1c2440), Color(_m.elemento.color | 0xff000000), .45)!, const Color(0xff121830), const Color(0xff0a0d1a)],
                stops: const [0, .6, 1],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 30),
                  child: GestureDetector(
                    onTap: _disparador.lanzar,
                    child: VistaMascota(mascota: _m, disparador: _disparador, centro: .47, suelo: .95, llena: .86),
                  ),
                ),
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(padding: const EdgeInsets.all(8), child: _Chapa(_m.elemento)),
                ),
                if (marca != null)
                  Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: DecoratedBox(
                        decoration: const BoxDecoration(color: Color(0xffffd83a), borderRadius: BorderRadius.all(Radius.circular(10))),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          child: Text(marca, style: const TextStyle(color: Color(0xff1a1400), fontSize: 11, fontWeight: FontWeight.w900)),
                        ),
                      ),
                    ),
                  ),
                Align(alignment: Alignment.centerLeft, child: _Flecha(const Key('mascota_antes'), Icons.chevron_left, 'Mascota anterior', () => _pasar(-1))),
                Align(alignment: Alignment.centerRight, child: _Flecha(const Key('mascota_despues'), Icons.chevron_right, 'Mascota siguiente', () => _pasar(1))),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: double.infinity,
                    color: const Color(0xd9080a14),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: _m.nombre.toUpperCase(), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 1)),
                            TextSpan(text: '   ${_m.especie}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xffffc43a))),
                          ],
                        ),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(child: _Boton(const Key('mascota_elegir'), textoElegir, _verde, alElegir)),
            const SizedBox(width: 6),
            Expanded(child: _Boton(const Key('mascota_vs'), 'VS COM', _rosa, _contraMaquina, debajo: modo)),
            const SizedBox(width: 6),
            Expanded(child: _Boton(const Key('mascota_en_linea'), 'EN LÍNEA', const Color(0xff2c4fa8), _enLinea, debajo: modo)),
          ],
        ),
      ],
    );
  }

  Widget _derecha() {
    final r = _r, e = _m.elemento;
    final contenido = switch (_panel) {
      _Panel.puntos => [
        for (final h in Habilidad.values) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: _fila(h, r)),
        const SizedBox(height: 4),
        Text(
          'Vida ${(r.vidaTotal * _guardado.duracion.vida).round()}  ·  Crítico ${(r.critico * 100).round()} %  ·  Energía +${r.energiaPorTurno.toStringAsFixed(1)} por turno',
          style: const TextStyle(color: Color(0xffd6dcf0), fontSize: 11.5, fontWeight: FontWeight.w600),
        ),
      ],
      _Panel.poderes => [
        const Text('Los seis van a la pelea. Mantén apretado un poder en el combate para leerlo.', style: TextStyle(color: Color(0xffd6dcf0), fontSize: 11)),
        for (final p in poderesDe(_m)) Padding(padding: const EdgeInsets.only(top: 5), child: _filaPoder(p)),
      ],
      _Panel.combate => _combate(),
    };
    return DecoratedBox(
      decoration: BoxDecoration(color: _panel_, borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                for (final x in _Panel.values) ...[
                  if (x != _Panel.puntos) const SizedBox(width: 6),
                  Expanded(
                    child: _Pestana(
                      Key('mascota_panel_${x.name}'),
                      switch (x) { _Panel.puntos => 'PUNTOS', _Panel.poderes => 'PODERES', _Panel.combate => 'COMBATE' },
                      x == _panel,
                      () => setState(() => _panel = x),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            // Si no cabe todo (teléfonos bajos, letra grande), se desliza.
            Expanded(
              child: Scrollbar(
                child: SingleChildScrollView(
                  key: const Key('mascota_desliza'),
                  padding: const EdgeInsets.only(right: 6, bottom: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_panel != _Panel.combate) ...[
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            children: [
                              const Text('Le gana a ', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                              for (final o in e.leGanaA) Padding(padding: const EdgeInsets.only(right: 4), child: _Chapa(o)),
                              const Text('   Pierde contra ', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                              for (final o in e.pierdeContra) Padding(padding: const EdgeInsets.only(right: 4), child: _Chapa(o)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(_m.detalle, style: const TextStyle(color: Color(0xffd6dcf0), fontSize: 12, height: 1.2)),
                        const SizedBox(height: 4),
                      ],
                      ...contenido,
                    ],
                  ),
                ),
              ),
            ),
            if (_panel == _Panel.puntos)
              Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        r.libres == 0 ? 'Repartiste los $puntosTotales puntos' : 'Te quedan ${r.libres} puntos por repartir',
                        key: const Key('mascota_libres'),
                        style: TextStyle(color: r.libres == 0 ? Colors.white : const Color(0xffffd83a), fontSize: 13, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                  TextButton(
                    key: const Key('mascota_defecto'),
                    onPressed: r == _m.porDefecto ? null : () => setState(() => _guardado.ponerReparto(_m, _m.porDefecto)),
                    style: TextButton.styleFrom(foregroundColor: _borde, disabledForegroundColor: const Color(0xff8a93ad), visualDensity: VisualDensity.compact),
                    child: const Text('POR DEFECTO', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// Cómo se pelea: uno o dos por bando, y cuánta vida llevan.
  List<Widget> _combate() {
    final g = _guardado, equipo = g.equipo;
    Widget titulo(String t) => Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900)),
    );
    return [
      titulo('MODO'),
      Row(
        children: [
          Expanded(child: _Opcion(const Key('modo_1vs1'), '1 VS 1', 'Una mascota cada uno', !g.dosContraDos, () => setState(() => g.ponerDosContraDos(false)))),
          const SizedBox(width: 6),
          Expanded(child: _Opcion(const Key('modo_2vs2'), '2 VS 2', 'Dos cada uno; puedes cambiarlas', g.dosContraDos, () => setState(() => g.ponerDosContraDos(true)))),
        ],
      ),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          'Tu equipo: ${equipo.map((m) => m.nombre).join(' y ')}.${g.dosContraDos ? ' Cambia la 2ª con «AL EQUIPO» en cada mascota.' : ''}',
          key: const Key('mascota_equipo'),
          style: const TextStyle(color: Color(0xffd6dcf0), fontSize: 11.5),
        ),
      ),
      titulo('VIDA EN EL COMBATE'),
      Row(
        children: [
          for (final d in Duracion.values) ...[
            if (d != Duracion.normal) const SizedBox(width: 6),
            Expanded(
              child: _Opcion(Key('duracion_${d.name}'), d.nombre, '×${d.vida == d.vida.roundToDouble() ? d.vida.round() : d.vida} vida', g.duracion == d, () => setState(() => g.ponerDuracion(d))),
            ),
          ],
        ],
      ),
      const Padding(
        padding: EdgeInsets.only(top: 4),
        child: Text(
          'Más vida, combates más largos. En línea vale la más larga de los dos jugadores, y cada uno tiene 40 segundos por turno.',
          style: TextStyle(color: Color(0xffd6dcf0), fontSize: 11.5),
        ),
      ),
    ];
  }

  /// Un poder de la mascota, para leerlo.
  Widget _filaPoder(Poder p) {
    final color = p.elemento == null ? const Color(0xff9aa6c8) : Color(p.elemento!.color | 0xff000000);
    final clase = switch (p.clase) { Clase.ataque => 'Ataque', Clase.defensa => 'Defensa', Clase.apoyo => 'Apoyo' };
    final espera = p.unaVez ? ' · una vez' : (p.enfriamiento > 0 ? ' · espera ${p.enfriamiento}' : '');
    return Semantics(
      container: true,
      label: '${p.nombre}. $clase, ${p.elemento?.nombre ?? 'sin elemento'}, cuesta ${p.costo} de energía$espera. ${p.detalle}',
      excludeSemantics: true,
      child: Container(
        key: Key('poder_${p.id}'),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: Color.lerp(color, const Color(0xff0c1020), .8), borderRadius: BorderRadius.circular(10), border: Border.all(color: color, width: 1.6)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: p.nombre.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w900)),
                        TextSpan(text: '  $clase · ${p.elemento?.nombre ?? 'Sin elemento'}$espera', style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  Text(p.detalle, style: const TextStyle(color: Color(0xffc3cae0), fontSize: 10.5, height: 1.15)),
                ],
              ),
            ),
            const Icon(Icons.bolt, size: 14, color: Color(0xffc07aff)),
            Text('${p.costo}', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }

  Widget _fila(Habilidad h, Reparto r) {
    final v = r.de(h), color = _colorDe(h);
    return Semantics(
      container: true,
      label: '${h.nombre}: $v. ${h.detalle}',
      child: Row(
        children: [
          SizedBox(
            width: 118,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(h.nombre.toUpperCase(), style: TextStyle(color: color, fontSize: 13, height: 1.1, fontWeight: FontWeight.w900)),
                Text(h.detalle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xffc3cae0), fontSize: 9.5, height: 1.1)),
              ],
            ),
          ),
          _Paso(Key('hab_${h.name}_menos'), Icons.remove, 'Menos ${h.nombre}', v > minimoHabilidad ? () => _poner(h, v - 1) : null),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 7,
                activeTrackColor: color,
                inactiveTrackColor: const Color(0xff2a3350),
                thumbColor: Colors.white,
                overlayShape: SliderComponentShape.noOverlay,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Slider(
                  key: Key('hab_${h.name}'),
                  min: minimoHabilidad.toDouble(),
                  max: maximoHabilidad.toDouble(),
                  value: v.toDouble(),
                  semanticFormatterCallback: (x) => '${x.round()}',
                  onChanged: (x) => _poner(h, x.round()),
                ),
              ),
            ),
          ),
          _Paso(Key('hab_${h.name}_mas'), Icons.add, 'Más ${h.nombre}', v < maximoHabilidad && r.libres > 0 ? () => _poner(h, v + 1) : null),
          SizedBox(
            width: 38,
            child: Text('$v', key: Key('hab_${h.name}_valor'), textAlign: TextAlign.right, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

/// El nombre de un elemento sobre su color.
class _Chapa extends StatelessWidget {
  const _Chapa(this.e);
  final Elemento e;

  @override
  Widget build(BuildContext context) {
    final k = Color(e.color | 0xff000000);
    return DecoratedBox(
      decoration: BoxDecoration(color: Color.lerp(k, Colors.black, .62), borderRadius: BorderRadius.circular(10), border: Border.all(color: k, width: 1.5)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(e.nombre, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
      ),
    );
  }
}

class _Flecha extends StatelessWidget {
  const _Flecha(Key key, this.icono, this.dice, this.alTocar) : super(key: key);
  final IconData icono;
  final String dice;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: dice,
    onPressed: alTocar,
    iconSize: 34,
    style: IconButton.styleFrom(backgroundColor: const Color(0x99080a14), foregroundColor: Colors.white),
    icon: Icon(icono),
  );
}

class _Paso extends StatelessWidget {
  const _Paso(Key key, this.icono, this.dice, this.alTocar) : super(key: key);
  final IconData icono;
  final String dice;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: dice,
    onPressed: alTocar,
    iconSize: 20,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints(minWidth: 44, minHeight: 36),
    style: IconButton.styleFrom(
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor: const Color(0xff26304e),
      foregroundColor: Colors.white,
      disabledBackgroundColor: const Color(0xff1a2036),
      disabledForegroundColor: const Color(0xff5a6480),
    ),
    icon: Icon(icono),
  );
}

class _Boton extends StatelessWidget {
  const _Boton(Key key, this.texto, this.color, this.alTocar, {this.debajo}) : super(key: key);
  final String texto;

  /// Una línea chica debajo (el modo).
  final String? debajo;
  final Color color;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: alTocar,
    style: FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: Colors.white,
      disabledBackgroundColor: Color.lerp(color, const Color(0xff10141f), .6),
      disabledForegroundColor: Colors.white,
      minimumSize: const Size(0, 42),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: FittedBox(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(texto, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: .5)),
          if (debajo != null) Text(debajo!, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xffe6eaff))),
        ],
      ),
    ),
  );
}

class _Pestana extends StatelessWidget {
  const _Pestana(Key key, this.texto, this.activa, this.alTocar) : super(key: key);
  final String texto;
  final bool activa;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: activa,
    child: FilledButton(
      onPressed: alTocar,
      style: FilledButton.styleFrom(
        backgroundColor: activa ? const Color(0xff2c4fa8) : const Color(0xff1a2036),
        foregroundColor: Colors.white,
        visualDensity: VisualDensity.compact,
        minimumSize: const Size(0, 34),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        side: BorderSide(color: activa ? _borde : const Color(0xff2a3350)),
      ),
      child: FittedBox(child: Text(texto, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12))),
    ),
  );
}

/// Una opción que se marca (de un grupo donde va solo una).
class _Opcion extends StatelessWidget {
  const _Opcion(Key key, this.texto, this.detalle, this.marcada, this.alTocar) : super(key: key);
  final String texto, detalle;
  final bool marcada;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: marcada,
    label: '$texto. $detalle',
    excludeSemantics: true,
    child: GestureDetector(
      onTap: alTocar,
      child: Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: marcada ? const Color(0xff1c3a5a) : const Color(0xff10162a),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: marcada ? _borde : const Color(0xff2a3350), width: 1.8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(texto, style: TextStyle(color: marcada ? Colors.white : const Color(0xffc3cae0), fontSize: 14, fontWeight: FontWeight.w900)),
            Text(detalle, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xffa8b2cc), fontSize: 10, height: 1.1)),
          ],
        ),
      ),
    ),
  );
}

/// Mientras se busca rival en línea.
class _Buscando extends StatelessWidget {
  const _Buscando({required this.porEquipo, required this.alCancelar});
  final int porEquipo;
  final VoidCallback alCancelar;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (hecho, _) {
      if (!hecho) alCancelar();
    },
    child: AlertDialog(
      backgroundColor: const Color(0xff151c30),
      title: Text('Buscando rival · ${porEquipo == 2 ? '2 VS 2' : '1 VS 1'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
      content: const Row(
        children: [
          SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
          SizedBox(width: 16),
          Expanded(child: Text('Espera a que entre otra persona a la misma sala.', style: TextStyle(color: Color(0xffd6dcf0)))),
        ],
      ),
      actions: [TextButton(key: const Key('buscar_cancelar'), onPressed: alCancelar, child: const Text('CANCELAR'))],
    ),
  );
}
