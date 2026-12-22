from dataclasses import dataclass

from errors import ValidationError

from .constants import (
    CATEGORIA_PADRAO,
    CATEGORIAS_VALIDAS,
    ESTOQUE_MINIMO,
    NOME_PRODUTO_MAXIMO,
    NOME_PRODUTO_MINIMO,
    PRECO_MINIMO,
)


@dataclass(frozen=True)
class Produto:
    id: int
    nome: str
    descricao: str
    preco: float
    estoque: int
    categoria: str
    ativo: int
    criado_em: str

    @classmethod
    def from_row(cls, row) -> "Produto":
        return cls(
            id=row["id"],
            nome=row["nome"],
            descricao=row["descricao"],
            preco=row["preco"],
            estoque=row["estoque"],
            categoria=row["categoria"],
            ativo=row["ativo"],
            criado_em=row["criado_em"],
        )

    def to_dict(self) -> dict:
        return {
            "id": self.id,
            "nome": self.nome,
            "descricao": self.descricao,
            "preco": self.preco,
            "estoque": self.estoque,
            "categoria": self.categoria,
            "ativo": self.ativo,
            "criado_em": self.criado_em,
        }


def _numero(valor) -> bool:
    return isinstance(valor, (int, float)) and not isinstance(valor, bool)


def validar_dados_produto(dados) -> dict:
    if not dados or not isinstance(dados, dict):
        raise ValidationError("Dados inválidos")

    for campo, mensagem in (
        ("nome", "Nome é obrigatório"),
        ("preco", "Preço é obrigatório"),
        ("estoque", "Estoque é obrigatório"),
    ):
        if campo not in dados:
            raise ValidationError(mensagem)

    nome = dados["nome"]
    descricao = dados.get("descricao", "")
    preco = dados["preco"]
    estoque = dados["estoque"]
    categoria = dados.get("categoria", CATEGORIA_PADRAO)

    if not isinstance(nome, str):
        raise ValidationError("Nome inválido")
    if not isinstance(descricao, str):
        raise ValidationError("Descrição inválida")
    if not isinstance(categoria, str):
        raise ValidationError("Categoria inválida. Válidas: " + str(list(CATEGORIAS_VALIDAS)))
    if not _numero(preco):
        raise ValidationError("Preço inválido")
    if not isinstance(estoque, int) or isinstance(estoque, bool):
        raise ValidationError("Estoque inválido")

    if preco < PRECO_MINIMO:
        raise ValidationError("Preço não pode ser negativo")
    if estoque < ESTOQUE_MINIMO:
        raise ValidationError("Estoque não pode ser negativo")
    if len(nome) < NOME_PRODUTO_MINIMO:
        raise ValidationError("Nome muito curto")
    if len(nome) > NOME_PRODUTO_MAXIMO:
        raise ValidationError("Nome muito longo")
    if categoria not in CATEGORIAS_VALIDAS:
        raise ValidationError("Categoria inválida. Válidas: " + str(list(CATEGORIAS_VALIDAS)))

    return {
        "nome": nome,
        "descricao": descricao,
        "preco": preco,
        "estoque": estoque,
        "categoria": categoria,
    }


def validar_filtros_busca(termo, categoria, preco_min, preco_max) -> tuple:
    def converter_preco(valor, rotulo):
        if valor is None or valor == "":
            return None
        try:
            return float(valor)
        except (TypeError, ValueError) as erro:
            raise ValidationError(f"{rotulo} inválido") from erro

    return (
        termo or "",
        categoria or None,
        converter_preco(preco_min, "Preço mínimo"),
        converter_preco(preco_max, "Preço máximo"),
    )
