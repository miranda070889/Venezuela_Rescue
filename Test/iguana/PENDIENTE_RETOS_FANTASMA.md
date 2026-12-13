# PENDIENTE: Retos con fantasma

> Estado: **pendiente, no implementado**. Plan acordado para hacerlo más adelante,
> ya sea con Firebase o con un archivo compartido por WhatsApp.

## Idea

Al completar una misión, el jugador puede **enviar un reto** a otro jugador.
Quien abre el reto juega la misma misión viendo el **fantasma** (solo la sombra
o silueta) de la partida original e intenta superarla.

### Regla para ganar el reto

1. Gana quien tenga **más estrellas**.
2. Si empatan en estrellas, gana el **menor tiempo**.
3. Con menos estrellas se pierde **aunque el tiempo sea mejor**.

Al terminar una partida de reto, el juego muestra **"¡Ganaste el reto!"** o
**"Perdiste el reto"**, junto a la comparación de estrellas y tiempo de ambos.

## 1. Grabación de la partida (común a ambas opciones)

- Muestreo de **10 veces por segundo**, con 5 de reserva si se quiere menos peso.
  El fantasma se interpola entre muestras para moverse suave.
- Cada muestra guarda:
  - **x:** delta respecto a la muestra anterior, entero de 16 bits.
  - **y:** entero de 16 bits.
  - **pose:** 1 byte (corre, salta, cae, nada, moto, muere…).
  - **flags:** 1 byte (mira a la izquierda/derecha, montado, escudo…).
- Eventos puntuales: muerte y reaparición, montarse en la moto, fin de misión.
- La cabecera guarda:
  - el formato;
  - el mundo/nivel;
  - la **versión del nivel**, porque si el recorrido cambia el fantasma se desalinea y hay que avisar que el reto no es compatible;
  - el nombre del retador, sus estrellas, su tiempo y la fecha.
- Solo se guarda la **mejor** partida por misión; la grabación en curso se descarta si no la supera.

### Peso estimado (misión de ~6 min, 370 s)

| Muestreo | Crudo | Comprimido (gzip) |
|---|---|---|
| 10 por segundo | ~22 KB | ~8–15 KB |
| 5 por segundo | ~11 KB | ~4–8 KB |

Como referencia, una foto de WhatsApp pesa entre 100 y 300 KB. Es muy liviano.

### Rendimiento

- **Grabar:** añadir unos bytes a un buffer 10 veces por segundo. Despreciable.
- **Reproducir:** una búsqueda por índice y una interpolación por frame, y dibujar **una silueta más**.
  Hay que dibujarla con imágenes de silueta ya preparadas por pose, **sin `saveLayer` ni filtros por frame**.
- **Lógica:** el fantasma no colisiona ni afecta a la lógica de `Mundo`; es solo visual.

## 2. Opción A: archivo compartido (sin servidor)

El reto se envía como un archivo (por ejemplo `mision7.reto`) con `share_plus`.
El otro jugador lo toca en WhatsApp y se abre en el juego.

**Ventajas**
- Gratis, sin servidor y sin cuentas. Funciona offline.

**Desventajas y detalles en Android**
- WhatsApp manda extensiones desconocidas como `application/octet-stream`. Al tocarlo,
  Android pregunta **"Abrir con…"** y hay que elegir el juego.
- En `content://` no se puede filtrar por extensión, así que el juego aparecería
  como opción para cualquier archivo genérico.
- Necesita un `intent-filter` `ACTION_VIEW` (y opcionalmente `ACTION_SEND`, para
  "Compartir con…") en `AndroidManifest.xml`, más leer el archivo al arrancar.
  Se puede hacer con un MethodChannel propio o un paquete tipo `receive_sharing_intent`.
- Al abrir el archivo hay que **validarlo** (formato, versión, tamaño máximo) y no confiar en su contenido.
- En iOS se registra el tipo de documento (UTI) y funciona algo mejor.

**Esfuerzo estimado:** 2–3 días (fantasma + resultado del reto + compartir/abrir archivo).

## 3. Opción B: Firebase + link (recomendada a futuro)

- El reto se sube a **Firestore** (o a Storage si pesa más) y se comparte un link corto,
  por ejemplo `https://<proyecto>.web.app/reto/AB12`.
- El link abre la app mediante **Android App Links**, con verificación del dominio en
  **Firebase Hosting** (`.well-known/assetlinks.json`).
- **Firebase Dynamic Links ya no existe**, así que no hay que usarlo.
- Si la app no está instalada, la página del link lleva a descargarla.
- El mismo formato de grabación sirve después para el **récord global por misión**:
  cada jugador intenta superar el mejor fantasma del mundo. En ese caso conviene validar
  en el servidor (reglas de Firestore o Cloud Functions) para limitar trampas.

**Esfuerzo estimado:** 1–2 días del fantasma + 2–3 días de Firebase, link y apertura de la app.

## Orden sugerido

1. Grabación y reproducción del fantasma con un archivo local, más la pantalla de resultado del reto.
2. Opción A (archivo por WhatsApp) **o** directamente la opción B (Firebase).
3. Ranking global por misión en Firebase.
