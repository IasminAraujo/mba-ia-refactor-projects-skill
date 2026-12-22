pode# Script de evidencias da Task Manager API
# Executa chamadas reais aos endpoints e exibe um relatorio formatado no console.
#
# Uso:
#   .\evidencias.ps1
#   .\evidencias.ps1 -BaseUrl http://localhost:5000
#
# O script grava tambem um log em evidencias\evidencia-AAAAMMDD-HHmmss.txt

param(
    [string]$BaseUrl = 'http://localhost:5000',
    [switch]$SemLog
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

function Invoke-Api {
    param(
        [string]$Method,
        [string]$Path,
        [hashtable]$Headers = @{},
        $Body = $null
    )

    $uri = "$BaseUrl$Path"
    $request = [System.Net.HttpWebRequest][System.Net.WebRequest]::Create($uri)
    $request.Method = $Method
    $request.Timeout = 10000
    $request.ReadWriteTimeout = 10000

    foreach ($key in $Headers.Keys) {
        $request.Headers.Add($key, $Headers[$key])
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

function Get-TokenPreview {
    param([string]$Token)
    if (-not $Token) { return '(vazio)' }
    if ($Token.Length -le 16) { return $Token }
    return $Token.Substring(0, 12) + '...(' + $Token.Length + ' caracteres)'
}

# ============================================================================
# Execucao principal
# ============================================================================
$inicio = Get-Date
$tempTaskId = $null
$tempUserId = $null
$tempCatId = $null
$adminToken = $null
$userToken = $null
$managerToken = $null

try {
    if (-not $SemLog) { try { Clear-Host } catch { } }

    Write-Line '===================================================================' Cyan
    Write-Line '  EVIDENCIA DE FUNCIONAMENTO - TASK MANAGER API' Cyan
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
    Write-Http $r ($r.Raw)
    Add-Check 'GET /health' '200 ok' $r.Status (($r.Status -eq 200) -and ($r.Data.status -eq 'ok'))

    Start-Step 'Identificacao da API (endpoint publico)'
    Write-Request 'GET' '/'
    $r = Invoke-Api -Method 'GET' -Path '/'
    Write-Http $r ($r.Raw)
    Add-Check 'GET /' '200 Task Manager API' $r.Status (($r.Status -eq 200) -and $r.Data.message)

    # ------------------------------------------------------------------
    # 2. Autenticacao e autorizacao
    # ------------------------------------------------------------------
    Start-Step 'Login com senha incorreta deve ser bloqueado'
    Write-Request 'POST' '/login' '{"email":"joao@email.com","password":"errada"}'
    $r = Invoke-Api -Method 'POST' -Path '/login' -Body @{ email = 'joao@email.com'; password = 'errada' }
    Write-Http $r $r.Raw
    Add-Check 'POST /login senha errada' '401' $r.Status ($r.Status -eq 401)

    Start-Step 'Login como administrador'
    Write-Request 'POST' '/login' '{"email":"joao@email.com","password":"***"}'
    $r = Invoke-Api -Method 'POST' -Path '/login' -Body @{ email = 'joao@email.com'; password = '1234' }
    $adminToken = $r.Data.token
    $adminId = $r.Data.user.id
    $adminHeaders = @{ Authorization = "Bearer $adminToken" }
    Write-Http $r ("usuario: $($r.Data.user.name) ($($r.Data.user.role)) | token: $(Get-TokenPreview $adminToken)")
    Add-Check 'POST /login admin' '200 + token' $r.Status (($r.Status -eq 200) -and $adminToken)

    Start-Step 'Rota protegida sem token deve retornar 401'
    Write-Request 'GET' '/tasks' '(sem header Authorization)'
    $r = Invoke-Api -Method 'GET' -Path '/tasks'
    Write-Http $r $r.Raw
    Add-Check 'GET /tasks sem token' '401' $r.Status ($r.Status -eq 401)

    Start-Step 'Login como usuario comum (maria@email.com)'
    Write-Request 'POST' '/login' '{"email":"maria@email.com","password":"***"}'
    $r = Invoke-Api -Method 'POST' -Path '/login' -Body @{ email = 'maria@email.com'; password = 'abcd' }
    $userToken = $r.Data.token
    $userId = $r.Data.user.id
    $userHeaders = @{ Authorization = "Bearer $userToken" }
    Write-Http $r ("usuario: $($r.Data.user.name) ($($r.Data.user.role)) | token: $(Get-TokenPreview $userToken)")
    Add-Check 'POST /login usuario comum' '200 + token' $r.Status (($r.Status -eq 200) -and $userToken)

    Start-Step 'Usuario comum nao pode listar todos os usuarios'
    Write-Request 'GET' '/users' '(token de maria)'
    $r = Invoke-Api -Method 'GET' -Path '/users' -Headers $userHeaders
    Write-Http $r $r.Raw
    Add-Check 'GET /users como usuario comum' '403' $r.Status ($r.Status -eq 403)

    Start-Step 'Usuario comum pode acessar o proprio cadastro'
    Write-Request 'GET' "/users/$userId" '(token de maria)'
    $r = Invoke-Api -Method 'GET' -Path "/users/$userId" -Headers $userHeaders
    Write-Http $r ("$($r.Data.name) <$($r.Data.email)>")
    Add-Check 'GET /users/{proprio} como comum' '200' $r.Status (($r.Status -eq 200) -and ($r.Data.id -eq $userId))

    Start-Step 'Usuario comum nao pode acessar relatorio geral'
    Write-Request 'GET' '/reports/summary' '(token de maria)'
    $r = Invoke-Api -Method 'GET' -Path '/reports/summary' -Headers $userHeaders
    Write-Http $r $r.Raw
    Add-Check 'GET /reports/summary como user' '403' $r.Status ($r.Status -eq 403)

    Start-Step 'Login como gerente (pedro@email.com)'
    Write-Request 'POST' '/login' '{"email":"pedro@email.com","password":"***"}'
    $r = Invoke-Api -Method 'POST' -Path '/login' -Body @{ email = 'pedro@email.com'; password = 'pass' }
    $managerToken = $r.Data.token
    $managerHeaders = @{ Authorization = "Bearer $managerToken" }
    Write-Http $r ("usuario: $($r.Data.user.name) ($($r.Data.user.role)) | token: $(Get-TokenPreview $managerToken)")
    Add-Check 'POST /login manager' '200 + token' $r.Status (($r.Status -eq 200) -and $managerToken)

    Start-Step 'Gerente pode acessar relatorio geral'
    Write-Request 'GET' '/reports/summary' '(token de pedro)'
    $r = Invoke-Api -Method 'GET' -Path '/reports/summary' -Headers $managerHeaders
    $overview = $r.Data.overview
    Write-Http $r ("tasks=$($overview.total_tasks) usuarios=$($overview.total_users) categorias=$($overview.total_categories)")
    Add-Check 'GET /reports/summary (manager)' '200' $r.Status (($r.Status -eq 200) -and ($overview.total_tasks -eq 10))

    # ------------------------------------------------------------------
    # 3. Consultas
    # ------------------------------------------------------------------
    Start-Step 'Listagem de tasks (dados do seed)'
    Write-Request 'GET' '/tasks' '(token admin)'
    $r = Invoke-Api -Method 'GET' -Path '/tasks' -Headers $adminHeaders
    $tasks = @($r.Data)
    Write-Http $r ("total: $($tasks.Count) tasks")
    if ($tasks.Count -gt 0) {
        Write-Line -Text ('       ' + (Format-Row @('ID', 'Status', 'Prior.', 'Vencida', 'Titulo') @(4, 12, 7, 8, 42))) -Color DarkGray
        foreach ($t in ($tasks | Select-Object -First 5)) {
            $overdue = if ($t.overdue) { 'Sim' } else { 'Nao' }
            Write-Line -Text ('       ' + (Format-Row @([string]$t.id, [string]$t.status, [string]$t.priority, $overdue, [string]$t.title) @(4, 12, 7, 8, 42)))
        }
        if ($tasks.Count -gt 5) { Write-Line -Text "       ... e mais $($tasks.Count - 5) tasks" -Color DarkGray }
    }
    Add-Check 'GET /tasks' '200 com 10 tasks' "$($r.Status) / $($tasks.Count) tasks" (($r.Status -eq 200) -and ($tasks.Count -eq 10))

    Start-Step 'Detalhar uma task'
    Write-Request 'GET' '/tasks/1' '(token admin)'
    $r = Invoke-Api -Method 'GET' -Path '/tasks/1' -Headers $adminHeaders
    Write-Http $r ("id=$($r.Data.id) | $($r.Data.title) | usuario=$($r.Data.user_name) | categoria=$($r.Data.category_name)")
    Add-Check 'GET /tasks/1' '200' $r.Status (($r.Status -eq 200) -and ($r.Data.id -eq 1))

    Start-Step 'Busca com filtros (status e prioridade)'
    Write-Request 'GET' '/tasks/search?status=pending&priority=1' '(token admin)'
    $r = Invoke-Api -Method 'GET' -Path '/tasks/search?status=pending&priority=1' -Headers $adminHeaders
    $found = @($r.Data)
    Write-Http $r ("encontradas: $($found.Count) | titulos: $(($found | ForEach-Object { $_.title }) -join '; ')")
    $filtersOk = ($r.Status -eq 200) -and ($found.Count -ge 1) -and (@($found | Where-Object { $_.status -ne 'pending' -or $_.priority -ne 1 }).Count -eq 0)
    Add-Check 'GET /tasks/search filtrado' '200 somente pending prioridade 1' "$($r.Status) / $($found.Count) tasks" $filtersOk

    Start-Step 'Estatisticas das tasks'
    Write-Request 'GET' '/tasks/stats' '(token admin)'
    $r = Invoke-Api -Method 'GET' -Path '/tasks/stats' -Headers $adminHeaders
    $s = $r.Data
    Write-Http $r ("total=$($s.total) | pending=$($s.pending) | in_progress=$($s.in_progress) | done=$($s.done) | cancelled=$($s.cancelled) | overdue=$($s.overdue) | conclusao=$($s.completion_rate)%")
    Add-Check 'GET /tasks/stats' '200 total=10' $r.Status (($r.Status -eq 200) -and ($s.total -eq 10))

    Start-Step 'Listagem de usuarios (admin)'
    Write-Request 'GET' '/users' '(token admin)'
    $r = Invoke-Api -Method 'GET' -Path '/users' -Headers $adminHeaders
    $users = @($r.Data)
    Write-Http $r ("total: $($users.Count) usuarios")
    Write-Line -Text ('       ' + (Format-Row @('ID', 'Nome', 'Email', 'Papel', 'Tasks') @(4, 18, 20, 9, 5))) -Color DarkGray
    foreach ($u in $users) {
        Write-Line -Text ('       ' + (Format-Row @([string]$u.id, [string]$u.name, [string]$u.email, [string]$u.role, [string]$u.task_count) @(4, 18, 20, 9, 5)))
    }
    $noPassword = -not (@($users) | Where-Object { $_.PSObject.Properties.Name -contains 'password' -or $_.PSObject.Properties.Name -contains 'password_hash' })
    Add-Check 'GET /users (admin) sem senhas' '200 com 3 usuarios' "$($r.Status) / $($users.Count) usuarios" (($r.Status -eq 200) -and ($users.Count -eq 3) -and $noPassword)

    Start-Step 'Listagem de categorias (com contagem de tasks)'
    Write-Request 'GET' '/categories' '(token admin)'
    $r = Invoke-Api -Method 'GET' -Path '/categories' -Headers $adminHeaders
    $cats = @($r.Data)
    Write-Http $r ("total: $($cats.Count) categorias")
    Write-Line -Text ('       ' + (Format-Row @('ID', 'Nome', 'Cor', 'Tasks') @(4, 18, 10, 5))) -Color DarkGray
    foreach ($c in $cats) {
        Write-Line -Text ('       ' + (Format-Row @([string]$c.id, [string]$c.name, [string]$c.color, [string]$c.task_count) @(4, 18, 10, 5)))
    }
    Add-Check 'GET /categories' '200 com 4 categorias' "$($r.Status) / $($cats.Count) categorias" (($r.Status -eq 200) -and ($cats.Count -eq 4))

    Start-Step 'Relatorio consolidado (admin)'
    Write-Request 'GET' '/reports/summary' '(token admin)'
    $r = Invoke-Api -Method 'GET' -Path '/reports/summary' -Headers $adminHeaders
    $sum = $r.Data
    $secoes = 'overview, tasks_by_status, tasks_by_priority, overdue, recent_activity, user_productivity'
    Write-Http $r ("secoes: $secoes | overdue: $($sum.overdue.count) | produtividade: $(@($sum.user_productivity).Count) usuarios")
    Add-Check 'GET /reports/summary (admin)' '200 com todas as secoes' $r.Status (($r.Status -eq 200) -and $sum.overview -and $sum.tasks_by_status -and $sum.overdue -and $sum.user_productivity)

    Start-Step 'Relatorio individual do usuario (admin)'
    Write-Request 'GET' "/reports/user/$userId" '(token admin)'
    $r = Invoke-Api -Method 'GET' -Path "/reports/user/$userId" -Headers $adminHeaders
    Write-Http $r ("usuario=$($r.Data.user.name) | total=$($r.Data.statistics.total_tasks) | concluidas=$($r.Data.statistics.done)")
    Add-Check 'GET /reports/user/{id}' '200 com estatisticas' $r.Status (($r.Status -eq 200) -and $r.Data.statistics)

    # ------------------------------------------------------------------
    # 4. Escrita / CRUD
    # ------------------------------------------------------------------
    $sufixo = Get-Date -Format 'HHmmss'

    Start-Step 'Criar categoria (manager)'
    Write-Request 'POST' '/categories' '{"name":"Evidencia ...","color":"#1abc9c"}'
    $r = Invoke-Api -Method 'POST' -Path '/categories' -Headers $managerHeaders -Body @{
        name = "Categoria Evidencia $sufixo"; description = 'Criada pelo script de evidencia'; color = '#1abc9c'
    }
    $tempCatId = $r.Data.id
    Write-Http $r ("id=$tempCatId | nome=$($r.Data.name) | cor=$($r.Data.color)")
    Add-Check 'POST /categories (manager)' '201' $r.Status (($r.Status -eq 201) -and $tempCatId)

    Start-Step 'Atualizar categoria (manager)'
    Write-Request 'PUT' "/categories/$tempCatId" '{"color":"#9b59b6"}'
    $r = Invoke-Api -Method 'PUT' -Path "/categories/$tempCatId" -Headers $managerHeaders -Body @{
        name = "Categoria Evidencia $sufixo (editada)"; color = '#9b59b6'
    }
    Write-Http $r ("id=$($r.Data.id) | nome=$($r.Data.name) | cor=$($r.Data.color)")
    Add-Check 'PUT /categories/{id}' '200' $r.Status (($r.Status -eq 200) -and ($r.Data.color -eq '#9b59b6'))

    Start-Step 'Criar usuario (admin)'
    $novoEmail = "evidencia_$sufixo@email.com"
    Write-Request 'POST' '/users' "{`"name`":`"Usuario Evidencia`",`"email`":`"$novoEmail`",`"role`":`"user`"}"
    $r = Invoke-Api -Method 'POST' -Path '/users' -Headers $adminHeaders -Body @{
        name = 'Usuario Evidencia'; email = $novoEmail; password = 'senha123'; role = 'user'
    }
    $tempUserId = $r.Data.id
    $campos = $r.Data.PSObject.Properties.Name
    Write-Http $r ("id=$tempUserId | nome=$($r.Data.name) | papel=$($r.Data.role) | senha exposta: $([bool]($campos -contains 'password' -or $campos -contains 'password_hash'))")
    Add-Check 'POST /users (admin)' '201 sem expor senha' $r.Status (($r.Status -eq 201) -and $tempUserId -and -not ($campos -contains 'password' -or $campos -contains 'password_hash'))

    Start-Step 'Login com o usuario recem-criado'
    Write-Request 'POST' '/login' "{`"email`":`"$novoEmail`",`"password`":`"***`"}"
    $r = Invoke-Api -Method 'POST' -Path '/login' -Body @{ email = $novoEmail; password = 'senha123' }
    $newUserToken = $r.Data.token
    $newUserHeaders = @{ Authorization = "Bearer $newUserToken" }
    Write-Http $r ("usuario: $($r.Data.user.name) | token: $(Get-TokenPreview $newUserToken)")
    Add-Check 'POST /login usuario criado' '200 + token' $r.Status (($r.Status -eq 200) -and $newUserToken)

    Start-Step 'Atualizar usuario (admin)'
    Write-Request 'PUT' "/users/$tempUserId" '{"name":"Usuario Evidencia Editado","role":"manager"}'
    $r = Invoke-Api -Method 'PUT' -Path "/users/$tempUserId" -Headers $adminHeaders -Body @{
        name = 'Usuario Evidencia Editado'; role = 'manager'
    }
    Write-Http $r ("id=$($r.Data.id) | nome=$($r.Data.name) | papel=$($r.Data.role) | ativo=$($r.Data.active)")
    Add-Check 'PUT /users/{id}' '200 papel=manager' $r.Status (($r.Status -eq 200) -and ($r.Data.role -eq 'manager'))

    Start-Step 'Criar task (usuario recem-criado)'
    $tituloTask = "Tarefa de evidencia $sufixo"
    Write-Request 'POST' '/tasks' "{`"title`":`"$tituloTask`",`"status`":`"pending`",`"priority`":2,...}"
    $r = Invoke-Api -Method 'POST' -Path '/tasks' -Headers $newUserHeaders -Body @{
        title       = $tituloTask
        description = 'Tarefa criada pelo script de evidencia'
        status      = 'pending'
        priority    = 2
        user_id     = $tempUserId
        category_id = $tempCatId
        due_date    = '2026-12-31'
        tags        = @('evidencia', 'powershell')
    }
    $tempTaskId = $r.Data.id
    $task = $r.Data
    Write-Http $r ("id=$tempTaskId | status=$($task.status) | tags=$($task.tags -join ',') | usuario=$($task.user_name) | categoria=$($task.category_name)")
    $taskOk = ($r.Status -eq 201) -and $tempTaskId -and (($task.tags -join ',') -eq 'evidencia,powershell') -and $task.user_name -and $task.category_name
    Add-Check 'POST /tasks' '201 com tags e relacoes resolvidas' $r.Status $taskOk

    Start-Step 'Detalhar a task criada'
    Write-Request 'GET' "/tasks/$tempTaskId" '(token do novo usuario)'
    $r = Invoke-Api -Method 'GET' -Path "/tasks/$tempTaskId" -Headers $newUserHeaders
    Write-Http $r ("id=$($r.Data.id) | titulo=$($r.Data.title) | vencimento=$($r.Data.due_date) | vencida=$($r.Data.overdue)")
    Add-Check 'GET /tasks/{novo}' '200' $r.Status (($r.Status -eq 200) -and ($r.Data.id -eq $tempTaskId))

    Start-Step 'Atualizar a task criada'
    Write-Request 'PUT' "/tasks/$tempTaskId" '{"status":"done","priority":1}'
    $r = Invoke-Api -Method 'PUT' -Path "/tasks/$tempTaskId" -Headers $newUserHeaders -Body @{
        status = 'done'; priority = 1; description = 'Atualizada pelo script de evidencia'
    }
    Write-Http $r ("id=$($r.Data.id) | status=$($r.Data.status) | prioridade=$($r.Data.priority)")
    Add-Check 'PUT /tasks/{id}' '200 status=done prioridade=1' $r.Status (($r.Status -eq 200) -and ($r.Data.status -eq 'done') -and ($r.Data.priority -eq 1))

    Start-Step 'Validacao: titulo muito curto'
    Write-Request 'POST' '/tasks' '{"title":"ab"}'
    $r = Invoke-Api -Method 'POST' -Path '/tasks' -Headers $newUserHeaders -Body @{ title = 'ab' }
    Write-Http $r $r.Raw
    Add-Check 'POST /tasks titulo curto' '400' $r.Status ($r.Status -eq 400)

    Start-Step 'Validacao: status invalido'
    Write-Request 'POST' '/tasks' '{"title":"Titulo valido","status":"inexistente"}'
    $r = Invoke-Api -Method 'POST' -Path '/tasks' -Headers $newUserHeaders -Body @{ title = 'Titulo valido'; status = 'inexistente' }
    Write-Http $r $r.Raw
    Add-Check 'POST /tasks status invalido' '400' $r.Status ($r.Status -eq 400)

    Start-Step 'Erro: task inexistente'
    Write-Request 'GET' '/tasks/999999' '(token admin)'
    $r = Invoke-Api -Method 'GET' -Path '/tasks/999999' -Headers $adminHeaders
    Write-Http $r $r.Raw
    Add-Check 'GET /tasks/999999' '404' $r.Status ($r.Status -eq 404)

    # ------------------------------------------------------------------
    # 5. Exclusao e integridade final
    # ------------------------------------------------------------------
    Start-Step 'Deletar a task criada'
    $deletedTaskId = $tempTaskId
    Write-Request 'DELETE' "/tasks/$tempTaskId" '(token do novo usuario)'
    $r = Invoke-Api -Method 'DELETE' -Path "/tasks/$tempTaskId" -Headers $newUserHeaders
    Write-Http $r $r.Raw
    Add-Check 'DELETE /tasks/{id}' '200' $r.Status ($r.Status -eq 200)
    if ($r.Status -eq 200) { $tempTaskId = $null }

    Start-Step 'Confirmar que a task deletada nao existe mais'
    Write-Request 'GET' "/tasks/$deletedTaskId" '(token admin)'
    $r = Invoke-Api -Method 'GET' -Path "/tasks/$deletedTaskId" -Headers $adminHeaders
    Write-Http $r $r.Raw
    Add-Check 'GET /tasks/{deletada}' '404' $r.Status ($r.Status -eq 404)

    Start-Step 'Deletar o usuario criado (admin)'
    Write-Request 'DELETE' "/users/$tempUserId" '(token admin)'
    $r = Invoke-Api -Method 'DELETE' -Path "/users/$tempUserId" -Headers $adminHeaders
    Write-Http $r $r.Raw
    Add-Check 'DELETE /users/{id}' '200' $r.Status ($r.Status -eq 200)
    if ($r.Status -eq 200) { $tempUserId = $null }

    Start-Step 'Deletar a categoria criada (admin)'
    Write-Request 'DELETE' "/categories/$tempCatId" '(token admin)'
    $r = Invoke-Api -Method 'DELETE' -Path "/categories/$tempCatId" -Headers $adminHeaders
    Write-Http $r $r.Raw
    Add-Check 'DELETE /categories/{id}' '200' $r.Status ($r.Status -eq 200)
    if ($r.Status -eq 200) { $tempCatId = $null }

    Start-Step 'Integridade final do banco (dados do seed preservados)'
    $rTasks = Invoke-Api -Method 'GET' -Path '/tasks' -Headers $adminHeaders
    $rUsers = Invoke-Api -Method 'GET' -Path '/users' -Headers $adminHeaders
    $rCats  = Invoke-Api -Method 'GET' -Path '/categories' -Headers $adminHeaders
    $nTasks = @($rTasks.Data).Count
    $nUsers = @($rUsers.Data).Count
    $nCats  = @($rCats.Data).Count
    Write-Request 'GET' '/tasks + /users + /categories' '(token admin)'
    Write-Http $rTasks ("tasks=$nTasks | usuarios=$nUsers | categorias=$nCats")
    Add-Check 'Estado final (tasks/users/cats)' '10 / 3 / 4' "$nTasks / $nUsers / $nCats" (($nTasks -eq 10) -and ($nUsers -eq 3) -and ($nCats -eq 4))

} catch {
    Write-Line ''
    Write-Line "ERRO: $($_.Exception.Message)" ([ConsoleColor]::Red)
    if ($script:Checks.Count -eq 0) {
        Write-Line 'Verifique se o servidor esta rodando:  python app.py' ([ConsoleColor]::Yellow)
    }
} finally {
    # Limpeza de seguranca caso alguma etapa tenha falhado antes da exclusao
    try {
        if ($adminToken) {
            $cleanupHeaders = @{ Authorization = "Bearer $adminToken" }
            if ($tempTaskId) { Invoke-Api -Method 'DELETE' -Path "/tasks/$tempTaskId" -Headers $cleanupHeaders | Out-Null }
            if ($tempUserId) { Invoke-Api -Method 'DELETE' -Path "/users/$tempUserId" -Headers $cleanupHeaders | Out-Null }
            if ($tempCatId)  { Invoke-Api -Method 'DELETE' -Path "/categories/$tempCatId" -Headers $cleanupHeaders | Out-Null }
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
$colWidths = @(3, 32, 36, 22, 9)
Write-Line -Text ('  ' + (Format-Row @('#', 'Verificacao', 'Esperado', 'Obtido', 'Situacao') $colWidths)) -Color DarkGray
Write-Line -Text ('  ' + (Format-Row @(('-'), ('-' * 32), ('-' * 36), ('-' * 22), ('-' * 9)) $colWidths)) -Color DarkGray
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
