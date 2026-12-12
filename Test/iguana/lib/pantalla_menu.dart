import 'dart:math';

import 'package:flutter/material.dart';

import 'arte_base.dart';
import 'arte_personajes.dart';
import 'main.dart';
import 'mundo.dart';
import 'pantalla_perfil.dart';
import 'pintor.dart' show reloj;

const dorado = Color(0xffffc030), crema = Color(0xffffe08a);

/// Fondo azul noche del logo.
const fondoLogo = BoxDecoration(
  gradient: RadialGradient(radius: 1.1, colors: [Color(0xff22394a), Color(0xff172a35), Color(0xff0c191f)], stops: [0, .55, 1]),
);

final estiloDorado = FilledButton.styleFrom(
  backgroundColor: dorado,
  foregroundColor: const Color(0xff2a1800),
  disabledBackgroundColor: const Color(0xff3a4650),
  disabledForegroundColor: Colors.white60,
  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
);

class _PintaMango extends CustomPainter {
  const _PintaMango();
  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.width / 62);
    dibujarMango(Pincel(canvas, 1), 0, false);
  }

  @override
  bool shouldRepaint(_PintaMango oldDelegate) => false;
}

class IconoMango extends StatelessWidget {
  const IconoMango([this.tam = 24, Key? key]) : super(key: key);
  final double tam;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(tam), painter: const _PintaMango());
}

class _Ficha extends StatelessWidget {
  const _Ficha({required this.icono, required this.texto});
  final Widget icono;
  final String texto;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0x99060d12),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0x55ffe08a)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icono,
        const SizedBox(width: 7),
        Text(
          texto,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white),
        ),
      ],
    ),
  );
}

/// Tres estrellas: las ganadas en amarillo y las que faltan en gris.
class Estrellas extends StatelessWidget {
  const Estrellas(this.n, {super.key, this.tam = 24, this.nota});
  final int n;
  final double tam;
  final String? nota;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var k = 0; k < 3; k++)
            Icon(
              Icons.star_rounded,
              size: tam * (k == 1 ? 1.2 : 1),
              color: k < n ? const Color(0xffffd23a) : const Color(0x66ffffff),
              shadows: k < n ? const [Shadow(color: Color(0xffff9020), blurRadius: 12)] : const [Shadow(blurRadius: 4)],
            ),
        ],
      ),
      if (nota != null) Text(nota!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: crema)),
    ],
  );
}

/// Mangos y XP acumulados por el jugador (y, en el menú principal, los créditos ganados).
class Acumulado extends StatelessWidget {
  const Acumulado(this.j, {super.key, this.creditos = false});
  final JuegoIguanas j;
  final bool creditos;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: j.progreso,
    builder: (_, _) => Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        _Ficha(icono: const IconoMango(24), texto: '${j.progreso.mangos}'),
        _Ficha(
          icono: const Icon(Icons.star_rounded, color: dorado, size: 24),
          texto: '${j.progreso.xp} XP',
        ),
        if (creditos)
          _Ficha(
            icono: const Icon(Icons.monetization_on, color: dorado, size: 24),
            texto: '${j.progreso.creditosTotales} ${j.progreso.creditosTotales == 1 ? 'crédito' : 'créditos'}',
          ),
      ],
    ),
  );
}

/// Pantalla principal: el logo y las dos puertas, mundos y tienda.
class PantallaMenu extends StatelessWidget {
  const PantallaMenu(this.j, {super.key});
  final JuegoIguanas j;

  Widget _boton(IconData i, String t, VoidCallback f) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: SizedBox(
      width: 250,
      height: 60,
      child: FilledButton.icon(
        style: estiloDorado.copyWith(textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 24, fontWeight: FontWeight.w900))),
        onPressed: f,
        icon: Icon(i, size: 28),
        label: Text(t),
      ),
    ),
  );

  void _ayudar(BuildContext context) => showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Cómo jugar'),
      content: SingleChildScrollView(child: Text('$ayuda\n\nEn la inundación (Misión 3):\n$ayudaInundacion\n\nEn la avioneta (Misión 5):\n$ayudaVuelo\n\nBajo el agua (Misión 6):\n$ayudaMar', style: const TextStyle(height: 1.5))),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Listo'))],
    ),
  );

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: LayoutBuilder(
      builder: (_, t) {
        final ancho = t.maxWidth > t.maxHeight * 1.15;
        return DecoratedBox(
          // Mismo fondo de la imagen del logo, centrado detrás de él.
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: ancho ? const Alignment(-.4, 0) : const Alignment(0, -.4),
              radius: 1,
              colors: const [Color(0xff1d3140), Color(0xff1b2e3a), Color(0xff15242c), Color(0xff0e1e25)],
              stops: const [0, .45, .64, 1],
            ),
          ),
          child: SafeArea(child: _contenido(context, ancho)),
        );
      },
    ),
  );

  Widget _contenido(BuildContext context, bool ancho) {
    final logo = Padding(
      padding: const EdgeInsets.all(4),
      child: Image.asset('assets/menu/logo.webp', fit: BoxFit.contain, filterQuality: FilterQuality.medium, semanticLabel: 'Venezuela Rescue'),
    );
    final botones = FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FichaPerfil(j),
          const SizedBox(height: 10),
          Acumulado(j, creditos: true),
          const SizedBox(height: 14),
          _boton(Icons.public, 'Misiones', () => j.abrir('mundos')),
          _boton(Icons.storefront, 'Tienda', () => j.abrir('tienda')),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton.icon(
                onPressed: () => _ayudar(context),
                icon: const Icon(Icons.help_outline),
                label: const Text('Cómo jugar'),
                style: TextButton.styleFrom(foregroundColor: crema),
              ),
              StatefulBuilder(
                builder: (_, pinta) => IconButton(
                  tooltip: 'Música',
                  onPressed: () => pinta(j.alternarMusica),
                  icon: Icon(j.sonido.sinMusica ? Icons.music_off : Icons.music_note, color: crema),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return ancho
        ? Row(
            children: [
              Expanded(flex: 6, child: Center(child: logo)),
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Center(child: botones),
                ),
              ),
            ],
          )
        : Column(
            children: [
              Expanded(flex: 6, child: Center(child: logo)),
              Expanded(
                flex: 4,
                child: Padding(padding: const EdgeInsets.all(12), child: botones),
              ),
            ],
          );
  }
}

/// Barra de arriba de las pantallas: volver, título y lo acumulado.
class Encabezado extends StatelessWidget {
  const Encabezado(this.j, this.titulo, this.pantalla, {super.key, this.extra});
  final JuegoIguanas j;
  final String titulo, pantalla;
  final Widget? extra;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
    child: Row(
      children: [
        IconButton(tooltip: 'Volver', onPressed: () => j.cerrar(pantalla), icon: const Icon(Icons.arrow_back)),
        Text(
          titulo,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: crema),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Row(children: [?extra, const SizedBox(width: 8), Acumulado(j)]),
          ),
        ),
      ],
    ),
  );
}

/// Escoger la misión: una cuadrícula de 4 columnas con todas las misiones y, al lado
/// (o debajo, con el teléfono parado), la descripción de la escogida.
class PantallaMundos extends StatefulWidget {
  const PantallaMundos(this.j, {super.key});
  final JuegoIguanas j;
  @override
  State<PantallaMundos> createState() => _PantallaMundosState();
}

class _PantallaMundosState extends State<PantallaMundos> {
  Nivel _sel = niveles.first;

  /// Una misión en la cuadrícula: su imagen, el número y el récord.
  Widget _tarjeta(Nivel n) {
    final p = widget.j.progreso, abierto = p.abierto(n.numero), sel = n == _sel, record = p.records[n.numero];
    return GestureDetector(
      onTap: () => setState(() => _sel = n),
      child: Container(
        clipBehavior: Clip.antiAlias,
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: sel ? dorado : Colors.white24, width: sel ? 3.5 : 1.2),
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: sel ? const [BoxShadow(color: Color(0x88ffc030), blurRadius: 14)] : null,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/menu/mundo${n.numero}.webp', fit: BoxFit.cover),
            if (!abierto) const ColoredBox(color: Color(0xb0081018)),
            if (!abierto)
              const Align(
                alignment: Alignment(0, -.3),
                child: FractionallySizedBox(heightFactor: .32, child: FittedBox(child: Icon(Icons.lock, color: Colors.white))),
              ),
            if (p.superados.contains(n.numero))
              const Positioned(
                top: 4,
                right: 4,
                child: Icon(Icons.check_circle, color: Color(0xff7ad860), size: 22),
              ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(6, 14, 6, 5),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xb0000000), Color(0xe0000000)],
                    stops: [0, .35, 1],
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Misión ${n.numero}',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: sel ? crema : Colors.white),
                      ),
                      if (record != null) ...[const SizedBox(width: 6), Estrellas(record.estrellas, tam: 16)],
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

  /// La misión escogida: nombre, récord, descripción y el botón para empezar.
  Widget _detalle(Nivel n) {
    final p = widget.j.progreso, abierto = p.abierto(n.numero), record = p.records[n.numero];
    return Container(
      decoration: BoxDecoration(
        color: const Color(0x99060d12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x55ffe08a)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Misión ${n.numero}',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white70),
          ),
          Text(
            n.nombre,
            style: const TextStyle(fontSize: 19, height: 1.15, fontWeight: FontWeight.w900, color: crema),
          ),
          const SizedBox(height: 4),
          if (record != null)
            Row(
              children: [
                Estrellas(record.estrellas, tam: 20),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Récord: ${reloj(record.tiempo)}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: crema),
                  ),
                ),
              ],
            )
          else
            Text(
              abierto ? 'Aún sin estrellas' : 'Bloqueada',
              style: const TextStyle(fontSize: 13, color: Colors.white60),
            ),
          const SizedBox(height: 6),
          Expanded(
            child: SingleChildScrollView(
              child: Text(n.mision, style: const TextStyle(fontSize: 13.5, height: 1.3)),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            style: estiloDorado.copyWith(
              padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
              minimumSize: const WidgetStatePropertyAll(Size(0, 42)),
              textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
            ),
            onPressed: abierto ? () => widget.j.empezar(n) : null,
            icon: Icon(abierto ? Icons.play_arrow : Icons.lock),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(abierto ? 'Aceptar misión' : 'Completa la Misión ${n.numero - 1}'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final j = widget.j;
    return Material(
      type: MaterialType.transparency,
      child: DecoratedBox(
        decoration: fondoLogo,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: j.progreso,
            builder: (_, _) => Column(
              children: [
                Encabezado(j, 'Misiones', 'mundos'),
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, c) {
                      const margen = 12.0, sep = 10.0;
                      final acostado = c.maxWidth > c.maxHeight;
                      // El panel de la descripción es angosto: la cuadrícula se lleva casi todo.
                      final panel = acostado ? (c.maxWidth * .27).clamp(210.0, 330.0) : 0.0;
                      final cols = acostado || c.maxWidth >= 560 ? 4 : 2;
                      final grilla = GridView.builder(
                        padding: EdgeInsets.fromLTRB(margen, 2, acostado ? sep : margen, margen),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          childAspectRatio: 1.6, // Igual que las imágenes de las misiones.
                          crossAxisSpacing: sep,
                          mainAxisSpacing: sep,
                        ),
                        itemCount: niveles.length,
                        itemBuilder: (_, i) => _tarjeta(niveles[i]),
                      );
                      if (acostado) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: grilla),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(0, 2, margen, margen),
                              child: SizedBox(width: panel, child: _detalle(_sel)),
                            ),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          Expanded(child: grilla),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(margen, 0, margen, margen),
                            child: SizedBox(height: min(260, c.maxHeight * .36), child: _detalle(_sel)),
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
      ),
    );
  }
}
