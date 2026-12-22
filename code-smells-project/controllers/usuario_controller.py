from flask import session

from errors import AuthenticationError
from responses import STATUS_CRIADO, resposta_sucesso


class UsuarioController:
    def __init__(self, usuario_service):
        self._usuario_service = usuario_service

    def listar(self):
        return resposta_sucesso(self._usuario_service.listar())

    def buscar_por_id(self, usuario_id: int):
        return resposta_sucesso(self._usuario_service.buscar_por_id(usuario_id))

    def criar(self, dados):
        usuario_id = self._usuario_service.criar(dados)
        return resposta_sucesso({"id": usuario_id}, status=STATUS_CRIADO)

    def login(self, dados):
        usuario = self._usuario_service.autenticar(dados)
        if usuario is None:
            raise AuthenticationError("Email ou senha inválidos")

        session.clear()
        session["usuario_id"] = usuario["id"]
        session["usuario_tipo"] = usuario["tipo"]
        return resposta_sucesso(usuario, mensagem="Login OK")
