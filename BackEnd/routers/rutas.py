import os
import time
from typing import List, Dict, Tuple
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
import requests

router = APIRouter(prefix="/rutas", tags=["Rutas"])

ORS_API_KEY = os.getenv("ORS_API_KEY")
ORS_MATRIX_URL = "https://api.openrouteservice.org/v2/matrix/driving-car"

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
    if not ORS_API_KEY:
        raise HTTPException(
            status_code=500, detail="Falta configurar ORS_API_KEY en el servidor"
        )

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

    # 3. Preparar petición Matrix a ORS (formato [longitud, latitud])
    locations = [[datos.origen_lon, datos.origen_lat]]
    for dest in pendientes:
        locations.append([dest.longitud, dest.latitud])

    payload = {
        "locations": locations,
        "sources": [0],
        "destinations": list(range(1, len(locations))),
        "metrics": ["distance", "duration"],
        "units": "km",
    }

    headers = {
        "Authorization": ORS_API_KEY,
        "Content-Type": "application/json",
    }

    try:
        resp = requests.post(ORS_MATRIX_URL, json=payload, headers=headers, timeout=10)
    except requests.RequestException as e:
        raise HTTPException(status_code=502, detail=f"Error conectando con ORS: {str(e)}")

    if resp.status_code != 200:
        raise HTTPException(
            status_code=502,
            detail=f"Error en OpenRouteService: {resp.status_code} - {resp.text}",
        )

    data = resp.json()
    distancias = data["distances"][0]
    duraciones = data["durations"][0]

    # 4. Guardar en caché y construir respuesta
    for i, dest in enumerate(pendientes):
        dist_km = distancias[i]
        dur_seg = duraciones[i]

        if dist_km is not None and dur_seg is not None:
            km_redondeado = round(dist_km, 1)
            minutos = round(dur_seg / 60)

            clave = (lat_aprox, lon_aprox, dest.id_municipio)
            _cache_rutas[clave] = (ahora, km_redondeado, minutos)

            resultados[str(dest.id_municipio)] = {
                "km": km_redondeado,
                "minutos": minutos,
            }

    return {"resultados": resultados}