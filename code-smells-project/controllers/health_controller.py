from responses import resposta_sucesso


class HealthController:
    def __init__(self, health_service):
        self._health_service = health_service

    def verificar(self):
        return resposta_sucesso(self._health_service.verificar())
