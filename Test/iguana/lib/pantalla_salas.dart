import 'dart:async';

import 'package:flutter/material.dart';

import 'duelo.dart';
import 'main.dart' show JuegoIguanas;
import 'mundo.dart';
import 'pantalla_menu.dart';
import 'paisaje.dart';

/// En qué va la búsqueda de rival.
enum Busqueda { nada, buscando, esperando, encontrado, error }

/// Duelo en línea: se escoge la misión, se busca a alguien que esté esperando (o se espera a
/// que llegue) y, cuando están los dos, cuenta 3, 2, 1 y empiezan. Sin códigos: el primero
/// que espera es el rival del siguiente que entra.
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
    super.dispose();
  }

  Widget _tarjeta(Nivel n) {
    final abierta = misionesEnLinea.contains(n.numero), sel = n == _sel;
    return GestureDetector(
      onTap: abierta && _estado == Busqueda.nada ? () => setState(() => _sel = n) : null,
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
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(6, 12, 6, 4),
                color: const Color(0xa0000000),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    abierta ? 'Misión ${n.numero}' : 'Misión ${n.numero} · pronto',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: sel ? crema : Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _panel() {
    final n = _sel;
    final Widget cuerpo;
    final Widget boton;
    if (!j.red.disponible) {
      cuerpo = const Text('Sin conexión con la nube: el duelo en línea no está disponible en este equipo.', style: TextStyle(fontSize: 15, height: 1.3));
      boton = const SizedBox(height: 46);
    } else {
      cuerpo = switch (_estado) {
        Busqueda.nada => Text(
          '${n.nombre}\n\nLos dos juegan la misma misión al mismo tiempo. Lo que uno toma primero '
          '(mangos, enemigos, cornetas, el jefe) ya no lo puede tomar el otro. Gana quien sume más XP.',
          style: const TextStyle(fontSize: 14, height: 1.3),
        ),
        Busqueda.buscando => const _Ocupado('Buscando una sala…'),
        Busqueda.esperando => const _Ocupado('Esperando a que alguien se una…'),
        Busqueda.encontrado => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('¡Rival: ${_rival!.nombre}!', textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: crema)),
            Text('$_falta', style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w900, color: dorado)),
          ],
        ),
        Busqueda.error => Text(_error ?? '', style: const TextStyle(fontSize: 15, height: 1.3, color: Color(0xffffb0a0))),
      };
      boton = switch (_estado) {
        Busqueda.nada || Busqueda.error => Boton3D(icono: Icons.people, texto: 'Buscar rival', alto: 46, tamTexto: 17, tinta: tintaVerde, alPulsar: _buscar),
        Busqueda.buscando || Busqueda.esperando => Boton3D(icono: Icons.close, texto: 'Cancelar', alto: 46, tamTexto: 17, tinta: tintaGris, alPulsar: _cancelar),
        Busqueda.encontrado => const SizedBox(height: 46),
      };
    }
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xd8123a78), Color(0xe00a1c40)]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white70, width: 2),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Misión ${n.numero} · 1 contra 1', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white70)),
          const SizedBox(height: 6),
          Expanded(child: SingleChildScrollView(child: cuerpo)),
          const SizedBox(height: 8),
          Center(child: boton),
        ],
      ),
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
                Encabezado(j, 'Duelo en línea', 'salas'),
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, c) {
                      final acostado = c.maxWidth > c.maxHeight;
                      final grilla = GridView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 2, 10, 12),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: acostado || c.maxWidth >= 560 ? 4 : 2, childAspectRatio: 1.6, crossAxisSpacing: 10, mainAxisSpacing: 10),
                        itemCount: niveles.length,
                        itemBuilder: (_, i) => _tarjeta(niveles[i]),
                      );
                      return acostado
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: grilla),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(0, 2, 12, 12),
                                  child: SizedBox(width: (c.maxWidth * .3).clamp(220.0, 340.0), child: _panel()),
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                Expanded(child: grilla),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                                  child: SizedBox(height: 260, child: _panel()),
                                ),
                              ],
                            );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _Ocupado extends StatelessWidget {
  const _Ocupado(this.texto);
  final String texto;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SizedBox(height: 16),
      const CircularProgressIndicator(color: dorado),
      const SizedBox(height: 14),
      Text(texto, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
    ],
  );
}
