from flask import current_app
from sqlalchemy.exc import SQLAlchemyError

from constants import (
    PERCENTAGE_FACTOR,
    PERCENTAGE_PRECISION,
    STATUS_CANCELLED,
    STATUS_DONE,
    STATUS_IN_PROGRESS,
    STATUS_PENDING,
)
from errors import NotFoundError, PersistenceError
from models.task import Task
from utils.dates import utcnow


class TaskService:
    """Casos de uso do domínio de tarefas."""

    def __init__(self, task_repository, user_repository, category_repository):
        self._tasks = task_repository
        self._users = user_repository
        self._categories = category_repository

    def list_tasks(self):
        return self._tasks.list_all()

    def get_task(self, task_id):
        task = self._tasks.get_by_id_with_relations(task_id)
        if not task:
            raise NotFoundError('Task não encontrada')
        return task

    def create_task(self, payload):
        self._ensure_user_exists(payload.get('user_id'))
        self._ensure_category_exists(payload.get('category_id'))

        task = Task(
            title=payload['title'],
            description=payload['description'],
            status=payload['status'],
            priority=payload['priority'],
            user_id=payload['user_id'],
            category_id=payload['category_id'],
            due_date=payload['due_date'],
            tags=payload['tags'],
        )
        try:
            self._tasks.add(task)
            self._tasks.commit()
        except SQLAlchemyError as error:
            self._tasks.rollback()
            current_app.logger.error(
                'Falha ao persistir nova task (%s)', type(error).__name__
            )
            raise PersistenceError('Erro ao criar task') from error
        return task

    def update_task(self, task_id, payload):
        task = self.get_task(task_id)

        if 'user_id' in payload:
            self._ensure_user_exists(payload['user_id'])
        if 'category_id' in payload:
            self._ensure_category_exists(payload['category_id'])

        for field in ('title', 'description', 'status', 'priority',
                      'user_id', 'category_id', 'due_date', 'tags'):
            if field in payload:
                setattr(task, field, payload[field])
        task.updated_at = utcnow()

        try:
            self._tasks.commit()
        except SQLAlchemyError as error:
            self._tasks.rollback()
            current_app.logger.error(
                'Falha ao atualizar task %s (%s)', task_id, type(error).__name__
            )
            raise PersistenceError('Erro ao atualizar') from error
        return task

    def delete_task(self, task_id):
        task = self.get_task(task_id)
        try:
            self._tasks.delete(task)
            self._tasks.commit()
        except SQLAlchemyError as error:
            self._tasks.rollback()
            current_app.logger.error(
                'Falha ao deletar task %s (%s)', task_id, type(error).__name__
            )
            raise PersistenceError('Erro ao deletar') from error

    def search_tasks(self, filters):
        return self._tasks.search(
            filters['query'],
            filters['status'],
            filters['priority'],
            filters['user_id'],
        )

    def get_stats(self):
        counts = self._tasks.count_by_status()
        total = self._tasks.count()
        done = counts.get(STATUS_DONE, 0)
        return {
            'total': total,
            'pending': counts.get(STATUS_PENDING, 0),
            'in_progress': counts.get(STATUS_IN_PROGRESS, 0),
            'done': done,
            'cancelled': counts.get(STATUS_CANCELLED, 0),
            'overdue': self._tasks.count_overdue(utcnow()),
            'completion_rate': (
                round((done / total) * PERCENTAGE_FACTOR, PERCENTAGE_PRECISION) if total > 0 else 0
            ),
        }

    def _ensure_user_exists(self, user_id):
        if user_id and not self._users.get_by_id(user_id):
            raise NotFoundError('Usuário não encontrado')

    def _ensure_category_exists(self, category_id):
        if category_id and not self._categories.get_by_id(category_id):
            raise NotFoundError('Categoria não encontrada')
