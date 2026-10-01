import os
from sqlalchemy import create_engine
from dotenv import load_dotenv

# Lee el archivo .env
load_dotenv()

# Coge la URL de la variable, no la escribas a mano aquí
DATABASE_URL = os.getenv("DATABASE_URL")

# Crea el 'engine' que tu main.py está intentando importar
engine = create_engine(DATABASE_URL)


