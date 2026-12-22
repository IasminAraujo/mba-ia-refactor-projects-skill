"""Script para popular o banco com dados iniciais."""
from datetime import timedelta

from app import app
from models.category import Category
from models.task import Task
from models.user import User
from repositories.category_repository import CategoryRepository
from repositories.task_repository import TaskRepository
from repositories.user_repository import UserRepository
from utils.dates import utcnow


def seed_data():
    with app.app_context():
        user_repository = UserRepository()
        category_repository = CategoryRepository()
        task_repository = TaskRepository()

        task_repository.delete_all()
        user_repository.delete_all()
        category_repository.delete_all()
        user_repository.commit()

        now = utcnow()

        admin_user = User(name='João Silva', email='joao@email.com', role='admin')
        admin_user.set_password('1234')
        user_repository.add(admin_user)

        regular_user = User(name='Maria Santos', email='maria@email.com', role='user')
        regular_user.set_password('abcd')
        user_repository.add(regular_user)

        manager_user = User(name='Pedro Oliveira', email='pedro@email.com', role='manager')
        manager_user.set_password('pass')
        user_repository.add(manager_user)
        user_repository.commit()

        backend_category = Category(name='Backend', description='Tarefas de backend', color='#3498db')
        category_repository.add(backend_category)

        frontend_category = Category(name='Frontend', description='Tarefas de frontend', color='#2ecc71')
        category_repository.add(frontend_category)

        devops_category = Category(name='DevOps', description='Tarefas de infraestrutura', color='#e74c3c')
        category_repository.add(devops_category)

        bug_category = Category(name='Bug', description='Correção de bugs', color='#e67e22')
        category_repository.add(bug_category)
        category_repository.commit()

        tasks_data = [
            {'title': 'Implementar autenticação JWT', 'description': 'Adicionar autenticação real com JWT', 'status': 'pending', 'priority': 1, 'user_id': admin_user.id, 'category_id': backend_category.id, 'due_date': now - timedelta(days=3)},
            {'title': 'Criar tela de login', 'description': 'Tela de login responsiva', 'status': 'in_progress', 'priority': 2, 'user_id': regular_user.id, 'category_id': frontend_category.id, 'due_date': now + timedelta(days=5)},
            {'title': 'Configurar CI/CD', 'description': 'Pipeline com GitHub Actions', 'status': 'done', 'priority': 2, 'user_id': manager_user.id, 'category_id': devops_category.id, 'tags': 'devops,ci,github'},
            {'title': 'Corrigir bug no filtro de busca', 'description': 'Filtro não funciona com caracteres especiais', 'status': 'pending', 'priority': 1, 'user_id': admin_user.id, 'category_id': bug_category.id, 'due_date': now - timedelta(days=1)},
            {'title': 'Adicionar paginação na API', 'description': 'Endpoints retornam todos os registros', 'status': 'pending', 'priority': 3, 'user_id': admin_user.id, 'category_id': backend_category.id, 'due_date': now + timedelta(days=10)},
            {'title': 'Escrever testes unitários', 'description': 'Cobertura mínima de 80%', 'status': 'pending', 'priority': 2, 'user_id': regular_user.id, 'category_id': backend_category.id},
            {'title': 'Documentar API com Swagger', 'description': 'Gerar documentação automática', 'status': 'cancelled', 'priority': 4, 'user_id': manager_user.id, 'category_id': backend_category.id},
            {'title': 'Refatorar models', 'description': 'Melhorar organização dos models', 'status': 'in_progress', 'priority': 3, 'user_id': regular_user.id, 'category_id': backend_category.id, 'tags': 'refactor,tech-debt'},
            {'title': 'Configurar monitoramento', 'description': 'Prometheus + Grafana', 'status': 'pending', 'priority': 4, 'user_id': manager_user.id, 'category_id': devops_category.id, 'due_date': now + timedelta(days=20)},
            {'title': 'Melhorar validações de input', 'description': 'Usar marshmallow ou pydantic', 'status': 'pending', 'priority': 3, 'user_id': admin_user.id, 'category_id': backend_category.id, 'tags': 'improvement,validation'},
        ]

        for task_data in tasks_data:
            task = Task(
                title=task_data['title'],
                description=task_data['description'],
                status=task_data['status'],
                priority=task_data['priority'],
                user_id=task_data['user_id'],
                category_id=task_data['category_id'],
                due_date=task_data.get('due_date'),
                tags=task_data.get('tags'),
            )
            task_repository.add(task)
        task_repository.commit()

        print('Seed concluído com sucesso!')
        print(f'  {user_repository.count()} usuários')
        print(f'  {category_repository.count()} categorias')
        print(f'  {task_repository.count()} tasks')


if __name__ == '__main__':
    seed_data()
