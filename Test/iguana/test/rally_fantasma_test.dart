import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/duelo.dart';
import 'package:iguana/rally/carrera.dart';
import 'package:iguana/rally/fantasma.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/records.dart';
import 'package:iguana/rally/reglas.dart';
import 'package:iguana/rally_conexion.dart';

/// Corre [e] entera con un piloto, y devuelve lo grabado y por dónde pasó en cada paso.
(Fantasma, List<(double, double, double, double)>) corre(Etapa e, {double mana = 1.6, String nombre = 'Pedro', Color4 color = Color4.bmw}) {
  final p = Pista(e), a = Auto(0, p)..aLaParrilla(1), c = Chofer(a, mana, 7), g = Grabador(), van = <(double, double, double, double)>[];
  while (a.s < p.meta) {
    c.pensar([a]);
    a.paso(c.mandos);
    g.paso(a, c.mandos);
    van.add((a.x, a.y, a.z, a.rumbo));
    if (van.length == 3000) a.reponer();
  }
  return (g.cierra((van.length * pasoFisica * 1000).round(), a, nombre: nombre, color: color), van);
}

void main() {
  late Directory d;
  setUp(() => d = Directory.systemTemp.createTempSync('records'));
  tearDown(() => d.deleteSync(recursive: true));
  Records records(RecordsEnLinea? r, [String cual = 'a']) => Records(r, () async => Directory('${d.path}/$cual')..createSync());
  Fantasma copia(Fantasma f, int ms, String nombre) => Fantasma.deMapa({...f.aMapa(), 't': ms, 'nombre': nombre})!;

  test('el fantasma pasa por donde pasó el auto, ida y vuelta por la red, y ocupa poco', () {
    for (final e in [finlandia, crucesDeZlin, sierraNevada]) {
      final (g, van) = corre(e);
      final texto = jsonEncode(g.aMapa()), f = Fantasma.deMapa(jsonDecode(texto))!, a = Auto(4, Pista(e));
      expect((f.nombre, f.color, f.ms, f.pasos), ('Pedro', Color4.bmw, g.ms, van.length));
      var peor = 0.0, peorRumbo = 0.0, suma = 0.0;
      for (final (k, (x, y, z, r)) in van.indexed) {
        f.pon(a, k * pasoFisica * f.ms / (f.pasos * pasoFisica * 1000));
        final q = sqrt(pow(a.x - x, 2) + pow(a.y - y, 2) + pow(a.z - z, 2));
        suma += q;
        if ((k - 3000).abs() < 12) continue; // Donde lo repusieron salta de un sitio a otro.
        peor = max(peor, q);
        peorRumbo = max(peorRumbo, ((a.rumbo - r + pi) % (2 * pi) - pi).abs());
      }
      print('${e.nombre}: ${texto.length ~/ 1024} KB, error medio ${(suma / van.length * 100).toStringAsFixed(1)} cm, el peor ${(peor * 100).toStringAsFixed(0)} cm y ${(peorRumbo * 57.3).toStringAsFixed(1)}°');
      expect(peor, lessThan(.6));
      expect(suma / van.length, lessThan(.05));
      expect(a.s, closeTo(a.pista.meta, 3));
      expect(f.pon(a, f.ms / 1000 + 1), false);
      expect(texto.length, lessThan(60 * 1024));
      // Queda lo que apretó.
      expect([for (var k = 0; k < f.anotaciones; k++) f.apretado(k).$1].reduce((x, y) => x + y) / f.anotaciones, inInclusiveRange(.4, 1));
    }
    expect(Fantasma.deMapa(null), null);
    expect(Fantasma.deMapa({'t': 200000, 'pasos': 5, 'datos': 'basura'}), null);
  });

  test('en línea solo queda el mejor de cada pista; el de la práctica no sale del teléfono', () async {
    final s = ServidorLocal(), red = ConexionRallyDuelo(RedLocal(s, 'a')), otra = ConexionRallyDuelo(RedLocal(s, 'b'));
    final (g, _) = corre(finlandia);
    final a = records(red), b = records(otra, 'b');
    expect(await a.mejor(finlandia), null);
    expect(await a.anotar(finlandia, copia(g, 250000, 'Ana'), linea: true), true);
    expect(await b.anotar(finlandia, copia(g, 251000, 'Beto'), linea: true), false, reason: 'ganó su carrera, pero no es récord');
    expect((await b.mejor(finlandia))!.nombre, 'Ana');
    expect(await b.anotar(finlandia, copia(g, 249000, 'Beto'), linea: true), true);
    // El otro teléfono lo ve en su próxima práctica.
    final a2 = records(red);
    expect((await a2.mejor(finlandia))!.nombre, 'Beto');
    // Practicando: peor no cuenta; mejor queda aquí, y los demás siguen viendo el de en línea.
    expect(await a2.anotar(finlandia, copia(g, 249500, 'Ana'), linea: false), false);
    expect(await a2.anotar(finlandia, copia(g, 240000, 'Ana'), linea: false), true);
    expect((await a2.mejor(finlandia))!.ms, 240000);
    expect((await records(otra, 'c').mejor(finlandia))!.ms, 249000);
    // Las demás pistas no tienen; y sin internet queda la última copia.
    expect(await a2.mejor(sabana), null);
    expect((await records(null, 'b').mejor(finlandia))!.ms, 249000);
    // Las salas de siempre no se enredan con los récords.
    expect(await (red.red as Salas).leer(salaRally), isEmpty);
  });

  test('una práctica corre contra el fantasma sin que cambie nada de la carrera, y guarda el récord propio', () async {
    final (g, _) = corre(sabana);
    final r = records(null);
    await r.anotar(sabana, copia(g, g.ms + 20000, 'Pedro'), linea: false);
    List<double> tiempos(Carrera c, void Function(int ms) pasa) {
      final ch = Chofer(c.mio, 1.8, 3), l = <double>[];
      c.estoyListo();
      for (var k = 0; c.momento != Momento.tabla && k < 60 * 600; k++) {
        ch.pensar(c.autos);
        c.mandos
          ..giro = ch.mandos.giro
          ..acelera = ch.mandos.acelera
          ..frena = ch.mandos.frena
          ..turbo = ch.mandos.turbo;
        pasa(k * 1000 ~/ 60);
        c.paso();
        if (k % 600 == 599 && c.sombra != null) l.add(c.leLlevaSombra!);
      }
      return l;
    }

    final van = <List<int?>>[];
    for (final con in [false, true]) {
      var ms = 0;
      final c = Carrera(corredores: const [Corredor('yo', Color4.chucho), Corredor('m', Color4.lancer, maquina: true)], yo: 0, etapasTotal: 1, semilla: 5, primera: etapas.indexOf(sabana), hora: () => ms, records: con ? r : null);
      expect(await c.buscarFantasma(), con);
      final l = tiempos(c, (t) => ms = t);
      van.add(c.campeonato.etapas[0]!);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!con) continue;
      // El récord se escribe en el disco: con el computador ocupado tarda más.
      for (var k = 0; k < 50 && !c.esRecord; k++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expect(c.fantasma!.nombre, 'Pedro');
      print('sabana: ${c.llegadas[0]} ms contra ${c.fantasma!.ms}; el fantasma me lleva $l');
      expect(l.first.abs(), lessThan(5));
      expect(l.last, lessThan(-5));
      expect(c.leLlevaSombra, closeTo((c.llegadas[0]! - c.fantasma!.ms) / 1000, .01));
      expect(c.esRecord, true);
      expect((await r.mejor(sabana))!.ms, c.llegadas[0]);
      expect((await r.mejor(sabana))!.nombre, 'yo');
      await c.salir();
    }
    expect(van[0], van[1], reason: 'el fantasma no toca a nadie');
  });
}
