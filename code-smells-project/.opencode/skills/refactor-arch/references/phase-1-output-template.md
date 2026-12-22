# Fase 1 — Modelo de Saída da Análise

## Formato obrigatório

Retornar exclusivamente o resumo abaixo, preservando os campos, a ordem e a formatação.

================================
PHASE 1: PROJECT ANALYSIS
================================

Language:      [Linguagem principal]
Framework:     [Framework e versão]
Dependencies:  [Principais dependências]
Domain:        [Domínio de negócio (entidades principais)]
Architecture:  [Estilo arquitetural — organização estrutural resumida]
Source files:  [Quantidade de arquivos analisados]
DB tables:     [Tabelas identificadas]

================================

## Exemplo de saída esperada

================================
PHASE 1: PROJECT ANALYSIS
================================

Language:      Java
Framework:     Spring Boot 3.2
Dependencies:  spring-data-jpa, spring-security
Domain:        Gestão escolar (alunos, professores, turmas, disciplinas, matrículas)
Architecture:  MVC — aplicação monolítica organizada em camadas, com separação entre controllers, services, repositories e models.
Source files:  28 files analyzed
DB tables:     alunos, professores, turmas, disciplinas, matriculas

================================

## Regras

- Domain deve listar as entidades principais do negócio, não funcionalidades.
- Architecture deve apresentar somente uma descrição resumida da organização arquitetural.
- Dependencies deve listar somente bibliotecas externas relevantes.
- Não adicionar detalhes técnicos, justificativas ou explicações.
- Não descrever individualmente arquivos, métodos ou rotas.
- Não adicionar campos ao template.
- Não inventar informações.
- O exemplo é a referência de estilo, concisão e nível de detalhamento esperado.