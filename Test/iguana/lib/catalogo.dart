import 'arte_atuendo.dart';
import 'arte_personajes.dart' show Pincelito;
import 'poderes.dart';

/// Lo que se vende en la tienda. Para agregar algo basta con sumarlo a [catalogo].

enum Seccion { ropa, accesorios, power }

/// Parte del personaje que ocupa un artículo. Se visten en este orden.
enum Ranura { traje, camisa, pantalon, cabeza, cuello, bolso, pies, poder }

class Articulo {
  Articulo(this.id, this.nombre, this.grupo, this.ranura, this.precio, this.vestir, {this.premium = false, this.sexo = 'm'}) : poder = null;
  Articulo.poder(Poder p)
    : id = p.id,
      nombre = p.nombre,
      grupo = const ['Rayo', 'Fuego', 'Agua', 'Tierra'][p.elemento.index],
      ranura = Ranura.poder,
      precio = p.precio,
      premium = p.premium,
      vestir = ((a) => a.elemento = p.elemento),
      sexo = '',
      poder = p;
  final String id, nombre, grupo;
  final Ranura ranura;

  /// Mangos que cuesta; 0 = ya lo tiene.
  final int precio;

  /// Más adelante solo se conseguirá viendo videos; por ahora también con mangos.
  final bool premium;
  final void Function(Atuendo) vestir;
  final Poder? poder;

  /// De quién es: 'm' niño, 'f' niña, '' de los dos (los poderes).
  final String sexo;

  /// Lo puede usar el personaje: el niño no usa cosas de niña, ni la niña de niño.
  bool para(bool nina) => sexo.isEmpty || sexo == (nina ? 'f' : 'm');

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

// ---------------------------------------------------------------- Niña

const _piel = 0xf4cfae;

Articulo _vestido(String id, String n, int precio, int tela, int adorno, String corte, {bool premium = false, String? cabeza, int k1 = 0, int k2 = 0}) => Articulo(
  id, n, 'Vestidos', Ranura.traje, precio,
  (a) {
    a
      ..torso = 'vestido'
      ..tela = tela
      ..adorno = adorno
      ..cinto = adorno
      ..ruedo = adorno
      ..falda = tela
      ..faldaCorte = corte;
    if (cabeza != null) _cabeza(a, cabeza, k1, k2);
  },
  premium: premium,
  sexo: 'f',
);

/// Uniforme de niña: como el del niño, pero con falda.
Articulo _uniformeF(String id, String n, int precio, void Function(Atuendo) base, int falda, {String corte = 'pliegues', bool botas = false}) => Articulo(
  id, n, 'Uniformes', Ranura.traje, precio,
  (a) {
    base(a);
    a
      ..falda = falda
      ..faldaCorte = corte
      ..ruedo = Pincelito.oscuro(falda, .7)
      ..pantalon = _piel
      ..corte = 'piel'
      ..bota = botas
      ..baleta = !botas;
  },
  sexo: 'f',
);

Articulo _blusa(String id, String n, int precio, int tela, int adorno, String estampa) => Articulo(
  id, n, 'Blusas', Ranura.camisa, precio,
  (a) => a
    ..torso = 'camisa'
    ..estampa = estampa
    ..tela = tela
    ..adorno = adorno,
  sexo: 'f',
);

Articulo _falda(String id, String n, int precio, int col, String corte, int ruedo) => Articulo(
  id, n, 'Faldas', Ranura.pantalon, precio,
  (a) => a
    ..falda = col
    ..faldaCorte = corte
    ..ruedo = ruedo,
  sexo: 'f',
);

Articulo _adorno(String id, String n, String grupo, int precio, String tipo, int k1, int k2, {bool premium = false}) =>
    Articulo(id, n, grupo, Ranura.cabeza, precio, (a) => _cabeza(a, tipo, k1, k2), premium: premium, sexo: 'f');

Articulo _cartera(String id, String n, int precio, String tipo, int col, {bool premium = false}) => Articulo(
  id, n, 'Carteras', Ranura.bolso, precio,
  (a) => a
    ..bolso = tipo
    ..bolsoCol = col,
  premium: premium,
  sexo: 'f',
);

Articulo _collar(String id, String n, int precio, String tipo, int col, [int dije = 0xff3a6a]) => Articulo(
  id, n, 'Collares y bufandas', Ranura.cuello, precio,
  (a) => a
    ..bufanda = null
    ..collar = col
    ..collarTipo = tipo
    ..collarDije = dije,
  sexo: 'f',
);

Articulo _zapatoF(String id, String n, int precio, int col, bool bota, {bool premium = false}) => Articulo(
  id, n, 'Zapatos y botas', Ranura.pies, precio,
  (a) => a
    ..zapato = col
    ..bota = bota
    ..baleta = !bota,
  premium: premium,
  sexo: 'f',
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

  // ---------------- Ropa de niña
  Articulo('original_f', 'Vestido rosado', 'Clásico', Ranura.traje, 0, (_) {}, sexo: 'f'),
  _vestido('ves_amarillo', 'Vestido amarillo', 25, 0xffc830, 0xffffff, 'vuelo'),
  _vestido('ves_flores', 'Vestido de flores', 30, 0x38b8a8, 0xff7ab4, 'flores'),
  _vestido('ves_tricolor', 'Vestido tricolor', 35, 0xffcf20, 0xffffff, 'tricolor'),
  _vestido('ves_vinotinto', 'Vestido vinotinto', 30, 0x8a1538, 0xffd24a, 'pliegues'),
  _vestido('ves_bailarina', 'Bailarina', 60, 0xffa8d0, 0xffffff, 'tutu', cabeza: 'cintillo', k1: 0xff5a9a, k2: 0xffffff),
  _vestido('ves_princesa', 'Princesa', 150, 0xb070ff, 0xfff0a0, 'princesa', premium: true, cabeza: 'corona', k1: 0xffc830, k2: 0xff3a7a),
  _vestido('ves_hada', 'Hada azul', 140, 0x58b8f0, 0xffffff, 'princesa', premium: true, cabeza: 'corona', k1: 0xd8dde8, k2: 0x58c8ff),
  _uniformeF('policia_f', 'Policía', 45, (a) => _cabeza(_traje(a, 'policia', 0x2c4a80, 0xffd24a, _piel), 'policia', 0x24406e), 0x1c2c50, botas: true),
  _uniformeF('bombera', 'Bombera', 50, (a) => _cabeza(_traje(a, 'bombero', 0xc8962e, 0xd8e020, _piel), 'bombero', 0xd8281e), 0xb8862a, botas: true),
  _uniformeF(
    'doctora', 'Doctora', 45,
    (a) => _cabeza(_traje(a, 'doctor', 0xf4f6fa, 0x58c0c8, _piel, cinto: 0xe0e6ee)..zapato = 0xf0f2f6, 'cirujano', 0x58c0c8, 0x8ce0e0),
    0x48a8b0,
    corte: 'vuelo',
  ),
  _uniformeF(
    'estudiante_f', 'Estudiante', 30,
    (a) => _cabeza(
      _traje(a, 'estudiante', 0xf6f8fc, 0xffffff, _piel)
        ..mangaLarga = false
        ..zapato = 0x22242c
        ..bolso = 'morral'
        ..bolsoCol = 0xff5a9a,
      'lazo', 0x24345c, 0xffffff,
    ),
    0x24345c,
  ),
  _blusa('blu_rosa', 'Blusa rosada', 15, 0xff8ac0, 0xffffff, ''),
  _blusa('blu_flores', 'Blusa de flores', 20, 0xfff4f8, 0xff5a9a, 'flores'),
  _blusa('blu_rayas', 'Blusa marinera', 15, 0xf4f4f0, 0xff5a7a, 'rayas'),
  _blusa('blu_tricolor', 'Blusa tricolor', 25, 0xffcf20, 0xffffff, 'tricolor'),
  _falda('fal_jean', 'Falda de jean', 12, 0x4a72c0, 'jean', 0x3a5aa0),
  _falda('fal_roja', 'Falda roja', 12, 0xd8283a, 'pliegues', 0xffffff),
  _falda('fal_cuadros', 'Falda de cuadros', 15, 0x2c58a8, 'cuadros', 0xffd24a),
  _falda('fal_tutu', 'Tutú lila', 20, 0xc8a0ff, 'tutu', 0xffffff),

  // ---------------- Accesorios de niña
  _adorno('lazo_rojo', 'Lazo rojo', 'Lazos y cintillos', 10, 'lazo', 0xe0242c, 0xffffff),
  _adorno('lazo_amarillo', 'Lazo amarillo', 'Lazos y cintillos', 10, 'lazo', 0xffc020, 0xffffff),
  _adorno('lazo_azul', 'Lazo azul', 'Lazos y cintillos', 10, 'lazo', 0x2c70e0, 0xffffff),
  _adorno('cintillo_rosa', 'Cintillo rosado', 'Lazos y cintillos', 12, 'cintillo', 0xff5a9a, 0xffffff),
  _adorno('cintillo_azul', 'Cintillo azul', 'Lazos y cintillos', 12, 'cintillo', 0x3a8ae0, 0xffd24a),
  _adorno('flor_roja', 'Flor de cayena', 'Lazos y cintillos', 15, 'flor', 0xe8283a, 0xffd24a),
  _adorno('flor_lila', 'Flor lila', 'Lazos y cintillos', 15, 'flor', 0xb070ff, 0xffffff),
  _adorno('pelo_suelto', 'Pelo suelto', 'Lazos y cintillos', 5, 'melena', 0, 0),
  _adorno('pamela', 'Sombrero de playa', 'Coronas y sombreros', 30, 'pamela', 0xf4e2b0, 0xff5a9a),
  _adorno('corona', 'Corona dorada', 'Coronas y sombreros', 110, 'corona', 0xffc830, 0xff3a7a, premium: true),
  _adorno('corona_plata', 'Corona de plata', 'Coronas y sombreros', 100, 'corona', 0xd8dde8, 0x58c8ff, premium: true),
  _cartera('car_rosa', 'Cartera rosada', 20, 'cartera', 0xff5a9a),
  _cartera('car_roja', 'Cartera roja', 20, 'cartera', 0xd82838),
  _cartera('car_corazon', 'Cartera corazón', 30, 'corazon', 0xff3a6a),
  _cartera('car_dorada', 'Cartera dorada', 120, 'dorada', 0xe8b030, premium: true),
  _cartera('mochila_rosa', 'Mochila rosada', 20, 'morral', 0xff7ab4),
  _collar('col_perlas', 'Collar de perlas', 15, 'perlas', 0xfaf6ee),
  _collar('col_corazon', 'Collar de corazón', 20, 'corazon', 0xffd24a),
  Articulo(
    'buf_rosa', 'Bufanda rosada', 'Collares y bufandas', Ranura.cuello, 8,
    (a) => a
      ..bufanda = 0xff7ab4
      ..bufanda2 = 0xe0508a,
    sexo: 'f',
  ),
  _zapatoF('bal_rojas', 'Baletas rojas', 10, 0xd8283a, false),
  _zapatoF('bal_blancas', 'Baletas blancas', 10, 0xf4f2ee, false),
  _zapatoF('bal_doradas', 'Baletas doradas', 90, 0xe8b030, false, premium: true),
  _zapatoF('bot_blancas', 'Botas blancas', 18, 0xf4f2ee, true),
  _zapatoF('bot_rosadas', 'Botas rosadas', 18, 0xff5a9a, true),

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

/// La ropa puesta sobre la de siempre del niño o de la niña. Lo que no es suyo se ignora.
Atuendo vestir(Map<Ranura, String> puesto, {bool nina = false}) {
  final a = nina ? Atuendo.nina() : Atuendo();
  for (final r in Ranura.values) {
    final art = articulo(puesto[r]);
    if (art != null && art.para(nina)) art.vestir(a);
  }
  return a;
}
