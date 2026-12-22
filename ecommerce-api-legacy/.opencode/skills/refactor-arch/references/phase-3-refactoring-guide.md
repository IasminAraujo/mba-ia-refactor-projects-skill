# Fase 3 — Guia de Refatoração e Validação

Este guia define como executar a refatoração aprovada na Fase 2 e como validar o resultado. Ele é agnóstico de linguagem, framework e banco de dados: traduza cada orientação para a stack e as convenções detectadas na Fase 1.

## Premissas

- A Fase 2 foi concluída, o relatório está disponível no contexto e o usuário confirmou a execução.
- Os achados do relatório são as transformações aprovadas.
- O comportamento observável dos endpoints originais deve ser preservado, salvo quando um achado aprovado exigir explicitamente mudança de contrato.

## Estrutura MVC alvo

Organize o projeto em unidades coesas por camada, adaptando nomes e localização às convenções da stack detectada. A estrutura deve tornar explícita a separação abaixo:

- **Configuração:** um módulo de configuração centraliza todas as configurações da aplicação, lidas de variáveis de ambiente, arquivo de ambiente ou cofre de segredos. Nenhum segredo, string de conexão, chave, porta ou parâmetro de ambiente fica literal no código de aplicação. Valores padrão só são permitidos para parâmetros não sensíveis e de desenvolvimento. Configurações obrigatórias ausentes devem causar falha explícita na inicialização.
- **Models:** abstraem os dados e o domínio (entidades, estruturas de dados e regras inerentes ao modelo), sem conter detalhes de transporte ou roteamento. A persistência fica isolada em repositórios/DAOs, conforme o playbook (P7).
- **Views/Routes:** em aplicações com renderização, as views cuidam da apresentação; em APIs, as rotas apenas declaram e registram os caminhos, métodos e middlewares, delegando para controllers. Não contêm regra de negócio nem acesso direto a dados.
- **Controllers:** concentram o fluxo da aplicação. Recebem a requisição, validam/adaptam a entrada, acionam serviços ou models, e traduzem o resultado para a resposta. Mantenha o controller fino, sem persistência direta nem regras de negócio complexas (P6); regras de negócio extraídas vão para serviços/casos de uso.
- **Tratamento de erros:** centralizado em um handler/middleware ou mecanismo equivalente do framework. Exceções específicas de validação, conflito, permissão, infraestrutura e desconhecidas são mapeadas para respostas adequadas; falhas são registradas sem expor detalhes internos ou dados sensíveis (P13). Quando o achado de respostas inconsistentes (P14) for aprovado, aplique o contrato único de sucesso/erro em todas as rotas.
- **Entry point:** um único ponto de entrada claro atua como composition root: carrega a configuração, compõe dependências (pool, repositórios, serviços, controllers), registra rotas, instala o tratamento de erros e inicia a aplicação. Sem lógica de negócio no entry point. Preserve o comando de inicialização documentado no projeto; se a estrutura exigir mudança, atualize documentação e scripts de inicialização.

## Ordem de execução

1. **Inventário de contratos:** liste todos os endpoints originais com método, rota, parâmetros/entrada, códigos de status e formato de resposta, usando o código, as fases anteriores e a documentação do projeto. Guarde essa lista para a validação.
2. **Estrutura alvo:** defina os diretórios/módulos de config, models, views/routes, controllers, serviços e tratamento de erros, e o novo entry point, respeitando as convenções da stack.
3. **Transformações aprovadas:** aplique os padrões do playbook correspondentes aos achados, na ordem de severidade (`CRÍTICO` → `ALTO` → `MÉDIO` → `BAIXO`). Garanta que os requisitos estruturais de MVC acima sejam atendidos mesmo quando não exista um achado específico para a camada.
4. **Preservação de comportamento:** mantenha os endpoints originais funcionando com os mesmos método, rota, status e formato de resposta. Só altere o contrato quando a transformação aprovada exigir; registre a diferença no relatório final.
5. **Limpeza:** remova imports, símbolos, arquivos e código morto substituídos pela nova estrutura, após confirmar ausência de referências.
6. **Configuração local para execução:** para validar, forneça as variáveis de ambiente necessárias ao processo de forma segura (por exemplo, arquivo de ambiente local fora do controle de versão ou variáveis definidas apenas no processo de validação). Disponibilize um arquivo de exemplo de variáveis sem valores reais e certifique-se de que segredos/camadas locais não sejam versionados. Não reintroduza literais sensíveis no código para fazer a aplicação subir.

## Validação obrigatória

Execute todas as verificações abaixo após a refatoração. Se qualquer uma falhar, corrija e repita até que todas passem.

### 1. Verificação estrutural

Confirme no código refatorado que existem e estão separados: módulo de configuração sem hardcoded, models para abstração de dados, views/routes para apresentação/roteamento, controllers no fluxo, tratamento de erros centralizado e entry point claro.

### 2. Boot da aplicação

- Instale dependências apenas se necessário e conforme o gerenciador já utilizado pelo projeto.
- Inicie a aplicação real pelo entry point/comando documentado, com a configuração de ambiente necessária.
- Acompanhe o log/processo e confirme que não houve erro fatal, exceção não tratada ou encerramento inesperado.
- Aguarde a aplicação ficar pronta (porta em escuta ou endpoint de saúde documentado) antes de testar.

### 3. Endpoints originais

- Com a aplicação em execução, envie requisições HTTP reais para cada endpoint do inventário, usando cliente HTTP disponível no ambiente.
- Verifique método, rota, código de status e estrutura/dados essenciais da resposta esperada.
- Cubra sucesso e, quando aplicável e previsto no contrato original, casos de erro previsíveis (recurso inexistente, entrada inválida, não autorizado).
- Para operações de escrita/destrutivas, use banco ou dados temporários, cópia do banco ou restaure o estado ao final para não corromper os dados do projeto.
- Registre o resultado por endpoint.

### 4. Reauditoria de anti-patterns

- Releia o código refatorado e percorra o catálogo inteiro, em modo somente leitura, aplicando as mesmas regras da Fase 2.
- Se houver achado remanescente, corrija e repita a validação.

### 5. Encerramento

- Finalize o processo da aplicação usado na validação e remova artefatos temporários criados para o teste.
- Só então imprima o relatório de conclusão no formato de `phase-3-output-template.md`.

## Falhas e bloqueios

- Se a aplicação não iniciar, leia o log, corrija a causa e repita a partir do boot.
- Se um endpoint divergir do contrato original ou retornar erro, corrija antes de concluir; não marque a validação como bem-sucedida.
- Se não for possível validar algo por limitação do ambiente, não declare a Fase 3 concluída com sucesso e informe o bloqueio ao usuário.
