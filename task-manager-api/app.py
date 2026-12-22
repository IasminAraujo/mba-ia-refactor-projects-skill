"""Ponto de entrada e composition root da Task Manager API."""
from flask import Flask
from flask_cors import CORS

from config import Config
from controllers.auth_controller import AuthController
from controllers.category_controller import CategoryController
from controllers.health_controller import HealthController
from controllers.report_controller import ReportController
from controllers.task_controller import TaskController
from controllers.user_controller import UserController
from database import db
from errors import register_error_handlers
from guards.auth_guard import AuthGuard
from repositories.category_repository import CategoryRepository
from repositories.task_repository import TaskRepository
from repositories.user_repository import UserRepository
from routes.auth_routes import create_auth_blueprint
from routes.category_routes import create_category_blueprint
from routes.health_routes import create_health_blueprint
from routes.report_routes import create_report_blueprint
from routes.task_routes import create_task_blueprint
from routes.user_routes import create_user_blueprint
from services.auth_service import AuthService
from services.category_service import CategoryService
from services.report_service import ReportService
from services.task_service import TaskService
from services.user_service import UserService


def create_app(config=None):
    app = Flask(__name__)
    app_config = config or Config()
    app.config.from_object(app_config)

    CORS(app, resources={r'/*': {'origins': app_config.CORS_ORIGINS}})
    db.init_app(app)

    user_repository = UserRepository()
    task_repository = TaskRepository()
    category_repository = CategoryRepository()

    auth_service = AuthService(
        user_repository,
        app_config.SECRET_KEY,
        app_config.TOKEN_MAX_AGE_SECONDS,
    )
    task_service = TaskService(task_repository, user_repository, category_repository)
    user_service = UserService(user_repository, task_repository)
    category_service = CategoryService(category_repository, task_repository)
    report_service = ReportService(user_repository, task_repository, category_repository)

    guard = AuthGuard(auth_service)

    register_error_handlers(app)
    app.register_blueprint(create_health_blueprint(HealthController()))
    app.register_blueprint(create_auth_blueprint(AuthController(auth_service)))
    app.register_blueprint(create_task_blueprint(TaskController(task_service), guard))
    app.register_blueprint(create_user_blueprint(UserController(user_service), guard))
    app.register_blueprint(create_category_blueprint(CategoryController(category_service), guard))
    app.register_blueprint(create_report_blueprint(ReportController(report_service), guard))

    with app.app_context():
        db.create_all()

    return app


app = create_app()


if __name__ == '__main__':
    app.run(debug=app.config['DEBUG'], host=app.config['HOST'], port=app.config['PORT'])
