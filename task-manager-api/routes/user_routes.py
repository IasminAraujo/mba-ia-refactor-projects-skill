from flask import Blueprint

from constants import ADMIN_ROLE, MANAGER_ROLE


def create_user_blueprint(controller, guard):
    blueprint = Blueprint('users', __name__)

    blueprint.add_url_rule(
        '/users', 'list_users',
        guard.require_auth(ADMIN_ROLE, MANAGER_ROLE)(controller.list_users), methods=['GET'],
    )
    blueprint.add_url_rule(
        '/users/<int:user_id>', 'get_user',
        guard.require_auth(ADMIN_ROLE, MANAGER_ROLE, allow_self=True)(controller.get_user),
        methods=['GET'],
    )
    blueprint.add_url_rule(
        '/users', 'create_user',
        guard.require_auth(ADMIN_ROLE)(controller.create_user), methods=['POST'],
    )
    blueprint.add_url_rule(
        '/users/<int:user_id>', 'update_user',
        guard.require_auth(ADMIN_ROLE)(controller.update_user), methods=['PUT'],
    )
    blueprint.add_url_rule(
        '/users/<int:user_id>', 'delete_user',
        guard.require_auth(ADMIN_ROLE)(controller.delete_user), methods=['DELETE'],
    )
    blueprint.add_url_rule(
        '/users/<int:user_id>/tasks', 'list_user_tasks',
        guard.require_auth(ADMIN_ROLE, MANAGER_ROLE, allow_self=True)(controller.list_user_tasks),
        methods=['GET'],
    )

    return blueprint
