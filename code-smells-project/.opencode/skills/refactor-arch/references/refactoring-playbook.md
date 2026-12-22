# Playbook de Transformação

Este playbook descreve como transformar cada anti-pattern do catálogo em uma solução mais aderente a MVC e SOLID. Ele orienta as recomendações da Fase 2 e é a base de execução das transformações da Fase 3.

**Agnosticismo:** os exemplos abaixo são pseudocódigo estrutural neutro, sem sintaxe, biblioteca, linguagem ou framework específicos. O agente deve traduzir cada transformação para a stack detectada na Fase 1, respeitando as convenções e os recursos disponíveis no projeto.

Cada padrão contém: anti-patterns relacionados, quando aplicar, código **Antes**, código **Depois**, passos de execução e critérios de verificação.

## Índice

| Padrão | Transformação | Anti-patterns |
|---|---|---|
| P1 | Externalizar segredos e configuração | C1 |
| P2 | Parametrizar consultas e isolar o acesso a dados | C2 |
| P3 | Decompor Classe/Arquivo Deus por domínio e camada | C3 |
| P4 | Substituir armazenamento de senha por hash adaptativo | C4 |
| P5 | Restringir campos serializados e sanitizar logs | C5 |
| P6 | Extrair regras de negócio do controller para um serviço | H1 |
| P7 | Separar domínio e persistência com Repository | H2 |
| P8 | Injetar dependências e usar recursos com escopo | H3, H4, M2 |
| P9 | Proteger rotas sensíveis com guarda de autorização | M1 |
| P10 | Eliminar N+1 com carregamento em lote ou junção | M3 |
| P11 | Centralizar validação e regras de negócio | M4, M5 |
| P12 | Modernizar APIs obsoletas | M6 |
| P13 | Tratar exceções específicas e centralizar o tratamento de erros | M7 |
| P14 | Padronizar respostas e erros da API | L3 |
| P15 | Renomear símbolos e extrair constantes | L1, L2 |
| P16 | Linearizar fluxo assíncrono e remover resíduos | L4, L5 |

---

## P1 — Externalizar segredos e configuração

- **Anti-pattern:** C1 — Credenciais e Segredos Embutidos no Código.
- **Quando aplicar:** sempre que uma credencial ou parâmetro sensível estiver literal no código-fonte.

**Antes**

```text
configuracao.chaveSecreta = "valor-fixo-no-codigo"

conexao = abrirBanco(
    servidor = "servidor-fixo",
    usuario = "usuario-fixo",
    senha = "senha-fixa"
)
```

**Depois**

```text
configuracao.chaveSecreta = ambiente.obterObrigatorio("CHAVE_SECRETA")

conexao = abrirBanco(
    servidor = ambiente.obterObrigatorio("BANCO_SERVIDOR"),
    usuario = ambiente.obterObrigatorio("BANCO_USUARIO"),
    senha = ambiente.obterObrigatorio("BANCO_SENHA")
)
```

**Passos**

1. Mapear todos os segredos e configurações de ambiente embutidos no código.
2. Mover os valores para variáveis de ambiente ou cofre de segredos, fora do versionamento.
3. Ler os valores na inicialização e falhar rapidamente quando um valor obrigatório estiver ausente.
4. Remover os literais do código e do histórico do repositório.
5. Rotacionar os segredos que já foram expostos.

**Verificação**

- Nenhum segredo real aparece no código-fonte ou em arquivos versionados.
- A aplicação não inicia sem as configurações obrigatórias.
- Trocar um segredo não exige alteração de código.

---

## P2 — Parametrizar consultas e isolar o acesso a dados

- **Anti-pattern:** C2 — Injeção de SQL.
- **Quando aplicar:** quando uma consulta é montada com entrada externa ou quando o acesso a dados está espalhado pela aplicação.

**Antes**

```text
funcao buscarProduto(id):
    comando = "SELECT * FROM produtos WHERE id = " + id
    RETORNE banco.executar(comando)
```

**Depois**

```text
funcao buscarProduto(id):
    RETORNE repositorioProdutos.buscarPorId(id)

funcao repositorioProdutos.buscarPorId(id):
    comando = "SELECT * FROM produtos WHERE id = ?"
    RETORNE banco.executarParametrizado(comando, [id])
```

**Passos**

1. Substituir toda concatenação/interpolação de valores por marcadores de parâmetro e vínculo de valores.
2. Mover a consulta para a camada de persistência (repositório/DAO).
3. Para partes estruturais dinâmicas (coluna de ordenação, direção, tabela), usar allowlist explícita em vez de concatenar entrada.
4. Não aceitar SQL arbitrário vindo de requisição.

**Verificação**

- Entradas contendo caracteres de escape de SQL são tratadas como valor comum.
- A consulta continua retornando os mesmos resultados para entradas válidas.
- Não há comandos SQL construídos com entrada externa.

---

## P3 — Decompor Classe/Arquivo Deus por domínio e camada

- **Anti-pattern:** C3 — Classe Deus / Método Deus.
- **Quando aplicar:** quando uma unidade concentra responsabilidades de vários domínios ou camadas.

**Antes**

```text
arquivo aplicacao:
    configuraRotas()
    validaProduto()
    executaSqlDeProduto()
    calculaPedido()
    enviaNotificacao()
    geraRelatorio()
```

**Depois**

```text
arquivo configuracaoDeRotas:
    registra controladorProdutos, controladorPedidos, controladorRelatorios

dominio produtos:
    controladorProdutos -> servicoProdutos -> repositorioProdutos
    validacaoDeProduto

dominio pedidos:
    controladorPedidos -> servicoPedidos -> repositorioPedidos
    regrasDePedido

dominio relatorios:
    controladorRelatorios -> servicoRelatorios -> repositorioRelatorios
```

**Passos**

1. Listar as responsabilidades e domínios presentes na unidade original.
2. Definir a fronteira de cada domínio e de cada camada: entrada, regra de negócio, persistência e integração.
3. Extrair cada responsabilidade para uma unidade coesa com nome que revele seu papel.
4. Manter a unidade original apenas como ponto de composição/registro, sem lógica.
5. Migrar os fluxos incrementalmente, preservando o comportamento.

**Verificação**

- Cada unidade tem uma única razão principal para mudar.
- Serviços de domínio podem ser testados sem HTTP e sem banco.
- Nenhuma unidade mistura roteamento, regra de negócio e persistência de domínios diferentes.

---

## P4 — Substituir armazenamento de senha por hash adaptativo

- **Anti-pattern:** C4 — Armazenamento Inseguro de Senhas / Criptografia Fraca.
- **Quando aplicar:** quando senhas são armazenadas em texto puro, com cifra reversível ou com hash rápido sem salt.

**Antes**

```text
funcao armazenarSenha(usuario, senha):
    usuario.senha = hashRapidoSemSal(senha)
```

**Depois**

```text
funcao armazenarSenha(usuario, senha):
    usuario.senha = hashAdaptativo.gerar(senha)
    // salt único por senha + custo configurável

funcao conferirSenha(usuario, senha):
    RETORNE hashAdaptativo.verificar(senha, usuario.senha)
```

**Passos**

1. Escolher um algoritmo de hash adaptativo reconhecido, disponível na stack detectada.
2. Gerar salt único por senha e configurar o custo conforme a capacidade do ambiente.
3. Comparar usando a rotina segura do próprio algoritmo.
4. Migrar hashes legados no próximo login bem-sucedido, sem armazenar a senha em texto puro.
5. Nunca registrar a senha ou o hash em logs/respostas.

**Verificação**

- Senhas novas nunca são armazenadas em texto puro nem com hash rápido determinístico.
- A verificação funciona e a migração de hashes legados está coberta por testes.
- O custo do algoritmo é configurável sem alterar o código de negócio.

---

## P5 — Restringir campos serializados e sanitizar logs

- **Anti-pattern:** C5 — Exposição de Dados Sensíveis.
- **Quando aplicar:** quando respostas, logs ou diagnósticos expõem credenciais, tokens, dados de pagamento ou dados pessoais.

**Antes**

```text
funcao obterUsuario(id):
    RETORNE banco.buscarUsuario(id)
    // retorna todos os campos, incluindo senha e token

registrarLog("checkout", "cartao=" + pagamento.cartao + " chave=" + configuracao.chaveGateway)
```

**Depois**

```text
funcao obterUsuario(id):
    usuario = repositorioUsuarios.buscarPorId(id)
    RETORNE usuarioPublico(usuario)

funcao usuarioPublico(usuario):
    RETORNE {
        id: usuario.id,
        nome: usuario.nome,
        email: usuario.email
    }

registrarLog("checkout", "pedido=" + pedido.id + " status=" + pagamento.status)
```

**Passos**

1. Identificar campos sensíveis nos objetos de domínio e nos pontos de saída.
2. Criar representações de saída com allowlist explícita de campos por operação.
3. Remover dados sensíveis de logs, mensagens de erro e endpoints de diagnóstico.
4. Para logs que precisam de contexto, usar identificadores e metadados não sensíveis.

**Verificação**

- Testes de resposta e de log não encontram senha, token, cartão ou segredo.
- A representação pública não muda quando um campo sensível é adicionado ao domínio.
- Diagnósticos continuam úteis sem expor segredos.

---

## P6 — Extrair regras de negócio do controller para um serviço

- **Anti-pattern:** H1 — Regras de Negócio em Controllers (Fat Controller).
- **Quando aplicar:** quando a rota/controller contém regra de domínio, orquestração de persistência ou integrações.

**Antes**

```text
rota CRIAR_PEDIDO(requisicao):
    dados = requisicao.corpo
    SE dados.itens vazio: RETORNE erro 400
    total = 0
    PARA CADA item EM dados.itens:
        produto = banco.buscarProduto(item.produtoId)
        SE produto.estoque < item.quantidade: RETORNE erro 400
        total = total + produto.preco * item.quantidade
    pedido = banco.inserirPedido(dados.usuarioId, total)
    PARA CADA item: banco.baixarEstoque(item.produtoId, item.quantidade)
    notificarUsuario(dados.usuarioId, pedido)
    RETORNE resposta 201 com pedido
```

**Depois**

```text
rota CRIAR_PEDIDO(requisicao):
    entrada = validarEntradaPedido(requisicao.corpo)
    SE entrada.invalida: RETORNE resposta.erro(400, entrada.erro)
    pedido = servicoPedidos.criar(requisicao.usuario, entrada)
    RETORNE resposta.criado(pedido)

servicoPedidos.criar(usuario, entrada):
    produtos = repositorioProdutos.buscarPorIds(entrada.idsProdutos)
    validarEstoque(produtos, entrada.itens)
    pedido = repositorioPedidos.inserir(usuario.id, entrada.itens, produtos)
    notificacoes.enviarPedidoCriado(usuario, pedido)
    RETORNE pedido
```

**Passos**

1. Identificar no controller o que é adaptação HTTP (ler requisição, validar formato, traduzir resposta) e o que é regra de negócio.
2. Criar um serviço/caso de uso por operação, recebendo dados já extraídos do protocolo.
3. Mover para o serviço as validações de domínio, cálculos, orquestração de repositórios e integrações.
4. Injetar o serviço no controller.
5. Manter o controller fino: entrada, autorização, chamada ao serviço e resposta.

**Verificação**

- O controller só depende do protocolo HTTP e do serviço.
- O serviço pode ser testado sem requisição HTTP.
- A regra de negócio existe em um único lugar e é reutilizável por outros canais.

---

## P7 — Separar domínio e persistência com Repository

- **Anti-pattern:** H2 — Acoplamento Model–Persistência (sem Repository/DAO).
- **Quando aplicar:** quando o modelo de domínio contém persistência ou o acesso ao banco está espalhado por controllers/regras.

**Antes**

```text
classe Pedido:
    id
    itens

    funcao salvar():
        banco.executar("INSERT INTO pedidos ...")

    funcao calcularTotal():
        RETORNE somaDosItens(self.itens)
```

**Depois**

```text
classe Pedido:
    id
    itens

    funcao calcularTotal():
        RETORNE somaDosItens(self.itens)

classe RepositorioPedidos:
    funcao salvar(pedido):
        banco.executarParametrizado("INSERT INTO pedidos ...", [...])
    funcao buscarPorId(id):
        RETORNE banco.executarParametrizado("SELECT ... WHERE id = ?", [id])
```

**Passos**

1. Identificar operações de persistência dentro do domínio.
2. Criar uma interface/abstração de repositório por agregado de domínio.
3. Implementar a persistência na camada de infraestrutura, com mapeamento explícito.
4. Fazer serviços/controllers dependerem da abstração, não do banco.
5. Para operações com múltiplas escritas, coordenar por unidade de trabalho/transação.

**Verificação**

- O domínio pode ser testado sem banco.
- Alterações de esquema ficam confinadas ao repositório e ao mapeamento.
- O serviço não conhece detalhes de SQL/ORM.

---

## P8 — Injetar dependências e usar recursos com escopo

- **Anti-patterns:** H3 — Estado Global Mutável; H4 — Acoplamento Forte / Ausência de Injeção de Dependência; M2 — Conexão Global Compartilhada.
- **Quando aplicar:** quando componentes criam dependências concretas internamente, compartilham estado global mutável ou reutilizam uma única conexão entre requisições.

**Antes**

```text
global conexao = nulo
global cache = {}

funcao obterConexao():
    SE conexao == nulo:
        conexao = abrirConexao()
    RETORNE conexao

rota LISTAR_PEDIDOS():
    pedidos = modeloPedidos.listar(obterConexao())
    cache["ultimos"] = pedidos
    RETORNE pedidos
```

**Depois**

```text
funcao criarAplicacao():
    pool = criarPoolDeConexoes(configuracao)
    repositorioPedidos = criarRepositorioPedidos(pool)
    servicoPedidos = criarServicoPedidos(repositorioPedidos)
    registrarRota(LISTAR_PEDIDOS, criarControladorPedidos(servicoPedidos))

rota LISTAR_PEDIDOS(contexto):
    RETORNE contexto.servicoPedidos.listar()

servicoPedidos.listar():
    unidade = repositorioPedidos.abrirUnidadeDeTrabalho()
    TENTE:
        RETORNE unidade.pedidos.listar()
    FINALMENTE:
        unidade.fechar()
```

**Passos**

1. Remover variáveis globais mutáveis de estado de requisição, cache e contadores.
2. Criar dependências no ponto de composição da aplicação e passá-las por construtor/parâmetro.
3. Depender de abstrações para permitir substituição em testes.
4. Obter conexão/sessão de um pool no início da unidade de trabalho e devolvê-la/fechá-la ao final.
5. Se cache for necessário, tratá-lo como dependência explícita com escopo e política de invalidação definidos.

**Verificação**

- Não há estado mutável compartilhado entre requisições.
- Testes conseguem substituir repositórios/serviços externos.
- Conexões são abertas e fechadas por unidade de trabalho e suportam concorrência.
- O número de dependências recebidas por cada componente é explícito e justificável.

---

## P9 — Proteger rotas sensíveis com guarda de autorização

- **Anti-pattern:** M1 — Rotas Sensíveis sem Proteção.
- **Quando aplicar:** quando operações administrativas, relatórios, reset, exclusão em massa ou execução privilegiada não têm verificação no servidor.

**Antes**

```text
rota ADMIN_RELATORIO_FINANCEIRO(requisicao):
    RETORNE relatorioFinanceiro.gerar()
```

**Depois**

```text
rota ADMIN_RELATORIO_FINANCEIRO(requisicao):
    RETORNE controladorRelatorio.gerar(requisicao)

antesDe(ADMIN_RELATORIO_FINANCEIRO, guarda.autorizar("relatorio:ler"))

funcao guarda.autorizar(permissao):
    usuario = autenticacao.identificar(requisicao)
    SE usuario ausente: RETORNE erro 401
    SE usuario nao possui permissao: RETORNE erro 403
    RETORNE proximo()
```

**Passos**

1. Inventariar rotas administrativas, destrutivas e que retornam dados sensíveis.
2. Aplicar autenticação e autorização no servidor, por middleware/guarda ou verificação explícita.
3. Verificar permissão por papel/recurso, não apenas existência de sessão.
4. Cobrir todas as rotas sensíveis com testes de não autenticado, sem permissão e autorizado.
5. Remover qualquer verificação de segurança que exista apenas no cliente.

**Verificação**

- Requisição sem autenticação recebe 401.
- Usuário sem permissão recebe 403.
- Usuário autorizado mantém o comportamento original.
- Nenhuma rota sensível fica descoberta por engano.

---

## P10 — Eliminar N+1 com carregamento em lote ou junção

- **Anti-pattern:** M3 — Consultas N+1.
- **Quando aplicar:** quando um laço executa uma consulta por item ou acessa relações sob demanda para cada registro.

**Antes**

```text
pedidos = repositorioPedidos.listarTodos()
PARA CADA pedido EM pedidos:
    pedido.itens = banco.executar("SELECT ... FROM itens_pedido WHERE pedido_id = " + pedido.id)
    PARA CADA item EM pedido.itens:
        item.produto = banco.executar("SELECT ... FROM produtos WHERE id = " + item.produtoId)
```

**Depois**

```text
pedidos = repositorioPedidos.listarComItensEProdutos()
RETORNE pedidos

funcao repositorioPedidos.listarComItensEProdutos():
    RETORNE banco.consultar(
        "SELECT pedidos.*, itens.*, produtos.nome
         FROM pedidos
         LEFT JOIN itens_pedido ON itens_pedido.pedido_id = pedidos.id
         LEFT JOIN produtos ON produtos.id = itens_pedido.produto_id"
    ) agrupado por pedido
```

Alternativa igualmente válida: carregar os registros principais em uma consulta, coletar os identificadores e buscar os relacionados em uma segunda consulta em lote, montando o resultado em memória.

**Passos**

1. Localizar o laço e a consulta executada por item.
2. Escolher entre junção/carregamento antecipado ou carregamento em lote por identificadores.
3. Encapsular a consulta no repositório, retornando a estrutura já montada.
4. Evitar duplicar linhas do registro principal ao usar junção; agrupar o resultado.
5. Cobrir com teste que conta as consultas executadas.

**Verificação**

- O número de consultas é constante, independentemente da quantidade de registros.
- O resultado é equivalente ao anterior.
- A consulta está isolada na camada de persistência.

---

## P11 — Centralizar validação e regras de negócio

- **Anti-patterns:** M4 — Regras de Negócio Duplicadas; M5 — Validação de Entrada Ausente ou Inconsistente.
- **Quando aplicar:** quando a mesma regra aparece em vários pontos ou quando entradas chegam sem validação à regra de negócio/persistência.

**Antes**

```text
rota CRIAR_TAREFA:
    SE entrada.status NAO EM ["pendente", "em_andamento", "concluida"]: RETORNE erro
    SE entrada.prioridade < 1 OU entrada.prioridade > 5: RETORNE erro
    ...

rota ATUALIZAR_TAREFA:
    SE entrada.status NAO EM ["pendente", "em_andamento", "concluida"]: RETORNE erro
    SE entrada.prioridade < 1 OU entrada.prioridade > 5: RETORNE erro
    ...
```

**Depois**

```text
constantes:
    STATUS_VALIDOS = ["pendente", "em_andamento", "concluida"]
    PRIORIDADE_MINIMA = 1
    PRIORIDADE_MAXIMA = 5
    TITULO_MINIMO = 3
    TITULO_MAXIMO = 200

funcao validarEntradaTarefa(entrada):
    erros = []
    SE entrada.status NAO EM STATUS_VALIDOS: erros.adicionar("status inválido")
    SE entrada.prioridade FORA DE PRIORIDADE_MINIMA..PRIORIDADE_MAXIMA:
        erros.adicionar("prioridade inválida")
    SE entrada.titulo FORA DE TITULO_MINIMO..TITULO_MAXIMO:
        erros.adicionar("título inválido")
    RETORNE erros

rota CRIAR_TAREFA:
    erros = validarEntradaTarefa(entrada)
    SE erros: RETORNE resposta.erro(400, erros)
    RETORNE servicoTarefas.criar(entrada)

rota ATUALIZAR_TAREFA:
    erros = validarEntradaTarefa(entrada)
    SE erros: RETORNE resposta.erro(400, erros)
    RETORNE servicoTarefas.atualizar(entrada)
```

**Passos**

1. Listar todas as ocorrências da regra/validação e comparar divergências.
2. Extrair constantes e um validador/objeto de valor único no domínio.
3. Fazer todas as rotas/serviços usarem o mesmo validador na fronteira.
4. Diferenciar validação de formato (entrada) de regra de negócio (domínio), mantendo uma única fonte para cada uma.
5. Remover as cópias e cobrir os casos inválidos com testes em todos os fluxos.

**Verificação**

- A mesma entrada inválida produz o mesmo resultado em qualquer rota.
- Alterar uma regra exige mudança em um único lugar.
- Dados inválidos não alcançam a persistência.

---

## P12 — Modernizar APIs obsoletas

- **Anti-pattern:** M6 — Uso de API Obsoleta (Deprecated).
- **Quando aplicar:** quando o código usa uma API cuja obsolescência foi confirmada para a versão declarada do projeto (ver protocolo genérico no catálogo).

**Antes**

```text
// Evidência: API marcada como obsoleta na versão declarada do projeto
resultado = biblioteca.apiObsoleta(entrada)
```

**Depois**

```text
// Equivalente moderno indicado pela documentação oficial da stack detectada
resultado = biblioteca.apiAtual(entrada)
```

**Passos**

1. Confirmar a versão declarada e a evidência de obsolescência (marcador, aviso de ferramenta, documentação oficial de migração).
2. Localizar o equivalente moderno documentado para a stack detectada e verificar diferenças de comportamento: tipos de retorno, erros, nulidade, fuso horário, formato de saída.
3. Introduzir a nova chamada preservando o comportamento observável; encapsular a integração quando ajudar na migração.
4. Atualizar restrições de versão/dependências e remover a API antiga.
5. Cobrir o comportamento com testes antes de remover a chamada legada.

**Verificação**

- Não restam avisos de depreciação para a API no código do projeto.
- O comportamento observável é equivalente ao anterior.
- A versão declarada do projeto é compatível com a API moderna.
- Se não houver equivalente documentado, a migração não foi inventada e o risco foi registrado.

---

## P13 — Tratar exceções específicas e centralizar o tratamento de erros

- **Anti-pattern:** M7 — Ocultação de Erros / Exceções Genéricas.
- **Quando aplicar:** quando exceções genéricas escondem falhas, retornam sucesso indevido ou misturam erros de cliente, negócio e infraestrutura.

**Antes**

```text
rota ATUALIZAR(requisicao):
    TENTE:
        ...
    PEGUE QUALQUER ERRO:
        RETORNE resposta 200 "ok"
```

**Depois**

```text
rota ATUALIZAR(requisicao):
    TENTE:
        ...
    PEGUE ErroDeValidacao COMO erro:
        RETORNE resposta.erro(400, erro.detalhes)
    PEGUE ErroDeConflito COMO erro:
        RETORNE resposta.erro(409, erro.mensagem)
    PEGUE ErroDeInfraestrutura COMO erro:
        registro.erro(erro)
        RETORNE resposta.erro(503, "Serviço indisponível")
    PEGUE ErroDesconhecido COMO erro:
        registro.erro(erro)
        RETORNE resposta.erro(500, "Erro interno")
```

**Passos**

1. Substituir capturas genéricas por exceções específicas de validação, conflito, permissão, infraestrutura e desconhecida.
2. Registrar a causa com contexto (operação, identificador, correlação) sem expor dados sensíveis.
3. Mapear cada tipo de exceção para o código de resposta adequado; não responder sucesso quando houve falha.
4. Em operações com múltiplas escritas, usar transação/rollback ou compensação.
5. Considerar um handler centralizado para traduzir exceções em respostas padronizadas.

**Verificação**

- Nenhuma exceção é silenciada sem registro e sem resposta adequada.
- Erros de validação não viram 500; falhas de infraestrutura são registradas e não vazam detalhes internos.
- Operações parciais não deixam dados inconsistentes.

---

## P14 — Padronizar respostas e erros da API

- **Anti-pattern:** L3 — Respostas de API Inconsistentes.
- **Quando aplicar:** quando endpoints da mesma API usam formatos, códigos ou envelopes diferentes para sucesso e erro.

**Antes**

```text
GET  /itens          -> 200 [{ id, nome }]
POST /itens          -> 200 { "ok": verdadeiro, "id": 1 }
GET  /itens/999      -> 200 { "erro": "não encontrado" }
POST /itens inválido -> 500 "erro interno"
```

**Depois**

```text
GET  /itens          -> 200 { "dados": [{ id, nome }], "erro": nulo }
POST /itens          -> 201 { "dados": { "id": 1 }, "erro": nulo }
GET  /itens/999      -> 404 { "dados": nulo, "erro": { "codigo": "NAO_ENCONTRADO", "mensagem": "..." } }
POST /itens inválido -> 400 { "dados": nulo, "erro": { "codigo": "VALIDACAO", "detalhes": [...] } }
```

**Passos**

1. Definir um contrato único de sucesso e erro (envelope, campos, códigos).
2. Criar funções/objetos de resposta para sucesso, criação e erro, evitando montar o formato manualmente em cada rota.
3. Ajustar os códigos de status: criação com 201, não encontrado com 404, validação com 400, permissão com 401/403.
4. Mapear exceções para o contrato no tratamento centralizado de erros (P13).
5. Se houver clientes existentes, versionar ou documentar a transição.

**Verificação**

- Todos os endpoints seguem o mesmo envelope e os mesmos códigos para casos equivalentes.
- Erros nunca retornam status de sucesso.
- O cliente consegue tratar sucesso e erro de forma uniforme.

---

## P15 — Renomear símbolos e extrair constantes

- **Anti-patterns:** L1 — Nomes Pouco Expressivos; L2 — Números Mágicos e Literais Espalhados.
- **Quando aplicar:** quando nomes opacos ou literais de domínio dificultam a leitura e a manutenção.

**Antes**

```text
funcao calc(p, q):
    SE q > 10000: d = q * 0.1
    SE p.s == "ap": t = 3
    RETORNE d, t
```

**Depois**

```text
constantes:
    LIMITE_DESCONTO_MAXIMO = 10000
    TAXA_DESCONTO_MAXIMO = 0.1
    PRAZO_PADRAO_APROVADO = 3
    STATUS_APROVADO = "ap"

funcao calcularDesconEPrazo(valor, pedido):
    desconto = 0
    SE valor > LIMITE_DESCONTO_MAXIMO:
        desconto = valor * TAXA_DESCONTO_MAXIMO
    prazo = nulo
    SE pedido.status == STATUS_APROVADO:
        prazo = PRAZO_PADRAO_APROVADO
    RETORNE desconto, prazo
```

**Passos**

1. Renomear variáveis, funções e parâmetros para nomes que revelem intenção e vocabulário do domínio.
2. Extrair literais de domínio para constantes nomeadas em um único local.
3. Evitar renomear campos de contrato externo sem camada de mapeamento/versionamento.
4. Manter os nomes consistentes em todo o fluxo (entrada, serviço, persistência, resposta).

**Verificação**

- Um novo leitor entende o propósito da função sem consultar o chamador.
- Alterar um limite/regra exige mudar apenas a constante correspondente.
- Contratos externos permanecem compatíveis.

---

## P16 — Linearizar fluxo assíncrono e remover resíduos

- **Anti-patterns:** L4 — Imports Não Utilizados / Código Morto; L5 — Aninhamento Excessivo / Callback Hell.
- **Quando aplicar:** quando um fluxo sequencial está preso em callbacks aninhados ou quando há imports/símbolos sem uso.

**Antes**

```text
importar moduloNaoUsado
importar bibliotecaAssincrona

funcao processarPedido(dados):
    bibliotecaAssincrona.buscarUsuario(dados.usuarioId, funcao(usuario):
        bibliotecaAssincrona.buscarProdutos(dados.itens, funcao(produtos):
            bibliotecaAssincrona.criarPedido(usuario, produtos, funcao(pedido):
                bibliotecaAssincrona.enviarNotificacao(pedido, funcao():
                    RETORNE pedido
                )
            )
        )
    )
```

**Depois**

```text
importar bibliotecaAssincrona

funcao assincrona processarPedido(dados):
    usuario = AGUARDE bibliotecaAssincrona.buscarUsuario(dados.usuarioId)
    produtos = AGUARDE bibliotecaAssincrona.buscarProdutos(dados.itens)
    pedido = AGUARDE bibliotecaAssincrona.criarPedido(usuario, produtos)
    AGUARDE bibliotecaAssincrona.enviarNotificacao(pedido)
    RETORNE pedido
```

**Passos**

1. Converter cada nível de callback em etapa linear do fluxo assíncrono (aguardar/promessa), com um único ponto de tratamento de erro.
2. Extrair etapas reutilizáveis para funções pequenas quando o fluxo ficar longo.
3. Avaliar se operações independentes podem ser executadas em paralelo; manter sequenciais as que têm dependência.
4. Remover imports, variáveis, funções e trechos sem uso após confirmar que não há referência indireta.
5. Remover código comentado obsoleto.

**Verificação**

- O fluxo principal é legível linearmente e propaga falhas corretamente.
- Testes cobrem sucesso e erro de cada etapa.
- Não restam imports/símbolos sem uso nem código morto.
