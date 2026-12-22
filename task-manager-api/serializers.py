"""Representações de saída da API com allowlist explícita de campos."""


def serialize_user(user):
    """Serializa um usuário sem expor credenciais."""
    return {
        'id': user.id,
        'name': user.name,
        'email': user.email,
        'role': user.role,
        'active': user.active,
        'created_at': str(user.created_at),
    }


def serialize_category(category):
    return {
        'id': category.id,
        'name': category.name,
        'description': category.description,
        'color': category.color,
        'created_at': str(category.created_at),
    }


def serialize_task(task, reference_time=None):
    """Serializa uma tarefa no contrato único usado por todos os endpoints."""
    return {
        'id': task.id,
        'title': task.title,
        'description': task.description,
        'status': task.status,
        'priority': task.priority,
        'user_id': task.user_id,
        'category_id': task.category_id,
        'created_at': str(task.created_at),
        'updated_at': str(task.updated_at),
        'due_date': str(task.due_date) if task.due_date else None,
        'tags': task.tags.split(',') if task.tags else [],
        'overdue': task.is_overdue(reference_time),
        'user_name': task.user.name if task.user else None,
        'category_name': task.category.name if task.category else None,
    }
