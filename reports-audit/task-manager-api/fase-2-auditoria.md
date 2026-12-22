RELATÓRIO DE AUDITORIA ARQUITETURAL
================================
Projeto: task-manager-api
Tecnologias:
  Python + Flask
Arquivos:
  15 analisados | ~1150 linhas de código

## Resumo
CRÍTICO: 7 | ALTO: 4 | MÉDIO: 13 | BAIXO: 10

## Achados

### [CRÍTICO] Credenciais e Segredos Embutidos no Código
Arquivo: app.py:13
Descrição: A chave secreta da aplicação está atribuída literalmente em app.config['SECRET_KEY'] com o valor 'super-secret-key-123' no código versionado.
Impacto: A chave fica exposta a qualquer pessoa com acesso ao repositório, pode ser usada para forjar sessões e tokens e exige rotação emergencial.
Recomendação: Remover o literal, obter o valor de configuração externa ou cofre de segredos, falhar na inicialização se ausente e rotacionar a chave exposta.

### [CRÍTICO] Exposição de Dados Sensíveis
Arquivo: models/user.py:16-25
Descrição: O método to_dict inclui o campo 'password' com o hash da senha, retornado por POST /users (routes/user_routes.py:85-86), GET /users/<int:user_id> (33-40), PUT /users/<int:user_id> (129) e POST /login (207-210).
Impacto: Qualquer cliente recebe o hash da senha em respostas de criação, consulta, atualização e login, facilitando ataque de força bruta e comprometimento de contas.
Recomendação: Usar representação de saída com allowlist de campos, remover o hash das respostas e nunca serializar credenciais.

### [CRÍTICO] Armazenamento Inseguro de Senhas / Criptografia Fraca
Arquivo: models/user.py:27-32
Descrição: set_password e check_password aplicam hashlib.md5 sem salt diretamente à senha, mecanismo usado em POST /users, PUT /users/<int:user_id>, POST /login e seed.py.
Impacto: Em caso de vazamento do armazenamento, as senhas são recuperáveis por dicionário e tabelas pré-computadas, comprometendo as contas.
Recomendação: Adotar hash adaptativo com salt único e custo configurável, comparar em tempo constante e migrar hashes legados no próximo login bem-sucedido.

### [CRÍTICO] Classe Deus / Método Deus
Arquivo: routes/report_routes.py:12-223
Descrição: O arquivo concentra dois domínios no mesmo módulo — agregação de relatórios (summary_report, user_report) e CRUD de categorias (get_categories, create_category, update_category, delete_category) — somando roteamento, validação manual, persistência direta via db.session e formatação.
Impacto: Relatórios e categorias mudam pelo mesmo arquivo, qualquer alteração afeta vários fluxos, impede testes isolados e aumenta o risco de regressão.
Recomendação: Decompor por domínio e por camada, separando rotas, serviços de relatório e de categoria e persistência.

### [CRÍTICO] Classe Deus / Método Deus
Arquivo: routes/task_routes.py:11-299
Descrição: O arquivo reúne roteamento de sete endpoints (tarefas, busca, estatísticas), validação de entrada, regras de negócio de atraso e taxa de conclusão, persistência directa com db.session, serialização manual e consultas a User e Category.
Impacto: Mudanças de regra, banco, validação ou formato de resposta afetam o mesmo arquivo; não há como testar regras sem simular requisição HTTP e qualquer alteração gera alto risco de regressão.
Recomendação: Decompor por domínio e camada, extraindo validação, regras de negócio, persistência e serialização das rotas.

### [CRÍTICO] Rotas Sensíveis sem Proteção
Arquivo: routes/user_routes.py:92-151
Descrição: Não existe middleware de autenticação ou autorização; PUT /users/<int:user_id> aceita role='admin' e active sem verificação (119-125), POST /users (52,71) permite criar administrador e DELETE /users/<int:user_id> (134-142) exclui o usuário e todas as suas tarefas.
Impacto: Qualquer cliente pode promover-se a administrador, alterar permissões ou destruir usuários e tarefas sem autenticação.
Recomendação: Aplicar guarda de autenticação e autorização por papel no servidor, restringindo a alteração de role e active e a exclusão a administradores.

### [CRÍTICO] Credenciais e Segredos Embutidos no Código
Arquivo: services/notification_service.py:7-10
Descrição: O construtor de NotificationService define literalmente email_user='taskmanager@gmail.com' e email_password='senha123', usados em server.login no envio de e-mails.
Impacto: As credenciais SMTP ficam expostas no repositório e permitem acesso indevido à conta de e-mail e envio de mensagens em nome do sistema.
Recomendação: Remover os literais, obter host, porta, usuário e senha de configuração externa ou cofre, falhar na inicialização se ausentes e rotacionar a senha exposta.

### [ALTO] Acoplamento Model–Persistência (sem Repository/DAO)
Arquivo: routes/report_routes.py:15
Descrição: As rotas acessam o banco diretamente sem Repository/DAO: Task.query.count (15), consultas por status e prioridade (19-28), Task.query.all (30), Task.query.filter_by dentro de laço (56), User.query.get (105) e db.session.add/commit/delete (183-184, 205, 218-219).
Impacto: Mudanças de esquema ou de armazenamento obrigam a alterar rotas, os testes dependem do banco e as consultas ficam espalhadas sem reutilização.
Recomendação: Introduzir Repository/DAO encapsulando consultas e mapeamento e fazer os controllers dependerem dessa camada.

### [ALTO] Acoplamento Model–Persistência (sem Repository/DAO)
Arquivo: routes/task_routes.py:14
Descrição: As rotas consultam e persistem diretamente com Task.query.all (14), User.query.get (42), Category.query.get (51), Task.query.get (67) e db.session.add/commit/delete (147-148, 218, 232), sem camada de persistência que isole o acesso a dados.
Impacto: Alterações no esquema afetam diretamente o fluxo de requisição, os testes exigem banco real e as consultas não são reutilizáveis.
Recomendação: Encapsular consultas e escrita em Repository/DAO e injetá-lo nos controllers.

### [ALTO] Acoplamento Model–Persistência (sem Repository/DAO)
Arquivo: routes/user_routes.py:12
Descrição: As rotas executam diretamente User.query.all (12), User.query.get (29), Task.query.filter_by (35) e db.session (81-82, 128, 145-146), enquanto os models misturam mapeamento ORM com regras de domínio como is_overdue e validate_status em models/task.py.
Impacto: A mudança do modelo de dados obriga a editar rotas e models com regras de domínio, fragilizando testes e manutenção.
Recomendação: Separar domínio e persistência com Repository/DAO, mantendo o mapeamento e as consultas encapsulados.

### [ALTO] Regras de Negócio em Controllers (Fat Controller)
Arquivo: routes/user_routes.py:134-151
Descrição: O controller decide e executa a exclusão em cascata apagando manualmente todas as tarefas do usuário antes de removê-lo (140-142) e concentra a verificação de credenciais e status ativo do login (197-205) em vez de delegar a um serviço.
Impacto: As regras não podem ser reutilizadas fora do HTTP nem testadas sem simular requisição; mudanças de negócio espalham-se pela camada de entrada.
Recomendação: Extrair serviços ou casos de uso para exclusão de usuário e autenticação, deixando o controller apenas com a adaptação HTTP.

### [MÉDIO] Uso de API Obsoleta (Deprecated)
Arquivo: models/category.py:11
Descrição: Potencialmente obsoleta: datetime.utcnow() é usado em models/category.py:11, models/task.py:15-16, models/user.py:14, routes/task_routes.py:31,72,215,285, routes/report_routes.py:35,42,45,71,133, routes/user_routes.py:172, services/notification_service.py:35, utils/helpers.py:38 e seed.py:66-74; a versão do Python não está declarada em requirements.txt, embora os artefatos compilados sejam cpython-314 (Python 3.14), onde datetime.utcnow() emite DeprecationWarning e está agendado para remoção.
Impacto: Risco de quebra em atualizações do interpretador e acúmulo de dívida técnica em modelos, rotas e scripts.
Recomendação: Substituir por datetime.now(timezone.utc) com armazenamento consistente em UTC, conforme a documentação da linguagem, com testes de regressão.

### [MÉDIO] Regras de Negócio Duplicadas
Arquivo: models/task.py:38-48
Descrição: A lista de status válidos e a faixa de prioridade 1 a 5 estão duplicadas em models/task.py:39,46, routes/task_routes.py:110,113,177,182 e utils/helpers.py:75,84,110; a regra de atraso (due_date anterior a agora com status diferente de done e cancelled) aparece em models/task.py:50-60, routes/task_routes.py:30-39,71-80,284-287, routes/user_routes.py:171-180 e routes/report_routes.py:34-37,132-135.
Impacto: Correções em uma cópia podem divergir das demais, gerando comportamento inconsistente entre endpoints e dados divergentes.
Recomendação: Centralizar validação de status e prioridade e o cálculo de atraso em um único componente de domínio e reutilizá-lo em todos os fluxos.

### [MÉDIO] Consultas N+1
Arquivo: routes/report_routes.py:56
Descrição: No laço sobre users (53-68), cada iteração executa Task.query.filter_by(user_id=u.id).all() (56); o mesmo padrão ocorre no laço sobre categorias (161-163), com Task.query.filter_by(category_id=c.id).count() por item.
Impacto: O número de consultas cresce proporcionalmente ao volume de usuários e categorias, aumentando latência e carga no banco.
Recomendação: Substituir por carregamento em lote ou agregação em consulta única, mantendo o número de consultas constante.

### [MÉDIO] Uso de API Obsoleta (Deprecated)
Arquivo: routes/report_routes.py:105
Descrição: Usa User.query.get (105, 192, 213), padrão legado repetido em routes/task_routes.py:67,117,122,158,188,195,227 e routes/user_routes.py:29,94,136,155,197; com flask-sqlalchemy==3.1.1 (SQLAlchemy 2.x), Query.get é API legada substituída por Session.get na documentação oficial.
Impacto: Risco de quebra em atualizações futuras do ORM e acúmulo de dívida técnica.
Recomendação: Migrar para o equivalente moderno Session.get documentado pela stack, com testes de regressão.

### [MÉDIO] Rotas Sensíveis sem Proteção
Arquivo: routes/report_routes.py:157-223
Descrição: Sem autenticação no servidor, /reports/summary (12), /reports/user/<int:user_id> (103) e o CRUD de categorias POST /categories (167), PUT /categories/<int:cat_id> (190) e DELETE /categories/<int:cat_id> (211) expõem dados consolidados de todos os usuários e permitem escrita e exclusão por qualquer cliente.
Impacto: Qualquer cliente pode ler relatórios globais e criar, alterar ou remover categorias sem autorização.
Recomendação: Aplicar guarda de autenticação e autorização por papel cobrindo os endpoints de relatório e de categorias.

### [MÉDIO] Ocultação de Erros / Exceções Genéricas
Arquivo: routes/report_routes.py:186-188
Descrição: create_category captura qualquer exceção com except: vazio (186), faz rollback e devolve {'error': 'Erro ao criar categoria'} 500 sem registrar a causa; update_category (207-209) e delete_category (221-223) repetem o padrão.
Impacto: Falhas reais ficam invisíveis, o diagnóstico é dificultado e o cliente recebe resposta genérica sem contexto.
Recomendação: Capturar exceções específicas, registrar a causa com contexto e centralizar o tratamento de erros.

### [MÉDIO] Validação de Entrada Ausente ou Inconsistente
Arquivo: routes/report_routes.py:196-197
Descrição: update_category lê request.get_json() sem verificar se o corpo é nulo ou inválido e avalia 'name' in data, causando TypeError e erro 500 quando o corpo está ausente; create_category (180) e update_category (202) aceitam color sem validar formato, embora is_valid_color exista em utils/helpers.py:52.
Impacto: Dados inválidos são persistidos e entradas malformadas causam erros internos previsíveis e respostas inconsistentes.
Recomendação: Validar o corpo JSON e os campos na fronteira com regras centralizadas e retornar erro de cliente antes da persistência.

### [MÉDIO] Consultas N+1
Arquivo: routes/task_routes.py:41-57
Descrição: No laço sobre tasks (16-59), cada item executa User.query.get(t.user_id) (42) e Category.query.get(t.category_id) (51), gerando duas consultas individuais por tarefa.
Impacto: O número de consultas cresce com o total de tarefas, elevando a latência e a carga no banco.
Recomendação: Substituir por carregamento antecipado ou junção em consulta única, mantendo o número de consultas constante.

### [MÉDIO] Ocultação de Erros / Exceções Genéricas
Arquivo: routes/task_routes.py:62-63
Descrição: get_tasks usa except: sem tipo, que captura qualquer falha e retorna {'error': 'Erro interno'} 500 sem registrar a causa; delete_task repete o padrão em 236-238.
Impacto: Erros de programação e de banco são mascarados como erro genérico, impossibilitando diagnóstico e correção rápida.
Recomendação: Capturar exceções específicas, registrar a causa com contexto e responder com o código adequado.

### [MÉDIO] Validação de Entrada Ausente ou Inconsistente
Arquivo: routes/task_routes.py:110-114
Descrição: create_task compara priority com < 1 e > 5 sem validar o tipo, causando TypeError e erro 500 quando priority chega como string; search_tasks converte priority e user_id com int() sem tratamento (261, 264) e update_task aplica len() ao title sem verificar tipo (167-170).
Impacto: Entradas inválidas provocam erros internos previsíveis e respostas inconsistentes em vez de erro de cliente.
Recomendação: Validar tipos e formatos na fronteira com regras centralizadas e retornar erro de cliente antes da regra de negócio.

### [MÉDIO] Consultas N+1
Arquivo: routes/user_routes.py:22
Descrição: get_users percorre todos os usuários (14-24) e calcula len(u.tasks) para cada um, disparando uma consulta lazy por usuário para o relacionamento tasks.
Impacto: O número de consultas cresce com o volume de usuários, aumentando a latência da listagem.
Recomendação: Substituir por carregamento em lote ou consulta agregada com contagem por usuário.

### [MÉDIO] Validação de Entrada Ausente ou Inconsistente
Arquivo: routes/user_routes.py:124-125
Descrição: update_user atribui active diretamente do JSON sem validar tipo booleano, aceita name vazio ou não textual (102-103) e create_user não valida o tipo de name (49,54-55).
Impacto: Dados inválidos são persistidos e podem causar erro interno ou violar a integridade do cadastro.
Recomendação: Validar tipo, obrigatoriedade e limites dos campos na fronteira, retornando erro 400 antes da persistência.

### [MÉDIO] Ocultação de Erros / Exceções Genéricas
Arquivo: routes/user_routes.py:130-132
Descrição: update_user usa except: sem tipo no commit, faz rollback e devolve {'error': 'Erro ao atualizar'} 500 sem registrar a causa; delete_user repete o padrão em 149-151.
Impacto: A causa real da falha é suprimida, dificultando o diagnóstico e escondendo problemas de integridade.
Recomendação: Capturar exceções específicas, registrar a causa com contexto e centralizar o tratamento de erros.

### [BAIXO] Imports Não Utilizados / Código Morto
Arquivo: app.py:7
Descrição: A linha import os, sys, json, datetime declara os, sys e json sem qualquer uso no arquivo; apenas datetime é referenciado em health().
Impacto: Ruído visual e falsa percepção de dependência.
Recomendação: Remover os imports sem uso após confirmar que não há referência indireta.

### [BAIXO] Imports Não Utilizados / Código Morto
Arquivo: models/task.py:3
Descrição: import json não é referenciado em nenhum ponto do arquivo.
Impacto: Ruído visual e manutenção desnecessária.
Recomendação: Remover o import sem uso.

### [BAIXO] Imports Não Utilizados / Código Morto
Arquivo: routes/report_routes.py:7-8
Descrição: format_date e calculate_percentage são importados de utils.helpers na linha 7 e nunca chamados no arquivo; import json na linha 8 também não é utilizado.
Impacto: Ruído visual e falsa percepção de dependência.
Recomendação: Remover os imports sem uso após confirmar ausência de referência indireta.

### [BAIXO] Nomes Pouco Expressivos
Arquivo: routes/report_routes.py:24-28
Descrição: As variáveis p1, p2, p3, p4 e p5 representam contagens por nível de prioridade sem revelar o domínio; o arquivo também usa u, c e t para usuário, categoria e tarefa (33, 55, 161).
Impacto: Leitura e manutenção mais lentas e maior chance de uso incorreto das variáveis.
Recomendação: Renomear os símbolos para nomes que revelem intenção e domínio.

### [BAIXO] Imports Não Utilizados / Código Morto
Arquivo: routes/task_routes.py:7
Descrição: import json, os, sys, time declara quatro módulos que não são referenciados no arquivo.
Impacto: Ruído visual e falsa percepção de dependência.
Recomendação: Remover os imports sem uso.

### [BAIXO] Aninhamento Excessivo / Callback Hell
Arquivo: routes/task_routes.py:30-39
Descrição: O cálculo de overdue dentro do laço de get_tasks aninha quatro níveis de if/else (30-39), padrão repetido em get_task (71-80) e task_stats (284-287).
Impacto: Baixa legibilidade e dificuldade de alterar ou testar a regra.
Recomendação: Extrair a regra para uma função única e reduzir o aninhamento com retornos antecipados.

### [BAIXO] Números Mágicos e Literais Espalhados
Arquivo: routes/task_routes.py:96-114
Descrição: Os limites 3, 200, 1 e 5 aparecem como literais nas validações de título e prioridade (96, 99, 113, 167-170, 177, 182-183), assim como 100 e 2 no cálculo de completion_rate (296); as constantes MIN_TITLE_LENGTH, MAX_TITLE_LENGTH, VALID_STATUSES e DEFAULT_PRIORITY existem em utils/helpers.py:110-116 sem uso.
Impacto: Alterações de regra exigem busca manual e favorecem valores divergentes.
Recomendação: Extrair constantes nomeadas em um único local e reutilizá-las nos pontos de decisão.

### [BAIXO] Respostas de API Inconsistentes
Arquivo: routes/task_routes.py:266-271
Descrição: GET /tasks/search retorna task.to_dict() sem os campos overdue, user_name e category_name presentes em GET /tasks (16-61), enquanto GET /tasks/<int:task_id> (69-80) inclui overdue mas não user_name e category_name e GET /users/<int:user_id>/tasks (routes/user_routes.py:161-181) usa outro subconjunto de campos.
Impacto: O cliente precisa tratar cada rota de leitura de forma diferente, aumentando a chance de defeitos na integração.
Recomendação: Adotar um contrato único de resposta para tarefas e centralizar a serialização em uma representação padronizada.

### [BAIXO] Imports Não Utilizados / Código Morto
Arquivo: routes/user_routes.py:6
Descrição: import hashlib, json, re declara hashlib e json sem uso no arquivo; apenas re é utilizado.
Impacto: Ruído visual e falsa percepção de dependência.
Recomendação: Remover os imports sem uso.

### [BAIXO] Imports Não Utilizados / Código Morto
Arquivo: utils/helpers.py:3-7
Descrição: Os imports os, json, sys, math e hashlib (3-7) não são usados e as funções format_date, calculate_percentage, validate_email, sanitize_string, generate_id, log_action, is_valid_color e process_task_data, além das constantes VALID_STATUSES, VALID_ROLES, MAX_TITLE_LENGTH, MIN_TITLE_LENGTH, MIN_PASSWORD_LENGTH, DEFAULT_PRIORITY e DEFAULT_COLOR (110-116), não têm referência no projeto, exceto parse_date usada apenas por process_task_data.
Impacto: Ruído visual, falsa percepção de dependência e manutenção de código sem uso.
Recomendação: Remover imports, funções e constantes sem uso após confirmar que não há referência indireta.

================================
Total: 34 achados
================================

Fase 2 concluída. Prosseguir com a refatoração (Fase 3)? [s/n] >
