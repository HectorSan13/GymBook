# Requerimientos y Arquitectura del Sistema

## 1. Descripción General
GymBook es una aplicación móvil multiplataforma desarrollada en **Flutter (Dart)** con backend en **Firebase** (Firebase Authentication y Cloud Firestore). Permite a los usuarios registrarse, gestionar su perfil, consultar un catálogo de ejercicios, crear rutinas personalizadas, ejecutar sesiones de entrenamiento activas y dar seguimiento a sus metas diarias y progreso.

---

## 2. Requerimientos Funcionales (RF)

| ID | Requerimiento | Módulo / Pantallas asociadas |
| :--- | :--- | :--- |
| **RF-01** | **Autenticación y registro:** El sistema debe permitir crear cuentas nuevas e iniciar sesión mediante correo y contraseña usando Firebase Auth. | `welcome_screen.dart`, `login_screen.dart`, `register_screen.dart` |
| **RF-02** | **Gestión de perfil:** El usuario autenticado debe poder consultar y editar su perfil (foto, apodo y correo) así como ajustar preferencias de la app. | `profile_screen.dart`, `settings_screen.dart`, `user_service.dart` |
| **RF-03** | **Catálogo de ejercicios:** El usuario debe poder explorar ejercicios categorizados y visualizar el detalle técnico de cada uno. | `exercises_list_screen.dart`, `exercise_detail_screen.dart`, `dummy_data.dart` |
| **RF-04** | **Gestión de rutinas:** El usuario debe poder crear, listar y consultar el detalle de sus rutinas personalizadas almacenadas en la nube. | `routines_screen.dart`, `create_routine_screen.dart`, `routine_detail_screen.dart`, `firestore_service.dart` |
| **RF-05** | **Entrenamiento activo:** El usuario debe poder iniciar y controlar una sesión de entrenamiento en curso, con acceso rápido mediante barra inferior activa. | `active_workout_screen.dart`, `active_workout_service.dart`, `active_workout_mini_bar.dart` |
| **RF-06** | **Progreso y metas diarias:** El sistema debe registrar sesiones completadas, mostrar anillos de progreso diario y permitir ajustar metas personales. | `progress_screen.dart`, `progress_service.dart`, `daily_progress_rings.dart`, `goal_adjust_dialog.dart` |

---

## 3. Requerimientos No Funcionales y de Seguridad (RNF)
Definidos bajo el marco **NIST SSDF** (*Preparar la Organización* y *Generar Software "Well Secured"*):

| ID | Categoría | Requerimiento |
| :--- | :--- | :--- |
| **RNF-01** | **Control de acceso** | Cada usuario autenticado solo podrá leer y modificar sus propios documentos (perfil, rutinas, metas y sesiones) en Cloud Firestore validando su `uid`. |
| **RNF-02** | **Autenticación segura** | Las contraseñas deben cumplir políticas mínimas de longitud/complejidad, validarse en cliente y gestionarse exclusivamente a través de Firebase Authentication (sin almacenar credenciales en texto plano). |
| **RNF-03** | **Protección de datos y secretos** | La comunicación entre la app y Firebase debe viajar cifrada (HTTPS/TLS) y el repositorio no debe exponer llaves privadas, tokens ni credenciales hardcodeadas. |
| **RNF-04** | **Gestión de vulnerabilidades y cambios** | Todo cambio en el código se gestionará mediante Git/GitHub y deberá pasar por análisis automatizado en el pipeline CI/CD (SAST, SCA y escaneo de secretos). |
| **RNF-05** | **Manejo de errores y logging** | Los errores de autenticación y base de datos deben mostrarse al usuario con mensajes controlados, evitando imprimir información sensible o trazas internas en producción. |

---

## 4. Arquitectura del Sistema

El sistema utiliza una arquitectura **Cliente-BaaS (Backend as a Service)** separada en capas dentro de `lib/`:

1. **Capa de Presentación (`screens/` y `widgets/`):** Interfaz de usuario en Flutter (tema oscuro, navegación, formularios y anillos de progreso).
2. **Capa de Lógica y Servicios (`services/`):** Abstracción de comunicación con Firebase y estado de entrenamiento (`user_service`, `firestore_service`, `progress_service`, `active_workout_service`).
3. **Capa de Modelos y Datos (`models/` y `data/`):** Estructuras de datos (`Routine`, `Exercise`, `WorkoutSession`, `DailyGoals`) y catálogo base (`dummy_data`).
4. **Capa de Servicios en la Nube (Firebase):**
   * **Firebase Authentication:** Gestión de identidad y tokens de sesión.
   * **Cloud Firestore:** Base de datos NoSQL con reglas de seguridad basadas en `request.auth.uid`.

```mermaid
flowchart LR
    subgraph Cliente["App Móvil (Flutter / Dart)"]
        UI["Presentación\n(screens / widgets)"]
        SRV["Servicios\n(user, firestore, progress, active_workout)"]
        MOD["Modelos y Datos Locales\n(models / dummy_data)"]
        UI --> SRV
        SRV --> MOD
    end

    subgraph Firebase["Backend en la Nube (Firebase)"]
        AUTH["Firebase Authentication\n(Identidad y Tokens)"]
        DB["Cloud Firestore\n(Rutinas, Progreso, Perfil)"]
    end

    SRV -- "HTTPS / TLS (Credenciales y Token)" --> AUTH
    SRV -- "HTTPS / TLS (Consultas autenticadas)" --> DB
    AUTH -. "Valida UID en Reglas" .-> DB