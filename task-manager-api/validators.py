"""Validação de entrada centralizada na fronteira da API."""
import re
from datetime import datetime

from constants import (
    COLOR_PATTERN,
    DATE_FORMAT,
    DEFAULT_CATEGORY_COLOR,
    DEFAULT_TASK_PRIORITY,
    DEFAULT_TASK_STATUS,
    DEFAULT_USER_ROLE,
    EMAIL_PATTERN,
    PASSWORD_MIN_LENGTH,
    TASK_PRIORITY_MAX,
    TASK_PRIORITY_MIN,
    TASK_TITLE_MAX_LENGTH,
    TASK_TITLE_MIN_LENGTH,
    VALID_TASK_STATUSES,
    VALID_USER_ROLES,
)
from errors import ValidationError


def _require_json_object(data, allow_empty=False):
    if not isinstance(data, dict) or (not data and not allow_empty):
        raise ValidationError('Dados inválidos')
    return data


def _validate_name_value(name):
    if not isinstance(name, str) or not name:
        raise ValidationError('Nome é obrigatório')
    return name


def _validate_title_length(title):
    if len(title) < TASK_TITLE_MIN_LENGTH:
        raise ValidationError('Título muito curto')
    if len(title) > TASK_TITLE_MAX_LENGTH:
        raise ValidationError('Título muito longo')


def _validate_title_value(title):
    if not isinstance(title, str) or not title:
        raise ValidationError('Título é obrigatório')
    _validate_title_length(title)
    return title


def _validate_title_update_value(title):
    if not isinstance(title, str):
        raise ValidationError('Título muito curto')
    _validate_title_length(title)
    return title


def _validate_status_value(status):
    if status not in VALID_TASK_STATUSES:
        raise ValidationError('Status inválido')
    return status


def _validate_priority_value(priority):
    if isinstance(priority, bool) or not isinstance(priority, int):
        raise ValidationError('Prioridade deve ser entre 1 e 5')
    if priority < TASK_PRIORITY_MIN or priority > TASK_PRIORITY_MAX:
        raise ValidationError('Prioridade deve ser entre 1 e 5')
    return priority


def _normalize_tags(tags):
    if not tags:
        return None
    if isinstance(tags, list):
        return ','.join(str(tag) for tag in tags)
    if isinstance(tags, str):
        return tags
    raise ValidationError('Dados inválidos')


def _parse_date_value(value, error_message):
    try:
        return datetime.strptime(value, DATE_FORMAT)
    except (TypeError, ValueError):
        raise ValidationError(error_message) from None


def _validate_color_value(color):
    if not isinstance(color, str) or not re.fullmatch(COLOR_PATTERN, color):
        raise ValidationError('Cor inválida')
    return color


def _validate_email_format(email):
    if not isinstance(email, str) or not re.match(EMAIL_PATTERN, email):
        raise ValidationError('Email inválido')
    return email


def _validate_password_length(password, error_message):
    if not isinstance(password, str) or len(password) < PASSWORD_MIN_LENGTH:
        raise ValidationError(error_message)
    return password


def _validate_role_value(role):
    if role not in VALID_USER_ROLES:
        raise ValidationError('Role inválido')
    return role


def validate_task_create(data):
    payload = _require_json_object(data)
    title = _validate_title_value(payload.get('title'))
    status = _validate_status_value(payload.get('status', DEFAULT_TASK_STATUS))
    priority = _validate_priority_value(payload.get('priority', DEFAULT_TASK_PRIORITY))

    due_date = None
    if payload.get('due_date'):
        due_date = _parse_date_value(payload['due_date'], 'Formato de data inválido. Use YYYY-MM-DD')

    return {
        'title': title,
        'description': payload.get('description', ''),
        'status': status,
        'priority': priority,
        'user_id': payload.get('user_id'),
        'category_id': payload.get('category_id'),
        'due_date': due_date,
        'tags': _normalize_tags(payload.get('tags')),
    }


def validate_task_update(data):
    payload = _require_json_object(data)
    result = {}

    if 'title' in payload:
        result['title'] = _validate_title_update_value(payload['title'])

    if 'description' in payload:
        result['description'] = payload['description']

    if 'status' in payload:
        result['status'] = _validate_status_value(payload['status'])

    if 'priority' in payload:
        result['priority'] = _validate_priority_value(payload['priority'])

    if 'user_id' in payload:
        result['user_id'] = payload['user_id']

    if 'category_id' in payload:
        result['category_id'] = payload['category_id']

    if 'due_date' in payload:
        if payload['due_date']:
            result['due_date'] = _parse_date_value(payload['due_date'], 'Formato de data inválido')
        else:
            result['due_date'] = None

    if 'tags' in payload:
        result['tags'] = _normalize_tags(payload['tags'])

    return result


def validate_task_search(args):
    priority = None
    raw_priority = args.get('priority', '')
    if raw_priority != '':
        try:
            priority = int(raw_priority)
        except (TypeError, ValueError):
            raise ValidationError('Prioridade inválida') from None
        if priority < TASK_PRIORITY_MIN or priority > TASK_PRIORITY_MAX:
            raise ValidationError('Prioridade deve ser entre 1 e 5')

    user_id = None
    raw_user_id = args.get('user_id', '')
    if raw_user_id != '':
        try:
            user_id = int(raw_user_id)
        except (TypeError, ValueError):
            raise ValidationError('Usuário inválido') from None

    return {
        'query': args.get('q', ''),
        'status': args.get('status', ''),
        'priority': priority,
        'user_id': user_id,
    }


def validate_user_create(data):
    payload = _require_json_object(data)

    name = _validate_name_value(payload.get('name'))
    email = payload.get('email')
    password = payload.get('password')
    role = _validate_role_value(payload.get('role', DEFAULT_USER_ROLE))

    if not isinstance(email, str) or not email:
        raise ValidationError('Email é obrigatório')
    _validate_email_format(email)

    if not isinstance(password, str) or not password:
        raise ValidationError('Senha é obrigatória')
    _validate_password_length(password, 'Senha deve ter no mínimo 4 caracteres')

    return {'name': name, 'email': email, 'password': password, 'role': role}


def validate_user_update(data):
    payload = _require_json_object(data)
    result = {}

    if 'name' in payload:
        result['name'] = _validate_name_value(payload['name'])

    if 'email' in payload:
        result['email'] = _validate_email_format(payload['email'])

    if 'password' in payload:
        result['password'] = _validate_password_length(payload['password'], 'Senha muito curta')

    if 'role' in payload:
        result['role'] = _validate_role_value(payload['role'])

    if 'active' in payload:
        if not isinstance(payload['active'], bool):
            raise ValidationError('Valor inválido para active')
        result['active'] = payload['active']

    return result


def validate_login(data):
    payload = _require_json_object(data)

    email = payload.get('email')
    password = payload.get('password')
    if not isinstance(email, str) or not email or not isinstance(password, str) or not password:
        raise ValidationError('Email e senha são obrigatórios')

    return {'email': email, 'password': password}


def validate_category_create(data):
    payload = _require_json_object(data)

    name = _validate_name_value(payload.get('name'))
    color = _validate_color_value(payload.get('color', DEFAULT_CATEGORY_COLOR))

    return {
        'name': name,
        'description': payload.get('description', ''),
        'color': color,
    }


def validate_category_update(data):
    payload = _require_json_object(data, allow_empty=True)
    result = {}

    if 'name' in payload:
        result['name'] = _validate_name_value(payload['name'])

    if 'description' in payload:
        result['description'] = payload['description']

    if 'color' in payload:
        result['color'] = _validate_color_value(payload['color'])

    return result
