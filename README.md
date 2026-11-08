# 🎊 NavarraFest🔴⚪

**NavarraFest** es la aplicación móvil definitiva para descubrir, localizar y organizar tus visitas a las fiestas patronales de todos los municipios de Navarra. 

Diseñada para ofrecer una experiencia fluida e intuitiva, la app permite a los usuarios explorar el mapa foral, encontrar los pueblos con más ambiente y saber exactamente a cuántos kilómetros están de su ubicación actual.

---

## ✨ Características Principales

### 📍 Geolocalización Inteligente (NUEVO)
- **Distancia en tiempo real:** Conoce exactamente a cuántos kilómetros te encuentras de cada fiesta (ej. *a 12.5 km*).
- **Ordenación por proximidad:** La lista de fiestas se ordena automáticamente de menor a mayor distancia gracias al GPS de tu dispositivo. Si deniegas el permiso, se ordena alfabéticamente.
- **Radar interactivo:** Pulsa el botón de ubicación en el mapa para centrar la vista en tu posición exacta (marcador azul) y recalcular las distancias.

### 🗺️ Exploración y Mapas
- **Mapa interactivo de Navarra:** Desarrollado con `flutter_map` y OpenStreetMap, incluye el polígono exacto de la frontera de Navarra mediante GeoJSON.
- **Buscador en tiempo real:** Autocompletado inteligente para buscar cualquier municipio y volar directamente hacia él en el mapa.
- **Pines dinámicos:** Los marcadores cambian de tamaño y color si el pueblo seleccionado está en fiestas ese día.

### 📅 Calendario y Organización
- **Filtro por fecha:** Selecciona cualquier día en el calendario interactivo para ver qué pueblos están de celebración.
- **Tarjetas de información (Floating UI):** Despliegue de tarjetas flotantes con las fechas exactas del evento (ej. *16/06/2027 - 20/06/2027*).

### 👤 Área de Usuario (Social)
- **Gestión de Perfil:** Registro, inicio de sesión, edición de datos personales y cambio de contraseña seguro.
- **Confirmación de asistencia:** Botón "Voy a ir" para sumarte a la fiesta.
- **Estadísticas:** Panel de usuario con el conteo total de fiestas a las que has asistido y tu historial personal.

---

## 🛠️ Tecnologías Utilizadas

**Frontend (Aplicación Móvil):**
- [Flutter](https://flutter.dev/) & Dart
- `flutter_map` y `latlong2` para la renderización de mapas.
- `geolocator` para el acceso al hardware GPS y cálculo de distancias.
- `table_calendar` para la gestión de fechas.
- `http` para la comunicación con la API.

**Backend (API REST):**
- Node.js & Express (Desplegado en Render)
- Base de datos conectada para sincronizar usuarios, municipios y asistencias en tiempo real.

---

## 🚀 Instalación y Despliegue Local

Sigue estos pasos para ejecutar el proyecto en tu máquina local o dispositivo físico:

1. **Clona el repositorio:**
   ```bash
   git clone [https://github.com/tu-usuario/navarrafest.git](https://github.com/tu-usuario/navarrafest.git)
   cd navarrafest
