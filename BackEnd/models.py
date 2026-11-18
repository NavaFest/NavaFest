from datetime import datetime, timezone
from sqlalchemy import Column, BigInteger, String, Text, Date, DateTime, Numeric, ForeignKey, text
from sqlalchemy.orm import relationship
from database import Base

AHORA_UTC = text("timezone('utc'::text, now())")


def ahora():  # fecha y hora actual la usa Usuario al crearse
    return datetime.now(timezone.utc)


class Usuario(Base):
    __tablename__ = "usuarios"

    id_usuario = Column(BigInteger, primary_key=True)
    nombre_usuario = Column(String, nullable=False)
    email = Column(String, nullable=False)
    contrasena_hash = Column(String, nullable=False)
    nombre = Column(String, nullable=True)  
    apellido1 = Column(String, nullable=True)
    apellido2 = Column(String, nullable=True)
    sexo = Column(String, nullable=True)
    fecha_nacimiento = Column(Date, nullable=True)
    rol = Column(String, nullable=False, server_default="usuario")  # 'usuario' o 'admin'
    avatar_url = Column(Text, nullable=True)
    fecha_registro = Column(DateTime(timezone=True), nullable=False, default=ahora, server_default=AHORA_UTC)
    ultima_modificacion = Column(DateTime(timezone=True), nullable=False, default=ahora, server_default=AHORA_UTC)

    asistencias = relationship("Asistencia", back_populates="usuario")  # Asistencias del usuario


class Municipio(Base):
    __tablename__ = "municipios"

    id_municipio = Column(BigInteger, primary_key=True)
    nombre_municipio = Column(String, nullable=False)
    latitud = Column(Numeric, nullable=True)
    longitud = Column(Numeric, nullable=True)
    fecha_registro = Column(DateTime(timezone=True), nullable=False, server_default=AHORA_UTC)
    ultima_modificacion = Column(DateTime(timezone=True), nullable=False, server_default=AHORA_UTC)

    fiestas = relationship("Fiesta", back_populates="municipio")  # fiestas que se celebran en este municipio


class Fiesta(Base):
    __tablename__ = "fiestas"

    id_fiesta = Column(BigInteger, primary_key=True)
    id_municipio = Column(BigInteger, ForeignKey("municipios.id_municipio"), nullable=False)
    nombre_fiesta = Column(String, nullable=False)
    fecha_inicio = Column(Date, nullable=False)
    fecha_fin = Column(Date, nullable=False)
    fecha_registro = Column(DateTime(timezone=True), nullable=False, server_default=AHORA_UTC)
    ultima_modificacion = Column(DateTime(timezone=True), nullable=False, server_default=AHORA_UTC)

    municipio = relationship("Municipio", back_populates="fiestas")
    asistencias = relationship("Asistencia", back_populates="fiesta")  # usuarios que van a esta fiesta

    @property
    def num_asistentes(self):  # cuantos usuarios van a esta fiesta 
        return len(self.asistencias)


class Asistencia(Base): #Relacion entre Usuarios y sus fiestas a las que asisten
    __tablename__ = "asistencias"

    id_usuario = Column(BigInteger, ForeignKey("usuarios.id_usuario"), primary_key=True)
    id_fiesta = Column(BigInteger, ForeignKey("fiestas.id_fiesta"), primary_key=True)
    fecha_confirmacion = Column(DateTime(timezone=True), nullable=False, server_default=AHORA_UTC)
    fecha_asistencia = Column(Date, primary_key=True)

    usuario = relationship("Usuario", back_populates="asistencias")
    fiesta = relationship("Fiesta", back_populates="asistencias")
