# code-smells-project

API de E-commerce em Python/Flask usada como entrada do desafio `refactor-arch`.

## Como rodar

```bash
pip install -r requirements.txt
```

Configure as variáveis de ambiente a partir de `.env.example` (não versione o arquivo `.env`) e inicie:

```bash
python app.py
```

`SECRET_KEY` é obrigatória. As demais variáveis (`DB_PATH`, `HOST`, `PORT`, `FLASK_DEBUG`, `APP_ENV` e, opcionalmente, `SEED_ADMIN_EMAIL`/`SEED_ADMIN_PASSWORD`) têm valores padrão de desenvolvimento descritos em `.env.example`.

A aplicação sobe em `http://localhost:5000`. O banco SQLite (`loja.db`) é criado automaticamente no primeiro boot, já com produtos de exemplo. Rotas de escrita, listagem de usuários, relatórios e administração exigem sessão autenticada via `POST /login`; rotas administrativas exigem usuário do tipo `admin`.
