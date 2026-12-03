import 'package:flutter/foundation.dart';

// Validaciones que usamos antes de mandar datos a Firebase
// Largo maximo del nombre de una rutina igual que en firestore.rules
const int maxNombreRutina = 40;

// Revisa que el correo tenga forma de correo: algo@algo.algo
bool correoValido(String correo) {
  final regex = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');
  return regex.hasMatch(correo);
}

// La contrasena debe tener minimo 8 caracteres, con letras y numeros
bool passwordSegura(String password) {
  if (password.length < 8) return false;
  final tieneLetra = RegExp(r'[A-Za-z]').hasMatch(password);
  final tieneNumero = RegExp(r'[0-9]').hasMatch(password);
  return tieneLetra && tieneNumero;
}

// Solo imprime errores en modo debug, en la app final no sale nada en consola
void logError(String mensaje, Object error) {
  if (kDebugMode) {
    debugPrint('$mensaje: $error');
  }
}
