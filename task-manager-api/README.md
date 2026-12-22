# task-manager-api

API de Task Manager em Python/Flask usada como entrada do desafio `refactor-arch`. O projeto segue a separação em camadas `config`, `models`, `repositories`, `services`, `controllers`, `routes`, `guards` e tratamento de erros centralizado em `errors.py`.

## Configuração

Copie `.env.example` para `.env` e defina os valores do ambiente. O arquivo `.env` não deve ser versionado.

- `SECRET_KEY` (obrigatória): chave usada para assinar os tokens de sessão. A aplicação não inicia sem ela.
- `DATABASE_URL` (opcional): string de conexão do banco. Padrão de desenvolvimento: `sqlite:///tasks.db`.
- `PASSWORD_HASH_METHOD` (opcional): método de hash de senha do Werkzeug. Padrão: `scrypt`.
- `TOKEN_MAX_AGE_SECONDS` (opcional): validade do token em segundos. Padrão: `86400`.
- `CORS_ORIGINS` (opcional): origens permitidas. Padrão: `*`.
- `HOST`, `PORT`, `DEBUG` (opcionais): configuração do servidor de desenvolvimento.

## Como rodar

```bash
pip install -r requirements.txt
cp .env.example .env   # e defina SECRET_KEY
python seed.py
python app.py
```

A aplicação sobe em `http://localhost:5000`. O `seed.py` popula o banco SQLite (`tasks.db`) com usuários, categorias e tasks de exemplo — **rode-o antes do primeiro boot**, caso contrário os endpoints vão retornar listas vazias. Bancos criados pela versão anterior, com hashes de senha MD5, precisam ser repovoados com `python seed.py` ou ter as senhas redefinidas, pois a API aceita apenas hashes adaptativos.

## Autenticação

Faça login em `POST /login` com `email` e `password` e envie o `token` retornado no cabeçalho `Authorization: Bearer <token>` nas demais rotas. Operações administrativas de usuários e escrita de categorias exigem papel `admin` (ou `manager`, conforme a rota).
