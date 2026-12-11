import 'dart:math';

import 'package:flutter/material.dart';

import 'arte_base.dart';
import 'arte_personajes.dart';
import 'main.dart';
import 'mundo.dart';
import 'pantalla_perfil.dart';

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

/// Mangos y XP acumulados por el jugador.
class Acumulado extends StatelessWidget {
  const Acumulado(this.j, {super.key});
  final JuegoIguanas j;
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
      content: SingleChildScrollView(child: Text(ayuda, style: const TextStyle(height: 1.5))),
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
          Acumulado(j),
          const SizedBox(height: 14),
          _boton(Icons.public, 'Mundos', () => j.abrir('mundos')),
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

/// Escoger el mundo: la cuadrícula ocupa toda la pantalla y el escogido muestra su misión.
class PantallaMundos extends StatefulWidget {
  const PantallaMundos(this.j, {super.key});
  final JuegoIguanas j;
  @override
  State<PantallaMundos> createState() => _PantallaMundosState();
}

class _PantallaMundosState extends State<PantallaMundos> {
  Nivel _sel = niveles.first;

  Widget _tarjeta(Nivel n) {
    final p = widget.j.progreso, abierto = p.abierto(n.numero), sel = n == _sel;
    return GestureDetector(
      onTap: () => setState(() => _sel = n),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        clipBehavior: Clip.antiAlias,
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sel ? dorado : Colors.white24, width: sel ? 4 : 1.5),
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: sel ? const [BoxShadow(color: Color(0x88ffc030), blurRadius: 16)] : null,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/menu/mundo${n.numero}.webp', fit: BoxFit.cover),
            if (!abierto) const ColoredBox(color: Color(0xb0081018)),
            if (!abierto)
              const Align(
                alignment: Alignment(0, -.5),
                child: Icon(Icons.lock, size: 46, color: Colors.white),
              ),
            if (p.superados.contains(n.numero)) const Positioned(top: 8, right: 8, child: Icon(Icons.check_circle, color: Color(0xff7ad860), size: 28)),
            // Nombre y, en el escogido, la misión: encima de la imagen, sin tapar los demás mundos.
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(14, sel ? 30 : 18, 14, 10),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xa0000000), Color(0xd0000000)],
                    stops: [0, .3, 1],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Mundo ${n.numero} · ${n.nombre}',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: sel ? crema : Colors.white),
                      ),
                    ),
                    if (sel) ...[
                      Text(
                        n.mision,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, height: 1.25, shadows: [Shadow(blurRadius: 4)]),
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        child: FilledButton.icon(
                          style: estiloDorado.copyWith(
                            padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 18, vertical: 8)),
                            minimumSize: const WidgetStatePropertyAll(Size(0, 42)),
                            textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                          ),
                          onPressed: abierto ? () => widget.j.empezar(n) : null,
                          icon: Icon(abierto ? Icons.play_arrow : Icons.lock),
                          label: Text(abierto ? 'Aceptar misión' : 'Completa el Mundo ${n.numero - 1}'),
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
                Encabezado(j, 'Mundos', 'mundos'),
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, c) {
                      // Las tarjetas llenan la pantalla; si algún día no caben, se desliza.
                      const margen = 16.0, sep = 14.0;
                      if (c.maxWidth > c.maxHeight) {
                        // Acostado: una fila que ocupa todo el alto y se desliza hacia los lados.
                        final justo = (c.maxWidth - margen * 2 - sep * (niveles.length - 1)) / niveles.length;
                        // Si no caben todas, se asoma la siguiente para que se note que hay más.
                        final ancho = justo >= 225 ? justo : max(225.0, c.maxWidth / 3.4);
                        return ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(margen, 2, margen, 12),
                          itemCount: niveles.length,
                          separatorBuilder: (_, _) => const SizedBox(width: sep),
                          itemBuilder: (_, i) => SizedBox(width: ancho, child: _tarjeta(niveles[i])),
                        );
                      }
                      final cols = (c.maxWidth / 250).floor().clamp(1, min(3, niveles.length)).toInt(), filas = (niveles.length / cols).ceil();
                      final alto = (c.maxHeight - 14 - sep * (filas - 1)) / filas;
                      return GridView(
                        padding: const EdgeInsets.fromLTRB(margen, 2, margen, 12),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          mainAxisExtent: max(230, alto),
                          crossAxisSpacing: sep,
                          mainAxisSpacing: sep,
                        ),
                        children: [for (final n in niveles) _tarjeta(n)],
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
