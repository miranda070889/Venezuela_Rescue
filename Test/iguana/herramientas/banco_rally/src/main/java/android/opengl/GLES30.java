package android.opengl;

import java.nio.*;
import org.lwjgl.system.MemoryUtil;

/** Lo que MotorRally.kt usa de Android, pasado a LWJGL. Solo para el banco de la PC. */
public final class GLES30 {
    public static final int GL_ARRAY_BUFFER = org.lwjgl.opengles.GLES30.GL_ARRAY_BUFFER;
    public static final int GL_BLEND = org.lwjgl.opengles.GLES30.GL_BLEND;
    public static final int GL_BYTE = org.lwjgl.opengles.GLES30.GL_BYTE;
    public static final int GL_CLAMP_TO_EDGE = org.lwjgl.opengles.GLES30.GL_CLAMP_TO_EDGE;
    public static final int GL_COLOR_BUFFER_BIT = org.lwjgl.opengles.GLES30.GL_COLOR_BUFFER_BIT;
    public static final int GL_COMPILE_STATUS = org.lwjgl.opengles.GLES30.GL_COMPILE_STATUS;
    public static final int GL_CULL_FACE = org.lwjgl.opengles.GLES30.GL_CULL_FACE;
    public static final int GL_DEPTH_BUFFER_BIT = org.lwjgl.opengles.GLES30.GL_DEPTH_BUFFER_BIT;
    public static final int GL_DEPTH_TEST = org.lwjgl.opengles.GLES30.GL_DEPTH_TEST;
    public static final int GL_DYNAMIC_DRAW = org.lwjgl.opengles.GLES30.GL_DYNAMIC_DRAW;
    public static final int GL_ELEMENT_ARRAY_BUFFER = org.lwjgl.opengles.GLES30.GL_ELEMENT_ARRAY_BUFFER;
    public static final int GL_FLOAT = org.lwjgl.opengles.GLES30.GL_FLOAT;
    public static final int GL_FRAGMENT_SHADER = org.lwjgl.opengles.GLES30.GL_FRAGMENT_SHADER;
    public static final int GL_LEQUAL = org.lwjgl.opengles.GLES30.GL_LEQUAL;
    public static final int GL_LINEAR = org.lwjgl.opengles.GLES30.GL_LINEAR;
    public static final int GL_LINEAR_MIPMAP_LINEAR = org.lwjgl.opengles.GLES30.GL_LINEAR_MIPMAP_LINEAR;
    public static final int GL_LINK_STATUS = org.lwjgl.opengles.GLES30.GL_LINK_STATUS;
    public static final int GL_ONE = org.lwjgl.opengles.GLES30.GL_ONE;
    public static final int GL_ONE_MINUS_SRC_ALPHA = org.lwjgl.opengles.GLES30.GL_ONE_MINUS_SRC_ALPHA;
    public static final int GL_CONSTANT_ALPHA = org.lwjgl.opengles.GLES30.GL_CONSTANT_ALPHA;
    public static final int GL_ONE_MINUS_CONSTANT_ALPHA = org.lwjgl.opengles.GLES30.GL_ONE_MINUS_CONSTANT_ALPHA;
    public static final int GL_RGBA = org.lwjgl.opengles.GLES30.GL_RGBA;
    public static final int GL_RGBA8 = org.lwjgl.opengles.GLES30.GL_RGBA8;
    public static final int GL_SRC_ALPHA = org.lwjgl.opengles.GLES30.GL_SRC_ALPHA;
    public static final int GL_STATIC_DRAW = org.lwjgl.opengles.GLES30.GL_STATIC_DRAW;
    public static final int GL_TEXTURE0 = org.lwjgl.opengles.GLES30.GL_TEXTURE0;
    public static final int GL_TEXTURE1 = org.lwjgl.opengles.GLES30.GL_TEXTURE1;
    public static final int GL_TEXTURE2 = org.lwjgl.opengles.GLES30.GL_TEXTURE2;
    public static final int GL_TEXTURE_2D = org.lwjgl.opengles.GLES30.GL_TEXTURE_2D;
    public static final int GL_TEXTURE_2D_ARRAY = org.lwjgl.opengles.GLES30.GL_TEXTURE_2D_ARRAY;
    public static final int GL_TEXTURE_MAG_FILTER = org.lwjgl.opengles.GLES30.GL_TEXTURE_MAG_FILTER;
    public static final int GL_TEXTURE_MIN_FILTER = org.lwjgl.opengles.GLES30.GL_TEXTURE_MIN_FILTER;
    public static final int GL_TEXTURE_WRAP_S = org.lwjgl.opengles.GLES30.GL_TEXTURE_WRAP_S;
    public static final int GL_TEXTURE_WRAP_T = org.lwjgl.opengles.GLES30.GL_TEXTURE_WRAP_T;
    public static final int GL_TRIANGLES = org.lwjgl.opengles.GLES30.GL_TRIANGLES;
    public static final int GL_TRIANGLE_STRIP = org.lwjgl.opengles.GLES30.GL_TRIANGLE_STRIP;
    public static final int GL_UNIFORM_BUFFER = org.lwjgl.opengles.GLES30.GL_UNIFORM_BUFFER;
    public static final int GL_UNSIGNED_BYTE = org.lwjgl.opengles.GLES30.GL_UNSIGNED_BYTE;
    public static final int GL_UNSIGNED_SHORT = org.lwjgl.opengles.GLES30.GL_UNSIGNED_SHORT;
    public static final int GL_VERTEX_SHADER = org.lwjgl.opengles.GLES30.GL_VERTEX_SHADER;
    public static final int GL_TEXTURE9 = org.lwjgl.opengles.GLES30.GL_TEXTURE9;
    public static final int GL_TEXTURE11 = org.lwjgl.opengles.GLES30.GL_TEXTURE11;
    public static final int GL_RGB = org.lwjgl.opengles.GLES30.GL_RGB;
    public static final int GL_NO_ERROR = org.lwjgl.opengles.GLES30.GL_NO_ERROR;
    public static void glCopyTexSubImage2D(int a, int b, int c, int d, int e, int f, int g, int h) { org.lwjgl.opengles.GLES30.glCopyTexSubImage2D(a, b, c, d, e, f, g, h); }
    public static void glActiveTexture(int a) { org.lwjgl.opengles.GLES30.glActiveTexture(a); }
    public static void glAttachShader(int a, int b) { org.lwjgl.opengles.GLES30.glAttachShader(a, b); }
    public static void glBindBuffer(int a, int b) { org.lwjgl.opengles.GLES30.glBindBuffer(a, b); }
    public static void glBindBufferBase(int a, int b, int c) { org.lwjgl.opengles.GLES30.glBindBufferBase(a, b, c); }
    public static void glBindTexture(int a, int b) { org.lwjgl.opengles.GLES30.glBindTexture(a, b); }
    public static void glBlendFunc(int a, int b) { org.lwjgl.opengles.GLES30.glBlendFunc(a, b); }
    public static void glBufferData(int a, int n, Buffer b, int u) { org.lwjgl.opengles.GLES30.nglBufferData(a, n, b == null ? 0L : MemoryUtil.memAddress(b), u); }
    public static void glBufferSubData(int a, int o, int n, Buffer b) { org.lwjgl.opengles.GLES30.nglBufferSubData(a, o, n, MemoryUtil.memAddress(b)); }
    public static void glClear(int a) { org.lwjgl.opengles.GLES30.glClear(a); }
    public static void glCompileShader(int a) { org.lwjgl.opengles.GLES30.glCompileShader(a); }
    public static int glCreateProgram() { return org.lwjgl.opengles.GLES30.glCreateProgram(); }
    public static int glCreateShader(int a) { return org.lwjgl.opengles.GLES30.glCreateShader(a); }
    public static void glDeleteShader(int a) { org.lwjgl.opengles.GLES30.glDeleteShader(a); }
    public static void glDeleteTextures(int n, int[] v, int d) { org.lwjgl.opengles.GLES30.glDeleteTextures(v[d]); }
    public static void glDepthFunc(int a) { org.lwjgl.opengles.GLES30.glDepthFunc(a); }
    public static void glDepthMask(boolean a) { org.lwjgl.opengles.GLES30.glDepthMask(a); }
    public static void glColorMask(boolean r, boolean g, boolean b, boolean a) { org.lwjgl.opengles.GLES30.glColorMask(r, g, b, a); }
    public static void glBlendColor(float r, float g, float b, float a) { org.lwjgl.opengles.GLES30.glBlendColor(r, g, b, a); }
    public static void glDisable(int a) { org.lwjgl.opengles.GLES30.glDisable(a); }
    public static void glDisableVertexAttribArray(int a) { org.lwjgl.opengles.GLES30.glDisableVertexAttribArray(a); }
    public static void glDrawArrays(int a, int b, int c) { org.lwjgl.opengles.GLES30.glDrawArrays(a, b, c); }
    public static void glDrawArraysInstanced(int a, int b, int c, int d) { org.lwjgl.opengles.GLES30.glDrawArraysInstanced(a, b, c, d); }
    public static void glDrawElements(int a, int b, int c, int d) { org.lwjgl.opengles.GLES30.glDrawElements(a, b, c, (long) d); }
    public static void glDrawElementsInstanced(int a, int b, int c, int d, int e) { org.lwjgl.opengles.GLES30.glDrawElementsInstanced(a, b, c, (long) d, e); }
    public static void glEnable(int a) { org.lwjgl.opengles.GLES30.glEnable(a); }
    public static void glEnableVertexAttribArray(int a) { org.lwjgl.opengles.GLES30.glEnableVertexAttribArray(a); }
    public static void glGenBuffers(int n, int[] v, int d) { v[d] = org.lwjgl.opengles.GLES30.glGenBuffers(); }
    public static void glGenTextures(int n, int[] v, int d) { v[d] = org.lwjgl.opengles.GLES30.glGenTextures(); }
    public static void glGenerateMipmap(int a) { org.lwjgl.opengles.GLES30.glGenerateMipmap(a); }
    public static int glGetError() { return org.lwjgl.opengles.GLES30.glGetError(); }
    public static String glGetProgramInfoLog(int a) { return org.lwjgl.opengles.GLES30.glGetProgramInfoLog(a); }
    public static void glGetProgramiv(int a, int b, int[] c, int d) { c[d] = org.lwjgl.opengles.GLES30.glGetProgrami(a, b); }
    public static String glGetShaderInfoLog(int a) { return org.lwjgl.opengles.GLES30.glGetShaderInfoLog(a); }
    public static void glGetShaderiv(int a, int b, int[] c, int d) { c[d] = org.lwjgl.opengles.GLES30.glGetShaderi(a, b); }
    public static int glGetUniformBlockIndex(int a, String b) { return org.lwjgl.opengles.GLES30.glGetUniformBlockIndex(a, b); }
    public static int glGetUniformLocation(int a, String b) { return org.lwjgl.opengles.GLES30.glGetUniformLocation(a, b); }
    public static void glDeleteProgram(int a) { org.lwjgl.opengles.GLES30.glDeleteProgram(a); }
    public static void glLinkProgram(int a) { org.lwjgl.opengles.GLES30.glLinkProgram(a); }
    public static void glShaderSource(int a, String b) { org.lwjgl.opengles.GLES30.glShaderSource(a, b); }
    public static void glTexImage2D(int a, int b, int c, int d, int e, int g, int h, int i, Buffer p) { org.lwjgl.opengles.GLES30.glTexImage2D(a, b, c, d, e, g, h, i, (ByteBuffer) p); }
    public static void glTexImage3D(int a, int b, int c, int d, int e, int f, int g, int h, int i, Buffer p) { org.lwjgl.opengles.GLES30.glTexImage3D(a, b, c, d, e, f, g, h, i, (ByteBuffer) p); }
    public static void glTexParameteri(int a, int b, int c) { org.lwjgl.opengles.GLES30.glTexParameteri(a, b, c); }
    public static void glUniform1f(int a, float b) { org.lwjgl.opengles.GLES30.glUniform1f(a, b); }
    public static void glUniform1i(int a, int b) { org.lwjgl.opengles.GLES30.glUniform1i(a, b); }
    public static void glUniform4f(int a, float b, float c, float d, float e) { org.lwjgl.opengles.GLES30.glUniform4f(a, b, c, d, e); }
    public static void glUniform4fv(int a, int n, float[] v, int d) { FloatBuffer f = org.lwjgl.BufferUtils.createFloatBuffer(n * 4); f.put(v, d, n * 4).flip(); org.lwjgl.opengles.GLES30.glUniform4fv(a, f); }
    public static void glUniformBlockBinding(int a, int b, int c) { org.lwjgl.opengles.GLES30.glUniformBlockBinding(a, b, c); }
    public static void glUseProgram(int a) { org.lwjgl.opengles.GLES30.glUseProgram(a); }
    public static void glVertexAttribDivisor(int a, int b) { org.lwjgl.opengles.GLES30.glVertexAttribDivisor(a, b); }
    public static void glVertexAttribPointer(int a, int b, int c, boolean d, int e, int f) { org.lwjgl.opengles.GLES30.glVertexAttribPointer(a, b, c, d, e, (long) f); }
    public static void glViewport(int a, int b, int c, int d) { org.lwjgl.opengles.GLES30.glViewport(a, b, c, d); }
}
