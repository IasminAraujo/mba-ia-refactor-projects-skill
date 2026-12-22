# ecommerce-api-legacy

LMS API (com fluxo de checkout) em Node.js/Express, organizada em MVC com configuração centralizada, models, repositórios, serviços, controllers, rotas e tratamento de erros centralizado.

## Configuração

A aplicação lê as configurações de variáveis de ambiente e falha na inicialização se alguma variável obrigatória estiver ausente. Use `.env.example` como referência e defina as variáveis no ambiente do processo.

Obrigatórias: `DB_USER`, `DB_PASS`, `PAYMENT_GATEWAY_KEY`, `SMTP_USER`, `ADMIN_API_KEY`, `SEED_USER_PASSWORD`.

Opcionais (valores padrão de desenvolvimento): `PORT` (3000), `DATABASE_URI` (SQLite em memória compartilhada), `DB_POOL_SIZE` (5), `PASSWORD_HASH_COST` (16384).

## Como rodar

```bash
npm install
npm start
```

Exemplo no PowerShell:

```powershell
$env:DB_USER="usuario_dev"
$env:DB_PASS="senha_dev"
$env:PAYMENT_GATEWAY_KEY="chave_gateway_dev"
$env:SMTP_USER="no-reply@exemplo.com"
$env:ADMIN_API_KEY="chave_admin_dev"
$env:SEED_USER_PASSWORD="senha_seed_dev"
npm start
```

A aplicação sobe em `http://localhost:3000`. O banco SQLite é em memória e já carrega seeds automaticamente no boot. As rotas administrativas exigem o header `Authorization: Bearer <ADMIN_API_KEY>`.

Exemplos de requisições estão em `api.http`.
