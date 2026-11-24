from datetime import datetime, timezone
from typing import Optional, TYPE_CHECKING
from sqlalchemy import Float, DateTime, Integer, BigInteger, ForeignKey, Index, func
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.core.database import Base

if TYPE_CHECKING:
    from app.models.user import Usuario
    from app.models.reading import LecturaSensor

class UbicacionUsuario(Base):
    __tablename__ = "ubicaciones_usuarios"
    __table_args__ = (
        Index("ix_agrismart_ubicaciones_usuario_fecha", "id_usuario", "registrado_en"),
        {"schema": "agrismart"}
    )

    id_ubicacion: Mapped[int] = mapped_column(
        BigInteger, primary_key=True, autoincrement=True, index=True,
        comment="Identificador único del reporte de ubicación GPS"
    )
    id_usuario: Mapped[int] = mapped_column(
        Integer, ForeignKey("agrismart.usuarios.id_usuario", ondelete="CASCADE"), nullable=False, index=True,
        comment="Usuario u operador móvil que reporta la ubicación"
    )
    latitud: Mapped[float] = mapped_column(
        Float, nullable=False,
        comment="Coordenada de latitud GPS (WGS84)"
    )
    longitud: Mapped[float] = mapped_column(
        Float, nullable=False,
        comment="Coordenada de longitud GPS (WGS84)"
    )
    precision_m: Mapped[Optional[float]] = mapped_column(
        Float, nullable=True,
        comment="Precisión del radio de localización en metros"
    )
    id_lectura: Mapped[Optional[int]] = mapped_column(
        BigInteger, ForeignKey("agrismart.lecturas_sensores.id_lectura", ondelete="SET NULL"), nullable=True,
        comment="ID de lectura asociada si la posición se tomó durante un muestreo"
    )
    registrado_en: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        server_default=func.now(),
        nullable=False,
        comment="Fecha y hora del reporte de ubicación en el servidor"
    )

    # Relaciones
    usuario: Mapped["Usuario"] = relationship("Usuario", back_populates="ubicaciones")
    lectura: Mapped[Optional["LecturaSensor"]] = relationship("LecturaSensor", back_populates="ubicaciones")

    def __repr__(self) -> str:
        return f"<UbicacionUsuario id={self.id_ubicacion} user={self.id_usuario} lat={self.latitud} lon={self.longitud}>"
