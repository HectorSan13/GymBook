import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/workout_session.dart';
import '../models/daily_goals.dart';

class ProgressService extends ChangeNotifier {
  // Instancia única (Singleton)
  static final ProgressService instance = ProgressService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sessionsSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _goalsSubscription;

  DailyGoals _dailyGoals = const DailyGoals(
    targetCalories: 500,
    targetMinutes: 45,
  );

  List<WorkoutSession> _sessions = [];

  ProgressService._internal() {
    _initAuthListener();
  }

  DailyGoals get dailyGoals => _dailyGoals;
  List<WorkoutSession> get sessions => List.unmodifiable(_sessions);

  String? get _currentUserId => _auth.currentUser?.uid;

  // Escucha los cambios de sesión del usuario en Firebase Auth
  void _initAuthListener() {
    _authSubscription = _auth.authStateChanges().listen((user) {
      if (user != null) {
        _subscribeToUserData(user.uid);
      } else {
        _cancelSubscriptions();
        _sessions = [];
        _dailyGoals = const DailyGoals();
        notifyListeners();
      }
    });
  }

  // Se suscribe a las sesiones y metas en tiempo real de Firestore
  void _subscribeToUserData(String uid) {
    _cancelSubscriptions();

    // 1. Escuchar la subcolección de sesiones del usuario: users/{uid}/sessions
    _sessionsSubscription = _firestore
        .collection('users')
        .doc(uid)
        .collection('sessions')
        .orderBy('date', descending: true)
        .snapshots()
        .listen(
      (snapshot) {
        _sessions = snapshot.docs.map((doc) {
          return WorkoutSession.fromMap(doc.data(), docId: doc.id);
        }).toList();
        notifyListeners();
      },
      onError: (error) {
        if (kDebugMode) {
          print('Error al escuchar sesiones de Firestore: $error');
        }
      },
    );

    // 2. Escuchar las metas diarias guardadas en users/{uid} -> dailyGoals
    _goalsSubscription = _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen(
      (docSnapshot) {
        final data = docSnapshot.data();
        if (data != null && data.containsKey('dailyGoals')) {
          _dailyGoals = DailyGoals.fromMap(
            data['dailyGoals'] as Map<String, dynamic>?,
          );
          notifyListeners();
        }
      },
      onError: (error) {
        if (kDebugMode) {
          print('Error al escuchar metas de Firestore: $error');
        }
      },
    );
  }

  void _cancelSubscriptions() {
    _sessionsSubscription?.cancel();
    _sessionsSubscription = null;
    _goalsSubscription?.cancel();
    _goalsSubscription = null;
  }

  // Calorías acumuladas hoy (calculadas a partir de sesiones reales)
  int get todayCalories {
    final now = DateTime.now();
    return _sessions
        .where((s) => _isSameDay(s.date, now))
        .fold(0, (sum, s) => sum + s.caloriesBurned);
  }

  // Minutos acumulados hoy (calculados a partir de sesiones reales)
  int get todayMinutes {
    final now = DateTime.now();
    return _sessions
        .where((s) => _isSameDay(s.date, now))
        .fold(0, (sum, s) => sum + s.durationMinutes);
  }

  // Actualizar meta diaria y persistirla en Firestore
  Future<void> updateDailyGoals({int? targetCalories, int? targetMinutes}) async {
    _dailyGoals = _dailyGoals.copyWith(
      targetCalories: targetCalories,
      targetMinutes: targetMinutes,
    );
    notifyListeners();

    final uid = _currentUserId;
    if (uid != null) {
      try {
        await _firestore.collection('users').doc(uid).set({
          'dailyGoals': _dailyGoals.toMap(),
        }, SetOptions(merge: true));
      } catch (e) {
        if (kDebugMode) {
          print('Error al guardar dailyGoals en Firestore: $e');
        }
      }
    }
  }

  // Agregar una nueva sesión completada en Firestore
  Future<void> addSession(WorkoutSession session) async {
    final uid = _currentUserId;
    if (uid != null) {
      try {
        await _firestore
            .collection('users')
            .doc(uid)
            .collection('sessions')
            .doc(session.id)
            .set(session.toMap());
      } catch (e) {
        if (kDebugMode) {
          print('Error al guardar sesión en Firestore: $e');
        }
        // Fallback local si hay error de red
        _sessions.removeWhere((s) => s.id == session.id);
        _sessions.insert(0, session);
        notifyListeners();
      }
    } else {
      // Modo local/sin conexión
      _sessions.removeWhere((s) => s.id == session.id);
      _sessions.insert(0, session);
      notifyListeners();
    }
  }

  // Eliminar una sesión del historial en Firestore
  Future<void> deleteSession(String sessionId) async {
    final uid = _currentUserId;
    if (uid != null) {
      try {
        await _firestore
            .collection('users')
            .doc(uid)
            .collection('sessions')
            .doc(sessionId)
            .delete();
      } catch (e) {
        if (kDebugMode) {
          print('Error al eliminar sesión en Firestore: $e');
        }
        _sessions.removeWhere((s) => s.id == sessionId);
        notifyListeners();
      }
    } else {
      _sessions.removeWhere((s) => s.id == sessionId);
      notifyListeners();
    }
  }

  // Obtener sesiones para un día específico
  List<WorkoutSession> getSessionsForDay(DateTime day) {
    return _sessions.where((s) => _isSameDay(s.date, day)).toList();
  }

  // Saber si se entrenó en un día específico
  bool hasSessionOnDay(DateTime day) {
    return _sessions.any((s) => _isSameDay(s.date, day));
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _cancelSubscriptions();
    super.dispose();
  }
}
