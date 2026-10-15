#endpoints fiestas
from typing import List
from fastapi import APIRouter, HTTPException, Depends
from sqlalchemy.orm import joinedload
from database import SessionLocal
from models import Fiesta, Usuario, Asistencia
from schemas import FiestaOut
from seguridad import get_usuario_actual  # el portero que comprueba el token

router = APIRouter(prefix="/fiestas", tags=["fiestas"])  # rutas -> /fiestas

@router.get("/", response_model=List[FiestaOut])  # GET /fiestas/  Listado de fiestas
def listar_fiestas():
    db = SessionLocal()
    fiestas = db.query(Fiesta).options(joinedload(Fiesta.municipio)).order_by(Fiesta.fecha_inicio).all()  # ordenadas por fecha de inicio
    db.close()
    return fiestas


# OJO: esta ruta tiene que ir ANTES de "/{id_fiesta}", si no FastAPI pensaria que "mis-asistencias" es un id
@router.get("/mis-asistencias", response_model=List[FiestaOut])  # GET /fiestas/mis-asistencias  fiestas a las que voy (necesita token)
def mis_fiestas(usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()

    # fiestas que tienen una fila en asistencias con el id de este usuario
    fiestas = (
        db.query(Fiesta)
        .join(Asistencia, Asistencia.id_fiesta == Fiesta.id_fiesta)  # une fiestas con asistencias
        .filter(Asistencia.id_usuario == usuario.id_usuario)  # solo las mias
        .options(joinedload(Fiesta.municipio))  # con los datos de su municipio
        .order_by(Fiesta.fecha_inicio)  # ordenadas por fecha
        .all()  # ejecuta la consulta y devuelve la lista
    )
    db.close()

    return fiestas  # si no voy a ninguna, devuelve una lista vacia []


@router.get("/{id_fiesta}", response_model=FiestaOut)  # GET /fiestas/ Detalle de una fiesta
def ver_fiesta(id_fiesta: int):
    db = SessionLocal()
    fiesta = db.query(Fiesta).options(joinedload(Fiesta.municipio)).filter(Fiesta.id_fiesta == id_fiesta).first()
    db.close()

    if fiesta is None:
        raise HTTPException(status_code=404, detail="Fiesta no encontrada")

    return fiesta


@router.post("/{id_fiesta}/asistencia")  # POST /fiestas/3/asistencia -> Fiesta 3 apuntado
def apuntarse(id_fiesta: int, usuario: Usuario = Depends(get_usuario_actual)): #pide fiesta y usuario
    db = SessionLocal()

    #comprobar si el usuario ya esta apuntado
    ya_apuntado = db.query(Asistencia).filter(
        Asistencia.id_usuario == usuario.id_usuario,
        Asistencia.id_fiesta == id_fiesta,
    ).first()

    #si no se apunta
    if ya_apuntado is None:
        db.add(Asistencia(id_usuario=usuario.id_usuario, id_fiesta=id_fiesta))
        db.commit()
    db.close()

    return {"id_fiesta": id_fiesta, "asistire": True}


@router.delete("/{id_fiesta}/asistencia")  # DELETE /fiestas/3/asistencia  desaputnarte de la fiesta 3
def desapuntarse(id_fiesta: int, usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()

    # buscar la asistencia de este usuario a esta fiesta y borrarla 
    asistencia = db.query(Asistencia).filter(
        Asistencia.id_usuario == usuario.id_usuario,
        Asistencia.id_fiesta == id_fiesta,
    ).first()
    db.delete(asistencia)
    db.commit()
    db.close()

    return {"id_fiesta": id_fiesta, "asistire": False}

