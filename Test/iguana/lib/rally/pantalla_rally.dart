/// El Rally: el menú, la sala y la carrera con sus controles.
library;

import 'dart:async';
import 'dart:io' show Directory;
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../boxeo/registro.dart' show largoApodo, limpiarApodo;
import '../boxeo/vibracion.dart';
import 'bolsa.dart';
import 'carrera.dart';
import 'conexion_rally.dart';
import 'controles.dart';
import 'exportar.dart';
import 'detalles.dart';
import 'escena.dart';
import 'fisica.dart';
import 'manejo.dart';
import 'motor.dart';
import 'neumaticos.dart';
import 'pista.dart';
import 'reglas.dart';
import 'repeticion.dart';
import 'trazado.dart';
import 'records.dart';
import 'silencio.dart';

const _naranja = Color(0xffff8a1e), _fondo = Color(0xff0d1118), _panel = Color(0xe6141a26);
String _tiempo(int ms) => '${ms ~/ 60000}:${(ms ~/ 1000 % 60).toString().padLeft(2, '0')}.${(ms ~/ 10 % 100).toString().padLeft(2, '0')}';

class PantallaRally extends StatefulWidget {
  const PantallaRally({super.key, this.red, this.motor, this.sonido = true, this.carpeta = carpetaDelJuego});

  /// Dónde se guardan los récords.
  final Future<Directory?> Function() carpeta;
  final ConexionRally? red;

  /// Quien dibuja (null: el del teléfono).
  final Motor Function()? motor;
  final bool sonido;
  @override
  State<PantallaRally> createState() => _PantallaRallyState();
}

class _PantallaRallyState extends State<PantallaRally> with WidgetsBindingObserver {
  Color4 _color = Color4.chucho;
  final _apodo = TextEditingController();
  /// Con cuál pista empieza la práctica, y la que se corre en línea cuando es una sola (null: al azar).
  int? _pista;
  Control _control = Control.botones;
  bool _linea = false;

  /// La sala que se cree será solo con botones: sin volante ni inclinación para nadie.
  bool _soloBotones = false;

  /// Si se quieren ocultar las notificaciones al correr, y si el teléfono ya dio el permiso (null: no puede).
  bool _silencio = false;

  /// El modo light: los gráficos al mínimo, para teléfonos sencillos.
  bool _light = false;

  /// El modo light, y además sin ver a los rivales (ni chocar con ellos) ni las notas del copiloto.
  bool _ultra = false;

  /// Correr sin la voz del copiloto (las notas de la pantalla siguen).
  bool _sinAsistente = false;
  bool? _permitido;
  int _cupo = 4, _etapas = etapasPorDefecto, _maquinas = 3;
  bool _ocupado = false;
  SalaRally? _sala;

  /// Qué pistas tocan (bolsa.dart): las carreras en línea y las prácticas, cada una por su lado.
  final _bolsaLinea = BolsaPistas('rally_bolsa_linea'), _bolsaPractica = BolsaPistas('rally_bolsa_practica');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_leer());
    unawaited(_mirarPermiso());
  }

  Future<void> _mirarPermiso() async {
    final p = await silencioPermitido();
    if (mounted) setState(() => _permitido = p);
  }

  Future<void> _leer() async {
    await Future.wait([_bolsaLinea.leer(), _bolsaPractica.leer()]);
    try {
      final p = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _color = Color4.values.where((c) => c.name == p.getString('rally_color')).firstOrNull ?? _color;
        _apodo.text = p.getString('rally_apodo') ?? limpiarApodo(p.getString('boxeo_apodo') ?? '');
        _control = Control.values.where((c) => c.name == p.getString('rally_control')).firstOrNull ?? _control;
        _silencio = p.getBool('rally_silencio') ?? false;
        _light = p.getBool('rally_light') ?? false;
        // Quien lo tenía prendido de antes del código también tiene que ponerlo.
        _ultra = (p.getBool('rally_ultra') ?? false) && (p.getBool('rally_ultra_codigo') ?? false);
        _sinAsistente = p.getBool('rally_sin_asistente') ?? false;
      });
    } catch (e) {
      debugPrint('Rally: $e');
    }
  }

  Future<void> _guardar() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('rally_color', _color.name);
      await p.setString('rally_apodo', _nombre);
    } catch (e) {
      debugPrint('Rally: $e');
    }
  }

  String get _nombre => limpiarApodo(_apodo.text);
  FichaRally get _ficha => (apodo: _nombre, color: _color);

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s != AppLifecycleState.resumed) return;
    _sala?.latir();
    // Puede venir de dar (o quitar) el permiso en los ajustes.
    unawaited(_mirarPermiso());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_sala?.salir());
    _apodo.dispose();
    super.dispose();
  }

  void _dice(String t) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(t), duration: const Duration(seconds: 3)));

  late final _records = Records(switch (widget.red) { final RecordsEnLinea r => r, _ => null }, widget.carpeta);

  Future<void> _correr(Carrera c, {bool soloBotones = false}) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PantallaCarrera(carrera: c, motor: widget.motor?.call() ?? MotorNativo(), sonido: widget.sonido, control: soloBotones ? Control.botones : _control, silencio: _silencio, light: _light || _ultra, copiloto: !_sinAsistente)));

  /// Oculta o deja ver las notificaciones al correr; la primera vez lleva a dar el permiso.
  Future<void> _notificacionesDelMenu() async {
    final ocultas = _silencio && _permitido == true;
    setState(() => _silencio = !ocultas);
    try {
      await (await SharedPreferences.getInstance()).setBool('rally_silencio', _silencio);
    } catch (e) {
      debugPrint('Rally: $e');
    }
    if (ocultas || _permitido == true || !mounted) return;
    final ir = await showDialog<bool>(
      context: context,
      builder: (x) => AlertDialog(
        title: const Text('Sin notificaciones al correr'),
        content: const Text('Android pide un permiso una sola vez: en la lista que se abre, activa «Total Boxing» y vuelve al juego.\n\nMientras corres, los mensajes llegan sin asomarse. Las llamadas y las alarmas sí suenan.'),
        actions: [TextButton(onPressed: () => Navigator.pop(x, false), child: const Text('Ahora no')), FilledButton(onPressed: () => Navigator.pop(x, true), child: const Text('Abrir ajustes'))],
      ),
    );
    if (ir == true) await abrirAjustesDeSilencio();
  }

  Future<void> _recuerda(String llave, bool si) async {
    try {
      await (await SharedPreferences.getInstance()).setBool(llave, si);
    } catch (e) {
      debugPrint('Rally: $e');
    }
  }

  void _cambiaLight(bool si) {
    setState(() => _light = si);
    unawaited(_recuerda('rally_light', si));
    if (si && _ultra) _cambiaUltra(false);
  }

  /// Uno u otro: el Ultra light ya trae todo lo del modo light.
  void _cambiaUltra(bool si) {
    setState(() => _ultra = si);
    unawaited(_recuerda('rally_ultra', si));
    if (si && _light) _cambiaLight(false);
  }

  /// El Ultra light no es para cualquiera: cada vez que se prende pide el código secreto.
  Future<void> _pideUltra() async {
    final c = await showDialog<String>(context: context, builder: (_) => const _CodigoSecreto());
    if (c == null || !mounted) return;
    if (c.trim().toLowerCase() != _codigoUltra) return _dice('Código incorrecto');
    unawaited(_recuerda('rally_ultra_codigo', true));
    _cambiaUltra(true);
  }

  void _cambiaAsistente(bool sin) {
    setState(() => _sinAsistente = sin);
    unawaited(_recuerda('rally_sin_asistente', sin));
  }

  Future<void> _controlesDelMenu() async {
    final c = await escogerControl(context, _control);
    if (c == null || !mounted) return;
    setState(() => _control = c);
    try {
      await (await SharedPreferences.getInstance()).setString('rally_control', c.name);
    } catch (e) {
      debugPrint('Rally: $e');
    }
  }

  void _practicar() {
    unawaited(_guardar());
    const nombres = ['Relámpago', 'Turbo', 'Ceniza'];
    final otros = Color4.values.where((c) => c != _color).toList(), reloj = Stopwatch()..start();
    final orden = _bolsaPractica.tocan(_etapas, Random(), primera: _pista);
    _bolsaPractica.nueva();
    unawaited(_correr(Carrera(
      corredores: [Corredor(_nombre.isEmpty ? 'Piloto' : _nombre, _color), for (var i = 0; i < _maquinas; i++) Corredor(nombres[i], otros[i], maquina: true)],
      yo: 0,
      etapasTotal: _etapas,
      semilla: DateTime.now().microsecondsSinceEpoch % 1000003,
      primera: _pista,
      orden: orden,
      alSalir: _bolsaPractica.corrio,
      escogen: true,
      solo: _ultra,
      records: _records,
      hora: () => reloj.elapsedMilliseconds,
    )));
  }

  Future<void> _entrar(Future<SalaRally> Function(ConexionRally r) como) async {
    final r = widget.red;
    if (r == null || !r.disponible) return _dice('No hay conexión con el servidor. Puedes practicar sin internet.');
    if (_ocupado) return;
    FocusScope.of(context).unfocus();
    unawaited(_guardar());
    setState(() => _ocupado = true);
    r.historia = _bolsaLinea.texto;
    try {
      final s = await como(r);
      if (!mounted) return unawaited(s.salir());
      setState(() => _sala = s);
      unawaited(s.empieza.then((p) => _empieza(s, p)));
    } on RallyNoSePudo catch (e) {
      if (mounted) _dice(e.porque);
    } catch (e) {
      debugPrint('Rally: $e');
      if (mounted) _dice('No se pudo entrar. Revisa tu internet.');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _empieza(SalaRally s, PartidaRally? p) async {
    if (!mounted || !identical(_sala, s)) return p == null ? null : unawaited(p.canal.salir());
    setState(() => _sala = null);
    if (p == null) return;
    _bolsaLinea.nueva();
    await _correr(Carrera(corredores: p.corredores, yo: p.yo, etapasTotal: p.etapas, semilla: p.semilla, hora: p.hora, canal: p.canal, primera: p.pista, orden: p.orden, alSalir: _bolsaLinea.corrio, escogen: true, solo: _ultra, records: _records), soloBotones: p.soloBotones);
  }

  Future<void> _conCodigo() async {
    final t = TextEditingController();
    final c = await showDialog<String>(
      context: context,
      builder: (x) => AlertDialog(
        title: const Text('Código de la sala'),
        content: TextField(controller: t, autofocus: true, maxLength: 4, textCapitalization: TextCapitalization.characters, style: const TextStyle(fontSize: 28, letterSpacing: 10, fontWeight: FontWeight.w900), onSubmitted: (v) => Navigator.pop(x, v)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(x), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(x, t.text), child: const Text('Entrar')),
        ],
      ),
    );
    if (c != null && c.trim().isNotEmpty && mounted) await _entrar((r) => r.entrar(c, _ficha));
  }

  void _dejarSala() {
    final s = _sala;
    setState(() => _sala = null);
    unawaited(s?.salir());
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _sala == null,
    onPopInvokedWithResult: (salio, _) {
      if (!salio) _dejarSala();
    },
    child: Scaffold(
      backgroundColor: _fondo,
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/rally/portada_rally.webp', fit: BoxFit.cover),
          const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [Color(0x100d1118), Color(0xb00d1118)], stops: [.45, .75]))),
          SafeArea(
            minimum: const EdgeInsets.all(12),
            child: Stack(
              children: [
                Align(
                  alignment: Alignment.topLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton.filledTonal(key: const Key('rally_volver'), tooltip: 'Volver', onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back)),
                      const SizedBox(width: 12),
                      const Text('RALLY', style: TextStyle(fontSize: 40, height: 1, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, letterSpacing: 2, shadows: [Shadow(blurRadius: 12)])),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.bottomLeft,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _interruptor('rally_ultra', 'Ultra light (sin rivales)', _ultra, (si) => si ? unawaited(_pideUltra()) : _cambiaUltra(false)),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _interruptor('rally_light', 'Modo light', _light, _cambiaLight),
                          const SizedBox(width: 8),
                          _interruptor('rally_sin_asistente', 'Sin asistente', _sinAsistente, _cambiaAsistente),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_permitido != null) ...[
                            _texto('rally_silencio', 'Recibir mensajes: ${_silencio && _permitido! ? 'No' : 'Sí'}', () => unawaited(_notificacionesDelMenu())),
                            const SizedBox(width: 8),
                          ],
                          _texto('rally_controles', 'Control: ${_control.nombre}', () => unawaited(_controlesDelMenu())),
                        ],
                      ),
                    ],
                  ),
                ),
                // En una pantalla muy baja se achica entero: aquí nunca hay que arrastrar.
                Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: SizedBox(width: 336, child: _sala == null ? _menu() : _espera(_sala!))),
                ),
              ],
            ),
          ),
          if (_ocupado) const ColoredBox(color: Color(0x88000000), child: Center(child: CircularProgressIndicator(color: _naranja))),
        ],
      ),
    ),
  );

  /// Solo letras sobre un fondo medio transparente: abajo, sin tapar el auto de la portada.
  Widget _texto(String llave, String t, VoidCallback f) => TextButton(
    key: Key(llave),
    onPressed: f,
    style: TextButton.styleFrom(
      backgroundColor: const Color(0x660d1118),
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 32),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    child: Text(t, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
  );

  Widget _interruptor(String llave, String nombre, bool va, ValueChanged<bool> cambia) => MergeSemantics(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => cambia(!va),
      child: Container(
        height: 32,
        padding: const EdgeInsets.only(left: 10, right: 2),
        decoration: BoxDecoration(color: const Color(0x660d1118), borderRadius: BorderRadius.circular(16)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(nombre, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
            SizedBox(
              width: 46,
              child: FittedBox(
                child: Switch(key: Key(llave), value: va, activeTrackColor: _naranja, activeThumbColor: Colors.white, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, onChanged: cambia),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// Un renglón con su valor entre dos flechas.
  Widget _renglon(String titulo, String valor, void Function(int d) mueve, {bool ancho = false}) => Container(
    height: 42,
    margin: const EdgeInsets.only(bottom: 5),
    padding: const EdgeInsets.only(left: 12),
    decoration: BoxDecoration(color: const Color(0x18ffffff), borderRadius: BorderRadius.circular(12)),
    child: Row(
      children: [
        Text(titulo, style: const TextStyle(fontSize: 13, color: Colors.white70, fontWeight: FontWeight.w700)),
        if (!ancho) const Spacer(),
        IconButton(key: Key('$titulo-'), tooltip: '$titulo: anterior', visualDensity: VisualDensity.compact, onPressed: () => setState(() => mueve(-1)), icon: const Icon(Icons.chevron_left, color: _naranja)),
        if (ancho) Expanded(child: _valor(valor)) else SizedBox(width: 34, child: _valor(valor)),
        IconButton(key: Key('$titulo+'), tooltip: '$titulo: siguiente', visualDensity: VisualDensity.compact, onPressed: () => setState(() => mueve(1)), icon: const Icon(Icons.chevron_right, color: _naranja)),
      ],
    ),
  );
  /// Al crear la sala: que todos giren con los botones, o que cada uno use lo suyo.
  Widget _filaSoloBotones() => MergeSemantics(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _soloBotones = !_soloBotones),
      child: Container(
        height: 42,
        margin: const EdgeInsets.only(bottom: 5),
        padding: const EdgeInsets.only(left: 12, right: 4),
        decoration: BoxDecoration(color: const Color(0x18ffffff), borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            const Expanded(child: Text('Todos con botones (sin volante)', style: TextStyle(fontSize: 13, color: Colors.white70, fontWeight: FontWeight.w700))),
            SizedBox(
              width: 50,
              child: FittedBox(
                child: Switch(key: const Key('rally_solo_botones'), value: _soloBotones, activeTrackColor: _naranja, activeThumbColor: Colors.white, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, onChanged: (v) => setState(() => _soloBotones = v)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _valor(String v) => FittedBox(fit: BoxFit.scaleDown, child: Text(v, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)));

  Widget _boton(String t, IconData i, VoidCallback? f, {bool fuerte = false}) => Expanded(
    child: Padding(
      padding: const EdgeInsets.all(3),
      child: FilledButton.icon(
        onPressed: f,
        icon: Icon(i, size: 19),
        label: FittedBox(child: Text(t)),
        style: FilledButton.styleFrom(backgroundColor: fuerte ? _naranja : const Color(0xff2a3448), foregroundColor: fuerte ? Colors.black : Colors.white, padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8), textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
      ),
    ),
  );

  /// Los autos para escoger, todos en una fila que se desliza.
  Widget _autos(void Function(Color4) alTocar, Color4 va, {Set<Color4> ocupados = const {}, bool enMenu = false}) => _FilaAutos(alTocar: alTocar, va: va, ocupados: ocupados, enMenu: enMenu);

  Widget _caja(List<Widget> hijos) => Container(padding: const EdgeInsets.fromLTRB(12, 10, 12, 6), decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: hijos));

  static int _da(int v, int d, int menos, int mas) => menos + (v + d - menos) % (mas - menos + 1);

  Widget _pestana(String t, IconData i, bool linea) => Expanded(
    child: GestureDetector(
      key: Key(linea ? 'rally_en_linea' : 'rally_solo'),
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _linea = linea),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 38,
        decoration: BoxDecoration(color: _linea == linea ? _naranja : Colors.transparent, borderRadius: BorderRadius.circular(12)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(i, size: 18, color: _linea == linea ? Colors.black : Colors.white70),
            const SizedBox(width: 6),
            Text(t, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: _linea == linea ? Colors.black : Colors.white70)),
          ],
        ),
      ),
    ),
  );

  /// Primero quién eres, después cómo juegas: solo o en línea, cada cual con lo suyo.
  Widget _menu() {
    final pista = _pista == null ? 'Cualquiera' : '${etapas[_pista!].nombre}${etapas[_pista!].noche ? ' (noche)' : ''}';
    void cambiaPista(int d) => _pista = (p) { return p < 0 ? null : p; }(_da(_pista ?? -1, d, -1, etapas.length - 1));
    return _caja([
      SizedBox(
        height: 42,
        child: TextField(controller: _apodo, maxLength: largoApodo, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800), decoration: InputDecoration(labelText: 'Tu nombre', isDense: true, counterText: '', contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
      ),
      const SizedBox(height: 6),
      _autos((c) => setState(() => _color = c), _color, enMenu: true),
      const SizedBox(height: 8),
      DecoratedBox(
        decoration: BoxDecoration(color: const Color(0x18ffffff), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [_pestana('PRÁCTICA', Icons.sports_motorsports, false), _pestana('EN LÍNEA', Icons.public, true)]),
      ),
      const SizedBox(height: 8),
      if (_linea) _renglon('Jugadores', '$_cupo', (d) => _cupo = _da(_cupo, d, 2, maxAutos)) else _renglon('Empezar en', pista, cambiaPista, ancho: true),
      _renglon('Etapas', '$_etapas', (d) => _etapas = _da(_etapas, d, 1, maxEtapas)),
      // En línea, varias salen al azar; si es una sola, la escoge quien abre la sala.
      if (_linea && _etapas == 1) _renglon('Pista', pista, cambiaPista, ancho: true),
      if (_linea) _filaSoloBotones(),
      if (_linea)
        Row(children: [_boton('CÓDIGO', Icons.password, () => unawaited(_conCodigo())), _boton('BUSCAR', Icons.travel_explore, () => unawaited(_entrar((r) => r.cualquiera(_ficha))))])
      else
        _renglon('Máquinas', '$_maquinas', (d) => _maquinas = _da(_maquinas, d, 0, 3)),
      Row(children: [_linea ? _boton('CREAR SALA', Icons.add_circle, () => unawaited(_entrar((r) => r.crear(_ficha, cupo: _cupo, etapas: _etapas, pista: _etapas == 1 ? _pista : null, soloBotones: _soloBotones))), fuerte: true) : _boton('¡A CORRER!', Icons.flag, _practicar, fuerte: true)]),
    ]);
  }

  Widget _espera(SalaRally s) => ValueListenableBuilder(
    valueListenable: s.gente,
    builder: (context, gente, _) {
      final yo = gente.where((g) => g.soyYo).firstOrNull;
      return _caja([
        Row(
          children: [
            const Text('SALA ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            Text(s.codigo, key: const Key('rally_codigo'), style: const TextStyle(fontSize: 34, height: 1.1, letterSpacing: 6, fontWeight: FontWeight.w900, color: _naranja)),
            const Spacer(),
            Text('${gente.length} de ${s.cupo}\n${s.etapas} ${s.etapas == 1 ? 'etapa' : 'etapas'}${s.pista == null ? '' : '\n${etapas[s.pista!].nombre}'}', textAlign: TextAlign.right, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 8),
        for (var f = 0; f < s.cupo; f += 2)
          Row(
            children: [
              for (var i = f; i < f + 2; i++)
                Expanded(
                  child: i >= s.cupo
                      ? const SizedBox()
                      : Container(
                          margin: const EdgeInsets.all(2.5),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          height: 44,
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(color: i < gente.length ? Color(gente[i].color.valor).withValues(alpha: .45) : const Color(0x22ffffff), borderRadius: BorderRadius.circular(10)),
                          child: Text(i < gente.length ? '${gente[i].apodo}${gente[i].soyYo ? ' (tú)' : ''}${i == 0 ? '\ndirige la sala' : ''}' : 'Esperando jugador…', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, height: 1.15, fontWeight: FontWeight.w700, color: i < gente.length ? Colors.white : Colors.white54)),
                        ),
                ),
            ],
          ),
        const SizedBox(height: 4),
        const Text('Escoge tu auto', style: TextStyle(fontSize: 13)),
        const SizedBox(height: 4),
        _autos((c) async {
          if (c == yo?.color) return;
          try {
            if (!await s.escoger(c)) return mounted ? _dice('Ese auto ya lo tiene otro') : null;
            _color = c;
            unawaited(_guardar());
          } catch (e) {
            debugPrint('Rally: $e');
          }
        }, yo?.color ?? _color, ocupados: {for (final g in gente) if (!g.soyYo) g.color}),
        const SizedBox(height: 8),
        Row(
          children: [
            _boton('SALIR', Icons.logout, _dejarSala),
            if (s.mando)
              _boton(gente.length < 2 ? 'FALTA UN JUGADOR' : 'EMPEZAR CON ${gente.length}', Icons.flag, gente.length < 2 ? null : () async {
                try {
                  if (!await s.empezar() && mounted) _dice('No se pudo empezar. Intenta otra vez.');
                } catch (e) {
                  if (mounted) _dice('No se pudo empezar. Revisa tu internet.');
                }
              }, fuerte: true)
            else
              const Expanded(child: Text('Empieza cuando lo decida\nquien dirige la sala', textAlign: TextAlign.center, style: TextStyle(fontSize: 12))),
          ],
        ),
      ]);
    },
  );
}

// ---------------------------------------------------------------------------------------------

/// La fila de autos: cada uno con su foto y su nombre. El escogido siempre queda a la vista.
class _FilaAutos extends StatefulWidget {
  const _FilaAutos({required this.alTocar, required this.va, required this.ocupados, required this.enMenu});
  final void Function(Color4) alTocar;
  final Color4 va;
  final Set<Color4> ocupados;

  /// En el menú principal, y solo ahí, el primero se llama distinto.
  final bool enMenu;
  @override
  State<_FilaAutos> createState() => _FilaAutosState();
}

class _FilaAutosState extends State<_FilaAutos> {
  /// Lo ancho de cada uno: siempre queda uno cortado en la orilla, para que se note que hay más.
  static const _ancho = 70.0;
  final _corre = ScrollController();

  @override
  void initState() {
    super.initState();
    _muestra();
  }

  @override
  void didUpdateWidget(_FilaAutos antes) {
    super.didUpdateWidget(antes);
    if (antes.va != widget.va) _muestra();
  }

  void _muestra() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_corre.hasClients) return;
    final p = _corre.position, x = widget.va.index * _ancho, va = p.pixels.clamp(max(0.0, x + _ancho * 1.4 - p.viewportDimension), max(0.0, x - _ancho * .4)).clamp(0.0, p.maxScrollExtent);
    if ((va - p.pixels).abs() > 1) unawaited(_corre.animateTo(va.toDouble(), duration: const Duration(milliseconds: 220), curve: Curves.easeOut));
  });

  @override
  void dispose() {
    _corre.dispose();
    super.dispose();
  }

  Widget _auto(Color4 c) {
    final nombre = widget.enMenu && c == Color4.chucho ? 'Rayo FX' : c.nombre, ocupado = widget.ocupados.contains(c);
    return Semantics(
      button: true,
      selected: c == widget.va,
      label: 'Auto $nombre${ocupado ? ', ocupado' : ''}',
      child: GestureDetector(
        key: Key('auto_${c.name}'),
        onTap: ocupado ? null : () => widget.alTocar(c),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          width: _ancho - 4,
          height: 58,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: const Color(0xff0b0f16), borderRadius: BorderRadius.circular(12)),
          foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: c == widget.va ? _naranja : Colors.transparent, width: 3)),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Opacity(opacity: ocupado ? .3 : 1, child: Image.asset(c.foto, fit: BoxFit.cover, excludeFromSemantics: true)),
              if (ocupado) const Icon(Icons.lock, color: Colors.white, size: 21),
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  color: const Color(0x99080b11),
                  padding: const EdgeInsets.fromLTRB(4, 1, 4, 3),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(nombre, style: const TextStyle(fontSize: 11, height: 1.1, fontWeight: FontWeight.w800))),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    key: const Key('rally_autos'),
    controller: _corre,
    scrollDirection: Axis.horizontal,
    child: Row(children: [for (final c in Color4.values) _auto(c)]),
  );
}

class PantallaCarrera extends StatefulWidget {
  const PantallaCarrera({super.key, required this.carrera, required this.motor, this.sonido = true, this.control = Control.botones, this.inclinacion, this.silencio = false, this.light = false, this.copiloto = true});
  final Carrera carrera;
  final Motor motor;
  final bool sonido;

  /// Sin notificaciones mientras dure la carrera.
  final bool silencio;

  /// Los gráficos al mínimo.
  final bool light;

  /// Si se oye la voz del copiloto.
  final bool copiloto;

  /// Con qué se gira.
  final Control control;

  /// Los grados que está girado el teléfono (null: los del sensor).
  final Stream<double> Function()? inclinacion;
  @override
  State<PantallaCarrera> createState() => PantallaCarreraState();
}

class PantallaCarreraState extends State<PantallaCarrera> with SingleTickerProviderStateMixin {
  Carrera get c => widget.carrera;
  Motor get motor => widget.motor;
  int? _textura;
  String? _error;
  Escena? _escena;
  late final Ticker _reloj = createTicker(_cuadro);

  /// Lo que se ve encima cambia diez veces por segundo: no hace falta más.
  final _tablero = ValueNotifier(0);
  Duration _antes = Duration.zero;
  double _debe = 0, _tTablero = 0, _tMide = 0, _escalaTam = 1, _tRoce = 0;
  int _lentos = 0, _pitos = -1;
  bool _liviano = false;
  Size _tam = Size.zero;
  bool _abierto = false;

  /// Los botones. En un teléfono lento un toque corto puede empezar y acabar entre dos cuadros: aquí no se pierde.
  /// El toque del turbo se recuerda un momento (en pasos): si le faltaba un segundo para estar listo, sale apenas lo esté.
  static const _esperaTurbo = 90;
  int _pideTurbo = 0;
  final _gas = Pisada(), _freno = Pisada(), _turbo = Pisada(), _izq = Pisada(), _der = Pisada();

  late Control _control = widget.control;

  /// Hace cuánto soltó los botones de girar (s), y para qué lado giraba.
  double _soltado = 99, _ultimo = 0;

  /// Cuánto gira el volante de tocar o el teléfono inclinado, de -1 a 1.
  double _analogo = 0;

  /// El volante de tocar con su peso (ver manejo.dart).
  double _conPeso = 0;
  final _inclinado = ValueNotifier(0.0);
  StreamSubscription<double>? _sensor;
  AppLifecycleListener? _vida;

  @override
  void initState() {
    super.initState();
    c
      ..alCambiarPista = _otraPista
      ..control = _control.name;
    SchedulerBinding.instance.addTimingsCallback(_tiempos);
    if (widget.silencio) unawaited(silenciar(true));
    if (_control != Control.inclinar) return;
    _siente();
    // Con la aplicación atrás no se gasta batería en el sensor.
    _vida = AppLifecycleListener(onHide: _dejaDeSentir, onShow: _siente);
  }

  void _siente() {
    _sensor ??= (widget.inclinacion ?? inclinacionDelTelefono)().listen(
      (grados) => _inclinado.value = _analogo = giroDe(grados, gradosQuietos, gradosATope),
      onError: (Object e) {
        debugPrint('Rally: $e');
        if (!mounted) return;
        setState(() => _control = Control.botones);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Este teléfono no puede girar inclinándolo: quedan los botones')));
      },
    );
  }

  void _dejaDeSentir() {
    unawaited(_sensor?.cancel());
    _sensor = null;
    _analogo = _inclinado.value = 0;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_abierto) return;
    _abierto = true;
    final v = View.of(context).physicalSize;
    _tam = Size(max(v.width, v.height), min(v.width, v.height));
    unawaited(_abrir());
  }

  /// Hasta 720 líneas: en un teléfono no se nota más, y cuesta la mitad. En el modo light, 480.
  (int, int) get _puntos {
    final al = min(widget.light ? 480.0 : 720.0, _tam.height) * _escalaTam;
    return ((al * _tam.width / _tam.height / 2).round() * 2, (al / 2).round() * 2);
  }

  Future<void> _abrir() async {
    try {
      final p = await SharedPreferences.getInstance();
      final (an, al) = _puntos;
      final t = await motor.abrir(an, al, liviano: p.getBool('rally_liviano') ?? false, light: widget.light, ultra: c.solo);
      _liviano = widget.light || await motor.basico();
      if (!mounted) return;
      mensajesDeMallas().forEach(motor.poner);
      motor
        ..poner(await mensajeDeRecurso(0, 'assets/rally/suelo.webp'))
        ..poner(await mensajeDeRecurso(1, 'assets/rally/plantas.webp'));
      for (final (i, x) in c.corredores.indexed) {
        if (c.solo && i != c.yo) continue;
        motor
          ..poner(await mensajeDePlaca(i, x.apodo, x.color.placa, negra: x.color.placaNegra))
          ..poner(await mensajeDePintura(i, x.color.modelo));
      }
      if (!mounted) return;
      setState(() => _textura = t);
      _otraPista();
      await _reloj.start();
    } on TickerCanceled {
      return;
    } catch (e) {
      debugPrint('Rally: $e');
      if (mounted) setState(() => _error = e is PlatformException ? e.message ?? '$e' : '$e');
    }
  }

  /// Las fachadas de la ciudad ocupan mucho: se mandan solo si toca esa pista, y una vez.
  bool _fachadas = false;
  Future<void> _mandaFachadas() async {
    if (_fachadas || c.pista.ciudad == null) return;
    _fachadas = true;
    try {
      final m = await mensajeDeRecurso(12, 'assets/rally/fachadas.webp');
      if (mounted) motor.poner(m);
    } catch (e) {
      _fachadas = false;
      debugPrint('Rally: $e');
    }
  }

  void _otraPista() {
    unawaited(_mandaFachadas());
    _mira = null;
    _acabaRepeticion(null);
    _repetida = false;
    _sinTabla = false;
    final antes = _escena;
    final e = _escena = Escena(c.pista, motor, c.autos, [for (final x in c.corredores) x.color], yo: c.yo, light: widget.light, solo: c.solo, aparte: true)..olvidar();
    antes?.cerrar();
    e.calidad = antes?.calidad ?? (_liviano ? 0 : 2);
    e.prepararPista(c.mio.s, cuantos: 20);
    _pitos = -1;
    _copiloto = Copiloto();
    _faltaMotor = _hablando = 0;
    _avisoCauchos = false;
    if (c.canal != null || c.records == null) return c.estoyListo();
    unawaited(_conFantasma(e));
  }

  Timer? _esperaFantasma;

  /// La práctica espera un momento por el fantasma del récord. Si no llega (sin internet, o no hay), sale igual.
  Future<void> _conFantasma(Escena e) async {
    final viene = c.buscarFantasma().then((si) async {
      final f = c.fantasma;
      if (!si || f == null) return;
      // En el Ultra light no se dibuja, como los demás: queda su nombre y a cuánto va.
      if (!c.solo) {
        final placa = await mensajeDePlaca(maxAutos, f.nombre, f.color.placa, negra: f.color.placaNegra), pintura = await mensajeDePintura(maxAutos, f.color.modelo);
        if (!mounted || !identical(_escena, e)) return;
        motor
          ..poner(placa)
          ..poner(pintura);
        e
          ..sombraModelo = f.color.modelo
          ..sombra = c.sombra;
      }
    }).catchError((Object x) => debugPrint('Récord: $x'));
    var salio = false;
    void lista() {
      if (salio || !mounted || !identical(_escena, e)) return;
      salio = true;
      _esperaFantasma?.cancel();
      c.estoyListo();
    }

    _esperaFantasma?.cancel();
    _esperaFantasma = Timer(const Duration(milliseconds: 3500), lista);
    await viene;
    lista();
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_tiempos);
    _reloj.dispose();
    _esperaFantasma?.cancel();
    _escena?.cerrar();
    _vida?.dispose();
    _dejaDeSentir();
    if (widget.silencio) unawaited(silenciar(false));
    unawaited(c.salir());
    unawaited(motor.cerrar());
    _tablero.dispose();
    _viendo.dispose();
    _negro.dispose();
    _inclinado.dispose();
    super.dispose();
  }

  void _suena(String n, double f) {
    if (widget.sonido) motor.suena(n, f);
  }

  void _cuadro(Duration ahora) {
    // La física sigue al reloj de verdad aunque el teléfono dibuje pocos cuadros o se trabe un momento: ningún auto corre
    // más lento que otro. Lo dibujado sí avanza a lo sumo una décima, para que no dé saltos la cámara.
    final real = (ahora - _antes).inMicroseconds / 1e6, dt = min(.1, real);
    _antes = ahora;
    _debe += min(2.0, real);
    var e = _escena!;
    final rodando = _repite;
    while (_debe >= pasoFisica) {
      _debe -= pasoFisica;
      final freno = _freno.paso(), gas = _gas.paso(), der = _der.paso(), izq = _izq.paso();
      _soltado = der || izq ? 0 : _soltado + pasoFisica;
      _conPeso += (_analogo - _conPeso) * min(1, pasoFisica / HandlingConfig.pesoVolante);
      if (der != izq) _ultimo = der ? 1 : -1;
      c.mandos
        ..giro = _control == Control.volante
            ? _conPeso
            : _control == Control.inclinar
            ? _analogo
            : der || izq
            ? (der ? 1.0 : 0.0) - (izq ? 1.0 : 0.0)
            : c.mio.acomoda(_soltado, _ultimo)
        ..frena = freno
        ..acelera = gas && !freno
        ..turbo = _turbo.paso() || _pideTurbo > 0;
      if (_pideTurbo > 0) _pideTurbo--;
      e.recordar();
      c.paso();
      _vigila();
      e = _escena!;
      _sucesos(e);
    }
    if (_mira != null) _sigueMirando(e, dt);
    if (rodando == null && _mira == null && c.hayRepeticion && !_repetida) _empiezaRepeticion(e);
    if (_mira case final i?) {
      e
        ..prepararPista(c.autos[i].s, cuantos: _negro.value ? 3 : 1)
        ..pintar(_debe / pasoFisica, dt);
    } else if (_repite case final r?) {
      _rueda(e, r, dt);
    } else {
      e
        ..prepararPista(c.mio.s)
        ..pintar(_debe / pasoFisica, dt);
    }
    _pitar();
    _advertir(dt);
    _cantar();
    _motorSuena(dt);
    _tTablero += dt;
    if (_tTablero > .1) {
      _tTablero = 0;
      _tablero.value++;
    }
    _tMide += dt;
    if (_tMide > 1) {
      _tMide = 0;
      unawaited(_medir());
    }
  }

  /// La repetición de los mejores momentos, desde que se pasa la meta hasta la pista que sigue. La carrera va por debajo.
  Repeticion? _repite;
  bool _repetida = false;

  /// Si se está viendo; y si está en negro mientras se arma el otro pedazo de pista.
  final _viendo = ValueNotifier(false), _negro = ValueNotifier(false);

  void _empiezaRepeticion(Escena e) {
    _repetida = true;
    try {
      final r = _repite = Repeticion(c.pista, c.pelicula!, c.yo, c.autos, meta: c.llegue, semilla: _azar.nextInt(1 << 30));
      e.corta(r.autos, r.camara);
      _viendo.value = true;
    } catch (x) {
      // Es un adorno: si algo falla, la carrera sigue como siempre.
      debugPrint('Repetición: $x');
      _acabaRepeticion(e);
    }
  }

  void _acabaRepeticion(Escena? e) {
    if (_repite != null) e?.corta(c.autos, null);
    _repite = null;
    _viendo.value = _negro.value = false;
  }

  /// De espectador: a quién se está viendo (null: a nadie). Solo mueve la cámara de este teléfono; la carrera sigue igual.
  int? _mira;
  double _tNegro = 0, _tSolo = 0;

  void _mirar(int i) {
    final e = _escena;
    if (e == null || c.solo) return;
    _acabaRepeticion(null);
    _mira = i;
    e
      ..mira = i
      ..corta(c.autos, null);
    _tNegro = _tSolo = 0;
    _viendo.value = true;
    _negro.value = e.faltan(_cerca(i)) > 0;
    _tablero.value++;
  }

  /// El pedazo de pista que tiene que estar armado para ver a ese.
  (double, double) _cerca(int i) => (c.autos[i].s - 15, c.autos[i].s + 150);

  /// Al de al lado en la fila: [d] es 1 o -1.
  void _mirarOtro(int d) {
    final l = c.paraVer;
    if (l.isEmpty) return;
    final k = l.indexOf(_mira ?? -1);
    _mirar(l[k < 0 ? 0 : (k + d) % l.length]);
  }

  void _dejaDeMirar(Escena e) {
    _mira = null;
    e
      ..mira = c.yo
      ..corta(c.autos, null)
      ..prepararPista(c.mio.s, cuantos: 20);
    _viendo.value = _negro.value = false;
    // La repetición, que quedó a medias o no había salido, empieza otra vez.
    _repetida = false;
    _tablero.value++;
  }

  void _sigueMirando(Escena e, double dt) {
    if (c.momento != Momento.corre) return _dejaDeMirar(e);
    // Nunca se queda en negro: si la pista tarda, se ve como vaya saliendo.
    if (_negro.value) {
      _tNegro += dt;
      _negro.value = _tNegro < 2 && e.faltan(_cerca(_mira!)) > 0;
    }
    // El que se veía llegó, se quedó o perdió la conexión: un momento más, y se pasa a otro.
    if (c.paraVer.contains(_mira)) {
      _tSolo = 0;
    } else if ((_tSolo += dt) > 3) {
      c.paraVer.isEmpty ? _dejaDeMirar(e) : _mirar(c.paraVer.first);
    }
  }

  Widget _espectador() {
    final i = _mira, l = c.paraVer;
    Widget boton(String llave, IconData icono, String dice, VoidCallback f) => IconButton(key: Key(llave), tooltip: dice, onPressed: f, iconSize: 30, color: Colors.white, icon: Icon(icono));
    if (i == null) {
      if (l.isEmpty) return const SizedBox.shrink();
      return SafeArea(
        minimum: const EdgeInsets.all(12),
        child: Align(
          // Con el motor roto todavía están los controles y la velocidad: más arriba.
          alignment: _repite != null ? Alignment.bottomCenter : const Alignment(0, .05),
          child: FilledButton.icon(
            key: const Key('rally_espectador'),
            onPressed: () => _mirar(l.first),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xdd101620), foregroundColor: Colors.white, side: const BorderSide(color: _naranja, width: 2)),
            icon: const Icon(Icons.visibility, size: 20),
            label: const Text('Espectador', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ),
      );
    }
    final q = c.corredores[i];
    return SafeArea(
      minimum: const EdgeInsets.all(12),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          key: const Key('rally_mirando'),
          decoration: BoxDecoration(color: const Color(0xcc101620), borderRadius: BorderRadius.circular(30), border: Border.all(color: Color(q.color.valor), width: 2)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              boton('rally_mira_antes', Icons.chevron_left, 'Piloto anterior', () => _mirarOtro(-1)),
              SizedBox(
                width: 170,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(q.apodo, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, height: 1.15, fontWeight: FontWeight.w900)),
                    Text('${(c.autos[i].rapidez * 3.6).round()} km/h', style: const TextStyle(fontSize: 13, height: 1.15, fontWeight: FontWeight.w700, color: Colors.white70, fontFeatures: [FontFeature.tabularFigures()])),
                  ],
                ),
              ),
              boton('rally_mira_luego', Icons.chevron_right, 'Piloto siguiente', () => _mirarOtro(1)),
              boton('rally_mira_fuera', Icons.visibility_off, 'Dejar de ver', () => _dejaDeMirar(_escena!)),
            ],
          ),
        ),
      ),
    );
  }

  void _rueda(Escena e, Repeticion r, double dt) {
    if (!c.hayRepeticion) {
      _acabaRepeticion(e);
      e
        ..prepararPista(c.mio.s, cuantos: 3)
        ..pintar(_debe / pasoFisica, dt);
      return;
    }
    final aqui = r.rango(r.toma), faltan = e.faltan(aqui);
    e.prepararPista(r.mio.s, cuantos: faltan > 0 ? 2 : 1, rangos: [aqui, if (r.proxima case final p?) r.rango(p)]);
    _negro.value = e.faltan(aqui) > 0;
    // La toma no corre hasta que su pedazo de pista está completo.
    if (!_negro.value && !r.avanzar(dt)) {
      r.siguiente();
      e.corta(r.autos, r.camara);
    }
    e
      ..recordar()
      ..pintar(1, _negro.value ? 0 : dt * r.toma.velocidad);
  }

  /// El último toque de girar: hace cuántos pasos, hacia dónde apuntaba el auto y para qué lado.
  (int, double, int)? _toque;

  /// Si a cuatro décimas del toque el auto casi no giró, queda escrito en el registro del teléfono cómo iba.
  void _vigila() {
    final t = _toque;
    if (t == null) return;
    final a = c.mio;
    final (n, rumbo, lado) = t;
    _toque = (lado > 0 ? _der : _izq).pisado && n < 24 ? (n + 1, rumbo, lado) : null;
    if (n < 24 || a.rapidez < 15 || c.momento != Momento.corre) return;
    final giro = ((a.rumbo - rumbo + pi) % (2 * pi) - pi) * lado * 180 / pi;
    if (giro < 4) debugPrint('Rally: no giró (${giro.toStringAsFixed(1)}°) a ${(a.rapidez * 3.6).round()} km/h, metro ${a.s.round()}, a ${a.d.toStringAsFixed(1)} del centro, ${a.sup.name}, volante ${a.volante.toStringAsFixed(2)}, carga ${a.carga.toStringAsFixed(2)}, en el aire ${a.enAire}, freno ${a.frenando}');
  }

  void _sucesos(Escena e) {
    _tRoce = max(0, _tRoce - pasoFisica);
    for (final a in c.autos) {
      // De los que no se ven tampoco se oye nada.
      if (c.solo && a.id != c.yo) {
        a.sucesos.clear();
        continue;
      }
      final de = c.autos[_mira ?? c.yo], lejos = (a.x - de.x).abs() + (a.z - de.z).abs(), mio = a.id == c.yo && _mira == null, oye = mio ? 1.0 : max(0, 1 - lejos / 60) * .6;
      for (final (que, f) in a.sucesos) {
        if (lejos < 200 && _repite == null) e.suceso(a, que, f);
        if (oye <= 0) continue;
        switch (que) {
          case Suceso.golpe:
            if (f > 2.5) _suena(f > 6 ? 'choque' : 'toque', oye * min(1, .3 + f / 16));
            if (mio && f > 3) vibrar(min(160, 25 + f.round() * 7), min(1, .3 + f / 18));
          case Suceso.roce:
            if (_tRoce <= 0) _suena('toque', oye * .16);
            _tRoce = .22;
          case Suceso.vidrio:
            _suena('vidrio', oye * .8);
          case Suceso.agua || Suceso.lodo:
            _suena('agua', oye * min(1, f / 40));
          case Suceso.cae:
            _suena('caida', oye * min(1, f / 10));
          case Suceso.suelto:
            _suena('toque', oye * .7);
          case Suceso.turbo:
            if (mio) {
              _suena('salida', .45);
              vibrar(90, .5);
            }
          case Suceso.cambio:
            _suena('cambio', oye * .42);
            if (f > .8) _suena('petardo${1 + _azar.nextInt(3)}', oye * (.42 + _azar.nextDouble() * .16));
          case Suceso.escape:
            if (mio) _suena('valvula', .34);
            // Una ráfaga corta, nunca igual.
            var espera = .05;
            for (var k = 2 + _azar.nextInt(3); k > 0; k--) {
              _petardos.add((_tJuego + espera, a, oye * (.26 + _azar.nextDouble() * .24)));
              espera += .07 + _azar.nextDouble() * .13;
            }
          case Suceso.revienta:
            _suena('reventon', oye * .95);
            if (mio) vibrar(260, 1);
          case Suceso.explota:
            _suena('explosion', oye * .95);
            if (mio) vibrar(420, 1);
          case Suceso.repuesto:
            break;
        }
      }
      a.sucesos.clear();
    }
  }

  Copiloto _copiloto = Copiloto();

  /// Ya se le dijo que va por donde no es.
  bool _avisado = false;

  /// Lo que falta para poder repetir cada advertencia, y cuánto espera la próxima curva para no taparla (s).
  double _faltaMotor = 0, _hablando = 0;

  /// Ya se le dijo que los cauchos se gastaron: una sola vez por etapa, porque gastados solo agarran un poco menos.
  bool _avisoCauchos = false;

  /// El motor en rojo y los cauchos gastados se advierten siempre, también sin el copiloto y en el Ultra light.
  void _advertir(double dt) {
    _faltaMotor -= dt;
    _hablando -= dt;
    final a = c.mio;
    if (!widget.sonido || c.momento != Momento.corre || c.llegue || a.fundido || _hablando > 0) return;
    String? dice;
    if (a.enRojo && a.rapidez > calorFresco && _faltaMotor <= 0) {
      dice = 'Motor recalentado, reduce la velocidad';
      _faltaMotor = 9;
    } else if (a.desgaste >= 1 && a.reventado < 0 && !_avisoCauchos) {
      dice = 'Neumáticos degradados';
      _avisoCauchos = true;
    }
    if (dice == null) return;
    _hablando = 2.4;
    motor.dice(dice);
  }

  /// Canta las curvas en voz alta. La primera, desde la cuenta.
  void _cantar() {
    if (_hablando > 0 || _mira != null) return;
    if (c.mio.calle < 0) _avisado = false;
    if (c.mio.perdido && !_avisado) {
      _avisado = true;
      if (widget.sonido && widget.copiloto) motor.dice('Camino equivocado, da la vuelta');
      vibrar(120, .5);
    }
    if (c.mio.calle >= 0) return;
    if (!widget.sonido || !widget.copiloto || c.llegue || c.momento != Momento.corre && !(c.momento == Momento.cuenta && c.reloj > -1500)) return;
    final frase = _copiloto.toca(c.pista.notas, c.mio.s, c.mio.rapidez);
    if (frase != null) motor.dice(frase);
  }

  void _pitar() {
    if (c.momento != Momento.cuenta && c.momento != Momento.corre) return;
    final f = c.reloj >= 0 ? 0 : (-c.reloj / 1000).ceil();
    if (f == _pitos) return;
    if (f > 0 && f <= 3) _suena('pito', .8);
    if (f == 0 && _pitos > 0) _suena('salida', .9);
    _pitos = f;
  }

  /// Las explosiones del escape que faltan: cuándo, de quién y qué tan fuerte.
  final _petardos = <(double, Auto, double)>[];
  final _azar = Random();
  double _tJuego = 0;
  void _petardear(double dt) {
    _tJuego += dt;
    _petardos.removeWhere((p) {
      if (p.$1 > _tJuego) return false;
      // Si ya volvió a acelerar, no explota más.
      if (!p.$2.acelerando && c.autos.contains(p.$2)) {
        _suena('petardo${1 + _azar.nextInt(3)}', p.$3);
        _escena!.fogonazo(p.$2);
      }
      return true;
    });
  }

  /// El motor de otro no llega por la red: se saca de su velocidad.
  void _comoSuena(Auto a) {
    if (!c.corredores[a.id].maquina) {
      final v = a.rapidez, m = HandlingConfig.marchas.indexWhere((t) => v < t * .97), k = m < 0 ? HandlingConfig.marchas.length - 1 : m;
      a
        ..acelerando = !a.frenando && v > 2
        ..vueltas = (v / HandlingConfig.marchas[k]).clamp(0.0, 1.0);
    }
  }

  double _tMotor = 0;
  void _motorSuena(double dt) {
    _petardear(dt);
    _tMotor += dt;
    if (!widget.sonido || _tMotor < .05) return;
    _tMotor = 0;
    final a = _repite?.mio ?? c.autos[_mira ?? c.yo], v = min(1.15, a.rapidez / velocidadMaxima);
    if (_mira != null) _comoSuena(a);
    // Cinco marchas de verdad: el tono sube con las vueltas y cae al cambiar. De abajo a arriba un bucle le da paso al otro.
    final rpm = max(1450 + (a.acelerando ? 500 : 0), 7300 * a.vueltas), alto = ((rpm - 3000) / 1900).clamp(0.0, 1.0), fuerza = c.momento == Momento.podio ? 0.0 : (a.acelerando ? .58 : .34) * sqrt(a.vive);
    final asfalto = a.sup == Superficie.asfalto, piso = a.enAire || a.sup == Superficie.nieve ? .35 : 1.0;
    motor.siguen([
      ('motor', fuerza * sqrt(1 - alto), rpm / 2760),
      ('motor_alto', fuerza * sqrt(alto), rpm / 5760),
      // Los engranajes rectos de la caja cantan con la velocidad, y el turbo con las vueltas.
      ('caja', fuerza > 0 ? v * (a.acelerando ? .17 : .11) : 0, .5 + v * 1.3),
      ('silbido', a.acelerando && fuerza > 0 ? a.vueltas * a.vueltas * .11 : 0, .65 + a.vueltas * .6),
      ('derrape', a.enAire ? 0 : max(0, a.derrape - .15) * (asfalto ? .75 : .45), asfalto ? 1.3 : .75),
      // Las piedritas contra el piso del auto: más mientras más rápido y más de lado.
      ('grava', asfalto || a.sup == Superficie.vado || a.enAire ? 0 : min(.75, (v * .55 + a.derrape * .4) * piso), .8 + v * .45),
      // El rin pelado contra el piso.
      if (a.reventado >= 0) ('grava', a.enAire ? 0 : min(.8, a.rapidez / 9), .55),
      ('viento', v * v * .5 + (a.turbo > 0 ? .3 : 0), .8 + v * .6),
      ('lluvia', c.tapada ? 0 : c.pista.en(c.pista.lluvia, a.s) * .5 * (1 - c.pista.en(c.pista.techo, a.s)), 1),
    ]);
  }

  /// Lo que tardan el hilo del juego y el que pinta la pantalla: suma, peor (ms) y cuántos cuadros. Sale en el registro del
  /// teléfono (adb logcat -s flutter), para saber cuál es el que no alcanza.
  double _juego = 0, _pinta = 0, _peorJuego = 0, _peorPinta = 0;
  int _contados = 0;
  void _tiempos(List<FrameTiming> l) {
    for (final t in l) {
      final a = t.buildDuration.inMicroseconds / 1000, b = t.rasterDuration.inMicroseconds / 1000;
      _juego += a;
      _pinta += b;
      _peorJuego = max(_peorJuego, a);
      _peorPinta = max(_peorPinta, b);
      _contados++;
    }
  }

  /// Si el teléfono no llega, baja solo: primero los efectos, después el modo liviano, y de último, y poco, los puntos de
  /// la imagen: es lo que más se nota.
  Future<void> _medir() async {
    final (fps, ms) = await motor.medir();
    if (_contados > 0) debugPrint('Rally: juego ${(_juego / _contados).toStringAsFixed(1)} ms (peor ${_peorJuego.round()}), pantalla ${(_pinta / _contados).toStringAsFixed(1)} ms (peor ${_peorPinta.round()})');
    _juego = _pinta = _peorJuego = _peorPinta = 0;
    _contados = 0;
    if (mounted) c.midio(fps);
    // Con el turbo se dibuja de más por unos segundos: no cuenta para bajar la calidad.
    if (!mounted || fps <= 0 || c.momento != Momento.corre || c.mio.turbo > 0) return;
    _lentos = (_liviano ? fps < 28 || ms > 34 : fps < 46 || ms > 19) ? _lentos + 1 : max(0, _lentos - 1);
    if (_lentos < 3) return;
    _lentos = 0;
    final e = _escena!;
    if (e.calidad > 1) {
      e.calidad = 1;
    } else if (!_liviano) {
      _liviano = true;
      e.calidad = 0;
      motor.alivia();
      // La próxima vez ya empieza así.
      unawaited(SharedPreferences.getInstance().then((p) => p.setBool('rally_liviano', true)));
    } else if (_escalaTam > .75) {
      _escalaTam -= .1;
      final (an, al) = _puntos;
      motor.tamano(an, al);
    }
  }

  Future<void> _salir() async {
    final si = c.momento == Momento.podio || (await showDialog<bool>(
              context: context,
              builder: (x) => AlertDialog(
                title: const Text('¿Salir de la carrera?'),
                content: Text(c.canal == null ? 'Se pierde lo que llevas.' : 'Los demás siguen sin ti.'),
                actions: [TextButton(onPressed: () => Navigator.pop(x, false), child: const Text('Seguir')), FilledButton(onPressed: () => Navigator.pop(x, true), child: const Text('Salir'))],
              ),
            ) ??
            false);
    if (si && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (salio, _) {
      if (!salio) unawaited(_salir());
    },
    child: Scaffold(
      backgroundColor: Colors.black,
      body: _error != null
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [Text('Este teléfono no pudo abrir el Rally:\n$_error', textAlign: TextAlign.center), const SizedBox(height: 12), FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Volver'))]),
            )
          : Stack(
              fit: StackFit.expand,
              children: [
                if (_textura != null) RepaintBoundary(child: Texture(textureId: _textura!)) else const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(color: _naranja), SizedBox(height: 10), Text('Preparando la pista…')])),
                ValueListenableBuilder(valueListenable: _negro, builder: (_, si, _) => si ? const ColoredBox(color: Colors.black) : const SizedBox.shrink()),
                if (_textura != null) ...[
                  RepaintBoundary(child: ValueListenableBuilder(valueListenable: _tablero, builder: (_, _, _) => c.momento == Momento.tabla || c.momento == Momento.podio ? const SizedBox.shrink() : _Tablero(c, repite: _repite != null, mira: _mira))),
                  // En la repetición los pedales no hacen falta.
                  ValueListenableBuilder(valueListenable: _viendo, builder: (_, si, hijo) => Offstage(offstage: si, child: hijo), child: _controles()),
                  RepaintBoundary(child: ValueListenableBuilder(valueListenable: _tablero, builder: (_, _, _) => _espectador())),
                  RepaintBoundary(child: ValueListenableBuilder(valueListenable: _tablero, builder: (_, _, _) => c.momento == Momento.tabla || c.momento == Momento.podio ? _conRepeticion() : const SizedBox.shrink())),
                  // La cuenta y el texto se rehacen diez veces por segundo; se quita sola al acabarse el tiempo.
                  RepaintBoundary(child: ValueListenableBuilder(valueListenable: _tablero, builder: (_, _, _) => c.tapada ? EscogeNeumaticos(c, cambia: () => _tablero.value++) : const SizedBox.shrink())),
                  // Viendo los detalles, la equis de esa esquina es la de cerrarlos.
                  if (!_detalles) SafeArea(child: Align(alignment: Alignment.topRight, child: IconButton(key: const Key('rally_salir'), tooltip: 'Salir', onPressed: () => unawaited(_salir()), icon: const Icon(Icons.close, shadows: _sombra)))),
                ],
              ],
            ),
    ),
  );

  static const _minimo = EdgeInsets.symmetric(horizontal: 14, vertical: 10);

  Widget _controles() => Stack(
    fit: StackFit.expand,
    children: [
      // Los de girar toman toda la mitad izquierda, hasta la orilla misma: a gran velocidad el pulgar cae en cualquier parte.
      if (_control == Control.botones)
        Align(
          alignment: Alignment.bottomLeft,
          child: FractionallySizedBox(
            widthFactor: .46,
            heightFactor: 1,
            child: Builder(
              builder: (x) {
                final orilla = MediaQuery.paddingOf(x);
                return BotonesGiro(
                  orilla: EdgeInsets.only(left: max(_minimo.left, orilla.left), bottom: max(_minimo.bottom, orilla.bottom)),
                  gira: (v) {
                    _izq.pon(v < 0);
                    _der.pon(v > 0);
                    if (v != 0) _toque = (0, c.mio.rumbo, v);
                  },
                  dibujo: (v) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (n, d, si) in [('Izquierda', _Dibujo.izquierda, v < 0), ('Derecha', _Dibujo.derecha, v > 0)]) ...[
                        if (d == _Dibujo.derecha) const SizedBox(width: BotonesGiro.hueco),
                        Semantics(
                          button: true,
                          label: n,
                          child: RepaintBoundary(key: Key('pedal_$n'), child: CustomPaint(size: const Size.square(BotonesGiro.lado), painter: _PintaPedal(d, si))),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      _losDemas(),
    ],
  );

  Widget _losDemas() => SafeArea(
    minimum: _minimo,
    child: Stack(
      children: [
        switch (_control) {
          Control.botones => const SizedBox.shrink(),
          // Casi toda la mitad izquierda sirve: no hay que atinarle a nada.
          Control.volante => Align(
            alignment: Alignment.bottomLeft,
            child: FractionallySizedBox(widthFactor: .46, heightFactor: 1, child: Volante(gira: (v) => _analogo = v)),
          ),
          // Solo para ver que el teléfono está girando el auto.
          Control.inclinar => Align(
            alignment: Alignment.bottomLeft,
            child: ValueListenableBuilder(valueListenable: _inclinado, builder: (_, v, _) => DibujoVolante(v, 84, key: const Key('volante_inclinar'))),
          ),
        },
        Align(
          alignment: Alignment.bottomRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Encima del freno, a mano para cuando se choca, y separado para no tocarlo sin querer.
                  _BotonReponer(() {
                    if (c.momento == Momento.corre && !c.llegue && c.mio.fantasma <= 0 && !c.mio.fundido) c.mio.reponer();
                  }),
                  const SizedBox(height: 20),
                  _Pedal('Frenar', 112, 84, _freno.pon, _Dibujo.freno),
                ],
              ),
              const SizedBox(width: 34),
              _Pedal('Acelerar', 84, 138, _gas.pon, _Dibujo.gas),
            ],
          ),
        ),
        // El turbo va a la izquierda, para no soltar el acelerador: centrado encima de las dos flechas y separado de ellas, que
        // no se toque sin querer. Va por encima de la zona de girar: ahí manda él. En el mismo sitio con los tres controles.
        Positioned(
          left: BotonesGiro.lado + BotonesGiro.hueco / 2 - _BotonTurbo.zona.width / 2,
          bottom: BotonesGiro.lado + _BotonTurbo.sobre,
          child: _BotonTurbo(c, _tablero, (si) {
            _turbo.pon(si);
            if (si) _pideTurbo = _esperaTurbo;
          }),
        ),
      ],
    ),
  );

  /// En el resumen final, viendo lo que hizo cada quien.
  bool _detalles = false;
  void _verDetalles(bool si) {
    setState(() => _detalles = si);
    _tablero.value++;
  }

  /// El informe de todo el campeonato, para mandarlo por WhatsApp. También queda copiado, por si se prefiere pegarlo.
  bool _copiado = false;
  Future<void> _exportar() async {
    final si = await compartirInforme(informeEnTexto(c));
    if (!mounted || !si) return;
    setState(() => _copiado = true);
    _tablero.value++;
  }

  /// Escondió la tabla para ver la repetición completa.
  bool _sinTabla = false;
  Widget _conRepeticion() {
    if (_repite == null) _sinTabla = false;
    if (_repite == null || _detalles) return _tabla();
    return Stack(
      fit: StackFit.expand,
      children: [
        if (!_sinTabla) _tabla(),
        SafeArea(
          minimum: const EdgeInsets.all(10),
          child: Align(
            alignment: Alignment.topLeft,
            child: FilledButton.icon(
              key: const Key('rally_ver_repeticion'),
              onPressed: () {
                _sinTabla = !_sinTabla;
                _tablero.value++;
              },
              style: FilledButton.styleFrom(backgroundColor: const Color(0xcc101620), foregroundColor: Colors.white, visualDensity: VisualDensity.compact),
              icon: Icon(_sinTabla ? Icons.table_rows : Icons.movie, size: 18),
              label: Text(_sinTabla ? 'Ver la tabla' : 'Repetición'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _tabla() {
    if (_detalles) return DetallesRally(c, cerrar: () => _verDetalles(false));
    final fin = c.momento == Momento.podio, tiempos = c.campeonato.etapas[c.etapa] ?? const <int?>[];
    final puestos = puestosDeEtapa(tiempos), gana = puntosDeEtapa(tiempos), orden = c.campeonato.orden, record = c.esRecord;
    const cifras = [FontFeature.tabularFigures()];
    return ColoredBox(
      color: const Color(0x99080b12),
      child: Center(
        child: Container(
          width: 560,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(20), border: Border.all(color: _naranja, width: 2)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // La copa va al lado: encima, con cuatro corredores los botones de abajo no cabían en un teléfono.
              FittedBox(child: Row(mainAxisSize: MainAxisSize.min, children: [if (fin) const Padding(padding: EdgeInsets.only(right: 8), child: Icon(Icons.emoji_events, color: Color(0xffffcf3a), size: 32)), Text(fin ? '¡${c.corredores[orden.first].apodo.toUpperCase()} ES CAMPEÓN!' : 'ETAPA ${c.etapa + 1} DE ${c.etapasTotal}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900))])),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                child: Row(
                  children: [
                    Expanded(child: record ? Text(key: Key('rally_record'), '¡NUEVO RÉCORD!', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xffffcf3a))) : Text('Gana el mayor puntaje', style: TextStyle(fontSize: 11, color: Colors.white70))),
                    SizedBox(width: 130, child: Text('ESTA ETAPA', textAlign: TextAlign.right, style: TextStyle(fontSize: 11, color: Colors.white70))),
                    SizedBox(width: 62, child: Text('PUNTOS', textAlign: TextAlign.right, style: TextStyle(fontSize: 11, color: Colors.white70))),
                    SizedBox(width: 84, child: Text('TOTAL', textAlign: TextAlign.right, style: TextStyle(fontSize: 11, color: Colors.white70))),
                  ],
                ),
              ),
              for (final (k, i) in orden.indexed)
                Container(
                  margin: const EdgeInsets.only(bottom: 5),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(color: Color(c.corredores[i].color.valor).withValues(alpha: .42), borderRadius: BorderRadius.circular(10), border: i == c.yo ? Border.all(color: Colors.white, width: 2) : null),
                  child: Row(
                    children: [
                      SizedBox(width: 26, child: Text('${k + 1}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
                      if (c.escogen) Padding(padding: const EdgeInsets.only(right: 8), child: CustomPaint(size: const Size(14, 20), painter: PintaCaucho(c.autos[i].neumatico))),
                      Expanded(child: Text(c.corredores[i].apodo, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
                      SizedBox(
                        width: 130,
                        child: i >= puestos.length ? null : Text(puestos[i] == null ? 'No llegó' : _tiempo(tiempos[i]!), textAlign: TextAlign.right, style: TextStyle(fontSize: 13, fontFeatures: cifras, color: puestos[i] == null ? const Color(0xffff9a80) : Colors.white)),
                      ),
                      SizedBox(width: 62, child: Text(i >= gana.length ? '' : '+${gana[i]}', key: Key('rally_gana_$i'), textAlign: TextAlign.right, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, fontFeatures: cifras, color: Color(0xffffd27a)))),
                      SizedBox(width: 84, child: Text('${c.campeonato.puntos(i)} pts', key: Key('rally_puntos_$i'), textAlign: TextAlign.right, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, fontFeatures: cifras))),
                    ],
                  ),
                ),
              if (fin)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(key: const Key('rally_ver_detalles'), onPressed: () => _verDetalles(true), icon: const Icon(Icons.query_stats), label: const Text('Ver detalles')),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(key: const Key('rally_exportar'), onPressed: () => unawaited(_exportar()), icon: const Icon(Icons.share), label: Text(_copiado ? 'Copiado' : 'Exportar')),
                      const SizedBox(width: 10),
                      FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Volver al menú')),
                    ],
                  ),
                )
              else const Text('Autos reparados para todos en la próxima salida', style: TextStyle(fontSize: 12, color: Colors.white70)),
            ],
          ),
        ),
      ),
    );
  }
}

/// La sombra de todo lo que se ve encima de la carrera. Sin difuminar: Flutter rehace cada difuminado en cada cuadro, y en
/// un teléfono sencillo eso solo ya dejaba el juego en diez cuadros por segundo.
const _sombra = [Shadow(offset: Offset(1.2, 1.4), color: Color(0xd9000000))];

enum _Dibujo { izquierda, derecha, gas, freno }

/// Un botón que se mantiene apretado: cada dedo cuenta aparte.
class _Pedal extends StatefulWidget {
  const _Pedal(this.nombre, this.an, this.al, this.pisa, this.que);
  final String nombre;
  final double an, al;
  final ValueChanged<bool> pisa;
  final _Dibujo que;
  @override
  State<_Pedal> createState() => _PedalState();
}

class _PedalState extends State<_Pedal> {
  final _dedos = <int>{};
  void _va(PointerEvent e, bool si) {
    si ? _dedos.add(e.pointer) : _dedos.remove(e.pointer);
    widget.pisa(_dedos.isNotEmpty);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.nombre,
    child: Listener(
      key: Key('pedal_${widget.nombre}'),
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) => _va(e, true),
      onPointerUp: (e) => _va(e, false),
      onPointerCancel: (e) => _va(e, false),
      child: RepaintBoundary(child: CustomPaint(size: Size(widget.an, widget.al), painter: _PintaPedal(widget.que, _dedos.isNotEmpty))),
    ),
  );
}

/// Los dibujos de los controles: el pedal largo de acelerar y el ancho de frenar (los dos plateados, con gomas), y las flechas.
class _PintaPedal extends CustomPainter {
  const _PintaPedal(this.que, this.pisado);
  final _Dibujo que;
  final bool pisado;

  @override
  void paint(Canvas k, Size s) {
    final fuerza = pisado ? 1.0 : .62, c = s.center(Offset.zero);
    final blanco = Paint()..color = Colors.white.withValues(alpha: pisado ? 1 : .8), raya = Paint()
      ..color = Colors.white.withValues(alpha: pisado ? .95 : .5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    switch (que) {
      case _Dibujo.gas || _Dibujo.freno:
        final verde = que == _Dibujo.gas;
        // Al pisarlo se hunde un poco.
        final r = (Offset.zero & s).deflate(pisado ? 4 : 1);
        // El de acelerar es más angosto arriba, como los de verdad.
        final m = verde ? r.width * .10 : 0.0, q = verde ? 16.0 : 18.0;
        final forma = Path()
          ..moveTo(r.left + m + q, r.top)
          ..lineTo(r.right - m - q, r.top)
          ..quadraticBezierTo(r.right - m, r.top, r.right - m, r.top + q)
          ..lineTo(r.right, r.bottom - q)
          ..quadraticBezierTo(r.right, r.bottom, r.right - q, r.bottom)
          ..lineTo(r.left + q, r.bottom)
          ..quadraticBezierTo(r.left, r.bottom, r.left, r.bottom - q)
          ..lineTo(r.left + m, r.top + q)
          ..quadraticBezierTo(r.left + m, r.top, r.left + m + q, r.top)
          ..close();
        k
          ..drawPath(forma, Paint()..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                stops: const [0, .28, .5, .72, 1],
                colors: [for (final g in _plata) Color(g).withValues(alpha: fuerza)],
              ).createShader(r))
          ..drawPath(forma, raya);
        // Las gomas: a lo ancho en el de acelerar, de arriba abajo en el de frenar.
        final goma = Paint()..color = Colors.black.withValues(alpha: pisado ? .55 : .38), n = verde ? 5 : 6;
        for (var i = 0; i < n; i++) {
          final f = (i + .5) / n;
          k.drawRRect(RRect.fromRectAndRadius(verde ? Rect.fromCenter(center: Offset(c.dx, r.top + 12 + (r.height - 42) * f), width: r.width * .56, height: 9) : Rect.fromCenter(center: Offset(r.left + 14 + (r.width - 28) * f, r.top + 12 + (r.height - 42) / 2), width: 8, height: r.height - 44), const Radius.circular(4)), goma);
        }
        _letra(k, verde ? 'ACELERAR' : 'FRENO', Offset(c.dx, r.bottom - 14), verde ? 11.5 : 13, tinta: true);
      case _Dibujo.izquierda || _Dibujo.derecha:
        final r = RRect.fromRectAndRadius((Offset.zero & s).deflate(1), const Radius.circular(24)), l = que == _Dibujo.derecha ? 1.0 : -1.0;
        k
          ..drawRRect(r, Paint()..color = (pisado ? const Color(0xffff8a1e) : const Color(0xff2a3448)).withValues(alpha: pisado ? .8 : .42))
          ..drawRRect(r, raya)
          ..drawPath(
            Path()
              ..moveTo(c.dx - 11 * l, c.dy - 24)
              ..lineTo(c.dx + 13 * l, c.dy)
              ..lineTo(c.dx - 11 * l, c.dy + 24),
            Paint()
              ..color = blanco.color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 9
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round,
          );
    }
  }

  /// El aluminio de los pedales, con su brillo cruzado.
  static const _plata = [0xfff4f6f8, 0xffb9c0c8, 0xffeef1f4, 0xffa3abb5, 0xffd3d8dd];

  /// [tinta]: oscura, para lo que va sobre el metal.
  void _letra(Canvas k, String t, Offset c, double tam, {bool tinta = false}) {
    final p = TextPainter(text: TextSpan(text: t, style: TextStyle(fontSize: tam, fontWeight: FontWeight.w900, color: tinta ? const Color(0xff161b22) : Colors.white, shadows: tinta ? null : _sombra)), textDirection: TextDirection.ltr)..layout();
    p.paint(k, c - Offset(p.width / 2, p.height / 2));
    p.dispose();
  }

  @override
  bool shouldRepaint(_PintaPedal o) => o.que != que || o.pisado != pisado;
}

/// Volver a la pista. Actúa al levantar el dedo: si se roza y se sigue de largo, no hace nada.
class _BotonReponer extends StatelessWidget {
  const _BotonReponer(this.toca);
  final VoidCallback toca;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Volver a la pista',
    child: GestureDetector(
      key: const Key('rally_reponer'),
      behavior: HitTestBehavior.opaque,
      onTap: toca,
      child: Container(
        width: 84,
        height: 68,
        decoration: BoxDecoration(color: const Color(0x99101620), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white70, width: 1.5)),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // El auto dentro de la flecha que da la vuelta.
            SizedBox.square(
              dimension: 46,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(Icons.refresh, size: 46, color: Colors.white),
                  Icon(Icons.directions_car_filled, size: 17, color: Color(0xffffb020)),
                ],
              ),
            ),
            Text('VOLVER', style: TextStyle(fontSize: 11, height: 1.1, fontWeight: FontWeight.w900, color: Colors.white)),
          ],
        ),
      ),
    ),
  );
}

/// El turbo: el aro dice cuánto queda mientras corre, y cuánto falta para que vuelva a servir.
/// Se siente un poco más allá de su dibujo, y al tocarlo se aclara.
class _BotonTurbo extends StatefulWidget {
  const _BotonTurbo(this.c, this.late, this.pisa);
  final Carrera c;
  final ValueNotifier<int> late;
  final ValueChanged<bool> pisa;

  /// La zona del dedo: el dibujo mide 68.
  static const zona = Size(104, 86);

  /// Lo que lo separa de las flechas.
  static const sobre = 5.0;
  @override
  State<_BotonTurbo> createState() => _BotonTurboState();
}

class _BotonTurboState extends State<_BotonTurbo> {
  Carrera get c => widget.c;
  final _dedos = <int>{};
  void _va(PointerEvent e, bool si) {
    si ? _dedos.add(e.pointer) : _dedos.remove(e.pointer);
    widget.pisa(_dedos.isNotEmpty);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.late,
    builder: (_, _, _) {
      final a = c.mio, va = a.turbo > 0, espera = !va && a.recarga > 0;
      final lleno = va ? a.turbo / turboDura : (espera ? 1 - a.recarga / a.esperaTurbo : 1.0);
      final color = va ? const Color(0xffff5a1e) : espera ? const Color(0xff8a93a3) : const Color(0xffffb020);
      return Semantics(
        button: true,
        label: espera ? 'Turbo, listo en ${a.recarga.ceil()} segundos' : 'Turbo',
        child: Listener(
          key: const Key('pedal_Turbo'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _va(e, true),
          onPointerUp: (e) => _va(e, false),
          onPointerCancel: (e) => _va(e, false),
          child: Container(
            width: _BotonTurbo.zona.width,
            height: _BotonTurbo.zona.height,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: va ? const Color(0xccb5300a) : _dedos.isNotEmpty ? const Color(0xcc7a4a08) : const Color(0x99101620))),
                CircularProgressIndicator(value: lleno.clamp(0.0, 1.0), strokeWidth: 4, color: color, backgroundColor: Colors.white24),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (va || espera) Text('${(va ? a.turbo : a.recarga).ceil()}', style: const TextStyle(fontSize: 23, height: 1.1, fontWeight: FontWeight.w900, color: Colors.white)) else const Icon(Icons.local_fire_department, size: 29, color: Color(0xffffb020)),
                    Text('TURBO', style: TextStyle(fontSize: 9.5, height: 1.1, fontWeight: FontWeight.w900, color: espera ? Colors.white60 : Colors.white)),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Lo que se ve encima de la carrera.
/// Le deja a lo de arriba a la izquierda solo el alto que queda libre encima del botón del turbo.
class _SobreElTurbo extends StatelessWidget {
  const _SobreElTurbo({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, q) => ConstrainedBox(
      constraints: BoxConstraints(maxWidth: q.maxWidth, maxHeight: max(60, q.maxHeight - BotonesGiro.lado - _BotonTurbo.sobre - _BotonTurbo.zona.height)),
      child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.topLeft, child: child),
    ),
  );
}

class _Tablero extends StatelessWidget {
  const _Tablero(this.c, {this.repite = false, this.mira});
  final Carrera c;

  /// Se está viendo la repetición: la velocidad y los daños de ahora no van.
  final bool repite;

  /// De espectador: a quién se ve.
  final int? mira;

  @override
  Widget build(BuildContext context) {
    final orden = c.enOrden, puesto = orden.indexOf(c.yo) + 1, t = c.reloj, q = c.quedan, l = c.pista.meta - Pista.salida;
    final falta = (-t / 1000).ceil();
    // Lo que sale en plena carrera va arriba y transparente, para no tapar la pista.
    String? grande, chico, queda;
    if (c.tapada) {
      // Ahí está la ventana de los cauchos, o la de esperar.
    } else if (c.momento == Momento.espera) {
      chico = 'Esperando a los demás…';
    } else if (c.momento == Momento.cuenta) {
      grande = falta > 3 ? 'ETAPA ${c.etapa + 1}' : '$falta';
      chico = c.pista.etapa.nombre;
    } else if (c.momento == Momento.corre && t < 900) {
      grande = '¡YA!';
    } else if (c.llegue) {
      queda = '¡META! Llegaste en ${_tiempo(c.llegadas[c.yo]!)}';
    } else if (q != null) {
      queda = 'Quedan ${max(0, q.ceil())} s para llegar a la meta';
    }
    // Mientras dice «¡YA!» no: en una pantalla chica se encimarían.
    final perdido = mira == null && c.momento == Momento.corre && !c.llegue && c.mio.perdido;
    final nota = mira == null && !c.solo && c.momento == Momento.corre && !c.llegue && grande == null && c.mio.calle < 0 ? NotaCopiloto.para(c.pista, c.mio.s, c.mio.rapidez) : null;
    return IgnorePointer(
      child: SafeArea(
        minimum: const EdgeInsets.all(12),
        child: Stack(
          children: [
            // Los nombres llegan hasta encima del turbo: si no caben (pantalla baja, letra grande), se achican.
            _SobreElTurbo(child: Column(
              key: const Key('rally_lista'),
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text.rich(TextSpan(text: '$puesto', style: const TextStyle(fontSize: 46, height: 1, fontWeight: FontWeight.w900, shadows: _sombra), children: [TextSpan(text: ' / ${c.jugadores}', style: const TextStyle(fontSize: 20))])),
                for (final (k, i) in orden.indexed)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(width: 10, height: 10, decoration: BoxDecoration(color: Color(c.corredores[i].color.valor), shape: BoxShape.circle, border: Border.all(color: Colors.white))),
                        const SizedBox(width: 4),
                        // Con qué cauchos va, y qué se le dañó. Desde la salida: antes se copiarían.
                        if (c.escogen && c.reloj >= 0 && c.momento != Momento.cuenta) ...[
                          CustomPaint(key: Key('rally_goma_$i'), size: const Size.square(14), painter: PintaGoma(c.autos[i].neumatico, rota: c.autos[i].reventado >= 0, fuente: DefaultTextStyle.of(context).style.fontFamily)),
                          const SizedBox(width: 4),
                        ],
                        if (c.autos[i].fundido) ...[
                          CustomPaint(key: Key('rally_motor_$i'), size: const Size(16, 13), painter: const PintaMotorRoto()),
                          const SizedBox(width: 4),
                        ],
                        Text('${k + 1}. ${c.corredores[i].apodo}${c.presente(i) ? '' : ' (sin conexión)'}', style: TextStyle(fontSize: 13, fontWeight: i == c.yo ? FontWeight.w900 : FontWeight.w600, shadows: _sombra)),
                        // A cuánto va del primero.
                        if (c.atraso(i, primero: orden.first) case final s?)
                          Padding(
                            padding: const EdgeInsets.only(left: 7),
                            child: Text('+${s.round()} seg', key: Key('rally_atraso_$i'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xffffc44d), shadows: _sombra, fontFeatures: [FontFeature.tabularFigures()])),
                          ),
                      ],
                    ),
                  ),
              ],
            )),
            // El récord, arriba a la derecha y debajo de la equis: a la izquierda quedaba detrás del botón del turbo.
            if (c.fantasma case final f?)
              Positioned(
                top: 38,
                right: 0,
                width: 190,
                child: Column(
                  key: const Key('rally_fantasma'),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Récord: ${f.nombre}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xffbfe6ff), shadows: _sombra)),
                    Text('${_tiempo(f.ms)}${switch (c.leLlevaSombra) { null => '', final s => '\n${s > 0 ? 'Te lleva' : 'Le llevas'} ${s.abs().toStringAsFixed(1)} seg' }}', textAlign: TextAlign.right, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xffbfe6ff), shadows: _sombra, fontFeatures: [FontFeature.tabularFigures()])),
                  ],
                ),
              ),
            Align(
              alignment: Alignment.topCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(t < 0 || c.inicio == null ? '0:00.00' : _tiempo(c.llegadas[c.yo] ?? t), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, shadows: _sombra, fontFeatures: [FontFeature.tabularFigures()])),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 300,
                    height: 14,
                    child: Stack(
                      children: [
                        Align(child: Container(height: 5, decoration: BoxDecoration(color: Colors.white38, borderRadius: BorderRadius.circular(3)))),
                        if (c.sombra case final a?) Align(alignment: Alignment(((a.avance - Pista.salida) / l).clamp(0.0, 1.0) * 2 - 1, 0), child: Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xffbfe6ff), width: 2)))),
                        for (final i in orden.reversed) Align(alignment: Alignment(((c.autos[i].avance - Pista.salida) / l).clamp(0.0, 1.0) * 2 - 1, 0), child: Container(width: i == c.yo ? 14 : 10, height: i == c.yo ? 14 : 10, decoration: BoxDecoration(color: Color(c.corredores[i].color.valor), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: i == c.yo ? 2 : 1)))),
                      ],
                    ),
                  ),
                  if (nota case (final n, final luego)) Padding(padding: const EdgeInsets.only(top: 4), child: NotaCopiloto(n, n.s - c.mio.s, luego: luego)),
                  if (queda != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text(queda, key: const Key('rally_queda'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: (c.llegue ? Colors.white : const Color(0xffff8a70)).withValues(alpha: .72), shadows: _sombra))),
                ],
              ),
            ),
            if (repite)
              const Align(
                alignment: Alignment.bottomLeft,
                child: Row(key: Key('rally_repeticion'), mainAxisSize: MainAxisSize.min, children: [Icon(Icons.fiber_manual_record, size: 16, color: Color(0xffff3a2a)), SizedBox(width: 6), Text('REPETICIÓN', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, shadows: _sombra))]),
              )
            else if (mira == null) Align(
              alignment: Alignment.bottomCenter,
              child: LayoutBuilder(
                builder: (_, q) {
                  final rapidez = Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${(c.mio.rapidez * 3.6).round()}', style: const TextStyle(fontSize: 46, height: 1, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, shadows: _sombra, fontFeatures: [FontFeature.tabularFigures()])),
                      const Text(' km/h', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, shadows: _sombra)),
                    ],
                  );
                  final auto = Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      CustomPaint(key: const Key('rally_danos'), size: const Size(36, 42), painter: PintaDanos([...c.mio.dano], c.mio.reventado)),
                      const SizedBox(width: 8),
                      CustomPaint(key: const Key('rally_calor'), size: const Size(50, 40), painter: PintaCalor((c.mio.calor * 100).round() / 100)),
                      if (c.escogen) ...[const SizedBox(width: 8), CustomPaint(key: const Key('rally_caucho'), size: const Size(20, 30), painter: PintaCaucho(c.mio.neumatico, gastado: (c.mio.desgaste * 10).round() / 10))],
                    ],
                  );
                  // En una pantalla angosta todo seguido se metía debajo del freno y de las flechas.
                  return q.maxWidth < 730 ? Column(mainAxisSize: MainAxisSize.min, children: [auto, const SizedBox(height: 4), rapidez]) : Row(key: const Key('rally_rapidez'), mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [rapidez, const SizedBox(width: 12), auto]);
                },
              ),
            ),
            if (perdido)
              Align(
                // Más arriba que el turbo, para no taparlo en las pantallas chicas.
                alignment: const Alignment(0, -.62),
                child: Container(
                  key: const Key('rally_perdido'),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(color: const Color(0xd9b3140c), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white, width: 2)),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.u_turn_left, size: 40, color: Colors.white),
                      SizedBox(width: 10),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('CAMINO EQUIVOCADO', style: TextStyle(fontSize: 20, height: 1.1, fontWeight: FontWeight.w900, color: Colors.white)),
                          Text('Da la vuelta y regresa a la pista', style: TextStyle(fontSize: 14, height: 1.2, fontWeight: FontWeight.w700, color: Colors.white)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            if (grande != null || chico != null)
              Align(
                alignment: const Alignment(0, -.42),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // El nombre de la pista va arriba: abajo, uno largo llegaba hasta el botón de volver.
                    if (chico != null) Text(chico, key: const Key('rally_pista'), textAlign: TextAlign.center, style: TextStyle(fontSize: c.momento == Momento.cuenta ? 30 : 17, height: 1.15, fontWeight: FontWeight.w900, shadows: _sombra)),
                    if (grande != null) Text(grande, style: TextStyle(fontSize: 74, height: 1, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, color: Colors.white.withValues(alpha: .8), shadows: _sombra)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// La nota del copiloto: la curva que viene, con su número y lo que trae, y en chico la siguiente. Se canta antes mientras
/// más rápido se va.
class NotaCopiloto extends StatelessWidget {
  const NotaCopiloto(this.nota, this.falta, {super.key, this.luego});
  final Nota nota;
  final Nota? luego;
  final double falta;

  static const _colores = [Color(0xff9fb0c8), Color(0xffff4a3a), Color(0xffff7a2a), Color(0xffffb020), Color(0xffffe04a), Color(0xffa8e05a), Color(0xff6fd8a0)];
  static IconData _dibujo(Nota n) => switch ((n.lado, n.severidad)) {
    (0, _) when n.cruce => Icons.straight,
    (0, _) => Icons.priority_high,
    (> 0, 1) => Icons.u_turn_right,
    (_, 1) => Icons.u_turn_left,
    (> 0, <= 3) => Icons.turn_right,
    (_, <= 3) => Icons.turn_left,
    (> 0, _) => Icons.turn_slight_right,
    _ => Icons.turn_slight_left,
  };

  /// La que hay que cantar en [s] yendo a [rapidez] m/s, y la siguiente.
  static (Nota, Nota?)? para(Pista p, double s, double rapidez) {
    final lejos = 35 + rapidez * 3.2;
    for (final (i, n) in p.notas.indexed) {
      // Ya va por la mitad de la curva: toca avisar la otra.
      if ((n.s + n.hasta) / 2 < s) continue;
      if (n.s - s > lejos) return null;
      final otra = i + 1 < p.notas.length ? p.notas[i + 1] : null;
      return (n, otra != null && otra.s - s < lejos + 40 ? otra : null);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final color = nota.cruce ? const Color(0xffffd23a) : _colores[nota.severidad], extras = nota.cruce && nota.lado == 0 ? 'CRUCE: sigue derecho' : nota.extras.join(', ');
    return Container(
      key: const Key('rally_nota'),
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
      decoration: BoxDecoration(color: const Color(0x80101620), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: .8), width: 1.5)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_dibujo(nota), size: 34, color: color),
          if (nota.lado != 0) Text('${nota.severidad}', style: TextStyle(fontSize: 30, height: 1, fontWeight: FontWeight.w900, color: color)),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 170),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(nota.lado == 0 ? extras : '${nota.cruce ? 'CRUCE: ' : ''}${nota.lado > 0 ? 'Derecha' : 'Izquierda'}${nota.severidad == 1 ? ', horquilla' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, height: 1.15, fontWeight: FontWeight.w900)),
                Text([if (falta > 12) '${(falta / 10).round() * 10} m', if (nota.lado != 0 && extras.isNotEmpty) extras].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, height: 1.15, fontWeight: FontWeight.w600, color: Colors.white)),
              ],
            ),
          ),
          if (luego case final n?) ...[
            const SizedBox(width: 8),
            Icon(_dibujo(n), size: 20, color: _colores[n.severidad].withValues(alpha: .8)),
            if (n.lado != 0) Text('${n.severidad}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _colores[n.severidad].withValues(alpha: .8))),
          ],
        ],
      ),
    );
  }
}

/// El medidor de la temperatura del motor: un arco de azul a rojo con su aguja, y el termómetro. [calor]: de 0 a 1.
class PintaCalor extends CustomPainter {
  const PintaCalor(this.calor);
  final double calor;
  static const _colores = [Color(0xff4aa8ff), Color(0xff3ecf6a), Color(0xffffd23a), Color(0xffff8a1e), Color(0xffe8261e)];

  @override
  void paint(Canvas k, Size s) {
    final c = Offset(s.width / 2, s.height * .62), r = s.width * .44, rojo = calor >= calorRojo;
    // De abajo a la izquierda a abajo a la derecha, por arriba.
    const desde = pi * .90, todo = pi * 1.20;
    final arco = Rect.fromCircle(center: c, radius: r), p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.width * .13;
    k.drawCircle(c, r + s.width * .09, Paint()..color = rojo ? const Color(0xb37a0c06) : const Color(0x99101620));
    for (final (i, x) in _colores.indexed) {
      // El último pedazo es el rojo de verdad.
      final a = i == 4 ? calorRojo : calorRojo * i / 4, b = i == 4 ? 1.0 : calorRojo * (i + 1) / 4;
      k.drawArc(arco, desde + todo * a + .03, todo * (b - a) - .06, false, p..color = x.withValues(alpha: calor >= a ? 1 : .38));
    }
    final g = desde + todo * calor.clamp(0.0, 1.0), punta = c + Offset(cos(g), sin(g)) * r * .86;
    k
      ..drawLine(c, punta, Paint()
        ..color = Colors.white
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round)
      ..drawCircle(c, 3.4, Paint()..color = Colors.white);
    // El termómetro, abajo.
    final t = Offset(c.dx, s.height * .93), q = Paint()..color = rojo ? const Color(0xffff6a50) : Colors.white;
    k
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: t - const Offset(0, 5), width: 3.4, height: 10), const Radius.circular(2)), q)
      ..drawCircle(t, 3.4, q);
  }

  @override
  bool shouldRepaint(PintaCalor o) => o.calor != calor;
}

/// El autito que dice dónde está dañado, con sus cuatro cauchos: el que reventó, en rojo y con una equis.
class PintaDanos extends CustomPainter {
  const PintaDanos(this.d, this.reventado);
  final List<int> d;
  final int reventado;
  static const _c = [Color(0xffd8dee8), Color(0xffffd23a), Color(0xffff8a1e), Color(0xffe8261e)];

  @override
  void paint(Canvas k, Size s) {
    final p = Paint(), an = s.width * .58, x0 = s.width * .21;
    void r(double x, double y, double w, double h, int g) => k.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x0 + x * an, y * s.height, w * an, h * s.height), const Radius.circular(4)), p..color = _c[g]);
    r(.1, 0, .8, .24, d[0]);
    r(.1, .76, .8, .24, d[1]);
    r(0, .27, .28, .46, d[2]);
    r(.72, .27, .28, .46, d[3]);
    for (var q = 0; q < 4; q++) {
      final roto = q == reventado, goma = Rect.fromCenter(center: Offset(s.width * (q.isEven ? .11 : .89), s.height * (q < 2 ? .20 : .80)), width: s.width * (roto ? .27 : .18), height: s.height * (roto ? .34 : .28)), caja = RRect.fromRectAndRadius(goma, const Radius.circular(2));
      k
        ..drawRRect(caja, Paint()..color = roto ? const Color(0xffe8261e) : const Color(0xff15181d))
        ..drawRRect(
          caja,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
      if (!roto) continue;
      final equis = Rect.fromCenter(center: goma.center, width: goma.width * .56, height: goma.width * .56), l = Paint()
        ..color = Colors.white
        ..strokeWidth = 1.8;
      k
        ..drawLine(equis.topLeft, equis.bottomRight, l)
        ..drawLine(equis.topRight, equis.bottomLeft, l);
    }
  }

  @override
  bool shouldRepaint(PintaDanos o) => '${o.d}' != '$d' || o.reventado != reventado;
}

/// El caucho de cada piloto en la lista: un aro del color de su compuesto con la letra; si reventó, rojo y tachado.
class PintaGoma extends CustomPainter {
  const PintaGoma(this.n, {this.rota = false, this.fuente});
  final Neumatico n;
  final bool rota;
  final String? fuente;

  @override
  void paint(Canvas k, Size s) {
    final c = s.center(Offset.zero), r = s.width / 2;
    k
      ..drawCircle(c, r, Paint()..color = rota ? const Color(0xffe0201a) : const Color(0xff0d0f13))
      ..drawCircle(
        c,
        r - 1,
        Paint()
          ..color = rota ? Colors.white : Color(n.valor)
          ..style = PaintingStyle.stroke
          ..strokeWidth = rota ? 1 : 2,
      );
    if (rota) {
      final l = Paint()
        ..color = Colors.white
        ..strokeWidth = 1.8, q = r * .48;
      k
        ..drawLine(c - Offset(q, q), c + Offset(q, q), l)
        ..drawLine(c + Offset(q, -q), c + Offset(-q, q), l);
      return;
    }
    final t = TextPainter(text: TextSpan(text: n.letra, style: TextStyle(fontFamily: fuente, fontSize: s.width * .62, height: 1, fontWeight: FontWeight.w900, color: Color(n.valor))), textDirection: TextDirection.ltr)..layout();
    t.paint(k, c - Offset(t.width / 2, t.height / 2));
    t.dispose();
  }

  @override
  bool shouldRepaint(PintaGoma o) => o.n != n || o.rota != rota;
}

/// El motor que explotó: la figura del testigo de un tablero, en rojo.
class PintaMotorRoto extends CustomPainter {
  const PintaMotorRoto();

  @override
  void paint(Canvas k, Size s) {
    Offset q(double x, double y) => Offset(x * s.width, y * s.height);
    final f = Path()..addPolygon([q(.16, .30), q(.34, .30), q(.34, .16), q(.24, .16), q(.24, .02), q(.68, .02), q(.68, .16), q(.56, .16), q(.56, .30), q(.70, .30), q(.80, .44), q(.88, .44), q(.88, .32), q(1, .32), q(1, .88), q(.88, .88), q(.88, .76), q(.80, .76), q(.68, .98), q(.32, .98), q(.16, .80), q(.16, .62), q(.10, .62), q(.10, .84), q(0, .84), q(0, .30), q(.10, .30), q(.10, .48), q(.16, .48)], true);
    k
      ..drawPath(
        f,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      )
      ..drawPath(f, Paint()..color = const Color(0xffe0201a));
  }

  @override
  bool shouldRepaint(PintaMotorRoto o) => false;
}

/// El que pide el Ultra light, en minúsculas.
const _codigoUltra = 'arnaldo';

class _CodigoSecreto extends StatefulWidget {
  const _CodigoSecreto();
  @override
  State<_CodigoSecreto> createState() => _CodigoSecretoState();
}

class _CodigoSecretoState extends State<_CodigoSecreto> {
  final _t = TextEditingController();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Código secreto'),
    content: TextField(key: const Key('rally_codigo_ultra'), controller: _t, autofocus: true, obscureText: true, maxLength: 20, decoration: const InputDecoration(counterText: ''), onSubmitted: (v) => Navigator.pop(context, v)),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      FilledButton(key: const Key('rally_codigo_ok'), onPressed: () => Navigator.pop(context, _t.text), child: const Text('Aceptar')),
    ],
  );
}
