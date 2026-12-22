from models.constants import STATUS_PEDIDO_PADRAO
from models.pedido import ItemPedido, Pedido

CONSULTA_BASE_PEDIDOS = """
    SELECT
        p.id AS pedido_id,
        p.usuario_id,
        p.status,
        p.total,
        p.criado_em,
        i.produto_id,
        i.quantidade,
        i.preco_unitario,
        pr.nome AS produto_nome
    FROM pedidos p
    LEFT JOIN itens_pedido i ON i.pedido_id = p.id
    LEFT JOIN produtos pr ON pr.id = i.produto_id
"""


def _montar_pedidos(rows) -> list[Pedido]:
    pedidos = {}
    ordem = []
    for row in rows:
        pedido_id = row["pedido_id"]
        if pedido_id not in pedidos:
            pedidos[pedido_id] = {
                "id": pedido_id,
                "usuario_id": row["usuario_id"],
                "status": row["status"],
                "total": row["total"],
                "criado_em": row["criado_em"],
                "itens": [],
            }
            ordem.append(pedido_id)

        if row["produto_id"] is not None:
            pedidos[pedido_id]["itens"].append(ItemPedido(
                produto_id=row["produto_id"],
                produto_nome=row["produto_nome"] or "Desconhecido",
                quantidade=row["quantidade"],
                preco_unitario=row["preco_unitario"],
            ))

    return [
        Pedido(
            id=pedidos[pedido_id]["id"],
            usuario_id=pedidos[pedido_id]["usuario_id"],
            status=pedidos[pedido_id]["status"],
            total=pedidos[pedido_id]["total"],
            criado_em=pedidos[pedido_id]["criado_em"],
            itens=tuple(pedidos[pedido_id]["itens"]),
        )
        for pedido_id in ordem
    ]


class PedidoRepository:
    def __init__(self, database):
        self._database = database

    def listar_por_usuario(self, usuario_id: int) -> list[Pedido]:
        with self._database.connection() as conexao:
            rows = conexao.execute(
                CONSULTA_BASE_PEDIDOS
                + " WHERE p.usuario_id = ? ORDER BY p.id, i.id",
                (usuario_id,),
            ).fetchall()
        return _montar_pedidos(rows)

    def listar_todos(self) -> list[Pedido]:
        with self._database.connection() as conexao:
            rows = conexao.execute(
                CONSULTA_BASE_PEDIDOS + " ORDER BY p.id, i.id"
            ).fetchall()
        return _montar_pedidos(rows)

    def existe(self, pedido_id: int) -> bool:
        with self._database.connection() as conexao:
            row = conexao.execute(
                "SELECT 1 FROM pedidos WHERE id = ?",
                (pedido_id,),
            ).fetchone()
        return row is not None

    def criar(self, usuario_id, total, itens, atualizacoes_estoque) -> int:
        with self._database.connection() as conexao:
            cursor = conexao.cursor()
            cursor.execute(
                "INSERT INTO pedidos (usuario_id, status, total) VALUES (?, ?, ?)",
                (usuario_id, STATUS_PEDIDO_PADRAO, total),
            )
            pedido_id = cursor.lastrowid

            cursor.executemany(
                "INSERT INTO itens_pedido "
                "(pedido_id, produto_id, quantidade, preco_unitario) "
                "VALUES (?, ?, ?, ?)",
                [
                    (
                        pedido_id,
                        item["produto_id"],
                        item["quantidade"],
                        item["preco_unitario"],
                    )
                    for item in itens
                ],
            )
            cursor.executemany(
                "UPDATE produtos SET estoque = estoque - ? WHERE id = ?",
                [
                    (quantidade, produto_id)
                    for produto_id, quantidade in atualizacoes_estoque
                ],
            )
            return pedido_id

    def atualizar_status(self, pedido_id: int, status: str) -> bool:
        with self._database.connection() as conexao:
            cursor = conexao.execute(
                "UPDATE pedidos SET status = ? WHERE id = ?",
                (status, pedido_id),
            )
            return cursor.rowcount > 0
