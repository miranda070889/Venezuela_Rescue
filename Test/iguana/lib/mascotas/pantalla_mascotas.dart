/// Pet Battle: se ven las mascotas, se reparten los puntos de cada una, se escogen sus poderes y se sale a pelear.
library;

import 'package:flutter/material.dart';

import 'elementos.dart';
import 'guardado.dart';
import 'mascotas.dart';
import 'pantalla_combate.dart';
import 'poderes.dart';
import 'vista.dart';

const _panel = Color(0xf0151c30), _borde = Color(0xff2ad4c8), _rosa = Color(0xffd92a7c), _verde = Color(0xff16a457);

Color _colorDe(Habilidad h) => switch (h) {
  Habilidad.vida => const Color(0xff4ad66d),
  Habilidad.poder => const Color(0xffff6a4a),
  Habilidad.defensa => const Color(0xff5aa8ff),
  Habilidad.agilidad => const Color(0xffffd23a),
  Habilidad.energia => const Color(0xffc07aff),
};

class PantallaMascotas extends StatefulWidget {
  const PantallaMascotas({super.key});
  @override
  State<PantallaMascotas> createState() => _PantallaMascotasState();
}

class _PantallaMascotasState extends State<PantallaMascotas> {
  final _guardado = GuardadoMascotas(), _disparador = Disparador();
  var _i = 0;

  /// En el panel se ven los poderes (si no, los puntos).
  var _verPoderes = false;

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

  /// Lleva o deja de llevar [p]. El básico va siempre y no se llevan más de [poderesEnPelea].
  void _alternar(Poder p) {
    final lleva = [..._guardado.poderesDe(_m)];
    if (p.basico) return;
    if (!lleva.remove(p)) {
      if (lleva.length >= poderesEnPelea) return;
      lleva.add(p);
    }
    final todos = poderesDe(_m);
    lleva.sort((a, b) => todos.indexOf(a) - todos.indexOf(b));
    setState(() => _guardado.ponerPoderes(_m, lleva));
  }

  /// A pelear contra la máquina con la mascota que se ve; el rival es otra, al azar.
  Future<void> _contraMaquina() async {
    final lleva = _guardado.poderesDe(_m);
    if (lleva.length != poderesEnPelea) {
      // Que vea lo que le falta escoger.
      setState(() => _verPoderes = true);
      return;
    }
    setState(() => _guardado.elegir(_m));
    final otras = [for (final m in mascotas) if (m != _m) m]..shuffle();
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PantallaCombate(mia: _m, reparto: _r, poderes: lleva, rival: otras.isEmpty ? _m : otras.first)));
  }

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xff0b0d14),
    child: DecoratedBox(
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
    final elegida = _guardado.elegida == _m.id;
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
                if (elegida)
                  const Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: Color(0xffffd83a), borderRadius: BorderRadius.all(Radius.circular(10))),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          child: Text('ELEGIDA', style: TextStyle(color: Color(0xff1a1400), fontSize: 11, fontWeight: FontWeight.w900)),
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
            Expanded(child: _Boton(const Key('mascota_poder'), 'VER PODER', const Color(0xff2c4fa8), _disparador.lanzar)),
            const SizedBox(width: 6),
            Expanded(child: _Boton(const Key('mascota_elegir'), elegida ? 'ELEGIDA' : 'ELEGIR', _verde, elegida ? null : () => setState(() => _guardado.elegir(_m)))),
            const SizedBox(width: 6),
            Expanded(child: _Boton(const Key('mascota_vs'), 'VS COM', _rosa, _contraMaquina)),
          ],
        ),
      ],
    );
  }

  Widget _derecha() {
    final r = _r, e = _m.elemento, lleva = _guardado.poderesDe(_m), faltan = poderesEnPelea - lleva.length;
    return DecoratedBox(
      decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
            Text(_m.detalle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xffd6dcf0), fontSize: 12, height: 1.2)),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: _verPoderes ? [for (final p in poderesDe(_m)) _filaPoder(p, lleva.contains(p), faltan > 0)] : [for (final h in Habilidad.values) _fila(h, r)],
              ),
            ),
            if (!_verPoderes)
              Text(
                'Vida ${r.vidaTotal}  ·  Crítico ${(r.critico * 100).round()} %  ·  Energía +${r.energiaPorTurno.toStringAsFixed(1)} por turno',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xffd6dcf0), fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: _verPoderes
                        ? Text(
                            faltan == 0 ? 'Llevas $poderesEnPelea poderes a la pelea' : (faltan == 1 ? 'Escoge 1 poder más' : 'Escoge $faltan poderes más'),
                            key: const Key('mascota_lleva'),
                            style: TextStyle(color: faltan == 0 ? Colors.white : const Color(0xffffd83a), fontSize: 13, fontWeight: FontWeight.w900),
                          )
                        : Text(
                            r.libres == 0 ? 'Repartiste los $puntosTotales puntos' : 'Te quedan ${r.libres} puntos por repartir',
                            key: const Key('mascota_libres'),
                            style: TextStyle(color: r.libres == 0 ? Colors.white : const Color(0xffffd83a), fontSize: 13, fontWeight: FontWeight.w900),
                          ),
                  ),
                ),
                TextButton(
                  key: const Key('mascota_defecto'),
                  onPressed: (_verPoderes ? _mismos(lleva, poderesPorDefecto(_m)) : r == _m.porDefecto)
                      ? null
                      : () => setState(() => _verPoderes ? _guardado.ponerPoderes(_m, poderesPorDefecto(_m)) : _guardado.ponerReparto(_m, _m.porDefecto)),
                  style: TextButton.styleFrom(foregroundColor: _borde, disabledForegroundColor: const Color(0xff8a93ad), visualDensity: VisualDensity.compact),
                  child: const Text('POR DEFECTO', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                ),
                FilledButton(
                  key: const Key('mascota_panel'),
                  onPressed: () => setState(() => _verPoderes = !_verPoderes),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xff2c4fa8), foregroundColor: Colors.white, visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 12)),
                  child: Text(_verPoderes ? 'PUNTOS' : 'PODERES', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static bool _mismos(List<Poder> a, List<Poder> b) => a.length == b.length && a.every(b.contains);

  /// Un poder de la mascota: se toca para llevarlo o dejarlo. [cabe]: todavía hay sitio para uno más.
  Widget _filaPoder(Poder p, bool lleva, bool cabe) {
    final color = p.elemento == null ? const Color(0xff9aa6c8) : Color(p.elemento!.color | 0xff000000);
    final clase = switch (p.clase) { Clase.ataque => 'Ataque', Clase.defensa => 'Defensa', Clase.apoyo => 'Apoyo' };
    final espera = p.unaVez ? ' · una vez' : (p.enfriamiento > 0 ? ' · espera ${p.enfriamiento}' : '');
    return Semantics(
      button: !p.basico,
      checked: lleva,
      label: '${p.nombre}. $clase, ${p.elemento?.nombre ?? 'sin elemento'}, cuesta ${p.costo} de energía$espera. ${p.detalle}${p.basico ? ' Va siempre.' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('poder_${p.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _alternar(p),
        child: Opacity(
          opacity: lleva || cabe ? 1 : .5,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: lleva ? Color.lerp(color, const Color(0xff0c1020), .78) : const Color(0xff10162a),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: lleva ? color : const Color(0xff2a3350), width: 1.6),
            ),
            child: Row(
              children: [
                Icon(p.basico ? Icons.lock : (lleva ? Icons.check_circle : Icons.radio_button_unchecked), size: 18, color: lleva ? color : const Color(0xff8a93ad)),
                const SizedBox(width: 8),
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(p.detalle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xffc3cae0), fontSize: 10.5, height: 1.15)),
                    ],
                  ),
                ),
                const Icon(Icons.bolt, size: 14, color: Color(0xffc07aff)),
                Text('${p.costo}', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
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
  const _Boton(Key key, this.texto, this.color, this.alTocar) : super(key: key);
  final String texto;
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
    child: FittedBox(child: Text(texto, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: .5))),
  );
}
