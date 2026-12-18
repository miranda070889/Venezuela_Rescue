import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'fantasma.dart';
import 'progreso.dart' show nombreValido;

/// Conecta con Firebase. Por ahora solo Android está configurado
/// (android/app/google-services.json). Si falla, el juego sigue sin nube.
Future<void> iniciarNube() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase no disponible: $e');
  }
}

/// Lo que el juego pide a Firebase. Nada de esto detiene la partida: si algo falla,
/// se sigue jugando igual.
class Nube {
  bool get lista => Firebase.apps.isNotEmpty;
  bool get conSesion => lista && FirebaseAuth.instance.currentUser != null;
  String? get correo => lista ? FirebaseAuth.instance.currentUser?.email : null;

  /// Avisa al entrar o salir.
  Stream<Object?> get sesion => lista ? FirebaseAuth.instance.authStateChanges() : const Stream.empty();

  bool _googleListo = false;
  Future<void> _google() async {
    if (_googleListo) return;
    await GoogleSignIn.instance.initialize();
    _googleListo = true;
  }

  /// Entra con la cuenta de Google (queda registrado en Firebase). null = entró o canceló;
  /// si no, el mensaje de lo que pasó.
  Future<String?> entrar() async {
    if (!lista) return 'No hay conexión con la nube';
    try {
      await _google();
      final cuenta = await GoogleSignIn.instance.authenticate();
      await FirebaseAuth.instance.signInWithCredential(GoogleAuthProvider.credential(idToken: cuenta.authentication.idToken));
      return null;
    } on GoogleSignInException catch (e) {
      debugPrint('Google: $e');
      return e.code == GoogleSignInExceptionCode.canceled ? null : 'No se pudo entrar con Google';
    } catch (e) {
      debugPrint('Google: $e');
      return 'No se pudo entrar con Google';
    }
  }

  Future<void> salir() async {
    try {
      await _google();
      await GoogleSignIn.instance.signOut();
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      debugPrint('Google: $e');
    }
  }

  /// Un solo documento por misión: el récord.
  DocumentReference<Map<String, dynamic>> _doc(int mision) => FirebaseFirestore.instance.collection('records').doc('v${versionFantasma}_m$mision');

  static Fantasma? _leer(Map<String, dynamic>? d) {
    if (d == null) return null;
    try {
      final nombre = d['nombre'] as String;
      if (!nombreValido(nombre)) return null;
      return Fantasma(
        nombre: nombre,
        sexo: d['sexo'] as String,
        puesto: [for (final id in d['puesto'] as List) id as String],
        estrellas: d['estrellas'] as int,
        tiempo: (d['tiempo'] as num).toDouble(),
        datos: (d['datos'] as Blob).bytes,
      );
    } catch (e) {
      debugPrint('Récord ilegible: $e');
      return null;
    }
  }

  /// El récord de la misión (una sola lectura). Sin internet usa el último que se vio.
  Future<Fantasma?> leerRecord(int mision) async => (await consultarRecord(mision)).record;

  /// Lo mismo, contando además si es de este jugador ([mio]) y si no se pudo leer ([fallo]):
  /// "nadie tiene el récord" y "no hay internet" no son lo mismo.
  Future<({Fantasma? record, bool mio, bool fallo})> consultarRecord(int mision) async {
    if (!lista) return (record: null, mio: false, fallo: true);
    try {
      final d = (await _doc(mision).get()).data(), f = _leer(d);
      return (record: f, mio: f != null && d!['uid'] == FirebaseAuth.instance.currentUser?.uid, fallo: d != null && f == null);
    } catch (e) {
      debugPrint('Récord: $e');
      return (record: null, mio: false, fallo: true);
    }
  }

  /// Publica [f] solo si todavía supera al récord guardado. true = quedó publicado;
  /// false = otro jugador tiene uno mejor. Lanza si no se pudo (sin internet, sin sesión…).
  Future<bool> publicarRecord(int mision, Fantasma f) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc = _doc(mision);
    return FirebaseFirestore.instance.runTransaction((t) async {
      final actual = (await t.get(doc)).data();
      if (actual != null && !superaRecord(f.estrellas, f.tiempo, _leer(actual))) return false;
      t.set(doc, {
        'uid': uid,
        'nombre': f.nombre,
        'sexo': f.sexo,
        'puesto': f.puesto,
        'estrellas': f.estrellas,
        'tiempo': f.tiempo,
        'datos': Blob(f.datos),
        'fecha': FieldValue.serverTimestamp(),
      });
      return true;
    });
  }
}
