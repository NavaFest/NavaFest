
from pydantic import BaseModel

class UsuarioCreate(BaseModel):  # lo que el cliente manda para registrarse
    nombre_usuario: str
    email: str
    contrasena: str  


class UsuarioOut(BaseModel):  # lo que la API devuelve 
    id_usuario: int
    nombre_usuario: str
    email: str

    class Config:
        from_attributes = True 
