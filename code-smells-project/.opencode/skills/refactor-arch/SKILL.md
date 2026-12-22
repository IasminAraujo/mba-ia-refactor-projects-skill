---
name: refactor-arch
description: Analisa projetos MVC, identifica a stack e a estrutura, audita o código contra um catálogo de anti-patterns, solicita confirmação e refatora para o padrão MVC com validação de boot e endpoints.
---

# Objetivo

Analisar projetos de software baseados no padrão MVC (Model-View-Controller), identificando a stack tecnológica, a organização atual dos componentes e a distribuição das responsabilidades entre Model, View e Controller. Em seguida, auditar o código contra um catálogo de anti-patterns, gerar um relatório com evidências e solicitar confirmação explícita. Após a confirmação, reestruturar o projeto para o padrão MVC aplicando as transformações aprovadas e validar que a aplicação inicia sem erros e que os endpoints originais respondem corretamente.

A skill é independente de linguagem, framework e banco de dados. Nenhuma referência deve conter listas ou exemplos específicos de stack.

# Visão geral das fases

1. **Fase 1 — Análise do Projeto:** detectar stack, domínio, arquitetura MVC e arquivos-fonte analisados.
2. **Fase 2 — Auditoria:** cruzar o código contra o catálogo de anti-patterns, gerar o relatório e pedir confirmação.
3. **Fase 3 — Refatoração:** reestruturar o projeto para o padrão MVC aplicando as transformações aprovadas e validar boot da aplicação e endpoints originais.

**Fluxo padrão:** execute a Fase 1 e, em seguida, a Fase 2, parando no pedido de confirmação. Se a análise da Fase 1 já estiver disponível no contexto para o projeto alvo, reutilize-a. Se o usuário pedir explicitamente apenas uma fase, execute somente aquela fase. A Fase 3 só pode começar após resposta afirmativa à confirmação da Fase 2.

# Princípios gerais

- Ser agnóstico de tecnologia: os critérios devem funcionar para qualquer linguagem, framework ou banco.
- Basear todo achado em evidência verificável no código-fonte. Não inventar arquivos, linhas, versões ou problemas.
- Não modificar arquivos durante a Fase 1 nem durante a Fase 2.
- Seguir as referências como fonte única de critérios: catálogo para o que pode ser reportado, rubrica para severidade, template para formato.
- Não adicionar recomendações, anti-patterns, seções ou métodos de validação que não estejam definidos nas referências.
- Na Fase 3, preservar o comportamento observável dos endpoints existentes, salvo quando uma transformação aprovada exigir explicitamente mudança de contrato.

# Fase 1 — Análise do Projeto

Analise o projeto e identifique:

- Linguagem e framework.
- Principais dependências.
- Domínio e suas principais entidades.
- Organização arquitetural MVC.
- Quantidade de arquivos-fonte analisados.
- Tabelas do banco de dados.

Apresente exclusivamente o resumo definido em `references/phase-1-output-template.md`.

Nesta fase, não modifique arquivos, não proponha melhorias e não apresente explicações adicionais.

# Fase 2 — Auditoria

## Pré-requisito

A análise da Fase 1 do projeto alvo deve estar disponível no contexto. Se não estiver, execute a Fase 1 antes de iniciar a auditoria.

## Referências obrigatórias

Carregue antes de auditar:

- `references/severity-rubric.md` — escala e regras de classificação.
- `references/anti-pattern-catalog.md` — único catálogo de anti-patterns permitido e protocolo de detecção de APIs obsoletas.
- `references/phase-2-output-template.md` — formato obrigatório do relatório, agrupamento e confirmação.
- `references/refactoring-playbook.md` — consulte apenas para alinhar a `Recomendação` ao padrão de transformação correspondente; não inclua código no relatório.

## Escopo da auditoria

- Auditar os mesmos arquivos-fonte considerados na Fase 1.
- Excluir dependências de terceiros, artefatos de build, arquivos gerados, binários, bancos de dados, caches e arquivos de bloqueio de dependências.
- Ler arquivos de manifesto apenas para confirmar versões declaradas quando necessário, por exemplo na detecção de APIs obsoletas.
- Não modificar nenhum arquivo: a Fase 2 é estritamente somente leitura.

## Procedimento

1. Calcule a quantidade de arquivos analisados (`N`) e o total aproximado de linhas (`LOC`) conforme as regras de `references/phase-2-output-template.md`.
2. Percorra o catálogo inteiro e procure evidências de cada anti-pattern no código-fonte.
3. Para APIs obsoletas, siga o protocolo genérico de detecção do catálogo. Não use listas fixas de símbolos por linguagem/framework. Se a versão não puder ser confirmada, use “potencialmente obsoleta” na descrição.
4. Para cada candidato, registre o caminho relativo, a linha ou intervalo exato e a evidência concreta. Releia as linhas citadas para confirmar que o achado existe.
5. Classifique a severidade pela rubrica, aplicando apenas os escalonamentos explícitos do catálogo/rubrica.
6. Aplique as regras de agrupamento e deduplicação do template.
7. Ordene os achados: severidade (`CRÍTICO` → `ALTO` → `MÉDIO` → `BAIXO`), caminho do arquivo, linha inicial e título canônico.
8. Calcule o resumo por severidade, incluindo níveis com zero, e confira se a soma é igual ao total de achados.
9. Imprima o relatório no formato obrigatório e encerre com o prompt de confirmação.

## Regras da auditoria

- Só reportar anti-patterns presentes em `references/anti-pattern-catalog.md`.
- Usar exatamente o título canônico do catálogo no cabeçalho do achado.
- Reportar somente o que tem evidência no código. Em caso de dúvida sem evidência suficiente, não criar o achado.
- Não reportar preferências de estilo, melhorias genéricas ou problemas fora do catálogo.
- Não citar linhas que não contenham a evidência descrita.
- Escrever `Descrição`, `Impacto` e `Recomendação` em português, preservando identificadores e termos do código.
- Manter a recomendação concisa, imperativa e sem código, snippets ou passos.
- Não expor segredos além do necessário para identificar a evidência; não copiar blocos de código no relatório.

## Saída e confirmação

- A saída deve seguir exatamente `references/phase-2-output-template.md`, sem texto introdutório, comentários, notas ou cercas Markdown ao redor do relatório.
- Se não houver achados, seguir o caso especial do template e encerrar sem prompt de confirmação.
- Caso contrário, terminar com:

```text
Fase 2 concluída. Prosseguir com a refatoração (Fase 3)? [s/n] >
```

- Após imprimir o prompt, parar o turno e aguardar a resposta. Não iniciar a refatoração antes da resposta.
- `s` ou `sim`: iniciar a Fase 3.
- `n` ou `não`: encerrar a auditoria sem modificar arquivos e informar brevemente que nenhum arquivo foi alterado.
- Qualquer outra resposta: repetir apenas o prompt e aguardar novamente.
- A confirmação é obrigatória mesmo que o usuário tenha solicitado auditoria e refatoração na mesma mensagem.

# Fase 3 — Refatoração

## Pré-requisitos

- A Fase 2 deve ter sido concluída com pelo menos um achado.
- O usuário deve ter respondido afirmativamente ao prompt de confirmação da Fase 2.
- O relatório da Fase 2 deve estar disponível no contexto como lista de transformações aprovadas.

## Referências obrigatórias

Carregue antes de refatorar:

- `references/refactoring-playbook.md` — passos de transformação e critérios de verificação de cada padrão.
- `references/phase-3-refactoring-guide.md` — estrutura MVC alvo, regras de configuração, tratamento de erros, entry point, preservação de contrato e procedimento de validação.
- `references/anti-pattern-catalog.md` — usado na reauditoria final do código refatorado.
- `references/phase-3-output-template.md` — formato obrigatório do relatório final.

## Procedimento

1. Inventarie todos os endpoints originais (método, rota, códigos de status e formato de resposta) a partir do código, da Fase 1, da Fase 2 e da documentação do projeto. Registre o inventário para uso na validação.
2. Defina a estrutura MVC alvo conforme `references/phase-3-refactoring-guide.md`, adaptada à stack e às convenções detectadas na Fase 1.
3. Aplique as transformações aprovadas do playbook, priorizando a ordem de severidade da Fase 2 (`CRÍTICO` → `ALTO` → `MÉDIO` → `BAIXO`) e garantindo os requisitos estruturais de MVC do guia: configuração centralizada sem hardcoded, models para abstrair dados, views/routes separadas para visualização ou roteamento, controllers no fluxo da aplicação, tratamento de erros centralizado e entry point claro.
4. Preserve os endpoints originais e seus contratos observáveis, salvo mudança exigida pelo achado aprovado; quando houver mudança de contrato, registre-a no relatório final.
5. Valide o resultado conforme o guia:
   - inicie a aplicação real e confirme pelo log/processo que o boot ocorre sem erros;
   - exercite via HTTP todos os endpoints originais inventariados, verificando método, rota, status e resposta esperados; use banco/dados temporários ou restaure o estado para operações de escrita;
   - encerre o processo de validação ao final;
   - reaudite o código refatorado contra o catálogo, em modo somente leitura, e confirme que não restam achados.
6. Se qualquer validação falhar ou restar achado, corrija e repita os passos 5 até que todas passem. Não gerar o relatório de conclusão com validações falhas.
7. Imprima exclusivamente o relatório definido em `references/phase-3-output-template.md`.

## Regras da refatoração

- Modificar somente o projeto alvo; não alterar arquivos da skill.
- Manter a independência de stack: traduzir as instruções do guia e do playbook para a linguagem, framework e banco detectados, sem introduzir bibliotecas ou padrões incompatíveis com o projeto.
- Não reintroduzir segredos ou configuração hardcoded durante a reestruturação.
- Não inventar endpoints, contratos ou dados de teste sem evidência no projeto.
- Não declarar conclusão sem executar o boot real e as requisições HTTP de validação.
- Seguir o template de saída sem adicionar seções, itens ou comentários extras.
