#Portero de las rutas protegidas: comprueba el token y dice que usuario es
import os
from fastapi import Depends, HTTPException
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials  # lee la cabecera Authorization: Bearer <token>
from jose import jwt, JWTError
from database import SessionLocal
from models import Usuario

SECRET_KEY = os.getenv("SECRET_KEY")  # la misma clave con la que se firman los tokens en el login

esquema_bearer = HTTPBearer()  # saca el token de la cabecera de la peticion


def get_usuario_actual(credenciales: HTTPAuthorizationCredentials = Depends(esquema_bearer)):
    # 1. Abrir el token: comprueba la firma y que no haya caducado
    try:
        contenido = jwt.decode(credenciales.credentials, SECRET_KEY, algorithms=["HS256"])
        id_usuario = int(contenido["sub"])  # el id del usuario que guardamos en el login
    except (JWTError, KeyError, ValueError):
        raise HTTPException(status_code=401, detail="Token no valido o caducado")

    # 2. Buscar a ese usuario en la base de datos
    db = SessionLocal()
    usuario = db.query(Usuario).filter(Usuario.id_usuario == id_usuario).first()
    db.close()

    # 3. Si el usuario ya no existe, tampoco deja pasar
    if usuario is None:
        raise HTTPException(status_code=401, detail="Token no valido o caducado")

    return usuario
