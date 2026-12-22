from flask import Blueprint, request

from auth import admin_required


def criar_blueprint(controller):
    blueprint = Blueprint("produtos", __name__)

    @blueprint.route("/produtos", methods=["GET"])
    def listar_produtos():
        return controller.listar()

    @blueprint.route("/produtos/busca", methods=["GET"])
    def buscar_produtos():
        return controller.buscar(request.args)

    @blueprint.route("/produtos/<int:produto_id>", methods=["GET"])
    def buscar_produto(produto_id):
        return controller.buscar_por_id(produto_id)

    @blueprint.route("/produtos", methods=["POST"])
    @admin_required
    def criar_produto():
        return controller.criar(request.get_json(silent=True))

    @blueprint.route("/produtos/<int:produto_id>", methods=["PUT"])
    @admin_required
    def atualizar_produto(produto_id):
        return controller.atualizar(produto_id, request.get_json(silent=True))

    @blueprint.route("/produtos/<int:produto_id>", methods=["DELETE"])
    @admin_required
    def deletar_produto(produto_id):
        return controller.deletar(produto_id)

    return blueprint
