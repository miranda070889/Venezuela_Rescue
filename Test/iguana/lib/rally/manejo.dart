/// Cómo se maneja el auto: todos los números en un solo sitio, para afinarlo sin buscar. Un solo manejo para todos.
library;

abstract final class HandlingConfig {
  // --- El auto. ---
  /// Del centro de masa a cada eje (m), y lo que cuesta hacerlo girar (radio de giro al cuadrado).
  static const ejeA = 1.27, ejeB = 1.25, inercia = 1.25;

  /// Cuánto peso pasa de un eje al otro por cada m/s² al frenar o acelerar, y el tope.
  static const pesoQueCorre = .017, pesoTope = .19;

  // --- Las llantas. El agarre de asfalto seco, en m/s²; cada piso lleva una parte (reglas.dart). ---
  static const agarre = 14.8;

  /// Lo que queda del agarre lateral cuando ya resbala del todo.
  static const agarreResbalando = .80;

  /// Cuánto agarran las de atrás frente a las de adelante: con menos, la cola se suelta antes.
  static const ventajaAtras = .99;

  /// Cuánto agarre de lado se pierde al acelerar o frenar a fondo (0 nada, 1 todo): con esto se sostiene el derrape.
  static const sueltaConGas = .84;

  /// Con los cauchos que no son (Neumatico.falla): cuánto menos agarran las de atrás, y con qué fuerza se mueve la cola (rad/s²).
  static const fallaCola = 1.1, fallaColea = 18.0;

  /// Con un caucho reventado, con qué fuerza se va hacia ese lado (rad/s²).
  static const jalaReventado = 1.1;

  // --- La dirección. ---
  /// Ángulo máximo de las ruedas (rad), y a qué velocidad (m/s) ya gira la mitad.
  static const volanteTope = .68, volanteMitad = 23.0;

  /// Qué tan rápido entra, cambia de lado y vuelve al centro (por segundo).
  static const entra = 26.0, cambia = 20.0, vuelve = 10.0;

  /// Con el botón a fondo y rápido, las ruedas de adelante giraban más de lo que agarran y resbalaban: el auto se sentía tieso.
  /// Ahora no pasan de tantas veces el ángulo con que mejor agarran, como haría una mano fina en el volante.
  static const ruedaTope = 1.15;

  /// El contravolante automático: qué parte del ángulo del derrape corrigen solas las ruedas.
  static const contravolante = .36, contravolanteMano = .30;

  /// Al soltar el volante el auto se endereza solo: desde qué giro empieza, cuánto corrigen ahí las ruedas y qué parte
  /// del agarre que se comía el acelerador vuelve atrás.
  static const volanteSuelto = .35, contravolanteSuelto = .95, agarreSuelto = .65;

  /// Frena el giro de la carrocería, y hasta qué ángulo (rad) se deja atravesar: derrapa fuerte, pero no da trompos.
  static const calma = .9, anguloSeguro = .74, anguloMano = .92;

  /// Rápido, el auto obedece: entre estas dos velocidades (m/s) las llantas van agarrando más de lado (hasta tanto más) y
  /// la carrocería se deja atravesar menos (rad), para que doble hacia donde apunta y no siga de largo. Con el freno de
  /// mano no: el derrape queda igual. [agarreDoblar] es lo que agarran de más a cualquier velocidad.
  static const rapidoDesde = 14.0, rapidoHasta = 34.0, agarreRapido = .19, anguloRapido = .35, agarreDoblar = .15;

  /// Al pasar de un lado al otro, cuánto se frena el giro que traía (por segundo): así responde de una vez.
  static const cambiaDeLado = 8.0;

  /// Con el botón apretado el auto no deja de doblar: cuánto se calma lo que la cola gira de más que el camino (por
  /// segundo), y qué parte del giro del camino lleva siempre la carrocería.
  static const sigueCurva = 3.0, giroMinimo = .85;

  /// Despacio, acelerar no le quita la dirección: cuánto agarre de lado se pierde ahí con el gas, y entre cuáles
  /// velocidades (m/s) se pasa a lo normal ([sueltaConGas]).
  static const sueltaDespacio = .20, despacio = 14.0, yaRapido = 24.0;

  /// Acelerando se levanta la nariz y las de adelante agarran menos: el auto seguía derecho, sobre todo en la salida. Con
  /// el botón apretado, qué parte de ese peso no se les quita, y qué parte del agarre de lado que se come el gas se siente.
  static const narizConGas = .6, gasDoblando = .85;

  /// Con los botones solo se puede girar todo o nada, y el que juega con volante o inclinando corrige de a poco. Al soltar
  /// los dos, el auto se acomoda apenas hacia la carretera: como mucho esta parte del giro, y se va apagando hasta este
  /// tiempo (s). Tiene que ser un instante: si durara, a media velocidad el auto se manejaría solo. Y nunca para el lado
  /// contrario al que se acaba de girar: deshacía los toques de botón, y la dirección se sentía dura.
  static const ayudaBotones = .15, ayudaDura = .6;

  /// Lo que pesa el volante de tocar (s): sigue al dedo apenas por detrás. Sin esto le sacaba hasta nueve segundos por etapa a
  /// los botones; así, cerca de la mitad. El de inclinar ya es más lento por el sensor.
  static const pesoVolante = .06;

  // --- El motor. ---
  /// Empuje máximo (m/s²) y potencia por kilo (m²/s³). Tracción en las cuatro: esta parte va adelante.
  static const empuje = 9.6, potencia = 232.0, traccionAdelante = .26;

  /// Hasta dónde llega cada marcha (m/s), y lo que tarda en cambiar (s).
  static const marchas = [13.0, 21.5, 30.5, 40.0, 52.0], cambio = .13;

  /// El motor sujeta al soltar el acelerador (m/s²).
  static const retiene = 1.9;

  // --- Los frenos. ---
  static const freno = 19.0, frenoAdelante = .68;

  /// Frenando derecho las llantas muerden más de lo que agarran de lado: en el piso duro y, menos, donde resbala (nieve,
  /// lodo). Solo acorta la frenada: lo que queda para doblar es lo mismo.
  static const muerde = 1.34, muerdeResbaloso = 1.18;

  /// Frenar girando: el peso corre para adelante, la cola se aliviana y el auto derrapa un poco, sin botón aparte. Cuánto
  /// agarre de lado se pierde, qué parte de ese peso se nota (el ABS sujeta el resto), y hasta qué ángulo (rad) se deja
  /// atravesar: algo más donde resbala.
  static const absSuelta = .40, absPeso = .60, absAngulo = .42, absAnguloResbaloso = .45;

  // --- Las vallas. ---
  /// Pegarle a la valla cuesta velocidad según qué tan de frente se le pega ([vallaRoce]), hasta perder [vallaTope] de un
  /// golpe; y rasparla frena todo el tiempo que se toca (m/s²). Apoyarse en ella nunca puede ser mejor que frenar.
  static const vallaRoce = 2.0, vallaTope = .70, vallaRaspa = 12.0;

  /// Las ruedas de atrás trancadas con el freno de mano: cuánto agarran de lado, y cuánto frenan.
  static const manoLateral = .26, manoFrena = 4.6;

  // --- El aire. ---
  /// Resistencia y apoyo del alerón, por la velocidad al cuadrado.
  static const aire = .00188, apoyo = .00085;

  // --- El terreno. ---
  /// A menos de esta altura (m) las llantas todavía rozan el suelo; más arriba, cuánto gira el volante (rad/s).
  static const vueloRasante = .40, giraEnElAire = 1.0;

  /// Cuánto pesa una cuesta, y entre cuánto y cuánto cambia el peso en crestas y hondonadas.
  static const cuesta = 8.2, cuestaTope = 2.6, pesoCresta = .55, pesoHondonada = 1.38;
}
