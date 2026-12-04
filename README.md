# 🎊 NavarraFest 🔴⚪

**NavarraFest** es una aplicación multiplataforma desarrollada con **Flutter**, **FastAPI** y **PostgreSQL (Supabase)** para descubrir, geolocalizar y organizar la asistencia a las festividades y eventos locales de los municipios de Navarra.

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

- **Android (`.apk`):** Descarga directa desde [GitHub Releases](https://github.com/Mugica-Alvaro/TU_REPO/releases/latest) (requiere permitir la instalación desde el navegador/fuentes externas en Android).
- **iOS / Web (Web App / PWA):** Acceso desde navegador en [`URL_DE_TU_WEB_APP`](https://URL_DE_TU_WEB_APP); en iPhone/iPad puede anclarse a la pantalla de inicio desde Safari mediante **Compartir → Añadir a pantalla de inicio**.

---

## 🏗️ Arquitectura y Tecnologías Utilizadas

El sistema sigue una arquitectura cliente-servidor multicapa desacoplada sobre **HTTPS** y **JSON**:

| Capa / Ámbito | Tecnologías y Servicios | Función |
| :--- | :--- | :--- |
| **Cliente (Móvil y Web)** | Flutter, Dart, `flutter_map`, `latlong2`, `geolocator`, `table_calendar`, `image_picker`, `url_launcher`, `http`, `intl` | Interfaz multiplataforma, GPS, mapa con GeoJSON, calendario, avatares y consumo de la API REST. |
| **Backend (API REST)** | Python, FastAPI, Render (`https://navafest.onrender.com`) | Autenticación JWT, validación de reglas de negocio, rutas/OSRM, administración y orquestación de datos. |
| **Base de Datos** | PostgreSQL en Supabase | Persistencia relacional de `municipios`, `fiestas`, `usuarios` y `asistencias`. |
| **Servicios Externos** | OpenStreetMap, OSRM, Google Maps, SendGrid API | Teselas cartográficas, cálculo de rutas por carretera, navegación externa y envío de códigos de verificación. |

---

## 🚀 Instalación y Ejecución en Local

### 1. Clonar el repositorio
```bash
git clone https://github.com/Mugica-Alvaro/TU_REPO.git
cd TU_REPO
```

### 2. Dependencias del cliente Flutter
Asegúrate de contar con una versión de **Flutter / Dart** compatible con la restricción `environment.sdk` definida en `pubspec.yaml` y ejecuta:

```bash
flutter pub get
```

### 3. Ejecutar la aplicación
- **En navegador / Web:**
  ```bash
  flutter run -d chrome
  ```
- **En dispositivo Android conectado:**
  ```bash
  flutter run
  ```
- **Compilar `.apk` de release:**
  ```bash
  flutter build apk --release
  ```

> **Nota sobre iOS:** Para compilar y desplegar una app nativa en iOS se requiere un equipo Mac con **macOS** y **Xcode** actualizados acordes al SDK y cuenta de desarrollador de Apple; como alternativa multiplataforma, la aplicación puede utilizarse como **Web App (PWA)** en el navegador móvil.

---

## 👥 Autores y Contexto Académico

Proyecto desarrollado en el marco de la asignatura **Aplicaciones Sobre Redes de Ordenadores** (4.º Grado en Ingeniería Informática — UPNA) por:
- **Jon Guardia**
- **Javier Larrea**
- **Álvaro Múgica**
- **Xabier Villegas**
