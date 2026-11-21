import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:navarrafest/services/api_service.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'dart:convert';
import 'dart:async';

import 'package:http/http.dart' as http;

import 'package:geolocator/geolocator.dart';

import 'fiestas_mapa_screen.dart';
import 'fiesta_item.dart';
import 'fiesta_card.dart';
import 'municipio_item.dart';

enum _CriterioOrdenLista { distancia, asistentes }

class ListaFiestasScreen extends StatefulWidget {
  const ListaFiestasScreen({super.key});

  @override
  State<ListaFiestasScreen> createState() => _ListaFiestasScreenState();
}

class _ListaFiestasScreenState extends State<ListaFiestasScreen>
    with WidgetsBindingObserver {
  DateTime _fechaSeleccionada = Sesion.fechaSeleccionada;
  Position? _miUbicacion;
  StreamSubscription<ServiceStatus>? _gpsStatusSubscription;
  Map<int, RutaInfo> _rutasPorMunicipio = {};

  _CriterioOrdenLista? _criterioOrdenManual;

  _CriterioOrdenLista get _criterioOrdenActivo {
    if (_criterioOrdenManual != null) {
      if (_criterioOrdenManual == _CriterioOrdenLista.distancia &&
          _miUbicacion == null) {
        return _CriterioOrdenLista.asistentes;
      }
      return _criterioOrdenManual!;
    }
    return _miUbicacion != null
        ? _CriterioOrdenLista.distancia
        : _CriterioOrdenLista.asistentes;
  }

  static const String baseUrl = 'https://navafest.onrender.com/fiestas';

  List<FiestaItem> _todasLasFiestas = [];
  List<FiestaItem> _fiestasReales = [];
  List<MunicipioItem> _municipios = [];
  Set<DateTime> _diasConFiesta = {};

  bool _errorMunicipios = false;
  bool _cargando = true;
  String? _error;
  int _peticionDia = 0;
  bool _vistaMapa = Sesion.vistaMapa;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    initializeDateFormatting('es_ES', null);
    _cargarTodasLasFiestas();
    _cargarMunicipios();
    _obtenerUbicacionActual(mostrarAvisoSiFalla: !Sesion.avisoUbicacionOmitido);
    _escucharCambiosGPS();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _gpsStatusSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.resumed) return;

    if (_miUbicacion == null) {
      // Si no teníamos ubicación y el usuario volvió de Ajustes tras activarla, la pedimos
      _obtenerUbicacionActual(mostrarAvisoSiFalla: false);
    } else {
      // Si ya teníamos ubicación, comprobamos que no haya quitado el GPS o los permisos en Ajustes
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      final permission = await Geolocator.checkPermission();
      final sinPermiso =
          permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever;

      if (!serviceEnabled || sinPermiso) {
        if (!mounted) return;
        setState(() {
          _miUbicacion = null;
          _rutasPorMunicipio.clear();
        });
        _ordenarLista();
      }
    }
  }

  Future<void> _cargarMunicipios() async {
    final datos = await ApiService.obtenerMunicipios();
    if (!mounted) return;
    setState(() {
      if (datos == null) {
        _errorMunicipios = true;
      } else {
        _errorMunicipios = false;
        _municipios = datos
            .map<MunicipioItem>((j) => MunicipioItem.fromJson(j))
            .toList();
      }
    });
  }

  void _reintentar() {
    if (_error != null) _cargarTodasLasFiestas();
    if (_errorMunicipios) _cargarMunicipios();
  }

  Future<void> _cargarTodasLasFiestas() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final Map<String, String> headers = {'Content-Type': 'application/json'};
      if (Sesion.token != null && Sesion.token!.isNotEmpty) {
        headers['Authorization'] = 'Bearer ${Sesion.token}';
      }

      final response = await http.get(Uri.parse('$baseUrl/'), headers: headers);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
        final listaTodas = data
            .map((item) => FiestaItem.fromJson(item))
            .toList();

        Set<DateTime> dias = {};
        for (var fiesta in listaTodas) {
          if (fiesta.fechaInicio.isNotEmpty && fiesta.fechaFin.isNotEmpty) {
            try {
              DateTime start = DateTime.parse(fiesta.fechaInicio);
              DateTime end = DateTime.parse(fiesta.fechaFin);
              start = DateTime(start.year, start.month, start.day);
              end = DateTime(end.year, end.month, end.day);

              for (int i = 0; i <= end.difference(start).inDays; i++) {
                dias.add(start.add(Duration(days: i)));
              }
            } catch (_) {}
          }
        }

        setState(() {
          _todasLasFiestas = listaTodas;
          _diasConFiesta = dias;
          _cargando = false;
        });

        _filtrarFiestasPorDia(_fechaSeleccionada);
      } else {
        setState(() {
          _error = 'Error del servidor (${response.statusCode})';
          _cargando = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error de conexión con el servidor';
        _cargando = false;
      });
    }
  }

  Future<void> _filtrarFiestasPorDia(DateTime fecha) async {
    final peticion = ++_peticionDia;

    setState(() {
      _fechaSeleccionada = fecha;
      Sesion.fechaSeleccionada = fecha;
      _fiestasReales = [];
      _cargando = true;
      _error = null;
    });

    try {
      final Map<String, String> headers = {'Content-Type': 'application/json'};
      if (Sesion.token != null && Sesion.token!.isNotEmpty) {
        headers['Authorization'] = 'Bearer ${Sesion.token}';
      }

      final dia = DateFormat('yyyy-MM-dd').format(fecha);
      final response = await http.get(
        Uri.parse('$baseUrl/?fecha=$dia'),
        headers: headers,
      );

      if (!mounted || peticion != _peticionDia) return;

      if (response.statusCode != 200) {
        setState(() {
          _error = 'Error del servidor (${response.statusCode})';
          _cargando = false;
        });
        return;
      }

      final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
      setState(() {
        _fiestasReales = data.map((item) => FiestaItem.fromJson(item)).toList();
        _cargando = false;
      });
    } catch (e) {
      if (!mounted || peticion != _peticionDia) return;
      setState(() {
        _error = 'Error de conexión con el servidor';
        _cargando = false;
      });
      return;
    }

    _ordenarLista();
    _calcularRutasCarretera();
  }

  double _distanciaEnMetros(FiestaItem f) {
    if (_miUbicacion == null) return double.infinity;
    final ruta = _rutasPorMunicipio[f.idMunicipio];
    if (ruta != null) return ruta.km * 1000.0;
    return Geolocator.distanceBetween(
      _miUbicacion!.latitude,
      _miUbicacion!.longitude,
      f.latitud,
      f.longitud,
    );
  }

  void _ordenarLista() {
    if (_fiestasReales.isEmpty) return;

    final criterio = _criterioOrdenActivo;

    setState(() {
      if (criterio == _CriterioOrdenLista.distancia && _miUbicacion != null) {
        // 1. Ordenar por cercanía
        _fiestasReales.sort((a, b) {
          final cmpDist = _distanciaEnMetros(a)
              .compareTo(_distanciaEnMetros(b));
          if (cmpDist != 0) return cmpDist;
          return b.numAsistentes.compareTo(a.numAsistentes);
        });
      } else if (criterio == _CriterioOrdenLista.asistentes) {
        // 2. Ordenar por número de asistentes (mayor a menor)
        _fiestasReales.sort((a, b) {
          final cmpAsist = b.numAsistentes.compareTo(a.numAsistentes);
          if (cmpAsist != 0) return cmpAsist;
          if (_miUbicacion != null) {
            return _distanciaEnMetros(a).compareTo(_distanciaEnMetros(b));
          }
          return a.nombreMunicipio.compareTo(b.nombreMunicipio);
        });
      } else {
        // 3. Respaldo si no hay GPS ni criterio activo: alfabéticamente
        _fiestasReales.sort(
          (a, b) => a.nombreMunicipio.compareTo(b.nombreMunicipio),
        );
      }
    });
  }

  Widget _construirCabeceraLista() {
    final tieneUbicacion = _miUbicacion != null;
    final activo = _criterioOrdenActivo;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Municipios con fiestas (${_fiestasReales.length})',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  label: const Text(
                    'Cercanía',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(fontSize: 12),
                  ),
                  avatar: const Icon(Icons.near_me_rounded, size: 14),
                  selected:
                      activo == _CriterioOrdenLista.distancia && tieneUbicacion,
                  selectedColor: Colors.red.shade50,
                  labelStyle: TextStyle(
                    color:
                        activo == _CriterioOrdenLista.distancia &&
                            tieneUbicacion
                        ? Colors.red.shade800
                        : Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: tieneUbicacion
                      ? (_) {
                          _criterioOrdenManual = _CriterioOrdenLista.distancia;
                          _ordenarLista();
                        }
                      : null,
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  label: const Text(
                    'Asistentes',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(fontSize: 12),
                  ),
                  avatar: const Icon(Icons.groups_rounded, size: 14),
                  selected: activo == _CriterioOrdenLista.asistentes,
                  selectedColor: Colors.red.shade50,
                  labelStyle: TextStyle(
                    color: activo == _CriterioOrdenLista.asistentes
                        ? Colors.red.shade800
                        : Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    _criterioOrdenManual = _CriterioOrdenLista.asistentes;
                    _ordenarLista();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _calcularRutasCarretera() async {
    if (_miUbicacion == null || _fiestasReales.isEmpty) return;

    // Extraemos los municipios únicos del día con coordenadas válidas
    final Map<int, Map<String, dynamic>> destinosUnicos = {};
    for (final f in _fiestasReales) {
      if (f.idMunicipio != 0 && (f.latitud != 0.0 || f.longitud != 0.0)) {
        destinosUnicos[f.idMunicipio] = {
          'id_municipio': f.idMunicipio,
          'latitud': f.latitud,
          'longitud': f.longitud,
        };
      }
    }

    if (destinosUnicos.isEmpty) return;

    final nuevasRutas = await ApiService.obtenerDistanciasCarretera(
      origenLat: _miUbicacion!.latitude,
      origenLon: _miUbicacion!.longitude,
      destinos: destinosUnicos.values.toList(),
    );

    if (!mounted || nuevasRutas.isEmpty) return;

    setState(() {
      _rutasPorMunicipio.addAll(nuevasRutas);
    });

    _ordenarLista();
  }

  void _refrescar() {
    if (mounted) setState(() {});
  }

  Future<void> _seleccionarFecha(BuildContext context) async {
    DateTime focusedDay = _fechaSeleccionada;
    final screenSize = MediaQuery.sizeOf(context);

    await showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 380,
              maxHeight: screenSize.height * 0.82,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Selecciona una fecha',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  TableCalendar(
                    locale: 'es_ES',
                    startingDayOfWeek: StartingDayOfWeek.monday,
                    firstDay: DateTime(2025, 1, 1),
                    lastDay: DateTime(2030, 12, 31),
                    focusedDay: focusedDay,
                    rowHeight: 38,
                    daysOfWeekHeight: 22,
                    selectedDayPredicate: (day) =>
                        isSameDay(_fechaSeleccionada, day),
                    onDaySelected: (selectedDay, newFocusedDay) {
                      Navigator.pop(context);
                      _filtrarFiestasPorDia(selectedDay);
                    },
                    onPageChanged: (newFocusedDay) {
                      focusedDay = newFocusedDay;
                    },
                    headerStyle: const HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextStyle: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                      headerPadding: EdgeInsets.symmetric(vertical: 6),
                    ),
                    calendarStyle: const CalendarStyle(
                      cellMargin: EdgeInsets.all(2.0),
                      selectedDecoration: BoxDecoration(
                        color: Color(0xFFC62828),
                        shape: BoxShape.circle,
                      ),
                      todayDecoration: BoxDecoration(
                        color: Color(0xFFFFCDD2),
                        shape: BoxShape.circle,
                      ),
                      todayTextStyle: TextStyle(
                        color: Color(0xFFC62828),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    calendarBuilders: CalendarBuilders(
                      defaultBuilder: (context, day, focusedDay) {
                        final normalizedDay = DateTime(
                          day.year,
                          day.month,
                          day.day,
                        );
                        if (_diasConFiesta.contains(normalizedDay)) {
                          return Container(
                            margin: const EdgeInsets.all(3.0),
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${day.day}',
                              maxLines: 1,
                              softWrap: false,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Cancelar',
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _construirTarjetaFecha(String fechaFormateada) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Fecha seleccionada',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[500],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    fechaFormateada,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.red.shade800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade50,
                  foregroundColor: Colors.red.shade800,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.calendar_month_rounded, size: 16),
                label: const Text(
                  'Cambiar',
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                onPressed: () => _seleccionarFecha(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirBotonCambioVista() {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16.0,
        8.0,
        16.0,
        10.0 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Center(
        child: SizedBox(
          width: 182,
          height: 42,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.red.shade800,
              elevation: 3,
              shadowColor: Colors.black.withOpacity(0.15),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: Colors.red.shade200),
              ),
            ),
            icon: Icon(
              _vistaMapa ? Icons.list_rounded : Icons.map_rounded,
              size: 19,
            ),
            label: Text(
              _vistaMapa ? 'Ver en Lista' : 'Ver en Mapa',
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            onPressed: () {
              setState(() {
                _vistaMapa = !_vistaMapa;
                Sesion.vistaMapa = _vistaMapa;
              });
            },
          ),
        ),
      ),
    );
  }

  // FUNCIÓN PARA OBTENER GPS
  Future<void> _obtenerUbicacionActual({
    bool mostrarAvisoSiFalla = true,
  }) async {
    // 1. Comprobar si el GPS del móvil está encendido
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted && mostrarAvisoSiFalla) {
        await _mostrarDialogoUbicacion(
          titulo: 'Ubicación desactivada',
          mensaje: 'Activa la ubicación de tu móvil para ver las distancias por carretera, tu posición en el mapa y cómo llegar a las fiestas.',
          esAjustesApp: false,
        );
      }
      return;
    }

    // 2. Comprobar permisos de la aplicación (aquí sale el aviso "Mientras se usa la app / Siempre / Nunca")
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      if (mounted && mostrarAvisoSiFalla) {
        await _mostrarDialogoUbicacion(
          titulo: 'Permiso de ubicación necesario',
          mensaje: 'Para calcular distancias por carretera y usar "Cómo llegar", necesitamos acceso a tu ubicación.',
          esAjustesApp: false,
        );
      }
      return;
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted && mostrarAvisoSiFalla) {
        await _mostrarDialogoUbicacion(
          titulo: 'Permiso de ubicación bloqueado',
          mensaje: 'Has denegado el permiso de ubicación. Ábrelo en los ajustes de la aplicación si quieres ver distancias y rutas.',
          esAjustesApp: true,
        );
      }
      return;
    }

    // 3. Si todo está activo, obtenemos la posición
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      if (mounted) {
        setState(() {
          _miUbicacion = position;
        });

        _ordenarLista();
        _calcularRutasCarretera();
      }
    } catch (e) {
      print('❌ Error obteniendo posición GPS: $e');
    }
  }

  void _escucharCambiosGPS() {
    if (kIsWeb) return;

    _gpsStatusSubscription = Geolocator.getServiceStatusStream().listen((
      status,
    ) {
      if (!mounted) return;

      if (status == ServiceStatus.disabled) {
        // El usuario ha apagado el GPS del móvil: limpiamos círculo azul, distancias y reordenamos
        setState(() {
          _miUbicacion = null;
          _rutasPorMunicipio.clear();
        });
        _ordenarLista();
      } else if (status == ServiceStatus.enabled) {
        // Si vuelve a encender el GPS desde la barra superior, recuperamos su posición al instante
        _obtenerUbicacionActual(mostrarAvisoSiFalla: false);
      }
    });
  }

  Future<void> _mostrarDialogoUbicacion({
    required String titulo,
    required String mensaje,
    required bool esAjustesApp,
  }) async {
    await showDialog(
      barrierDismissible: false,
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.location_off_rounded, color: Color(0xFFE51400)),
            const SizedBox(width: 8),
            Expanded(child: Text(titulo, style: const TextStyle(fontSize: 17))),
          ],
        ),
        content: Text(mensaje),
        actions: [
          TextButton(
            onPressed: () {
              Sesion.avisoUbicacionOmitido =
                  true; // Guardamos que el usuario ha omitido el aviso
              Navigator.pop(ctx);
            },
            child: const Text('Ahora no', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE51400),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              if (esAjustesApp) {
                await Geolocator.openAppSettings();
              } else {
                await Geolocator.openLocationSettings();
              }
            },
            child: const Text('Activar ubicación'),
          ),
        ],
      ),
    );
  }

  Widget _construirMapa() {
    final mensajeError =
        _error ??
        (_errorMunicipios ? 'No se pudieron cargar los municipios' : null);

    return Stack(
      children: [
        FiestasMapaView(
          municipios: _municipios,
          fiestas: _fiestasReales,
          todasLasFiestas: _todasLasFiestas,
          dia: _fechaSeleccionada,
          onChanged: _refrescar,
          onSeleccionarFecha: () => _seleccionarFecha(context),
          onCambiarFechaDirecta: (nuevaFecha) => _filtrarFiestasPorDia(nuevaFecha),
          miUbicacion: _miUbicacion,
          rutasPorMunicipio: _rutasPorMunicipio,
        ),
        if (_cargando)
          const Positioned(
            top: 145,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(color: Color(0xFFC62828)),
          ),
        if (mensajeError != null)
          Positioned(
            top: 150,
            left: 16,
            right: 16,
            child: Material(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        mensajeError,
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _reintentar,
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Positioned(
          bottom: 1,
          left: 0,
          right: 0,
          child: _construirBotonCambioVista(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    String fechaFormateada = DateFormat('dd/MM/yyyy')
        .format(_fechaSeleccionada);
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'NavarraFest',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              _vistaMapa ? ' • Mapa' : ' • Lista',
              style: const TextStyle(
                fontWeight: FontWeight.w300,
                fontSize: 16,
                color: Colors.white70,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: _vistaMapa
          ? _construirMapa()
          : Stack(
              children: [
                // 1. Contenido principal de la lista (Columna con la fecha, el filtro y el ListView)
                Column(
                  children: [
                    _construirTarjetaFecha(fechaFormateada),
                    _construirCabeceraLista(),
                    Expanded(
                      child: _cargando
                          ? Center(
                              child: CircularProgressIndicator(
                                color: Colors.red.shade800,
                              ),
                            )
                          : _error != null
                          ? Center(
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          : _fiestasReales.isEmpty
                          ? Center(
                              child: Text(
                                'No hay festividades registradas para esta fecha.',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            )
                          : ListView.builder(
                              // Padding inferior grande para que los elementos no queden ocultos tras el botón flotante
                              padding: const EdgeInsets.fromLTRB(
                                16.0,
                                8.0,
                                16.0,
                                100.0,
                              ),
                              itemCount: _fiestasReales.length,
                              itemBuilder: (context, index) {
                                final fiesta = _fiestasReales[index];
                                return FiestaCard(
                                  fiesta: fiesta,
                                  dia: _fechaSeleccionada,
                                  onChanged: _refrescar,
                                  miUbicacion: _miUbicacion,
                                  rutaCarretera:
                                      _rutasPorMunicipio[fiesta.idMunicipio],
                                  onSolicitarUbicacion: () =>
                                      _obtenerUbicacionActual(
                                        mostrarAvisoSiFalla: false,
                                      ),
                                );
                              },
                            ),
                    ),
                  ],
                ),

                // 2. Botón flotante posicionado justo encima de la píldora inferior
                Positioned(
                  bottom: 1,
                  left: 0,
                  right: 0,
                  child: _construirBotonCambioVista(),
                ),
              ],
            ),
    );
  }
}
