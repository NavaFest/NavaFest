#endpoints fiestas
from typing import List
from fastapi import APIRouter, HTTPException
from sqlalchemy.orm import joinedload 
from database import SessionLocal
from models import Fiesta
from schemas import FiestaOut

router = APIRouter(prefix="/fiestas", tags=["fiestas"])  # rutas -> /fiestas

@router.get("/", response_model=List[FiestaOut])  # GET /fiestas/
def listar_fiestas():
    db = SessionLocal()
    fiestas = db.query(Fiesta).options(joinedload(Fiesta.municipio)).order_by(Fiesta.fecha_inicio).all()  # ordenadas por fecha de inicio
    db.close()
    return fiestas


@router.get("/{id_fiesta}", response_model=FiestaOut)  # GET /fiestas/
def ver_fiesta(id_fiesta: int):
    db = SessionLocal()
    fiesta = db.query(Fiesta).options(joinedload(Fiesta.municipio)).filter(Fiesta.id_fiesta == id_fiesta).first()
    db.close()

    if fiesta is None:
        raise HTTPException(status_code=404, detail="Fiesta no encontrada")

    return fiesta
