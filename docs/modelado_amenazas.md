# Modelado de Amenazas (STRIDE)

Este documento desarrolla el **Modelado de Amenazas** de **GymBook** (Flutter + Firebase) con base en la arquitectura y requerimientos definidos en [`requerimientos.md`](./requerimientos.md), respondiendo las cuatro preguntas fundamentales de la metodología vista en clase:

1. ¿Qué estamos construyendo?
2. ¿Qué puede ir mal?
3. ¿Qué podemos hacer para resolver?
4. ¿Se hizo un buen trabajo?

---

## 1. ¿Qué estamos construyendo? (Activos y DFD)

**GymBook** es una aplicación móvil multiplataforma en **Flutter (Dart)** con backend en **Firebase Authentication** y **Cloud Firestore**, que cubre autenticación (RF-01), perfil (RF-02), catálogo de ejercicios (RF-03), rutinas personalizadas (RF-04), entrenamiento activo (RF-05) y metas/progreso diario (RF-06).

### Activos críticos
* **Credenciales y tokens de sesión:** Flujos de registro e inicio de sesión (`login_screen.dart`, `register_screen.dart`).
* **Datos personales del usuario:** Correo, apodo y foto de perfil (`profile_screen.dart`, `user_service.dart`).
* **Datos de entrenamiento en la nube:** Rutinas, metas diarias y sesiones completadas en Cloud Firestore (`firestore_service.dart`, `progress_service.dart`).
* **Código fuente, configuración y dependencias:** Repositorio Git, `firebase_options.dart` y `pubspec.lock`.

### Diagrama de Flujo de Datos (DFD) y Límites de Confianza
```mermaid
flowchart LR
    U(["Usuario"])

    subgraph TB1["Límite de Confianza 1: Dispositivo Móvil (No confiable)"]
        UI["Presentación Flutter\n(screens / widgets)"]
        SRV["Servicios Dart\n(user, firestore, progress, active_workout)"]
        MOD["Modelos y Configuración\n(models / dummy_data / firebase_options.dart)"]
        UI --> SRV
        SRV --> MOD
    end

    subgraph TB2["Límite de Confianza 2: Nube Firebase"]
        AUTH["Firebase Authentication\n(Identidad y Tokens JWT)"]
        DB[("Cloud Firestore\n(Perfil, Rutinas, Progreso)")]
    end

    U -- "1. Credenciales y acciones" --> UI
    SRV -- "2. Autenticación (HTTPS/TLS)" --> AUTH
    AUTH -- "3. Token JWT / UID" --> SRV
    SRV -- "4. Lectura/Escritura + Token (HTTPS/TLS)" --> DB
    AUTH -. "5. Validación de Security Rules" .-> DB
```

---

## 2. ¿Qué puede ir mal? y 3. ¿Qué podemos hacer para resolver?

Se aplica la metodología **STRIDE** completa sobre el DFD y se asigna un **Score de Riesgo (1 a 10)** (Impacto × Probabilidad) para priorizar las tareas de remediación:
* **8–10 (Crítico / Alto):** Remediación inmediata obligatoria.
* **5–7 (Medio):** Remediación planificada en el ciclo actual.
* **1–4 (Bajo):** Control preventivo y buenas prácticas.

| ID | Categoría STRIDE | Amenaza identificada | Componente afectado | Req. asociado | Score | Control típico | Mitigación propuesta |
| :--- | :--- | :--- | :--- | :--- | :---: | :--- | :--- |
| **T-01** | **E** — Elevation of Privilege *(Elevación de privilegios)* | Reglas de Cloud Firestore en modo prueba o permisivas permiten que un usuario lea, modifique o borre perfiles, rutinas o progreso de otro usuario cambiando el `uid` (IDOR). | `firestore_service.dart`, `user_service.dart`, Reglas de Firestore | RF-02, RF-04, RF-06, **RNF-01** | **9 (Crítico)** | **Autorización** | Configurar Firestore Security Rules estrictas exigiendo `request.auth != null && request.auth.uid == userId` en todas las colecciones privadas. |
| **T-02** | **S** — Spoofing *(Suplantación de identidad)* | Un atacante accede a cuentas legítimas mediante fuerza bruta o contraseñas débiles si no se validan políticas mínimas de seguridad en registro y login. | `login_screen.dart`, `register_screen.dart`, Firebase Auth | RF-01, **RNF-02** | **8 (Alto)** | **Autenticidad** | Validar formato de correo y política mínima de contraseña (mínimo 8 caracteres, combinación de letras y números) en `register_screen.dart`, delegar gestión de sesiones a Firebase Auth y habilitar verificación de correo. |
| **T-03** | **I** — Information Disclosure *(Divulgación de información)* | Exposición de datos sensibles por medio de `print()` en consola, mensajes de error detallados de Firebase que permiten enumerar cuentas existentes, o secretos/tokens subidos al repositorio. | `login_screen.dart`, `firebase_options.dart`, Repositorio Git | RF-01, RF-02, **RNF-03**, **RNF-05** | **7 (Medio)** | **Confidencialidad** | Usar mensajes de error genéricos en login (ej. *"Correo o contraseña incorrectos"*), eliminar `print()` de depuración con datos sensibles, restringir API Keys en Google Cloud y ejecutar escaneo de secretos (**Gitleaks**) en CI/CD. |
| **T-04** | **T** — Tampering *(Manipulación de datos)* | Un atacante modifica peticiones desde el cliente o envía valores fuera de rango (metas negativas, textos excesivos, campos extra) para corromper documentos en Firestore o explotar dependencias vulnerables. | `create_routine_screen.dart`, `goal_adjust_dialog.dart`, `progress_service.dart`, `pubspec.lock` | RF-04, RF-06, **RNF-01**, **RNF-04** | **7 (Medio)** | **Integridad** | Validar tipos, longitudes y rangos tanto en los formularios de Flutter como en las reglas de Firestore (`request.resource.data`) y auditar dependencias de terceros con **SCA (Trivy)** en el pipeline. |
| **T-05** | **D** — Denial of Service *(Denegación de servicio)* | Consultas sin límite o envíos repetitivos de escritura a Firestore (doble clic, bucles o cliente automatizado) saturan la cuota gratuita de Firebase y degradan la app. | `firestore_service.dart`, `routines_screen.dart`, `active_workout_service.dart` | RF-04, RF-05, RF-06, **RNF-01** | **6 (Medio)** | **Disponibilidad** | Acotar consultas con `.limit()`, deshabilitar botones durante operaciones asíncronas, validar tamaño máximo de campos en Firestore Rules y configurar alertas de cuota/presupuesto en Firebase. |
| **T-06** | **R** — Repudiation *(Repudio)* | Un usuario modifica su perfil o elimina una rutina/sesión y niega haber realizado la operación al no existir marca de tiempo ni registro de autoría. | `firestore_service.dart`, `user_service.dart` | RF-02, RF-04, **RNF-05** | **4 (Bajo)** | **No repudio** | Registrar metadatos de auditoría (`userId`, `createdAt`, `updatedAt` mediante `FieldValue.serverTimestamp()`) en los documentos y conservar logs de eventos de autenticación en Firebase. |

---

## 4. Árbol de Ataques (Amenaza prioritaria: T-01 y T-02)

Para profundizar en las amenazas con mayor score, el siguiente árbol modela las rutas que un atacante podría seguir para comprometer datos privados de otro usuario:

```mermaid
flowchart TD
    OBJ["Objetivo del Atacante:\nAcceder o alterar datos privados de otro usuario"]

    OBJ --> A1["Ruta A (OR):\nExplotar Cloud Firestore sin autorización (T-01)"]
    OBJ --> A2["Ruta B (OR):\nComprometer cuenta en Firebase Auth (T-02 / T-03)"]
    OBJ --> A3["Ruta C (OR):\nObtener secretos del repositorio o del APK (T-03)"]

    A1 --> A1_1["Obtener projectId y apiKey\ndesde firebase_options.dart"]
    A1_1 --> A1_2["Consultar/escribir directamente\nen documentos de otro UID"]
    A1_2 --> M1["Mitigación: Reglas Firestore\nrequest.auth.uid == userId"]

    A2 --> A2_1["Detectar correos registrados\npor mensajes de error específicos"]
    A2_1 --> A2_2["Probar contraseñas débiles\no credenciales filtradas"]
    A2_2 --> M2["Mitigación: Mensajes genéricos\ny política mínima de contraseñas"]

    A3 --> A3_1["Inspeccionar historial de commits\nen busca de llaves o credenciales"]
    A3_1 --> M3["Mitigación: Escaneo Gitleaks en CI/CD\ny rotación de credenciales"]
```

---

## 5. ¿Se hizo un buen trabajo? (Validación del modelado)

El modelado se validará en las fases posteriores del proyecto mediante tres verificaciones comprobables:
1. **Cobertura automatizada en CI/CD (Criterios 4 y 6):** Pipeline activo en GitHub Actions ejecutando **SAST** (`flutter analyze`), **SCA** (`Trivy`) y **escaneo de secretos** (`Gitleaks`) en cada cambio.
2. **Validación de control de acceso y entrada (Criterio 4):** Revisión de reglas de Cloud Firestore y pruebas funcionales sobre `login_screen.dart`, `register_screen.dart` y servicios de datos.
3. **Evidencia de remediación (Criterio 5):** Corrección implementada y verificada de las amenazas de prioridad **Crítica/Alta/Media** (**T-01**, **T-02** y **T-03**) comparando los resultados antes y después de los cambios.

---

## Referencias
* **Microsoft Threat Modeling / STRIDE:** Clasificación de amenazas y controles típicos de mitigación (Autenticidad, Integridad, No repudio, Confidencialidad, Disponibilidad y Autorización).
* **OWASP Threat Modeling Process:** Las cuatro preguntas fundamentales y diagramas de flujo de datos con límites de confianza.
* **OWASP MASVS:** Controles de autenticación, almacenamiento y comunicación segura en aplicaciones móviles.