import time
from typing import List, Dict, Tuple
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
import requests

router = APIRouter(prefix="/rutas", tags=["Rutas"])

OSRM_TABLE_URL = "https://router.project-osrm.org/table/v1/driving"


# Caché en memoria: {(lat_redondeada, lon_redondeada, id_municipio): (timestamp, km, minutos)}
_cache_rutas: Dict[Tuple[float, float, int], Tuple[float, float, int]] = {}
CACHE_TTL_SEGUNDOS = 86400  # 24 horas


class DestinoMunicipio(BaseModel):
    id_municipio: int
    latitud: float
    longitud: float


class SolicitudDistancias(BaseModel):
    origen_lat: float
    origen_lon: float
    destinos: List[DestinoMunicipio]


@router.post("/distancias")
async def calcular_distancias_carretera(datos: SolicitudDistancias):

    if not datos.destinos:
        return {"resultados": {}}

    # Redondeamos la ubicación del usuario a 2 decimales (~1.1 km de margen)
    lat_aprox = round(datos.origen_lat, 2)
    lon_aprox = round(datos.origen_lon, 2)
    ahora = time.time()

    resultados = {}
    pendientes: List[DestinoMunicipio] = []

    # 1. Revisar qué municipios ya están en caché
    for dest in datos.destinos:
        clave = (lat_aprox, lon_aprox, dest.id_municipio)
        if clave in _cache_rutas:
            ts, km, minutos = _cache_rutas[clave]
            if ahora - ts < CACHE_TTL_SEGUNDOS:
                resultados[str(dest.id_municipio)] = {"km": km, "minutos": minutos}
                continue
        pendientes.append(dest)

    # 2. Si todos estaban en caché, devolvemos sin llamar a OpenRouteService
    if not pendientes:
        return {"resultados": resultados}

    # 3. Preparar petición Table a OSRM (formato lon,lat separado por ;)
    coords = [f"{datos.origen_lon},{datos.origen_lat}"]
    for dest in pendientes:
        coords.append(f"{dest.longitud},{dest.latitud}")

    indices_destinos = ";".join(str(i) for i in range(1, len(coords)))
    url = (
        f"{OSRM_TABLE_URL}/{';'.join(coords)}"
        f"?sources=0&destinations={indices_destinos}&annotations=distance,duration"
    )

    try:
        resp = requests.get(
            url,
            headers={"User-Agent": "NavaFestApp/1.0"},
            timeout=10,
        )
    except requests.RequestException as e:
        raise HTTPException(status_code=502, detail=f"Error conectando con servicio de rutas: {str(e)}")

    if resp.status_code != 200:
        raise HTTPException(
            status_code=502,
            detail=f"Error en servicio de rutas: {resp.status_code} - {resp.text}",
        )

    data = resp.json()
    if data.get("code") != "Ok":
        raise HTTPException(
            status_code=502,
            detail=f"Respuesta inválida del servicio de rutas: {data}",
        )
    distancias_metros = data["distances"][0]
    duraciones_segundos = data["durations"][0]

    # 4. Guardar en caché y construir respuesta
    for i, dest in enumerate(pendientes):
        dist_m = distancias_metros[i]
        dur_seg = duraciones_segundos[i]

        if dist_m is not None and dur_seg is not None:
            km_redondeado = round(dist_m / 1000.0, 1)
            minutos = round(dur_seg / 60)

            clave = (lat_aprox, lon_aprox, dest.id_municipio)
            _cache_rutas[clave] = (ahora, km_redondeado, minutos)

            resultados[str(dest.id_municipio)] = {
                "km": km_redondeado,
                "minutos": minutos,
            }

    return {"resultados": resultados}