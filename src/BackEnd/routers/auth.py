import os
import time
import math
import uuid
import re
import random
from fastapi import APIRouter, HTTPException, Depends, status, UploadFile, File, Request
import bcrypt
import requests
from sqlalchemy import or_
from jose import jwt
from pydantic import BaseModel, EmailStr

from database import SessionLocal
from models import Usuario, Asistencia, ahora
from schemas import UsuarioOut, LoginRequest, TokenOut, UsuarioUpdate, CambioContrasena
from seguridad import get_usuario_actual


router = APIRouter(prefix="/auth", tags=["auth"])

SECRET_KEY = os.getenv("SECRET_KEY")

# Configurar la API Key de SendGrid
SENDGRID_API_KEY = os.getenv("SENDGRID_API_KEY")
SENDER_EMAIL = os.getenv("MAIL_USERNAME")

TIEMPO_BLOQUEO_SEGUNDOS = 600  # 10 minutos
MAX_INTENTOS_CODIGO = 5
MAX_INTENTOS_LOGIN = 5

# Diccionarios en memoria para códigos y bloqueos por (ip, identificador_normalizado)
codigos_verificacion: dict[str, dict] = {}
codigos_recuperacion: dict[str, dict] = {}

_intentos_codigo: dict[tuple[str, str], dict] = {}
_intentos_recuperacion: dict[tuple[str, str], dict] = {}
_intentos_fallidos_login: dict[tuple[str, str], dict] = {}


class EmailRequest(BaseModel):
    email: EmailStr
    nombre_usuario: str | None = None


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


class RecuperarSolicitarRequest(BaseModel):
    email: EmailStr


class RecuperarConfirmarRequest(BaseModel):
    email: EmailStr
    codigo: str
    nueva_contrasena: str


def _obtener_ip_cliente(request: Request) -> str:
    for cabecera in ("cf-connecting-ip", "true-client-ip"):
        ip = request.headers.get(cabecera)
        if ip:
            return ip.strip()
    forwarded = request.headers.get("x-forwarded-for")
    if forwarded:
        return forwarded.split(",")[-1].strip()
    return request.client.host if request.client else "desconocida"


def _normalizar_clave(request: Request, identificador: str) -> tuple[str, str]:
    ip = _obtener_ip_cliente(request)
    limpio = (identificador or "").strip().lower()
    return (ip, limpio)


def _validar_password_segura(password: str):
    if (
        len(password) < 8
        or not re.search(r"[A-Z]", password)
        or not re.search(r"[a-z]", password)
        or not re.search(r"\d", password)
    ):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=(
                "La contraseña debe tener al menos 8 caracteres, "
                "una mayúscula, una minúscula y un número."
            ),
        )


def _verificar_bloqueo_en_diccionario(
    almacen: dict[tuple[str, str], dict],
    clave: tuple[str, str],
    mensaje_bloqueo: str,
):
    ahora_ts = time.time()
    registro = almacen.get(clave)

    if registro and registro.get("bloqueado_hasta", 0) > ahora_ts:
        minutos_restantes = math.ceil((registro["bloqueado_hasta"] - ahora_ts) / 60)
        raise HTTPException(
            status_code=429,
            detail=f"{mensaje_bloqueo} Inténtalo de nuevo en {minutos_restantes} min.",
        )


def _registrar_fallo_en_diccionario(
    almacen: dict[tuple[str, str], dict],
    clave: tuple[str, str],
    max_intentos: int,
    mensaje_fallo: str,
):
    ahora_ts = time.time()
    registro = almacen.get(clave)

    if (
        registro
        and registro.get("bloqueado_hasta", 0) > 0
        and registro["bloqueado_hasta"] <= ahora_ts
    ):
        registro = {"intentos": 0, "bloqueado_hasta": 0}

    intentos_actuales = (registro["intentos"] if registro else 0) + 1

    if intentos_actuales >= max_intentos:
        almacen[clave] = {
            "intentos": intentos_actuales,
            "bloqueado_hasta": ahora_ts + TIEMPO_BLOQUEO_SEGUNDOS,
        }
        raise HTTPException(
            status_code=429,
            detail=f"Has superado el límite de {max_intentos} intentos. Bloqueado durante 10 minutos.",
        )

    almacen[clave] = {
        "intentos": intentos_actuales,
        "bloqueado_hasta": 0,
    }
    restantes = max_intentos - intentos_actuales
    raise HTTPException(
        status_code=400,
        detail=f"{mensaje_fallo} Te quedan {restantes} intentos.",
    )


def _validar_codigo_o_error(email: str, codigo_ingresado: str, request: Request):
    email_limpio = email.strip().lower()
    clave = _normalizar_clave(request, email_limpio)
    _verificar_bloqueo_en_diccionario(
        _intentos_codigo,
        clave,
        "Has superado el límite de intentos.",
    )

    entrada = codigos_verificacion.get(email_limpio)
    if not entrada:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="No se ha solicitado ningún código para este correo.",
        )

    if time.time() > entrada["expira_en"]:
        del codigos_verificacion[email_limpio]
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="El código de verificación ha caducado. Solicita uno nuevo.",
        )

    if entrada["codigo"] != codigo_ingresado.strip():
        _registrar_fallo_en_diccionario(
            _intentos_codigo,
            clave,
            MAX_INTENTOS_CODIGO,
            "Código incorrecto.",
        )

    _intentos_codigo.pop(clave, None)
    del codigos_verificacion[email_limpio]


@router.post("/solicitar-codigo")
async def solicitar_codigo(datos: EmailRequest, request: Request):
    email_limpio = datos.email.strip().lower()
    clave = _normalizar_clave(request, email_limpio)
    _verificar_bloqueo_en_diccionario(
        _intentos_codigo,
        clave,
        "Has superado el límite de intentos.",
    )

    db = SessionLocal()
    try:
        usuario_existente = db.query(Usuario).filter(Usuario.email == email_limpio).first()
        nombre_ocupado = None
        if datos.nombre_usuario:
            nombre_ocupado = db.query(Usuario).filter(Usuario.nombre_usuario == datos.nombre_usuario.strip()).first()
    finally:
        db.close()

    if usuario_existente:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Este correo electrónico ya está registrado.",
        )

    if nombre_ocupado:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Ese nombre de usuario ya está en uso.",
        )

    codigo_aleatorio = str(random.randint(100000, 999999))
    codigos_verificacion[email_limpio] = {
        "codigo": codigo_aleatorio,
        "expira_en": time.time() + TIEMPO_BLOQUEO_SEGUNDOS,
    }

    url = "https://api.sendgrid.com/v3/mail/send"
    headers = {
        "Authorization": f"Bearer {SENDGRID_API_KEY}",
        "content-type": "application/json",
    }

    payload = {
        "personalizations": [{"to": [{"email": email_limpio}]}],
        "from": {"email": SENDER_EMAIL, "name": "NavaFest"},
        "subject": "Código de Verificación - NavaFest",
        "content": [
            {
                "type": "text/html",
                "value": f"""
                    <div style="font-family: Arial, sans-serif; padding: 20px;">
                        <h2>¡Bienvenido a NavaFest!</h2>
                        <p>Tu código de verificación para completar el registro es:</p>
                        <h1 style="color: #E51400; letter-spacing: 5px;">{codigo_aleatorio}</h1>
                        <p style="color: #666; font-size: 13px;">Este código caduca en 10 minutos.</p>
                        <p>Si no has solicitado este correo, puedes ignorar este mensaje.</p>
                    </div>
                """,
            }
        ],
    }
    try:
        response = requests.post(url, json=payload, headers=headers)
        if response.status_code in [200, 201, 202]:
            return {"message": "Código enviado con éxito"}
        raise Exception(response.text)
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error al enviar el correo con SendGrid: {str(e)}",
        )


@router.post("/verificar-codigo")
def verificar_codigo(datos: CodigoVerificationRequest, request: Request):
    _validar_codigo_o_error(datos.email, datos.codigo, request)
    return {"mensaje": "Correo verificado correctamente."}


@router.post("/verificar-y-registrar", response_model=UsuarioOut)
def verificar_y_registrar(datos: RegistroConCodigoRequest, request: Request):
    _validar_password_segura(datos.contrasena)

    email_limpio = datos.email.strip().lower()
    usuario_limpio = datos.nombre_usuario.strip()

    db = SessionLocal()
    try:
        ya_existe = db.query(Usuario).filter(Usuario.email == email_limpio).first()
        if ya_existe:
            raise HTTPException(status_code=400, detail="Email ya registrado")

        nombre_ocupado = (
            db.query(Usuario).filter(Usuario.nombre_usuario == usuario_limpio).first()
        )
        if nombre_ocupado:
            raise HTTPException(status_code=400, detail="Nombre de usuario ya registrado")

        _validar_codigo_o_error(email_limpio, datos.codigo, request)

        hash_bytes = bcrypt.hashpw(datos.contrasena.encode("utf-8"), bcrypt.gensalt())

        nuevo_usuario = Usuario(
            nombre_usuario=usuario_limpio,
            email=email_limpio,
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
        return nuevo_usuario
    finally:
        db.close()


@router.post("/recuperar-contrasena/solicitar")
def solicitar_recuperacion_contrasena(datos: RecuperarSolicitarRequest, request: Request):
    email_limpio = datos.email.strip().lower()
    clave = _normalizar_clave(request, email_limpio)
    _verificar_bloqueo_en_diccionario(
        _intentos_recuperacion,
        clave,
        "Has superado el límite de intentos de recuperación.",
    )

    db = SessionLocal()
    try:
        usuario = db.query(Usuario).filter(Usuario.email == email_limpio).first()
    finally:
        db.close()

    if not usuario:
        return {"mensaje": "Si el correo existe, recibirás un código de recuperación."}

    codigo_aleatorio = str(random.randint(100000, 999999))
    codigos_recuperacion[email_limpio] = {
        "codigo": codigo_aleatorio,
        "expira_en": time.time() + TIEMPO_BLOQUEO_SEGUNDOS,
    }

    url = "https://api.sendgrid.com/v3/mail/send"
    headers = {
        "Authorization": f"Bearer {SENDGRID_API_KEY}",
        "content-type": "application/json",
    }
    payload = {
        "personalizations": [{"to": [{"email": email_limpio}]}],
        "from": {"email": SENDER_EMAIL, "name": "NavaFest"},
        "subject": "Recuperar contraseña - NavaFest",
        "content": [
            {
                "type": "text/html",
                "value": f"""
                    <div style="font-family: Arial, sans-serif; padding: 20px;">
                        <h2>Recuperación de contraseña - NavaFest</h2>
                        <p>Usa este código de 6 dígitos para restablecer tu contraseña:</p>
                        <h1 style="color: #E51400; letter-spacing: 5px;">{codigo_aleatorio}</h1>
                        <p style="color: #666; font-size: 13px;">Este código caduca en 10 minutos.</p>
                        <p>Si no has solicitado este cambio, ignora este correo.</p>
                    </div>
                """,
            }
        ],
    }
    response = requests.post(url, json=payload, headers=headers)
    if response.status_code not in [200, 201, 202]:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="No se pudo enviar el correo de recuperación.",
        )

    return {"mensaje": "Si el correo existe, recibirás un código de recuperación."}


@router.post("/recuperar-contrasena/confirmar")
def confirmar_recuperacion_contrasena(datos: RecuperarConfirmarRequest, request: Request):
    email_limpio = datos.email.strip().lower()
    clave = _normalizar_clave(request, email_limpio)
    _verificar_bloqueo_en_diccionario(
        _intentos_recuperacion,
        clave,
        "Has superado el límite de intentos de recuperación.",
    )
    _validar_password_segura(datos.nueva_contrasena)

    entrada = codigos_recuperacion.get(email_limpio)
    if not entrada:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="No se ha solicitado ningún código de recuperación para este correo.",
        )

    if time.time() > entrada["expira_en"]:
        del codigos_recuperacion[email_limpio]
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="El código ha caducado. Solicita uno nuevo.",
        )

    if entrada["codigo"] != datos.codigo.strip():
        _registrar_fallo_en_diccionario(
            _intentos_recuperacion,
            clave,
            MAX_INTENTOS_CODIGO,
            "Código incorrecto.",
        )

    db = SessionLocal()
    try:
        usuario = db.query(Usuario).filter(Usuario.email == email_limpio).first()
        if not usuario:
            raise HTTPException(status_code=404, detail="Usuario no encontrado.")

        hash_bytes = bcrypt.hashpw(
            datos.nueva_contrasena.encode("utf-8"), bcrypt.gensalt()
        )
        usuario.contrasena_hash = hash_bytes.decode("utf-8")
        usuario.ultima_modificacion = ahora()
        db.commit()
    finally:
        db.close()

    _intentos_recuperacion.pop(clave, None)
    del codigos_recuperacion[email_limpio]
    return {"mensaje": "Contraseña restablecida correctamente."}


@router.post("/login", response_model=TokenOut)
def login(datos: LoginRequest, request: Request):
    identificador_limpio = datos.identificador.strip().lower()
    ip = _obtener_ip_cliente(request)
    ahora_ts = time.time()

    

    db = SessionLocal()
    try:
        usuario = (
            db.query(Usuario)
            .filter(
                or_(
                    Usuario.email == identificador_limpio,
                    Usuario.nombre_usuario == datos.identificador.strip(),
                )
            )
            .first()
        )
    finally:
        db.close()

    # Si el usuario existe, la clave usa su id_usuario: así da igual si pone correo o nombre de usuario
    if usuario is not None:
        clave = (ip, f"user:{usuario.id_usuario}")
    else:
        clave = (ip, f"unknown:{identificador_limpio}")

    registro = _intentos_fallidos_login.get(clave)

    if registro and registro.get("bloqueado_hasta", 0) > ahora_ts:
            segundos_restantes = registro["bloqueado_hasta"] - ahora_ts
            minutos_restantes = math.ceil(segundos_restantes / 60)
            raise HTTPException(
                status_code=429,
                detail=f"Demasiados intentos fallidos. Inténtalo de nuevo en {minutos_restantes} min.",
            )
    
    contrasena_valida = False
    if usuario is not None:
        contrasena_valida = bcrypt.checkpw(
            datos.contrasena.encode("utf-8"),
            usuario.contrasena_hash.encode("utf-8"),
        )

    if not contrasena_valida:
        if (
            registro
            and registro.get("bloqueado_hasta", 0) > 0
            and registro["bloqueado_hasta"] <= ahora_ts
        ):
            registro = {"intentos": 0, "bloqueado_hasta": 0}

        intentos_actuales = (registro["intentos"] if registro else 0) + 1

        if intentos_actuales >= MAX_INTENTOS_LOGIN:
            _intentos_fallidos_login[clave] = {
                "intentos": intentos_actuales,
                "bloqueado_hasta": ahora_ts + TIEMPO_BLOQUEO_SEGUNDOS,
            }
            raise HTTPException(
                status_code=429,
                detail="Has superado el límite de 5 intentos. Bloqueado durante 10 minutos.",
            )

        _intentos_fallidos_login[clave] = {
            "intentos": intentos_actuales,
            "bloqueado_hasta": 0,
        }
        restantes = MAX_INTENTOS_LOGIN - intentos_actuales
        raise HTTPException(
            status_code=401,
            detail=f"Usuario o contraseña incorrectos. Te quedan {restantes} intentos.",
        )

    _intentos_fallidos_login.pop(clave, None)

    contenido_token = {"sub": str(usuario.id_usuario), "exp": time.time() + (60 * 60 * 24 * 10)}
    token = jwt.encode(contenido_token, SECRET_KEY, algorithm="HS256")

    return {"access_token": token, "token_type": "bearer"}


@router.get("/me", response_model=UsuarioOut)
def mi_perfil(usuario: Usuario = Depends(get_usuario_actual)):
    return usuario


@router.put("/me", response_model=UsuarioOut)
def editar_perfil(datos: UsuarioUpdate, usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()
    try:
        yo = db.query(Usuario).filter(Usuario.id_usuario == usuario.id_usuario).first()

        if datos.nombre_usuario is not None and datos.nombre_usuario != yo.nombre_usuario:
            nombre_ocupado = (
                db.query(Usuario)
                .filter(Usuario.nombre_usuario == datos.nombre_usuario)
                .first()
            )
            if nombre_ocupado:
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
        return yo
    finally:
        db.close()


@router.put("/me/contrasena")
def cambiar_contrasena(datos: CambioContrasena, usuario: Usuario = Depends(get_usuario_actual)):
    db = SessionLocal()
    try:
        yo = db.query(Usuario).filter(Usuario.id_usuario == usuario.id_usuario).first()

        actual_correcta = bcrypt.checkpw(
            datos.contrasena_actual.encode("utf-8"),
            yo.contrasena_hash.encode("utf-8"),
        )
        if not actual_correcta:
            raise HTTPException(status_code=400, detail="La contraseña actual no es correcta")

        _validar_password_segura(datos.contrasena_nueva)

        hash_bytes = bcrypt.hashpw(
            datos.contrasena_nueva.encode("utf-8"), bcrypt.gensalt()
        )
        yo.contrasena_hash = hash_bytes.decode("utf-8")
        yo.ultima_modificacion = ahora()
        db.commit()
        return {"mensaje": "Contraseña cambiada correctamente"}
    finally:
        db.close()


@router.post("/avatar")
async def actualizar_avatar(
    avatar: UploadFile = File(...),
    usuario: Usuario = Depends(get_usuario_actual),
):
    try:
        contenido_bytes = await avatar.read()

        if len(contenido_bytes) > 5 * 1024 * 1024:
            raise HTTPException(status_code=400, detail="La imagen supera los 5MB permitidos")

        extension = avatar.filename.split(".")[-1] if avatar and avatar.filename else "jpg"
        nombre_archivo = f"avatar_{usuario.id_usuario}_{uuid.uuid4()}.{extension}"

        url = os.getenv("SUPABASE_URL").strip().rstrip("/")
        key = os.getenv("SUPABASE_KEY").strip()

        storage_url = f"{url}/storage/v1/object/Avatares/{nombre_archivo}"

        headers = {
            "apikey": key,
            "Authorization": f"Bearer {key}",
            "Content-Type": avatar.content_type or "image/jpeg",
        }

        response = requests.post(storage_url, data=contenido_bytes, headers=headers)

        if response.status_code not in [200, 201]:
            print(f"Error de Supabase Storage: {response.text}")
            raise HTTPException(status_code=500, detail=f"Error en Supabase: {response.text}")

        url_publica = f"{url}/storage/v1/object/public/Avatares/{nombre_archivo}"

        db = SessionLocal()
        try:
            yo = db.query(Usuario).filter(Usuario.id_usuario == usuario.id_usuario).first()
            if yo:
                yo.avatar_url = url_publica
                yo.ultima_modificacion = ahora()
                db.commit()
        finally:
            db.close()

        return {"ok": True, "avatar_url": url_publica, "mensaje": "Avatar actualizado correctamente"}

    except HTTPException:
        raise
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