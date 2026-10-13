from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text
from database import engine, Base, SessionLocal
import models
from routers import municipios, auth, fiestas
from pydantic import BaseModel

Base.metadata.create_all(bind=engine)

app = FastAPI()

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(municipios.router)
app.include_router(auth.router)
app.include_router(fiestas.router)

# --- MODELO Y RUTAS DE PRUEBA RÁPIDA ---
class MunicipioIn(BaseModel):
    nombre_municipio: str

@app.post("/test/municipio")
def insertar_municipio_test(data: MunicipioIn):
    db = SessionLocal()
    try:
        nuevo = models.Municipio(nombre_municipio=data.nombre_municipio)
        db.add(nuevo)
        db.commit()
        db.refresh(nuevo)
        return {"ok": True, "id": nuevo.id_municipio, "nombre": nuevo.nombre_municipio}
    finally:
        db.close()

@app.get("/test/municipios")
def consultar_municipios_test():
    db = SessionLocal()
    try:
        resultado = db.query(models.Municipio).all()
        return [{"id": m.id_municipio, "nombre": m.nombre_municipio} for m in resultado]
    finally:
        db.close()

@app.get("/")  
def read_root():
    return {"mensaje": "NavaFest API funcionando"}

@app.get("/test-db")
def test_db():
    with engine.connect() as conn:  
        conn.execute(text("SELECT 1"))  
    return {"conexion": "ok", "mensaje": "Modelos cargados y conexión perfecta"}