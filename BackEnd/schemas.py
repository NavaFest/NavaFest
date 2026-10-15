from datetime import date
from typing import Optional
from pydantic import BaseModel

class UsuarioCreate(BaseModel):  # lo que el cliente manda para el registro
    nombre_usuario: str
    email: str
    contrasena: str
    nombre: str 
    apellido1: str 
    apellido2: str
    sexo: str 
    fecha_nacimiento:date 


class UsuarioUpdate(BaseModel):  # lo que el cliente manda para editar su perfil
    # todo opcional: solo se cambia lo que se mande, lo demas se queda igual
    nombre_usuario: Optional[str] = None
    email: Optional[str] = None
    nombre: Optional[str] = None
    apellido1: Optional[str] = None
    apellido2: Optional[str] = None
    sexo: Optional[str] = None
    fecha_nacimiento: Optional[date] = None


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
    nombre: str 
    apellido1: str 
    apellido2: str
    sexo: str 
    fecha_nacimiento:date

    class Config:
        from_attributes = True


class MunicipioOut(BaseModel):  # datos de  municipio
    id_municipio: int
    nombre_municipio: str
    latitud: float
    longitud: float

    class Config:
        from_attributes = True


class FiestaOut(BaseModel):  # Fiesta sus datos y  municipio
    id_fiesta: int
    nombre_fiesta: str
    fecha_inicio: date
    fecha_fin: date
    municipio: MunicipioOut

    class Config:
        from_attributes = True
