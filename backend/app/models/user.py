from datetime import datetime, timezone
from typing import List, Optional, TYPE_CHECKING
from sqlalchemy import String, Boolean, DateTime, Integer, func
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.core.database import Base

if TYPE_CHECKING:
    from app.models.reading import LecturaSensor
    from app.models.location import UbicacionUsuario

class Usuario(Base):
    __tablename__ = "usuarios"
    __table_args__ = {"schema": "agrismart"}

    id_usuario: Mapped[int] = mapped_column(
        Integer, primary_key=True, autoincrement=True, index=True,
        comment="Identificador único del usuario"
    )
    username: Mapped[str] = mapped_column(
        String(50), unique=True, index=True, nullable=False,
        comment="Nombre de usuario único para autenticación"
    )
    hashed_password: Mapped[str] = mapped_column(
        String(255), nullable=False,
        comment="Contraseña hasheada de forma segura con PBKDF2-SHA256"
    )
    nombre_completo: Mapped[Optional[str]] = mapped_column(
        String(100), nullable=True,
        comment="Nombre completo o descriptivo del operador"
    )
    activo: Mapped[bool] = mapped_column(
        Boolean, default=True, nullable=False,
        comment="Estado de la cuenta (true=activa, false=deshabilitada)"
    )
    session_id: Mapped[Optional[str]] = mapped_column(
        String(64), nullable=True, index=True,
        comment="Identificador único de la sesión activa para evitar concurrencia"
    )
    creado_en: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        server_default=func.now(),
        nullable=False,
        comment="Fecha y hora de registro del usuario"
    )
    actualizado_en: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        server_default=func.now(),
        onupdate=lambda: datetime.now(timezone.utc),
        nullable=False,
        comment="Fecha de última actualización"
    )

    # Relaciones
    lecturas: Mapped[List["LecturaSensor"]] = relationship(
        "LecturaSensor",
        back_populates="usuario",
        lazy="selectin"
    )
    ubicaciones: Mapped[List["UbicacionUsuario"]] = relationship(
        "UbicacionUsuario",
        back_populates="usuario",
        cascade="all, delete-orphan",
        lazy="selectin"
    )

    def __repr__(self) -> str:
        return f"<Usuario id={self.id_usuario} username='{self.username}' activo={self.activo}>"
