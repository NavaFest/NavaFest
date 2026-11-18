import os
from dotenv import load_dotenv  
from sqlalchemy import create_engine 
from sqlalchemy.orm import sessionmaker
from sqlalchemy.orm import declarative_base 
from supabase import create_client, Client

load_dotenv()  # Cargar .env

# 1. Configuración de SQLAlchemy (Base de datos PostgreSQL)
DATABASE_URL = os.getenv("DATABASE_URL")  
engine = create_engine(DATABASE_URL)  
SessionLocal = sessionmaker(bind=engine)  
Base = declarative_base()  

# 2. Configuración del cliente de Supabase (Para el Storage / Avatares)
SUPABASE_URL = os.getenv("SUPABASE_URL")
SUPABASE_KEY = os.getenv("SUPABASE_KEY")

supabase: Client = create_client(SUPABASE_URL, SUPABASE_KEY)