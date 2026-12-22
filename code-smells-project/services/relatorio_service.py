from models.constants import (
    LIMITE_DESCONTO_ALTO,
    LIMITE_DESCONTO_BAIXO,
    LIMITE_DESCONTO_MEDIO,
    TAXA_DESCONTO_ALTO,
    TAXA_DESCONTO_BAIXO,
    TAXA_DESCONTO_MEDIO,
)


class RelatorioService:
    def __init__(self, relatorio_repository):
        self._relatorio_repository = relatorio_repository

    def gerar(self) -> dict:
        estatisticas = self._relatorio_repository.obter_estatisticas()
        total_pedidos = estatisticas["total_pedidos"]
        faturamento = estatisticas["faturamento"] or 0
        desconto = self._calcular_desconto(faturamento)

        return {
            "total_pedidos": total_pedidos,
            "faturamento_bruto": round(faturamento, 2),
            "desconto_aplicavel": round(desconto, 2),
            "faturamento_liquido": round(faturamento - desconto, 2),
            "pedidos_pendentes": estatisticas["pendentes"],
            "pedidos_aprovados": estatisticas["aprovados"],
            "pedidos_cancelados": estatisticas["cancelados"],
            "ticket_medio": (
                round(faturamento / total_pedidos, 2)
                if total_pedidos > 0
                else 0
            ),
        }

    @staticmethod
    def _calcular_desconto(faturamento: float) -> float:
        if faturamento > LIMITE_DESCONTO_ALTO:
            return faturamento * TAXA_DESCONTO_ALTO
        if faturamento > LIMITE_DESCONTO_MEDIO:
            return faturamento * TAXA_DESCONTO_MEDIO
        if faturamento > LIMITE_DESCONTO_BAIXO:
            return faturamento * TAXA_DESCONTO_BAIXO
        return 0
