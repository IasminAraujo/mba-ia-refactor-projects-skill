from flask import current_app
from sqlalchemy.exc import SQLAlchemyError

from errors import NotFoundError, PersistenceError
from models.category import Category


class CategoryService:
    """Casos de uso do domínio de categorias."""

    def __init__(self, category_repository, task_repository):
        self._categories = category_repository
        self._tasks = task_repository

    def list_categories(self):
        return self._categories.list_with_task_counts()

    def get_category(self, category_id):
        return self._get_category(category_id)

    def create_category(self, payload):
        category = Category(
            name=payload['name'],
            description=payload['description'],
            color=payload['color'],
        )
        try:
            self._categories.add(category)
            self._categories.commit()
        except SQLAlchemyError as error:
            self._categories.rollback()
            current_app.logger.error(
                'Falha ao persistir nova categoria (%s)', type(error).__name__
            )
            raise PersistenceError('Erro ao criar categoria') from error
        return category

    def update_category(self, category_id, payload):
        category = self._get_category(category_id)
        for field in ('name', 'description', 'color'):
            if field in payload:
                setattr(category, field, payload[field])
        try:
            self._categories.commit()
        except SQLAlchemyError as error:
            self._categories.rollback()
            current_app.logger.error(
                'Falha ao atualizar categoria %s (%s)', category_id, type(error).__name__
            )
            raise PersistenceError('Erro ao atualizar') from error
        return category

    def delete_category(self, category_id):
        category = self._get_category(category_id)
        try:
            self._categories.delete(category)
            self._categories.commit()
        except SQLAlchemyError as error:
            self._categories.rollback()
            current_app.logger.error(
                'Falha ao deletar categoria %s (%s)', category_id, type(error).__name__
            )
            raise PersistenceError('Erro ao deletar') from error

    def _get_category(self, category_id):
        category = self._categories.get_by_id(category_id)
        if not category:
            raise NotFoundError('Categoria não encontrada')
        return category
