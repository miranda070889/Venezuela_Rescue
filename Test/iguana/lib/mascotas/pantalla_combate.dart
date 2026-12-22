/// El combate de Pet Battle: las dos mascotas frente a frente, sus marcadores y los poderes del jugador.
/// Por ahora el rival es la máquina.
library;

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'arte.dart';
import 'combate.dart';
import 'elementos.dart';
import 'mascotas.dart';
import 'poderes.dart';

Color _colorElemento(Elemento? e) => e == null ? const Color(0xff9aa6c8) : Color(e.color | 0xff000000);

class PantallaCombate extends StatefulWidget {
  const PantallaCombate({super.key, required this.mia, required this.reparto, required this.poderes, required this.rival, this.semilla});
  final Mascota mia, rival;
  final Reparto reparto;
  final List<Poder> poderes;

  /// Para repetir un combate igual (en las pruebas).
  final int? semilla;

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
  final mascotas = <Mascota>[];
  int atacante = -1;
  Poder? poder;
  double inicioAtaque = -100, destello = -100;
  final golpe = [-100.0, -100.0], caida = <double?>[null, null], inicioEfecto = [-100.0, -100.0];
  final escudo = <Poder?>[null, null], efecto = <Animacion?>[null, null];
  final avisos = <_Aviso>[];
}

class _PantallaCombateState extends State<PantallaCombate> with SingleTickerProviderStateMixin {
  final _t = ValueNotifier(0.0);
  late final Ticker _reloj = createTicker((d) => _t.value = d.inMicroseconds / 1e6);
  late Combate _c;
  late Random _azar;
  var _campo = _Campo();
  final _vida = [0, 0], _energia = [0.0, 0.0];
  final _estados = [<Estado>{}, <Estado>{}];
  var _mensaje = '', _ocupado = false, _partida = 0;

  @override
  void initState() {
    super.initState();
    _empezar();
  }

  void _empezar() {
    final semilla = widget.semilla ?? DateTime.now().microsecondsSinceEpoch;
    _c = Combate(
      [Luchador(widget.mia, widget.reparto, widget.poderes)],
      [Luchador(widget.rival, widget.rival.porDefecto, poderesPorDefecto(widget.rival))],
      semilla,
    );
    _azar = Random(semilla + 7);
    _campo = _Campo()..mascotas.addAll([widget.mia, widget.rival]);
    _partida++;
    _ocupado = false;
    _alDia();
  }

  /// Pone los marcadores como está de verdad el combate.
  void _alDia() {
    for (var b = 0; b < 2; b++) {
      final l = _c.luchador(b);
      _vida[b] = l.vida;
      _energia[b] = l.energia;
      _estados[b] = l.estados.keys.toSet();
      _campo.escudo[b] = null;
    }
    _mensaje = _c.ganador == null ? '¿Qué hará ${widget.mia.nombre}?' : (_c.ganador == 0 ? '¡Ganaste!' : 'Perdiste.');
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
    _reloj.dispose();
    _t.dispose();
    super.dispose();
  }

  Future<void> _jugar(int i) async {
    if (_ocupado || _c.ganador != null) return;
    final partida = _partida;
    setState(() => _ocupado = true);
    final sucesos = _c.turno(UsarPoder(i), ordenDeMaquina(_c, 1, _azar));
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
  }

  /// Los segundos que se deja ver cada cosa antes de la siguiente.
  double _espera(Suceso s) => switch (s.tipo) {
    Tipo.usa => switch (s.poder!.animacion) {
      Animacion.embestida => .34,
      Animacion.proyectil || Animacion.definitivo => duraPoder(_campo.mascotas[s.bando]) * (_campo.mascotas[s.bando].vuela ? .93 : .78),
      _ => .9,
    },
    Tipo.cae => 1.0,
    Tipo.fin => .3,
    Tipo.dano => .8,
    _ => .7,
  };

  void _mostrar(Suceso s) {
    final t = _t.value, b = s.bando, k = _campo;
    if (s.texto.isNotEmpty) _mensaje = s.texto;
    void aviso(String texto, Color color, {bool grande = false}) => k.avisos.add(_Aviso(b, texto, color, t, grande: grande));
    switch (s.tipo) {
      case Tipo.usa:
        final p = s.poder!;
        _energia[b] = max(0, _energia[b] - p.costo);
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
        _vida[b] = max(0, _vida[b] - s.cantidad);
        k.golpe[b] = t;
        if (s.poder?.animacion == Animacion.definitivo) k.destello = t;
        aviso(s.critico ? '¡CRÍTICO! -${s.cantidad}' : '-${s.cantidad}', s.critico ? const Color(0xffffd83a) : Colors.white, grande: s.critico || s.eficacia > 1);
      case Tipo.devuelve || Tipo.radiacion:
        _vida[b] = max(0, _vida[b] - s.cantidad);
        k.golpe[b] = t;
        aviso('-${s.cantidad}', s.tipo == Tipo.radiacion ? const Color(0xff9cff6a) : Colors.white);
      case Tipo.cura:
        _vida[b] += s.cantidad;
        aviso('+${s.cantidad}', const Color(0xff6af08a));
      case Tipo.falla:
        aviso('Falló', const Color(0xffc3cae0));
      case Tipo.esquiva:
        aviso('¡Esquivó!', const Color(0xff8fe6ff));
      case Tipo.estado:
        _estados[b].add(s.estado!);
        aviso(s.estado!.nombre, Color(s.estado!.color | 0xff000000));
      case Tipo.pierdeTurno:
        _estados[b].remove(Estado.aturdido);
        aviso('Aturdido', Color(Estado.aturdido.color | 0xff000000));
      case Tipo.cae:
        k.caida[b] = t;
      case Tipo.entra || Tipo.fin:
        break;
    }
    k.avisos.removeWhere((a) => t - a.inicio > 2);
  }

  @override
  Widget build(BuildContext context) {
    final yo = _c.luchador(0), fin = _c.ganador != null && !_ocupado;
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
                            Expanded(flex: 5, child: _Marcador(key: const Key('marcador_0'), l: yo, vida: _vida[0], energia: _energia[0], estados: _estados[0])),
                            const Expanded(
                              flex: 2,
                              child: Center(
                                child: Text('VS', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, shadows: [Shadow(blurRadius: 8)])),
                              ),
                            ),
                            Expanded(flex: 5, child: _Marcador(key: const Key('marcador_1'), l: _c.luchador(1), vida: _vida[1], energia: _energia[1], estados: _estados[1])),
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
                            child: Text(_mensaje, key: const Key('combate_mensaje'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
                          ),
                        ),
                      ),
                      if (fin) _final(context),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                  child: Row(
                    children: [
                      for (final (i, p) in yo.poderes.indexed) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(
                          child: _BotonPoder(
                            key: Key('poder_$i'),
                            p: p,
                            motivo: _c.ganador != null ? '' : yo.noPuede(p),
                            alTocar: _ocupado || _c.ganador != null ? null : () => _jugar(i),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _final(BuildContext context) {
    final gane = _c.ganador == 0;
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
            Text('${_c.luchador(_c.ganador!).mascota.nombre} gana en ${_c.turnos} turnos', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton(
                  key: const Key('combate_revancha'),
                  onPressed: () => setState(_empezar),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xffd92a7c), foregroundColor: Colors.white, minimumSize: const Size(120, 44)),
                  child: const Text('REVANCHA', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
                const SizedBox(width: 10),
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
  const _Marcador({super.key, required this.l, required this.vida, required this.energia, required this.estados});
  final Luchador l;
  final int vida;
  final double energia;
  final Set<Estado> estados;

  @override
  Widget build(BuildContext context) {
    final parte = (vida / l.vidaMax).clamp(0.0, 1.0), e = l.mascota.elemento;
    return Semantics(
      container: true,
      label: '${l.mascota.nombre}, ${e.nombre}. Vida $vida de ${l.vidaMax}. Energía ${energia.floor()} de ${energiaMaxima.round()}.${estados.isEmpty ? '' : ' ${estados.map((x) => x.nombre).join(', ')}.'}',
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
  const _BotonPoder({super.key, required this.p, required this.motivo, required this.alTocar});
  final Poder p;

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
            opacity: puede ? (alTocar == null ? .75 : 1) : .45,
            child: Container(
              height: 58,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: Color.lerp(color, const Color(0xff0c1020), .72), borderRadius: BorderRadius.circular(12), border: Border.all(color: color, width: 2)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(p.nombre.toUpperCase(), maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900)),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(puede || motivo!.isEmpty ? '$clase · ' : '$motivo · ', style: TextStyle(color: puede ? const Color(0xffd6dcf0) : const Color(0xffffd83a), fontSize: 11, fontWeight: FontWeight.w700)),
                        const Icon(Icons.bolt, size: 12, color: Color(0xffc07aff)),
                        Text('${p.costo}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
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

class _PintorCampo extends CustomPainter {
  _PintorCampo(this.k, this.reloj) : super(repaint: reloj);
  final _Campo k;
  final ValueNotifier<double> reloj;

  @override
  void paint(Canvas c, Size s) {
    final t = reloj.value, suelo = s.height * .84;
    final esc = min(s.height * .60 / 156, s.width * .40 / 170);
    final xs = [s.width * .27, s.width * .73], alcance = (xs[1] - xs[0]) / esc;
    final p = k.poder;
    for (var b = 0; b < 2; b++) {
      final m = k.mascotas[b], dir = b == 0 ? 1.0 : -1.0;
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
      c.save();
      c.translate(xs[b] + dir * avance * esc + (sacude < .35 ? sin(sacude * 60) * 7 * (1 - sacude / .35) : 0), suelo + caida * 26);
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
