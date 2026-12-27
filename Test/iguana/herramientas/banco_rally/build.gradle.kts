// Corre MotorRally.kt (el dibujante del teléfono) en la PC, con el OpenGL ES de ANGLE, y guarda fotos.
// Uso: flutter test herramientas/fotos_rally_test.dart; luego, desde android/: ./gradlew -p ../herramientas/banco_rally run --args="<carpeta con libEGL.dll> <escena.bin> <salida>"
plugins {
    kotlin("jvm") version "2.4.0"
    application
}
repositories { mavenCentral() }
dependencies {
    for (m in listOf("lwjgl", "lwjgl-opengles", "lwjgl-egl")) implementation("org.lwjgl:$m:3.3.4")
    for (m in listOf("lwjgl", "lwjgl-opengles")) runtimeOnly("org.lwjgl:$m:3.3.4:natives-windows")
}
sourceSets.main { kotlin.srcDir("../../android/app/src/main/kotlin/com/jmiranda707/rescue").include("**/MotorRally.kt", "**/Banco.kt") }
application { mainClass.set("BancoKt") }
