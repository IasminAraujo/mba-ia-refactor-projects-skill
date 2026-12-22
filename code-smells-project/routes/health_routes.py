from flask import Blueprint


def criar_blueprint(controller):
    blueprint = Blueprint("health", __name__)

    @blueprint.route("/health", methods=["GET"])
    def health_check():
        return controller.verificar()

    return blueprint
