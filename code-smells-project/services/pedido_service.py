from collections import defaultdict

from errors import AuthorizationError, NotFoundError, ValidationError
from models.pedido import validar_dados_pedido, validar_status_pedido


class PedidoService:
    def __init__(self, pedido_repository, produto_repository, notificacao_service):
        self._pedido_repository = pedido_repository
        self._produto_repository = produto_repository
        self._notificacao_service = notificacao_service

    def criar(self, dados) -> dict:
        usuario_id, itens = validar_dados_pedido(dados)
        ids_produtos = sorted({item["produto_id"] for item in itens})
        produtos = self._produto_repository.buscar_por_ids(ids_produtos)

        for item in itens:
            if item["produto_id"] not in produtos:
                raise ValidationError(
                    f"Produto {item['produto_id']} não encontrado"
                )

        quantidades_por_produto = defaultdict(int)
        for item in itens:
            quantidades_por_produto[item["produto_id"]] += item["quantidade"]

        for produto_id, quantidade in quantidades_por_produto.items():
            produto = produtos[produto_id]
            if produto.estoque < quantidade:
                raise ValidationError(
                    f"Estoque insuficiente para {produto.nome}"
                )

        itens_com_preco = [
            {
                "produto_id": item["produto_id"],
                "quantidade": item["quantidade"],
                "preco_unitario": produtos[item["produto_id"]].preco,
            }
            for item in itens
        ]
        total = sum(
            item["preco_unitario"] * item["quantidade"]
            for item in itens_com_preco
        )
        atualizacoes_estoque = [
            (produto_id, quantidade)
            for produto_id, quantidade in quantidades_por_produto.items()
        ]

        pedido_id = self._pedido_repository.criar(
            usuario_id,
            total,
            itens_com_preco,
            atualizacoes_estoque,
        )
        self._notificacao_service.pedido_criado(pedido_id, usuario_id)
        return {"pedido_id": pedido_id, "total": total}

    def listar_por_usuario(self, usuario_id: int, usuario_atual: dict):
        if usuario_atual.get("tipo") != "admin" and usuario_atual.get("id") != usuario_id:
            raise AuthorizationError("Acesso negado")
        pedidos = self._pedido_repository.listar_por_usuario(usuario_id)
        return [pedido.to_dict() for pedido in pedidos]

    def listar_todos(self):
        pedidos = self._pedido_repository.listar_todos()
        return [pedido.to_dict() for pedido in pedidos]

    def atualizar_status(self, pedido_id: int, dados) -> None:
        status = validar_status_pedido(dados)
        if not self._pedido_repository.existe(pedido_id):
            raise NotFoundError("Pedido não encontrado")
        self._pedido_repository.atualizar_status(pedido_id, status)
        self._notificacao_service.status_atualizado(pedido_id, status)
