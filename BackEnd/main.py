from fastapi import FastAPI  
from sqlalchemy import text  
from database import engine  
from routers import municipios, auth, fiestas

app = FastAPI()  #Crea la aplicacion de la APU

app.include_router(municipios.router)  # añade a la app todos los endpoints de routers/municipios.py
app.include_router(auth.router)  # añade a la app todos los endpoints de routers/auth.py
app.include_router(fiestas.router)  # añade a la app todos los endpoints de routers/fiestas.py

@app.get("/")  
def read_root():
    return {"mensaje": "NavaFest API funcionando"}

@app.get("/test-db") #test
def test_db():
    with engine.connect() as conn:  # abre conexión y la cierra sola al terminar
        conn.execute(text("SELECT 1"))  
    return {"conexion": "ok"}
