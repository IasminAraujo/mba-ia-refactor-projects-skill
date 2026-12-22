from dataclasses import dataclass

from errors import ValidationError

from .constants import STATUS_PEDIDO_VALIDOS


@dataclass(frozen=True)
class ItemPedido:
    produto_id: int
    produto_nome: str
    quantidade: int
    preco_unitario: float

    def to_dict(self) -> dict:
        return {
            "produto_id": self.produto_id,
            "produto_nome": self.produto_nome,
            "quantidade": self.quantidade,
            "preco_unitario": self.preco_unitario,
        }


@dataclass(frozen=True)
class Pedido:
    id: int
    usuario_id: int
    status: str
    total: float
    criado_em: str
    itens: tuple[ItemPedido, ...]

    def to_dict(self) -> dict:
        return {
            "id": self.id,
            "usuario_id": self.usuario_id,
            "status": self.status,
            "total": self.total,
            "criado_em": self.criado_em,
            "itens": [item.to_dict() for item in self.itens],
        }


def validar_dados_pedido(dados) -> tuple:
    if not dados or not isinstance(dados, dict):
        raise ValidationError("Dados inválidos")

    usuario_id = dados.get("usuario_id")
    itens = dados.get("itens", [])

    if usuario_id is None or usuario_id == "":
        raise ValidationError("Usuario ID é obrigatório")
    if not isinstance(usuario_id, int) or isinstance(usuario_id, bool) or usuario_id <= 0:
        raise ValidationError("Usuario ID inválido")
    if not isinstance(itens, list) or len(itens) == 0:
        raise ValidationError("Pedido deve ter pelo menos 1 item")

    itens_validos = []
    for item in itens:
        if not isinstance(item, dict):
            raise ValidationError("Item inválido")
        produto_id = item.get("produto_id")
        quantidade = item.get("quantidade")
        if not isinstance(produto_id, int) or isinstance(produto_id, bool) or produto_id <= 0:
            raise ValidationError("Produto ID inválido")
        if not isinstance(quantidade, int) or isinstance(quantidade, bool) or quantidade <= 0:
            raise ValidationError("Quantidade inválida")
        itens_validos.append({
            "produto_id": produto_id,
            "quantidade": quantidade,
        })

    return usuario_id, itens_validos


def validar_status_pedido(dados) -> str:
    if not dados or not isinstance(dados, dict):
        raise ValidationError("Dados inválidos")

    status = dados.get("status", "")
    if status not in STATUS_PEDIDO_VALIDOS:
        raise ValidationError("Status inválido")
    return status
