from sqlalchemy import delete, func, select

from database import db
from models.task import Task
from models.user import User


class UserRepository:
    """Isola as consultas e a persistência do agregado de usuários."""

    def get_by_id(self, user_id):
        return db.session.get(User, user_id)

    def get_by_email(self, email):
        statement = select(User).where(User.email == email)
        return db.session.execute(statement).scalar_one_or_none()

    def list_with_task_counts(self):
        statement = (
            select(User, func.count(Task.id))
            .select_from(User)
            .outerjoin(Task, Task.user_id == User.id)
            .group_by(User.id)
            .order_by(User.id)
        )
        return [(user, task_count) for user, task_count in db.session.execute(statement).all()]

    def count(self):
        return db.session.scalar(select(func.count()).select_from(User)) or 0

    def add(self, user):
        db.session.add(user)

    def delete(self, user):
        db.session.delete(user)

    def delete_all(self):
        db.session.execute(delete(User))

    def commit(self):
        db.session.commit()

    def rollback(self):
        db.session.rollback()
