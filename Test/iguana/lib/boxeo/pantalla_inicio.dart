/// Lo primero de la app: escoger entre el boxeo y la pelea callejera.
library;

import 'package:flutter/material.dart';

import 'conexion.dart';
import 'fondo_arena.dart';
import 'modalidad.dart';
import 'pantalla_boxeo.dart';

class PantallaInicio extends StatelessWidget {
  const PantallaInicio({super.key, this.conexion, this.sonido = true});
  final ConexionBoxeo? conexion;
  final bool sonido;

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
                    for (final m in Modalidad.values) ...[
                      if (m.index > 0) const Expanded(flex: 30, child: _Marca()),
                      Expanded(
                        flex: 35,
                        child: _Tarjeta(
                          key: Key('modo_${m.name}'),
                          m: m,
                          alTocar: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PantallaBoxeo(modalidad: m, conexion: conexion, sonido: sonido))),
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
          alignment: Alignment.bottomCenter,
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
        'Campana: IOII-IOIO-IIOI (CC0). Público: starlite, stephan y thore (dominio público).\n\nTodo viene de Wikimedia Commons. La música es propia.',
      ),
    ),
    actions: [TextButton(onPressed: () => Navigator.pop(x), child: const Text('Cerrar'))],
  ),
);

/// El logo, en medio de las dos tarjetas.
class _Marca extends StatelessWidget {
  const _Marca();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10),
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
              child: Text('¿Cómo quieres pelear?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({super.key, required this.m, required this.alTocar});
  final Modalidad m;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final color = m.valeTodo ? const Color(0xffe8641a) : const Color(0xffd2262b);
    return Semantics(
      button: true,
      label: '${m.nombre}: ${m.reglas}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: alTocar,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: const Color(0xff10141f)),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color, width: 3),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset('assets/boxeo/sitio_${m.valeTodo ? 'calle' : 'estadio'}.webp', fit: BoxFit.cover, alignment: const Alignment(.1, 0)),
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
                        m.nombre.toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontSize: 36, height: 1.1, fontWeight: FontWeight.w900, letterSpacing: 1.5, shadows: [Shadow(blurRadius: 10)]),
                      ),
                    ),
                    Text(m.lema, style: const TextStyle(color: Color(0xffffc43a), fontSize: 16, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 2),
                    Text(m.reglas, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
