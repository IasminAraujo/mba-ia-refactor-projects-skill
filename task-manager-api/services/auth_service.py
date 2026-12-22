from itsdangerous import BadSignature, SignatureExpired, URLSafeTimedSerializer

from constants import AUTH_TOKEN_SALT
from errors import AuthenticationError, AuthorizationError


class AuthService:
    """Autenticação e emissão/validação de tokens de sessão assinados."""

    def __init__(self, user_repository, secret_key, token_max_age_seconds):
        self._users = user_repository
        self._serializer = URLSafeTimedSerializer(secret_key, salt=AUTH_TOKEN_SALT)
        self._token_max_age_seconds = token_max_age_seconds

    def login(self, email, password):
        user = self._users.get_by_email(email)
        if not user or not user.check_password(password):
            raise AuthenticationError('Credenciais inválidas')
        if not user.active:
            raise AuthorizationError('Usuário inativo')
        return user, self._serializer.dumps({'user_id': user.id})

    def authenticate(self, token):
        try:
            payload = self._serializer.loads(token, max_age=self._token_max_age_seconds)
        except SignatureExpired as error:
            raise AuthenticationError('Token expirado') from error
        except BadSignature as error:
            raise AuthenticationError('Token inválido') from error

        user = self._users.get_by_id(payload.get('user_id'))
        if not user or not user.active:
            raise AuthenticationError('Autenticação necessária')
        return user
