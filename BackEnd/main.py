from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text
from database import engine, Base
import models
from routers import municipios, auth, fiestas

# 1. Crea las tablas en la base de datos si no existen
Base.metadata.create_all(bind=engine)

# 2. Crea la aplicación
app = FastAPI()

# 3. Permisos CORS para que Flutter Web no se bloquee
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 4. Añade tus rutas (routers)
app.include_router(municipios.router)
app.include_router(auth.router)
app.include_router(fiestas.router)

# 5. Endpoints de prueba
@app.get("/")  
def read_root():
    return {"mensaje": "NavaFest API funcionando"}

@app.get("/test-db")
def test_db():
    # Comprobación real a la base de datos
    with engine.connect() as conn:  
        conn.execute(text("SELECT 1"))  
    return {"conexion": "ok", "mensaje": "Modelos cargados y conexión perfecta"}