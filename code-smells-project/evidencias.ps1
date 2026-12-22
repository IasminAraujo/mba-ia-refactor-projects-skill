# Script de evidencias da API da Loja (code-smells-project)
# Executa chamadas reais aos endpoints e exibe um relatorio formatado no console.
#
# Uso:
#   .\evidencias.ps1
#   .\evidencias.ps1 -BaseUrl http://localhost:5000
#   .\evidencias.ps1 -BaseUrl http://localhost:5000 -ExecutarResetAdmin
#
# O script grava tambem um log em evidencias\evidencia-AAAAMMDD-HHmmss.txt
#
# Observacao: o script cria registros temporarios (usuario, pedido e produto) para
# comprovar as rotas de escrita. Por padrao ele restaura o estoque do produto usado
# no pedido e remove o produto temporario; usuario e pedido criados permanecem porque
# a API nao possui endpoints de exclusao para eles. Para executar o reset administrativo
# completo, use -ExecutarResetAdmin somente contra um banco temporario.

param(
    [string]$BaseUrl = 'http://localhost:5000',
    [switch]$SemLog,
    [switch]$ExecutarResetAdmin
)

$ErrorActionPreference = 'Stop'
$BaseUrl = $BaseUrl.TrimEnd('/')

# Garante exibicao correta de acentos no console (Windows PowerShell 5.1 e PowerShell 7)
try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $OutputEncoding = [System.Text.Encoding]::UTF8
} catch { }

$script:Log = New-Object System.Collections.Generic.List[string]
$script:Checks = New-Object System.Collections.Generic.List[object]
$script:StepNum = 0
$script:Passed = 0
$script:Failed = 0

function Write-Line {
    param(
        [string]$Text = '',
        [ConsoleColor]$Color = [ConsoleColor]::Gray
    )
    Write-Host $Text -ForegroundColor $Color
    $script:Log.Add($Text)
}

function Format-Row {
    param(
        [string[]]$Values,
        [int[]]$Widths
    )
    $cells = @()
    for ($i = 0; $i -lt $Values.Count; $i++) {
        $value = [string]$Values[$i]
        if ($value.Length -gt $Widths[$i]) {
            $value = $value.Substring(0, $Widths[$i] - 1) + '~'
        }
        $cells += $value.PadRight($Widths[$i])
    }
    return ($cells -join '  ').TrimEnd()
}

$script:StatusText = @{
    200 = 'OK'; 201 = 'Created'; 400 = 'Bad Request'; 401 = 'Unauthorized'
    403 = 'Forbidden'; 404 = 'Not Found'; 409 = 'Conflict'; 500 = 'Internal Server Error'
}

function New-ApiSession {
    return New-Object System.Net.CookieContainer
}

function Invoke-Api {
    param(
        [string]$Method,
        [string]$Path,
        $Session = $null,
        $Body = $null
    )

    $uri = "$BaseUrl$Path"
    $request = [System.Net.HttpWebRequest][System.Net.WebRequest]::Create($uri)
    $request.Method = $Method
    $request.Timeout = 10000
    $request.ReadWriteTimeout = 10000
    if ($null -ne $Session) {
        $request.CookieContainer = $Session
    } else {
        $request.CookieContainer = New-ApiSession
    }

    if ($null -ne $Body) {
        $json = ($Body | ConvertTo-Json -Depth 5 -Compress)
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
        $request.ContentType = 'application/json; charset=utf-8'
        $request.ContentLength = $bytes.Length
        $stream = $request.GetRequestStream()
        $stream.Write($bytes, 0, $bytes.Length)
        $stream.Close()
    }

    try {
        $response = $request.GetResponse()
    } catch [System.Net.WebException] {
        if ($null -ne $_.Exception.Response) {
            $response = $_.Exception.Response
        } else {
            throw "Nao foi possivel conectar em $uri. O servidor esta rodando? ($($_.Exception.Message))"
        }
    }

    $status = [int]$response.StatusCode
    $reader = New-Object System.IO.StreamReader($response.GetResponseStream(), [System.Text.Encoding]::UTF8)
    $raw = $reader.ReadToEnd().Trim()
    $reader.Close()
    $response.Close()

    $data = $null
    if ($raw) {
        try { $data = $raw | ConvertFrom-Json } catch { $data = $raw }
    }

    $statusLabel = "$status"
    if ($script:StatusText.ContainsKey($status)) {
        $statusLabel = "$status $($script:StatusText[$status])"
    }

    return [pscustomobject]@{
        Status      = $status
        StatusLabel = $statusLabel
        Data        = $data
        Raw         = $raw
    }
}

function Start-Step {
    param([string]$Title)
    $script:StepNum++
    $numero = ('{0:00}' -f $script:StepNum)
    Write-Line ''
    Write-Line "[$numero] $Title" ([ConsoleColor]::Yellow)
}

function Write-Request {
    param(
        [string]$Method,
        [string]$Path,
        [string]$Extra = ''
    )
    $line = "     -> $Method $Path"
    if ($Extra) { $line += "  $Extra" }
    Write-Line $line ([ConsoleColor]::DarkGray)
}

function Write-Http {
    param($Response, [string]$Detail = '')
    $line = "     <- HTTP $($Response.StatusLabel)"
    if ($Detail) { $line += " | $Detail" }
    Write-Line $line ([ConsoleColor]::White)
}

function Add-Check {
    param(
        [string]$Nome,
        [string]$Esperado,
        [string]$Obtido,
        [bool]$Ok,
        [string]$Detalhe = ''
    )
    $script:Checks.Add([pscustomobject]@{
        N           = $script:Checks.Count + 1
        Verificacao = $Nome
        Esperado    = $Esperado
        Obtido      = $Obtido
        Ok          = $Ok
    })
    if ($Ok) {
        $script:Passed++
        $msg = '     [OK] PASSOU'
        if ($Detalhe) { $msg += " - $Detalhe" }
        Write-Line $msg ([ConsoleColor]::Green)
    } else {
        $script:Failed++
        $msg = "     [FALHOU] esperado: $Esperado | obtido: $Obtido"
        if ($Detalhe) { $msg += " - $Detalhe" }
        Write-Line $msg ([ConsoleColor]::Red)
    }
}

function Test-SemCampoSenha {
    param($Objeto)
    if ($null -eq $Objeto) { return $true }
    $campos = @($Objeto.PSObject.Properties.Name)
    return -not ($campos -contains 'senha' -or $campos -contains 'password' -or $campos -contains 'password_hash')
}

# ============================================================================
# Execucao principal
# ============================================================================
$inicio = Get-Date
$tempProdutoId = $null
$tempUsuarioId = $null
$tempPedidoId = $null
$estoqueRestaurado = $false
$adminSession = New-ApiSession
$clienteSession = New-ApiSession
$novoUsuarioSession = New-ApiSession
$produto1Original = $null
$initialProducts = $null
$initialUsers = $null
$initialOrders = $null

try {
    if (-not $SemLog) { try { Clear-Host } catch { } }

    Write-Line '===================================================================' Cyan
    Write-Line '  EVIDENCIA DE FUNCIONAMENTO - API DA LOJA' Cyan
    Write-Line "  Base URL  : $BaseUrl" Cyan
    Write-Line "  Executado : $($inicio.ToString('dd/MM/yyyy HH:mm:ss'))" Cyan
    Write-Line '  Teste manual dos endpoints via HTTP (PowerShell)' Cyan
    Write-Line '===================================================================' Cyan

    # ------------------------------------------------------------------
    # 1. Endpoints publicos
    # ------------------------------------------------------------------
    Start-Step 'Health check (endpoint publico)'
    Write-Request 'GET' '/health'
    $r = Invoke-Api -Method 'GET' -Path '/health'
    Write-Http $r $r.Raw
    $healthOk = ($r.Status -eq 200) -and $r.Data.sucesso -and ($r.Data.dados.status -eq 'ok') -and $r.Data.dados.counts
    $semDadosSensiveis = ($r.Raw -notmatch 'secret_key') -and ($r.Raw -notmatch 'db_path') -and ($r.Raw -notmatch '"debug"')
    Add-Check 'GET /health' '200 ok + counts sem dados sensiveis' "$($r.Status) / $($r.Data.dados.status)" ($healthOk -and $semDadosSensiveis)
    if ($r.Status -eq 200 -and $r.Data.dados.counts) {
        $initialProducts = [int]$r.Data.dados.counts.produtos
        $initialUsers = [int]$r.Data.dados.counts.usuarios
        $initialOrders = [int]$r.Data.dados.counts.pedidos
    }

    Start-Step 'Identificacao da API (endpoint publico)'
    Write-Request 'GET' '/'
    $r = Invoke-Api -Method 'GET' -Path '/'
    Write-Http $r $r.Raw
    Add-Check 'GET /' '200 com mensagem e endpoints' $r.Status (($r.Status -eq 200) -and $r.Data.sucesso -and $r.Data.dados.mensagem -and $r.Data.dados.endpoints)

    Start-Step 'Listagem de produtos (dados do seed)'
    Write-Request 'GET' '/produtos'
    $r = Invoke-Api -Method 'GET' -Path '/produtos'
    $produtos = @($r.Data.dados)
    Write-Http $r ("total: $($produtos.Count) produtos")
    if ($produtos.Count -gt 0) {
        Write-Line -Text ('       ' + (Format-Row @('ID', 'Nome', 'Preco', 'Estoque', 'Categoria') @(4, 28, 10, 8, 14))) -Color DarkGray
        foreach ($p in ($produtos | Select-Object -First 5)) {
            Write-Line -Text ('       ' + (Format-Row @([string]$p.id, [string]$p.nome, [string]$p.preco, [string]$p.estoque, [string]$p.categoria) @(4, 28, 10, 8, 14)))
        }
        if ($produtos.Count -gt 5) { Write-Line -Text "       ... e mais $($produtos.Count - 5) produtos" -Color DarkGray }
    }
    Add-Check 'GET /produtos' '200 com produtos do seed' "$($r.Status) / $($produtos.Count) produtos" (($r.Status -eq 200) -and ($produtos.Count -ge 10) -and ($produtos.Count -eq $initialProducts))

    Start-Step 'Detalhar um produto e guardar estado original'
    Write-Request 'GET' '/produtos/1'
    $r = Invoke-Api -Method 'GET' -Path '/produtos/1'
    $produto1Original = $r.Data.dados
    Write-Http $r ("id=$($produto1Original.id) | $($produto1Original.nome) | preco=$($produto1Original.preco) | estoque=$($produto1Original.estoque)")
    Add-Check 'GET /produtos/1' '200' $r.Status (($r.Status -eq 200) -and ($r.Data.dados.id -eq 1))

    Start-Step 'Busca com filtros (termo, categoria e faixa de preco)'
    Write-Request 'GET' '/produtos/busca?q=SSD&categoria=informatica&preco_min=100&preco_max=1000'
    $r = Invoke-Api -Method 'GET' -Path '/produtos/busca?q=SSD&categoria=informatica&preco_min=100&preco_max=1000'
    $encontrados = @($r.Data.dados)
    Write-Http $r ("encontrados: $($encontrados.Count) | nomes: $(($encontrados | ForEach-Object { $_.nome }) -join '; ')")
    $filtroOk = ($r.Status -eq 200) -and ($encontrados.Count -eq 1) -and ($encontrados[0].nome -eq 'SSD 1TB')
    Add-Check 'GET /produtos/busca filtrado' '200 somente SSD 1TB' "$($r.Status) / $($encontrados.Count) produtos" $filtroOk

    Start-Step 'Busca com preco invalido deve retornar 400'
    Write-Request 'GET' '/produtos/busca?preco_min=abc'
    $r = Invoke-Api -Method 'GET' -Path '/produtos/busca?preco_min=abc'
    Write-Http $r $r.Raw
    Add-Check 'GET /produtos/busca preco invalido' '400' $r.Status ($r.Status -eq 400)

    Start-Step 'Erro: produto inexistente'
    Write-Request 'GET' '/produtos/999999'
    $r = Invoke-Api -Method 'GET' -Path '/produtos/999999'
    Write-Http $r $r.Raw
    Add-Check 'GET /produtos/999999' '404' $r.Status ($r.Status -eq 404)

    # ------------------------------------------------------------------
    # 2. Autenticacao, autorizacao e sessao
    # ------------------------------------------------------------------
    Start-Step 'Rotas sensiveis sem sessao devem retornar 401'
    Write-Request 'GET' '/usuarios' '(sem sessao)'
    $rUsuarios = Invoke-Api -Method 'GET' -Path '/usuarios'
    Write-Http $rUsuarios $rUsuarios.Raw
    Add-Check 'GET /usuarios sem sessao' '401' $rUsuarios.Status ($rUsuarios.Status -eq 401)

    Write-Request 'POST' '/produtos' '(sem sessao)'
    $rProduto = Invoke-Api -Method 'POST' -Path '/produtos' -Body @{ nome = 'X'; preco = 1; estoque = 1 }
    Write-Http $rProduto $rProduto.Raw
    Add-Check 'POST /produtos sem sessao' '401' $rProduto.Status ($rProduto.Status -eq 401)

    Write-Request 'GET' '/relatorios/vendas' '(sem sessao)'
    $rRel = Invoke-Api -Method 'GET' -Path '/relatorios/vendas'
    Write-Http $rRel $rRel.Raw
    Add-Check 'GET /relatorios/vendas sem sessao' '401' $rRel.Status ($rRel.Status -eq 401)

    Write-Request 'POST' '/admin/reset-db' '(sem sessao)'
    $rReset = Invoke-Api -Method 'POST' -Path '/admin/reset-db'
    Write-Http $rReset $rReset.Raw
    Add-Check 'POST /admin/reset-db sem sessao' '401' $rReset.Status ($rReset.Status -eq 401)

    Write-Request 'POST' '/admin/query' '(sem sessao)'
    $rQuery = Invoke-Api -Method 'POST' -Path '/admin/query' -Body @{ sql = 'SELECT 1' }
    Write-Http $rQuery $rQuery.Raw
    Add-Check 'POST /admin/query sem sessao' '401' $rQuery.Status ($rQuery.Status -eq 401)

    Start-Step 'Login com senha incorreta deve ser bloqueado'
    Write-Request 'POST' '/login' '{"email":"admin@loja.com","senha":"***"}'
    $r = Invoke-Api -Method 'POST' -Path '/login' -Body @{ email = 'admin@loja.com'; senha = 'errada' }
    Write-Http $r $r.Raw
    Add-Check 'POST /login senha errada' '401' $r.Status ($r.Status -eq 401)

    Start-Step 'Login como administrador'
    Write-Request 'POST' '/login' '{"email":"admin@loja.com","senha":"***"}'
    $r = Invoke-Api -Method 'POST' -Path '/login' -Session $adminSession -Body @{ email = 'admin@loja.com'; senha = 'admin123' }
    Write-Http $r ("usuario: $($r.Data.dados.nome) ($($r.Data.dados.tipo)) | sessao: cookie")
    $adminOk = ($r.Status -eq 200) -and $r.Data.sucesso -and ($r.Data.dados.tipo -eq 'admin') -and (Test-SemCampoSenha $r.Data.dados)
    Add-Check 'POST /login admin' '200 + sessao sem senha' $r.Status $adminOk

    Start-Step 'Login como cliente (joao@email.com)'
    Write-Request 'POST' '/login' '{"email":"joao@email.com","senha":"***"}'
    $r = Invoke-Api -Method 'POST' -Path '/login' -Session $clienteSession -Body @{ email = 'joao@email.com'; senha = '123456' }
    Write-Http $r ("usuario: $($r.Data.dados.nome) ($($r.Data.dados.tipo)) | sessao: cookie")
    $clienteOk = ($r.Status -eq 200) -and $r.Data.sucesso -and ($r.Data.dados.tipo -eq 'cliente') -and (Test-SemCampoSenha $r.Data.dados)
    Add-Check 'POST /login cliente' '200 + sessao sem senha' $r.Status $clienteOk

    Start-Step 'Listagem de usuarios (admin) sem expor senhas'
    Write-Request 'GET' '/usuarios' '(sessao admin)'
    $r = Invoke-Api -Method 'GET' -Path '/usuarios' -Session $adminSession
    $usuarios = @($r.Data.dados)
    Write-Http $r ("total: $($usuarios.Count) usuarios")
    if ($usuarios.Count -gt 0) {
        Write-Line -Text ('       ' + (Format-Row @('ID', 'Nome', 'Email', 'Tipo') @(4, 18, 24, 10))) -Color DarkGray
        foreach ($u in $usuarios) {
            Write-Line -Text ('       ' + (Format-Row @([string]$u.id, [string]$u.nome, [string]$u.email, [string]$u.tipo) @(4, 18, 24, 10)))
        }
    }
    $semSenhaLista = @($usuarios | Where-Object { -not (Test-SemCampoSenha $_) }).Count -eq 0
    Add-Check 'GET /usuarios (admin) sem senhas' '200 lista sem senha' "$($r.Status) / $($usuarios.Count) usuarios" (($r.Status -eq 200) -and ($usuarios.Count -eq $initialUsers) -and $semSenhaLista)

    Start-Step 'Detalhar um usuario (admin) sem expor senha'
    Write-Request 'GET' '/usuarios/1' '(sessao admin)'
    $r = Invoke-Api -Method 'GET' -Path '/usuarios/1' -Session $adminSession
    Write-Http $r ("id=$($r.Data.dados.id) | $($r.Data.dados.nome) <$($r.Data.dados.email)> | tipo=$($r.Data.dados.tipo)")
    Add-Check 'GET /usuarios/1 (admin) sem senha' '200' $r.Status (($r.Status -eq 200) -and (Test-SemCampoSenha $r.Data.dados))

    Start-Step 'Cliente nao pode listar usuarios'
    Write-Request 'GET' '/usuarios' '(sessao cliente)'
    $r = Invoke-Api -Method 'GET' -Path '/usuarios' -Session $clienteSession
    Write-Http $r $r.Raw
    Add-Check 'GET /usuarios como cliente' '403' $r.Status ($r.Status -eq 403)

    Start-Step 'Cliente nao pode acessar relatorio de vendas'
    Write-Request 'GET' '/relatorios/vendas' '(sessao cliente)'
    $r = Invoke-Api -Method 'GET' -Path '/relatorios/vendas' -Session $clienteSession
    Write-Http $r $r.Raw
    Add-Check 'GET /relatorios/vendas como cliente' '403' $r.Status ($r.Status -eq 403)

    Start-Step 'Cliente nao pode acessar rotas administrativas'
    Write-Request 'POST' '/admin/reset-db' '(sessao cliente)'
    $r = Invoke-Api -Method 'POST' -Path '/admin/reset-db' -Session $clienteSession
    Write-Http $r $r.Raw
    Add-Check 'POST /admin/reset-db como cliente' '403' $r.Status ($r.Status -eq 403)

    Write-Request 'POST' '/admin/query' '(sessao cliente)'
    $r = Invoke-Api -Method 'POST' -Path '/admin/query' -Session $clienteSession -Body @{ sql = 'SELECT 1' }
    Write-Http $r $r.Raw
    Add-Check 'POST /admin/query como cliente' '403' $r.Status ($r.Status -eq 403)

    Start-Step 'Admin nao pode executar SQL arbitrario'
    Write-Request 'POST' '/admin/query' '{"sql":"SELECT 1"} (sessao admin)'
    $r = Invoke-Api -Method 'POST' -Path '/admin/query' -Session $adminSession -Body @{ sql = 'SELECT 1' }
    Write-Http $r $r.Raw
    Add-Check 'POST /admin/query admin bloqueado' '400' $r.Status ($r.Status -eq 400)

    # ------------------------------------------------------------------
    # 3. Consultas administrativas
    # ------------------------------------------------------------------
    Start-Step 'Relatorio de vendas (admin)'
    Write-Request 'GET' '/relatorios/vendas' '(sessao admin)'
    $r = Invoke-Api -Method 'GET' -Path '/relatorios/vendas' -Session $adminSession
    $rel = $r.Data.dados
    Write-Http $r ("pedidos=$($rel.total_pedidos) | bruto=$($rel.faturamento_bruto) | desconto=$($rel.desconto_aplicavel) | liquido=$($rel.faturamento_liquido) | ticket=$($rel.ticket_medio)")
    $relOk = ($r.Status -eq 200) -and ($null -ne $rel.total_pedidos) -and ($null -ne $rel.faturamento_bruto) -and ($null -ne $rel.faturamento_liquido)
    Add-Check 'GET /relatorios/vendas (admin)' '200 com indicadores' $r.Status $relOk

    # ------------------------------------------------------------------
    # 4. CRUD de produtos
    # ------------------------------------------------------------------
    $sufixo = Get-Date -Format 'HHmmss'

    Start-Step 'Criar produto (admin)'
    Write-Request 'POST' '/produtos' '{"nome":"Produto Evidencia ...","preco":10.5,...}'
    $r = Invoke-Api -Method 'POST' -Path '/produtos' -Session $adminSession -Body @{
        nome = "Produto Evidencia $sufixo"; descricao = 'Criado pelo script de evidencia'
        preco = 10.5; estoque = 5; categoria = 'informatica'
    }
    $tempProdutoId = $r.Data.dados.id
    Write-Http $r ("id=$tempProdutoId | mensagem=$($r.Data.mensagem)")
    Add-Check 'POST /produtos (admin)' '201' $r.Status (($r.Status -eq 201) -and $tempProdutoId)

    Start-Step 'Detalhar o produto criado'
    Write-Request 'GET' "/produtos/$tempProdutoId"
    $r = Invoke-Api -Method 'GET' -Path "/produtos/$tempProdutoId"
    Write-Http $r ("id=$($r.Data.dados.id) | nome=$($r.Data.dados.nome) | estoque=$($r.Data.dados.estoque)")
    Add-Check 'GET /produtos/{novo}' '200' $r.Status (($r.Status -eq 200) -and ($r.Data.dados.id -eq $tempProdutoId))

    Start-Step 'Atualizar o produto criado (admin)'
    Write-Request 'PUT' "/produtos/$tempProdutoId" '{"nome":"Produto Evidencia Editado","preco":20,"estoque":7,...}'
    $r = Invoke-Api -Method 'PUT' -Path "/produtos/$tempProdutoId" -Session $adminSession -Body @{
        nome = "Produto Evidencia $sufixo (editado)"; descricao = 'Atualizado pelo script de evidencia'
        preco = 20.0; estoque = 7; categoria = 'moveis'
    }
    Write-Http $r ("mensagem=$($r.Data.mensagem)")
    Add-Check 'PUT /produtos/{id} (admin)' '200' $r.Status (($r.Status -eq 200) -and $r.Data.sucesso)

    Start-Step 'Confirmar atualizacao do produto'
    Write-Request 'GET' "/produtos/$tempProdutoId"
    $r = Invoke-Api -Method 'GET' -Path "/produtos/$tempProdutoId"
    Write-Http $r ("nome=$($r.Data.dados.nome) | preco=$($r.Data.dados.preco) | categoria=$($r.Data.dados.categoria)")
    Add-Check 'GET /produtos/{atualizado}' '200 com dados atualizados' $r.Status (($r.Status -eq 200) -and ($r.Data.dados.preco -eq 20) -and ($r.Data.dados.categoria -eq 'moveis'))

    Start-Step 'Validacao: produto com preco negativo'
    Write-Request 'POST' '/produtos' '{"nome":"Invalido","preco":-1,"estoque":1}'
    $r = Invoke-Api -Method 'POST' -Path '/produtos' -Session $adminSession -Body @{ nome = 'Invalido'; preco = -1; estoque = 1 }
    Write-Http $r $r.Raw
    Add-Check 'POST /produtos preco negativo' '400' $r.Status ($r.Status -eq 400)

    Start-Step 'Erro: atualizar produto inexistente'
    Write-Request 'PUT' '/produtos/999999' '{"nome":"X","preco":1,"estoque":1}'
    $r = Invoke-Api -Method 'PUT' -Path '/produtos/999999' -Session $adminSession -Body @{ nome = 'XX'; preco = 1; estoque = 1 }
    Write-Http $r $r.Raw
    Add-Check 'PUT /produtos/999999' '404' $r.Status ($r.Status -eq 404)

    # ------------------------------------------------------------------
    # 5. Criacao de usuario, login e pedidos
    # ------------------------------------------------------------------
    $novoEmail = "evidencia_$sufixo@email.com"
    Start-Step 'Criar usuario (admin)'
    Write-Request 'POST' '/usuarios' "{`"nome`":`"Usuario Evidencia`",`"email`":`"$novoEmail`",`"senha`":`"***`"}"
    $r = Invoke-Api -Method 'POST' -Path '/usuarios' -Session $adminSession -Body @{
        nome = 'Usuario Evidencia'; email = $novoEmail; senha = 'senhaEvidencia123'
    }
    $tempUsuarioId = $r.Data.dados.id
    Write-Http $r ("id=$tempUsuarioId | email=$novoEmail | senha exposta: $([bool]($r.Raw -match 'senha'))")
    Add-Check 'POST /usuarios (admin)' '201 sem expor senha' $r.Status (($r.Status -eq 201) -and $tempUsuarioId -and ($r.Raw -notmatch 'senha'))

    Start-Step 'Login com o usuario recem-criado'
    Write-Request 'POST' '/login' "{`"email`":`"$novoEmail`",`"senha`":`"***`"}"
    $r = Invoke-Api -Method 'POST' -Path '/login' -Session $novoUsuarioSession -Body @{ email = $novoEmail; senha = 'senhaEvidencia123' }
    Write-Http $r ("usuario: $($r.Data.dados.nome) ($($r.Data.dados.tipo)) | sessao: cookie")
    $novoLoginOk = ($r.Status -eq 200) -and $r.Data.sucesso -and ($r.Data.dados.tipo -eq 'cliente') -and (Test-SemCampoSenha $r.Data.dados)
    Add-Check 'POST /login usuario criado' '200 + sessao' $r.Status $novoLoginOk

    Start-Step 'Usuario comum nao pode acessar listagem de usuarios'
    Write-Request 'GET' '/usuarios' '(sessao usuario criado)'
    $r = Invoke-Api -Method 'GET' -Path '/usuarios' -Session $novoUsuarioSession
    Write-Http $r $r.Raw
    Add-Check 'GET /usuarios como usuario criado' '403' $r.Status ($r.Status -eq 403)

    Start-Step 'Admin detalha o usuario criado'
    Write-Request 'GET' "/usuarios/$tempUsuarioId" '(sessao admin)'
    $r = Invoke-Api -Method 'GET' -Path "/usuarios/$tempUsuarioId" -Session $adminSession
    Write-Http $r ("id=$($r.Data.dados.id) | $($r.Data.dados.email)")
    Add-Check 'GET /usuarios/{novo} (admin)' '200 sem senha' $r.Status (($r.Status -eq 200) -and (Test-SemCampoSenha $r.Data.dados))

    Start-Step 'Criar pedido (usuario criado) usando produto do seed'
    $estoqueInicialProduto1 = [int]$produto1Original.estoque
    Write-Request 'POST' '/pedidos' "{`"usuario_id`":$tempUsuarioId,`"itens`":[{`"produto_id`":1,`"quantidade`":1}]}"
    $r = Invoke-Api -Method 'POST' -Path '/pedidos' -Session $novoUsuarioSession -Body @{
        usuario_id = $tempUsuarioId
        itens = @(@{ produto_id = 1; quantidade = 1 })
    }
    $tempPedidoId = $r.Data.dados.pedido_id
    Write-Http $r ("pedido_id=$tempPedidoId | total=$($r.Data.dados.total)")
    Add-Check 'POST /pedidos' '201 com pedido e total' $r.Status (($r.Status -eq 201) -and $tempPedidoId -and ($r.Data.dados.total -eq $produto1Original.preco))

    Start-Step 'Confirmar baixa de estoque apos o pedido'
    Write-Request 'GET' '/produtos/1'
    $r = Invoke-Api -Method 'GET' -Path '/produtos/1'
    Write-Http $r ("estoque anterior=$estoqueInicialProduto1 | estoque atual=$($r.Data.dados.estoque)")
    Add-Check 'GET /produtos/1 estoque decrementado' 'estoque anterior - 1' $r.Status (($r.Status -eq 200) -and ($r.Data.dados.estoque -eq ($estoqueInicialProduto1 - 1)))

    Start-Step 'Validacao: pedido com estoque insuficiente'
    Write-Request 'POST' '/pedidos' '{"usuario_id":...,"itens":[{"produto_id":1,"quantidade":999}]}'
    $r = Invoke-Api -Method 'POST' -Path '/pedidos' -Session $novoUsuarioSession -Body @{
        usuario_id = $tempUsuarioId
        itens = @(@{ produto_id = 1; quantidade = 999 })
    }
    Write-Http $r $r.Raw
    Add-Check 'POST /pedidos estoque insuficiente' '400' $r.Status ($r.Status -eq 400)

    Start-Step 'Validacao: pedido com quantidade negativa'
    Write-Request 'POST' '/pedidos' '{"usuario_id":...,"itens":[{"produto_id":1,"quantidade":-1}]}'
    $r = Invoke-Api -Method 'POST' -Path '/pedidos' -Session $novoUsuarioSession -Body @{
        usuario_id = $tempUsuarioId
        itens = @(@{ produto_id = 1; quantidade = -1 })
    }
    Write-Http $r $r.Raw
    Add-Check 'POST /pedidos quantidade invalida' '400' $r.Status ($r.Status -eq 400)

    Start-Step 'Listar pedidos do proprio usuario'
    Write-Request 'GET' "/pedidos/usuario/$tempUsuarioId" '(sessao usuario criado)'
    $r = Invoke-Api -Method 'GET' -Path "/pedidos/usuario/$tempUsuarioId" -Session $novoUsuarioSession
    $pedidosUsuario = @($r.Data.dados)
    $itemNome = $null
    if ($pedidosUsuario.Count -gt 0 -and @($pedidosUsuario[0].itens).Count -gt 0) {
        $itemNome = $pedidosUsuario[0].itens[0].produto_nome
    }
    Write-Http $r ("pedidos=$($pedidosUsuario.Count) | primeiro item=$itemNome)")
    $pedidoListaOk = ($r.Status -eq 200) -and ($pedidosUsuario.Count -ge 1) -and ($itemNome -eq $produto1Original.nome)
    Add-Check 'GET /pedidos/usuario/{proprio}' '200 com itens e nome do produto' $r.Status $pedidoListaOk

    Start-Step 'Usuario comum nao pode ver pedidos de outro usuario'
    Write-Request 'GET' '/pedidos/usuario/1' '(sessao usuario criado)'
    $r = Invoke-Api -Method 'GET' -Path '/pedidos/usuario/1' -Session $novoUsuarioSession
    Write-Http $r $r.Raw
    Add-Check 'GET /pedidos/usuario/1 como outro usuario' '403' $r.Status ($r.Status -eq 403)

    Start-Step 'Admin lista todos os pedidos'
    Write-Request 'GET' '/pedidos' '(sessao admin)'
    $r = Invoke-Api -Method 'GET' -Path '/pedidos' -Session $adminSession
    $todosPedidos = @($r.Data.dados)
    $contemPedido = @($todosPedidos | Where-Object { $_.id -eq $tempPedidoId }).Count -eq 1
    Write-Http $r ("total: $($todosPedidos.Count) pedidos | pedido $tempPedidoId presente: $contemPedido")
    Add-Check 'GET /pedidos (admin)' '200 contendo pedido criado' $r.Status (($r.Status -eq 200) -and $contemPedido)

    Start-Step 'Atualizar status do pedido (admin)'
    Write-Request 'PUT' "/pedidos/$tempPedidoId/status" '{"status":"aprovado"} (sessao admin)'
    $r = Invoke-Api -Method 'PUT' -Path "/pedidos/$tempPedidoId/status" -Session $adminSession -Body @{ status = 'aprovado' }
    Write-Http $r ("mensagem=$($r.Data.mensagem)")
    Add-Check 'PUT /pedidos/{id}/status (admin)' '200' $r.Status (($r.Status -eq 200) -and $r.Data.sucesso)

    Start-Step 'Validacao: status de pedido invalido'
    Write-Request 'PUT' "/pedidos/$tempPedidoId/status" '{"status":"invalido"} (sessao admin)'
    $r = Invoke-Api -Method 'PUT' -Path "/pedidos/$tempPedidoId/status" -Session $adminSession -Body @{ status = 'invalido' }
    Write-Http $r $r.Raw
    Add-Check 'PUT /pedidos/{id}/status invalido' '400' $r.Status ($r.Status -eq 400)

    Start-Step 'Erro: status de pedido inexistente'
    Write-Request 'PUT' '/pedidos/999999/status' '{"status":"aprovado"} (sessao admin)'
    $r = Invoke-Api -Method 'PUT' -Path '/pedidos/999999/status' -Session $adminSession -Body @{ status = 'aprovado' }
    Write-Http $r $r.Raw
    Add-Check 'PUT /pedidos/999999/status' '404' $r.Status ($r.Status -eq 404)

    Start-Step 'Relatorio de vendas reflete o novo pedido'
    Write-Request 'GET' '/relatorios/vendas' '(sessao admin)'
    $r = Invoke-Api -Method 'GET' -Path '/relatorios/vendas' -Session $adminSession
    $rel = $r.Data.dados
    Write-Http $r ("pedidos=$($rel.total_pedidos) | aprovados=$($rel.pedidos_aprovados) | bruto=$($rel.faturamento_bruto)")
    Add-Check 'GET /relatorios/vendas apos pedido' '200 com pedidos_aprovados >= 1' $r.Status (($r.Status -eq 200) -and ($rel.total_pedidos -eq ($initialOrders + 1)) -and ($rel.pedidos_aprovados -ge 1))

    # ------------------------------------------------------------------
    # 6. Limpeza e integridade
    # ------------------------------------------------------------------
    $produtoDeletadoId = $tempProdutoId
    Start-Step 'Deletar o produto temporario (admin)'
    Write-Request 'DELETE' "/produtos/$tempProdutoId" '(sessao admin)'
    $r = Invoke-Api -Method 'DELETE' -Path "/produtos/$tempProdutoId" -Session $adminSession
    Write-Http $r $r.Raw
    Add-Check 'DELETE /produtos/{id} (admin)' '200' $r.Status (($r.Status -eq 200) -and $r.Data.sucesso)
    if ($r.Status -eq 200) { $tempProdutoId = $null }

    Start-Step 'Confirmar que o produto deletado nao existe mais'
    Write-Request 'GET' "/produtos/$produtoDeletadoId"
    $r = Invoke-Api -Method 'GET' -Path "/produtos/$produtoDeletadoId"
    Write-Http $r $r.Raw
    Add-Check 'GET /produtos/{deletado}' '404' $r.Status ($r.Status -eq 404)

    Start-Step 'Restaurar estoque do produto do seed alterado pelo pedido'
    Write-Request 'PUT' '/produtos/1' '(restauracao para os valores originais)'
    $restauracao = @{
        nome = $produto1Original.nome
        descricao = $produto1Original.descricao
        preco = $produto1Original.preco
        estoque = $produto1Original.estoque
        categoria = $produto1Original.categoria
    }
    $r = Invoke-Api -Method 'PUT' -Path '/produtos/1' -Session $adminSession -Body $restauracao
    Write-Http $r ("mensagem=$($r.Data.mensagem) | estoque restaurado para $($produto1Original.estoque)")
    Add-Check 'PUT /produtos/1 restauracao de estoque' '200' $r.Status ($r.Status -eq 200)
    if ($r.Status -eq 200) { $estoqueRestaurado = $true }

    Start-Step 'Integridade final: contagens relativas preservadas'
    Write-Request 'GET' '/health'
    $r = Invoke-Api -Method 'GET' -Path '/health'
    $countsFinais = $r.Data.dados.counts
    if ($null -ne $initialProducts -and $null -ne $initialUsers -and $null -ne $initialOrders) {
        $esperadoProdutos = $initialProducts
        $esperadoUsuarios = $initialUsers + 1
        $esperadoPedidos = $initialOrders + 1
        $integridadeOk = ($r.Status -eq 200) -and
            ($countsFinais.produtos -eq $esperadoProdutos) -and
            ($countsFinais.usuarios -eq $esperadoUsuarios) -and
            ($countsFinais.pedidos -eq $esperadoPedidos)
        Write-Http $r ("produtos=$($countsFinais.produtos)/$esperadoProdutos | usuarios=$($countsFinais.usuarios)/$esperadoUsuarios | pedidos=$($countsFinais.pedidos)/$esperadoPedidos")
        Add-Check 'Estado final (produtos/users/pedidos)' "$esperadoProdutos / $esperadoUsuarios / $esperadoPedidos" "$($countsFinais.produtos) / $($countsFinais.usuarios) / $($countsFinais.pedidos)" $integridadeOk
    } else {
        Add-Check 'Estado final (health)' '200' $r.Status ($r.Status -eq 200)
    }

    if ($ExecutarResetAdmin) {
        Start-Step 'Executar reset administrativo do banco (admin)'
        Write-Request 'POST' '/admin/reset-db' '(sessao admin)'
        $r = Invoke-Api -Method 'POST' -Path '/admin/reset-db' -Session $adminSession
        Write-Http $r $r.Raw
        Add-Check 'POST /admin/reset-db (admin)' '200' $r.Status (($r.Status -eq 200) -and $r.Data.sucesso -and $r.Data.mensagem -eq 'Banco de dados resetado')

        Start-Step 'Confirmar banco zerado apos reset'
        Write-Request 'GET' '/health'
        $r = Invoke-Api -Method 'GET' -Path '/health'
        $c = $r.Data.dados.counts
        Write-Http $r ("produtos=$($c.produtos) | usuarios=$($c.usuarios) | pedidos=$($c.pedidos)")
        Add-Check 'GET /health apos reset' 'contagens zeradas' $r.Status (($r.Status -eq 200) -and ($c.produtos -eq 0) -and ($c.usuarios -eq 0) -and ($c.pedidos -eq 0))
    }

} catch {
    Write-Line ''
    Write-Line "ERRO: $($_.Exception.Message)" ([ConsoleColor]::Red)
    if ($script:Checks.Count -eq 0) {
        Write-Line 'Verifique se o servidor esta rodando:  python app.py' ([ConsoleColor]::Yellow)
    }
} finally {
    # Limpeza de seguranca do produto temporario caso alguma etapa tenha falhado
    try {
        if ($adminSession -and $tempProdutoId) {
            Invoke-Api -Method 'DELETE' -Path "/produtos/$tempProdutoId" -Session $adminSession | Out-Null
        }
    } catch { }
    # Restaura o estoque do produto 1 caso o pedido temporario tenha sido criado e a restauracao nao executou
    try {
        if ($adminSession -and $produto1Original -and $tempPedidoId -and (-not $estoqueRestaurado)) {
            $restauracaoFinal = @{
                nome = $produto1Original.nome
                descricao = $produto1Original.descricao
                preco = $produto1Original.preco
                estoque = $produto1Original.estoque
                categoria = $produto1Original.categoria
            }
            Invoke-Api -Method 'PUT' -Path '/produtos/1' -Session $adminSession -Body $restauracaoFinal | Out-Null
        }
    } catch { }
}

# ============================================================================
# Resumo final
# ============================================================================
$fim = Get-Date

Write-Line ''
Write-Line '===================================================================' Cyan
Write-Line '  RESUMO DAS VERIFICACOES' Cyan
Write-Line '===================================================================' Cyan
$colWidths = @(3, 36, 40, 28, 9)
Write-Line -Text ('  ' + (Format-Row @('#', 'Verificacao', 'Esperado', 'Obtido', 'Situacao') $colWidths)) -Color DarkGray
Write-Line -Text ('  ' + (Format-Row @(('-'), ('-' * 36), ('-' * 40), ('-' * 28), ('-' * 9)) $colWidths)) -Color DarkGray
foreach ($c in $script:Checks) {
    $situacao = if ($c.Ok) { 'PASSOU' } else { 'FALHOU' }
    $cor = if ($c.Ok) { [ConsoleColor]::Green } else { [ConsoleColor]::Red }
    Write-Line -Text ('  ' + (Format-Row @([string]$c.N, $c.Verificacao, $c.Esperado, $c.Obtido, $situacao) $colWidths)) -Color $cor
}

$total = $script:Passed + $script:Failed
$duracao = [math]::Round(($fim - $inicio).TotalSeconds, 1)
Write-Line ''
Write-Line "  Total de verificacoes : $total" White
Write-Line "  Passaram              : $($script:Passed)" Green
if ($script:Failed -gt 0) {
    Write-Line "  Falharam              : $($script:Failed)" Red
} else {
    Write-Line "  Falharam              : 0" Green
}
Write-Line "  Duracao               : ${duracao}s" White

if ($script:Failed -eq 0 -and $script:Passed -gt 0) {
    Write-Line ''
    Write-Line '  *************************************************************' Green
    Write-Line '  *  RESULTADO FINAL: TODAS AS VERIFICACOES PASSARAM (API OK)  *' Green
    Write-Line '  *************************************************************' Green
} else {
    Write-Line ''
    Write-Line '  *************************************************************' Red
    Write-Line '  *  RESULTADO FINAL: EXISTEM VERIFICACOES COM FALHA            *' Red
    Write-Line '  *************************************************************' Red
}
Write-Line ''
Write-Line "  Finalizado em: $($fim.ToString('dd/MM/yyyy HH:mm:ss'))" ([ConsoleColor]::DarkGray)

if (-not $SemLog) {
    try {
        $pasta = Join-Path $PSScriptRoot 'evidencias'
        if (-not (Test-Path $pasta)) { New-Item -ItemType Directory -Path $pasta -Force | Out-Null }
        $arquivo = Join-Path $pasta ("evidencia-" + $inicio.ToString('yyyyMMdd-HHmmss') + ".txt")
        [System.IO.File]::WriteAllLines($arquivo, [string[]]$script:Log, (New-Object System.Text.UTF8Encoding($true)))
        Write-Line "  Log salvo em: $arquivo" ([ConsoleColor]::DarkGray)
    } catch {
        Write-Line "  (Nao foi possivel salvar o log: $($_.Exception.Message))" ([ConsoleColor]::Yellow)
    }
}

if ($script:Failed -gt 0 -or $script:Passed -eq 0) { exit 1 }
exit 0
