package com.jmiranda707.rescue

import android.app.Activity
import android.content.Context
import android.graphics.Rect
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioAttributes
import android.media.SoundPool
import android.opengl.EGL14
import android.opengl.EGLConfig
import android.opengl.EGLContext
import android.opengl.EGLDisplay
import android.opengl.EGLSurface
import android.opengl.GLES30
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.util.Log
import android.view.Surface
import android.view.WindowManager
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.BasicMessageChannel
import io.flutter.plugin.common.BinaryCodec
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.Locale
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.math.asin
import kotlin.math.sqrt

/** Los procesadores gráficos más sencillos. */
private val SENCILLOS = Regex("PowerVR|Mali-T|Mali-G31|Mali-G51|Adreno \\(TM\\) ([345]\\d\\d|60\\d|61\\d)")

/**
 * Lleva el Rally de Flutter a la pantalla: un hilo propio con OpenGL ES dibuja en una textura de Flutter, así la carrera
 * no se frena con la interfaz. También los sonidos, que tienen que repetirse sin corte y cambiar de tono (el motor).
 */
class PuenteRally(private val actividad: Activity, private val flutter: FlutterEngine) {
    private val principal = Handler(Looper.getMainLooper())
    private var pantalla: Pantalla? = null
    private var sonidos: Sonidos? = null
    private var voz: Voz? = null

    private val inclinacion = Inclinacion(actividad)
    private val silencio = Silencio(actividad, flutter.dartExecutor.binaryMessenger)

    init {
        val m = flutter.dartExecutor.binaryMessenger
        EventChannel(m, "rally/inclinacion").setStreamHandler(inclinacion)
        MethodChannel(m, "rally/ordenes").setMethodCallHandler(::orden)
        BasicMessageChannel(m, "rally/datos", BinaryCodec.INSTANCE).setMessageHandler { b, r ->
            // El buffer de Flutter solo vale durante esta llamada.
            if (b != null) pantalla?.recibir(copia(b))
            r.reply(null)
        }
        BasicMessageChannel(m, "rally/cuadros", BinaryCodec.INSTANCE).setMessageHandler { b, r ->
            if (b != null) pantalla?.cuadro(b)
            r.reply(null)
        }
    }

    private fun copia(b: ByteBuffer): ByteBuffer {
        b.rewind()
        val c = ByteBuffer.allocateDirect(b.remaining()).order(ByteOrder.nativeOrder())
        c.put(b)
        c.rewind()
        return c
    }

    private fun orden(c: MethodCall, r: MethodChannel.Result) {
        when (c.method) {
            "abrir" -> {
                cerrar()
                actividad.window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                gestos(false)
                sonidos = Sonidos(actividad)
                voz = Voz(actividad) { sonidos?.baja(it) }
                val p = Pantalla(flutter.renderer.createSurfaceProducer(), c.argument<Int>("an")!!, c.argument<Int>("al")!!, c.argument<Boolean>("liviano") == true, c.argument<Boolean>("light") == true, c.argument<Boolean>("ultra") == true)
                pantalla = p
                p.abrir { error ->
                    principal.post { if (error == null) r.success(p.id) else r.error("rally", error, null) }
                }
            }
            "tamano" -> {
                pantalla?.tamano(c.argument<Int>("an")!!, c.argument<Int>("al")!!)
                r.success(null)
            }
            "basico" -> r.success(pantalla?.basico == true)
            "alivia" -> {
                pantalla?.alivia()
                r.success(null)
            }
            // Donde quedan guardados los récords con su fantasma.
            "carpeta" -> r.success(actividad.filesDir.absolutePath)
            "medir" -> r.success(pantalla?.medir() ?: listOf(0.0, 0.0))
            "suena" -> {
                sonidos?.suena(c.argument<String>("cual")!!, c.argument<Double>("fuerza")!!.toFloat())
                r.success(null)
            }
            "siguen" -> {
                // Todos los que no paran, en un solo envío: nombre, fuerza y ritmo de cada uno.
                val l = c.arguments<List<Any>>()!!
                for (i in 0 until l.size - 2 step 3) sonidos?.sigue(l[i] as String, (l[i + 1] as Number).toFloat(), (l[i + 2] as Number).toFloat())
                r.success(null)
            }
            "dice" -> {
                voz?.dice(c.argument<String>("frase")!!)
                r.success(null)
            }
            "cerrar" -> {
                cerrar()
                r.success(null)
            }
            else -> r.notImplemented()
        }
    }

    fun cerrar() {
        pantalla?.cerrar()
        pantalla = null
        voz?.cerrar()
        voz = null
        sonidos?.cerrar()
        sonidos = null
        actividad.window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        gestos(true)
    }

    /** En plena carrera, deslizar desde la orilla es girar, no «volver»: si no, Android le quita el dedo al juego. */
    private fun gestos(vuelven: Boolean) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        val v = actividad.window.decorView
        v.systemGestureExclusionRects = if (vuelven) emptyList() else listOf(Rect(0, 0, v.width, v.height))
    }

    /**
     * Cuántos grados está girado el teléfono, como un volante (positivo: a la derecha). Sale de hacia dónde queda la
     * gravedad, así que sirve igual sosteniéndolo parado o casi acostado. Solo se lee mientras alguien escucha.
     */
    private class Inclinacion(private val actividad: Activity) : EventChannel.StreamHandler, SensorEventListener {
        private val manejador = actividad.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        private var salida: EventChannel.EventSink? = null
        private val g = FloatArray(3)
        private var nuevo = true

        override fun onListen(a: Any?, s: EventChannel.EventSink) {
            // El acelerómetro, quitándole los temblores, y no el sensor de gravedad: en los teléfonos sin giroscopio (como
            // algunos Honor) ese existe pero solo entrega ceros, y el auto seguía derecho.
            val sensor = manejador?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
            if (sensor == null) return s.error("rally", "Sin sensor de movimiento", null)
            salida = s
            nuevo = true
            manejador.registerListener(this, sensor, SensorManager.SENSOR_DELAY_GAME)
        }

        override fun onCancel(a: Any?) {
            manejador?.unregisterListener(this)
            salida = null
        }

        override fun onSensorChanged(e: SensorEvent) {
            for (i in 0..2) g[i] = if (nuevo) e.values[i] else g[i] + (e.values[i] - g[i]) * .2f
            nuevo = false
            // Lo que de la gravedad cae a lo ancho de la pantalla, según para qué lado esté acostado el teléfono.
            @Suppress("DEPRECATION")
            val x = when (actividad.windowManager.defaultDisplay.rotation) {
                Surface.ROTATION_90 -> -g[1]
                Surface.ROTATION_180 -> -g[0]
                Surface.ROTATION_270 -> g[1]
                else -> g[0]
            }
            val largo = sqrt(g[0] * g[0] + g[1] * g[1] + g[2] * g[2])
            if (largo > 1f) salida?.success(Math.toDegrees(asin((-x / largo).coerceIn(-1f, 1f).toDouble())))
        }

        override fun onAccuracyChanged(s: Sensor?, precision: Int) {}
    }

    private class Pantalla(private val productor: TextureRegistry.SurfaceProducer, private var an: Int, private var al: Int, private val pedido: Boolean, private val light: Boolean, private val ultra: Boolean) {
        val id = productor.id()
        private val hilo = HandlerThread("rally", Thread.MAX_PRIORITY - 2).apply { start() }
        private val mano = Handler(hilo.looper)
        private val motor = MotorRally()
        private var dis: EGLDisplay = EGL14.EGL_NO_DISPLAY
        private var ctx: EGLContext = EGL14.EGL_NO_CONTEXT
        private var sup: EGLSurface = EGL14.EGL_NO_SURFACE
        private lateinit var conf: EGLConfig

        /** Un teléfono de los más sencillos (o que ya se vio que no alcanza): se dibuja con el modo liviano. */
        @Volatile var basico = false
            private set

        // El último cuadro que llegó: si se atrasa, los de en medio no se dibujan.
        private val candado = Any()
        private var nuevo = floats()
        private var usado = floats()
        private var hay = false
        private var citado = false
        private var cuantos = 0
        private var gasto = 0L
        private var desde = System.nanoTime()

        private fun floats(): ByteBuffer = ByteBuffer.allocateDirect(MotorRally.FLOTANTES * 4).order(ByteOrder.nativeOrder())

        fun abrir(listo: (String?) -> Unit) {
            productor.setSize(an, al)
            productor.setCallback(object : TextureRegistry.SurfaceProducer.Callback {
                override fun onSurfaceAvailable() {
                    mano.post { superficie() }
                }

                override fun onSurfaceCleanup() {
                    // Al irse a otra aplicación Android quita la superficie: hay que soltarla antes de volver de aquí.
                    val ya = CountDownLatch(1)
                    if (mano.post { soltarSuperficie(); ya.countDown() }) ya.await(500, TimeUnit.MILLISECONDS)
                }
            })
            mano.post {
                try {
                    contexto()
                    if (light) motor.minimizar(ultra) else if (basico) motor.aliviar()
                    superficie()
                    check(sup != EGL14.EGL_NO_SURFACE) { "Sin superficie" }
                    motor.iniciar()
                    listo(null)
                } catch (e: Throwable) {
                    Log.e("Rally", "No abrió", e)
                    listo(e.message ?: e.toString())
                }
            }
        }

        private fun contexto() {
            dis = EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY)
            check(EGL14.eglInitialize(dis, IntArray(1), 0, IntArray(1), 0)) { "EGL no abre" }
            basico = pedido || light
            crear(if (light) intArrayOf(0) else if (basico) intArrayOf(2, 0) else intArrayOf(4, 2, 0))
            if (basico) return
            // Con el contexto puesto se sabe qué procesador gráfico es.
            val cual = if (EGL14.eglMakeCurrent(dis, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE, ctx)) GLES30.glGetString(GLES30.GL_RENDERER) ?: "" else ""
            Log.i("Rally", "Dibuja: $cual")
            if (!SENCILLOS.containsMatchIn(cual)) return
            basico = true
            EGL14.eglMakeCurrent(dis, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_CONTEXT)
            EGL14.eglDestroyContext(dis, ctx)
            crear(intArrayOf(2, 0))
        }

        private fun crear(suavizados: IntArray) {
            val c = arrayOfNulls<EGLConfig>(1)
            val n = IntArray(1)
            for (muestras in suavizados) {
                val a = intArrayOf(
                    EGL14.EGL_RED_SIZE, 8, EGL14.EGL_GREEN_SIZE, 8, EGL14.EGL_BLUE_SIZE, 8, EGL14.EGL_ALPHA_SIZE, 8, EGL14.EGL_DEPTH_SIZE, 24,
                    EGL14.EGL_RENDERABLE_TYPE, 0x40, EGL14.EGL_SURFACE_TYPE, EGL14.EGL_WINDOW_BIT,
                    EGL14.EGL_SAMPLE_BUFFERS, if (muestras > 0) 1 else 0, EGL14.EGL_SAMPLES, muestras, EGL14.EGL_NONE,
                )
                if (EGL14.eglChooseConfig(dis, a, 0, c, 0, 1, n, 0) && n[0] > 0) break
            }
            conf = checkNotNull(c[0]) { "Este teléfono no tiene OpenGL ES 3" }
            ctx = EGL14.eglCreateContext(dis, conf, EGL14.EGL_NO_CONTEXT, intArrayOf(EGL14.EGL_CONTEXT_CLIENT_VERSION, 3, EGL14.EGL_NONE), 0)
            check(ctx != EGL14.EGL_NO_CONTEXT) { "Este teléfono no abre OpenGL ES 3" }
        }

        private fun superficie() {
            if (ctx == EGL14.EGL_NO_CONTEXT) return
            soltarSuperficie()
            val s = EGL14.eglCreateWindowSurface(dis, conf, productor.surface, intArrayOf(EGL14.EGL_NONE), 0)
            if (s == null || s == EGL14.EGL_NO_SURFACE || !EGL14.eglMakeCurrent(dis, s, s, ctx)) {
                Log.e("Rally", "Superficie: ${EGL14.eglGetError()}")
                return
            }
            sup = s
        }

        private fun soltarSuperficie() {
            if (sup == EGL14.EGL_NO_SURFACE) return
            EGL14.eglMakeCurrent(dis, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_CONTEXT)
            EGL14.eglDestroySurface(dis, sup)
            sup = EGL14.EGL_NO_SURFACE
        }

        fun tamano(w: Int, h: Int) {
            mano.post {
                soltarSuperficie()
                an = w
                al = h
                productor.setSize(w, h)
                superficie()
            }
        }

        fun alivia() {
            basico = true
            mano.post {
                if (sup == EGL14.EGL_NO_SURFACE) EGL14.eglMakeCurrent(dis, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE, ctx)
                try {
                    motor.aliviar()
                } catch (e: Throwable) {
                    Log.e("Rally", "Liviano", e)
                }
            }
        }

        fun recibir(b: ByteBuffer) {
            mano.post {
                // Sin superficie (la aplicación está atrás) el contexto no está puesto: se usa solo, sin dibujar.
                if (sup == EGL14.EGL_NO_SURFACE) EGL14.eglMakeCurrent(dis, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE, ctx)
                try {
                    motor.recibir(b)
                } catch (e: Throwable) {
                    Log.e("Rally", "Dato malo", e)
                }
            }
        }

        fun cuadro(b: ByteBuffer) {
            synchronized(candado) {
                b.rewind()
                nuevo.clear()
                nuevo.put(b)
                nuevo.flip()
                hay = true
                if (citado) return
                citado = true
            }
            mano.post(::dibujar)
        }

        // Lo que el procesador gráfico todavía no termina: el cuadro de antes y el anterior a ese (0: nada).
        private var valla1 = 0L
        private var valla2 = 0L

        /**
         * En un teléfono sencillo los cuadros se acumulan sin dibujar, y lo que se ve queda varios atrás del dedo: el auto
         * parece no hacer caso. Aquí se espera al penúltimo, y después se toma el estado más nuevo que haya.
         */
        private fun alDia() {
            if (!basico || sup == EGL14.EGL_NO_SURFACE || valla2 == 0L) return
            GLES30.glClientWaitSync(valla2, GLES30.GL_SYNC_FLUSH_COMMANDS_BIT, 100_000_000L)
            GLES30.glDeleteSync(valla2)
            valla2 = 0L
        }

        private fun dibujar() {
            alDia()
            synchronized(candado) {
                citado = false
                if (!hay) return
                hay = false
                val t = nuevo
                nuevo = usado
                usado = t
            }
            if (sup == EGL14.EGL_NO_SURFACE) return
            val t0 = System.nanoTime()
            try {
                motor.dibujar(usado.asFloatBuffer(), an, al)
            } catch (e: Throwable) {
                Log.e("Rally", "Cuadro", e)
            }
            if (basico) {
                if (valla2 != 0L) GLES30.glDeleteSync(valla2)
                valla2 = valla1
                valla1 = GLES30.glFenceSync(GLES30.GL_SYNC_GPU_COMMANDS_COMPLETE, 0)
            }
            if (!EGL14.eglSwapBuffers(dis, sup)) superficie()
            synchronized(candado) {
                cuantos++
                gasto += System.nanoTime() - t0
            }
        }

        fun medir(): List<Double> = synchronized(candado) {
            val t = System.nanoTime()
            val r = listOf(cuantos * 1e9 / (t - desde), if (cuantos == 0) 0.0 else gasto / 1e6 / cuantos)
            Log.i("Rally", "%.0f cuadros, %.1f ms, %d x %d, liviano %b, light %b, ultra %b".format(r[0], r[1], an, al, basico, light, ultra))
            cuantos = 0
            gasto = 0
            desde = t
            r
        }

        fun cerrar() {
            val ya = CountDownLatch(1)
            mano.post {
                soltarSuperficie()
                if (ctx != EGL14.EGL_NO_CONTEXT) EGL14.eglDestroyContext(dis, ctx)
                ctx = EGL14.EGL_NO_CONTEXT
                EGL14.eglReleaseThread()
                ya.countDown()
            }
            ya.await(800, TimeUnit.MILLISECONDS)
            hilo.quitSafely()
            productor.release()
        }
    }

    /**
     * El copiloto: habla con la voz en español que trae el teléfono, sin internet y sin nada más que instalar. Si no hay
     * ninguna, se queda callado (la nota siempre se ve en la pantalla). [habla] avisa cuándo empieza y cuándo termina.
     */
    private class Voz(actividad: Activity, private val habla: (Boolean) -> Unit) {
        private var lista = false
        private var cerrada = false
        private lateinit var tts: TextToSpeech

        init {
            tts = TextToSpeech(actividad.applicationContext) { e -> if (e == TextToSpeech.SUCCESS) preparar() else Log.w("Rally", "Sin voz: $e") }
        }

        // Llega después de construirse, por el hilo principal.
        private fun preparar() {
            if (cerrada) return
            try {
                val idioma = listOf(Locale("es", "VE"), Locale("es", "MX"), Locale("es", "US"), Locale("es", "ES"), Locale("es")).firstOrNull { tts.setLanguage(it) >= TextToSpeech.LANG_AVAILABLE }
                if (idioma == null) return Unit.also { Log.w("Rally", "El teléfono no tiene voz en español") }
                tts.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
                tts.setSpeechRate(1.3f)
                tts.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                    override fun onStart(id: String?) = habla(true)
                    override fun onDone(id: String?) = habla(false)
                    override fun onStop(id: String?, interrumpida: Boolean) = habla(false)
                    @Deprecated("Lo pide Android")
                    override fun onError(id: String?) = habla(false)
                })
                lista = true
            } catch (e: Exception) {
                Log.w("Rally", "Voz: $e")
            }
        }

        fun dice(frase: String) {
            if (lista) tts.speak(frase, TextToSpeech.QUEUE_FLUSH, null, "copiloto")
        }

        fun cerrar() {
            cerrada = true
            lista = false
            tts.stop()
            tts.shutdown()
        }
    }

    private class Sonidos(actividad: Activity) {
        /** Mientras habla el copiloto, el motor y lo demás que no para suenan más bajo. */
        @Volatile private var bajo = 1f

        fun baja(si: Boolean) {
            bajo = if (si) .45f else 1f
        }

        private val pool = SoundPool.Builder().setMaxStreams(18).setAudioAttributes(
            AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build(),
        ).build()
        private val ids = HashMap<String, Int>()
        private val listos = HashSet<Int>()
        private val sonando = HashMap<String, Int>()
        private val callados = HashSet<String>()

        init {
            pool.setOnLoadCompleteListener { _, id, e -> if (e == 0) synchronized(listos) { listos.add(id) } }
            for (n in listOf("motor", "motor_alto", "caja", "silbido", "valvula", "cambio", "petardo1", "petardo2", "petardo3", "derrape", "grava", "viento", "lluvia", "choque", "explosion", "reventon", "toque", "caida", "vidrio", "agua", "pito", "salida")) {
                try {
                    val llave = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset("assets/rally/$n.wav")
                    actividad.assets.openFd(llave).use { ids[n] = pool.load(it, 1) }
                } catch (e: Exception) {
                    Log.w("Rally", "Sonido $n: $e")
                }
            }
        }

        private fun listo(n: String): Int? = ids[n]?.takeIf { synchronized(listos) { it in listos } }

        fun suena(n: String, v: Float) {
            pool.play(listo(n) ?: return, v, v, 2, 0, 1f)
        }

        fun sigue(n: String, fuerza: Float, ritmo: Float) {
            val v = fuerza * bajo
            val id = listo(n) ?: return
            val s = sonando[n]
            if (s == null) {
                if (v > .01f) pool.play(id, v, v, 3, -1, ritmo).let { if (it != 0) sonando[n] = it }
                return
            }
            // El que ya estaba en silencio y sigue así no se toca.
            if (v > .001f) callados.remove(n) else if (!callados.add(n)) return
            pool.setVolume(s, v, v)
            pool.setRate(s, ritmo)
        }

        fun cerrar() = pool.release()
    }
}
