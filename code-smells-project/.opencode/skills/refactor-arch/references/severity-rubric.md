# Rubrica de Severidade

Esta rubrica define como classificar os achados da Fase 2. Ela vale para qualquer tecnologia, linguagem, framework ou banco de dados.

## Escala

### CRÍTICO

Falhas graves de arquitetura ou segurança que impedem o funcionamento correto, expõem dados sensíveis (por exemplo: credenciais embutidas no código, injeção de SQL) ou violam completamente a separação de responsabilidades (por exemplo: Classe/Arquivo Deus contendo banco de dados, lógicas complexas e roteamento no mesmo arquivo).

### ALTO

Violações fortes do padrão MVC ou dos princípios SOLID que dificultam muito a manutenção e os testes (por exemplo: regras de negócio pesadas presas dentro de Controllers, acoplamento forte sem injeção de dependência ou uso de estado global mutável em toda a aplicação).

### MÉDIO

Problemas de padronização, duplicação de código ou gargalos de desempenho moderados (por exemplo: consultas N+1, uso inadequado de middlewares, validações ausentes nas rotas).

### BAIXO

Melhorias de legibilidade, nomenclatura ruim de variáveis ou números mágicos soltos pelo código.

## Regras de classificação

1. Cada anti-pattern do catálogo possui uma severidade base. Use essa severidade, exceto quando houver uma regra de escalonamento explícita no próprio anti-pattern.
2. Quando um achado se encaixar em mais de um nível, prevaleça o nível mais alto compatível com a definição e com a evidência encontrada no código.
3. Segurança que expõe dados sensíveis, permite execução arbitrária ou compromete credenciais é sempre CRÍTICO.
4. Não infle a severidade por opinião de estilo, preferência arquitetural ou ausência de um recurso não solicitado. A severidade deve decorrer do impacto concreto descrito em `Impacto`.
5. Não reduza a severidade base sem uma regra explícita. Se o impacto real for menor do que a severidade base, verifique se o achado realmente se enquadra no anti-pattern; em caso negativo, não o reporte.
6. Escalonamentos explícitos:
   - **Rotas Sensíveis sem Proteção (M1):** sobe para CRÍTICO quando a rota sem proteção expõe dados sensíveis, permite execução arbitrária de comandos/consultas, exclusão em massa ou outra operação destrutiva.
   - **Uso de API Obsoleta (M6):** sobe para ALTO quando a API já foi removida na versão declarada ou a remoção está confirmada para a próxima versão em uso, quebrando a execução; sobe para CRÍTICO quando a API obsoleta tem implicação direta de segurança e expõe dados ou credenciais.
7. Sem evidência verificável, não há achado. Para APIs obsoletas cuja versão do projeto não possa ser confirmada, registre “potencialmente obsoleta” na `Descrição` e mantenha a severidade base.
8. Cada achado recebe exatamente uma severidade, sempre em maiúsculas no relatório: `CRÍTICO`, `ALTO`, `MÉDIO` ou `BAIXO`.
