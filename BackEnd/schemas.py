from datetime import date
from typing import Optional
from pydantic import BaseModel

class UsuarioCreate(BaseModel):  # lo que el cliente manda para el registro
    nombre_usuario: str
    email: str
    contrasena: str


class LoginRequest(BaseModel):  # lo que el cliente manda para loguearse
    identificador: str  # puede ser el email o el nombre de usuario
    contrasena: str


class TokenOut(BaseModel):  # lo que la API devuelve tras login correcto
    access_token: str
    token_type: str


class UsuarioOut(BaseModel):  # lo que la API devuelve postLogin o postRegistro
    id_usuario: int
    nombre_usuario: str
    email: str

    class Config:
        from_attributes = True


class MunicipioOut(BaseModel):  # datos de un municipio
    id_municipio: int
    nombre_municipio: str
    latitud: Optional[float] = None
    longitud: Optional[float] = None

    class Config:
        from_attributes = True


class FiestaOut(BaseModel):  # una fiesta con datos del municipio al que pertenece
    id_fiesta: int
    nombre_fiesta: str
    fecha_inicio: date
    fecha_fin: date
    municipio: MunicipioOut

    class Config:
        from_attributes = True
