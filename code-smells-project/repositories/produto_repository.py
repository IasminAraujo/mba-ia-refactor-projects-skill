from models.produto import Produto

CAMPOS_PRODUTO = (
    "id, nome, descricao, preco, estoque, categoria, ativo, criado_em"
)


class ProdutoRepository:
    def __init__(self, database):
        self._database = database

    def listar(self):
        with self._database.connection() as conexao:
            rows = conexao.execute(
                f"SELECT {CAMPOS_PRODUTO} FROM produtos ORDER BY id"
            ).fetchall()
        return [Produto.from_row(row) for row in rows]

    def buscar_por_id(self, produto_id: int):
        with self._database.connection() as conexao:
            row = conexao.execute(
                f"SELECT {CAMPOS_PRODUTO} FROM produtos WHERE id = ?",
                (produto_id,),
            ).fetchone()
        return Produto.from_row(row) if row else None

    def buscar_por_ids(self, ids: list[int]) -> dict:
        if not ids:
            return {}
        marcadores = ", ".join("?" for _ in ids)
        with self._database.connection() as conexao:
            rows = conexao.execute(
                f"SELECT {CAMPOS_PRODUTO} FROM produtos WHERE id IN ({marcadores})",
                tuple(ids),
            ).fetchall()
        return {row["id"]: Produto.from_row(row) for row in rows}

    def criar(self, nome, descricao, preco, estoque, categoria) -> int:
        with self._database.connection() as conexao:
            cursor = conexao.execute(
                "INSERT INTO produtos (nome, descricao, preco, estoque, categoria) "
                "VALUES (?, ?, ?, ?, ?)",
                (nome, descricao, preco, estoque, categoria),
            )
            return cursor.lastrowid

    def atualizar(self, produto_id, nome, descricao, preco, estoque, categoria) -> bool:
        with self._database.connection() as conexao:
            cursor = conexao.execute(
                "UPDATE produtos SET nome = ?, descricao = ?, preco = ?, "
                "estoque = ?, categoria = ? WHERE id = ?",
                (nome, descricao, preco, estoque, categoria, produto_id),
            )
            return cursor.rowcount > 0

    def deletar(self, produto_id: int) -> bool:
        with self._database.connection() as conexao:
            cursor = conexao.execute(
                "DELETE FROM produtos WHERE id = ?",
                (produto_id,),
            )
            return cursor.rowcount > 0

    def buscar(self, termo, categoria, preco_min, preco_max):
        query = f"SELECT {CAMPOS_PRODUTO} FROM produtos WHERE 1 = 1"
        parametros = []

        if termo:
            query += " AND (nome LIKE ? OR descricao LIKE ?)"
            parametros.extend([f"%{termo}%", f"%{termo}%"])
        if categoria:
            query += " AND categoria = ?"
            parametros.append(categoria)
        if preco_min is not None:
            query += " AND preco >= ?"
            parametros.append(preco_min)
        if preco_max is not None:
            query += " AND preco <= ?"
            parametros.append(preco_max)

        with self._database.connection() as conexao:
            rows = conexao.execute(query, tuple(parametros)).fetchall()
        return [Produto.from_row(row) for row in rows]
