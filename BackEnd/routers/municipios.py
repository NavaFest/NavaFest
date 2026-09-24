#endpoitns municipios
from fastapi import APIRouter 
from database import SessionLocal
from models import Municipio

router = APIRouter(prefix="/municipios", tags=["municipios"])  #rutas -> /municipios


@router.get("/") #GET /municipios/
def listar_municipios():
    db = SessionLocal()
    municipios = db.query(Municipio).all()
    db.close()
    return municipios
