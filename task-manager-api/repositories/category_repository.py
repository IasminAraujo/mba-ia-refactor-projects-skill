from sqlalchemy import delete, func, select

from database import db
from models.category import Category
from models.task import Task


class CategoryRepository:
    """Isola as consultas e a persistência do agregado de categorias."""

    def get_by_id(self, category_id):
        return db.session.get(Category, category_id)

    def list_with_task_counts(self):
        statement = (
            select(Category, func.count(Task.id))
            .select_from(Category)
            .outerjoin(Task, Task.category_id == Category.id)
            .group_by(Category.id)
            .order_by(Category.id)
        )
        return [(category, task_count) for category, task_count in db.session.execute(statement).all()]

    def count(self):
        return db.session.scalar(select(func.count()).select_from(Category)) or 0

    def add(self, category):
        db.session.add(category)

    def delete(self, category):
        db.session.delete(category)

    def delete_all(self):
        db.session.execute(delete(Category))

    def commit(self):
        db.session.commit()

    def rollback(self):
        db.session.rollback()
