from flask import jsonify, request

from serializers import serialize_task, serialize_user
from validators import validate_user_create, validate_user_update


class UserController:
    """Adapta requisições HTTP do domínio de usuários ao UserService."""

    def __init__(self, user_service):
        self._users = user_service

    def list_users(self):
        result = []
        for user, task_count in self._users.list_users():
            data = serialize_user(user)
            data['task_count'] = task_count
            result.append(data)
        return jsonify(result), 200

    def get_user(self, user_id):
        user, tasks = self._users.get_user_with_tasks(user_id)
        data = serialize_user(user)
        data['tasks'] = [serialize_task(task) for task in tasks]
        return jsonify(data), 200

    def create_user(self):
        payload = validate_user_create(request.get_json())
        user = self._users.create_user(payload)
        return jsonify(serialize_user(user)), 201

    def update_user(self, user_id):
        self._users.get_user(user_id)
        payload = validate_user_update(request.get_json())
        user = self._users.update_user(user_id, payload)
        return jsonify(serialize_user(user)), 200

    def delete_user(self, user_id):
        self._users.delete_user(user_id)
        return jsonify({'message': 'Usuário deletado com sucesso'}), 200

    def list_user_tasks(self, user_id):
        tasks = self._users.list_user_tasks(user_id)
        return jsonify([serialize_task(task) for task in tasks]), 200
