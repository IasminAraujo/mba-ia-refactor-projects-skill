from functools import wraps

from flask import session

from errors import AuthenticationError, AuthorizationError


def usuario_atual() -> dict:
    return {
        "id": session.get("usuario_id"),
        "tipo": session.get("usuario_tipo"),
    }


def login_required(funcao):
    @wraps(funcao)
    def decorada(*args, **kwargs):
        if session.get("usuario_id") is None:
            raise AuthenticationError("Autenticação obrigatória")
        return funcao(*args, **kwargs)

    return decorada


def admin_required(funcao):
    @wraps(funcao)
    def decorada(*args, **kwargs):
        if session.get("usuario_id") is None:
            raise AuthenticationError("Autenticação obrigatória")
        if session.get("usuario_tipo") != "admin":
            raise AuthorizationError("Acesso negado")
        return funcao(*args, **kwargs)

    return decorada
