from flask import jsonify, request

from serializers import serialize_category
from validators import validate_category_create, validate_category_update


class CategoryController:
    """Adapta requisições HTTP do domínio de categorias ao CategoryService."""

    def __init__(self, category_service):
        self._categories = category_service

    def list_categories(self):
        result = []
        for category, task_count in self._categories.list_categories():
            data = serialize_category(category)
            data['task_count'] = task_count
            result.append(data)
        return jsonify(result), 200

    def create_category(self):
        payload = validate_category_create(request.get_json())
        category = self._categories.create_category(payload)
        return jsonify(serialize_category(category)), 201

    def update_category(self, cat_id):
        self._categories.get_category(cat_id)
        payload = validate_category_update(request.get_json())
        category = self._categories.update_category(cat_id, payload)
        return jsonify(serialize_category(category)), 200

    def delete_category(self, cat_id):
        self._categories.delete_category(cat_id)
        return jsonify({'message': 'Categoria deletada'}), 200
