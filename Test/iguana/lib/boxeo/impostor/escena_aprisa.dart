part of '../motor3d.dart';

/// Una malla con menos puntos, para verla de lejos: comparte los de la entera (los gestos y los golpes se le notan igual)
/// pero solo usa algunos.
class MallaCorta {
  MallaCorta._(this.de, this.usa, this.tri) {
    for (final i in usa) {
      final k = de.marco[i], l = sqrt(de.pos[i * 3] * de.pos[i * 3] + de.pos[i * 3 + 1] * de.pos[i * 3 + 1] + de.pos[i * 3 + 2] * de.pos[i * 3 + 2]);
      if (l > _radio[k]) _radio[k] = l;
    }
  }

  /// Todos los puntos que se dibujan de verdad. [marcada]: los marcos de lo que ahora está recogido y puede salir después.
  factory MallaCorta.entera(Malla m, bool Function(int marco) marcada) => MallaCorta._de(m, [
    for (var t = 0; t < m.tri.length; t += 3)
      if (marcada(m.marco[m.tri[t]]) || !_nula(m, m.tri[t], m.tri[t + 1], m.tri[t + 2])) ...[m.tri[t], m.tri[t + 1], m.tri[t + 2]],
  ]);

  factory MallaCorta._de(Malla m, List<int> tri) {
    final n = List.filled(m.vertices, -1), usa = <int>[];
    for (final i in tri) {
      if (n[i] >= 0) continue;
      n[i] = usa.length;
      usa.add(i);
    }
    return MallaCorta._(m, Uint16List.fromList(usa), Uint16List.fromList([for (final i in tri) n[i]]));
  }

  final Malla de;

  /// Qué puntos de [de] usa; [tri] los cuenta en ese orden.
  final Uint16List usa, tri;

  /// Hasta dónde llega lo que cuelga de cada marco.
  final _radio = Float64List(256);
  int get vertices => usa.length;

  static bool _nula(Malla m, int a, int b, int c) {
    if (m.marco[a] != m.marco[b] || m.marco[a] != m.marco[c]) return false;
    final p = m.pos;
    V3 en(int i) => V3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
    return (en(b) - en(a)).cruz(en(c) - en(a)).largo < 1e-12;
  }

  /// Los pedacitos sueltos que se ven por los dos lados: las mechas de pelo (dos puntos por fila, y a veces una punta). Cada
  /// una, con sus puntos en orden.
  List<List<int>> mechas(bool Function(int marco) fijo) => _sueltos((marco, n, caras) => !fijo(marco) && caras == (n.isOdd ? (n - 3) * 2 + 2 : (n - 2) * 2));

  /// Los pedazos sueltos que diga [cuales], según de qué marco cuelgan y cuántos puntos tienen.
  List<List<int>> pedazos(bool Function(int marco, int n) cuales) => _sueltos((marco, n, _) => cuales(marco, n));

  List<List<int>> _sueltos(bool Function(int marco, int n, int caras) cuales) {
    final n = vertices, raiz = List.generate(n, (i) => i), caras = List.filled(n, 0);
    int de0(int i) {
      while (raiz[i] != i) {
        i = raiz[i] = raiz[raiz[i]];
      }
      return i;
    }

    for (var k = 0; k < tri.length; k += 3) {
      raiz[de0(tri[k + 1])] = de0(tri[k]);
      raiz[de0(tri[k + 2])] = de0(tri[k]);
    }
    final l = <int, List<int>>{};
    for (var k = 0; k < tri.length; k += 3) {
      caras[de0(tri[k])]++;
    }
    for (var i = 0; i < n; i++) {
      (l[de0(i)] ??= []).add(i);
    }
    return [
      for (final MapEntry(:key, :value) in l.entries)
        if (cuales(de.marco[usa[value.first]], value.length, caras[key])) value..sort((a, b) => usa[a].compareTo(usa[b])),
    ];
  }

  /// Las mechas aparte, con menos: una de cada [cada], en [filas] filas y [ancho] veces más anchas, que tapen lo mismo.
  MallaCorta? pelo(List<List<int>> mechas, {required int cada, required int filas, required double ancho}) {
    final c = ConstructorMalla(), m = de;
    V3 en(Float32List l, int i) => V3(l[usa[i] * 3], l[usa[i] * 3 + 1], l[usa[i] * 3 + 2]);
    int pone(int i, V3 p) => c.vertice(p, en(m.nor, i), marco: m.marco[usa[i]], uv: ui.Offset(m.uv[usa[i] * 2], m.uv[usa[i] * 2 + 1]), color: (m.col[usa[i] * 3], m.col[usa[i] * 3 + 1], m.col[usa[i] * 3 + 2]), brillo: m.brillo[usa[i]]);
    void doble(int x, int y, int z) => c
      ..cara(x, y, z)
      ..cara(x, z, y);
    // Las de una cinta larga y las cortas se cuentan aparte.
    final turno = <int, int>{};
    for (final l in mechas) {
      final t = turno[l.length] = (turno[l.length] ?? -1) + 1;
      if (t % (l.length > 5 && ancho < 3 ? 1 : cada) != 0) continue;
      final hay = l.length ~/ 2, punta = l.length.isOdd, van = punta ? 1 : min(filas, hay);
      // Los pelitos de la barba y las cejas, solo un poco más anchos: si no, son manchas.
      final a0 = l.length > 5 ? 1 + (ancho - 1) * .22 : (punta && (en(m.pos, l.last) - en(m.pos, l.first)).largo < .0075 ? 1 + (ancho - 1) * .3 : ancho);
      int? x, y;
      for (var f = 0; f < van; f++) {
        final r = van == 1 ? 0 : (f * (hay - 1) / (van - 1)).round(), i = l[r * 2], j = l[r * 2 + 1], p = en(m.pos, i), q = en(m.pos, j), o = (p + q) * .5, d = (q - p) * (.5 * a0);
        final u = pone(i, o - d), v = pone(j, o + d);
        if (x != null) {
          doble(x, y!, u);
          doble(y, v, u);
        }
        x = u;
        y = v;
      }
      if (punta) doble(x!, y!, pone(l.last, en(m.pos, l.last)));
    }
    return c.cuantos == 0 ? null : MallaCorta.entera(c.lista(), (_) => true);
  }

  /// Con cerca de [meta] puntos, parado como dice [marcos]. Quita de a poco los que menos se notan, sin tocar los bordes ni
  /// lo que dice [fijo], y sin juntar puntos de marcos distintos: así dobla por los mismos sitios. Las [mechas] se van.
  MallaCorta corta(int meta, List<Marco> marcos, {required bool Function(int marco) fijo, List<List<int>> mechas = const []}) {
    final n = vertices, m = de;
    final px = Float64List(n * 3), t = tri;
    for (var i = 0; i < n; i++) {
      final j = usa[i] * 3, p = marcos[m.marco[usa[i]]].punto(V3(m.pos[j], m.pos[j + 1], m.pos[j + 2]));
      px[i * 3] = p.x;
      px[i * 3 + 1] = p.y;
      px[i * 3 + 2] = p.z;
    }
    int marco(int i) => m.marco[usa[i]];
    V3 en(int i) => V3(px[i * 3], px[i * 3 + 1], px[i * 3 + 2]);
    final quito = List.filled(n, false), ancla = List.filled(n, false);
    for (final l in mechas) {
      for (final i in l) {
        quito[i] = true;
      }
    }
    final vivos = <int>[
      for (var k = 0; k < t.length; k += 3)
        if (!quito[t[k]]) ...[t[k], t[k + 1], t[k + 2]],
    ];
    var quedan = quito.where((q) => !q).length;

    // Los bordes: lados de una sola cara.
    final lados = <int, int>{};
    for (var k = 0; k < vivos.length; k += 3) {
      for (var e = 0; e < 3; e++) {
        final a = vivos[k + e], b = vivos[k + (e + 1) % 3], q = a < b ? a * n + b : b * n + a;
        lados[q] = (lados[q] ?? 0) + 1;
      }
    }
    lados.forEach((q, c) {
      if (c != 2) ancla[q ~/ n] = ancla[q % n] = true;
    });
    for (var i = 0; i < n; i++) {
      if (fijo(marco(i))) ancla[i] = true;
    }

    // Lo que se aparta de las caras que tenía alrededor (la suma de los planos, de diez números cada una).
    final qs = Float64List(n * 10);
    for (var k = 0; k < vivos.length; k += 3) {
      final a = vivos[k], b = vivos[k + 1], c = vivos[k + 2];
      final x = (en(b) - en(a)).cruz(en(c) - en(a)), l = x.largo;
      if (l < 1e-14) continue;
      final u = x * (1 / l), d = -u.punto(en(a));
      final v = [u.x * u.x, u.x * u.y, u.x * u.z, u.x * d, u.y * u.y, u.y * u.z, u.y * d, u.z * u.z, u.z * d, d * d];
      for (final i in [a, b, c]) {
        for (var e = 0; e < 10; e++) {
          qs[i * 10 + e] += v[e] * l;
        }
      }
    }
    double error(int de, int a) {
      final x = px[a * 3], y = px[a * 3 + 1], z = px[a * 3 + 2], q = de * 10;
      final p = qs[q] * x * x + 2 * qs[q + 1] * x * y + 2 * qs[q + 2] * x * z + 2 * qs[q + 3] * x + qs[q + 4] * y * y + 2 * qs[q + 5] * y * z + 2 * qs[q + 6] * y + qs[q + 7] * z * z + 2 * qs[q + 8] * z + qs[q + 9];
      final i = usa[de], j = usa[a], dx = x - px[de * 3], dy = y - px[de * 3 + 1], dz = z - px[de * 3 + 2], l2 = dx * dx + dy * dy + dz * dz;
      // Donde cambia el color o hay curva, cuesta más.
      var c = 0.0, r = 0.0;
      for (var e = 0; e < 3; e++) {
        c += pow(m.col[i * 3 + e] - m.col[j * 3 + e], 2);
        r += pow(m.nor[i * 3 + e] - m.nor[j * 3 + e], 2);
      }
      return p.abs() + l2 * (c * .02 + r * .0006) + l2 * l2 * .02;
    }

    var ahora = vivos;
    for (var vez = 0; vez < 40 && quedan > meta; vez++) {
      // Las caras de cada punto.
      final desde = Int32List(n + 1);
      for (final i in ahora) {
        desde[i + 1]++;
      }
      for (var i = 0; i < n; i++) {
        desde[i + 1] += desde[i];
      }
      final va = Int32List.fromList(desde), caras = Int32List(ahora.length);
      for (var k = 0; k < ahora.length; k++) {
        caras[va[ahora[k]]++] = k ~/ 3;
      }
      final mejor = Int32List(n)..fillRange(0, n, -1), cuesta = Float64List(n), l = <int>[];
      for (var i = 0; i < n; i++) {
        if (ancla[i] || desde[i] == desde[i + 1]) continue;
        final blanca = m.uv[usa[i] * 2] == ConstructorMalla.blanco.dx;
        var mas = double.infinity;
        for (var f = desde[i]; f < desde[i + 1]; f++) {
          for (var e = 0; e < 3; e++) {
            final a = ahora[caras[f] * 3 + e];
            if (a == i || marco(a) != marco(i) || (m.uv[usa[a] * 2] == ConstructorMalla.blanco.dx) != blanca) continue;
            final v = error(i, a);
            if (v < mas) {
              mas = v;
              mejor[i] = a;
            }
          }
        }
        if (mejor[i] < 0) continue;
        cuesta[i] = mas;
        l.add(i);
      }
      if (l.isEmpty) break;
      l.sort((a, b) => cuesta[a].compareTo(cuesta[b]));
      final tocado = Uint8List(n), pasa = List.generate(n, (i) => i);
      var hechos = 0;
      // Por tandas: solo los más baratos, y que no se toquen entre sí.
      final tope = min(quedan - meta, l.length ~/ 2 + 1);
      for (final i in l.take(l.length * 3 ~/ 4 + 1)) {
        if (hechos >= tope) break;
        final a = mejor[i];
        if (tocado[i] != 0 || tocado[a] != 0) continue;
        var bien = true;
        for (var f = desde[i]; f < desde[i + 1] && bien; f++) {
          final k = caras[f] * 3, x = ahora[k], y = ahora[k + 1], z = ahora[k + 2];
          if (x == a || y == a || z == a) continue;
          final antes = (en(y) - en(x)).cruz(en(z) - en(x)), p = x == i ? en(a) : en(x), q = y == i ? en(a) : en(y), r = z == i ? en(a) : en(z), luego = (q - p).cruz(r - p);
          if (antes.largo > 1e-13 && luego.punto(antes) < .35 * luego.largo * antes.largo) bien = false;
        }
        if (!bien) continue;
        pasa[i] = a;
        for (var e = 0; e < 10; e++) {
          qs[a * 10 + e] += qs[i * 10 + e];
        }
        for (var f = desde[i]; f < desde[i + 1]; f++) {
          for (var e = 0; e < 3; e++) {
            tocado[ahora[caras[f] * 3 + e]] = 1;
          }
        }
        hechos++;
      }
      if (hechos == 0) break;
      quedan -= hechos;
      final otros = <int>[];
      for (var k = 0; k < ahora.length; k += 3) {
        final a = pasa[ahora[k]], b = pasa[ahora[k + 1]], c = pasa[ahora[k + 2]];
        if (a == b || b == c || a == c) continue;
        otros
          ..add(a)
          ..add(b)
          ..add(c);
      }
      ahora = otros;
    }
    return MallaCorta._de(m, [for (final i in ahora) usa[i]]);
  }
}

/// [Escena.agregar] para cuando hay mucha gente a la vista (el Impostor): la misma luz y las mismas sombras, con mallas
/// recortadas y sin probar cada punto contra cada brazo de los demás, sino solo contra los que de verdad le quedan cerca.
extension EscenaAprisa on Escena {
  static final _k = Float64List(256 * 21), _bu = Float64List(80 * 4), _desde = Int32List(257), _cuales = Int32List(256 * 80);

  void agregarAprisa(MallaCorta q, List<Marco> marcos, Camara cam, {Tono tinte = (1, 1, 1), List<double>? adelanto, List<Bulto> bultos = const [], int quien = 0, required List<int> grupos}) {
    final m = q.de, usa = q.usa, n = usa.length, base = _nv;
    if (_nv + n > Escena._max) return;
    final c = cam.marco, o = cam.o, k = _k, bu = _bu, nb = min(bultos.length, 80);
    final sx = luz.punto(c.ex), sy = luz.punto(c.ey), sz = luz.punto(c.ez);
    for (var i = 0; i < nb; i++) {
      final b = bultos[i], d = b.o - o;
      bu[i * 4] = d.punto(c.ex);
      bu[i * 4 + 1] = d.punto(c.ey);
      bu[i * 4 + 2] = d.punto(c.ez);
      bu[i * 4 + 3] = b.r * b.r * 1.9;
    }
    var van = 0;
    for (var i = 0; i < marcos.length; i++) {
      final f = marcos[i], j = i * 21, r = q._radio[i] + .04;
      _desde[i] = van;
      if (q._radio[i] == 0) continue;
      final d = f.o - o;
      k[j] = f.ex.punto(c.ex);
      k[j + 1] = f.ey.punto(c.ex);
      k[j + 2] = f.ez.punto(c.ex);
      k[j + 3] = d.punto(c.ex);
      k[j + 4] = f.ex.punto(c.ey);
      k[j + 5] = f.ey.punto(c.ey);
      k[j + 6] = f.ez.punto(c.ey);
      k[j + 7] = d.punto(c.ey);
      k[j + 8] = f.ex.punto(c.ez);
      k[j + 9] = f.ey.punto(c.ez);
      k[j + 10] = f.ez.punto(c.ez);
      k[j + 11] = d.punto(c.ez);
      k[j + 12] = f.ex.punto(luz);
      k[j + 13] = f.ey.punto(luz);
      k[j + 14] = f.ez.punto(luz);
      k[j + 15] = f.ex.punto(contra);
      k[j + 16] = f.ey.punto(contra);
      k[j + 17] = f.ez.punto(contra);
      k[j + 18] = f.ex.y;
      k[j + 19] = f.ey.y;
      k[j + 20] = f.ez.y;
      final g = grupos[i];
      for (var b = 0; b < nb; b++) {
        if (bultos[b].quien == quien && bultos[b].grupo == g) continue;
        final dx = bu[b * 4] - k[j + 3], dy = bu[b * 4 + 1] - k[j + 7], dz = bu[b * 4 + 2] - k[j + 11], t = dx * sx + dy * sy + dz * sz;
        if (t + r < .03) continue;
        final e = sqrt(max(0, dx * dx + dy * dy + dz * dz - t * t)) - r;
        if (e > 0 && e * e >= bu[b * 4 + 3]) continue;
        // La de los que no están pegados casi no se nota.
        if (t - r > 1.6) continue;
        _cuales[van++] = b;
      }
    }
    _desde[marcos.length] = van;
    final lx = sx, ly = sy, lz = sz - 1, il = 1 / sqrt(lx * lx + ly * ly + lz * lz);
    final (tr, tg, tb) = tinte;
    final pos = m.pos, nor = m.nor, uv = m.uv, col = m.col, bri = m.brillo, mar = m.marco;
    final foco = cam.foco, cx = cam.cx, cy = cam.cy, corr = corre;
    for (var w = 0; w < n; w++) {
      final i = usa[w], mi = mar[i], j = mi * 21, p = i * 3, s = base + w;
      final x = pos[p], y = pos[p + 1], z = pos[p + 2];
      final vz = k[j + 8] * x + k[j + 9] * y + k[j + 10] * z + k[j + 11];
      _prof[s] = vz;
      _uv[s * 2] = uv[i * 2] + corr;
      _uv[s * 2 + 1] = uv[i * 2 + 1];
      if (vz < .05) continue;
      final f = foco / vz;
      final vx = k[j] * x + k[j + 1] * y + k[j + 2] * z + k[j + 3], vy = k[j + 4] * x + k[j + 5] * y + k[j + 6] * z + k[j + 7];
      _xy[s * 2] = cx + f * vx;
      _xy[s * 2 + 1] = cy - f * vy;
      final nx = nor[p], ny = nor[p + 1], nz = nor[p + 2];
      final wx = k[j] * nx + k[j + 1] * ny + k[j + 2] * nz, wy = k[j + 4] * nx + k[j + 5] * ny + k[j + 6] * nz, wz = k[j + 8] * nx + k[j + 9] * ny + k[j + 10] * nz;
      final l = k[j + 12] * nx + k[j + 13] * ny + k[j + 14] * nz;
      var dif = l > -.25 ? (l + .25) / 1.25 : 0.0, tapa = 1.0;
      // Lo que mira hacia otro lado casi no se ve: sin sombra.
      if (dif > .05 && wx * vx + wy * vy + wz * vz < .25 * vz) {
        for (var h = _desde[mi], fin = _desde[mi + 1]; h < fin; h++) {
          final b = _cuales[h] * 4;
          final dx = bu[b] - vx, dy = bu[b + 1] - vy, dz = bu[b + 2] - vz;
          final t = dx * sx + dy * sy + dz * sz;
          if (t < .03) continue;
          final e2 = dx * dx + dy * dy + dz * dz - t * t, r2 = bu[b + 3];
          if (e2 >= r2) continue;
          tapa *= 1 - .72 * (1 - e2 / r2) / (1 + t * 1.2);
        }
        dif *= tapa;
      }
      final r = k[j + 15] * nx + k[j + 16] * ny + k[j + 17] * nz, a = k[j + 18] * nx + k[j + 19] * ny + k[j + 20] * nz;
      final borde = r > 0 ? r * (1 - (wz > 0 ? 0 : -wz)) : 0.0;
      var h = (wx * lx + wy * ly + wz * lz) * il;
      if (h < 0) h = 0;
      h *= h;
      h *= h;
      h *= h;
      h *= h;
      final e = h * bri[i] * tapa;
      final amb = .39 + .07 * a, foc = .63 * dif;
      final rr = col[p] * tr * (amb * .97 + foc * 1.03 + .24 * borde) + e;
      final gg = col[p + 1] * tg * (amb * .97 + foc * .985 + .27 * borde) + e;
      final bb = col[p + 2] * tb * (amb * 1.10 + foc * .93 + .35 * borde) + e;
      _col[s] = 0xff000000 | (rr >= 1 ? 255 : (rr * 255).toInt()) << 16 | (gg >= 1 ? 255 : (gg * 255).toInt()) << 8 | (bb >= 1 ? 255 : (bb * 255).toInt());
    }
    _nv += n;
    final tri = q.tri;
    for (var t = 0; t < tri.length && _nt < Escena._maxTri; t += 3) {
      final a = base + tri[t], b = base + tri[t + 1], d = base + tri[t + 2];
      final za = _prof[a], zb = _prof[b], zd = _prof[d];
      if (za < .05 || zb < .05 || zd < .05) continue;
      final ax = _xy[a * 2], ay = _xy[a * 2 + 1];
      if ((_xy[b * 2] - ax) * (_xy[d * 2 + 1] - ay) - (_xy[b * 2 + 1] - ay) * (_xy[d * 2] - ax) <= 0) continue;
      final z = (((za + zb + zd) / 3 - (adelanto == null ? 0 : adelanto[mar[usa[tri[t]]]])) * 1000).toInt();
      _idx[_nt * 3] = a;
      _idx[_nt * 3 + 1] = b;
      _idx[_nt * 3 + 2] = d;
      _cubetaDe[_nt++] = z < 0 ? 0 : (z >= Escena._cubetas ? Escena._cubetas - 1 : z);
    }
  }
}
