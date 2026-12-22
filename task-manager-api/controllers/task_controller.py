from flask import jsonify, request

from serializers import serialize_task
from validators import validate_task_create, validate_task_search, validate_task_update


class TaskController:
    """Adapta requisições HTTP do domínio de tarefas ao TaskService."""

    def __init__(self, task_service):
        self._tasks = task_service

    def list_tasks(self):
        tasks = self._tasks.list_tasks()
        return jsonify([serialize_task(task) for task in tasks]), 200

    def get_task(self, task_id):
        task = self._tasks.get_task(task_id)
        return jsonify(serialize_task(task)), 200

    def create_task(self):
        payload = validate_task_create(request.get_json())
        task = self._tasks.create_task(payload)
        return jsonify(serialize_task(task)), 201

    def update_task(self, task_id):
        self._tasks.get_task(task_id)
        payload = validate_task_update(request.get_json())
        task = self._tasks.update_task(task_id, payload)
        return jsonify(serialize_task(task)), 200

    def delete_task(self, task_id):
        self._tasks.delete_task(task_id)
        return jsonify({'message': 'Task deletada com sucesso'}), 200

    def search_tasks(self):
        filters = validate_task_search(request.args)
        tasks = self._tasks.search_tasks(filters)
        return jsonify([serialize_task(task) for task in tasks]), 200

    def task_stats(self):
        return jsonify(self._tasks.get_stats()), 200
