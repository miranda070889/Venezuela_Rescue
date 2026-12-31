import com.jmiranda707.rescue.MotorRally
import org.lwjgl.BufferUtils
import org.lwjgl.egl.EGL
import org.lwjgl.egl.EGL10.*
import org.lwjgl.opengles.GLES
import org.lwjgl.opengles.GLES30
import org.lwjgl.system.Configuration
import java.awt.image.BufferedImage
import java.io.File
import java.nio.ByteOrder
import javax.imageio.ImageIO

fun main(a: Array<String>) {
    System.load(a[0] + "/libGLESv2.dll")
    Configuration.EGL_LIBRARY_NAME.set(a[0] + "/libEGL.dll")
    Configuration.OPENGLES_LIBRARY_NAME.set(a[0] + "/libGLESv2.dll")
    Configuration.OPENGLES_EXPLICIT_INIT.set(true)
    val an = 1280
    val al = 592
    val d = eglGetDisplay(0L)
    val v = IntArray(1)
    check(eglInitialize(d, v, IntArray(1))) { "EGL" }
    EGL.createDisplayCapabilities(d)
    org.lwjgl.egl.EGL12.eglBindAPI(0x30A0)
    val cs = BufferUtils.createPointerBuffer(1)
    eglChooseConfig(d, intArrayOf(EGL_RED_SIZE, 8, EGL_GREEN_SIZE, 8, EGL_BLUE_SIZE, 8, EGL_ALPHA_SIZE, 8, EGL_DEPTH_SIZE, 24, EGL_SAMPLE_BUFFERS, 1, EGL_SAMPLES, 4, EGL_SURFACE_TYPE, EGL_PBUFFER_BIT, 0x3040, 0x40, EGL_NONE), cs, v)
    check(v[0] > 0) { "sin configuración" }
    val s = eglCreatePbufferSurface(d, cs[0], intArrayOf(EGL_WIDTH, an, EGL_HEIGHT, al, EGL_NONE))
    val c = eglCreateContext(d, cs[0], EGL_NO_CONTEXT, intArrayOf(0x3098, 3, EGL_NONE))
    check(eglMakeCurrent(d, s, s, c)) { "contexto " + eglGetError() }
    GLES.create()
    GLES.createCapabilities()
    println(GLES30.glGetString(GLES30.GL_RENDERER))
    val m = MotorRally()
    if (a.getOrNull(3) == "liviano") m.aliviar()
    if (a.getOrNull(3) == "light") m.minimizar()
    if (a.getOrNull(3) == "ultra") m.minimizar(true)
    m.iniciar()
    val b = File(a[1]).readBytes()
    val t = BufferUtils.createByteBuffer(b.size).put(b).flip().order(ByteOrder.LITTLE_ENDIAN)
    var o = 0
    var n = 0
    File(a[2]).mkdirs()
    while (o < b.size) {
        val clase = t.getInt(o)
        val largo = t.getInt(o + 4)
        val p = t.duplicate().limit(o + 8 + largo).position(o + 8).slice().order(ByteOrder.LITTLE_ENDIAN)
        o += 8 + largo
        if (clase == 0) {
            m.recibir(p)
        } else {
            m.dibujar(p.asFloatBuffer(), an, al)
            GLES30.glFinish()
            val t0 = System.nanoTime()
            val veces = System.getenv("VECES")?.toInt() ?: 20
            repeat(veces) { m.dibujar(p.asFloatBuffer(), an, al) }
            GLES30.glFinish()
            val ms = (System.nanoTime() - t0) / 1e6 / veces
            val px = BufferUtils.createByteBuffer(an * al * 4)
            GLES30.glReadPixels(0, 0, an, al, GLES30.GL_RGBA, GLES30.GL_UNSIGNED_BYTE, px)
            val im = BufferedImage(an, al, BufferedImage.TYPE_INT_RGB)
            for (y in 0 until al) for (x in 0 until an) {
                val i = ((al - 1 - y) * an + x) * 4
                im.setRGB(x, y, ((px[i].toInt() and 255) shl 16) or ((px[i + 1].toInt() and 255) shl 8) or (px[i + 2].toInt() and 255))
            }
            ImageIO.write(im, "png", File(a[2], "r_%02d.png".format(n++)))
            println("$n: %.2f ms, error ${GLES30.glGetError()}".format(ms))
        }
    }
}
