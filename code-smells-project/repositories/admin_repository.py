class AdminRepository:
    def __init__(self, database):
        self._database = database

    def resetar_banco(self) -> None:
        with self._database.connection() as conexao:
            cursor = conexao.cursor()
            cursor.execute("DELETE FROM itens_pedido")
            cursor.execute("DELETE FROM pedidos")
            cursor.execute("DELETE FROM produtos")
            cursor.execute("DELETE FROM usuarios")
