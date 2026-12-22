from flask import Blueprint

from auth import admin_required


def criar_blueprint(controller):
    blueprint = Blueprint("admin", __name__)

    @blueprint.route("/admin/reset-db", methods=["POST"])
    @admin_required
    def reset_database():
        return controller.resetar_banco()

    @blueprint.route("/admin/query", methods=["POST"])
    @admin_required
    def executar_query():
        return controller.executar_query()

    return blueprint
