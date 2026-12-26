// Genera build/capturas/ca_s*.png: las calles de La Casa, vacías.
import 'package:iguana/boxeo/motor3d.dart';

import 'capturas_casa_test.dart' show capturar;

/// Nombre, dónde está el ojo, hacia dónde mira (grados: 0 adentro de la casa, 90 a la derecha) y cuánto baja.
const vistasCalles = <(String, V3, double, double)>[
  ('s01_naranjaEsc', V3(-7.6, 1.6, 4.4), -34, -4),
  ('s02_naranjaSube', V3(-8.0, 1.6, 7.4), -40, -2),
  ('s03_naranjaPie', V3(-10.3, 1.7, 6.2), 4, -6),
  ('s04_naranjaArriba', V3(-10.45, 4.7, 12.4), 180, 14),
  ('s05_turquesa', V3(-20.5, 1.6, 1.0), 0, 0),
  ('s06_turquesaAdentro', V3(-23.0, 1.7, 10.0), 160, 4),
  ('s07_crema', V3(-29.5, 1.6, 0), -8, 0),
  ('s08_callejon', V3(-20.0, 1.6, .5), -90, 0),
  ('s09_callejonFin', V3(-33.0, 1.6, .5), -90, 0),
  ('s10_callejonVuelta', V3(-40.0, 1.6, .5), 90, 0),
  ('s11_aEntrada', V3(-18.6, 1.6, 3.0), 180, 0),
  ('s12_aIzq', V3(-17.0, 1.6, -9.0), 230, 0),
  ('s13_aMedio', V3(-18.6, 1.6, -24.0), 180, 0),
  ('s14_aDer', V3(-20.0, 1.6, -28.0), 130, 0),
  ('s15_plaza', V3(-19.0, 1.6, -44.0), 235, 2),
  ('s16_plazaDentro', V3(-31.0, 1.6, -54.0), 40, 2),
  ('s17_aFin', V3(-18.6, 1.6, -50.0), 180, 0),
  ('s18_aVuelta', V3(-18.6, 1.6, -54.0), 0, 0),
  ('s19_celosias', V3(-20.5, 1.6, -3.6), 235, 0),
  ('s20_celosiasDentro', V3(-28.0, 1.6, -10.0), 40, 0),
  ('s21_azulVerde', V3(-5.5, 1.6, 2.5), 180, 0),
  ('s22_azulLado', V3(-1.0, 1.6, -1.5), 222, 0),
  ('s23_azulPorche', V3(-4.9, 1.6, -7.4), 262, 6),
  ('s24_azulAfuera', V3(-10.0, 1.6, -8.0), 30, 0),
  ('s25_columnas', V3(7.0, 1.6, 2.0), 175, 0),
  ('s26_columnasDentro', V3(10.6, 1.6, -7.6), 265, 4),
  ('s27_porton', V3(1.0, 1.6, 2.5), 180, 0),
  ('s28_bEntrada', V3(14.7, 1.6, 3.0), 180, 0),
  ('s29_bMedio', V3(14.7, 1.6, -20.0), 180, 0),
  ('s30_bPorcheVerde', V3(14.0, 1.6, -26.5), 262, 0),
  ('s31_bVerdeDentro', V3(8.4, 1.6, -30.5), 30, 2),
  ('s32_bTerraza', V3(15.0, 1.6, -28.5), 90, 0),
  ('s33_bTerrazaDentro', V3(22.4, 2.1, -26.0), 215, 4),
  ('s34_bFin', V3(14.7, 1.6, -50.0), 180, 0),
  ('s35_bVuelta', V3(14.7, 1.6, -54.0), 0, 0),
  ('s36_rejas', V3(17.0, 1.6, -1.0), 135, 0),
  ('s37_rejasEntrada', V3(23.5, 1.6, -3.0), 180, 0),
  ('s38_rejasDentro', V3(24.2, 1.6, -11.0), 330, 2),
  ('s39_este', V3(16.0, 1.6, 0), 88, 0),
  ('s40_oeste', V3(28.0, 1.6, 0), -88, 0),
  ('s41_blanca', V3(11.0, 1.6, 1.5), 20, 0),
  ('s42_ladrillo', V3(-3.0, 1.6, 1.0), -52, -8),
  ('s43_altura', V3(-2.0, 7.0, 18.0), 200, 8),
];

void main() => capturar('capturas de las calles', vistasCalles);
