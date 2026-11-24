from datetime import datetime, timezone
from typing import List, Optional, TYPE_CHECKING
from sqlalchemy import Float, DateTime, Integer, BigInteger, ForeignKey, Index, func
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.core.database import Base

if TYPE_CHECKING:
    from app.models.node import Nodo
    from app.models.user import Usuario
    from app.models.location import UbicacionUsuario

class LecturaSensor(Base):
    __tablename__ = "lecturas_sensores"
    __table_args__ = (
        Index("idx_lecturas_nodo_registrado", "id_nodo", "registrado_en"),
        Index("idx_lecturas_nodo_medido", "id_nodo", "medido_en"),
        Index("idx_lecturas_dedup_fcnt", "id_nodo", "f_cnt"),
        Index("ix_agrismart_lecturas_id_usuario", "id_usuario"),
        Index("ix_agrismart_lecturas_geo", "latitud", "longitud"),
        {"schema": "agrismart"}
    )

    id_lectura: Mapped[int] = mapped_column(
        BigInteger, primary_key=True, autoincrement=True, index=True,
        comment="Identificador único incremental de la lectura de telemetría"
    )
    id_nodo: Mapped[int] = mapped_column(
        Integer, ForeignKey("agrismart.nodos.id_nodo", ondelete="CASCADE"), nullable=False, index=True,
        comment="Clave foránea hacia el nodo transmisor"
    )
    id_usuario: Mapped[Optional[int]] = mapped_column(
        Integer, ForeignKey("agrismart.usuarios.id_usuario", ondelete="SET NULL"), nullable=True, index=True,
        comment="Usuario u operador que registró la lectura o muestreo en campo"
    )

    # Coordenadas GPS de georreferenciación
    latitud: Mapped[Optional[float]] = mapped_column(
        Float, nullable=True,
        comment="Latitud GPS WGS84 del punto de toma de muestra"
    )
    longitud: Mapped[Optional[float]] = mapped_column(
        Float, nullable=True,
        comment="Longitud GPS WGS84 del punto de toma de muestra"
    )

    # Magnitudes ambientales y de suelo
    temp_ambiente: Mapped[Optional[float]] = mapped_column(
        Float, nullable=True,
        comment="Temperatura del aire en grados Celsius (°C)"
    )
    humedad_ambiente: Mapped[Optional[float]] = mapped_column(
        Float, nullable=True,
        comment="Humedad relativa del aire en porcentaje (%)"
    )
    temp_termopar: Mapped[Optional[float]] = mapped_column(
        Float, nullable=True,
        comment="Temperatura de suelo o sonda termopar de alta precisión (°C)"
    )
    humedad_suelo: Mapped[Optional[float]] = mapped_column(
        Float, nullable=True,
        comment="Contenido volumétrico de agua / Humedad del suelo (%)"
    )
    ph_agua: Mapped[Optional[float]] = mapped_column(
        Float, nullable=True,
        comment="Nivel de pH de la solución de riego o humedad (0.00 - 14.00)"
    )

    # Parámetros de calidad de radio LoRaWAN
    rssi: Mapped[Optional[float]] = mapped_column(
        Float, nullable=True,
        comment="Received Signal Strength Indicator en dBm"
    )
    snr: Mapped[Optional[float]] = mapped_column(
        Float, nullable=True,
        comment="Signal-to-Noise Ratio en dB"
    )

    # Marcas temporales y diagnóstico
    registrado_en: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        server_default=func.now(),
        nullable=False,
        comment="Fecha y hora de recepción y almacenamiento en el servidor Ubuntu"
    )
    medido_en: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        server_default=func.now(),
        nullable=False,
        comment="Fecha y hora real de muestreo del sensor en el campo"
    )
    f_cnt: Mapped[Optional[int]] = mapped_column(
        BigInteger, nullable=True,
        comment="Contador de trama LoRaWAN (FCntUp) para control de deduplicación"
    )
    bateria_voltaje: Mapped[Optional[float]] = mapped_column(
        Float, nullable=True,
        comment="Voltaje de la celda de alimentación del nodo ESP32 en voltios (V)"
    )

    # Relaciones
    nodo: Mapped["Nodo"] = relationship("Nodo", back_populates="lecturas")
    usuario: Mapped[Optional["Usuario"]] = relationship("Usuario", back_populates="lecturas")
    ubicaciones: Mapped[List["UbicacionUsuario"]] = relationship("UbicacionUsuario", back_populates="lectura")

    def __repr__(self) -> str:
        return f"<LecturaSensor id={self.id_lectura} id_nodo={self.id_nodo} id_usuario={self.id_usuario}>"
