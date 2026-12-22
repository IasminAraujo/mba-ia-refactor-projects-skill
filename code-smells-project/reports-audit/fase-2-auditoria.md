RELATÓRIO DE AUDITORIA ARQUITETURAL
================================
Projeto: code-smells-project
Tecnologias:
  Python + Flask 3.1.1
Arquivos:
  4 analisados | ~800 linhas de código

## Resumo
CRÍTICO: 11 | ALTO: 4 | MÉDIO: 7 | BAIXO: 5

## Achados

### [CRÍTICO] Classe Deus / Método Deus
Arquivo: app.py:6-78
Descrição: app.py concentra configuração da aplicação, registro de todas as rotas, handler raiz, persistência direta com DELETE em reset_database (47-57) e execução de SQL arbitrário em executar_query (59-78).
Impacto: qualquer mudança de configuração, rota ou persistência afeta o mesmo arquivo; impossível testar cada responsabilidade em isolamento e alto risco de regressão.
Recomendação: decompor por camada e domínio, mantendo app.py apenas como ponto de composição e registro de rotas.

### [CRÍTICO] Credenciais e Segredos Embutidos no Código
Arquivo: app.py:7
Descrição: a chave SECRET_KEY está embutida literalmente em app.config como minha-chave-super-secreta-123 e também é devolvida por /health.
Impacto: exposição da chave pelo versionamento e por respostas da API, dificuldade de rotação e risco de comprometimento de sessões e assinaturas.
Recomendação: externalizar a chave em configuração externa ou cofre de segredos, falhar na inicialização se ausente e rotacionar o valor exposto.

### [CRÍTICO] Rotas Sensíveis sem Proteção
Arquivo: app.py:47-78
Descrição: as rotas /admin/reset-db (47-57), que executa exclusão em massa, e /admin/query (59-78), que executa SQL arbitrário, não possuem autenticação nem autorização no servidor; as rotas /usuarios (18-19) também ficam sem proteção e expõem dados sensíveis.
Impacto: qualquer cliente pode apagar todos os dados, executar comandos SQL arbitrários e acessar dados de usuários sem privilégio.
Recomendação: aplicar guarda de autenticação e autorização por papel no servidor em todas as rotas administrativas e sensíveis.

### [CRÍTICO] Injeção de SQL
Arquivo: app.py:59-78
Descrição: a rota /admin/query recebe o campo sql do corpo da requisição e o executa diretamente com cursor.execute(query) na linha 69, sem parametrização nem allowlist.
Impacto: leitura, alteração ou exclusão de qualquer tabela e execução de comandos arbitrários por qualquer cliente da API.
Recomendação: remover a execução de SQL arbitrário, expor casos de uso específicos com consultas parametrizadas em repositórios e restringir identificadores dinâmicos a allowlist.

### [CRÍTICO] Classe Deus / Método Deus
Arquivo: controllers.py:1-292
Descrição: controllers.py acumula adaptação HTTP, validação de domínio, regras de negócio, notificações simuladas de e-mail, SMS e push e acesso direto ao banco em health_check (264-292) para produtos, usuários, autenticação, pedidos e relatórios.
Impacto: regras e integrações ficam presas à camada HTTP, não podem ser testadas sem requisição e qualquer mudança de domínio afeta um arquivo com múltiplas razões para mudar.
Recomendação: decompor por domínio e camada, extraindo serviços, validações, integrações e consultas para unidades coesas.

### [CRÍTICO] Exposição de Dados Sensíveis
Arquivo: controllers.py:289
Descrição: health_check retorna secret_key, db_path e debug nas linhas 276-290, e os logs de criar_usuario e login imprimem o email do usuário nas linhas 161, 179 e 182.
Impacto: credenciais e dados pessoais vazam em respostas de diagnóstico e logs, facilitando acesso indevido e escalonamento de privilégio.
Recomendação: usar representação de saída com allowlist, remover segredos de diagnósticos e sanitizar logs com identificadores não sensíveis.

### [CRÍTICO] Credenciais e Segredos Embutidos no Código
Arquivo: database.py:75-83
Descrição: database.py carrega na inicialização usuários de exemplo com senhas literais admin123, 123456 e senha123 para admin@loja.com, joao@email.com e maria@email.com.
Impacto: credenciais padrão conhecidas ficam expostas no código e permitem acesso indevido às contas criadas em qualquer instalação.
Recomendação: remover as credenciais literais, provisionar usuários por configuração externa ou cofre de segredos e rotacionar as senhas expostas.

### [CRÍTICO] Classe Deus / Método Deus
Arquivo: models.py:1-314
Descrição: models.py concentra acesso SQL e regras de negócio de produtos, usuários, pedidos e relatórios, incluindo cálculo de total, controle de estoque e cálculo de descontos.
Impacto: mudanças de esquema, domínio ou relatório afetam o mesmo arquivo; domínio não pode ser testado sem banco e qualquer alteração gera alto risco de regressão.
Recomendação: decompor por domínio e separar modelos de domínio, persistência e serviços.

### [CRÍTICO] Injeção de SQL
Arquivo: models.py:28
Descrição: consultas montadas por concatenação de entradas em get_produto_por_id (28), criar_produto (47-50), atualizar_produto (57-61), deletar_produto (68), get_usuario_por_id (92), login_usuario (109-111), criar_usuario (126-129), criar_pedido (139-166), get_pedidos_usuario (174-193), get_todos_pedidos (220-225), atualizar_status_pedido (279-281) e buscar_produtos (289-297).
Impacto: leitura, alteração ou exclusão indevida de dados, bypass de autenticação por meio de login_usuario e execução de comandos arbitrários.
Recomendação: parametrizar todas as consultas com marcadores e valores vinculados e encapsular o acesso a dados em repositórios.

### [CRÍTICO] Exposição de Dados Sensíveis
Arquivo: models.py:83
Descrição: get_todos_usuarios (linha 83) e get_usuario_por_id (linha 99) incluem o campo senha nos objetos retornados, que são serializados por /usuarios e /usuarios/<id> em controllers.py:128-144.
Impacto: as senhas dos usuários são devolvidas em texto puro nas respostas da API, permitindo comprometimento de todas as contas.
Recomendação: usar representação de saída com allowlist sem senha e nunca serializar credenciais.

### [CRÍTICO] Armazenamento Inseguro de Senhas / Criptografia Fraca
Arquivo: models.py:105-131
Descrição: login_usuario compara a senha em texto puro diretamente na consulta SQL (109-111) e criar_usuario grava a senha literal recebida no banco (126-129), sem hash com salt.
Impacto: vazamento do armazenamento revela todas as senhas, sujeitas a recuperação imediata e reutilização em outras contas.
Recomendação: armazenar e verificar senhas com algoritmo de hash adaptativo com salt único e custo configurável, migrando hashes legados no próximo login.

### [ALTO] Regras de Negócio em Controllers (Fat Controller)
Arquivo: app.py:47-78
Descrição: as funções de rota reset_database (47-57) e executar_query (59-78) executam diretamente comandos SQL de escrita e consulta, commits e decisões de operação administrativa na camada de entrada.
Impacto: operações de persistência não podem ser reutilizadas nem testadas fora do HTTP, e mudanças de negócio ou banco alteram diretamente as rotas.
Recomendação: extrair casos de uso e repositórios para operações administrativas, deixando as rotas apenas para adaptação HTTP.

### [ALTO] Acoplamento Forte / Ausência de Injeção de Dependência
Arquivo: controllers.py:1-3
Descrição: controllers.py importa e chama diretamente o módulo concreto models e a função global get_db, sem receber dependências por construtor ou parâmetro.
Impacto: testes exigem banco SQLite real, não é possível substituir persistência ou serviços e qualquer mudança em models propaga-se por todos os controllers.
Recomendação: depender de abstrações de serviços e repositórios recebidas por injeção e centralizar a composição no ponto de entrada.

### [ALTO] Regras de Negócio em Controllers (Fat Controller)
Arquivo: controllers.py:24-62
Descrição: criar_produto (28-54) e atualizar_produto (72-90) decidem regras de domínio e limites; criar_pedido (188-220) orquestra persistência e dispara notificações de e-mail, SMS e push; atualizar_status_pedido (237-255) decide transição e notificações; health_check (264-292) consulta o banco diretamente.
Impacto: regras de negócio não podem ser reutilizadas fora do HTTP nem testadas sem simular requisição, e alterações de domínio espalham-se pela camada de entrada.
Recomendação: extrair um serviço ou caso de uso por operação de negócio e manter os controllers apenas como adaptação HTTP.

### [ALTO] Acoplamento Model–Persistência (sem Repository/DAO)
Arquivo: models.py:133-169
Descrição: criar_pedido (133-169) e relatorio_vendas (235-273) misturam regras de negócio de estoque, total e desconto com comandos SQL e commits executados diretamente via get_db, sem Repository ou DAO.
Impacto: alterações de esquema afetam o domínio, testes exigem banco real e não há isolamento reutilizável para consultas e mapeamento.
Recomendação: separar domínio e persistência com repositórios por agregado e coordenar operações de escrita por unidade de trabalho.

### [MÉDIO] Rotas Sensíveis sem Proteção
Arquivo: app.py:14-28
Descrição: rotas de escrita privilegiada de produtos (14-16), criação de usuário (20), criação de pedidos (23), atualização de status (26) e o relatório /relatorios/vendas (28) não possuem autenticação nem autorização no servidor.
Impacto: qualquer cliente pode criar, alterar ou excluir recursos e consultar relatórios sem privilégio.
Recomendação: aplicar guarda de autenticação e autorização por permissão ou papel no servidor em todas as rotas privilegiadas.

### [MÉDIO] Ocultação de Erros / Exceções Genéricas
Arquivo: app.py:77-78
Descrição: executar_query captura qualquer exceção com except Exception e devolve status 500 com str(e) no corpo da resposta, sem registrar contexto nem distinguir erro de entrada de falha interna.
Impacto: detalhes internos do banco são expostos ao cliente e falhas reais ficam sem diagnóstico adequado.
Recomendação: capturar exceções específicas, registrar a causa com contexto e responder com código padronizado sem expor detalhes internos.

### [MÉDIO] Ocultação de Erros / Exceções Genéricas
Arquivo: controllers.py:10-12
Descrição: todos os handlers capturam exceções genéricas com except Exception e retornam {"erro": str(e)} com status 500, como em 10-12, 21-22, 60-62, 95-96, 108-109, 125-126, 133-134, 143-144, 164-165, 185-186, 218-220, 226-227, 234-235, 254-255, 261-262 e 291-292.
Impacto: erros de validação e de infraestrutura viram 500 indistintamente, detalhes internos vazam e falhas reais passam despercebidas.
Recomendação: capturar exceções específicas, registrar a causa com contexto e centralizar o tratamento de erros com respostas adequadas.

### [MÉDIO] Regras de Negócio Duplicadas
Arquivo: controllers.py:28-54
Descrição: a validação de produto está duplicada entre criar_produto (28-54) e atualizar_produto (72-90), com divergência porque a atualização não valida tamanho do nome nem categoria; a montagem de pedidos com itens também está duplicada entre get_pedidos_usuario (models.py:177-200) e get_todos_pedidos (models.py:209-232).
Impacto: correções exigem alterar várias cópias e as implementações já divergem, permitindo persistir dados inválidos pela atualização.
Recomendação: centralizar validação e montagem de regras em componentes únicos de domínio reutilizados por todos os fluxos.

### [MÉDIO] Validação de Entrada Ausente ou Inconsistente
Arquivo: controllers.py:195-203
Descrição: criar_pedido aceita itens sem validar produto_id, quantidade ou positividade, permitindo KeyError e quantidade negativa que aumenta estoque; buscar_produtos (118-121) converte preço com float sem tratar valor inválido, gerando 500; atualizar_status_pedido (239-243) não valida corpo nulo nem existência do pedido.
Impacto: dados inválidos chegam à persistência, estoque pode ser corrompido e entradas malformadas produzem erros internos previsíveis.
Recomendação: validar a entrada na fronteira com regras únicas e reutilizáveis, retornando erro de cliente antes da regra de negócio e da persistência.

### [MÉDIO] Conexão Global Compartilhada
Arquivo: database.py:4-11
Descrição: db_connection é uma conexão SQLite global única criada por get_db com check_same_thread=False, reutilizada por todas as requisições e nunca fechada nem isolada por unidade de trabalho.
Impacto: operações concorrentes compartilham transações, podem interferir entre si e causar falhas intermitentes ou dados inconsistentes.
Recomendação: usar pool ou conexão com escopo por unidade de trabalho, aberta e fechada no ciclo da operação e injetada nos componentes.

### [MÉDIO] Consultas N+1
Arquivo: models.py:139-146
Descrição: criar_pedido executa SELECT de produto por item no primeiro laço (140) e novo SELECT de preço por item no segundo laço (155); get_pedidos_usuario (177-200) e get_todos_pedidos (209-232) consultam itens e produtos dentro de laços para cada pedido e item.
Impacto: o número de consultas cresce proporcionalmente a pedidos e itens, aumentando latência e carga no banco.
Recomendação: substituir os laços por carregamento em lote ou junção que retorne pedidos, itens e produtos com número constante de consultas.

### [BAIXO] Respostas de API Inconsistentes
Arquivo: controllers.py:14-22
Descrição: sucessos alternam entre dados/sucesso (9, 58, 124, 162), apenas sucesso/mensagem (93, 107, 252) e envelope próprio em health_check (276-290); erros retornam sucesso:false (20, 183) ou apenas erro (29-54, 158, 243), e /admin/query retorna erro/500 com detalhes em app.py:77-78.
Impacto: clientes precisam tratar cada rota de forma diferente e podem interpretar incorretamente sucesso e erro.
Recomendação: adotar contrato único de sucesso e erro com códigos de status coerentes e handler centralizado que produza o padrão.

### [BAIXO] Números Mágicos e Literais Espalhados
Arquivo: controllers.py:43-54
Descrição: limites e listas de domínio aparecem como literais no meio da lógica em criar_produto (43-54), como zero para preço e estoque, 2 e 200 para tamanho do nome e categorias_validas local; a lista de status válidos também é inline em atualizar_status_pedido (242).
Impacto: alterar uma regra exige busca manual no código, com risco de valores divergentes entre fluxos.
Recomendação: extrair constantes nomeadas em um único local e reutilizá-las nos pontos de decisão.

### [BAIXO] Imports Não Utilizados / Código Morto
Arquivo: database.py:2
Descrição: o módulo os é importado na linha 2 e não é referenciado em nenhum ponto de database.py.
Impacto: ruído visual e falsa percepção de dependência, aumentando a manutenção desnecessária.
Recomendação: remover o import não utilizado após confirmar ausência de referência indireta.

### [BAIXO] Imports Não Utilizados / Código Morto
Arquivo: models.py:2
Descrição: o módulo sqlite3 é importado na linha 2 e não é referenciado em nenhum ponto de models.py.
Impacto: ruído visual e falsa percepção de dependência, aumentando a manutenção desnecessária.
Recomendação: remover o import não utilizado após confirmar ausência de referência indireta.

### [BAIXO] Números Mágicos e Literais Espalhados
Arquivo: models.py:256-262
Descrição: a regra de desconto em relatorio_vendas usa os limites 10000, 5000 e 1000 e as taxas 0.1, 0.05 e 0.02 como literais sem constantes nomeadas.
Impacto: alterar a política de desconto exige busca manual e favorece valores divergentes e interpretação ambígua da regra.
Recomendação: extrair constantes nomeadas para limites e taxas em um único local e reutilizá-las no cálculo.

================================
Total: 27 achados
================================

Fase 2 concluída. Prosseguir com a refatoração (Fase 3)? [s/n] >
