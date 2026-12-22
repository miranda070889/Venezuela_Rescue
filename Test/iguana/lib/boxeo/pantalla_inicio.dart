/// Lo primero de la app: escoger entre el boxeo, la pelea callejera y lo demás que traiga la app.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import 'conexion.dart';
import 'fondo_arena.dart';
import 'modalidad.dart';
import 'pantalla_boxeo.dart';
import 'pintor_boxeo.dart';

/// Otra manera de jugar que no es del boxeo: la pone quien arma la app, con su portada y su pantalla.
class ModoExtra {
  const ModoExtra({required this.id, required this.nombre, required this.lema, required this.reglas, required this.color, required this.portada, required this.abrir});
  final String id, nombre, lema, reglas;
  final Color color;
  final WidgetBuilder portada;
  final Future<void> Function(BuildContext) abrir;
}

class PantallaInicio extends StatefulWidget {
  const PantallaInicio({super.key, this.conexion, this.sonido = true, this.extras = const []});
  final ConexionBoxeo? conexion;
  final bool sonido;
  final List<ModoExtra> extras;
  @override
  State<PantallaInicio> createState() => _PantallaInicioState();
}

class _PantallaInicioState extends State<PantallaInicio> {
  /// La que se tocó: mientras se arman sus boxeadores se ve marcada y con el círculo girando.
  Modalidad? _abriendo;
  var _enExtra = false;

  Future<void> _abrir(Modalidad m) async {
    if (_abriendo != null) return;
    setState(() => _abriendo = m);
    List<PintorBoxeo>? retratos;
    try {
      retratos = await PantallaBoxeoState.prepararRetratos(m);
    } catch (e) {
      // La otra pantalla lo vuelve a intentar.
      debugPrint('Boxeo: $e');
    }
    if (!mounted) {
      for (final p in retratos ?? const <PintorBoxeo>[]) {
        p.soltar();
      }
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PantallaBoxeo(modalidad: m, conexion: widget.conexion, sonido: widget.sonido, retratos: retratos)));
    if (mounted) setState(() => _abriendo = null);
  }

  Future<void> _abrirExtra(ModoExtra e) async {
    if (_abriendo != null || _enExtra) return;
    _enExtra = true;
    await e.abrir(context);
    _enExtra = false;
  }

  Widget _tarjeta(Modalidad m) => _Tarjeta(
    key: Key('modo_${m.name}'),
    nombre: m.nombre,
    lema: m.lema,
    reglas: m.reglas,
    color: m.valeTodo ? const Color(0xffe8641a) : const Color(0xffd2262b),
    // La dibuja herramientas/portadas_inicio_test.dart.
    portada: Image.asset('assets/boxeo/portada_${m.name}.webp', fit: BoxFit.cover, alignment: const Alignment(0, -.5)),
    abriendo: _abriendo == m,
    apagada: _abriendo != null && _abriendo != m,
    alTocar: () => unawaited(_abrir(m)),
  );

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xff0b0d14),
    child: FondoArena(
      modalidad: Modalidad.boxeo,
      child: SafeArea(
        child: Stack(children: [Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            children: [
              // Con más de dos maneras de jugar, el logo sube y las tarjetas van en fila.
              if (widget.extras.isNotEmpty) const SizedBox(height: 62, child: _Marca(acostada: true)),
              if (widget.extras.isNotEmpty) const SizedBox(height: 8),
              Expanded(
                child: Row(
                  children: [
                    for (final m in Modalidad.values) ...[
                      if (m.index > 0) widget.extras.isEmpty ? const Expanded(flex: 30, child: _Marca()) : const SizedBox(width: 12),
                      Expanded(flex: 35, child: _tarjeta(m)),
                    ],
                    for (final e in widget.extras) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 35,
                        child: _Tarjeta(
                          key: Key('modo_${e.id}'),
                          nombre: e.nombre,
                          lema: e.lema,
                          reglas: e.reglas,
                          color: e.color,
                          portada: Builder(builder: e.portada),
                          apagada: _abriendo != null,
                          alTocar: () => unawaited(_abrirExtra(e)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        Align(
          // Con tres tarjetas no queda hueco abajo: va arriba, en la esquina.
          alignment: widget.extras.isEmpty ? Alignment.bottomCenter : Alignment.topRight,
          child: IconButton(tooltip: 'Créditos de los sonidos', onPressed: () => _creditos(context), icon: const Icon(Icons.info, color: Colors.white)),
        ),
        ]),
      ),
    ),
  );
}

void _creditos(BuildContext context) => showDialog<void>(
  context: context,
  builder: (x) => AlertDialog(
    title: const Text('Créditos de los sonidos'),
    content: const SingleChildScrollView(
      child: Text(
        'Golpes: «Punch Flesh», «Punch Gut» y «Punch Damage», de Gravity Sound, y «Punch», de Bob Smaude. Licencia CC BY 4.0 (creativecommons.org/licenses/by/4.0). Se recortaron, filtraron y mezclaron.\n\n'
        'Campana: IOII-IOIO-IIOI (CC0). Público: starlite, stephan y thore (dominio público).\n\nTodo viene de Wikimedia Commons. La música y los sonidos de los objetos son propios.',
      ),
    ),
    actions: [TextButton(onPressed: () => Navigator.pop(x), child: const Text('Cerrar'))],
  ),
);

/// El logo, en medio de las dos tarjetas.
class _Marca extends StatelessWidget {
  const _Marca({this.acostada = false});

  /// El logo y la pregunta uno al lado del otro, para la franja de arriba.
  final bool acostada;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10),
    child: Flex(
      direction: acostada ? Axis.horizontal : Axis.vertical,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(child: Image.asset('assets/boxeo/logo.webp', semanticLabel: 'Total Boxing', filterQuality: FilterQuality.medium)),
        const SizedBox(height: 10, width: 14),
        DecoratedBox(
          decoration: BoxDecoration(color: const Color(0xe6151c30), borderRadius: BorderRadius.circular(20)),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            child: FittedBox(
              child: Text('¿Cómo quieres pelear?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({super.key, required this.nombre, required this.lema, required this.reglas, required this.color, required this.portada, required this.alTocar, this.abriendo = false, this.apagada = false});
  final String nombre, lema, reglas;
  final Color color;
  final Widget portada;

  /// Se tocó y está cargando; o se tocó la otra.
  final bool abriendo, apagada;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final color = abriendo ? const Color(0xffffd83a) : this.color;
    return Semantics(
      button: true,
      label: '$nombre: $reglas${abriendo ? '. Cargando' : ''}',
      liveRegion: abriendo,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: alTocar,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: const Color(0xff10141f), boxShadow: [BoxShadow(color: color.withValues(alpha: abriendo ? .75 : 0), blurRadius: 22, spreadRadius: 2)]),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: apagada ? const Color(0x99080a12) : const Color(0x00080a12),
            border: Border.all(color: color, width: abriendo ? 6 : 3),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              portada,
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [.35, .72, 1], colors: [Color(0x00000000), Color(0xd0080a12), Color(0xf5080a12)]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        nombre.toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontSize: 36, height: 1.1, fontWeight: FontWeight.w900, letterSpacing: 1.5, shadows: [Shadow(blurRadius: 10)]),
                      ),
                    ),
                    Text(lema, style: const TextStyle(color: Color(0xffffc43a), fontSize: 16, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 2),
                    Text(reglas, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              if (abriendo)
                const Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: Color(0xcc080a12), shape: BoxShape.circle),
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(width: 44, height: 44, child: CircularProgressIndicator(strokeWidth: 5, color: Color(0xffffd83a))),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
