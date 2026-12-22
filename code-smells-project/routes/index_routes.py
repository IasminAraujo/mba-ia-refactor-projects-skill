from flask import Blueprint


def criar_blueprint(controller):
    blueprint = Blueprint("index", __name__)

    @blueprint.route("/", methods=["GET"])
    def index():
        return controller.index()

    return blueprint
