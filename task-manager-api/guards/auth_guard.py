from functools import wraps

from flask import request

from constants import AUTHORIZATION_HEADER, BEARER_PREFIX
from errors import AuthenticationError, AuthorizationError


class AuthGuard:
    """Guarda de autenticação e autorização aplicada no servidor."""

    def __init__(self, auth_service):
        self._auth_service = auth_service

    def require_auth(self, *allowed_roles, allow_self=False):
        """Exige token válido e, opcionalmente, papel autorizado ou acesso ao próprio recurso."""

        def decorator(view):
            @wraps(view)
            def wrapped(*args, **kwargs):
                user = self._authenticate()
                authorized = not allowed_roles or user.role in allowed_roles
                if not authorized and allow_self:
                    authorized = self._is_self(user, kwargs)
                if not authorized:
                    raise AuthorizationError('Acesso negado')
                return view(*args, **kwargs)

            return wrapped

        return decorator

    def _authenticate(self):
        header = request.headers.get(AUTHORIZATION_HEADER, '')
        if not header.startswith(BEARER_PREFIX):
            raise AuthenticationError('Autenticação necessária')
        token = header[len(BEARER_PREFIX):].strip()
        if not token:
            raise AuthenticationError('Autenticação necessária')
        return self._auth_service.authenticate(token)

    @staticmethod
    def _is_self(user, kwargs):
        target_user_id = kwargs.get('user_id')
        return target_user_id is not None and target_user_id == user.id
