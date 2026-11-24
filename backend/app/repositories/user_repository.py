import uuid
from typing import Optional
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from app.models.user import Usuario
from app.core.security import hash_password, verify_password

class UserRepository:
    def __init__(self, db: AsyncSession):
        self.db = db

    async def get_by_username(self, username: str) -> Optional[Usuario]:
        query = select(Usuario).where(Usuario.username == username)
        result = await self.db.execute(query)
        return result.scalar_one_or_none()

    async def get_by_id(self, user_id: int) -> Optional[Usuario]:
        query = select(Usuario).where(Usuario.id_usuario == user_id)
        result = await self.db.execute(query)
        return result.scalar_one_or_none()

    async def create_user(self, username: str, password: str, nombre_completo: Optional[str] = None) -> Usuario:
        hashed = hash_password(password)
        new_session_id = uuid.uuid4().hex
        user = Usuario(
            username=username.strip().lower(),
            hashed_password=hashed,
            nombre_completo=nombre_completo.strip() if nombre_completo else None,
            session_id=new_session_id,
            activo=True
        )
        self.db.add(user)
        await self.db.commit()
        await self.db.refresh(user)
        return user

    async def update_session_id(self, user: Usuario, session_id: Optional[str]) -> Usuario:
        user.session_id = session_id
        await self.db.commit()
        await self.db.refresh(user)
        return user
