/// La repetición: mientras se corre se anota por dónde fue cada auto, y al pasar la meta se vuelven a ver los mejores
/// momentos desde la orilla, de lado y de frente. Solo se mira: no cambia nada de la carrera, que sigue por debajo.
library;

import 'dart:math';

import 'fantasma.dart';
import 'fisica.dart';
import 'pista.dart';
import 'reglas.dart';

/// Desde dónde se mira en este cuadro, hacia dónde, y con qué abertura (rad).
class Camara {
  double x = 0, y = 0, z = 0, tx = 0, ty = 0, tz = 0, abre = .8;
}

enum Que { salto, derrape, golpe, pasada, carrera, meta }

/// Algo que vale la pena volver a ver, en el paso [en] de la carrera.
class Jugada {
  const Jugada(this.que, this.en, this.nota);
  final Que que;
  final int en;
  final double nota;
}

/// Lo que se va anotando de todos los autos: catorce números de cada uno, diez veces por segundo.
class Pelicula {
  Pelicula(int autos) : _g = [for (var i = 0; i < autos; i++) Grabador()], _donde = [for (var i = 0; i < autos; i++) <double>[]];
  final List<Grabador> _g;
  final List<List<double>> _donde;
  final jugadas = <Jugada>[];
  int pasos = 0;
  int? _aire, _lado;
  int _puesto = -1;
  static final _nada = Mandos();

  /// Después de cada paso, desde la salida. [antes]: cuántos sucesos tenía el mío antes de este paso.
  void paso(List<Auto> autos, int yo, int antes) {
    for (final (i, a) in autos.indexed) {
      _g[i].paso(a, _nada);
      if (pasos % 30 == 0) _donde[i].add(a.s);
    }
    final a = autos[yo];
    if (a.enAire) {
      _aire ??= pasos;
    } else if (_aire case final t?) {
      final s = (pasos - t) * pasoFisica;
      if (s > .4) jugadas.add(Jugada(Que.salto, t, 2 + s * 2.4));
      _aire = null;
    }
    if (!a.enAire && a.derrape > .45 && a.rapidez > 10) {
      _lado ??= pasos;
    } else if (_lado case final t?) {
      final s = (pasos - t) * pasoFisica;
      if (s > .5) jugadas.add(Jugada(Que.derrape, (t + pasos) ~/ 2, 1.4 + min(2.5, s) * 1.1));
      _lado = null;
    }
    for (var k = min(antes, a.sucesos.length); k < a.sucesos.length; k++) {
      final (que, f) = a.sucesos[k];
      if (que == Suceso.revienta || que == Suceso.explota) jugadas.add(Jugada(Que.golpe, pasos, 9));
      if (que == Suceso.golpe && f > 5) jugadas.add(Jugada(Que.golpe, pasos, 1.6 + min(f, 24) / 8));
    }
    // Pasó a otro, o lo pasaron.
    var p = 0;
    for (final o in autos) {
      if (o.avance > a.avance) p++;
    }
    if (_puesto >= 0 && p != _puesto && pasos > 300) jugadas.add(Jugada(Que.pasada, pasos, 2.6));
    _puesto = p;
    // Y cada tanto, cualquier pedazo: por si no pasó nada.
    if (pasos % 900 == 600) jugadas.add(Jugada(Que.carrera, pasos, .6 + a.rapidez / velocidadMaxima));
    pasos++;
  }
}

/// Un pedazo de la repetición: de un paso a otro, desde una cámara.
class Toma {
  Toma(this.jugada, this.desde, this.hasta, this.tipo, this.lado, this.velocidad);
  final Jugada jugada;
  final int desde, hasta;
  final TipoCamara tipo;
  final double lado;

  /// Los saltos van en cámara lenta.
  final double velocidad;
}

enum TipoCamara { orilla, costado, frente }

class Repeticion {
  Repeticion(this.pista, this.pelicula, this.yo, List<Auto> vivos, {this.meta = false, int semilla = 0}) : _az = Random(semilla), _cintas = [for (final g in pelicula._g) g.cinta()], autos = [for (final a in vivos) Auto(a.id, pista)] {
    for (final (i, a) in autos.indexed) {
      a.tumbados.addAll(vivos[i].tumbados);
    }
    _escoger();
    siguiente();
  }
  final Pista pista;
  final Pelicula pelicula;
  final int yo;

  /// Acaba en la llegada.
  final bool meta;
  final Random _az;
  final List<Fantasma> _cintas;

  /// Copias de los de verdad, puestas donde iban.
  final List<Auto> autos;
  final camara = Camara();
  final _faltan = <Toma>[], _vistas = <Jugada>{};
  late Toma toma;
  double _paso = 0, _rumbo = 0, _ox = 0, _oz = 0;
  bool _nueva = true;
  TipoCamara? _ultima;

  Auto get mio => autos[yo];
  Toma? get proxima => _faltan.firstOrNull;

  static (double, double) _dura(Que q) => switch (q) {
    Que.salto => (1.4, 2.9),
    Que.derrape => (2.1, 2.1),
    Que.golpe => (2.4, 1.9),
    Que.pasada => (2.2, 2.2),
    Que.carrera => (2, 2.2),
    Que.meta => (2.8, 1.2),
  };

  /// Hasta cinco momentos, lejos uno de otro y en orden; y de último la llegada.
  void _escoger() {
    final fin = pelicula.pasos - 2,
        l = [
          for (final j in pelicula.jugadas)
            if (!_vistas.contains(j)) (j, j.nota * (.7 + _az.nextDouble() * .6)),
        ]..sort((a, b) => b.$2.compareTo(a.$2));
    final van = <Jugada>[];
    for (final (j, _) in l) {
      if (van.length >= 5) break;
      if (j.en < 60 || meta && j.en > fin - 400 || van.any((o) => (o.en - j.en).abs() < 330)) continue;
      van.add(j);
    }
    _vistas.addAll(van);
    if (van.isEmpty) {
      // Ya se vio todo: otra vez desde el principio, con otras cámaras.
      if (_vistas.isNotEmpty) {
        _vistas.clear();
        return _escoger();
      }
      if (!meta) van.add(Jugada(Que.carrera, max(0, fin - 200), 1));
    }
    van.sort((a, b) => a.en.compareTo(b.en));
    if (meta) van.add(Jugada(Que.meta, max(0, fin - 72), 9));
    for (final j in van) {
      final (a, b) = _dura(j.que);
      final desde = max(0, j.en - (a * 60).round()), hasta = min(fin, j.en + (b * 60).round());
      final medio = pista.muestra(_sEn(yo, j.en)), k = pista.curva[medio];
      // La orilla de afuera de la curva: desde ahí se ve llegar y salir. Y bajo techo, solo de frente.
      final lado = k.abs() > .006
          ? -k.sign
          : _az.nextBool()
          ? 1.0
          : -1.0;
      final puede = [
        for (final t in TipoCamara.values)
          if (t != _ultima && !(t == TipoCamara.orilla && pista.ciudad != null) && (t == TipoCamara.frente || pista.techo[medio] < .1) && !(j.que == Que.meta && t == TipoCamara.costado)) t,
      ];
      final tipo = puede.isEmpty ? TipoCamara.frente : puede[_az.nextInt(puede.length)];
      _ultima = tipo;
      _faltan.add(Toma(j, desde, max(hasta, desde + 30), tipo, lado, j.que == Que.salto ? .62 : 1));
    }
  }

  double _sEn(int auto, int paso) {
    final l = pelicula._donde[auto];
    return l.isEmpty ? Pista.salida : l[(paso ~/ 30).clamp(0, l.length - 1)];
  }

  /// Los metros de pista que se alcanzan a ver en [t].
  (double, double) rango(Toma t) {
    final a = _sEn(yo, t.desde), b = _sEn(yo, t.hasta);
    final (atras, delante) = switch (t.tipo) {
      TipoCamara.orilla => (110.0, 110.0),
      TipoCamara.costado => (90.0, 120.0),
      TipoCamara.frente => (190.0, 20.0),
    };
    return (max(0, min(a, b) - atras), min(pista.largo, max(a, b) + delante));
  }

  void siguiente() {
    if (_faltan.isEmpty) _escoger();
    toma = _faltan.removeAt(0);
    if (_faltan.isEmpty) _escoger();
    _paso = toma.desde.toDouble();
    _nueva = true;
    for (final (i, a) in autos.indexed) {
      a
        ..ponerEn(_sEn(i, toma.desde), 0)
        ..avance = 0;
    }
    final s = _sEn(yo, toma.jugada.en) + (toma.jugada.que == Que.salto ? 16 : 5), k = pista.muestra(s);
    // Un paso afuera del camino, antes de los árboles.
    final borde = (toma.lado > 0 ? pista.bordeD : pista.bordeI)[k];
    final (x, y, z) = pista.lugar(s, toma.lado * max(pista.ancho[k] * .8, min(pista.ancho[k] + .9, borde - .5)));
    camara
      ..x = x
      ..y = y + 1.25
      ..z = z;
    avanzar(0);
  }

  /// Corre [dt] segundos. False: esta toma ya acabó.
  bool avanzar(double dt) {
    _paso += dt * 60 * toma.velocidad;
    final t = min(_paso, toma.hasta.toDouble()) * pasoFisica;
    for (final (i, a) in autos.indexed) {
      _cintas[i].pon(a, t);
      final v = a.rapidez / velocidadMaxima * 5;
      a
        ..acelerando = !a.frenando
        ..vueltas = v < 1 ? v : .55 + (v % 1) * .4;
    }
    _mira(dt);
    return _paso < toma.hasta;
  }

  void _mira(double dt) {
    final a = mio, c = camara, va = a.rapidez > 4 ? atan2(a.vx, -a.vz) : a.rumbo;
    c
      ..tx = a.x
      ..ty = a.y + .6
      ..tz = a.z;
    if (toma.tipo == TipoCamara.orilla) {
      final lejos = sqrt((a.x - c.x) * (a.x - c.x) + (a.z - c.z) * (a.z - c.z) + (a.y - c.y) * (a.y - c.y));
      // Acerca la imagen cuando el auto viene lejos.
      c.abre = (2 * atan(3.4 / max(1, lejos))).clamp(.30, 1.05);
      _nueva = false;
      return;
    }
    if (_nueva) _rumbo = va;
    _rumbo += ((va - _rumbo + pi) % (2 * pi) - pi) * min(1.0, dt * 3.5);
    final sr = sin(_rumbo), cr = cos(_rumbo);
    (double, double, double, double) desde(double lado) {
      final (f, l) = toma.tipo == TipoCamara.costado ? (1.1, 3.9 * lado) : (5.8, 1.5 * lado);
      var x = a.x + sr * f + cr * l, z = a.z - cr * f + sr * l;
      if (pista.ciudad case final c?) {
        // En la ciudad, hasta donde deje la pared.
        final h = sqrt((x - a.x) * (x - a.x) + (z - a.z) * (z - a.z)), va = max(.5, min(h, c.hasta(a.x, a.z, (x - a.x) / h, (z - a.z) / h, h + .5) - .45)) / h;
        x = a.x + (x - a.x) * va;
        z = a.z + (z - a.z) * va;
        return (x, z, h * va, c.suelo(x, z));
      }
      final (s, d) = pista.ubicar(x, z, a.s);
      final i = pista.muestra(s), w = pista.ancho[i];
      final dd = d.clamp(-min(w + 1.1, pista.bordeI[i] - .4), min(w + 1.1, pista.bordeD[i] - .4)), r = pista.en(pista.rumbo, s);
      x += cos(r) * (dd - d);
      z += sin(r) * (dd - d);
      return (x, z, sqrt((x - a.x) * (x - a.x) + (z - a.z) * (z - a.z)), pista.altura(s, dd.toDouble()));
    }

    // Si de ese lado no cabe, del otro. Se decide al empezar: después no salta.
    if (_nueva) {
      _otro = desde(toma.lado).$3 < desde(-toma.lado).$3 - .6;
      _ox = _oz = 0;
    }
    final (x, z, _, piso) = desde(_otro ? -toma.lado : toma.lado);
    // Se mueve con el auto y los empujones de la orilla se suavizan.
    final dx = x - a.x, dz = z - a.z, k = _nueva ? 1.0 : min(1.0, dt * 6);
    _ox += (dx - _ox) * k;
    _oz += (dz - _oz) * k;
    c
      ..x = a.x + _ox
      ..z = a.z + _oz
      ..abre = toma.tipo == TipoCamara.costado ? .98 : .86;
    final alto = max(piso + .55, a.y + (toma.tipo == TipoCamara.costado ? .85 : 1.0));
    c.y = _nueva ? alto : c.y + (alto - c.y) * min(1.0, dt * 9);
    c.y = max(c.y, piso + .45);
    _nueva = false;
  }

  bool _otro = false;
}
