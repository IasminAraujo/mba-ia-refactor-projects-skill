from responses import STATUS_CRIADO, resposta_sucesso


class ProdutoController:
    def __init__(self, produto_service):
        self._produto_service = produto_service

    def listar(self):
        return resposta_sucesso(self._produto_service.listar())

    def buscar_por_id(self, produto_id: int):
        return resposta_sucesso(self._produto_service.buscar_por_id(produto_id))

    def criar(self, dados):
        produto_id = self._produto_service.criar(dados)
        return resposta_sucesso(
            {"id": produto_id},
            mensagem="Produto criado",
            status=STATUS_CRIADO,
        )

    def atualizar(self, produto_id: int, dados):
        self._produto_service.atualizar(produto_id, dados)
        return resposta_sucesso(None, mensagem="Produto atualizado")

    def deletar(self, produto_id: int):
        self._produto_service.deletar(produto_id)
        return resposta_sucesso(None, mensagem="Produto deletado")

    def buscar(self, args):
        resultados = self._produto_service.buscar(
            args.get("q", ""),
            args.get("categoria"),
            args.get("preco_min"),
            args.get("preco_max"),
        )
        return resposta_sucesso(resultados)
