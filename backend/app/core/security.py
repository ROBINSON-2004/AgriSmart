import base64
import hashlib
import hmac
import json
import secrets
import time
from typing import Optional
from fastapi import Security, Header, Query
from fastapi.security import APIKeyHeader
from app.core.config import settings
from app.core.exceptions import UnauthorizedGatewayException

api_key_header = APIKeyHeader(name="X-Gateway-Token", auto_error=False)

def hash_password(password: str) -> str:
    """
    Hashea la contraseña usando PBKDF2-HMAC-SHA256 con salt criptográfico de 16 bytes.
    Compatible de manera nativa sin requerir librerías externas en entornos aislados.
    """
    salt = secrets.token_hex(16)
    key = hashlib.pbkdf2_hmac(
        'sha256',
        password.encode('utf-8'),
        salt.encode('utf-8'),
        100000
    )
    return f"pbkdf2_sha256$100000${salt}${key.hex()}"

def verify_password(plain_password: str, hashed_password: str) -> bool:
    """
    Verifica una contraseña en texto plano contra el hash PBKDF2 almacenado con tiempo constante.
    """
    try:
        parts = hashed_password.split('$')
        if len(parts) != 4 or parts[0] != "pbkdf2_sha256":
            return False
        iterations = int(parts[1])
        salt = parts[2]
        expected_key = parts[3]
        new_key = hashlib.pbkdf2_hmac(
            'sha256',
            plain_password.encode('utf-8'),
            salt.encode('utf-8'),
            iterations
        )
        return hmac.compare_digest(new_key.hex(), expected_key)
    except Exception:
        return False

def create_access_token(data: dict, expires_delta_seconds: Optional[int] = None) -> str:
    """
    Crea un token JWT con firma HMAC-SHA256 estándar (HS256).
    """
    payload = data.copy()
    now = int(time.time())
    if expires_delta_seconds is None:
        expires_delta_seconds = settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60
    payload["iat"] = now
    payload["exp"] = now + expires_delta_seconds

    header = {"alg": "HS256", "typ": "JWT"}
    header_b64 = base64.urlsafe_b64encode(json.dumps(header).encode()).decode().rstrip('=')
    payload_b64 = base64.urlsafe_b64encode(json.dumps(payload, separators=(',', ':')).encode()).decode().rstrip('=')

    msg = f"{header_b64}.{payload_b64}".encode()
    signature = hmac.new(settings.SECRET_KEY.encode('utf-8'), msg, hashlib.sha256).digest()
    sig_b64 = base64.urlsafe_b64encode(signature).decode().rstrip('=')

    return f"{header_b64}.{payload_b64}.{sig_b64}"

def decode_access_token(token: str) -> Optional[dict]:
    """
    Decodifica y verifica la firma y expiración de un token JWT HS256.
    """
    try:
        parts = token.strip().split('.')
        if len(parts) != 3:
            return None
        header_b64, payload_b64, sig_b64 = parts

        msg = f"{header_b64}.{payload_b64}".encode()
        expected_sig = hmac.new(settings.SECRET_KEY.encode('utf-8'), msg, hashlib.sha256).digest()

        # Restaurar padding base64 de firma
        sig_rem = len(sig_b64) % 4
        padded_sig = sig_b64 + ('=' * (4 - sig_rem) if sig_rem else '')
        provided_sig = base64.urlsafe_b64decode(padded_sig)

        if not hmac.compare_digest(expected_sig, provided_sig):
            return None

        # Restaurar padding base64 de payload
        pay_rem = len(payload_b64) % 4
        padded_pay = payload_b64 + ('=' * (4 - pay_rem) if pay_rem else '')
        payload = json.loads(base64.urlsafe_b64decode(padded_pay).decode('utf-8'))

        if "exp" in payload and time.time() > payload["exp"]:
            return None

        return payload
    except Exception:
        return None

async def verify_gateway_auth(
    x_gateway_token: Optional[str] = Security(api_key_header),
    authorization: Optional[str] = Header(None),
    token: Optional[str] = Query(None)
) -> bool:
    """
    Verifica la autenticación del webhook emitido por el Gateway LoRaWAN RAK7240CV2.
    """
    if not settings.REQUIRE_WEBHOOK_AUTH:
        return True

    provided_token = None

    if x_gateway_token:
        provided_token = x_gateway_token
    elif authorization and authorization.startswith("Bearer "):
        provided_token = authorization.split(" ")[1]
    elif token:
        provided_token = token

    if not provided_token or provided_token != settings.GATEWAY_WEBHOOK_TOKEN:
        raise UnauthorizedGatewayException()

    return True
