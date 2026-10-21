#endpoints fiestas
from datetime import date
from typing import List, Optional
from fastapi import APIRouter, HTTPException, Depends
from sqlalchemy.orm import joinedload
from database import SessionLocal
from models import Fiesta, Usuario, Asistencia
from schemas import FiestaOut, FiestaListaOut
from seguridad import get_usuario_actual  # el portero que comprueba el token

router = APIRouter(prefix="/fiestas", tags=["fiestas"])  # rutas -> /fiestas


def fiesta_a_dict(f: Fiesta, usuario: Usuario) -> dict:
    """Convierte una fiesta en el JSON con contador y 'asistire'."""
    return {
        "id_fiesta": f.id_fiesta,
        "nombre_fiesta": f.nombre_fiesta,
        "fecha_inicio": f.fecha_inicio,
        "fecha_fin": f.fecha_fin,
        "municipio": f.municipio,
        "num_asistentes": len(f.asistencias),
        "asistire": any(a.id_usuario == usuario.id_usuario for a in f.asistencias),
    }


@router.get("/", response_model=List[FiestaListaOut])  # GET /fiestas/?fecha=2027-07-10
def listar_fiestas(fecha: Optional[date] = None,
                   usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()
    try:
        q = db.query(Fiesta).options(
            joinedload(Fiesta.municipio), joinedload(Fiesta.asistencias)
        )
        if fecha is not None:  # solo las fiestas activas ese dia
            q = q.filter(Fiesta.fecha_inicio <= fecha, Fiesta.fecha_fin >= fecha)
        fiestas = q.order_by(Fiesta.fecha_inicio).all()
        return [fiesta_a_dict(f, usuario) for f in fiestas]
    finally:
        db.close()


# OJO: esta ruta va ANTES de "/{id_fiesta}", si no FastAPI pensaria que "mis-asistencias" es un id
@router.get("/mis-asistencias", response_model=List[FiestaListaOut])  # fiestas a las que voy
def mis_fiestas(usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()
    try:
        fiestas = (
            db.query(Fiesta)
            .join(Asistencia, Asistencia.id_fiesta == Fiesta.id_fiesta)
            .filter(Asistencia.id_usuario == usuario.id_usuario)
            .options(joinedload(Fiesta.municipio), joinedload(Fiesta.asistencias))
            .order_by(Fiesta.fecha_inicio)
            .all()
        )
        return [fiesta_a_dict(f, usuario) for f in fiestas]
    finally:
        db.close()


@router.get("/{id_fiesta}", response_model=FiestaListaOut)  # detalle de una fiesta
def ver_fiesta(id_fiesta: int, usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()
    try:
        fiesta = (
            db.query(Fiesta)
            .options(joinedload(Fiesta.municipio), joinedload(Fiesta.asistencias))
            .filter(Fiesta.id_fiesta == id_fiesta)
            .first()
        )
        if fiesta is None:
            raise HTTPException(status_code=404, detail="Fiesta no encontrada")
        return fiesta_a_dict(fiesta, usuario)
    finally:
        db.close()


@router.post("/{id_fiesta}/asistencia")  # apuntarse
def apuntarse(id_fiesta: int, usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()
    try:
        if db.query(Fiesta).filter(Fiesta.id_fiesta == id_fiesta).first() is None:
            raise HTTPException(status_code=404, detail="Fiesta no encontrada")

        ya_apuntado = db.query(Asistencia).filter(
            Asistencia.id_usuario == usuario.id_usuario,
            Asistencia.id_fiesta == id_fiesta,
        ).first()

        if ya_apuntado is None:
            db.add(Asistencia(id_usuario=usuario.id_usuario, id_fiesta=id_fiesta))
            db.commit()
    finally:
        db.close()
    return {"id_fiesta": id_fiesta, "asistire": True}


@router.delete("/{id_fiesta}/asistencia")  # desapuntarse
def desapuntarse(id_fiesta: int, usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()
    try:
        asistencia = db.query(Asistencia).filter(
            Asistencia.id_usuario == usuario.id_usuario,
            Asistencia.id_fiesta == id_fiesta,
        ).first()
        if asistencia is not None:
            db.delete(asistencia)
            db.commit()
    finally:
        db.close()
    return {"id_fiesta": id_fiesta, "asistire": False}