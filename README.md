# 1. Análise Manual dos Projetos

## code-smells-project

| Nº | Problema | Justificativa | Classificação |
|---:|---|---|---|
| 1 | Senha hardcoded | Compromete a segurança das credenciais. | critical |
| 2 | Sql Injection | Permite a execução de comandos SQL arbitrários por meio de requisições, comprometendo os dados da aplicação. | critical |
| 3 | Classes Deus | 1 único arquivo para tudo (produtos, usuários, relatório, pedido, health check). Concentra responsabilidades de diferentes funcionalidades em um único componente, dificultando manutenção, testes e evolução independente. | critical |
| 4 | Controller sobrecarregada com regras | Dificulta seu reaproveitamento em outras operações e aumentando o risco de comportamentos inconsistentes quando a mesma regra precisa ser aplicada em diferentes fluxos. | Hard |
| 5 | Mistura de responsabilidades entre Model e persistência. | Alterações na forma de consultar ou armazenar dados podem impactar diretamente a representação utilizada pela aplicação. Isso aumenta o custo de manutenção e dificulta testar as regras independentemente do banco. | hard |
| 6 | Não existe uma separação clara entre Model e Repository/DAO. | Alterações na estrutura do banco podem impactar diretamente outras partes da aplicação. Dificulta manutenção, testes e evolução da aplicação. | hard |
| 7 | Ausência de proteção nas rotas administrativas | Os endpoints administrativos não apresentam verificação de autenticação ou autorização no código analisado. Isso permite que operações sensíveis fiquem expostas. | medium |
| 8 | Gerenciamento de conexão global | O compartilhamento de uma única conexão entre requisições pode provocar problemas de concorrência, interferência entre operações e dificuldades no controle de transações. | medium |
| 9 | Magic numbers e valores literais espalhados | Valores como limites de tamanho do nome, códigos de status e listas de categorias estão diretamente nos métodos. Isso dificulta alterações e favorece inconsistências. | low |
| 10 | Ausência de padronização de respostas | Algumas respostas seguem estruturas diferentes, dificultando o consumo e o tratamento de erros pelos clientes da API. | low |

---

## ecommerce-api-legacy

| Nº | Problema | Justificativa | Classificação |
|---:|---|---|---|
| 1 | Senha hardcoded | Compromete a segurança das credenciais. | critical |
| 2 | Classe Deus | A classe concentra inicialização do banco, definição de rotas, regras de negócio, processamento de pagamentos, matrículas e relatórios. Isso aumenta o acoplamento e torna alterações e testes mais arriscados. | critical |
| 3 | Mistura de responsabilidades | Rotas HTTP, consultas SQL e regras de negócio estão implementadas no mesmo componente. Isso dificulta reutilizar funcionalidades fora do contexto HTTP e evoluir cada responsabilidade independentemente. | hard |
| 4 | Acoplamento entre módulo | A classe depende diretamente de funções utilitárias que também manipulam estado global, dificultando controlar os efeitos e as dependências da aplicação. | hard |
| 5 | Ausência de proteção nas rotas administrativas | Os endpoints administrativos não apresentam verificação de autenticação ou autorização no código analisado. Isso permite que operações sensíveis fiquem expostas. | medium |
| 6 | Consultas N+1 no relatório financeiro | O número de consultas cresce proporcionalmente à quantidade de registros. Com isso podem ocorrer problemas de performance. | medium |
| 7 | Nomenclatura pouco expressiva | Variáveis como u, e, p, cid, cc, enr e self dificultam a compreensão do fluxo e aumentam o esforço de manutenção. | low |
| 8 | Código assíncrono com muitos callbacks aninhados | O encadeamento de callbacks dificulta visualizar o fluxo de execução, tratar erros e garantir que todas as operações sejam concluídas corretamente. | low |

---

## task-manager-api

| Nº | Problema | Justificativa | Classificação |
|---:|---|---|---|
| 1 | Senha hardcoded | Compromete a segurança das credenciais. | critical |
| 2 | Regras de negócio nos Controllers | As rotas concentram validações, consultas, manipulação de entidades e regras de negócio. Isso dificulta reutilizar essas regras em outros fluxos e testá-las independentemente do HTTP. | hard |
| 3 | Duplicação de regras de negócio | Existem validações de status, prioridade e vencimento implementadas em diferentes lugares. Isso aumenta o risco de divergência de comportamento e dificulta alterações nas regras. | medium |
| 4 | Consultas N+1 | O número de consultas cresce proporcionalmente à quantidade de registros. Com isso podem ocorrer problemas de performance. | medium |
| 5 | Nomenclatura pouco expressiva | Vários arquivos. Variáveis como t, u, c, d e p dificultam a leitura e compreensão dos métodos. | low |
| 6 | Uso de imports desnecessários | Existem importações que não apresentam utilização aparente, aumentando ruído e dificultando a compreensão das dependências. | low |