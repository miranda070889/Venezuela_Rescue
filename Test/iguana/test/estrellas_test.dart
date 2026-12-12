import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/main.dart';
import 'package:iguana/mundo.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  int e({bool gano = true, int obj = 10, int totObj = 10, int mangos = 50, int totMangos = 50}) =>
      estrellasPor(gano: gano, objetivos: obj, totalObjetivos: totObj, mangos: mangos, totalMangos: totMangos);

  test('estrellas según objetivos (créditos) y mangos', () {
    expect(e(), 3);
    expect(e(obj: 9), 2);
    expect(e(mangos: 41), 2);
    expect(e(obj: 6, mangos: 41), 2);
    expect(e(obj: 5), 1, reason: 'faltan 5 objetivos');
    expect(e(mangos: 40), 1, reason: 'faltan 10 mangos');
    expect(e(obj: 0), 0, reason: 'ningún objetivo');
    expect(e(gano: false), 0);
  });

  test('el récord guarda lo de más estrellas y, con las mismas, el menor tiempo', () async {
    SharedPreferences.setMockInitialValues({'bombillos': 3, 'compras': ['iman']});
    final p = JuegoIguanas().progreso;
    await p.cargar();
    expect(p.creditosTotales, 3 + 8, reason: 'lo que tiene más lo gastado');
    expect(p.registrar(2, 2, 240), isTrue);
    expect(p.registrar(2, 3, 300), isTrue);
    expect(p.registrar(2, 2, 100), isFalse, reason: 'menos estrellas aunque más rápido');
    expect(p.registrar(2, 3, 320), isFalse);
    expect(p.registrar(2, 3, 280), isTrue);
    p.sumar(6);
    expect(p.creditosTotales, 17);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final q = JuegoIguanas().progreso;
    await q.cargar();
    expect(q.records[2], (estrellas: 3, tiempo: 280.0));
    expect(q.creditosTotales, 17);
  });

  test('al completar un nivel se ganan estrellas', () {
    final m = Mundo(nivel: nivel2);
    expect(m.estrellas, 0);
    m.gano = true;
    expect(m.estrellas, 0, reason: 'sin objetivos');
    m.reparados = m.postes.length;
    m.cuentaMangos = m.mangosNivel;
    expect(m.estrellas, 3);
  });
}
