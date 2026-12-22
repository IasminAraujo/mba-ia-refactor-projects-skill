from routes.admin_routes import criar_blueprint as criar_admin_blueprint
from routes.health_routes import criar_blueprint as criar_health_blueprint
from routes.index_routes import criar_blueprint as criar_index_blueprint
from routes.pedido_routes import criar_blueprint as criar_pedido_blueprint
from routes.produto_routes import criar_blueprint as criar_produto_blueprint
from routes.relatorio_routes import criar_blueprint as criar_relatorio_blueprint
from routes.usuario_routes import criar_blueprint as criar_usuario_blueprint


def register_routes(app, controllers: dict) -> None:
    app.register_blueprint(criar_index_blueprint(controllers["index"]))
    app.register_blueprint(criar_produto_blueprint(controllers["produto"]))
    app.register_blueprint(criar_usuario_blueprint(controllers["usuario"]))
    app.register_blueprint(criar_pedido_blueprint(controllers["pedido"]))
    app.register_blueprint(criar_relatorio_blueprint(controllers["relatorio"]))
    app.register_blueprint(criar_health_blueprint(controllers["health"]))
    app.register_blueprint(criar_admin_blueprint(controllers["admin"]))
