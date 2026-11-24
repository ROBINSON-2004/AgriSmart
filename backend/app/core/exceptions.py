from typing import Any, Optional
from fastapi import HTTPException, status

class AgriSmartException(HTTPException):
    def __init__(
        self,
        status_code: int,
        detail: str,
        error_code: str = "GENERIC_ERROR",
        extra: Optional[Any] = None
    ):
        super().__init__(status_code=status_code, detail=detail)
        self.error_code = error_code
        self.extra = extra

class NodeNotFoundException(AgriSmartException):
    def __init__(self, identifier: Any):
        super().__init__(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Nodo no encontrado con el identificador: {identifier}",
            error_code="NODE_NOT_FOUND"
        )

class NodeInactiveException(AgriSmartException):
    def __init__(self, dev_eui: str):
        super().__init__(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"El nodo con DevEUI {dev_eui} se encuentra inactivo y no puede registrar mediciones.",
            error_code="NODE_INACTIVE"
        )

class DuplicateReadingException(AgriSmartException):
    def __init__(self, detail: str = "Lectura duplicada detectada."):
        super().__init__(
            status_code=status.HTTP_409_CONFLICT,
            detail=detail,
            error_code="DUPLICATE_READING"
        )

class InvalidGatewayPayloadException(AgriSmartException):
    def __init__(self, detail: str = "Estructura de carga útil del gateway no válida."):
        super().__init__(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail=detail,
            error_code="INVALID_PAYLOAD"
        )

class UnauthorizedGatewayException(AgriSmartException):
    def __init__(self, detail: str = "Token de autenticación de gateway inválido o ausente."):
        super().__init__(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=detail,
            error_code="UNAUTHORIZED_GATEWAY"
        )
