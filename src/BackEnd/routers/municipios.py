#endpoints municipios
from typing import List
from fastapi import APIRouter, Depends
from database import SessionLocal
from models import Municipio, Usuario
from schemas import MunicipioOut
from seguridad import get_usuario_actual

router = APIRouter(prefix="/municipios", tags=["municipios"])  # rutas -> /municipios


@router.get("/", response_model=List[MunicipioOut])  # GET /municipios/  (todos, para el mapa)
def listar_municipios(usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()
    try:
        municipios = (
            db.query(Municipio)
            # MunicipioOut exige latitud y longitud: ignoramos los que no las tengan
            .filter(Municipio.latitud.isnot(None), Municipio.longitud.isnot(None))
            .order_by(Municipio.nombre_municipio)
            .all()
        )
        return [
            {
                "id_municipio": m.id_municipio,
                "nombre_municipio": m.nombre_municipio,
                "latitud": m.latitud,
                "longitud": m.longitud,
            }
            for m in municipios
        ]
    finally:
        db.close()