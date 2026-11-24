from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession
from app.api.deps import get_current_user
from app.core.database import get_db
from app.models.user import Usuario
from app.schemas.user import UserRegister, UserLogin, UserResponse, TokenResponse
from app.services.auth_service import AuthService

router = APIRouter()

@router.post(
    "/register",
    response_model=TokenResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Registrar nuevo usuario",
    description="Crea una nueva cuenta de usuario en el sistema y retorna el token de sesión activo."
)
async def register(
    user_in: UserRegister,
    db: AsyncSession = Depends(get_db)
):
    service = AuthService(db)
    user, token = await service.register(user_in)
    return TokenResponse(
        access_token=token,
        token_type="bearer",
        user=UserResponse.model_validate(user),
        session_id=user.session_id or ""
    )

@router.post(
    "/login",
    response_model=TokenResponse,
    summary="Iniciar sesión",
    description="Autentica las credenciales y activa una sesión única. Si el usuario ya tenía una sesión previa, esta queda invalidada."
)
async def login(
    login_in: UserLogin,
    db: AsyncSession = Depends(get_db)
):
    service = AuthService(db)
    user, token = await service.login(login_in)
    return TokenResponse(
        access_token=token,
        token_type="bearer",
        user=UserResponse.model_validate(user),
        session_id=user.session_id or ""
    )

@router.post(
    "/logout",
    status_code=status.HTTP_200_OK,
    summary="Cerrar sesión",
    description="Invalida la sesión actual del usuario."
)
async def logout(
    current_user: Usuario = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    service = AuthService(db)
    await service.logout(current_user)
    return {"message": "Sesión cerrada correctamente."}

@router.get(
    "/me",
    response_model=UserResponse,
    summary="Consultar usuario en sesión",
    description="Obtiene la información del usuario autenticado actualmente."
)
async def get_me(
    current_user: Usuario = Depends(get_current_user)
):
    return UserResponse.model_validate(current_user)
