import logging

from flask import Flask
from flask_cors import CORS

from config import load_settings
from controllers.admin_controller import AdminController
from controllers.health_controller import HealthController
from controllers.index_controller import IndexController
from controllers.pedido_controller import PedidoController
from controllers.produto_controller import ProdutoController
from controllers.relatorio_controller import RelatorioController
from controllers.usuario_controller import UsuarioController
from database import Database
from errors import register_error_handlers
from repositories.admin_repository import AdminRepository
from repositories.health_repository import HealthRepository
from repositories.pedido_repository import PedidoRepository
from repositories.produto_repository import ProdutoRepository
from repositories.relatorio_repository import RelatorioRepository
from repositories.usuario_repository import UsuarioRepository
from routes import register_routes
from services.admin_service import AdminService
from services.health_service import HealthService
from services.notificacao_service import NotificacaoService
from services.pedido_service import PedidoService
from services.produto_service import ProdutoService
from services.relatorio_service import RelatorioService
from services.usuario_service import UsuarioService

logger = logging.getLogger(__name__)


def create_app(settings):
    app = Flask(__name__)
    app.config["SECRET_KEY"] = settings.secret_key
    app.config["DEBUG"] = settings.debug
    app.config["SESSION_COOKIE_HTTPONLY"] = True
    app.config["SESSION_COOKIE_SAMESITE"] = "Lax"
    CORS(app)

    database = Database(settings.db_path)
    database.initialize()

    produto_service = ProdutoService(ProdutoRepository(database))
    usuario_service = UsuarioService(UsuarioRepository(database))
    notificacao_service = NotificacaoService()
    pedido_service = PedidoService(
        PedidoRepository(database),
        ProdutoRepository(database),
        notificacao_service,
    )
    relatorio_service = RelatorioService(RelatorioRepository(database))
    health_service = HealthService(HealthRepository(database), settings)
    admin_service = AdminService(AdminRepository(database))

    if settings.seed_admin_email and settings.seed_admin_password:
        usuario_service.garantir_admin_inicial(
            settings.seed_admin_email,
            settings.seed_admin_password,
        )

    controllers = {
        "index": IndexController(),
        "produto": ProdutoController(produto_service),
        "usuario": UsuarioController(usuario_service),
        "pedido": PedidoController(pedido_service),
        "relatorio": RelatorioController(relatorio_service),
        "health": HealthController(health_service),
        "admin": AdminController(admin_service),
    }

    register_error_handlers(app)
    register_routes(app, controllers)
    return app


settings = load_settings()
app = create_app(settings)

if __name__ == "__main__":
    logging.basicConfig(
        level=logging.DEBUG if settings.debug else logging.INFO,
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
    )
    logger.info(
        "Servidor iniciado em http://%s:%s",
        settings.host,
        settings.port,
    )
    app.run(host=settings.host, port=settings.port, debug=settings.debug)
