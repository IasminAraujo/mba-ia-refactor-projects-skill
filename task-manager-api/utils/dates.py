"""Utilitários de data e hora em UTC."""
from datetime import datetime, timezone


def utcnow():
    """Retorna o instante atual em UTC como datetime naive.

    O banco e os contratos existentes trabalham com UTC sem fuso, então o
    valor é normalizado para naive para manter comparações e serialização
    consistentes.
    """
    return datetime.now(timezone.utc).replace(tzinfo=None)
