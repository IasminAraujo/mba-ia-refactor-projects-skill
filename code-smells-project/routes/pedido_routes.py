from flask import Blueprint, request

from auth import admin_required, login_required


def criar_blueprint(controller):
    blueprint = Blueprint("pedidos", __name__)

    @blueprint.route("/pedidos", methods=["POST"])
    @login_required
    def criar_pedido():
        return controller.criar(request.get_json(silent=True))

    @blueprint.route("/pedidos", methods=["GET"])
    @admin_required
    def listar_todos_pedidos():
        return controller.listar_todos()

    @blueprint.route("/pedidos/usuario/<int:usuario_id>", methods=["GET"])
    @login_required
    def listar_pedidos_usuario(usuario_id):
        return controller.listar_por_usuario(usuario_id)

    @blueprint.route("/pedidos/<int:pedido_id>/status", methods=["PUT"])
    @admin_required
    def atualizar_status_pedido(pedido_id):
        return controller.atualizar_status(pedido_id, request.get_json(silent=True))

    return blueprint
