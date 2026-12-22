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

## Evidências dos endpoints

Com a aplicação rodando, execute:

```powershell
.\evidencias.ps1
# ou apontando para outra URL:
.\evidencias.ps1 -BaseUrl http://localhost:5000
```

O script testa via HTTP os endpoints públicos, autenticação/autorização, CRUD de produtos, usuários, pedidos e relatório, exibindo um resumo no console e salvando o log em `evidencias\evidencia-AAAAMMDD-HHmmss.txt`.

Ele cria um usuário, um pedido e um produto temporário. O produto temporário é removido e o estoque do produto usado no pedido é restaurado ao final; usuário e pedido criados permanecem, pois a API não possui rotas de exclusão para eles. Use `-ExecutarResetAdmin` somente contra um banco temporário, pois o reset administrativo apaga todos os dados.
