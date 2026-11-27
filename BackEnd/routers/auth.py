import os
import time
import math
import uuid
from fastapi import APIRouter, HTTPException, Depends, status, UploadFile, File, Request
import bcrypt
import requests
from sqlalchemy import or_
from jose import jwt
from database import SessionLocal
from models import Usuario
from schemas import UsuarioOut, LoginRequest, TokenOut, UsuarioUpdate, CambioContrasena
from models import ahora  
from seguridad import get_usuario_actual  
from database import supabase  
from supabase import create_client
from models import Usuario, Asistencia, ahora
import requests

# Asegúrate de importar tu cliente de supabase configurado en el backend (ej. desde database o un archivo config)
# from database import supabase 

import random
from pydantic import BaseModel, EmailStr



router = APIRouter(prefix="/auth", tags=["auth"])

SECRET_KEY = os.getenv("SECRET_KEY")

# Configurar la API Key de SendGrid
SENDGRID_API_KEY = os.getenv("SENDGRID_API_KEY")
SENDER_EMAIL = os.getenv("MAIL_USERNAME")

# Diccionario en memoria para almacenar provisionalmente los códigos
codigos_verificacion = {}

class EmailRequest(BaseModel):
    email: EmailStr

class CodigoVerificationRequest(BaseModel):
    email: EmailStr
    codigo: str

class RegistroConCodigoRequest(BaseModel):
    email: EmailStr
    codigo: str
    nombre_usuario: str
    contrasena: str
    nombre: str
    apellido1: str
    apellido2: str | None = None
    sexo: str
    fecha_nacimiento: str


TIEMPO_BLOQUEO_SEGUNDOS = 600  # 10 minutos
MAX_INTENTOS_CODIGO = 5
_intentos_codigo: dict[str, dict] = {}

def _verificar_bloqueo_codigo(request: Request):
    clave = _obtener_ip_cliente(request)
    ahora_ts = time.time()
    registro = _intentos_codigo.get(clave)

    if registro and registro.get("bloqueado_hasta", 0) > ahora_ts:
        minutos_restantes = math.ceil((registro["bloqueado_hasta"] - ahora_ts) / 60)
        raise HTTPException(
            status_code=429,
            detail=f"Has superado el límite de intentos. Inténtalo de nuevo en {minutos_restantes} min."
        )


def _registrar_fallo_codigo(request: Request):
    clave = _obtener_ip_cliente(request)
    ahora_ts = time.time()
    registro = _intentos_codigo.get(clave)

    if registro and registro.get("bloqueado_hasta", 0) > 0 and registro["bloqueado_hasta"] <= ahora_ts:
        registro = {"intentos": 0, "bloqueado_hasta": 0}

    intentos_actuales = (registro["intentos"] if registro else 0) + 1

    if intentos_actuales >= MAX_INTENTOS_CODIGO:
        _intentos_codigo[clave] = {
            "intentos": intentos_actuales,
            "bloqueado_hasta": ahora_ts + TIEMPO_BLOQUEO_SEGUNDOS,
        }
        raise HTTPException(
            status_code=429,
            detail="Has superado el límite de 5 intentos. Bloqueado durante 10 minutos."
        )

    _intentos_codigo[clave] = {
        "intentos": intentos_actuales,
        "bloqueado_hasta": 0,
    }
    restantes = MAX_INTENTOS_CODIGO - intentos_actuales
    raise HTTPException(
        status_code=400,
        detail=f"Código incorrecto. Te quedan {restantes} intentos."
    )


def _limpiar_fallos_codigo(request: Request):
    clave = _obtener_ip_cliente(request)
    _intentos_codigo.pop(clave, None)


def _validar_codigo_o_error(email: str, codigo_ingresado: str, request: Request):
    _verificar_bloqueo_codigo(request)

    entrada = codigos_verificacion.get(email)
    if not entrada:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="No se ha solicitado ningún código para este correo."
        )

    if time.time() > entrada["expira_en"]:
        del codigos_verificacion[email]
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="El código de verificación ha caducado. Solicita uno nuevo."
        )

    if entrada["codigo"] != codigo_ingresado.strip():
        _registrar_fallo_codigo(request)

    _limpiar_fallos_codigo(request)
    del codigos_verificacion[email]



@router.post("/solicitar-codigo")
async def solicitar_codigo(datos: EmailRequest, request: Request):
    _verificar_bloqueo_codigo(request)

    codigo_aleatorio = str(random.randint(100000, 999999))
    codigos_verificacion[datos.email] = {
        "codigo": codigo_aleatorio,
        "expira_en": time.time() + TIEMPO_BLOQUEO_SEGUNDOS,
    }

    url = "https://api.sendgrid.com/v3/mail/send"
    headers = {
        "Authorization": f"Bearer {SENDGRID_API_KEY}",
        "content-type": "application/json"
    }
    
    payload = {
        "personalizations": [{"to": [{"email": datos.email}]}],
        "from": {"email": SENDER_EMAIL, "name": "NavaFest"},
        "subject": "Código de Verificación - NavaFest",
        "content": [
            {
                "type": "text/html",
                "value": f"""
                    <div style="font-family: Arial, sans-serif; padding: 20px;">
                        <h2>¡Bienvenido a NavaFest! </h2>
                        <p>Tu código de verificación para completar el registro es:</p>
                        <h1 style="color: #E51400; letter-spacing: 5px;">{codigo_aleatorio}</h1>
                        <p style="color: #666; font-size: 13px;">Este código caduca en 10 minutos.</p>
                        <p>Si no has solicitado este correo, puedes ignorar este mensaje.</p>
                    </div>
                """
            }
        ]
    }
    try:
        response = requests.post(url, json=payload, headers=headers)
        if response.status_code in [200, 201, 202]:
            return {"message": "Código enviado con éxito"}
        else:
            raise Exception(response.text)
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error al enviar el correo con SendGrid: {str(e)}"
        )

@router.post("/verificar-codigo")
def verificar_codigo(datos: CodigoVerificationRequest, request: Request):
    _validar_codigo_o_error(datos.email, datos.codigo, request)
    return {"mensaje": "Correo verificado correctamente."}


@router.post("/verificar-y-registrar", response_model=UsuarioOut)
def verificar_y_registrar(datos: RegistroConCodigoRequest, request: Request):
    _validar_codigo_o_error(datos.email, datos.codigo, request)

    db = SessionLocal()
    ya_existe = db.query(Usuario).filter(Usuario.email == datos.email).first()
    if ya_existe:
        db.close()
        raise HTTPException(status_code=400, detail="Email ya registrado")

    nombre_ocupado = db.query(Usuario).filter(Usuario.nombre_usuario == datos.nombre_usuario).first()
    if nombre_ocupado:
        db.close()
        raise HTTPException(status_code=400, detail="Nombre de usuario ya registrado")

    hash_bytes = bcrypt.hashpw(datos.contrasena.encode("utf-8"), bcrypt.gensalt())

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
    db.add(nuevo_usuario)
    db.commit()
    db.refresh(nuevo_usuario)
    db.close()

    return nuevo_usuario


MAX_INTENTOS_LOGIN = 5          # 5 intentos antes de bloquear
TIEMPO_BLOQUEO_SEGUNDOS = 600   # 10 minutos (600 segundos)
_intentos_fallidos: dict[str, dict] = {}

def _obtener_ip_cliente(request: Request) -> str:
    forwarded = request.headers.get("x-forwarded-for")
    if forwarded:
        return forwarded.split(",")[0].strip()
    return request.client.host if request.client else "desconocida"


@router.post("/login", response_model=TokenOut)
def login(datos: LoginRequest, request: Request):
    clave = _obtener_ip_cliente(request)
    ahora_ts = time.time()
    registro = _intentos_fallidos.get(clave)

    # 1. Si está bloqueado, rechazar SIEMPRE (aunque ponga bien las credenciales)
    if registro and registro.get("bloqueado_hasta", 0) > ahora_ts:
        segundos_restantes = registro["bloqueado_hasta"] - ahora_ts
        minutos_restantes = math.ceil(segundos_restantes / 60)
        raise HTTPException(
            status_code=429,
            detail=f"Demasiados intentos fallidos. Inténtalo de nuevo en {minutos_restantes} min."
        )

    db = SessionLocal()
    usuario = db.query(Usuario).filter(
        or_(Usuario.email == datos.identificador, Usuario.nombre_usuario == datos.identificador)
    ).first()
    db.close()

    contrasena_valida = False
    if usuario is not None:
        contrasena_valida = bcrypt.checkpw(
            datos.contrasena.encode("utf-8"),
            usuario.contrasena_hash.encode("utf-8"),
        )

    # 2. Si falla usuario O contraseña, sumamos al mismo contador
    if not contrasena_valida:
        if registro and registro.get("bloqueado_hasta", 0) > 0 and registro["bloqueado_hasta"] <= ahora_ts:
            registro = {"intentos": 0, "bloqueado_hasta": 0}

        intentos_actuales = (registro["intentos"] if registro else 0) + 1

        if intentos_actuales >= MAX_INTENTOS_LOGIN:
            _intentos_fallidos[clave] = {
                "intentos": intentos_actuales,
                "bloqueado_hasta": ahora_ts + TIEMPO_BLOQUEO_SEGUNDOS,
            }
            raise HTTPException(
                status_code=429,
                detail="Has superado el límite de 5 intentos. Bloqueado durante 10 minutos."
            )

        _intentos_fallidos[clave] = {
            "intentos": intentos_actuales,
            "bloqueado_hasta": 0,
        }
        restantes = MAX_INTENTOS_LOGIN - intentos_actuales
        raise HTTPException(
            status_code=401,
            detail=f"Usuario o contraseña incorrectos. Te quedan {restantes} intentos."
        )

    # 3. Solo si acierta antes de bloquearse, limpiamos los fallos
    _intentos_fallidos.pop(clave, None)

    contenido_token = {"sub": str(usuario.id_usuario), "exp": time.time() + (60 * 60 * 24 * 10)}
    token = jwt.encode(contenido_token, SECRET_KEY, algorithm="HS256")

    return {"access_token": token, "token_type": "bearer"}

@router.get("/me", response_model=UsuarioOut)  
def mi_perfil(usuario: Usuario = Depends(get_usuario_actual)):
    return usuario


@router.put("/me", response_model=UsuarioOut)  
def editar_perfil(datos: UsuarioUpdate, usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()
    yo = db.query(Usuario).filter(Usuario.id_usuario == usuario.id_usuario).first()

    if datos.nombre_usuario is not None and datos.nombre_usuario != yo.nombre_usuario:
        nombre_ocupado = db.query(Usuario).filter(Usuario.nombre_usuario == datos.nombre_usuario).first()
        if nombre_ocupado:
            db.close()
            raise HTTPException(status_code=400, detail="Nombre de usuario ya registrado")
        yo.nombre_usuario = datos.nombre_usuario

    if datos.nombre is not None:
        yo.nombre = datos.nombre
    if datos.apellido1 is not None:
        yo.apellido1 = datos.apellido1
    if datos.apellido2 is not None:
        yo.apellido2 = datos.apellido2
    if datos.sexo is not None:
        yo.sexo = datos.sexo
    if datos.fecha_nacimiento is not None:
        yo.fecha_nacimiento = datos.fecha_nacimiento
    if "avatar_url" in datos.model_fields_set:
        yo.avatar_url = datos.avatar_url

    yo.ultima_modificacion = ahora() 
    db.commit()
    db.refresh(yo)
    db.close()
    return yo


@router.put("/me/contrasena")  
def cambiar_contrasena(datos: CambioContrasena, usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()
    yo = db.query(Usuario).filter(Usuario.id_usuario == usuario.id_usuario).first()

    actual_correcta = bcrypt.checkpw(
        datos.contrasena_actual.encode("utf-8"),
        yo.contrasena_hash.encode("utf-8"),
    )
    if not actual_correcta:
        db.close()
        raise HTTPException(status_code=400, detail="La contraseña actual no es correcta")
    
    hash_bytes = bcrypt.hashpw(datos.contrasena_nueva.encode("utf-8"), bcrypt.gensalt())
    yo.contrasena_hash = hash_bytes.decode("utf-8")
    db.commit()
    db.close()
    return {"mensaje": "Contraseña cambiada correctamente"}


# ENDPOINT DE AVATAR (Ajustado con prefijo /auth/avatar para mantener consistencia con el router)
@router.post("/avatar")
async def actualizar_avatar(
    avatar: UploadFile = File(...),
    usuario: Usuario = Depends(get_usuario_actual)
):
    try:
        contenido_bytes = await avatar.read()
        
        if len(contenido_bytes) > 5 * 1024 * 1024:
            raise HTTPException(status_code=400, detail="La imagen supera los 5MB permitidos")

        extension = avatar.filename.split(".")[-1] if avatar and avatar.filename else "jpg"
        nombre_archivo = f"avatar_{usuario.id_usuario}_{uuid.uuid4()}.{extension}"

        url = os.getenv("SUPABASE_URL").strip().rstrip("/")
        key = os.getenv("SUPABASE_KEY").strip()

        # Construimos la URL directa de la API de Storage de Supabase
        storage_url = f"{url}/storage/v1/object/Avatares/{nombre_archivo}"
        
        headers = {
            "apikey": key,
            "Authorization": f"Bearer {key}",
            "Content-Type": avatar.content_type or "image/jpeg"
        }

        # Petición HTTP directa (evita problemas de DNS internos de la librería supabase-py)
        response = requests.post(storage_url, data=contenido_bytes, headers=headers)
        
        if response.status_code not in [200, 201]:
            print(f"Error de Supabase Storage: {response.text}")
            raise HTTPException(status_code=500, detail=f"Error en Supabase: {response.text}")

        # URL pública directa generada por la estructura de Supabase
        url_publica = f"{url}/storage/v1/object/public/Avatares/{nombre_archivo}"

        # Actualizar la base de datos
        db = SessionLocal()
        yo = db.query(Usuario).filter(Usuario.id_usuario == usuario.id_usuario).first()
        if yo:
            yo.avatar_url = url_publica
            yo.ultima_modificacion = ahora()
            db.commit()
        db.close()

        return {"ok": True, "avatar_url": url_publica, "mensaje": "Avatar actualizado correctamente"}

    except Exception as e:
        print(f"ERROR CRÍTICO AL SUBIR AVATAR: {str(e)}")
        raise HTTPException(status_code=500, detail=str(e))



@router.delete("/me")
def eliminar_mi_cuenta(usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()
    try:
        yo = db.query(Usuario).filter(Usuario.id_usuario == usuario.id_usuario).first()
        if yo is None:
            raise HTTPException(status_code=404, detail="Usuario no encontrado")

        db.query(Asistencia).filter(Asistencia.id_usuario == yo.id_usuario).delete()
        db.delete(yo)
        db.commit()
        return {"eliminado": True, "mensaje": "Cuenta eliminada permanentemente"}
    finally:
        db.close()

