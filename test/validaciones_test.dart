import 'package:flutter_test/flutter_test.dart';
import 'package:gymbook/services/validaciones.dart';

// Pruebas de las validaciones del registro (T-02)
void main() {
  group('correoValido', () {
    test('acepta un correo normal', () {
      expect(correoValido('jair@iteso.mx'), true);
    });

    test('rechaza correos mal escritos', () {
      expect(correoValido('jairiteso.mx'), false);
      expect(correoValido('jair@'), false);
      expect(correoValido('jair@iteso'), false);
      expect(correoValido(''), false);
    });
  });

  group('passwordSegura', () {
    test('acepta 8 caracteres con letras y numeros', () {
      expect(passwordSegura('gymbook1'), true);
    });

    test('rechaza contrasenas de menos de 8', () {
      expect(passwordSegura('gym123'), false);
    });

    test('rechaza solo letras o solo numeros', () {
      expect(passwordSegura('abcdefgh'), false);
      expect(passwordSegura('12345678'), false);
    });
  });
}
