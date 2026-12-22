from models.constants import APP_VERSION


class HealthService:
    def __init__(self, health_repository, settings):
        self._health_repository = health_repository
        self._settings = settings

    def verificar(self) -> dict:
        contagens = self._health_repository.obter_contagens()
        return {
            "status": "ok",
            "database": "connected",
            "counts": contagens,
            "versao": APP_VERSION,
            "ambiente": self._settings.app_env,
        }
