class HealthRepository:
    def __init__(self, database):
        self._database = database

    def obter_contagens(self) -> dict:
        with self._database.connection() as conexao:
            row = conexao.execute(
                """
                SELECT
                    (SELECT COUNT(*) FROM produtos) AS produtos,
                    (SELECT COUNT(*) FROM usuarios) AS usuarios,
                    (SELECT COUNT(*) FROM pedidos) AS pedidos
                """
            ).fetchone()
        return {
            "produtos": row["produtos"],
            "usuarios": row["usuarios"],
            "pedidos": row["pedidos"],
        }
