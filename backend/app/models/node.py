from datetime import datetime, timezone
from typing import List, TYPE_CHECKING
from sqlalchemy import String, Boolean, DateTime, Integer, func
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.core.database import Base

if TYPE_CHECKING:
    from app.models.reading import LecturaSensor

class Nodo(Base):
    __tablename__ = "nodos"
    __table_args__ = {"schema": "agrismart"}

    id_nodo: Mapped[int] = mapped_column(
        Integer, primary_key=True, autoincrement=True, index=True,
        comment="Identificador único interno del nodo"
    )
    dev_eui: Mapped[str] = mapped_column(
        String(16), unique=True, index=True, nullable=False,
        comment="Identificador global de 64 bits (16 hex) en estándar LoRaWAN"
    )
    nombre: Mapped[str] = mapped_column(
        String(100), nullable=False,
        comment="Nombre descriptivo asignado al nodo de campo"
    )
    parcela: Mapped[str] = mapped_column(
        String(100), nullable=False, index=True,
        comment="Nombre o código de la parcela agrícola donde se ubica el nodo"
    )
    activo: Mapped[bool] = mapped_column(
        Boolean, default=True, nullable=False,
        comment="Estado operativo del nodo (true=activo, false=deshabilitado)"
    )
    creado_en: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        server_default=func.now(),
        nullable=False,
        comment="Marca de tiempo UTC de registro inicial del nodo"
    )

    # Relación con las mediciones
    lecturas: Mapped[List["LecturaSensor"]] = relationship(
        "LecturaSensor",
        back_populates="nodo",
        cascade="all, delete-orphan",
        lazy="selectin"
    )

    def __repr__(self) -> str:
        return f"<Nodo id={self.id_nodo} dev_eui='{self.dev_eui}' nombre='{self.nombre}'>"
