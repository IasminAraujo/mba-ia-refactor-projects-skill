# Catálogo de Anti-Patterns

Este catálogo é a única fonte de achados da Fase 2. Todo achado do relatório precisa corresponder a um anti-pattern abaixo e ter evidência verificável em um arquivo-fonte do projeto analisado.

- Severidades e regras de escalonamento: `severity-rubric.md`.
- Transformações correspondentes: `refactoring-playbook.md`.
- Formato do relatório: `phase-2-output-template.md`.

As descrições, impactos e recomendações de cada entrada são orientações de redação. O agente deve adaptá-las à evidência concreta encontrada, mantendo o título canônico do anti-pattern.

## Índice

| ID | Anti-pattern | Severidade base | Transformação |
|---|---|---|---|
| C1 | Credenciais e Segredos Embutidos no Código | CRÍTICO | P1 |
| C2 | Injeção de SQL | CRÍTICO | P2 |
| C3 | Classe Deus / Método Deus | CRÍTICO | P3 |
| C4 | Armazenamento Inseguro de Senhas / Criptografia Fraca | CRÍTICO | P4 |
| C5 | Exposição de Dados Sensíveis | CRÍTICO | P5 |
| H1 | Regras de Negócio em Controllers (Fat Controller) | ALTO | P6 |
| H2 | Acoplamento Model–Persistência (sem Repository/DAO) | ALTO | P7 |
| H3 | Estado Global Mutável | ALTO | P8 |
| H4 | Acoplamento Forte / Ausência de Injeção de Dependência | ALTO | P8 |
| M1 | Rotas Sensíveis sem Proteção | MÉDIO | P9 |
| M2 | Conexão Global Compartilhada | MÉDIO | P8 |
| M3 | Consultas N+1 | MÉDIO | P10 |
| M4 | Regras de Negócio Duplicadas | MÉDIO | P11 |
| M5 | Validação de Entrada Ausente ou Inconsistente | MÉDIO | P11 |
| M6 | Uso de API Obsoleta (Deprecated) | MÉDIO | P12 |
| M7 | Ocultação de Erros / Exceções Genéricas | MÉDIO | P13 |
| L1 | Nomes Pouco Expressivos | BAIXO | P15 |
| L2 | Números Mágicos e Literais Espalhados | BAIXO | P15 |
| L3 | Respostas de API Inconsistentes | BAIXO | P14 |
| L4 | Imports Não Utilizados / Código Morto | BAIXO | P16 |
| L5 | Aninhamento Excessivo / Callback Hell | BAIXO | P16 |

---

## CRÍTICO

### C1 — Credenciais e Segredos Embutidos no Código

- **Severidade base:** CRÍTICO
- **Princípio violado:** Segurança; separação entre segredos/configuração e código-fonte.
- **Sinais:**
  - Senhas, chaves secretas, tokens, chaves de API, credenciais de banco, credenciais de e-mail ou strings de conexão com segredo atribuídas literalmente em código versionado.
  - Valores padrão de produção usados como fallback quando uma variável de ambiente não existe.
  - Segredos expostos em constantes de configuração, dados de exemplo carregados na inicialização ou respostas de diagnóstico.
- **Evidência mínima:** literal sensível presente em arquivo-fonte do projeto, com identificador e linha.
- **Não reportar quando:** o valor é lido de variável de ambiente, cofre de segredos ou serviço equivalente; ou é um placeholder vazio/explicitamente fictício em arquivo de exemplo.
- **Orientação de redação:**
  - `Descrição`: identificar qual segredo está embutido, o nome do campo/constante e onde ele é usado.
  - `Impacto`: exposição do segredo pelo versionamento, logs ou distribuição do código; dificuldade de rotação; risco de acesso indevido.
  - `Recomendação`: remover o literal, obter o valor de configuração externa/cofre de segredos, falhar na inicialização se ausente e rotacionar o segredo exposto.
- **Transformação:** P1 — Externalizar segredos e configuração.

### C2 — Injeção de SQL

- **Severidade base:** CRÍTICO
- **Princípio violado:** Segurança; separação entre entrada externa e comandos de persistência.
- **Sinais:**
  - Concatenação ou interpolação de entrada externa em comandos SQL.
  - Filtros, ordenação, nomes de coluna ou limites montados dinamicamente sem allowlist.
  - Endpoint que recebe e executa SQL arbitrário.
  - Consulta nativa montada por string mesmo dentro de uma camada de acesso a dados.
- **Evidência mínima:** trecho que monta ou executa o comando usando dado vindo de requisição, parâmetro externo ou entrada não confiável, sem parametrização.
- **Não reportar quando:** a consulta usa marcadores de parâmetro com valores vinculados; a string é fixa e não contém entrada externa; partes estruturais variáveis passam por allowlist estrita.
- **Orientação de redação:**
  - `Descrição`: indicar qual entrada é concatenada/interpolada e qual operação SQL ela controla.
  - `Impacto`: leitura, alteração ou exclusão indevida de dados; bypass de autenticação; execução de comandos arbitrários.
  - `Recomendação`: usar consulta parametrizada, mover o acesso para um repositório e restringir identificadores dinâmicos a uma allowlist.
- **Transformação:** P2 — Parametrizar consultas e isolar o acesso a dados.

### C3 — Classe Deus / Método Deus

- **Severidade base:** CRÍTICO
- **Princípio violado:** Responsabilidade Única (SRP); separação de responsabilidades MVC.
- **Sinais:**
  - Um único arquivo, classe ou método concentra roteamento, regras de negócio, validação, persistência, formatação e integrações de vários domínios.
  - A mesma unidade muda por motivos de negócio, banco, interface e infraestrutura ao mesmo tempo.
  - Método muito longo com múltiplas etapas independentes e níveis de decisão misturados.
  - Arquivo único que implementa funcionalidades de domínios diferentes.
- **Evidência mínima:** localização da unidade e descrição objetiva das responsabilidades acumuladas. Quantidade de linhas pode contextualizar, mas não é critério suficiente isoladamente.
- **Não reportar quando:** o arquivo é grande, porém coeso e com uma única responsabilidade (por exemplo: configuração declarativa, esquema ou tabela de dados); ou o método é longo apenas por sequência linear de dados estáticos.
- **Orientação de redação:**
  - `Descrição`: dizer quais responsabilidades e domínios estão concentrados na mesma unidade.
  - `Impacto`: impossibilidade de testar em isolamento; qualquer mudança afeta vários fluxos; alto risco de regressão.
  - `Recomendação`: decompor por domínio e por camada (entrada, regra de negócio, persistência, integração), mantendo cada unidade com uma razão para mudar.
- **Transformação:** P3 — Decompor Classe/Arquivo Deus por domínio e camada.

### C4 — Armazenamento Inseguro de Senhas / Criptografia Fraca

- **Severidade base:** CRÍTICO
- **Princípio violado:** Segurança; proteção de credenciais.
- **Sinais:**
  - Senha armazenada em texto puro ou com cifra reversível.
  - Hash rápido e determinístico sem salt aplicado diretamente à senha (por exemplo: MD5, SHA-1 ou SHA-256 simples).
  - Algoritmo de hash caseiro ou construção sem salt/custo adequado.
  - Comparação de senha que expõe o valor armazenado ou usa primitiva inadequada.
- **Evidência mínima:** ponto do código que armazena ou verifica a senha usando mecanismo inadequado.
- **Não reportar quando:** o projeto usa algoritmo de hash adaptativo com salt para senhas; ou o hash rápido é usado para finalidade não sensível (por exemplo: soma de verificação de arquivo), sem relação com senhas.
- **Orientação de redação:**
  - `Descrição`: indicar onde e como a senha é armazenada/verificada e qual mecanismo inadequado é usado.
  - `Impacto`: recuperação das senhas em caso de vazamento do armazenamento; quebra por força bruta ou tabelas pré-computadas; comprometimento de contas.
  - `Recomendação`: usar algoritmo de hash adaptativo com salt único e custo configurável, verificar em tempo constante e migrar hashes legados no próximo login bem-sucedido.
- **Transformação:** P4 — Substituir armazenamento de senha por hash adaptativo.

### C5 — Exposição de Dados Sensíveis

- **Severidade base:** CRÍTICO
- **Princípio violado:** Segurança; menor privilégio na serialização e observabilidade.
- **Sinais:**
  - Respostas de API retornam senha, hash de senha, token, documento, dado de pagamento ou outro dado sensível.
  - Serialização automática de todos os campos do objeto de domínio.
  - Logs, mensagens de erro ou endpoints de diagnóstico imprimem credenciais, chaves, cartão ou dados pessoais.
  - Campos sensíveis expostos mesmo em rotas de listagem/busca.
- **Evidência mínima:** ponto que serializa, imprime ou retorna o campo sensível.
- **Não reportar quando:** o campo é explicitamente público e não sensível; o valor é mascarado/truncado de forma segura; ou o dado é fictício em teste sem valor real.
- **Orientação de redação:**
  - `Descrição`: indicar qual campo sensível é exposto, por qual resposta/log e em qual operação.
  - `Impacto`: vazamento de credenciais e dados pessoais para clientes, logs ou terceiros; facilita escalonamento de acesso.
  - `Recomendação`: usar representação de saída com allowlist de campos, remover dados sensíveis de logs e nunca retornar segredos em respostas.
- **Transformação:** P5 — Restringir campos serializados e sanitizar logs.

---

## ALTO

### H1 — Regras de Negócio em Controllers (Fat Controller)

- **Severidade base:** ALTO
- **Princípio violado:** Responsabilidade Única (SRP); separação Controller–camada de negócio.
- **Sinais:**
  - Controllers/rotas decidem regras de domínio (cálculo de preço/desconto, transição de status, elegibilidade, estoque) em vez de apenas traduzir HTTP.
  - Controller orquestra várias escritas de persistência, acessa diretamente o banco ou dispara integrações.
  - A rota precisa mudar quando uma regra de negócio muda.
- **Evidência mínima:** trecho na camada de entrada que contém regra de negócio ou orquestração de domínio.
- **Não reportar quando:** o controller apenas valida formato/protocolo, converte entrada/saída, aplica autorização e traduz resultados/erros para o protocolo HTTP.
- **Orientação de redação:**
  - `Descrição`: indicar quais regras de negócio ou orquestrações estão dentro da rota/controller.
  - `Impacto`: regras não podem ser reutilizadas fora do HTTP nem testadas sem simular requisição; alterações de negócio espalham-se pela camada de entrada.
  - `Recomendação`: extrair um serviço/caso de uso por operação de negócio; deixar o controller responsável apenas pela adaptação HTTP.
- **Transformação:** P6 — Extrair regras de negócio do controller para um serviço.

### H2 — Acoplamento Model–Persistência (sem Repository/DAO)

- **Severidade base:** ALTO
- **Princípio violado:** Responsabilidade Única (SRP); inversão de dependência; separação domínio–persistência.
- **Sinais:**
  - Model/entidade de domínio contém comandos SQL, consultas ou detalhes do esquema/ORM.
  - Controllers ou regras de negócio acessam o banco diretamente, sem camada de persistência.
  - Mudança no banco ou na tecnologia de armazenamento obriga a alterar regras de domínio.
  - Não há Repository/DAO que isole consultas e mapeamento.
- **Evidência mínima:** model/domínio com persistência acoplada ou acesso direto ao armazenamento fora de uma camada de persistência.
- **Não reportar quando:** o projeto adota um padrão de registro ativo de forma consistente, sem regras de domínio misturadas, e o custo de separação não se aplica ao escopo; ou o acesso é feito por um repositório/DAO existente.
- **Orientação de redação:**
  - `Descrição`: indicar onde a regra de domínio e o acesso a dados estão misturados e quais operações de banco estão embutidas.
  - `Impacto`: alterações de esquema afetam o domínio; testes exigem banco; baixa reutilização e alta fragilidade.
  - `Recomendação`: separar domínio de persistência com Repository/DAO e unidade de trabalho, mantendo consultas encapsuladas.
- **Transformação:** P7 — Separar domínio e persistência com Repository.

### H3 — Estado Global Mutável

- **Severidade base:** ALTO
- **Princípio violado:** Baixo acoplamento; isolamento de estado; testabilidade.
- **Sinais:**
  - Variáveis globais/de módulo/singleton mutáveis usadas como cache, contador, carrinho, sessão ou estado de requisição.
  - Escritas em estado compartilhado durante o atendimento de requisições.
  - Testes interferem entre si ou precisam limpar estado global manualmente.
  - Concorrência pode alterar o resultado de uma requisição em andamento.
- **Evidência mínima:** declaração do estado global mutável e pontos de leitura/escrita no fluxo da aplicação.
- **Não reportar quando:** o estado é somente leitura (constantes/configuração imutável); é um cache gerenciado com escopo, invalidação e isolamento explícitos, fora do estado da requisição; ou o único estado global compartilhado é uma conexão/sessão de banco, caso que deve ser reportado somente como M2 — Conexão Global Compartilhada para não duplicar o mesmo fato.
- **Orientação de redação:**
  - `Descrição`: nomear o estado global, seu tipo e onde ele é alterado.
  - `Impacto`: vazamento de dados entre requisições/usuários, condições de corrida e testes não determinísticos.
  - `Recomendação`: remover o estado global, criar recursos com escopo por requisição/unidade de trabalho e injetá-los nos componentes que precisam deles.
- **Transformação:** P8 — Injetar dependências e usar recursos com escopo.

### H4 — Acoplamento Forte / Ausência de Injeção de Dependência

- **Severidade base:** ALTO
- **Princípio violado:** Inversão de dependência; baixo acoplamento; testabilidade.
- **Sinais:**
  - Componentes instanciam diretamente dependências concretas em vez de recebê-las.
  - Dependência de estado global/singleton ou de módulo utilitário que esconde efeitos colaterais.
  - Impossibilidade de substituir persistência, notificação ou relógio em testes.
  - Mudança em um módulo interno obriga a alterar vários pontos distantes.
- **Evidência mínima:** ponto de criação/uso acoplado de dependência concreta com impacto concreto em teste ou manutenção.
- **Não reportar quando:** a dependência é trivial (tipo primitivo, utilitário puro) ou a criação ocorre apenas no composition root, que então injeta as dependências nos demais componentes.
- **Orientação de redação:**
  - `Descrição`: indicar qual componente cria/acopla qual dependência concreta e onde.
  - `Impacto`: testes dependem de infraestrutura real; alterações em uma dependência propagam-se por vários módulos; dificuldade de evoluir implementações.
  - `Recomendação`: receber dependências por parâmetro/construtor, depender de abstrações e centralizar a composição no ponto de entrada.
- **Transformação:** P8 — Injetar dependências e usar recursos com escopo.

---

## MÉDIO

### M1 — Rotas Sensíveis sem Proteção

- **Severidade base:** MÉDIO (ver escalonamento)
- **Princípio violado:** Segurança; controle de acesso no servidor.
- **Sinais:**
  - Endpoints administrativos, de reset, relatórios, operações em massa ou escrita privilegiada sem autenticação/autorização no servidor.
  - Verificação de permissão apenas no cliente ou em parte do fluxo.
  - Ausência de guarda/middleware global quando não há checagem na rota.
  - Endpoint que aceita SQL/comando arbitrário sem proteção.
- **Evidência mínima:** declaração da rota sensível e ausência de guarda/verificação no servidor, após confirmar que não existe middleware global cobrindo o caminho.
- **Não reportar quando:** a rota está protegida por middleware/guarda global ou verificação explícita; ou a operação é pública por definição e não expõe dados/operações sensíveis.
- **Escalonamento:** CRÍTICO quando a rota expõe dados sensíveis ou permite execução arbitrária, exclusão em massa ou operação destrutiva (ver `severity-rubric.md`).
- **Orientação de redação:**
  - `Descrição`: indicar a rota sensível e qual proteção de autenticação/autorização está ausente.
  - `Impacto`: qualquer cliente pode executar operações privilegiadas, ler dados ou destruir informações.
  - `Recomendação`: aplicar guarda de autenticação e autorização por permissão/papel no servidor, cobrindo todas as rotas sensíveis.
- **Transformação:** P9 — Proteger rotas sensíveis com guarda de autorização.

### M2 — Conexão Global Compartilhada

- **Severidade base:** MÉDIO
- **Princípio violado:** Gestão de recursos; isolamento entre requisições.
- **Sinais:**
  - Uma única conexão/sessão de banco é criada em escopo global/singleton e reutilizada por todas as requisições.
  - Compartilhamento entre threads/processos sem mecanismo seguro de concorrência.
  - Falta de escopo, fechamento ou rollback por unidade de trabalho.
- **Evidência mínima:** criação/armazenamento global da conexão e reutilização em mais de um fluxo de requisição.
- **Não reportar quando:** existe um pool de conexões gerenciado, com conexão/sessão obtida e devolvida por unidade de trabalho; ou a conexão tem escopo explicitamente isolado por execução.
- **Não duplicar:** quando o fato for apenas a conexão/sessão global compartilhada, reporte somente M2; não crie também um achado H3 — Estado Global Mutável para o mesmo fato.
- **Orientação de redação:**
  - `Descrição`: indicar onde a conexão global é criada/armazenada e como é compartilhada.
  - `Impacto`: interferência entre operações concorrentes, transações misturadas e falhas intermitentes.
  - `Recomendação`: usar pool/escopo por unidade de trabalho, abrir e fechar a conexão/sessão no ciclo da operação e injetar o recurso.
- **Transformação:** P8 — Injetar dependências e usar recursos com escopo.

### M3 — Consultas N+1

- **Severidade base:** MÉDIO
- **Princípio violado:** Eficiência de acesso a dados; desempenho.
- **Sinais:**
  - Laço sobre registros que executa uma nova consulta por item.
  - Acesso lazy a relações dentro de loop sem carregamento antecipado.
  - Relatórios que consultam itens individuais para cada registro principal.
  - Número de consultas cresce proporcionalmente ao volume de dados.
- **Evidência mínima:** laço/iteração acompanhado da consulta individual executada dentro dele.
- **Não reportar quando:** a consulta é única/em lote; o loop percorre coleção já carregada em memória; ou as consultas são independentes e de quantidade fixa, não proporcionais ao volume de dados.
- **Orientação de redação:**
  - `Descrição`: indicar o laço e a consulta executada por item, com a relação entre eles.
  - `Impacto`: número de consultas cresce com os registros; latência e carga no banco aumentam de forma significativa.
  - `Recomendação`: substituir por carregamento antecipado/junção ou consulta em lote, mantendo o número de consultas constante.
- **Transformação:** P10 — Eliminar N+1 com carregamento em lote ou junção.

### M4 — Regras de Negócio Duplicadas

- **Severidade base:** MÉDIO
- **Princípio violado:** DRY; Responsabilidade Única (SRP).
- **Sinais:**
  - A mesma validação de domínio, transição de status, cálculo ou lista de valores válidos aparece em vários pontos.
  - Regra replicada em controller, helper e model com implementações que podem divergir.
  - Correção de um comportamento exige alterar vários arquivos.
- **Evidência mínima:** duas ou mais localizações com a mesma regra de negócio; citar todas na `Descrição` e usar a primeira ocorrência em `Arquivo`.
- **Não reportar quando:** os trechos são parecidos, mas pertencem a regras de negócio diferentes; ou a duplicação é apenas estrutural e não compartilha conhecimento de domínio.
- **Orientação de redação:**
  - `Descrição`: indicar a regra duplicada e todas as localizações onde ela aparece.
  - `Impacto`: divergência de comportamento entre fluxos; manutenção propensa a esquecer uma cópia; inconsistência de dados.
  - `Recomendação`: centralizar a regra em um único componente de domínio/validação e reutilizá-la em todos os fluxos.
- **Transformação:** P11 — Centralizar validação e regras de negócio.

### M5 — Validação de Entrada Ausente ou Inconsistente

- **Severidade base:** MÉDIO
- **Princípio violado:** Fronteira de entrada; integridade de dados.
- **Sinais:**
  - Rotas de escrita aceitam campos sem validar obrigatoriedade, tipo, formato ou limites.
  - A mesma entrada é validada em um endpoint e não em outro equivalente.
  - Dados inválidos chegam ao banco/regra de negócio e causam erro interno ou comportamento indefinido.
  - Atribuição direta de todos os campos recebidos ao objeto persistido.
- **Evidência mínima:** ponto de entrada que aceita entrada sem a validação necessária, com consequência concreta (erro interno, dado inválido ou bypass de regra).
- **Não reportar quando:** a validação é feita de forma centralizada (esquema, middleware ou validador) e cobre a rota; ou o campo é opcional e sem impacto de integridade.
- **Orientação de redação:**
  - `Descrição`: indicar a entrada/rota sem validação e qual regra está ausente.
  - `Impacto`: dados inválidos persistidos, erros internos previsíveis e respostas inconsistentes para o cliente.
  - `Recomendação`: validar a entrada na fronteira com regras únicas e reutilizáveis, retornando erro de cliente apropriado antes da regra de negócio/persistência.
- **Transformação:** P11 — Centralizar validação e regras de negócio.

### M6 — Uso de API Obsoleta (Deprecated)

- **Severidade base:** MÉDIO (ver escalonamento)
- **Princípio violado:** Sustentabilidade; compatibilidade com a versão declarada.
- **Sinais:**
  - Uso de símbolo, método, anotação, configuração ou dependência marcada como obsoleta/removida na versão declarada do projeto.
  - Avisos de compilador, linter, analisador estático ou ferramenta de migração apontando depreciação.
  - API que a documentação oficial de migração identifica como legada e oferece equivalente moderno.
- **Evidência mínima:** chamada/uso no código do projeto + versão declarada (quando identificável) + evidência de obsolescência obtida do próprio ecossistema do projeto (marcador, aviso de ferramenta, documentação oficial aplicável à versão).
- **Não reportar quando:** a API antiga continua suportada e não há depreciação documentada para a versão declarada; é apenas uma escolha de estilo; a depreciação existe só em versão diferente da usada; ou o uso está em dependência de terceiros, fora do código-fonte do projeto.
- **Regra para versão não confirmada:** registre “potencialmente obsoleta” na `Descrição` e informe que a versão declarada não pôde ser confirmada. Não invente versão nem substituição.
- **Escalonamento:** ALTO se a API já foi removida na versão declarada ou a remoção está confirmada para a próxima versão em uso; CRÍTICO se a API obsoleta tiver implicação direta de segurança (ver `severity-rubric.md`).
- **Orientação de redação:**
  - `Descrição`: indicar a API obsoleta, onde é usada e qual evidência/versão comprova a obsolescência.
  - `Impacto`: risco de quebra em atualização, perda de suporte/correções e acúmulo de dívida técnica; quando aplicável, risco de segurança.
  - `Recomendação`: substituir pelo equivalente moderno indicado pela documentação da própria stack, ajustando comportamento e restrições de versão, com testes de regressão.
- **Transformação:** P12 — Modernizar APIs obsoletas.

#### Protocolo genérico de detecção de APIs obsoletas

Não existe lista fixa de símbolos por stack. A detecção é feita sobre o projeto analisado:

1. Identifique a versão declarada da linguagem, do framework e das dependências relevantes nos arquivos de manifesto/bloqueio de versão do projeto.
2. Colete evidências de obsolescência no próprio ecossistema do projeto: avisos do compilador/linter/analisador estático, anotações ou marcadores de depreciação, notas de versão e guias oficiais de migração compatíveis com a versão declarada.
3. Confirme a aplicabilidade: a API está obsoleta/removida na versão declarada ou em uma versão para a qual o projeto está migrando? Se a versão não puder ser confirmada, use “potencialmente obsoleta”.
4. Localize o uso no código-fonte do projeto e registre a linha exata. Não reporte símbolos que aparecem apenas em dependências de terceiros.
5. Recomende somente o equivalente moderno documentado para a stack detectada. Se a documentação não indicar um equivalente, não invente: descreva a necessidade de migração e pare.

### M7 — Ocultação de Erros / Exceções Genéricas

- **Severidade base:** MÉDIO
- **Princípio violado:** Tratamento explícito de erros; observabilidade.
- **Sinais:**
  - Captura genérica de qualquer exceção com retorno silencioso, resposta de sucesso ou mensagem genérica sem registro.
  - Blocos de captura vazios ou que apenas imprimem o erro e continuam.
  - Erro de validação de entrada tratado como erro interno; falhas de infraestrutura indistinguíveis de erros do cliente.
  - Ausência de rollback/compensação em operação transacional quando ocorre erro no meio do fluxo.
- **Evidência mínima:** bloco de captura que suprime/mascara a causa ou converte falha em resposta incorreta, com consequência concreta.
- **Não reportar quando:** há handler centralizado que registra a causa, responde de forma padronizada e preserva o contexto; ou a captura é específica e seguida de tratamento/propagação adequada.
- **Orientação de redação:**
  - `Descrição`: indicar o bloco de captura e qual falha é ocultada ou tratada incorretamente.
  - `Impacto`: falhas reais passam despercebidas, diagnóstico fica difícil e o cliente recebe resposta enganosa; dados podem ficar em estado parcial.
  - `Recomendação`: capturar exceções específicas, registrar a causa com contexto, responder com código adequado e garantir rollback/compensação em operações com múltiplas escritas.
- **Transformação:** P13 — Tratar exceções específicas e centralizar o tratamento de erros.

---

## BAIXO

### L1 — Nomes Pouco Expressivos

- **Severidade base:** BAIXO
- **Princípio violado:** Legibilidade; clareza de intenção.
- **Sinais:**
  - Identificadores de uma letra ou siglas opacas sem contexto que representam conceitos de domínio (por exemplo: `u`, `e`, `p`, `cid`, `cc`).
  - Abreviações enigmáticas, parâmetros genéricos ou nomes que não revelam a intenção.
  - Nome que obriga o leitor a consultar o corpo do método para entender o significado.
- **Evidência mínima:** símbolo e localização onde a nomenclatura obscurece o fluxo.
- **Não reportar quando:** são variáveis convencionais de escopo curto (índices de laço), nomes impostos por contrato externo/biblioteca ou endpoints públicos que não podem ser renomeados sem versionamento.
- **Orientação de redação:**
  - `Descrição`: listar os símbolos pouco expressivos e o conceito que representam.
  - `Impacto`: leitura e manutenção mais lentas; maior chance de uso incorreto e de introdução de defeitos.
  - `Recomendação`: renomear para nomes que revelem intenção e domínio; preservar contratos externos com mapeamento explícito quando necessário.
- **Transformação:** P15 — Renomear símbolos e extrair constantes.

### L2 — Números Mágicos e Literais Espalhados

- **Severidade base:** BAIXO
- **Princípio violado:** Legibilidade; manutenção de regras.
- **Sinais:**
  - Limites, multiplicadores, códigos de status, prazos ou listas de valores de domínio repetidos como literais no meio da lógica, sem nome.
  - Valores padrão usados em decisões de negócio sem constante correspondente.
  - Mesmo literal repetido em vários pontos com significados potencialmente iguais.
- **Evidência mínima:** literal numérico ou de domínio usado em decisão/cálculo, com valor e linha.
- **Não reportar quando:** o literal é trivial e autoexplicativo no contexto (0, 1, índice), pertence a teste/fixture ou é mensagem textual única sem regra associada.
- **Orientação de redação:**
  - `Descrição`: indicar o literal, onde aparece e qual regra ele representa.
  - `Impacto`: alteração de regra exige busca manual no código; risco de valores divergentes e interpretação ambígua.
  - `Recomendação`: extrair constantes nomeadas em um único local e reutilizá-las nos pontos de decisão.
- **Transformação:** P15 — Renomear símbolos e extrair constantes.

### L3 — Respostas de API Inconsistentes

- **Severidade base:** BAIXO
- **Princípio violado:** Padronização de interface; consistência de contrato.
- **Sinais:**
  - Endpoints da mesma API alternam formato de sucesso/erro, envelope, códigos de status ou nomes de campos.
  - Criação responde com sucesso genérico; não encontrado responde como sucesso; erros aparecem às vezes como texto e às vezes como objeto.
  - Cliente precisa tratar cada rota de forma diferente.
- **Evidência mínima:** dois ou mais endpoints/fluxos com contratos divergentes; citar a localização principal em `Arquivo` e as demais na `Descrição`.
- **Não reportar quando:** a variação é intencional e documentada (download binário, stream, endpoint legado versionado) ou os endpoints não pertencem à mesma API/contrato.
- **Orientação de redação:**
  - `Descrição`: indicar os formatos divergentes e quais endpoints os produzem.
  - `Impacto`: integração mais complexa, tratamento de erro inconsistente e maior chance de defeitos no cliente.
  - `Recomendação`: adotar um contrato único de resposta/erro, com códigos de status coerentes e um handler centralizado que produza o padrão.
- **Transformação:** P14 — Padronizar respostas e erros da API.

### L4 — Imports Não Utilizados / Código Morto

- **Severidade base:** BAIXO
- **Princípio violado:** Clareza; manutenção.
- **Sinais:**
  - Importações/requisições de módulos ou dependências não referenciados no arquivo.
  - Funções, constantes, variáveis ou rotas sem qualquer uso no projeto.
  - Código comentado obsoleto ou ramificações inalcançáveis.
- **Evidência mínima:** símbolo declarado sem referência no escopo do projeto, confirmando ausência de uso direto e indireto.
- **Não reportar quando:** o símbolo é usado por convenção/reflexão/registro automático do framework, é ponto de entrada ou faz parte de contrato público; ou é acionado por configuração externa.
- **Orientação de redação:**
  - `Descrição`: listar os imports/símbolos sem uso e onde estão declarados.
  - `Impacto`: ruído visual, falsa percepção de dependência e manutenção desnecessária.
  - `Recomendação`: remover imports, símbolos e trechos sem uso após confirmar que não há referência indireta.
- **Transformação:** P16 — Linearizar fluxo assíncrono e remover resíduos.

### L5 — Aninhamento Excessivo / Callback Hell

- **Severidade base:** BAIXO
- **Princípio violado:** Legibilidade; controle de fluxo.
- **Sinais:**
  - Callbacks aninhados em vários níveis para executar uma sequência de operações de I/O.
  - Lógica principal presa dentro de callbacks, com tratamento de erro repetido em cada nível.
  - Dificuldade de identificar a ordem de execução, o retorno e a propagação de falhas.
- **Evidência mínima:** bloco com encadeamento de callbacks/níveis que executa um fluxo sequencial.
- **Não reportar quando:** o aninhamento é raso e legível; os callbacks são independentes/paralelos sem encadeamento; ou a estrutura é imposta por uma API externa sem alternativa no projeto.
- **Orientação de redação:**
  - `Descrição`: indicar o fluxo e os níveis de aninhamento/callbacks envolvidos.
  - `Impacto`: baixa legibilidade, tratamento de erro inconsistente e dificuldade de testar e alterar o fluxo.
  - `Recomendação`: converter o fluxo para composição assíncrona linear (aguardar/promessa), com tratamento de erro único e funções pequenas.
- **Transformação:** P16 — Linearizar fluxo assíncrono e remover resíduos.
