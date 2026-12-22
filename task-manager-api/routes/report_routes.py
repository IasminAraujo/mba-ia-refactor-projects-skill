from flask import Blueprint

from constants import ADMIN_ROLE, MANAGER_ROLE


def create_report_blueprint(controller, guard):
    blueprint = Blueprint('reports', __name__)

    blueprint.add_url_rule(
        '/reports/summary', 'summary_report',
        guard.require_auth(ADMIN_ROLE, MANAGER_ROLE)(controller.summary), methods=['GET'],
    )
    blueprint.add_url_rule(
        '/reports/user/<int:user_id>', 'user_report',
        guard.require_auth(ADMIN_ROLE, MANAGER_ROLE, allow_self=True)(controller.user_report),
        methods=['GET'],
    )

    return blueprint
