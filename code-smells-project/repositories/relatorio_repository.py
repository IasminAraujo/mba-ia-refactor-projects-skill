from models.constants import (
    STATUS_APROVADO,
    STATUS_CANCELADO,
    STATUS_PENDENTE,
)


class RelatorioRepository:
    def __init__(self, database):
        self._database = database

    def obter_estatisticas(self) -> dict:
        with self._database.connection() as conexao:
            row = conexao.execute(
                """
                SELECT
                    COUNT(*) AS total_pedidos,
                    COALESCE(SUM(total), 0) AS faturamento,
                    COALESCE(SUM(CASE WHEN status = ? THEN 1 ELSE 0 END), 0) AS pendentes,
                    COALESCE(SUM(CASE WHEN status = ? THEN 1 ELSE 0 END), 0) AS aprovados,
                    COALESCE(SUM(CASE WHEN status = ? THEN 1 ELSE 0 END), 0) AS cancelados
                FROM pedidos
                """,
                (STATUS_PENDENTE, STATUS_APROVADO, STATUS_CANCELADO),
            ).fetchone()
        return {
            "total_pedidos": row["total_pedidos"],
            "faturamento": row["faturamento"],
            "pendentes": row["pendentes"],
            "aprovados": row["aprovados"],
            "cancelados": row["cancelados"],
        }
