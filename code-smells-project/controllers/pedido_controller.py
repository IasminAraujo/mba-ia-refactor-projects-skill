from auth import usuario_atual
from responses import STATUS_CRIADO, resposta_sucesso


class PedidoController:
    def __init__(self, pedido_service):
        self._pedido_service = pedido_service

    def criar(self, dados):
        resultado = self._pedido_service.criar(dados)
        return resposta_sucesso(
            resultado,
            mensagem="Pedido criado com sucesso",
            status=STATUS_CRIADO,
        )

    def listar_por_usuario(self, usuario_id: int):
        pedidos = self._pedido_service.listar_por_usuario(
            usuario_id,
            usuario_atual(),
        )
        return resposta_sucesso(pedidos)

    def listar_todos(self):
        return resposta_sucesso(self._pedido_service.listar_todos())

    def atualizar_status(self, pedido_id: int, dados):
        self._pedido_service.atualizar_status(pedido_id, dados)
        return resposta_sucesso(None, mensagem="Status atualizado")
