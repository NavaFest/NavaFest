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
    fiestas = (
        db.query(Fiesta)
        .options(joinedload(Fiesta.municipio), joinedload(Fiesta.asistencias))  # trae municipio y asistencias (para el contador)
        .order_by(Fiesta.fecha_inicio)  # ordenadas por fecha de inicio
        .all()
    )
    db.close()
    return fiestas



@router.get("/mis-asistencias", response_model=List[FiestaOut])  # GET /fiestas/mis-asistencias  fiestas q asiste usuario listado
def mis_fiestas(usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()

    # fiestas que tienen una fila en asistencias con el id delusuario especiifico
    fiestas = (
        db.query(Fiesta)
        .join(Asistencia, Asistencia.id_fiesta == Fiesta.id_fiesta)  
        .filter(Asistencia.id_usuario == usuario.id_usuario)  
        .options(joinedload(Fiesta.municipio), joinedload(Fiesta.asistencias))  # municipio y asistencias (contador)
        .order_by(Fiesta.fecha_inicio)
        .all()  
    )
    db.close()

    return fiestas  


@router.get("/{id_fiesta}", response_model=FiestaOut)
def ver_fiesta(
    id_fiesta: int,
    db: Session = Depends(get_db),
    usuario: Optional[Usuario] = Depends(get_usuario_opcional)  # Para saber si este usuario asiste
):
    fiesta = (
        db.query(Fiesta)
        .options(joinedload(Fiesta.municipio), joinedload(Fiesta.asistencias))
        .filter(Fiesta.id_fiesta == id_fiesta)
        .first()
    )

    if fiesta is None:
        raise HTTPException(status_code=404, detail="Fiesta no encontrada")

    # 1. Calcular el número real de asistentes contando las filas de la relación
    fiesta.num_asistentes = len(fiesta.asistencias) if fiesta.asistencias else 0

    # 2. Comprobar si el usuario actual está apuntado
    if usuario:
        fiesta.asistire = any(a.id_usuario == usuario.id_usuario for a in fiesta.asistencias)
    else:
        fiesta.asistire = False

    return fiesta


@router.post("/{id_fiesta}/asistencia")
def apuntarse(
    id_fiesta: int, 
    usuario: Usuario = Depends(get_usuario_actual),
    db: Session = Depends(get_db)  # Usamos la sesión inyectada por FastAPI
):
    # 1. Buscar la fiesta
    fiesta = db.query(Fiesta).filter(Fiesta.id_fiesta == id_fiesta).first()
    if not fiesta:
        raise HTTPException(status_code=404, detail="Fiesta no encontrada")

    # 2. Comprobar si ya está apuntado
    ya_apuntado = db.query(Asistencia).filter(
        Asistencia.id_usuario == usuario.id_usuario,
        Asistencia.id_fiesta == id_fiesta,
    ).first()

    # 3. Registrar la asistencia e incrementar el contador
    if ya_apuntado is None:
        nueva_asistencia = Asistencia(id_usuario=usuario.id_usuario, id_fiesta=id_fiesta)
        db.add(nueva_asistencia)
        
        # Incrementar el contador en la tabla de la fiesta
        if hasattr(fiesta, 'num_asistentes') and fiesta.num_asistentes is not None:
            fiesta.num_asistentes += 1

        db.commit()

    return {"id_fiesta": id_fiesta, "asistire": True}



@router.delete("/{id_fiesta}/asistencia")
def desapuntarse(
    id_fiesta: int, 
    usuario: Usuario = Depends(get_usuario_actual),
    db: Session = Depends(get_db)
):
    # 1. Buscar la fiesta y la asistencia
    fiesta = db.query(Fiesta).filter(Fiesta.id_fiesta == id_fiesta).first()
    asistencia = db.query(Asistencia).filter(
        Asistencia.id_usuario == usuario.id_usuario,
        Asistencia.id_fiesta == id_fiesta,
    ).first()

    # 2. Borrar la asistencia y decrementar el contador
    if asistencia is not None:
        db.delete(asistencia)
        
        # Decrementar el contador en la tabla de la fiesta
        if fiesta and hasattr(fiesta, 'num_asistentes') and fiesta.num_asistentes > 0:
            fiesta.num_asistentes -= 1

        db.commit()

    return {"id_fiesta": id_fiesta, "asistire": False}

