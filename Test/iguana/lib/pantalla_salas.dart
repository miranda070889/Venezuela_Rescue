import 'dart:async';

import 'package:flutter/material.dart';

import 'duelo.dart';
import 'main.dart' show JuegoIguanas;
import 'mundo.dart';
import 'pantalla_campana.dart';
import 'pantalla_menu.dart';
import 'paisaje.dart';

/// En qué va la búsqueda de rival.
enum Busqueda { nada, buscando, esperando, encontrado, error }

/// Cómo se juega en línea.
enum ModoEnLinea { pvp, campana }

/// Duelo en línea. Al entrar, una ventana grande en el centro pregunta el modo:
/// - PVP: se escoge la misión, se busca a alguien que esté esperando (o se espera a que llegue)
///   y, cuando están los dos, cuenta 3, 2, 1 y empiezan. Sin códigos: el primero que espera es
///   el rival del siguiente que entra.
/// - Campaña: se crea (y se pasa el código) o se entra con el código del anfitrión; los mismos
///   dos juegan ronda tras ronda (en la misión que escojan) y la XP se va sumando; las vidas
///   pasan de una ronda a otra (pantalla_campana.dart).
/// Escogido el modo, la ventana se cierra: atrás quedan las misiones y abajo, al centro, lo que
/// sigue (buscar rival, o el marcador de la campaña).
class PantallaSalas extends StatefulWidget {
  const PantallaSalas(this.j, {super.key});
  final JuegoIguanas j;
  @override
  State<PantallaSalas> createState() => _PantallaSalasState();
}

class _PantallaSalasState extends State<PantallaSalas> {
  JuegoIguanas get j => widget.j;
  Nivel _sel = niveles.first;
  Busqueda _estado = Busqueda.nada;
  String? _sala, _error;
  Jugador? _rival;
  StreamSubscription<Jugador>? _espera;
  Timer? _cuenta;
  int _falta = 3;

  /// Este jugador en la red del duelo (su nombre y su ropa van a la pantalla del rival).
  Jugador? _yo;

  /// El modo escogido (null: todavía la ventana pregunta). Si viene de su campaña, sigue en ella.
  late ModoEnLinea? _modo = j.campana != null ? ModoEnLinea.campana : null;
  bool _ventana = false;
  late final _k = ControlCampana(j)..addListener(_alCambiar);

  void _alCambiar() {
    if (mounted) setState(() {});
  }

  // --- PVP ----------------------------------------------------------------------------------

  Future<void> _buscar() async {
    setState(() {
      _estado = Busqueda.buscando;
      _error = null;
    });
    try {
      final uid = await j.red.conectar().timeout(const Duration(seconds: 15));
      final yo = _yo = Jugador(uid: uid, nombre: j.progreso.nombre, sexo: j.progreso.sexo, puesto: [...j.progreso.puesto.values]);
      if (!mounted) return;
      final r = await j.red.buscarSala(_sel.numero, yo).timeout(const Duration(seconds: 15));
      if (!mounted) {
        if (r.rival == null) unawaited(j.red.cancelarSala(_sel.numero, r.sala));
        return;
      }
      _sala = r.sala;
      if (r.rival != null) return _encontrado(r.rival!);
      setState(() => _estado = Busqueda.esperando);
      _espera = j.red.esperarRival(_sel.numero, r.sala).listen(_encontrado, onError: _fallo);
    } catch (e) {
      _fallo(e);
    }
  }

  void _fallo(Object e) {
    debugPrint('Salas: $e');
    if (!mounted) return;
    setState(() {
      _estado = Busqueda.error;
      _error = 'No se pudo conectar con las salas. Revisa tu internet e intenta otra vez.';
    });
  }

  void _encontrado(Jugador rival) {
    if (!mounted || _estado == Busqueda.encontrado) return;
    setState(() {
      _rival = rival;
      _estado = Busqueda.encontrado;
      _falta = 3;
    });
    _cuenta = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (--_falta > 0) return setState(() {});
      t.cancel();
      final yo = _yo, sala = _sala;
      if (yo == null || sala == null) return;
      _sala = null; // Ya no se cancela al cerrar esta pantalla: empezó la partida.
      j.empezarDuelo(_sel, sala: sala, yo: yo, rival: rival);
    });
  }

  Future<void> _cancelar() async {
    await _espera?.cancel();
    _espera = null;
    _cuenta?.cancel();
    final sala = _sala;
    _sala = null;
    if (mounted) setState(() => _estado = Busqueda.nada);
    if (sala != null && _rival == null) {
      try {
        await j.red.cancelarSala(_sel.numero, sala);
      } catch (e) {
        debugPrint('Salas: $e');
      }
    }
    _rival = null;
  }

  @override
  void dispose() {
    unawaited(_espera?.cancel());
    _cuenta?.cancel();
    final sala = _sala;
    if (sala != null && _rival == null) unawaited(j.red.cancelarSala(_sel.numero, sala).catchError((Object e) => debugPrint('Salas: $e')));
    _k
      ..removeListener(_alCambiar)
      ..dispose();
    super.dispose();
  }

  // --- Lo que se ve -----------------------------------------------------------------------------

  bool get _campana => _modo == ModoEnLinea.campana;
  bool get _libre => _estado == Busqueda.nada || _estado == Busqueda.error;

  Widget _tarjeta(Nivel n) {
    final abierta = misionesEnLinea.contains(n.numero);
    final c = _campana ? _k.campana : null, yo = _k.yo, rival = _k.rival;
    // En la campaña: la escogida para la ronda que toca (tocar otra la cambia; tocarla otra vez
    // es "listo"); las ya jugadas muestran sus puntos (sumados, si se jugó más de una vez).
    final ahora = c != null && rival != null && !c.terminada && c.mision == n.numero;
    final sel = _campana ? ahora : n == _sel;
    final jugada = c != null && yo != null && (c.puntos(yo.uid, n.numero) != null || (rival != null && c.puntos(rival.uid, n.numero) != null));
    final VoidCallback? tocar = _campana
        ? (ahora
              ? (!_k.estoyListo && !_k.contando && !_k.jugada ? () => _k.listo(true) : null)
              : abierta && _k.puedeElegir
              ? () => _k.elegir(n.numero)
              : null)
        : (abierta && _estado == Busqueda.nada ? () => setState(() => _sel = n) : null);
    final etiqueta = !abierta
        ? 'Misión ${n.numero} · pronto'
        : ahora
        ? 'Misión ${n.numero} · ¡ahora!'
        : 'Misión ${n.numero}';
    String p(String? uid) => uid == null ? '' : '${c?.puntos(uid, n.numero) ?? '—'}';
    final veces = c?.vecesJugada(n.numero) ?? 0;
    return GestureDetector(
      onTap: tocar,
      child: Container(
        clipBehavior: Clip.antiAlias,
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sel ? const Color(0xffffd23a) : Colors.white70, width: sel ? 4 : 2),
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: sel ? const [BoxShadow(color: Color(0xccffb020), blurRadius: 18, spreadRadius: 1)] : null,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/menu/mundo${n.numero}.webp', fit: BoxFit.cover),
            if (!abierta) const ColoredBox(color: Color(0xb0081018)),
            if (jugada)
              Align(
                alignment: Alignment.topCenter,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                  color: const Color(0xc0000000),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${veces > 1 ? '×$veces  ' : ''}Tú ${p(yo.uid)}  ·  ${rival?.nombre ?? ''} ${p(rival?.uid)}',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: crema),
                    ),
                  ),
                ),
              ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(6, 10, 6, 4),
                color: ahora ? const Color(0xc01f7a2c) : const Color(0xa0000000),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (jugada && !ahora) const Padding(padding: EdgeInsets.only(right: 4), child: Icon(Icons.check_circle, size: 16, color: Color(0xff7dff8a))),
                      Text(etiqueta, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: sel ? crema : Colors.white)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Abajo en PVP: la misión escogida y buscar rival (o en qué va la búsqueda).
  Widget _barraPvp() {
    final n = _sel;
    final Widget accion = switch (_estado) {
      Busqueda.nada || Busqueda.error => Boton3D(icono: Icons.people, texto: 'Buscar rival', ancho: 220, alto: 52, tamTexto: 20, tinta: tintaVerde, alPulsar: _buscar),
      Busqueda.buscando || Busqueda.esperando => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(color: dorado, strokeWidth: 3)),
          const SizedBox(width: 12),
          Text(_estado == Busqueda.buscando ? 'Buscando una sala…' : 'Esperando a que alguien se una…', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(width: 12),
          Boton3D(icono: Icons.close, texto: 'Cancelar', ancho: 160, alto: 46, tamTexto: 17, tinta: tintaGris, alPulsar: _cancelar),
        ],
      ),
      Busqueda.encontrado => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('¡Rival: ${_rival!.nombre}!', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: crema)),
          Text('$_falta', style: const TextStyle(fontSize: 44, height: 1.1, fontWeight: FontWeight.w900, color: dorado)),
        ],
      ),
    };
    return Row(
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Misión ${n.numero} · ${n.nombre}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: crema)),
              Text(
                _estado == Busqueda.error
                    ? _error ?? ''
                    : n.ruta != null || n.montana != null
                    ? 'Es una carrera: los mangos y ${n.objetivos.split(' ').first.toLowerCase()} que uno toma primero ya no los puede tomar el otro. Gana quien sume más XP.'
                    : 'Lo que uno toma primero (mangos, enemigos, ${n.objetivos.split(' ').first.toLowerCase()}, el jefe) ya no lo puede tomar el otro. Gana quien sume más XP.',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, height: 1.25, color: _estado == Busqueda.error ? const Color(0xffffb0a0) : Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        FittedBox(fit: BoxFit.scaleDown, child: accion),
      ],
    );
  }

  Widget _barra() {
    final Widget hijo;
    if (!j.red.disponible) {
      hijo = const Center(child: Text('Sin conexión con la nube: el duelo en línea no está disponible en este equipo.', textAlign: TextAlign.center, style: TextStyle(fontSize: 16)));
    } else if (_campana && _k.campana == null) {
      hijo = Center(
        child: _k.ocupado || (j.campana != null && _k.error == null)
            ? const CircularProgressIndicator(color: dorado)
            : Boton3D(icono: Icons.emoji_events, texto: 'Crear o unirse a una campaña', alto: 50, tamTexto: 18, tinta: tintaTurquesa, alPulsar: () => setState(() => _ventana = true)),
      );
    } else {
      hijo = _campana ? BarraCampana(_k) : _barraPvp();
    }
    return Container(
      height: 112,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xe0123a78), Color(0xf00a1c40)]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white70, width: 2),
      ),
      child: hijo,
    );
  }

  /// Arriba a la derecha: el modo en que está y cómo cambiarlo.
  Widget _chipModo() {
    final c = _k.campana, rival = _k.rival;
    final texto = !_campana
        ? 'Modo PVP'
        : c == null
        ? 'Modo Campaña'
        : 'Campaña ${c.codigo}${rival == null ? '' : ' · contra ${rival.nombre}'}';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white54)),
          child: Text(texto, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: crema)),
        ),
        const SizedBox(width: 8),
        Boton3D(icono: Icons.swap_horiz, texto: 'Cambiar', ancho: 140, alto: 40, tamTexto: 15, tinta: tintaAzul, alPulsar: _libre && !_k.contando ? () => setState(() => _ventana = true) : null),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: Stack(
      fit: StackFit.expand,
      children: [
        const Paisaje(animar: false, velo: .22),
        SafeArea(
          child: StreamBuilder(
            stream: j.nube.sesion,
            builder: (_, _) => Column(
              children: [
                Encabezado(j, 'Duelo en línea', 'salas', extra: _modo == null ? null : _chipModo()),
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, c) => GridView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: c.maxWidth > c.maxHeight * 1.6 ? 5 : (c.maxWidth >= 560 ? 4 : 2),
                        childAspectRatio: 1.6,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: niveles.length,
                      itemBuilder: (_, i) => _tarjeta(niveles[i]),
                    ),
                  ),
                ),
                if (_modo != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 900), child: _barra())),
                  ),
              ],
            ),
          ),
        ),
        if ((_modo == null || _ventana) && j.red.disponible)
          VentanaModo(
            k: _k,
            campanaAntes: _campana,
            alPvp: () => setState(() {
              _modo = ModoEnLinea.pvp;
              _ventana = false;
            }),
            alCampana: () => setState(() {
              _modo = ModoEnLinea.campana;
              _ventana = false;
            }),
            alCerrar: _modo == null ? null : () => setState(() => _ventana = false),
          ),
      ],
    ),
  );
}
