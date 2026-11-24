from datetime import datetime
from typing import Optional
from pydantic import BaseModel, Field

class UserRegister(BaseModel):
    username: str = Field(..., min_length=3, max_length=50, description="Nombre de usuario único")
    password: str = Field(..., min_length=6, max_length=100, description="Contraseña de acceso")
    nombre_completo: Optional[str] = Field(None, max_length=100, description="Nombre completo del operador")

class UserLogin(BaseModel):
    username: str = Field(..., description="Nombre de usuario")
    password: str = Field(..., description="Contraseña de acceso")

class UserResponse(BaseModel):
    id_usuario: int
    username: str
    nombre_completo: Optional[str] = None
    activo: bool
    creado_en: datetime

    class Config:
        from_attributes = True

class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: UserResponse
    session_id: str
