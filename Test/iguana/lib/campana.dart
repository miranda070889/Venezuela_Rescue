part of 'duelo.dart';

/// Campaña en línea: los mismos dos jugadores, misión tras misión, sumando la XP de cada duelo.
///
/// El anfitrión la crea y recibe un código; el otro lo escribe para unirse. Cada misión es un
/// duelo normal (la misma [Partida] y el mismo [Duelo] que el PVP) en la sala `{código}_m{N}`.
/// Al terminar, cada uno anota sus puntos y la campaña pasa a la misión siguiente. Las misiones
/// son las que estén abiertas en línea ([misionesEnLinea]): al abrir una nueva, las campañas
/// que ya habían terminado siguen con ella.
///
/// Realtime Database (bajo venezuela_rescue/):
///   campanas/{código}  {creada, a: jugador, b: jugador, mision: N,
///                       xp: {uid: {m1: puntos, m2: …}}, listos: {uid: N}}
/// Las claves de las misiones llevan letra ('m1'): con números, Firebase las vuelve una lista.

/// Letras del código: sin las que se confunden (0 y O, 1, I y L).
const letrasCodigo = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789', largoCodigo = 6;

String codigoCampana([Random? rnd]) {
  final r = rnd ?? Random.secure();
  return String.fromCharCodes([for (var k = 0; k < largoCodigo; k++) letrasCodigo.codeUnitAt(r.nextInt(letrasCodigo.length))]);
}

/// Lo que escribe la persona: sin espacios, en mayúsculas.
String limpiarCodigo(String s) => s.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

/// Las misiones de la campaña, en orden.
List<int> get misionesCampana => [...misionesEnLinea]..sort();

/// La que sigue a [m] (0 si era la última abierta).
int siguienteMision(int m) => misionesCampana.firstWhere((n) => n > m, orElse: () => 0);

/// La sala de la partida de cada misión de una campaña.
String salaCampana(String codigo, int mision) => '${codigo}_m$mision';

class Campana {
  const Campana({required this.codigo, required this.a, this.b, required this.mision, this.xp = const {}, this.listos = const {}});

  final String codigo;

  /// [a] la creó; [b] se unió con el código (null: todavía no llega).
  final Jugador a;
  final Jugador? b;

  /// La misión que toca. Más allá de la última abierta, la campaña terminó (por ahora).
  final int mision;

  /// Puntos de cada uno en cada misión que ya jugó.
  final Map<String, Map<int, int>> xp;

  /// En qué misión dijo cada uno "listo".
  final Map<String, int> listos;

  static Campana? deMapa(String codigo, Object? v) {
    if (v is! Map) return null;
    final a = Jugador.deMapa(v['a']);
    final m = v['mision'];
    if (a == null || m is! int) return null;
    final xp = <String, Map<int, int>>{};
    final x = v['xp'];
    if (x is Map) {
      for (final e in x.entries) {
        if (e.key is! String || e.value is! Map) continue;
        xp[e.key as String] = {
          for (final p in (e.value as Map).entries)
            if (p.key is String && (p.key as String).startsWith('m') && p.value is int) int.tryParse((p.key as String).substring(1)) ?? 0: p.value as int,
        };
      }
    }
    final l = v['listos'];
    return Campana(
      codigo: codigo,
      a: a,
      b: Jugador.deMapa(v['b']),
      mision: m,
      xp: xp,
      listos: {if (l is Map) for (final e in l.entries) if (e.key is String && e.value is int) e.key as String: e.value as int},
    );
  }

  bool tiene(String uid) => a.uid == uid || b?.uid == uid;

  /// El otro jugador (null si todavía no se unió).
  Jugador? rivalDe(String uid) => a.uid == uid ? b : a;

  /// Ya se jugaron todas las misiones abiertas.
  bool get terminada => !misionesCampana.contains(mision);

  int? puntos(String uid, int mision) => xp[uid]?[mision];
  int total(String uid) => xp[uid]?.values.fold<int>(0, (s, p) => s + p) ?? 0;

  /// Los dos dijeron "listo" para la misión que toca: empieza.
  bool get arrancan => b != null && !terminada && listos[a.uid] == mision && listos[b!.uid] == mision;
}

/// Una campaña recién creada.
Map<String, Object?> nuevaCampana(Jugador a) => {'a': a.aMapa(), 'mision': misionesCampana.first};

/// Entrar con el código. Si ya estaba adentro (vuelve a entrar), no cambia nada; si hay lugar,
/// queda como [Campana.b]; si ya son dos, null.
Map<String, Object?>? unirseACampana(Map<Object?, Object?> v, Jugador yo) {
  final a = Jugador.deMapa(v['a']), b = Jugador.deMapa(v['b']);
  if (a == null) return null;
  if (a.uid == yo.uid || b?.uid == yo.uid) return {for (final e in v.entries) '${e.key}': e.value};
  if (b != null) return null;
  return {for (final e in v.entries) '${e.key}': e.value, 'b': yo.aMapa()};
}

/// Anota los puntos de [uid] en [mision] (solo la primera vez) y, si era la que tocaba, pasa a
/// la siguiente: el que termina primero no espera al otro, que anota los suyos al terminar.
Map<String, Object?> anotarEnCampana(Map<Object?, Object?> v, String uid, int mision, int puntos) {
  final c = {for (final e in v.entries) '${e.key}': e.value};
  final xp = {for (final e in ((c['xp'] as Map?) ?? const {}).entries) '${e.key}': e.value};
  final mias = {for (final e in ((xp[uid] as Map?) ?? const {}).entries) '${e.key}': e.value};
  mias.putIfAbsent('m$mision', () => puntos);
  xp[uid] = mias;
  c['xp'] = xp;
  if (c['mision'] == mision) {
    final s = siguienteMision(mision);
    c['mision'] = s == 0 ? mision + 1 : s;
  }
  return c;
}
