# 🎊 NavaFest 🔴⚪

**NavaFest** es una aplicación multiplataforma desarrollada con **Flutter**, **FastAPI** y **PostgreSQL (Supabase)** para descubrir, geolocalizar y organizar la asistencia a las festividades y eventos locales de los municipios de Navarra.

Centraliza en una interfaz móvil y web accesible en español (`es_ES`) el calendario festivo, la cartografía interactiva con el contorno foral (`navarra.geojson`), el cálculo de distancias y tiempos reales por carretera mediante **OSRM** y el acceso directo a **Google Maps**.

---

## ✨ Características Principales

### 🗺️ Exploración y Mapa Interactivo de Navarra
- **Cartografía abierta y contorno foral:** Visualización con `flutter_map`, `latlong2` y **OpenStreetMap**, incluyendo el polígono territorial de Navarra desde un recurso local (`navarra.geojson`).
- **Pines dinámicos y buscador:** Marcadores adaptados según el nivel de afluencia/asistentes, buscador con autocompletado de municipios y consulta de próximas celebraciones en localidades sin fiesta en la fecha elegida.
- **Vista de lista y tarjetas interactivas:** Consulta de fiestas por fecha con ordenación dinámica por proximidad o por número de asistentes mediante el componente `FiestaCard`.

### 📍 Geolocalización, Rutas y Guiado
- **GPS en tiempo real:** Detección de ubicación con `geolocator` y marcador de posición en el mapa.
- **Distancias y tiempos reales por carretera:** Cálculo de kilómetros y minutos estimados a través de **OSRM** (con caché en el backend y respaldo geodésico local).
- **Integración con Google Maps:** Acceso directo a la ruta y pestaña dedicada **Cómo llegar**.

### 📅 Calendario, Asistencias y Perfil
- **Calendario interactivo:** Selección de fechas con `table_calendar` resaltando los días con celebraciones programadas.
- **Confirmación de asistencia e historial:** Botón **"Voy a ir"** con actualización inmediata del contador y apartado **Mis fiestas** con el historial de eventos confirmados.
- **Cuenta y seguridad:** Registro con verificación por correo electrónico mediante código de 6 dígitos (10 minutos de validez), inicio de sesión con **JWT** y contraseñas cifradas con **bcrypt**, edición de perfil, avatar y recuperación/cambio de contraseña.

### 🛡️ Panel de Administración
- Acceso restringido por rol (`admin`) tanto en cliente como en API para consultar métricas generales y gestionar (**CRUD**) usuarios, fiestas y municipios.

---

## 📲 Descarga y Acceso (Lanzamiento)

- **Android (`.apk`):** Descarga directa desde [GitHub Releases](https://github.com/Mugica-Alvaro/NavaFest/releases/latest) (requiere permitir la instalación desde el navegador/fuentes externas en Android).
- **iOS / Web (Web App / PWA):** Acceso desde navegador en [NavaFest Web App](https://navafest-web-3fb6a.web.app/); en iPhone/iPad puede anclarse a la pantalla de inicio desde Safari mediante **Compartir → Añadir a pantalla de inicio**.

> **Nota sobre iOS:** Para compilar y desplegar una app nativa en iOS se requiere un equipo Mac con **macOS** y **Xcode** actualizados acordes al SDK y cuenta de desarrollador de Apple; como alternativa multiplataforma, la aplicación puede utilizarse como **Web App (PWA)** en el navegador móvil.

---

## 🏗️ Arquitectura

El sistema sigue una arquitectura cliente-servidor multicapa desacoplada sobre **HTTPS** y **JSON**:

![Diagrama de arquitectura de NavaFest](docs/arquitectura.png)


## 🏗️ Tecnologías Utilizadas

| Capa / Ámbito | Tecnologías y Servicios | Función |
| :--- | :--- | :--- |
| **Cliente (Móvil y Web)** | Flutter, Dart, `flutter_map`, `latlong2`, `geolocator`, `table_calendar`, `image_picker`, `url_launcher`, `http`, `intl` | Interfaz multiplataforma, GPS, mapa con GeoJSON, calendario, avatares y consumo de la API REST. |
| **Backend (API REST)** | Python, FastAPI, Render (`https://navafest.onrender.com`) | Autenticación JWT, validación de reglas de negocio, rutas/OSRM, administración y orquestación de datos. |
| **Base de Datos** | PostgreSQL en Supabase | Persistencia relacional de `municipios`, `fiestas`, `usuarios` y `asistencias`. |
| **Servicios Externos** | OpenStreetMap, OSRM, Google Maps, SendGrid API, Gmail | Teselas cartográficas, cálculo de rutas por carretera, navegación externa, verificación/recuperación por correo y sugerencias. |

---

## 📁 Estructura del Proyecto

```text
navarrafest/
├── docs/                            # Diagramas y recursos visuales (arquitectura.png, App Logo.jpeg)
├── src/
│   ├── BackEnd/                     # API REST en Python (FastAPI) y conexión a Supabase
│   │   ├── SQL/                     # Scripts y consultas SQL
│   │   ├── routers/                 # Endpoints modulares (auth, fiestas, municipios, rutas, admin)
│   │   ├── database.py              # Conexión SQLAlchemy (PostgreSQL) y cliente Supabase
│   │   ├── main.py                  # Punto de entrada de la aplicación FastAPI
│   │   ├── models.py                # Modelos ORM (Usuario, Municipio, Fiesta, Asistencia)
│   │   ├── schemas.py               # Esquemas de validación y respuesta (Pydantic)
│   │   ├── seguridad.py             # Gestión de JWT, hashing y control de roles
│   │   ├── requirements.txt         # Dependencias de Python
│   │   └── requisitosRender.txt     # Requisitos específicos para despliegue en Render
│   └── FrontEnd/
│       └── navarrafest/             # Cliente multiplataforma en Flutter / Dart
│           ├── android/             # Configuración de compilación nativa Android (.apk)
│           ├── assets/              # Recursos estáticos y cartografía (navarra.geojson, imágenes)
│           ├── ios/                 # Estructura base de iOS
│           ├── lib/                 # Código fuente Dart (pantallas, servicios, modelos, widgets)
│           ├── test/                # Pruebas automatizadas
│           ├── web/                 # Configuración y soporte Web / PWA
│           ├── firebase.json        # Configuración de Firebase Hosting
│           ├── .firebaserc          # Proyecto vinculado de Firebase
│           ├── pubspec.yaml         # Dependencias y configuración de Flutter
│           ├── pubspec.lock         # Versiones resueltas de dependencias
│           └── Wireframe NavaFest.drawio.xml  # Diseño de pantallas / wireframes
├── .gitignore                       # Reglas de exclusión de Git
└── README.md                        # Documentación principal del proyecto

```
---

## 🔌 Endpoints Principales de la API

La API REST se expone sobre HTTPS en `https://navafest.onrender.com` e intercambia datos en formato **JSON**. Los endpoints privados requieren cabecera `Authorization: Bearer <token>` (JWT) y los de administración exigen además rol `admin`.

| Área | Endpoints clave | Función | Acceso |
| :--- | :--- | :--- | :--- |
| **Autenticación** | `POST /auth/solicitar-codigo`<br>`POST /auth/verificar-y-registrar`<br>`POST /auth/login`<br>`POST /auth/recuperar-contrasena/solicitar`<br>`POST /auth/recuperar-contrasena/confirmar` | Envío de código OTP por correo (SendGrid), registro verificado, inicio de sesión con JWT y recuperación de contraseña. | Público |
| **Perfil y cuenta** | `GET /auth/me`<br>`PUT /auth/me`<br>`PUT /auth/me/contrasena`<br>`POST /auth/avatar`<br>`DELETE /auth/me` | Consulta y edición del perfil, cambio de contraseña, subida de avatar a Supabase Storage y eliminación de cuenta. | JWT |
| **Catálogo y asistencias** | `GET /municipios/`<br>`GET /fiestas/?fecha=YYYY-MM-DD`<br>`GET /fiestas/mis-asistencias`<br>`POST /fiestas/{id_fiesta}/asistencia?fecha=YYYY-MM-DD`<br>`DELETE /fiestas/{id_fiesta}/asistencia?fecha=YYYY-MM-DD` | Listado de municipios, fiestas por fecha, historial de asistencias y alta/baja de asistencia en un día concreto. | JWT |
| **Rutas** | `POST /rutas/distancias` | Cálculo de distancias y tiempos estimados por carretera mediante OSRM con caché en memoria. | App / Público |
| **Administración** | `GET /admin/estadisticas`<br>`GET / POST / PUT / DELETE /admin/usuarios/...`<br>`POST / PUT / DELETE /admin/fiestas/...`<br>`GET / POST / PUT / DELETE /admin/municipios/...` | Métricas generales y gestión CRUD de usuarios (incluido cambio de rol), fiestas y municipios. | Rol `admin` |

---

## 👥 Autores y Contexto Académico

Proyecto desarrollado en el marco de la asignatura **Aplicaciones Sobre Redes de Ordenadores** (4.º Grado en Ingeniería Informática — UPNA) por:
- **Jon Guardia**
- **Javier Larrea**
- **Álvaro Múgica**
- **Xabier Villegas**
