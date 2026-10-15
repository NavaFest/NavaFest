import os
import time 
from fastapi import APIRouter, HTTPException, Depends
import bcrypt
from sqlalchemy import or_
from jose import jwt
from database import SessionLocal
from models import Usuario
from schemas import UsuarioCreate, UsuarioOut, LoginRequest, TokenOut
from seguridad import get_usuario_actual  # funcion que comprueba el token que proviene de seguridad.py

router = APIRouter(prefix="/auth", tags=["auth"]) #--> Ruta auth

SECRET_KEY = os.getenv("SECRET_KEY")  # clave secreta Tokens


@router.post("/registro", response_model=UsuarioOut)  # POST /auth/registro
def registrar_usuario(datos: UsuarioCreate):
    db = SessionLocal()

    ya_existe = db.query(Usuario).filter(Usuario.email == datos.email).first()  # evita emails duplicados
    if ya_existe: #si ya existe email
        db.close()
        raise HTTPException(status_code=400, detail="Email ya registrado")

    nombre_ocupado = db.query(Usuario).filter(Usuario.nombre_usuario == datos.nombre_usuario).first()  # evita nombres duplicados
    if nombre_ocupado: #si ya existe username
        db.close()
        raise HTTPException(status_code=400, detail="Nombre de usuario ya registrado")

    hash_bytes = bcrypt.hashpw(datos.contrasena.encode("utf-8"), bcrypt.gensalt())  # encripta la contraseña

    nuevo_usuario = Usuario(
        nombre_usuario=datos.nombre_usuario,
        email=datos.email,
        contrasena_hash=hash_bytes.decode("utf-8"),
        # datos personales (pueden venir vacios)
        nombre=datos.nombre,
        apellido1=datos.apellido1,
        apellido2=datos.apellido2,
        sexo=datos.sexo,
        fecha_nacimiento=datos.fecha_nacimiento,
    )
    db.add(nuevo_usuario)  # marca el nuevo usuario para guardar
    db.commit()  #Guarda en base de datos
    db.refresh(nuevo_usuario)  # Recarga el usuario desde la base de datos para obtener el id generado automáticamente
    db.close()

    return nuevo_usuario


@router.post("/login", response_model=TokenOut)  # POST /auth/login
def login(datos: LoginRequest):
    db = SessionLocal()

    # buscar usuario por email o por nombre de usuario
    usuario = db.query(Usuario).filter(
        or_(Usuario.email == datos.identificador, Usuario.nombre_usuario == datos.identificador)
    ).first()
    db.close()

    # si no existe
    if usuario is None:
        raise HTTPException(status_code=401, detail="Usuario o contraseña incorrectos")

    # comparar contraseña puesta con al encriptada
    contrasena_correcta = bcrypt.checkpw(
        datos.contrasena.encode("utf-8"),
        usuario.contrasena_hash.encode("utf-8"),
    )
    if not contrasena_correcta: #si noes Error 401
        raise HTTPException(status_code=401, detail="Usuario o contraseña incorrectos")

    #Token id del usuario caducidad 1 hora
    contenido_token = {"sub": str(usuario.id_usuario), "exp": time.time() + 3600}
    token = jwt.encode(contenido_token, SECRET_KEY, algorithm="HS256")

    return {"access_token": token, "token_type": "bearer"}


@router.get("/me", response_model=UsuarioOut)  # GET /auth/me  
def mi_perfil(usuario: Usuario = Depends(get_usuario_actual)):
    return usuario  #una vez comprobado el token devuelve usuario
