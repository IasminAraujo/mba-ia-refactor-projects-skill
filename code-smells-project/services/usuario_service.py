import hmac

from werkzeug.security import check_password_hash, generate_password_hash

from errors import NotFoundError
from models.usuario import Usuario, validar_dados_usuario, validar_login


def _senha_armazenada_com_hash(valor: str) -> bool:
    return valor.startswith(("scrypt:", "pbkdf2:", "argon2"))


class UsuarioService:
    def __init__(self, usuario_repository):
        self._usuario_repository = usuario_repository

    def listar(self):
        return [usuario.to_dict() for usuario in self._usuario_repository.listar()]

    def buscar_por_id(self, usuario_id: int):
        usuario = self._usuario_repository.buscar_por_id(usuario_id)
        if usuario is None:
            raise NotFoundError("Usuário não encontrado")
        return usuario.to_dict()

    def criar(self, dados) -> int:
        nome, email, senha = validar_dados_usuario(dados)
        senha_hash = generate_password_hash(senha)
        return self._usuario_repository.criar(nome, email, senha_hash)

    def autenticar(self, dados):
        email, senha = validar_login(dados)
        registro = self._usuario_repository.buscar_por_email_para_auth(email)
        if registro is None:
            return None

        senha_armazenada = registro["senha"]
        if not self._conferir_senha(senha, senha_armazenada):
            return None

        # Hashes de versões anteriores eram gravados em texto puro; migra no login bem-sucedido.
        if not _senha_armazenada_com_hash(senha_armazenada):
            self._usuario_repository.atualizar_senha(
                registro["id"],
                generate_password_hash(senha),
            )

        usuario = Usuario(
            id=registro["id"],
            nome=registro["nome"],
            email=registro["email"],
            tipo=registro["tipo"],
        )
        return usuario.to_dict(incluir_criado_em=False)

    def garantir_admin_inicial(self, email: str, senha: str) -> None:
        if self._usuario_repository.existe_por_email(email):
            return
        self._usuario_repository.criar(
            "Admin",
            email,
            generate_password_hash(senha),
            tipo="admin",
        )

    @staticmethod
    def _conferir_senha(senha: str, senha_armazenada: str) -> bool:
        if _senha_armazenada_com_hash(senha_armazenada):
            try:
                return check_password_hash(senha_armazenada, senha)
            except ValueError:
                return False
        return hmac.compare_digest(senha_armazenada, senha)
