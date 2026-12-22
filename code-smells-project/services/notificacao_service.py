import logging

from models.constants import STATUS_APROVADO, STATUS_CANCELADO

logger = logging.getLogger(__name__)


class NotificacaoService:
    def pedido_criado(self, pedido_id: int, usuario_id: int) -> None:
        logger.info(
            "Notificação enviada: pedido %s criado para usuário %s",
            pedido_id,
            usuario_id,
        )

    def status_atualizado(self, pedido_id: int, status: str) -> None:
        if status == STATUS_APROVADO:
            logger.info(
                "Notificação enviada: pedido %s aprovado; preparar envio",
                pedido_id,
            )
        elif status == STATUS_CANCELADO:
            logger.info(
                "Notificação enviada: pedido %s cancelado; devolver estoque",
                pedido_id,
            )
