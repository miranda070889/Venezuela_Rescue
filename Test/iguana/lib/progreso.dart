import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalogo.dart';
import 'mascotas.dart';
import 'superpoderes.dart';

/// Truco de pruebas: dejar presionado Confirmar en la tienda 5 s regala lo que se está viendo.
const modoPruebas = true;

/// Cambio de XP por mangos en la tienda.
const xpCanje = 100, mangosCanje = 10;

/// Algo que se compra con bombillos. Su efecto está en mundo.dart.
class Mejora {
  const Mejora(this.id, this.nombre, this.detalle, this.precio, this.icono);
  final String id, nombre, detalle;
  final int precio;
  final IconData icono;
}

const mejoras = [
  Mejora('iman', 'Imán de mangos', 'Recoges los mangos desde más lejos.', 8, Icons.travel_explore),
  Mejora('escudo', 'Escudo reforzado', 'Te cubre 4 segundos en vez de 3.', 12, Icons.shield),
  Mejora('rayo', 'Disparo veloz', 'Lanzas tu poder más seguido.', 15, Icons.bolt),
  Mejora('corazon', 'Corazón extra', 'Tienes 4 corazones en vez de 3.', 20, Icons.favorite),
];

/// Nombre del personaje: solo letras (y un espacio entre palabras), hasta 15.
const largoNombre = 15;
final _soloLetras = RegExp(r'^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+( [A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+)*$');
bool nombreValido(String n) => n.length <= largoNombre && _soloLetras.hasMatch(n);

/// Lo que se conserva entre partidas. Si no se puede guardar, el juego sigue igual.
class Progreso extends ChangeNotifier {
  int bombillos = 0, mangos = 0, xp = 0;
  bool musica = true;

  /// "No volver a mostrar" la introducción al abrir el juego.
  bool sinIntro = false;
  final compras = <String>{};

  /// Perfil: nombre del personaje y si es niño ('m') o niña ('f'); vacío = aún no lo escoge.
  String nombre = '', sexo = '';
  bool get nina => sexo == 'f';
  bool get conPerfil => nombre.isNotEmpty && sexo.isNotEmpty;

  /// Artículos de la tienda que ya son del jugador, y los que lleva puestos.
  final articulos = <String>{};
  Map<Ranura, String> puesto = {};

  /// La mascota que lo acompaña ('michu', 'tsunami', 'kody', 'drago', 'fenix') o vacío si va solo.
  /// Las compradas se guardan en [articulos] como 'pet_michu', 'pet_tsunami'.
  String mascota = '';
  bool tieneMascota(String id) => articulos.contains('pet_$id');

  /// El superpoder que lleva ('invisible', 'tormenta', 'iman', 'regenera', 'salto') o vacío.
  /// Los comprados se guardan en [articulos] como 'super_invisible', 'super_tormenta'...
  String superpoder = '';
  bool tieneSuper(String id) => articulos.contains('super_$id');

  /// Mundos completados: abren el siguiente y se pueden volver a jugar.
  final superados = <int>{};

  /// Mejor récord de cada mundo: más estrellas y, con las mismas estrellas, el menor tiempo.
  final records = <int, ({int estrellas, double tiempo})>{};

  /// Todos los créditos ganados desde el principio (aunque ya se hayan gastado).
  int creditosTotales = 0;
  SharedPreferences? _p;

  Future<void> cargar() async {
    try {
      final p = _p = await SharedPreferences.getInstance();
      bombillos = p.getInt('bombillos') ?? 0;
      mangos = p.getInt('mangos') ?? 0;
      xp = p.getInt('xp') ?? 0;
      musica = p.getBool('musica') ?? true;
      sinIntro = p.getBool('sinIntro') ?? false;
      nombre = p.getString('nombre') ?? '';
      sexo = p.getString('sexo') ?? '';
      compras.addAll(p.getStringList('compras') ?? const []);
      articulos.addAll(p.getStringList('articulos') ?? const []);
      mascota = p.getString('mascota') ?? '';
      if (!tieneMascota(mascota)) mascota = '';
      superpoder = p.getString('superpoder') ?? '';
      if (!tieneSuper(superpoder)) superpoder = '';
      // Antes el apagón era el mundo 1 y la inundación el 2; ahora la cueva va de primera.
      final corre = (p.getInt('orden') ?? 1) < 2 ? 1 : 0;
      superados.addAll((p.getStringList('superados') ?? const []).map((s) => int.parse(s) + corre));
      if (corre > 0) {
        await p.setStringList('superados', [for (final s in superados) '$s']);
        await p.setInt('orden', 2);
      }
      for (final r in p.getStringList('records') ?? const <String>[]) {
        final [m, e, t] = r.split(':');
        records[int.parse(m)] = (estrellas: int.parse(e), tiempo: double.parse(t));
      }
      // Quien ya jugaba antes de contarlos: lo que tiene más lo que gastó en la tienda.
      creditosTotales = p.getInt('creditosTotales') ?? bombillos + mejoras.where((m) => compras.contains(m.id)).fold(0, (s, m) => s + m.precio);
      for (final id in p.getStringList('puesto') ?? const <String>[]) {
        final a = articulo(id);
        if (a != null && a.para(nina)) puesto[a.ranura] = id;
      }
      // La vida extra ya no existe (siempre se empieza con 3): se devuelven sus bombillos.
      if (compras.remove('vida')) {
        bombillos += 6;
        await _guardar();
      }
    } catch (e) {
      debugPrint('Progreso: $e');
    }
    notifyListeners();
  }

  /// El mundo 1 siempre está abierto; los demás, al completar el anterior.
  bool abierto(int mundo) => mundo == 1 || superados.contains(mundo) || superados.contains(mundo - 1);

  void superar(int mundo, int xpGanado) {
    superados.add(mundo);
    xp += xpGanado;
    _guardar();
  }

  /// Guarda el resultado si mejora el récord del mundo. true = es un récord nuevo.
  bool registrar(int mundo, int estrellas, double tiempo) {
    final r = records[mundo];
    if (r != null && (estrellas < r.estrellas || (estrellas == r.estrellas && tiempo >= r.tiempo))) return false;
    records[mundo] = (estrellas: estrellas, tiempo: tiempo);
    _guardar();
    return true;
  }

  void sumar(int n) {
    bombillos += n;
    creditosTotales += n;
    _guardar();
  }

  /// XP ganada fuera de las misiones normales (el duelo en línea).
  void sumarXp(int n) {
    xp += n;
    _guardar();
  }

  void sumarMangos(int n) {
    mangos += n;
    _guardar();
  }

  bool canjearXp() {
    if (xp < xpCanje) return false;
    xp -= xpCanje;
    mangos += mangosCanje;
    _guardar();
    return true;
  }

  bool tiene(Articulo a) => a.precio == 0 || articulos.contains(a.id);

  /// Guarda el perfil. Al cambiar de niño a niña (o al revés) se quita lo que no es suyo;
  /// lo comprado sigue siendo del jugador. false = nombre o sexo no válidos.
  bool guardarPerfil(String n, String s) {
    final limpio = n.trim();
    if (!nombreValido(limpio) || (s != 'm' && s != 'f')) return false;
    nombre = limpio;
    sexo = s;
    puesto = {
      for (final MapEntry(key: r, value: id) in puesto.entries)
        if (articulo(id)?.para(nina) ?? false) r: id,
    };
    _guardar();
    return true;
  }

  /// Lo que tiene en [m].
  int saldo(Moneda m) => switch (m) {
    Moneda.mangos => mangos,
    Moneda.xp => xp,
    Moneda.creditos => bombillos,
  };

  /// Cobra [precio] en [m]. false = no alcanza.
  bool _pagar(int precio, Moneda m) {
    if (saldo(m) < precio) return false;
    switch (m) {
      case Moneda.mangos:
        mangos -= precio;
      case Moneda.xp:
        xp -= precio;
      case Moneda.creditos:
        bombillos -= precio;
    }
    return true;
  }

  /// Cuánto le falta para pagar [precio] en [m] (0 = le alcanza).
  int falta(int precio, Moneda m) => (precio - saldo(m)).clamp(0, precio);

  /// Compra el artículo si hace falta (con mangos, con XP si es especial o con créditos) y se
  /// lo pone. false = no alcanza.
  bool adquirir(Articulo a, {bool gratis = false}) {
    // El niño no usa cosas de niña, ni la niña de niño.
    if (!a.para(nina)) return false;
    if (!tiene(a)) {
      if (!gratis && !_pagar(a.precio, a.moneda)) return false;
      articulos.add(a.id);
    }
    puesto = ponerse(puesto, a);
    _guardar();
    return true;
  }

  /// Compra la mascota (con XP) si hace falta y la lleva de compañera. false = no alcanza la XP.
  bool adquirirMascota(Mascota m, {bool gratis = false}) {
    if (!tieneMascota(m.id)) {
      if (!gratis && !_pagar(m.precio, Moneda.xp)) return false;
      articulos.add('pet_${m.id}');
    }
    mascota = m.id;
    _guardar();
    return true;
  }

  /// Compra el superpoder (con créditos) si hace falta y lo lleva. false = no alcanzan.
  bool adquirirSuper(Superpoder s, {bool gratis = false}) {
    if (!tieneSuper(s.id)) {
      if (!gratis && !_pagar(s.precio, Moneda.creditos)) return false;
      articulos.add('super_${s.id}');
    }
    superpoder = s.id;
    _guardar();
    return true;
  }

  /// Deja de llevar el superpoder (sigue siendo suyo).
  void dejarSuper() {
    superpoder = '';
    _guardar();
  }

  /// La mascota se queda en casa.
  void dejarMascota() {
    mascota = '';
    _guardar();
  }

  void quitar(Articulo a) {
    puesto = {...puesto}..remove(a.ranura);
    _guardar();
  }

  bool comprar(Mejora m) {
    if (compras.contains(m.id) || bombillos < m.precio) return false;
    bombillos -= m.precio;
    compras.add(m.id);
    _guardar();
    return true;
  }

  void guardarSinIntro(bool v) {
    sinIntro = v;
    _guardar();
  }

  void guardarMusica(bool v) {
    musica = v;
    _guardar();
  }

  Future<void> _guardar() async {
    notifyListeners();
    try {
      await _p?.setInt('bombillos', bombillos);
      await _p?.setInt('mangos', mangos);
      await _p?.setInt('xp', xp);
      await _p?.setBool('musica', musica);
      await _p?.setBool('sinIntro', sinIntro);
      await _p?.setString('nombre', nombre);
      await _p?.setString('sexo', sexo);
      await _p?.setStringList('compras', [...compras]);
      await _p?.setStringList('articulos', [...articulos]);
      await _p?.setString('mascota', mascota);
      await _p?.setString('superpoder', superpoder);
      await _p?.setStringList('puesto', [...puesto.values]);
      await _p?.setStringList('superados', [for (final s in superados) '$s']);
      await _p?.setStringList('records', [for (final MapEntry(key: m, value: r) in records.entries) '$m:${r.estrellas}:${r.tiempo}']);
      await _p?.setInt('creditosTotales', creditosTotales);
    } catch (e) {
      debugPrint('Progreso: $e');
    }
  }
}
