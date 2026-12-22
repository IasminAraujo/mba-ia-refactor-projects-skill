from flask import Blueprint, request

from auth import admin_required


def criar_blueprint(controller):
    blueprint = Blueprint("usuarios", __name__)

    @blueprint.route("/usuarios", methods=["GET"])
    @admin_required
    def listar_usuarios():
        return controller.listar()

    @blueprint.route("/usuarios/<int:usuario_id>", methods=["GET"])
    @admin_required
    def buscar_usuario(usuario_id):
        return controller.buscar_por_id(usuario_id)

    @blueprint.route("/usuarios", methods=["POST"])
    @admin_required
    def criar_usuario():
        return controller.criar(request.get_json(silent=True))

    @blueprint.route("/login", methods=["POST"])
    def login():
        return controller.login(request.get_json(silent=True))

    return blueprint
