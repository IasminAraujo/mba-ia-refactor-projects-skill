# Fase 2 — Modelo de Saída da Auditoria

## Formato obrigatório

Imprimir **exclusivamente** o relatório abaixo, preservando título, divisórias, campos, ordem e espaçamento. Não usar blocos de código/cercas Markdown ao redor do relatório. Não adicionar texto antes do relatório. Após o prompt final, parar e aguardar a resposta do usuário.

```text
RELATÓRIO DE AUDITORIA ARQUITETURAL
================================
Projeto: <nome-do-diretório-do-projeto>
Tecnologias:
  <linguagem> + <framework>
Arquivos:
  <N> analisados | ~<LOC> linhas de código

## Resumo
CRÍTICO: <n> | ALTO: <n> | MÉDIO: <n> | BAIXO: <n>

## Achados

### [<SEVERIDADE>] <título canônico do anti-pattern>
Arquivo: <caminho-relativo>:<linha>[-<linha>]
Descrição: <evidência e o que foi encontrado>
Impacto: <consequência concreta>
Recomendação: <ação de correção, sem código>

================================
Total: <N> achados
================================

Fase 2 concluída. Prosseguir com a refatoração (Fase 3)? [s/n] >
```

> As cercas de código acima servem apenas para delimitar este documento de referência. O relatório gerado deve ser impresso como texto normal, sem as cercas.

## Regras de preenchimento

### Cabeçalho

- `Projeto`: somente o nome do diretório do projeto analisado.
- `Tecnologias`: linguagem + framework detectados na Fase 1, no formato `<linguagem> + <framework>`. Se não houver framework, exibir apenas a linguagem. Não listar dependências, banco ou detalhes adicionais.
- `Arquivos`:
  - `N` é a mesma quantidade de arquivos-fonte analisados informada na Fase 1.
  - `LOC` é o total de linhas dos arquivos-fonte analisados (excluindo dependências, build, gerados, binários e banco), arredondado para o múltiplo de 50 mais próximo e sempre precedido por `~`.
  - Com `N = 1`, escrever `1 analisado`; demais casos, `N analisados`. Para LOC, usar `linha de código` somente quando o valor for exatamente 1; nos demais casos, `linhas de código`.

### Resumo

- Exatamente uma linha, nesta ordem: `CRÍTICO`, `ALTO`, `MÉDIO`, `BAIXO`, separados por ` | `.
- Incluir todos os níveis, mesmo com contagem zero.
- Cada contagem é o número de achados daquele nível; a soma deve ser igual ao `Total`.

### Achados

- Ordenação obrigatória: severidade (`CRÍTICO` → `ALTO` → `MÉDIO` → `BAIXO`), depois caminho do arquivo em ordem alfabética, depois linha inicial crescente, depois título canônico.
- Título: usar exatamente o título canônico do catálogo, sem adicionar qualificadores.
- `SEVERIDADE`: `CRÍTICO`, `ALTO`, `MÉDIO` ou `BAIXO`, conforme a rubrica.
- `Arquivo`: caminho relativo à raiz do projeto, com barras `/` mesmo em sistemas que usam outro separador. Usar `arquivo:linha` para uma linha ou `arquivo:início-fim` para um intervalo inclusivo. A linha deve existir e conter a evidência citada.
- `Descrição`: uma linha, objetiva, com a evidência concreta (símbolo, campo, rota, operação, valor relevante). Não colar blocos de código.
- `Impacto`: uma linha, com a consequência concreta para segurança, manutenção, testes ou desempenho.
- `Recomendação`: uma linha, em tom imperativo e conciso, alinhada ao padrão de transformação correspondente. Não incluir código, pseudocódigo ou lista de passos.
- Todos os textos devem estar em português. Identificadores, nomes de arquivos, rotas e termos técnicos do código devem ser preservados como aparecem no projeto.
- Escrever os campos em texto simples, sem marcação Markdown inline (backticks, negrito, itálico ou listas). Identificadores podem ser citados diretamente.
- Não adicionar campos, seções, notas, anexos ou comentários além do modelo.
- Não inventar achados, linhas, valores ou versões. Todo achado precisa existir no catálogo e ter evidência no código.

### Agrupamento e deduplicação

- Regra geral: um achado por anti-pattern, por arquivo e por severidade. Ocorrências do mesmo anti-pattern no mesmo arquivo e na mesma severidade (por exemplo: várias consultas SQL montadas por concatenação no mesmo arquivo) são agrupadas em um único achado.
- Em achados agrupados, `Arquivo` aponta a localização principal (o primeiro intervalo que evidencia o problema) e a `Descrição` cita as demais linhas/intervalos relevantes no mesmo arquivo. Não criar um achado por linha quando o problema e a recomendação forem os mesmos.
- O mesmo anti-pattern em arquivos diferentes gera achados separados, exceto nos casos específicos abaixo.
- Se o mesmo anti-pattern no mesmo arquivo aparecer em severidades diferentes (por exemplo, rotas sensíveis com escalonamento distinto), criar um achado para cada severidade.
- **Classe Deus / Método Deus:** um achado por unidade (arquivo/classe/método) que concentra responsabilidades.
- **Regras de Negócio Duplicadas:** um único achado no projeto; citar todas as localizações na `Descrição` e usar a primeira ocorrência (ordem de caminho/linha) em `Arquivo`.
- **Respostas de API Inconsistentes:** um único achado por API/contrato divergente; citar os endpoints/formatos envolvidos na `Descrição` e a ocorrência principal em `Arquivo`.
- **Imports Não Utilizados / Código Morto:** um achado por arquivo, listando os símbolos sem uso na `Descrição`.
- **Rotas Sensíveis sem Proteção:** agrupar no mesmo arquivo as rotas de mesma severidade; citar todas as rotas/linhas envolvidas na `Descrição`.
- **Não duplicar o mesmo fato em anti-patterns sobrepostos:** conexão/sessão global compartilhada é somente M2 (não H3); validação centralizada ausente/duplicada deve ser classificada em M4 ou M5 conforme o fato principal, sem repetir o mesmo trecho nos dois.

### Casos especiais

- **Nenhum achado:** manter o cabeçalho e o resumo com todos os níveis em zero; em `## Achados`, escrever `Nenhum achado.`; no rodapé, `Total: 0 achados`; encerrar com `Fase 2 concluída. Nenhuma refatoração necessária.` e **não** exibir o prompt de confirmação.
- **Um achado:** usar `Total: 1 achado` no rodapé.
- **API obsoleta sem versão confirmada:** iniciar a `Descrição` com `Potencialmente obsoleta:` e explicar qual versão não pôde ser confirmada.

## Confirmação

Após imprimir o relatório e o prompt, encerrar o turno e aguardar. Não modificar nenhum arquivo antes da resposta.

- `s` ou `sim` (sem diferenciar maiúsculas/minúsculas): iniciar a Fase 3, se ela estiver definida na skill. Caso a Fase 3 ainda não exista, responder que ela não está implementada nesta skill e que nenhum arquivo foi modificado.
- `n` ou `não`: encerrar a auditoria sem modificar arquivos e responder brevemente que nenhum arquivo foi alterado.
- Qualquer outra resposta: repetir apenas o prompt `Fase 2 concluída. Prosseguir com a refatoração (Fase 3)? [s/n] >` e aguardar novamente.

A confirmação é obrigatória mesmo que o usuário tenha pedido a auditoria e a refatoração na mesma mensagem.
