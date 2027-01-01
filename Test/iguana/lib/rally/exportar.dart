/// «Exportar», en el resumen final: el informe de todo el campeonato, de todos los pilotos, en un solo texto.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../boxeo/version.dart';
import 'carrera.dart';
import 'informe.dart';
import 'reglas.dart';
import 'trazado.dart' show Nota;

String _tiempo(int ms) => '${ms ~/ 60000}:${(ms % 60000 / 1000).toStringAsFixed(2).padLeft(5, '0')}';

/// Lo mismo que se ve en «Ver detalles», pista por pista. Las negritas son las de WhatsApp.
String informeEnTexto(Carrera c) {
  final o = StringBuffer(), orden = c.campeonato.orden, f = DateTime.fromMillisecondsSinceEpoch(c.hora());
  String dos(int n) => '$n'.padLeft(2, '0');
  final nombre = [for (final (i, x) in c.corredores.indexed) '${x.apodo}${c.corredores.where((y) => y.apodo == x.apodo).length > 1 ? ' (${i + 1})' : ''}'];
  o
    ..writeln('*INFORME DEL RALLY* v$versionApp')
    ..writeln('${dos(f.day)}/${dos(f.month)}/${f.year} ${dos(f.hour)}:${dos(f.minute)}, ${c.canal == null ? 'práctica' : 'en línea'}, ${c.etapasTotal} ${c.etapasTotal == 1 ? 'pista' : 'pistas'}')
    ..writeln()
    ..writeln('*Campeonato*');
  for (final (k, i) in orden.indexed) {
    final x = c.corredores[i];
    o.writeln('${k + 1}. ${nombre[i]}, ${x.color.nombre}${x.maquina ? ', máquina' : ''}${c.enUltra(i) ? ', Ultra light' : ''}: ${c.campeonato.puntos(i)} puntos (tiempo total ${_tiempo(c.campeonato.total(i))})');
  }
  for (var e = 0; e < c.etapasTotal; e++) {
    final tiempos = c.campeonato.etapas[e], suyos = c.informes[e] ?? const <int, Informe>{};
    if (tiempos == null) continue;
    final puestos = puestosDeEtapa(tiempos), gana = puntosDeEtapa(tiempos);
    o
      ..writeln()
      ..writeln('*Pista ${e + 1}: ${c.pistaDe(e).nombre}*');
    for (final i in orden) {
      final t = i < tiempos.length ? tiempos[i] : null, x = suyos[i];
      o.writeln('${nombre[i]}: ${t == null ? 'no llegó' : '${_tiempo(t)}, ${puestos[i] == null ? 'fuera de tiempo' : 'puesto ${puestos[i]! + 1}'}'}, +${i < gana.length ? gana[i] : 0}');
      if (x == null) {
        o.writeln('- sin datos');
        continue;
      }
      o
        ..writeln('- Frenadas ${x.frenadas} (${x.frenando.toStringAsFixed(1)} s), golpes ${x.golpes}, valla ${x.enValla.toStringAsFixed(1)} s, turbos ${x.turbos}')
        ..writeln('- Cauchos: ${x.neumatico?.nombre ?? '–'}${x.revento ? ', reventó uno' : ''}')
        ..writeln('- Motor: ${x.exploto ? 'explotó' : 'máximo ${x.calor} %'}')
        ..writeln('- Cuadros por segundo ${x.cuadros < 0 ? '–' : '${x.cuadros} (peor ${x.peorCuadros})'}')
        ..writeln('- Tramos (s): ${[for (final m in x.tramos) m < 0 ? '–' : (m / 1000).toStringAsFixed(1)].join(' / ')}');
    }
    final curvas = suyos.values.firstOrNull?.curvas ?? const <Nota>[];
    if (curvas.isEmpty) continue;
    o.writeln('Curvas, entrada → salida (km/h):');
    for (final (k, n) in curvas.indexed) {
      final l = [for (final i in orden) if (suyos[i] case final x?) '${nombre[i]} ${x.salidas[k] < 0 ? '–' : '${x.entradas[k]}→${x.salidas[k]}'}'];
      o.writeln('${k + 1}. ${n.lado > 0 ? 'Der.' : 'Izq.'} m ${n.s.round()}: ${l.join(' | ')}');
    }
  }
  return o.toString().trimRight();
}

const _canal = MethodChannel('rally/compartir');

/// Lo copia, y abre la lista de apps para mandarlo. Dice si quedó copiado.
Future<bool> compartirInforme(String texto) async {
  var copiado = false;
  try {
    await Clipboard.setData(ClipboardData(text: texto));
    copiado = true;
    await _canal.invokeMethod<void>('texto', texto);
  } catch (e) {
    debugPrint('Rally: $e');
  }
  return copiado;
}
