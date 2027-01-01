/// «Ver detalles», en el resumen final: lo que hizo cada quien en cada pista, lado a lado. Una pantalla por pista, para
/// tomarle una captura.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import 'carrera.dart';
import 'informe.dart';
import 'reglas.dart';
import 'trazado.dart' show Nota;

class DetallesRally extends StatefulWidget {
  const DetallesRally(this.c, {super.key, required this.cerrar});
  final Carrera c;
  final VoidCallback cerrar;
  @override
  State<DetallesRally> createState() => _DetallesRallyState();
}

class _DetallesRallyState extends State<DetallesRally> {
  static const _naranja = Color(0xffff8a1e), _mejor = Color(0xff7df09a);
  int _etapa = 0;
  Carrera get c => widget.c;

  static String _seg(num ms) => ms < 0 ? '–' : '${(ms / 1000).toStringAsFixed(1)} s';
  static String _tiempo(int ms) => '${ms ~/ 60000}:${(ms % 60000 / 1000).toStringAsFixed(2).padLeft(5, '0')}';
  static String _curva(int k, Nota n) => 'Curva ${k + 1} ${n.lado > 0 ? 'der.' : 'izq.'} (m ${n.s.round()})';

  /// Una fila: el nombre, lo de cada uno, y con qué se compara (el menor va en verde; null: no se compara).
  Widget _fila(String nombre, List<Informe?> l, String Function(Informe) texto, {num? Function(Informe)? menor, bool par = false}) {
    final q = [for (final x in l) x == null ? null : menor?.call(x)], hay = [for (final x in q) ?x];
    final m = hay.length < 2 || hay.toSet().length < 2 ? null : hay.reduce(min);
    return ColoredBox(
      color: par ? const Color(0x14ffffff) : Colors.transparent,
      child: Row(
        children: [
          Expanded(flex: 5, child: _texto(nombre, color: Colors.white70)),
          for (final (i, x) in l.indexed) Expanded(flex: 4, child: _texto(x == null ? 'sin datos' : texto(x), color: x == null ? Colors.white38 : m != null && q[i] == m ? _mejor : Colors.white, fuerte: m != null && q[i] == m, centro: true)),
        ],
      ),
    );
  }

  static Widget _texto(String t, {Color color = Colors.white, bool fuerte = false, bool centro = false}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
    child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: centro ? TextAlign.center : TextAlign.left, style: TextStyle(fontSize: 11, height: 1.25, color: color, fontWeight: fuerte ? FontWeight.w900 : FontWeight.w600, fontFeatures: const [FontFeature.tabularFigures()])),
  );

  @override
  Widget build(BuildContext context) {
    // Siempre en el orden del campeonato.
    final orden = c.campeonato.orden, tiempos = c.campeonato.etapas[_etapa] ?? const <int?>[];
    final suyos = c.informes[_etapa] ?? const <int, Informe>{}, l = [for (final i in orden) suyos[i]], curvas = [for (final x in l) ?x].firstOrNull?.curvas ?? const <Nota>[];
    int? tiempo(int i) => i < tiempos.length ? tiempos[i] : null;
    final llegaron = [for (final i in orden) ?tiempo(i)], primero = llegaron.isEmpty ? null : llegaron.reduce(min);
    var n = 0;
    Widget fila(String nombre, String Function(Informe) texto, [num? Function(Informe)? menor]) => _fila(nombre, l, texto, menor: menor, par: (n++).isEven);
    return ColoredBox(
      key: const Key('rally_detalles'),
      color: const Color(0xff080b12),
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(14, 6, 14, 6),
        child: Column(
          children: [
            SizedBox(
              height: 34,
              child: Row(
                children: [
                  Expanded(
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (var k = 0; k < c.etapasTotal; k++)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Center(
                              child: Material(
                                color: k == _etapa ? _naranja : const Color(0xff1b2230),
                                borderRadius: BorderRadius.circular(8),
                                child: InkWell(
                                  key: Key('rally_detalle_$k'),
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () => setState(() => _etapa = k),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    child: Text('${k + 1}. ${c.pistaDe(k).nombre}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: k == _etapa ? Colors.black : Colors.white)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(key: const Key('rally_detalles_cerrar'), tooltip: 'Cerrar', padding: EdgeInsets.zero, onPressed: widget.cerrar, icon: const Icon(Icons.close)),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(flex: 5, child: _texto('En verde, el menor', color: Colors.white54)),
                        for (final i in orden)
                          Expanded(
                            flex: 4,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(width: 8, height: 8, decoration: BoxDecoration(color: Color(c.corredores[i].color.valor), shape: BoxShape.circle, border: Border.all(color: Colors.white))),
                                Flexible(child: _texto(c.corredores[i].apodo, fuerte: true)),
                              ],
                            ),
                          ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(flex: 5, child: _texto('Tiempo', color: Colors.white70)),
                        for (final i in orden) Expanded(flex: 4, child: _texto(tiempo(i) == null ? 'no llegó' : _tiempo(tiempo(i)!), color: tiempo(i) != null && tiempo(i) == primero ? _mejor : Colors.white, fuerte: true, centro: true)),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(flex: 5, child: _texto('Puntos', color: Colors.white70)),
                        for (final i in orden) Expanded(flex: 4, child: _texto('${i < tiempos.length ? puntosDeEtapa(tiempos)[i] : 0} de ${c.campeonato.puntos(i)}', centro: true)),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(flex: 5, child: _texto('Tiempo de todas las pistas', color: Colors.white70)),
                        for (final i in orden) Expanded(flex: 4, child: _texto(_tiempo(c.campeonato.total(i)), centro: true)),
                      ],
                    ),
                    fila('Cauchos', (x) => '${x.neumatico?.nombre ?? '–'}${x.revento ? ' (reventó)' : ''}'),
                    fila('Motor', (x) => x.exploto ? 'explotó' : 'máximo ${x.calor} %'),
                    fila('Frenadas', (x) => '${x.frenadas} (${x.frenando.toStringAsFixed(1)} s)', (x) => x.frenando),
                    fila('Golpes', (x) => '${x.golpes}', (x) => x.golpes),
                    fila('Contra la valla', (x) => '${x.enValla.toStringAsFixed(1)} s', (x) => x.enValla),
                    fila('Turbos', (x) => '${x.turbos}'),
                    fila('Cuadros por segundo', (x) => x.cuadros < 0 ? '–' : '${x.cuadros} (peor ${x.peorCuadros})'),
                    for (var k = 0; k < Informe.partes; k++) fila('Tramo ${k + 1} de ${Informe.partes}', (x) => _seg(x.tramos[k]), (x) => x.tramos[k] < 0 ? null : x.tramos[k]),
                    for (final (k, q) in curvas.indexed) fila(_curva(k, q), (x) => x.salidas[k] < 0 ? '–' : '${x.entradas[k]} → ${x.salidas[k]} km/h'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
