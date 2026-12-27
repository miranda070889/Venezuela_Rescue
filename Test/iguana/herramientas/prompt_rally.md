# Prompt: modalidad Rally

Crea una cuarta modalidad en el menú principal, **Rally**: carreras 3D en línea de 2 a 4 jugadores, por etapas,
con choques entre carros y daño visible que se acumula. Debe sentirse muy rápida y correr fluida.

Trabaja por fases (al final). Al terminar cada una, para y espera a que yo la pruebe en los teléfonos.

## 1. Lo que no se toca

- Boxeo y Street Fight quedan exactamente igual. En archivos viejos solo se agregan enganches de una línea.
- Todo lo nuevo va en `lib/rally/` y `assets/rally/`, y las salas en `lib/rally_conexion.dart`.
- Sube `versionApp` y `pubspec.yaml` en cada APK. Rally lleva su propio `versionRally`; no subas `versionReglas`.
- No corras pruebas de integración en el teléfono: borran el progreso.

## 2. Motor

- No uses `motor3d.dart` para la pista: calcula cada vértice en el procesador y no alcanza para este juego.
- El dibujo va por GPU. La fase 0 decide con cuál de los dos caminos:
  - A: `flutter_scene` (sobre Flutter GPU), si funciona en todos los teléfonos donde se va a jugar.
  - B: un dibujante propio en OpenGL ES (Kotlin) que se muestra dentro de Flutter como textura.
- La física, las reglas, las pistas y la red son Dart puro, sin importar nada del dibujo. Así se pueden probar solas
  y cambiar de camino sin rehacerlas.

## 3. Autos

- Un solo modelo 3D, original, sin marcas reales, y cuatro colores: rojo, azul, verde y amarillo.
- Parecido a la imagen de referencia: cupé compacto de rally visto desde atrás, guardabarros anchos, alerón negro
  grande sobre dos soportes, luces traseras LED rojas, finas y alargadas, vidrio trasero oscuro, dos escapes,
  toma de aire en el techo, franja de contraste y placa trasera grande. En la placa va el apodo del jugador.
- Los cuatro corren igual: el color no da ventaja.
- El color se reserva en la sala con una transacción: nadie puede tomar uno ocupado, y se libera si el jugador sale.
- Tres niveles de detalle: unos 6 000, 2 000 y 500 triángulos.
- Piezas separadas: parachoques delantero y trasero, capó, alerón, espejos, puertas, vidrios, luces y ruedas.

## 4. Manejo y física

Física de arcade, a paso fijo de 60 por segundo, igual en todos los teléfonos. Estos valores son el punto de
partida; van todos juntos en `lib/rally/reglas.dart` para afinarlos después de probar.

| Dato | Valor inicial |
|---|---|
| Velocidad máxima | 160 km/h |
| De 0 a 100 km/h | 4 s |
| Frenar de 100 a 0 | 2,5 s |
| Cámara | baja, detrás del auto; se abre de 65° a 85° con la velocidad |

- Controles: izquierda y derecha a un lado; acelerar, frenar/reversa y freno de mano al otro. Opción de aceleración
  automática.
- Derrape: al frenar girando o con el freno de mano se suelta la cola. Hay ayuda de contravolante para no trompear
  fácil. Salir bien del derrape no debe costar casi velocidad.
- Peso visible: el auto se hunde al frenar, se inclina en curva, salta en las lomas y cae con la suspensión.

| Superficie | Agarre | Velocidad máxima | Efecto |
|---|---|---|---|
| Asfalto | 1,00 | 100 % | humo al derrapar |
| Tierra | 0,80 | 97 % | polvo |
| Arena | 0,65 | 88 % | polvo denso |
| Lodo | 0,50 | 75 % | salpicadura, ensucia el auto |
| Charco | 0,55 | 85 % | agua, tirón leve al entrar |
| Pozo o vado | 0,60 | 65 % | cortina de agua |
| Fuera de la pista | 0,55 | 70 % | hierba y piedras |

La lluvia baja un 10 % el agarre de asfalto y tierra.

## 5. Choques y daño

- Cada auto choca como una caja orientada. Las vallas son segmentos; rocas y troncos, cilindros. El roce contra la valla
  hace resbalar el auto y quita poca velocidad; el golpe de frente, mucha.
- Vallas livianas, conos y carteles se rompen y salen volando. Rocas, árboles y vallas de metal no.
- El daño depende de la velocidad del impacto y va por zonas: frente, atrás, izquierda, derecha y techo.
- Cuatro grados por zona: rayones; abolladura (los vértices se hunden hacia adentro); pieza floja que tiembla y vidrio
  estrellado; pieza que se desprende. Con el frente muy dañado sale humo del capó.
- El daño es sobre todo visual: al máximo quita 8 % de velocidad y desvía un poco la dirección. Nunca deja a nadie fuera.
- Entre etapas se repara la mitad.
- Volcado, atascado 3 s o fuera del recorrido: vuelve al centro de la pista, parado y 1,5 s sin chocar con otros. También
  hay un botón para pedirlo.
- Chispas, astillas, sonido, vibración y sacudida corta de la cámara según la fuerza del golpe.

## 6. Pistas hechas con piezas reutilizables

- Una pista es solo una lista de datos: piezas en orden, bioma, clima, hora y semilla para la decoración. No lleva
  modelos ni texturas propias. Agregar una pista debe costar pocos KB y ningún código.
- Piezas de recorrido: recta, curva suave, media, cerrada y horquilla, S, subida, bajada, loma con salto, badén,
  puente, vado, estrechamiento, salida y meta. El generador las une sobre una curva continua, sin escalones ni huecos.
- Parámetros de cada pieza: largo, radio, ancho, desnivel, peralte y superficie.
- Zonas que se ponen encima: lodo, charco, pozo de agua, grava, troncos y rocas.
- Decoración con semilla: pinos, árboles, arbustos, cactus, rocas, montañas de fondo, vallas, carteles y público lejano.
  Cada objeto se carga una vez y se dibuja repetido en la GPU (instancias). La semilla la da la pista, para que todos
  vean y choquen lo mismo.
- Biomas (cambian colores, texturas y decoración): bosque, desierto, montaña rocosa y río.
- Tres pistas iniciales, de 90 a 120 s (unos 3 km), que entre todas usan todas las piezas:
  1. Bosque con lluvia: lodo, charcos y rayos de luz entre los pinos.
  2. Desierto al atardecer: arena, rocas, saltos y polvo.
  3. Montaña y río: niebla, bajadas, horquillas, puente y vado.
- Prueba automática por pista: es continua, ningún obstáculo tapa el paso y un auto máquina llega a la meta.

## 7. Reglas de la carrera

- La sala la maneja quien la creó: elige cuántas etapas (3 por defecto) y empieza con 2 a 4 jugadores.
- Salida en parrilla con semáforo a la hora del servidor. Salir antes está bloqueado.
- Primera etapa: parrilla al azar. Las demás: al revés de los puntos, el último sale adelante.
- Puntos por etapa: 10, 7, 4 y 1, según el orden de llegada.
- Cuando el primero cruza la meta, los demás tienen 40 s, con cuenta atrás visible. Quien no llega recibe 0.
- Si ya llegaron todos los conectados, la etapa termina sin esperar los 40 s.
- Si nadie llega, la etapa se cierra a los 5 minutos y nadie suma.
- Hay puntos de control en orden: no vale cortar camino.
- El tiempo de llegada se calcula dentro del paso de física, no al recibir el mensaje. Con diferencia menor a 0,01 s
  comparten el puesto y los puntos del mejor.
- Al final de cada etapa: tabla con puntos de la etapa y total. Al final de todas: podio y campeón.
- Empate final: más etapas ganadas; luego, mejor puesto en la última etapa.
- Quien se desconecta conserva sus puntos y tiene 15 s para volver; después queda fuera de esa etapa.
- Práctica sin internet contra 1 a 3 máquinas.

## 8. Red

- Usa lo que ya existe en `duelo.dart` (`Salas`, `Partida`, `grupo`, latidos y hora del servidor) y copia el esquema de
  `rally_conexion.dart`: código de 4 letras, buscar sala, puestos por letra y mando del puesto más bajo.
- Salas en `salas/m1060/{código}` y partidas en `partidas/{sala}`. Las reglas de Realtime Database ya aceptan cualquier
  número de sala; compruébalo antes de cambiar nada. No toques `firestore.rules`.
- Cada teléfono manda en su propio auto. Envía 12 veces por segundo: hora, posición, giro, velocidad, volante y
  avance, más el daño cuando cambia.
- Los otros autos se dibujan adelantando su posición con la velocidad y se corrigen con suavidad, sin saltos.
- Choque entre autos: cada teléfono calcula el golpe sobre su propio auto al instante. Quien lo detecta avisa con un
  identificador, para que el otro también lo sienta una sola vez. El daño lo decide el teléfono que lo recibe.
- El mando solo decide el inicio, la clasificación y el cierre de los 40 s. Si se va, pasa al siguiente puesto.
- Prueba con retraso simulado de 80, 150 y 300 ms, y con pérdida de mensajes.

## 9. Imagen y efectos

- Luz de sol con sombra solo de los autos; sombra ya pintada en la pista y la decoración.
- Niebla por distancia, que además oculta donde deja de dibujarse el mundo.
- Rayos de luz como planos transparentes, no como cálculo de pantalla completa.
- Polvo, humo, agua, lodo, chispas y hojas: un solo sistema de partículas con reserva fija.
- Lluvia pegada a la cámara, gotas en la pantalla y reflejo simple en los charcos.
- Sensación de velocidad: cámara baja, campo de visión que se abre, objetos cerca del borde, líneas en los costados,
  sonido del motor y del viento.
- Sonidos propios o con licencia libre anotada en los créditos.

## 10. Límites de rendimiento

- 60 cuadros por segundo en un teléfono medio y nunca menos de 30 en el más débil del grupo.
- A la vista: hasta 60 000 triángulos, 80 llamadas de dibujo y 400 partículas.
- Todo Rally pesa hasta 10 MB en el APK. Una textura compartida de 1024 por bioma.
- Nada se carga ni se crea durante la carrera.
- Tres calidades que bajan solas si los cuadros se alargan: primero partículas, luego sombra, luego distancia de dibujo
  y resolución. La física no cambia nunca con la calidad.
- Mide en modo profile, con 4 autos juntos, lluvia y polvo. Dame el número, no solo «va bien».

## 11. Fases

0. **Prueba del motor:** una recta con árboles repetidos, 4 autos simples, polvo y niebla, con contador de cuadros, en un
   APK para los teléfonos de todos. Con eso se elige el camino A o B.
1. **Manejar:** física, superficies, cámara, controles y una pista. No se avanza hasta que manejar sea divertido.
2. **Auto y daño:** modelo parecido a la referencia, cuatro colores, choques, piezas y efectos.
3. **Pistas:** todas las piezas, los cuatro biomas, el clima y las tres pistas.
4. **En línea:** sala, colores, sincronía, choques, puntos, 40 s y podio.
5. **Cierre:** máquinas, calidad automática, sonidos, tarjeta del menú y afinado.
