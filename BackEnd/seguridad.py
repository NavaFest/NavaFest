#comprobar tokens de usuario 
import os
from fastapi import Depends, HTTPException
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials  # lee la cabecera Authorization: Bearer <token>
from jose import jwt, JWTError
from database import SessionLocal
from models import Usuario

SECRET_KEY = os.getenv("SECRET_KEY")

esquema_bearer = HTTPBearer() 

def get_usuario_actual(credenciales: HTTPAuthorizationCredentials = Depends(esquema_bearer)): 
    try:
        contenido = jwt.decode(credenciales.credentials, SECRET_KEY, algorithms=["HS256"]) 
        id_usuario = int(contenido["sub"]) 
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


def get_admin_actual(usuario: Usuario = Depends(get_usuario_actual)): #usar la funcion de obtneer usuario actual
    #Si el token es valido y usuario existe entocnes comprueba q es Admin (por el rol guardado en la BBDD)
    if usuario.rol != "admin":
        raise HTTPException(status_code=403, detail="No tienes permisos de administrador")
    return usuario
