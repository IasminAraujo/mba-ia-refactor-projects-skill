from flask import Blueprint


def create_task_blueprint(controller, guard):
    blueprint = Blueprint('tasks', __name__)

    blueprint.add_url_rule(
        '/tasks', 'list_tasks',
        guard.require_auth()(controller.list_tasks), methods=['GET'],
    )
    blueprint.add_url_rule(
        '/tasks/<int:task_id>', 'get_task',
        guard.require_auth()(controller.get_task), methods=['GET'],
    )
    blueprint.add_url_rule(
        '/tasks', 'create_task',
        guard.require_auth()(controller.create_task), methods=['POST'],
    )
    blueprint.add_url_rule(
        '/tasks/<int:task_id>', 'update_task',
        guard.require_auth()(controller.update_task), methods=['PUT'],
    )
    blueprint.add_url_rule(
        '/tasks/<int:task_id>', 'delete_task',
        guard.require_auth()(controller.delete_task), methods=['DELETE'],
    )
    blueprint.add_url_rule(
        '/tasks/search', 'search_tasks',
        guard.require_auth()(controller.search_tasks), methods=['GET'],
    )
    blueprint.add_url_rule(
        '/tasks/stats', 'task_stats',
        guard.require_auth()(controller.task_stats), methods=['GET'],
    )

    return blueprint
