package com.jmiranda707.rescue

import android.app.Activity
import android.app.Application
import android.app.NotificationManager
import android.app.NotificationManager.Policy
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Sin avisos encima de la carrera: mientras se corre, el teléfono queda en «No molestar» y los mensajes llegan sin
 * asomarse. Las llamadas, las alarmas y el sonido del juego siguen. Pide un permiso que se da una vez en los ajustes.
 */
class Silencio(private val actividad: Activity, mensajes: BinaryMessenger) : Application.ActivityLifecycleCallbacks {
    private val avisos = actividad.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    // Lo que había antes se guarda en disco: si la aplicación se cierra de golpe, se devuelve al volver a abrirla.
    private val guardado = actividad.getSharedPreferences("rally_silencio", Context.MODE_PRIVATE)
    private var corriendo = false

    init {
        MethodChannel(mensajes, "rally/silencio").setMethodCallHandler { c, r ->
            when (c.method) {
                // Null: este teléfono es muy viejo para esto, y el botón ni se muestra.
                "permitido" -> r.success(if (Build.VERSION.SDK_INT >= 28) avisos.isNotificationPolicyAccessGranted else null)
                "ajustes" -> {
                    try {
                        actividad.startActivity(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS))
                        r.success(null)
                    } catch (e: Exception) {
                        r.error("rally", e.message, null)
                    }
                }
                "pon" -> {
                    corriendo = c.arguments == true
                    if (corriendo) calla() else suelta()
                    r.success(null)
                }
                else -> r.notImplemented()
            }
        }
        actividad.application.registerActivityLifecycleCallbacks(this)
        suelta()
    }

    private fun calla() {
        if (Build.VERSION.SDK_INT < 28 || !avisos.isNotificationPolicyAccessGranted || guardado.getBoolean("puesto", false)) return
        try {
            // Si ya estaba en «No molestar», es cosa de la persona: no se toca.
            if (avisos.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL) return
            val antes = avisos.notificationPolicy
            guardado.edit()
                .putBoolean("puesto", true)
                .putInt("categorias", antes.priorityCategories)
                .putInt("llamadas", antes.priorityCallSenders)
                .putInt("mensajes", antes.priorityMessageSenders)
                .putInt("efectos", antes.suppressedVisualEffects)
                .putInt("charlas", if (Build.VERSION.SDK_INT >= 30) antes.priorityConversationSenders else 0)
                .apply()
            avisos.notificationPolicy = Policy(
                Policy.PRIORITY_CATEGORY_CALLS or Policy.PRIORITY_CATEGORY_REPEAT_CALLERS or Policy.PRIORITY_CATEGORY_ALARMS or Policy.PRIORITY_CATEGORY_MEDIA,
                Policy.PRIORITY_SENDERS_ANY,
                Policy.PRIORITY_SENDERS_ANY,
                Policy.SUPPRESSED_EFFECT_PEEK or Policy.SUPPRESSED_EFFECT_STATUS_BAR,
            )
            avisos.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY)
        } catch (e: Exception) {
            Log.w("Rally", "No se pudieron callar los avisos", e)
        }
    }

    private fun suelta() {
        if (Build.VERSION.SDK_INT < 28 || !guardado.getBoolean("puesto", false) || !avisos.isNotificationPolicyAccessGranted) return
        try {
            avisos.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALL)
            val categorias = guardado.getInt("categorias", 0)
            val llamadas = guardado.getInt("llamadas", 0)
            val mensajes = guardado.getInt("mensajes", 0)
            val efectos = guardado.getInt("efectos", 0)
            avisos.notificationPolicy =
                if (Build.VERSION.SDK_INT >= 30) Policy(categorias, llamadas, mensajes, efectos, guardado.getInt("charlas", 0))
                else Policy(categorias, llamadas, mensajes, efectos)
        } catch (e: Exception) {
            Log.w("Rally", "No se pudieron devolver los avisos", e)
        }
        guardado.edit().putBoolean("puesto", false).apply()
    }

    // Al salir de la aplicación (otra pantalla, una llamada) los avisos vuelven; al regresar a la carrera, se callan.
    override fun onActivityStarted(a: Activity) {
        if (a === actividad && corriendo) calla()
    }

    override fun onActivityStopped(a: Activity) {
        if (a === actividad) suelta()
    }

    override fun onActivityDestroyed(a: Activity) {
        if (a === actividad) actividad.application.unregisterActivityLifecycleCallbacks(this)
    }

    override fun onActivityCreated(a: Activity, b: Bundle?) {}
    override fun onActivityResumed(a: Activity) {}
    override fun onActivityPaused(a: Activity) {}
    override fun onActivitySaveInstanceState(a: Activity, b: Bundle) {}
}
