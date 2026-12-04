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


class UsuarioUpdate(BaseModel):  # lo que el cliente manda para editar el perfil
    #opcional no hace falta actualizar todos los campos
    nombre_usuario: Optional[str] = None
    nombre: Optional[str] = None
    apellido1: Optional[str] = None
    apellido2: Optional[str] = None
    sexo: Optional[str] = None
    fecha_nacimiento: Optional[date] = None
    avatar_url: Optional[str] = None


class CambioContrasena(BaseModel):  # lo que el cliente manda para cambiar la contraseña
    contrasena_actual: str
    contrasena_nueva: str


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
    apellido2: Optional[str] = None
    sexo: str
    fecha_nacimiento:date
    rol: str  
    avatar_url: Optional[str] = None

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
    num_asistentes: int  

    class Config:
        from_attributes = True

class FiestaEditadaOut(FiestaOut): #asistencias borradas al editar
    asistencias_borradas: int = 0

class FiestaListaOut(FiestaOut): #numero asistentes fiest + usuario
    num_asistentes: int = 0
    asistire: bool = False

class FiestaCreate(BaseModel):  # lo que manda un admin para crear una fiesta
    id_municipio: int
    nombre_fiesta: str
    fecha_inicio: date
    fecha_fin: date

class FiestaUpdate(BaseModel):  # lo que manda un admin para editar una fiesta
    #opcional no hace falta actualizar todos los campos
    id_municipio: Optional[int] = None
    nombre_fiesta: Optional[str] = None
    fecha_inicio: Optional[date] = None
    fecha_fin: Optional[date] = None

class AsistenciaOut(BaseModel):  # un dia concreto al que voy
    id_fiesta: int
    nombre_fiesta: str
    fecha_asistencia: date
    municipio: MunicipioOut

class AdminUsuarioCreate(UsuarioCreate):  #admin usuario
    rol: str = "usuario"
    avatar_url: Optional[str] = None


class CambioRol(BaseModel):  # lo que manda un admin para cambiar el rol 
    rol: str  


class AdminUsuarioOut(BaseModel):  # lo que ve el admin de cada usuario
    id_usuario: int
    nombre_usuario: str
    email: str
    nombre: Optional[str] = None
    apellido1: Optional[str] = None
    apellido2: Optional[str] = None
    sexo: Optional[str] = None
    fecha_nacimiento: Optional[date] = None
    rol: str
    avatar_url: Optional[str] = None

    class Config:
        from_attributes = True


class MunicipioCreate(BaseModel):
    nombre_municipio: str
    latitud: Optional[float] = None
    longitud: Optional[float] = None


class MunicipioUpdate(BaseModel):
    nombre_municipio: Optional[str] = None
    latitud: Optional[float] = None
    longitud: Optional[float] = None


class MunicipioOut(BaseModel):
    id_municipio: int
    nombre_municipio: str
    latitud: Optional[float] = None
    longitud: Optional[float] = None

    class Config:
        from_attributes = True