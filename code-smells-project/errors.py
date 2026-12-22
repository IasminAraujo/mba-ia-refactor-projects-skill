import logging

from werkzeug.exceptions import HTTPException

from responses import resposta_erro

logger = logging.getLogger(__name__)

MENSAGENS_HTTP = {
    400: "Requisição inválida",
    401: "Autenticação obrigatória",
    403: "Acesso negado",
    404: "Recurso não encontrado",
    405: "Método não permitido",
}


class AppError(Exception):
    status_code = 500

    def __init__(self, mensagem: str):
        super().__init__(mensagem)
        self.mensagem = mensagem


class ValidationError(AppError):
    status_code = 400


class AuthenticationError(AppError):
    status_code = 401


class AuthorizationError(AppError):
    status_code = 403


class NotFoundError(AppError):
    status_code = 404


def register_error_handlers(app) -> None:
    @app.errorhandler(AppError)
    def tratar_erro_aplicacao(erro: AppError):
        if erro.status_code >= 500:
            logger.error("Erro de aplicação: %s", erro.mensagem)
        return resposta_erro(erro.mensagem, erro.status_code)

    @app.errorhandler(HTTPException)
    def tratar_erro_http(erro: HTTPException):
        código = erro.code or 500
        mensagem = MENSAGENS_HTTP.get(código, erro.description or "Erro na requisição")
        return resposta_erro(mensagem, código)

    @app.errorhandler(Exception)
    def tratar_erro_inesperado(erro: Exception):
        logger.exception("Erro interno não tratado")
        return resposta_erro("Erro interno do servidor", 500)
