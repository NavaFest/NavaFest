import os  
from dotenv import load_dotenv  
from sqlalchemy import create_engine 
from sqlalchemy.orm import sessionmaker
from sqlalchemy.orm import declarative_base 

load_dotenv()  #cargar .env

DATABASE_URL = os.getenv("DATABASE_URL")  # obtiene la URL de conexióncon  .env

engine = create_engine(DATABASE_URL)  #conexion Engine a la base de datos
SessionLocal = sessionmaker(bind=engine)  #sesiones 
Base = declarative_base()  
