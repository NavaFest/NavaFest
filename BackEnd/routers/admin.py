from typing import List
from fastapi import APIRouter, HTTPException, Depends
import bcrypt
from sqlalchemy.orm import joinedload 
from database import SessionLocal
from models import Usuario, Asistencia, Fiesta, Municipio
from schemas import (
    AdminUsuarioCreate, AdminUsuarioOut, UsuarioUpdate, CambioRol,
    FiestaCreate, FiestaUpdate, FiestaOut, FiestaEditadaOut,
    MunicipioCreate, MunicipioUpdate,
)
from seguridad import get_admin_actual  

router = APIRouter(prefix="/admin", tags=["admin"])  # rutas -> /admin


#admin -> usuarios
@router.get("/usuarios/", response_model=List[AdminUsuarioOut])  # GET /admin/usuarios/  ver todos los usuarios
def listar_usuarios(admin: Usuario = Depends(get_admin_actual)):
    db = SessionLocal()
    try:
        return db.query(Usuario).order_by(Usuario.id_usuario).all()
    finally:
        db.close()


@router.post("/usuarios/", response_model=AdminUsuarioOut)  # POST /admin/usuarios/  crear un usuario
def crear_usuario(datos: AdminUsuarioCreate, admin: Usuario = Depends(get_admin_actual)):
    db = SessionLocal()
    try:
        # evitar duplicados
        if db.query(Usuario).filter(Usuario.email == datos.email).first():
            raise HTTPException(status_code=400, detail="Email ya registrado")
        if db.query(Usuario).filter(Usuario.nombre_usuario == datos.nombre_usuario).first():
            raise HTTPException(status_code=400, detail="Nombre de usuario ya registrado")

        # encriptar y guardar
        hash_bytes = bcrypt.hashpw(datos.contrasena.encode("utf-8"), bcrypt.gensalt())
        nuevo = Usuario(
            nombre_usuario=datos.nombre_usuario,
            email=datos.email,
            contrasena_hash=hash_bytes.decode("utf-8"),
            nombre=datos.nombre,
            apellido1=datos.apellido1,
            apellido2=datos.apellido2,
            sexo=datos.sexo,
            fecha_nacimiento=datos.fecha_nacimiento,
            rol=datos.rol,
            avatar_url=datos.avatar_url,
        )
        db.add(nuevo)
        db.commit()
        db.refresh(nuevo)
        return nuevo
    finally:
        db.close()


@router.put("/usuarios/{id_usuario}", response_model=AdminUsuarioOut)  # PUT /admin/usuarios/5  modificar datos de un usuario
def editar_usuario(id_usuario: int, datos: UsuarioUpdate, admin: Usuario = Depends(get_admin_actual)):
    db = SessionLocal()
    try:
        usuario = db.query(Usuario).filter(Usuario.id_usuario == id_usuario).first()
        if usuario is None:
            raise HTTPException(status_code=404, detail="Usuario no encontrado")

        # evitar duplicados
        if datos.email is not None and datos.email != usuario.email:
            if db.query(Usuario).filter(Usuario.email == datos.email).first():
                raise HTTPException(status_code=400, detail="Email ya registrado")
            usuario.email = datos.email
        if datos.nombre_usuario is not None and datos.nombre_usuario != usuario.nombre_usuario:
            if db.query(Usuario).filter(Usuario.nombre_usuario == datos.nombre_usuario).first():
                raise HTTPException(status_code=400, detail="Nombre de usuario ya registrado")
            usuario.nombre_usuario = datos.nombre_usuario

        if datos.sexo is not None:
            usuario.sexo = datos.sexo
        if datos.nombre is not None:
            usuario.nombre = datos.nombre
        if datos.apellido1 is not None:
            usuario.apellido1 = datos.apellido1
        if datos.apellido2 is not None:
            usuario.apellido2 = datos.apellido2
        if datos.fecha_nacimiento is not None:
            usuario.fecha_nacimiento = datos.fecha_nacimiento
        if datos.avatar_url is not None:
            usuario.avatar_url = datos.avatar_url if datos.avatar_url != "" else None

        db.commit()
        db.refresh(usuario)
        return usuario
    finally:
        db.close()

@router.put("/usuarios/{id_usuario}/rol", response_model=AdminUsuarioOut)  # PUT /admin/usuarios/5/rol  hacer admin o quitar admin
def cambiar_rol(id_usuario: int, datos: CambioRol, admin: Usuario = Depends(get_admin_actual)):
    db = SessionLocal()
    try:
        #admin no se cambia el rol a si mismo
        if id_usuario == admin.id_usuario:
            raise HTTPException(status_code=400, detail="No puedes cambiar tu propio rol")

        usuario = db.query(Usuario).filter(Usuario.id_usuario == id_usuario).first()
        if usuario is None:
            raise HTTPException(status_code=404, detail="Usuario no encontrado")

        usuario.rol = datos.rol
        db.commit()
        db.refresh(usuario)
        return usuario
    finally:
        db.close()


@router.delete("/usuarios/{id_usuario}")  # DELETE /admin/usuarios/5  eliminar un usuario
def eliminar_usuario(id_usuario: int, admin: Usuario = Depends(get_admin_actual)):
    db = SessionLocal()
    try:
        #admin no se cambia el rol a si mismo
        if id_usuario == admin.id_usuario:
            raise HTTPException(status_code=400, detail="No puedes eliminar tu propia cuenta desde aqui")

        usuario = db.query(Usuario).filter(Usuario.id_usuario == id_usuario).first()
        if usuario is None:
            raise HTTPException(status_code=404, detail="Usuario no encontrado")

        #asistencias usuario
        asistencias = db.query(Asistencia).filter(Asistencia.id_usuario == id_usuario).count()

        #borrar asistencias y usuario
        db.query(Usuario).filter(Usuario.id_usuario == id_usuario).delete()
        db.commit()
        return {"id_usuario": id_usuario, "eliminado": True, "asistencias_borradas": asistencias}
    finally:
        db.close()


#admin -> fiesta

@router.post("/fiestas/", response_model=FiestaOut)  # POST /admin/fiestas/  crear una fiesta
def crear_fiesta(datos: FiestaCreate, admin: Usuario = Depends(get_admin_actual)):
    db = SessionLocal()
    try:
        #Comprobacion de datos 
        if datos.nombre_fiesta.strip() == "":
            raise HTTPException(status_code=400, detail="El nombre de la fiesta no puede estar vacio")
        if datos.fecha_fin < datos.fecha_inicio:
            raise HTTPException(status_code=400, detail="La fecha de fin no puede ser anterior a la de inicio")

        #usar municipio existente 
        municipio = db.query(Municipio).filter(Municipio.id_municipio == datos.id_municipio).first()
        if municipio is None:
            raise HTTPException(status_code=404, detail="Municipio no encontrado")

        #evitar duplicados 
        repetida = db.query(Fiesta).filter(
            Fiesta.id_municipio == datos.id_municipio,
            Fiesta.nombre_fiesta == datos.nombre_fiesta.strip(),
        ).first()
        if repetida:
            raise HTTPException(status_code=400, detail="Ya existe una fiesta")

        #guardar
        nueva = Fiesta(
            id_municipio=datos.id_municipio,
            nombre_fiesta=datos.nombre_fiesta.strip(),
            fecha_inicio=datos.fecha_inicio,
            fecha_fin=datos.fecha_fin,
        )
        db.add(nueva)
        db.commit()
        db.refresh(nueva)
        creada = (
            db.query(Fiesta)
            .options(joinedload(Fiesta.municipio), joinedload(Fiesta.asistencias))
            .filter(Fiesta.id_fiesta == nueva.id_fiesta)
            .first()
        )
        return creada
    finally:
        db.close()


@router.put("/fiestas/{id_fiesta}", response_model=FiestaEditadaOut)  # PUT /admin/fiestas/3  editar una fiesta
def editar_fiesta(id_fiesta: int, datos: FiestaUpdate, admin: Usuario = Depends(get_admin_actual)):
    db = SessionLocal()
    try:
        fiesta = db.query(Fiesta).filter(Fiesta.id_fiesta == id_fiesta).first()
        if fiesta is None:
            raise HTTPException(status_code=404, detail="Fiesta no encontrada")

        #valores del admin si son nulos mantiene actuales
        nuevo_municipio = datos.id_municipio if datos.id_municipio is not None else fiesta.id_municipio
        nuevo_nombre = datos.nombre_fiesta.strip() if datos.nombre_fiesta is not None else fiesta.nombre_fiesta
        nuevo_inicio = datos.fecha_inicio if datos.fecha_inicio is not None else fiesta.fecha_inicio
        nuevo_fin = datos.fecha_fin if datos.fecha_fin is not None else fiesta.fecha_fin

        #Comprobaciones de datos
        if nuevo_nombre == "":
            raise HTTPException(status_code=400, detail="El nombre de la fiesta no puede estar vacio")
        if nuevo_fin < nuevo_inicio:
            raise HTTPException(status_code=400, detail="La fecha de fin no puede ser anterior a la de inicio")
        if db.query(Municipio).filter(Municipio.id_municipio == nuevo_municipio).first() is None:
            raise HTTPException(status_code=404, detail="Municipio no encontrado")

        
        #asistencias que se quedan fuera de las nuevas fechas
        asistencias_fuera = db.query(Asistencia).filter(
            Asistencia.id_fiesta == id_fiesta,
            (Asistencia.fecha_asistencia < nuevo_inicio) | (Asistencia.fecha_asistencia > nuevo_fin),
        )

        #evitar duplicados
        repetida = db.query(Fiesta).filter(
            Fiesta.id_municipio == nuevo_municipio,
            Fiesta.nombre_fiesta == nuevo_nombre,
            Fiesta.id_fiesta != id_fiesta,
        ).first()
        if repetida:
            raise HTTPException(status_code=400, detail="Ya existe una fiesta con ese nombre en ese municipio")

        #guardar y desapuntar 
        borradas = asistencias_fuera.delete(synchronize_session=False)
        fiesta.id_municipio = nuevo_municipio
        fiesta.nombre_fiesta = nuevo_nombre
        fiesta.fecha_inicio = nuevo_inicio
        fiesta.fecha_fin = nuevo_fin
        db.commit()

        #lectura de con municipio y asistencias
        fiesta = (
            db.query(Fiesta)
            .options(joinedload(Fiesta.municipio), joinedload(Fiesta.asistencias))
            .filter(Fiesta.id_fiesta == id_fiesta)
            .first()
        )
        fiesta.asistencias_borradas = borradas 
        return fiesta
    finally:
        db.close()


@router.delete("/fiestas/{id_fiesta}")  # DELETE /admin/fiestas/3  borrar una fiesta 
def borrar_fiesta(id_fiesta: int, admin: Usuario = Depends(get_admin_actual)):
    db = SessionLocal()
    try:
        fiesta = db.query(Fiesta).filter(Fiesta.id_fiesta == id_fiesta).first()
        if fiesta is None:
            raise HTTPException(status_code=404, detail="Fiesta no encontrada")

        #usuarios aputnados
        asistencias = db.query(Asistencia).filter(Asistencia.id_fiesta == id_fiesta).count()

        #borrar asistencias y fiesta del usuario
        db.query(Fiesta).filter(Fiesta.id_fiesta == id_fiesta).delete()
        db.commit()
        return {"id_fiesta": id_fiesta, "borrada": True, "asistencias_borradas": asistencias}
    finally:
        db.close()

@router.get("/estadisticas")
def obtener_estadisticas_admin(admin: Usuario = Depends(get_admin_actual)):
    db = SessionLocal()
    try:
        total_usuarios = db.query(Usuario).count()
        total_fiestas = db.query(Fiesta).count()
        total_municipios = db.query(Municipio).count()
        
        return {
            "usuarios": total_usuarios,
            "fiestas": total_fiestas,
            "municipios": total_municipios,
        }
    finally:
        db.close()

#admin -> municipios

@router.post("/municipios/")  # POST /admin/municipios/  crear un municipio
def crear_municipio(datos: MunicipioCreate, admin: Usuario = Depends(get_admin_actual)):
    db = SessionLocal()
    try:
        nombre = datos.nombre_municipio.strip()
        if not nombre:
            raise HTTPException(status_code=400, detail="El nombre del municipio no puede estar vacio")

        existente = db.query(Municipio).filter(Municipio.nombre_municipio.ilike(nombre)).first()
        if existente:
            raise HTTPException(status_code=400, detail="Ese municipio ya existe")

        nuevo = Municipio(
            nombre_municipio=nombre,
            latitud=datos.latitud,
            longitud=datos.longitud,
        )
        db.add(nuevo)
        db.commit()
        db.refresh(nuevo)
        return nuevo
    finally:
        db.close()


@router.put("/municipios/{id_municipio}")  # PUT /admin/municipios/3  editar un municipio
def editar_municipio(id_municipio: int, datos: MunicipioUpdate, admin: Usuario = Depends(get_admin_actual)):
    db = SessionLocal()
    try:
        municipio = db.query(Municipio).filter(Municipio.id_municipio == id_municipio).first()
        if municipio is None:
            raise HTTPException(status_code=404, detail="Municipio no encontrado")

        if datos.nombre_municipio is not None:
            nombre = datos.nombre_municipio.strip()
            if not nombre:
                raise HTTPException(status_code=400, detail="El nombre del municipio no puede estar vacio")

            duplicado = db.query(Municipio).filter(
                Municipio.nombre_municipio.ilike(nombre),
                Municipio.id_municipio != id_municipio,
            ).first()
            if duplicado:
                raise HTTPException(status_code=400, detail="Ya existe otro municipio con ese nombre")

            municipio.nombre_municipio = nombre

        if "latitud" in datos.model_fields_set:
            municipio.latitud = datos.latitud
        if "longitud" in datos.model_fields_set:
            municipio.longitud = datos.longitud

        db.commit()
        db.refresh(municipio)
        return municipio
    finally:
        db.close()


@router.delete("/municipios/{id_municipio}")  # DELETE /admin/municipios/3  borrar un municipio
def borrar_municipio(id_municipio: int, admin: Usuario = Depends(get_admin_actual)):
    db = SessionLocal()
    try:
        municipio = db.query(Municipio).filter(Municipio.id_municipio == id_municipio).first()
        if municipio is None:
            raise HTTPException(status_code=404, detail="Municipio no encontrado")

        fiestas_ids = [
            f.id_fiesta
            for f in db.query(Fiesta).filter(Fiesta.id_municipio == id_municipio).all()
        ]
        if fiestas_ids:
            db.query(Asistencia).filter(Asistencia.id_fiesta.in_(fiestas_ids)).delete(synchronize_session=False)
            db.query(Fiesta).filter(Fiesta.id_municipio == id_municipio).delete(synchronize_session=False)

        db.delete(municipio)
        db.commit()
        return {
            "id_municipio": id_municipio,
            "borrado": True,
            "fiestas_borradas": len(fiestas_ids),
        }
    finally:
        db.close()


@router.get("/municipios/")  # GET /admin/municipios/  ver todos los municipios
def listar_municipios_admin(admin: Usuario = Depends(get_admin_actual)):
    db = SessionLocal()
    try:
        return db.query(Municipio).order_by(Municipio.nombre_municipio).all()
    finally:
        db.close()