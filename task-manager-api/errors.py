"""Exceções de aplicação e tratamento de erros centralizado."""
from flask import jsonify
from werkzeug.exceptions import HTTPException


class AppError(Exception):
    """Erro esperado da aplicação, traduzido para o protocolo HTTP."""

    status_code = 500

    def __init__(self, message):
        super().__init__(message)
        self.message = message


class ValidationError(AppError):
    status_code = 400


class AuthenticationError(AppError):
    status_code = 401


class AuthorizationError(AppError):
    status_code = 403


class NotFoundError(AppError):
    status_code = 404


class ConflictError(AppError):
    status_code = 409


class PersistenceError(AppError):
    status_code = 500


def register_error_handlers(app):
    """Registra os handlers que traduzem exceções para o contrato de erro da API."""

    @app.errorhandler(AppError)
    def handle_app_error(error):
        if error.status_code >= 500:
            cause_name = type(error.__cause__).__name__ if error.__cause__ else type(error).__name__
            app.logger.error('%s (%s)', error.message, cause_name)
        return jsonify({'error': error.message}), error.status_code

    @app.errorhandler(HTTPException)
    def handle_http_error(error):
        return jsonify({'error': error.description}), error.code

    @app.errorhandler(Exception)
    def handle_unexpected_error(error):
        app.logger.exception('Erro inesperado não tratado')
        return jsonify({'error': 'Erro interno'}), 500
