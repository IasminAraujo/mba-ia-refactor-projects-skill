# Script de evidencias da Ecommerce API (LMS)
# Executa chamadas reais aos endpoints e exibe um relatorio formatado no console.
#
# Uso:
#   .\evidencias.ps1
#   .\evidencias.ps1 -BaseUrl http://localhost:3000
#   .\evidencias.ps1 -AdminApiKey chave_admin_dev
#
# O script grava tambem um log em evidencias\evidencia-AAAAMMDD-HHmmss.txt
#
# Observacoes:
# - O banco SQLite e em memoria e carrega os seeds no boot. Para que as verificacoes
#   passem, reinicie o servidor (npm start) antes de executar o script.
# - A chave administrativa e lida de -AdminApiKey, da variavel de ambiente
#   ADMIN_API_KEY ou, por ultimo, do valor de desenvolvimento 'chave_admin_dev'.
# - O script cria usuarios e matriculas de teste e remove o usuario temporario
#   pelo endpoint administrativo, evidenciando o comportamento legado de deixar
#   matriculas e pagamentos orfaos.

param(
    [string]$BaseUrl = 'http://localhost:3000',
    [string]$AdminApiKey = '',
    [switch]$SemLog
)

$ErrorActionPreference = 'Stop'
$BaseUrl = $BaseUrl.TrimEnd('/')

if (-not $AdminApiKey) {
    if ($env:ADMIN_API_KEY) { $AdminApiKey = $env:ADMIN_API_KEY } else { $AdminApiKey = 'chave_admin_dev' }
}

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

function Invoke-Api {
    param(
        [string]$Method,
        [string]$Path,
        [hashtable]$Headers = @{},
        $Body = $null,
        [string]$RawBody = ''
    )

    $uri = "$BaseUrl$Path"
    $request = [System.Net.HttpWebRequest][System.Net.WebRequest]::Create($uri)
    $request.Method = $Method
    $request.Timeout = 10000
    $request.ReadWriteTimeout = 10000

    foreach ($key in $Headers.Keys) {
        $request.Headers.Add($key, $Headers[$key])
    }

    if ($RawBody) {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($RawBody)
        $request.ContentType = 'application/json; charset=utf-8'
        $request.ContentLength = $bytes.Length
        $stream = $request.GetRequestStream()
        $stream.Write($bytes, 0, $bytes.Length)
        $stream.Close()
    } elseif ($null -ne $Body) {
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

function Get-CourseReport {
    param($Report, [string]$CourseName)
    $found = @($Report | Where-Object { $_.course -eq $CourseName })
    if ($found.Count -eq 0) { return $null }
    return $found[0]
}

function Get-StudentNames {
    param($Course)
    if ($null -eq $Course) { return @() }
    return @($Course.students | ForEach-Object { [string]$_.student })
}

function Get-StudentPaid {
    param($Course, [string]$StudentName)
    if ($null -eq $Course) { return $null }
    $found = @($Course.students | Where-Object { $_.student -eq $StudentName })
    if ($found.Count -eq 0) { return $null }
    return $found[0].paid
}

function Format-Students {
    param($Course)
    if ($null -eq $Course) { return '(curso ausente)' }
    $items = @($Course.students | ForEach-Object { "$($_.student) ($($_.paid))" })
    if ($items.Count -eq 0) { return '(nenhum)' }
    return ($items -join ', ')
}

# ============================================================================
# Execucao principal
# ============================================================================
$inicio = Get-Date
$adminHeaders = @{ Authorization = "Bearer $AdminApiKey" }

# Estado do seed (banco em memoria): usuario 1 = Leonan; cursos 1 e 2; matricula 1.
# O primeiro checkout com e-mail novo cria o usuario 2, usado nos testes de DELETE.
$tempUsuarioId = 2

try {
    if (-not $SemLog) { try { Clear-Host } catch { } }

    Write-Line '===================================================================' Cyan
    Write-Line '  EVIDENCIA DE FUNCIONAMENTO - ECOMMERCE API (LMS)' Cyan
    Write-Line "  Base URL  : $BaseUrl" Cyan
    Write-Line "  Executado : $($inicio.ToString('dd/MM/yyyy HH:mm:ss'))" Cyan
    Write-Line '  Teste manual dos endpoints via HTTP (PowerShell)' Cyan
    Write-Line '===================================================================' Cyan

    # ------------------------------------------------------------------
    # 1. Autenticacao administrativa e relatorio inicial
    # ------------------------------------------------------------------
    Start-Step 'Relatorio financeiro sem token deve retornar 401'
    Write-Request 'GET' '/api/admin/financial-report' '(sem header Authorization)'
    $r = Invoke-Api -Method 'GET' -Path '/api/admin/financial-report'
    Write-Http $r $r.Raw
    $semTokenOk = ($r.Status -eq 401) -and ($r.Data.erro.codigo -eq 'NAO_AUTORIZADO') -and ($null -eq $r.Data.dados)
    Add-Check 'Relatorio financeiro sem token' '401 NAO_AUTORIZADO' "$($r.Status) / $($r.Data.erro.codigo)" $semTokenOk

    Start-Step 'Relatorio financeiro com token invalido deve retornar 401'
    Write-Request 'GET' '/api/admin/financial-report' '(Authorization: Bearer token-invalido)'
    $r = Invoke-Api -Method 'GET' -Path '/api/admin/financial-report' -Headers @{ Authorization = 'Bearer token-invalido' }
    Write-Http $r $r.Raw
    $tokenInvalidoOk = ($r.Status -eq 401) -and ($r.Data.erro.codigo -eq 'NAO_AUTORIZADO') -and ($null -eq $r.Data.dados)
    Add-Check 'Relatorio financeiro com token invalido' '401 NAO_AUTORIZADO' "$($r.Status) / $($r.Data.erro.codigo)" $tokenInvalidoOk

    Start-Step 'Relatorio financeiro com token admin (estado inicial do seed)'
    Write-Request 'GET' '/api/admin/financial-report' '(Authorization: Bearer <ADMIN_API_KEY>)'
    $r = Invoke-Api -Method 'GET' -Path '/api/admin/financial-report' -Headers $adminHeaders
    $relatorioInicial = @($r.Data.dados)
    $cleanInicial = Get-CourseReport $relatorioInicial 'Clean Architecture'
    $dockerInicial = Get-CourseReport $relatorioInicial 'Docker'
    Write-Http $r ("cursos=$($relatorioInicial.Count)")
    Write-Line -Text ('       ' + (Format-Row @('Curso', 'Receita', 'Alunos') @(22, 10, 8))) -Color DarkGray
    foreach ($curso in $relatorioInicial) {
        Write-Line -Text ('       ' + (Format-Row @([string]$curso.course, [string]$curso.revenue, [string](@($curso.students).Count)) @(22, 10, 8)))
    }
    Write-Line -Text ('       alunos Clean Architecture: ' + (Format-Students $cleanInicial)) -Color DarkGray
    $seedOk = ($r.Status -eq 200) -and ($null -eq $r.Data.erro) -and ($relatorioInicial.Count -eq 2)
    $seedOk = $seedOk -and ($null -ne $cleanInicial) -and ($cleanInicial.revenue -eq 997) -and (@($cleanInicial.students).Count -eq 1)
    $seedOk = $seedOk -and ((@(Get-StudentNames $cleanInicial) -contains 'Leonan') -and ((Get-StudentPaid $cleanInicial 'Leonan') -eq 997))
    $seedOk = $seedOk -and ($null -ne $dockerInicial) -and ($dockerInicial.revenue -eq 0) -and (@($dockerInicial.students).Count -eq 0)
    Add-Check 'Relatorio financeiro com token admin' '200 | Clean 997/1 Leonan | Docker 0/0' "$($r.Status) / $($relatorioInicial.Count) cursos" $seedOk

    # ------------------------------------------------------------------
    # 2. Checkout
    # ------------------------------------------------------------------
    $sufixo = Get-Date -Format 'HHmmss'
    $nomeNovo = 'Aluno Evidencia'
    $emailNovo = "evidencia_$sufixo@teste.com"
    $emailRecusado = "recusado_$sufixo@teste.com"

    Start-Step 'Checkout aprovado com cartao iniciado em 4 cria usuario, matricula e pagamento'
    Write-Request 'POST' '/api/checkout' "{`"usr`":`"$nomeNovo`",`"eml`":`"$emailNovo`",`"pwd`":`"***`",`"c_id`":2,`"card`":`"4111...`"}"
    $r = Invoke-Api -Method 'POST' -Path '/api/checkout' -Body @{
        usr = $nomeNovo; eml = $emailNovo; pwd = 'senhaEvidencia123'; c_id = 2; card = '4111222233334444'
    }
    $enrollmentNovo = $r.Data.dados.enrollment_id
    Write-Http $r ("msg=$($r.Data.dados.msg) | enrollment_id=$enrollmentNovo")
    $checkoutNovoOk = ($r.Status -eq 201) -and ($null -eq $r.Data.erro) -and ($r.Data.dados.msg -eq 'Sucesso') -and ($enrollmentNovo -eq 2)
    Add-Check 'Checkout aprovado (novo usuario)' '201 Sucesso / enrollment_id=2' "$($r.Status) / Sucesso / id=$enrollmentNovo" $checkoutNovoOk

    Start-Step 'Segundo checkout com o mesmo e-mail deve reutilizar o usuario existente'
    Write-Request 'POST' '/api/checkout' "{`"usr`":`"Outro Nome`",`"eml`":`"$emailNovo`",`"pwd`":`"***`",`"c_id`":1,`"card`":`"4000...`"}"
    $r = Invoke-Api -Method 'POST' -Path '/api/checkout' -Body @{
        usr = 'Outro Nome'; eml = $emailNovo; pwd = 'outraSenha123'; c_id = 1; card = '4000123456789012'
    }
    $enrollmentMesmoEmail = $r.Data.dados.enrollment_id
    Write-Http $r ("msg=$($r.Data.dados.msg) | enrollment_id=$enrollmentMesmoEmail")
    $checkoutMesmoEmailOk = ($r.Status -eq 201) -and ($null -eq $r.Data.erro) -and ($r.Data.dados.msg -eq 'Sucesso') -and ($enrollmentMesmoEmail -eq 3)
    Add-Check 'Checkout aprovado (mesmo e-mail)' '201 Sucesso / enrollment_id=3' "$($r.Status) / Sucesso / id=$enrollmentMesmoEmail" $checkoutMesmoEmailOk

    Start-Step 'Relatorio confirma que o e-mail existente foi reutilizado (nome nao foi alterado)'
    Write-Request 'GET' '/api/admin/financial-report' '(Authorization: Bearer <ADMIN_API_KEY>)'
    $r = Invoke-Api -Method 'GET' -Path '/api/admin/financial-report' -Headers $adminHeaders
    $relatorio = @($r.Data.dados)
    $clean = Get-CourseReport $relatorio 'Clean Architecture'
    $docker = Get-CourseReport $relatorio 'Docker'
    $cleanNomes = @(Get-StudentNames $clean)
    Write-Http $r ("Clean Architecture: receita=$($clean.revenue) | alunos: $(Format-Students $clean)")
    Write-Line -Text ("       Docker: receita=$($docker.revenue) | alunos: $(Format-Students $docker)") -Color White
    $reusoOk = ($r.Status -eq 200) -and ($cleanNomes.Count -eq 2) -and ($cleanNomes -contains 'Aluno Evidencia')
    $reusoOk = $reusoOk -and ($cleanNomes -notcontains 'Outro Nome') -and ((Get-StudentPaid $clean 'Aluno Evidencia') -eq 997)
    $reusoOk = $reusoOk -and ($docker.revenue -eq 497) -and ((@(Get-StudentNames $docker) -contains 'Aluno Evidencia'))
    Add-Check 'Relatorio apos 2 checkouts (reuso)' 'Clean 1994 | Leonan, Aluno Evidencia' "$($clean.revenue) / $($cleanNomes.Count) alunos" $reusoOk

    Start-Step 'Checkout com cartao recusado deve retornar 400 PAGAMENTO_RECUSADO'
    Write-Request 'POST' '/api/checkout' "{`"usr`":`"Aluno Recusado`",`"eml`":`"$emailRecusado`",`"pwd`":`"***`",`"c_id`":2,`"card`":`"5111...`"}"
    $r = Invoke-Api -Method 'POST' -Path '/api/checkout' -Body @{
        usr = 'Aluno Recusado'; eml = $emailRecusado; pwd = 'senhaEvidencia123'; c_id = 2; card = '5111222233334444'
    }
    Write-Http $r $r.Raw
    $recusaOk = ($r.Status -eq 400) -and ($r.Data.erro.codigo -eq 'PAGAMENTO_RECUSADO')
    $recusaOk = $recusaOk -and ($r.Data.erro.mensagem -eq 'Pagamento recusado') -and ($null -eq $r.Data.dados)
    Add-Check 'Checkout com pagamento recusado' '400 PAGAMENTO_RECUSADO' "$($r.Status) / $($r.Data.erro.codigo)" $recusaOk

    Start-Step 'Relatorio apos o pagamento recusado permanece inalterado'
    Write-Request 'GET' '/api/admin/financial-report' '(Authorization: Bearer <ADMIN_API_KEY>)'
    $r = Invoke-Api -Method 'GET' -Path '/api/admin/financial-report' -Headers $adminHeaders
    $relatorio = @($r.Data.dados)
    $docker = Get-CourseReport $relatorio 'Docker'
    $dockerNomes = @(Get-StudentNames $docker)
    Write-Http $r ("Docker: receita=$($docker.revenue) | alunos: $(Format-Students $docker)")
    $semRecusadoOk = ($r.Status -eq 200) -and ($docker.revenue -eq 497) -and ($dockerNomes.Count -eq 1)
    $semRecusadoOk = $semRecusadoOk -and ($dockerNomes -contains 'Aluno Evidencia') -and ($dockerNomes -notcontains 'Aluno Recusado')
    Add-Check 'Relatorio apos pagamento recusado' 'Docker 497 / somente Aluno Evidencia' "$($docker.revenue) / $($dockerNomes -join ', ')" $semRecusadoOk

    Start-Step 'Novo checkout com o e-mail antes recusado prova que o usuario nao foi criado'
    Write-Request 'POST' '/api/checkout' "{`"usr`":`"Aluno Recusado Aprovado`",`"eml`":`"$emailRecusado`",`"pwd`":`"***`",`"c_id`":2,`"card`":`"4111...`"}"
    $r = Invoke-Api -Method 'POST' -Path '/api/checkout' -Body @{
        usr = 'Aluno Recusado Aprovado'; eml = $emailRecusado; pwd = 'senhaEvidencia123'; c_id = 2; card = '4111222233334444'
    }
    $enrollmentRecusado = $r.Data.dados.enrollment_id
    Write-Http $r ("msg=$($r.Data.dados.msg) | enrollment_id=$enrollmentRecusado")
    $retryOk = ($r.Status -eq 201) -and ($null -eq $r.Data.erro) -and ($r.Data.dados.msg -eq 'Sucesso') -and ($enrollmentRecusado -eq 4)
    Add-Check 'Checkout aprovado com e-mail recusado' '201 Sucesso / enrollment_id=4' "$($r.Status) / Sucesso / id=$enrollmentRecusado" $retryOk

    Start-Step 'Relatorio reflete os 3 checkouts aprovados e exclui o recusado'
    Write-Request 'GET' '/api/admin/financial-report' '(Authorization: Bearer <ADMIN_API_KEY>)'
    $r = Invoke-Api -Method 'GET' -Path '/api/admin/financial-report' -Headers $adminHeaders
    $relatorio = @($r.Data.dados)
    $clean = Get-CourseReport $relatorio 'Clean Architecture'
    $docker = Get-CourseReport $relatorio 'Docker'
    $cleanNomes = @(Get-StudentNames $clean)
    $dockerNomes = @(Get-StudentNames $docker)
    Write-Http $r ("Clean Architecture: receita=$($clean.revenue) | alunos: $(Format-Students $clean)")
    Write-Line -Text ("       Docker: receita=$($docker.revenue) | alunos: $(Format-Students $docker)") -Color White
    $relatorioOk = ($r.Status -eq 200) -and ($relatorio.Count -eq 2) -and ($clean.revenue -eq 1994) -and ($cleanNomes.Count -eq 2)
    $relatorioOk = $relatorioOk -and ($cleanNomes -contains 'Leonan') -and ($cleanNomes -contains 'Aluno Evidencia')
    $relatorioOk = $relatorioOk -and ((Get-StudentPaid $clean 'Leonan') -eq 997) -and ((Get-StudentPaid $clean 'Aluno Evidencia') -eq 997)
    $relatorioOk = $relatorioOk -and ($docker.revenue -eq 994) -and ($dockerNomes.Count -eq 2)
    $relatorioOk = $relatorioOk -and ($dockerNomes -contains 'Aluno Evidencia') -and ($dockerNomes -contains 'Aluno Recusado Aprovado')
    $relatorioOk = $relatorioOk -and ($dockerNomes -notcontains 'Aluno Recusado')
    $relatorioOk = $relatorioOk -and ((Get-StudentPaid $docker 'Aluno Evidencia') -eq 497) -and ((Get-StudentPaid $docker 'Aluno Recusado Aprovado') -eq 497)
    Add-Check 'Relatorio apos 3 checkouts aprovados' 'Clean 1994 | Docker 994' "Clean $($clean.revenue) | Docker $($docker.revenue)" $relatorioOk

    Start-Step 'Erro: checkout com curso inexistente'
    Write-Request 'POST' '/api/checkout' "{`"usr`":`"Aluno Curso Inexistente`",`"eml`":`"curso_inexistente_$sufixo@teste.com`",`"c_id`":999999,...}"
    $r = Invoke-Api -Method 'POST' -Path '/api/checkout' -Body @{
        usr = 'Aluno Curso Inexistente'; eml = "curso_inexistente_$sufixo@teste.com"; pwd = 'senhaEvidencia123'; c_id = 999999; card = '4111222233334444'
    }
    Write-Http $r $r.Raw
    $msgErro = [string]$r.Data.erro.mensagem
    $cursoOk = ($r.Status -eq 404) -and ($r.Data.erro.codigo -eq 'NAO_ENCONTRADO') -and ($msgErro -match 'Curso') -and ($null -eq $r.Data.dados)
    Add-Check 'Checkout com curso inexistente' '404 NAO_ENCONTRADO' "$($r.Status) / $($r.Data.erro.codigo)" $cursoOk

    Start-Step 'Validacao: e-mail invalido'
    Write-Request 'POST' '/api/checkout' '{"usr":"Aluno Validacao","eml":"email-invalido","pwd":"***","c_id":2,"card":"4111..."}'
    $r = Invoke-Api -Method 'POST' -Path '/api/checkout' -Body @{
        usr = 'Aluno Validacao'; eml = 'email-invalido'; pwd = 'senhaEvidencia123'; c_id = 2; card = '4111222233334444'
    }
    Write-Http $r $r.Raw
    $msgErro = [string]$r.Data.erro.mensagem
    $emailInvalidoOk = ($r.Status -eq 400) -and ($r.Data.erro.codigo -eq 'VALIDACAO') -and ($msgErro -match 'eml') -and ($null -eq $r.Data.dados)
    Add-Check 'Checkout com e-mail invalido' '400 VALIDACAO citando eml' "$($r.Status) / $($r.Data.erro.codigo)" $emailInvalidoOk

    Start-Step 'Validacao: cartao invalido'
    Write-Request 'POST' '/api/checkout' "{`"usr`":`"Aluno Validacao`",`"eml`":`"validacao_$sufixo@teste.com`",`"pwd`":`"***`",`"c_id`":2,`"card`":`"1234`"}"
    $r = Invoke-Api -Method 'POST' -Path '/api/checkout' -Body @{
        usr = 'Aluno Validacao'; eml = "validacao_$sufixo@teste.com"; pwd = 'senhaEvidencia123'; c_id = 2; card = '1234'
    }
    Write-Http $r $r.Raw
    $msgErro = [string]$r.Data.erro.mensagem
    $cartaoInvalidoOk = ($r.Status -eq 400) -and ($r.Data.erro.codigo -eq 'VALIDACAO') -and ($msgErro -match 'card') -and ($null -eq $r.Data.dados)
    Add-Check 'Checkout com cartao invalido' '400 VALIDACAO citando card' "$($r.Status) / $($r.Data.erro.codigo)" $cartaoInvalidoOk

    Start-Step 'Validacao: corpo vazio lista todos os campos obrigatorios'
    Write-Request 'POST' '/api/checkout' '{}'
    $r = Invoke-Api -Method 'POST' -Path '/api/checkout' -Body @{}
    Write-Http $r $r.Raw
    $msgErro = [string]$r.Data.erro.mensagem
    $camposOk = ($msgErro -match 'usr') -and ($msgErro -match 'eml') -and ($msgErro -match 'pwd') -and ($msgErro -match 'c_id') -and ($msgErro -match 'card')
    $corpoVazioOk = ($r.Status -eq 400) -and ($r.Data.erro.codigo -eq 'VALIDACAO') -and $camposOk -and ($null -eq $r.Data.dados)
    Add-Check 'Checkout com corpo vazio' '400 VALIDACAO com os 5 campos' "$($r.Status) / $($r.Data.erro.codigo)" $corpoVazioOk

    Start-Step 'Validacao: JSON malformado'
    Write-Request 'POST' '/api/checkout' '{"usr":"Aluno","eml": (JSON truncado)'
    $r = Invoke-Api -Method 'POST' -Path '/api/checkout' -RawBody '{"usr":"Aluno","eml":'
    Write-Http $r $r.Raw
    $msgErro = [string]$r.Data.erro.mensagem
    $jsonInvalidoOk = ($r.Status -eq 400) -and ($r.Data.erro.codigo -eq 'VALIDACAO') -and ($msgErro -match 'JSON') -and ($null -eq $r.Data.dados)
    Add-Check 'Checkout com JSON malformado' '400 VALIDACAO JSON invalido' "$($r.Status) / $($r.Data.erro.codigo)" $jsonInvalidoOk

    # ------------------------------------------------------------------
    # 3. Exclusao de usuario (rota administrativa)
    # ------------------------------------------------------------------
    Start-Step 'Deletar usuario sem token deve retornar 401'
    Write-Request 'DELETE' "/api/users/$tempUsuarioId" '(sem header Authorization)'
    $r = Invoke-Api -Method 'DELETE' -Path "/api/users/$tempUsuarioId"
    Write-Http $r $r.Raw
    $deleteSemTokenOk = ($r.Status -eq 401) -and ($r.Data.erro.codigo -eq 'NAO_AUTORIZADO') -and ($null -eq $r.Data.dados)
    Add-Check 'DELETE /api/users/2 sem token' '401 NAO_AUTORIZADO' "$($r.Status) / $($r.Data.erro.codigo)" $deleteSemTokenOk

    Start-Step 'Deletar usuario com token invalido deve retornar 401'
    Write-Request 'DELETE' "/api/users/$tempUsuarioId" '(Authorization: Bearer token-invalido)'
    $r = Invoke-Api -Method 'DELETE' -Path "/api/users/$tempUsuarioId" -Headers @{ Authorization = 'Bearer token-invalido' }
    Write-Http $r $r.Raw
    $deleteTokenInvalidoOk = ($r.Status -eq 401) -and ($r.Data.erro.codigo -eq 'NAO_AUTORIZADO')
    Add-Check 'DELETE /api/users/2 token invalido' '401 NAO_AUTORIZADO' "$($r.Status) / $($r.Data.erro.codigo)" $deleteTokenInvalidoOk

    Start-Step 'Deletar usuario com id invalido deve retornar 400'
    Write-Request 'DELETE' '/api/users/abc' '(Authorization: Bearer <ADMIN_API_KEY>)'
    $r = Invoke-Api -Method 'DELETE' -Path '/api/users/abc' -Headers $adminHeaders
    Write-Http $r $r.Raw
    $msgErro = [string]$r.Data.erro.mensagem
    $deleteIdInvalidoOk = ($r.Status -eq 400) -and ($r.Data.erro.codigo -eq 'VALIDACAO') -and ($msgErro -match 'id')
    Add-Check 'DELETE /api/users/abc' '400 VALIDACAO citando id' "$($r.Status) / $($r.Data.erro.codigo)" $deleteIdInvalidoOk

    Start-Step 'Deletar usuario inexistente deve retornar 404'
    Write-Request 'DELETE' '/api/users/999999' '(Authorization: Bearer <ADMIN_API_KEY>)'
    $r = Invoke-Api -Method 'DELETE' -Path '/api/users/999999' -Headers $adminHeaders
    Write-Http $r $r.Raw
    $msgErro = [string]$r.Data.erro.mensagem
    $deleteInexistenteOk = ($r.Status -eq 404) -and ($r.Data.erro.codigo -eq 'NAO_ENCONTRADO') -and ($msgErro -match 'Usu')
    Add-Check 'DELETE /api/users/999999' '404 NAO_ENCONTRADO' "$($r.Status) / $($r.Data.erro.codigo)" $deleteInexistenteOk

    Start-Step 'Deletar o usuario temporario criado no primeiro checkout (admin)'
    Write-Request 'DELETE' "/api/users/$tempUsuarioId" '(Authorization: Bearer <ADMIN_API_KEY>)'
    $r = Invoke-Api -Method 'DELETE' -Path "/api/users/$tempUsuarioId" -Headers $adminHeaders
    $msgDelecao = [string]$r.Data.dados.mensagem
    Write-Http $r ("mensagem=$msgDelecao")
    $deleteOk = ($r.Status -eq 200) -and ($null -eq $r.Data.erro) -and ($msgDelecao -match 'deletado') -and ($msgDelecao -match 'sujos')
    Add-Check 'DELETE /api/users/2 (admin)' '200 Usuario deletado / dados orfaos' "$($r.Status) / orfaos=$([bool]($msgDelecao -match 'sujos'))" $deleteOk

    Start-Step 'Confirmar que o usuario deletado nao existe mais'
    Write-Request 'DELETE' "/api/users/$tempUsuarioId" '(Authorization: Bearer <ADMIN_API_KEY>)'
    $r = Invoke-Api -Method 'DELETE' -Path "/api/users/$tempUsuarioId" -Headers $adminHeaders
    Write-Http $r $r.Raw
    $deleteRepetidoOk = ($r.Status -eq 404) -and ($r.Data.erro.codigo -eq 'NAO_ENCONTRADO')
    Add-Check 'DELETE /api/users/2 novamente' '404 NAO_ENCONTRADO' "$($r.Status) / $($r.Data.erro.codigo)" $deleteRepetidoOk

    Start-Step 'Relatorio apos delecao: matriculas e pagamentos ficam orfaos (Unknown)'
    Write-Request 'GET' '/api/admin/financial-report' '(Authorization: Bearer <ADMIN_API_KEY>)'
    $r = Invoke-Api -Method 'GET' -Path '/api/admin/financial-report' -Headers $adminHeaders
    $relatorio = @($r.Data.dados)
    $clean = Get-CourseReport $relatorio 'Clean Architecture'
    $docker = Get-CourseReport $relatorio 'Docker'
    $cleanNomes = @(Get-StudentNames $clean)
    $dockerNomes = @(Get-StudentNames $docker)
    Write-Http $r ("Clean Architecture: receita=$($clean.revenue) | alunos: $(Format-Students $clean)")
    Write-Line -Text ("       Docker: receita=$($docker.revenue) | alunos: $(Format-Students $docker)") -Color White
    $posDelecaoOk = ($r.Status -eq 200) -and ($clean.revenue -eq 1994) -and ($cleanNomes -contains 'Unknown')
    $posDelecaoOk = $posDelecaoOk -and ($cleanNomes -notcontains 'Aluno Evidencia') -and ((Get-StudentPaid $clean 'Unknown') -eq 997)
    $posDelecaoOk = $posDelecaoOk -and ($docker.revenue -eq 994) -and ($dockerNomes -contains 'Unknown')
    $posDelecaoOk = $posDelecaoOk -and ($dockerNomes -notcontains 'Aluno Evidencia') -and ($dockerNomes -contains 'Aluno Recusado Aprovado')
    $posDelecaoOk = $posDelecaoOk -and ((Get-StudentPaid $docker 'Unknown') -eq 497)
    $obtidoPosDelecao = "Clean $($clean.revenue) Unknown=$((Get-StudentPaid $clean 'Unknown')) | Docker $($docker.revenue) Unknown=$((Get-StudentPaid $docker 'Unknown'))"
    Add-Check 'Relatorio apos delecao de usuario' 'receita mantida / Aluno Evidencia vira Unknown' $obtidoPosDelecao $posDelecaoOk

    # ------------------------------------------------------------------
    # 4. Rotas inexistentes e metodo nao suportado
    # ------------------------------------------------------------------
    Start-Step 'Rota inexistente deve retornar 404 padronizado'
    Write-Request 'GET' '/api/rota-inexistente'
    $r = Invoke-Api -Method 'GET' -Path '/api/rota-inexistente'
    Write-Http $r $r.Raw
    $msgErro = [string]$r.Data.erro.mensagem
    $rotaInexistenteOk = ($r.Status -eq 404) -and ($r.Data.erro.codigo -eq 'NAO_ENCONTRADO') -and ($msgErro -match 'Rota') -and ($null -eq $r.Data.dados)
    Add-Check 'GET /api/rota-inexistente' '404 NAO_ENCONTRADO Rota nao encontrada' "$($r.Status) / $($r.Data.erro.codigo)" $rotaInexistenteOk

    Start-Step 'Metodo nao suportado em rota existente cai no 404 padronizado'
    Write-Request 'GET' '/api/checkout' '(a rota existe apenas para POST)'
    $r = Invoke-Api -Method 'GET' -Path '/api/checkout'
    Write-Http $r $r.Raw
    $metodoErradoOk = ($r.Status -eq 404) -and ($r.Data.erro.codigo -eq 'NAO_ENCONTRADO')
    Add-Check 'GET /api/checkout (metodo errado)' '404 NAO_ENCONTRADO' "$($r.Status) / $($r.Data.erro.codigo)" $metodoErradoOk

} catch {
    Write-Line ''
    Write-Line "ERRO: $($_.Exception.Message)" ([ConsoleColor]::Red)
    if ($script:Checks.Count -eq 0) {
        Write-Line 'Verifique se o servidor esta rodando: npm start' ([ConsoleColor]::Yellow)
        Write-Line 'Reinicie o servidor antes de rodar (o banco em memoria precisa estar no estado do seed).' ([ConsoleColor]::Yellow)
    }
}

# ============================================================================
# Resumo final
# ============================================================================
$fim = Get-Date

Write-Line ''
Write-Line '===================================================================' Cyan
Write-Line '  RESUMO DAS VERIFICACOES' Cyan
Write-Line '===================================================================' Cyan
$colWidths = @(3, 38, 36, 24, 9)
Write-Line -Text ('  ' + (Format-Row @('#', 'Verificacao', 'Esperado', 'Obtido', 'Situacao') $colWidths)) -Color DarkGray
Write-Line -Text ('  ' + (Format-Row @(('-'), ('-' * 38), ('-' * 36), ('-' * 24), ('-' * 9)) $colWidths)) -Color DarkGray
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
    Write-Line ''
    Write-Line '  Nota: o banco e em memoria. Reinicie o servidor para voltar ao seed.' ([ConsoleColor]::DarkGray)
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
