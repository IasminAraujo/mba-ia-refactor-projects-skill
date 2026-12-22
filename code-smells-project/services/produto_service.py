from errors import NotFoundError
from models.produto import validar_dados_produto, validar_filtros_busca


class ProdutoService:
    def __init__(self, produto_repository):
        self._produto_repository = produto_repository

    def listar(self):
        return [produto.to_dict() for produto in self._produto_repository.listar()]

    def buscar_por_id(self, produto_id: int):
        produto = self._produto_repository.buscar_por_id(produto_id)
        if produto is None:
            raise NotFoundError("Produto não encontrado")
        return produto.to_dict()

    def criar(self, dados) -> int:
        dados_validos = validar_dados_produto(dados)
        return self._produto_repository.criar(**dados_validos)

    def atualizar(self, produto_id: int, dados) -> None:
        produto = self._produto_repository.buscar_por_id(produto_id)
        if produto is None:
            raise NotFoundError("Produto não encontrado")
        dados_validos = validar_dados_produto(dados)
        self._produto_repository.atualizar(produto_id, **dados_validos)

    def deletar(self, produto_id: int) -> None:
        produto = self._produto_repository.buscar_por_id(produto_id)
        if produto is None:
            raise NotFoundError("Produto não encontrado")
        self._produto_repository.deletar(produto_id)

    def buscar(self, termo, categoria, preco_min, preco_max):
        filtros = validar_filtros_busca(termo, categoria, preco_min, preco_max)
        produtos = self._produto_repository.buscar(*filtros)
        return [produto.to_dict() for produto in produtos]
