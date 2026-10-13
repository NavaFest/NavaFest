#comprobar tokens de usuario 
import os
from fastapi import Depends, HTTPException
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials  # lee la cabecera Authorization: Bearer <token>
from jose import jwt, JWTError
from database import SessionLocal
from models import Usuario

SECRET_KEY = os.getenv("SECRET_KEY") # clave secreta Tokens

esquema_bearer = HTTPBearer()  # saca el token de la cabecera de la peticion

def get_usuario_actual(credenciales: HTTPAuthorizationCredentials = Depends(esquema_bearer)): #funcion q necesita token
    #abrir token y comprobarlo
    try:
        contenido = jwt.decode(credenciales.credentials, SECRET_KEY, algorithms=["HS256"]) #decode con HS256
        id_usuario = int(contenido["sub"])  # el id del usuario 
    except (JWTError, KeyError, ValueError):
        raise HTTPException(status_code=401, detail="Token no valido o caducado") #si n oes validado o ha caducado

    #buscar usuario en bbdd
    db = SessionLocal()
    usuario = db.query(Usuario).filter(Usuario.id_usuario == id_usuario).first()
    db.close()

    # si no existe 
    if usuario is None:
        raise HTTPException(status_code=401, detail="Token no valido o caducado")

    return usuario
