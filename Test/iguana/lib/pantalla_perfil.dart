import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_cascos.dart' show cascosListos;
import 'arte_personajes.dart';
import 'catalogo.dart';
import 'fondo_selva.dart';
import 'main.dart';
import 'pantalla_menu.dart';
import 'progreso.dart';

/// Dibuja al personaje entero (o solo la cabeza) dentro del espacio que haya.
class PintaPersonaje extends CustomPainter {
  PintaPersonaje(this.atuendo, {this.cabeza = false}) : super(repaint: cascosListos);
  final Atuendo atuendo;
  final bool cabeza;

  @override
  void paint(Canvas canvas, Size size) {
    final zona = cabeza ? const Rect.fromLTRB(-44, -176, 52, -82) : const Rect.fromLTRB(-62, -184, 70, 14);
    final e = min(size.width / zona.width, size.height / zona.height);
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2, size.height / 2)
      ..scale(e)
      ..translate(-zona.center.dx, -zona.center.dy);
    dibujarHeroe(Pincel(canvas, 1), fase: .5, correr: 0, suelo: true, vy: 0, apunta: 0, t: .4, atuendo: atuendo);
  }

  @override
  bool shouldRepaint(PintaPersonaje o) => true;
}

/// Ficha del perfil en el menú: la cara del personaje y su nombre. Al tocarla se edita.
class FichaPerfil extends StatelessWidget {
  const FichaPerfil(this.j, {super.key});
  final JuegoIguanas j;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: j.progreso,
    builder: (_, _) {
      final p = j.progreso;
      return InkWell(
        key: const Key('ficha_perfil'),
        borderRadius: BorderRadius.circular(30),
        onTap: () => j.abrir('perfil'),
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 4, 14, 4),
          decoration: BoxDecoration(
            color: const Color(0x99060d12),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(0x55ffe08a)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(color: Color(0xff2c4a5e), shape: BoxShape.circle),
                child: ClipOval(child: CustomPaint(painter: PintaPersonaje(vestir(p.puesto, nina: p.nina), cabeza: true))),
              ),
              const SizedBox(width: 10),
              Text(
                p.nombre.isEmpty ? 'Crea tu personaje' : p.nombre,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: crema),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.edit, size: 18, color: Colors.white70),
            ],
          ),
        ),
      );
    },
  );
}

/// Perfil del jugador: chamo o chama, y el nombre de su personaje.
class PantallaPerfil extends StatefulWidget {
  const PantallaPerfil(this.j, {super.key});
  final JuegoIguanas j;
  @override
  State<PantallaPerfil> createState() => _PantallaPerfilState();
}

class _PantallaPerfilState extends State<PantallaPerfil> {
  Progreso get _p => widget.j.progreso;
  late final _nombre = TextEditingController(text: _p.nombre);
  late String _sexo = _p.sexo;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  String get _limpio => _nombre.text.trim();
  bool get _listo => _sexo.isNotEmpty && nombreValido(_limpio);

  void _guardar() {
    if (!_p.guardarPerfil(_limpio, _sexo)) return;
    widget.j.cerrar('perfil');
  }

  Widget _opcion(String s, String titulo) {
    final sel = _sexo == s;
    return GestureDetector(
      key: Key('sexo_$s'),
      onTap: () => setState(() => _sexo = s),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: sel ? const Color(0x4434607a) : const Color(0x66101c26),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: sel ? dorado : Colors.white24, width: sel ? 4 : 1.5),
          boxShadow: sel ? const [BoxShadow(color: Color(0x88ffc030), blurRadius: 16)] : null,
        ),
        child: Column(
          children: [
            Expanded(
              child: CustomPaint(
                size: Size.infinite,
                // Con lo que lleva puesto, si es suyo; si no, con su ropa de siempre.
                painter: PintaPersonaje(vestir(_p.puesto, nina: s == 'f')),
              ),
            ),
            const SizedBox(height: 4),
            // Su nombre debajo; mientras no lo escriba, el espacio queda reservado.
            Text(
              titulo.isEmpty ? ' ' : titulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: sel ? crema : Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formulario() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        '¿Cómo se llama tu personaje?',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: crema),
      ),
      const SizedBox(height: 8),
      TextField(
        key: const Key('nombre'),
        controller: _nombre,
        maxLength: largoNombre,
        textCapitalization: TextCapitalization.words,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        inputFormatters: [
          // Solo letras y espacios: nada de números ni símbolos.
          FilteringTextInputFormatter.allow(RegExp('[A-Za-zÁÉÍÓÚÜÑáéíóúüñ ]')),
          FilteringTextInputFormatter.deny(RegExp('^ ')),
          FilteringTextInputFormatter.deny(RegExp('  '), replacementString: ' '),
          LengthLimitingTextInputFormatter(largoNombre),
        ],
        decoration: InputDecoration(
          hintText: 'Escribe un nombre',
          helperText: 'Solo letras, hasta $largoNombre',
          filled: true,
          fillColor: const Color(0x66101c26),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: dorado, width: 2),
          ),
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _guardar(),
      ),
      const SizedBox(height: 10),
      if (_p.sexo.isNotEmpty && _sexo != _p.sexo)
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Lo que compraste sigue siendo tuyo, pero cada personaje usa solo su propia ropa.',
            style: TextStyle(fontSize: 13, color: Colors.white70),
          ),
        ),
      FilledButton.icon(
        key: const Key('guardar_perfil'),
        style: estiloDorado,
        onPressed: _listo ? _guardar : null,
        icon: const Icon(Icons.check),
        label: Text(_sexo.isEmpty ? 'Escoge tu personaje' : 'Listo'),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: FondoSelva(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
              child: Row(
                children: [
                  // La primera vez hay que crear el perfil: no se puede volver sin él.
                  if (_p.conPerfil)
                    IconButton(tooltip: 'Volver', onPressed: () => widget.j.cerrar('perfil'), icon: const Icon(Icons.arrow_back))
                  else
                    const SizedBox(width: 12),
                  const Text(
                    'Tu personaje',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: crema),
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (_, c) {
                  final ancho = c.maxWidth > c.maxHeight;
                  final opciones = Row(
                    children: [
                      Expanded(child: _opcion('m', _limpio)),
                      const SizedBox(width: 12),
                      Expanded(child: _opcion('f', _limpio)),
                    ],
                  );
                  final form = SingleChildScrollView(child: _formulario());
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: ancho
                        ? Row(
                            children: [
                              Expanded(flex: 55, child: opciones),
                              const SizedBox(width: 20),
                              Expanded(flex: 45, child: Center(child: form)),
                            ],
                          )
                        : Column(
                            children: [
                              Expanded(child: opciones),
                              const SizedBox(height: 14),
                              form,
                            ],
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
