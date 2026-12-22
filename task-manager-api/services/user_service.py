from flask import current_app
from sqlalchemy.exc import SQLAlchemyError

from errors import ConflictError, NotFoundError, PersistenceError
from models.user import User


class UserService:
    """Casos de uso do domínio de usuários."""

    def __init__(self, user_repository, task_repository):
        self._users = user_repository
        self._tasks = task_repository

    def list_users(self):
        return self._users.list_with_task_counts()

    def get_user_with_tasks(self, user_id):
        user = self._get_user(user_id)
        return user, self._tasks.list_by_user_id(user_id)

    def get_user(self, user_id):
        return self._get_user(user_id)

    def list_user_tasks(self, user_id):
        self._get_user(user_id)
        return self._tasks.list_by_user_id(user_id)

    def create_user(self, payload):
        if self._users.get_by_email(payload['email']):
            raise ConflictError('Email já cadastrado')

        user = User(name=payload['name'], email=payload['email'], role=payload['role'])
        user.set_password(payload['password'])
        try:
            self._users.add(user)
            self._users.commit()
        except SQLAlchemyError as error:
            self._users.rollback()
            current_app.logger.error(
                'Falha ao persistir novo usuário (%s)', type(error).__name__
            )
            raise PersistenceError('Erro ao criar usuário') from error
        return user

    def update_user(self, user_id, payload):
        user = self._get_user(user_id)

        if 'email' in payload:
            existing = self._users.get_by_email(payload['email'])
            if existing and existing.id != user_id:
                raise ConflictError('Email já cadastrado')
            user.email = payload['email']

        if 'name' in payload:
            user.name = payload['name']
        if 'password' in payload:
            user.set_password(payload['password'])
        if 'role' in payload:
            user.role = payload['role']
        if 'active' in payload:
            user.active = payload['active']

        try:
            self._users.commit()
        except SQLAlchemyError as error:
            self._users.rollback()
            current_app.logger.error(
                'Falha ao atualizar usuário %s (%s)', user_id, type(error).__name__
            )
            raise PersistenceError('Erro ao atualizar') from error
        return user

    def delete_user(self, user_id):
        user = self._get_user(user_id)
        try:
            self._tasks.delete_by_user_id(user_id)
            self._users.delete(user)
            self._users.commit()
        except SQLAlchemyError as error:
            self._users.rollback()
            current_app.logger.error(
                'Falha ao deletar usuário %s (%s)', user_id, type(error).__name__
            )
            raise PersistenceError('Erro ao deletar') from error

    def _get_user(self, user_id):
        user = self._users.get_by_id(user_id)
        if not user:
            raise NotFoundError('Usuário não encontrado')
        return user
