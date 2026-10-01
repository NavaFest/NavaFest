from datetime import date
from typing import Optional
from pydantic import BaseModel

class UsuarioCreate(BaseModel):  # lo que el cliente manda para registrarse
    nombre_usuario: str
    email: str
    contrasena: str
    # datos personales opcionales, solo informativos
    nombre: Optional[str] = None
    apellido1: Optional[str] = None
    apellido2: Optional[str] = None
    sexo: Optional[str] = None
    fecha_nacimiento: Optional[date] = None  # formato AAAA-MM-DD


class LoginRequest(BaseModel):  # lo que el cliente manda para iniciar sesión
    identificador: str  # puede ser el email o el nombre de usuario
    contrasena: str


class TokenOut(BaseModel):  # lo que la API devuelve tras un login correcto
    access_token: str
    token_type: str


class UsuarioOut(BaseModel):  # lo que la API devuelve
    id_usuario: int
    nombre_usuario: str
    email: str
    nombre: Optional[str] = None
    apellido1: Optional[str] = None
    apellido2: Optional[str] = None
    sexo: Optional[str] = None
    fecha_nacimiento: Optional[date] = None

    class Config:
        from_attributes = True 
