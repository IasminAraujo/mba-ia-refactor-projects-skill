from sqlalchemy import case, delete, func, or_, select
from sqlalchemy.orm import joinedload

from constants import COMPLETED_TASK_STATUSES, STATUS_DONE
from database import db
from models.task import Task
from models.user import User


class TaskRepository:
    """Isola as consultas e a persistência do agregado de tarefas."""

    @staticmethod
    def _select_with_relations():
        return select(Task).options(joinedload(Task.user), joinedload(Task.category))

    def get_by_id_with_relations(self, task_id):
        statement = self._select_with_relations().where(Task.id == task_id)
        return db.session.execute(statement).unique().scalar_one_or_none()

    def list_all(self):
        statement = self._select_with_relations().order_by(Task.id)
        return list(db.session.execute(statement).unique().scalars().all())

    def list_by_user_id(self, user_id):
        statement = self._select_with_relations().where(Task.user_id == user_id).order_by(Task.id)
        return list(db.session.execute(statement).unique().scalars().all())

    def search(self, query, status, priority, user_id):
        statement = self._select_with_relations()
        if query:
            pattern = f'%{query}%'
            statement = statement.where(
                or_(Task.title.like(pattern), Task.description.like(pattern))
            )
        if status:
            statement = statement.where(Task.status == status)
        if priority is not None:
            statement = statement.where(Task.priority == priority)
        if user_id is not None:
            statement = statement.where(Task.user_id == user_id)
        statement = statement.order_by(Task.id)
        return list(db.session.execute(statement).unique().scalars().all())

    def list_overdue(self, reference_time):
        statement = (
            select(Task)
            .where(
                Task.due_date.isnot(None),
                Task.due_date < reference_time,
                Task.status.notin_(COMPLETED_TASK_STATUSES),
            )
            .order_by(Task.id)
        )
        return list(db.session.execute(statement).scalars().all())

    def count(self):
        return db.session.scalar(select(func.count()).select_from(Task)) or 0

    def count_by_status(self):
        statement = select(Task.status, func.count(Task.id)).group_by(Task.status)
        return {status: count for status, count in db.session.execute(statement).all()}

    def count_by_priority(self):
        statement = select(Task.priority, func.count(Task.id)).group_by(Task.priority)
        return {priority: count for priority, count in db.session.execute(statement).all()}

    def count_overdue(self, reference_time):
        statement = (
            select(func.count())
            .select_from(Task)
            .where(
                Task.due_date.isnot(None),
                Task.due_date < reference_time,
                Task.status.notin_(COMPLETED_TASK_STATUSES),
            )
        )
        return db.session.scalar(statement) or 0

    def count_created_since(self, since):
        statement = select(func.count()).select_from(Task).where(Task.created_at >= since)
        return db.session.scalar(statement) or 0

    def count_completed_since(self, since):
        statement = (
            select(func.count())
            .select_from(Task)
            .where(Task.status == STATUS_DONE, Task.updated_at >= since)
        )
        return db.session.scalar(statement) or 0

    def user_productivity(self):
        completed_tasks = func.sum(case((Task.status == STATUS_DONE, 1), else_=0))
        statement = (
            select(User.id, User.name, func.count(Task.id), completed_tasks)
            .select_from(User)
            .outerjoin(Task, Task.user_id == User.id)
            .group_by(User.id, User.name)
            .order_by(User.id)
        )
        return db.session.execute(statement).all()

    def add(self, task):
        db.session.add(task)

    def delete(self, task):
        db.session.delete(task)

    def delete_by_user_id(self, user_id):
        db.session.execute(delete(Task).where(Task.user_id == user_id))

    def delete_all(self):
        db.session.execute(delete(Task))

    def commit(self):
        db.session.commit()

    def rollback(self):
        db.session.rollback()
