import os
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text
from database import engine, Base
import models
from routers import municipios, auth, fiestas, admin, rutas


Base.metadata.create_all(bind=engine)

if os.getenv("ENTORNO") == "produccion":
    app = FastAPI(docs_url=None, redoc_url=None, openapi_url=None)
else:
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
app.include_router(admin.router) 
app.include_router(rutas.router)


@app.get("/")  
def read_root():
    return {"mensaje": "NavaFest API funcionando"}

@app.get("/test-db")
def test_db():
    with engine.connect() as conn:  
        conn.execute(text("SELECT 1"))  
    return {"conexion": "ok", "mensaje": "Modelos cargados y conexión perfecta"}