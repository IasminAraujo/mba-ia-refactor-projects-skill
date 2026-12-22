from responses import resposta_sucesso


class RelatorioController:
    def __init__(self, relatorio_service):
        self._relatorio_service = relatorio_service

    def vendas(self):
        return resposta_sucesso(self._relatorio_service.gerar())
