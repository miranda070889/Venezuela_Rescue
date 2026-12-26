part of '../calle.dart';

/// Lo mismo que hace [CasaDibujada] al pintar La Casa, sin andar creando listas por cada cara: para cuando hay seis
/// peleadores a la vista. Lo comprueba test/impostor_dibujo_test.dart: el dibujo sale igual, punto por punto.
extension CasaAprisa on Calle {
  static final _q = Float64List(4 * 5);

  /// Como [CasaDibujada._trozo].
  void _trozoAprisa(_Trozo t) {
    final k = t.k, o = _cam.o, c = t.centro, dx = c.x - o.x, dy = c.y - o.y, dz = c.z - o.z;
    if (!k.siempre && k.n.x * (o.x - k.a.x) + k.n.y * (o.y - k.a.y) + k.n.z * (o.z - k.a.z) >= 0) return;
    final lejos = sqrt(dx * dx + dy * dy + dz * dz), r = t.radio, m = _cam.marco, ex = m.ex, ey = m.ey, ez = m.ez;
    if (lejos > k.lejos || r * _cam.foco < lejos * (lejos > 25 ? 2.6 : 1.1) * suelta) return;
    final z = dx * ez.x + dy * ez.y + dz * ez.z, x = dx * ex.x + dy * ex.y + dz * ex.z, y = dx * ey.x + dy * ey.y + dz * ey.z, a = r * 1.8;
    if (!(z > -r && x > -_izq * z - a && x < _der * z + a && y < _arr * z + a && y > -_aba * z - a)) return;
    if (!_toca(t) || _escondidaAprisa(t)) return;
    final p = t.p, n = p.length;
    // Entera en la vista, no hay nada que recortar.
    var entera = n <= 4;
    for (var i = 0; entera && i < n; i++) {
      final e = p[i], ux = e[0] - o.x, uy = e[1] - o.y, uz = e[2] - o.z, j = i * 5;
      final vx = ux * ex.x + uy * ex.y + uz * ex.z, vy = ux * ey.x + uy * ey.y + uz * ey.z, vz = ux * ez.x + uy * ez.y + uz * ez.z;
      if (vz - .12 < 0 || vx + _izq * vz < 0 || _der * vz - vx < 0 || _arr * vz - vy < 0 || vy + _aba * vz < 0) entera = false;
      _q[j] = vx;
      _q[j + 1] = vy;
      _q[j + 2] = vz;
      _q[j + 3] = e[3];
      _q[j + 4] = e[4];
    }
    final velo = t.hoja != null && t.hoja!.$1 == traslucida ? .22 : _velos[k] ?? 1.0, color = (255 * velo).round() << 24 | k.color;
    _fino = (_adentro && !t.liso ? .006 * _apuro : .014) * suelta;
    if (entera) {
      for (var i = 1; i < n - 1; i++) {
        final u = i * 5, v = u + 5;
        _parte(_q[0], _q[1], _q[2], _q[3], _q[4], _q[u], _q[u + 1], _q[u + 2], _q[u + 3], _q[u + 4], _q[v], _q[v + 1], _q[v + 2], _q[v + 3], _q[v + 4], color, 0);
      }
      return;
    }
    var l = [for (final e in p) _punto(V3(e[0], e[1], e[2]), e[3], e[4])];
    for (final f in _bordes) {
      l = Calle._corta(l, f);
      if (l.length < 3) return;
    }
    for (var i = 1; i < l.length - 1; i++) {
      final g = l[0], u = l[i], v = l[i + 1];
      _parte(g[0], g[1], g[2], g[3], g[4], u[0], u[1], u[2], u[3], u[4], v[0], v[1], v[2], v[3], v[4], color, 0);
    }
  }

  /// Como [Calle._triangulo].
  void _parte(double ax, double ay, double az, double au, double av, double bx, double by, double bz, double bu, double bv, double cx, double cy, double cz, double cu, double cv, int color, int nivel) {
    final foco = _cam.foco, ux = ax / az, uy = ay / az, vx = bx / bz, vy = by / bz, wx = cx / cz, wy = cy / cz;
    if (nivel < 16) {
      double falla(double x, double y, double p, double q) => foco * sqrt(x * x + y * y) * ((p > q ? p / q : q / p) - 1);
      final ab = falla(ux - vx, uy - vy, az, bz), bc = falla(vx - wx, vy - wy, bz, cz), ca = falla(wx - ux, wy - uy, cz, az), m = max(ab, max(bc, ca));
      if (m > foco * _fino) {
        if (m == ab) {
          final t = (sqrt(az * bz) - az) / (bz - az), x = ax + (bx - ax) * t, y = ay + (by - ay) * t, z = az + (bz - az) * t, u = au + (bu - au) * t, v = av + (bv - av) * t;
          _parte(ax, ay, az, au, av, x, y, z, u, v, cx, cy, cz, cu, cv, color, nivel + 1);
          _parte(x, y, z, u, v, bx, by, bz, bu, bv, cx, cy, cz, cu, cv, color, nivel + 1);
        } else if (m == bc) {
          final t = (sqrt(bz * cz) - bz) / (cz - bz), x = bx + (cx - bx) * t, y = by + (cy - by) * t, z = bz + (cz - bz) * t, u = bu + (cu - bu) * t, v = bv + (cv - bv) * t;
          _parte(bx, by, bz, bu, bv, x, y, z, u, v, ax, ay, az, au, av, color, nivel + 1);
          _parte(x, y, z, u, v, cx, cy, cz, cu, cv, ax, ay, az, au, av, color, nivel + 1);
        } else {
          final t = (sqrt(cz * az) - cz) / (az - cz), x = cx + (ax - cx) * t, y = cy + (ay - cy) * t, z = cz + (az - cz) * t, u = cu + (au - cu) * t, v = cv + (av - cv) * t;
          _parte(cx, cy, cz, cu, cv, x, y, z, u, v, bx, by, bz, bu, bv, color, nivel + 1);
          _parte(x, y, z, u, v, ax, ay, az, au, av, bx, by, bz, bu, bv, color, nivel + 1);
        }
        return;
      }
    }
    if (_n + 3 > Calle._tope) return;
    final x0 = _cam.cx, y0 = _cam.cy, j = _n * 2;
    var q = foco / az;
    _xy[j] = x0 + ax * q;
    _xy[j + 1] = y0 - ay * q;
    q = foco / bz;
    _xy[j + 2] = x0 + bx * q;
    _xy[j + 3] = y0 - by * q;
    q = foco / cz;
    _xy[j + 4] = x0 + cx * q;
    _xy[j + 5] = y0 - cy * q;
    _uv[j] = au;
    _uv[j + 1] = av;
    _uv[j + 2] = bu;
    _uv[j + 3] = bv;
    _uv[j + 4] = cu;
    _uv[j + 5] = cv;
    _col[_n++] = color;
    _col[_n++] = color;
    _col[_n++] = color;
  }

  /// Como [CasaDibujada._escondida].
  bool _escondidaAprisa(_Trozo t) {
    final o = _cam.o, ox = o.x, oy = o.y, oz = o.z, p = t.p;
    sigue:
    for (var i = 0; i < _tapias.length; i++) {
      final m = _tapias[i];
      for (var j = 0; j < p.length; j++) {
        final q = p[j], dx = q[0] - ox, dy = q[1] - oy, dz = q[2] - oz;
        var a = .0, b = 1.0;
        for (var e = 0; e < 3; e++) {
          final s = e == 0 ? ox : (e == 1 ? oz : oy), d = e == 0 ? dx : (e == 1 ? dz : dy), m0 = e == 0 ? m.x0 : (e == 1 ? m.z0 : m.y0), m1 = e == 0 ? m.x1 : (e == 1 ? m.z1 : m.y1);
          if (d < 1e-9 && d > -1e-9) {
            if (s > m0 && s < m1) continue;
            continue sigue;
          }
          final u = (m0 - s) / d, v = (m1 - s) / d, bajo = u < v ? u : v, alto = u < v ? v : u;
          if (bajo > a) a = bajo;
          if (alto < b) b = alto;
          if (a >= b) continue sigue;
        }
        final l = 1 - a;
        if (l * l * (dx * dx + dy * dy + dz * dz) <= .25) continue sigue;
      }
      if (i > 0) {
        _tapias[i] = _tapias[0];
        _tapias[0] = m;
      }
      return true;
    }
    return false;
  }

  /// [CasaDibujada.tapan] para varios a la vez: lo que es igual para todos se mira una sola vez.
  List<Tapan> tapanTodos(List<(V3, Rect)> l) {
    if (l.isEmpty) return const [];
    final o = _cam.o, m = _cam.marco, ez = m.ez, hondos = [for (final (p, _) in l) (p - o).punto(ez) + .04], tope = hondos.reduce(max);
    final r = [for (final _ in l) <_Trozo>[]];
    final cx = _cam.cx, cy = _cam.cy, foco = _cam.foco;
    for (final t in _arbol!.caras) {
      final k = t.k, a = k.n.x * (o.x - k.a.x) + k.n.y * (o.y - k.a.y) + k.n.z * (o.z - k.a.z);
      if (!k.siempre && a >= 0) continue;
      final dx = t.centro.x - o.x, dy = t.centro.y - o.y, dz = t.centro.z - o.z;
      if (dx * ez.x + dy * ez.y + dz * ez.z - t.radio > tope) continue;
      if (t.hoja case (final i, final paso)? when hojas[i] != paso) continue;
      if (!_aLaVista(t.centro, t.radio)) continue;
      List<Float64List>? p;
      for (var i = 0; i < l.length; i++) {
        final (q, caja) = l[i];
        if (a * (k.n.x * (q.x - k.a.x) + k.n.y * (q.y - k.a.y) + k.n.z * (q.z - k.a.z)) >= 0) continue;
        p ??= Calle._corta([for (final e in t.p) _punto(V3(e[0], e[1], e[2]), e[3], e[4])], _bordes.first);
        if (p.length < 3) break;
        final hondo = hondos[i];
        // Lo que ocupa en la pantalla, hasta donde está el cuerpo.
        var x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9, van = 0;
        void mira(double x, double y, double z) {
          final f = foco / z, u = cx + x * f, v = cy - y * f;
          x0 = min(x0, u);
          x1 = max(x1, u);
          y0 = min(y0, v);
          y1 = max(y1, v);
          van++;
        }

        for (var j = 0; j < p.length; j++) {
          final e = p[j], g = p[(j + 1) % p.length], fa = hondo - e[2], fb = hondo - g[2];
          if (fa >= 0) mira(e[0], e[1], e[2]);
          if ((fa >= 0) != (fb >= 0)) {
            final s = fa / (fa - fb);
            mira(e[0] + (g[0] - e[0]) * s, e[1] + (g[1] - e[1]) * s, e[2] + (g[2] - e[2]) * s);
          }
        }
        if (van >= 3 && x1 > caja.left && x0 < caja.right && y1 > caja.top && y0 < caja.bottom) r[i].add(t);
      }
    }
    return [for (var i = 0; i < l.length; i++) Tapan._(r[i], hondos[i])];
  }

  /// Para las pruebas: lo último que se dibujó.
  (List<double>, List<double>, List<int>) get ultimo => ([..._xy.take(_n * 2)], [..._uv.take(_n * 2)], [..._col.take(_n)]);
}
