from dataclasses import dataclass

from errors import ValidationError


@dataclass(frozen=True)
class Usuario:
    id: int
    nome: str
    email: str
    tipo: str
    criado_em: str | None = None

    @classmethod
    def from_row(cls, row) -> "Usuario":
        return cls(
            id=row["id"],
            nome=row["nome"],
            email=row["email"],
            tipo=row["tipo"],
            criado_em=row["criado_em"] if "criado_em" in row.keys() else None,
        )

    def to_dict(self, incluir_criado_em: bool = True) -> dict:
        dados = {
            "id": self.id,
            "nome": self.nome,
            "email": self.email,
            "tipo": self.tipo,
        }
        if incluir_criado_em and self.criado_em is not None:
            dados["criado_em"] = self.criado_em
        return dados


def _campo_texto_obrigatorio(valor) -> bool:
    return isinstance(valor, str) and bool(valor.strip())


def validar_dados_usuario(dados) -> tuple:
    if not dados or not isinstance(dados, dict):
        raise ValidationError("Dados inválidos")

    nome = dados.get("nome", "")
    email = dados.get("email", "")
    senha = dados.get("senha", "")

    if (
        not _campo_texto_obrigatorio(nome)
        or not _campo_texto_obrigatorio(email)
        or not _campo_texto_obrigatorio(senha)
    ):
        raise ValidationError("Nome, email e senha são obrigatórios")

    return nome, email, senha


def validar_login(dados) -> tuple:
    if not dados or not isinstance(dados, dict):
        raise ValidationError("Email e senha são obrigatórios")

    email = dados.get("email", "")
    senha = dados.get("senha", "")

    if not _campo_texto_obrigatorio(email) or not _campo_texto_obrigatorio(senha):
        raise ValidationError("Email e senha são obrigatórios")

    return email, senha
