from flask import Blueprint


def create_health_blueprint(controller):
    blueprint = Blueprint('health', __name__)

    blueprint.add_url_rule('/health', 'health', controller.health, methods=['GET'])
    blueprint.add_url_rule('/', 'index', controller.index, methods=['GET'])

    return blueprint
