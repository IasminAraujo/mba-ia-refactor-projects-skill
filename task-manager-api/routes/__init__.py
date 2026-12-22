from routes.auth_routes import create_auth_blueprint
from routes.category_routes import create_category_blueprint
from routes.health_routes import create_health_blueprint
from routes.report_routes import create_report_blueprint
from routes.task_routes import create_task_blueprint
from routes.user_routes import create_user_blueprint

__all__ = [
    'create_auth_blueprint',
    'create_category_blueprint',
    'create_health_blueprint',
    'create_report_blueprint',
    'create_task_blueprint',
    'create_user_blueprint',
]
