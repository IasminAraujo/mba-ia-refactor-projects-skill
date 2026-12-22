"""Teste de fumaça end-to-end da Task Manager API.

Roda contra um servidor já iniciado (padrão: http://localhost:5000) e valida
health check, autenticação, autorização por papel, CRUD de tasks/usuários/
categorias, busca, estatísticas, relatórios e tratamento de erros.

Uso:
    python smoke_test.py
    API_URL=http://localhost:5000 python smoke_test.py
"""
import os
import sys
import uuid

import requests

BASE_URL = os.environ.get('API_URL', 'http://localhost:5000').rstrip('/')
TIMEOUT = 10

passed = 0
failed = 0
failures = []


def check(name, condition, detail=''):
    global passed, failed
    if condition:
        passed += 1
        print(f'  [PASS] {name}')
    else:
        failed += 1
        failures.append(f'{name} {detail}'.strip())
        print(f'  [FAIL] {name} {detail}'.strip())


def request(method, path, token=None, **kwargs):
    headers = kwargs.pop('headers', {})
    if token:
        headers['Authorization'] = f'Bearer {token}'
    return requests.request(method, f'{BASE_URL}{path}', headers=headers, timeout=TIMEOUT, **kwargs)


def login(email, password):
    response = request('POST', '/login', json={'email': email, 'password': password})
    return response


def section(title):
    print(f'\n== {title} ==')


def main():
    suffix = uuid.uuid4().hex[:8]
    created_user_id = None
    created_category_id = None
    created_task_id = None

    try:
        section('Health check')
        response = request('GET', '/health')
        check('GET /health retorna 200', response.status_code == 200, response.text)
        check('GET /health status=ok', response.json().get('status') == 'ok', response.text)
        response = request('GET', '/')
        check('GET / retorna 200 com mensagem', response.status_code == 200 and 'message' in response.json())

        section('Autenticação')
        response = login('joao@email.com', 'senha-errada')
        check('login com senha errada retorna 401', response.status_code == 401, response.text)

        admin_login = login('joao@email.com', '1234')
        check('login admin retorna 200 + token', admin_login.status_code == 200 and 'token' in admin_login.json(), admin_login.text)
        admin_token = admin_login.json().get('token')
        admin_id = admin_login.json().get('user', {}).get('id')

        user_login = login('maria@email.com', 'abcd')
        check('login user comum retorna 200', user_login.status_code == 200, user_login.text)
        user_token = user_login.json().get('token')
        user_id = user_login.json().get('user', {}).get('id')

        manager_login = login('pedro@email.com', 'pass')
        check('login manager retorna 200', manager_login.status_code == 200, manager_login.text)
        manager_token = manager_login.json().get('token')

        response = request('GET', '/tasks')
        check('rota protegida sem token retorna 401', response.status_code == 401, response.text)
        response = request('GET', '/tasks', token='token-invalido')
        check('rota protegida com token inválido retorna 401', response.status_code == 401, response.text)

        section('Autorização por papel')
        response = request('GET', '/users', token=user_token)
        check('user comum não lista usuários (403)', response.status_code == 403, response.text)
        response = request('GET', '/users', token=admin_token)
        check('admin lista usuários (200)', response.status_code == 200 and isinstance(response.json(), list), response.text)
        response = request('GET', f'/users/{user_id}', token=user_token)
        check('user comum acessa o próprio cadastro (200)', response.status_code == 200, response.text)
        response = request('GET', f'/users/{admin_id}', token=user_token)
        check('user comum não acessa cadastro de outro (403)', response.status_code == 403, response.text)
        response = request('POST', '/categories', token=user_token, json={'name': 'X'})
        check('user comum não cria categoria (403)', response.status_code == 403, response.text)
        response = request('GET', '/categories', token=user_token)
        check('user comum lista categorias (200)', response.status_code == 200, response.text)
        response = request('POST', '/users', token=manager_token, json={'name': 'X', 'email': 'x@x.com', 'password': '1234'})
        check('manager não cria usuário (403)', response.status_code == 403, response.text)
        response = request('GET', '/reports/summary', token=user_token)
        check('user comum não acessa relatório geral (403)', response.status_code == 403, response.text)
        response = request('GET', '/reports/summary', token=manager_token)
        check('manager acessa relatório geral (200)', response.status_code == 200, response.text)
        response = request('GET', f'/reports/user/{user_id}', token=user_token)
        check('user comum acessa relatório próprio (200)', response.status_code == 200, response.text)
        response = request('GET', f'/reports/user/{admin_id}', token=user_token)
        check('user comum não acessa relatório de outro (403)', response.status_code == 403, response.text)

        section('Dados do seed')
        response = request('GET', '/tasks', token=admin_token)
        tasks = response.json()
        check('GET /tasks retorna 200 e lista', response.status_code == 200 and isinstance(tasks, list), response.text)
        check('seed tem 10 tasks', len(tasks) == 10, f'recebido={len(tasks)}')
        if tasks:
            expected_fields = {'id', 'title', 'description', 'status', 'priority', 'user_id',
                               'category_id', 'created_at', 'updated_at', 'due_date',
                               'tags', 'overdue', 'user_name', 'category_name'}
            check('contrato da task contém todos os campos', expected_fields <= set(tasks[0].keys()), str(tasks[0].keys()))
            check('tags serializadas como lista', isinstance(tasks[0].get('tags'), list))

        response = request('GET', '/users', token=admin_token)
        check('seed tem 3 usuários', len(response.json()) == 3, f'recebido={len(response.json())}')
        check('listagem de usuários não expõe senha', all('password' not in u and 'password_hash' not in u for u in response.json()))

        response = request('GET', '/categories', token=admin_token)
        check('seed tem 4 categorias', len(response.json()) == 4, f'recebido={len(response.json())}')
        check('categorias incluem task_count', all('task_count' in c for c in response.json()))

        section('Estatísticas, busca e relatórios')
        response = request('GET', '/tasks/stats', token=admin_token)
        stats = response.json()
        check('GET /tasks/stats retorna 200 com chaves esperadas',
              response.status_code == 200 and {'total', 'pending', 'in_progress', 'done', 'cancelled', 'overdue', 'completion_rate'} <= set(stats.keys()),
              response.text)
        check('total do stats bate com a listagem', stats.get('total') == len(tasks), f"{stats.get('total')} != {len(tasks)}")

        response = request('GET', '/tasks/search', token=admin_token, params={'q': 'login', 'status': 'in_progress'})
        check('busca filtra por texto e status', response.status_code == 200 and len(response.json()) >= 1
              and all('login' in t['title'].lower() for t in response.json()), response.text)
        response = request('GET', '/tasks/search', token=admin_token, params={'priority': '9'})
        check('busca com prioridade inválida retorna 400', response.status_code == 400, response.text)

        response = request('GET', '/reports/summary', token=admin_token)
        summary = response.json()
        expected_sections = {'generated_at', 'overview', 'tasks_by_status', 'tasks_by_priority', 'overdue', 'recent_activity', 'user_productivity'}
        check('relatório geral contém todas as seções', response.status_code == 200 and expected_sections <= set(summary.keys()), response.text)
        check('overview.total_tasks = 10', summary.get('overview', {}).get('total_tasks') == 10, str(summary.get('overview')))

        response = request('GET', f'/reports/user/{admin_id}', token=admin_token)
        check('relatório por usuário retorna 200 com estatísticas',
              response.status_code == 200 and 'statistics' in response.json(), response.text)

        section('CRUD de categorias')
        response = request('POST', '/categories', token=manager_token,
                           json={'name': f'Smoke {suffix}', 'description': 'Teste', 'color': '#123456'})
        check('manager cria categoria (201)', response.status_code == 201, response.text)
        created_category_id = response.json().get('id')
        response = request('POST', '/categories', token=manager_token, json={'name': 'Cor inválida', 'color': 'vermelho'})
        check('categoria com cor inválida retorna 400', response.status_code == 400, response.text)
        response = request('PUT', f'/categories/{created_category_id}', token=manager_token,
                           json={'name': f'Smoke {suffix} atualizada', 'color': '#654321'})
        check('manager atualiza categoria (200)', response.status_code == 200 and response.json().get('color') == '#654321', response.text)

        section('CRUD de usuários')
        new_email = f'smoke_{suffix}@email.com'
        response = request('POST', '/users', token=admin_token,
                           json={'name': 'Usuário Smoke', 'email': new_email, 'password': 'senha123', 'role': 'user'})
        check('admin cria usuário (201)', response.status_code == 201, response.text)
        created_user_id = response.json().get('id')
        check('criação de usuário não devolve senha', 'password' not in response.json() and 'password_hash' not in response.json())
        response = request('POST', '/users', token=admin_token,
                           json={'name': 'Duplicado', 'email': new_email, 'password': 'senha123'})
        check('email duplicado retorna 409', response.status_code == 409, response.text)

        new_login = login(new_email, 'senha123')
        check('usuário criado consegue logar', new_login.status_code == 200 and 'token' in new_login.json(), new_login.text)
        new_token = new_login.json().get('token')

        response = request('PUT', f'/users/{created_user_id}', token=admin_token,
                           json={'name': 'Usuário Smoke Atualizado', 'role': 'manager'})
        check('admin atualiza usuário (200)', response.status_code == 200 and response.json().get('role') == 'manager', response.text)

        section('CRUD de tasks')
        response = request('POST', '/tasks', token=new_token, json={
            'title': f'Smoke task {suffix}',
            'description': 'Criada pelo smoke test',
            'status': 'pending',
            'priority': 2,
            'user_id': created_user_id,
            'category_id': created_category_id,
            'due_date': '2026-12-31',
            'tags': ['smoke', 'e2e'],
        })
        check('cria task (201)', response.status_code == 201, response.text)
        created_task_id = response.json().get('id')
        task = response.json()
        check('task criada com tags normalizadas', task.get('tags') == ['smoke', 'e2e'], str(task.get('tags')))
        check('task criada resolve user_name e category_name',
              task.get('user_name') == 'Usuário Smoke Atualizado' and task.get('category_name', '').startswith(f'Smoke {suffix}'),
              f"{task.get('user_name')} / {task.get('category_name')}")

        response = request('GET', f'/tasks/{created_task_id}', token=new_token)
        check('detalha task criada (200)', response.status_code == 200 and response.json().get('id') == created_task_id, response.text)

        response = request('PUT', f'/tasks/{created_task_id}', token=new_token,
                           json={'status': 'done', 'priority': 1, 'description': 'Atualizada'})
        check('atualiza task (200)', response.status_code == 200
              and response.json().get('status') == 'done'
              and response.json().get('priority') == 1, response.text)

        response = request('GET', f'/users/{created_user_id}/tasks', token=new_token)
        check('tasks do usuário incluem a task criada', response.status_code == 200
              and any(t['id'] == created_task_id for t in response.json()), response.text)

        section('Validações e erros')
        response = request('POST', '/tasks', token=new_token, json={'title': 'ab'})
        check('título curto retorna 400', response.status_code == 400, response.text)
        response = request('POST', '/tasks', token=new_token, json={'title': 'Título válido', 'status': 'inexistente'})
        check('status inválido retorna 400', response.status_code == 400, response.text)
        response = request('POST', '/tasks', token=new_token, json={'title': 'Título válido', 'priority': 9})
        check('prioridade fora do intervalo retorna 400', response.status_code == 400, response.text)
        response = request('POST', '/tasks', token=new_token, json={'title': 'Título válido', 'due_date': '31/12/2026'})
        check('data em formato inválido retorna 400', response.status_code == 400, response.text)
        response = request('POST', '/tasks', token=new_token, json={'title': 'Título válido', 'user_id': 999999})
        check('user_id inexistente retorna 404', response.status_code == 404, response.text)
        response = request('GET', '/tasks/999999', token=admin_token)
        check('task inexistente retorna 404', response.status_code == 404, response.text)
        response = request('POST', '/login', json={})
        check('login sem dados retorna 400', response.status_code == 400, response.text)

        section('Remoção (cleanup)')
        response = request('DELETE', f'/tasks/{created_task_id}', token=new_token)
        check('deleta task (200)', response.status_code == 200, response.text)
        response = request('GET', f'/tasks/{created_task_id}', token=new_token)
        check('task deletada retorna 404', response.status_code == 404, response.text)
        created_task_id = None

        response = request('DELETE', f'/users/{created_user_id}', token=admin_token)
        check('deleta usuário (200)', response.status_code == 200, response.text)
        response = login(new_email, 'senha123')
        check('usuário deletado não loga mais (401)', response.status_code == 401, response.text)
        created_user_id = None

        response = request('DELETE', f'/categories/{created_category_id}', token=admin_token)
        check('deleta categoria (200)', response.status_code == 200, response.text)
        created_category_id = None

        section('Integridade após cleanup')
        response = request('GET', '/tasks', token=admin_token)
        check('tasks voltaram a 10', len(response.json()) == 10, f'recebido={len(response.json())}')
        response = request('GET', '/users', token=admin_token)
        check('usuários voltaram a 3', len(response.json()) == 3, f'recebido={len(response.json())}')
        response = request('GET', '/categories', token=admin_token)
        check('categorias voltaram a 4', len(response.json()) == 4, f'recebido={len(response.json())}')

    finally:
        # Remove resíduos caso alguma etapa tenha falhado no meio do caminho.
        try:
            admin_login = login('joao@email.com', '1234')
            if admin_login.status_code == 200:
                token = admin_login.json()['token']
                if created_task_id:
                    request('DELETE', f'/tasks/{created_task_id}', token=token)
                if created_user_id:
                    request('DELETE', f'/users/{created_user_id}', token=token)
                if created_category_id:
                    request('DELETE', f'/categories/{created_category_id}', token=token)
        except requests.RequestException:
            pass

    print(f'\nResultado: {passed} passaram, {failed} falharam')
    if failures:
        print('Falhas:')
        for failure in failures:
            print(f'  - {failure}')
    return 0 if failed == 0 else 1


if __name__ == '__main__':
    try:
        sys.exit(main())
    except requests.RequestException as error:
        print(f'ERRO: não foi possível conectar à API em {BASE_URL}: {error}')
        sys.exit(2)
