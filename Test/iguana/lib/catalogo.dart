import 'arte_armas.dart';
import 'arte_atuendo.dart';
import 'arte_personajes.dart' show Pincelito;
import 'arte_rostro.dart';
import 'poderes.dart';

/// Lo que se vende en la tienda. Para agregar algo basta con sumarlo a [catalogo].

enum Seccion { ropa, rostro, accesorios, armas, power }

/// Parte del personaje que ocupa un artículo. Se visten en este orden.
enum Ranura { traje, camisa, pantalon, cabeza, cuello, bolso, pies, arma, poder, peinado, peloColor, ojos, ojoColor, nariz, boca }

/// Con qué se paga en la tienda: mangos (lo sencillo), XP (lo especial) o créditos (los que
/// se ganan cumpliendo objetivos: los superpoderes y la Supernova).
enum Moneda { mangos, xp, creditos }

class Articulo {
  Articulo(this.id, this.nombre, this.grupo, this.ranura, this.precio, this.vestir, {this.premium = false, this.sexo = 'm'}) : poder = null, arma = null;
  Articulo.arma(Arma w)
    : id = w.id.isEmpty ? 'arma_clasica' : 'arma_${w.id}',
      nombre = w.nombre,
      grupo = 'Armas para lanzar tus poderes',
      ranura = Ranura.arma,
      precio = w.precio,
      premium = w.premium,
      vestir = ((a) => a.arma = w.id),
      sexo = '',
      poder = null,
      arma = w;
  Articulo.poder(Poder p)
    : id = p.id,
      nombre = p.nombre,
      grupo = const ['Rayo', 'Fuego', 'Agua', 'Tierra'][p.elemento.index],
      ranura = Ranura.poder,
      precio = p.precio,
      premium = p.premium,
      vestir = ((a) => a.elemento = p.elemento),
      sexo = '',
      poder = p,
      arma = null;
  final String id, nombre, grupo;
  final Ranura ranura;

  /// Lo que cuesta, en su [moneda]; 0 = ya lo tiene.
  final int precio;

  /// Lo especial: por ahora se compra con XP, para ganárselo jugando.
  final bool premium;

  /// Se paga con XP: lo premium y los poderes (salvo los que van con créditos). Lo demás, con
  /// mangos.
  bool get conXp => !conCreditos && (premium || ranura == Ranura.poder);
  bool get conCreditos => poder?.creditos ?? false;
  Moneda get moneda => conCreditos ? Moneda.creditos : conXp ? Moneda.xp : Moneda.mangos;
  final void Function(Atuendo) vestir;
  final Poder? poder;
  final Arma? arma;

  /// De quién es: 'm' niño, 'f' niña, '' de los dos (los poderes).
  final String sexo;

  /// Lo puede usar el personaje: el niño no usa cosas de niña, ni la niña de niño.
  bool para(bool nina) => sexo.isEmpty || sexo == (nina ? 'f' : 'm');

  Seccion get seccion => switch (ranura) {
    Ranura.traje || Ranura.camisa || Ranura.pantalon => Seccion.ropa,
    Ranura.poder => Seccion.power,
    Ranura.arma => Seccion.armas,
    Ranura.peinado || Ranura.peloColor || Ranura.ojos || Ranura.ojoColor || Ranura.nariz || Ranura.boca => Seccion.rostro,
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
  ..bota = true
  ..botaLuz = false
  ..guante = null
  ..brazal = null;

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

Articulo _bolso(String id, String n, int precio, String tipo, int col, {bool premium = false, String sexo = 'm'}) => Articulo(
  id, n, 'Bolsos', Ranura.bolso, precio,
  (a) => a
    ..bolso = tipo
    ..bolsoCol = col,
  premium: premium,
  sexo: sexo,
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
      ..faldaCorte = corte
      // Con vestido van las piernas al aire y baletas.
      ..pantalon = _piel
      ..corte = 'piel'
      ..mangaLarga = false
      ..baleta = true
      ..bota = false
      ..botaLuz = false
      ..zapato = 0xff4a8a
      ..guante = null
      ..brazal = null;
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
    ..ruedo = ruedo
    ..pantalon = _piel
    ..corte = 'piel',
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
  Articulo('original', 'Explorador', 'Clásico', Ranura.traje, 0, (_) {}),
  // La ropa de antes del explorador: suéter del rayo, jean y zapatos rojos.
  Articulo('sueter_rayo', 'Suéter del rayo', 'Clásico', Ranura.traje, 55,
      (a) => a
        ..torso = 'sueter'
        ..tela = 0x2f7fe0
        ..adorno = 0xf6f4ee
        ..cinto = 0x5a3a20
        ..mangaLarga = false
        ..pantalon = 0x3f68b8
        ..corte = 'jean'
        ..zapato = 0xe23a34
        ..bota = false
        ..guante = null
        ..bufanda = 0xe8343a
        ..bufanda2 = 0xb8242c),
  Articulo('policia', 'Policía', 'Uniformes', Ranura.traje, 210,
      (a) => _cabeza(_traje(a, 'policia', 0x2c4a80, 0xffd24a, 0x1c2c50), 'policia', 0x24406e)),
  Articulo('bombero', 'Bombero', 'Uniformes', Ranura.traje, 220,
      (a) => _cabeza(_traje(a, 'bombero', 0xc8962e, 0xd8e020, 0xb8862a, corte: 'reflectivo'), 'bombero', 0xd8281e)),
  Articulo('militar', 'Militar', 'Uniformes', Ranura.traje, 220,
      (a) => _cabeza(_traje(a, 'camisa', 0x64763a, 0x2c3818, 0x5c6c34, corte: 'camo', cinto: 0x2c2418)..estampa = 'camo', 'militar', 0x5c6c34)),
  Articulo('electricista', 'Electricista', 'Uniformes', Ranura.traje, 200,
      (a) => _cabeza(_traje(a, 'electricista', 0x3868b0, 0xff8a1e, 0x34589a, corte: 'reflectivo')..zapato = 0x8a5a2c, 'casco', 0xffd020)),
  Articulo('doctor', 'Doctor', 'Uniformes', Ranura.traje, 210,
      (a) => _cabeza(
            _traje(a, 'doctor', 0xf4f6fa, 0x58c0c8, 0x48a8b0, cinto: 0xe0e6ee)
              ..zapato = 0xf0f2f6
              ..bota = false,
            'cirujano', 0x58c0c8, 0x8ce0e0)),
  Articulo('estudiante', 'Estudiante', 'Uniformes', Ranura.traje, 150,
      (a) => _cabeza(
            _traje(a, 'estudiante', 0x8cc4f0, 0xffffff, 0x24345c)
              ..mangaLarga = false
              ..bota = false
              ..bolso = 'morral'
              ..bolsoCol = 0xd83a34,
            'pelo', 0)),
  _camisa('cam_vinotinto', 'Vinotinto', 70, 0x8a1538, 0xf6f4ee, 'vinotinto'),
  _camisa('cam_playera', 'Playera', 80, 0x18a08c, 0xff6a8a, 'flores'),
  _camisa('cam_rayas', 'Marinera', 70, 0xf4f4f0, 0x2c50a8, 'rayas'),
  _camisa('cam_tricolor', 'Tricolor', 100, 0xffcf20, 0xffffff, 'tricolor'),
  _pantalon('pan_negro', 'Pantalón negro', 50, 0x30323c, 'liso'),
  _pantalon('pan_deporte', 'Deportivo rojo', 65, 0xc8283a, 'raya'),
  _pantalon('pan_camo', 'Camuflado', 70, 0x64763a, 'camo'),
  _pantalon('pan_corto', 'Bermudas', 50, 0xe8b850, 'corto'),
  _bata('bata_roja', 'Nube roja', 2100, 0x24222c, 0xd8242c, premium: true),
  _bata('bata_blanca', 'Nube dorada', 420, 0xf0ece4, 0xe0a020),
  _bata('bata_luna', 'Noche azul', 420, 0x243c88, 0x70c8ff),
  _samurai('sam_rojo', 'Samurái rojo', 2800, 0xa81c24, 0xffd24a, 0x2c2430),
  _samurai('sam_sombra', 'Samurái sombra', 3150, 0x2c2c3c, 0xb070ff, 0x241c34),
  _armadura('arm_plata', 'Caballero de plata', 3150, 0xa8b4c4, 0x2c60c0, 0xd8242c),
  _armadura('arm_oro', 'Guerrero dorado', 4200, 0xe8b030, 0xb01c2c, 0x7a1cb0),

  // ---------------- Accesorios
  // Sin nada en la cabeza: se ve el peinado de la sección Rostro.
  _gorro('sin_gorra', 'Sin gorra', 'Gorras y sombreros', 15, 'pelo', 0),
  _gorro('gor_azul', 'Gorra azul', 'Gorras y sombreros', 50, 'gorra', 0x1c58b8, 0xffffff),
  _gorro('gor_verde', 'Gorra verde', 'Gorras y sombreros', 50, 'gorra', 0x2c8c3c),
  _gorro('gor_tricolor', 'Gorra tricolor', 'Gorras y sombreros', 80, 'tricolor', 0),
  _gorro('llanero', 'Sombrero llanero', 'Gorras y sombreros', 130, 'llanero', 0xd8b070, 0x5a2c18),
  _gorro('kasa', 'Sombrero de paja', 'Gorras y sombreros', 110, 'kasa', 0xe0c070, 0xc8283a),
  _gorro('cinta', 'Cinta ninja', 'Gorras y sombreros', 65, 'cinta', 0x2858c8, 0xc8ccd4),
  _gorro('cas_obra', 'Casco de obra', 'Cascos y turbantes', 80, 'casco', 0xffd020),
  _gorro('cas_rojo', 'Casco de bombero', 'Cascos y turbantes', 100, 'bombero', 0xd8281e),
  _gorro('cas_vikingo', 'Casco vikingo', 'Cascos y turbantes', 1750, 'vikingo', 0x98a4b4, 0xc89030, true),
  _gorro('tur_blanco', 'Turbante blanco', 'Cascos y turbantes', 100, 'turbante', 0xf0ece0, 0xd8202c),
  _gorro('tur_real', 'Turbante real', 'Cascos y turbantes', 1550, 'turbante', 0x6a2cb0, 0x30e0c0, true),
  _bolso('bol_morral', 'Morral verde', 80, 'morral', 0x3c9c50),
  _bolso('bol_tejido', 'Bolso tejido', 100, 'tejido', 0xc8285a),
  _bolso('bol_cohete', 'Mochila cohete', 735, 'cohete', 0xe23a34, premium: true),
  // Lo mejor de la espalda, para el niño y la niña.
  _bolso('bol_angel', 'Alas de ángel', 1470, 'angel', 0xffffff, premium: true, sexo: ''),
  _bolso('bol_espadas', 'Espadas cruzadas', 1260, 'espadas', 0xe8b830, premium: true, sexo: ''),
  _bolso('bol_pergamino', 'Pergamino reactivo', 1350, 'pergamino', 0x39ff6a, premium: true, sexo: ''),
  _calzado('zap_azul', 'Zapatos azules', 40, 0x2c6ce0, false),
  _calzado('zap_verde', 'Zapatos verdes', 40, 0x38b048, false),
  _calzado('bot_negra', 'Botas negras', 70, 0x2a2c34, true),
  _calzado('bot_agua', 'Botas de lluvia', 70, 0xffc820, true),
  _calzado('bot_oro', 'Botas doradas', 1400, 0xe0a828, true, premium: true),
  _bufanda('buf_azul', 'Bufanda azul', 35, 0x2c70e0, 0x1c4ca8),
  _bufanda('buf_verde', 'Bufanda verde', 35, 0x38b048, 0x247a34),
  _bufanda('buf_morada', 'Bufanda morada', 35, 0x9040d0, 0x6028a0),
  _bufanda('buf_dorada', 'Bufanda amarilla', 35, 0xffc820, 0xd89a10),
  _bufanda('buf_tricolor', 'Bufanda tricolor', 65, 0xffcf20, 0x1c3fa8),

  // ---------------- Ropa de niña
  Articulo('original_f', 'Exploradora', 'Clásico', Ranura.traje, 0, (_) {}, sexo: 'f'),
  _vestido('ves_rosado', 'Vestido rosado', 70, 0xff7ab4, 0xffffff, 'vuelo'),
  _vestido('ves_amarillo', 'Vestido amarillo', 100, 0xffc830, 0xffffff, 'vuelo'),
  _vestido('ves_flores', 'Vestido de flores', 110, 0x38b8a8, 0xff7ab4, 'flores'),
  _vestido('ves_tricolor', 'Vestido tricolor', 130, 0xffcf20, 0xffffff, 'tricolor'),
  _vestido('ves_vinotinto', 'Vestido vinotinto', 110, 0x8a1538, 0xffd24a, 'pliegues'),
  _vestido('ves_bailarina', 'Bailarina', 240, 0xffa8d0, 0xffffff, 'tutu', cabeza: 'cintillo', k1: 0xff5a9a, k2: 0xffffff),
  _vestido('ves_princesa', 'Princesa', 2800, 0xb070ff, 0xfff0a0, 'princesa', premium: true, cabeza: 'corona', k1: 0xffc830, k2: 0xff3a7a),
  _vestido('ves_hada', 'Hada azul', 2650, 0x58b8f0, 0xffffff, 'princesa', premium: true, cabeza: 'corona', k1: 0xd8dde8, k2: 0x58c8ff),
  _uniformeF('policia_f', 'Policía', 210, (a) => _cabeza(_traje(a, 'policia', 0x2c4a80, 0xffd24a, _piel), 'policia', 0x24406e), 0x1c2c50, botas: true),
  _uniformeF('bombera', 'Bombera', 220, (a) => _cabeza(_traje(a, 'bombero', 0xc8962e, 0xd8e020, _piel), 'bombero', 0xd8281e), 0xb8862a, botas: true),
  _uniformeF(
    'doctora', 'Doctora', 210,
    (a) => _cabeza(_traje(a, 'doctor', 0xf4f6fa, 0x58c0c8, _piel, cinto: 0xe0e6ee)..zapato = 0xf0f2f6, 'cirujano', 0x58c0c8, 0x8ce0e0),
    0x48a8b0,
    corte: 'vuelo',
  ),
  _uniformeF(
    'estudiante_f', 'Estudiante', 150,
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
  _blusa('blu_rosa', 'Blusa rosada', 70, 0xff8ac0, 0xffffff, ''),
  _blusa('blu_flores', 'Blusa de flores', 80, 0xfff4f8, 0xff5a9a, 'flores'),
  _blusa('blu_rayas', 'Blusa marinera', 70, 0xf4f4f0, 0xff5a7a, 'rayas'),
  _blusa('blu_tricolor', 'Blusa tricolor', 100, 0xffcf20, 0xffffff, 'tricolor'),
  _falda('fal_jean', 'Falda de jean', 50, 0x4a72c0, 'jean', 0x3a5aa0),
  _falda('fal_roja', 'Falda roja', 50, 0xd8283a, 'pliegues', 0xffffff),
  _falda('fal_cuadros', 'Falda de cuadros', 65, 0x2c58a8, 'cuadros', 0xffd24a),
  _falda('fal_tutu', 'Tutú lila', 80, 0xc8a0ff, 'tutu', 0xffffff),

  // ---------------- Accesorios de niña
  _adorno('lazo_rojo', 'Lazo rojo', 'Lazos y cintillos', 40, 'lazo', 0xe0242c, 0xffffff),
  _adorno('lazo_amarillo', 'Lazo amarillo', 'Lazos y cintillos', 40, 'lazo', 0xffc020, 0xffffff),
  _adorno('lazo_azul', 'Lazo azul', 'Lazos y cintillos', 40, 'lazo', 0x2c70e0, 0xffffff),
  _adorno('cintillo_rosa', 'Cintillo rosado', 'Lazos y cintillos', 55, 'cintillo', 0xff5a9a, 0xffffff),
  _adorno('cintillo_azul', 'Cintillo azul', 'Lazos y cintillos', 55, 'cintillo', 0x3a8ae0, 0xffd24a),
  _adorno('flor_roja', 'Flor de cayena', 'Lazos y cintillos', 65, 'flor', 0xe8283a, 0xffd24a),
  _adorno('flor_lila', 'Flor lila', 'Lazos y cintillos', 65, 'flor', 0xb070ff, 0xffffff),
  _adorno('pelo_suelto', 'Sin gafas', 'Lazos y cintillos', 15, 'melena', 0, 0),
  _adorno('pamela', 'Sombrero de playa', 'Coronas y sombreros', 130, 'pamela', 0xf4e2b0, 0xff5a9a),
  _adorno('corona', 'Corona dorada', 'Coronas y sombreros', 1750, 'corona', 0xffc830, 0xff3a7a, premium: true),
  _adorno('corona_plata', 'Corona de plata', 'Coronas y sombreros', 1550, 'corona', 0xd8dde8, 0x58c8ff, premium: true),
  _cartera('car_rosa', 'Cartera rosada', 80, 'cartera', 0xff5a9a),
  _cartera('car_roja', 'Cartera roja', 80, 'cartera', 0xd82838),
  _cartera('car_corazon', 'Cartera corazón', 110, 'corazon', 0xff3a6a),
  _cartera('car_dorada', 'Cartera dorada', 1750, 'dorada', 0xe8b030, premium: true),
  _cartera('mochila_rosa', 'Mochila rosada', 80, 'morral', 0xff7ab4),
  _collar('col_perlas', 'Collar de perlas', 65, 'perlas', 0xfaf6ee),
  _collar('col_corazon', 'Collar de corazón', 80, 'corazon', 0xffd24a),
  Articulo(
    'buf_rosa', 'Bufanda rosada', 'Collares y bufandas', Ranura.cuello, 35,
    (a) => a
      ..bufanda = 0xff7ab4
      ..bufanda2 = 0xe0508a,
    sexo: 'f',
  ),
  _zapatoF('bal_rojas', 'Baletas rojas', 40, 0xd8283a, false),
  _zapatoF('bal_blancas', 'Baletas blancas', 40, 0xf4f2ee, false),
  _zapatoF('bal_doradas', 'Baletas doradas', 1400, 0xe8b030, false, premium: true),
  _zapatoF('bot_blancas', 'Botas blancas', 70, 0xf4f2ee, true),
  _zapatoF('bot_rosadas', 'Botas rosadas', 70, 0xff5a9a, true),

  // ---------------- Rostro
  ..._rostro(),

  // ---------------- Armas
  for (final w in armas) Articulo.arma(w),

  // ---------------- Power
  for (final p in poderes) Articulo.poder(p),
];

/// La sección Rostro: peinados, color del pelo, ojos, color de ojos, nariz y boca, para el
/// niño y para la niña. Lo de siempre de cada uno es gratis (precio 0); lo demás cuesta mangos.
List<Articulo> _rostro() {
  final l = <Articulo>[];
  for (final sexo in ['m', 'f']) {
    final nina = sexo == 'f';
    void opcion(String id, String nombre, String grupo, Ranura r, int precio, void Function(Atuendo) vestir) =>
        l.add(Articulo(id, nombre, grupo, r, precio, vestir, sexo: sexo));
    const nombres = {
      'explorador': 'Explorador', 'corto': 'Corto', 'copete': 'Copete', 'rizos': 'Rizos', 'largo': 'Largo', //
      'cola': 'Cola de caballo', 'melena': 'Melena suelta', 'trenza': 'Trenza', 'bob': 'Melenita', 'monos': 'Dos moños',
      'lacio': 'Lacio largo', 'ondas': 'Ondas largas', 'rizado': 'Rizos largos',
    };
    for (final (i, pe) in (nina ? peinadosNina : peinadosNino).indexed) {
      opcion('peinado_$pe', nombres[pe]!, 'Peinado', Ranura.peinado, i == 0 ? 0 : peinadosLargos.contains(pe) ? 60 : 40, (a) => a.peinado = pe);
    }
    for (final (id, nombre, col) in coloresRostro) {
      final propio = id == (nina ? 'rojo' : 'castano');
      opcion('pelo_${id}_$sexo', nombre, 'Color del pelo', Ranura.peloColor, propio ? 0 : 30, (a) => a.pelo = col);
    }
    for (final (id, nombre) in const [('normal', 'Normales'), ('grandes', 'Grandes'), ('pequenos', 'Pequeños'), ('almendra', 'Almendrados')]) {
      opcion('ojos_${id}_$sexo', nombre, 'Ojos', Ranura.ojos, id == 'normal' ? 0 : 35, (a) => a.ojos = id);
    }
    for (final (id, nombre, col) in coloresRostro) {
      final propio = id == (nina ? 'verde' : 'azul');
      opcion('ojocol_${id}_$sexo', nombre, 'Color de ojos', Ranura.ojoColor, propio ? 0 : 30, (a) => a.ojoColor = col);
    }
    for (final (id, nombre) in const [('boton', 'De botón'), ('recta', 'Recta'), ('respingada', 'Respingada')]) {
      opcion('nariz_${id}_$sexo', nombre, 'Nariz', Ranura.nariz, id == 'boton' ? 0 : 35, (a) => a.nariz = id);
    }
    for (final (id, nombre) in const [('abierta', 'Sonrisa abierta'), ('cerrada', 'Sonrisa cerrada'), ('riendo', 'Riendo'), ('molesto', 'Molesto')]) {
      opcion('boca_${id}_$sexo', nombre, 'Boca', Ranura.boca, id == 'abierta' ? 0 : 35, (a) => a.boca = id);
    }
  }
  return l;
}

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
