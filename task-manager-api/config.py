"""Configuração centralizada da aplicação.

Todos os parâmetros sensíveis são lidos de variáveis de ambiente (ou de um
arquivo .env local não versionado). Valores padrão existem apenas para
parâmetros não sensíveis usados em desenvolvimento.
"""
import os

from dotenv import load_dotenv

from constants import DEFAULT_PASSWORD_HASH_METHOD

load_dotenv()

DEFAULT_DATABASE_URL = 'sqlite:///tasks.db'
DEFAULT_TOKEN_MAX_AGE_SECONDS = 86400
DEFAULT_CORS_ORIGINS = '*'
DEFAULT_HOST = '0.0.0.0'
DEFAULT_PORT = 5000


class Config:
    SQLALCHEMY_TRACK_MODIFICATIONS = False

    def __init__(self, env=None):
        environment = env if env is not None else os.environ

        secret_key = environment.get('SECRET_KEY')
        if not secret_key:
            raise RuntimeError(
                'A variável de ambiente SECRET_KEY é obrigatória para iniciar a aplicação.'
            )

        self.SECRET_KEY = secret_key
        self.SQLALCHEMY_DATABASE_URI = environment.get('DATABASE_URL', DEFAULT_DATABASE_URL)
        self.PASSWORD_HASH_METHOD = environment.get('PASSWORD_HASH_METHOD', DEFAULT_PASSWORD_HASH_METHOD)
        self.TOKEN_MAX_AGE_SECONDS = int(
            environment.get('TOKEN_MAX_AGE_SECONDS', str(DEFAULT_TOKEN_MAX_AGE_SECONDS))
        )
        self.CORS_ORIGINS = environment.get('CORS_ORIGINS', DEFAULT_CORS_ORIGINS)
        self.HOST = environment.get('HOST', DEFAULT_HOST)
        self.PORT = int(environment.get('PORT', str(DEFAULT_PORT)))
        self.DEBUG = environment.get('DEBUG', 'false').strip().lower() in ('1', 'true', 'yes')
