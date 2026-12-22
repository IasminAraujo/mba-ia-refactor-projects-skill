from flask import Blueprint

from auth import admin_required


def criar_blueprint(controller):
    blueprint = Blueprint("relatorios", __name__)

    @blueprint.route("/relatorios/vendas", methods=["GET"])
    @admin_required
    def relatorio_vendas():
        return controller.vendas()

    return blueprint
