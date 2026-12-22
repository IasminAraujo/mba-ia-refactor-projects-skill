from errors import ValidationError
from responses import resposta_sucesso


class AdminController:
    def __init__(self, admin_service):
        self._admin_service = admin_service

    def resetar_banco(self):
        self._admin_service.resetar_banco()
        return resposta_sucesso(None, mensagem="Banco de dados resetado")

    def executar_query(self):
        raise ValidationError("Execução de SQL arbitrário não é permitida")
