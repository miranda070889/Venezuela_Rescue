/// Lo primero de la app: escoger entre el boxeo, la pelea callejera y el Rally.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import 'conexion.dart';
import 'fondo_arena.dart';
import 'modalidad.dart';
import 'pantalla_boxeo.dart';
import 'pintor_boxeo.dart';
import 'version.dart';

class PantallaInicio extends StatefulWidget {
  const PantallaInicio({super.key, this.conexion, this.rally, this.sonido = true});
  final ConexionBoxeo? conexion;

  /// La pantalla del Rally: la pone quien arma la app, para que esta carpeta no dependa de otro juego.
  final WidgetBuilder? rally;
  final bool sonido;
  @override
  State<PantallaInicio> createState() => _PantallaInicioState();
}

class _PantallaInicioState extends State<PantallaInicio> {
  /// La que se tocó: mientras se arman sus boxeadores se ve marcada y con el círculo girando.
  _Modo? _abriendo;

  Future<void> _abrir(_Modo cual) async {
    if (_abriendo != null) return;
    if (cual == _Modo.rally) {
      if (widget.rally case final r?) await Navigator.of(context).push(MaterialPageRoute<void>(builder: r));
      return;
    }
    setState(() => _abriendo = cual);
    final m = cual.m;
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
              Expanded(
                child: Row(
                  children: [
                    const Expanded(flex: 25, child: _Marca()),
                    for (final m in _Modo.values) ...[
                      if (m.index > 0) const SizedBox(width: 12),
                      Expanded(
                        flex: 25,
                        child: _Tarjeta(
                          key: Key('modo_${m.name}'),
                          m: m,
                          abriendo: _abriendo == m,
                          apagada: _abriendo != null && _abriendo != m,
                          alTocar: () => unawaited(_abrir(m)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        // Debajo del logo.
        Align(
          alignment: Alignment.bottomLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: 34),
              const Text('Total Boxing v$versionApp', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700, shadows: [Shadow(blurRadius: 6), Shadow(blurRadius: 2)])),
              IconButton(tooltip: 'Créditos de los sonidos', visualDensity: VisualDensity.compact, iconSize: 20, onPressed: () => _creditos(context), icon: const Icon(Icons.info, color: Colors.white)),
            ],
          ),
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

/// El logo, al lado de las tarjetas.
class _Marca extends StatelessWidget {
  const _Marca();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 14),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(child: Image.asset('assets/boxeo/logo.webp', semanticLabel: 'Total Boxing', filterQuality: FilterQuality.medium)),
        const SizedBox(height: 10),
        DecoratedBox(
          decoration: BoxDecoration(color: const Color(0xe6151c30), borderRadius: BorderRadius.circular(20)),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            child: FittedBox(
              child: Text('¿Qué quieres jugar?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Lo que se puede escoger al abrir la app. El Rally no es una [Modalidad]:
/// no es una pelea, y su [m] no se usa.
enum _Modo {
  boxeo(Modalidad.boxeo),
  calle(Modalidad.calle),
  rally(Modalidad.calle);

  const _Modo(this.m);
  final Modalidad m;
  String get nombre => this == rally ? 'Rally' : m.nombre;
  String get lema => this == rally ? '¡A toda velocidad!' : m.lema;
  String get reglas => this == rally ? 'Carreras por etapas para 1 a 4 jugadores: choques, barro y saltos' : m.reglas;
  Color get color => switch (this) {
    boxeo => const Color(0xffd2262b),
    calle => const Color(0xffe8641a),
    rally => const Color(0xff1f8fe0),
  };
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({super.key, required this.m, required this.alTocar, this.abriendo = false, this.apagada = false});
  final _Modo m;

  /// Se tocó y está cargando; o se tocó la otra.
  final bool abriendo, apagada;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final color = abriendo ? const Color(0xffffd83a) : m.color;
    return Semantics(
      button: true,
      label: '${m.nombre}: ${m.reglas}${abriendo ? '. Cargando' : ''}',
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
              // La dibuja herramientas/portadas_inicio_test.dart.
              Image.asset(m == _Modo.rally ? 'assets/rally/portada_rally.webp' : 'assets/boxeo/portada_${m.name}.webp', fit: BoxFit.cover, alignment: Alignment(m == _Modo.rally ? .1 : 0, -.5)),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [.35, .72, 1], colors: [Color(0x00000000), Color(0xd0080a12), Color(0xf5080a12)]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        m.nombre.toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontSize: 36, height: 1.1, fontWeight: FontWeight.w900, letterSpacing: 1.5, shadows: [Shadow(blurRadius: 10)]),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(m.lema, style: const TextStyle(color: Color(0xffffc43a), fontSize: 16, fontWeight: FontWeight.w900)),
                    ),
                    const SizedBox(height: 2),
                    Text(m.reglas, style: const TextStyle(color: Colors.white, fontSize: 12, height: 1.25, fontWeight: FontWeight.w600)),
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
