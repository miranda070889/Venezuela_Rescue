/// Los cauchos, antes de cada etapa: el pronóstico del clima, que a veces falla, y los tres para escoger.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import 'carrera.dart';
import 'pista.dart';
import 'reglas.dart';
import 'trazado.dart';

/// Lo que se dice del clima.
enum Clima {
  soleado('Soleado', Icons.wb_sunny, Color(0xffffc62e)),
  despejado('Noche despejada', Icons.nightlight_round, Color(0xffc9d6ff)),
  seco('Seco', Icons.grain, Color(0xffe0b070)),
  nublado('Nublado', Icons.cloud, Color(0xffb8c2cf)),
  humedo('Húmedo', Icons.water_drop, Color(0xff5ab4ff)),
  aRatos('Lluvia por ratos', Icons.umbrella, Color(0xff7cc4ff)),
  lluvioso('Lluvioso', Icons.thunderstorm, Color(0xff4a9dff)),
  nevada('Nevada', Icons.ac_unit, Color(0xffe4f2ff));

  const Clima(this.nombre, this.icono, this.color);
  final String nombre;
  final IconData icono;
  final Color color;

  /// El clima que de verdad hay en la pista.
  static List<Clima> de(Pista p) {
    final e = p.estado, nieve = e.pisos[Superficie.nieve] ?? 0, sol = p.etapa.noche ? despejado : soleado;
    return [
      if (nieve > .12) nevada,
      if (e.lluvia > .5) lluvioso else if (e.lluvia > .1) aRatos else if (nieve <= .12) sol,
      if (e.humedad > .3) humedo else if (e.lluvia <= .1) seco,
    ];
  }

  /// Lo que se anuncia antes de la etapa [etapa]: tres de cada cuatro veces, lo cierto; si no, otra cosa. Sale de la [semilla] de la
  /// carrera, así que a todos los de la sala les dice lo mismo: nadie sabe más que los demás.
  static List<Clima> pronostico(Pista p, int semilla, int etapa) {
    final cierto = de(p), azar = Azar.deEtapa(semilla * 7 + 13, etapa);
    if (azar.sale(1 - fallaPronostico)) return cierto;
    final sol = p.etapa.noche ? despejado : soleado;
    // Uno que lleve a otros cauchos: si no, no sería equivocarse.
    final otros = [
      if (p.mejorNeumatico != Neumatico.seco) [sol, seco],
      if (p.mejorNeumatico != Neumatico.lluvia) [lluvioso, humedo],
      if (p.mejorNeumatico != Neumatico.intermedio) [nublado, aRatos],
    ];
    return otros[azar.sale(.5) ? 0 : 1];
  }

  /// Los números que acompañan al pronóstico [l]: van con lo anunciado, no con lo que de verdad hay en la pista. Los mismos para
  /// toda la sala.
  static ({String que, int cae, int humedad}) estimado(List<Clima> l, int semilla, int etapa) {
    final azar = Azar.deEtapa(semilla * 11 + 5, etapa);
    int entre(int a, int b) => a + azar.hasta(b - a + 1);
    final (cae, humedad) = l.contains(lluvioso)
        ? (entre(71, 94), entre(78, 95))
        : l.contains(nevada)
        ? (entre(68, 93), entre(66, 88))
        : l.contains(aRatos)
        ? (entre(41, 66), entre(58, 77))
        : (entre(4, 27), l.contains(humedo) ? entre(55, 72) : entre(22, 48));
    return (que: l.contains(nevada) && !l.contains(lluvioso) ? 'nieve' : 'lluvia', cae: cae, humedad: humedad);
  }
}

/// Qué parte de los pronósticos sale equivocada.
const fallaPronostico = .28;

class EscogeNeumaticos extends StatelessWidget {
  const EscogeNeumaticos(this.c, {super.key, required this.cambia});
  final Carrera c;

  /// Tocó algo: que se vea de una vez.
  final VoidCallback cambia;

  static const _naranja = Color(0xffff8a1e);
  static const _pisos = {
    Superficie.asfalto: 'pavimento',
    Superficie.tierra: 'tierra',
    Superficie.grava: 'grava',
    Superficie.arena: 'arena',
  };

  /// De qué es el camino, del que más al que menos: «tierra, grava». El lodo, los charcos y la nieve no se dicen: delatarían el
  /// clima.
  static String pisosDe(Pista p) {
    final l = p.estado.pisos.entries.where((e) => e.value >= .05 && _pisos.containsKey(e.key)).toList()..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in l.take(3)) '${p.ciudad != null && e.key == Superficie.asfalto ? 'adoquín y pavimento' : _pisos[e.key]}'].join(', ');
  }

  Widget _clima(Clima k) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 5),
    padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
    decoration: BoxDecoration(color: k.color.withValues(alpha: .16), borderRadius: BorderRadius.circular(24), border: Border.all(color: k.color.withValues(alpha: .7))),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(k.icono, color: k.color, size: 26),
        const SizedBox(width: 8),
        Text(k.nombre, style: const TextStyle(fontSize: 18, height: 1.1, fontWeight: FontWeight.w900)),
      ],
    ),
  );

  Widget _caucho(Neumatico n) {
    final va = c.mio.neumatico == n;
    return Expanded(
      child: Semantics(
        button: true,
        selected: va,
        label: 'Cauchos: ${n.nombre}',
        child: GestureDetector(
          key: Key('caucho_${n.name}'),
          behavior: HitTestBehavior.opaque,
          onTap: () {
            c.escogeNeumatico(n);
            cambia();
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.fromLTRB(6, 8, 10, 8),
            height: 116,
            decoration: BoxDecoration(color: va ? Color(n.valor).withValues(alpha: .24) : const Color(0x14ffffff), borderRadius: BorderRadius.circular(14), border: Border.all(color: va ? Color(n.valor) : Colors.white24, width: va ? 3 : 1)),
            child: Row(
              children: [
                CustomPaint(size: const Size(62, 88), painter: PintaCaucho(n)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(fit: BoxFit.scaleDown, child: Text(n.nombre.toUpperCase(), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(n.valor)))),
                      const SizedBox(height: 3),
                      Text(n.para, style: const TextStyle(fontSize: 11, height: 1.2, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = c.pista, faltan = c.quedaEscoger, clima = Clima.pronostico(p, c.semilla, c.etapa), n = Clima.estimado(clima, c.semilla, c.etapa);
    if (!c.escogiendo) return _Esperando(c);
    return Stack(
      key: const Key('rally_neumaticos'),
      fit: StackFit.expand,
      children: [
        // Lo de atrás no se toca mientras se escoge.
        const _Fondo(),
        SafeArea(
          minimum: const EdgeInsets.symmetric(horizontal: 48, vertical: 8),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
                width: 640,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(color: const Color(0xf2141a26), borderRadius: BorderRadius.circular(20), border: Border.all(color: _naranja, width: 2)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('ESCOGE TUS CAUCHOS', style: TextStyle(fontSize: 21, height: 1.1, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic)),
                              Text('Etapa ${c.etapa + 1} de ${c.etapasTotal}: ${p.etapa.nombre}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white70)),
                            ],
                          ),
                        ),
                        SizedBox.square(
                          dimension: 46,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned.fill(child: CircularProgressIndicator(value: (faltan / (paraEscoger / 1000)).clamp(0.0, 1.0), strokeWidth: 4, color: faltan <= 5 ? const Color(0xffff5a3a) : _naranja, backgroundColor: Colors.white12)),
                              Text('$faltan', key: const Key('rally_faltan'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text('PRONÓSTICO DEL CLIMA', style: TextStyle(fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.w800, color: _naranja)),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(key: const Key('rally_pronostico'), mainAxisSize: MainAxisSize.min, children: [for (final k in clima) _clima(k)]),
                    ),
                    const SizedBox(height: 6),
                    Text('Probabilidad de ${n.que}: ${n.cae} %   ·   Humedad: ${n.humedad} %', key: const Key('rally_estimado'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('Piso: ${pisosDe(p)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white70)),
                    const SizedBox(height: 8),
                    Row(children: [for (final n in Neumatico.values) _caucho(n)]),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: 220,
                      height: 40,
                      child: FilledButton(
                        key: const Key('rally_cauchos_listo'),
                        style: FilledButton.styleFrom(backgroundColor: _naranja, foregroundColor: Colors.black),
                        onPressed: () {
                          c.neumaticoListo();
                          cambia();
                        },
                        child: const Text('LISTO', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Lo que tapa la pista mientras se escoge: un taller a oscuras, sin nada que diga qué tiempo hace. Tampoco deja tocar lo de atrás.
class _Fondo extends StatelessWidget {
  const _Fondo();

  @override
  Widget build(BuildContext context) => const Stack(
    key: Key('rally_fondo'),
    fit: StackFit.expand,
    children: [
      ModalBarrier(dismissible: false, color: Color(0xff0b0e15)),
      IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _PintaFondo()))),
    ],
  );
}

class _PintaFondo extends CustomPainter {
  const _PintaFondo();

  @override
  void paint(Canvas k, Size s) {
    final todo = Offset.zero & s;
    k
      ..clipRect(todo)
      ..drawRect(todo, Paint()..shader = const RadialGradient(center: Alignment(0, -.5), radius: 1.1, colors: [Color(0xff2a3245), Color(0xff131824), Color(0xff080a10)], stops: [0, .5, 1]).createShader(todo));
    // Dos huellas de caucho que cruzan, y una franja de bandera a cuadros abajo.
    final marca = Paint()..color = const Color(0x12ffffff), ancho = s.height * .15, paso = ancho * .30;
    for (final (x, giro) in [(s.width * .13, .28), (s.width * .87, -.28)]) {
      k
        ..save()
        ..translate(x, s.height / 2)
        ..rotate(giro);
      for (var y = -s.height; y < s.height; y += paso) {
        for (final l in const [-1.0, 1.0]) {
          k.drawPath(
            Path()
              ..moveTo(l * ancho * .08, y)
              ..lineTo(l * ancho * .5, y - paso * .55)
              ..lineTo(l * ancho * .5, y - paso * .05)
              ..lineTo(l * ancho * .08, y + paso * .5)
              ..close(),
            marca,
          );
        }
      }
      k.restore();
    }
    final q = s.height * .035, claro = Paint()..color = const Color(0x24ffffff);
    for (var f = 0; f < 2; f++) {
      for (var i = f; i * q < s.width; i += 2) {
        k.drawRect(Rect.fromLTWH(i * q, s.height - (f + 1) * q, q, q), claro);
      }
    }
  }

  @override
  bool shouldRepaint(_PintaFondo o) => false;
}

/// Ya escogió (o todavía carga la pista) y faltan otros: quién está listo y cuánto queda como mucho.
class _Esperando extends StatelessWidget {
  const _Esperando(this.c);
  final Carrera c;

  @override
  Widget build(BuildContext context) => Stack(
    key: const Key('rally_esperando'),
    fit: StackFit.expand,
    children: [
      const _Fondo(),
      SafeArea(
        minimum: const EdgeInsets.symmetric(horizontal: 48, vertical: 8),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('ETAPA ${c.etapa + 1} DE ${c.etapasTotal}', style: const TextStyle(fontSize: 14, letterSpacing: 1.4, fontWeight: FontWeight.w800, color: EscogeNeumaticos._naranja)),
                Text(c.pista.etapa.nombre, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic)),
                const SizedBox(height: 14),
                if (c.momento == Momento.cuenta) ...[
                  CustomPaint(size: const Size(50, 70), painter: PintaCaucho(c.mio.neumatico)),
                  const SizedBox(height: 14),
                  for (var i = 0; i < c.jugadores; i++)
                    if (!c.corredores[i].maquina && c.presente(i))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(c.yaEligio(i) ? Icons.check_circle : Icons.hourglass_top, size: 18, color: c.yaEligio(i) ? const Color(0xff3ecf6a) : Colors.white54),
                            const SizedBox(width: 8),
                            Text(c.corredores[i].apodo, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                  const SizedBox(height: 10),
                ],
                Text(c.momento == Momento.cuenta ? 'Esperando a los demás… ${c.quedaEscoger}' : 'Esperando a los demás…', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white70)),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

/// Un caucho de frente: liso, con pocos surcos, o con muchos y hondos.
class PintaCaucho extends CustomPainter {
  const PintaCaucho(this.n, {this.gastado = 0});
  final Neumatico n;

  /// De 0 a 1: los surcos se van borrando y el caucho se pone rojizo.
  final double gastado;

  @override
  void paint(Canvas k, Size s) {
    final r = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(s.width * .24)), color = Color(n.valor);
    k
      ..drawRRect(r, Paint()..shader = const LinearGradient(colors: [Color(0xff101216), Color(0xff3c4149), Color(0xff454b54), Color(0xff3c4149), Color(0xff101216)], stops: [0, .22, .5, .78, 1]).createShader(Offset.zero & s))
      ..save()
      ..clipRRect(r);
    final surco = Paint()
      ..color = const Color(0xff07080a).withValues(alpha: 1 - .8 * gastado)
      ..style = PaintingStyle.stroke;
    final c = s.width / 2;
    void derecho(double f, double g) => k.drawLine(Offset(s.width * f, 0), Offset(s.width * f, s.height), surco..strokeWidth = s.width * g);
    void sesgados(int cuantos, double g, double desde) {
      surco.strokeWidth = s.width * g;
      for (var i = -1; i <= cuantos; i++) {
        final y = s.height * (i + .5) / cuantos;
        for (final l in const [-1, 1]) {
          k.drawLine(Offset(c + l * s.width * desde, y + s.height * .06), Offset(c + l * s.width * .5, y - s.height * .06), surco);
        }
      }
    }

    switch (n) {
      case Neumatico.seco:
        derecho(.36, .035);
        derecho(.64, .035);
      case Neumatico.intermedio:
        derecho(.5, .05);
        sesgados(6, .045, .12);
      case Neumatico.lluvia:
        derecho(.38, .09);
        derecho(.62, .09);
        sesgados(8, .075, .2);
    }
    if (gastado > 0) k.drawRect(Offset.zero & s, Paint()..color = const Color(0xffff4a2a).withValues(alpha: .5 * gastado));
    // La raya de color de cada compuesto, a los lados.
    final raya = Paint()..color = color;
    for (final x in [s.width * .035, s.width * .91]) {
      k.drawRect(Rect.fromLTWH(x, 0, max(2, s.width * .055), s.height), raya);
    }
    k.restore();
  }

  @override
  bool shouldRepaint(PintaCaucho o) => o.n != n || o.gastado != gastado;
}
