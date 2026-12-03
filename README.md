# GymBook
GymBook es una aplicación móvil intuitiva y minimalista orientada a entusiastas del fitness que buscan organizar, planificar y dar seguimiento a sus rutinas de entrenamiento de manera eficiente.

La app está hecha en Flutter y usa Firebase Authentication para las cuentas y Cloud Firestore para guardar rutinas, progreso y perfiles.

## Proyecto de Desarrollo Seguro de Software

Este repositorio es un fork de GymBook que usamos para el proyecto final de Desarrollo Seguro de Software en el ITESO. Revisamos la seguridad de la app, encontramos varios problemas y los corregimos.

- **main**: la app como estaba antes de los cambios de seguridad.
- **seguridad**: la app con todas las correcciones.
- **Pull Request #1**: junta los cambios de seguridad hacia main y ahí corre el pipeline.

El documento completo con las pruebas, las correcciones y el pentest está en `docs/`.

## Qué encontramos y qué arreglamos

| Problema | Qué hicimos |
|---|---|
| La base de datos estaba en modo de prueba y cualquiera sin cuenta podía leer y escribir todo | Escribimos `firestore.rules` para que cada usuario solo pueda ver y cambiar sus propios datos |
| El registro aceptaba contraseñas de 6 caracteres | Ahora se piden mínimo 8 con letras y números, y se valida el correo |
| El login decía si un correo existía o no | Ahora sale un solo mensaje genérico y activamos la protección contra enumeración en Firebase |
| Había prints con errores de Firebase y errores técnicos en pantalla | Los cambiamos por `logError()`, que solo imprime en modo debug |
| Se podían guardar nombres de rutina de cualquier tamaño | Límite de 40 caracteres en la app y en las reglas |
| No se guardaba cuándo se creaban o editaban las rutinas | Se guardan `createdAt` y `updatedAt` con la hora del servidor |

## Estructura

```
lib/                          código de la app
lib/services/validaciones.dart validaciones de correo, contraseña y logs
firestore.rules               reglas de seguridad de Firestore
docs/                         requerimientos, modelado de amenazas y documento final
security/semgrep/             reglas de Semgrep para el SAST
security/firestore-tests/     ataques a las reglas en el emulador
test/                         pruebas unitarias de Flutter
.github/workflows/            pipeline de seguridad
```

## Cómo correr la app

```
flutter pub get
flutter run
```

## Cómo correr las pruebas

Pruebas unitarias y análisis de Dart:

```
flutter test
flutter analyze
```

Semgrep con nuestras reglas:

```
semgrep scan --config security/semgrep/reglas-gymbook.yml --metrics=off lib
```

Gitleaks para buscar secretos:

```
gitleaks detect --source . --config .gitleaks.toml -v
```

Pruebas de las reglas de Firestore en el emulador (necesita Node y Java):

```
cd security/firestore-tests
npm install
npm test
```

## Pipeline

Cada push a main o a seguridad, y cada Pull Request hacia main, corre el workflow `.github/workflows/seguridad.yml` con estos pasos:

1. Gitleaks para secretos en todo el historial
2. Semgrep con nuestras reglas
3. flutter analyze y flutter test
4. OSV-Scanner para revisar las librerías de `pubspec.lock`
5. Pruebas de ataque a `firestore.rules` en el emulador

Si alguno falla, el
