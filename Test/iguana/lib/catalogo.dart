import 'arte_atuendo.dart';
import 'arte_personajes.dart' show Pincelito;
import 'poderes.dart';

/// Lo que se vende en la tienda. Para agregar algo basta con sumarlo a [catalogo].

enum Seccion { ropa, accesorios, power }

/// Parte del personaje que ocupa un artículo. Se visten en este orden.
enum Ranura { traje, camisa, pantalon, cabeza, cuello, bolso, pies, poder }

class Articulo {
  Articulo(this.id, this.nombre, this.grupo, this.ranura, this.precio, this.vestir, {this.premium = false}) : poder = null;
  Articulo.poder(Poder p)
    : id = p.id,
      nombre = p.nombre,
      grupo = const ['Rayo', 'Fuego', 'Agua', 'Tierra'][p.elemento.index],
      ranura = Ranura.poder,
      precio = p.precio,
      premium = p.premium,
      vestir = ((a) => a.elemento = p.elemento),
      poder = p;
  final String id, nombre, grupo;
  final Ranura ranura;

  /// Mangos que cuesta; 0 = ya lo tiene.
  final int precio;

  /// Más adelante solo se conseguirá viendo videos; por ahora también con mangos.
  final bool premium;
  final void Function(Atuendo) vestir;
  final Poder? poder;

  Seccion get seccion => switch (ranura) {
    Ranura.traje || Ranura.camisa || Ranura.pantalon => Seccion.ropa,
    Ranura.poder => Seccion.power,
    _ => Seccion.accesorios,
  };
}

/// Quita todo lo de la ropa original que no va con un traje completo.
Atuendo _traje(Atuendo a, String torso, int tela, int adorno, int pantalon, {String corte = 'liso', int cinto = 0x1c1c22}) => a
  ..torso = torso
  ..tela = tela
  ..adorno = adorno
  ..pantalon = pantalon
  ..corte = corte
  ..cinto = cinto
  ..mangaLarga = true
  ..bufanda = null
  ..zapato = 0x22242c
  ..bota = true;

void _cabeza(Atuendo a, String tipo, int k1, [int k2 = 0xffd24a]) => a
  ..cabeza = tipo
  ..cabezaCol = k1
  ..cabezaCol2 = k2;

Articulo _camisa(String id, String n, int precio, int tela, int adorno, String estampa) => Articulo(
  id, n, 'Camisas', Ranura.camisa, precio,
  (a) => a
    ..torso = 'camisa'
    ..estampa = estampa
    ..tela = tela
    ..adorno = adorno,
);

Articulo _pantalon(String id, String n, int precio, int col, String corte) => Articulo(
  id, n, 'Pantalones', Ranura.pantalon, precio,
  (a) => a
    ..pantalon = col
    ..corte = corte,
);

Articulo _gorro(String id, String n, String grupo, int precio, String tipo, int k1, [int k2 = 0xffd24a, bool premium = false]) =>
    Articulo(id, n, grupo, Ranura.cabeza, precio, (a) => _cabeza(a, tipo, k1, k2), premium: premium);

Articulo _bolso(String id, String n, int precio, String tipo, int col, {bool premium = false}) => Articulo(
  id, n, 'Bolsos', Ranura.bolso, precio,
  (a) => a
    ..bolso = tipo
    ..bolsoCol = col,
  premium: premium,
);

Articulo _calzado(String id, String n, int precio, int col, bool bota, {bool premium = false}) => Articulo(
  id, n, 'Zapatos y botas', Ranura.pies, precio,
  (a) => a
    ..zapato = col
    ..bota = bota,
  premium: premium,
);

Articulo _bufanda(String id, String n, int precio, int k1, int k2) => Articulo(
  id, n, 'Bufandas', Ranura.cuello, precio,
  (a) => a
    ..bufanda = k1
    ..bufanda2 = k2,
);

Articulo _bata(String id, String n, int precio, int tela, int adorno, {bool premium = false}) => Articulo(
  id, n, 'Batas largas', Ranura.traje, precio,
  (a) => _cabeza(_traje(a, 'bata', tela, adorno, 0x2c2c34, cinto: adorno)..mangaAncha = true, 'cinta', adorno, 0xc8ccd4),
  premium: premium,
);

Articulo _samurai(String id, String n, int precio, int tela, int adorno, int pantalon) => Articulo(
  id, n, 'Samuráis', Ranura.traje, precio,
  (a) => _cabeza(
    _traje(a, 'samurai', tela, adorno, pantalon, cinto: adorno)..hombrera = tela,
    'kabuto', tela, adorno,
  ),
  premium: true,
);

Articulo _armadura(String id, String n, int precio, int tela, int adorno, int capa) => Articulo(
  id, n, 'Armaduras', Ranura.traje, precio,
  (a) => _cabeza(
    _traje(a, 'armadura', tela, adorno, Pincelito.oscuro(tela, .7), corte: 'armadura')
      ..hombrera = aclarar(tela, .2)
      ..capa = capa
      ..zapato = tela,
    'caballero', tela, capa,
  ),
  premium: true,
);

final catalogo = <Articulo>[
  // ---------------- Ropa
  Articulo('original', 'Ropa original', 'Clásico', Ranura.traje, 0, (_) {}),
  Articulo('policia', 'Policía', 'Uniformes', Ranura.traje, 45,
      (a) => _cabeza(_traje(a, 'policia', 0x2c4a80, 0xffd24a, 0x1c2c50), 'policia', 0x24406e)),
  Articulo('bombero', 'Bombero', 'Uniformes', Ranura.traje, 50,
      (a) => _cabeza(_traje(a, 'bombero', 0xc8962e, 0xd8e020, 0xb8862a, corte: 'reflectivo'), 'bombero', 0xd8281e)),
  Articulo('militar', 'Militar', 'Uniformes', Ranura.traje, 50,
      (a) => _cabeza(_traje(a, 'camisa', 0x64763a, 0x2c3818, 0x5c6c34, corte: 'camo', cinto: 0x2c2418)..estampa = 'camo', 'militar', 0x5c6c34)),
  Articulo('electricista', 'Electricista', 'Uniformes', Ranura.traje, 40,
      (a) => _cabeza(_traje(a, 'electricista', 0x3868b0, 0xff8a1e, 0x34589a, corte: 'reflectivo')..zapato = 0x8a5a2c, 'casco', 0xffd020)),
  Articulo('doctor', 'Doctor', 'Uniformes', Ranura.traje, 45,
      (a) => _cabeza(
            _traje(a, 'doctor', 0xf4f6fa, 0x58c0c8, 0x48a8b0, cinto: 0xe0e6ee)
              ..zapato = 0xf0f2f6
              ..bota = false,
            'cirujano', 0x58c0c8, 0x8ce0e0)),
  Articulo('estudiante', 'Estudiante', 'Uniformes', Ranura.traje, 30,
      (a) => _cabeza(
            _traje(a, 'estudiante', 0x8cc4f0, 0xffffff, 0x24345c)
              ..mangaLarga = false
              ..bota = false
              ..bolso = 'morral'
              ..bolsoCol = 0xd83a34,
            'pelo', 0)),
  _camisa('cam_vinotinto', 'Vinotinto', 15, 0x8a1538, 0xf6f4ee, 'vinotinto'),
  _camisa('cam_playera', 'Playera', 20, 0x18a08c, 0xff6a8a, 'flores'),
  _camisa('cam_rayas', 'Marinera', 15, 0xf4f4f0, 0x2c50a8, 'rayas'),
  _camisa('cam_tricolor', 'Tricolor', 25, 0xffcf20, 0xffffff, 'tricolor'),
  _pantalon('pan_negro', 'Pantalón negro', 12, 0x30323c, 'liso'),
  _pantalon('pan_deporte', 'Deportivo rojo', 15, 0xc8283a, 'raya'),
  _pantalon('pan_camo', 'Camuflado', 18, 0x64763a, 'camo'),
  _pantalon('pan_corto', 'Bermudas', 12, 0xe8b850, 'corto'),
  _bata('bata_roja', 'Nube roja', 120, 0x24222c, 0xd8242c, premium: true),
  _bata('bata_blanca', 'Nube dorada', 90, 0xf0ece4, 0xe0a020),
  _bata('bata_luna', 'Noche azul', 90, 0x243c88, 0x70c8ff),
  _samurai('sam_rojo', 'Samurái rojo', 160, 0xa81c24, 0xffd24a, 0x2c2430),
  _samurai('sam_sombra', 'Samurái sombra', 180, 0x2c2c3c, 0xb070ff, 0x241c34),
  _armadura('arm_plata', 'Caballero de plata', 170, 0xa8b4c4, 0x2c60c0, 0xd8242c),
  _armadura('arm_oro', 'Guerrero dorado', 220, 0xe8b030, 0xb01c2c, 0x7a1cb0),

  // ---------------- Accesorios
  _gorro('gor_azul', 'Gorra azul', 'Gorras y sombreros', 10, 'gorra', 0x1c58b8, 0xffffff),
  _gorro('gor_verde', 'Gorra verde', 'Gorras y sombreros', 10, 'gorra', 0x2c8c3c),
  _gorro('gor_tricolor', 'Gorra tricolor', 'Gorras y sombreros', 20, 'tricolor', 0),
  _gorro('llanero', 'Sombrero llanero', 'Gorras y sombreros', 30, 'llanero', 0xd8b070, 0x5a2c18),
  _gorro('kasa', 'Sombrero de paja', 'Gorras y sombreros', 30, 'kasa', 0xe0c070, 0xc8283a),
  _gorro('cinta', 'Cinta ninja', 'Gorras y sombreros', 15, 'cinta', 0x2858c8, 0xc8ccd4),
  _gorro('cas_obra', 'Casco de obra', 'Cascos y turbantes', 20, 'casco', 0xffd020),
  _gorro('cas_rojo', 'Casco de bombero', 'Cascos y turbantes', 25, 'bombero', 0xd8281e),
  _gorro('cas_vikingo', 'Casco vikingo', 'Cascos y turbantes', 110, 'vikingo', 0x98a4b4, 0xc89030, true),
  _gorro('tur_blanco', 'Turbante blanco', 'Cascos y turbantes', 25, 'turbante', 0xf0ece0, 0xd8202c),
  _gorro('tur_real', 'Turbante real', 'Cascos y turbantes', 100, 'turbante', 0x6a2cb0, 0x30e0c0, true),
  _bolso('bol_morral', 'Morral verde', 20, 'morral', 0x3c9c50),
  _bolso('bol_tejido', 'Bolso tejido', 25, 'tejido', 0xc8285a),
  _bolso('bol_cohete', 'Mochila cohete', 150, 'cohete', 0xe23a34, premium: true),
  _calzado('zap_azul', 'Zapatos azules', 10, 0x2c6ce0, false),
  _calzado('zap_verde', 'Zapatos verdes', 10, 0x38b048, false),
  _calzado('bot_negra', 'Botas negras', 18, 0x2a2c34, true),
  _calzado('bot_agua', 'Botas de lluvia', 18, 0xffc820, true),
  _calzado('bot_oro', 'Botas doradas', 90, 0xe0a828, true, premium: true),
  _bufanda('buf_azul', 'Bufanda azul', 8, 0x2c70e0, 0x1c4ca8),
  _bufanda('buf_verde', 'Bufanda verde', 8, 0x38b048, 0x247a34),
  _bufanda('buf_morada', 'Bufanda morada', 8, 0x9040d0, 0x6028a0),
  _bufanda('buf_dorada', 'Bufanda amarilla', 8, 0xffc820, 0xd89a10),
  _bufanda('buf_tricolor', 'Bufanda tricolor', 15, 0xffcf20, 0x1c3fa8),

  // ---------------- Power
  for (final p in poderes) Articulo.poder(p),
];

Articulo? articulo(String? id) => catalogo.where((a) => a.id == id).firstOrNull;

/// Cómo queda lo puesto al ponerse [a]: un traje completo sustituye camisa y pantalón, y al revés.
Map<Ranura, String> ponerse(Map<Ranura, String> puesto, Articulo a) {
  final m = {...puesto};
  if (a.ranura == Ranura.traje) {
    m
      ..remove(Ranura.camisa)
      ..remove(Ranura.pantalon);
  } else if (a.ranura == Ranura.camisa || a.ranura == Ranura.pantalon) {
    m.remove(Ranura.traje);
  }
  // Lo que no cuesta nada es lo original: basta con quitar lo que haya.
  a.precio == 0 ? m.remove(a.ranura) : m[a.ranura] = a.id;
  return m;
}

/// Está puesto: por escogido o por ser lo original.
bool llevaPuesto(Map<Ranura, String> puesto, Articulo a) {
  if (a.precio > 0) return puesto[a.ranura] == a.id;
  if (a.ranura == Ranura.traje) return ![Ranura.traje, Ranura.camisa, Ranura.pantalon].any(puesto.containsKey);
  return !puesto.containsKey(a.ranura);
}

Atuendo vestir(Map<Ranura, String> puesto) {
  final a = Atuendo();
  for (final r in Ranura.values) {
    articulo(puesto[r])?.vestir(a);
  }
  return a;
}
