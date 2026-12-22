from flask import jsonify, request

from serializers import serialize_user
from validators import validate_login


class AuthController:
    """Adapta requisições de autenticação ao AuthService."""

    def __init__(self, auth_service):
        self._auth = auth_service

    def login(self):
        payload = validate_login(request.get_json())
        user, token = self._auth.login(payload['email'], payload['password'])
        return jsonify({
            'message': 'Login realizado com sucesso',
            'user': serialize_user(user),
            'token': token,
        }), 200
