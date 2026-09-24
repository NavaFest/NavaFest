from fastapi import APIRouter, HTTPException
import bcrypt  
from database import SessionLocal
from models import Usuario
from schemas import UsuarioCreate, UsuarioOut

router = APIRouter(prefix="/auth", tags=["auth"])


@router.post("/registro", response_model=UsuarioOut)  # POST /auth/registro
def registrar_usuario(datos: UsuarioCreate):
    db = SessionLocal()

    ya_existe = db.query(Usuario).filter(Usuario.email == datos.email).first()  # evita emails duplicados
    if ya_existe:
        db.close()
        raise HTTPException(status_code=400, detail="Email ya registrado")

    hash_bytes = bcrypt.hashpw(datos.contrasena.encode("utf-8"), bcrypt.gensalt())  # encripta la contraseña

    nuevo_usuario = Usuario(
        nombre_usuario=datos.nombre_usuario,
        email=datos.email,
        contrasena_hash=hash_bytes.decode("utf-8"), 
    )
    db.add(nuevo_usuario)  # marca el nuevo usuario para guardar
    db.commit()  #Guarda en base de datos
    db.refresh(nuevo_usuario)  # Recarga el usuario desde la base de datos para obtener el id generado automáticamente
    db.close()

    return nuevo_usuario
