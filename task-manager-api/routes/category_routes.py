from flask import Blueprint

from constants import ADMIN_ROLE, MANAGER_ROLE


def create_category_blueprint(controller, guard):
    blueprint = Blueprint('categories', __name__)

    blueprint.add_url_rule(
        '/categories', 'list_categories',
        guard.require_auth()(controller.list_categories), methods=['GET'],
    )
    blueprint.add_url_rule(
        '/categories', 'create_category',
        guard.require_auth(ADMIN_ROLE, MANAGER_ROLE)(controller.create_category), methods=['POST'],
    )
    blueprint.add_url_rule(
        '/categories/<int:cat_id>', 'update_category',
        guard.require_auth(ADMIN_ROLE, MANAGER_ROLE)(controller.update_category), methods=['PUT'],
    )
    blueprint.add_url_rule(
        '/categories/<int:cat_id>', 'delete_category',
        guard.require_auth(ADMIN_ROLE, MANAGER_ROLE)(controller.delete_category), methods=['DELETE'],
    )

    return blueprint
