import os
from dataclasses import dataclass


class ConfigurationError(RuntimeError):
    pass


@dataclass(frozen=True)
class Settings:
    secret_key: str
    db_path: str
    host: str
    port: int
    debug: bool
    app_env: str
    seed_admin_email: str | None
    seed_admin_password: str | None


def _obter_obrigatorio(nome: str) -> str:
    valor = os.getenv(nome)
    if valor is None or not valor.strip():
        raise ConfigurationError(
            f"Variável de ambiente obrigatória ausente: {nome}"
        )
    return valor


def _obter_booleano(nome: str, padrao: bool = False) -> bool:
    valor = os.getenv(nome)
    if valor is None:
        return padrao
    return valor.strip().lower() in ("1", "true", "sim", "yes", "on")


def _obter_porta() -> int:
    valor = os.getenv("PORT", "5000")
    try:
        porta = int(valor)
    except ValueError as erro:
        raise ConfigurationError("PORT inválido") from erro
    if porta < 1 or porta > 65535:
        raise ConfigurationError("PORT fora do intervalo permitido")
    return porta


def load_settings() -> Settings:
    secret_key = _obter_obrigatorio("SECRET_KEY")
    db_path = os.getenv("DB_PATH", "loja.db")
    host = os.getenv("HOST", "0.0.0.0")
    port = _obter_porta()
    debug = _obter_booleano("FLASK_DEBUG", False)
    app_env = os.getenv("APP_ENV", "producao")
    seed_admin_email = os.getenv("SEED_ADMIN_EMAIL") or None
    seed_admin_password = os.getenv("SEED_ADMIN_PASSWORD") or None

    if bool(seed_admin_email) != bool(seed_admin_password):
        raise ConfigurationError(
            "SEED_ADMIN_EMAIL e SEED_ADMIN_PASSWORD devem ser definidos juntos"
        )

    return Settings(
        secret_key=secret_key,
        db_path=db_path,
        host=host,
        port=port,
        debug=debug,
        app_env=app_env,
        seed_admin_email=seed_admin_email,
        seed_admin_password=seed_admin_password,
    )
