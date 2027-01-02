package com.jmiranda707.rescue

import android.opengl.GLES30.*
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.math.tan

/**
 * El dibujante del Rally: OpenGL ES 3.0 y nada más, para que sirva en cualquier teléfono. No sabe de reglas ni de física:
 * recibe mallas, texturas y trozos de pista una vez, y en cada cuadro dónde va todo (lib/rally/motor.dart).
 * Todo corre en el hilo que tiene el contexto. La memoria de la tarjeta se aparta al empezar y se reusa.
 */
class MotorRally {
    companion object {
        const val TROZOS = 18
        // Tantas como el enum Cosa de mallas.dart; el auto va después.
        const val COSAS = 47
        const val CARROCERIA = COSAS
        const val RUEDA = COSAS + 1
        const val ESPECIAL = COSAS + 2
        // Los que tienen nombre (el enum Modelo de autos.dart) van después, en su orden.
        const val MODELOS = COSAS + 3
        const val MALLAS = MODELOS + 8
        const val CAB = 44
        const val AUTO = 32
        const val PARTICULA = 10
        const val SUELTA = 8
        const val MAX_PARTICULAS = 900
        const val MAX_SUELTAS = 48
        // Los cuatro que corren, y el fantasma del récord (solo en las prácticas).
        const val AUTOS = 5
        const val FLOTANTES = CAB + AUTOS * AUTO + MAX_PARTICULAS * PARTICULA + MAX_SUELTAS * SUELTA
        private const val MAX_INST = 260
        private const val VERTICES = 25 * 21

        private const val COMUN = """#version 300 es
precision highp float;
precision highp int;
precision mediump sampler2DArray;
layout(std140) uniform Escena {
  mat4 uVP; vec4 uOjo; vec4 uSol; vec4 uLuz; vec4 uCielo; vec4 uPiso; vec4 uNiebla; vec4 uAlto; vec4 uDer; vec4 uArr; vec4 uFre; vec4 uVar; vec4 uFaro;
};
// uFaro: el auto propio, desde la cámara; uLuz.w y uCielo.w: hacia dónde mira; uPiso.w: de noche.
// uOjo.w: hora; uSol.w: lluvia; uNiebla.w: densidad; uDer.w y uArr.w: tangentes; uFre.w: rapidez; uVar.x: distancia.
vec3 cielo(vec3 d) {
  float h = max(d.y, 0.0);
  vec3 c = mix(uNiebla.rgb, uAlto.rgb, 1.0 - exp(-h * 3.2));
  float s = max(dot(d, uSol.xyz), 0.0);
  float s2 = s * s; float s8 = s2 * s2; s8 *= s8;
  return c + uLuz.rgb * (0.16 * s8 + 0.10 * s2) * (1.0 - uSol.w);
}
vec3 aire(vec3 c, vec3 v) {
  float r = length(v), q = r * uNiebla.w;
#ifdef MINIMO
  // Y lo último que se dibuja se pierde en el aire, para que nada aparezca de golpe.
  return mix(c, uNiebla.rgb, max(1.0 - exp(-q * sqrt(q) * 0.9), smoothstep(0.70, 1.0, r / uVar.x)));
#endif
#ifndef LIVIANO
  // Niebla con volumen: más espesa cerca del suelo (la suma exacta a lo largo de la mirada) y en bancos que se mueven.
  float baja = abs(v.y) < 0.05 ? 0.64 : (0.644 - exp(-0.22 * clamp(v.y + 2.0, -5.0, 60.0))) / (0.22 * v.y);
  vec3 w = uOjo.xyz + v * 0.6;
  float banco = sin(w.x * 0.045 + uOjo.w * 0.10 + 2.0 * sin(w.z * 0.021)) * sin(w.z * 0.038 - uOjo.w * 0.07 + 1.7 * sin(w.x * 0.017));
  q *= 0.92 + clamp(baja, 0.0, 2.2) * (0.34 + 0.40 * banco);
#endif
  float f = 1.0 - exp(-q * sqrt(q) * 0.9);
  float s = max(dot(v / max(r, 0.01), uSol.xyz), 0.0);
  float halo = s * s * s;
#ifndef LIVIANO
  halo += halo * halo * halo; // Y se enciende mirando hacia el sol.
#endif
  vec3 n = uNiebla.rgb + uLuz.rgb * halo * 0.26 * (1.0 - uSol.w);
  return mix(c, n, f);
}
vec3 tono(vec3 c) {
  c = c * 1.05;
  c = c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14);
#ifdef LIVIANO
  c = clamp(c, 0.0, 1.0); return c * (1.18 - 0.18 * c);
#else
  c = pow(clamp(c, 0.0, 1.0), vec3(0.90));
  return clamp(mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, 1.09), 0.0, 1.0);
#endif
}
vec3 lin(vec3 c) { return c * c; }
float cua(float x) { return x * x; } // pow con negativos no vale en todos los teléfonos.
// Los faros del auto propio, de noche: dos conos bajos que se abren y se apagan con la distancia.
vec3 faros(vec3 v) {
  if (uPiso.w < 0.01) return vec3(0.0);
  vec3 p = v - uFaro.xyz;
  float a = p.x * uLuz.w + p.z * uCielo.w, l = abs(p.z * uLuz.w - p.x * uCielo.w);
  if (a < 0.5) return vec3(0.0);
  float k = smoothstep(0.80, 0.10, l / (a + 2.5)) * smoothstep(0.5, 4.0, a) / (1.0 + a * a * 0.0009);
  k *= smoothstep(0.34, 0.06, abs(p.y) / (a + 4.0));
  return vec3(1.0, 0.93, 0.80) * k * 2.6 * uPiso.w;
}
// La luz dentro de un túnel: la lámpara que está a [d] metros, y los faros hacia adelante.
vec3 lampara(float d, vec3 v) {
  float r = length(v), h = smoothstep(0.82, 0.99, dot(v / max(r, 0.01), uFre.xyz)) * smoothstep(3.0, 9.0, r) / (1.0 + r * r * 0.0016);
  return uCielo.rgb * 0.16 + vec3(1.0, 0.84, 0.62) * exp(-d * d * 0.055) * 1.05 + vec3(1.0, 0.93, 0.78) * h * 0.55;
}
"""
        private const val V_CIELO = COMUN + """
out vec3 vD;
void main() {
  vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2)) * 2.0 - 1.0;
  vD = uFre.xyz + uDer.xyz * p.x * uDer.w + uArr.xyz * p.y * uArr.w;
  gl_Position = vec4(p, 0.9999, 1.0);
}"""
        private const val F_CIELO = COMUN + """
uniform sampler2DArray uSuelo;
in vec3 vD; out vec4 o;
float cerro(float a, float k) {
#ifdef LIVIANO
  return sin(a * 3.0 + k) * 0.40 + sin(a * 11.0 + k * 2.3) * 0.32;
#endif
  return sin(a * 3.0 + k) * 0.35 + sin(a * 7.0 + k * 2.3) * 0.30 + sin(a * 17.0 + k * 5.1) * 0.14 + sin(a * 41.0 + k) * 0.05 + sin(a * 97.0) * 0.022;
}
void main() {
  vec3 d = normalize(vD);
  vec3 c = cielo(d);
#ifdef MINIMO
  c += uLuz.rgb * smoothstep(0.9988, 0.9996, dot(d, uSol.xyz)) * 3.0 * (1.0 - uSol.w);
  c = mix(c, mix(uAlto.rgb * 0.42 + uPiso.rgb * 0.5, uNiebla.rgb, 0.65), smoothstep(0.003, -0.003, d.y - 0.085 - 0.055 * cerro(atan(d.x, d.z), 1.0)) * (1.0 - uSol.w * 0.7));
  c = mix(c, uNiebla.rgb, max(smoothstep(0.10, -0.02, d.y), uAlto.w * smoothstep(1.1, 0.25, d.y)));
  o = vec4(tono(c), 1.0); return;
#endif
  if (d.y > 0.015) {
    vec2 u = d.xz / (d.y + 0.16) * 0.10 + uOjo.w * 0.0012;
    float n = textureLod(uSuelo, vec3(u, 5.0), 0.0).a;
#ifndef LIVIANO
    n = n * 0.65 + textureLod(uSuelo, vec3(u * 2.7, 5.0), 0.0).a * 0.35;
#endif
    float k = smoothstep(0.50 - uSol.w * 0.4, 0.86, n) * smoothstep(0.015, 0.22, d.y);
    c = mix(c, uNiebla.rgb * 0.55 + uLuz.rgb * 0.42 + 0.05 * (1.0 - uPiso.w), k * 0.72);
    if (uPiso.w > 0.5) { // Estrellas, y la luna donde de día va el sol.
      vec2 g = d.xz / (d.y + 0.35) * 70.0, q = floor(g); float z = fract(sin(dot(q, vec2(12.99, 78.23))) * 43758.5);
      c += vec3(0.75, 0.82, 1.0) * step(0.975, z) * smoothstep(0.30, 0.05, length(g - q - 0.5)) * (z - 0.97) * 26.0 * (1.0 - k) * smoothstep(0.05, 0.3, d.y) * smoothstep(0.5, 0.8, uPiso.w);
      c += vec3(0.62, 0.68, 0.78) * smoothstep(0.9988, 0.9992, dot(d, uSol.xyz)) * smoothstep(0.5, 0.8, uPiso.w);
    }
  }
  float sol = max(dot(d, uSol.xyz), 0.0);
  float disco = smoothstep(0.9988, 0.9996, sol) * 3.0;
#ifndef LIVIANO
  disco += pow(sol, 220.0) * 0.55 + pow(sol, 28.0) * 0.10; // El resplandor alrededor.
#endif
  c += uLuz.rgb * disco * (1.0 - uSol.w);
  float a = atan(d.x, d.z);
  float h1 = 0.115 + 0.075 * cerro(a, 1.0), h2 = 0.060 + 0.045 * cerro(a * 1.0, 4.0);
  vec3 m = uAlto.rgb * 0.42 + uPiso.rgb * 0.5;
  c = mix(c, mix(m, uNiebla.rgb, 0.80), smoothstep(0.003, -0.003, d.y - h1) * (1.0 - uSol.w * 0.8));
  c = mix(c, mix(m, uNiebla.rgb, 0.55), smoothstep(0.003, -0.003, d.y - h2) * (1.0 - uSol.w * 0.5));
  c = mix(c, uNiebla.rgb, max(smoothstep(0.10, -0.02, d.y), uAlto.w * smoothstep(1.1, 0.25, d.y)));
  o = vec4(tono(c), 1.0);
}"""
        private const val V_SUELO = COMUN + """
layout(location=0) in vec3 aP; layout(location=1) in vec4 aN; layout(location=2) in vec2 aU; layout(location=3) in vec4 aM; layout(location=4) in vec4 aC;
out vec3 vV; out vec3 vN; out vec2 vU; out vec4 vM; out vec4 vC; out vec2 vW; out float vB;
void main() {
  vV = aP - uOjo.xyz; vN = aN.xyz; vU = aU; vM = aM; vC = aC; vB = aN.w;
  vW = aP.xz - floor(uOjo.xz * 0.001 + 0.5) * 1000.0; // Cerca de cero: con números grandes algunos teléfonos pierden el detalle. Todas las texturas calzan cada mil metros.
  gl_Position = uVP * vec4(vV, 1.0);
}"""
        private const val F_SUELO = COMUN + """
uniform sampler2DArray uSuelo;
uniform vec4 uCapas;
// Cada textura del suelo va por separado: el PowerVR GE8320 (Infinix Hot 30 Play) se equivoca de capa si el número no es fijo,
// y pintaba todo el camino con los puntos de colores del ruido.
uniform sampler2D uCamA, uTerA, uCamB, uTerB, uRoca, uLodo;
in vec3 vV; in vec3 vN; in vec2 vU; in vec4 vM; in vec4 vC; in vec2 vW; in float vB; out vec4 o;
// Las capas 9 (nieve) y 10 (camino nevado) salen de la arena y de la grava; 11 (adoquines) y 12 (losas), del asfalto.
vec2 gBulto = vec2(0.0);
vec4 una(vec4 t, float a) {
  if (a > 10.5) {
    // Piedras trabadas, sacadas del lugar: de lejos se vuelven un solo color, para que no titilen.
    bool losa = a > 11.5;
    vec2 u = vW * (losa ? vec2(1.25, 1.25) : vec2(3.1, 4.9)); float f = floor(u.y);
    u.x += 0.5 * mod(f, 2.0) + (losa ? 0.0 : 0.16 * sin(f * 12.7));
    vec2 q = floor(u), d = u - q - 0.5, e = abs(d);
    float lejos = length(vV), ve = 1.0 - smoothstep(losa ? 25.0 : 20.0, losa ? 70.0 : 62.0, lejos), z = fract(sin(dot(mod(q, 97.0), vec2(12.99, 78.23))) * 437.5), z2 = fract(z * 71.3);
    float junta = losa ? max(smoothstep(0.46, 0.5, e.x), smoothstep(0.46, 0.5, e.y)) * ve : smoothstep(0.33, 0.50, pow(pow(e.x, 5.0) + pow(e.y, 5.0), 0.2) + 0.05 * (t.a - 0.5) + 0.03 * z2) * ve;
    vec3 k = losa ? vec3(0.60, 0.55, 0.49) : mix(mix(vec3(0.33, 0.33, 0.35), vec3(0.50, 0.47, 0.43), z), vec3(0.42, 0.40, 0.39), 1.0 - ve);
    t.rgb = k * (0.80 + 0.40 * t.a) * (0.92 + 0.22 * (z - 0.4) * ve) * (1.0 - (losa ? 0.52 : 0.74) * junta);
    // Cada adoquín es un lomo, un poco torcido y más alto o más bajo que el de al lado: así lo toma la luz.
    if (!losa) gBulto = (d * d * d * vec2(9.0, 7.0) + (vec2(z, z2) - 0.5) * 0.34) * ve * (1.0 - junta * 0.5);
    t.a = clamp(t.a * 0.4 + 0.45 - 0.45 * junta, 0.0, 1.0);
    return t;
  }
  if (a > 8.5) {
    vec3 n = vec3(0.80, 0.85, 0.92) * (0.80 + 0.26 * t.a);
    t.rgb = a > 9.5 ? mix(t.rgb * 0.9, n, 0.62 + 0.3 * smoothstep(0.75, 0.35, t.a)) : n;
  }
  return t;
}
vec4 junta(vec4 t, vec4 s) { return mix(t, s, clamp((vC.a - 0.5) * 2.5 + 0.5 + (t.a - 0.5) * 0.5, 0.0, 1.0)); }
// Lee una textura del suelo; a velocidad, estirada a lo largo de la marcha ([p]). Es una sola lectura: el arrastre lo
// hace el filtro de la tarjeta, que ya estaba puesto, así que casi no cuesta.
vec4 lee(sampler2D s, vec2 u, vec2 p, vec2 dx, vec2 dy) {
#ifdef LIVIANO
  return texture(s, u);
#else
  return textureGrad(s, u, dx, dy + p * (dot(dy, p) < 0.0 ? -2.0 : 2.0));
#endif
}
void main() {
  // Cuánto se achica cada textura, sacado aquí afuera: dentro de un «si» cada teléfono lo calcula a su manera, y salen cuadritos de colores.
  vec2 gx = dFdx(vW), gy = dFdy(vW);
  float lej = 0.5 * log2(max(max(dot(gx, gx), dot(gy, gy)), 1e-10)) + 9.0;
  vec3 plano = cross(dFdx(vV), dFdy(vV));
  vec2 ru = vec2(vU.y * 0.125, (vV.y + uOjo.y) * 0.11 + vU.x * 0.05), rx = dFdx(ru), ry = dFdy(ru);
  float dist = length(vV), mancha = texture(uSuelo, vec3(vW * 0.013, 5.0)).a;
  vec2 vx = dFdx(vU), vy = dFdy(vU);
  float ancho = fwidth(vU.x);
  float w = vC.g * 15.94, q = vU.x / max(w, 1.0);
  bool asfalto = abs((vC.a < 0.5 ? uCapas.x : uCapas.z) - 7.0) < 0.5;
  vec2 uc = vec2(vU.x * 0.25, vU.y * (asfalto ? 0.25 : 0.1667)), ut = vW * 0.17;
  // El desenfoque de la velocidad: nada en el centro (por donde vas mirando) y más hacia las orillas. Solo el suelo,
  // que es lo que se mueve: los autos quedan nítidos. uVar.w lo apaga en cuanto el teléfono baja la calidad.
  float corre = uVar.w * smoothstep(0.45, 1.1, uFre.w) * smoothstep(0.03, 0.22, 1.0 - dot(vV / dist, uFre.xyz)) * 0.30;
  vec2 ec = vec2(0.25, asfalto ? 0.25 : 0.1667), pc = vec2(0.0, corre * ec.y), pt = normalize(uFre.xz) * corre * 0.17;
  vec2 cx = vx * ec, cy = vy * ec, tx = gx * 0.17, ty = gy * 0.17;
  vec4 cam = una(lee(uCamA, uc, pc, cx, cy), uCapas.x), ter = una(lee(uTerA, ut, pt, tx, ty), uCapas.y);
  if (uCapas.x != uCapas.z) cam = junta(cam, una(lee(uCamB, uc, pc, cx, cy), uCapas.z));
  if (uCapas.y != uCapas.w) ter = junta(ter, una(lee(uTerB, ut, pt, tx, ty), uCapas.w));
  // Las huellas: dos franjas más oscuras y apretadas, con surcos a lo largo.
  float hu = exp(-cua((abs(q + 0.04) - 0.36) * 6.5)) + 0.6 * exp(-cua((abs(q - 0.10) - 0.20) * 8.0));
  float surco = texture(uSuelo, vec3(vU.x * 0.9, vU.y * 0.0208333, 5.0)).r;
  if (!asfalto) cam.rgb *= 1.0 - hu * (1.0 - vB) * (0.12 + 0.34 * surco) * (uCapas.x > 9.5 ? 0.6 : 1.0);
  else {
    float raya = step(abs(abs(vU.x) - w + 0.45), 0.07) + step(abs(vU.x), 0.06) * step(0.5, fract(vU.y / 8.0));
    cam.rgb = mix(cam.rgb, vec3(0.80, 0.78, 0.70), raya * (1.0 - vB) * (0.45 + 0.4 * cam.a));
  }
  float t = smoothstep(0.30, 0.70, vM.x + (ter.a - cam.a) * 0.45 + (mancha - 0.5) * 0.3);
  vec4 b = mix(cam, ter, t);
  vec2 bulto = gBulto * (1.0 - t) * (1.0 - smoothstep(0.25, 0.6, max(vM.z, vM.w)));
  if (vM.y > 0.02) {
    vec4 r = textureLod(uRoca, ru, 0.5 * log2(max(max(dot(rx, rx), dot(ry, ry)), 1e-10)) + 8.7);
    b = mix(b, r, smoothstep(0.25, 0.75, vM.y + (r.a - 0.5) * 0.6));
  }
  float rio = 0.0, liso = 0.0, brillo = uSol.w * (1.0 - t * 0.7) * 0.32;
  if (vM.z > 0.01) {
    vec4 l = textureLod(uLodo, vW * 0.22, lej - 2.5);
    float k = smoothstep(0.30, 0.62, vM.z + (0.5 - b.a) * 0.4 + (mancha - 0.5) * 0.4);
    b = mix(b, l, k); brillo = max(brillo, k * 0.16 * (1.0 - l.a * 0.5)); 
  }
  vec3 n = normalize(normalize(vN) + vec3(bulto.x, 0.0, bulto.y));
  // Con el sol tan bajo, la cara que le da la espalda queda oscura y la otra encendida.
  float canto = clamp(1.0 + dot(bulto, normalize(uSol.xz + 0.0001)) * 1.5 * (1.0 - 0.6 * uSol.w), 0.45, 1.6);
  vec3 c = lin(b.rgb) * (0.86 + mancha * 0.36) * canto;
  // Oclusión: lo hundido del relieve queda más oscuro.
  c *= 0.91 + 0.16 * b.a;
  // Las vetas de la velocidad: ruido estirado a lo largo del camino, que pasa volando por las orillas. Se ve en cualquier teléfono.
  float vetas = smoothstep(0.38, 0.98, uFre.w) * smoothstep(0.012, 0.13, 1.0 - dot(vV / dist, uFre.xyz)) * smoothstep(70.0, 30.0, dist);
  if (vetas > 0.01) c *= 1.0 + vetas * (textureLod(uSuelo, vec3(vU.x * 0.30, vU.y * 0.007, 5.0), max(0.0, log2(max(ancho * 154.0, 1.0)))).b - 0.5) * 0.85;
#ifndef LIVIANO
  // Relieve (como un mapa de normales): se mira la altura un poquito hacia el sol, y lo que queda de espaldas se sombrea.
  float cerca = smoothstep(42.0, 9.0, dist) * (1.0 - vM.w), det = gx.x * gy.y - gx.y * gy.x;
  if (cerca > 0.01 && abs(det) > 1e-12) {
    vec2 s = uSol.xz / max(length(uSol.xz), 0.01) * 0.05;
    vec2 du = vx * ((s.x * gy.y - s.y * gy.x) / det) + vy * ((gx.x * s.y - gx.y * s.x) / det);
    float nivel = max(0.0, lej - 2.6);
    float alto = t < 0.5 ? textureLod(uCamA, uc, nivel).a - textureLod(uCamA, uc + du * ec, nivel).a : textureLod(uTerA, ut, nivel).a - textureLod(uTerA, ut + s * 0.17, nivel).a;
    float ca = t < 0.5 ? uCapas.x : uCapas.y, nieve = step(8.5, ca) * step(ca, 10.5); // La nieve es suave: casi sin grano.
    c *= 1.0 + clamp(alto * 1.0, -0.22, 0.22) * cerca * (1.0 - 0.75 * nieve) * (1.0 - uSol.w * 0.7) * (1.0 - uPiso.w * 0.6);
  }
  // La nieve tiene cristales que chispean.
  if (!asfalto && vC.b < 0.1 && abs((t < 0.5 ? uCapas.x : uCapas.y) - 9.5) < 0.9 && dist < 24.0) {
    // Cada cristal mira para un lado: se prende y se apaga según desde dónde se ve, así que al andar la nieve destella.
    vec2 g = floor(vW * 26.0); float z = fract(sin(dot(g, vec2(12.99, 78.23))) * 43758.5), z2 = fract(z * 917.3);
    float prende = 0.5 + 0.5 * sin(z2 * 60.0 + dot(vV, vec3(2.1, 3.3, 1.7)));
    c += uLuz.rgb * step(0.985, z) * prende * prende * prende * 1.5 * smoothstep(24.0, 5.0, dist) * (1.0 - uSol.w);
    // Contra el sol la nieve apretada brilla, y en lo hundido la sombra es azulada.
    c += uLuz.rgb * pow(max(dot(reflect(vV / dist, n), uSol.xyz), 0.0), 10.0) * 0.16 * b.a * (1.0 - uSol.w);
    c = mix(c, c * vec3(0.86, 0.95, 1.10), (1.0 - b.a) * 0.6);
  }
#endif
  if (vM.w > 0.01) {
    float k = smoothstep(0.42, 0.56, vM.w + (0.5 - b.a) * 0.18 + (mancha - 0.5) * 0.25);
    // Alrededor del charco la tierra está empapada: más oscura y con algo de brillo.
    float orilla = smoothstep(0.10, 0.42, vM.w) * (1.0 - k);
    c *= 1.0 - 0.42 * orilla; brillo = max(brillo, orilla * 0.20);
    k *= smoothstep(0.78, 0.95, abs(plano.y) / max(length(plano), 1e-9)); // Por la orilla empinada no sube.
    rio = step(11.5, uCapas.y) * smoothstep(0.8, 3.0, abs(vU.x) - w) * k;
    liso = k; c = mix(c, c * 0.16 + vec3(0.016, 0.034, 0.038), k); c = mix(c, vec3(0.008, 0.085, 0.115), k * smoothstep(9.0, 22.0, abs(vU.x) - w)); c = mix(c, vec3(0.012, 0.045, 0.055), rio); n = normalize(mix(n, vec3(0.0, 1.0, 0.0), k));
  }
  c *= 1.0 - 0.35 * uSol.w * (1.0 - liso);
  // Sombras de los árboles, dibujadas con las mismas manchas.
#ifdef LIVIANO
  float som = vC.r > 0.01 ? textureLod(uSuelo, vec3(vW * 0.06 + 0.3, 5.0), max(0.0, lej - 4.0)).a : 1.0;
#else
  float som = texture(uSuelo, vec3(vW * 0.035 + 0.3, 5.0)).a * 0.6 + texture(uSuelo, vec3(vW * 0.11, 5.0)).a * 0.4;
#endif
  float luz = mix(1.0, smoothstep(0.38, 0.62, som), vC.r * 1.35 * (1.0 - uSol.w));
  float dif = max(dot(n, uSol.xyz), 0.0) * luz * (1.0 - uSol.w * 0.85);
  float te = vC.b;
  c *= mix(mix(uPiso.rgb, uCielo.rgb, n.y * 0.5 + 0.5) * 1.25 + uLuz.rgb * dif + faros(vV) * (asfalto ? 2.6 : 1.3), lampara(abs(mod(vU.y + 4.0, 16.0) - 8.0), vV) * 1.7, te);
#ifndef LIVIANO
  // Rugosidad: el asfalto seco devuelve un brillo ancho contra el sol, más en lo liso que en lo áspero.
  if (asfalto) c += uLuz.rgb * pow(max(dot(reflect(vV / dist, n), uSol.xyz), 0.0), 12.0) * 0.16 * (1.0 - 0.7 * b.a) * luz * (1.0 - te) * (1.0 - uSol.w);
#endif
  float re = max(liso * liso * 0.96, brillo) * (1.0 - te);
  if (re > 0.01) {
    vec3 v = vV / dist;
    vec2 u = vW * 0.24 + vec2(uOjo.w * 0.10, uOjo.w * 0.07);
#ifdef LIVIANO
    vec3 o1 = textureLod(uSuelo, vec3(u, 5.0), max(0.0, lej - 2.0)).rgb * 2.0 - 1.0;
#else
    vec3 o1 = textureLod(uSuelo, vec3(u, 5.0), max(0.0, lej - 2.4)).rgb + textureLod(uSuelo, vec3(u.yx * 1.9 - uOjo.w * 0.11, 5.0), max(0.0, lej - 1.5)).rgb - 1.0;
#endif
    vec3 nn = normalize(n + vec3(o1.x, 0.0, o1.y) * (mix(0.22, 0.09, liso) + 0.22 * rio) * (1.0 + uSol.w));
    vec3 r = reflect(v, nn); r.y = abs(r.y) + 0.02;
    float fr = 0.07 + 0.93 * pow(1.0 - clamp(dot(-v, nn), 0.0, 1.0), 4.0);
    vec3 espejo = cielo(r) * vec3(0.80, 0.87, 0.92);
    if (liso > 0.05) {
      // Abajo del cielo se refleja el paisaje: una franja oscura y dispareja de árboles y lomas.
      float monte = textureLod(uSuelo, vec3(atan(r.x, -r.z) * 0.9, 0.37, 5.0), 2.0).a;
      espejo = mix(uPiso.rgb * 0.55 + uNiebla.rgb * 0.22, espejo, mix(1.0, smoothstep(0.0, 0.07, r.y - 0.05 - 0.16 * monte), liso * 0.85));
    }
    c = mix(c, espejo * mix(0.75, 1.0, luz), clamp(fr * re * 1.2, 0.0, 0.95) * (1.0 - 0.42 * rio));
    // El camino del sol sobre el agua: un resplandor ancho y, encima, destellos que saltan de ola en ola.
    float alSol = max(dot(r, uSol.xyz), 0.0);
    c += uLuz.rgb * pow(alSol, 20.0) * liso * 0.30 * luz * (1.0 - uSol.w);
    if (liso > 0.05 && dist < 60.0) {
      float ola = textureLod(uSuelo, vec3(vW * vec2(0.42, 0.60) + vec2(uOjo.w * 0.10, -uOjo.w * 0.08), 5.0), max(2.0, lej - 1.0)).g + textureLod(uSuelo, vec3(vW.yx * vec2(0.95, 0.70) - uOjo.w * 0.09, 5.0), max(2.0, lej - 0.5)).b;
      c += uLuz.rgb * smoothstep(1.02, 1.46, ola) * pow(alSol, 9.0) * 1.3 * liso * luz * smoothstep(60.0, 12.0, dist) * (1.0 - uSol.w);
    }
    c += uLuz.rgb * pow(max(dot(r, uSol.xyz), 0.0), 160.0) * (liso * 1.25 + brillo * 0.18) * 2.2 * luz * (1.0 - uSol.w);
  }
  o = vec4(tono(aire(c, vV * (1.0 - 0.7 * te))), 1.0);
}"""
        // El suelo del modo light: la luz se saca en las esquinas y cada punto lee dos texturas. El lodo, la roca y el agua se
        // siguen distinguiendo, porque de eso depende cómo se maneja.
        private const val V_SUELO_MIN = COMUN + """
layout(location=0) in vec3 aP; layout(location=1) in vec4 aN; layout(location=2) in vec2 aU; layout(location=3) in vec4 aM; layout(location=4) in vec4 aC;
out vec3 vV; out vec3 vL; out vec2 vU; out vec4 vM; out vec4 vC; out vec2 vW; out float vB;
void main() {
  vV = aP - uOjo.xyz; vU = aU; vM = aM; vC = aC; vB = aN.w;
  vW = aP.xz - floor(uOjo.xz * 0.001 + 0.5) * 1000.0;
  vec3 n = normalize(aN.xyz);
  vL = mix(uPiso.rgb, uCielo.rgb, n.y * 0.5 + 0.5) * 1.25 + uLuz.rgb * max(dot(n, uSol.xyz), 0.0) * (1.0 - uSol.w * 0.85) * (1.0 - 0.67 * aC.r * (1.0 - uSol.w));
  vL *= 1.0 - 0.35 * uSol.w;
  gl_Position = uVP * vec4(vV, 1.0);
}"""
        private const val F_SUELO_MIN = COMUN + """
uniform vec4 uCapas;
uniform sampler2D uCamA, uTerA, uCamB, uTerB, uRoca, uLodo;
in vec3 vV; in vec3 vL; in vec2 vU; in vec4 vM; in vec4 vC; in vec2 vW; in float vB; out vec4 o;
vec2 gBulto = vec2(0.0);
vec4 una(vec4 t, float a) {
  if (a > 10.5) {
    // Piedras trabadas, sacadas del lugar: de lejos se vuelven un solo color, para que no titilen.
    bool losa = a > 11.5;
    vec2 u = vW * (losa ? vec2(1.25, 1.25) : vec2(3.1, 4.9)); float f = floor(u.y);
    u.x += 0.5 * mod(f, 2.0) + (losa ? 0.0 : 0.16 * sin(f * 12.7));
    vec2 q = floor(u), d = u - q - 0.5, e = abs(d);
    float lejos = length(vV), ve = 1.0 - smoothstep(losa ? 25.0 : 20.0, losa ? 70.0 : 62.0, lejos), z = fract(sin(dot(mod(q, 97.0), vec2(12.99, 78.23))) * 437.5), z2 = fract(z * 71.3);
    float junta = losa ? max(smoothstep(0.46, 0.5, e.x), smoothstep(0.46, 0.5, e.y)) * ve : smoothstep(0.33, 0.50, pow(pow(e.x, 5.0) + pow(e.y, 5.0), 0.2) + 0.05 * (t.a - 0.5) + 0.03 * z2) * ve;
    vec3 k = losa ? vec3(0.60, 0.55, 0.49) : mix(mix(vec3(0.33, 0.33, 0.35), vec3(0.50, 0.47, 0.43), z), vec3(0.42, 0.40, 0.39), 1.0 - ve);
    t.rgb = k * (0.80 + 0.40 * t.a) * (0.92 + 0.22 * (z - 0.4) * ve) * (1.0 - (losa ? 0.52 : 0.74) * junta);
    // Cada adoquín es un lomo, un poco torcido y más alto o más bajo que el de al lado: así lo toma la luz.
    if (!losa) gBulto = (d * d * d * vec2(9.0, 7.0) + (vec2(z, z2) - 0.5) * 0.34) * ve * (1.0 - junta * 0.5);
    t.a = clamp(t.a * 0.4 + 0.45 - 0.45 * junta, 0.0, 1.0);
    return t;
  }
  if (a > 8.5) {
    vec3 n = vec3(0.80, 0.85, 0.92) * (0.80 + 0.26 * t.a);
    t.rgb = a > 9.5 ? mix(t.rgb * 0.9, n, 0.62 + 0.3 * smoothstep(0.75, 0.35, t.a)) : n;
  }
  return t;
}
void main() {
  bool asfalto = abs((vC.a < 0.5 ? uCapas.x : uCapas.z) - 7.0) < 0.5;
  vec2 uc = vec2(vU.x * 0.25, vU.y * (asfalto ? 0.25 : 0.1667)), ut = vW * 0.17;
  float pasa = clamp((vC.a - 0.5) * 2.5 + 0.5, 0.0, 1.0), nivel = log2(max(length(vV), 1.0));
  vec4 cam = una(texture(uCamA, uc), uCapas.x), ter = una(texture(uTerA, ut), uCapas.y);
  if (uCapas.x != uCapas.z) cam = mix(cam, una(texture(uCamB, uc), uCapas.z), pasa);
  if (uCapas.y != uCapas.w) ter = mix(ter, una(texture(uTerB, ut), uCapas.w), pasa);
  float w = vC.g * 15.94;
  if (asfalto) cam.rgb = mix(cam.rgb, vec3(0.80, 0.78, 0.70), 0.7 * (1.0 - vB) * (step(abs(abs(vU.x) - w + 0.45), 0.07) + step(abs(vU.x), 0.06) * step(0.5, fract(vU.y / 8.0))));
  else cam.rgb *= 1.0 - 0.24 * (1.0 - vB) * smoothstep(0.24, 0.04, abs(abs(vU.x / max(w, 1.0)) - 0.36));
  vec4 b = mix(cam, ter, smoothstep(0.30, 0.70, vM.x + (ter.a - cam.a) * 0.45));
  // Con el tamaño sacado de la distancia: dentro de un «si» no se puede dejar que lo calcule el teléfono.
  if (vM.y > 0.02) b = mix(b, textureLod(uRoca, vec2(vU.y * 0.125, (vV.y + uOjo.y) * 0.11 + vU.x * 0.05), max(0.0, nivel - 2.5)), smoothstep(0.25, 0.75, vM.y));
  if (vM.z > 0.01) b = mix(b, textureLod(uLodo, vW * 0.22, max(0.0, nivel - 1.5)), smoothstep(0.30, 0.62, vM.z + (0.5 - b.a) * 0.4));
  vec3 c = lin(b.rgb) * (0.94 + 0.16 * b.a) * clamp(1.0 + dot(gBulto, normalize(uSol.xz + 0.0001)) * 1.5 * (1.0 - vM.x), 0.5, 1.5);
  float agua = vM.w > 0.01 ? smoothstep(0.42, 0.56, vM.w + (0.5 - b.a) * 0.18) : 0.0;
  c *= mix(vL + faros(vV) * (asfalto ? 2.6 : 1.3), vC.b > 0.01 ? lampara(abs(mod(vU.y + 4.0, 16.0) - 8.0), vV) * 1.7 : vec3(0.0), vC.b);
  // El agua, de un solo color: el del cielo, más oscuro.
  c = mix(c, mix(uNiebla.rgb, uAlto.rgb, 0.6) * 0.42 + vec3(0.0, 0.012, 0.018), agua * 0.88);
  o = vec4(tono(aire(c, vV * (1.0 - 0.7 * vC.b))), 1.0);
}"""
        private const val V_COSA = COMUN + """
layout(location=0) in vec3 aP; layout(location=1) in vec3 aN; layout(location=2) in vec2 aU; layout(location=3) in vec4 aM; layout(location=4) in vec4 aC;
layout(location=5) in vec4 iA; layout(location=6) in vec4 iB;
out vec3 vV; out vec3 vN; out vec2 vU; out vec3 vC; flat out float vT; flat out vec3 vE; out float vL;
// El tono (la parte sin las decenas) dice más: 3 y 4, un pedazo de túnel con y sin lámpara; de 5 en adelante, con nieve.
void main() {
  float to = mod(iB.w, 10.0); vE = vec3(to > 4.9 ? 1.0 : 0.0, to > 2.5 && to < 4.5 ? to - 2.0 : 0.0, aM.z * 255.0); vL = -aP.z * iB.y;
  to = to > 4.9 ? to - 5.0 : to > 2.5 ? 1.0 : to;
  float c = cos(iA.w), s = sin(iA.w);
  vec3 p = aP * vec3(iB.x, abs(iB.x), iB.y);
  if (iB.w > 999.0 && aP.x < 0.0) p.x *= floor(iB.w * 0.001) * 0.1; // Una casa de la ciudad con menos fondo.
  p.y += -p.z * iB.z;
  vec3 n = aN * vec3(sign(iB.x), 1.0, 1.0);
  p = vec3(c * p.x - s * p.z, p.y, s * p.x + c * p.z);
  vN = vec3(c * n.x - s * n.z, n.y, s * n.x + c * n.z);
  vV = p + iA.xyz - uOjo.xyz; vU = aU; vC = aC.rgb * to; vT = floor(aM.x * 255.0 + 0.5);
  gl_Position = uVP * vec4(vV, 1.0);
}"""
        private const val F_COSA = COMUN + """
uniform sampler2DArray uSuelo; uniform sampler2D uFachadas;
in vec3 vV; in vec3 vN; in vec2 vU; in vec3 vC; flat in float vT; flat in vec3 vE; in float vL; out vec4 o;
void main() {
  vec3 n = normalize(vN), c = lin(vC);
  // Cuánto se achica la hoja, sacado afuera del «si» (ver F_SUELO).
  vec2 fx = dFdx(vU), fy = dFdy(vU);
  if (vT > 39.5 && vT < 40.5) {
    // El frente de una casa: la transparencia dice si es pared, vidrio (refleja el cielo) o vidrio con luz adentro.
    vec4 t = textureGrad(uFachadas, vU, fx, fy);
    vec3 v = normalize(vV), p = lin(t.rgb) * c;
    float vid = smoothstep(0.62, 0.42, t.a), pren = smoothstep(0.24, 0.12, t.a);
    vec3 q = p * (mix(uPiso.rgb, uCielo.rgb, n.y * 0.5 + 0.5) * 1.25 + uLuz.rgb * max(dot(n, uSol.xyz), 0.0) * (1.0 - uSol.w * 0.85) + faros(vV) * 0.8);
    vec3 r = reflect(v, n); r.y = abs(r.y) + 0.05;
    float fr = 0.12 + 0.70 * pow(1.0 - clamp(abs(dot(v, n)), 0.0, 1.0), 3.0);
    q = mix(q, cielo(r) * vec3(0.85, 0.92, 1.0), vid * (1.0 - pren) * fr);
    q += lin(t.rgb) * vec3(1.0, 0.70, 0.40) * pren * 0.46;
    o = vec4(tono(aire(q, vV)), 1.0); return;
  }
  if (vT > 42.5) {
    // El río: hondo y oscuro de cerca, y de lejos refleja el cielo, partido por las olas.
    float dist = length(vV), nv = max(0.0, log2(max(dist, 1.0)) - 3.0); vec3 v = vV / dist; vec2 m = vV.xz + uOjo.xz;
    vec3 o1 = textureLod(uSuelo, vec3(m * 0.11 + uOjo.w * vec2(0.03, 0.02), 5.0), nv).rgb + textureLod(uSuelo, vec3(m.yx * 0.27 - uOjo.w * 0.04, 5.0), nv).rgb - 1.0;
    vec3 nn = normalize(vec3(o1.x * 0.42, 1.0, o1.y * 0.42)), r = reflect(v, nn); r.y = abs(r.y) + 0.06;
    float fr = 0.05 + 0.80 * pow(1.0 - clamp(dot(-v, nn), 0.0, 1.0), 3.0);
    vec3 q = vec3(0.020, 0.075, 0.085) * (uCielo.rgb * 1.3 + uLuz.rgb * 0.5);
    q = mix(q, cielo(r) * vec3(0.62, 0.74, 0.86), fr * 0.62);
    q += uLuz.rgb * pow(max(dot(r, uSol.xyz), 0.0), 60.0) * 0.9 * (1.0 - uSol.w);
    o = vec4(tono(aire(q, vV)), 1.0); return;
  }
  if (vT > 40.5) {
    // Piedra cortada (41) o revoque (42): el grano y los chorreados del ruido, y las juntas por la medida en metros.
    vec4 g = textureGrad(uSuelo, vec3(vU * 0.31, 5.0), fx * 0.31, fy * 0.31), h = textureGrad(uSuelo, vec3(vU * vec2(0.45, 0.05) + 0.3, 5.0), fx * vec2(0.45, 0.05), fy * vec2(0.45, 0.05));
    c *= 0.74 + 0.28 * g.a + 0.26 * h.a;
    if (vT < 41.5) {
      vec2 u = vU * vec2(1.05, 2.1); u.x += 0.5 * mod(floor(u.y), 2.0);
      vec2 e = abs(fract(u) - 0.5), an = max(abs(fx) + abs(fy), vec2(0.0005)) * vec2(1.05, 2.1); vec2 q = mod(floor(u), 61.0);
      float ve = 1.0 - smoothstep(0.10, 0.40, max(an.x, an.y));
      float junta = max(smoothstep(0.488 - an.x, 0.5, e.x), smoothstep(0.478 - an.y, 0.5, e.y)) * ve;
      c *= (1.0 - 0.45 * junta) * (1.0 + (fract(sin(dot(q, vec2(12.99, 78.23))) * 437.5) - 0.5) * 0.20 * ve);
    }
  } else if (vT > 0.5) c *= lin(texture(uSuelo, vec3(vU * 0.8, vT - 1.0)).rgb) * 2.2;
  if (vE.y > 0.5) {
    float d = abs(vL - 4.0); if (vE.y > 1.5) d = 8.0 - d;
    c = vE.z > 0.5 ? (vE.y < 1.5 ? vec3(2.4, 1.9, 1.2) : vec3(0.02)) : c * lampara(d, vV);
    o = vec4(tono(aire(c, vV * 0.3)), 1.0); return;
  }
  vec3 brilla = vE.z > 0.5 ? vec3(1.0, 0.66, 0.30) * uPiso.w * 0.8 : vec3(0.0);
  c = mix(c, vec3(0.62, 0.70, 0.82), vE.x * smoothstep(0.35, 0.65, n.y));
  float dif = max(dot(n, uSol.xyz), 0.0) * (1.0 - uSol.w * 0.85);
  c *= mix(uPiso.rgb, uCielo.rgb, n.y * 0.5 + 0.5) * 1.25 + uLuz.rgb * dif + faros(vV) * 0.8;
  c += brilla;
#ifndef LIVIANO
  vec3 v = normalize(vV);
  float borde = 1.0 - clamp(abs(dot(v, n)), 0.0, 1.0);
  c += uCielo.rgb * borde * borde * borde * 0.14 * (0.4 + 0.6 * max(n.y, 0.0)); // Luz de contorno.
  float lejos = length(vV);
  if (lejos < 55.0) c *= 1.0 + (textureLod(uSuelo, vec3((vV.xz + uOjo.xz) * 0.45 + vV.y * vec2(0.17, 0.6), 5.0), 1.0).b - 0.5) * 0.75 * smoothstep(55.0, 20.0, lejos);
  c += uLuz.rgb * pow(max(dot(reflect(v, n), uSol.xyz), 0.0), 24.0) * 0.19 * (1.0 - uSol.w);
#endif
  o = vec4(tono(aire(c, vV)), 1.0);
}"""
        private const val V_MATA = COMUN + """
layout(location=5) in vec4 iA; layout(location=6) in vec4 iB;
out vec3 vV; out vec2 vU; out vec2 vT; 
void main() {
  vec2 q = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1));
  vec3 d = iA.xyz - uOjo.xyz; vec2 h = normalize(d.xz + vec2(0.0001, 0.0));
  float mece = sin(uOjo.w * 1.7 + iA.x * 0.7 + iA.z) * 0.018 * q.y * q.y * iB.x * (1.0 + uSol.w * 1.5);
  vec3 p = d + vec3(-h.y, 0.0, h.x) * ((q.x - 0.5) * iA.w + mece) + vec3(0.0, q.y * iB.x, 0.0);
  vV = p; float cel = iB.y;
  vec2 u = vec2(iB.w > 0.0 ? q.x : 1.0 - q.x, 1.0 - q.y);
  vU = (vec2(mod(cel, 4.0), floor(cel / 4.0)) + clamp(u, 0.006, 0.994)) * vec2(0.25, 0.5);
  vT = vec2(iB.z, q.y);
  gl_Position = uVP * vec4(p, 1.0);
}"""
        private const val F_MATA = COMUN + """
uniform sampler2D uPlantas;
in vec3 vV; in vec2 vU; in vec2 vT; out vec4 o;
void main() {
  vec4 t = texture(uPlantas, vU);
  if (t.a < 0.42) discard;
  float contra = max(dot(normalize(vV), uSol.xyz), 0.0);
  // De 10 en adelante, con hojas de otoño; de 5 en adelante, con nieve.
  float otono = step(9.0, vT.x), tona = vT.x - 10.0 * otono, ni = step(4.0, tona);
  vec3 c = lin(t.rgb) * (tona - 5.0 * ni) * 1.15;
  c *= mix(vec3(1.0), vec3(3.0, 1.15, 0.45), otono);
  c = mix(c, vec3(0.56, 0.64, 0.76), ni * smoothstep(0.12, 0.38, dot(t.rgb, vec3(0.33)) + vT.y * 0.12) * 0.86);
  vec3 l = uCielo.rgb * (0.75 + 0.5 * vT.y) + uLuz.rgb * (0.34 + 0.36 * vT.y + contra * contra * 0.55) * (1.0 - uSol.w * 0.85) + faros(vV) * 0.7;
  vec3 hoja = c * l;
#ifndef LIVIANO
  // Oclusión al pie, y la luz que pasa a través de las hojas cuando el sol queda detrás.
  float pasa = contra * contra; pasa *= pasa;
  hoja = hoja * (0.70 + 0.40 * smoothstep(0.0, 0.65, vT.y)) + lin(t.rgb) * vec3(1.5, 1.8, 0.55) * uLuz.rgb * pasa * (0.25 + 0.75 * vT.y) * (1.0 - ni) * (1.0 - uSol.w);
#endif
  o = vec4(tono(aire(hoja, vV)), 1.0);
}"""
        private const val V_AUTO = COMUN + """
layout(location=0) in vec3 aP; layout(location=1) in vec3 aN; layout(location=2) in vec2 aU; layout(location=3) in vec4 aM;
uniform vec4 uA[8]; uniform vec4 uRueda; uniform float uGira; uniform float uRota;
out vec3 vV; out vec3 vN; out vec2 vU; out vec3 vL; out vec3 vNL; flat out ivec2 vQ; out float vD;
void main() {
  int zona = int(aM.z * 255.0 + 0.5);
  vec3 p = aP, n = aN; vD = 0.0;
  if (uRueda.w > 0.5) {
    if (uRota > 0.5) { float r = length(p.yz); p.yz *= min(r, 0.235) / max(r, 0.001); } // Reventada: queda el rin.
    float c = cos(uGira), s = sin(uGira);
    p.yz = vec2(c * p.y - s * p.z, s * p.y + c * p.z); n.yz = vec2(c * n.y - s * n.z, s * n.y + c * n.z);
    if (uRueda.x < 0.0) { p.xz = -p.xz; n.xz = -n.xz; }
    float a = uRueda.z < 0.0 ? uA[3].w : 0.0; c = cos(a); s = sin(a);
    p.xz = vec2(c * p.x - s * p.z, s * p.x + c * p.z); n.xz = vec2(c * n.x - s * n.z, s * n.x + c * n.z);
    p += uRueda.xyz;
  } else {
    // Las abolladuras: siempre en el mismo sitio y con la misma forma según el grado (0, 1, 2 o 3).
    vec4 g = vec4(uA[4].z, uA[4].w, uA[5].x, uA[5].y) / 3.0;
    float t = smoothstep(-0.95, -2.05, p.z) * g.x, r = smoothstep(1.15, 2.05, p.z) * g.y;
    p.z += t * (0.20 + 0.11 * sin(p.x * 4.3 + 0.9)) - r * (0.13 + 0.07 * sin(p.x * 5.0 + 2.0));
    float alto = smoothstep(0.62, 0.86, p.y) * step(p.z, -0.70);
    float pli = exp(-cua((p.z + 1.38) / 0.20)) * (0.8 + 0.3 * cos(p.x * 3.1 + 0.6)) - 0.75 * exp(-cua((p.z + 1.02) / 0.16)) - 0.5 * exp(-cua((p.z + 1.78) / 0.15));
    p.y += alto * g.x * (0.17 * pli) - t * 0.07 * (0.5 + 0.5 * sin(p.x * 6.0));
    n = normalize(n + vec3(cos(p.x * 9.0 + p.y * 5.0) * 0.30, 0.0, 0.0) * (t + r) + vec3(0.0, 0.0, -6.0 * alto * g.x * (p.z + 1.38) * exp(-cua((p.z + 1.38) / 0.20)) * -0.9));
    float lado = p.x > 0.0 ? g.w : g.z, m = smoothstep(0.55, 0.9, abs(p.x)) * lado * step(p.y, 1.08) * smoothstep(1.9, 1.2, abs(p.z));
    float b = exp(-cua((p.z + 0.25) / 0.45)) + 0.8 * exp(-cua((p.z - 0.75) / 0.25)) + 0.3 * sin(p.z * 9.0);
    p.x -= sign(p.x) * m * 0.12 * b; n = normalize(n + vec3(0.0, 0.0, cos(p.z * 7.0) * 0.55) * m);
    vD = max(max(t, r), m);
    vL = p;
  }
  vL = aP; vNL = n; vU = aU; vQ = ivec2(int(aM.x * 255.0 + 0.5), zona);
  vN = uA[0].xyz * n.x + vec3(uA[0].w, uA[1].xy) * n.y + vec3(uA[1].zw, uA[2].x) * n.z;
  vV = uA[0].xyz * p.x + vec3(uA[0].w, uA[1].xy) * p.y + vec3(uA[1].zw, uA[2].x) * p.z + uA[2].yzw - uOjo.xyz;
  gl_Position = uVP * vec4(vV, 1.0);
}"""
        private const val F_AUTO = COMUN + """
uniform sampler2DArray uSuelo; uniform sampler2D uPlaca; uniform sampler2D uPintura;
uniform vec4 uA[8]; uniform vec4 uRueda;
in vec3 vV; in vec3 vN; in vec2 vU; in vec3 vL; in vec3 vNL; flat in ivec2 vQ; in float vD; out vec4 o;
float trazo(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
void main() {
  vec3 n = normalize(vN), v = normalize(vV); if (dot(n, v) > 0.0) n = -n;
  vec3 r = reflect(v, n);
  float gr = vQ.y == 0 ? uA[4].z : vQ.y == 1 ? uA[4].w : vQ.y == 2 ? uA[5].x : uA[5].y;
  float ra = texture(uSuelo, vec3(vL.zy * vec2(0.45, 1.3) + vL.x * 0.3, 5.0)).r, mu = texture(uSuelo, vec3(vL.zy * 0.6 + vL.x * 0.4, 5.0)).a;
  float nv = clamp(dot(-v, n), 0.0, 1.0), fr = pow(1.0 - nv, 5.0), re = 0.0, esp = 0.0, laca = 0.0; vec3 c = vec3(0.02), luz = vec3(0.0);
  vec4 hoja = texture(uPintura, vU);
  if (vQ.x == 0) {
    c = lin(uA[3].rgb);
    // La franja, a un lado, por encima de todo el auto y bajando por atrás.
    float x = vL.x + 0.34;
    if (abs(x) < 0.15 && (vNL.y > 0.55 || vL.z > 1.99)) c = abs(x) < 0.115 ? lin(uA[7].yzw) : vec3(0.015);
    // Las líneas de puertas, capó y maletero.
    float lin1 = 0.0;
    if (abs(vNL.x) > 0.6 && vL.y > 0.30 && vL.y < 0.93) lin1 = max(smoothstep(0.012, 0.005, abs(vL.z + 0.66 - (vL.y - 0.6) * 0.12)), smoothstep(0.012, 0.005, abs(vL.z - 0.42 - (vL.y - 0.6) * 0.25)));
    if (vNL.y > 0.8 && vL.y < 1.07) lin1 = max(lin1, smoothstep(0.012, 0.005, abs(abs(vL.x) - 0.70)) * step(0.9, abs(vL.z)));
    if (vL.z > 1.95 && abs(vL.x) < 0.72) lin1 = max(lin1, smoothstep(0.012, 0.005, abs(vL.y - 0.93)));
    c *= 1.0 - lin1 * 0.85;
    float ray = smoothstep(0.80 - gr * 0.11, 0.90 - gr * 0.11, ra) * step(0.5, gr) * step(vL.y, 1.12);
    c = mix(c, vec3(0.20, 0.20, 0.21) * (0.5 + mu), ray * 0.85);
    c *= 1.0 - vD * 0.30;
    // Metalizada: de frente el color es vivo y hacia el canto se hunde (después vuelve el reflejo).
    c *= 0.74 + 0.48 * nv * nv;
    // La sombra dentro de los guardafangos.
    float arco = length(vec2(vL.z + (vL.z < 0.0 ? 1.27 : -1.25), vL.y - 0.34));
    c *= 1.0 - 0.55 * smoothstep(0.66, 0.42, arco) * step(0.55, abs(vL.x));
    re = 0.10 + 0.75 * fr; esp = 1.0 - ray * 0.7;
  } else if (vQ.x == 1) { c = vec3(0.017); re = 0.03 + 0.3 * fr; esp = 0.25; }
  else if (vQ.x == 2) {
    c = vec3(0.010, 0.013, 0.016); re = 0.10 + 0.85 * fr; esp = 1.3;
    if (gr > 1.5) {
      // Vidrio estrillado: con grado 2 unas grietas, con grado 3 blanco de lado a lado.
      vec2 u = vQ.y < 2 ? vec2(vL.x * 0.55 + 0.42, (vL.y - 0.95) * 1.1 + 0.36) : vec2(vL.z * 0.62 + 0.55, (vL.y - 0.95) * 1.5 + 0.25);
      float g = texture(uSuelo, vec3(u, 8.0)).r;
      if (gr > 2.5) g = max(g, texture(uSuelo, vec3(u * 2.3 + 0.37, 8.0)).r * 0.9);
      c = mix(c, vec3(0.50, 0.56, 0.58), min(1.0, g * 1.2) + (gr > 2.5 ? 0.16 : 0.0)); re *= 0.55;
    }
  } else if (vQ.x == 3 || vQ.x == 4) {
    // Con grado 2 se apaga el foco de un lado; con grado 3, los dos.
    bool roto = gr > 2.5 || (gr > 1.5 && vL.x > 0.0);
    if (roto) { c = vQ.x == 3 ? vec3(0.05, 0.004, 0.004) : vec3(0.06); c *= 0.4 + texture(uSuelo, vec3(vL.xy * 2.0, 8.0)).r * 2.0; re = 0.05; }
    else if (vQ.x == 3) { c = vec3(0.35, 0.01, 0.01); luz = vec3(1.0, 0.035, 0.02) * (0.55 + 2.6 * uA[4].y); re = 0.05; }
    else { c = vec3(0.7); luz = vec3(1.0, 0.93, 0.78) * (0.35 + 1.6 * uA[6].w); re = 0.1; }
  } else if (vQ.x == 10) {
    // La edición especial: blanca, con la M roja sobre la punta y el 5 en los costados.
    c = lin(uA[3].rgb);
    vec3 rojo = vec3(0.55, 0.004, 0.008), oro = vec3(0.85, 0.50, 0.015);
    if (abs(vNL.y) > 0.25 && vL.y > 0.33 && vL.z < -0.70) {
      vec2 p = vec2(abs(vL.x), -vL.z);
      float m = min(trazo(p, vec2(0.76, 0.74), vec2(0.62, 1.86)), trazo(p, vec2(0.62, 1.86), vec2(0.0, 1.06)));
      c = mix(c, rojo, smoothstep(0.095, 0.078, m));
    }
    vec2 p = vec2(-(vL.z - 0.04) * sign(vL.x), vL.y - 0.47) / 0.205;
    if (abs(vNL.x) > 0.3 && abs(vL.x) > 0.6 && dot(p, p) < 1.0) {
      float cinco = min(min(trazo(p, vec2(0.34, 0.54), vec2(-0.28, 0.54)), trazo(p, vec2(-0.28, 0.54), vec2(-0.32, 0.06))), min(trazo(p, vec2(-0.32, 0.06), vec2(0.12, 0.13)), trazo(p, vec2(0.12, 0.13), vec2(0.34, -0.14))));
      cinco = min(cinco, min(trazo(p, vec2(0.34, -0.14), vec2(0.17, -0.50)), trazo(p, vec2(0.17, -0.50), vec2(-0.34, -0.48))));
      c = dot(p, p) > 0.66 ? oro : mix(rojo, oro, smoothstep(0.17, 0.12, cinco));
    }
    float ray = smoothstep(0.80 - gr * 0.11, 0.90 - gr * 0.11, ra) * step(0.5, gr) * step(vL.y, 1.12);
    c = mix(c, vec3(0.20, 0.20, 0.21) * (0.5 + mu), ray * 0.85);
    c *= (1.0 - vD * 0.30) * (0.80 + 0.22 * nv * nv);
    float arco = length(vec2(vL.z + (vL.z < 0.0 ? 1.27 : -1.25), vL.y - 0.34));
    c *= 1.0 - 0.45 * smoothstep(0.66, 0.42, arco) * step(0.55, abs(vL.x));
    re = 0.09 + 0.7 * fr; esp = 1.0 - ray * 0.7;
  } else if (vQ.x == 14) {
    // Los autos con nombre: la hoja trae el color, y en la transparencia si es esmalte, plástico o vidrio.
    float vid = smoothstep(0.66, 0.58, hoja.a), liso = smoothstep(0.80, 0.94, hoja.a);
    c = lin(hoja.rgb);
    float ray = smoothstep(0.80 - gr * 0.11, 0.90 - gr * 0.11, ra) * step(0.5, gr) * step(vL.y, 1.12) * (1.0 - vid);
    c = mix(c, vec3(0.20, 0.20, 0.21) * (0.5 + mu), ray * 0.85);
    c *= 1.0 - vD * 0.30 * (1.0 - vid);
    // El esmalte: vivo de frente, más hondo hacia el canto, y encima la laca.
    c *= mix(1.0, 0.84 + 0.36 * nv * nv, liso);
    float arco = length(vec2(vL.z + (vL.z < 0.0 ? 1.27 : -1.25), vL.y - 0.34));
    c *= 1.0 - 0.55 * smoothstep(0.66, 0.42, arco) * step(0.55, abs(vL.x));
    laca = liso * (1.0 - ray);
    re = mix(0.03 + 0.25 * fr, 0.12 + 0.66 * fr, laca); esp = mix(0.25, 1.35, laca);
    if (vid > 0.0) {
      re = mix(re, 0.10 + 0.85 * fr, vid); esp = mix(esp, 1.3, vid);
      if (gr > 1.5) {
        vec2 u = vQ.y < 2 ? vec2(vL.x * 0.55 + 0.42, (vL.y - 0.95) * 1.1 + 0.36) : vec2(vL.z * 0.62 + 0.55, (vL.y - 0.95) * 1.5 + 0.25);
        float g = texture(uSuelo, vec3(u, 8.0)).r;
        if (gr > 2.5) g = max(g, texture(uSuelo, vec3(u * 2.3 + 0.37, 8.0)).r * 0.9);
        c = mix(c, vec3(0.50, 0.56, 0.58), (min(1.0, g * 1.2) + (gr > 2.5 ? 0.16 : 0.0)) * vid); re *= 1.0 - 0.45 * vid;
      }
    }
  } else if (vQ.x == 11) { c = vec3(0.30, 0.006, 0.010); re = 0.04 + 0.2 * fr; esp = 0.3; }
  else if (vQ.x == 12) { c = vec3(0.008, 0.045, 0.30); re = 0.02; }
  else if (vQ.x == 13) { c = vec3(0.50, 0.22, 0.12); re = 0.01; }
  else if (vQ.x == 15) {
    // El stop ahumado: apagado se adivina, un rojo muy oscuro detrás del papel; al frenar se enciende la línea roja.
    bool roto = gr > 2.5 || (gr > 1.5 && vL.x > 0.0);
    c = vec3(0.180, 0.012, 0.012); re = 0.08 + 0.5 * fr; esp = 0.8;
    if (!roto) luz = vec3(1.0, 0.012, 0.010) * (0.075 + 1.9 * uA[4].y);
  } else if (vQ.x == 16 || vQ.x == 17) {
    // Las luces de policía: destellan dos veces las rojas y luego dos las azules, sin parar (el mismo compás de patrulla() en escena.dart).
    bool rojo = vQ.x == 16; float t = fract(uOjo.w / 0.72 + (rojo ? 0.0 : 0.5));
    float late = t < 0.20 || (t > 0.27 && t < 0.47) ? 1.0 : 0.0;
    vec2 q = vec2(fract(vU.x * 3.0) - 0.5, vU.y - 0.5);
    float foco = smoothstep(0.45, 0.10, length(q));
    c = rojo ? vec3(0.10, 0.002, 0.002) : vec3(0.002, 0.010, 0.12); re = 0.06;
    luz = (rojo ? vec3(1.0, 0.03, 0.02) : vec3(0.03, 0.16, 1.0)) * (1.5 + 1.8 * foco) * late + vec3(0.70) * foco * foco * late;
  } else if (vQ.x == 18) {
    // La fibra de carbono: el tejido en diagonal, que de lejos se vuelve parejo; encima, laca.
    vec3 an = abs(vNL);
    vec2 u = (an.y > an.x && an.y > an.z ? vL.xz : an.x > an.z ? vL.zy : vL.xy) / 0.019, g = floor(u);
    float hilo = step(1.5, mod(g.x + g.y, 4.0)), cerca = clamp(1.9 - 1.6 * max(fwidth(u.x), fwidth(u.y)), 0.0, 1.0);
    c = vec3(mix(0.024, mix(0.009, 0.044, hilo), cerca)); re = 0.06 + 0.45 * fr; esp = 0.8;
  }
  else if (vQ.x == 5) { c = vec3(0.16); re = 0.45; esp = 1.0; }
  else if (vQ.x == 6) { c = lin(texture(uPlaca, vU).rgb); re = 0.03; luz = c * 0.22; }
  else if (vQ.x == 7) { c = vec3(0.013) * (0.7 + 0.6 * step(0.5, fract(vU.x * 9.0))); re = 0.02; }
  else if (vQ.x == 8) {
    float d = length(vU), a = atan(vU.y, vU.x), ray = abs(fract(a * 0.79577 + 0.5) - 0.5) / 0.79577 * d;
    float m = max(step(ray, 0.10 + 0.05 * (1.0 - d)), max(step(0.86, d), step(d, 0.20)));
    c = mix(vec3(0.004), vec3(0.42, 0.43, 0.45), m); re = 0.25 * m; esp = m;
    if (uRueda.w > 2.5) {
      // Los de rally: muchos rayos delgados, hundidos hacia el centro, del color de cada auto.
      float n6 = uA[7].z * 0.159155, w = abs(fract(a * n6 + 0.5) - 0.5) / n6 * d;
      m = max(smoothstep(0.075, 0.055, w - 0.035 * (1.0 - d)) * step(d, 0.90), max(smoothstep(0.84, 0.87, d), smoothstep(0.27, 0.24, d)));
      float tuerca = smoothstep(0.045, 0.030, abs(length(vec2(d - 0.17, fract(a * 0.79577 + 0.5) * 0.25 - 0.125)) - 0.0));
      c = mix(vec3(0.004), lin(uA[3].rgb) * (0.55 + 0.45 * d) * (1.0 - 0.6 * tuerca), m); re = 0.22 * m; esp = m;
    } else if (uRueda.w > 1.5) {
      // Rin cromado con seis huecos redondos.
      float g = floor(a / 1.0472 + 0.5) * 1.0472;
      float metal = smoothstep(0.15, 0.19, length(vU - 0.56 * vec2(cos(g), sin(g))));
      c = mix(vec3(0.004), vec3(0.60, 0.62, 0.65), metal); re = 0.5 * metal; esp = metal;
    }
  } else c = vec3(0.003);
  // El BMW (-8) es negro de noche y de día: refleja el cielo mucho menos que los demás, y el sol igual.
  float brillo = uA[7].y < -7.5 && uA[7].y > -8.5 ? 0.36 : 1.0; re *= brillo; laca *= brillo;
  // El barro y el polvo: abajo y atrás, más con cada charco de lodo.
  float su = clamp(uA[6].x * 1.7 * (1.15 - vL.y * 0.75 + (vL.z > 1.6 ? 0.25 : 0.0)) - 0.25 + (mu - 0.5) * 0.7, 0.0, 0.92);
  if (uRueda.w > 0.5) su = clamp(uA[6].x * 0.9 + (mu - 0.5) * 0.4, 0.0, 0.8);
  if (vQ.x == 3 || vQ.x == 4 || vQ.x == 6 || (vQ.x > 14 && vQ.x < 18)) su *= 0.35; if (vQ.x == 2) su *= 0.5;
  c = mix(c, vec3(0.17, 0.105, 0.062), su); re *= 1.0 - su * 0.9; esp *= 1.0 - su;
  float te = max(0.0, -uA[6].y), som = te > 0.0 ? 1.0 - te : uA[6].y, dif = max(dot(n, uSol.xyz), 0.0) * som * (1.0 - uSol.w * 0.85);
  float oc = clamp(0.35 + vL.y * 0.9, 0.0, 1.0); if (uRueda.w > 0.5) oc = 0.6;
  c *= (mix(uPiso.rgb, uCielo.rgb, n.y * 0.5 + 0.5) * 1.35 * (1.0 - 0.62 * te) + uLuz.rgb * dif + faros(vV) * 0.7) * oc;
#ifdef MINIMO
  c += mix(uPiso.rgb, uCielo.rgb, smoothstep(-0.1, 0.4, r.y)) * re * oc * (1.0 - 0.78 * te);
#else
  vec3 amb = r.y > 0.0 ? cielo(r) : mix(uNiebla.rgb * 0.55, uPiso.rgb * 0.9, min(1.0, -r.y * 3.0));
  amb = mix(amb, uPiso.rgb * 1.1, smoothstep(0.16, 0.02, abs(r.y - 0.05)) * 0.55);
  c += amb * re * oc * (1.0 - 0.78 * te);
  c += uLuz.rgb * (pow(max(dot(r, uSol.xyz), 0.0), 90.0) * 1.6 + pow(max(dot(r, uSol.xyz), 0.0), 9.0) * 0.06) * esp * som * (1.0 - uSol.w);
  // Luz de contorno, que despega el auto del fondo, y la laca: un reflejo del cielo arriba y el punto del sol.
  float canto = (1.0 - nv) * (1.0 - nv), brilla = max(dot(r, uSol.xyz), 0.0);
  c += mix(uCielo.rgb, uLuz.rgb, 0.4) * canto * (1.0 - nv) * (vQ.x == 0 ? 0.55 : 0.18 * brillo + 0.30 * laca) * oc * (1.0 - su) * (1.0 - 0.75 * te);
  c += uCielo.rgb * smoothstep(0.30, 0.90, r.y) * 0.09 * brillo * esp * (1.0 - 0.8 * te);
  c += uLuz.rgb * pow(brilla, 500.0) * 3.0 * esp * som * (1.0 - uSol.w);
  // La laca de los autos con nombre: el horizonte se refleja como una línea, y el sol deja su halo.
  if (laca > 0.0) {
    float limpio = laca * (1.0 - su) * (1.0 - 0.8 * te);
    c += uCielo.rgb * smoothstep(0.02, 0.10, r.y) * smoothstep(0.55, 0.12, r.y) * (0.05 + 0.30 * fr) * limpio;
    c += uLuz.rgb * pow(brilla, 28.0) * 0.16 * som * limpio * (1.0 - uSol.w);
  }
#endif
  c += luz * (1.0 - su * 0.7);
  o = vec4(tono(aire(c, vV * (1.0 - 0.7 * te))), 1.0);
}"""
        // El auto del Ultra light: los mismos colores, dibujos, golpes, barro y luces, sin las cuentas de brillos y reflejos finos.
        private const val F_AUTO_MIN = COMUN + """
uniform sampler2DArray uSuelo; uniform sampler2D uPlaca; uniform sampler2D uPintura;
uniform vec4 uA[8]; uniform vec4 uRueda;
in vec3 vV; in vec3 vN; in vec2 vU; in vec3 vL; in vec3 vNL; flat in ivec2 vQ; in float vD; out vec4 o;
void main() {
  vec3 n = normalize(vN), v = normalize(vV); if (dot(n, v) > 0.0) n = -n;
  float gr = vQ.y == 0 ? uA[4].z : vQ.y == 1 ? uA[4].w : vQ.y == 2 ? uA[5].x : uA[5].y;
  float nv = clamp(dot(-v, n), 0.0, 1.0), fr = (1.0 - nv) * (1.0 - nv); fr *= fr;
  // La mancha solo hace falta si va sucio o golpeado.
  float mu = uA[6].x > 0.02 || gr > 0.5 ? textureLod(uSuelo, vec3(vL.zy * 0.6 + vL.x * 0.4, 5.0), 1.0).a : 0.5;
  float re = 0.02; vec3 c = vec3(0.02), luz = vec3(0.0);
  vec4 hoja = texture(uPintura, vU);
  if (vQ.x == 14) {
    float vid = smoothstep(0.66, 0.58, hoja.a), liso = smoothstep(0.80, 0.94, hoja.a);
    c = lin(hoja.rgb) * mix(1.0, 0.84 + 0.36 * nv * nv, liso);
    if (gr > 0.5) {
      float ra = textureLod(uSuelo, vec3(vL.zy * vec2(0.45, 1.3) + vL.x * 0.3, 5.0), 1.0).r;
      c = mix(c, vec3(0.20, 0.20, 0.21) * (0.5 + mu), smoothstep(0.80 - gr * 0.11, 0.90 - gr * 0.11, ra) * step(vL.y, 1.12) * (1.0 - vid) * 0.85);
      c *= 1.0 - vD * 0.30 * (1.0 - vid);
      if (gr > 1.5 && vid > 0.0) {
        vec2 u = vQ.y < 2 ? vec2(vL.x * 0.55 + 0.42, (vL.y - 0.95) * 1.1 + 0.36) : vec2(vL.z * 0.62 + 0.55, (vL.y - 0.95) * 1.5 + 0.25);
        c = mix(c, vec3(0.50, 0.56, 0.58), (min(1.0, textureLod(uSuelo, vec3(u, 8.0), 0.0).r * 1.2) + (gr > 2.5 ? 0.30 : 0.0)) * vid);
      }
    }
    re = mix(mix(0.03 + 0.25 * fr, 0.12 + 0.66 * fr, liso), 0.10 + 0.85 * fr, vid);
  } else if (vQ.x == 1) c = vec3(0.017);
  else if (vQ.x == 2) { c = vec3(0.010, 0.013, 0.016); re = 0.10 + 0.85 * fr; if (gr > 1.5) c = mix(c, vec3(0.50, 0.56, 0.58), gr > 2.5 ? 0.45 : 0.20); }
  else if (vQ.x == 3 || vQ.x == 4) {
    // Con grado 2 se apaga el foco de un lado; con grado 3, los dos.
    if (gr > 2.5 || (gr > 1.5 && vL.x > 0.0)) c = vQ.x == 3 ? vec3(0.030, 0.003, 0.003) : vec3(0.035);
    else if (vQ.x == 3) { c = vec3(0.35, 0.01, 0.01); luz = vec3(1.0, 0.035, 0.02) * (0.55 + 2.6 * uA[4].y); }
    else { c = vec3(0.7); luz = vec3(1.0, 0.93, 0.78) * (0.35 + 1.6 * uA[6].w); }
  }
  else if (vQ.x == 5) { c = vec3(0.16); re = 0.45; }
  else if (vQ.x == 6) { c = lin(texture(uPlaca, vU).rgb); luz = c * 0.22; }
  else if (vQ.x == 7) c = vec3(0.013) * (0.7 + 0.6 * step(0.5, fract(vU.x * 9.0)));
  else if (vQ.x == 8) {
    float d = length(vU), n6 = uA[7].z * 0.159155, w = abs(fract(atan(vU.y, vU.x) * n6 + 0.5) - 0.5) / n6 * d;
    float m = max(smoothstep(0.075, 0.055, w - 0.035 * (1.0 - d)) * step(d, 0.90), max(smoothstep(0.84, 0.87, d), smoothstep(0.27, 0.24, d)));
    c = mix(vec3(0.004), lin(uA[3].rgb) * (0.55 + 0.45 * d), m); re = 0.22 * m;
  }
  else if (vQ.x == 0 || vQ.x == 10) { c = lin(uA[3].rgb); re = 0.10 + 0.7 * fr; }
  else if (vQ.x == 11) c = vec3(0.30, 0.006, 0.010);
  else if (vQ.x == 12) c = vec3(0.008, 0.045, 0.30);
  else if (vQ.x == 13) c = vec3(0.50, 0.22, 0.12);
  else if (vQ.x == 15) {
    c = vec3(0.180, 0.012, 0.012); re = 0.08 + 0.5 * fr;
    if (!(gr > 2.5 || (gr > 1.5 && vL.x > 0.0))) luz = vec3(1.0, 0.012, 0.010) * (0.075 + 1.9 * uA[4].y);
  } else if (vQ.x == 16 || vQ.x == 17) {
    // El mismo compás de F_AUTO y de patrulla() en escena.dart.
    bool rojo = vQ.x == 16; float t = fract(uOjo.w / 0.72 + (rojo ? 0.0 : 0.5));
    float late = t < 0.20 || (t > 0.27 && t < 0.47) ? 1.0 : 0.0, foco = smoothstep(0.45, 0.10, length(vec2(fract(vU.x * 3.0) - 0.5, vU.y - 0.5)));
    c = rojo ? vec3(0.10, 0.002, 0.002) : vec3(0.002, 0.010, 0.12);
    luz = (rojo ? vec3(1.0, 0.03, 0.02) : vec3(0.03, 0.16, 1.0)) * (1.5 + 1.8 * foco) * late + vec3(0.70) * foco * foco * late;
  } else if (vQ.x == 18) {
    vec3 an = abs(vNL);
    vec2 u = (an.y > an.x && an.y > an.z ? vL.xz : an.x > an.z ? vL.zy : vL.xy) / 0.019, g = floor(u);
    c = vec3(mix(0.024, mix(0.009, 0.044, step(1.5, mod(g.x + g.y, 4.0))), clamp(1.9 - 1.6 * max(fwidth(u.x), fwidth(u.y)), 0.0, 1.0))); re = 0.06 + 0.45 * fr;
  } else c = vec3(0.003);
  if (uA[7].y < -7.5 && uA[7].y > -8.5) re *= 0.36; // El BMW refleja mucho menos.
  float su = 0.0;
  if (uA[6].x > 0.02) {
    su = uRueda.w > 0.5 ? clamp(uA[6].x * 0.9 + (mu - 0.5) * 0.4, 0.0, 0.8) : clamp(uA[6].x * 1.7 * (1.15 - vL.y * 0.75 + (vL.z > 1.6 ? 0.25 : 0.0)) - 0.25 + (mu - 0.5) * 0.7, 0.0, 0.92);
    if (vQ.x == 3 || vQ.x == 4 || vQ.x == 6 || (vQ.x > 14 && vQ.x < 18)) su *= 0.35; if (vQ.x == 2) su *= 0.5;
    c = mix(c, vec3(0.17, 0.105, 0.062), su); re *= 1.0 - su * 0.9;
  }
  float te = max(0.0, -uA[6].y), som = te > 0.0 ? 1.0 - te : uA[6].y, oc = uRueda.w > 0.5 ? 0.6 : clamp(0.35 + vL.y * 0.9, 0.0, 1.0);
  c *= (mix(uPiso.rgb, uCielo.rgb, n.y * 0.5 + 0.5) * 1.35 * (1.0 - 0.62 * te) + uLuz.rgb * max(dot(n, uSol.xyz), 0.0) * som * (1.0 - uSol.w * 0.85) + faros(vV) * 0.7) * oc;
  c += mix(uPiso.rgb, uCielo.rgb, smoothstep(-0.1, 0.4, reflect(v, n).y)) * re * oc * (1.0 - 0.78 * te) + luz * (1.0 - su * 0.7);
  o = vec4(tono(c), 1.0); // Está pegado a la cámara: la niebla no se le nota.
}"""
        private const val V_SOMBRA = COMUN + """
uniform vec4 uA[8]; out vec2 vU; out vec3 vV;
void main() {
  vec2 q = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1)) * 2.0 - 1.0; vU = q;
  vec3 f = vec3(uA[1].zw, uA[2].x), r = uA[0].xyz;
  vec3 p = uA[2].yzw + r * q.x * 1.45 + f * q.y * 2.65 - vec3(uSol.x, 0.0, uSol.z) * 0.35 * (1.0 - uSol.w);
  p.y = uA[7].x + dot(vec2(q.x * 1.45, q.y * 2.65), vec2(r.y, f.y)) * uA[6].z + 0.07;
  vV = p - uOjo.xyz; gl_Position = uVP * vec4(vV, 1.0); gl_Position.z -= 0.0012 * gl_Position.w;
}"""
        private const val F_SOMBRA = COMUN + """
in vec2 vU; in vec3 vV; out vec4 o;
void main() {
  vec2 q = abs(vU), caucho = (q - vec2(0.55, 0.475)) * vec2(4.2, 6.5);
  float a = max(smoothstep(1.0, 0.28, q.x) * smoothstep(1.0, 0.48, q.y) * 0.70, 0.86 * exp(-dot(caucho, caucho)));
  o = vec4(uNiebla.rgb * 0.02, a * exp(-length(vV) * uNiebla.w * 1.5));
}"""
        private const val V_PART = COMUN + """
layout(location=5) in vec4 iA; layout(location=6) in vec4 iB; layout(location=7) in vec2 iC;
out vec2 vU; out vec2 vG; out vec4 vC; out vec3 vV; flat out vec2 vK;
void main() {
  vec2 q = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1)) * 2.0 - 1.0; vU = q; vG = q; vC = iB; vK = iC;
  vec3 p = iA.xyz - uOjo.xyz; if (iC.x < 0.5) p.y += iA.w * 0.55; // El polvo se apoya en el piso: no se corta.
  if (iC.x > 5.5) { // Una huella: acostada en el suelo, a lo largo de su rumbo (iB.r es la cuesta).
    vec3 e = vec3(sin(iC.y), 0.0, -cos(iC.y)), l = vec3(cos(iC.y), 0.0, sin(iC.y));
    p += e * q.y * iA.w + l * q.x * 0.13 + vec3(0.0, iB.r * q.y * iA.w, 0.0);
    vV = p; gl_Position = uVP * vec4(p, 1.0); gl_Position.z -= 0.0010 * gl_Position.w; return;
  }
  if (iC.x > 4.5) { // La llamarada de un escape: un chorro hacia atrás del auto (iC.y es su rumbo).
    vec3 e = vec3(-sin(iC.y), 0.0, cos(iC.y)), l = normalize(cross(e, p));
    p += e * (q.y * 0.5 + 0.5) * iA.w + l * q.x * iA.w * 0.27;
  } else if (iC.x > 3.5) { // Fuego del turbo.
    p += uDer.xyz * q.x * iA.w + uArr.xyz * q.y * iA.w;
  } else if (iC.x > 2.5) { // Rayo de luz: una franja alta, inclinada hacia el sol.
    vec3 e = normalize(uSol.xyz + vec3(0.0, 0.25, 0.0)), l = normalize(cross(e, p));
    p += e * (q.y * 0.5 + 0.5) * 24.0 + l * q.x * iA.w;
  } else if (iC.x > 1.5) { // Chispa: se estira.
    p += uDer.xyz * q.x * iA.w * 0.22 + (uArr.xyz * cos(iC.y) + uDer.xyz * sin(iC.y)) * q.y * iA.w * 1.5;
  } else if (iC.x > 1.2) { // Gota de agua: alargada.
    p += uDer.xyz * q.x * iA.w * 0.7 + uArr.xyz * q.y * iA.w * 1.5;
  } else {
    float c = cos(iC.y), s = sin(iC.y); vG = vec2(c * q.x - s * q.y, s * q.x + c * q.y);
    p += (uDer.xyz * vG.x + uArr.xyz * vG.y) * iA.w;
  }
  vV = p; gl_Position = uVP * vec4(p, 1.0);
}"""
        private const val F_PART = COMUN + """
uniform sampler2DArray uSuelo;
in vec2 vU; in vec2 vG; in vec4 vC; in vec3 vV; flat in vec2 vK; out vec4 o;
void main() {
  float d = length(vU), a; vec3 c = vC.rgb;
  if (vK.x > 5.5) {
    a = vC.a * smoothstep(1.0, 0.55, abs(vU.x)) * exp(-length(vV) * uNiebla.w * 1.5);
    o = vec4(tono(vec3(vC.g) * (uCielo.rgb * 0.8 + uLuz.rgb * 0.5 * (1.0 - uSol.w))) * a, a); return;
  }
  if (vK.x > 4.5) {
    // Azul en la boca, amarillo, naranja y rojo en la punta, con ruido que corre para que ondee.
    float t = vU.y * 0.5 + 0.5, n = texture(uSuelo, vec3(vU.x * 0.35 + vK.y, t * 0.80 - uOjo.w * 2.6, 5.0)).a;
    float n2 = texture(uSuelo, vec3(vU.x * 0.80 - vK.y, t * 1.70 - uOjo.w * 4.3, 5.0)).a, r = (n + n2) * 0.5 - 0.5;
    float ancho = (0.45 + 0.55 * sin(min(1.0, t * 2.2) * 1.5708)) * (1.0 - t * t) + r * 1.7 * t;
    a = (1.0 - smoothstep(0.35, 1.0, abs(vU.x + r * t * 0.9) / max(ancho, 0.02))) * (1.0 - smoothstep(0.50, 1.0, t - r * 1.2));
    vec3 llama = mix(mix(vec3(0.35, 0.60, 1.0), vec3(1.0, 0.62, 0.08), smoothstep(0.02, 0.20, t)), vec3(1.0, 0.20, 0.0), smoothstep(0.22, 0.68, t + r));
    llama += vec3(0.8, 0.75, 0.55) * (1.0 - smoothstep(0.0, 0.40, abs(vU.x))) * (1.0 - smoothstep(0.02, 0.38, t));
    // Suma luz y además tapa un poco: sobre la arena clara el naranja y el rojo no se lavan.
    o = vec4(llama * a * vC.a * 1.45, a * vC.a * 0.6); return;
  }
  if (vK.x > 3.5) {
    a = max(0.0, 1.0 - d); a *= a; o = vec4((c * 1.4 + a * 0.8) * a * vC.a, 0.0); return;
  }
  if (vK.x > 2.5) {
    a = (1.0 - vU.x * vU.x) * smoothstep(-1.0, -0.4, vU.y) * smoothstep(1.0, 0.0, vU.y); a *= a;
    o = vec4(uLuz.rgb * a * vC.a * smoothstep(4.0, 16.0, length(vV)) * smoothstep(110.0, 40.0, length(vV)), 0.0); return;
  }
  if (d > 1.0) discard;
  if (vK.x > 1.5) { a = (1.0 - d) * vC.a; o = vec4(c * a * 2.0, a * 0.2); return; }
  if (vK.x > 1.2) { // Gota de agua: transparente, con el borde claro y un brillo del sol.
    a = smoothstep(1.0, 0.4, d) * vC.a * 0.85 * smoothstep(1.8, 4.6, length(vV));
    c = uNiebla.rgb * 0.9 + uCielo.rgb * 0.4 + uLuz.rgb * smoothstep(0.45, 0.0, length(vU - vec2(-0.2, 0.35))) * 1.6 * (1.0 - uSol.w);
    o = vec4(tono(aire(c, vV)) * a, a); return;
  }
  if (vK.x > 0.5) a = smoothstep(1.0, 0.5, d) * vC.a; // Piedrita.
  else {
    // Polvo, humo, agua pulverizada (0.25) y bancos de niebla (0.40): una bola de ruido que se revuelve y se deshace.
    bool agua = vK.x > 0.15 && vK.x < 0.32, bruma = vK.x > 0.32, nube = vK.x > 0.05 && vK.x < 0.15;
    float lejos = length(vV), n = texture(uSuelo, vec3(vU * 0.15 + vec2(0.37, 0.21) * vK.y + uOjo.w * (bruma ? 0.006 : 0.02), 5.0)).a;
#ifndef LIVIANO
    float fino = texture(uSuelo, vec3(vU * (agua ? 0.85 : 0.42) - vK.y * 0.53 + vec2(-0.03, 0.05) * uOjo.w * (bruma ? 0.15 : 1.0), 5.0)).a;
    n = mix(n, fino, agua ? 0.60 : 0.40);
#endif
    a = smoothstep(1.0, bruma ? -0.25 : nube ? 0.30 : 0.12, d + (n - 0.5) * (agua ? 1.7 : bruma ? 0.7 : 1.35)) * smoothstep(1.0, 0.72, d);
    a *= vC.a * (bruma ? smoothstep(4.0, 15.0, lejos) : nube ? smoothstep(0.8, 3.6, lejos) : smoothstep(1.6, 5.0, lejos));
    // La luz le da volumen: el lado del sol claro, el de abajo en sombra, y el borde encendido si el sol está detrás.
    vec3 h = normalize(uDer.xyz * vG.x + uArr.xyz * (vG.y + (n - 0.5) * 0.9) - uFre.xyz * sqrt(max(0.05, 1.0 - d * d)));
    float s = dot(h, uSol.xyz) * 0.5 + 0.5, tras = max(dot(vV / lejos, uSol.xyz), 0.0); tras *= tras; tras *= tras;
    float sol = 1.0 - uSol.w * 0.85;
    c = lin(c) * (uCielo.rgb * (1.30 + 0.30 * vG.y) + uLuz.rgb * (s * s * 0.85 + tras * (agua ? 1.5 : 0.8) * (1.0 - 0.6 * a)) * sol + faros(vV) * (bruma ? 0.40 : 0.28));
    if (agua) c += uLuz.rgb * smoothstep(0.62, 0.80, n) * 0.30 * sol;
    o = vec4(tono(aire(c, vV)) * a, a); return;
  }
  c = lin(c) * (uCielo.rgb * 1.5 + uLuz.rgb * 0.55 * (1.0 - uSol.w * 0.8) + faros(vV) * 0.25);
  o = vec4(tono(aire(c, vV)) * a, a);
}"""
        private const val V_LLUVIA = COMUN + """
out float vA; out vec3 vC; out vec2 vU;
float h(float n) { return fract(sin(n) * 43758.5453); }
void main() {
  float i = float(gl_InstanceID); vec2 q = vec2(float(gl_VertexID & 1) * 2.0 - 1.0, float(gl_VertexID >> 1));
  bool raya = uVar.y > 0.5; vU = vec2(0.0);
  if (uVar.y > 1.5) { // Copos: caen despacio, se mecen y con la velocidad se alargan.
    vec3 caja = vec3(24.0, 12.0, 24.0);
    vec3 b = vec3(h(i * 1.31), h(i * 2.17), h(i * 3.73)) * caja; b.y -= uOjo.w * (1.5 + h(i)); b.xz += sin(uOjo.w * 0.9 + i) * 0.4;
    vec3 p = mod(b - uOjo.xyz, caja) - caja * 0.5 + uFre.xyz * 9.0;
    vec3 e = normalize(uArr.xyz * 0.25 + uFre.xyz * uFre.w + 0.001), l = normalize(cross(e, p));
    vU = vec2(q.x, q.y * 2.0 - 1.0);
    p += e * vU.y * (0.030 + uFre.w * 0.13) + l * q.x * 0.028;
    vA = uVar.z * 0.80 * smoothstep(1.5, 4.0, length(p)) * smoothstep(20.0, 9.0, length(p)); vC = vec3(0.95);
    gl_Position = uVP * vec4(p, 1.0); return;
  }
  if (!raya) {
    vec3 caja = vec3(26.0, 14.0, 26.0);
    vec3 b = vec3(h(i * 1.31), h(i * 2.17), h(i * 3.73)) * caja; b.y -= uOjo.w * (17.0 + 5.0 * h(i));
    vec3 p = mod(b - uOjo.xyz, caja) - caja * 0.5 + uFre.xyz * 9.0;
    vec3 e = normalize(vec3(0.0, 1.0, 0.0) + uFre.xyz * uFre.w * 1.6), l = normalize(cross(e, p));
    p += e * q.y * (0.45 + uFre.w * 0.55) + l * q.x * 0.007 * max(1.0, length(p) * 0.35);
    vA = uVar.z * 0.38 * smoothstep(1.2, 3.0, length(p)) * smoothstep(20.0, 8.0, length(p)); vC = uNiebla.rgb * 1.25;
    gl_Position = uVP * vec4(p, 1.0);
  } else { // Líneas de velocidad: rayas sobre la pantalla que se van por las orillas. El centro y el auto, limpios.
    float k = uOjo.w * (2.0 + 1.5 * h(i * 1.9)) + h(i * 5.7), t = fract(k), s = i * 7.1 + mod(floor(k), 61.0) * 13.7;
    float a = (i + h(s)) / 72.0 * 6.2832, fuerza = smoothstep(0.34, 0.92, uFre.w), alto = uArr.w / uDer.w;
    vec2 d = vec2(cos(a), sin(a)), n = normalize(vec2(-d.y * alto, d.x));
    float r = 0.66 + 0.30 * h(s * 1.3) + t * 0.55, largo = (0.16 + 0.34 * h(s * 2.1)) * (0.4 + 0.6 * fuerza);
    vec2 p = d * (r + q.y * largo) + vec2(n.x * alto, n.y) * q.x * (0.0026 + 0.0068 * q.y);
    // Abajo al medio casi no van: ahí están el auto y los mandos.
    vA = fuerza * 0.85 * (1.0 - 0.45 * uPiso.w) * smoothstep(0.0, 0.25, t) * smoothstep(1.0, 0.6, t) * (0.2 + 0.8 * q.y) * smoothstep(0.88, 0.55, -d.y);
    vC = uNiebla.rgb * 0.9 + 0.45; vU = vec2(q.x * 0.8, 0.0);
    gl_Position = vec4(p, -0.999, 1.0);
  }
}"""
        private const val F_LLUVIA = COMUN + """
in float vA; in vec3 vC; in vec2 vU; out vec4 o;
void main() { float a = vA * smoothstep(1.0, 0.3, length(vU)); o = vec4(tono(vC) * a, a); }"""
        private const val V_BORRON = COMUN + """
out vec2 vU;
void main() { vU = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2)); gl_Position = vec4(vU * 2.0 - 1.0, 0.0, 1.0); }"""
        private const val F_BORRON = COMUN + """
uniform sampler2D uFoto; uniform float uFuerza;
in vec2 vU; out vec4 o;
void main() {
  // Nada en el medio ni sobre el auto, que se ven nítidos; más hacia las orillas.
  float m = smoothstep(0.16, 0.46, length(vec2(vU.x - 0.5, (vU.y - 0.37) * 0.72))) * uFuerza;
  if (m < 0.02) discard;
#ifdef LIVIANO
  const int N = 5;
#else
  const int N = 8;
#endif
  vec2 d = (vU - vec2(0.5, 0.53)) * 0.13;
  vec3 c = vec3(0.0);
  for (int i = 0; i < N; i++) c += texture(uFoto, vU - d * (float(i) / float(N - 1))).rgb;
  o = vec4(c / float(N) * m, m);
}"""
        // Gotas en el vidrio: muchas, casi todas diminutas para que no tapen, y las grandes lejos del medio.
        private const val V_GOTA = COMUN + """
out vec2 vU; out float vA;
float h(float n) { return fract(sin(n) * 43758.5453); }
void main() {
  float i = float(gl_InstanceID), dura = 1.8 + 2.4 * h(i * 3.1), k = uOjo.w / dura + h(i * 5.3), n = floor(k), t = k - n, s = i * 17.0 + mod(n, 97.0);
  vec2 q = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1)) * 2.0 - 1.0, c = vec2(h(s * 1.7), h(s * 2.9)) * 2.0 - 1.0;
  // Una de cada seis es grande; las demás, salpicaduras, que casi no se escurren.
  float grande = step(h(i * 9.7), 0.17), r = length(c);
  c *= max(1.0, (mix(0.28, 0.60, grande) + 0.30 * h(s * 5.1)) / max(r, 0.05));
  float g = mix(0.008 + 0.012 * h(s * 4.1), 0.022 + 0.030 * h(s * 4.1) * h(s * 6.3), grande);
  float baja = t * t * (0.05 + 0.30 * h(s * 7.7)) * mix(0.25, 1.0, grande);
  c.y -= baja; c.x += c.x * uFre.w * t * 0.06;
  vA = min(1.0, t * 14.0) * smoothstep(1.0, 0.65, t) * mix(0.9, 1.0, grande);
  if (uVar.y > 2.5) { // El agua que suelta el de adelante: goterones que pegan también en el medio, duran poco y el viento abre.
    dura = 0.55 + 0.75 * h(i * 3.1); k = uOjo.w / dura + h(i * 5.3); n = floor(k); t = k - n; s = i * 23.0 + mod(n, 89.0);
    c = vec2(h(s * 1.7), h(s * 2.9) * 0.95 + 0.05) * 2.0 - 1.0; c *= 1.0 + 0.30 * t * t;
    g = 0.016 + 0.040 * h(s * 4.1) * h(s * 6.3); baja = 0.06 * t * t;
    vA = min(1.0, t * 20.0) * smoothstep(1.0, 0.45, t) * (0.55 + 0.45 * uVar.z);
  }
  vU = q;
  gl_Position = vec4(c + q * g * vec2(uArr.w / uDer.w, 1.0 + baja * 1.8), 0.0, 1.0);
}"""
        private const val F_GOTA = COMUN + """
in vec2 vU; in float vA; out vec4 o;
void main() {
  // Como un lente: adentro se ve el paisaje al revés, con el borde oscuro y un brillito arriba.
  float d = length(vU * vec2(1.0, 1.0 + 0.18 * vU.y)); if (d > 1.0) discard;
  vec3 c = mix(uPiso.rgb * 0.7, uNiebla.rgb * 1.15, smoothstep(0.5, -0.7, vU.y));
  c *= 1.0 - 0.55 * smoothstep(0.55, 1.0, d);
  float b = smoothstep(0.30, 0.05, length(vU - vec2(-0.32, 0.42)));
  float a = vA * (0.30 + 0.30 * smoothstep(0.4, 0.95, d) + 0.4 * b) * smoothstep(1.0, 0.86, d);
  o = vec4(tono(c + b * 0.9) * a, a);
}"""
    }

    private class Programa(val id: Int, nombres: List<String>) {
        val u = nombres.associateWith { glGetUniformLocation(id, it) }
        operator fun get(n: String) = u.getValue(n)
    }

    private class Trozo(val vertices: Int, val instancias: Int) {
        var orden = -1
        var matas = 0
        val cosas = IntArray(COSAS)
        val capas = FloatArray(4)
        var x = 0f; var y = 0f; var z = 0f; var radio = 0f
        var dist = 0f
    }

    private lateinit var cielo: Programa
    private lateinit var suelo: Programa
    private lateinit var cosa: Programa
    private lateinit var mata: Programa
    private lateinit var auto: Programa
    private lateinit var sombra: Programa
    private lateinit var particula: Programa
    private lateinit var lluvia: Programa
    private lateinit var gota: Programa
    private lateinit var borron: Programa
    private var texFoto = 0
    private var fotoAn = 0
    private var fotoAl = 0
    private var sinFoto = false
    private lateinit var trozos: Array<Trozo>
    private val mallaV = IntArray(MALLAS)
    private val mallaI = IntArray(MALLAS)
    private val mallaN = IntArray(MALLAS)
    private var indices = 0
    private var nIndices = 0
    private var bufEscena = 0
    private var bufCuadro = 0
    private var texSuelo = 0
    private val hojas = IntArray(8)
    private var texPlantas = 0
    private var texFachadas = 0
    private val placas = IntArray(AUTOS)
    private val pinturas = IntArray(AUTOS)
    private val f = FloatArray(FLOTANTES)
    private val bloque = ByteBuffer.allocateDirect(64 * 4).order(ByteOrder.nativeOrder()).asFloatBuffer()
    private val cuadro: FloatBuffer = ByteBuffer.allocateDirect((MAX_PARTICULAS * PARTICULA + MAX_SUELTAS * SUELTA) * 4).order(ByteOrder.nativeOrder()).asFloatBuffer()
    private var listo = false

    /** Para teléfonos básicos: los mismos colores y la misma nitidez, con menos cuentas en cada punto. */
    var liviano = false
        private set

    /** El modo light, que se escoge en el menú: lo mínimo. Va antes de [iniciar], y no se quita. */
    var minimo = false
        private set

    /** El Ultra light: además, el auto con una pintura más simple, y las matas que manda el juego ya vienen escogidas. */
    var ultra = false
        private set

    fun minimizar(ultra: Boolean = false) {
        this.ultra = ultra
        minimo = true
        liviano = true
    }

    fun aliviar() {
        if (liviano) return
        liviano = true
        if (!listo) return
        for (p in listOf(cielo, suelo, cosa, mata, auto, sombra, particula, lluvia, gota, borron)) glDeleteProgram(p.id)
        programas()
    }

    private fun programa(v: String, fr: String, vararg u: String): Programa {
        val p = glCreateProgram()
        for ((tipo, texto) in listOf(GL_VERTEX_SHADER to v, GL_FRAGMENT_SHADER to fr)) {
            val s = glCreateShader(tipo)
            glShaderSource(s, if (minimo) texto.replaceFirst("\n", "\n#define LIVIANO\n#define MINIMO\n") else if (liviano) texto.replaceFirst("\n", "\n#define LIVIANO\n") else texto)
            glCompileShader(s)
            val ok = IntArray(1)
            glGetShaderiv(s, GL_COMPILE_STATUS, ok, 0)
            check(ok[0] != 0) { "Sombreador: " + glGetShaderInfoLog(s) }
            glAttachShader(p, s)
            glDeleteShader(s)
        }
        glLinkProgram(p)
        val ok = IntArray(1)
        glGetProgramiv(p, GL_LINK_STATUS, ok, 0)
        check(ok[0] != 0) { "Programa: " + glGetProgramInfoLog(p) }
        glUniformBlockBinding(p, glGetUniformBlockIndex(p, "Escena"), 0)
        glUseProgram(p)
        for ((n, k) in listOf("uSuelo" to 0, "uPlantas" to 1, "uPlaca" to 2, "uCamA" to 3, "uTerA" to 4, "uCamB" to 5, "uTerB" to 6, "uRoca" to 7, "uLodo" to 8, "uFoto" to 9, "uPintura" to 10, "uFachadas" to 11)) {
            val l = glGetUniformLocation(p, n)
            if (l >= 0) glUniform1i(l, k)
        }
        return Programa(p, u.toList())
    }

    private fun buffer(): Int = IntArray(1).also { glGenBuffers(1, it, 0) }[0]
    private fun textura(): Int = IntArray(1).also { glGenTextures(1, it, 0) }[0]

    private fun programas() {
        cielo = programa(V_CIELO, F_CIELO)
        suelo = if (minimo) programa(V_SUELO_MIN, F_SUELO_MIN, "uCapas") else programa(V_SUELO, F_SUELO, "uCapas")
        cosa = programa(V_COSA, F_COSA)
        mata = programa(V_MATA, F_MATA)
        auto = programa(V_AUTO, if (ultra) F_AUTO_MIN else F_AUTO, "uA", "uRueda", "uGira", "uRota")
        sombra = programa(V_SOMBRA, F_SOMBRA, "uA")
        particula = programa(V_PART, F_PART)
        lluvia = programa(V_LLUVIA, F_LLUVIA)
        gota = programa(V_GOTA, F_GOTA)
        borron = programa(V_BORRON, F_BORRON, "uFuerza")
    }

    fun iniciar() {
        programas()
        trozos = Array(TROZOS) {
            val t = Trozo(buffer(), buffer())
            glBindBuffer(GL_ARRAY_BUFFER, t.vertices)
            glBufferData(GL_ARRAY_BUFFER, VERTICES * 32, null, GL_DYNAMIC_DRAW)
            glBindBuffer(GL_ARRAY_BUFFER, t.instancias)
            glBufferData(GL_ARRAY_BUFFER, MAX_INST * 32, null, GL_DYNAMIC_DRAW)
            t
        }
        indices = buffer()
        bufEscena = buffer()
        glBindBuffer(GL_UNIFORM_BUFFER, bufEscena)
        glBufferData(GL_UNIFORM_BUFFER, 64 * 4, null, GL_DYNAMIC_DRAW)
        bufCuadro = buffer()
        glBindBuffer(GL_ARRAY_BUFFER, bufCuadro)
        glBufferData(GL_ARRAY_BUFFER, cuadro.capacity() * 4, null, GL_DYNAMIC_DRAW)
        glEnable(GL_DEPTH_TEST)
        glDepthFunc(GL_LEQUAL)
        listo = true
    }

    /** Todo lo que se manda una sola vez, o de vez en cuando. [b] empieza con el número de lo que es. */
    fun recibir(b: ByteBuffer) {
        b.order(ByteOrder.LITTLE_ENDIAN)
        when (b.getInt(0)) {
            1 -> trozo(b)
            2 -> malla(b)
            3 -> imagen(b)
            4 -> {
                nIndices = b.getInt(4)
                glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, indices)
                glBufferData(GL_ELEMENT_ARRAY_BUFFER, nIndices * 2, parte(b, 8, nIndices * 2), GL_STATIC_DRAW)
            }
            5 -> for (t in trozos) t.orden = -1
        }
    }

    private fun parte(b: ByteBuffer, desde: Int, largo: Int): ByteBuffer {
        val d = b.duplicate()
        d.limit(desde + largo)
        d.position(desde)
        return d.slice()
    }

    private fun trozo(b: ByteBuffer) {
        val t = trozos[b.getInt(4)]
        t.orden = b.getInt(8)
        t.matas = b.getInt(12)
        var n = t.matas
        for (i in 0 until COSAS) {
            t.cosas[i] = b.getInt(16 + i * 4)
            n += t.cosas[i]
        }
        val c = 16 + COSAS * 4
        val datos = c + 32
        for (i in 0 until 4) t.capas[i] = b.getInt(c + i * 4).toFloat()
        t.x = b.getFloat(c + 16); t.y = b.getFloat(c + 20); t.z = b.getFloat(c + 24); t.radio = b.getFloat(c + 28)
        glBindBuffer(GL_ARRAY_BUFFER, t.vertices)
        glBufferSubData(GL_ARRAY_BUFFER, 0, VERTICES * 32, parte(b, datos, VERTICES * 32))
        if (n > 0) {
            glBindBuffer(GL_ARRAY_BUFFER, t.instancias)
            glBufferSubData(GL_ARRAY_BUFFER, 0, minOf(n, MAX_INST) * 32, parte(b, datos + VERTICES * 32, minOf(n, MAX_INST) * 32))
        }
    }

    private fun malla(b: ByteBuffer) {
        val k = b.getInt(4)
        val nv = b.getInt(8)
        val ni = b.getInt(12)
        if (mallaV[k] == 0) {
            mallaV[k] = buffer()
            mallaI[k] = buffer()
        }
        mallaN[k] = ni
        glBindBuffer(GL_ARRAY_BUFFER, mallaV[k])
        glBufferData(GL_ARRAY_BUFFER, nv * 32, parte(b, 16, nv * 32), GL_STATIC_DRAW)
        glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, mallaI[k])
        glBufferData(GL_ELEMENT_ARRAY_BUFFER, ni * 2, parte(b, 16 + nv * 32, ni * 2), GL_STATIC_DRAW)
    }

    private fun imagen(b: ByteBuffer) {
        val k = b.getInt(4)
        val w = b.getInt(8)
        val h = b.getInt(12)
        val px = parte(b, 16, w * h * 4)
        val id = textura()
        if (k == 0) {
            val capas = h / w
            for (q in hojas.indices) hojas[q] = textura()
            // El relieve viene de 102 a 255 (ver herramientas/hornear_rally.py).
            var a = ByteArray(w * h * 4)
            px.get(a)
            for (x in 3 until a.size step 4) a[x] = (((a[x].toInt() and 255) - 102) * 5 / 3).coerceIn(0, 255).toByte()
            texSuelo = id
            glActiveTexture(GL_TEXTURE0)
            glBindTexture(GL_TEXTURE_2D_ARRAY, id)
            // Las copias cada vez más chicas (para lo lejano) se hacen aquí: hay teléfonos que con texturas por capas las arman mal.
            var m = w
            var nivel = 0
            while (true) {
                val d = ByteBuffer.allocateDirect(a.size).order(ByteOrder.nativeOrder())
                d.put(a).position(0)
                glTexImage3D(GL_TEXTURE_2D_ARRAY, nivel, GL_RGBA8, m, m, capas, 0, GL_RGBA, GL_UNSIGNED_BYTE, d)
                for (q in hojas.indices) {
                    d.position(q * m * m * 4)
                    glBindTexture(GL_TEXTURE_2D, hojas[q])
                    glTexImage2D(GL_TEXTURE_2D, nivel, GL_RGBA8, m, m, 0, GL_RGBA, GL_UNSIGNED_BYTE, d.slice())
                }
                if (m == 1) break
                val k2 = m / 2
                val c = ByteArray(k2 * k2 * 4 * capas)
                var o = 0
                for (q in 0 until capas) for (y in 0 until k2) {
                    var i = (q * m * m + y * 2 * m) * 4
                    for (x in 0 until k2) {
                        for (j in 0 until 4) {
                            c[o++] = (((a[i].toInt() and 255) + (a[i + 4].toInt() and 255) + (a[i + m * 4].toInt() and 255) + (a[i + m * 4 + 4].toInt() and 255) + 2) shr 2).toByte()
                            i++
                        }
                        i += 4
                    }
                }
                a = c
                m = k2
                nivel++
            }
            glTexParameteri(GL_TEXTURE_2D_ARRAY, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR)
            glTexParameteri(GL_TEXTURE_2D_ARRAY, GL_TEXTURE_MAG_FILTER, GL_LINEAR)
            for (q in hojas) {
                glBindTexture(GL_TEXTURE_2D, q)
                glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR)
                glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR)
                if (!minimo) glTexParameteri(GL_TEXTURE_2D, 0x84FE, 4)
            }
            glTexParameteri(GL_TEXTURE_2D_ARRAY, 0x84FE, 4) // Filtro anisotrópico, donde lo haya: el camino se ve de canto.
            glGetError()
            return
        }
        // La 12, las fachadas de la ciudad: solo llega si toca esa pista.
        if (k == 12 && texFachadas != 0) glDeleteTextures(1, intArrayOf(texFachadas), 0)
        glActiveTexture(if (k == 1) GL_TEXTURE1 else if (k == 12) GL_TEXTURE11 else GL_TEXTURE2)
        glBindTexture(GL_TEXTURE_2D, id)
        glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, w, h, 0, GL_RGBA, GL_UNSIGNED_BYTE, px)
        glGenerateMipmap(GL_TEXTURE_2D)
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR)
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR)
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE)
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE)
        if (k == 12) {
            texFachadas = id
            if (!minimo) glTexParameteri(GL_TEXTURE_2D, 0x84FE, 4)
            glGetError()
        } else if (k == 1) {
            texPlantas = id
        } else {
            // De la 2 a la 5, las placas; de la 6 a la 9, las pinturas de los autos con nombre; 10 y 11, las del fantasma.
            val (de, q) = if (k == 10) placas to 4 else if (k == 11) pinturas to 4 else if (k < 6) placas to k - 2 else pinturas to k - 6
            if (de[q] != 0) glDeleteTextures(1, intArrayOf(de[q]), 0)
            de[q] = id
            if (k >= 6 && k != 10 && !minimo) {
                glTexParameteri(GL_TEXTURE_2D, 0x84FE, 4) // Anisotrópico, donde lo haya: el techo y el capó se ven de canto.
                glGetError()
            }
        }
    }

    /** La nieve (9) sale de la arena, el camino nevado (10) de la grava, y los adoquines y las losas (11 y 12) del asfalto. */
    private fun hoja(donde: Int, capa: Int) {
        glActiveTexture(GL_TEXTURE0 + donde)
        glBindTexture(GL_TEXTURE_2D, hojas[if (capa == 9) 2 else if (capa == 10) 6 else if (capa > 10) 7 else capa])
    }

    private fun vertices(b: Int) {
        glBindBuffer(GL_ARRAY_BUFFER, b)
        glVertexAttribPointer(0, 3, GL_FLOAT, false, 32, 0)
        glVertexAttribPointer(1, 4, GL_BYTE, true, 32, 12)
        glVertexAttribPointer(2, 2, GL_FLOAT, false, 32, 16)
        glVertexAttribPointer(3, 4, GL_UNSIGNED_BYTE, true, 32, 24)
        glVertexAttribPointer(4, 4, GL_UNSIGNED_BYTE, true, 32, 28)
        for (i in 0..4) glEnableVertexAttribArray(i)
    }

    private fun sinVertices() {
        for (i in 0..4) glDisableVertexAttribArray(i)
    }

    private fun instancias(b: Int, desde: Int, paso: Int, tres: Boolean = false) {
        glBindBuffer(GL_ARRAY_BUFFER, b)
        glVertexAttribPointer(5, 4, GL_FLOAT, false, paso, desde)
        glVertexAttribPointer(6, 4, GL_FLOAT, false, paso, desde + 16)
        if (tres) glVertexAttribPointer(7, 2, GL_FLOAT, false, paso, desde + 32)
        for (i in 5..(if (tres) 7 else 6)) {
            glEnableVertexAttribArray(i)
            glVertexAttribDivisor(i, 1)
        }
    }

    private fun sinInstancias() {
        for (i in 5..7) glDisableVertexAttribArray(i)
    }

    /** Dibuja lo que dice [entra] en una pantalla de [an] x [al]. */
    fun dibujar(entra: FloatBuffer, an: Int, al: Int) {
        if (!listo || texSuelo == 0) return
        entra.position(0)
        entra.get(f, 0, minOf(entra.remaining(), f.size))
        glViewport(0, 0, an, al)
        glDepthMask(true)
        glClear(GL_COLOR_BUFFER_BIT or GL_DEPTH_BUFFER_BIT)

        // --- La cámara. ---
        val ox = f[0]; val oy = f[1]; val oz = f[2]
        var fx = f[3] - ox; var fy = f[4] - oy; var fz = f[5] - oz
        var l = sqrt(fx * fx + fy * fy + fz * fz)
        fx /= l; fy /= l; fz /= l
        var rx = -fz; var rz = fx
        l = sqrt(rx * rx + rz * rz)
        rx /= l; rz /= l
        // arriba = derecha x frente
        var ux = -rz * fy; var uy = rz * fx - rx * fz; var uz = rx * fy
        val cr = cos(f[7]); val sr = sin(f[7])
        val dx = rx * cr + ux * sr; val dy = uy * sr; val dz = rz * cr + uz * sr
        ux = ux * cr - rx * sr; uy *= cr; uz = uz * cr - rz * sr
        val ty = tan(f[6] / 2); val tx = ty * an / al
        val lejos = 900f; val cerca = .25f
        val a = -(lejos + cerca) / (lejos - cerca); val c = -2 * lejos * cerca / (lejos - cerca)
        val e = bloque
        e.clear()
        e.put(dx / tx).put(ux / ty).put(-fx * a).put(fx)
        e.put(dy / tx).put(uy / ty).put(-fy * a).put(fy)
        e.put(dz / tx).put(uz / ty).put(-fz * a).put(fz)
        e.put(0f).put(0f).put(c).put(0f)
        e.put(ox).put(oy).put(oz).put(f[8])
        e.put(f, 9, 3).put(f[28])
        val y = CAB + f[34].toInt().coerceIn(0, 3) * AUTO
        val hx = -f[y + 6]; val hz = -f[y + 8]; val hl = sqrt(hx * hx + hz * hz).coerceAtLeast(.01f)
        e.put(f, 12, 3).put(hx / hl)
        e.put(f, 15, 3).put(hz / hl)
        e.put(f, 18, 3).put(f[39])
        e.put(f, 21, 3).put(f[24])
        e.put(f, 25, 3).put(f[36])
        e.put(dx).put(dy).put(dz).put(tx)
        e.put(ux).put(uy).put(uz).put(ty)
        e.put(fx).put(fy).put(fz).put(f[29])
        // El desenfoque del suelo, con la calidad completa y la media (según hasta dónde se dibuja): no en la más baja.
        // Con el turbo, además, en cualquier teléfono.
        e.put(f[35]).put(0f).put(0f).put((if (f[35] > 300f) 1f else 0f) + f[40] * 0.9f)
        e.put(f[y + 9] - ox).put(f[y + 10] + .6f - oy).put(f[y + 11] - oz).put(0f)
        e.flip()
        glBindBuffer(GL_UNIFORM_BUFFER, bufEscena)
        glBufferSubData(GL_UNIFORM_BUFFER, 0, 64 * 4, e)
        glBindBufferBase(GL_UNIFORM_BUFFER, 0, bufEscena)
        hoja(7, 3)
        hoja(8, 4)
        glActiveTexture(GL_TEXTURE0)
        glBindTexture(GL_TEXTURE_2D_ARRAY, texSuelo)
        glActiveTexture(GL_TEXTURE1)
        glBindTexture(GL_TEXTURE_2D, texPlantas)
        glActiveTexture(GL_TEXTURE11)
        glBindTexture(GL_TEXTURE_2D, texFachadas)
        glActiveTexture(GL_TEXTURE1)
        glDisable(GL_BLEND)

        // --- Los autos primero: tapan lo que hay detrás y eso ya no se pinta. ---
        val autos = f[31].toInt()
        glUseProgram(auto.id)
        glActiveTexture(GL_TEXTURE2)
        for (k in 0 until autos) carro(k)

        // --- La pista: de cerca a lejos, y solo lo que está por delante. ---
        val vista = trozos.filter {
            if (it.orden < 0) return@filter false
            val qx = it.x - ox; val qz = it.z - oz
            it.dist = sqrt(qx * qx + qz * qz)
            it.dist < f[35] + 40 && qx * fx + qz * fz > -34f
        }.sortedBy { it.dist }
        glEnable(GL_CULL_FACE)
        glUseProgram(suelo.id)
        glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, indices)
        for (t in vista) {
            glUniform4fv(suelo["uCapas"], 1, t.capas, 0)
            for (i in 0 until 4) hoja(3 + i, t.capas[i].toInt())
            vertices(t.vertices)
            glDrawElements(GL_TRIANGLES, nIndices, GL_UNSIGNED_SHORT, 0)
        }
        glDisable(GL_CULL_FACE)
        glUseProgram(cosa.id)
        for (k in 0 until COSAS) {
            if (mallaN[k] == 0 || vista.none { it.cosas[k] > 0 }) continue
            vertices(mallaV[k])
            glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, mallaI[k])
            for (t in vista) {
                if (t.cosas[k] == 0) continue
                var antes = t.matas
                for (j in 0 until k) antes += t.cosas[j]
                instancias(t.instancias, antes * 32, 32)
                glDrawElementsInstanced(GL_TRIANGLES, mallaN[k], GL_UNSIGNED_SHORT, 0, t.cosas[k])
            }
        }
        // Lo suelto (obstáculos, y lo que salió volando) y las partículas van en el mismo buffer.
        val np = f[32].toInt().coerceIn(0, MAX_PARTICULAS)
        val ns = f[33].toInt().coerceIn(0, MAX_SUELTAS)
        cuadro.clear()
        val i0 = CAB + AUTOS * AUTO
        cuadro.put(f, i0 + MAX_PARTICULAS * PARTICULA, ns * SUELTA).put(f, i0, np * PARTICULA)
        cuadro.flip()
        glBindBuffer(GL_ARRAY_BUFFER, bufCuadro)
        glBufferData(GL_ARRAY_BUFFER, cuadro.capacity() * 4, null, GL_DYNAMIC_DRAW)
        glBufferSubData(GL_ARRAY_BUFFER, 0, cuadro.remaining() * 4, cuadro)
        for (k in 0 until ns) {
            // El tono trae también de qué es: la parte entera.
            val v = f[i0 + MAX_PARTICULAS * PARTICULA + k * SUELTA + 7]
            val m = v.toInt() / 10
            vertices(mallaV[m])
            glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, mallaI[m])
            instancias(bufCuadro, k * 32, 32)
            glVertexAttribDivisor(6, 1)
            glDrawElementsInstanced(GL_TRIANGLES, mallaN[m], GL_UNSIGNED_SHORT, 0, 1)
        }
        sinVertices()
        glUseProgram(mata.id)
        for (t in vista) {
            if (t.matas == 0) continue
            instancias(t.instancias, 0, 32)
            // Primero vienen los árboles y después la hierba: en los básicos se deja la mitad de la hierba.
            glDrawArraysInstanced(GL_TRIANGLE_STRIP, 0, 4, if (ultra) t.matas else if (minimo) (t.matas + 1) / 2 else if (liviano) t.matas * 3 / 4 else t.matas)
        }
        sinInstancias()
        glUseProgram(cielo.id)
        glDrawArrays(GL_TRIANGLES, 0, 3)

        // --- El fantasma: medio transparente. Primero solo su silueta, para que no se le vean las piezas de adentro. ---
        if (f[41] > .02f) {
            glUseProgram(auto.id)
            glActiveTexture(GL_TEXTURE2)
            glColorMask(false, false, false, false)
            carro(AUTOS - 1)
            glColorMask(true, true, true, true)
            glEnable(GL_BLEND)
            glBlendColor(0f, 0f, 0f, f[41])
            glBlendFunc(GL_CONSTANT_ALPHA, GL_ONE_MINUS_CONSTANT_ALPHA)
            carro(AUTOS - 1)
            sinVertices()
            glActiveTexture(GL_TEXTURE0)
        }

        // --- Lo transparente. ---
        glEnable(GL_BLEND)
        glDepthMask(false)
        glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA)
        glUseProgram(sombra.id)
        for (k in 0 until autos) {
            glUniform4fv(sombra["uA"], 8, f, CAB + k * AUTO)
            glDrawArrays(GL_TRIANGLE_STRIP, 0, 4)
        }
        glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA)
        if (np > 0) {
            glUseProgram(particula.id)
            instancias(bufCuadro, ns * 32, PARTICULA * 4, true)
            glDrawArraysInstanced(GL_TRIANGLE_STRIP, 0, 4, np)
            sinInstancias()
        }
        if (minimo) {
            glDepthMask(true)
            return
        }
        glUseProgram(lluvia.id)
        if (f[37] > .02f) {
            varia(0f, f[37])
            glDrawArraysInstanced(GL_TRIANGLE_STRIP, 0, 4, (f[37] * 700).toInt())
        }
        if (f[30] > .02f) {
            varia(2f, f[30])
            glDrawArraysInstanced(GL_TRIANGLE_STRIP, 0, 4, (f[30] * 620).toInt())
        }
        if (f[40] > .03f) borronear(an, al, f[40])
        if (f[29] > .34f) {
            glUseProgram(lluvia.id)
            varia(1f, 0f)
            // Con el turbo, muchas más rayas.
            glDrawArraysInstanced(GL_TRIANGLE_STRIP, 0, 4, (if (liviano) 56 else 72) + (f[40] * 70).toInt())
        }
        if (f[38] > .05f) {
            glDisable(GL_DEPTH_TEST)
            glUseProgram(gota.id)
            varia(0f, 0f)
            // Al cuadrado: con lluvia cerrada se llena de gotas; con nieve o salpicones siguen siendo pocas.
            glDrawArraysInstanced(GL_TRIANGLE_STRIP, 0, 4, (f[38] * f[38] * if (liviano) 420 else 600).toInt())
            glEnable(GL_DEPTH_TEST)
        }
        if (f[43] > .04f && !minimo) {
            glDisable(GL_DEPTH_TEST)
            glUseProgram(gota.id)
            varia(3f, f[43])
            glDrawArraysInstanced(GL_TRIANGLE_STRIP, 0, 4, (f[43] * if (liviano) 130 else 190).toInt())
            glEnable(GL_DEPTH_TEST)
        }
        glDepthMask(true)
    }

    /** El auto que va en el puesto [k] del cuadro, con sus cuatro ruedas. */
    private fun carro(k: Int) {
        val i = CAB + k * AUTO
        glBindTexture(GL_TEXTURE_2D, placas[(f[i + 23].toInt() % 10).coerceIn(0, AUTOS - 1)])
        // De -2 a -9: los que tienen nombre, con su carrocería y su pintura.
        val modelo = if (f[i + 29] < -1.5f) (-2f - f[i + 29]).toInt().coerceIn(0, 7) else -1
        glActiveTexture(GL_TEXTURE0 + 10)
        glBindTexture(GL_TEXTURE_2D, pinturas[(f[i + 23].toInt() % 10).coerceIn(0, AUTOS - 1)])
        glActiveTexture(GL_TEXTURE2)
        glUniform4fv(auto["uA"], 8, f, i)
        glUniform4f(auto["uRueda"], 0f, 0f, 0f, 0f)
        // La edición especial llega sin franja (-1): otra carrocería y los rines cromados.
        val especial = modelo < 0 && f[i + 29] < 0f
        val carroceria = if (modelo >= 0) MODELOS + modelo else if (especial) ESPECIAL else CARROCERIA
        vertices(mallaV[carroceria])
        glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, mallaI[carroceria])
        glDrawElements(GL_TRIANGLES, mallaN[carroceria], GL_UNSIGNED_SHORT, 0)
        vertices(mallaV[RUEDA])
        glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, mallaI[RUEDA])
        for (r in 0 until 4) {
            val lado = if (r % 2 == 0) -1f else 1f
            glUniform4f(auto["uRueda"], lado * .80f, .34f - f[i + 22], if (r < 2) -1.27f else 1.25f, if (modelo >= 0) 3f else if (especial) 2f else 1f)
            glUniform1f(auto["uGira"], f[i + 16] * -lado)
            // La placa trae en las decenas cuál está reventada (más uno).
            glUniform1f(auto["uRota"], if (f[i + 23].toInt() / 10 == r + 1) 1f else 0f)
            glDrawElements(GL_TRIANGLES, mallaN[RUEDA], GL_UNSIGNED_SHORT, 0)
        }
    }

    /** El desenfoque desde el centro mientras dura el turbo: se copia lo dibujado y se estira hacia las orillas. */
    private fun borronear(an: Int, al: Int, fuerza: Float) {
        if (sinFoto) return
        glActiveTexture(GL_TEXTURE9)
        if (texFoto == 0) texFoto = textura()
        glBindTexture(GL_TEXTURE_2D, texFoto)
        if (an != fotoAn || al != fotoAl) {
            fotoAn = an
            fotoAl = al
            glTexImage2D(GL_TEXTURE_2D, 0, GL_RGB, an, al, 0, GL_RGB, GL_UNSIGNED_BYTE, null)
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR)
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR)
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE)
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE)
        }
        glGetError()
        glCopyTexSubImage2D(GL_TEXTURE_2D, 0, 0, 0, 0, 0, an, al)
        // Si algún teléfono no deja copiar la pantalla, se queda sin este efecto (y no en negro).
        sinFoto = glGetError() != GL_NO_ERROR
        if (!sinFoto) {
            glDisable(GL_DEPTH_TEST)
            glUseProgram(borron.id)
            glUniform1f(borron["uFuerza"], fuerza)
            glDrawArrays(GL_TRIANGLES, 0, 3)
            glEnable(GL_DEPTH_TEST)
        }
        glActiveTexture(GL_TEXTURE0)
    }

    /** Qué cae (0 lluvia, 1 líneas de velocidad, 2 copos) y cuánto. */
    private fun varia(que: Float, cuanto: Float) {
        bloque.clear()
        bloque.put(f[35]).put(que).put(cuanto).put(0f).flip()
        glBufferSubData(GL_UNIFORM_BUFFER, 56 * 4, 16, bloque)
    }
}
