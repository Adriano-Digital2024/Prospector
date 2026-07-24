# Prospector de Sites — publicação automática via GitHub (push por cliente)
# Manual: duplo clique no publicar-agora.bat (mostra janela)
# Automático: instalado pelo instalar-publicador.bat, roda a cada minuto escondido (-Auto)
param([switch]$Auto)
$ErrorActionPreference = "Stop"
$pasta = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $pasta
function Fim($code){ if(-not $Auto){ pause }; exit $code }
function Log($msg,$cor="Gray"){
  if($Auto){ Add-Content "publicador-log.txt" ("[" + (Get-Date -Format "dd/MM HH:mm:ss") + "] " + $msg) }
  else { Write-Host $msg -ForegroundColor $cor }
}
if (-not (Test-Path "fila-publicacao.txt")) { if(-not $Auto){ Log "Nada na fila - peca /publicar ao Claude primeiro." "Yellow" }; Fim 0 }
try { $cfg = Get-Content "prospector-config.json" -Raw -Encoding UTF8 | ConvertFrom-Json } catch { Log "ERRO: prospector-config.json nao encontrado/invalido." "Red"; Fim 1 }
$owner = $cfg.github.usuario; $token = $cfg.github.token; $privado = [bool]$cfg.github.privado
if (-not $owner -or -not $token) { Log "ERRO: preencha a conexao GitHub (dashboard > Configuracoes) incluindo o token." "Red"; Fim 1 }
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Log "ERRO: git nao encontrado. Instale o Git for Windows e tente de novo." "Red"; Fim 1 }
$fila = Get-Content "fila-publicacao.txt" -Encoding UTF8 | Where-Object { $_ -match "\|" }
$ok = 0; $falha = 0
$headers = @{ Authorization = "token $token"; "User-Agent" = "prospector-de-sites" }
foreach ($linha in $fila) {
  $par = $linha -split "\|", 2
  $pastaSite = $par[0].Trim(); $repo = $par[1].Trim()
  if (-not (Test-Path $pastaSite)) { Log ("PULOU (pasta nao existe): " + $pastaSite) "Yellow"; $falha++; continue }
  Log ("Publicando " + $pastaSite + " -> github.com/$owner/$repo ...")
  try {
    try { Invoke-RestMethod -Uri "https://api.github.com/repos/$owner/$repo" -Headers $headers -Method Get | Out-Null }
    catch {
      Log "  repositorio nao existe, criando..."
      $body = @{ name = $repo; private = $privado; auto_init = $false } | ConvertTo-Json
      Invoke-RestMethod -Uri "https://api.github.com/user/repos" -Headers $headers -Method Post -Body $body -ContentType "application/json" | Out-Null
    }
    Push-Location $pastaSite
    if (-not (Test-Path ".git")) { & git init -b main *> $null }
    & git add -A *> $null
    & git -c user.email="publicador@prospector.local" -c user.name="Prospector Publicador" commit -m "Publicacao automatica" --allow-empty-message *> $null
    & git remote remove origin *> $null 2>&1
    & git remote add origin "https://x-access-token:$token@github.com/$owner/$repo.git" *> $null
    & git push -u origin main --force *> $null
    $codigo = $LASTEXITCODE
    Pop-Location
    if ($codigo -eq 0) { Log "  OK" "Green"; $ok++ } else { Log "  FALHOU (push)" "Red"; $falha++ }
  } catch {
    Log ("  FALHOU: " + $_.Exception.Message) "Red"; $falha++
  }
}
Log ("Concluido: " + $ok + " enviados, " + $falha + " falhas.") "Cyan"
if ($falha -eq 0 -and $ok -gt 0) {
  Rename-Item "fila-publicacao.txt" ("fila-publicada-" + (Get-Date -Format "yyyyMMdd-HHmm") + ".txt") -Force
  Log "Fila concluida. Avise o Claude ('publiquei') para verificar as URLs." "Cyan"
}
Fim 0
