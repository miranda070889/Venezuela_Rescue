/// Los récords de cada pista, con su fantasma. El de en línea lo ven todos: solo se guarda corriendo en línea y si mejora el
/// que había. El de las prácticas se queda en este teléfono. En una práctica se corre contra el más rápido de los dos.
/// Nada de esto pasa en plena carrera: se baja antes de salir y se manda con la tabla de tiempos.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'fantasma.dart';
import 'pista.dart';

/// Donde se guardan los de todos (ver lib/rally_conexion.dart).
abstract class RecordsEnLinea {
  /// El de esa pista, o null si nadie tiene.
  Future<Object?> record(String pista);

  /// Lo guarda si es mejor que el que hay. Dice si quedó.
  Future<bool> mejorar(String pista, Map<String, Object?> v);
}

class Records {
  Records(this.enLinea, this.carpeta);
  final RecordsEnLinea? enLinea;

  /// Dónde guarda este teléfono los suyos y la última copia de los de todos (null: no se puede).
  final Future<Directory?> Function() carpeta;
  final _pedidos = <String, Future<Fantasma?>>{};

  Future<File?> _archivo(String cual, String clave) async {
    final d = await carpeta();
    if (d == null) return null;
    final r = Directory('${d.path}/rally_records');
    if (!await r.exists()) await r.create(recursive: true);
    return File('${r.path}/${cual}_$clave.json');
  }

  Future<Fantasma?> _lee(String cual, String clave) async {
    try {
      final f = await _archivo(cual, clave);
      return f == null || !await f.exists() ? null : Fantasma.deMapa(jsonDecode(await f.readAsString()));
    } catch (e) {
      debugPrint('Récord: $e');
      return null;
    }
  }

  Future<void> _escribe(String cual, String clave, Fantasma? v) async {
    try {
      final f = await _archivo(cual, clave);
      if (f == null) return;
      if (v != null) {
        // Primero aparte: si se apaga a la mitad, queda el de antes.
        await (await File('${f.path}.nuevo').writeAsString(jsonEncode(v.aMapa()), flush: true)).rename(f.path);
      } else if (await f.exists()) {
        await f.delete();
      }
    } catch (e) {
      debugPrint('Récord: $e');
    }
  }

  static Fantasma? _menor(Fantasma? a, Fantasma? b) => a == null || b != null && b.ms < a.ms ? b : a;

  /// Contra quién se practica en [e] con ese clima. Si con ese nadie ha corrido, el del clima habitual, o el más rápido de los que
  /// haya: siempre se corre contra alguien. [igual]: si es con el mismo clima.
  Future<({Fantasma f, bool igual})?> rival(Etapa e, Tiempo t) async {
    if (await mejor(e, t) case final f?) return (f: f, igual: true);
    final otros = await Future.wait([for (final o in Tiempo.values) if (o != t) mejor(e, o)]);
    final f = t != Tiempo.propio && otros.first != null ? otros.first : otros.fold<Fantasma?>(null, _menor);
    return f == null ? null : (f: f, igual: false);
  }

  /// El mejor en [e] con ese clima. Se puede pedir antes: no se busca dos veces.
  Future<Fantasma?> mejor(Etapa e, [Tiempo t = Tiempo.propio]) {
    final k = Fantasma.clave(e, t);
    return _pedidos[k] ??= () async {
      var deTodos = await _lee('todos', k);
      try {
        if (enLinea case final r?) {
          final v = await r.record(k).timeout(const Duration(seconds: 6));
          deTodos = Fantasma.deMapa(v);
          await _escribe('todos', k, deTodos);
        }
      } catch (x) {
        // Sin internet queda la última copia; y la próxima vez se pregunta otra vez.
        debugPrint('Récord: $x');
        unawaited(_pedidos.remove(k));
      }
      return _menor(deTodos, await _lee('mio', k));
    }();
  }

  /// Terminó una pista: dice si es récord (de todos, si fue [linea]; si no, de este teléfono).
  Future<bool> anotar(Etapa e, Fantasma f, {required bool linea, Tiempo tiempo = Tiempo.propio}) async {
    final k = Fantasma.clave(e, tiempo);
    try {
      if (linea) {
        if (enLinea == null || !await enLinea!.mejorar(k, f.aMapa()).timeout(const Duration(seconds: 20))) return false;
        await _escribe('todos', k, f);
      } else {
        final antes = await mejor(e, tiempo);
        if (antes != null && antes.ms <= f.ms) return false;
        await _escribe('mio', k, f);
      }
      unawaited(_pedidos.remove(k));
      return true;
    } catch (x) {
      debugPrint('Récord: $x');
      return false;
    }
  }
}
