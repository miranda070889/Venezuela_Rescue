import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'duelo.dart';
import 'main.dart' show JuegoIguanas;
import 'mundo.dart';
import 'pantalla_menu.dart';

/// Campaña en línea, la parte de la pantalla: lo que pasa con la campaña de este jugador
/// (crearla, entrar con el código, decir "listo" y arrancar cada misión) y cómo se ve.
class ControlCampana extends ChangeNotifier {
  ControlCampana(this.j) {
    // Volvió de una misión (o abrió las salas otra vez): sigue en su campaña.
    final c = j.campana;
    if (c != null) unawaited(entrar(c, volver: true));
  }

  final JuegoIguanas j;
  StreamSubscription<Campana>? _sub;
  Timer? _cuenta;
  bool _cerrado = false;

  Campana? campana;
  Jugador? yo;
  String? error;
  bool ocupado = false;

  /// Lo que falta para empezar la misión (cuenta 3, 2, 1).
  int falta = 0;
  bool get contando => _cuenta != null;

  Jugador? get rival {
    final c = campana, y = yo;
    return c == null || y == null ? null : c.rivalDe(y.uid);
  }

  /// Ya la jugó este jugador y sus puntos van llegando a la campaña.
  bool get jugada {
    final c = campana;
    return c != null && j.campanaJugadas.contains(salaCampana(c.codigo, c.ronda));
  }

  bool get estoyListo => _listo(yo);
  bool get rivalListo => _listo(rival);
  bool _listo(Jugador? p) {
    final c = campana;
    return c != null && p != null && c.listos[p.uid] == c.ronda;
  }

  void _avisar() {
    if (!_cerrado) notifyListeners();
  }

  Future<bool> _hacer(Future<bool> Function() f) async {
    ocupado = true;
    error = null;
    _avisar();
    var bien = false;
    try {
      bien = await f();
    } catch (e) {
      debugPrint('Campaña: $e');
      error = 'No se pudo conectar con la campaña. Revisa tu internet e intenta otra vez.';
    }
    ocupado = false;
    _avisar();
    return bien;
  }

  Future<Jugador> _conectar() async {
    final uid = await j.red.conectar().timeout(const Duration(seconds: 15));
    return yo = Jugador(uid: uid, nombre: j.progreso.nombre, sexo: j.progreso.sexo, puesto: [...j.progreso.puesto.values]);
  }

  /// Crea una campaña nueva (este jugador es el anfitrión).
  Future<bool> crear() => _hacer(() async {
    final y = await _conectar();
    final codigo = await j.red.crearCampana(y).timeout(const Duration(seconds: 15));
    _escuchar(codigo);
    return true;
  });

  /// Entra con el código que escribió.
  Future<bool> unirse(String texto) async {
    final codigo = limpiarCodigo(texto);
    if (codigo.length != largoCodigo) {
      error = 'El código tiene $largoCodigo letras y números.';
      _avisar();
      return false;
    }
    return entrar(codigo);
  }

  Future<bool> entrar(String codigo, {bool volver = false}) => _hacer(() async {
    final y = await _conectar();
    final c = await j.red.unirseCampana(codigo, y).timeout(const Duration(seconds: 15));
    if (c == null) {
      if (volver) j.campana = null;
      error = volver ? null : 'No hay una campaña con el código $codigo, o ya tiene sus dos jugadores.';
      return false;
    }
    campana = c;
    _escuchar(codigo);
    return true;
  });

  void _escuchar(String codigo) {
    j.campana = codigo;
    unawaited(_sub?.cancel());
    _sub = j.red.verCampana(codigo).listen(_cambio, onError: (Object e) {
      debugPrint('Campaña: $e');
      error = 'Se perdió la conexión con la campaña.';
      _avisar();
    });
  }

  void _cambio(Campana c) {
    if (_cerrado) return;
    campana = c;
    final y = yo;
    // Cambió la misión mientras contaba: no arranca.
    if (_cuenta != null && !c.arrancan) {
      _cuenta?.cancel();
      _cuenta = null;
    }
    // Los dos están listos: cuenta 3, 2, 1 y empieza la ronda (la que ya jugó no se repite).
    if (y != null && c.arrancan && _cuenta == null && !jugada) {
      final r = c.rivalDe(y.uid)!, mision = c.mision, ronda = c.ronda, vidas = c.vidasDe(y.uid);
      falta = 3;
      _cuenta = Timer.periodic(const Duration(seconds: 1), (t) {
        if (_cerrado) return t.cancel();
        if (--falta > 0) return _avisar();
        t.cancel();
        _cuenta = null;
        final sala = salaCampana(c.codigo, ronda);
        j.campanaJugadas.add(sala);
        j.empezarDuelo(niveles.firstWhere((n) => n.numero == mision), sala: sala, yo: y, rival: r, campana: c.codigo, ronda: ronda, vidas: vidas);
      });
    }
    _avisar();
  }

  /// Este jugador está (o ya no está) listo para la ronda que toca.
  Future<void> listo(bool si) async {
    final c = campana, y = yo;
    if (c == null || y == null || c.terminada) return;
    if (!si) {
      _cuenta?.cancel();
      _cuenta = null;
    }
    try {
      await j.red.listoCampana(c.codigo, y.uid, si ? c.ronda : 0);
    } catch (e) {
      debugPrint('Campaña: $e');
    }
  }

  /// Se puede cambiar la misión de la ronda que toca (ninguno la empezó todavía).
  bool get puedeElegir {
    final c = campana;
    return c != null && c.b != null && !c.terminada && !contando && !jugada;
  }

  /// Escoge la misión de la ronda que toca (cualquiera de las abiertas, aunque ya la hayan
  /// jugado). Si cambia, los dos vuelven a decir "listo".
  Future<void> elegir(int mision) async {
    final c = campana;
    if (c == null || !puedeElegir || c.mision == mision) return;
    try {
      await j.red.elegirMisionCampana(c.codigo, c.ronda, mision);
    } catch (e) {
      debugPrint('Campaña: $e');
    }
  }

  /// Una misión al azar (puede salir cualquiera, también la que acaban de jugar).
  Future<void> alAzar([Random? rnd]) async {
    final c = campana;
    if (c == null) return;
    final otras = [...misionesCampana]..remove(c.mision);
    if (otras.isEmpty) return;
    await elegir(otras[(rnd ?? Random()).nextInt(otras.length)]);
  }

  /// Deja la campaña en este teléfono (sigue guardada: se puede volver con el código).
  void salir() {
    unawaited(_sub?.cancel());
    _sub = null;
    _cuenta?.cancel();
    _cuenta = null;
    j.campana = null;
    campana = null;
    error = null;
    _avisar();
  }

  @override
  void dispose() {
    _cerrado = true;
    unawaited(_sub?.cancel());
    _cuenta?.cancel();
    super.dispose();
  }
}

// ---------------------------------------------------------------------------------------------
// Lo que se ve.

const _fondoVentana = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xf2154a92), Color(0xf40a1c40)]);
const _error = TextStyle(fontSize: 16, color: Color(0xffffb0a0), fontWeight: FontWeight.w700);

/// La tarjeta de un jugador en el marcador: su nombre y su XP total, grande.
class TarjetaPuntos extends StatelessWidget {
  const TarjetaPuntos({super.key, required this.nombre, required this.xp, required this.yo, this.lider = false, this.ancho = 190, this.vidas});
  final String nombre;
  final int xp;

  /// En la campaña: las vidas que lleva (pasan de una ronda a otra).
  final int? vidas;
  final bool yo, lider;
  final double ancho;

  @override
  Widget build(BuildContext context) => Container(
    width: ancho,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: yo ? const [Color(0xff2a8a3a), Color(0xff0e4a1e)] : const [Color(0xffa04a2a), Color(0xff5a200e)],
      ),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: lider ? dorado : Colors.white54, width: lider ? 3 : 1.5),
      boxShadow: lider ? const [BoxShadow(color: Color(0xaaffb020), blurRadius: 14)] : null,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (lider) const Padding(padding: EdgeInsets.only(right: 4), child: Icon(Icons.emoji_events, size: 18, color: dorado)),
              Text('${yo ? 'Tú · ' : ''}$nombre', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white)),
              // En la campaña, sus vidas al lado del nombre.
              if (vidas case final v?) ...[
                const SizedBox(width: 8),
                Icon(v > 0 ? Icons.favorite : Icons.heart_broken, size: 17, color: const Color(0xffff5a6a)),
                const SizedBox(width: 2),
                Text('$v', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white)),
              ],
            ],
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('$xp XP', style: const TextStyle(fontSize: 30, height: 1.1, fontWeight: FontWeight.w900, color: crema)),
        ),
      ],
    ),
  );
}

/// La barra de abajo en la campaña: los dos marcadores y, en el medio, qué sigue.
class BarraCampana extends StatelessWidget {
  const BarraCampana(this.k, {super.key});
  final ControlCampana k;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: k,
    builder: (_, _) {
      final c = k.campana, yo = k.yo, rival = k.rival;
      if (c == null || yo == null) return const SizedBox();
      final mio = c.total(yo.uid), suyo = rival == null ? 0 : c.total(rival.uid);
      final ganador = c.ganador;
      const chico = TextStyle(fontSize: 15, height: 1.25, fontWeight: FontWeight.w700);
      final Widget medio;
      if (rival == null) {
        medio = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Código de tu campaña', style: chico),
            SelectableText(c.codigo, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 5, color: dorado)),
            const Text('Esperando a que tu amigo se una…', style: chico),
          ],
        );
      } else if (k.contando) {
        medio = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('¡Empieza la Misión ${c.mision}! (ronda ${c.ronda})', style: chico),
            Text('${k.falta}', style: const TextStyle(fontSize: 44, height: 1.1, fontWeight: FontWeight.w900, color: dorado)),
          ],
        );
      } else if (c.terminada) {
        medio = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              ganador == null
                  ? '¡Empate!'
                  : ganador.uid == yo.uid
                  ? '¡Ganaste la campaña!'
                  : 'Ganó ${rival.nombre}',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: crema),
            ),
            Text(
              c.vidasDe(yo.uid) <= 0 && c.vidasDe(rival.uid) <= 0
                  ? 'Los dos se quedaron sin vidas: gana el que sumó más XP.'
                  : '${c.vidasDe(yo.uid) <= 0 ? 'Te quedaste' : '${rival.nombre} se quedó'} sin vidas.',
              style: chico,
            ),
            TextButton(onPressed: k.salir, child: const Text('Nueva campaña', style: TextStyle(fontSize: 16))),
          ],
        );
      } else if (k.jugada) {
        medio = const Text('Anotando la misión…', style: chico);
      } else if (k.estoyListo) {
        medio = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Misión ${c.mision}: esperando a que ${rival.nombre} esté listo…', textAlign: TextAlign.center, style: chico),
            TextButton(onPressed: () => k.listo(false), child: const Text('No estoy listo', style: TextStyle(fontSize: 16))),
          ],
        );
      } else {
        medio = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (k.rivalListo) Text('¡${rival.nombre} ya está listo!', style: chico.copyWith(color: crema)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Boton3D(icono: Icons.play_arrow, texto: 'Jugar Misión ${c.mision}', ancho: 250, alto: 48, tamTexto: 19, tinta: tintaVerde, alPulsar: () => k.listo(true)),
                const SizedBox(width: 10),
                Boton3D(icono: Icons.casino, texto: 'Al azar', ancho: 150, alto: 48, tamTexto: 18, tinta: tintaGris, alPulsar: k.alAzar),
              ],
            ),
            Text('Ronda ${c.ronda} · toca otro mundo para cambiar la misión', style: chico.copyWith(fontSize: 13, color: Colors.white70)),
          ],
        );
      }
      return LayoutBuilder(
        builder: (_, cc) {
          final ancho = (cc.maxWidth * .26).clamp(120.0, 210.0);
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              TarjetaPuntos(nombre: yo.nombre, xp: mio, yo: true, lider: rival != null && mio > suyo, ancho: ancho, vidas: c.vidasDe(yo.uid)),
              Expanded(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: medio))),
              if (rival != null)
                TarjetaPuntos(nombre: rival.nombre, xp: suyo, yo: false, lider: suyo > mio, ancho: ancho, vidas: c.vidasDe(rival.uid))
              else
                SizedBox(width: ancho),
            ],
          );
        },
      );
    },
  );
}

/// Qué paso de la ventana se ve.
enum PasoVentana { elegir, campana, codigo }

/// La ventana grande del centro: PVP o Campaña y, para la campaña, crearla o entrar con el código.
class VentanaModo extends StatefulWidget {
  const VentanaModo({super.key, required this.k, required this.campanaAntes, required this.alPvp, required this.alCampana, this.alCerrar});
  final ControlCampana k;

  /// Ya venía jugando en campaña (empieza con esa opción marcada).
  final bool campanaAntes;
  final VoidCallback alPvp, alCampana;

  /// Cerrar sin cambiar (solo si ya había un modo escogido).
  final VoidCallback? alCerrar;

  @override
  State<VentanaModo> createState() => _VentanaModoState();
}

class _VentanaModoState extends State<VentanaModo> {
  ControlCampana get k => widget.k;
  late bool _campana = widget.campanaAntes;
  PasoVentana _paso = PasoVentana.elegir;
  final _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _seguir() {
    if (!_campana) return widget.alPvp();
    setState(() => _paso = k.campana != null ? PasoVentana.codigo : PasoVentana.campana);
  }

  Future<void> _crear() async {
    if (await k.crear() && mounted) setState(() => _paso = PasoVentana.codigo);
  }

  Future<void> _unirse() async {
    FocusScope.of(context).unfocus();
    if (await k.unirse(_texto.text) && mounted) setState(() => _paso = PasoVentana.codigo);
  }

  Widget _opcion({required bool campana, required IconData icono, required String titulo, required String texto}) {
    final sel = _campana == campana;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _campana = campana),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          decoration: BoxDecoration(
            color: sel ? const Color(0x5539d06a) : const Color(0x33000000),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: sel ? dorado : Colors.white38, width: sel ? 3 : 1.5),
            boxShadow: sel ? const [BoxShadow(color: Color(0x88ffb020), blurRadius: 16)] : null,
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icono, size: 30, color: sel ? crema : Colors.white70),
                  const SizedBox(width: 6),
                  Text(titulo, style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: sel ? crema : Colors.white)),
                ],
              ),
              const SizedBox(height: 4),
              Text(texto, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, height: 1.25)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _titulo(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      t,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xffffe36a), shadows: [Shadow(color: Color(0xffb84a00), offset: Offset(0, 3))]),
    ),
  );

  Widget _elegir() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _titulo('¿Cómo quieres jugar?'),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _opcion(
              campana: false,
              icono: Icons.flash_on,
              titulo: 'PVP',
              texto: 'Una misión contra cualquier jugador conectado. Escoges la misión y el juego te busca un rival.',
            ),
            const SizedBox(width: 12),
            _opcion(
              campana: true,
              icono: Icons.emoji_events,
              titulo: 'Campaña',
              texto: 'Tú y un amigo, misión tras misión: la XP de cada una se va sumando. Uno crea la campaña y el otro entra con el código.',
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      Center(
        child: Boton3D(icono: Icons.check, texto: 'Continuar', alto: 48, tamTexto: 20, tinta: tintaVerde, alPulsar: _seguir),
      ),
    ],
  );

  Widget _crearOUnirse() => ListenableBuilder(
    listenable: k,
    builder: (_, _) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titulo('Campaña'),
        if (k.ocupado)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator(color: dorado)),
          )
        else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _caja(
                    Column(
                      children: [
                        const Text('Crear una campaña', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: crema)),
                        const SizedBox(height: 6),
                        const Text('Te damos un código para que tu amigo entre.', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.3)),
                        const Spacer(),
                        Boton3D(icono: Icons.add, texto: 'Crear', alto: 50, tamTexto: 20, tinta: tintaTurquesa, alPulsar: _crear),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _caja(
                    Column(
                      children: [
                        const Text('Tengo un código', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: crema)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _texto,
                          textCapitalization: TextCapitalization.characters,
                          textAlign: TextAlign.center,
                          maxLength: largoCodigo + 2,
                          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 6, color: crema),
                          decoration: const InputDecoration(
                            hintText: 'CÓDIGO',
                            hintStyle: TextStyle(color: Colors.white38, letterSpacing: 4),
                            counterText: '',
                            isDense: true,
                            filled: true,
                            fillColor: Color(0x55000000),
                            border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                          ),
                          onSubmitted: (_) => _unirse(),
                        ),
                        const SizedBox(height: 10),
                        Boton3D(icono: Icons.login, texto: 'Unirse', alto: 50, tamTexto: 20, tinta: tintaVerde, alPulsar: _unirse),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (k.error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(k.error!, textAlign: TextAlign.center, style: _error)),
        const SizedBox(height: 4),
        Center(
          child: TextButton.icon(
            onPressed: () => setState(() => _paso = PasoVentana.elegir),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Volver', style: TextStyle(fontSize: 16)),
          ),
        ),
      ],
    ),
  );

  Widget _caja(Widget hijo) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0x33000000), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white38, width: 1.5)),
    child: hijo,
  );

  /// Ya tiene campaña: su código (para pasárselo al amigo) o contra quién juega.
  Widget _codigo() => ListenableBuilder(
    listenable: k,
    builder: (_, _) {
      final c = k.campana, rival = k.rival;
      if (c == null) return _crearOUnirse();
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _titulo(rival == null ? 'Tu campaña está lista' : '¡Campaña contra ${rival.nombre}!'),
          Text(rival == null ? 'Pásale este código a tu amigo:' : 'Código de la campaña:', style: const TextStyle(fontSize: 17)),
          SelectableText(c.codigo, style: const TextStyle(fontSize: 48, height: 1.2, fontWeight: FontWeight.w900, letterSpacing: 10, color: dorado)),
          Text(
            rival == null
                ? 'Cuando entre, juegan las misiones en orden y la XP se va sumando.'
                : 'Juegan las misiones en orden; la XP de cada una se va sumando.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, height: 1.3),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 14,
            runSpacing: 8,
            children: [
              Boton3D(icono: Icons.check, texto: 'Listo', alto: 52, tamTexto: 21, tinta: tintaVerde, alPulsar: widget.alCampana),
              TextButton(
                onPressed: () {
                  k.salir();
                  setState(() => _paso = PasoVentana.campana);
                },
                child: const Text('Salir de esta campaña', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final m = MediaQuery.of(context);
    return ColoredBox(
      color: const Color(0x99040814),
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 8 + m.viewInsets.bottom),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: BoxDecoration(
                gradient: _fondoVentana,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white70, width: 2),
                boxShadow: const [BoxShadow(color: Color(0xcc000000), blurRadius: 30)],
              ),
              child: Stack(
                children: [
                  switch (_paso) {
                    PasoVentana.elegir => _elegir(),
                    PasoVentana.campana => _crearOUnirse(),
                    PasoVentana.codigo => _codigo(),
                  },
                  if (widget.alCerrar != null)
                    Positioned(
                      top: -6,
                      right: -6,
                      child: IconButton(tooltip: 'Cerrar', onPressed: widget.alCerrar, icon: const Icon(Icons.close, size: 28)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Al final de una misión de la campaña: cómo va la campaña (con los puntos de esta misión,
/// aunque todavía no hayan llegado).
class ResumenFinCampana extends StatefulWidget {
  const ResumenFinCampana(this.j, this.d, {super.key});
  final JuegoIguanas j;
  final Duelo d;
  @override
  State<ResumenFinCampana> createState() => _ResumenFinCampanaState();
}

class _ResumenFinCampanaState extends State<ResumenFinCampana> {
  StreamSubscription<Campana>? _sub;
  Campana? _c;

  @override
  void initState() {
    super.initState();
    final codigo = widget.j.campanaDuelo;
    if (codigo != null) _sub = widget.j.red.verCampana(codigo).listen((c) => mounted ? setState(() => _c = c) : null);
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final j = widget.j, d = widget.d, c = _c, r = j.rondaCampana;
    int total(String uid, int ahora) => (c?.total(uid) ?? 0) + (c?.puntosRonda(uid, r) == null ? ahora : 0);
    final mio = total(d.yo.uid, d.misPuntos), suyo = total(d.rival.uid, d.puntosRival);
    // Las vidas que se lleva cada uno a la próxima ronda (las del rival, cuando las anota).
    final misVidas = j.mundo.perdio ? 0 : j.mundo.vidas;
    final susVidas = d.estadoRival == EstadoRival.perdio ? 0 : c?.puntosRonda(d.rival.uid, r) != null ? c!.vidasDe(d.rival.uid) : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Campaña', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white70)),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TarjetaPuntos(nombre: d.yo.nombre, xp: mio, yo: true, lider: mio > suyo, vidas: misVidas),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('VS', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: dorado))),
            TarjetaPuntos(nombre: d.rival.nombre, xp: suyo, yo: false, lider: suyo > mio, vidas: susVidas),
          ],
        ),
        if (c != null && c.ronda > r && c.listos[d.rival.uid] == c.ronda)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('¡${d.rival.nombre} ya quiere jugar la Misión ${c.mision}!', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: crema)),
          ),
      ],
    );
  }
}
