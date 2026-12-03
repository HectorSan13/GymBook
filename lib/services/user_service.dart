import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gymbook/main.dart';
import 'package:gymbook/services/validaciones.dart';

// Guarda al usuario en Firestore  junto con el token del celular
Future<void> guardarUsuario(User user, String nombre) async {
  // Token del celular  si falla lo dejamos vacio para que no truene el login
  String token = '';
  try {
    token = await FirebaseMessaging.instance.getToken() ?? '';
  } catch (e) {
    logError('No se pudo obtener el token', e);
  }

  // merge true para no borrar lo que ya tenga
  await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
    'nombre': nombre,
    'correo': user.email ?? '',
    'token': token,
    'ultimoAcceso': Timestamp.now(),
  }, SetOptions(merge: true));

  // Traemos el apodo que tenga guardado para mostrarlo en la app
  final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
  nicknameNotifier.value = doc.data()?['apodo'] ?? '';

  // Traemos la foto  si ya no esta en el celular sale el icono
  final String foto = doc.data()?['foto'] ?? '';
  photoNotifier.value = File(foto).existsSync() ? foto : '';
}

// Guarda el apodo del usuario en Firestore
Future<void> guardarApodo(String apodo) async {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  await FirebaseFirestore.instance.collection('users').doc(uid).update({'apodo': apodo});
}

// Copia la foto a la carpeta de la app para que no se pierda y guarda la ruta en Firestore
Future<String> guardarFoto(String rutaGaleria) async {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final carpeta = await getApplicationDocumentsDirectory();

  // Le ponemos la hora al nombre para que no se quede la foto vieja
  final nuevaFoto = await File(rutaGaleria)
      .copy('${carpeta.path}/foto_${DateTime.now().millisecondsSinceEpoch}.jpg');

  await FirebaseFirestore.instance.collection('users').doc(uid).update({'foto': nuevaFoto.path});
  return nuevaFoto.path;
}

// Borra las rutinas, los datos y la cuenta del usuario
Future<void> eliminarCuenta() async {
  final user = FirebaseAuth.instance.currentUser!;

  // Borramos sus rutinas
  final rutinas = await FirebaseFirestore.instance
      .collection('rutinas')
      .where('uid', isEqualTo: user.uid)
      .get();
  for (final rutina in rutinas.docs) {
    await rutina.reference.delete();
  }

  // Borramos sus series guardadas
  final series = await FirebaseFirestore.instance
      .collection('historial_series')
      .where('uid', isEqualTo: user.uid)
      .get();
  for (final serie in series.docs) {
    await serie.reference.delete();
  }

  // Borramos el ultimo peso de cada ejercicio
  final progreso = await FirebaseFirestore.instance
      .collection('progreso_ejercicios')
      .where('uid', isEqualTo: user.uid)
      .get();
  for (final ejercicio in progreso.docs) {
    await ejercicio.reference.delete();
  }

  // Borramos sus sesiones de entrenamiento en users/uid/sessions
  final sesiones = await FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .collection('sessions')
      .get();
  for (final sesion in sesiones.docs) {
    await sesion.reference.delete();
  }

  // Borramos su documento de users
  await FirebaseFirestore.instance.collection('users').doc(user.uid).delete();

  // Borramos la cuenta de Firebase Auth
  await user.delete();
}
