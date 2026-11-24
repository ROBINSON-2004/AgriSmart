import uuid
from typing import Tuple
from fastapi import HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from app.models.user import Usuario
from app.repositories.user_repository import UserRepository
from app.schemas.user import UserRegister, UserLogin
from app.core.security import verify_password, create_access_token

class AuthService:
    def __init__(self, db: AsyncSession):
        self.db = db
        self.repo = UserRepository(db)

    async def register(self, user_in: UserRegister) -> Tuple[Usuario, str]:
        username_clean = user_in.username.strip().lower()
        existing = await self.repo.get_by_username(username_clean)
        if existing:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="El nombre de usuario ya se encuentra registrado."
            )

        user = await self.repo.create_user(
            username=username_clean,
            password=user_in.password,
            nombre_completo=user_in.nombre_completo
        )

        token = create_access_token({
            "sub": user.username,
            "user_id": user.id_usuario,
            "session_id": user.session_id
        })
        return user, token

    async def login(self, login_in: UserLogin) -> Tuple[Usuario, str]:
        username_clean = login_in.username.strip().lower()
        user = await self.repo.get_by_username(username_clean)
        if not user or not verify_password(login_in.password, user.hashed_password):
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Credenciales incorrectas: verifique su usuario y contraseña."
            )

        if not user.activo:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="La cuenta de usuario está desactivada."
            )

        # Control estricto de concurrencia:
        # Generar un nuevo session_id invalida cualquier token previo emitido para esta cuenta
        new_session_id = uuid.uuid4().hex
        user = await self.repo.update_session_id(user, new_session_id)

        token = create_access_token({
            "sub": user.username,
            "user_id": user.id_usuario,
            "session_id": new_session_id
        })
        return user, token

    async def logout(self, user: Usuario) -> None:
        await self.repo.update_session_id(user, None)
