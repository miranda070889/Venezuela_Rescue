/// Una carrera completa: las etapas, la salida, el minuto para llegar, los puntos y los autos de los demás.
///
/// Nadie gana ni pierde por su teléfono o su red: cada uno maneja en el suyo, su tiempo corre desde SU salida y es el que
/// él mismo avisa, y un auto del que no se sabe hace rato no choca.
///
/// En línea cada teléfono manda en su auto. Lo que se dice:
///   estado (12 por segundo): dónde va, a qué velocidad y qué daño lleva;
///   avisos: listo, largada (la hora de salir, la pone quien manda), llegué (con el tiempo), resultados (quien manda) y el
///   informe de lo que hizo (uno por etapa, al llegar).
/// Manda el puesto más bajo de los que siguen conectados.
library;

import 'dart:async';
import 'dart:math';

import '../duelo.dart' show BalaRival, Evento, Partida, PoseRival, RivalSeFue, TiroRival;
import 'fantasma.dart';
import 'fisica.dart';
import 'informe.dart';
import 'pista.dart';
import 'pronostico.dart';
import 'records.dart';
import 'reglas.dart';
import 'repeticion.dart';
import 'trazado.dart' show Azar;

enum Momento { espera, cuenta, corre, tabla, podio }

class Corredor {
  const Corredor(this.apodo, this.color, {this.uid = '', this.maquina = false});
  final String apodo, uid;
  final Color4 color;
  final bool maquina;
}

/// El auto de otro teléfono: se adelanta con su velocidad y se corrige sin saltos.
class _Lejano {
  double x = 0, y = 0, z = 0, vx = 0, vz = 0, rumbo = 0, gira = 0, ex = 0, ez = 0, er = 0, avance = 0;
  int t = 0;
  bool hay = false, presente = true;

  /// Corre en Ultra light: no choca nunca.
  bool solo = false;
}

abstract final class _Aviso {
  static const listo = 1, largada = 2, llegue = 3, resultados = 4, informe = 5, elegido = 6;
}

class Carrera {
  Carrera({required this.corredores, required this.yo, required this.etapasTotal, required this.semilla, required this.hora, this.canal, this.primera, this.solo = false, this.records, this.escogen = false, this.orden, this.alSalir}) : campeonato = Campeonato(corredores.length) {
    _sub = canal?.eventos.listen(_llega);
    if (solo) canal?.despacio();
    _preparar(0);
  }
  final List<Corredor> corredores;
  final int yo, etapasTotal, semilla;

  /// El Ultra light: en este teléfono no se ven los rivales, así que con él no choca nadie, ni en este ni en los otros. Todo
  /// lo demás (tiempos, puestos, y los choques entre los otros) sigue igual.
  final bool solo;

  /// Antes de cada etapa hay unos segundos para escoger los cauchos.
  final bool escogen;

  /// Ya dijo que está listo: la ventana de los cauchos no se ve más en esta etapa.
  bool _escogio = false;

  /// La cuenta que se ve con la pista ya delante (ms), y lo que falta de la ventana de los cauchos.
  static const _cuentaLocal = 3600, _cuentaLinea = 4600;
  bool get escogiendo => escogen && !_escogio && momento == Momento.cuenta && reloj < -_cuentaLocal;

  /// Mientras se escogen los cauchos la pista no se ve (ni se oye la lluvia): se sabría el clima antes de tiempo. Aparece con la
  /// cuenta, cuando todos están listos o se acabó el tiempo.
  bool get tapada => escogen && (momento == Momento.espera || momento == Momento.cuenta && reloj < -_cuentaLocal);
  int get quedaEscoger => max(0, (-reloj - _cuentaLocal) / 1000).ceil();

  /// Se pueden cambiar hasta que se da la salida.
  void escogeNeumatico(Neumatico n) {
    if (momento == Momento.espera || momento == Momento.cuenta) mio.neumatico = n;
  }

  /// Quiénes ya dijeron LISTO en cada etapa.
  final _elegidos = <int, Set<int>>{};
  final _adelantadas = <int>{};
  bool yaEligio(int i) => corredores[i].maquina || (_elegidos[etapa]?.contains(i) ?? false);

  /// Solo contra las máquinas no hay que esperar a nadie: sale de una vez. En línea, cuando todos dijeron LISTO, o al acabarse el
  /// tiempo: la salida es la misma para todos.
  void neumaticoListo() {
    if (!escogiendo) return;
    _escogio = true;
    (_elegidos[etapa] ??= {}).add(yo);
    _avisa([_Aviso.elegido, etapa, yo]);
    if (canal == null) inicio = min(inicio!, hora() + _cuentaLocal);
  }

  /// Los récords de cada pista (null: no se guardan). En las prácticas, además, se corre contra el fantasma del mejor.
  final Records? records;

  /// Con qué gira quien juega: queda escrito en su récord.
  String control = '';
  Grabador _graba = Grabador();
  Fantasma? _hecho;

  /// Lo de todos en esta etapa, para la repetición de la meta. Null en Ultra light: ahí no hay.
  Pelicula? pelicula;
  int _desdeMeta = 0;

  /// Ya se puede ver la repetición: hace un momento que pasó la meta (o la etapa ya cerró).
  bool get hayRepeticion => pelicula != null && pelicula!.pasos > 300 && (momento == Momento.tabla || momento == Momento.corre && _desdeMeta >= 90);

  /// Hizo el récord de la etapa que acaba de terminar.
  bool esRecord = false;

  /// Contra quién se corre, y su auto. No está en [autos]: no choca, no estorba y no cuenta para nada.
  Fantasma? fantasma;

  /// Ese récord se hizo con el clima que hace hoy.
  bool mismoClima = true;
  Auto? sombra;
  int _pasosCorridos = 0;
  final _pasoSombra = <int>[], _pasoMio = <int>[];

  /// Busca el fantasma de esta etapa. Dice si llegó a tiempo: en plena carrera ya no aparece.
  Future<bool> buscarFantasma() async {
    final r = records, k = etapa;
    if (canal != null || r == null) return false;
    final v = await r.rival(pistaDe(k), tiempoDe(k)), f = v?.f;
    if (f == null || _cerrada || etapa != k || momento != Momento.espera && momento != Momento.cuenta) return false;
    fantasma = f;
    mismoClima = v!.igual;
    f.pon(sombra = Auto(maxAutos, pista)..ponerEn(Pista.salida, 0), 0);
    return true;
  }

  /// A cuántos segundos va el fantasma: positivo, adelante de mí. Null: no hay, o no ha salido.
  double? get leLlevaSombra {
    final a = sombra;
    if (a == null || _pasosCorridos == 0) return null;
    if (llegadas[yo] case final t?) return (t - fantasma!.ms) / 1000;
    final suyo = a.avance ~/ _tramo, este = mio.avance ~/ _tramo;
    if (este == suyo) return 0;
    final cuando = este < suyo ? _pasoSombra[este] : _pasoMio[suyo];
    return (este < suyo ? 1 : -1) * (_pasosCorridos - cuando) * pasoFisica;
  }

  void _seguirSombra() {
    final a = sombra;
    if (a == null) return;
    if (!fantasma!.pon(a, _pasosCorridos * pasoFisica)) a.vx = a.vz = 0;
    for (final (auto, l) in [(a, _pasoSombra), (mio, _pasoMio)]) {
      while (l.length <= auto.avance ~/ _tramo) {
        l.add(_pasosCorridos);
      }
    }
  }

  /// Ya corrió y se ve la tabla (o se va): ahí se guarda, si es récord.
  void _guardarRecord() {
    final f = _hecho, r = records, k = etapa;
    _hecho = null;
    if (f == null || r == null) return;
    unawaited(r.anotar(pistaDe(k), f, linea: canal != null, tiempo: tiempoDe(k)).then((si) {
      if (etapa == k) esRecord = si;
    }));
  }

  /// Con cuál se empieza, si alguien la escogió (null: también al azar).
  final int? primera;

  /// En qué orden salen las etapas: al azar y sin repetir, igual en todos los teléfonos.
  static List<int> sorteo(int semilla, [int? primera]) {
    final az = Azar(semilla), l = [for (var i = 0; i < etapas.length; i++) i];
    for (var i = l.length - 1; i > 0; i--) {
      final j = az.hasta(i + 1), t = l[i];
      l[i] = l[j];
      l[j] = t;
    }
    if (primera != null && l.remove(primera)) l.insert(0, primera);
    return l;
  }

  /// Las pistas que tocan, ya sacadas de la bolsa (bolsa.dart). Null: las del [sorteo].
  final List<int>? orden;

  /// Se dio la salida en esa pista (su número en [etapas]).
  final void Function(int pista)? alSalir;

  late final _orden = switch (orden) {
    final l? when l.isNotEmpty && l.toSet().length == l.length && l.every((i) => i >= 0 && i < etapas.length) => [...l, ...sorteo(semilla).where((i) => !l.contains(i))],
    _ => sorteo(semilla, primera),
  };

  /// La hora común (ms): la del servidor en línea.
  final int Function() hora;
  final Partida? canal;
  final Campeonato campeonato;
  StreamSubscription<Evento>? _sub;

  late Pista pista;
  late List<Auto> autos;
  late List<Chofer?> _choferes;
  final mandos = Mandos();
  Momento momento = Momento.espera;
  int etapa = 0;

  /// La hora de salir de esta etapa, y cuándo acaba la espera de ahora.
  int? inicio;
  int _desdeEspera = 0, _finTabla = 0;
  late final _lejanos = [for (final _ in corredores) _Lejano()];
  final _listos = <int, Set<int>>{}, _largadas = <int, int>{}, _llegadas = <int, Map<int, int>>{}, _resultados = <int, List<int?>>{};
  double _tEstado = 0;

  /// Lo que hizo cada quien en cada etapa: el mío y los de las máquinas se llevan aquí, y los demás mandan el suyo.
  final informes = <int, Map<int, Informe>>{};
  bool _informado = false;
  Informe get _miInforme => informes[etapa]![yo]!;

  /// Cuadros por segundo de este teléfono, para el informe.
  void midio(double fps) {
    if (momento == Momento.corre && !llegue) _miInforme.midio(fps);
  }

  /// La pista de la etapa [k] de esta carrera.
  Etapa pistaDe(int k) => etapas[_orden[k % etapas.length]];

  /// Los que llegaron de una etapa que aquí todavía no empieza.
  final _informesAntes = <int, List<(int, List<int>)>>{};
  void _informe(int i, int k, List<int> d) {
    final suyos = informes[k];
    if (suyos == null) return (_informesAntes[k] ??= []).add((i, d));
    if (Informe.leer(d, suyos[yo]!.curvas) case final x?) suyos[i] = x;
  }

  /// Una sola vez por etapa, cuando ya terminó de correr.
  void _informar() {
    if (_informado) return;
    _informado = true;
    if (canal != null) _avisa([_Aviso.informe, etapa, ..._miInforme.datos]);
  }
  bool _cerrada = false;

  Auto get mio => autos[yo];
  bool presente(int i) => i == yo || corredores[i].maquina || _lejanos[i].presente;
  bool get _mando => [for (var i = 0; i < corredores.length; i++) if (presente(i) && !corredores[i].maquina) i].first == yo;
  int get jugadores => corredores.length;

  /// Ms desde la salida (negativo: falta).
  int get reloj => inicio == null ? -9999 : hora() - inicio!;
  Map<int, int> get llegadas => _llegadas[etapa] ??= {};
  bool get llegue => llegadas.containsKey(yo);

  /// Lo que queda para llegar, si el primero ya llegó (segundos).
  double? get quedan {
    final l = llegadas.values;
    return l.isEmpty ? null : segundosParaLlegar - (reloj - l.reduce(min)) / 1000;
  }

  /// El puesto de cada uno en la pista ahora mismo.
  List<int> get enOrden {
    double q(int i) => llegadas[i] != null ? 1e9 - llegadas[i]! : autos[i].avance;
    return [for (var i = 0; i < jugadores; i++) i]..sort((a, b) => q(b).compareTo(q(a)));
  }

  /// Cuándo pasó el primero (el que fuera) por cada tramo de diez metros, en ms desde la salida.
  static const _tramo = 10.0;
  final _pasadas = <int>[];

  /// A cuántos segundos va del primero: hace cuánto pasó el primero por donde va este. Null para el primero, para el que
  /// se quedó sin conexión y antes de salir.
  double? atraso(int i, {int? primero}) {
    if (i == (primero ?? enOrden.first) || !presente(i) || _pasadas.isEmpty || reloj < 0) return null;
    if (llegadas[i] case final t?) return (t - llegadas.values.reduce(min)) / 1000;
    final q = max(0.0, autos[i].avance) / _tramo, k = min(q.floor(), _pasadas.length - 1);
    final a = _pasadas[k], b = k + 1 < _pasadas.length ? _pasadas[k + 1] : reloj;
    return max(0, reloj - (a + (b - a) * min(1, q - k))) / 1000;
  }

  void _marcar() {
    var lejos = 0.0;
    for (final a in autos) {
      lejos = max(lejos, a.avance);
    }
    for (final t = reloj; _pasadas.length <= lejos ~/ _tramo;) {
      _pasadas.add(t);
    }
  }

  /// El clima que toca en la etapa [k]. Sin escoger cauchos es siempre el habitual: no habría cómo prepararse.
  Tiempo tiempoDe(int k) => escogen ? Tiempo.sorteado(pistaDe(k), semilla, k, etapasTotal) : Tiempo.propio;

  /// El pronóstico que ve el corredor [i] antes de esta etapa: cada uno tiene el suyo.
  Pronostico pronostico(int i) {
    final hoy = tiempoDe(etapa);
    return Pronostico.para(hoy == Tiempo.propio ? Tiempo.habitual(pistaDe(etapa)) : hoy, semilla: semilla, etapa: etapa, piloto: i);
  }

  /// A quiénes se puede ir a ver cuando ya no se corre (pasó la meta, o el motor lo dejó parado): los que siguen en carrera, del primero
  /// al último. En Ultra light no se sabe dónde van.
  List<int> get paraVer => solo || momento != Momento.corre || !llegue && !mio.retirado ? const [] : [
    for (final i in enOrden)
      if (i != yo && presente(i) && !llegadas.containsKey(i) && !autos[i].retirado && (corredores[i].maquina || _lejanos[i].hay)) i,
  ];

  void _preparar(int k) {
    etapa = k;
    _pasadas.clear();
    _pasoSombra.clear();
    _pasoMio.clear();
    _pasosCorridos = 0;
    _graba = Grabador();
    pelicula = solo ? null : Pelicula(jugadores);
    _desdeMeta = 0;
    _hecho = null;
    fantasma = null;
    sombra = null;
    esRecord = false;
    pista = Pista(pistaDe(k), tiempo: tiempoDe(k));
    // El auto sale nuevo, pero al motor le queda parte del calor de antes. El que explotó lo cambiaron.
    final calores = k == 0 ? List.filled(jugadores, calorSale) : [for (final a in autos) a.fundido ? calorSale : calorSale + max(0.0, a.calor - calorSale) * calorQueda];
    final hoy = Azar.deEtapa(semilla * 13 + 41, k).entre(calorMenos, calorMas);
    autos = [for (var i = 0; i < jugadores; i++) Auto(i, pista)];
    final lugar = campeonato.parrilla(semilla);
    for (final (i, a) in autos.indexed) {
      a
        ..aLaParrilla(lugar[i])
        ..calor = calores[i]
        ..calienta = hoy;
      if (dondeRevienta(semilla, k, i) case final parte?) a.revientaEn = Pista.salida + (pista.meta - Pista.salida) * parte;
      _lejanos[i]
        ..hay = false
        ..ex = 0
        ..ez = 0
        ..er = 0;
    }
    final curvas = Informe.curvasDe(pista);
    informes[k] = {for (var i = 0; i < jugadores; i++) if (_lleva(i)) i: Informe(curvas)};
    _informado = false;
    for (final (i, d) in _informesAntes.remove(k) ?? const <(int, List<int>)>[]) {
      _informe(i, k, d);
    }
    _escogio = false;
    if (escogen) {
      // Las máquinas también tienen su pronóstico, y casi siempre le hacen caso.
      for (final (i, a) in autos.indexed) {
        if (!corredores[i].maquina) continue;
        final azar = Azar(semilla + k * 31 + i * 977);
        a.neumatico = azar.sale(.8) ? pronostico(i).sugiere : Neumatico.values[azar.hasta(Neumatico.values.length)];
      }
    }
    var m = 0;
    _choferes = [for (var i = 0; i < jugadores; i++) corredores[i].maquina ? Chofer(autos[i], const [1.55, 1.2, .85][m++ % 3], semilla + i + k * 7) : null];
    momento = Momento.espera;
    inicio = null;
    _desdeEspera = hora();
  }

  /// Ya cargó la pista y puede salir.
  void estoyListo() {
    (_listos[etapa] ??= {}).add(yo);
    _avisa([_Aviso.listo, etapa, yo]);
  }

  void _avisa(List<int> d) => canal?.enviarTiro([...d, ...List.filled(max(0, 6 - d.length), 0)]);

  void _llega(Evento e) {
    if (_cerrada) return;
    final i = corredores.indexWhere((c) => c.uid.isNotEmpty && c.uid == e.de);
    if (i < 0 || i == yo) return;
    final l = _lejanos[i];
    switch (e) {
      case PoseRival(:final datos):
        l.presente = true;
        if (datos.length >= 14 && datos[0] == etapa) _estado(i, datos);
      case TiroRival(:final datos):
        final k = datos[1];
        // Un tiempo que llega tarde (una red lenta) se anota igual, aunque la etapa ya esté cerrada.
        void revisa() {
          if (campeonato.etapas.containsKey(k)) _anotar(k);
        }

        switch (datos[0]) {
          case _Aviso.listo:
            (_listos[k] ??= {}).add(i);
          case _Aviso.largada:
            _largadas[k] = datos[2];
          case _Aviso.elegido:
            (_elegidos[k] ??= {}).add(i);
          // Un tiempo que ni a fondo de punta a punta se puede hacer no vale: para los demás, no llegó.
          case _Aviso.llegue when datos[3] >= tiempoImposible:
            (_llegadas[k] ??= {})[i] = datos[3];
            revisa();
          case _Aviso.resultados when datos.length >= 2 + jugadores:
            _resultados[k] = [for (var j = 0; j < jugadores; j++) datos[2 + j] < tiempoImposible ? null : datos[2 + j]];
            revisa();
          case _Aviso.informe when k >= 0 && k < etapasTotal:
            _informe(i, k, datos.sublist(2));
        }
      case BalaRival():
        break;
      case RivalSeFue():
        // Conserva sus puntos: si vuelve a dar señales, sigue corriendo.
        l.presente = false;
    }
  }

  /// Si corre en Ultra light (según lo último que avisó).
  bool enUltra(int i) => i == yo ? solo : _lejanos[i].solo;

  static Neumatico? _cual(int n) => n > 0 && n <= Neumatico.values.length ? Neumatico.values[n - 1] : null;

  void _estado(int i, List<int> d) {
    final l = _lejanos[i], a = autos[i], t = d[1];
    if (l.hay && t <= l.t) return;
    if (solo) {
      // No se ve: basta con por dónde va y a qué velocidad.
      l
        ..vx = d[6] / 100
        ..vz = d[7] / 100
        ..avance = d[11] / 10
        ..solo = d[9] & 16 != 0
        ..t = t
        ..hay = true;
      a
        ..neumatico = _cual(d[13]) ?? a.neumatico
        ..fantasma = .3;
      _averias(a, d[9]);
      return;
    }
    final x = d[2] / 100, z = d[4] / 100, r = d[5] / 1000, antes = _donde(l);
    final dt = (t - l.t) / 1000;
    l.gira = l.hay && dt > .02 && dt < .6 ? (((r - l.rumbo + pi) % (2 * pi) - pi) / dt).clamp(-2.5, 2.5) : 0;
    l
      ..x = x
      ..z = z
      ..vx = d[6] / 100
      ..vz = d[7] / 100
      ..rumbo = r
      ..avance = d[11] / 10
      ..solo = d[9] & 16 != 0
      ..t = t;
    if (l.hay) {
      final (nx, nz, nr) = _donde(l);
      l
        ..ex = antes.$1 + l.ex - nx
        ..ez = antes.$2 + l.ez - nz
        ..er = (antes.$3 + l.er - nr + pi) % (2 * pi) - pi;
      if (l.ex * l.ex + l.ez * l.ez > 200) l.ex = l.ez = l.er = 0;
    }
    if (l.hay && dt > .02 && dt < .6) a.vy = d[9] & 2 != 0 ? ((d[3] / 100 - l.y) / dt - 15 * dt / 2).clamp(-20, 12) : 0;
    l
      ..y = d[3] / 100
      ..hay = true;
    a
      ..volante = d[8] / 100
      ..frenando = d[9] & 1 != 0
      ..enAire = d[9] & 2 != 0
      ..fantasma = d[9] & 4 != 0 ? .3 : 0
      ..turbo = d[9] & 8 != 0 ? 1 : 0
      ..suciedad = d[12] / 100
      ..avance = d[11] / 10
      ..neumatico = _cual(d[13]) ?? a.neumatico
      ..y = d[3] / 100;
    _averias(a, d[9]);
    for (var k = 0; k < 4; k++) {
      final g = d[10] >> (k * 2) & 3;
      if (g > a.dano[k] && g >= 2) a.sucesos.add((Suceso.vidrio, 12));
      if (g > a.dano[k]) a.sucesos.add((Suceso.golpe, 10));
      a.dano[k] = g;
    }
  }

  /// El motor y los cauchos de otro, según sus señales: en rojo 32, explotó 64, se quedó 128, y el caucho que reventó (más uno) en
  /// las que siguen.
  void _averias(Auto a, int n) {
    final exploto = n & 64 != 0, cual = (n >> 8 & 7) - 1;
    if (exploto && !a.fundido) a.sucesos.add((Suceso.explota, 1));
    if (cual >= 0 && a.reventado < 0) a.sucesos.add((Suceso.revienta, 1));
    a
      ..calor = exploto ? 1 : n & 32 != 0 ? calorRojo : calorSale
      ..vive = exploto ? 0 : 1
      ..retirado = n & 128 != 0
      ..reventado = min(cual, 3);
  }

  /// Cuánto lo jala el auto que lleva adelante: derecho detrás de él, cerca y a buena velocidad. Entra y sale poco a poco.
  void _rebufos() {
    for (final (i, a) in autos.indexed) {
      if (!_lleva(i)) continue;
      var jala = 0.0;
      // En el Ultra light no se sabe dónde van los demás.
      if (!(solo && (i == yo || canal != null)) && a.rapidez > 18 && a.calle < 0) {
        for (final (j, o) in autos.indexed) {
          if (j == i || !presente(j) || solo && j == yo || _lejanos[j].solo || o.fantasma > 0 || o.calle >= 0 || o.rapidez < 14) continue;
          final lejos = o.s - a.s;
          if (lejos < rebufoCerca || lejos > rebufoLejos || (o.d - a.d).abs() > 3.2) continue;
          jala = max(jala, min(1, (rebufoLejos - lejos) / 15) * min(1, (3.2 - (o.d - a.d).abs()) / 1.4));
        }
      }
      a.rebufo += (jala - a.rebufo) * min(1, pasoFisica * 2.5);
    }
  }

  /// Hasta cuánto se adelanta un auto del que no llegan noticias, y desde cuándo ya no choca (s).
  static const _alcance = 1.75, _viejo = .45;

  /// Dónde debe ir ahora, según lo último que dijo. El primer cuarto de segundo, derecho con su velocidad; lo que pase de
  /// ahí (una red lenta), siguiendo la carretera: así no se ve quedado atrás ni se sale en las curvas.
  (double, double, double) _donde(_Lejano l) {
    final edad = ((hora() - l.t) / 1000).clamp(0.0, _alcance), dt = min(edad, .25), g = l.gira * dt, c = cos(g / 2), s = sin(g / 2);
    var x = l.x + (l.vx * c - l.vz * s) * dt, z = l.z + (l.vx * s + l.vz * c) * dt, r = l.rumbo + g;
    final mas = edad - dt, v = sqrt(l.vx * l.vx + l.vz * l.vz);
    if (mas > 0 && v > 3 && l.vx * sin(l.rumbo) - l.vz * cos(l.rumbo) > 0) {
      // En una calle aparte de la ciudad (un callejón), derecho.
      if ((pista.ciudad?.calleEn(x, z) ?? -1) >= 0) return (x, z, r);
      final (a, d) = pista.ubicar(x, z, l.avance);
      // Anda por otra calle: ahí no hay camino que seguir.
      if (d.abs() > pista.en(pista.ancho, a) + 6) return (x, z, r);
      final b = a + v * mas;
      final (px, _, pz) = pista.lugar(b, d);
      x = px;
      z = pz;
      r += pista.en(pista.rumbo, b) - pista.en(pista.rumbo, a);
    }
    return (x, z, r);
  }

  void _moverLejano(int i) {
    const dt = pasoFisica;
    final l = _lejanos[i], a = autos[i];
    if (!l.hay) return;
    if (solo) {
      // Para la tabla y los segundos de atraso: entre un aviso y otro sigue con la velocidad que traía.
      a.avance = min(pista.largo, l.avance + sqrt(l.vx * l.vx + l.vz * l.vz) * ((hora() - l.t) / 1000).clamp(0.0, _alcance));
      return;
    }
    final (x, z, r) = _donde(l);
    final k = max(0.0, 1 - dt * 5);
    l
      ..ex *= k
      ..ez *= k
      ..er *= k;
    final antesV = a.haciaAdelante, edad = (hora() - l.t) / 1000, callado = edad > _alcance;
    a
      ..x = x + l.ex
      ..z = z + l.ez
      ..rumbo = r + l.er
      ..vx = callado ? 0 : l.vx
      ..vz = callado ? 0 : l.vz;
    a.ubicarse((a.s - a.avance).abs() > 40 ? a.avance : a.s);
    final s = a.s;
    a
      ..sup = pista.superficie(a.ds, a.dd)
      // Lo que se ve de él ya es adivinado: que no le estorbe a nadie.
      ..fantasma = edad > _viejo || l.solo ? .3 : max(0, a.fantasma - dt)
      // Para la tabla y la barra: dónde va ahora, no dónde iba cuando avisó.
      ..avance = max(l.avance, min(s, l.avance + 90))
      ..ruedas = (a.ruedas + a.haciaAdelante * dt / .33) % (2 * pi);
    final suelo = pista.altura(a.ds, a.dd);
    // En el aire sigue su caída entre un aviso y otro.
    if (a.enAire) {
      a.y += a.vy * dt;
      a.vy -= 15 * dt;
    }
    a.y = a.enAire ? max(suelo, a.y) : suelo;
    a.cabeceo += (((a.haciaAdelante - antesV) / dt * .004).clamp(-.05, .05) - a.cabeceo) * dt * 5;
    a.ladeo += (-a.volante * min(a.rapidez, 25) * .5 * .0085 - a.ladeo) * dt * 7;
  }

  /// Un paso de la física.
  void paso() {
    if (_cerrada) return;
    final ahora = hora();
    switch (momento) {
      case Momento.espera:
        final todos = [for (var i = 0; i < jugadores; i++) if (presente(i) && !corredores[i].maquina) i], listos = _listos[etapa] ?? const <int>{};
        if (_mando && !_largadas.containsKey(etapa) && listos.contains(yo) && (todos.every(listos.contains) || ahora - _desdeEspera > 30000)) {
          _largadas[etapa] = ahora + (canal == null ? _cuentaLocal : _cuentaLinea) + (escogen ? paraEscoger : 0);
          _avisa([_Aviso.largada, etapa, _largadas[etapa]!]);
        }
        if (_largadas[etapa] case final t? when listos.contains(yo)) {
          // El tiempo de cada uno corre desde SU salida: si el aviso le llegó tarde (red o teléfono lentos), sale con su
          // cuenta completa y no pierde nada; y si ya casi no le quedaba con qué escoger los cauchos, tiene unos segundos.
          final falta = t - ahora, corto = escogen ? _cuentaLocal + 5000 : 1000;
          inicio = falta < corto || falta > 8000 + (escogen ? paraEscoger : 0) ? ahora + (escogen ? _cuentaLocal + 8000 : 3000) : t;
          momento = Momento.cuenta;
        }
      case Momento.cuenta:
        if (canal != null && _escogio && reloj < -_cuentaLocal) {
          // Todos listos: el que manda adelanta la salida, y a los demás les llega la misma hora.
          if (_mando && !_adelantadas.contains(etapa) && reloj < -_cuentaLinea && [for (var i = 0; i < jugadores; i++) if (presente(i)) i].every(yaEligio)) {
            _adelantadas.add(etapa);
            _largadas[etapa] = ahora + _cuentaLinea;
            _avisa([_Aviso.largada, etapa, _largadas[etapa]!]);
          }
          if (_largadas[etapa] case final t? when t < inicio!) inicio = max(t, ahora + _cuentaLocal);
        }
        if (reloj >= 0) {
          momento = Momento.corre;
          alSalir?.call(_orden[etapa % etapas.length]);
        }
      case Momento.corre:
        _meta();
        if (_acabo) {
          momento = Momento.tabla;
          _finTabla = ahora + 15000;
          _informar();
          _anotar(etapa);
          _guardarRecord();
          // El de la que sigue se va buscando de una vez.
          if (canal == null && etapa + 1 < etapasTotal) unawaited(records?.rival(pistaDe(etapa + 1), tiempoDe(etapa + 1)));
        }
      case Momento.tabla:
        if (ahora >= _finTabla) {
          if (etapa + 1 >= etapasTotal) {
            momento = Momento.podio;
          } else {
            _preparar(etapa + 1);
            alCambiarPista?.call();
          }
        }
      case Momento.podio:
        break;
    }
    _correr();
  }

  /// Se cambió de etapa: hay otra pista que dibujar.
  void Function()? alCambiarPista;

  bool get _acabo {
    if (_resultados.containsKey(etapa)) return true;
    final faltan = [for (var i = 0; i < jugadores; i++) if (presente(i) && !llegadas.containsKey(i) && !autos[i].retirado) i];
    final q = quedan;
    // A quien manda se le da un poco más, por los avisos que vienen en camino; a los demás, por si quien manda se fue.
    final gracia = canal == null ? 0.0 : (_mando ? 1.5 : 5.0);
    final cerro = faltan.isEmpty ? (canal == null || _mando || hora() - inicio! - llegadas.values.fold(0, max) > 5000) : q != null && q < -gracia || reloj > (topeEtapa + gracia) * 1000;
    if (!cerro) return false;
    _resultados[etapa] = [for (var i = 0; i < jugadores; i++) llegadas[i]];
    if (_mando) _avisa([_Aviso.resultados, etapa, for (var i = 0; i < jugadores; i++) llegadas[i] ?? -1]);
    return true;
  }

  /// El tiempo que cada uno avisó manda sobre lo que alcanzó a ver quien cerró la etapa: así todos llegan a la misma tabla.
  void _anotar(int k) {
    final r = _resultados[k];
    if (r != null) campeonato.anotar(k, [for (var j = 0; j < jugadores; j++) _llegadas[k]?[j] ?? r[j]]);
  }

  void _meta() {
    for (final (i, a) in autos.indexed) {
      if (i != yo && !corredores[i].maquina || llegadas.containsKey(i) || a.s < pista.meta || a.avance < pista.meta - 30) continue;
      // La hora exacta: dentro del paso.
      final t = max(1, (reloj - (a.s - pista.meta) / max(1, a.rapidez) * 1000).round()), q = quedan;
      if (q != null && q < 0) continue;
      llegadas[i] = t;
      informes[etapa]?[i]?.llego(t);
      if (i == yo) {
        if (records != null && t >= tiempoImposible) {
          _hecho = _graba.cierra(t, a, nombre: corredores[yo].apodo, color: corredores[yo].color, mas: {'version': versionRally, 'fecha': canal == null ? DateTime.now().millisecondsSinceEpoch : hora(), 'control': control, 'goma': mio.neumatico.name, 'solo': solo, 'uid': corredores[yo].uid, 'informe': _miInforme.datos});
        }
        _avisa([_Aviso.llegue, etapa, yo, t]);
        _informar();
      }
    }
  }

  late final _solo = Chofer(autos[yo], 0, 1);
  Chofer? _frena;

  void _correr() {
    final suelto = momento == Momento.corre || momento == Momento.tabla || momento == Momento.podio;
    for (final (i, a) in autos.indexed) {
      _sucesosAntes[i] = a.sucesos.length;
    }
    if (momento == Momento.corre) _rebufos();
    for (final (i, a) in autos.indexed) {
      if (i != yo && !corredores[i].maquina) {
        _moverLejano(i);
        continue;
      }
      var m = i == yo ? mandos : _choferes[i]!.mandos;
      if (i != yo) {
        _choferes[i]!
          ..leLleva = mio.avance - a.avance
          ..pensar(autos);
      }
      if (llegadas.containsKey(i) || (momento != Momento.corre && suelto)) {
        // Pasó la meta (o se acabó el tiempo): sigue solo y va frenando.
        final c = i == yo ? (_frena = identical(_frena?.auto, a) ? _frena! : (identical(_solo.auto, a) ? _solo : Chofer(a, 0, 1))) : _choferes[i]!;
        if (i == yo) c.pensar(autos);
        m = c.mandos
          ..acelera = false
          ..turbo = false
          ..frena = a.rapidez > 1.5
          ..mano = false;
      }
      final calor = a.calor, corre = momento == Momento.corre && !llegadas.containsKey(i);
      a.paso(m, suelto: suelto);
      // Con la etapa terminada el motor se queda como llegó: ni se enfría esperando la tabla, ni explota después de la meta.
      if (!corre && !a.fundido) a.calor = calor;
    }
    if (momento == Momento.corre) {
      _marcar();
      if (records != null && !llegadas.containsKey(yo)) _graba.paso(mio, mandos);
      _pasosCorridos++;
      _seguirSombra();
      if (llegue) _desdeMeta++;
    }
    _choques();
    if (momento == Momento.corre && _desdeMeta <= 72) pelicula?.paso(autos, yo, _sucesosAntes[yo]);
    if (momento == Momento.corre) {
      for (final MapEntry(key: i, value: x) in informes[etapa]!.entries) {
        if (_lleva(i) && !llegadas.containsKey(i)) x.paso(autos[i], reloj, _sucesosAntes[i]);
      }
    }
    if (canal != null) {
      _tEstado += pasoFisica;
      if (_tEstado >= 1 / 12) {
        _tEstado = 0;
        final a = mio;
        canal!.enviarPose([
          etapa, hora(), (a.x * 100).round(), (a.y * 100).round(), (a.z * 100).round(), (a.rumbo * 1000).round(), (a.vx * 100).round(), (a.vz * 100).round(), (a.volante * 100).round(), //
          (a.frenando ? 1 : 0) | (a.enAire ? 2 : 0) | (a.fantasma > 0 || solo ? 4 : 0) | (a.turbo > 0 ? 8 : 0) | (solo ? 16 : 0) | (a.enRojo ? 32 : 0) | (a.fundido ? 64 : 0) | (a.retirado ? 128 : 0) | (a.reventado + 1) << 8, a.dano[0] | a.dano[1] << 2 | a.dano[2] << 4 | a.dano[3] << 6, (a.avance * 10).round(), (a.suciedad * 100).round(), a.neumatico.index + 1,
        ]);
      }
    }
  }

  bool _lleva(int i) => i == yo || corredores[i].maquina;

  final _sucesosAntes = List.filled(maxAutos, 0);

  void _choques() {
    // En línea y sin ver a los demás no hay con quién chocar.
    if (solo && canal != null) return;
    for (var vuelta = 0; vuelta < 3; vuelta++) {
      for (var i = 0; i < jugadores; i++) {
        for (var j = i + 1; j < jugadores; j++) {
          if (!presente(i) || !presente(j) || solo && (i == yo || j == yo)) continue;
          final a = autos[i], b = autos[j];
          if (_lleva(i) && _lleva(j)) {
            // Los dos corren aquí: cada uno con la velocidad que el otro traía.
            final vx = a.vx, vz = a.vz;
            if (a.chocar(b, parte: .5) <= 0) continue;
            final nx = a.vx, nz = a.vz;
            a
              ..vx = vx
              ..vz = vz;
            b.chocar(a);
            a
              ..vx = nx
              ..vz = nz;
          } else if (_lleva(i)) {
            a.chocar(b);
          } else if (_lleva(j)) {
            b.chocar(a);
          }
        }
      }
    }
    // Si el mío quedó apretado contra la valla, el que se corre en esta pantalla es el otro.
    for (var k = 0; k < jugadores * 2; k++) {
      final i = k % jugadores;
      if (_lleva(i) || !presente(i)) continue;
      for (final j in [for (var q = 0; q < jugadores; q++) if (q != yo) q, yo]) {
        if (i == j || !presente(j) || solo && j == yo) continue;
        final a = autos[i], b = autos[j];
        if (a.fantasma > 0 || b.fantasma > 0 || (a.y - b.y).abs() > Auto.alturaAuto) continue;
        final q = Auto.separacion(a, b);
        if (q == null) continue;
        final (nx, nz, e) = q;
        a
          ..x += nx * e
          ..z += nz * e;
        _lejanos[i]
          ..ex += nx * e
          ..ez += nz * e;
      }
    }
  }

  Future<void> salir() async {
    if (_cerrada) return;
    _cerrada = true;
    _guardarRecord();
    await _sub?.cancel();
    await canal?.salir();
  }
}
