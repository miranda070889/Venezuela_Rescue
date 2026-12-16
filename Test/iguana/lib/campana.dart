part of 'duelo.dart';

/// Campaña en línea: los mismos dos jugadores, ronda tras ronda, sumando la XP de cada duelo.
///
/// El anfitrión la crea y recibe un código; el otro lo escribe para unirse. Cada ronda es un
/// duelo normal (la misma [Partida] y el mismo [Duelo] que el PVP) en la sala `{código}_r{N}`,
/// en la misión que escojan (cualquiera de las abiertas en línea, aunque ya la hayan jugado):
/// al terminar una, queda propuesta la siguiente, y cualquiera de los dos puede cambiarla.
///
/// Las vidas no se renuevan: cada uno empieza la ronda con las que terminó la anterior (para
/// recuperarlas hay que juntar mangos). El que se queda sin vidas pierde la campaña.
///
/// Realtime Database (bajo venezuela_rescue/):
///   campanas/{código}  {creada, a: jugador, b: jugador, ronda: N, mision: M,
///                       xp: {uid: {r1: puntos, r2: …}}, rondas: {r1: M, …},
///                       vidas: {uid: V}, listos: {uid: N}}
/// Las claves llevan letra ('r1'): con números, Firebase las vuelve una lista. Las campañas de
/// antes (misión tras misión) traen 'm1'…: la ronda N fue la misión N.

/// Letras del código: sin las que se confunden (0 y O, 1, I y L).
const letrasCodigo = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789', largoCodigo = 6;

String codigoCampana([Random? rnd]) {
  final r = rnd ?? Random.secure();
  return String.fromCharCodes([for (var k = 0; k < largoCodigo; k++) letrasCodigo.codeUnitAt(r.nextInt(letrasCodigo.length))]);
}

/// Lo que escribe la persona: sin espacios, en mayúsculas.
String limpiarCodigo(String s) => s.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

/// Las misiones que se pueden jugar en la campaña, en orden.
List<int> get misionesCampana => [...misionesEnLinea]..sort();

/// La que se propone después de [m]: la siguiente abierta (después de la última, la primera).
int siguienteMision(int m) => misionesCampana.firstWhere((n) => n > m, orElse: () => misionesCampana.first);

/// La sala de la partida de cada ronda de una campaña.
String salaCampana(String codigo, int ronda) => '${codigo}_r$ronda';

/// Con cuántas vidas empieza cada uno la campaña.
const vidasCampana = vidasInicio;

class Campana {
  const Campana({
    required this.codigo,
    required this.a,
    this.b,
    required this.mision,
    int? ronda,
    this.xp = const {},
    this.rondas = const {},
    this.vidas = const {},
    this.listos = const {},
  }) : ronda = ronda ?? mision;

  final String codigo;

  /// [a] la creó; [b] se unió con el código (null: todavía no llega).
  final Jugador a;
  final Jugador? b;

  /// La ronda que toca y la misión escogida para ella.
  final int ronda, mision;

  /// Puntos de cada uno en cada ronda que ya jugó.
  final Map<String, Map<int, int>> xp;

  /// Qué misión fue cada ronda jugada.
  final Map<int, int> rondas;

  /// Las vidas con que terminó cada uno su última ronda (sin anotar: [vidasCampana]).
  final Map<String, int> vidas;

  /// En qué ronda dijo cada uno "listo".
  final Map<String, int> listos;

  static Map<int, int> _porRonda(Map<dynamic, dynamic> m) => {
    for (final p in m.entries)
      if (p.key is String && (p.key as String).length > 1 && 'rm'.contains((p.key as String)[0]) && p.value is int && int.tryParse((p.key as String).substring(1)) != null)
        int.parse((p.key as String).substring(1)): p.value as int,
  };

  static Campana? deMapa(String codigo, Object? v) {
    if (v is! Map) return null;
    final a = Jugador.deMapa(v['a']);
    final m = v['mision'], r = v['ronda'];
    if (a == null || m is! int) return null;
    final xp = <String, Map<int, int>>{};
    final x = v['xp'];
    if (x is Map) {
      for (final e in x.entries) {
        if (e.key is! String || e.value is! Map) continue;
        xp[e.key as String] = _porRonda(e.value as Map);
      }
    }
    final rs = v['rondas'], vi = v['vidas'], l = v['listos'];
    return Campana(
      codigo: codigo,
      a: a,
      b: Jugador.deMapa(v['b']),
      // Las de antes: la ronda N fue la misión N, y la que tocaba es la ronda que toca.
      ronda: r is int ? r : m,
      mision: r is int || misionesCampana.contains(m) ? m : misionesCampana.first,
      xp: xp,
      rondas: {
        if (r is! int)
          for (final p in xp.values)
            for (final n in p.keys) n: n,
        if (rs is Map) ..._porRonda(rs),
      },
      vidas: {if (vi is Map) for (final e in vi.entries) if (e.key is String && e.value is int) e.key as String: e.value as int},
      listos: {if (l is Map) for (final e in l.entries) if (e.key is String && e.value is int) e.key as String: e.value as int},
    );
  }

  bool tiene(String uid) => a.uid == uid || b?.uid == uid;

  /// El otro jugador (null si todavía no se unió).
  Jugador? rivalDe(String uid) => a.uid == uid ? b : a;

  /// Las vidas con que [uid] empieza la próxima ronda.
  int vidasDe(String uid) => vidas[uid] ?? vidasCampana;

  /// Alguno se quedó sin vidas: la campaña terminó.
  bool get terminada => vidasDe(a.uid) <= 0 || (b != null && vidasDe(b!.uid) <= 0);

  /// Quién ganó la campaña (null: sigue, o empate). El que se quedó sin vidas pierde; si se
  /// quedaron los dos, gana el que sumó más XP.
  Jugador? get ganador {
    final o = b;
    if (!terminada || o == null) return null;
    final va = vidasDe(a.uid), vb = vidasDe(o.uid);
    if (va > 0) return a;
    if (vb > 0) return o;
    final ta = total(a.uid), tb = total(o.uid);
    return ta == tb ? null : (ta > tb ? a : o);
  }

  /// Puntos de [uid] en la ronda [r].
  int? puntosRonda(String uid, int r) => xp[uid]?[r];

  /// Puntos de [uid] sumando todas las veces que jugó [mision] (null: nunca la jugó).
  int? puntos(String uid, int mision) {
    final p = xp[uid];
    if (p == null) return null;
    final enEsa = [for (final e in p.entries) if (rondas[e.key] == mision) e.value];
    return enEsa.isEmpty ? null : enEsa.fold<int>(0, (s, n) => s + n);
  }

  /// Cuántas veces se jugó [mision] en la campaña.
  int vecesJugada(int mision) => rondas.values.where((m) => m == mision).length;

  int total(String uid) => xp[uid]?.values.fold<int>(0, (s, p) => s + p) ?? 0;

  /// Los dos dijeron "listo" para la ronda que toca: empieza.
  bool get arrancan => b != null && !terminada && listos[a.uid] == ronda && listos[b!.uid] == ronda;
}

/// Una campaña recién creada.
Map<String, Object?> nuevaCampana(Jugador a) => {'a': a.aMapa(), 'ronda': 1, 'mision': misionesCampana.first};

/// Las de antes no tenían ronda: se le pone (la ronda N fue la misión N).
Map<String, Object?> _conRonda(Map<Object?, Object?> v) {
  final c = {for (final e in v.entries) '${e.key}': e.value};
  if (c['ronda'] is! int) {
    final x = Campana.deMapa('', c);
    if (x != null) {
      c['ronda'] = x.ronda;
      c['mision'] = x.mision;
      c['xp'] = {for (final e in x.xp.entries) e.key: {for (final p in e.value.entries) 'r${p.key}': p.value}};
      c['rondas'] = {for (final e in x.rondas.entries) 'r${e.key}': e.value};
    }
  }
  return c;
}

/// Entrar con el código. Si ya estaba adentro (vuelve a entrar), no cambia nada; si hay lugar,
/// queda como [Campana.b]; si ya son dos, null.
Map<String, Object?>? unirseACampana(Map<Object?, Object?> v, Jugador yo) {
  final a = Jugador.deMapa(v['a']), b = Jugador.deMapa(v['b']);
  if (a == null) return null;
  if (a.uid == yo.uid || b?.uid == yo.uid) return {for (final e in v.entries) '${e.key}': e.value};
  if (b != null) return null;
  return {for (final e in v.entries) '${e.key}': e.value, 'b': yo.aMapa()};
}

/// Cambia la misión de la ronda que toca (si sigue siendo [ronda]): los dos vuelven a decir
/// "listo".
Map<String, Object?> elegirEnCampana(Map<Object?, Object?> v, int ronda, int mision) {
  final c = _conRonda(v);
  if (c['ronda'] != ronda || !misionesCampana.contains(mision)) return c;
  if (c['mision'] != mision) {
    c['mision'] = mision;
    c.remove('listos');
  }
  return c;
}

/// Anota los puntos de [uid] en [ronda] (solo la primera vez), qué misión fue y con cuántas
/// vidas quedó; si era la que tocaba, pasa a la siguiente ronda (con la misión que sigue
/// propuesta): el que termina primero no espera al otro, que anota los suyos al terminar.
Map<String, Object?> anotarEnCampana(Map<Object?, Object?> v, String uid, int ronda, int mision, int puntos, int vidas) {
  final c = _conRonda(v);
  final xp = {for (final e in ((c['xp'] as Map?) ?? const {}).entries) '${e.key}': e.value};
  final mias = {for (final e in ((xp[uid] as Map?) ?? const {}).entries) '${e.key}': e.value};
  if (mias.containsKey('r$ronda')) return c;
  mias['r$ronda'] = puntos;
  xp[uid] = mias;
  c['xp'] = xp;
  c['rondas'] = {for (final e in ((c['rondas'] as Map?) ?? const {}).entries) '${e.key}': e.value, 'r$ronda': mision};
  c['vidas'] = {for (final e in ((c['vidas'] as Map?) ?? const {}).entries) '${e.key}': e.value, uid: max(0, vidas)};
  if (c['ronda'] == ronda) {
    c['ronda'] = ronda + 1;
    c['mision'] = siguienteMision(mision);
  }
  return c;
}
