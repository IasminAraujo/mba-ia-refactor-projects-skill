from models.usuario import Usuario


class UsuarioRepository:
    def __init__(self, database):
        self._database = database

    def listar(self):
        with self._database.connection() as conexao:
            rows = conexao.execute(
                "SELECT id, nome, email, tipo, criado_em FROM usuarios ORDER BY id"
            ).fetchall()
        return [Usuario.from_row(row) for row in rows]

    def buscar_por_id(self, usuario_id: int):
        with self._database.connection() as conexao:
            row = conexao.execute(
                "SELECT id, nome, email, tipo, criado_em FROM usuarios WHERE id = ?",
                (usuario_id,),
            ).fetchone()
        return Usuario.from_row(row) if row else None

    def buscar_por_email_para_auth(self, email: str):
        with self._database.connection() as conexao:
            row = conexao.execute(
                "SELECT id, nome, email, senha, tipo FROM usuarios WHERE email = ?",
                (email,),
            ).fetchone()
        return dict(row) if row else None

    def existe_por_email(self, email: str) -> bool:
        with self._database.connection() as conexao:
            row = conexao.execute(
                "SELECT 1 FROM usuarios WHERE email = ?",
                (email,),
            ).fetchone()
        return row is not None

    def criar(self, nome, email, senha_hash, tipo="cliente") -> int:
        with self._database.connection() as conexao:
            cursor = conexao.execute(
                "INSERT INTO usuarios (nome, email, senha, tipo) VALUES (?, ?, ?, ?)",
                (nome, email, senha_hash, tipo),
            )
            return cursor.lastrowid

    def atualizar_senha(self, usuario_id: int, senha_hash: str) -> bool:
        with self._database.connection() as conexao:
            cursor = conexao.execute(
                "UPDATE usuarios SET senha = ? WHERE id = ?",
                (senha_hash, usuario_id),
            )
            return cursor.rowcount > 0
