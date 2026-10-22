import os
import time
from fastapi import APIRouter, HTTPException, Depends
import bcrypt
from sqlalchemy import or_
from jose import jwt
from database import SessionLocal
from models import Usuario
from schemas import UsuarioCreate, UsuarioOut, LoginRequest, TokenOut, UsuarioUpdate, CambioContrasena
from models import ahora  
from seguridad import get_usuario_actual  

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
    if not contrasena_correcta: #si no es
        raise HTTPException(status_code=401, detail="Usuario o contraseña incorrectos")

    #Token id del usuario caducidad 1 hora
    contenido_token = {"sub": str(usuario.id_usuario), "exp": time.time() + 3600}
    token = jwt.encode(contenido_token, SECRET_KEY, algorithm="HS256")

    return {"access_token": token, "token_type": "bearer"}


@router.get("/me", response_model=UsuarioOut)  # GET /auth/me  
def mi_perfil(usuario: Usuario = Depends(get_usuario_actual)):
    return usuario  #una vez comprobado el token devuelve usuario


@router.put("/me", response_model=UsuarioOut)  # PUT /auth/me  editar perfil
def editar_perfil(datos: UsuarioUpdate, usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()

    #usuario
    yo = db.query(Usuario).filter(Usuario.id_usuario == usuario.id_usuario).first()

    #cambiar email
    if datos.email is not None and datos.email != yo.email: #si no es nulo y no es igual
        email_ocupado = db.query(Usuario).filter(Usuario.email == datos.email).first()
        if email_ocupado: #si ya existe
            db.close()
            raise HTTPException(status_code=400, detail="Email ya registrado")
        yo.email = datos.email

    #cambiar usuario
    if datos.nombre_usuario is not None and datos.nombre_usuario != yo.nombre_usuario: #si no es nulo y no es igual
        nombre_ocupado = db.query(Usuario).filter(Usuario.nombre_usuario == datos.nombre_usuario).first()
        if nombre_ocupado: #si ya existe 
            db.close()
            raise HTTPException(status_code=400, detail="Nombre de usuario ya registrado")
        yo.nombre_usuario = datos.nombre_usuario

    #nombre
    if datos.nombre is not None:
        yo.nombre = datos.nombre
    #apellido1
    if datos.apellido1 is not None:
        yo.apellido1 = datos.apellido1
    #apellido2
    if datos.apellido2 is not None:
        yo.apellido2 = datos.apellido2
    #apellido3
    if datos.sexo is not None:
        yo.sexo = datos.sexo
    #apellido4
    if datos.fecha_nacimiento is not None:
        yo.fecha_nacimiento = datos.fecha_nacimiento

    yo.ultima_modificacion = ahora() 
    db.commit()
    db.refresh(yo)
    db.close()

    return yo



@router.put("/me/contrasena")  # PUT /auth/me/contrasena  cambiar mi contraseña (necesita token)
def cambiar_contrasena(datos: CambioContrasena, usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()
    yo = db.query(Usuario).filter(Usuario.id_usuario == usuario.id_usuario).first()

    # 1. Comprobar que la contraseña actual es la buena (igual que en el login)
    actual_correcta = bcrypt.checkpw(
        datos.contrasena_actual.encode("utf-8"),
        yo.contrasena_hash.encode("utf-8"),
    )
    if not actual_correcta:
        db.close()
        # 400 y no 401: el token es valido, lo que esta mal es el dato que ha escrito
        raise HTTPException(status_code=400, detail="La contraseña actual no es correcta")

    # 2. Encriptar la nueva y guardarla (igual que en el registro)
    hash_bytes = bcrypt.hashpw(datos.contrasena_nueva.encode("utf-8"), bcrypt.gensalt())
    yo.contrasena_hash = hash_bytes.decode("utf-8")
    db.commit()
    db.close()

    return {"mensaje": "Contraseña cambiada correctamente"}
