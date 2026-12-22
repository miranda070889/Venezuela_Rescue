/// El combate de Pet Battle: las mascotas frente a frente, sus marcadores y los poderes del jugador.
/// El rival es la máquina o, en línea, otra persona (los dos teléfonos llevan el mismo combate y solo se
/// mandan las órdenes). La mascota propia está siempre a la izquierda.
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'arte.dart';
import 'combate.dart';
import 'elementos.dart';
import 'en_linea.dart';
import 'mascotas.dart';
import 'poderes.dart';
import 'sonido.dart';

Color _colorElemento(Elemento? e) => e == null ? const Color(0xff9aa6c8) : Color(e.color | 0xff000000);

/// Los segundos que tiene cada uno para escoger en línea; si se le acaba, usa su básico.
const segundosPorTurno = 40;

class PantallaCombate extends StatefulWidget {
  const PantallaCombate({super.key, required this.mio, required this.rival, this.duracion = Duracion.normal, this.enLinea, this.semilla, this.sonido = true});

  /// Las mascotas de cada uno, con su reparto, en el orden en que salen.
  final List<(Mascota, Reparto)> mio, rival;
  final Duracion duracion;

  /// El rival en línea (null: la máquina).
  final RivalEnLinea? enLinea;

  /// Para repetir un combate igual (en las pruebas).
  final int? semilla;
  final bool sonido;

  @override
  State<PantallaCombate> createState() => _PantallaCombateState();
}

/// Un número o aviso que sube sobre una mascota.
class _Aviso {
  _Aviso(this.bando, this.texto, this.color, this.inicio, {this.grande = false});
  final int bando;
  final String texto;
  final Color color;
  final double inicio;
  final bool grande;
}

/// Lo que se está viendo en el campo. Lo cambia la pantalla y lo lee el pintor en cada cuadro.
class _Campo {
  _Campo(this.yo);

  /// El bando del jugador (va a la izquierda).
  final int yo;
  final mascotas = <Mascota>[];
  int atacante = -1;
  Poder? poder;
  double inicioAtaque = -100, destello = -100;
  final golpe = [-100.0, -100.0], caida = <double?>[null, null], inicioEfecto = [-100.0, -100.0], entrada = [-100.0, -100.0], renace = [-100.0, -100.0];
  final escudo = <Poder?>[null, null], efecto = <Animacion?>[null, null];
  final avisos = <_Aviso>[];
}

class _PantallaCombateState extends State<PantallaCombate> with SingleTickerProviderStateMixin {
  final _t = ValueNotifier(0.0);
  late final Ticker _reloj = createTicker((d) => _t.value = d.inMicroseconds / 1e6);
  late final SonidoMascotas _sonido = SonidoMascotas(activo: widget.sonido);
  late Combate _c;
  late Random _azar;
  late _Campo _campo;

  /// Lo que se ve de cada bando (puede ir atrasado respecto al combate mientras se cuenta el turno).
  final _activo = [0, 0], _vida = [0, 0], _energia = [0.0, 0.0];
  final _estados = [<Estado>{}, <Estado>{}];
  var _mensaje = '', _ocupado = false, _partida = 0;

  // En línea.
  late final int _yo = widget.enLinea == null || widget.enLinea!.anfitrion ? 0 : 1;
  final _ordenesRival = <int, Orden>{};
  StreamSubscription<List<int>?>? _llegan;
  Orden? _miOrden;
  bool _rivalSeFue = false;
  Timer? _cuenta;
  int _quedan = segundosPorTurno;

  bool get _enLinea => widget.enLinea != null;
  int get _rival => 1 - _yo;
  String get _nombreRival => widget.enLinea?.nombre ?? 'COM';

  @override
  void initState() {
    super.initState();
    unawaited(_sonido.cargar());
    _sonido.musica(true);
    _empezar();
    final r = widget.enLinea;
    if (r != null) {
      _llegan = r.canal.llegan.listen((d) {
        if (d == null) {
          if (mounted) setState(() => _rivalSeFue = true);
          _cuenta?.cancel();
          return;
        }
        final o = leerOrden(d);
        if (o == null) return;
        _ordenesRival[o.$1] = o.$2;
        _intentar();
      });
    }
  }

  void _empezar() {
    final semilla = widget.enLinea?.semilla ?? widget.semilla ?? DateTime.now().microsecondsSinceEpoch;
    List<Luchador> equipo(List<(Mascota, Reparto)> l) => [for (final (m, r) in l) Luchador(m, r, poderesDe(m), multVida: widget.duracion.vida)];
    final mio = equipo(widget.mio), suyo = equipo(widget.rival);
    _c = Combate(_yo == 0 ? mio : suyo, _yo == 0 ? suyo : mio, semilla);
    _azar = Random(semilla + 7);
    _campo = _Campo(_yo)..mascotas.addAll([_c.luchador(0).mascota, _c.luchador(1).mascota]);
    _partida++;
    _ocupado = false;
    _miOrden = null;
    _alDia();
    _contar();
  }

  /// Pone los marcadores como está de verdad el combate.
  void _alDia() {
    for (var b = 0; b < 2; b++) {
      final l = _c.luchador(b);
      _activo[b] = _c.activo[b];
      _vida[b] = l.vida;
      _energia[b] = l.energia;
      _estados[b] = l.estados.keys.toSet();
      _campo.escudo[b] = null;
      _campo.mascotas[b] = l.mascota;
    }
    _mensaje = _c.ganador == null ? '¿Qué hará ${_c.luchador(_yo).mascota.nombre}?' : (_c.ganador == _yo ? '¡Ganaste!' : 'Perdiste.');
  }

  /// En línea: el reloj del turno. Si se acaba, sale el básico.
  void _contar() {
    _cuenta?.cancel();
    if (!_enLinea || _c.ganador != null || _rivalSeFue) return;
    _quedan = segundosPorTurno;
    _cuenta = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _quedan--);
      if (_quedan <= 0) {
        _cuenta?.cancel();
        if (_miOrden == null && !_ocupado) _elegir(const UsarPoder(0));
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final quieto = MediaQuery.disableAnimationsOf(context);
    if (quieto && _reloj.isActive) _reloj.stop();
    if (!quieto && !_reloj.isActive) _reloj.start();
  }

  @override
  void dispose() {
    _cuenta?.cancel();
    unawaited(_llegan?.cancel());
    unawaited(widget.enLinea?.canal.salir().catchError((Object e) => debugPrint('Mascotas: $e')));
    _sonido.cerrar();
    _reloj.dispose();
    _t.dispose();
    super.dispose();
  }

  void _elegir(Orden o) {
    if (_ocupado || _miOrden != null || _c.ganador != null || _rivalSeFue) return;
    _sonido.suena('toque');
    if (!_enLinea) {
      unawaited(_jugar(o, ordenDeMaquina(_c, _rival, _azar)));
      return;
    }
    widget.enLinea!.canal.mandar(ordenATexto(_c.turnos, o));
    setState(() {
      _miOrden = o;
      _mensaje = 'Esperando a $_nombreRival…';
    });
    _intentar();
  }

  /// En línea: si ya están las dos órdenes de este turno, se juega.
  void _intentar() {
    final mia = _miOrden, suya = _ordenesRival[_c.turnos];
    if (mia == null || suya == null || _ocupado) return;
    _ordenesRival.remove(_c.turnos);
    _miOrden = null;
    _cuenta?.cancel();
    unawaited(_jugar(mia, suya));
  }

  Future<void> _jugar(Orden mia, Orden suya) async {
    if (_ocupado || _c.ganador != null) return;
    final partida = _partida;
    setState(() => _ocupado = true);
    final sucesos = _yo == 0 ? _c.turno(mia, suya) : _c.turno(suya, mia);
    for (final s in sucesos) {
      if (!mounted || partida != _partida) return;
      setState(() => _mostrar(s));
      await Future<void>.delayed(Duration(milliseconds: (_espera(s) * 1000).round()));
    }
    if (!mounted || partida != _partida) return;
    setState(() {
      _ocupado = false;
      _alDia();
    });
    _contar();
    // La orden del rival para el turno que empieza pudo llegar mientras se contaba este.
    _intentar();
  }

  /// Los segundos que se deja ver cada cosa antes de la siguiente.
  double _espera(Suceso s) => switch (s.tipo) {
    Tipo.usa => switch (s.poder!.animacion) {
      Animacion.embestida => .34,
      Animacion.proyectil || Animacion.definitivo => duraPoder(_campo.mascotas[s.bando]) * (_campo.mascotas[s.bando].vuela ? .93 : .78),
      _ => .9,
    },
    Tipo.dano => s.cantidad == 0 ? .6 : (s.poder != null && s.poder!.golpes > 1 ? .42 : .8),
    Tipo.cae => 1.0,
    Tipo.renace => 1.6,
    Tipo.entra => .8,
    Tipo.furor => 1.4,
    Tipo.fin => .3,
    _ => .7,
  };

  void _mostrar(Suceso s) {
    final t = _t.value, b = s.bando, k = _campo;
    if (s.texto.isNotEmpty) _mensaje = s.texto;
    for (var x = 0; x < 2; x++) {
      _activo[x] = s.activos[x];
      _vida[x] = s.vidas[x];
      _energia[x] = s.energias[x];
      _estados[x] = s.estados[x];
    }
    void aviso(String texto, Color color, {bool grande = false}) => k.avisos.add(_Aviso(b, texto, color, t, grande: grande));
    switch (s.tipo) {
      case Tipo.usa:
        final p = s.poder!;
        _sonido.suena(switch (p.animacion) {
          Animacion.escudo => 'escudo',
          Animacion.aura => p.estado == Estado.renacer ? 'renacer' : 'cura',
          Animacion.rugido => _campo.mascotas[b].id == 'cerberus' ? 'aullido' : 'rugido',
          Animacion.embestida => 'falla',
          _ => switch (p.elemento) { Elemento.fuego => 'fuego', Elemento.tierra => 'tierra', _ => 'aliento' },
        });
        switch (p.animacion) {
          case Animacion.escudo:
            k.escudo[b] = p;
          case Animacion.aura || Animacion.rugido:
            k.efecto[b] = p.animacion;
            k.inicioEfecto[b] = t;
          default:
            k.atacante = b;
            k.poder = p;
            k.inicioAtaque = t;
        }
      case Tipo.dano:
        if (s.cantidad == 0) break;
        _sonido.suena(s.critico ? 'critico' : 'golpe');
        k.golpe[b] = t;
        if (s.poder?.animacion == Animacion.definitivo) k.destello = t;
        aviso(s.critico ? '¡CRÍTICO! -${s.cantidad}' : '-${s.cantidad}', s.critico ? const Color(0xffffd83a) : Colors.white, grande: s.critico || s.eficacia > 1);
      case Tipo.devuelve || Tipo.radiacion || Tipo.quemadura:
        _sonido.suena(s.tipo == Tipo.devuelve ? 'golpe' : 'estado');
        k.golpe[b] = t;
        aviso('-${s.cantidad}', switch (s.tipo) { Tipo.radiacion => const Color(0xff9cff6a), Tipo.quemadura => const Color(0xffff9a4a), _ => Colors.white });
      case Tipo.cura:
        aviso('+${s.cantidad}', const Color(0xff6af08a));
      case Tipo.falla:
        _sonido.suena('falla');
        aviso('Falló', const Color(0xffc3cae0));
      case Tipo.esquiva:
        _sonido.suena('falla');
        aviso('¡Esquivó!', const Color(0xff8fe6ff));
      case Tipo.estado:
        _sonido.suena('estado');
        aviso(s.estado!.nombre, Color(s.estado!.color | 0xff000000));
      case Tipo.pierdeTurno:
        _sonido.suena('estado');
        aviso('Aturdido', Color(Estado.aturdido.color | 0xff000000));
      case Tipo.energia:
        _sonido.suena('estado');
        aviso('-${s.cantidad} energía', const Color(0xffc07aff));
      case Tipo.limpia:
        aviso('¡Limpio!', const Color(0xff8fe6ff));
      case Tipo.renace:
        _sonido.suena('renacer');
        k.renace[b] = t;
        aviso('¡RENACE! +${s.cantidad}', const Color(0xffffd040), grande: true);
      case Tipo.cae:
        _sonido.suena('cae');
        k.caida[b] = t;
      case Tipo.entra:
        _sonido.suena('entra');
        k.mascotas[b] = _c.equipos[b][s.cantidad].mascota;
        k.caida[b] = null;
        k.escudo[b] = null;
        k.entrada[b] = t;
      case Tipo.furor:
        _sonido.suena('rugido');
      case Tipo.fin:
        _cuenta?.cancel();
        _sonido.suena(b == _yo ? 'victoria' : 'derrota');
    }
    k.avisos.removeWhere((a) => t - a.inicio > 2);
  }

  /// Las de mi equipo que pueden entrar ahora (vivas y fuera del campo), con su número.
  List<(int, Luchador)> get _banca => [
    for (final (i, l) in _c.equipos[_yo].indexed)
      if (i != _c.activo[_yo] && l.vivo) (i, l),
  ];

  @override
  Widget build(BuildContext context) {
    final yo = _c.equipos[_yo][_activo[_yo]], suyo = _c.equipos[_rival][_activo[_rival]];
    final abandono = _rivalSeFue && _c.ganador == null;
    final fin = (_c.ganador != null && !_ocupado) || abandono;
    final libre = !_ocupado && _miOrden == null && _c.ganador == null && !_rivalSeFue;
    final banca = _banca;
    return Material(
      color: const Color(0xff0b0d14),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/boxeo/fondo_calle.webp', fit: BoxFit.cover, alignment: const Alignment(0, .4), excludeFromSemantics: true),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xb3080a14), Color(0x33080a14), Color(0x66080a14)], stops: [0, .4, 1]),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      RepaintBoundary(child: CustomPaint(painter: _PintorCampo(_campo, _t))),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            IconButton(
                              tooltip: 'Salir del combate',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => Navigator.of(context).maybePop(),
                              style: IconButton.styleFrom(backgroundColor: const Color(0xcc080a14), foregroundColor: Colors.white),
                              icon: const Icon(Icons.arrow_back),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              flex: 5,
                              child: _Marcador(key: const Key('marcador_0'), l: yo, equipo: _c.equipos[_yo], activo: _activo[_yo], vida: _vida[_yo], energia: _energia[_yo], estados: _estados[_yo]),
                            ),
                            Expanded(
                              flex: 2,
                              child: Column(
                                children: [
                                  const Text('VS', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, shadows: [Shadow(blurRadius: 8)])),
                                  Text(_nombreRival, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xffd6dcf0), fontSize: 11, fontWeight: FontWeight.w800, shadows: [Shadow(blurRadius: 6)])),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 5,
                              child: _Marcador(key: const Key('marcador_1'), l: suyo, equipo: _c.equipos[_rival], activo: _activo[_rival], vida: _vida[_rival], energia: _energia[_rival], estados: _estados[_rival]),
                            ),
                          ],
                        ),
                      ),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          margin: const EdgeInsets.fromLTRB(10, 0, 10, 4),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(color: const Color(0xe6101526), borderRadius: BorderRadius.circular(12)),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              _enLinea && libre ? '$_mensaje  ($_quedan s)' : _mensaje,
                              key: const Key('combate_mensaje'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ),
                      if (fin) _final(context, abandono: abandono),
                    ],
                  ),
                ),
                // Los seis poderes en una sola fila baja, y el cambio de mascota al final si hay equipo.
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 2, 6, 4),
                  child: SizedBox(
                    height: 50,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, p) in yo.poderes.indexed) ...[
                          if (i > 0) const SizedBox(width: 4),
                          Expanded(
                            child: _BotonPoder(
                              key: Key('poder_$i'),
                              p: p,
                              motivo: _c.ganador != null || _activo[_yo] != _c.activo[_yo] ? '' : yo.noPuede(p),
                              elegido: _miOrden is UsarPoder && (_miOrden! as UsarPoder).i == i,
                              alTocar: libre ? () => _elegir(UsarPoder(i)) : null,
                            ),
                          ),
                        ],
                        if (_c.equipos[_yo].length > 1) ...[
                          const SizedBox(width: 4),
                          SizedBox(
                            width: 74,
                            child: _BotonCambio(
                              key: const Key('combate_cambiar'),
                              a: banca.isEmpty ? null : banca.first.$2,
                              alTocar: libre && banca.isNotEmpty ? () => _elegir(Cambiar(banca.first.$1)) : null,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _final(BuildContext context, {required bool abandono}) {
    final gane = abandono || _c.ganador == _yo;
    return Center(
      child: Container(
        padding: const EdgeInsets.fromLTRB(26, 14, 26, 14),
        decoration: BoxDecoration(
          color: const Color(0xf2101526),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: gane ? const Color(0xffffd83a) : const Color(0xff8a93ad), width: 3),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(gane ? '¡GANASTE!' : 'PERDISTE', key: const Key('combate_final'), style: TextStyle(color: gane ? const Color(0xffffd83a) : Colors.white, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 1)),
            Text(
              abandono ? '$_nombreRival abandonó el combate' : '${_c.luchador(_c.ganador!).mascota.nombre} gana en ${_c.turnos} turnos',
              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!_enLinea) ...[
                  FilledButton(
                    key: const Key('combate_revancha'),
                    onPressed: () => setState(_empezar),
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xffd92a7c), foregroundColor: Colors.white, minimumSize: const Size(120, 44)),
                    child: const Text('REVANCHA', style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(width: 10),
                ],
                FilledButton(
                  key: const Key('combate_salir'),
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xff26304e), foregroundColor: Colors.white, minimumSize: const Size(120, 44)),
                  child: const Text('SALIR', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Nombre, elemento, vida, energía y estados de una mascota.
class _Marcador extends StatelessWidget {
  const _Marcador({super.key, required this.l, required this.equipo, required this.activo, required this.vida, required this.energia, required this.estados});
  final Luchador l;
  final List<Luchador> equipo;
  final int activo;
  final int vida;
  final double energia;
  final Set<Estado> estados;

  @override
  Widget build(BuildContext context) {
    final parte = (vida / l.vidaMax).clamp(0.0, 1.0), e = l.mascota.elemento;
    return Semantics(
      container: true,
      label: '${l.mascota.nombre}, ${e.nombre}.${equipo.length > 1 ? ' Equipo de ${equipo.length}, quedan ${equipo.where((x) => x.vivo).length}.' : ''} Vida $vida de ${l.vidaMax}. Energía ${energia.floor()} de ${energiaMaxima.round()}.${estados.isEmpty ? '' : ' ${estados.map((x) => x.nombre).join(', ')}.'}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 5, 10, 6),
        decoration: BoxDecoration(color: const Color(0xe6101526), borderRadius: BorderRadius.circular(12), border: Border.all(color: _colorElemento(e), width: 2)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(l.mascota.nombre.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(width: 6),
                Text(e.nombre, style: TextStyle(color: _colorElemento(e), fontSize: 11, fontWeight: FontWeight.w900)),
                // El equipo: una bolita por mascota (apagada si cayó; con aro la que pelea).
                if (equipo.length > 1)
                  for (final (i, x) in equipo.indexed)
                    Container(
                      width: 9,
                      height: 9,
                      margin: const EdgeInsets.only(left: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (i == activo ? vida > 0 : x.vivo) ? _colorElemento(x.mascota.elemento) : const Color(0xff3a4260),
                        border: Border.all(color: i == activo ? Colors.white : Colors.transparent, width: 1.5),
                      ),
                    ),
                const Spacer(),
                Text('$vida / ${l.vidaMax}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 3),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox(
                height: 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: Color(0xff2a3350)),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: parte),
                      duration: const Duration(milliseconds: 350),
                      builder: (_, v, _) => FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: v,
                        child: ColoredBox(color: v > .5 ? const Color(0xff3fd66a) : (v > .2 ? const Color(0xffffc43a) : const Color(0xffff5a4a))),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.bolt, size: 13, color: Color(0xffc07aff)),
                for (var i = 0; i < energiaMaxima; i++)
                  Expanded(
                    child: Container(
                      height: 5,
                      margin: const EdgeInsets.only(right: 2),
                      decoration: BoxDecoration(color: i < energia.floor() ? const Color(0xffc07aff) : const Color(0xff2a3350), borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                for (final x in estados)
                  Container(
                    margin: const EdgeInsets.only(left: 3),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(color: Color.lerp(Color(x.color | 0xff000000), Colors.black, .6), borderRadius: BorderRadius.circular(6), border: Border.all(color: Color(x.color | 0xff000000))),
                    child: Text(x.nombre, style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w800)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BotonPoder extends StatelessWidget {
  const _BotonPoder({super.key, required this.p, required this.motivo, required this.alTocar, this.elegido = false});
  final Poder p;

  /// Es el que se escogió y se espera al rival.
  final bool elegido;

  /// Por qué no se puede usar ahora (null: se puede).
  final String? motivo;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final color = _colorElemento(p.elemento), puede = motivo == null, activo = puede && alTocar != null;
    final clase = switch (p.clase) { Clase.ataque => 'Ataque', Clase.defensa => 'Defensa', Clase.apoyo => 'Apoyo' };
    return Tooltip(
      message: p.detalle,
      child: Semantics(
        button: true,
        enabled: activo,
        label: '${p.nombre}. $clase, ${p.elemento?.nombre ?? 'sin elemento'}, cuesta ${p.costo} de energía. ${p.detalle}${puede || motivo!.isEmpty ? '' : ' $motivo.'}',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: puede ? alTocar : null,
          child: Opacity(
            opacity: elegido ? 1 : (puede ? (alTocar == null ? .75 : 1) : .45),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              decoration: BoxDecoration(
                color: Color.lerp(color, const Color(0xff0c1020), elegido ? .35 : .72)!.withValues(alpha: .92),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: elegido ? Colors.white : color, width: 2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(p.nombre.toUpperCase(), maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(puede || motivo!.isEmpty ? '$clase · ' : '$motivo · ', style: TextStyle(color: puede ? const Color(0xffd6dcf0) : const Color(0xffffd83a), fontSize: 10, fontWeight: FontWeight.w700)),
                        const Icon(Icons.bolt, size: 11, color: Color(0xffc07aff)),
                        Text('${p.costo}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                      ],
                    ),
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

/// Sacar a la otra mascota del equipo (gasta el turno).
class _BotonCambio extends StatelessWidget {
  const _BotonCambio({super.key, required this.a, required this.alTocar});

  /// La que entraría (null: no queda ninguna).
  final Luchador? a;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final m = a?.mascota, color = m == null ? const Color(0xff3a4260) : _colorElemento(m.elemento);
    return Semantics(
      button: true,
      enabled: alTocar != null,
      label: m == null ? 'Cambiar: no queda otra mascota' : 'Cambiar a ${m.nombre}. Gasta el turno.',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: alTocar,
        child: Opacity(
          opacity: alTocar == null ? .45 : 1,
          child: Container(
            decoration: BoxDecoration(color: const Color(0xeb1a2036), borderRadius: BorderRadius.circular(10), border: Border.all(color: color, width: 2)),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.swap_horiz, color: Colors.white, size: 20),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(m?.nombre.toUpperCase() ?? 'CAMBIAR', maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PintorCampo extends CustomPainter {
  _PintorCampo(this.k, this.reloj) : super(repaint: reloj);
  final _Campo k;
  final ValueNotifier<double> reloj;

  @override
  void paint(Canvas c, Size s) {
    final t = reloj.value, suelo = s.height * .84;
    final esc = min(s.height * .60 / 156, s.width * .40 / 170);
    // El del jugador a la izquierda, mirando a la derecha.
    final xs = k.yo == 0 ? [s.width * .27, s.width * .73] : [s.width * .73, s.width * .27], alcance = (s.width * .46) / esc;
    final p = k.poder;
    for (var b = 0; b < 2; b++) {
      final m = k.mascotas[b], dir = b == k.yo ? 1.0 : -1.0;
      // El ataque de esta mascota, si es la que está atacando.
      var accion = 0.0, avance = 0.0, lanza = true, fuerza = 1.0;
      if (k.atacante == b && p != null) {
        final pasado = t - k.inicioAtaque;
        if (p.animacion == Animacion.embestida) {
          final u = pasado / .68;
          if (u >= 0 && u < 1) {
            avance = sin(u * pi) * (alcance - 96);
            accion = (1 - (.18 + u * .64)).clamp(0.01, 1);
            lanza = false;
          }
        } else {
          final u = pasado / duraPoder(m);
          if (u >= 0 && u < 1) accion = 1 - u;
          if (p.animacion == Animacion.definitivo) fuerza = 1.7;
        }
      }
      final sacude = t - k.golpe[b], caida = k.caida[b] == null ? 0.0 : ((t - k.caida[b]!) / .8).clamp(0.0, 1.0);
      if (caida >= 1) continue;
      // Al entrar llega corriendo desde su lado.
      final llega = ((t - k.entrada[b]) / .5).clamp(0.0, 1.0), fuera = (1 - Curves.easeOut.transform(llega)) * s.width * .35;
      c.save();
      c.translate(xs[b] - dir * fuera + dir * avance * esc + (sacude < .35 ? sin(sacude * 60) * 7 * (1 - sacude / .35) : 0), suelo + caida * 26);
      c.scale(dir * esc, esc);
      const zona = Rect.fromLTRB(-150, -230, 330, 40);
      if (caida > 0) c.saveLayer(zona, Paint()..color = Color.fromRGBO(255, 255, 255, 1 - caida));
      // Al recibir, un fogonazo blanco.
      final fogonazo = sacude >= 0 && sacude < .16;
      if (fogonazo) c.saveLayer(zona, Paint()..colorFilter = const ColorFilter.mode(Color(0xb3ffffff), BlendMode.srcATop));
      dibujarMascota(c, m, t + b * 1.3, accion: accion, lanza: lanza, alcance: alcance, fuerza: fuerza);
      if (fogonazo) c.restore();
      if (caida > 0) c.restore();
      final color = _colorElemento(m.elemento);
      if (k.escudo[b] != null) _escudo(c, t, color);
      final efecto = k.efecto[b], u = (t - k.inicioEfecto[b]) / 1.0;
      if (efecto == Animacion.aura && u >= 0 && u < 1) _aura(c, u, color);
      if (efecto == Animacion.rugido && u >= 0 && u < 1) _rugido(c, u, alcance);
      final renace = (t - k.renace[b]) / 1.6;
      if (renace >= 0 && renace < 1) dibujarRenacerMascota(c, m, t, renace);
      // La estrella del impacto.
      if (sacude >= 0 && sacude < .22) _impacto(c, sacude / .22);
      c.restore();
    }
    final destello = t - k.destello;
    if (destello >= 0 && destello < .3) c.drawRect(Offset.zero & s, Paint()..color = Color.fromRGBO(255, 255, 255, .55 * (1 - destello / .3)));
    for (final a in k.avisos) {
      final u = (t - a.inicio) / 1.1;
      if (u < 0 || u >= 1) continue;
      final tp = TextPainter(
        text: TextSpan(
          text: a.texto,
          style: TextStyle(color: a.color.withValues(alpha: u < .7 ? 1 : (1 - u) / .3), fontSize: a.grande ? 26 : 20, fontWeight: FontWeight.w900, shadows: const [Shadow(blurRadius: 4), Shadow(blurRadius: 8)]),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, Offset(xs[a.bando] - tp.width / 2, suelo - 150 * esc - 40 * Curves.easeOut.transform(u) - (a.grande ? 6 : 0)));
      tp.dispose();
    }
  }

  void _escudo(Canvas c, double t, Color color) {
    final late = .5 + .5 * sin(t * 7);
    const o = Offset(0, -72);
    final r = Rect.fromCenter(center: o, width: 210, height: 190);
    c.drawOval(r, Paint()..shader = RadialGradient(colors: [color.withValues(alpha: 0), color.withValues(alpha: .10), color.withValues(alpha: .38)], stops: const [.55, .8, 1]).createShader(r));
    c.drawOval(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 + late * 1.5
        ..color = Color.lerp(color, Colors.white, .4 + .4 * late)!,
    );
    c.drawArc(r.deflate(10), -2.4, .9, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x99ffffff));
  }

  void _aura(Canvas c, double u, Color color) {
    final claro = Color.lerp(color, Colors.white, .5)!;
    c.drawOval(
      Rect.fromCenter(center: const Offset(0, -2), width: 220 * u, height: 40 * u),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5 * (1 - u)
        ..color = claro,
    );
    for (var i = 0; i < 14; i++) {
      final s = (u * 1.3 + i * .07) % 1, x = sin(i * 2.4) * 70, y = -10 - s * 150;
      final a = sin(s * pi) * (1 - u * .5);
      c.drawCircle(Offset(x, y), 3.4 * (1 - s) + 1.4, Paint()..color = claro.withValues(alpha: a));
      c.drawLine(Offset(x, y + 4), Offset(x, y + 16), Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: a * .7));
    }
  }

  void _rugido(Canvas c, double u, double alcance) {
    for (var i = 0; i < 4; i++) {
      final s = u * 1.5 - i * .16;
      if (s <= 0 || s >= 1) continue;
      final x = 50 + s * (alcance - 60), alto = 40 + 90 * s;
      c.drawArc(
        Rect.fromCenter(center: Offset(x - alto * .5, -70), width: alto, height: alto * 1.5),
        -1.0,
        2.0,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 * (1 - s) + 1.5
          ..strokeCap = StrokeCap.round
          ..color = Color.fromRGBO(200, 150, 255, 1 - s),
      );
    }
  }

  void _impacto(Canvas c, double u) {
    const o = Offset(0, -70);
    final trazo = Paint()
      ..strokeWidth = 5 * (1 - u) + 1
      ..strokeCap = StrokeCap.round
      ..color = Color.fromRGBO(255, 240, 170, 1 - u);
    for (var i = 0; i < 10; i++) {
      final a = i * pi / 5 + .3, d = Offset(cos(a), sin(a));
      c.drawLine(o + d * (18 + 50 * u), o + d * (38 + 78 * u), trazo);
    }
    c.drawCircle(o, 34 * (1 - u), Paint()..color = Color.fromRGBO(255, 255, 255, .7 * (1 - u)));
  }

  @override
  bool shouldRepaint(_PintorCampo o) => o.k != k;
}
