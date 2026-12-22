class AdminService:
    def __init__(self, admin_repository):
        self._admin_repository = admin_repository

    def resetar_banco(self) -> None:
        self._admin_repository.resetar_banco()
