import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gymbook/data/dummy_data.dart';
import 'package:gymbook/models/exercise.dart';
import 'package:gymbook/services/validaciones.dart';

List<Exercise> findExercisesByIds(List<String> ids) {
  final allExercises = temp_exercises.expand((cat) => cat.exercises).toList();
  final List<Exercise> result = [];

  for (final id in ids) {
    final index = allExercises.indexWhere((ex) => ex.id == id);
    if (index != -1) {
      result.add(allExercises[index]);
    }
  }
  return result;
}

// El uid que llega tiene que ser el de la sesion actual
// (antes sin sesion se guardaba con uid 'guest')
bool esUsuarioActual(String uid) {
  return uid == FirebaseAuth.instance.currentUser?.uid;
}

//CRUD rutinas
Future<void> addRoutine(String uid, String title, List<String> exerciseIds) async {
  if (!esUsuarioActual(uid)) return;
  CollectionReference rutinas = FirebaseFirestore.instance.collection('rutinas');

  try {
    await rutinas.add({
      'uid': uid,
      'title': title,
      'exerciseIds': exerciseIds,
      // fecha del servidor para saber cuando se creo (auditoria)
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  } catch (error) {
    logError('Error al agregar rutina', error);
  }
}

Stream<QuerySnapshot> getRoutinesStream(String uid) {
  CollectionReference rutinas = FirebaseFirestore.instance.collection('rutinas');
  return rutinas.where('uid', isEqualTo: uid).snapshots();
}

Future<void> updateRoutine(
    String routineId, String title, List<String> exerciseIds) async {
  CollectionReference rutinas = FirebaseFirestore.instance.collection('rutinas');

  try {
    await rutinas.doc(routineId).update({
      'title': title,
      'exerciseIds': exerciseIds,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  } catch (error) {
    logError('Error al actualizar rutina', error);
  }
}

Future<void> deleteRoutine(String routineId) async {
  CollectionReference rutinas = FirebaseFirestore.instance.collection('rutinas');

  try {
    await rutinas.doc(routineId).delete();
  } catch (error) {
    logError('Error al eliminar rutina', error);
  }
}

//Progrso de pesos
Future<void> saveExerciseProgress({
  required String uid,
  required String routineId,
  required String routineTitle,
  required String exerciseId,
  required String exerciseName,
  required String registro,
  String peso = '',
  String reps = '',
  String minutos = '',
}) async {
  if (!esUsuarioActual(uid)) return;

  CollectionReference historial =
  FirebaseFirestore.instance.collection('historial_series');

  try {
    await historial.add({
      'uid': uid,
      'routineId': routineId,
      'routineTitle': routineTitle,
      'exerciseId': exerciseId,
      'exerciseName': exerciseName,
      'peso': peso,
      'reps': reps,
      'minutos': minutos,
      'registro': registro,
      'fecha': Timestamp.now(),
    });
  } catch (error) {
    logError('Error al guardar en historial', error);
  }

  CollectionReference progreso =
  FirebaseFirestore.instance.collection('progreso_ejercicios');

  try {
    await progreso.doc('${uid}_$exerciseId').set({
      'uid': uid,
      'exerciseId': exerciseId,
      'exerciseName': exerciseName,
      'peso': peso,
      'reps': reps,
      'minutos': minutos,
      'registro': registro,
      'fecha': Timestamp.now(),
    });
  } catch (error) {
    logError('Error al actualizar progreso', error);
  }
}

Stream<DocumentSnapshot> getLastExerciseProgressStream(
    String uid, String exerciseId) {
  CollectionReference progreso =
  FirebaseFirestore.instance.collection('progreso_ejercicios');
  return progreso.doc('${uid}_$exerciseId').snapshots();
}
