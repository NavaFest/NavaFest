import os
import time
import resend
from fastapi import APIRouter, HTTPException, Depends, BackgroundTasks, status
import bcrypt
from sqlalchemy import or_
from jose import jwt
from database import SessionLocal
from models import Usuario
from schemas import UsuarioCreate, UsuarioOut, LoginRequest, TokenOut, UsuarioUpdate, CambioContrasena
from models import ahora  
from seguridad import get_usuario_actual  

import random
from pydantic import BaseModel, EmailStr
from fastapi_mail import FastMail, MessageSchema, ConnectionConfig, MessageType


router = APIRouter(prefix="/auth", tags=["auth"]) #--> Ruta auth

SECRET_KEY = os.getenv("SECRET_KEY")  # clave secreta Tokens


# 1. Configuración de credenciales de envío leyendo desde el entorno
conf = ConnectionConfig(
    MAIL_USERNAME=os.getenv("MAIL_USERNAME"),
    MAIL_PASSWORD=os.getenv("MAIL_PASSWORD"),
    MAIL_FROM=os.getenv("MAIL_USERNAME"),
    MAIL_PORT=465,
    MAIL_SERVER="smtp.gmail.com",
    MAIL_STARTTLS=False,
    MAIL_SSL_TLS=True,
    USE_CREDENTIALS=True
)

# Diccionario en memoria para almacenar provisionalmente los códigos {"correo@ejemplo.com": "123456"}
codigos_verificacion = {}

# Estructura de las peticiones
class EmailRequest(BaseModel):
    email: EmailStr

class CodigoVerificationRequest(BaseModel):
    email: EmailStr
    codigo: str

# Configurar la API Key
resend.api_key = os.getenv("RESEND_API_KEY")

# ENDPOINT 1: POST /auth/solicitar-codigo -> Envia el código de 6 dígitos por email
@router.post("/solicitar-codigo")
async def solicitar_codigo(datos: EmailRequest):
    # 1. Generar un código aleatorio de 6 dígitos
    codigo_aleatorio = str(random.randint(100000, 999999))
    
    # 2. Guardar en memoria para comprobarlo luego en /verificar-codigo
    codigos_verificacion[datos.email] = codigo_aleatorio

    try:
        # 3. Enviar mediante la API HTTP de Resend
        r = resend.Emails.send({
            "from": "NavaFest <onboarding@resend.dev>",  # Dominio de pruebas de Resend
            "to": [datos.email],
            "subject": "Código de Verificación - NavaFest",
            "html": f"""
                <div style="font-family: Arial, sans-serif; padding: 20px;">
                    <h2>¡Bienvenido a NavaFest! 🎉</h2>
                    <p>Tu código de verificación para completar el registro es:</p>
                    <h1 style="color: #4F46E5; letter-spacing: 5px;">{codigo_aleatorio}</h1>
                    <p>Si no has solicitado este código, puedes ignorar este mensaje.</p>
                </div>
            """
        })
        return {"message": "Código enviado con éxito", "id": r["id"]}
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error al enviar el correo con Resend: {str(e)}"
        )

# ENDPOINT 2: POST /auth/verificar-codigo -> Comprueba el código tecleado por el usuario
@router.post("/verificar-codigo")
def verificar_codigo(datos: CodigoVerificationRequest):
    codigo_guardado = codigos_verificacion.get(datos.email)

    if not codigo_guardado:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="No se ha solicitado ningún código para este correo o ha expirado."
        )

    if codigo_guardado != datos.codigo.strip():
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="El código de verificación es incorrecto."
        )

    # Si coincide, se elimina de la memoria
    del codigos_verificacion[datos.email]
    return {"mensaje": "Correo verificado correctamente."}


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



@router.put("/me/contrasena")  # PUT /auth/me/contrasena  cambiar la contraseña
def cambiar_contrasena(datos: CambioContrasena, usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()
    yo = db.query(Usuario).filter(Usuario.id_usuario == usuario.id_usuario).first()

    #comprueba contraseña actual
    actual_correcta = bcrypt.checkpw(
        datos.contrasena_actual.encode("utf-8"),
        yo.contrasena_hash.encode("utf-8"),
    )
    if not actual_correcta: #si no es correcta
        db.close()
        raise HTTPException(status_code=400, detail="La contraseña actual no es correcta")
    
    #encripta nueva contraseña y se guarda 
    hash_bytes = bcrypt.hashpw(datos.contrasena_nueva.encode("utf-8"), bcrypt.gensalt())
    yo.contrasena_hash = hash_bytes.decode("utf-8")
    db.commit()
    db.close()

    return {"mensaje": "Contraseña cambiada correctamente"}
