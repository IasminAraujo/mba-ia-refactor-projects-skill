from datetime import timedelta

from constants import (
    HIGH_PRIORITY_THRESHOLD,
    PERCENTAGE_FACTOR,
    PERCENTAGE_PRECISION,
    PRIORITY_LABELS,
    RECENT_ACTIVITY_DAYS,
    STATUS_CANCELLED,
    STATUS_DONE,
    STATUS_IN_PROGRESS,
    STATUS_PENDING,
)
from errors import NotFoundError
from utils.dates import utcnow


class ReportService:
    """Casos de uso de relatórios agregados."""

    def __init__(self, user_repository, task_repository, category_repository):
        self._users = user_repository
        self._tasks = task_repository
        self._categories = category_repository

    def summary(self):
        now = utcnow()
        status_counts = self._tasks.count_by_status()
        priority_counts = self._tasks.count_by_priority()

        overdue_list = [
            {
                'id': task.id,
                'title': task.title,
                'due_date': str(task.due_date),
                'days_overdue': (now - task.due_date).days,
            }
            for task in self._tasks.list_overdue(now)
        ]

        seven_days_ago = now - timedelta(days=RECENT_ACTIVITY_DAYS)

        user_productivity = []
        for user_id, user_name, total_tasks, completed_tasks in self._tasks.user_productivity():
            total_tasks = int(total_tasks or 0)
            completed_tasks = int(completed_tasks or 0)
            user_productivity.append({
                'user_id': user_id,
                'user_name': user_name,
                'total_tasks': total_tasks,
                'completed_tasks': completed_tasks,
                'completion_rate': (
                    round((completed_tasks / total_tasks) * PERCENTAGE_FACTOR, PERCENTAGE_PRECISION)
                    if total_tasks > 0 else 0
                ),
            })

        return {
            'generated_at': str(now),
            'overview': {
                'total_tasks': self._tasks.count(),
                'total_users': self._users.count(),
                'total_categories': self._categories.count(),
            },
            'tasks_by_status': {
                'pending': status_counts.get(STATUS_PENDING, 0),
                'in_progress': status_counts.get(STATUS_IN_PROGRESS, 0),
                'done': status_counts.get(STATUS_DONE, 0),
                'cancelled': status_counts.get(STATUS_CANCELLED, 0),
            },
            'tasks_by_priority': {
                label: priority_counts.get(priority, 0)
                for label, priority in PRIORITY_LABELS
            },
            'overdue': {
                'count': len(overdue_list),
                'tasks': overdue_list,
            },
            'recent_activity': {
                'tasks_created_last_7_days': self._tasks.count_created_since(seven_days_ago),
                'tasks_completed_last_7_days': self._tasks.count_completed_since(seven_days_ago),
            },
            'user_productivity': user_productivity,
        }

    def user_report(self, user_id):
        user = self._users.get_by_id(user_id)
        if not user:
            raise NotFoundError('Usuário não encontrado')

        tasks = self._tasks.list_by_user_id(user_id)
        now = utcnow()
        statistics = {
            'total_tasks': len(tasks),
            STATUS_DONE: 0,
            STATUS_PENDING: 0,
            STATUS_IN_PROGRESS: 0,
            STATUS_CANCELLED: 0,
            'overdue': 0,
            'high_priority': 0,
        }
        for task in tasks:
            if task.status in statistics:
                statistics[task.status] += 1
            if task.priority <= HIGH_PRIORITY_THRESHOLD:
                statistics['high_priority'] += 1
            if task.is_overdue(now):
                statistics['overdue'] += 1

        statistics['completion_rate'] = (
            round((statistics[STATUS_DONE] / statistics['total_tasks']) * PERCENTAGE_FACTOR, PERCENTAGE_PRECISION)
            if statistics['total_tasks'] > 0 else 0
        )
        return {
            'user': {
                'id': user.id,
                'name': user.name,
                'email': user.email,
            },
            'statistics': statistics,
        }
